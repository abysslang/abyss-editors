local M = {}

local function is_windows()
  return vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1
end

local function path_join(...)
  local sep = is_windows() and "\\" or "/"
  return table.concat({ ... }, sep)
end

local function find_server(opts)
  if opts.server_path and opts.server_path ~= "" then
    return opts.server_path
  end
  local exe = is_windows() and "abyssls.exe" or "abyssls"
  local on_path = vim.fn.exepath(exe)
  if on_path ~= "" then
    return on_path
  end
  local install_dir = vim.env.ABYSS_INSTALL_DIR
  if install_dir and install_dir ~= "" then
    local candidate = path_join(install_dir, "bin", exe)
    if vim.fn.executable(candidate) == 1 then
      return candidate
    end
  end
  local home = vim.env.HOME or vim.env.USERPROFILE or ""
  if home ~= "" then
    local candidate = path_join(home, ".abyss", "bin", exe)
    if vim.fn.executable(candidate) == 1 then
      return candidate
    end
  end
  return exe
end

local function find_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then
    return vim.fn.getcwd()
  end
  local found = vim.fs.root(bufnr, { "pod.json", ".git" })
  return found or vim.fs.dirname(name)
end

local function register_treesitter()
  local ok, parsers = pcall(require, "nvim-treesitter.parsers")
  if not ok or type(parsers.get_parser_configs) ~= "function" then
    return
  end
  local configs = parsers.get_parser_configs()
  configs.abyss = {
    install_info = {
      url = "https://github.com/abysslang/tree-sitter-abyss",
      files = { "src/parser.c" },
      branch = "main",
    },
    filetype = "abyss",
  }
end

local function setup_lsp(server_cmd, opts)
  local init_options = {
    importPaths = opts.import_paths or {},
    moduleMappings = opts.module_mappings or {},
  }
  if vim.lsp and type(vim.lsp.config) == "function" and type(vim.lsp.enable) == "function" then
    vim.lsp.config("abyssls", {
      cmd = { server_cmd, "--stdio" },
      filetypes = { "abyss" },
      root_markers = { "pod.json", ".git" },
      init_options = init_options,
    })
    vim.lsp.enable("abyssls")
    return
  end
  local group = vim.api.nvim_create_augroup("AbyssLsp", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "abyss",
    callback = function(args)
      if vim.fn.executable(server_cmd) ~= 1 then
        return
      end
      vim.lsp.start({
        name = "abyssls",
        cmd = { server_cmd, "--stdio" },
        root_dir = find_root(args.buf),
        init_options = init_options,
      })
    end,
  })
end

local function setup_filetype_options()
  local group = vim.api.nvim_create_augroup("AbyssFiletype", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "abyss",
    callback = function()
      vim.bo.commentstring = "-- %s"
      vim.bo.shiftwidth = 4
      vim.bo.tabstop = 4
      vim.bo.expandtab = true
    end,
  })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "seal",
    callback = function()
      vim.bo.commentstring = "-- %s"
      vim.bo.shiftwidth = 2
      vim.bo.tabstop = 2
      vim.bo.expandtab = true
    end,
  })
end

function M.setup(opts)
  opts = opts or {}
  setup_filetype_options()
  register_treesitter()
  local server_cmd = find_server(opts)
  if opts.lsp ~= false then
    setup_lsp(server_cmd, opts)
  end
end

return M

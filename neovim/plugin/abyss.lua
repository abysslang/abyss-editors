if vim.g.loaded_abyss_editors then
  return
end
vim.g.loaded_abyss_editors = true

require("abyss").setup()

# Abyss Editors

**Official editor extensions, syntax highlighting, and LSP integrations for [Abyss](https://github.com/abysslang/abyss) and Seal.**

---

## Supported Editors

| Editor | Abyss (`.a`) | Seal (`.seal`) | LSP (`abyssls`) |
| --- | --- | --- | --- |
| **VS Code** *(+ Codium, Cursor, Windsurf)* | TextMate syntax + config | TextMate syntax + config | Full |
| **Helix** | Tree-sitter queries + config | Filetype + indent + comments | Full |
| **Neovim** | Tree-sitter + ftdetect + config | Vim syntax + ftdetect + config | Full |
| **Zed** | Tree-sitter queries + config | Filetype + comments | Full |

> Tree-sitter grammar and queries live in [abysslang/tree-sitter-abyss](https://github.com/abysslang/tree-sitter-abyss). The compiler and `abyssls` live in [abysslang/abyss](https://github.com/abysslang/abyss).

---

## Installation

Install automatically for all detected editors (Linux & macOS):

```sh
git clone https://github.com/abysslang/abyss-editors.git
cd abyss-editors
./install.sh
```

Windows (PowerShell):

```powershell
git clone https://github.com/abysslang/abyss-editors.git
cd abyss-editors
.\install.ps1
```

Select specific editors or preview changes:

```sh
./install.sh vscode helix neovim zed
./install.sh --dry-run
./install.sh --uninstall
```

```powershell
.\install.ps1 vscode helix neovim zed
.\install.ps1 -DryRun
.\install.ps1 -Uninstall
```

For **Zed**, the installer stages the extension in Zed's extensions directory. Open Zed, run `zed: extensions`, click **Install Dev Extension**, and pick the printed path.

---

## Structure

```text
abyss-editors/
├── install.sh           Linux / macOS installer
├── install.ps1          Windows installer
├── scripts/
│   └── merge_helix_toml.py
├── vscode/              Unified Abyss & Seal extension + abyssls client
├── helix/               languages.toml snippet + runtime queries
├── neovim/              Native pack plugin (LSP, ftdetect, Seal syntax, queries)
└── zed/                 Rust/Wasm dev extension (extension.toml + queries)
```

---

## Requirements

- **Python 3** for packaging the VS Code `.vsix` and merging Helix `languages.toml`.
- **Node.js / npm** (first VS Code install only) for `vscode-languageclient`.
- **`abyssls`** in `PATH` or `~/.abyss/bin` for diagnostics, hover, definition, symbols, and completion (install from [abysslang/abyss](https://github.com/abysslang/abyss)).

---

## License

[MIT](LICENSE)

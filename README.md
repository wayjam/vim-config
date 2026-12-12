# NeoVim Config

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
![GitHub repo size](https://img.shields.io/github/repo-size/wayjam/vim-config)

Modern NeoVim config.

## Prerequisites

- NeoVim(0.11+)
- Optional (for inline images & Mermaid diagrams): A terminal supporting the Kitty graphics protocol (e.g. Kitty, Ghostty, WezTerm) and [mermaid-cli](https://github.com/mermaid-js/mermaid-cli) (`mmdc`)

## Installation

Clone this repo and put it to `~/.config/nvim` :

```sh
mkdir -p ~/.config
cd ~/.config
git clone https://github.com/wayjam/vim-config.git nvim
```

**_Note_**: Symlink for "regular" vim: `ln -s ~/.config/nvim ~/.vim`

## Feature

### Plugin Manager

Using [lazy.nvim](https://github.com/folke/lazy.nvim) as plugin manager.

Update Plugin(the plugins are not updated automatically):

```sh
:Lazy
```

#### LSP && Dap && Formatter

Using the Neovim's built-in language server client with [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig), and you can install lsp server with [Mason](https://github.com/williamboman/mason.nvim):

```
:Mason
```

### Complete

Configured blink.cmp with [LusSnip](https://github.com/L3MON4D3/LuaSnip) and [friendly-snippets](https://github.com/rafamadriz/friendly-snippets).

### Markdown & Diagrams

- Using [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim) for inline Markdown rendering (use `:RenderMarkdownToggle` to toggle).
- Using [snacks.nvim](https://github.com/folke/snacks.nvim) (`snacks.image` with `doc.enabled = true`) for inline image and Mermaid diagram rendering (requires `mmdc` and a Kitty-graphics-compatible terminal; run `:checkhealth snacks` to check dependencies).

## Customize

Lua file in `customize/before` will source before all pre-configured plugins,
Lua file in `customize/after` will source after all pre-configured plugins.

## Upgrade

```sh
cd ~/.config/nvim
git pull --ff --ff-only
```

## Troubleshooting

1. treesitter compile: `error trying to exec 'cc1plus': execvp: No such file or directory`

> Just get g++ installed and then treesitter works.

## Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

## License

[MIT](https://github.com/wayjam/vim-config/blob/master/LICENSE)

local utils = require "utils"
local keymap = utils.keymap

local M = {}

M.icons = {
  Array = "",
  Boolean = "",
  Class = "",
  Color = "",
  Constant = "",
  Constructor = "",
  Enum = "",
  EnumMember = "",
  Event = "",
  Field = "",
  File = "",
  Folder = "",
  Function = "",
  Interface = "",
  Key = "",
  Keyword = "",
  Method = "",
  Module = "",
  Namespace = "",
  Null = "󰟢",
  Number = "",
  Object = "",
  Operator = "",
  Package = "",
  Property = "",
  Reference = "",
  Snippet = "",
  String = "",
  Struct = "",
  Text = "",
  TypeParameter = "",
  Unit = "",
  Value = "",
  Variable = "",
  Copilot = "",
}

function M.get_capabilities()
  local capabilities = vim.lsp.protocol.make_client_capabilities()

  capabilities.textDocument.foldingRange = {
    dynamicRegistration = false,
    lineFoldingOnly = true,
  }

  if require("utils").has_plugin "blink.cmp" then
    capabilities = require("blink.cmp").get_lsp_capabilities(capabilities)
  end

  return capabilities
end

function M.setup_kind()
  local kinds = vim.lsp.protocol.CompletionItemKind
  for i, kind in ipairs(kinds) do
    kinds[i] = M.icons[kind] or kind
  end
end

function M.toggle_inlay_hint(bufnr)
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = bufnr }, { bufnr = bufnr })
  vim.notify(
    "Inlay hints: " .. (vim.lsp.inlay_hint.is_enabled { bufnr = bufnr } and "enabled" or "disabled"),
    vim.log.levels.INFO
  )
end

function M.reload_lsp()
  local bufnr = vim.api.nvim_get_current_buf()
  local clients = vim.lsp.get_clients { bufnr = bufnr }

  if #clients == 0 then
    -- my.lsp
    vim.api.nvim_exec_autocmds("FileType", { group = "nvim.lsp.enable", buffer = bufnr })
    return
  end

  for _, c in ipairs(clients) do
    local attached_buffers = vim.tbl_keys(c.attached_buffers) ---@type integer[]
    local config = c.config
    vim.lsp.stop_client(c.id, true)
    vim.defer_fn(function()
      local id = vim.lsp.start(config)
      if id then
        for _, b in ipairs(attached_buffers) do
          vim.lsp.buf_attach_client(b, id)
        end
        vim.notify(string.format("Lsp `%s` has been restarted.", config.name))
      else
        vim.notify(string.format("Error restarting `%s`.", config.name), vim.log.levels.ERROR)
      end
    end, 600)
  end
end

function M.setup_keymaps(bufnr)
  local keymaps = {
    { "n", "gD", vim.lsp.buf.declaration, "Goto Declaration" },
    { "n", "gd", vim.lsp.buf.definition, "Goto Definition" },
    {
      "n",
      "gi",
      utils.has_plugin "fzf-lua" and function() require("fzf-lua").lsp_implementations() end
        or vim.lsp.buf.implementation,
      "Goto Implementation",
    },
    {
      "n",
      "gy",
      utils.has_plugin "fzf-lua" and function() require("fzf-lua").lsp_typedefs() end or vim.lsp.buf.type_definition,
      "Goto Type Definition",
    },
    {
      "n",
      "K",
      -- border inherits vim.opt.winborder (see settings/options.lua)
      vim.lsp.buf.hover,
      "Show Hover Documentation",
    },
    {
      { "i", "n" },
      "<C-k>",
      function()
        vim.lsp.buf.signature_help {
          border = "single",
          close_events = { "CursorMoved", "BufHidden" },
        }
      end,
      "Show Signature Help",
    },
    { "n", "<leader>wa", vim.lsp.buf.add_workspace_folder, "Add Workspace Folder" },
    { "n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, "Remove Workspace Folder" },
    {
      "n",
      "<leader>wl",
      function() print(vim.inspect(vim.lsp.buf.list_workspace_folders())) end,
      "List Workspace Folders",
    },
    { "n", "<leader>rn", vim.lsp.buf.rename, "Rename Symbol" },
    { "n", "<leader>ca", vim.lsp.buf.code_action, "Code Action" },
    { "n", "<leader>ed", vim.diagnostic.open_float, "Open Diagnostic Float" },
    { "n", "[d", function() vim.diagnostic.jump { count = -1, float = true } end, "Prev Diagnostic" },
    { "n", "]d", function() vim.diagnostic.jump { count = 1, float = true } end, "Next Diagnostic" },
    { "n", "<leader>el", vim.diagnostic.setloclist, "Set LocList" },
    {
      "n",
      "gr",
      utils.has_plugin "fzf-lua" and function() require("fzf-lua").lsp_references() end or vim.lsp.buf.references,
      "Goto References",
    },
  }

  for _, item in ipairs(keymaps) do
    local mode, lhs, rhs, desc = unpack(item)
    keymap(mode, lhs, rhs, {
      desc = desc,
      noremap = true,
      silent = true,
      buffer = bufnr,
    })
  end
end

function M.on_attach(client, bufnr) M.setup_keymaps(bufnr) end

return {
  {
    "neovim/nvim-lspconfig",
    lazy = true,
    dependencies = {
      "saghen/blink.cmp",
    },
    config = function()
      -- Diagnostics signs and highlights
      vim.diagnostic.config {
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = utils.signs["BoldError"],
            [vim.diagnostic.severity.WARN] = utils.signs["BoldWarning"],
            [vim.diagnostic.severity.INFO] = utils.signs["BoldInformation"],
            [vim.diagnostic.severity.HINT] = utils.signs["BoldQuestion"],
          },
        },
        virtual_text = {
          source = "if_many",
          spacing = 4,
          prefix = utils.icons["Triangle"],
        },
        update_in_insert = false,
        underline = true,
        severity_sort = true,
        float = {
          focusable = true,
          style = "minimal",
          border = "rounded",
          source = "if_many",
          header = "",
          prefix = function(diag)
            local level = vim.diagnostic.severity[diag.severity]
            local prefix = string.format(" %s ", utils.signs[level])
            return prefix, "Diagnostic" .. level:gsub("^%l", string.upper)
          end,
        },
      }

      -- Workaround for nvim core bug: after a checktime reload of a file that
      -- got shorter, stale diagnostics point past the end of the buffer and
      -- the underline handler crashes with "Index out of bounds" on
      -- BufReadPost (e.g. when neo-tree opens the file). Filter stale ones.
      do
        local underline_show = vim.diagnostic.handlers.underline.show
        vim.diagnostic.handlers.underline.show = function(namespace, bufnr, diagnostics, opts)
          local ok, line_count = pcall(vim.api.nvim_buf_line_count, bufnr)
          if ok then
            diagnostics = vim.iter(diagnostics):filter(function(d) return d.lnum < line_count end):totable()
          end
          return underline_show(namespace, bufnr, diagnostics, opts)
        end
      end

      -- Setup CompletionItemKind symbols
      M.setup_kind()

      -- Toggle all diagnostics for the current buffer. Markdown starts disabled
      -- in its ftplugin and uses this same source of truth to re-enable them.
      utils.keymap("n", "<leader>tD", function()
        local bufnr = vim.api.nvim_get_current_buf()
        local enabled = vim.diagnostic.is_enabled { bufnr = bufnr }
        vim.diagnostic.enable(not enabled, { bufnr = bufnr })
        vim.notify("Diagnostics " .. (enabled and "hidden" or "shown") .. " for this buffer", vim.log.levels.INFO)
      end, { desc = "Toggle diagnostics (current buffer)" })

      vim.lsp.config(
        "*",
        ---@type vim.lsp.Config
        {
          capabilities = M.get_capabilities(),
          on_attach = M.on_attach,
        }
      )

      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("my.lsp", { clear = true }),
        callback = function(args)
          local bufnr = args.buf

          -- diffview.nvim creates virtual buffers with "diffview://" URIs.
          -- These should never receive LSP features (document highlight,
          -- inlay hints, keymaps). Skip setup entirely for these buffers.
          if vim.api.nvim_buf_get_name(bufnr):match "^diffview://" then return end

          local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
          if not client then return end

          -- Per-server opt-out of LSP semantic tokens: any server whose
          -- after/lsp/<name>.lua sets `semantic_tokens = false` gets them
          -- stripped here. Rationale (gopls): treesitter already provides Go
          -- syntax highlighting, and gopls re-sends the ENTIRE file's tokens
          -- (semanticTokens/full, no delta) on every keystroke — measured
          -- 206 full-file token transfers in one minute of typing, with
          -- visible re-highlight stalls when the responses land.
          local srv_cfg = vim.lsp.config[client.name]
          if srv_cfg and srv_cfg.semantic_tokens == false then
            client.server_capabilities.semanticTokensProvider = nil
          end

          -- Inlay hints toggle (capability-gated)
          if client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, bufnr) then
            -- Toggle inlay hints
            vim.api.nvim_create_user_command(
              "ToggleInlayHints",
              function() M.toggle_inlay_hint(bufnr) end,
              { nargs = 0, force = true }
            )

            keymap("n", "<leader>th", function() M.toggle_inlay_hint(bufnr) end, {
              desc = "Toggle Inlay Hint",
              noremap = true,
              silent = true,
              buffer = bufnr,
            })
          end

          if client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, bufnr) then
            local g = vim.api.nvim_create_augroup("my.lsp.doc_hl." .. bufnr, { clear = true })
            vim.api.nvim_create_autocmd(
              { "CursorHold", "CursorHoldI" },
              { group = g, buffer = bufnr, callback = vim.lsp.buf.document_highlight }
            )
            vim.api.nvim_create_autocmd(
              { "CursorMoved", "CursorMovedI" },
              { group = g, buffer = bufnr, callback = vim.lsp.buf.clear_references }
            )
            vim.api.nvim_create_autocmd("LspDetach", {
              group = g,
              buffer = bufnr,
              callback = function()
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = g, buffer = bufnr }
              end,
            })
          end

          -- Codelens is intentionally NOT auto-refreshed here (disabled by default).
          -- If you want it later, gate on textDocument_codeLens and call
          -- vim.lsp.codelens.refresh({ bufnr = bufnr }) on BufEnter/InsertLeave.
        end,
      })
    end,
  },
  {
    "mason-org/mason-lspconfig.nvim",
    cmd = { "LspInstall", "LspUninstall" },
    lazy = true,
    event = { "BufReadPre", "BufNewFile", "FileReadPre" },
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig",
    },
    config = function()
      require("mason-lspconfig").setup {
        ensure_installed = { "lua_ls", "bashls", "jsonls", "yamlls" },
        automatic_enable = true,
      }

      vim.api.nvim_create_user_command("LspReload", function() M.reload_lsp() end, {
        desc = "Reload all the LSP clients attached to the current buffer",
      })
    end,
  },
}

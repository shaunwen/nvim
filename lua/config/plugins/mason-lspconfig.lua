vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('LspBufferKeymaps', { clear = true }),
  callback = function(args)
    local function nmap(keys, func, desc)
      vim.keymap.set('n', keys, func, { buffer = args.buf, desc = 'LSP: ' .. desc })
    end

    nmap(',,t', vim.lsp.buf.format, 'Format with LSP')
    nmap('<leader>gr', function()
      require('telescope.builtin').lsp_references()
    end, 'Goto references')
    nmap('<leader>ds', function()
      require('telescope.builtin').lsp_document_symbols()
    end, 'Document symbols')
    nmap('<leader>ws', function()
      require('telescope.builtin').lsp_dynamic_workspace_symbols()
    end, 'Workspace symbols')
  end,
})

vim.lsp.config('*', {
  capabilities = require('blink.cmp').get_lsp_capabilities(),
})

vim.lsp.config('gopls', {
  -- A single-file client next to the workspace client attaches twice to the same buffer.
  workspace_required = true,
  settings = {
    gopls = {
      analyses = { unusedparams = true, shadow = true },
      staticcheck = true,
      usePlaceholders = true,
      gofumpt = true,
    },
  },
})

vim.lsp.config('html', {
  filetypes = { 'html', 'twig', 'hbs' },
})

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      workspace = { checkThirdParty = false },
    },
  },
})

-- mason-lspconfig calls vim.lsp.enable() for every installed Mason package it knows as a
-- server, which includes stylua's LSP mode. Formatting goes through conform instead.
require('mason-lspconfig').setup({
  ensure_installed = { 'gopls', 'pyright', 'ts_ls', 'html', 'lua_ls' },
  automatic_enable = {
    exclude = { 'stylua' },
  },
})

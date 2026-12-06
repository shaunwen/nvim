require('zk').setup({
  picker = 'fzf_lua',

  lsp = {
    config = {
      cmd = { 'zk', 'lsp' },
      name = 'zk',
    },

    auto_attach = {
      enabled = true,
      filetypes = { 'markdown' },
    },
  },
})

local zk_lsp_group = vim.api.nvim_create_augroup('ZkLspKeymaps', { clear = true })
vim.api.nvim_create_autocmd('LspAttach', {
  group = zk_lsp_group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= 'zk' then
      return
    end

    local function follow_note_link()
      local params = vim.lsp.util.make_position_params(0, client.offset_encoding)

      vim.lsp.buf_request(args.buf, 'textDocument/definition', params, function(err, result)
        if err then
          vim.notify('zk: failed to resolve link', vim.log.levels.ERROR)
          return
        end

        if not result or vim.tbl_isempty(result) then
          vim.notify('zk: no note link found under cursor', vim.log.levels.INFO)
          return
        end

        local locations = vim.islist(result) and result or { result }
        local location = locations[1]
        if not location then
          vim.notify('zk: no note target found', vim.log.levels.INFO)
          return
        end

        vim.lsp.util.show_document(
          location,
          client.offset_encoding,
          { focus = true, reuse_win = true }
        )
      end)
    end

    local opts = { buffer = args.buf, noremap = true, silent = true, desc = 'Follow note link' }
    vim.keymap.set('n', 'gd', follow_note_link, opts)
    vim.keymap.set('n', '<CR>', follow_note_link, opts)
  end,
})

require('config.plugins.zk.create')
require('config.plugins.zk.search')
require('config.plugins.zk.status')
require('config.plugins.zk.tags')

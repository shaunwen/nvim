local ls = require('luasnip')
local types = require('luasnip.util.types')

ls.setup({
  updateevents = 'TextChanged,TextChangedI', --update changes as you type
  enable_autosnippets = true,
  ext_opts = {
    [types.choiceNode] = {
      active = {
        virt_text = { { '●', 'DiagnosticWarn' } }, -- orange
      },
    },
    [types.insertNode] = {
      active = {
        virt_text = { { '●', 'DiagnosticInfo' } }, -- green
      },
    },
  },
})

-- Load snippets AFTER configuration
require('luasnip.loaders.from_vscode').lazy_load()
require('luasnip.loaders.from_lua').load({ paths = vim.fn.stdpath('config') .. '/snippets/' })

vim.cmd([[command! LuaSnipEdit :lua require("luasnip.loaders.from_lua").edit_snippet_files()]])

-- An expr mapping, because blink.cmp falls back to this one and only runs expr mappings
-- synchronously; the buffer edit itself has to happen in the returned <Cmd>.
vim.keymap.set({ 'i', 's' }, '<Tab>', function()
  if ls.expand_or_locally_jumpable() then
    return '<Cmd>lua require("luasnip").expand_or_jump()<CR>'
  end
  return '<Tab>'
end, {
  expr = true,
  silent = true,
  desc = 'Expand snippet, jump to next placeholder, or insert a tab',
})

vim.keymap.set({ 'i', 's' }, '<S-Tab>', function()
  if ls.locally_jumpable(-1) then
    return '<Cmd>lua require("luasnip").jump(-1)<CR>'
  end
  return '<C-d>'
end, { expr = true, silent = true, desc = 'Jump to previous snippet placeholder, or dedent' })

vim.keymap.set('i', '<C-l>', function()
  if ls.choice_active() then
    ls.change_choice(1)
  end
end)

vim.keymap.set('n', '<Leader><CR>', '<cmd>LuaSnipEdit<cr>', { silent = true, noremap = true })
vim.cmd(
  [[autocmd BufEnter */snippets/*.lua nnoremap <silent> <buffer> <CR> /-- End Refactoring --<CR>O<Esc>O]]
)

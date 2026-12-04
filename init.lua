vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

require('config.options')

-- ui2 is an experimental private module, so a Neovim update may rename or drop it.
if #vim.api.nvim_list_uis() > 0 then
  local ok, ui2 = pcall(require, 'vim._core.ui2')
  if ok then
    ui2.enable()
  end
end

require('config.lazy')
require('config.keymaps')
require('config.autocmds')

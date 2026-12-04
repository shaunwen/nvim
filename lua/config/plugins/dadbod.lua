local M = {}

-- Saved connections can hold credentials, so they live outside this repository.
function M.init()
  vim.g.db_ui_save_location = vim.fn.stdpath('data') .. '/db_ui'
end

function M.setup()
  vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('DadbodConfig', { clear = true }),
    pattern = { 'sql', 'mysql', 'plsql' },
    command = [[setlocal omnifunc=vim_dadbod_completion#omni]],
  })
end

return M

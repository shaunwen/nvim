local function open_current_file()
  local bufname = vim.api.nvim_buf_get_name(0)
  local path = vim.fn.fnamemodify(bufname, ':p')

  if path and vim.uv.fs_stat(path) then
    require('mini.files').open(bufname, false)
  end
end

return {
  {
    'nvim-mini/mini.surround',
    version = '*',
    event = 'VeryLazy',
    opts = {
      mappings = {
        add = '<Leader>sa',
        delete = '<Leader>sd',
        replace = '<Leader>sr',
        find = '<Leader>sf',
        find_left = '<Leader>sF',
        highlight = '<Leader>sh',
      },
    },
  },
  {
    'jake-stewart/multicursor.nvim',
    branch = '1.0',
    event = 'VeryLazy',
    config = function()
      require('config.plugins.multicursor')
    end,
  },
  {
    'tpope/vim-sleuth',
    event = { 'BufReadPre', 'BufNewFile' },
  },
  {
    'nvim-mini/mini.files',
    version = '*',
    keys = {
      { '<leader>e', open_current_file, desc = 'Open Mini Files at current file' },
    },
    opts = {},
  },
  { 'tpope/vim-abolish', lazy = false },
}

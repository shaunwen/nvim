return {
  {
    'catppuccin/nvim',
    name = 'catppuccin',
    lazy = false,
    priority = 1000,
    config = function()
      require('config.plugins.catppuccin')
    end,
  },
  {
    'nvim-tree/nvim-web-devicons',
    opts = { default = true },
  },
  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    config = function()
      require('config.plugins.lualine')
    end,
  },
  {
    'folke/which-key.nvim',
    event = 'VeryLazy',
    opts = {
      spec = {
        { '<leader>s', group = 'surround' },
      },
    },
  },
  {
    'folke/snacks.nvim',
    lazy = false,
    priority = 1000,
    config = function()
      require('config.plugins.snacks')
    end,
  },
}

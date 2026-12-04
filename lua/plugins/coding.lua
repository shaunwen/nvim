return {
  {
    'windwp/nvim-autopairs',
    event = 'InsertEnter',
    config = function()
      require('config.plugins.autopairs')
    end,
  },
  {
    'windwp/nvim-ts-autotag',
    event = 'InsertEnter',
    config = function()
      require('config.plugins.ts-autotag')
    end,
  },
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    build = function()
      local ok, ts = pcall(require, 'nvim-treesitter')
      if ok then
        ts.update(nil, { max_jobs = 2, summary = true }):wait(300000)
      end
    end,
    dependencies = {
      {
        'nvim-treesitter/nvim-treesitter-textobjects',
        branch = 'main',
      },
    },
    config = function()
      require('config.plugins.nvim-treesitter')
    end,
  },
  {
    'ThePrimeagen/refactoring.nvim',
    dependencies = {
      'lewis6991/async.nvim',
      'nvim-treesitter/nvim-treesitter',
    },
    -- Each refactor is an operator: in normal mode it waits for a motion or text object.
    keys = {
      {
        '<leader>re',
        function()
          return require('refactoring').extract_func()
        end,
        expr = true,
        mode = { 'n', 'x' },
        desc = 'Extract function',
      },
      {
        '<leader>rf',
        function()
          return require('refactoring').extract_func_to_file()
        end,
        expr = true,
        mode = { 'n', 'x' },
        desc = 'Extract function to file',
      },
      {
        '<leader>rv',
        function()
          return require('refactoring').extract_var()
        end,
        expr = true,
        mode = { 'n', 'x' },
        desc = 'Extract variable',
      },
      {
        '<leader>rI',
        function()
          return require('refactoring').inline_func()
        end,
        expr = true,
        mode = { 'n', 'x' },
        desc = 'Inline function',
      },
      {
        '<leader>ri',
        function()
          return require('refactoring').inline_var()
        end,
        expr = true,
        mode = { 'n', 'x' },
        desc = 'Inline variable',
      },
      {
        '<Leader>rp',
        function()
          return require('refactoring.debug').print_loc({ output_location = 'below' })
        end,
        expr = true,
        desc = 'Debug print location',
      },
      {
        '<Leader>rc',
        function()
          require('refactoring.debug').cleanup({ restore_view = true })
          vim.cmd.normal({ 'ggg@G', bang = true })
        end,
        desc = 'Debug cleanup (whole buffer)',
      },
    },
  },
  {
    'stevearc/conform.nvim',
    event = { 'BufReadPre', 'BufNewFile' },
    keys = {
      {
        ',f',
        function()
          require('conform').format({
            lsp_format = 'never',
          })
        end,
        desc = 'Format current file',
      },
    },
    config = function()
      require('config.plugins.conform')
    end,
  },
  {
    'tpope/vim-dadbod',
    ft = { 'sql', 'mysql', 'plsql' },
    cmd = { 'DB', 'DBUI', 'DBUIToggle', 'DBUIAddConnection', 'DBUIFindBuffer', 'DBUIRenameBuffer' },
    dependencies = {
      'kristijanhusak/vim-dadbod-ui',
      'kristijanhusak/vim-dadbod-completion',
    },
    init = function()
      require('config.plugins.dadbod').init()
    end,
    config = function()
      require('config.plugins.dadbod').setup()
    end,
  },
}

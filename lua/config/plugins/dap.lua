local M = {}

local function split_arguments(text)
  local args = {}
  local current_arg = ''
  local in_quotes = false

  for char in text:gmatch('.') do
    if char == '"' then
      in_quotes = not in_quotes
    elseif char == ' ' and not in_quotes then
      if current_arg ~= '' then
        table.insert(args, current_arg)
        current_arg = ''
      end
    else
      current_arg = current_arg .. char
    end
  end

  if current_arg ~= '' then
    table.insert(args, current_arg)
  end

  return args
end

function M.setup()
  local dap = require('dap')

  -- NOTE: CodeLLDB adapter for Rust is configured in rustaceanvim.lua
  -- Rustaceanvim handles its own DAP setup with get_codelldb_adapter()
  -- Do not configure dap.adapters.codelldb here to avoid conflicts

  -- Rust debug sessions without arguments ask for them first; cancelling the prompt aborts the run.
  local original_run = dap.run
  dap.run = function(config, opts)
    if config.type ~= 'codelldb' or (config.args and #config.args > 0) then
      return original_run(config, opts)
    end

    vim.ui.input({ prompt = 'Program arguments: ' }, function(input)
      if input == nil then
        return
      end
      config.args = split_arguments(input)
      original_run(config, opts)
    end)
  end

  dap.adapters.nlua = function(callback, _)
    callback({ type = 'server', host = '127.0.0.1', port = 8086 })
  end
  dap.configurations.lua = {
    {
      type = 'nlua',
      request = 'attach',
      name = 'Attach to running Neovim instance',
    },
  }

  local dapui = require('dapui')
  dapui.setup()
  dap.listeners.before.attach.dapui_config = function()
    dapui.open()
  end
  dap.listeners.before.launch.dapui_config = function()
    dapui.open()
  end
  dap.listeners.before.event_terminated.dapui_config = function()
    dapui.close()
  end
  dap.listeners.before.event_exited.dapui_config = function()
    dapui.close()
  end

  -- Installed with :MasonInstall js-debug-adapter
  local js_debug_adapter = vim.fn.stdpath('data') .. '/mason/bin/js-debug-adapter'
  for _, adapter in ipairs({ 'pwa-node', 'pwa-chrome' }) do
    dap.adapters[adapter] = {
      type = 'server',
      host = 'localhost',
      port = '${port}',
      executable = {
        command = js_debug_adapter,
        args = { '${port}' },
      },
    }
  end

  for _, language in ipairs({ 'typescript', 'javascript' }) do
    dap.configurations[language] = {
      {
        type = 'pwa-node',
        request = 'launch',
        name = 'Launch file',
        program = '${file}',
        cwd = '${workspaceFolder}',
        sourceMaps = true,
        skipFiles = { '<node_internals>/**', 'node_modules/**' },
      },
      {
        type = 'pwa-node',
        request = 'attach',
        name = 'Attach',
        processId = require 'dap.utils'.pick_process,
        cwd = '${workspaceFolder}',
      },
      {
        type = 'pwa-node',
        request = 'launch',
        name = 'Debug Jest Tests',
        trace = true,
        runtimeExecutable = 'node',
        runtimeArgs = {
          './node_modules/.bin/jest',
          '--config jest.unit.config.js',
          '--runInBand',
        },
        program = '${file}',
        rootPath = '${workspaceFolder}',
        cwd = '${workspaceFolder}',
        console = 'integratedTerminal',
        protocol = 'inspector',
        internalConsoleOptions = 'neverOpen',
      },
      {
        type = 'pwa-node',
        request = 'launch',
        name = 'Debug Mocha Tests',
        runtimeExecutable = 'node',
        runtimeArgs = {
          './node_modules/mocha/bin/mocha.js',
        },
        rootPath = '${workspaceFolder}',
        cwd = '${workspaceFolder}',
        console = 'integratedTerminal',
        internalConsoleOptions = 'neverOpen',
      },
    }
  end
end

return M

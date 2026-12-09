local M = {}

-- Must match the server address in ~/.config/vivify/plantuml.js.
local HOST = '127.0.0.1'
local PORT = 18080

local server

local function is_listening()
  local ready, pending = false, false
  vim.wait(10000, function()
    if not pending then
      pending = true
      local tcp = vim.uv.new_tcp()
      tcp:connect(HOST, PORT, function(err)
        tcp:close()
        ready, pending = err == nil, false
      end)
    end
    return ready
  end, 100)
  return ready
end

function M.ensure_running()
  if not server then
    server = vim.system(
      { 'plantuml', string.format('-picoweb:%d:%s', PORT, HOST) },
      {},
      vim.schedule_wrap(function()
        server = nil
      end)
    )
    vim.api.nvim_create_autocmd('VimLeavePre', {
      group = vim.api.nvim_create_augroup('PlantumlServer', { clear = true }),
      callback = function()
        if server then
          server:kill('sigterm')
        end
      end,
    })
  end
  if not is_listening() then
    vim.notify('PlantUML server did not start; diagrams show as code', vim.log.levels.WARN)
  end
end

return M

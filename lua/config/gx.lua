local M = {}

local targets = { 'default', 'nvim', 'neovide' }
local state_file = vim.fn.stdpath('state') .. '/gx-target'

function M.get_target()
  local ok, lines = pcall(vim.fn.readfile, state_file)
  local target = ok and lines[1] or nil
  return vim.tbl_contains(targets, target) and target or 'default'
end

function M.set_target(target)
  if target == 'default' then
    vim.fn.delete(state_file)
  else
    vim.fn.mkdir(vim.fn.fnamemodify(state_file, ':h'), 'p')
    vim.fn.writefile({ target }, state_file)
  end
  vim.notify('gx opens text files in: ' .. target)
end

local function has_no_nul_bytes(path)
  local file = io.open(path, 'rb')
  if not file then
    return false
  end
  local head = file:read(8192) or ''
  file:close()
  return not head:find('\0', 1, true)
end

local function is_text_file(path)
  local stat = vim.uv.fs_stat(path)
  if stat == nil or stat.type ~= 'file' then
    return false
  end
  return vim.filetype.match({ filename = path }) ~= nil or has_no_nul_bytes(path)
end

local function is_web_page(path)
  return vim.tbl_contains({ 'html', 'htm' }, vim.fn.fnamemodify(path, ':e'):lower())
end

local function open_text_file(path)
  if M.get_target() == 'neovide' and not vim.g.neovide then
    vim.system({ 'neovide', path }, { detach = true })
  else
    vim.cmd.edit(vim.fn.fnameescape(path))
  end
end

local function resolve(target)
  if target:match('^%a[%w+.-]*://') or vim.startswith(target, '/') then
    return target
  end
  local from_file = vim.fn.fnamemodify(vim.fn.expand('%:p:h') .. '/' .. target, ':p')
  return vim.uv.fs_stat(from_file) and from_file or vim.fn.fnamemodify(target, ':p')
end

function M.open()
  for _, raw in ipairs(require('vim.ui')._get_urls()) do
    local target = resolve(raw)
    if M.get_target() ~= 'default' and is_text_file(target) and not is_web_page(target) then
      open_text_file(target)
    else
      local _, err = vim.ui.open(target)
      if err then
        vim.notify(err, vim.log.levels.ERROR)
      end
    end
  end
end

function M.setup()
  vim.keymap.set('n', 'gx', M.open, { desc = 'Open link relative to current file' })

  vim.api.nvim_create_user_command('GxTarget', function(opts)
    local target = opts.args
    if target == '' then
      local current = vim.fn.index(targets, M.get_target())
      target = targets[(current + 1) % #targets + 1]
    end
    if not vim.tbl_contains(targets, target) then
      vim.notify('GxTarget must be one of: ' .. table.concat(targets, ', '), vim.log.levels.ERROR)
      return
    end
    M.set_target(target)
  end, {
    nargs = '?',
    complete = function()
      return targets
    end,
    desc = 'Set or cycle where gx opens text files',
  })
end

return M

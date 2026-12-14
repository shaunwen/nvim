local M = {}

M.states = { ' ', '-', '~', 'x' }

local checkbox_pattern = '^(%s*[-*+] %[)(.)(%])'
local numbered_checkbox_pattern = '^(%s*%d+[.)] %[)(.)(%])'

local function next_state(current)
  current = current:lower()
  for index, state in ipairs(M.states) do
    if state == current then
      return M.states[index % #M.states + 1]
    end
  end
  return M.states[1]
end

function M.cycle_line(line)
  for _, pattern in ipairs({ checkbox_pattern, numbered_checkbox_pattern }) do
    local prefix, state, suffix = line:match(pattern)
    if prefix then
      return prefix .. next_state(state) .. suffix .. line:sub(#prefix + #state + #suffix + 1)
    end
  end
  return line
end

function M.cycle(first_line, last_line)
  local lines = vim.api.nvim_buf_get_lines(0, first_line - 1, last_line, false)
  local cycled = vim.tbl_map(M.cycle_line, lines)
  if not vim.deep_equal(lines, cycled) then
    vim.api.nvim_buf_set_lines(0, first_line - 1, last_line, false, cycled)
  end
end

function M.cycle_cursor()
  local line = vim.fn.line('.')
  M.cycle(line, line)
end

function M.cycle_selection()
  local first_line, last_line = vim.fn.line('v'), vim.fn.line('.')
  if first_line > last_line then
    first_line, last_line = last_line, first_line
  end
  M.cycle(first_line, last_line)
  vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'n', false)
end

return M

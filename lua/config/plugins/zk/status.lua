local status_order = { 'seedling', 'budding', 'evergreen' }

-- zk cannot filter on frontmatter fields, so list notes by status with ripgrep.
local function zk_notes_by_status()
  require('fzf-lua').fzf_exec({ 'seedling', 'budding' }, {
    prompt = 'Status> ',
    actions = {
      ['default'] = function(selected)
        if not selected or #selected == 0 then
          return
        end
        require('fzf-lua').files({
          prompt = selected[1] .. '> ',
          cmd = 'rg -l --sortr modified -g "*.md" '
            .. vim.fn.shellescape('^status: ' .. selected[1] .. '\\s*$'),
        })
      end,
    },
  })
end

local function zk_promote_status()
  local last = math.min(vim.api.nvim_buf_line_count(0), 20)
  local lines = vim.api.nvim_buf_get_lines(0, 0, last, false)
  if lines[1] ~= '---' then
    vim.notify('zk: no frontmatter in this note', vim.log.levels.WARN)
    return
  end

  for index = 2, #lines do
    if lines[index] == '---' then
      break
    end
    local current = lines[index]:match('^status:%s*(%S+)')
    if current then
      local position = vim.fn.index(status_order, current) + 1
      local promoted = status_order[position + 1]
      if position == 0 or not promoted then
        vim.notify('zk: status is ' .. current .. ', nothing to promote', vim.log.levels.INFO)
        return
      end
      vim.api.nvim_buf_set_lines(0, index - 1, index, false, { 'status: ' .. promoted })
      vim.notify('zk: ' .. current .. ' -> ' .. promoted, vim.log.levels.INFO)
      return
    end
  end
  vim.notify('zk: no status field in this note', vim.log.levels.WARN)
end

vim.keymap.set(
  'n',
  '<leader>zs',
  zk_notes_by_status,
  { noremap = true, silent = true, desc = 'Notes by status' }
)
vim.keymap.set(
  'n',
  '<leader>zu',
  zk_promote_status,
  { noremap = true, silent = true, desc = 'Promote note status' }
)

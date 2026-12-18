local function zk_new_with_prompt(prompt, zk_opts)
  vim.ui.input({ prompt = prompt }, function(title)
    if not title or title == '' then
      return
    end

    local payload = vim.tbl_extend('force', { title = title }, zk_opts or {})
    require('zk.commands').get('ZkNew')(payload)
  end)
end

-- Pick a note shape from a list, then prompt for the title and create it.
local function zk_new_from_picker(picker_prompt, entries)
  local labels = {}
  local by_label = {}
  for _, entry in ipairs(entries) do
    table.insert(labels, entry.label)
    by_label[entry.label] = entry
  end

  require('fzf-lua').fzf_exec(labels, {
    prompt = picker_prompt,
    actions = {
      ['default'] = function(selected)
        local entry = selected and by_label[selected[1]]
        if entry then
          zk_new_with_prompt(entry.prompt, entry.zk_opts)
        end
      end,
    },
  })
end

local zettel_templates = {
  {
    label = 'Quick capture',
    prompt = 'Title: ',
    zk_opts = { dir = 'zettelkasten', group = 'zettelkasten', template = 'default.md' },
  },
  {
    label = 'How-to (steps, commands, cheat sheet)',
    prompt = 'How-to: ',
    zk_opts = { dir = 'zettelkasten', group = 'zettelkasten', template = 'how_to.md' },
  },
  {
    label = 'Reference (from a video, article or book)',
    prompt = 'Reference: ',
    zk_opts = { dir = 'zettelkasten', group = 'zettelkasten', template = 'reference.md' },
  },
}

vim.keymap.set('n', '<leader>zn', function()
  zk_new_from_picker('Zettel type> ', zettel_templates)
end, { noremap = true, silent = true, desc = 'New zettel (pick type)' })
vim.keymap.set(
  'n',
  '<leader>zd',
  "<Cmd>ZkNew { dir = 'daily-notes', template = 'daily.md' }<CR>",
  { desc = 'New daily note' }
)

-- Work log - pick the shape that fits, then create the note accordingly
local function work_entry(label, template, prompt)
  return { label = label, prompt = prompt, zk_opts = { dir = 'work', template = template } }
end

local work_log_templates = {
  work_entry('Investigation / bug fix', 'investigation.md', 'Investigation: '),
  work_entry('General work log', 'work_log.md', 'Work log: '),
  work_entry('Meeting notes', 'meeting_note.md', 'Meeting: '),
  work_entry('PR review', 'pr_review.md', 'PR review: '),
  work_entry('Follow-up', 'followup.md', 'Follow-up: '),
}

vim.keymap.set('n', '<leader>zw', function()
  zk_new_from_picker('Work log type> ', work_log_templates)
end, { noremap = true, silent = true, desc = 'New work log (pick type)' })
-- Problem/solution - distilled after solving a real problem
vim.keymap.set('n', '<leader>zP', function()
  zk_new_with_prompt('Problem: ', { dir = 'work', template = 'problem_solution.md' })
end, { desc = 'New problem/solution note' })
-- Evergreen - generalized reusable principle
vim.keymap.set('n', '<leader>ze', function()
  zk_new_with_prompt(
    'Evergreen: ',
    { dir = 'zettelkasten', group = 'evergreen', template = 'evergreen.md' }
  )
end, { desc = 'New evergreen note' })
-- Design note - architecture decisions and tradeoffs
vim.keymap.set('n', '<leader>zD', function()
  zk_new_with_prompt('Design: ', { dir = 'design', template = 'design_note.md' })
end, { desc = 'New design note' })
-- Weekly review
vim.keymap.set('n', '<leader>zR', function()
  zk_new_with_prompt('Review: ', { dir = 'reviews', template = 'weekly_review.md' })
end, { desc = 'New weekly review' })
-- Question note - explicit question to drive investigation
vim.keymap.set('n', '<leader>zq', function()
  zk_new_with_prompt('Question: ', { dir = 'questions', template = 'question_note.md' })
end, { desc = 'New question note' })
-- Map of Content - hub note linking a topic cluster
vim.keymap.set('n', '<leader>zm', function()
  zk_new_with_prompt('MOC: ', { dir = 'zettelkasten', template = 'moc.md' })
end, { desc = 'New MOC' })

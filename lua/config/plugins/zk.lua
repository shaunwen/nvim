require('zk').setup({
  picker = 'fzf_lua',

  lsp = {
    config = {
      cmd = { 'zk', 'lsp' },
      name = 'zk',
    },

    auto_attach = {
      enabled = true,
      filetypes = { 'markdown' },
    },
  },
})

local zk_lsp_group = vim.api.nvim_create_augroup('ZkLspKeymaps', { clear = true })
vim.api.nvim_create_autocmd('LspAttach', {
  group = zk_lsp_group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= 'zk' then
      return
    end

    local function follow_note_link()
      local params = vim.lsp.util.make_position_params(0, client.offset_encoding)

      vim.lsp.buf_request(args.buf, 'textDocument/definition', params, function(err, result)
        if err then
          vim.notify('zk: failed to resolve link', vim.log.levels.ERROR)
          return
        end

        if not result or vim.tbl_isempty(result) then
          vim.notify('zk: no note link found under cursor', vim.log.levels.INFO)
          return
        end

        local locations = vim.islist(result) and result or { result }
        local location = locations[1]
        if not location then
          vim.notify('zk: no note target found', vim.log.levels.INFO)
          return
        end

        vim.lsp.util.show_document(
          location,
          client.offset_encoding,
          { focus = true, reuse_win = true }
        )
      end)
    end

    local opts = { buffer = args.buf, noremap = true, silent = true, desc = 'Follow note link' }
    vim.keymap.set('n', 'gd', follow_note_link, opts)
    vim.keymap.set('n', '<CR>', follow_note_link, opts)
  end,
})

local function zk_new_with_prompt(prompt, zk_opts)
  vim.ui.input({ prompt = prompt }, function(title)
    if not title or title == '' then
      return
    end

    local payload = vim.tbl_extend('force', { title = title }, zk_opts or {})
    require('zk.commands').get('ZkNew')(payload)
  end)
end

-- =============================================
-- Note creation
-- =============================================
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
  "<Cmd>ZkNew { dir = 'DailyNotes', template = 'daily.md' }<CR>",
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

-- =============================================
-- Navigation & search
-- =============================================
vim.keymap.set(
  'n',
  '<leader>zO',
  '<Cmd>FzfLua blines query=^#<CR>',
  { desc = 'Outline of markdown headings' }
)
vim.keymap.set(
  'n',
  '<leader>zo',
  "<Cmd>ZkNotes { sort = { 'modified' } }<CR>",
  { desc = 'Open notes by modified' }
)
vim.keymap.set('n', '<leader>zt', '<Cmd>ZkTags<CR>', { desc = 'Browse tags' })
vim.keymap.set('n', '<leader>zi', '<Cmd>ZkInsertLink<CR>', { desc = 'Insert link to a note' })
local function any_word_pattern(words)
  local literal_words = vim.tbl_map(function(word)
    return vim.fn.escape(word, [[\]])
  end, words)
  return [[\V\c]] .. table.concat(literal_words, [[\|]])
end

local function jump_to_first_match(pattern)
  vim.fn.cursor(1, 1)
  vim.fn.search(pattern, 'cW')
end

-- Starts the preview at the first match and highlights every match.
local function match_previewer(pattern)
  local previewer = require('fzf-lua.previewer.builtin').buffer_or_file:extend()

  function previewer:new(o, opts, fzf_win)
    previewer.super.new(self, o, opts, fzf_win)
    setmetatable(self, previewer)
    return self
  end

  function previewer:set_cursor_hl()
    vim.api.nvim_win_call(self.win.preview_winid, function()
      vim.fn.clearmatches()
      jump_to_first_match(pattern)
      vim.fn.matchadd('Search', pattern)
      vim.cmd.normal({ 'zz', bang = true })
      self.orig_pos = vim.api.nvim_win_get_cursor(0)
    end)
  end

  return previewer
end

-- `notes` is a list of note paths or a shell command that prints them.
local function pick_notes_matching(pattern, notes, picker_opts)
  local fzf = require('fzf-lua')

  local function open_at_match(open)
    return function(selected, opts)
      open(selected, opts)
      vim.schedule(function()
        jump_to_first_match(pattern)
      end)
    end
  end

  fzf.fzf_exec(
    notes,
    vim.tbl_extend('error', picker_opts, {
      previewer = match_previewer(pattern),
      fzf_opts = { ['--multi'] = true, ['--tiebreak'] = 'index' },
      actions = {
        ['default'] = open_at_match(fzf.actions.file_edit),
        ['ctrl-s'] = open_at_match(fzf.actions.file_split),
        ['ctrl-v'] = open_at_match(fzf.actions.file_vsplit),
        ['ctrl-t'] = open_at_match(fzf.actions.file_tabedit),
      },
    })
  )
end

local full_text_operators = { AND = true, OR = true, NOT = true, ['|'] = true }

-- The words a zk full-text query asks for, without its operators and excluded words.
local function wanted_words(query)
  local words = {}
  local excluded = false
  for token in query:gsub('"', ' '):gmatch('%S+') do
    local word = token:gsub('^%^', ''):gsub('%*$', '')
    local skipped = excluded or full_text_operators[token] or vim.startswith(token, '-')
    if not skipped and word ~= '' then
      table.insert(words, word)
    end
    excluded = token == 'NOT'
  end
  return words
end

local function search_notes_by_content(query)
  local list_options = { select = { 'path', 'absPath' }, sort = { 'modified' }, match = { query } }
  require('zk.api').list(nil, list_options, function(err, notes)
    if err then
      vim.notify('zk search failed: ' .. tostring(err), vim.log.levels.ERROR)
      return
    end
    if vim.tbl_isempty(notes) then
      vim.notify('No notes match: ' .. query, vim.log.levels.INFO)
      return
    end

    local notebook_root = notes[1].absPath:sub(1, -#notes[1].path - 1)
    local paths = vim.tbl_map(function(note)
      return note.path
    end, notes)
    pick_notes_matching(any_word_pattern(wanted_words(query)), paths, {
      prompt = 'Notes matching ' .. query .. '> ',
      cwd = notebook_root,
    })
  end)
end

vim.keymap.set('n', '<leader>zf', function()
  vim.ui.input({ prompt = 'Search: ' }, function(query)
    if not query or query == '' then
      return
    end
    search_notes_by_content(query)
  end)
end, { desc = 'Search notes by content' })
vim.keymap.set('v', '<leader>zf', function()
  local selection =
    vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
  search_notes_by_content(table.concat(selection, ' '))
end, { desc = 'Search notes matching the selection' })

-- The words are matched literally, so they are escaped for ripgrep here.
local function and_search_notes(input)
  local words = vim.split(input, '%s+', { trimempty = true })
  local lookaheads = vim.tbl_map(function(word)
    return '(?=.*' .. word:gsub('%p', '\\%0') .. ')'
  end, words)
  local rg_cmd = 'rg -lPi --multiline ' .. vim.fn.shellescape('(?s)' .. table.concat(lookaheads))
  pick_notes_matching(any_word_pattern(words), rg_cmd, { prompt = 'AND> ' })
end

vim.keymap.set('n', '<leader>zF', function()
  vim.ui.input({ prompt = 'AND search (space-separated): ' }, function(input)
    if not input or input == '' then
      return
    end
    and_search_notes(input)
  end)
end, { desc = 'Grep notes containing ALL words' })

vim.keymap.set('n', '<leader>zb', '<Cmd>ZkBacklinks<CR>', { desc = 'Notes linking to this note' })
vim.keymap.set('n', '<leader>zl', '<Cmd>ZkLinks<CR>', { desc = 'Notes this note links to' })

-- =============================================
-- Maturity (status)
-- =============================================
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

-- =============================================
-- PARA tag search
-- =============================================
local function search_zk_tag(tag_prefix)
  local fzf = require('fzf-lua')
  local result = vim.system({ 'zk', 'list', '--format', 'json' }, { text = true }):wait()
  if result.code ~= 0 then
    vim.notify('zk search failed: ' .. (result.stderr or 'unknown error'), vim.log.levels.ERROR)
    return
  end

  local ok, notes = pcall(vim.json.decode, result.stdout)
  if not ok or type(notes) ~= 'table' then
    vim.notify('zk search failed: invalid JSON output', vim.log.levels.ERROR)
    return
  end

  local matches = {}
  local match_tags_by_path = {}
  for _, note in ipairs(notes) do
    for _, tag in ipairs(note.tags or {}) do
      if string.find(tag, tag_prefix, 1, true) then
        local path = note.absPath or note.path
        table.insert(matches, path)
        match_tags_by_path[path] = tag
        break
      end
    end
  end

  if vim.tbl_isempty(matches) then
    vim.notify('No notes found for tag fragment: ' .. tag_prefix, vim.log.levels.INFO)
    return
  end

  fzf.fzf_exec(matches, {
    actions = {
      ['default'] = function(selected, opts)
        if not selected or #selected == 0 then
          return
        end

        fzf.actions.file_edit(selected, opts)

        local selected_path = selected[#selected]
        local tag = match_tags_by_path[selected_path]
        if not tag then
          return
        end

        vim.schedule(function()
          vim.fn.cursor(1, 1)
          vim.fn.search([[\V]] .. vim.fn.escape(tag, [[\]]), 'cW')
        end)
      end,
      ['ctrl-q'] = {
        fn = fzf.actions.file_sel_to_qf,
        prefix = 'select-all',
      },
    },
    previewer = 'builtin',
    fzf_opts = {
      ['--multi'] = true,
    },
    winopts = { title = ' ZK PARA tag search: ' .. tag_prefix },
  })
end

local function prompt_search_zk_tag()
  vim.ui.input({ prompt = 'Tag fragment: ' }, function(tag_fragment)
    if not tag_fragment or tag_fragment == '' then
      return
    end
    search_zk_tag(tag_fragment)
  end)
end

vim.keymap.set('n', '<leader>zp', function()
  search_zk_tag('p/')
end, { desc = 'Search projects' })
vim.keymap.set('n', '<leader>za', function()
  search_zk_tag('a/')
end, { desc = 'Search areas' })
vim.keymap.set('n', '<leader>zr', function()
  search_zk_tag('r/')
end, { desc = 'Search resources' })
vim.keymap.set('n', '<leader>zx', function()
  search_zk_tag('x/')
end, { desc = 'Search archives' })
vim.keymap.set('n', '<leader>zk', prompt_search_zk_tag, { desc = 'Search zk tags' })

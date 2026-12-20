vim.keymap.set(
  'n',
  '<leader>zO',
  '<Cmd>FzfLua blines query=^#<CR>',
  { desc = 'Outline of markdown headings' }
)
-- zk's own `modified` sort is file mtime, which a git pull resets.
local function open_notes_by_recency()
  require('zk.api').list(nil, { select = { 'title', 'path', 'absPath' } }, function(err, notes)
    if err then
      vim.notify('zk list failed: ' .. tostring(err), vim.log.levels.ERROR)
      return
    end
    require('config.plugins.search').sort_by_recency(notes, function(note)
      return note.absPath
    end, notes[1] and vim.fs.dirname(notes[1].absPath))
    require('zk.ui').pick_notes(notes, { title = 'Zk Notes' }, function(selected)
      for _, note in ipairs(selected) do
        vim.cmd.edit(vim.fn.fnameescape(note.absPath))
      end
    end)
  end)
end

vim.keymap.set(
  'n',
  '<leader>zo',
  open_notes_by_recency,
  { desc = 'Open notes by last commit/modified' }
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

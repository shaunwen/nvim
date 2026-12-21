local M = {}

function M.existing_dirs(paths)
  return vim.tbl_filter(function(path)
    return vim.fn.isdirectory(vim.fn.expand(path)) == 1
  end, paths)
end

-- Sorts `items` newest first, in place; `path_of(item)` gives its absolute
-- path (default: the item itself). mtime is unreliable in a git repo, as a
-- pull, checkout or clone stamps every file it writes, so files without local
-- changes use their last commit date. Changed and untracked files, and files
-- outside a repo, use mtime.
function M.sort_by_recency(items, path_of, dir)
  path_of = path_of or function(item)
    return item
  end
  local function git(...)
    return vim.system({ 'git', '-c', 'core.quotePath=false', ... }, { cwd = dir, text = true })
  end
  -- Started together so they run in parallel.
  local root = git('rev-parse', '--show-toplevel')
  local status = git('status', '--porcelain', '-z', '--no-renames', '--untracked-files=all')
  local log = git('log', '-n', '2000', '--format=@%ct', '--name-only')
  root, status, log = root:wait(), status:wait(), log:wait()

  local dirty = {}
  for entry in (status.stdout or ''):gmatch('[^%z]+') do
    dirty[entry:sub(4)] = true
  end

  -- Newest commits first, so the first date seen for a path is its last
  -- commit. A clean file older than the 2000 commits read gets the oldest.
  local dates, oldest = {}, nil
  for line in (log.stdout or ''):gmatch('[^\n]+') do
    local date = line:match('^@(%d+)$')
    if date then
      oldest = tonumber(date)
    elseif not dates[line] then
      dates[line] = oldest
    end
  end

  local prefix = root.code == 0 and vim.trim(root.stdout) .. '/'
  local keys = {}
  for _, item in ipairs(items) do
    local path = path_of(item)
    local stat = vim.uv.fs_stat(path)
    local mtime = stat and stat.mtime.sec or 0
    local rel = prefix and vim.startswith(path, prefix) and path:sub(#prefix + 1)
    local committed = rel and not dirty[rel] and (dates[rel] or math.min(mtime, oldest or mtime))
    -- Files from the same commit keep their mtime order, then path order.
    keys[item] = { committed or mtime, mtime, path }
  end
  table.sort(items, function(a, b)
    local ka, kb = keys[a], keys[b]
    for i = 1, 2 do
      if ka[i] ~= kb[i] then
        return ka[i] > kb[i]
      end
    end
    return ka[3] < kb[3]
  end)
end

function M.fzf_files_by_modified_time_desc()
  local fzf = require('fzf-lua')
  local result = vim
    .system({ 'fd', '-0', '-t', 'f', '--absolute-path', '-E', '.git', '-E', '.jj', '.' })
    :wait()
  if result.code ~= 0 then
    vim.notify('fd failed: ' .. (result.stderr or 'unknown error'), vim.log.levels.ERROR)
    return
  end

  local files = vim.split(result.stdout, '\0', { plain = true, trimempty = true })
  M.sort_by_recency(files)

  local opts = require('fzf-lua.config').normalize_opts({ prompt = 'RecentFiles> ' }, 'files')
  local make_entry = require('fzf-lua.make_entry')
  fzf.fzf_exec(
    vim.tbl_map(function(path)
      return make_entry.file(path, opts)
    end, files),
    opts
  )
end

local function lspmark_sign_id_at_cursor(bufnr)
  local line = vim.api.nvim_win_get_cursor(0)[1]
  for _, placed in ipairs(vim.fn.sign_getplaced(bufnr, { group = 'lspmark' })) do
    for _, sign in ipairs(placed.signs) do
      if sign.lnum == line then
        return sign.id
      end
    end
  end
end

local function lspmark_find_mark(bufnr, sign_id)
  local bookmarks = require('lspmark.bookmarks')
  local file = require('lspmark.utils').standarize_path(vim.api.nvim_buf_get_name(bufnr))
  for kind, by_symbol in pairs(bookmarks.bookmarks[file] or {}) do
    local mark_lists = { by_symbol }
    if kind ~= bookmarks.plain_magic then
      mark_lists = {}
      for _, by_offset in pairs(by_symbol) do
        vim.list_extend(mark_lists, vim.tbl_values(by_offset))
      end
    end
    for _, marks in ipairs(mark_lists) do
      for _, mark in ipairs(marks) do
        if mark.id == sign_id then
          return mark
        end
      end
    end
  end
end

function M.lspmark_create_or_edit_comment()
  local bookmarks = require('lspmark.bookmarks')
  local bufnr = vim.api.nvim_get_current_buf()

  if not lspmark_sign_id_at_cursor(bufnr) then
    bookmarks.toggle_bookmark({ with_comment = true })
    return
  end

  if vim.bo[bufnr].modified then
    bookmarks.lsp_calibrate_bookmarks(bufnr, false, bookmarks.bookmark_file)
  end
  local sign_id = lspmark_sign_id_at_cursor(bufnr)
  local mark = sign_id and lspmark_find_mark(bufnr, sign_id)
  if not mark then
    vim.notify('Cannot find the bookmark under the cursor', vim.log.levels.WARN)
    return
  end

  -- lspmark's modify_comment saves before an async prompt (snacks.input) has answered.
  vim.ui.input({ prompt = 'Bookmark comment: ', default = mark.comment }, function(input)
    local current = input and lspmark_find_mark(bufnr, sign_id)
    if not current then
      return
    end
    current.comment = input
    bookmarks.save_bookmarks()
    bookmarks.display_bookmarks(bufnr)
  end)
end

local LSPMARK_COMMENT_MAX_WIDTH = 48

local function lspmark_single_line(text)
  return vim.trim((text or ''):gsub('%s+', ' '))
end

local function lspmark_entries()
  local bookmarks = require('lspmark.bookmarks')
  local symbol_kinds = vim.lsp.protocol.SymbolKind
  local rows = {}

  local function add(file, kind, kind_label, symbol, offset, lnum, col, mark)
    local relative_file = vim.fn.fnamemodify(file, ':.')
    table.insert(rows, {
      file = relative_file,
      lnum = lnum,
      location = string.format(
        '%s:%d:%d: %s | %s | %s',
        relative_file,
        lnum,
        math.max(col, 0) + 1,
        kind_label,
        symbol,
        lspmark_single_line(mark.text)
      ),
      comment = lspmark_single_line(mark.comment),
      target = { file = file, kind = kind, symbol = symbol, offset = offset, id = mark.id },
    })
  end

  for file, kinds in pairs(bookmarks.bookmarks) do
    for kind, by_symbol in pairs(kinds) do
      if kind == bookmarks.plain_magic then
        for _, mark in ipairs(by_symbol) do
          add(file, kind, kind, '-', nil, mark.line, mark.col, mark)
        end
      else
        local kind_label = symbol_kinds[tonumber(kind)] or 'Unknown'
        for symbol, by_offset in pairs(by_symbol) do
          for offset, marks in pairs(by_offset) do
            for _, mark in ipairs(marks) do
              add(
                file,
                kind,
                kind_label,
                symbol,
                offset,
                mark.range[1] + tonumber(offset) + 1,
                mark.range[3],
                mark
              )
            end
          end
        end
      end
    end
  end

  table.sort(rows, function(a, b)
    if a.file ~= b.file then
      return a.file < b.file
    end
    return a.lnum < b.lnum
  end)

  local comment_width = 0
  for _, row in ipairs(rows) do
    comment_width = math.max(comment_width, vim.fn.strdisplaywidth(row.comment))
  end
  comment_width = math.min(comment_width, LSPMARK_COMMENT_MAX_WIDTH)

  local entries, marks_by_entry = {}, {}
  for _, row in ipairs(rows) do
    local padding = math.max(comment_width - vim.fn.strdisplaywidth(row.comment), 0)
    local entry = row.location .. '\t' .. row.comment .. string.rep(' ', padding)
    table.insert(entries, entry)
    marks_by_entry[entry] = row.target
  end
  return entries, marks_by_entry
end

local function lspmark_delete(target)
  local bookmarks = require('lspmark.bookmarks')
  local utils = require('lspmark.utils')
  local kinds = bookmarks.bookmarks[target.file] or {}
  local marks = kinds[target.kind]
  if marks and target.kind ~= bookmarks.plain_magic then
    marks = (marks[target.symbol] or {})[tostring(target.offset)]
  end

  for index, mark in ipairs(marks or {}) do
    if mark.id == target.id then
      table.remove(marks, index)
      utils.clear_empty_tables(bookmarks.bookmarks)
      bookmarks.save_bookmarks()
      for _, bufnr in ipairs(utils.get_buffers_for_file(target.file)) do
        bookmarks.display_bookmarks(bufnr)
      end
      return true
    end
  end
  return false
end

function M.lspmark_list_bookmarks()
  local fzf = require('fzf-lua')
  local bookmarks = require('lspmark.bookmarks')
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].modified then
    bookmarks.lsp_calibrate_bookmarks(bufnr, false, bookmarks.bookmark_file)
  end

  local marks_by_entry = {}
  local function contents(fzf_cb)
    local entries
    entries, marks_by_entry = lspmark_entries()
    for _, entry in ipairs(entries) do
      fzf_cb(entry)
    end
    fzf_cb()
  end

  fzf.fzf_exec(contents, {
    prompt = 'Bookmarks> ',
    header = '  enter: jump  ctrl-x: delete',
    previewer = 'builtin',
    fzf_opts = {
      ['--no-multi'] = true,
      ['--delimiter'] = '\t',
      ['--with-nth'] = '{2} │ {1}',
    },
    actions = vim.tbl_extend('force', fzf.defaults.actions.files, {
      ['ctrl-x'] = {
        fn = function(selected)
          local target = selected[1] and marks_by_entry[selected[1]]
          if not target or not lspmark_delete(target) then
            vim.notify('Cannot find the selected bookmark', vim.log.levels.WARN)
          end
        end,
        reload = true,
      },
    }),
  })
end

function M.switch_git_worktree()
  local fzf = require('fzf-lua')
  local result = vim.system({ 'git', 'worktree', 'list', '--porcelain' }, { text = true }):wait()

  if result.code ~= 0 then
    vim.notify(
      'git worktree list failed: ' .. (result.stderr or 'unknown error'),
      vim.log.levels.ERROR
    )
    return
  end

  local current_cwd = vim.fn.systemlist({ 'git', 'rev-parse', '--show-toplevel' })[1]
  local entries = {}
  local worktree, branch

  local function flush_entry()
    if not worktree then
      return
    end

    local label = string.format(
      '%s %s (%s)',
      worktree == current_cwd and '*' or ' ',
      vim.fn.fnamemodify(worktree, ':t'),
      branch or 'HEAD'
    )
    table.insert(entries, worktree .. '\t' .. label)
  end

  for _, line in ipairs(vim.split(result.stdout or '', '\n', { plain = true })) do
    if vim.startswith(line, 'worktree ') then
      flush_entry()
      worktree = line:sub(#'worktree ' + 1)
      branch = nil
    elseif vim.startswith(line, 'branch ') then
      branch = line:gsub('^branch refs/heads/', '')
    elseif line == 'detached' then
      branch = 'detached'
    elseif line == '' then
      flush_entry()
      worktree = nil
      branch = nil
    end
  end
  flush_entry()

  fzf.fzf_exec(entries, {
    prompt = 'Worktrees> ',
    header = '  enter: switch  ctrl-x: delete',
    fzf_opts = {
      ['--delimiter'] = '\t',
      ['--with-nth'] = '2..',
      ['--no-multi'] = true,
    },
    preview = function(args)
      local cwd = args[1] and args[1]:match('^[^\t]+')
      if not cwd then
        return 'No worktree selected'
      end

      local status = vim
        .system({ 'git', '-C', cwd, '-c', 'color.status=always', 'status', '-s' }, { text = true })
        :wait()
      local log = vim
        .system({
          'git',
          '-C',
          cwd,
          'log',
          '--color',
          '--pretty=format:%C(yellow)%h%Creset %Cgreen(%cr)%Creset %s %C(blue)<%an>%Creset',
          '-n',
          '50',
        }, { text = true })
        :wait()

      local parts = {}
      if status.stdout and status.stdout ~= '' then
        table.insert(parts, status.stdout)
      end
      if log.stdout and log.stdout ~= '' then
        if #parts > 0 then
          table.insert(parts, '')
        end
        table.insert(parts, log.stdout)
      end
      return #parts > 0 and table.concat(parts, '\n') or ('No preview available for ' .. cwd)
    end,
    actions = {
      ['ctrl-x'] = function(selected)
        local cwd = selected[1] and selected[1]:match('^[^\t]+')
        if not cwd then
          return
        end

        if vim.fs.normalize(cwd) == vim.fs.normalize(current_cwd) then
          vim.notify("Cannot delete current worktree '" .. cwd .. "'", vim.log.levels.WARN)
          return
        end

        if vim.fn.confirm('Delete worktree ' .. cwd .. '?', '&Yes\n&No') ~= 1 then
          return
        end

        local del = vim.system({ 'git', 'worktree', 'remove', cwd }, { text = true }):wait()
        if del.code ~= 0 then
          vim.notify(
            'git worktree remove failed: ' .. (del.stderr or del.stdout or 'unknown error'),
            vim.log.levels.ERROR
          )
          return
        end

        vim.notify("Deleted worktree '" .. cwd .. "'", vim.log.levels.INFO)
        vim.schedule(M.switch_git_worktree)
      end,
      ['enter'] = function(selected)
        local cwd = selected[1] and selected[1]:match('^[^\t]+')
        if not cwd then
          return
        end

        vim.schedule(function()
          local current_buf = vim.api.nvim_get_current_buf()
          local modified = {}

          for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_is_loaded(bufnr) then
              local name = vim.api.nvim_buf_get_name(bufnr)
              if vim.bo[bufnr].buftype == '' and name ~= '' and vim.bo[bufnr].modified then
                table.insert(modified, vim.fn.fnamemodify(name, ':~:.'))
              end
            end
          end

          if #modified > 0 then
            vim.notify(
              'Save or close modified buffers before switching worktrees:\n'
                .. table.concat(modified, '\n'),
              vim.log.levels.WARN
            )
            return
          end

          vim.cmd('cd ' .. vim.fn.fnameescape(cwd))

          for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
            if bufnr ~= current_buf and vim.api.nvim_buf_is_valid(bufnr) then
              local name = vim.api.nvim_buf_get_name(bufnr)
              if vim.bo[bufnr].buftype == '' and name ~= '' then
                pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
              end
            end
          end

          local ok, lualine = pcall(require, 'lualine')
          if ok then
            lualine.refresh()
          end

          M.fzf_files_by_modified_time_desc()
        end)
      end,
    },
  })
end

return M

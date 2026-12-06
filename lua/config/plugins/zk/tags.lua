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

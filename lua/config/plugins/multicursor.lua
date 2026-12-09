local mc = require('multicursor-nvim')
mc.setup()

local set = vim.keymap.set

set({ 'n', 'x' }, '<C-n>', function()
  mc.matchAddCursor(1)
end, { desc = 'Multicursor: add next match' })
set({ 'n', 'x' }, '<C-S-j>', function()
  mc.lineAddCursor(1)
end, { desc = 'Multicursor: add cursor below' })
set({ 'n', 'x' }, '<C-S-k>', function()
  mc.lineAddCursor(-1)
end, { desc = 'Multicursor: add cursor above' })
set({ 'n', 'x' }, '\\\\A', mc.matchAllAddCursors, { desc = 'Multicursor: add all matches' })
set({ 'n', 'x' }, '\\\\a', mc.alignCursors, { desc = 'Multicursor: align cursors' })
set('n', '\\\\gv', mc.restoreCursors, { desc = 'Multicursor: restore cursors' })

set('n', '<C-LeftMouse>', mc.handleMouse)
set('n', '<C-LeftDrag>', mc.handleMouseDrag)
set('n', '<C-LeftRelease>', mc.handleMouseRelease)

mc.addKeymapLayer(function(layer_set)
  layer_set({ 'n', 'x' }, 'q', function()
    mc.matchSkipCursor(1)
  end)
  layer_set({ 'n', 'x' }, 'Q', mc.deleteCursor)
  layer_set({ 'n', 'x' }, '<Down>', function()
    mc.lineAddCursor(1)
  end)
  layer_set({ 'n', 'x' }, '<Up>', function()
    mc.lineAddCursor(-1)
  end)
  layer_set({ 'n', 'x' }, '<Left>', mc.prevCursor)
  layer_set({ 'n', 'x' }, '<Right>', mc.nextCursor)
  layer_set('n', '<Esc>', function()
    if not mc.cursorsEnabled() then
      mc.enableCursors()
    else
      mc.clearCursors()
    end
  end)
end)

local image_formats = {
  'png',
  'jpg',
  'jpeg',
  'gif',
  'bmp',
  'webp',
  'tiff',
  'heic',
  'avif',
  'mp4',
  'mov',
  'avi',
  'mkv',
  'webm',
  'pdf',
  'icns',
  'svg',
}

-- Snacks only knows kitty, ghostty, wezterm, tmux and zellij, so Rio is treated
-- as image-incapable and previews fall back to chafa.
--
-- Placeholders, not direct placement: a direct placement stays painted at the
-- grid position it was made at until an explicit delete, so images from
-- previously viewed files pile up. Placeholder cells die with Neovim's redraw.
-- Needs Rio >= 0.5.27 (rio#1891).
table.insert(require('snacks.image.terminal').envs(), 1, {
  name = 'rio',
  terminal = 'rio',
  env = { TERM_PROGRAM = 'rio', TERM = 'rio' },
  supported = true,
  placeholders = true,
})

-- Homebrew's ImageMagick cannot render SVG text, so magick/delegates.xml hands
-- SVGs to rsvg-convert. ImageMagick still loads its default delegates as well.
if vim.fn.executable('rsvg-convert') == 1 and not vim.env.MAGICK_CONFIGURE_PATH then
  vim.env.MAGICK_CONFIGURE_PATH = vim.fn.stdpath('config') .. '/magick'
end

local indent_colors = {
  SnacksIndentRed = '#E06C75',
  SnacksIndentYellow = '#E5C07B',
  SnacksIndentBlue = '#61AFEF',
  SnacksIndentOrange = '#D19A66',
  SnacksIndentGreen = '#98C379',
  SnacksIndentViolet = '#C678DD',
  SnacksIndentCyan = '#56B6C2',
}

local function set_indent_highlights()
  for group, fg in pairs(indent_colors) do
    vim.api.nvim_set_hl(0, group, { fg = fg })
  end
end

set_indent_highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('SnacksIndentColors', { clear = true }),
  callback = set_indent_highlights,
})

require('snacks').setup({
  bigfile = { enabled = true },
  indent = {
    indent = {
      char = '┊',
      hl = {
        'SnacksIndentRed',
        'SnacksIndentYellow',
        'SnacksIndentBlue',
        'SnacksIndentOrange',
        'SnacksIndentGreen',
        'SnacksIndentViolet',
        'SnacksIndentCyan',
      },
    },
    scope = { char = '┊' },
    animate = { enabled = false },
  },
  image = {
    enabled = true,
    formats = image_formats,
  },
  input = { enabled = true },
  notifier = { enabled = true },
})

-- Snacks hides an image when its buffer leaves the window but never shows it
-- again. fzf-lua reuses preview buffers, so going back to an image was blank.
-- Inline images are skipped: Snacks hides and shows those itself.
local placement = require('snacks.image.placement')
local update_placement = placement.update
function placement:update()
  if self.hidden and not self.opts.inline and self:ready() and #self:wins() > 0 then
    self.hidden = false
  end
  return update_placement(self)
end

-- Ask the terminal for its name early and without blocking, so the answer is
-- already cached when a lazy-loaded fzf-lua picks its image previewer.
vim.api.nvim_create_autocmd('UIEnter', {
  group = vim.api.nvim_create_augroup('SnacksImageDetect', { clear = true }),
  once = true,
  callback = function()
    require('snacks.image.terminal').detect(function() end)
  end,
})

vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('SnacksRenameMiniFiles', { clear = true }),
  pattern = { 'MiniFilesActionRename', 'MiniFilesActionMove' },
  callback = function(event)
    Snacks.rename.on_rename_file(event.data.from, event.data.to)
  end,
})

vim.keymap.set('n', '<leader>N', function()
  Snacks.notifier.show_history()
end, { desc = 'Notification history' })

local function path_devicon(ctx)
  if ctx.source_name ~= 'Path' then
    return nil
  end
  return require('nvim-web-devicons').get_icon(ctx.label)
end

require('blink.cmp').setup({
  fuzzy = { implementation = 'rust' },
  signature = {
    enabled = true,
    window = { border = 'rounded' },
  },
  keymap = {
    preset = 'enter',
    ['<C-y>'] = { 'accept' },
  },
  cmdline = {
    keymap = { preset = 'cmdline' },
    completion = {
      menu = {
        draw = {
          columns = { { 'kind_icon' }, { 'label', 'label_description', gap = 1 } },
        },
      },
    },
  },
  snippets = {
    preset = 'luasnip',
    active = function(filter)
      return require('luasnip').locally_jumpable(filter and filter.direction or 1)
    end,
  },
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
      window = { border = 'rounded' },
    },
    menu = {
      border = 'rounded',
      draw = {
        columns = { { 'kind_icon' }, { 'source_name', 'label', 'label_description', gap = 1 } },
        components = {
          kind_icon = {
            text = function(ctx)
              local dev_icon = path_devicon(ctx)
              return (dev_icon or ctx.kind_icon) .. ctx.icon_gap
            end,
            highlight = function(ctx)
              local dev_icon, dev_hl = path_devicon(ctx)
              return dev_icon and dev_hl or ctx.kind_hl
            end,
          },
          source_name = {
            text = function(ctx)
              local source_labels = {
                snippets = '[Snippet]',
                lsp = '[LSP]',
                buffer = '[Buffer]',
                path = '[Path]',
              }
              return source_labels[ctx.source_name:lower()] or ctx.source_name
            end,
          },
        },
      },
    },
  },
  appearance = {
    use_nvim_cmp_as_default = true,
    nerd_font_variant = 'mono',
  },
  sources = {
    default = { 'lazydev', 'lsp', 'snippets', 'buffer', 'path' },
    per_filetype = {
      sql = { inherit_defaults = true, 'dadbod' },
      mysql = { inherit_defaults = true, 'dadbod' },
      plsql = { inherit_defaults = true, 'dadbod' },
    },
    providers = {
      snippets = {
        opts = {
          use_label_description = true,
        },
        -- snippets that name themselves (e.g. repo snippets, whose trigger
        -- carries a project prefix) show the name, but still match on the trigger
        transform_items = function(_, items)
          local luasnip = require('luasnip')
          for _, item in ipairs(items) do
            local snip = item.data.snip_id and luasnip.get_id_snippet(item.data.snip_id)
            if snip and snip.name and snip.name ~= item.label then
              item.filterText = item.filterText or item.insertText or item.label
              item.label = snip.name
            end
          end
          return items
        end,
      },
      buffer = {
        opts = {
          -- only real file buffers: scratch buffers (blink's own menu and
          -- documentation windows included) would otherwise be indexed as words
          get_bufnrs = function()
            return vim.tbl_filter(function(bufnr)
              return vim.bo[bufnr].buftype == '' and vim.api.nvim_buf_is_loaded(bufnr)
            end, vim.api.nvim_list_bufs())
          end,
        },
      },
      path = {
        opts = {
          show_hidden_files_by_default = true,
        },
      },
      lazydev = {
        name = 'LazyDev',
        module = 'lazydev.integrations.blink',
        score_offset = 100,
      },
      dadbod = {
        name = 'Dadbod',
        module = 'vim_dadbod_completion.blink',
      },
    },
  },
})

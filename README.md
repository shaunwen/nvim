# Neovim Configuration

Personal Neovim setup built around `lazy.nvim` with plugin specs grouped by domain and plugin configuration isolated from startup.

## Goals

- Keep startup work small and predictable.
- Make plugin ownership obvious.
- Keep plugin-specific keymaps and lazy-loading triggers close to the plugin spec.
- Make the config easy to extend without growing one large `plugins.lua`.

## Requirements

### Image previews

Install these before previewing images in `fzf-lua` or notes. Neovim starts without them, but
previews fail with `Image Conversion Failed`:

```sh
brew install imagemagick librsvg
```

| Package | Needed for |
| --- | --- |
| `imagemagick` | reading image sizes, and converting JPG, WebP, GIF and other formats to PNG |
| `librsvg` | SVG files; Homebrew's `imagemagick` cannot render SVG text on its own |
| `ghostscript` (optional) | PDF previews |
| `ffmpeg` (optional) | video previews |
| `chafa` (optional) | text-art previews in terminals that cannot show real images |

Real images need a terminal with Kitty graphics support: Kitty, Ghostty, WezTerm, or Rio 0.5.27
or later. Restart Neovim after installing, because Snacks remembers which commands were missing.

`magick/delegates.xml` tells ImageMagick to render SVGs with `rsvg-convert` from `librsvg`.
`lua/config/plugins/snacks.lua` points `MAGICK_CONFIGURE_PATH` at that folder.

PlantUML and Markdown previews have their own requirements; see
[PlantUML preview](#plantuml-preview) and [Markdown preview](#markdown-preview).

## Structure

```text
.
|-- init.lua
|-- lua
|   |-- config
|   |   |-- autocmds.lua
|   |   |-- keymaps.lua
|   |   |-- lazy.lua
|   |   |-- options.lua
|   |   `-- plugins
|   `-- plugins
|       |-- coding.lua
|       |-- completion.lua
|       |-- debug.lua
|       |-- editor.lua
|       |-- git.lua
|       |-- lsp.lua
|       |-- notes.lua
|       |-- search.lua
|       |-- terminal.lua
|       |-- ui.lua
|       `-- lang
|-- magick
|   `-- delegates.xml
`-- snippets
    |-- all.lua
    |-- go.lua
    |-- javascript.lua
    |-- lua.lua
    |-- markdown.lua
    |-- plantuml.lua
    |-- python.lua
    |-- sh.lua
    `-- yaml.lua
```

### Startup flow

`init.lua` only loads four modules:

1. `config.options`
2. `config.lazy`
3. `config.keymaps`
4. `config.autocmds`

That keeps bootstrap logic small and prevents plugin config from being eagerly required during startup.

## How plugins are organized

### `lua/plugins/*.lua`

These files define plugin specs for `lazy.nvim`.

Each spec is responsible for:

- declaring the plugin
- defining lazy-loading triggers such as `keys`, `cmd`, `ft`, and `event`
- pointing to its config module when needed

Grouped files currently include:

- `ui.lua`: colorscheme, statusline, indent guides, icons, UI helpers
- `search.lua`: `fzf-lua`, bookmarks, Flash, project switching
- `lsp.lua`: LSP, Mason, LazyDev, Lspsaga
- `completion.lua`: Blink, LuaSnip
- `coding.lua`: Treesitter, Autopairs, Refactoring, Conform, Dadbod
- `debug.lua`: `nvim-dap` and related debug UI
- `terminal.lua`: Toggleterm
- `notes.lua`: markdown, zk, markmap, note-related helpers
- `git.lua`: Fugitive, Gitsigns, related Git tooling
- `lang/rust.lua`: Rust-specific setup

`lazy.nvim` does not import subfolders on its own, so `lua/config/lazy.lua` imports
`plugins.lang` next to `plugins`. A new subfolder needs its own import line.

### `lua/config/plugins/*.lua`

These files contain plugin setup logic only.

They should not be loaded directly from `init.lua`.
They are loaded by the owning plugin spec when the plugin itself is loaded.

A plugin whose config covers several features uses a folder instead of one file. `zk/` has
`init.lua` for the setup, plus `create.lua`, `search.lua`, `status.lua` and `tags.lua`.

## Language servers and debug adapters

Server settings live in `lua/config/plugins/mason-lspconfig.lua` and use the built-in
`vim.lsp.config()`. `mason-lspconfig` enables every server installed through Mason, so
adding a server is `:MasonInstall <name>` plus an optional `vim.lsp.config('<name>', {...})`
block. Buffer keymaps that need a language server are set in the `LspAttach` autocommand in
the same file.

Rust is handled by `rustaceanvim`, which starts the `rust-analyzer` found on `PATH`.

JavaScript and TypeScript debugging needs the adapter from Mason:

```vim
:MasonInstall js-debug-adapter
```

## Current navigation model

- File browsing: `mini.files`
- Search and picker workflows: `fzf-lua`
- `nvim-tree` is intentionally removed

The intent is:

- use `fzf-lua` for search, pickers and navigation
- use `mini.files` for directory and file browsing

## Snacks

`snacks.nvim` loads at startup instead of lazily, because its big-file detection has to be
registered before the first file is read. Enabled modules:

| Module | What it does |
| --- | --- |
| `bigfile` | files over 1.5 MB, or with an average line length over 1000, open without treesitter and language servers |
| `image` | image, video and PDF previews; see [Requirements](#image-previews) |
| `input` | floating prompt for `vim.ui.input` |
| `notifier` | `vim.notify` popups, with the history on `<leader>N` |
| `rename` | renaming or moving a file in `mini.files` asks the language server to update imports |

After a rename the import edits sit in unsaved buffers, so finish with `:wa`.

## Core design rules

- Keep `config/keymaps.lua` for editor-level keymaps only.
- Put plugin-owned mappings in the relevant plugin spec.
- Prefer `opts` for simple plugin setup.
- Use `config = function()` only when the plugin needs real custom logic.
- Use `init = function()` for globals that must exist before the plugin loads.
- Avoid top-level `require(...)` calls that pull plugin config into startup.

## Snippets

LuaSnip is configured in `lua/config/plugins/luasnip.lua` and exposed through Blink's
`snippets` source, so snippets are fuzzy-matched in the completion menu alongside LSP results.

### File convention

Snippets live in `snippets/`, loaded by the `from_lua` loader.

**The filename is the filetype.** `snippets/go.lua` provides Go snippets; `snippets/all.lua`
provides snippets for every buffer. Each file returns a flat list:

```lua
-- snippets/go.lua
return {
  snip('typei', { ... }),
  snip('types', { ... }),
}
```

Files that build their list incrementally end with `return snippets, autosnippets`.

A file returning a table **keyed by filetype** is silently ignored - the loader passes the
returned value straight to `ls.add_snippets(<filename>, ...)`, which iterates with `ipairs`,
and a table with only string keys has no array part. No error is raised; the snippets simply
never register.

### Keymaps

| Key | Action |
| --- | --- |
| `<Tab>` | expand snippet, jump to next placeholder, or insert a tab |
| `<S-Tab>` | jump to previous placeholder |
| `<C-l>` | cycle the current choice node |
| `<Leader><CR>` | `:LuaSnipEdit` - open a snippet file |

### Project-root snippets

`snippets/all.lua` generates one snippet per repository found in the project roots named by
the `PROJECT_ROOTS` environment variable. It is a PATH-like list whose entries optionally
carry the trigger prefix for the repos in that root:

```sh
export PROJECT_ROOTS="wk=$HOME/workspace/projects/work-repos:rs=$HOME/repos/rust"
```

Both `~` and `$VAR` forms are expanded. An entry with no `prefix=` falls back to `pj`.
Nonexistent directories are skipped silently, so a stale entry means fewer snippets rather
than a startup error.

This yields:

- `<prefix><repo-name>` for every repository, inserting the bare repo name. Blink fuzzy-matches
  the trigger, so `wkapi` reaches `myorg-api`, and the `wk` prefix is stripped on
  accept.
- `pjp` for the root paths themselves. With several roots it expands to the first and `<C-l>`
  cycles through the rest.

Roots are scanned once when snippets load, so a newly cloned repository needs a Neovim restart.

### Where to define `PROJECT_ROOTS`

Define it in `~/.zshenv`, **not** `~/.zshrc`, and keep exactly one copy.

zsh sources `.zshrc` only for interactive shells. Neovide on macOS resolves its environment by
spawning a login, non-interactive shell, which reads `.zshenv` and `.zprofile` but skips
`.zshrc`. Terminal shells read `.zshenv` as well, so a single definition there covers both:

| Defined in | Terminal Neovim | Neovide (GUI) |
| --- | --- | --- |
| `.zshrc` | works | **not set** |
| `.zshenv` | works | works |

## PlantUML preview

Open a saved `.puml` file and press `<Leader>pp` (Space, p, p) to save changes and
open the dedicated SVG viewer in your browser. Scroll to zoom, drag to pan, and
double-click to fit the diagram. Saving the file refreshes the preview.
`<Leader>ps` stops automatic updates without closing the browser tab.

The viewer requires Java and Graphviz. It uses the Homebrew PlantUML JAR at
`/opt/homebrew/opt/plantuml/libexec/plantuml.jar` when available, otherwise the
plugin's bundled JAR. Rendering is local. Only one selected buffer is previewed
at a time; press `<Leader>pp` in another file to switch.

In a Markdown note, put the cursor inside a ` ```plantuml ` (or ` ```puml `) block and
press `<Leader>pp` to preview that diagram. Saving the note re-renders the block under
the cursor, so moving into another block and saving switches the preview to it. The
block is copied to `stdpath('cache')/plantuml-block/<note>.puml` and rendered from
there, with relative `!include` paths resolved against the note's folder. The logic
lives in `lua/config/plugins/plantuml-previewer.lua`.

`scripts/plantuml-java` forwards the plugin's Java arguments and adds
`--ignore-startuml-filename`, so named `@startuml ...` lines work without editing
the diagram. This requires a PlantUML version supporting that option (the local
Homebrew version does). Keep the launcher executable.

## Markdown preview

`<Leader>mv` opens the current note in [Vivify](https://github.com/jannis-baum/vivify), which
updates as you type and follows wiki links. Vivify renders Mermaid itself. For PlantUML, the key
first starts a local `plantuml -picoweb` server on `127.0.0.1:18080`
(`lua/config/plugins/plantuml-server.lua`), and a script in the Vivify config swaps every code
block that starts with `@start` for an SVG from that server. Rendering stays on this machine.
Neovim stops the server on exit if it started it.

The Vivify side (stylesheet and script) lives in the `vivify` package of the
[dotfiles](https://github.com/shaunwen/dotfiles) repo. Blocks without an `@start` line stay as
code, and `!include` paths resolve against the server, not the note's folder; use `<Leader>pp`
for those.

## Profiling

Useful commands:

```sh
nvim --headless --startuptime /tmp/nvim-startup.log +qa
tail -n 40 /tmp/nvim-startup.log
```

Inside Neovim:

```vim
:Lazy
:Lazy profile
```

## Customization guide

### Add a new plugin

1. Choose the appropriate file under `lua/plugins/`.
2. Add the plugin spec with its lazy-loading trigger.
3. If the plugin needs configuration, add a module under `lua/config/plugins/`.
4. Reference that module from the plugin spec.

### Add a new language-specific plugin

Put it under `lua/plugins/lang/` when it is specific to one language or ecosystem.

### Add a snippet

Add it to `snippets/<filetype>.lua`, creating the file if it does not exist. Return a flat list;
see [Snippets](#snippets) for the shape the loader expects.

### Add a project root

Append a `prefix=dir` entry to `PROJECT_ROOTS` in `~/.zshenv`, then **start a new shell** and
restart Neovim from it.

### Add a new plugin keymap

Prefer adding it to the plugin spec using `keys = { ... }` so the keymap also acts as a lazy-loading trigger.

## Notes

- Local snippets live under `snippets/`; see [Snippets](#snippets).
- `lazy-lock.json` tracks plugin versions managed by `lazy.nvim`.

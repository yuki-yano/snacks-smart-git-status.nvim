# snacks-smart-git-status.nvim

Extend the Snacks `git_status` picker with Git‑focused defaults, painless keymaps, and a tiny API for custom actions. This plugin ships the stage/reset/commit actions, delta‑powered previews, and dual highlights for staged vs working tree state out of the box.

## Features

- Built-in actions that execute plain `git add`, `git restore --staged`, and `git commit`
- Default keymaps (`<C-a>`, `<C-r>`, `<C-c>`, `<Tab>`, `<S-Tab>`) applied to both the picker input and list windows only when they are not already mapped
- Flexible `custom_actions` array where each entry can run arbitrary Lua, show its own preview, or call the built-in Git helpers
- Optional delta preview: when `delta` is available, the picker’s diff view is replaced with delta output
- Optional dual highlights that color the staged/work tree characters independently, matching the author’s dotfiles setup

## Requirements

- Neovim ≥ 0.9
- [folke/snacks.nvim](https://github.com/folke/snacks.nvim) ≥ 0.5
- [dandavison/delta](https://github.com/dandavison/delta) (only if you want the delta preview)

## Installation (lazy.nvim)

```lua
return {
  {
    'folke/snacks.nvim',
    opts = function(_, snacks_opts)
      require('snacks_smart_git_status').setup({
        git = { enable_delta = true },
        custom_actions = {
          {
            id = 'open_in_tab',
            label = 'Open in tab',
            handler = function(ctx)
              for _, item in ipairs(ctx.items) do
                vim.cmd('tabnew ' .. vim.fn.fnameescape(item.file))
              end
            end,
          },
        },
      }, snacks_opts)
    end,
  },
}
```

If you prefer a plug-and-play setup, `require('snacks_smart_git_status').spec(opts)` returns a Snacks spec that calls `setup` for you. Pick either the manual `setup` approach shown above **or** add `spec()` to your plugin list—using both at once would register Snacks twice.

## Configuration reference

```lua
{
  git_status = {
    keymaps = {
      input = {
        ['<Tab>'] = { 'select_and_next', mode = { 'n', 'i' } },
        ['<S-Tab>'] = { 'select_and_prev', mode = { 'n', 'i' } },
        ['<C-a>'] = { 'git_stage_selected', mode = { 'n', 'i' }, nowait = true },
        ['<C-r>'] = { 'git_reset_selected', mode = { 'n', 'i' }, nowait = true },
        ['<C-c>'] = { 'git_commit_selected', mode = { 'n', 'i' }, nowait = true },
      },
      list = {
        ['<Tab>'] = { 'select_and_next', mode = { 'n', 'x' } },
        ['<S-Tab>'] = { 'select_and_prev', mode = { 'n', 'x' } },
        ['<C-a>'] = { 'git_stage_selected', mode = { 'n' }, nowait = true },
        ['<C-r>'] = { 'git_reset_selected', mode = { 'n' }, nowait = true },
        ['<C-c>'] = { 'git_commit_selected', mode = { 'n' }, nowait = true },
      },
    },
  },
  actions = {
    stage = { enabled = true },
    reset = { enabled = true },
    git_commit = { enabled = true },
  },
  custom_actions = {},
  git = {
    enable_delta = true,
    delta_theme = nil, -- falls back to `git config --get delta.syntax-theme`
  },
  highlights = {
    dual_status = true,
    groups = {
      stage = {
        A = 'SnacksPickerGitStatusAdded',
        M = 'SnacksPickerGitStatusStaged',
        -- ...
      },
      work = {
        M = 'SnacksPickerGitStatusModified',
        -- ...
      },
    },
  },
}
```

### custom_actions array

Each entry `{ id, label, handler, preview }` is turned into a Snacks action named `git_status_custom_<id>`. The handler receives a `ctx` table:

```lua
ctx = {
  picker = <Snacks picker>,
  items = { { file = 'src/main.lua', cwd = '/repo', status = ' M' }, ... },
  summary = ' M src/main.lua\n',
  cwd = '/repo',
  close_picker = function() ... end,
  refresh_picker = function() ... end,
  run_builtin = function(name) ... end, -- 'stage' | 'reset' | 'git_commit'
}
```

Use `ctx:run_builtin('stage')` (or `reset` / `git_commit`) when you want to reuse the provided Git logic inside a custom action.

## Delta preview

When `git.enable_delta = true` and `delta` exists on `$PATH`, the plugin sets the picker’s diff previewer to delta. If `git.delta_theme` is missing, `git config --get delta.syntax-theme` is queried; otherwise the provided value is passed as `--syntax-theme`.

## Dual highlights

`highlights.dual_status = true` wraps `snacks.picker.format.git_status` so the staged and working tree characters use different highlight groups. Hook a `ColorScheme` autocmd to reapply `vim.api.nvim_set_hl` if your colors change dynamically.

## Troubleshooting

- Missing `git` or `delta` automatically falls back to Snacks defaults and emits a `vim.notify` warning.
- Disable any built-in action by setting `actions.stage.enabled = false` (same for `reset`, `git_commit`).
- Keys are only added when Snacks has no mapping for that slot, so user-defined mappings always win.

## License

MIT © 2025 Yuki Yano

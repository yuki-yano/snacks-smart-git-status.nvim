local M = {}

local function ensure_git_status(overrides)
  overrides.picker = overrides.picker or {}
  overrides.picker.sources = overrides.picker.sources or {}
  local source = overrides.picker.sources.git_status or {}
  source.win = source.win or {}
  source.win.input = source.win.input or {}
  source.win.list = source.win.list or {}
  source.win.input.keys = source.win.input.keys or {}
  source.win.list.keys = source.win.list.keys or {}
  overrides.picker.sources.git_status = source
  return source.win.input.keys, source.win.list.keys
end

local function add_keys(target, mappings)
  for key, value in pairs(mappings or {}) do
    if value ~= false and target[key] == nil then
      target[key] = vim.deepcopy(value)
    end
  end
end

local function apply_picker_keymaps(overrides, opts)
  local input_keys, list_keys = ensure_git_status(overrides)
  local keymaps = opts.git_status and opts.git_status.keymaps or {}
  add_keys(input_keys, keymaps.input)
  add_keys(list_keys, keymaps.list)
end

function M.apply(overrides, opts)
  apply_picker_keymaps(overrides, opts)
end

return M

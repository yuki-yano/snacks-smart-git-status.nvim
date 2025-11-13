local config = require("snacks_smart_git_status.config")
local actions = require("snacks_smart_git_status.actions")
local keymaps = require("snacks_smart_git_status.keymaps")
local delta = require("snacks_smart_git_status.delta")
local highlight = require("snacks_smart_git_status.highlight")

local M = {}

local function ensure_picker_table(overrides)
  overrides.picker = overrides.picker or {}
  overrides.picker.actions = overrides.picker.actions or {}
  overrides.picker.sources = overrides.picker.sources or {}
  overrides.picker.previewers = overrides.picker.previewers or {}
  return overrides
end

function M.build_overrides(opts)
  local overrides = ensure_picker_table({})
  overrides.picker.actions = actions.build(opts)
  keymaps.apply(overrides, opts)
  delta.apply(overrides, opts)
  highlight.enable(opts)
  return overrides
end

function M.setup(user_opts, snacks_opts)
  local opts = config.merge(user_opts)
  local overrides = M.build_overrides(opts)
  if snacks_opts then
    local picker_opts = snacks_opts.picker or {}
    snacks_opts.picker = vim.tbl_deep_extend("force", overrides.picker or {}, picker_opts)
  end
  return overrides
end

function M.spec(opts)
  return {
    "folke/snacks.nvim",
    opts = function(_, snacks_opts)
      require("snacks_smart_git_status").setup(opts, snacks_opts)
    end,
  }
end

return M

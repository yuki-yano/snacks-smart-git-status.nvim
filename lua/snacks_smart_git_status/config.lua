local M = {}

local default_stage_groups = {
  A = "SnacksPickerGitStatusAdded",
  C = "SnacksPickerGitStatusCopied",
  D = "SnacksPickerGitStatusDeleted",
  M = "SnacksPickerGitStatusStaged",
  R = "SnacksPickerGitStatusRenamed",
  U = "SnacksPickerGitStatusUnmerged",
  ["?"] = "SnacksPickerGitStatusUntracked",
  ["!"] = "SnacksPickerGitStatusIgnored",
}

local default_work_groups = {
  A = "SnacksPickerGitStatusAdded",
  C = "SnacksPickerGitStatusCopied",
  D = "SnacksPickerGitStatusDeleted",
  M = "SnacksPickerGitStatusModified",
  R = "SnacksPickerGitStatusRenamed",
  U = "SnacksPickerGitStatusUnmerged",
  ["?"] = "SnacksPickerGitStatusUntracked",
  ["!"] = "SnacksPickerGitStatusIgnored",
}

local function default_keymaps()
  return {
    input = {
      ["<Tab>"] = { "select_and_next", mode = { "n", "i" } },
      ["<S-Tab>"] = { "select_and_prev", mode = { "n", "i" } },
      ["<C-a>"] = { "git_stage_selected", mode = { "n", "i" }, nowait = true },
      ["<C-r>"] = { "git_reset_selected", mode = { "n", "i" }, nowait = true },
      ["<C-c>"] = { "git_commit_selected", mode = { "n", "i" }, nowait = true },
    },
    list = {
      ["<Tab>"] = { "select_and_next", mode = { "n", "x" } },
      ["<S-Tab>"] = { "select_and_prev", mode = { "n", "x" } },
      ["<C-a>"] = { "git_stage_selected", mode = { "n" }, nowait = true },
      ["<C-r>"] = { "git_reset_selected", mode = { "n" }, nowait = true },
      ["<C-c>"] = { "git_commit_selected", mode = { "n" }, nowait = true },
    },
  }
end

M.defaults = {
  git_status = {
    keymaps = default_keymaps(),
  },
  actions = {
    stage = { enabled = true },
    reset = { enabled = true },
    git_commit = { enabled = true },
  },
  custom_actions = {},
  git = {
    enable_delta = true,
    delta_theme = nil,
  },
  highlights = {
    dual_status = true,
    groups = {
      stage = default_stage_groups,
      work = default_work_groups,
    },
  },
}

function M.merge(user_opts)
  local opts = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), user_opts or {})
  opts.git_status = opts.git_status or {}
  opts.git_status.keymaps = opts.git_status.keymaps or default_keymaps()
  opts.git_status.keymaps.input = opts.git_status.keymaps.input or {}
  opts.git_status.keymaps.list = opts.git_status.keymaps.list or {}
  opts.highlights = opts.highlights or {}
  opts.highlights.groups = opts.highlights.groups or {}
  opts.highlights.groups.stage = opts.highlights.groups.stage or vim.deepcopy(default_stage_groups)
  opts.highlights.groups.work = opts.highlights.groups.work or vim.deepcopy(default_work_groups)
  opts.git = opts.git or {}
  opts.git.enable_delta = opts.git.enable_delta ~= false
  opts.git.delta_theme = opts.git.delta_theme or nil
  return opts
end

return M

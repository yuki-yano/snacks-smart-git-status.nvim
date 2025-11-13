local git_ops = require("snacks_smart_git_status.git_ops")

local M = {}

local custom_registry = {}

local builtin_action_ids = {
  stage = "git_stage_selected",
  reset = "git_reset_selected",
  git_commit = "git_commit_selected",
}

local builtin_handlers = {
  stage = git_ops.stage,
  reset = git_ops.reset,
  git_commit = git_ops.git_commit,
}

local function build_ctx(picker, action)
  local selection = action and action.selection or nil
  return git_ops.build_ctx(picker, selection)
end

local function make_builtin(name, cfg)
  cfg = cfg or {}
  if cfg.enabled == false then
    return nil
  end
  local handler = cfg.handler or builtin_handlers[name]
  if type(handler) ~= "function" then
    return nil
  end
  return function(picker, _, action)
    local ctx = build_ctx(picker, action)
    handler(ctx)
  end
end

local function sanitize_custom_id(id)
  return tostring(id):gsub("[^%w_]+", "_")
end

local function make_custom(entry)
  if not entry or entry.enabled == false then
    return nil
  end
  if not entry.id or type(entry.handler) ~= "function" then
    return nil
  end
  local action_id = "git_status_custom_" .. sanitize_custom_id(entry.id)
  custom_registry[action_id] = vim.deepcopy(entry)
  return action_id,
    function(picker, _, action)
      local ctx = build_ctx(picker, action)
      ctx.action = entry
      entry.handler(ctx)
    end
end

function M.build(opts)
  custom_registry = {}
  local actions = {}
  for name, action_id in pairs(builtin_action_ids) do
    local handler = make_builtin(name, opts.actions and opts.actions[name])
    if handler then
      actions[action_id] = handler
    end
  end

  for _, entry in ipairs(opts.custom_actions or {}) do
    local action_id, handler = make_custom(entry)
    if action_id and handler then
      actions[action_id] = handler
    end
  end

  return actions
end

function M.custom_actions()
  return vim.deepcopy(custom_registry)
end

return M

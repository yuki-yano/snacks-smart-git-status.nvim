local uv = vim.uv or vim.loop

local M = {}

local function get_cwd(picker)
  return (picker and picker:cwd()) or (uv and uv.cwd and uv.cwd()) or vim.fn.getcwd()
end

local function focus_list(picker)
  if not picker or picker.focus == "list" then
    return
  end
  local ok, err = pcall(picker.focus, picker, "list", { show = true })
  if not ok then
    vim.notify(err, vim.log.levels.WARN, { title = "snacks-smart-git-status" })
  end
end

function M.sanitize_selection(selection)
  local items = {}
  for _, item in ipairs(selection or {}) do
    if item.file then
      items[#items + 1] = {
        file = item.file,
        cwd = item.cwd,
        status = item.status,
      }
    end
  end
  return items
end

function M.build_selection_summary(selection)
  local summary = {}
  for _, item in ipairs(selection or {}) do
    local status = item.status or "  "
    local filename = item.file or ""
    summary[#summary + 1] = ("%s %s"):format(status, filename)
  end
  if vim.tbl_isempty(summary) then
    summary[1] = "No files selected"
  end
  return table.concat(summary, "\n")
end

function M.refresh_picker(picker)
  if not picker or picker.closed or not picker.list then
    return
  end
  picker.list:set_selected()
  picker.list:set_target()
  picker:find()
end

local function group_by_cwd(items, picker)
  local groups = {}
  local fallback_cwd = get_cwd(picker)
  for _, item in ipairs(items) do
    if item.file and item.file ~= "" then
      local cwd = item.cwd or fallback_cwd
      groups[cwd] = groups[cwd] or {}
      table.insert(groups[cwd], item.file)
    end
  end
  return groups
end

function M.run_git_batch(picker, selection, builder)
  local items = M.sanitize_selection(selection or (picker and picker:selected({ fallback = true }) or {}))
  if vim.tbl_isempty(items) then
    return
  end
  local util_ok, util = pcall(require, "snacks.picker.util")
  if not util_ok then
    vim.notify("snacks.picker.util is unavailable", vim.log.levels.ERROR, { title = "snacks-smart-git-status" })
    return
  end

  local groups = group_by_cwd(items, picker)
  local total = 0
  local completed = 0

  for cwd, files in pairs(groups) do
    if not vim.tbl_isempty(files) then
      local cmd = builder(files)
      if cmd then
        total = total + 1
        util.cmd(cmd, function()
          completed = completed + 1
          if completed == total then
            M.refresh_picker(picker)
          end
        end, { cwd = cwd })
      end
    end
  end

  if total == 0 then
    M.refresh_picker(picker)
  end
end

function M.build_ctx(picker, selection)
  local items = M.sanitize_selection(selection or (picker and picker:selected({ fallback = true }) or {}))
  local ctx = {
    picker = picker,
    items = items,
    summary = M.build_selection_summary(items),
    cwd = get_cwd(picker),
  }

  function ctx:close_picker()
    if not self.picker or self.picker.closed then
      return
    end
    local ok, err = pcall(self.picker.close, self.picker)
    if not ok then
      vim.notify(err, vim.log.levels.WARN, { title = "snacks-smart-git-status" })
    end
  end

  function ctx:refresh_picker()
    M.refresh_picker(self.picker)
  end

  function ctx:run_builtin(name)
    return M.run_builtin(name, ctx)
  end

  return ctx
end

local function run_stage_like(ctx, builder)
  if not ctx or not ctx.picker then
    return
  end
  focus_list(ctx.picker)
  M.run_git_batch(ctx.picker, ctx.items, builder)
end

function M.stage(ctx)
  run_stage_like(ctx, function(files)
    local cmd = { "git", "add", "--" }
    vim.list_extend(cmd, files)
    return cmd
  end)
end

function M.reset(ctx)
  run_stage_like(ctx, function(files)
    local cmd = { "git", "restore", "--staged", "--" }
    vim.list_extend(cmd, files)
    return cmd
  end)
end

local function open_commit_terminal(cwd)
  vim.cmd("enew")
  vim.bo.bufhidden = "wipe"
  vim.fn.termopen({ "git", "commit" }, { cwd = cwd })
  vim.cmd("startinsert")
end

local function has_staged_changes(cwd)
  local ok, result = pcall(function()
    return vim.system({ "git", "diff", "--cached", "--name-only" }, { cwd = cwd, text = true }):wait()
  end)
  if not ok or not result or result.code ~= 0 then
    local err = (result and result.stderr) or ""
    if err == "" then
      err = "git diff --cached failed"
    end
    vim.notify(err, vim.log.levels.ERROR, { title = "snacks-smart-git-status" })
    return false
  end
  return result.stdout and result.stdout:match("%S") ~= nil
end

function M.git_commit(ctx)
  if not ctx then
    return
  end
  local cwd = ctx.cwd or get_cwd(ctx.picker)
  ctx:close_picker()
  vim.schedule(function()
    if not has_staged_changes(cwd) then
      vim.notify("No staged changes to commit", vim.log.levels.INFO, { title = "snacks-smart-git-status" })
      return
    end
    open_commit_terminal(cwd)
  end)
end

function M.run_builtin(name, ctx)
  if name == "stage" then
    return M.stage(ctx)
  elseif name == "reset" then
    return M.reset(ctx)
  elseif name == "git_commit" then
    return M.git_commit(ctx)
  end
end

return M

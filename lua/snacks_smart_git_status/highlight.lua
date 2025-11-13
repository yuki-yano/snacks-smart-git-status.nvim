local M = {}

local function resolve_hl(char, map, fallback)
  if not char or char == "" then
    return fallback
  end
  if char:match("^%s$") then
    return nil
  end
  return map[char] or fallback
end

local function dual_highlight(snacks, opts)
  local formatter = snacks.picker and snacks.picker.format
  if not formatter or formatter._smart_git_status_override or type(formatter.git_status) ~= "function" then
    return
  end
  local original = formatter.git_status
  local stage_map = opts.highlights.groups.stage or {}
  local work_map = opts.highlights.groups.work or {}

  formatter.git_status = function(item, picker)
    local ret = original(item, picker)
    local first = ret and ret[1]
    if type(first) ~= "table" or type(first[1]) ~= "string" then
      return ret
    end

    local status_text = first[1]
    if status_text == "" then
      return ret
    end
    if #status_text < 2 then
      status_text = status_text .. (" "):rep(2 - #status_text)
    elseif #status_text > 2 then
      status_text = status_text:sub(-2)
    end

    local stage_char = status_text:sub(1, 1)
    local work_char = status_text:sub(2, 2)
    local default_stage_hl = first[2] or "SnacksPickerGitStatus"
    first[1] = stage_char
    first[2] = resolve_hl(stage_char, stage_map, default_stage_hl)
    local work_hl = resolve_hl(work_char, work_map, "SnacksPickerGitStatus")
    table.insert(ret, 2, { work_char, work_hl })
    return ret
  end

  formatter._smart_git_status_override = true
end

function M.enable(opts)
  if not opts.highlights or opts.highlights.dual_status == false then
    return
  end
  local ok, snacks = pcall(require, "snacks")
  if not ok then
    return
  end
  dual_highlight(snacks, opts)
end

return M

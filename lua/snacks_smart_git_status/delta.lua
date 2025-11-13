local uv = vim.uv or vim.loop

local M = {}

local function detect_theme(opts)
  if opts.git.delta_theme and opts.git.delta_theme ~= "" then
    return opts.git.delta_theme
  end
  local output = vim.fn.systemlist({ "git", "config", "--get", "delta.syntax-theme" })
  if vim.v.shell_error == 0 and output and output[1] and output[1] ~= "" then
    return output[1]
  end
end

local function build_delta_cmd(theme)
  local cmd = {
    "delta",
    "--paging=never",
    "--no-gitconfig",
    "--hunk-header-decoration-style=none",
    "--hunk-header-style=raw",
    "--file-style=omit",
    "--line-numbers",
    "--line-numbers-left-format={nm:>4} ",
    "--line-numbers-right-format= {np:<4}",
    "--keep-plus-minus-markers",
  }
  if theme and theme ~= "" then
    table.insert(cmd, "--syntax-theme=" .. theme)
  end
  return cmd
end

local function patch_preview(delta_cmd)
  local ok, preview = pcall(require, "snacks.picker.preview")
  if not ok or preview._git_diff_delta_override then
    return
  end
  local original_git_diff = preview.git_diff
  preview.git_diff = function(ctx)
    local opts = ctx.picker and ctx.picker.opts or {}
    local diff_opts = opts.previewers and opts.previewers.diff or nil
    local diff_cmd = diff_opts and diff_opts.cmd or nil
    local should_use_delta = diff_cmd and diff_cmd[1] == "delta" and vim.fn.executable("delta") == 1
    if not should_use_delta then
      return original_git_diff(ctx)
    end

    local cwd = (ctx.item and ctx.item.cwd)
      or (ctx.picker and ctx.picker:cwd())
      or (uv and uv.cwd and uv.cwd())
      or vim.fn.getcwd()
    local git_cmd = { "git", "-c", "delta." .. vim.o.background .. "=true", "diff", "HEAD" }
    if ctx.item and ctx.item.file then
      vim.list_extend(git_cmd, { "--", ctx.item.file })
    end

    local ok_git, git_result = pcall(function()
      return vim.system(git_cmd, { cwd = cwd, text = true }):wait()
    end)
    if not ok_git or not git_result or git_result.code ~= 0 or not git_result.stdout or git_result.stdout == "" then
      return original_git_diff(ctx)
    end

    local delta_args = vim.deepcopy(diff_cmd)
    table.insert(delta_args, 2, "--" .. vim.o.background)
    local delta_result = vim.system(delta_args, { cwd = cwd, text = true, stdin = git_result.stdout }):wait()
    if not delta_result or delta_result.code ~= 0 or not delta_result.stdout or delta_result.stdout == "" then
      return original_git_diff(ctx)
    end

    local job = preview.cmd(delta_args, ctx, {
      output = delta_result.stdout,
    })
    vim.defer_fn(function()
      local preview_win = ctx.preview and ctx.preview.win or nil
      local win = preview_win and preview_win.win or nil
      if win and vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_call(win, function()
          vim.cmd("normal! ggzt")
        end)
      end
    end, 10)
    return job
  end
  preview._git_diff_delta_override = true
end

function M.apply(overrides, opts)
  if not opts.git or opts.git.enable_delta == false then
    return
  end
  if vim.fn.executable("delta") ~= 1 then
    return
  end
  local theme = detect_theme(opts)
  local delta_cmd = build_delta_cmd(theme)

  overrides.picker = overrides.picker or {}
  overrides.picker.previewers = overrides.picker.previewers or {}
  overrides.picker.previewers.diff = overrides.picker.previewers.diff or {}
  overrides.picker.previewers.diff.builtin = false
  overrides.picker.previewers.diff.cmd = delta_cmd

  patch_preview(delta_cmd)
end

return M

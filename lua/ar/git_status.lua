-- https://github.com/mattmorgis/git-statusline.nvim/blob/main/lua/git_statusline/init.lua

local M = {}

local state = {
  by_root = {},
  inflight = {},
  timers = {},
  autocmds_setup = false,
}

local config = {
  debounce_ms = 200,
}

local function setup_autocmds()
  if state.autocmds_setup then return end

  state.autocmds_setup = true
  ar.augroup('GitRemote', {
    event = { 'BufEnter', 'BufWritePost', 'FocusGained', 'DirChanged' },
    command = function(args) M.refresh(args.buf) end,
  })
end

local function git_root_for_buf(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local path = name ~= '' and name or vim.fn.getcwd(0)
  local root = vim.fs.root(path, { '.git' })
  local env = vim.fn.environ()
  if root then
    env.GIT_DIR = nil
    env.GIT_WORK_TREE = nil
    return root, env
  end

  -- Bare dotfiles repositories have no .git entry in their work tree.
  if vim.env.GIT_DIR and vim.env.GIT_WORK_TREE then
    env.GIT_DIR = vim.fn.expand(vim.env.GIT_DIR)
    env.GIT_WORK_TREE = vim.fn.expand(vim.env.GIT_WORK_TREE)
    return env.GIT_WORK_TREE, env
  end
end

local function parse_git_status(output)
  if not output or output == '' then return '' end

  local lines = vim.split(output, '\n', { trimempty = true })
  if #lines == 0 then return '' end

  local head = lines[1]
  if not vim.startswith(head, '## ') then return '' end

  local branch_info = head:sub(4)
  local branch = branch_info
  local ahead = tonumber(branch_info:match('ahead (%d+)') or 0)
  local behind = tonumber(branch_info:match('behind (%d+)') or 0)

  local local_branch = branch_info:match('^([^%.]+)%.%.%.')
    or branch_info:match('^([^%s]+)')
  if local_branch and local_branch ~= '' then branch = local_branch end

  if branch:match('^HEAD') then branch = 'detached' end

  local dirty = (#lines > 1)

  local parts = { branch .. (dirty and '*' or ''), behind, ahead }

  return table.concat(parts, ' ')
end

local function refresh_git_status(root, env)
  local key = env.GIT_DIR or root
  if state.inflight[key] then return end
  state.inflight[key] = true

  vim.system(
    { 'git', 'status', '--porcelain=v1', '-b' },
    { cwd = root, env = env, clear_env = true },
    function(result)
      state.inflight[key] = nil

      if result.code ~= 0 then
        state.by_root[key] = ''
        return
      end

      state.by_root[key] = parse_git_status(result.stdout or '')
      vim.schedule(function() vim.cmd('redrawstatus') end)
    end
  )
end

local function schedule_refresh(root, env)
  local key = env.GIT_DIR or root
  if state.timers[key] then return end

  local timer = vim.uv.new_timer()
  if not timer then return end
  state.timers[key] = timer
  timer:start(config.debounce_ms, 0, function()
    timer:stop()
    timer:close()
    state.timers[key] = nil
    refresh_git_status(root, env)
  end)
end

local function ensure_git_status(root, env)
  local key = env.GIT_DIR or root
  if state.by_root[key] == nil then
    state.by_root[key] = ''
    refresh_git_status(root, env)
    return
  end

  schedule_refresh(root, env)
end

function M.get(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  setup_autocmds()
  local root, env = git_root_for_buf(buf)
  if not root then return '' end
  ensure_git_status(root, env)
  return state.by_root[env.GIT_DIR or root] or ''
end

function M.refresh(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local root, env = git_root_for_buf(buf)
  if not root then return end
  schedule_refresh(root, env)
end

return M

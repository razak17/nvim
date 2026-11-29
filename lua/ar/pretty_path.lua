local fn, uv = vim.fn, vim.uv
local root_util = require('ar.utils.root')

local M = {}

function M.root_cwd()
  local path = uv.cwd()
  if path == '' or path == nil then return nil end
  path = uv.fs_realpath(path) or path
  return ar.norm(path)
end

---@param truncate boolean
function M.pretty_path(truncate)
  local opts = { relative = 'cwd', length = 3 }

  local path = fn.expand('%:p') --[[@as string]]

  if path == '' then return '' end

  path = ar.norm(path)
  local root = root_util.get({ normalize = true })
  local cwd = root_util.cwd()
  local home = ar.norm(uv.os_homedir() or '')

  local function relative_to(base, display_prefix)
    if base == '' then return end
    local prefix = base:gsub('/+$', '') .. '/'
    if path:sub(1, #prefix) == prefix then
      return (display_prefix or '') .. path:sub(#prefix + 1)
    end
  end

  path = (opts.relative == 'cwd' and relative_to(cwd))
    or relative_to(root)
    or relative_to(home, '~/')
    or path

  local sep = package.config:sub(1, 1)
  local parts = vim.split(path, '[\\/]')

  if opts.length == 0 then
    parts = parts
  elseif #parts > opts.length then
    parts = { parts[1], '…', unpack(parts, #parts - opts.length + 2, #parts) }
  end

  local dir = ''
  if #parts > 1 then
    dir = table.concat({ unpack(parts, 1, #parts - 1) }, sep)
    dir = dir .. sep
  end
  local name = parts[#parts] or ''
  if truncate and name:len() > 10 then name = ar.abbreviate(name) end
  return { dir = dir, name = name }
end

return M

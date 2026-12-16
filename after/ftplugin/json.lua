if not ar or ar.none then return end

local bo, wo = vim.bo, vim.wo

bo.autoindent = true
bo.expandtab = true
bo.formatoptions = 'tcq2l'
bo.shiftwidth = 2
bo.softtabstop = 2
bo.tabstop = 2

wo.conceallevel = 0
wo.foldmethod = 'syntax'

map('n', 'o', function()
  local line = vim.api.nvim_get_current_line()
  local should_add_comma = string.find(line, '[^,{[]$')
  if should_add_comma then return 'A,<cr>' end
  return 'o'
end, { buffer = 0, expr = true })

if not ar.has('package-info.nvim') then return end

if vim.fn.expand('%:t') == 'package.json' then
  local fmt = string.format

  local function with_desc(desc)
    return { buffer = 0, desc = fmt('package-info: %s', desc) }
  end

  local function p(action)
    return function() require('package-info')[action]() end
  end

  vim.g.whichkey_add_spec({ '<leader><leader>P', group = 'Package Info' })

  map('n', '<leader><leader>Pt', p('toggle'), with_desc('toggle'))
  map('n', '<leader><leader>Pu', p('update'), with_desc('update'))
  map('n', '<leader><leader>Pd', p('delete'), with_desc('delete'))
  map('n', '<leader><leader>Pi', p('install'), with_desc('install new'))
  map(
    'n',
    '<leader><leader>Pc',
    p('change_version'),
    with_desc('change version')
  )
end

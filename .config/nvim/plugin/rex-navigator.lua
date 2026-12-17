-- Ctrl+H/J/K/L across nvim splits and Rex panes (vim-tmux-navigator for Rex).
-- Rex's init.lua passes these keys to nvim; at the edge of nvim's splits we
-- ask Rex to move focus to the neighbouring pane instead.
if vim.env.TMUX or not vim.env.REX_SESSION or vim.fn.executable 'rex' == 0 then
  return
end

local dirs = { h = 'left', j = 'down', k = 'up', l = 'right' }

for key, dir in pairs(dirs) do
  vim.keymap.set('n', '<C-' .. key .. '>', function()
    local win = vim.fn.winnr()
    vim.cmd('wincmd ' .. key)
    if vim.fn.winnr() == win then
      vim.fn.jobstart({ 'rex', 'focus', dir, '--wrap', '-s', vim.env.REX_SESSION }, { detach = true })
    end
  end, { silent = true, desc = 'Move to split or Rex pane ' .. dir })
end

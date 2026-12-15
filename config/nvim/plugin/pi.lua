local function map(mode, key, action, desc)
  vim.keymap.set(mode, '<leader>p' .. key, action, { desc = 'Pi: ' .. desc })
end

local pi = require('pi')
map({ 'n', 'x' }, 'a', pi.ask, 'Ask about line or selection')
map('x', 's', pi.paste, 'Paste selection without submitting')
map({ 'n', 'x' }, 'c', pi.comment, 'Comment on line or selection')
map('n', 'e', function() pi.manage(false) end, 'Edit review comment')
map('n', 'd', function() pi.manage(true) end, 'Delete review comment')
map('n', 'r', pi.review, 'Send pending review')

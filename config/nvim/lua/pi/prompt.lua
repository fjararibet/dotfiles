local ui = require('pi.ui')

return function(title, initial, accept, context)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(initial or '', '\n'))
  if context then
    title = title .. ' · ' .. context.label
    ui.bind_preview(buf, context)
  end
  local win, status = ui.open(buf, 'prompt', title)
  status((context and 'Tab: preview · ' or '') .. 'Enter: accept · Ctrl-J: newline · Esc: cancel')
  vim.api.nvim_buf_set_extmark(buf, vim.api.nvim_create_namespace('pi-prompt'), 0, 0, {
    virt_text = { { '> ', 'Identifier' } }, virt_text_pos = 'inline', right_gravity = false,
  })
  local function close()
    vim.cmd.stopinsert()
    vim.api.nvim_win_close(win, true)
  end
  local function confirm()
    local value = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n'))
    if value == '' then return end
    close()
    accept(value)
  end
  local opts = { buffer = buf, nowait = true }
  vim.keymap.set({ 'i', 'n' }, '<CR>', confirm, opts)
  vim.keymap.set({ 'i', 'n' }, '<Esc>', close, opts)
  vim.keymap.set('i', '<C-j>', '<CR>', opts)
  vim.keymap.set('n', 'q', close, opts)
  vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
  vim.cmd('startinsert!')
end

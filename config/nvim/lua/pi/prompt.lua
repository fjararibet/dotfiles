return function(title, initial, accept)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(initial or '', '\n'))
  local width = math.min(76, vim.o.columns - 4)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor', style = 'minimal', border = 'rounded',
    width = width, height = 4, row = math.max(0, math.floor((vim.o.lines - 6) / 2)),
    col = math.floor((vim.o.columns - width) / 2),
    title = ' ' .. title .. ' ', footer = ' Enter: accept · Ctrl-J: newline · Esc: cancel ',
  })
  vim.wo[win].wrap = true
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

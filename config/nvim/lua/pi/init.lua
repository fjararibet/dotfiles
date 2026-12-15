local prompt = require('pi.prompt')
local rex = require('pi.rex')
local M = {}
local ns = vim.api.nvim_create_namespace('pi-review')
local pending = {}
local sending = false

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = 'Pi' })
end

local function capture()
  local buf = vim.api.nvim_get_current_buf()
  local mode = vim.fn.mode()
  local lines, first
  if mode == 'n' then
    first = vim.fn.line('.')
    lines = { vim.api.nvim_get_current_line() }
  else
    local a, b = vim.fn.getpos('v'), vim.fn.getpos('.')
    lines = vim.fn.getregion(a, b, { type = mode, exclusive = vim.o.selection == 'exclusive' })
    first = math.min(a[2], b[2])
    vim.cmd.normal({ args = { '\27' }, bang = true })
  end
  local path = vim.api.nvim_buf_get_name(buf)
  return {
    buf = buf, first = first, count = #lines,
    path = path ~= '' and path or ('[unnamed buffer %d]'):format(buf),
    code = table.concat(lines, '\n'), lang = vim.bo[buf].filetype,
  }
end

-- Keep the original excerpt even if the buffer is edited or closed.
local function start_line(item)
  local first = item.first
  if item.mark and vim.api.nvim_buf_is_loaded(item.buf) then
    local pos = vim.api.nvim_buf_get_extmark_by_id(item.buf, ns, item.mark, {})
    if pos[1] then first = pos[1] + 1 end
  end
  return first
end

local function location(item)
  local first = start_line(item)
  return ('%s:%d-%d'):format(item.path, first, first + item.count - 1)
end

local function format(item)
  local fence = '```'
  while item.code:find(fence, 1, true) do fence = fence .. '`' end
  local excerpt = ('In `%s`:\n\n%s%s\n%s\n%s'):format(location(item), fence, item.lang, item.code, fence)
  return item.note and (excerpt .. '\n\n' .. item.note) or excerpt
end

-- Virtual lines don't wrap automatically. Use the narrowest view of this buffer
-- so the same annotation stays readable in every split.
local function comment_width(buf)
  local width = vim.o.columns
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    local info = vim.fn.getwininfo(win)[1]
    width = math.min(width, info.width - info.textoff)
  end
  return math.max(1, width - 2) -- Allow for a sign column opening on the first mark.
end

local function comment_lines(note, width)
  local lines = {}
  local prefix = width >= 10 and 'Pi: ' or ''
  local available = width - #prefix
  local function push(text)
    local indent = #lines == 0 and prefix or string.rep(' ', #prefix)
    table.insert(lines, { { indent .. text, 'DiagnosticInfo' } })
  end
  for _, line in ipairs(vim.split(note, '\n', { plain = true })) do
    local part = ''
    for _, char in ipairs(vim.fn.split(line:gsub('\t', '    '), '\\zs')) do
      if part ~= '' and vim.fn.strdisplaywidth(part .. char) > available then
        local head, tail = part:match('^(.*%S)%s+(%S*)$')
        push(head or part)
        part = tail or ''
      end
      part = part .. char
    end
    push(part)
  end
  return lines
end

local function mark(item)
  if not vim.api.nvim_buf_is_loaded(item.buf) then return end
  local row = item.first - 1
  if item.mark then
    local pos = vim.api.nvim_buf_get_extmark_by_id(item.buf, ns, item.mark, {})
    if not pos[1] then return end
    row = pos[1]
  end
  item.width = comment_width(item.buf)
  item.mark = vim.api.nvim_buf_set_extmark(item.buf, ns, row, 0, {
    id = item.mark, sign_text = '●', sign_hl_group = 'DiagnosticInfo',
    virt_lines = comment_lines(item.note, item.width),
  })
end

vim.api.nvim_create_autocmd({ 'WinResized', 'BufWinEnter', 'VimResized' }, {
  callback = function()
    for _, item in ipairs(pending) do
      if vim.api.nvim_buf_is_loaded(item.buf) and item.width ~= comment_width(item.buf) then
        mark(item)
      end
    end
  end,
})

local function remove(item)
  if item.mark and vim.api.nvim_buf_is_loaded(item.buf) then
    vim.api.nvim_buf_del_extmark(item.buf, ns, item.mark)
  end
  for i, entry in ipairs(pending) do
    if entry == item then table.remove(pending, i); break end
  end
end

local function busy()
  if sending then notify('Already sending to Pi', vim.log.levels.WARN) end
  return sending
end

local function send(message, submit, review)
  if busy() then return end
  sending = true
  rex.send(message, submit, function(err, sent)
    sending = false
    if err then return notify(err, vim.log.levels.ERROR) end
    if not sent then return end
    if review then
      for _, item in ipairs(review) do remove(item) end
    end
    notify(submit and 'Sent to Pi' or 'Pasted into Pi')
  end)
end

local function comment(item, initial)
  prompt('Review comment', initial, function(note)
    item.note = note
    mark(item)
    table.insert(pending, item)
    notify(('%d pending review comment(s)'):format(#pending))
  end)
end

function M.ask()
  local item = capture()
  local label = ('%s:%d'):format(vim.fs.basename(item.path), item.first)
  if item.count > 1 then label = label .. '–' .. (item.first + item.count - 1) end
  local context = { label = label, code = item.code, excerpt = format(item) }
  prompt('Ask Pi', nil, function(question)
    rex.target(function(err, target)
      if err then return notify(err, vim.log.levels.ERROR) end
      if not target then return end
      require('pi.side').open(target, context, question, function(transcript)
        comment(item, transcript)
      end)
    end)
  end, context)
end

function M.paste()
  send(format(capture()), false)
end

function M.comment()
  comment(capture())
end

local function empty()
  if #pending == 0 then notify('No pending review comments'); return true end
end

local function apply(item, action)
  if busy() or not vim.tbl_contains(pending, item) then return false end
  if action == 'delete' then
    remove(item)
    return true
  end
  if action == 'edit' then
    return prompt('Edit review comment', item.note, function(note)
      if busy() then return end
      item.note = note
      mark(item)
    end)
  end
  if vim.api.nvim_buf_is_valid(item.buf) then
    vim.api.nvim_set_current_buf(item.buf)
  elseif vim.fn.filereadable(item.path) == 1 then
    vim.cmd.edit({ args = { item.path } })
  else
    return notify('Source buffer no longer available', vim.log.levels.WARN)
  end
  vim.api.nvim_win_set_cursor(0, { math.min(start_line(item), vim.api.nvim_buf_line_count(0)), 0 })
  vim.cmd('normal! zvzz')
end

function M.list(action)
  if busy() or empty() then return end
  if action and #pending == 1 then return apply(pending[1], action) end
  require('pi.picker')(pending, start_line, action or 'jump', apply)
end

function M.review()
  if busy() or empty() then return end
  local parts = {}
  local batch = {}
  for i, item in ipairs(pending) do
    table.insert(batch, item)
    table.insert(parts, ('### Comment %d\n%s'):format(i, format(item)))
  end
  send(table.concat(parts, '\n\n'), true, batch)
end

return M

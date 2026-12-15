local prompt = require('pi.prompt')
local ui = require('pi.ui')
local dividers = vim.api.nvim_create_namespace('pi-dividers')
local M = {}

function M.open(target, context, question, promote)
  local uid = vim.uv.getuid()
  local dir = '/tmp/pi-nvim-' .. uid
  local stat = vim.uv.fs_lstat(dir)
  if not stat or stat.type ~= 'directory' or stat.uid ~= uid or stat.mode % 64 ~= 0 then
    return vim.notify('Pi Ask socket directory unavailable. Run /reload in Pi.', vim.log.levels.ERROR)
  end

  local buf = vim.api.nvim_create_buf(false, true)
  local speakers = {}
  local function divider(win, row, name)
    local rule = ('─'):rep(math.max(0, vim.api.nvim_win_get_width(win) - #name - 2))
    vim.api.nvim_buf_set_extmark(buf, dividers, row - 1, 0, {
      id = row, virt_text_pos = 'overlay',
      virt_text = { { name .. '  ', name == 'You' and 'Identifier' or 'Title' }, { rule, 'NonText' } },
    })
  end
  local win, status = ui.open(buf, 'answer', 'Pi · ' .. context.label, function(resized)
    for row, name in pairs(speakers) do divider(resized, row, name) end
  end)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].filetype = 'markdown'
  vim.bo[buf].modifiable = false
  vim.wo[win].linebreak = true
  vim.wo[win].conceallevel = 2
  vim.wo[win].concealcursor = 'n'
  pcall(vim.treesitter.start, buf, 'markdown')

  local pipe = vim.uv.new_pipe(false)
  local busy, closed, disconnected = false, false, false
  local partial = ''
  local pending, answer_row
  local shortcuts = 'Tab: preview · f: follow up · Ctrl-S: review · Ctrl-P: continue in Pi · q: close'
  local function disconnect()
    disconnected = true
    if not pipe:is_closing() then pipe:close() end
  end
  vim.api.nvim_create_autocmd('WinClosed', {
    pattern = tostring(win), once = true,
    callback = function()
      closed = true
      disconnect()
    end,
  })

  local function append(text)
    local last = vim.api.nvim_buf_line_count(buf)
    local follow = vim.api.nvim_win_get_cursor(win)[1] == last
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_text(buf, last - 1, -1, last - 1, -1, vim.split(text, '\n'))
    vim.bo[buf].modifiable = false
    ui.fit_answer(win)
    if follow then vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 }) end
  end

  -- Draw speaker labels on empty rows; only serialize them when exporting a review.
  local function section(name, text)
    local first = next(speakers) == nil
    local row = first and 1 or vim.api.nvim_buf_line_count(buf) + 1
    append((first and '' or '\n') .. '\n' .. text)
    speakers[row] = name
    divider(win, row, name)
  end

  local function fail(reason, label)
    if closed or disconnected then return end
    disconnect()
    busy = false
    append('\n\n**Pi Ask:** ' .. reason)
    status((label or 'Disconnected') .. ' · q: close')
  end

  local function send(request)
    request.block = target.id
    local payload = vim.json.encode(request) .. '\n'
    if #payload > 1024 * 1024 then return fail('Selection exceeds 1 MB', 'Selection too large') end
    pipe:write(payload, vim.schedule_wrap(function(err)
      if err then fail(err) end
    end))
  end

  local function request_answer()
    busy = true
    status('Answering… · Tab: preview · q: cancel')
    send({ question = pending })
  end

  local function receive(err, chunk)
    if closed or disconnected then return end
    if err or not chunk then return fail(err or 'Disconnected from Pi') end
    partial = partial .. chunk
    while true do
      local pos = partial:find('\n', 1, true)
      if not pos then break end
      local ok, event = pcall(vim.json.decode, partial:sub(1, pos - 1))
      partial = partial:sub(pos + 1)
      if not ok then return fail('Invalid reply from Pi') end
      if event.delta then
        append(event.delta)
      elseif event.error then
        busy = false
        append('\n**Pi Ask:** ' .. event.error)
        status('r: retry · q: close')
      elseif event.promoted then
        vim.api.nvim_win_close(win, true)
        vim.system({ 'rex', 'focus', target.id }, {}, vim.schedule_wrap(function(result)
          if result.code ~= 0 then
            vim.notify('Discussion added to Pi, but could not focus its pane', vim.log.levels.WARN)
          end
        end))
        return
      elseif event.promotionError then
        busy = false
        status(shortcuts)
        vim.notify(event.promotionError, vim.log.levels.WARN)
      elseif event.done then
        pending = nil
        busy = false
        status(shortcuts)
      end
    end
  end

  local function ask(text, first)
    if closed or disconnected then return end
    section('You', text)
    section('Pi', '')
    answer_row = vim.api.nvim_buf_line_count(buf) - 1
    pending = first and (context.excerpt .. '\n\n' .. text) or text
    request_answer()
  end

  ui.bind_preview(buf, context)
  local opts = { buffer = buf, nowait = true }
  vim.keymap.set('n', 'q', function() vim.api.nvim_win_close(win, true) end, opts)
  vim.keymap.set('n', 'r', function()
    if busy or disconnected or not pending then return end
    -- Replace only the failed response, preserving earlier exchanges and labels.
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, answer_row, -1, false, { '' })
    vim.bo[buf].modifiable = false
    vim.api.nvim_win_set_cursor(win, { answer_row + 1, 0 })
    ui.fit_answer(win, true)
    request_answer()
  end, opts)
  vim.keymap.set('n', 'f', function()
    if not busy and not disconnected and not pending then
      prompt('Follow up', nil, function(text) ask(text, false) end, context)
    end
  end, opts)
  vim.keymap.set('n', '<C-s>', function()
    if busy or disconnected or pending then return end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    for row, name in pairs(speakers) do lines[row] = name .. ':' end
    local transcript = table.concat(lines, '\n')
    vim.api.nvim_win_close(win, true)
    promote(transcript)
  end, opts)

  vim.keymap.set('n', '<C-p>', function()
    if busy or disconnected or pending then return end
    busy = true
    status('Adding discussion to Pi…')
    send({ promote = true })
  end, opts)

  busy = true
  status('Connecting… · q: cancel')
  pipe:connect(dir .. '/' .. target.pid .. '.sock', vim.schedule_wrap(function(err)
    if closed then return end
    if err then return fail('Cannot connect. Run /reload in Pi and try again. ' .. err, 'Unavailable') end
    pipe:read_start(vim.schedule_wrap(receive))
    ask(question, true)
  end))
end

return M

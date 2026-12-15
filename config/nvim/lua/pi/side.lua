local prompt = require('pi.prompt')
local M = {}

function M.open(target, excerpt, question, promote)
  local uid = vim.uv.getuid()
  local dir = '/tmp/pi-nvim-' .. uid
  local stat = vim.uv.fs_lstat(dir)
  if not stat or stat.type ~= 'directory' or stat.uid ~= uid or stat.mode % 64 ~= 0 then
    return vim.notify('Pi Ask socket directory unavailable. Run /reload in Pi.', vim.log.levels.ERROR)
  end

  local buf = vim.api.nvim_create_buf(false, true)
  local width = math.min(96, vim.o.columns - 6)
  local height = math.min(36, math.floor(vim.o.lines * 0.7))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor', style = 'minimal', border = 'rounded', width = width, height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1, col = math.floor((vim.o.columns - width) / 2),
    title = ' Pi · read only ', footer = ' q: close ',
  })
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].filetype = 'markdown'
  vim.bo[buf].modifiable = false
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  vim.wo[win].conceallevel = 2
  pcall(vim.treesitter.start, buf, 'markdown')

  local pipe = vim.uv.new_pipe(false)
  local busy, closed, disconnected = false, false, false
  local partial = ''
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

  local function footer(status)
    vim.api.nvim_win_set_config(win, { footer = ' ' .. status .. ' ' })
  end

  local function append(text)
    local last = vim.api.nvim_buf_line_count(buf)
    local follow = vim.api.nvim_win_get_cursor(win)[1] == last
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_text(buf, last - 1, -1, last - 1, -1, vim.split(text, '\n'))
    vim.bo[buf].modifiable = false
    if follow then vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 }) end
  end

  local function fail(reason)
    if closed or disconnected then return end
    disconnect()
    busy = false
    append('\n\n**Pi Ask:** ' .. reason)
    footer('q: close')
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
        return fail(event.error)
      elseif event.done then
        busy = false
        footer(('f: follow up · Ctrl-S: review · q: close · %d cached tokens'):format(event.cached or 0))
      end
    end
  end

  local function ask(text, first)
    if closed or disconnected then return end
    busy = true
    footer('Answering… · q: cancel')
    append((first and '' or '\n\n') .. '## You\n\n' .. text .. '\n\n## Pi\n\n')
    local payload = vim.json.encode({
      block = target.id, question = first and (excerpt .. '\n\n' .. text) or text,
    }) .. '\n'
    if #payload > 1024 * 1024 then return fail('Selection exceeds 1 MB') end
    pipe:write(payload, vim.schedule_wrap(function(err)
      if err then fail(err) end
    end))
  end

  local opts = { buffer = buf, nowait = true }
  vim.keymap.set('n', 'q', function() vim.api.nvim_win_close(win, true) end, opts)
  vim.keymap.set('n', 'f', function()
    if not busy and not disconnected then
      prompt('Follow up · read only', nil, function(text) ask(text, false) end)
    end
  end, opts)
  vim.keymap.set('n', '<C-s>', function()
    if busy or disconnected then return end
    local transcript = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
    vim.api.nvim_win_close(win, true)
    promote(transcript)
  end, opts)

  busy = true
  footer('Connecting… · q: cancel')
  pipe:connect(dir .. '/' .. target.pid .. '.sock', vim.schedule_wrap(function(err)
    if closed then return end
    if err then return fail('Cannot connect. Run /reload in Pi and try again. ' .. err) end
    pipe:read_start(vim.schedule_wrap(receive))
    ask(question, true)
  end))
end

return M

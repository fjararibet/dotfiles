local M = {}

local function run(args, stdin, callback)
  local ok, err = pcall(vim.system, args, { stdin = stdin, timeout = 5000 }, vim.schedule_wrap(function(result)
    if result.code ~= 0 then
      local detail = vim.trim(result.stderr or '')
      return callback(detail ~= '' and detail or ('Rex exited with code ' .. result.code))
    end
    if stdin then return callback(nil) end
    local valid, data = pcall(vim.json.decode, result.stdout)
    if not valid or type(data) ~= 'table' then return callback('Invalid Rex response') end
    callback(nil, data)
  end))
  if not ok then callback(tostring(err)) end
end

local function peers(callback)
  local here = vim.env.REX_BLOCK
  run({ 'rex', 'block', 'ls', '-s', here, '--json' }, nil, function(err, data)
    if err then return callback(err) end
    local blocks = data.blocks or {}
    local window
    for _, block in ipairs(blocks) do
      if block.block_id == here then window = block.window_id end
    end
    if not window then return callback('Neovim pane not found in Rex') end
    local panes = { same = {}, other = {}, windows = {} }
    for _, block in ipairs(blocks) do
      if type(block.window_id) == 'string' and block.block_id ~= here
        and block.creator_name == 'com.superlogical.terminal' then
        local group = block.window_id == window and panes.same or panes.other
        table.insert(group, block.block_id)
        panes.windows[block.block_id] = block.window_id
      end
    end
    callback(nil, panes)
  end)
end

local function inspect(id, callback)
  run({ 'rex', 'block', 'call', '-b', id, 'process' }, nil, function(err, data)
    if err then return callback(err) end
    local fg = data.foreground
    if type(fg) == 'table' and vim.fs.basename(fg.argv0 or '') == 'pi' and fg.pid then
      return callback(nil, { id = id, pid = fg.pid, cwd = fg.cwd or '' })
    end
    callback(nil)
  end)
end

local function choose(ids, fallback, callback)
  local candidates, remaining = {}, #ids
  local function finish()
    if #candidates == 0 then
      if fallback then return choose(fallback, nil, callback) end
      return callback('No Pi running in this Rex session')
    end
    if #candidates == 1 then return callback(nil, candidates[1]) end
    vim.ui.select(candidates, {
      prompt = 'Send to Pi:',
      format_item = function(item)
        return ('%s  (PID %s, pane …%s)'):format(item.cwd, item.pid, item.id:sub(-8))
      end,
    }, function(item) callback(nil, item) end)
  end
  if remaining == 0 then return finish() end
  local failure
  for _, id in ipairs(ids) do
    inspect(id, function(err, item)
      failure = failure or err
      if item then table.insert(candidates, item) end
      remaining = remaining - 1
      if remaining == 0 then
        if failure then return callback(failure) end
        finish()
      end
    end)
  end
end

function M.target(done)
  if not vim.env.REX_BLOCK or vim.env.REX_BLOCK == '' then return done('Not running in Rex') end
  peers(function(err, panes)
    if err then return done(err) end
    choose(panes.same, panes.other, function(problem, target)
      if problem or not target then return done(problem) end
      -- The picker could have been open while Pi exited or a pane moved.
      peers(function(list_err, current)
        if list_err then return done(list_err) end
        if current.windows[target.id] ~= panes.windows[target.id] then return done('Pi pane moved or closed') end
        inspect(target.id, function(check_err, live)
          if check_err then return done(check_err) end
          if not live or live.pid ~= target.pid then return done('Pi process changed') end
          done(nil, live)
        end)
      end)
    end)
  end)
end

function M.send(message, submit, done)
  if message:find('[%z\1-\8\11-\31\127]') then return done('Cannot send terminal control characters') end
  M.target(function(err, target)
    if err or not target then return done(err) end
    local args = { 'rex', 'send', '-b', target.id }
    if submit then
      table.insert(args, '--submit')
    else
      -- Without --submit, Rex writes raw terminal input. Wrap the excerpt
      -- in bracketed-paste markers so Pi treats newlines as part of one
      -- paste, not Enter presses. Keep the final newline inside the paste
      -- so the user can type a question below the code before submitting.
      message = '\27[200~' .. message .. '\n\27[201~'
    end
    run(args, message, function(send_err) done(send_err, not send_err) end)
  end)
end

return M

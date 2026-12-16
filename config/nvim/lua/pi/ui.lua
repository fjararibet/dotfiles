local M = {}

local function layout(prompt, source, lines)
  local rows = vim.o.lines - vim.o.cmdheight
  local height = math.max(1, math.min(lines, rows - 2))
  -- Keep the top edge steady while streaming, moving up only when out of room.
  local row = math.min(math.floor((rows - 6) / 2), rows - height - 2)
  if prompt and vim.api.nvim_win_is_valid(source) then
    local cursor = vim.api.nvim_win_get_cursor(source)
    local y = vim.fn.screenpos(source, cursor[1], cursor[2] + 1).row
    local above, below = y - 1, rows - y
    if y > 0 and math.max(above, below) > 2 then
      height = math.min(height, math.max(above, below) - 2)
      row = below >= height + 2 and y or above - height - 2
    end
  end
  return {
    relative = 'editor', width = vim.o.columns, height = height,
    row = math.max(0, math.min(row, rows - height - 2)), col = 0,
  }
end

-- Open a float and return its window ID and footer setter.
function M.open(buf, kind, title, on_resize)
  local prompt = kind == 'prompt'
  local source = vim.api.nvim_get_current_win()
  local function geometry()
    return layout(prompt, source, prompt and 3 or 4)
  end
  local win = vim.api.nvim_open_win(buf, true, vim.tbl_extend('force', geometry(), {
    style = 'minimal', zindex = ({ answer = 50, prompt = 60, preview = 70 })[kind],
    border = { '', '─', '', '', '', '─', '', '' },
    title = ' ' .. title .. ' ', title_pos = 'center',
  }))
  vim.wo[win].wrap = true
  vim.wo[win].winhighlight = 'Normal:Normal,NormalNC:Normal,FloatBorder:NonText,FloatTitle:SpecialKey,FloatFooter:NonText'

  local resize = vim.api.nvim_create_autocmd('VimResized', {
    -- Recompute the layout after VimResized handlers finish. Closing the float
    -- removes the autocmd but doesn't cancel a callback that's already queued.
    callback = vim.schedule_wrap(function()
      if not vim.api.nvim_win_is_valid(win) then return end
      -- Apply the new width before measuring wrapped lines.
      vim.api.nvim_win_set_config(win, geometry())
      if on_resize then on_resize(win) end
      if not prompt then M.fit_answer(win) end
    end),
  })
  vim.api.nvim_create_autocmd('WinClosed', {
    pattern = tostring(win), once = true,
    callback = function() vim.api.nvim_del_autocmd(resize) end,
  })

  local function status(text)
    vim.api.nvim_win_set_config(win, { footer = ' ' .. text .. ' ', footer_pos = 'right' })
  end
  return win, status
end

function M.fit_answer(win, reset)
  local height = vim.api.nvim_win_get_height(win)
  if not reset and height >= vim.o.lines - vim.o.cmdheight - 2 then return end
  local opts = layout(false, nil, math.max(4, vim.api.nvim_win_text_height(win, {}).all))
  if height ~= opts.height then vim.api.nvim_win_set_config(win, opts) end
end

function M.bind_preview(buf, context)
  vim.keymap.set({ 'n', 'i' }, '<Tab>', function()
    local parent = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(parent)
    local insert = vim.fn.mode() == 'i'
    if insert then vim.cmd.stopinsert() end

    local preview = vim.api.nvim_create_buf(false, true)
    vim.bo[preview].bufhidden = 'wipe'
    vim.api.nvim_buf_set_lines(preview, 0, -1, false, vim.split(context.code, '\n'))
    vim.bo[preview].modifiable = false
    local win, status = M.open(preview, 'preview', 'Selection · ' .. context.label)
    M.fit_answer(win)
    status('Tab: back · Esc: back')

    local function back()
      vim.api.nvim_win_close(win, true)
      if not vim.api.nvim_win_is_valid(parent) then return end
      vim.api.nvim_set_current_win(parent)
      if insert then
        local line = vim.api.nvim_get_current_line()
        vim.api.nvim_win_set_cursor(parent, cursor)
        vim.cmd(cursor[2] >= #line and 'startinsert!' or 'startinsert')
      end
    end
    for _, key in ipairs({ '<Tab>', '<Esc>', 'q' }) do
      vim.keymap.set('n', key, back, { buffer = preview, nowait = true })
    end
  end, { buffer = buf, nowait = true, desc = 'Preview code sent to Pi' })
end

return M

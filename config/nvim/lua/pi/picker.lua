local actions = require('telescope.actions')
local state = require('telescope.actions.state')
local conf = require('telescope.config').values
local finders = require('telescope.finders')
local pickers = require('telescope.pickers')
local previewers = require('telescope.previewers')

local function highlight_code(buf, filetype, first, lines)
  if filetype == '' then return end
  local lang = vim.treesitter.language.get_lang(filetype)
  if not lang then return end
  local parser = vim.treesitter.get_parser(buf, lang)
  if not parser then return end
  -- Parse only the excerpt, not the comment or the filename above it.
  parser:set_included_regions({ { { first, 0, #lines - 1, #lines[#lines] } } })
  vim.treesitter.start(buf, lang)
end

return function(pending, start_line, action, apply)
  local opts = {}
  pickers.new(opts, {
    prompt_title = 'Pi comments · Enter: ' .. action .. ' · Ctrl-E: edit · Ctrl-D: delete',
    cache_picker = false,
    finder = finders.new_table({
      results = pending,
      entry_maker = function(item)
        local path = vim.fn.fnamemodify(item.path, ':~:.')
        local line = start_line(item)
        local range = item.count == 1 and tostring(line) or (line .. '–' .. (line + item.count - 1))
        local label = path .. ':' .. range
        local text = label .. '  ' .. item.note:gsub('%s+', ' ')
        return { value = item, display = text, ordinal = text }
      end,
    }),
    sorter = conf.generic_sorter(opts),
    previewer = previewers.new_buffer_previewer({
      title = 'Comment and selected code',
      define_preview = function(self, entry)
        local item = entry.value
        local buf = self.state.bufnr
        local lines = vim.split(item.note .. '\n', '\n')
        local first = #lines
        vim.list_extend(lines, vim.split(item.code, '\n'))
        vim.treesitter.stop(buf)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        if item.code ~= '' then highlight_code(buf, item.lang, first, lines) end
        vim.wo[self.state.winid].wrap = true
        vim.wo[self.state.winid].linebreak = true
      end,
    }),
    attach_mappings = function(buf, map)
      local function select_item(which)
        return function()
          if which == 'delete' then
            state.get_current_picker(buf):delete_selection(function(entry)
              return apply(entry.value, 'delete')
            end)
            return
          end
          local entry = state.get_selected_entry()
          if not entry then return end
          actions.close(buf)
          -- Let Telescope finish leaving insert mode before opening an editor.
          vim.schedule(function() apply(entry.value, which) end)
        end
      end
      actions.select_default:replace(select_item(action))
      for _, mode in ipairs({ 'i', 'n' }) do
        map(mode, '<C-e>', select_item('edit'))
        map(mode, '<C-d>', select_item('delete'))
      end
      return true
    end,
  }):find()
end

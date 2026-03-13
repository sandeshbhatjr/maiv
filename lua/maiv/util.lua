local M = {}

--- Get the visually selected text in the current buffer.
--- Must be called while the visual selection marks are still set.
--- @return string[] lines, string filetype
function M.get_visual_selection()
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  local start_line = start_pos[2]
  local end_line = end_pos[2]

  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  if #lines == 0 then
    return {}, ""
  end

  -- Trim to the visual selection columns
  local start_col = start_pos[3]
  local end_col = end_pos[3]
  -- Handle line-wise selection (V mode) where end_col is a large number
  if end_col == 2147483647 then
    end_col = #lines[#lines]
  end

  if #lines == 1 then
    lines[1] = string.sub(lines[1], start_col, end_col)
  else
    lines[1] = string.sub(lines[1], start_col)
    lines[#lines] = string.sub(lines[#lines], 1, end_col)
  end

  local ft = vim.bo.filetype or ""
  return lines, ft
end

--- Format selected code as a fenced code block.
--- @param lines string[]
--- @param filetype string
--- @return string[]
function M.format_code_block(lines, filetype)
  local result = {}
  table.insert(result, "```" .. filetype)
  for _, line in ipairs(lines) do
    table.insert(result, line)
  end
  table.insert(result, "```")
  table.insert(result, "")
  return result
end

return M

local M = {}

--- Get the text from the input buffer and clear it.
--- @param buf number
--- @return string
function M.get_and_clear(buf)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return ""
  end

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local text = vim.fn.trim(table.concat(lines, "\n"))

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "" })
  return text
end

--- Pre-populate the input buffer with content (e.g. visual selection).
--- @param buf number
--- @param lines string[]
function M.set_content(buf, lines)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  -- Place cursor at the end
  local line_count = vim.api.nvim_buf_line_count(buf)
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 then
    vim.api.nvim_win_set_cursor(win, { line_count, 0 })
  end
end

--- Lock the input buffer (during streaming).
--- @param buf number
function M.lock(buf)
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.bo[buf].modifiable = false
  end
end

--- Unlock the input buffer.
--- @param buf number
function M.unlock(buf)
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.bo[buf].modifiable = true
  end
end

return M

local M = {}

--- @class MaivMessage
--- @field role "user"|"assistant"
--- @field content string

--- @type MaivMessage[]
M.messages = {}

-- Namespace for highlights
local ns = vim.api.nvim_create_namespace("maiv_chat")

--- Setup highlight groups.
function M.setup_highlights()
  vim.api.nvim_set_hl(0, "MaivUser", { fg = "#7aa2f7", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MaivAssistant", { fg = "#9ece6a", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MaivSpinner", { fg = "#e0af68", bold = true, default = true })
end

--- Render all messages into the chat buffer.
--- @param buf number
function M.render(buf)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  vim.bo[buf].modifiable = true
  local lines = {}
  local highlights = {} -- {line_idx, hl_group, start_col, end_col}

  for _, msg in ipairs(M.messages) do
    local prefix
    local hl_group
    if msg.role == "user" then
      prefix = "You"
      hl_group = "MaivUser"
    else
      prefix = "Assistant"
      hl_group = "MaivAssistant"
    end

    -- Add role header
    local header = prefix .. ":"
    local header_line = #lines
    table.insert(lines, header)
    table.insert(highlights, { header_line, hl_group, 0, #header })

    -- Add content lines
    local content_lines = vim.split(msg.content, "\n", { plain = true })
    for _, cl in ipairs(content_lines) do
      table.insert(lines, cl)
    end

    -- Blank separator
    table.insert(lines, "")
  end

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  -- Apply highlights
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, hl in ipairs(highlights) do
    vim.api.nvim_buf_set_extmark(buf, ns, hl[1], hl[3], {
      end_col = hl[4],
      hl_group = hl[2],
    })
  end

  vim.bo[buf].modifiable = false
end

--- Add a complete message and re-render.
--- @param role "user"|"assistant"
--- @param content string
function M.add_message(role, content)
  table.insert(M.messages, { role = role, content = content })
end

--- Append a text chunk to the last assistant message (for streaming).
--- Creates a new assistant message if the last message isn't from the assistant.
--- @param buf number
--- @param text string
function M.append_chunk(buf, text)
  local last = M.messages[#M.messages]
  if not last or last.role ~= "assistant" then
    table.insert(M.messages, { role = "assistant", content = text })
  else
    last.content = last.content .. text
  end
  M.render(buf)
end

--- Get the content of the last assistant message.
--- @return string|nil
function M.get_last_response()
  for i = #M.messages, 1, -1 do
    if M.messages[i].role == "assistant" then
      return M.messages[i].content
    end
  end
  return nil
end

--- Clear all messages.
function M.clear()
  M.messages = {}
end

return M

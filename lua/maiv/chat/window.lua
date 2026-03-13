local config = require("maiv.config")

local M = {}

--- @class MaivChatLayout
--- @field chat_win number|nil
--- @field chat_buf number|nil
--- @field input_win number|nil
--- @field input_buf number|nil
local layout = {
  chat_win = nil,
  chat_buf = nil,
  input_win = nil,
  input_buf = nil,
}

local INPUT_HEIGHT = 5

--- Check if the chat window is currently open.
function M.is_open()
  return layout.chat_win ~= nil and vim.api.nvim_win_is_valid(layout.chat_win)
end

--- Get the current layout handles.
function M.get_layout()
  return layout
end

--- Calculate window dimensions from config fractions.
local function calc_dimensions()
  local win_cfg = config.options.chat.window
  local editor_w = vim.o.columns
  local editor_h = vim.o.lines

  local width = math.floor(editor_w * win_cfg.width)
  local height = math.floor(editor_h * win_cfg.height)
  local row = math.floor((editor_h - height) / 2)
  local col = math.floor((editor_w - width) / 2)

  return width, height, row, col
end

--- Open the floating chat window with chat + input split.
--- @param chat_buf number|nil existing chat buffer to reuse
--- @param input_buf number|nil existing input buffer to reuse
--- @return MaivChatLayout
function M.open(chat_buf, input_buf)
  if M.is_open() then
    return layout
  end

  local width, height, row, col = calc_dimensions()
  local border = config.options.chat.window.border

  -- Chat history buffer
  if not chat_buf or not vim.api.nvim_buf_is_valid(chat_buf) then
    chat_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[chat_buf].filetype = "maiv_chat"
    vim.bo[chat_buf].buftype = "nofile"
    vim.bo[chat_buf].swapfile = false
  end

  local chat_height = height - INPUT_HEIGHT - 2 -- 2 for borders

  -- Main chat window
  layout.chat_win = vim.api.nvim_open_win(chat_buf, true, {
    relative = "editor",
    width = width,
    height = chat_height,
    row = row,
    col = col,
    style = "minimal",
    border = border,
    title = " maiv ",
    title_pos = "center",
  })
  layout.chat_buf = chat_buf

  vim.wo[layout.chat_win].wrap = true
  vim.wo[layout.chat_win].linebreak = true
  vim.wo[layout.chat_win].cursorline = false

  -- Input buffer
  if not input_buf or not vim.api.nvim_buf_is_valid(input_buf) then
    input_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[input_buf].filetype = "maiv_input"
    vim.bo[input_buf].buftype = "nofile"
    vim.bo[input_buf].swapfile = false
  end

  -- Input window (below chat)
  local input_row = row + chat_height + 2
  layout.input_win = vim.api.nvim_open_win(input_buf, true, {
    relative = "editor",
    width = width,
    height = INPUT_HEIGHT,
    row = input_row,
    col = col,
    style = "minimal",
    border = border,
    title = " input ",
    title_pos = "center",
  })
  layout.input_buf = input_buf

  vim.wo[layout.input_win].wrap = true
  vim.wo[layout.input_win].linebreak = true

  -- Focus the input window
  vim.api.nvim_set_current_win(layout.input_win)
  vim.cmd("startinsert")

  return layout
end

--- Close all chat windows (buffers are preserved for history).
function M.close()
  if layout.input_win and vim.api.nvim_win_is_valid(layout.input_win) then
    vim.api.nvim_win_close(layout.input_win, true)
  end
  if layout.chat_win and vim.api.nvim_win_is_valid(layout.chat_win) then
    vim.api.nvim_win_close(layout.chat_win, true)
  end
  layout.chat_win = nil
  layout.input_win = nil
end

return M

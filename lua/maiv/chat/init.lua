local window = require("maiv.chat.window")
local buffer = require("maiv.chat.buffer")
local input = require("maiv.chat.input")
local keymaps = require("maiv.chat.keymaps")
local provider_registry = require("maiv.provider")

local M = {}

local state = {
  provider = nil,
  job_id = nil,
  streaming = false,
  spinner_timer = nil,
}

local SPINNER_FRAMES = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

--- Start a spinner indicator in the chat buffer title.
local function start_spinner()
  local idx = 1
  state.spinner_timer = vim.uv.new_timer()
  state.spinner_timer:start(0, 100, vim.schedule_wrap(function()
    local layout = window.get_layout()
    if layout.chat_win and vim.api.nvim_win_is_valid(layout.chat_win) then
      local frame = SPINNER_FRAMES[idx]
      vim.api.nvim_win_set_config(layout.chat_win, {
        title = " maiv " .. frame .. " ",
        title_pos = "center",
      })
      idx = (idx % #SPINNER_FRAMES) + 1
    end
  end))
end

local function stop_spinner()
  if state.spinner_timer then
    state.spinner_timer:stop()
    state.spinner_timer:close()
    state.spinner_timer = nil
  end
  local layout = window.get_layout()
  if layout.chat_win and vim.api.nvim_win_is_valid(layout.chat_win) then
    vim.api.nvim_win_set_config(layout.chat_win, {
      title = " maiv ",
      title_pos = "center",
    })
  end
end

--- Scroll the chat window to the bottom.
local function scroll_to_bottom()
  local layout = window.get_layout()
  if layout.chat_win and vim.api.nvim_win_is_valid(layout.chat_win)
    and layout.chat_buf and vim.api.nvim_buf_is_valid(layout.chat_buf) then
    local line_count = vim.api.nvim_buf_line_count(layout.chat_buf)
    vim.api.nvim_win_set_cursor(layout.chat_win, { line_count, 0 })
  end
end

--- Submit the current input to the provider.
local function submit()
  local layout = window.get_layout()
  if state.streaming then
    return
  end

  local text = input.get_and_clear(layout.input_buf)
  if text == "" then
    return
  end

  -- Add user message
  buffer.add_message("user", text)
  buffer.render(layout.chat_buf)
  scroll_to_bottom()

  -- Lock input during streaming
  input.lock(layout.input_buf)
  state.streaming = true
  start_spinner()

  -- Get provider
  if not state.provider then
    state.provider = provider_registry.get()
  end

  if not state.provider:is_available() then
    buffer.add_message("assistant", "Error: Provider is not available. Check that the command is installed.")
    buffer.render(layout.chat_buf)
    scroll_to_bottom()
    input.unlock(layout.input_buf)
    state.streaming = false
    stop_spinner()
    return
  end

  state.job_id = state.provider:send(buffer.messages, {}, {
    on_chunk = function(text_chunk)
      buffer.append_chunk(layout.chat_buf, text_chunk)
      scroll_to_bottom()
    end,
    on_done = function(_full_text)
      state.streaming = false
      state.job_id = nil
      stop_spinner()
      input.unlock(layout.input_buf)
      -- Focus input window for next message
      if layout.input_win and vim.api.nvim_win_is_valid(layout.input_win) then
        vim.api.nvim_set_current_win(layout.input_win)
      end
    end,
    on_error = function(err)
      state.streaming = false
      state.job_id = nil
      stop_spinner()
      buffer.add_message("assistant", "Error: " .. err)
      buffer.render(layout.chat_buf)
      scroll_to_bottom()
      input.unlock(layout.input_buf)
    end,
  })
end

--- Cancel the current streaming response.
local function cancel()
  if state.streaming and state.provider and state.job_id then
    state.provider:stop(state.job_id)
    state.streaming = false
    state.job_id = nil
    stop_spinner()
    local layout = window.get_layout()
    input.unlock(layout.input_buf)
  end
end

--- Close the chat window.
local function close()
  cancel()
  window.close()
end

--- Yank the last assistant response to the clipboard.
local function yank_last()
  local content = buffer.get_last_response()
  if content then
    vim.fn.setreg("+", content)
    vim.notify("Yanked last response", vim.log.levels.INFO)
  else
    vim.notify("No response to yank", vim.log.levels.WARN)
  end
end

--- Open the chat, optionally with visual selection context.
--- @param visual boolean|nil whether called from visual mode
function M.open(visual)
  local layout = window.get_layout()
  local opened = window.open(layout.chat_buf, layout.input_buf)

  -- Set up keymaps
  keymaps.setup(opened.chat_buf, opened.input_buf, {
    submit = submit,
    close = close,
    cancel = cancel,
    yank_last = yank_last,
  })

  -- Render existing messages
  buffer.setup_highlights()
  buffer.render(opened.chat_buf)
  scroll_to_bottom()

  -- Pre-populate with visual selection if applicable
  if visual then
    local util = require("maiv.util")
    local lines, ft = util.get_visual_selection()
    if #lines > 0 then
      local code_block = util.format_code_block(lines, ft)
      input.set_content(opened.input_buf, code_block)
    end
  end
end

--- Toggle the chat window.
--- @param visual boolean|nil
function M.toggle(visual)
  if window.is_open() then
    close()
  else
    M.open(visual)
  end
end

return M

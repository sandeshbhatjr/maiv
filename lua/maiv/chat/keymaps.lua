local M = {}

--- Set up buffer-local keymaps for the chat and input buffers.
--- @param chat_buf number
--- @param input_buf number
--- @param actions table {submit: fn, close: fn, cancel: fn, yank_last: fn}
function M.setup(chat_buf, input_buf, actions)
  local config = require("maiv.config")
  local km = config.options.chat.keymaps

  local opts = { noremap = true, silent = true }

  -- Chat buffer keymaps
  if chat_buf and vim.api.nvim_buf_is_valid(chat_buf) then
    vim.keymap.set("n", km.close, actions.close, vim.tbl_extend("force", opts, {
      buffer = chat_buf,
      desc = "Close maiv chat",
    }))
    vim.keymap.set("n", "<Esc>", actions.close, vim.tbl_extend("force", opts, {
      buffer = chat_buf,
      desc = "Close maiv chat",
    }))
    vim.keymap.set("n", km.yank_last, actions.yank_last, vim.tbl_extend("force", opts, {
      buffer = chat_buf,
      desc = "Yank last AI response",
    }))
    vim.keymap.set("n", km.cancel, actions.cancel, vim.tbl_extend("force", opts, {
      buffer = chat_buf,
      desc = "Cancel streaming",
    }))
  end

  -- Input buffer keymaps
  if input_buf and vim.api.nvim_buf_is_valid(input_buf) then
    vim.keymap.set("n", km.submit, actions.submit, vim.tbl_extend("force", opts, {
      buffer = input_buf,
      desc = "Submit message",
    }))
    vim.keymap.set("n", km.close, actions.close, vim.tbl_extend("force", opts, {
      buffer = input_buf,
      desc = "Close maiv chat",
    }))
    vim.keymap.set("n", "<Esc>", actions.close, vim.tbl_extend("force", opts, {
      buffer = input_buf,
      desc = "Close maiv chat",
    }))
    vim.keymap.set("n", km.cancel, actions.cancel, vim.tbl_extend("force", opts, {
      buffer = input_buf,
      desc = "Cancel streaming",
    }))
  end
end

return M

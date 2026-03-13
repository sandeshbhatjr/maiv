local M = {}

M.defaults = {
  chat = {
    provider = "claude_cli",
    window = {
      width = 0.6,
      height = 0.7,
      border = "rounded",
    },
    keymaps = {
      toggle = "<leader><leader>",
      submit = "<CR>",
      close = "q",
      yank_last = "<C-y>",
      cancel = "<C-c>",
    },
  },
  nav = {
    enable = true,
    separator = " > ",
    icons = true,
  },
  providers = {
    claude_cli = {
      cmd = "claude",
      args = { "--print" },
    },
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

return M

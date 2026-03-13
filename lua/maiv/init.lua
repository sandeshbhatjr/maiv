local M = {}

--- Setup maiv.nvim with user options.
--- @param opts table|nil
function M.setup(opts)
  local config = require("maiv.config")
  config.setup(opts)

  -- Initialize breadcrumb navigation
  require("maiv.nav").setup()
end

return M

local config = require("maiv.config")

local M = {}

local providers = {}

--- Register a built-in provider.
--- @param name string
--- @param module_path string
local function register(name, module_path)
  providers[name] = module_path
end

-- Register defaults
register("claude_cli", "maiv.provider.claude_cli")

--- Resolve the current provider instance.
--- @return MaivProvider
function M.get()
  local name = config.options.chat.provider
  local mod_path = providers[name]
  if not mod_path then
    -- Try loading as a custom provider module
    mod_path = "maiv.provider." .. name
  end
  local ok, mod = pcall(require, mod_path)
  if not ok then
    error("maiv: unknown provider '" .. name .. "': " .. mod)
  end
  return mod.new()
end

--- Register a custom provider.
--- @param name string
--- @param module_path string
function M.register(name, module_path)
  register(name, module_path)
end

return M

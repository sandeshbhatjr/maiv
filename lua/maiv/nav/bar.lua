local config = require("maiv.config")
local symbols = require("maiv.nav.symbols")

local M = {}

--- LSP SymbolKind to icon mapping.
local kind_icons = {
  [1] = "󰈔", -- File
  [2] = "󰅩", -- Module
  [3] = "󰌗", -- Namespace
  [4] = "󰏗", -- Package
  [5] = "󰌗", -- Class
  [6] = "󰆧", -- Method
  [7] = "󰊕", -- Property
  [8] = "󰀫", -- Field
  [9] = "󰅩", -- Constructor
  [10] = "󰕘", -- Enum
  [11] = "󰕘", -- Interface
  [12] = "󰊕", -- Function
  [13] = "󰆧", -- Variable
  [14] = "󰏿", -- Constant
  [15] = "󰀬", -- String
  [16] = "󰎠", -- Number
  [17] = "◩", -- Boolean
  [18] = "󰅪", -- Array
  [19] = "󰅩", -- Object
  [20] = "󰌋", -- Key
  [21] = "󰟢", -- Null
  [22] = "󰉺", -- EnumMember
  [23] = "󰌗", -- Struct
  [24] = "󰉁", -- Event
  [25] = "󰆕", -- Operator
  [26] = "󰊄", -- TypeParameter
}

--- Global click handler for breadcrumb segments.
--- Stored as a global so winbar %@ syntax can reference it.
function _G.MaivNavClick(_, _, _, action_data)
  if action_data and action_data.range then
    local line = action_data.range.start.line + 1
    vim.api.nvim_win_set_cursor(0, { line, 0 })
  end
end

--- Build the winbar string from the current symbol chain.
--- @param bufnr number
--- @return string
function M.build(bufnr)
  local sep = config.options.nav.separator
  local use_icons = config.options.nav.icons
  local chain = symbols.get_chain(bufnr)

  -- Start with filename
  local fname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
  if fname == "" then
    fname = "[No Name]"
  end

  local parts = { "%#MaivNavFile#" .. fname .. "%*" }

  for _, sym in ipairs(chain) do
    local icon = ""
    if use_icons and kind_icons[sym.kind] then
      icon = kind_icons[sym.kind] .. " "
    end
    local segment = "%#MaivNavSymbol#" .. icon .. sym.name .. "%*"
    table.insert(parts, segment)
  end

  return table.concat(parts, "%#MaivNavSep#" .. sep .. "%*")
end

--- Setup highlight groups for the nav bar.
function M.setup_highlights()
  vim.api.nvim_set_hl(0, "MaivNavFile", { fg = "#7aa2f7", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MaivNavSymbol", { fg = "#c0caf5", default = true })
  vim.api.nvim_set_hl(0, "MaivNavSep", { fg = "#565f89", default = true })
end

return M

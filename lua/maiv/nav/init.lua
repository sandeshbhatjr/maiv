local config = require("maiv.config")
local symbols = require("maiv.nav.symbols")
local bar = require("maiv.nav.bar")

local M = {}

local augroup = vim.api.nvim_create_augroup("MaivNav", { clear = true })

--- Update the winbar for the current window/buffer.
local function update_winbar()
  local bufnr = vim.api.nvim_get_current_buf()
  local winbar = bar.build(bufnr)
  vim.wo.winbar = winbar
end

--- Initialize breadcrumb navigation.
function M.setup()
  if not config.options.nav.enable then
    return
  end

  bar.setup_highlights()

  -- Attach to LSP when available
  vim.api.nvim_create_autocmd("LspAttach", {
    group = augroup,
    callback = function(args)
      local bufnr = args.buf
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if not client or not client.server_capabilities.documentSymbolProvider then
        return
      end

      -- Initial fetch
      symbols.fetch(bufnr, function()
        update_winbar()
      end)

      -- Refresh on cursor movement (debounced)
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorHold" }, {
        group = augroup,
        buffer = bufnr,
        callback = function()
          symbols.refresh(bufnr, function()
            update_winbar()
          end)
          -- Update winbar immediately with cached symbols
          update_winbar()
        end,
      })
    end,
  })

  -- Cleanup on buffer delete
  vim.api.nvim_create_autocmd("BufDelete", {
    group = augroup,
    callback = function(args)
      symbols.clear(args.buf)
    end,
  })
end

--- Open a picker to jump to any symbol in the current buffer.
function M.jump()
  local bufnr = vim.api.nvim_get_current_buf()
  local all_symbols = symbols.get_all_flat(bufnr)

  if #all_symbols == 0 then
    vim.notify("No symbols found", vim.log.levels.INFO)
    return
  end

  local items = {}
  for _, sym in ipairs(all_symbols) do
    table.insert(items, sym.name)
  end

  vim.ui.select(items, { prompt = "Jump to symbol:" }, function(_, idx)
    if not idx then
      return
    end
    local sym = all_symbols[idx]
    if sym and sym.range then
      local line = sym.range.start.line + 1
      local col = sym.range.start.character
      vim.api.nvim_win_set_cursor(0, { line, col })
    end
  end)
end

return M

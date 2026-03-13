local M = {}

--- @type table<number, table> buffer_id -> symbol tree cache
local cache = {}

--- @type table<number, number> buffer_id -> timer handle for debouncing
local timers = {}

local DEBOUNCE_MS = 150

--- Fetch document symbols from LSP for a buffer.
--- @param bufnr number
--- @param callback fun(symbols: table[])
function M.fetch(bufnr, callback)
  local params = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
  vim.lsp.buf_request(bufnr, "textDocument/documentSymbol", params, function(err, result)
    if err or not result then
      return
    end
    cache[bufnr] = result
    if callback then
      callback(result)
    end
  end)
end

--- Walk the symbol tree and find the chain of symbols containing the cursor.
--- @param symbols table[]
--- @param line number 0-indexed line
--- @param col number 0-indexed column
--- @return table[] chain of {name, kind, range} from root to deepest
local function find_chain(symbols, line, col)
  if not symbols then
    return {}
  end

  for _, sym in ipairs(symbols) do
    local range = sym.range or (sym.location and sym.location.range)
    if range then
      local start_line = range.start.line
      local end_line = range["end"].line
      if line >= start_line and line <= end_line then
        local entry = {
          name = sym.name,
          kind = sym.kind,
          range = range,
        }
        local children_chain = find_chain(sym.children, line, col)
        local chain = { entry }
        vim.list_extend(chain, children_chain)
        return chain
      end
    end
  end

  return {}
end

--- Get the symbol chain for the cursor position in a buffer.
--- @param bufnr number
--- @return table[]
function M.get_chain(bufnr)
  local symbols = cache[bufnr]
  if not symbols then
    return {}
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  local line = cursor[1] - 1 -- convert to 0-indexed
  local col = cursor[2]

  return find_chain(symbols, line, col)
end

--- Refresh symbols for a buffer with debouncing.
--- @param bufnr number
--- @param callback fun()|nil
function M.refresh(bufnr, callback)
  if timers[bufnr] then
    timers[bufnr]:stop()
    timers[bufnr]:close()
  end

  timers[bufnr] = vim.uv.new_timer()
  timers[bufnr]:start(DEBOUNCE_MS, 0, vim.schedule_wrap(function()
    M.fetch(bufnr, callback)
    if timers[bufnr] then
      timers[bufnr]:stop()
      timers[bufnr]:close()
      timers[bufnr] = nil
    end
  end))
end

--- Clear cached symbols for a buffer.
--- @param bufnr number
function M.clear(bufnr)
  cache[bufnr] = nil
  if timers[bufnr] then
    timers[bufnr]:stop()
    timers[bufnr]:close()
    timers[bufnr] = nil
  end
end

--- Get all flat symbols for a buffer (for the jump picker).
--- @param bufnr number
--- @return table[]
function M.get_all_flat(bufnr)
  local symbols = cache[bufnr]
  if not symbols then
    return {}
  end

  local result = {}
  local function flatten(syms, prefix)
    for _, sym in ipairs(syms) do
      local name = prefix ~= "" and (prefix .. "." .. sym.name) or sym.name
      local range = sym.range or (sym.location and sym.location.range)
      table.insert(result, {
        name = name,
        kind = sym.kind,
        range = range,
      })
      if sym.children then
        flatten(sym.children, name)
      end
    end
  end
  flatten(symbols, "")
  return result
end

return M

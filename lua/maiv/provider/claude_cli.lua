local config = require("maiv.config")

local M = {}
M.__index = M

function M.new()
  return setmetatable({}, M)
end

function M:is_available()
  return vim.fn.executable(self:_get_cmd()) == 1
end

function M:_get_cmd()
  local provider_cfg = config.options.providers.claude_cli or {}
  return provider_cfg.cmd or "claude"
end

function M:_get_args()
  local provider_cfg = config.options.providers.claude_cli or {}
  return provider_cfg.args or { "--print" }
end

--- Build the prompt string from the message list.
--- Claude CLI (--print mode) takes a single prompt on stdin.
--- We concatenate all messages with role prefixes.
--- @param messages table[]
--- @return string
function M:_build_prompt(messages)
  local parts = {}
  for _, msg in ipairs(messages) do
    if msg.role == "user" then
      table.insert(parts, msg.content)
    elseif msg.role == "assistant" then
      table.insert(parts, "[assistant]\n" .. msg.content)
    end
  end
  return table.concat(parts, "\n\n")
end

--- Send messages to Claude CLI.
--- @param messages table[] list of {role, content}
--- @param _opts table (reserved for future use)
--- @param callbacks table {on_chunk, on_done, on_error}
--- @return number|nil job_id
function M:send(messages, _opts, callbacks)
  local cmd = self:_get_cmd()
  local args = self:_get_args()

  local prompt = self:_build_prompt(messages)
  local full_cmd = vim.list_extend({ cmd }, args)

  local stdout_chunks = {}

  local job_id = vim.fn.jobstart(full_cmd, {
    stdin = "pipe",
    stdout_buffered = false,
    on_stdout = function(_, data, _)
      if not data then
        return
      end
      for _, line in ipairs(data) do
        if line ~= "" then
          table.insert(stdout_chunks, line)
          if callbacks.on_chunk then
            vim.schedule(function()
              callbacks.on_chunk(line)
            end)
          end
        end
      end
    end,
    on_stderr = function(_, data, _)
      if data then
        local err = table.concat(data, "\n")
        if err ~= "" and callbacks.on_error then
          vim.schedule(function()
            callbacks.on_error(err)
          end)
        end
      end
    end,
    on_exit = function(_, exit_code, _)
      vim.schedule(function()
        if exit_code == 0 then
          local full_text = table.concat(stdout_chunks, "\n")
          if callbacks.on_done then
            callbacks.on_done(full_text)
          end
        else
          if callbacks.on_error then
            callbacks.on_error("Claude CLI exited with code " .. exit_code)
          end
        end
      end)
    end,
  })

  if job_id <= 0 then
    if callbacks.on_error then
      callbacks.on_error("Failed to start Claude CLI")
    end
    return nil
  end

  -- Send prompt via stdin and close it
  vim.fn.chansend(job_id, prompt)
  vim.fn.chanclose(job_id, "stdin")

  return job_id
end

function M:stop(job_id)
  if job_id then
    pcall(vim.fn.jobstop, job_id)
  end
end

return M

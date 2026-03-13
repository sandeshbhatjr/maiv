--- @class MaivProvider
--- @field send fun(self, messages: table[], opts: table, callbacks: table): number|nil
--- @field stop fun(self, job_id: number)
--- @field is_available fun(self): boolean
local Base = {}
Base.__index = Base

function Base:send(_messages, _opts, _callbacks)
  error("provider:send() not implemented")
end

function Base:stop(_job_id)
  error("provider:stop() not implemented")
end

function Base:is_available()
  return false
end

function Base.new()
  return setmetatable({}, Base)
end

return Base

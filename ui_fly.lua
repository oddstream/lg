-- ui_fly.lua

local log = require 'log'

local Util = require 'util'

---@class (exact) Fly
---@field text string
---@field pos table
---@field dst table
---@field foreColor string
---@field startTime number
---@field fn function
---@field new function
---@field arrived function
---@field update function
---@field draw function

local Fly = {}
Fly.__index = Fly

---@param self Fly
---@return boolean
local function _nearEnough(self)
	return math.abs(self.pos.x - self.dst.x) < 1.0 and math.abs(self.pos.y - self.dst.y) < 1.0
	-- return self.x == self.dst.x and self.y == self.dst.y
end

---@param src table
---@param dst table
---@param text string
---@param fn function
---@return Fly
function Fly.new(src, dst, text, fn)
	assert(type(src.x)=='number')
	assert(type(src.y)=='number')
	assert(type(src.width)=='number')
	assert(type(src.height)=='number')
	assert(type(dst.x)=='number')
	assert(type(dst.y)=='number')
	assert(type(dst.width)=='number')
	assert(type(dst.height)=='number')
	local o = {
		text = text,
		foreColor = src.foreColor,
		startTime = love.timer.getTime(),
		fn = fn
	}
	local tw, th = _G.UI_FONT:getWidth(text), _G.UI_FONT:getHeight()
	o.pos = { x = src.x + src.width / 2 - tw/2, y = src.y + src.height / 2 - th/2}
	o.dst = { x = dst.x + dst.width / 2 - tw/2, y = dst.y + dst.height / 2 - th/2}
	return setmetatable(o, Fly)
end

---@return boolean
function Fly:arrived()
	return _nearEnough(self)
	-- return self.pos.x == self.dst.x and self.pos.y == self.dst.y
end

---@param dt_seconds number
function Fly:update(dt_seconds)
	if not _nearEnough(self) then
		local t = (love.timer.getTime() - self.startTime) / (5.0)
		self.pos.x = Util.smootherstep(self.pos.x, self.dst.x, t)
		self.pos.y = Util.smootherstep(self.pos.y, self.dst.y, t)
	else
		self.pos.x = self.dst.x
		self.pos.y = self.dst.y
	end
end

function Fly:draw()
	Util.setColor(self.foreColor)
	love.graphics.setFont(_G.UI_FONT)
	love.graphics.print(self.text, self.pos.x, self.pos.y)
	love.graphics.setColor(1, 1, 1, 1)
end

return Fly

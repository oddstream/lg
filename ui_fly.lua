-- ui_fly.lua

local log = require 'log'

local util = require 'util'

---@class (exact) Fly
---@field texture love.Texture
---@field pos table
---@field dst table
---@field startTime number
---@field fn function
---@field new function
---@field update function
---@field draw function

---@type love.Font|nil
local font = nil

---@type Fly[]
local list = {}

local Fly = {}
Fly.__index = Fly

---@param self Fly
---@return boolean
local function _nearEnough(self)
    return math.abs(self.pos.x - self.dst.x) < 1.0 and math.abs(self.pos.y - self.dst.y) < 1.0
end

---@param src table
---@param dst table
---@param text string
---@param fn function
function Fly.new(src, dst, text, fn)
    assert(type(src.x)=='number')
    assert(type(src.y)=='number')
    assert(type(src.width)=='number')
    assert(type(src.height)=='number')
    assert(type(dst.x)=='number')
    assert(type(dst.y)=='number')
    assert(type(dst.width)=='number')
    assert(type(dst.height)=='number')
    assert(type(dst.foreColor)=='string')
    local o = {
        startTime = love.timer.getTime(),
        fn = fn
    }
    if font == nil then
        font = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 3)
    end
    local tw, th = _G.UI_FONT:getWidth(text), _G.UI_FONT:getHeight()
    o.pos = { x = src.x + src.width / 2 - tw/2, y = src.y + src.height / 2 - th/2}
    o.dst = { x = dst.x + dst.width / 2 - tw/2, y = dst.y + dst.height / 2 - th/2}
    o.texture = util.createTextTexture(text, font, dst.foreColor, '')
    table.insert(list, setmetatable(o, Fly))
end

---@param dt_seconds number
function Fly.update(dt_seconds)
    if #list > 0 then
        for _, f in ipairs(list) do
            if not _nearEnough(f) then
                local t = (love.timer.getTime() - f.startTime) / (5.0)
                f.pos.x = util.smoothstep(f.pos.x, f.dst.x, t)
                f.pos.y = util.smoothstep(f.pos.y, f.dst.y, t)
            else
                f.pos.x = f.dst.x
                f.pos.y = f.dst.y
            end
        end
        -- remove the oldest (last in table) if it has reached destination
        if _nearEnough(list[#list]) then
            local f = list[#list]
            if f.fn then f.fn() end
            table.remove(list)
        end
    end
end

function Fly.draw()
    if #list > 0 then
        love.graphics.setColor(1, 1, 1, 1)
        for _, f in ipairs(list) do
            love.graphics.draw(f.texture, f.pos.x, f.pos.y)
        end
    end
end

return Fly

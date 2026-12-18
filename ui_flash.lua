-- ui_flash.lua

local log = require 'log'

local util = require 'util'

---@class (exact) Flash
---@field text string
---@field duration number
---@field elapsed number
---@field texture love.Canvas
---@field x number
---@field y number
---@field mw number
---@field mh number
---@field rw number
---@field rh number
---@field gap number
---@field new function
---@field flush function
---@field resize function
---@field update function
---@field draw function

---@type love.Font | nil
local font = nil

---@type Flash[]
local list = {}-- a queue of flashes; oldest to the left

local Flash = {}
Flash.__index = Flash

---@param text string
function Flash.new(text)

    -- if we are already displaying this message, reset duration and quit
    for _, t in ipairs(list) do
        if t.text == text then
            -- t.duration = _G.SETTINGS.aniSpeed * 6
            table.sort(list, function(a, b) return a.duration < b.duration end)
            return
        end
    end

    local o = {
        text = text,
        duration = _G.SETTINGS.aniSpeed * 3 + #list,
        elapsed = 0,
    }
    if font == nil then
        font = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 2)
    end
    o.mw = font:getWidth(text)
    o.mh = font:getHeight()
    o.rw = o.mw + font:getWidth('M') * 3
    o.rh = o.mh + font:getHeight()
    o.gap = font:getWidth('M')
    -- create a texture to avoid calling rectangle, print every frame
    love.graphics.setDefaultFilter('linear', 'linear', 1)
    local canvas = love.graphics.newCanvas(o.rw, o.rh)
    love.graphics.setCanvas(canvas)
    -- util.setColor('UiBackground')
    -- love.graphics.rectangle('fill', 0, 0, o.rw, o.rh)
    util.setColor('Gold')
    love.graphics.setFont(font)
    love.graphics.print(o.text, (o.rw / 2) - (o.mw / 2), (o.rh / 2) - (o.mh / 2))
    love.graphics.setCanvas()
    o.texture = canvas
    love.graphics.setDefaultFilter('nearest', 'nearest', 1)

    table.insert(list, 1, setmetatable(o, Flash))
end

function Flash.flush()
    list = {}
end

---@param w number
---@param h number
function Flash.resize(w, h)
    font = nil
end

---@param dt_seconds number
function Flash.update(dt_seconds)
    if not next(list) then
        return
    end
    for _, t in ipairs(list) do
        t.elapsed = t.elapsed + dt_seconds
    end
    -- remove the oldest (last in table) if it has expired
    if list[#list].elapsed > list[#list].duration then
        table.remove(list)
    end
end

function Flash.draw()
    if not next(list) then
        return
    end
    love.graphics.setColor(1,1,1,1)
    local w, h, _ = love.window.getMode()
    local y = (h/2) - (list[1].rh/2)
    for i = 1, #list do
        local f = list[i]
        f.x = (w/2) - (f.rw/2)
        f.y = y
        love.graphics.draw(f.texture, f.x, f.y)
        y = y - f.rh
    end
end

return Flash

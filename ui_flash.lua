-- ui_flash.lua

local log = require 'log'

local util = require 'util'

---@class (exact) Flash
---@field text string
---@field duration number
---@field elapsed number
---@field texture love.Canvas
---@field new function
---@field flush function
---@field resize function
---@field update function
---@field draw function

---@type Flash[]
local list = {}

local Flash = {}
Flash.__index = Flash

---@param text string
---@param duration? number
function Flash.new(text, duration)

    for _, fm in ipairs(list) do
        if fm.text == text then
            fm.duration = duration or 2
            fm.elapsed = 0
            return
        end
    end

    local o = {
        text = text,
        duration = duration or 2,
        elapsed = 0,
    }
    o.texture = util.createTextTexture(o.text, _G.UI_FONT_LARGE, 'Gold', '')
    table.insert(list, setmetatable(o, Flash))  -- add to end of message queue
end

function Flash.flush()
    list = {}
end

---@param w number
---@param h number
function Flash.resize(w, h)
end

---@param dt_seconds number
function Flash.update(dt_seconds)
    if not next(list) then
        return
    end
    local fm = list[1]
    fm.elapsed = fm.elapsed + dt_seconds
    if fm.elapsed > fm.duration then
        table.remove(list, 1)
    end
end

function Flash.draw()
    if not next(list) then
        return
    end
    love.graphics.setColor(1,1,1,1)
    local w, h, _ = love.window.getMode()
    local fm = list[1]
    local rw, rh = fm.texture:getWidth(), fm.texture:getHeight()
    local x, y = (w/2) - (rw/2), (h/2) - (rh/2)
    love.graphics.draw(fm.texture, x, y)
end

return Flash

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
            t.duration = 3 + #list
            table.sort(list, function(a, b) return a.duration < b.duration end)
            return
        end
    end

    local o = {
        text = text,
        duration = 3 + #list,
        elapsed = 0,
    }
    if font == nil then
        font = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 1.5)
    end
    o.texture = util.createTextTexture(o.text, font, 'Gold', '')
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
    local x, y-- nil on first iteration
    for i = 1, #list do
        local f = list[i]
        local rw = f.texture:getWidth()
        local rh = f.texture:getHeight()
        if not y then
            y = (h/2) - (rh/2)
        end
        x = (w/2) - (rw/2)
        love.graphics.draw(f.texture, x, y)
        y = y - rh
    end
end

return Flash

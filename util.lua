-- util.lua

local log = require 'log'
require 'gradient'

local Util = {}

---@param A number
---@param B number
---@param v number
---@return number
function Util.smoothstep(A, B, v)
    -- see http://sol.gfxile.net/interpolation/
    if v > 1.0 then v = 1.0 end
    v = (v) * (v) * (3.0 - 2.0 * (v));
    return (B * v) + (A * (1.0 - v));
end

---@param A number
---@param B number
---@param v number
---@return number
function Util.smootherstep(A, B, v)
    -- see http://sol.gfxile.net/interpolation/
    if v > 1.0 then v = 1.0 end
    v = (v) * (v) * (v) * ((v)*((v) * 6.0 - 15.0) + 10.0);
    return (B * v) + (A * (1.0 - v));
end

---@param start number
---@param finish number
---@param factor number
---@return number
function Util.lerp(start, finish, factor)
    -- return start*(1-factor) + finish*factor
    -- Precise method, which guarantees start = finish when factor = 1.
    -- https://en.wikipedia.org/wiki/Linear_interpolation
    if factor > 1.0 then factor = 1.0 end
    return (1 - factor) * start + factor * finish;
end

---The opposite of lerp. Instead of a range and a factor, we give a range and a value to find out the factor.
---@param start number
---@param finish number
---@param value number
---@return number
function Util.normalize(start, finish, value)
    return (value - start) / (finish - start)
end

---Converts a value from the scale [fromMin, fromMax] to a value from the scale[toMin, toMax]. It’s just the normalize and lerp functions working together.
---@param value number
---@param fromMin number
---@param fromMax number
---@param toMin number
---@param toMax number
---@return number
function Util.mapValue(value, fromMin, fromMax, toMin, toMax)
    return Util.lerp(toMin, toMax, Util.normalize(fromMin, fromMax, value))
end

---@param value any
---@param min number
---@param max number
---@return number
function Util.clamp(value, min, max)
    return math.min(math.max(value, min), max)
end

---returns the intersection area of two rectangles
---@param x number
---@param y number
---@param w number
---@param h number
---@param X number
---@param Y number
---@param W number
---@param H number
---@return number
function Util.overlapArea(x, y, w, h, X, Y, W, H)
    local ox = math.max(0, math.min(x + w, X + W) - math.max(x, X));
    local oy = math.max(0, math.min(y + h, Y + H) - math.max(y, Y));
    return ox * oy;
end

---finds the length of the hypotenuse between two points
---@param x1 number
---@param y1 number
---@param x2 number
---@param y2 number
---@return number
function Util.distance(x1, y1, x2, y2)
    return math.sqrt((x2 - x1)^2 + (y2 - y1)^2)
    -- Alternatively, you can raise the sum of squares 
    -- to the power of 0.5 instead of using math.sqrt
    -- return ((x2 - x1)^2 + (y2 - y1)^2) ^ 0.5
end

---@param color table
---@return love.Canvas
function Util.createGradientCanvas(color)
    local ww, wh, _ = love.window.getMode()
    local ww2, wh2 = ww / 2, wh / 2

    local canvas = love.graphics.newCanvas(ww, wh)
    love.graphics.setCanvas({canvas, stencil=true})	-- direct drawing operations to the canvas

    local amount = 0.5    -- increase this to increase effect
    local r, g, b, a = love.math.colorFromBytes(unpack(color))
    local amt = 1.0 + amount
    local frontColor = {r * amt, g * amt, b * amt, a}
    amt = 1.0 - amount
    local backColor = {r * amt, g * amt, b * amt, a}

    love.gradient.draw(
        function()
            love.graphics.rectangle('fill', 0, 0, ww, wh)
        end,
        'radial',		-- gradient type
        ww2, wh2,		-- center of shape
        ww2, ww2,		-- width of shape
        backColor,		-- back color
        frontColor)		-- front color

    love.graphics.setCanvas()
    return canvas
end

---@param colorName string
---@return boolean
function Util.isColor(colorName)
    return colorName and _G.COLORS[colorName]
end

---@param colorName string
---@param alpha number | nil
function Util.setColor(colorName, alpha)
    assert(Util.isColor(colorName))
    local r, g, b, a = love.math.colorFromBytes(unpack(_G.COLORS[colorName]))
    a = alpha or a
    love.graphics.setColor(r, g, b, a)
end

---@param ord number
---@param suit string
---@return string
function Util.cardTextureId(ord, suit)
    return string.format('%02u%s', ord, suit)
end

---@param x number
---@param y number
---@param rx number
---@param ry number
---@param rw number
---@param rh number
---@return boolean
function Util.inRect(x, y, rx, ry, rw, rh)
    return x >= rx and y >= ry and x < (rx + rw) and y < (ry + rh)
end

---@param text string
---@param x number
---@param y number
---@param w number
---@param h number
function Util.printLeft(text, x, y, w, h)
    assert(type(text)=='string')
    local font = love.graphics.getFont()
    if not font then return end
    local tw = font:getWidth(text)
    local th = font:getHeight()
    love.graphics.print(text,
        x + font:getWidth('M'),
        y + h/2 - th/2)
end

---@param text string
---@param x number
---@param y number
---@param w number
---@param h number
function Util.printCentered(text, x, y, w, h)
    assert(type(text)=='string')
    local font = love.graphics.getFont()
    if not font then return end
    local tw = font:getWidth(text)
    local th = font:getHeight()
    love.graphics.print(text,
        x + w/2 - tw/2,
        y + h/2 - th/2)
end

---@param c Card
---@return string
function Util.card(c)
    return c.ordinal .. c.suit
end

---@param cards Card[]
---@return string
function Util.cards(cards)
    local str = ''
    for _, c in ipairs(cards) do
        str = str .. Util.card(c) .. ' '
    end
    return str
end

---@param name string
function Util.play(name)
    if _G.SETTINGS.muteSounds then
        return
    end
    if _G.LGRP_SOUNDS[name] then
        love.audio.play(_G.LGRP_SOUNDS[name])
    else
        log.error('no sound for', name)
    end
end

---@param text string
---@param font love.Font
---@param foreColor string
---@param backColor string
---@return love.Canvas
function Util.createTextTexture(text, font, foreColor, backColor)
    love.graphics.setFont(font)

    local tw = font:getWidth(text)
    local th = font:getHeight()
    local rw = tw + font:getWidth('M') * 2
    local rh = th + font:getHeight()

    local canvas = love.graphics.newCanvas(rw, rh)
    love.graphics.setCanvas(canvas)
    if Util.isColor(backColor) then
        Util.setColor(backColor)
        love.graphics.rectangle('fill', 0, 0, rw, rh)
    end
    if Util.isColor(foreColor) then
        Util.setColor(foreColor)
        love.graphics.print(text, (rw / 2) - (tw / 2), (rh / 2) - (th / 2))
    end
    love.graphics.setCanvas()

    return canvas
end

function Util.formatThousands(n)
    local s = string.format("%.0f", n)

    while true do
        local updated, count = s:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
        s = updated
        if count == 0 then
            break
        end
    end

    return s
end

return Util

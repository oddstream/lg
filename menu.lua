-- menu.lua

local util = require 'util'

local Scene = require 'scene'
local Button = require 'ui_button'
local Baize = require 'baize'

require 'colors'

local Menu = {}
Menu.__index = Menu
setmetatable(Menu, {__index = Scene})

function Menu.new()
    local o = Scene.new('menu')
    setmetatable(o, Menu)

    o.backgroundCanvas = nil

    o.buttons = {}
    for _, i in ipairs({3,5,7,11,21}) do
        table.insert(o.buttons,
            Button.new({
            state = 'enabled',
            text = tostring(i),
            radiusFactor = 3,
            backColor = 'CornflowerBlue',
            foreColor = 'Ivory',
            fn = function() TransitionToScene(Baize.new(i)) end
        })
        )
    end

    table.insert(o.buttons,
        Button.new({
            state = 'enabled',
            text = 'Quit',
            radiusFactor = 3,
            backColor = 'CornflowerBlue',
            foreColor = 'Ivory',
            fn = function() love.event.quit(0) end,
        })
    )

    o:resize(love.graphics.getWidth(), love.graphics.getHeight())

    return o
end

function Menu:load()
    -- print 'menu loaded'
end

function Menu:unload()
    -- print 'menu unloaded'
    self.backgroundCanvas = nil
end

---@param key string
function Menu:keyPressed(key)
    if key == 'escape' or key == 'backspace' then
        love.event.quit(0)
    end
end

---@param x number
---@param y number
---@return Widget|Button|nil
function Menu:findWidgetAt(x, y)
    for _, b in ipairs(self.buttons) do
        if b:isPointOver(x, y) then
            return b
        end
    end
    return nil
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Menu:mousePressed(x, y, button, istouch, presses)
    self.pressedButton = self:findWidgetAt(x,y)
    if self.pressedButton then
        self.pressedButton.state = 'pressed'
    end
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Menu:mouseReleased(x, y, button, istouch, presses)
    if self.pressedButton then
        if self.pressedButton == self:findWidgetAt(x,y) then
            util.play('click')
            self.pressedButton.fn()
        end
        self.pressedButton.state = 'enabled'
        self.pressedButton = nil
    end
end

---@param w number
---@param h number
function Menu:resize(w, h)
    self.backgroundCanvas = nil
    _G.UI_FONT = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardWidth / 4)
    local y = h / 3
    for _, b in ipairs(self.buttons) do
        b:resize(w, h)
        b:setPosition(w / 2, y)
        y = y + (b.radius * 2) + (b.radius / 2)
    end

end

function Menu:draw()
    -- create gradient canvas here so that it is recreated on resize
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.DarkGreen)
    end
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    local ww, wh, _ = love.window.getMode()
    util.setColor('Ivory')
    love.graphics.setFont(_G.UI_FONT)
    util.printCentered('LÕVE Gin Rummy + Poker', 0, 0, ww, wh/3)

    for _, b in ipairs(self.buttons) do
        b:draw()
    end

    do
        local w, h = love.graphics.getDimensions()
        local sx, sy, sw, sh = love.window.getSafeArea()
        love.graphics.rectangle('line', sx, sy, sw, sh)
        love.graphics.print(string.format('getMode %d %d', ww, wh), 100, 100)
        love.graphics.print(string.format('getDimensions %d %d', w, h), 100, 200)
        love.graphics.print(string.format('getSafeArea %d %d %d %d', sx, sy, sw, sh), 100, 300)
        love.graphics.print(string.format('getDPIScale %d', love.window.getDPIScale()), 100, 400)
    end

end

return Menu

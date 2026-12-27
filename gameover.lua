-- gameover.lua

local util = require 'util'

local Scene = require 'scene'
local Button = require 'ui_button'
local Label = require 'ui_label'

require 'colors'

local Gameover = {}
Gameover.__index = Gameover
setmetatable(Gameover, {__index = Scene})

---@param botRoundsWon integer
---@param apeRoundsWon integer
function Gameover.new(botRoundsWon, apeRoundsWon)
    local o = Scene.new('gameover')
    setmetatable(o, Gameover)

    o.backgroundCanvas = nil
    o.menuButton = Button.new({
        state = 'enabled',
        text = 'Menu',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        -- pressing button pops off this scene and baize, returning to menu
        fn = function() PopScene() PopScene() end
    })
    o.buttons = {o.menuButton}

    o.gameoverLabel = Label.new({
        text = 'Game Over',
        foreColor = 'Ivory',
        font = _G.UI_FONT_LARGE,
        state = 'enabled',
    })
    o.resultLabel = Label.new({
        foreColor = 'Ivory',
        state = 'enabled',
    })
    if apeRoundsWon > botRoundsWon then
        o.resultLabel.text = string.format('%s wins %d to %d', _G.APE_NAME, apeRoundsWon, botRoundsWon)
    elseif botRoundsWon > apeRoundsWon then
        o.resultLabel.text = string.format('%s wins %d to %d', _G.BOT_NAME, botRoundsWon, apeRoundsWon)
    else
        o.resultLabel.text = 'Draw'
    end
    o.labels = {o.gameoverLabel, o.resultLabel}

    o:resize(love.graphics.getWidth(), love.graphics.getHeight())

    return o
end

function Gameover:load()
    -- print 'menu loaded'
end

function Gameover:unload()
    -- print 'menu unloaded'
    self.backgroundCanvas = nil
end

---@param key string
function Gameover:keyPressed(key)
    if key == 'q' or key == 'escape' then
        self.menuButton.fn()
    end
end

---@param x number
---@param y number
---@return Widget|Button|nil
function Gameover:findWidgetAt(x, y)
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
function Gameover:mousePressed(x, y, button, istouch, presses)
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
function Gameover:mouseReleased(x, y, button, istouch, presses)
    if self.pressedButton then
        if self.pressedButton == self:findWidgetAt(x,y) then
            self.pressedButton.fn()
        end
        self.pressedButton.state = 'enabled'
        self.pressedButton = nil
    end
end

---@param w number
---@param h number
function Gameover:resize(w, h)
    self.backgroundCanvas = nil
    local y = h / 4
    for _, l in ipairs(self.labels) do
        l:resize(w, h)
        l:setPosition((w / 2) - (l.width / 2), y)
        y = y + (l.height) + (l.height / 2)
    end
    for _, b in ipairs(self.buttons) do
        b:resize(w, h)
        y = y + (b.radius * 2) + (b.radius / 2)
        b:setPosition(w / 2, y)
    end
end

function Gameover:draw()
    -- create gradient canvas here so that it is recreated on resize
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.DarkGreen)
    end
    love.graphics.setColor(1,1,1,1)
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    for _, l in ipairs(self.labels) do
        l:draw()
    end
    for _, b in ipairs(self.buttons) do
        b:draw()
    end

end

return Gameover

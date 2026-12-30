-- menu.lua

local log = require 'log'
local util = require 'util'

local Card = require 'card'
local Scene = require 'scene'
local Pile = require 'pile'
local Label = require 'ui_label'

---@class (exact) Cardshop
---@field __index Cardshop
---@field backgroundCanvas love.Canvas
---@field resultCallback function return Card
---@field cardPressed Card pressed/released/selected by ape using mouse
---@field new function

local Cardshop = {}
Cardshop.__index = Cardshop
setmetatable(Cardshop, {__index = Scene})

---@param cards Card[]
---@param resultCallback function
function Cardshop.new(cards, resultCallback)
    assert(type(cards)=='table')
    assert(type(resultCallback)=='function')

    local o = Scene.new('cardshop')
    setmetatable(o, Cardshop)

    o.backgroundCanvas = nil
    o.cards = cards
    o.resultCallback = resultCallback

    -- ape is used to seeing cards in descending order, so ...
    table.sort(o.cards, function(a, b) return a.ord > b.ord end)

    -- log.info(#o.cards, 'cards displayed in shop')

    o:resize(love.graphics.getWidth(), love.graphics.getHeight())

    return o
end

function Cardshop:load()
    -- log.trace('card shop loaded')
end

function Cardshop:unload()
    -- log.trace('card shop unloaded')
    self.backgroundCanvas = nil
end

---@param key string
function Cardshop:keyPressed(key)
    if key == 'escape' or key == 'backspace' then
        PopScene()
    end
end

---@param x number
---@param y number
---@return Card|nil
function Cardshop:findCardAt(x, y)
    for i, c in ipairs(self.cards) do
        if not c.isCard(c) then
            log.error('Not a card at index', i, 'of', self.stash)
            return nil
        end
        if util.inRect(x, y, c:getRect()) then
            return c
        end
    end
    return nil
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Cardshop:mousePressed(x, y, button, istouch, presses)
    self.cardPressed = self:findCardAt(x, y)    -- may be nil
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Cardshop:mouseReleased(x, y, button, istouch, presses)
    if not self.cardPressed then
        return
    end
    if self.cardPressed == self:findCardAt(x, y) then
        -- mouse is still over card
        if type(self.resultCallback) == 'function' then
            self.resultCallback(self.cardPressed)
        end
        PopScene()
    else
        self.cardPressed = nil
    end
end

---@param w number
---@param h number
function Cardshop:resize(w, h)
    self.backgroundCanvas = nil
    local spacing = _G.SETTINGS.cardWidth * 1.1
    local startX = (w / 2) - (#self.cards - 1) * (spacing / 2) - (_G.SETTINGS.cardWidth / 2)
    for i, c in ipairs(self.cards) do
        assert(Card.isCard(c))
        c:setPosition(
            startX + (i - 1) * spacing,
            (h/2) - (_G.SETTINGS.cardHeight/2)
        )
    end

end

function Cardshop:draw()
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.DarkGreen)
    end
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    local ww, wh, _ = love.window.getMode()
    util.setColor('Ivory')
    love.graphics.setFont(_G.UI_FONT_LARGE)
    util.printCentered('Card Shop', 0, 0, ww, wh/2)

    for i, c in ipairs(self.cards) do
        c:draw()
    end
end

return Cardshop

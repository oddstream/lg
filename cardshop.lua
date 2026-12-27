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
---@field sourcePile Pile
---@field resultCallback function return Card in sourcePile
---@field cardPressed Card pressed/released/selected by ape using mouse
---@field new function

--- ooh look! an iterator!
---@param t table
---@param n integer
---@return function
local function last(t, n)
    local start = math.max(1, #t - n + 1)
    local i = start - 1
    return function()
        i = i + 1
        if i <= #t then
            return i, t[i]
        end
    end
end

local Cardshop = {}
Cardshop.__index = Cardshop
setmetatable(Cardshop, {__index = Scene})

---@param sourcePile Pile
---@param resultCallback function
function Cardshop.new(sourcePile, resultCallback)
    assert(type(sourcePile)=='table')
    assert(type(resultCallback)=='function')

    local o = Scene.new('cardshop')
    setmetatable(o, Cardshop)

    o.backgroundCanvas = nil
    o.sourcePile = sourcePile
    o.resultCallback = resultCallback
    o.cards = {}

    -- which cards to display, and how many?

    -- could display a random selection, but we're trying to reduce the 'play against the
    -- random number generator' gameplay

    -- could display some of the highest value cards, but what if ape
    -- is trying to build a flush, or just needs a low card to make their hand?

    -- could display the most recently discarded cards, which would be topmost in ape's mind
    -- this would be at most two hands of 5 cards, which would fit across screen ok

    -- log.info(#sourcePile.cards, 'cards in sourcePile')

    for _, c in last(sourcePile.cards, 10) do
        -- makes no sense to show the last/top card from discard pile
        if c ~= sourcePile:peek() then
            table.insert(o.cards, c)
        end
        -- nb not reassigning Card ownership
    end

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
    -- reposition cards from self.sourcePile to Baize.discard
    -- log.trace('card shop unloaded')
    for _, c in ipairs(self.sourcePile.cards) do
        c.x = c.owner.x     -- c.owner == Baize.discard
        c.y = c.owner.y
    end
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

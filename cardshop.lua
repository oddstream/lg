-- menu.lua

local log = require 'log'
local util = require 'util'

local Card = require 'card'
local Scene = require 'scene'
local Pile = require 'pile'
local Label = require 'ui_label'

---@class (exact) Cardshop
---@field __index Discard
---@field backgroundCanvas love.Canvas
---@field stash Pile
---@field resultCallback function return index into stash pile of chosen card
---@field new function

local Cardshop = {}
Cardshop.__index = Cardshop
setmetatable(Cardshop, {__index = Scene})

---@param stash Pile
---@param resultCallback function
function Cardshop.new(stash, resultCallback)
    local o = Scene.new('cardshop')
    setmetatable(o, Cardshop)

    o.backgroundCanvas = nil
    o.stash = stash
    o.resultCallback = resultCallback
    o.labels = {}

    log.info(#stash.cards, 'cards in stash')
    stash:shuffle()
    for i = 1, _G.SETTINGS.shopSize do
        local c = stash.cards[i]
        c.invisible = false
        c.prone = false
        -- log.info('shop display card', c)

        local l = Label.new({
            foreColor = 'Ivory',
            state = 'enabled',
            text = tostring(c:value() * _G.SETTINGS.shopMarkup)
        })
        table.insert(o.labels, l)
    end

    -- choose 3? 5? random cards from stash, remember their ord and suit
    -- display cards
    -- label underneath showing value (card value x 100?)
    -- click on a card to buy it and pop back to baize
    -- let jinn.apeScoreThisRound go -ve

    -- you have to buy a card to exit

    o:resize(love.graphics.getWidth(), love.graphics.getHeight())

    return o
end

function Cardshop:load()
    -- log.trace('card shop loaded')
end

function Cardshop:unload()
    -- re-hide all cards in stash and reposition them in stash
    -- log.trace('card shop unloaded')
    for _, c in ipairs(self.stash.cards) do
        c.invisible = true
        c.prone = true
        c.x = c.owner.x     -- c.owner == self.stash
        c.y = c.owner.y
    end
    self.backgroundCanvas = nil
end

---@param key string
function Cardshop:keyPressed(key)
    if key == 'escape' then
        PopScene()
    end
end

---@param x number
---@param y number
---@return Card|nil
function Cardshop:findCardAt(x, y)
    for i = 1, _G.SETTINGS.shopSize do
        local c = self.stash.cards[i]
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
        -- log.info('Cardshop says card selected is', self.cardPressed)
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
    _G.UI_FONT = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardWidth / 4)

    local spacing = _G.SETTINGS.cardWidth * 2
    local startX = (w / 2) - (_G.SETTINGS.shopSize - 1) * (spacing / 2) - (_G.SETTINGS.cardWidth / 2)
    for i = 1, _G.SETTINGS.shopSize do
        local c = self.stash.cards[i]
        assert(Card.isCard(c))
        c:setPosition(
            startX + (i - 1) * spacing,
            (h/2) - (_G.SETTINGS.cardHeight/2)
        )
        log.trace(c, 'at', c.x, c.y)

        local l = self.labels[i]
        l:resize(w,h)
        l:setPosition(c.x + (_G.SETTINGS.cardWidth/2) - (l.width/2), c.y + _G.SETTINGS.cardHeight)
    end
end

function Cardshop:draw()
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.DarkGreen)
    end
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    local ww, wh, _ = love.window.getMode()
    util.setColor('Ivory')
    love.graphics.setFont(_G.UI_FONT)
    util.printCentered('Card Shop', 0, 0, ww, wh/2)

    for i = 1, _G.SETTINGS.shopSize do
        local c = self.stash.cards[i]
        c:draw()
    end

    for _, l in ipairs(self.labels) do
        l:draw()
    end
end

return Cardshop

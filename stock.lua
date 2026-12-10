-- stock.lua

local log = require 'log'

local Pile = require 'pile'
local Card = require 'card'
local util = require 'util'

---@class (exact) Stock: Pile
---@field __index Stock
---@field __tostring function
---@field smallFont love.Font
---@field new function
---@field fill function
---@field shuffle function
---@field layout function(r:Rect)
---@field drawBling function

local Stock = {}
Stock.__index = Stock
setmetatable(Stock, {__index = Pile})

---@return string
function Stock:__tostring()
    return string.format('stock(%d)', #self.cards)
end

---@return Stock
function Stock.new()
    ---@class (exact) Stock: Pile
    local o = Pile.new()
    return setmetatable(o, Stock)
end

---@param packs integer
function Stock:fill(packs)
    for pack = 1, packs do
        for _, ord in ipairs(_G.ALLORDS) do
            for _, suit in ipairs(_G.ALLSUITS) do
                local c = Card.new({
                    pack =pack,
                    ord = ord,
                    suit = suit,
                    prone = true,
                    x = self.x,
                    y = self.y})
                assert(Card.isCard(c))
                Pile.push(self, c)
                -- card owner is assigned in Pile.push
            end
        end
    end
end

function Stock:shuffle()
    -- https://en.wikipedia.org/wiki/Shuffling
    -- https://en.wikipedia.org/wiki/Fisher%E2%80%93Yates_shuffle
    for i = #self.cards, 2, -1 do
        local j = math.random(i)
        if i ~= j then
            self.cards[i], self.cards[j] = self.cards[j], self.cards[i]
        end
    end
end

---@return Card
function Stock:pop()
    return Pile.pop(self)
    -- up to the receiver to flip card up or down
end

---@param c Card
function Stock:push(c)
    c:unselect()
    c:flipDown()	-- receiver determines flip up or down
    Pile.push(self, c)
end

--[[
---@param c Card
function Stock:tapped(c)
    -- TODO don't think we need this function
end
]]

---@param w integer
---@param h integer
function Stock:resize(w, h)
    Pile.resize(self, w, h) -- call base class resize()
    self.smallFont = nil
end

---@param r Rect
function Stock:layout(r)
    self.x = r.x + (r.width / 2) - (_G.SETTINGS.cardWidth / 2)
    self.y = r.y + (r.height / 2) - (_G.SETTINGS.cardHeight / 2)

    self.x = self.x - (_G.SETTINGS.cardWidth * 0.75)
    self:fan()
end

function Stock:drawBling()
    -- draw bling over top card (not pile)
    -- to make bling appear over card when resizing window
    -- or when card is being dragged or transitioning
    if not next(self.cards) then
        return
    end

    if self.smallFont == nil then
        self.smallFont = love.graphics.newFont(_G.ORD_FONT_NAME, _G.SETTINGS.cardHeight / 6)
    end
    love.graphics.setFont(self.smallFont)
    love.graphics.setColor(0,0,0, 0.2)	-- same as cardfactory pips
    local str = tostring(#self.cards)
    local c = self.cards[#self.cards]
    local xoffset, yoffset
    if c:dragging() or c:transitioning() then
        xoffset, yoffset = -1, -1
    else
        xoffset, yoffset = 0, 0
    end
    util.printCentered(str,
        c.x + xoffset,
        c.y + yoffset,
        -- card has no .width or .height
        _G.SETTINGS.cardWidth,
        _G.SETTINGS.cardHeight / 2.5)
end

return Stock

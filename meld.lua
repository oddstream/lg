-- meld.lua

local log = require 'log'

local Card = require 'card'
local Pile = require 'pile'
local util = require 'util'

---@class (exact) Meld : Pile
---@field __index Hand
---@field __tostring function

local Meld = {}
Meld.__index = Meld
setmetatable(Meld, {__index = Pile})

---@return string
function Meld:__tostring()
    return string.format('meld(%d)', #self.cards)
end

---@return Meld
function Meld.new()
    ---@class (exact) Meld: Pile
    local o = Pile.new()
    return setmetatable(o, Meld)
end

---@param c Card
function Meld:push(c)
    assert(Card.isCard(c))
    assert(#self.cards<=5)
    c:flipUp()          -- meld cards are always face up
    Pile.push(self, c)  -- send this card to Pile.push, which will set the owner to this hand
end

---@param c Card
function Meld:insertAfterX(c)
    -- (re)insert c after cards with a smaller value for x
    -- classic 'insert into sorted list' problem
    -- no need for binary search as list is not long
    local i = 1
    while i <= #self.cards and self.cards[i].x <= c.x do
        i = i + 1
    end
    table.insert(self.cards, i, c)
    c.owner = self
    c.meld = 0
end

---@param c Card, has been dragged to a new x,y position in this hand
function Meld:cardDragged(c)
    assert(Card.isCard(c))
    self:removeCard(c)
    self:insertAfterX(c)
end

---@param c Card
function Meld:removeCard(c)
    local idx = self:indexOf(c)     assert(idx)
    Pile.removeByIndex(self, idx)
end

---@param c Card
function Meld:insertCard(c)
    self:insertAfterX(c)
    c:flipUp()
end

-- Meld:layout handled by parent because we are one of many

function Meld:fan()
    -- like Hand.fan(), but without the Card.meld nonsense
    if self.cards == nil or #self.cards == 0 then
        return
    end
    local x, y = self.x, self.y
    for _, c in ipairs(self.cards) do
        c:transitionTo(x, y)
        x = x + (_G.SETTINGS.cardWidth * _G.SETTINGS.fanFactor)
    end
end

function Meld:sort()
    -- lua table.sort is not stable, and we want it to be
    -- like Hand.sort(), but we don't use Card.meld numbers
    table.sort(self.cards,
        function(a, b)
            if a.ord ~= b.ord then
                return a.ord > b.ord    -- decreasing ord
            else
                -- sorts into Unicode code point order Spade, Club, Heart, Diamond
                return a.suit < b.suit
            end
        end)
end

--- returns width of meld pile, which varies with number of cards
---@return number
function Meld:getWidth()
    if self.cards == nil or #self.cards < 2 then
         return _G.SETTINGS.cardWidth
    end
    return #self.cards * (_G.SETTINGS.cardWidth * _G.SETTINGS.fanFactor)
end

function Meld:getRect()
    return self.x, self.y, self:getWidth(), _G.SETTINGS.cardHeight
end

--- override base class Pile:resize() because a Meld can be wider than a stacked Pile
---@param w integer
---@param h integer
function Meld:resize(w, h)
    self.width = self:getWidth()
    self.height = _G.SETTINGS.cardHeight
end

function Meld:draw()
    -- always draw a target rectangle
    util.setColor('DarkGreen')
    local x, y, w, h = self:getRect()
    love.graphics.rectangle('fill', x, y, w, h, _G.SETTINGS.cardRadius, _G.SETTINGS.cardRadius)
end

return Meld
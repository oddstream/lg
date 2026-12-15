-- hand.lua

local log = require 'log'

local Card = require 'card'
local Pile = require 'pile'
local util = require 'util'

---@class (exact) Hand: Pile
---@field __index Hand
---@field __tostring function
---@field size integer
---@field fanFactor number
---@field sel PokerInfo|nil
---@field new function
---@field type string 'bot'|'ape'
---@field flipFunc function
---@field setPosition function
---@field cardDragged function(c:Card)
---@field fan function
---@field sort function
---@field setSize function
---@field getWidth function
---@field getRect function
---@field repositionCards function
---@field numberSelected function
---@field getSelected function
---@field layout function(r:Rect)
---@field update function(dt_seconds:number)

local Hand = {}
Hand.__index = Hand
setmetatable(Hand, {__index = Pile})

---@return string
function Hand:__tostring()
    return string.format('hand(%d)', #self.cards)
end

---@param type string 'bot'|'ape'
---@return Hand
function Hand.new(type)
    ---@class (exact) Hand: Pile
    local o = Pile.new()
    o.type = type
    if type == 'bot' then   -- TODO kludge
        o.flipFunc = Card.flipDown
    else
        o.flipFunc = Card.flipUp
    end
    o.size = 7
    o.fanFactor = 0.75
    return setmetatable(o, Hand)
end

---@param c Card
function Hand:push(c)
    assert(Card.isCard(c))
    self.flipFunc(c)
    -- send this card to Pile.push, which will set the owner to this hand
    Pile.push(self, c)
end

---@param c Card, has been dragged to a new x,y position in this hand
function Hand:cardDragged(c)
    assert(Card.isCard(c))

    local function isSorted()
        for i = 2, #self.cards do
            if self.cards[i].x < self.cards[i - 1].x then
                return false
            end
        end
        return true
    end

    -- we can remove c from this table because we
    -- only need it's x position, not it's index
    local idx = self:indexOf(c)
    assert(idx)
    table.remove(self.cards, idx)
    assert(isSorted())	-- this has failed once under mysterious circumstances

    -- reinsert c after cards with a smaller value for x
    -- classic 'insert into sorted list' problem
    -- no need for binary search as list is not long
    local i = 1
    while i <= #self.cards and self.cards[i].x <= c.x do
        i = i + 1
    end
    table.insert(self.cards, i, c)
    c.owner = self
    self:fan()
end

--- override default Pile behaviour to remove specific card from Hand
---@param c Card
function Hand:removeCard(c)
    local idx = self:indexOf(c)
    assert(idx)
    table.remove(self.cards, idx)
end

---@param c Card
function Hand:insertCard(c)
    -- reinsert c after cards with a smaller value for x
    -- classic 'insert into sorted list' problem
    -- no need for binary search as list is always 10 items long
    local i = 1
    while i <= #self.cards and self.cards[i].x <= c.x do
        i = i + 1
    end
    c:flipUp()
    table.insert(self.cards, i, c)
    c.owner = self
end

---@return number
function Hand:getWidth()
    -- if self.cards == nil or #self.cards == 0 then
    -- 		return 0
    -- end
    -- Hand piles need space for .size + 1 cards
    -- return (#self.cards - 1) * _G.SETTINGS.cardWidth * self.fanFactor + _G.SETTINGS.cardWidth
    return self.size * _G.SETTINGS.cardWidth * self.fanFactor + _G.SETTINGS.cardWidth
end

function Hand:getRect()
    return self.x, self.y, self:getWidth(), _G.SETTINGS.cardHeight
end

---@param r Rect
function Hand:layout(r)
    if self.cards == nil or #self.cards == 0 then
        return
    end
    self.x = r.x + (r.width / 2) - (self:getWidth() / 2)
    local gap = _G.SETTINGS.cardWidth / 2	-- label height, see Label.resize()
    if self.type == 'bot' then	-- TODO kludge ugly code smell
        self.y = r.y + gap
    else
        self.y = r.y + r.height - _G.SETTINGS.cardHeight - gap
    end
    -- self:repositionCards()
    self:fan()
end

function Hand:fan()
    if self.cards == nil or #self.cards == 0 then
        return
    end
    local x = self.x
    for _, c in ipairs(self.cards) do
        local y = self.y
        if c.selected then
            -- lift the card by 15%
            y = y - (_G.SETTINGS.cardHeight * 0.15)
        end
        c:transitionTo(x, y)
        x = x + (_G.SETTINGS.cardWidth * self.fanFactor)
    end
end

function Hand:sort()
    -- lua table.sort is not stable, and we want it to be
    -- sort on decreasing ord then increasing suit
    table.sort(self.cards,
        function(a, b)
            -- attempt to fix 2-pack swap cosmetics
            -- (it didn't work)
            -- if a.ord == b.ord and a.suit == b.suit then return false end
            if a.ord == b.ord then
                -- sorts into Unicode code point order Spade, Club, Heart, Diamond
                return a.suit < b.suit
            end
            return a.ord > b.ord
        end)
    self:fan()
end

---@param n integer
function Hand:setSize(n)
    self.size = n
    -- fanFactor could be computed based on Hand size
    -- for now, 0.75 is good up to Hand size 10
    self.fanFactor = 0.75
end

---@return integer
function Hand:numberSelected()
    -- local n = 0
    -- for _, c in ipairs(self.cards) do
    -- 	if c.selected then n = n + 1 end
    -- end
    -- return n
    if self.sel then
        return #self.sel.cards
    end
    return 0
end

--- create a copy of this hand's cards, for passing to poker type function
---@param what string 'all'|'selected'|nil
---@return Card[]
function Hand:createCopy(what)
    what = what or 'all'
    local arr = {}
    if what == 'selected' then
        for _, c in ipairs(self.cards) do
            if c.selected then
                table.insert(arr, c)
            end
        end
    else
        for _, c in ipairs(self.cards) do
            table.insert(arr, c)
        end
    end
    return arr
end

--[[
---@return Card[]
function Hand:getSelected()
    local arr = {}
    for _, c in ipairs(self.cards) do
        if c.selected then
            table.insert(arr, {ord=c.ord, suit=c.suit})
        end
    end
    return arr
end
]]

--- override base class Pile:resize() because Hand is wider than a stacked Pile
---@param w integer
---@param h integer
function Hand:resize(w, h)
    self.width = self:getWidth()
    self.height = _G.SETTINGS.cardHeight
end

function Hand:draw()
    util.setColor('DarkGreen')
    local x, y, w, h = self:getRect()
    love.graphics.rectangle('fill', x, y, w, h, _G.SETTINGS.cardRadius, _G.SETTINGS.cardRadius)
end

return Hand

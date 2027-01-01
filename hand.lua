-- hand.lua

local log = require 'log'

local Card = require 'card'
local Pile = require 'pile'
local util = require 'util'

---@class (exact) Hand : Pile
---@field __index Hand
---@field __tostring function
---@field size integer
---@field meldScore integer sum of all found melds in this hand's cards
---@field deadwood integer sum of all card score in this hand's deadwood
---@field strs string[] explanations of melds and their scores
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
    if type == 'ape' or _G.DEBUGGING then
        o.flipFunc = Card.flipUp
    else
        o.flipFunc = Card.flipDown
    end
    o.size = 10 -- same as GR, enough for two five-card hands (7 doesn't work with meldomatic)
    o.meldScore = 0
    o.deadwood = 0
    return setmetatable(o, Hand)
end

---@param c Card
function Hand:push(c)
    assert(Card.isCard(c))
    self.flipFunc(c)
    -- send this card to Pile.push, which will set the owner to this hand
    Pile.push(self, c)
end

---@param c Card
function Hand:insertAfterX(c)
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
function Hand:cardDragged(c)
    assert(Card.isCard(c))

    -- local function isSorted()
    --     for i = 2, #self.cards do
    --         if self.cards[i].x < self.cards[i - 1].x then
    --             return false
    --         end
    --     end
    --     return true
    -- end

    -- we can remove c from this table because we
    -- only need it's x position, not it's index
    self:removeCard(c)
    self:insertAfterX(c)
end

---@param c Card
function Hand:removeCard(c)
    local idx = self:indexOf(c)     assert(idx)
    Pile.removeByIndex(self, idx)
end

---@param c Card
function Hand:insertCard(c)
    self:insertAfterX(c)
    c:flipUp()
end

--- returns width of hand pile, wide enough to hold .size + 1 cards
---@return number
function Hand:getWidth()
    -- if self.cards == nil or #self.cards == 0 then
    --      return _G.SETTINGS.cardWidth
    -- end
    -- Hand piles need space for .size + 1 cards
    return self.size * _G.SETTINGS.cardWidth * _G.SETTINGS.fanFactor + _G.SETTINGS.cardWidth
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
    local gap = _G.SETTINGS.cardWidth / 2
    if self.type == 'bot' then	-- TODO kludge ugly code smell
        self.y = r.y + gap
    else
        self.y = r.y + r.height - _G.SETTINGS.cardHeight - gap
    end
    self:fan()
end

function Hand:fan()
    if self.cards == nil or #self.cards == 0 then
        return
    end
    local x = self.x
    for _, c in ipairs(self.cards) do
        local y = self.y
        if not c.prone then
            if c.meld > 0 and c.meld < 6 then
                if c.meld % 2 ~= 0 then
                    -- odd, lift the card by 15%
                    y = y - (_G.SETTINGS.cardHeight * 0.1)
                end
            elseif c.meld == 6 then
                -- drop the card by 10%
                y = y + (_G.SETTINGS.cardHeight * 0.1)
            end
        end
        c:transitionTo(x, y)
        x = x + (_G.SETTINGS.cardWidth * _G.SETTINGS.fanFactor)
    end
end

function Hand:sort()
    -- lua table.sort is not stable, and we want it to be
    table.sort(self.cards,
        function(a, b)
            if a.meld ~= b.meld then
                return a.meld < b.meld  -- increasing meld
            elseif a.ord ~= b.ord then
                return a.ord > b.ord    -- decreasing ord
            else
                -- sorts into Unicode code point order Spade, Club, Heart, Diamond
                return a.suit < b.suit
            end
        end)
end

--- override base class Pile:resize() because Hand is wider than a stacked Pile
---@param w integer
---@param h integer
function Hand:resize(w, h)
    self.width = self:getWidth()
    self.height = _G.SETTINGS.cardHeight
end

function Hand:draw()
    -- util.setColor('DarkGreen')
    -- local x, y, w, h = self:getRect()
    -- love.graphics.rectangle('fill', x, y, w, h, _G.SETTINGS.cardRadius, _G.SETTINGS.cardRadius)
end

return Hand

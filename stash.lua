-- stash.lua

local log = require 'log'

local Pile = require 'pile'

---@class (exact) Stash: Pile
---@field __index Stash
---@field __tostring function
---@field new function
---@field push function
---@field pop function
---@field layout function(r:Rect)

local Stash = {}
Stash.__index = Stash
setmetatable(Stash, {__index = Pile})

---@return string
function Stash:__tostring()
    return string.format('discard(%d)', #self.cards)
end

---@return Stash
function Stash.new()
    ---@class (exact) Stash: Pile
    local o = Pile.new()
    return setmetatable(o, Stash)
end

function Stash:push(c)
    c:unselect()
    c.invisible = true
    Pile.push(self, c)
end

---@return Card
function Stash:pop()
    local c = Pile.pop(self)
    c.invisible = false
    return c
end

---@param r Rect
function Stash:layout(r)
    -- hidden underneath the stock pile
    self.x = r.x + (r.width / 2) - (_G.SETTINGS.cardWidth / 2)
    self.y = r.y + (r.height / 2) - (_G.SETTINGS.cardHeight / 2)

    self.x = self.x - (_G.SETTINGS.cardWidth * 0.75)
    -- self.x = r.x + r.width + _G.SETTINGS.cardWidth
    -- self.y = r.height / 2 - _G.SETTINGS.cardHeight / 2
end

-- update, draw handled by Pile

return Stash

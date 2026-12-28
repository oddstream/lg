-- stock.lua

local bit = require("bit")
local band, bor, lshift = bit.band, bit.bor, bit.lshift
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

    ---@param id integer
    ---@return integer, integer
    local function card_to_mask(id)
        if id < 32 then
            return lshift(1, id), 0
        else
            return 0, lshift(1, id - 32)
        end
    end

    for pack = 1, packs do
        for ord = 2, 14 do
            for _, suit in ipairs(_G.ALLSUITS) do
                local c = Card.new({
                    pack = pack,
                    ord = ord,
                    ordinal = Card.ord2ordinal(ord),
                    score = Card.ord2score(ord),
                    suit = suit,
                    prone = true,
                    x = self.x,
                    y = self.y})
                assert(Card.isCard(c))
                -- card owner is assigned in Pile.push
                Pile.push(self, c)
                -- each card gets a unique bit set in a mask for use in Poker.meldomatic()
                c.bit_lo, c.bit_hi = card_to_mask(#self.cards-1) -- 1,0 to 0,524288
            end
        end
    end
    -- log.info(self.cards[1].bit_lo, ':', self.cards[1].bit_hi)
    -- log.info(self.cards[#self.cards].bit_lo, ':', self.cards[#self.cards].bit_hi)
end

---@return Card
function Stock:pop()
    return Pile.pop(self)
    -- up to the receiver to flip card up or down
end

---@param c Card
function Stock:push(c)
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

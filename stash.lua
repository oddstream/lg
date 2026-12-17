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
    c.hidden = true
    Pile.push(self, c)
end

---@return Card
function Stash:pop()
    local c = Pile.pop(self)
    c.hidden = false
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

--[[
    o.cardshopButton = Button.new({
        state = 'disabled',
        text = 'Shop',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = function()
                if next(o.stash.cards) then
                    return 'enabled'
                else
                    return 'disabled'
                end
            end,
            ['apeDiscard']      = 'hidden',
            ['botPlayOrDraw']   = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'hidden',
        },
        fn = function()
            TransitionToScene(Cardshop.new(o.stash,
                ---@param c Card
                function(c)
                    -- log.info('card returned is', c)
                    local idx = o.stash:indexOf(c)
                    assert(idx, 'Cannot find card selected in shop in stash')
                    o.stash:removeByIndex(idx)
                    o.apeHand:push(c)
                    o.jinn:notifyCardMove(c, o.stash, o.apeHand)
                    -- o.jinn setState apeDiscard handled by notifyCardMove
                    local cost = math.pow(c.score, 2) * 2
                    o.jinn.apeScoreThisRound = o.jinn.apeScoreThisRound - cost
                    Fly.new(o.apeHand,
                        o.apeScoreLabel,
                        string.format('-%d', cost),
                        function()
                            o.apeScoreLabel.text = string.format('Ape %d', o.jinn.apeScoreThisRound)
                        end
                    )
                end)
            )
        end,
    })
    table.insert(o.buttons, o.cardshopButton)

]]
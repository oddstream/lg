-- jinn.lua

-- The computing scientist’s main challenge is not to get confused by the complexities of his own making. — E. W. Dijkstra

-- for a singleton pattern in Lua 5.1,
-- a module is naturally singleton-like:
-- require caches the module’s returned value in package.loaded

local log = require 'log'

local poker = require 'poker'
local Card  = require 'card'
local Flash = require 'ui_flash'
local Gameover = require 'gameover'
local util = require 'util'

---@class (exact) Jinn
---@field __index Jinn
---@field __tostring function
---@field baize table
---@field state 'setup'|'recall'|'apeKnockOrDraw'|'apeDiscard'|'botKnockOrDraw'|'botDiscard'|'cashout'|'gameover'
---@field round integer
---@field rounds integer
---@field botRoundsWon integer
---@field apeRoundsWon integer
---@field botTotalScore integer
---@field apeTotalScore integer
---@field botScoreThisRound integer
---@field apeScoreThisRound integer
---@field botDiscardBonus integer
---@field apeDiscardBonus integer
---@field new function
---@field setState function
---@field handChanged function
---@field botHandChanged function
---@field apeHandChanged function
---@field isAllowed function
---@field notifyCardMove function
---@field notifyCardTapped function
---@field action function
---@field knock function
local Jinn = {}
Jinn.__index = Jinn

---@return string
function Jinn:__tostring()
    return self.state
end

---@param baize Baize
---@param rounds integer
---@return Jinn
function Jinn.new(baize, rounds)
    local o = {
        baize = baize,
        state = 'setup',
        round = 0,	-- first setup bumps this to 1
        rounds = rounds,
        botRoundsWon = 0,
        apeRoundsWon = 0,
        botTotalScore = 0,
        apeTotalScore = 0,
        botScoreThisRound = 0,
        apeScoreThisRound = 0,
    }
    return setmetatable(o, Jinn)
end

---@param state 'setup'|'recall'|'apeKnockOrDraw'|'apeDiscard'|'botKnockOrDraw'|'botDiscard'|'cashout'|'gameover'
function Jinn:setState(state)
    self.state = state
    if state == 'apeKnockOrDraw' then
        self.baize:undoPush()
    end
end

--- this doesn't belong in Jinn
---@param cards Card[]
---@return integer, integer, string[]
function Jinn:findMelds(cards)
    -- all cards in the hand into deadwood (meld 6)
    for _, c in ipairs(cards) do
        c.meld = 6
    end

    local meldScore = 0
    local info
    local meld = 0
    ---@type string[]
    local strs = {}

    repeat
        -- make an array of all the deadwood cards
        local arr = {}
        for _, c in ipairs(cards) do
            if c.meld == 6 then
                arr[#arr + 1] = c
            end
        end
        if #arr == 0 then break end

        -- find best poker hand in deadwood cards
        info = poker.findBestHand(arr)
        if info.handType == 'High Card' then break end

        meld = meld + 1
        -- mark the cards in the best poker hand
        for _, c in ipairs(info.cards) do
            c.meld = meld
        end
        meldScore = meldScore + info.score
        strs[#strs+1] = string.format('%s %d x %d = %d',
            info.handType,
            info.scoreSum,
            info.multiplier,
            info.score)
    until false

    -- sum the deadwood card scores
    local deadwood = 0
    for _, c in ipairs(cards) do
        if c.meld == 6 then
            deadwood = deadwood + c.score
        end
    end
    return meldScore, deadwood, strs
end

--- this doesn't belong in Jinn, or Baize
function Jinn:handChanged(hand)
    hand.meldScore, hand.deadwood, hand.strs = self:findMelds(hand.cards)
    hand:sort()
    hand:fan()
end

--- this doesn't belong in Jinn, or Baize
function Jinn:botHandChanged()
    util.play('move' .. tostring(math.random(1,4)))
    self:handChanged(self.baize.botHand)
    for i = 1, 5 do
        self.baize.botHandLabels[i].text = self.baize.botHand.strs[i] or ''
    end
    -- self.baize.botHandTotalLabel.text = string.format('Total %d', self.baize.botHand.meldScore)
    self.baize.botHandTotalLabel.text = string.format('Total %d x %d = %s',
        self.baize.botHand.meldScore,
        self.botDiscardBonus,
        util.formatThousands(self.baize.botHand.meldScore * self.botDiscardBonus))
    -- log.info('bot hand score', self.baize.botHand.meldScore, 'deadwood', self.baize.botHand.deadwood)
end

--- this doesn't belong in Jinn, or Baize
function Jinn:apeHandChanged()
    util.play('move' .. tostring(math.random(1,4)))
    self:handChanged(self.baize.apeHand)
    for i = 1, 5 do
        self.baize.apeHandLabels[i].text = self.baize.apeHand.strs[i] or ''
    end
    -- self.baize.apeHandTotalLabel.text = string.format('Total %d', self.baize.apeHand.meldScore)
    self.baize.apeHandTotalLabel.text = string.format('Total %d x %d = %s',
        self.baize.apeHand.meldScore,
        self.apeDiscardBonus,
        util.formatThousands(self.baize.apeHand.meldScore * self.apeDiscardBonus))
    -- log.info('ape hand meld score', self.baize.apeHand.meldScore, 'deadwood', self.baize.apeHand.deadwood)
end

---@param card Card
---@param from Pile
---@param to Pile
---@return boolean
function Jinn:isAllowed(card, from, to)
    if (self.state == 'apeKnockOrDraw')
        and (from == self.baize.stock or from == self.baize.discard)
        and (to == self.baize.apeHand)
        then return true
    end
    if (self.state == 'apeDiscard')
        and (from == self.baize.apeHand)
        and (to == self.baize.discard)
        then return true
    end
    return false
end

---@param card Card
---@param from Pile
---@param to Pile
function Jinn:notifyCardMove(card, from, to)
    if self.state == 'apeKnockOrDraw'
        and (from == self.baize.stock or from == self.baize.discard)
        and to == self.baize.apeHand
    then
        self:apeHandChanged()
        self.state = 'apeDiscard'
    elseif self.state == 'apeDiscard'
        and from == self.baize.apeHand
        and to == self.baize.discard
    then
        self.apeDiscardBonus = self.apeDiscardBonus + card.score
        self:apeHandChanged()
        self:setState 'botKnockOrDraw'
    end
end

---@param card Card
---@deprecated
function Jinn:notifyCardTapped(card)
    if card.owner == self.baize.apeHand then
        self:apeHandChanged()
    end
end

function Jinn:knock()
    -- ape or bot has pressed the knock button
    -- show bot cards
    -- goto cashout state

    for _, c in ipairs(self.baize.botHand.cards) do
        c:flipUp()
    end
    self.baize.botHand:fan()    -- reposition cards to show melds

    -- cashout state enables the bot hand type label
    self:setState 'cashout'
end

function Jinn:cashout()
    -- ape has pressed the cashout button

    self.botScoreThisRound = self.baize.botHand.meldScore * self.botDiscardBonus
    self.apeScoreThisRound = self.baize.apeHand.meldScore * self.apeDiscardBonus

    if self.botScoreThisRound > self.apeScoreThisRound then
        Flash.new(string.format('Bot wins round'))
        self.botRoundsWon = self.botRoundsWon + 1
        -- Fly.new(self.baize.botHand,
        --     self.baize.botRoundsWonLabel,
        --     '+1',
        --     function()
        --         self.baize.botRoundsWonLabel.text = string.format('Bot %d', self.botRoundsWon)
        --     end
        -- )
    elseif self.apeScoreThisRound > self.botScoreThisRound then
        Flash.new(string.format('Ape wins round'))
        self.apeRoundsWon = self.apeRoundsWon + 1
        -- Fly.new(self.baize.apeHand,
        --     self.baize.apeRoundsWonLabel,
        --     '+1',
        --     function()
        --         self.baize.apeRoundsWonLabel.text = string.format('Ape %d', self.apeRoundsWon)
        --     end
        -- )
    else
        Flash.new('Round drawn')
    end

    self.botTotalScore = self.botTotalScore + self.botScoreThisRound
    self.apeTotalScore = self.apeTotalScore + self.apeScoreThisRound

    if self.round == self.rounds then
        self:setState 'gameover'
    else
        self:setState 'recall'
    end
end

function Jinn:action()

    if self.state == 'setup' then
        self.round = self.round + 1
        self.botScoreThisRound = 0
        self.apeScoreThisRound = 0

        self.botDiscardBonus = 0
        self.apeDiscardBonus = 0

        self.baize:deal()
        self:botHandChanged()
        self:apeHandChanged()

        self.baize.undoStack = {}

        self.baize.roundLabel.text = string.format('Round %d of %d', self.round, self.rounds)
        self.baize.botRoundsWonLabel.text = string.format('Bot %d',self.botRoundsWon)
        self.baize.apeRoundsWonLabel.text = string.format('Ape %d',self.apeRoundsWon)

        if self.round % 2 == 0 then
            self:setState 'botKnockOrDraw'  -- bot goes first on round 2
        else
            self:setState 'apeKnockOrDraw'  -- ape goes first on round 1
        end

        Flash.new(string.format('Round %d', self.round))

    elseif self.state == 'recall' then
        self.baize:recall()
        self:setState 'setup'

    elseif self.state == 'gameover' then
        util.play('complete')
        -- log.info('bot total score', self.botTotalScore, 'average', self.botTotalScore / self.rounds)
        -- log.info('ape total score', self.apeTotalScore, 'average', self.apeTotalScore / self.rounds)
        Flash.new('Game over')
        TransitionToScene(Gameover.new(self.botRoundsWon, self.apeRoundsWon))

    elseif self.state == 'botKnockOrDraw' then
        -- bot must draw a card from stock or discard, or knock

        if self.baize.botHand.deadwood == 0 and self.baize.botHand.meldScore > self.baize.apeHand.meldScore then
            -- cheat - keep playing if ape score > bot score
            Flash.new('Bot knocks')
            self:knock()
        elseif self.baize.botHand.deadwood <= 10
            and self.baize.botHand.meldScore > self.baize.apeHand.meldScore
            and self.botRoundsWon < self.apeRoundsWon then
            -- aggressive cheat (if losing) hence deliberate !
            Flash.new('Bot knocks!')
            self:knock()
        elseif self.baize.botHand.deadwood <= 10 and self.baize.botHand.meldScore >= 2000 then
            Flash.new('Bot knocks')
            self:knock()
        elseif not next(self.baize.stock.cards) then
            Flash.new('Stock empty')
            self:knock()
        else
            -- move a card from stock or discard to botHand
            -- create a copy of hand, add peeked stock card, test (cheat)
            -- create a copy of hand, add peeked discard card, test
            -- use best source, or highest ord if a tie
            local stockScore, discardScore = 0, 0

            local arr = self.baize.botHand:createCopy()
            local sc = self.baize.stock:peek()
            if sc then
                table.insert(arr, sc)
                stockScore, _, _ = self:findMelds(arr)
            end
            for _, c in ipairs(arr) do c.meld = 0 end   -- stops green cards in discard/stock

            arr = self.baize.botHand:createCopy()
            local dc = self.baize.discard:peek()
            if dc then
                table.insert(arr, dc)
                discardScore, _, _ = self:findMelds(arr)
            end
            for _, c in ipairs(arr) do c.meld = 0 end   -- stops green cards in discard/stock

            if stockScore > 0 or discardScore > 0 then
                if stockScore > discardScore then
                    self.baize.botHand:push(self.baize.stock:pop())
                elseif discardScore > stockScore then
                    self.baize.botHand:push(self.baize.discard:pop())
                else
                    -- choosing stock or discard makes no difference,
                    -- so pick the highest ranked card
                    if sc.ord > dc.ord then
                        self.baize.botHand:push(self.baize.stock:pop())
                    else
                        self.baize.botHand:push(self.baize.discard:pop())
                    end
                end
                self:botHandChanged()
                self:setState 'botDiscard'
            else
                log.error('Bot cannot draw a card')
                Flash.new('Bot cannot draw a card')
                self:knock()
            end
        end

    elseif self.state == 'botDiscard' then

        -- do not fiddle with the ape hand, as it will change the ape card meld numbers
        -- so don't discard a card that would be helpful to ape
        -- that would be cheating, anyway

        -- removing a deadwood card won't affect score, so start with them
        -- only look at all cards if there is no deadwood
        -- TODO don't discard if #cards > 4 and there are 4 of one suit
        -- TODO don't discard if #cards > 3 and there are 3 of one suit
        -- finally, discard card with lowest rank/ord

        local hand = self.baize.botHand
        local cards = hand.cards
        local discardIndex = 0

        if hand.deadwood == 0 then
            local bestScore = 0
            for i = 1, #cards do
                local arr = {}
                for j, c in ipairs(cards) do
                    if i  ~= j then
                        arr[#arr+1] = c
                    end
                end
                local score, _, _ = self:findMelds(arr)
                if score >= bestScore then  -- try to discard rightmost (smallest ord)
                    bestScore = score
                    discardIndex = i
                end
            end
            for _, c in ipairs(cards) do c.meld = 0 end   -- stops green cards in discard/stock
        else
            -- cards have been sorted into increasing meld order and decreasing ord
            -- so smallest ranked deadwood card will be the last card
            discardIndex = #cards
--[[
            -- count the deadwood cards
            local nd = 0
            local suitFreq = {}
            for _, c in ipairs(cards) do
                if c.meld == 6 then
                    nd = nd + 1
                    suitFreq[c.suit] = (suitFreq[c.suit] or 0) + 1
                end
            end
            -- for i,v in pairs(suitFreq) do log.info(i, v) end
            if nd > 3 then
                -- suitFreq is unordered key=value pairs, cannot be sorted directly
                local rarestSuit, lowestCount
                for k,v in pairs(suitFreq) do
                    if rarestSuit == nil then
                        rarestSuit = k
                        lowestCount = v
                    else
                        if v < lowestCount then
                            lowestCount = v
                            rarestSuit = k
                        end
                    end
                end
                -- find the card with the lowest ord that has the rarest suit
                for i=#cards, 1, -1 do
                    if cards[i].meld ~= 6 then break end
                    if cards[i].suit == rarestSuit then
                        discardIndex = i
                        log.info('discard', tostring(cards[i]))
                        break
                    end
                end
            end
]]
        end

        if discardIndex == 0 then
            log.warn('discardIndex is 0')
            discardIndex = #cards
        end

        local c = hand:removeByIndex(discardIndex)
        -- log.info('bot discards', util.card(c), 'meld', c.meld)
        self.baize.discard:push(c)
        self.botDiscardBonus = self.botDiscardBonus + c.score
        self:botHandChanged()
        self:setState 'apeKnockOrDraw'

    elseif self.state == 'apeKnockOrDraw' then
        -- waiting for ape, do nothing
        if not next(self.baize.stock.cards) then
            Flash.new('Stock empty')
            self:knock()
        end

    elseif self.state == 'apeDiscard' then
        -- waiting for ape to discard, do nothing

    elseif self.state == 'cashout' then
        -- er, do nothing, waiting for ape to admire purdy cards then press cashout button
    end

end

return Jinn

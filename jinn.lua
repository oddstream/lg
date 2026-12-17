-- jinn.lua

-- The computing scientist’s main challenge is not to get confused by the complexities of his own making. — E. W. Dijkstra

-- for a singleton pattern in Lua 5.1,
-- a module is naturally singleton-like:
-- require caches the module’s returned value in package.loaded

local log = require 'log'

local poker = require 'poker'
local Card  = require 'card'
local Flash = require 'ui_flash'
local Fly = require 'ui_fly'
local Gameover = require 'gameover'
local util = require 'util'

local stateMessages = {
    ['setup'] = 'Setup',
    ['recall'] = 'Recall cards to stock',
    ['apeKnockOrDraw'] = 'Draw a card or Knock',
    ['apeDiscard'] = 'Discard a card',
    ['botKnockOrDraw'] = 'Bot is thinking',
    ['botDiscard'] = 'Bot is thinking',
    ['cashout'] = 'Cashout',
    ['gameover'] = 'Game Over',
}

---@class (exact) Jinn
---@field __index Jinn
---@field __tostring function
---@field baize table
---@field state 'setup'|'recall'|'apeKnockOrDraw'|'apeDiscard'|'botKnockOrDraw'|'botDiscard'|'cashout'|'gameover'
---@field rounds integer
---@field round integer
---@field hand integer
---@field botRoundsWon integer
---@field apeRoundsWon integer
---@field botTotalScore integer
---@field apeTotalScore integer
---@field botScoreThisRound integer
---@field apeScoreThisRound integer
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
    local o = {baize = baize,
        state = 'setup',
        rounds = rounds,
        round = 0,	-- first setup bumps this to 1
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
    local sel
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
        -- find best poker hand in deadwood cards
        if #arr > 0 then
            sel = poker.findBestHand(arr)
            if sel.handType ~= 'High Card' then
                meld = meld + 1
                -- mark the cards in the best poker hand
                for _, c in ipairs(sel.cards) do
                    c.meld = meld
                end
                meldScore = meldScore + sel.score
                strs[#strs+1] = string.format('%s %d x %d = %d',
                    sel.handType,
                    sel.cardScoreSum,
                    sel.multiplier,
                    sel.score
                )
            end
        end
    until #arr == 0 or sel.handType == 'High Card'
    -- sum the deadwood card scores
    local deadwood = 0
    for _, c in ipairs(cards) do
        if c.meld == 6 then
            deadwood = deadwood + c.score
        end
    end
    return meldScore, deadwood, strs
end

--- this doesn't belong in Jinn
function Jinn:handChanged(hand)
    hand.meldScore, hand.deadwood, hand.strs = self:findMelds(hand.cards)
    hand:sort()
    hand:fan()
end

--- this doesn't belong in Jinn
function Jinn:botHandChanged()
    self:handChanged(self.baize.botHand)
    log.info('bot hand score', self.baize.botHand.meldScore, 'deadwood', self.baize.botHand.deadwood)
    for i = 1, 5 do
        self.baize.botHandLabels[i].text = self.baize.botHand.strs[i] or ''
    end
    -- log.info('bot hand score', self.baize.botHand.meldScore, 'deadwood', self.baize.botHand.deadwood)
end

--- this doesn't belong in Jinn
function Jinn:apeHandChanged()
    self:handChanged(self.baize.apeHand)
    for i = 1, 5 do
        self.baize.apeHandLabels[i].text = self.baize.apeHand.strs[i] or ''
    end
    -- log.info('ape hand score', self.baize.apeHand.meldScore, 'deadwood', self.baize.apeHand.deadwood)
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

    self.botScoreThisRound = self.baize.botHand.meldScore - self.baize.botHand.deadwood
    self.apeScoreThisRound = self.baize.apeHand.meldScore - self.baize.apeHand.deadwood

    if self.botScoreThisRound > self.apeScoreThisRound then
        Flash.new(string.format('Bot Wins Round'))
        self.botRoundsWon = self.botRoundsWon + 1
        Fly.new(self.baize.botHand,
            self.baize.botRoundsWonLabel,
            '+1',
            function()
                self.baize.botRoundsWonLabel.text = string.format('Bot %d', self.botRoundsWon)
            end
        )
    elseif self.apeScoreThisRound > self.botScoreThisRound then
        Flash.new(string.format('Ape Wins Round'))
        self.apeRoundsWon = self.apeRoundsWon + 1
        Fly.new(self.baize.apeHand,
            self.baize.apeRoundsWonLabel,
            '+1',
            function()
                self.baize.apeRoundsWonLabel.text = string.format('Ape %d', self.apeRoundsWon)
            end
        )
    else
        Flash.new('Round Drawn')
    end

    self.botTotalScore = self.botTotalScore + self.botScoreThisRound
    self.apeTotalScore = self.apeTotalScore + self.apeScoreThisRound

    if  self.round == self.rounds then
        self:setState 'gameover'
    else
        self:setState 'recall'
    end
end

function Jinn:action()

    self.baize.stateLabel.text = stateMessages[self.state]

    if self.state == 'setup' then
        self.round = self.round + 1
        self.hand = 1
        self.botScoreThisRound = 0
        self.apeScoreThisRound = 0

        self.baize:deal()
        self:botHandChanged()
        self:apeHandChanged()

        self.baize.roundLabel.text = string.format('Round %d of %d', self.round, self.rounds)

        self.baize.botRoundsWonLabel.text = string.format('Bot %d',self.botRoundsWon)
        self.baize.apeRoundsWonLabel.text = string.format('Ape %d',self.apeRoundsWon)

        -- self.baize.botTotalScoreLabel.text = string.format('Bot %d',self.botTotalScore)
        -- self.baize.apeTotalScoreLabel.text = string.format('Ape %d',self.apeTotalScore)

        if self.hand % 2 == 0 then
            self:setState 'botKnockOrDraw'
        else
            self:setState 'apeKnockOrDraw'
        end

        Flash.new(string.format('Starting Round %d', self.round))
    elseif self.state == 'recall' then
        self.baize:recall()
        self:setState 'setup'
    elseif self.state == 'gameover' then
        Flash.new('Game Over')
        TransitionToScene(Gameover.new(self.botRoundsWon, self.apeRoundsWon))
    elseif self.state == 'apeKnockOrDraw' then
        -- waiting for ape, do nothing
        if not next(self.baize.stock.cards) then
            self:knock()
        end
    elseif self.state == 'apeDiscard' then
        -- waiting for ape to discard, do nothing
    elseif self.state == 'botKnockOrDraw' then
        -- bot must draw a card from stock or discard, or knock

        if  self.baize.botHand.deadwood < 10 then
            self:knock()
        elseif not next(self.baize.stock.cards) then
            self:knock()
        else
            -- move a card from stock or discard to botHand
            -- create a copy of hand, add peeked stock card, test (cheat)
            -- create a copy of hand, add peeked discard card, test
            -- use best source, or highest ord if a tie
            local stockScore, stockDeadwood, discardScore, discardDeadwood = 0, 0, 0, 0

            local arr = self.baize.botHand:createCopy()
            local sc = self.baize.stock:peek()
            if sc then
                table.insert(arr, sc)
                stockScore, stockDeadwood = self:findMelds(arr)
            end

            arr = self.baize.botHand:createCopy()
            local dc = self.baize.discard:peek()
            if dc then
                table.insert(arr, dc)
                discardScore, discardDeadwood = self:findMelds(arr)
            end

            if stockScore - stockDeadwood > 0 or discardScore - discardDeadwood > 0 then
                if stockScore  - stockDeadwood > discardScore  - discardDeadwood then
                    self.baize.botHand:push(self.baize.stock:pop())
                elseif discardScore  - discardDeadwood > stockScore - stockDeadwood then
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

        -- discard the lowest (rightmost) card in full hand that isn't in a meld
        -- and doesn't improve the next ape hand (cheat)
        -- if there is no deadwood, then the discard candidates are all those
        -- cards that do raise the ape score/lower the bot score the least
        local discardCandidates = {}
        for _, c in ipairs(self.baize.botHand.cards) do
            if c.meld == 6 then
                discardCandidates[#discardCandidates+1] = c
            end
        end
        if not next(discardCandidates) then
            log.warn('no discard candidates')
            discardCandidates = self.baize.apeHand:createCopy()
        else
            log.info('discard candidates', util.cards(discardCandidates))
        end

        local lowestApeScore = 99999
        local lowestCard = nil
        for _, c in ipairs(discardCandidates) do
            local arr = self.baize.apeHand:createCopy()
            table.insert(arr, c)
            local score, dead = self:findMelds(arr)
            if score - dead < lowestApeScore then
                lowestApeScore = score - dead
                lowestCard = c
            end
        end

        local discardIndex = 0
        if lowestCard then
            for i, c in ipairs(self.baize.botHand.cards) do
                -- allow for multiple packs
                if c.ord == lowestCard.ord and c.suit == lowestCard.suit then
                    discardIndex = i
                    break
                end
            end
        else
            log.warn('lowestCard is nil')
        end

        if discardIndex == 0 then
            log.warn('discardIndex is 0')
            discardIndex = #self.baize.botHand.cards
        end

        local c = self.baize.botHand:removeByIndex(discardIndex)
        log.info('bot discards', util.card(c))
        self.baize.discard:push(c)
        self:botHandChanged()
        self:setState 'apeKnockOrDraw'
    elseif self.state == 'cashout' then
        -- er, do nothing, waiting for ape to digest purdy cards then press cashout button
    end

    self.baize.stateLabel.text = stateMessages[self.state]

end

return Jinn

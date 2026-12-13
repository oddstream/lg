-- jinn.lua

-- The computing scientist’s main challenge is not to get confused by the complexities of his own making. — E. W. Dijkstra

-- for a singleton pattern in Lua 5.1,
-- a module is naturally singleton-like:
-- require caches the module’s returned value in package.loaded

local log = require 'log'

local poker = require 'poker with tie break'
local Card  = require 'card'
local Flash = require 'ui_flash'
local Fly = require 'ui_fly'
local Gameover = require 'gameover'
local util = require 'util'

local stateMessages = {
    ['setup'] = 'Setup',
    ['recall'] = 'Recall cards to stock',
    ['apePlayOrDraw'] = 'Draw a card or Play',
    ['apeDiscard'] = 'Discard a card',
    ['botPlayOrDraw'] = '',
    ['botDiscard'] = '',
    ['cashout'] = 'Cashout',
    ['gameover'] = 'Game Over',
}

---@class (exact) Jinn
---@field __index Jinn
---@field __tostring function
---@field baize table
---@field state 'setup'|'recall'|'apePlayOrDraw'|'apeDiscard'|'botPlayOrDraw'|'botDiscard'|'cashout'|'gameover'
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
---@field isAllowed function
---@field canToggleSelect function
---@field notifyCardMove function
---@field notifyCardTapped function
---@field action function
---@field play function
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

---@param state 'setup'|'recall'|'apePlayOrDraw'|'apeDiscard'|'botPlayOrDraw'|'botDiscard'|'cashout'|'gameover'
function Jinn:setState(state)
    self.state = state
end

function Jinn:autoSelect()
    local hand = self.baize.apeHand
    local arr = hand:createCopy('all')
    hand.sel = poker.handTypeEx(arr)
    for _, c in ipairs(hand.cards) do
        c:unselect()
    end
    for _, cs in ipairs(hand.sel.cards) do
        -- find cs in cards
        for _, ch in pairs(hand.cards) do
            if cs.ord == ch.ord and cs.suit == ch.suit then
                ch:select()
            end
        end
    end
    self:apeHandChanged()
    -- Flash.new(hand.sel.type .. ' ' .. util.cards(hand.sel.cards))
end

function Jinn:botHandChanged()
    local hand, label = self.baize.botHand, self.baize.botSelLabel
    hand:sort()

    ---@type Card[]
    local arr = hand:createCopy('all')
    if #arr > 0 then
        hand.sel = poker.handTypeEx(arr)
        label.text = string.format('%s %d x %d = %d', hand.sel.type, hand.sel.value, hand.sel.score, hand.sel.value * hand.sel.score)
    else
        hand.sel = nil
        label.text = ''
    end

    -- allowing bot cards to be visibly selected is too useful for ape
    -- but might be useful later as a boon/buff/joker/bonus
    -- 	for _, c in ipairs(hand.cards) do
    -- 		c:unselect()
    -- 	end
    -- 	if hand.sel then
    -- 		for _, cs in ipairs(hand.sel.cards) do
    -- 			-- find cs in bot cards
    -- 			for _, ch in pairs(hand.cards) do
    -- 				if cs.ord == ch.ord and cs.suit == ch.suit then
    -- 					ch:select()
    -- 				end
    -- 			end
    -- 		end
    -- end

    hand:fan()
end

function Jinn:apeHandChanged()
    local hand, label = self.baize.apeHand, self.baize.apeSelLabel
    hand:sort()
    ---@type Card[]
    local arr = hand:createCopy('selected')
    if #arr > 0 then
        hand.sel = poker.handTypeEx(arr)
        label.text = string.format('%s %d x %d = %d', hand.sel.type, hand.sel.value, hand.sel.score, hand.sel.value * hand.sel.score)
    else
        hand.sel = nil
        label.text = ''
    end
    hand:fan()
end

---@param card Card
---@param from Pile
---@param to Pile
---@return boolean
function Jinn:isAllowed(card, from, to)
    if (self.state == 'apePlayOrDraw')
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

-- cannot toggle card select state
-- if doing so would select more than 5 cards,
---@param card Card
---@return boolean
function Jinn:canToggleSelect(card)
    if not card.selected then
        local n = 0
        for _, c in ipairs(self.baize.apeHand.cards) do
            if c.selected then
                n = n + 1
            end
        end
        if n == 5 then
            Flash.new('Cannot select more than 5 cards')
            return false
        end
    end
    return true
end

---@param card Card
---@param from Pile
---@param to Pile
function Jinn:notifyCardMove(card, from, to)
    if self.state == 'apePlayOrDraw'
        and (from == self.baize.stock or from == self.baize.discard or from == self.baize.stash)
        and to == self.baize.apeHand
    then
        self:apeHandChanged()
        self.state = 'apeDiscard'
    end
    if self.state == 'apeDiscard'
        and from == self.baize.apeHand
        and to == self.baize.discard
    then
        self:apeHandChanged()
        self:setState 'botPlayOrDraw'
    end
end

---@param card Card
function Jinn:notifyCardTapped(card)
    if card.owner == self.baize.apeHand then
        self:apeHandChanged()
    end
end

function Jinn:play()
    -- ape or bot has pressed the play button
    -- show bot cards and hand type
    -- goto cashout state
    assert(self.baize.botHand.sel)

    for _, c in ipairs(self.baize.botHand.cards) do
        c:flipUp()
    end

    -- select bot cards
    for _, c in ipairs(self.baize.botHand.cards) do
        c:unselect()
    end
    for _, cs in ipairs(self.baize.botHand.sel.cards) do
        -- find cs in bot cards
        for _, ch in pairs(self.baize.botHand.cards) do
            if cs.ord == ch.ord and cs.suit == ch.suit then
                ch:select()
            end
        end
    end
    -- refan to show selected bot cards
    self.baize.botHand:fan()

    self:setState 'cashout'
end

---@param cards Card[]
---@return integer
local function totalValue(cards)
    local n = 0
    for _, c in ipairs(cards) do
        -- these aren't real cards, so we can't use Card:value()
        -- n = n + math.min(c.ord, 10)
        n = n + _G.CARDVALUES[c.ord]
    end
    return n
end

function Jinn:cashout()
    -- ape or bot has pressed the cashout button
    assert(self.baize.botHand.sel)

    local apeScore = 0
    local apeValue = 0
    local apeTotal = 0
    if self.baize.apeHand.sel then
        apeScore = self.baize.apeHand.sel.score
        apeValue = totalValue(self.baize.apeHand.sel.cards)
        apeTotal = apeValue * apeScore
    end
    local botValue = totalValue(self.baize.botHand.sel.cards)
    local botScore = self.baize.botHand.sel.score
    local botTotal = botValue * botScore

--[[
    if botTotal > apeTotal then
        Flash.new(string.format('Bot wins hand %d to %d', botTotal, apeTotal))
    elseif apeTotal > botTotal then
        Flash.new(string.format('Ape wins hand %d to %d', apeTotal, botTotal))
    else
        Flash.new('Hand drawn')
    end
]]

    self.botScoreThisRound = self.botScoreThisRound + botTotal
    if botTotal > 0 then
            Fly.new(self.baize.botSelLabel,
                self.baize.botScoreLabel,
                string.format('+%d', botTotal),
                function()
                    self.baize.botScoreLabel.text = string.format('Bot %d', self.botScoreThisRound)
                end
            )
        end
    self.apeScoreThisRound = self.apeScoreThisRound + apeTotal
    if apeTotal > 0 then
            Fly.new(self.baize.apeSelLabel,
                self.baize.apeScoreLabel,
                string.format('+%d', apeTotal),
                function()
                    self.baize.apeScoreLabel.text = string.format('Ape %d', self.apeScoreThisRound)
                end
            )
    end
--[[
    -- move selected bot cards to discard
    local src = self.baize.botHand.cards
    for i = #src, 1, -1 do
        if src[i].selected then
            src[i]:unselect()
            local c = table.remove(src, i)
            self.baize.discard:pushFront(c)
        end
    end
]]
    -- move selected bot cards to stash
    local src = self.baize.botHand.cards
    for i = #src, 1, -1 do
        if src[i].selected then
            src[i]:unselect()
            local c = table.remove(src, i)
            self.baize.stash:push(c)
        end
    end

    -- hide remaining bot cards
    for _, c in ipairs(self.baize.botHand.cards) do
        self.baize.botHand.flipFunc(c)
    end
    -- refill bot hand from stock
    while #self.baize.stock.cards > 0 and #self.baize.botHand.cards < self.baize.botHand.size do
        self.baize.botHand:push(self.baize.stock:pop())
    end
    self:botHandChanged()
--[[
    -- move selected ape cards to discard
    src = self.baize.apeHand.cards
    for i = #src, 1, -1 do
        if src[i].selected then
            src[i]:unselect()
            local c = table.remove(src, i)
            self.baize.discard:pushFront(c)
        end
    end
]]
    -- move selected ape cards to stash
    src = self.baize.apeHand.cards
    for i = #src, 1, -1 do
        if src[i].selected then
            src[i]:unselect()
            local c = table.remove(src, i)
            self.baize.stash:push(c)
        end
    end
    -- refill ape hand from stock
    while #self.baize.stock.cards > 0 and #self.baize.apeHand.cards < self.baize.apeHand.size do
        self.baize.apeHand:push(self.baize.stock:pop())
    end
    self:apeHandChanged()

    if #self.baize.stock.cards == 0 then
        -- from the Wikipedia Gin Rummy rules:
        -- "Players alternate taking turns until one player ends the round by declaring the hand over (*knocking*),
        -- or until only two cards remain in the stock pile,
        -- in which case the round ends in a draw and no points are awarded."

        -- currently, we finish round when the stock is empty after cashout
        -- tried the #stock.cards <= 2 rule, but it ended the round sort of unexpectedly
        -- principle of least astonishment applies

        if self.botScoreThisRound > self.apeScoreThisRound then
            Flash.new(string.format('Bot Wins Round'))
            self.botRoundsWon = self.botRoundsWon + 1
            Fly.new(self.baize.botSelLabel,
                self.baize.botRoundsWonLabel,
                '+1',
                function()
                    self.baize.botRoundsWonLabel.text = string.format('Bot %d', self.botRoundsWon)
                end
            )
        elseif self.apeScoreThisRound > self.botScoreThisRound then
            Flash.new(string.format('Ape Wins Round'))
            self.apeRoundsWon = self.apeRoundsWon + 1
            Fly.new(self.baize.apeSelLabel,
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
    else
        -- hand not finished (by stock exhaustion), go do another one
        self.hand = self.hand + 1
        self.baize.handLabel.text =  string.format('Hand %d', self.hand)
        if self.hand % 2 == 0 then
            self:setState 'botPlayOrDraw'
        else
            self:setState 'apePlayOrDraw'
        end
    end
end

function Jinn:action()

    self.baize.stateLabel.text = stateMessages[self.state]

    if self.state == 'setup' then
        self.round = self.round + 1
        self.hand = 1
        self.botScoreThisRound = 0
        self.apeScoreThisRound = 0

        if self.botRoundsWon > self.apeRoundsWon then
            self.baize.botHand:setSize(math.max(5, self.baize.botHand.size - 1))
        elseif self.botRoundsWon < self.apeRoundsWon then
            self.baize.botHand:setSize(math.min(8, self.baize.botHand.size + 1))
        else
            self.baize.botHand:setSize(7)
        end
        self.baize.apeHand:setSize(7)

        self.baize:deal()
        self:botHandChanged()
        self:apeHandChanged()

        self.baize.roundLabel.text = string.format('Round %d of %d', self.round, self.rounds)

        self.baize.botRoundsWonLabel.text = string.format('Bot %d',self.botRoundsWon)
        self.baize.apeRoundsWonLabel.text = string.format('Ape %d',self.apeRoundsWon)

        -- self.baize.botTotalScoreLabel.text = string.format('Bot %d',self.botTotalScore)
        -- self.baize.apeTotalScoreLabel.text = string.format('Ape %d',self.apeTotalScore)

        self.baize.handLabel.text =  string.format('Hand %d', self.hand)
        self.baize.botScoreLabel.text = string.format('Bot %d', self.botScoreThisRound)
        self.baize.apeScoreLabel.text = string.format('Ape %d', self.apeScoreThisRound)

        self.baize.apeHand.sel = nil

        if self.hand % 2 == 0 then
            self:setState 'botPlayOrDraw'
        else
            self:setState 'apePlayOrDraw'
        end

        Flash.new(string.format('Starting Round %d', self.round))
    elseif self.state == 'recall' then
        self.baize:recall()
        self:setState 'setup'
    elseif self.state == 'gameover' then
        Flash.new('Game Over')
        TransitionToScene(Gameover.new(self.botRoundsWon, self.apeRoundsWon))
    elseif self.state == 'apePlayOrDraw' then
        -- waiting for player, do nothing
    elseif self.state == 'apeDiscard' then
        -- waiting for player to discard, do nothing
    elseif self.state == 'botPlayOrDraw' then
        -- bot must play, or take a card from stock or discard

--[[
        assert(self.baize.botHand.sel)

        local botTotal = self.baize.botHand.sel.value * self.baize.botHand.sel.score

        -- ape may have nothing selected, so cheat and see what their best hand might be
        local apeTotal = 0
        if self.baize.apeHand.sel then
            apeTotal = self.baize.apeHand.sel.value * self.baize.apeHand.sel.score
        else
            local arr = self.baize.apeHand:createCopy('all')
            local info = poker.handTypeEx(arr)
            apeTotal = info.value * info.score
        end
]]
        if  self.baize.botHand.sel.score > 10 then	-- better than three of a kind
            self:play()
        elseif not next(self.baize.stock.cards) then
            self:play()
        else
            -- move a card from stock or discard to botHand
            -- create a copy of hand, add peeked stock card, test (cheat)
            -- create a copy of hand, add peeked discard card, test
            -- use best source, or highest ord if a tie
            local stockScore, discardScore = 0, 0

            local arr = self.baize.botHand:createCopy('all')
            local sc = self.baize.stock:peek()
            if sc then
                table.insert(arr, {ord=sc.ord, suit=sc.suit})
                local info = poker.handTypeEx(arr)
                stockScore = info.value * info.score
            end

            arr = self.baize.botHand:createCopy('all')
            local dc = self.baize.discard:peek()
            if dc then
                table.insert(arr, {ord=dc.ord, suit=dc.suit})
                local info = poker.handTypeEx(arr)
                discardScore = info.value * info.score
            end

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
                Flash.new('Bot cannot draw a card')
                self:setState 'cashout'
            end
        end
    elseif self.state == 'botDiscard' then
        assert(self.baize.botHand.sel)

        -- discard the lowest (rightmost) card in full hand that isn't in sel
        -- and doesn't improve the next ape hand (cheat)

        local function _existsIn(card, list)
            for _, c in ipairs(list) do
                if c.ord == card.ord and c.suit == card.suit then
                    return true
                end
            end
            return false
        end

        local discardCandidates = {}
        for _, c in ipairs(self.baize.botHand.cards) do
            if not _existsIn(c, self.baize.botHand.sel.cards) then
                table.insert(discardCandidates, 1, {ord=c.ord, suit=c.suit})
            end
        end
        if not next(discardCandidates) then
            log.warn('no discard candidates')
            -- TODO this could happen if hand size is less than 5
        end

        local lowestApeScore = 9999
        local lowestCard = nil
        for _, c in ipairs(discardCandidates) do
            local arr = self.baize.apeHand:createCopy('all')
            table.insert(arr, c)
            local info = poker.handTypeEx(arr)
            local score = info.value * info.score
            if score < lowestApeScore then
                lowestApeScore = score
                lowestCard = c
            end
        end

        local discardIndex = 0
        if lowestCard then
            for i, c in ipairs(self.baize.botHand.cards) do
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

--[[
        local discardIndex = 0
        for i = #self.baize.botHand.cards, 1, -1 do
            local c = self.baize.botHand.cards[i]
            if not _existsIn(c, self.baize.botHand.sel.cards) then
                discardIndex = i
                break
            end
        end
        if discardIndex == 0 then
            log.warn('bot cannot choose a card to discard')
            discardIndex = #self.baize.botHand.cards
        end
]]
        local c = self.baize.botHand:removeByIndex(discardIndex)
        -- log.trace(c, c.ord, c.suit)
        -- string.format() and string.concat don't like suit characters
        -- Flash.new('Bot discards')
        self.baize.discard:push(c)
        self:botHandChanged()
        self:setState 'apePlayOrDraw'
    elseif self.state == 'cashout' then
        -- er, do nothing
    end

    self.baize.stateLabel.text = stateMessages[self.state]

end

return Jinn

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
        -- botTotalScore = 0,
        -- apeTotalScore = 0,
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

--- uses a greedy algorithm which is fast but misses some cases
--- slow: ac qc 9c 8c 7c + 10s 10c 2s 2c 2h  (1550) flush + full house
--- fast: ac qc 10c 9c 8c + 2s 2c 2h 10s 7c  (1020) flush + threes + deadwood
---@param cards Card[]
---@return integer, integer, string[], integer
function Jinn:findMeldsFast(cards)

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

    return meldScore, deadwood, strs, meld
end

---@param cards Card[]
---@return integer, integer, string[], integer
function Jinn:findMeldsSlow(cards)

    -- all cards in the hand into deadwood (meld 6)
    for _, c in ipairs(cards) do
        c.meld = 6
    end

    ---@type string[]
    local strs = {}

    local meldScore, infos = poker.meldomatic(cards)
    for i = 1, #infos do
        local info = infos[i]
        -- mark the cards in the poker hand
        for _, c in ipairs(info.cards) do
            c.meld = i
        end
        strs[#strs+1] = string.format('%s %d x %d = %d',
            info.handType,
            info.scoreSum,
            info.multiplier,
            info.score)
    end

    -- sum the deadwood card scores
    local deadwood = 0
    for _, c in ipairs(cards) do
        if c.meld == 6 then
            deadwood = deadwood + c.score
        end
    end

    return meldScore, deadwood, strs, #infos
end

--- this doesn't belong in Jinn, or Baize
function Jinn:botHandChanged()
    util.play('move' .. tostring(math.random(1,4)))
    local hand = self.baize.botHand
    hand.meldScore, hand.deadwood, hand.strs = self:findMeldsSlow(hand.cards)
    hand:sort()
    hand:fan()
    for i = 1, 5 do
        self.baize.botHandLabels[i].text = self.baize.botHand.strs[i] or ''
    end
    self.baize.botHandTotalLabel.text = string.format('Score %d x %d = %s',
        hand.meldScore,
        self.botDiscardBonus,
        util.formatThousands(hand.meldScore * self.botDiscardBonus))
    if _G.DEBUGGING then
        log.info(self.baize.botHandTotalLabel.text)
    end
end

--- this doesn't belong in Jinn, or Baize
function Jinn:apeHandChanged()

    util.play('move' .. tostring(math.random(1,4)))

    local hand = self.baize.apeHand
    hand.meldScore, hand.deadwood, hand.strs = self:findMeldsSlow(hand.cards)
    hand:sort()
    hand:fan()

    -- for slow, loops is high when there are a lot of possible melds,
    -- eg 3 or 4 x pairs + other stuff (even if those pairs form two pairs)
    -- slow: ac qc 9c 8c 7c + 10s 10c 2s 2c 2h  (1550) flush + full house
    -- fast: ac qc 10c 9c 8c + 2s 2c 2h 10s 7c  (1020) flush + threes + deadwood

    for i = 1, 5 do
        self.baize.apeHandLabels[i].text = self.baize.apeHand.strs[i] or ''
    end
    self.baize.apeHandTotalLabel.text = string.format('Score %d x %d = %s',
        hand.meldScore,
        self.apeDiscardBonus,
        util.formatThousands(hand.meldScore * self.apeDiscardBonus))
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

    if self.state == 'botKnockOrDraw'
        and (from == self.baize.stock or from == self.baize.discard)
        and to == self.baize.botHand
    then
        self:botHandChanged()
        self.state = 'botDiscard'

    elseif self.state == 'apeKnockOrDraw'
        and (from == self.baize.stock or from == self.baize.discard)
        and to == self.baize.apeHand
    then
        self:apeHandChanged()
        self.state = 'apeDiscard'

    elseif self.state == 'botDiscard'
        and from == self.baize.botHand
        and to == self.baize.discard
    then
        self.botDiscardBonus = self.botDiscardBonus + card.score
        self:botHandChanged()
        self:setState 'apeKnockOrDraw'

    elseif self.state == 'apeDiscard'
        and from == self.baize.apeHand
        and to == self.baize.discard
    then
        self.apeDiscardBonus = self.apeDiscardBonus + card.score
        self:apeHandChanged()
        self:setState 'botKnockOrDraw'

    else
        log.error('notifyCardMove does not know how to handle this')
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
        Flash.new(string.format('%s wins round', _G.BOT_NAME))
        self.botRoundsWon = self.botRoundsWon + 1
        -- Fly.new(self.baize.botHand,
        --     self.baize.botRoundsWonLabel,
        --     '+1',
        --     function()
        --         self.baize.botRoundsWonLabel.text = string.format('Bot %d', self.botRoundsWon)
        --     end
        -- )
    elseif self.apeScoreThisRound > self.botScoreThisRound then
        Flash.new(string.format('%s wins round', _G.APE_NAME))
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

    -- self.botTotalScore = self.botTotalScore + self.botScoreThisRound
    -- self.apeTotalScore = self.apeTotalScore + self.apeScoreThisRound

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

        -- MAYBE TODO Hand.new(7) hand.layout()
        -- or Baize:createHands(size)

        self.baize:deal()
        self:botHandChanged()
        self:apeHandChanged()

        self.baize.undoStack = {}

        self.baize.roundLabel.text = string.format('Round %d of %d', self.round, self.rounds)
        self.baize.botRoundsWonLabel.text = string.format('%s %d', _G.BOT_NAME, self.botRoundsWon)
        self.baize.apeRoundsWonLabel.text = string.format('%s %d', _G.APE_NAME, self.apeRoundsWon)

        if self.round % 2 == 0 then
            self:setState 'botKnockOrDraw'  -- bot goes first on round 2
        else
            self:setState 'apeKnockOrDraw'  -- ape goes first on round 1
        end

        if self.round == self.rounds then
            Flash.new('Final round')
        else
            Flash.new(string.format('Round %d', self.round))
        end

        do
            local before = collectgarbage('count')
            collectgarbage('collect')
            local after = collectgarbage('count')
            log.info('before', before, 'after', after, 'freed', before-after, 'KBytes')
        end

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

        if self.botDiscardBonus > 0 and
            self.baize.botHand.deadwood == 0 then
            -- knock immediately on gin hand - odd but winning heuristic
            Flash.new(string.format('%s knocks!', _G.BOT_NAME))
            self:knock()
        elseif self.botDiscardBonus > 0 and
            self.baize.botHand.deadwood <= 10 and
            self.baize.botHand.meldScore >= 2000 then
            -- knock if bot feels it's doing well
            Flash.new(string.format('%s knocks', _G.BOT_NAME))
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
            local arr

            local sc = self.baize.stock:peek()
            if sc then
                arr = self.baize.botHand:copyCards()
                table.insert(arr, sc)
                stockScore, _, _ = self:findMeldsSlow(arr)
            end
            for _, c in ipairs(arr) do c.meld = 0 end   -- stops deadwood-marked cards in discard/stock

            local dc = self.baize.discard:peek()
            if dc then
                arr = self.baize.botHand:copyCards()
                table.insert(arr, dc)
                discardScore, _, _ = self:findMeldsSlow(arr)
            end
            for _, c in ipairs(arr) do c.meld = 0 end   -- stops deadwood-marked cards in discard/stock

            -- TODO
            -- if self.baize:cardshopOpen() then
            -- local cards = self.baize:cardshopCards()
            -- foreach _, c in ipairs(cards) do
            -- test card and add result to array (Card, score)
            -- end
            -- add stock, discard peeks to array
            -- need to know source pile, if to pop or remove by index

            if stockScore == 0 or discardScore == 0 then
                log.error('Bot cannot draw a card')
                self:knock()
            else
                if stockScore > discardScore then
                    self.baize.botHand:push(self.baize.stock:pop())
                    self:notifyCardMove(sc, self.baize.stock, self.baize.botHand)
                elseif discardScore > stockScore then
                    self.baize.botHand:push(self.baize.discard:pop())
                    self:notifyCardMove(sc, self.baize.discard, self.baize.botHand)
                else
                    -- choosing stock or discard makes no difference,
                    -- so pick the highest ranked card
                    if sc.ord > dc.ord then
                        self.baize.botHand:push(self.baize.stock:pop())
                        self:notifyCardMove(sc, self.baize.stock, self.baize.botHand)
                    else
                        self.baize.botHand:push(self.baize.discard:pop())
                        self:notifyCardMove(sc, self.baize.discard, self.baize.botHand)
                    end
                end
            end
        end

    elseif self.state == 'botDiscard' then

        -- after a lot of tweaking, it turns out most of the bot playing strength
        -- comes from which card it draws, rather than which card it discards
        -- so this section can be kept simple

        -- do not fiddle with the ape hand, as it will change the ape card meld numbers
        -- so don't discard a card that would be helpful to ape
        -- that would be cheating, anyway

        -- removing a deadwood card won't affect score, so start with them
        -- only look at all cards if there is no deadwood

        local hand = self.baize.botHand
        local cards = hand.cards
        local discardIndex = 0

        if hand.deadwood == 0 then
            log.info('bot keeps playing with a gin hand')
            local bestScore = 0
            for i = 1, #cards do
                local arr = {}
                for j, c in ipairs(cards) do
                    if i  ~= j then
                        arr[#arr+1] = c
                    end
                end
                local score, _, _ = self:findMeldsSlow(arr)
                if score >= bestScore then  -- try to discard rightmost (smallest ord)
                    bestScore = score
                    discardIndex = i
                end
            end
            for _, c in ipairs(cards) do c.meld = 0 end   -- stops green cards in discard/stock
        else
            discardIndex = #cards
        end

        if not discardIndex or discardIndex == 0 or discardIndex > #cards then
            log.error('discardIndex is', discardIndex)
            discardIndex = #cards
        end

        local c = hand:removeByIndex(discardIndex)
        -- log.info('bot discards', util.card(c), 'meld', c.meld)
        self.baize.discard:push(c)
        self:notifyCardMove(c, self.baize.botHand, self.baize.discard)

    elseif self.state == 'apeKnockOrDraw' then
        -- waiting for ape, do nothing
        if not next(self.baize.stock.cards) then
            Flash.new('Stock empty')
            self:knock()
        end

        -- cheat for the eagle-eyed
        if self.baize.apeHand.meldScore * self.apeDiscardBonus > self.baize.botHand.meldScore * self.botDiscardBonus then
            self.baize.knockButton.foreColor = 'Ivory'
        else
            self.baize.knockButton.foreColor = 'LightGray'
        end

    elseif self.state == 'apeDiscard' then
        -- waiting for ape to discard, do nothing

    elseif self.state == 'cashout' then
        -- er, do nothing, waiting for ape to admire purdy cards then press cashout button
    end

end

return Jinn

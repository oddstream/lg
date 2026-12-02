-- jinn.lua

-- for a singleton pattern in Lua 5.1,
-- a module is naturally singleton-like:
-- require caches the module’s returned value in package.loaded

local log = require 'log'

local poker = require 'poker with tie break'
local Card  = require 'card'
local Flash = require 'ui_flash'
local Fly = require 'ui_fly'

local roundHandSizes = {
	{bot=6, ape=7},
	{bot=7, ape=7},
	{bot=7, ape=7},
	{bot=7, ape=7},
	{bot=8, ape=7},
	{bot=8, ape=7},
	{bot=8, ape=7},
}

---@class (exact) Jinn
---@field __index Jinn
---@field __tostring function
---@field baize table
---@field state string 'setup'|'apePlayOrDraw'|'apeDiscard'|'botPlayOrDraw'|'botDiscard'|'cashout'|'gameover'
---@field round integer
---@field hand integer
---@field botRoundsWon integer
---@field apeRoundsWon integer
---@field botScoreThisRound integer
---@field apeScoreThisRound integer
---@field new function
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
---@return Jinn
function Jinn.new(baize)
	local o = {baize = baize, state = 'setup',
		round = 0,	-- first setup bumps this to 1
		botScoreThisRound = 0,
		apeScoreThisRound = 0,
		botRoundsWon = 0,
		apeRoundsWon = 0,
	}
	return setmetatable(o, Jinn)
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
		label.text = '' -- '(no selection)'
	end

	-- allowing bot cards to be visibly selected is too useful for ape
	-- but might be useful later as a boon/buff/joker/bonus
	-- for _, c in ipairs(hand.cards) do
	-- 	c:unselect()
	-- end
	-- if hand.sel then
	-- 	for _, cs in ipairs(hand.sel.cards) do
	-- 		-- find cs in bot cards
	-- 		for _, ch in pairs(hand.cards) do
	-- 			if cs.ord == ch.ord and cs.suit == ch.suit then
	-- 				ch:select()
	-- 			end
	-- 		end
	-- 	end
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
		label.text = ''	-- '(no selection)'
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
			return false
		end
	end
	if self.state == 'cashout' then
		return false
	end
	return true
end

---@param card Card
---@param from Pile
---@param to Pile
function Jinn:notifyCardMove(card, from, to)
	if self.state == 'apePlayOrDraw'
		and (from == self.baize.stock or from == self.baize.discard)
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
		self.state = 'botPlayOrDraw'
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

	-- show what type of hand the bot has
	self.baize.botSelLabel.state = 'active'

	self.state = 'cashout'
end

---@param cards Card[]
---@return integer
local function valueTotal(cards)
	local n = 0
	for _, c in ipairs(cards) do
		-- these aren't real cards, so we can't use Card:value()
		-- n = n + math.min(c.ord, 10)
		n = n + _G.CARDVALUES[c.ord]
	end
	return n
end

function Jinn:cashout()

	-- ape has pressed the cashout button
	self.baize.botSelLabel.state = 'hidden'

	assert(self.baize.botHand.sel)

	local apeScore = 0
	local apeValue = 0
	local apeTotal = 0
	if self.baize.apeHand.sel then
		apeScore = self.baize.apeHand.sel.score
		apeValue = valueTotal(self.baize.apeHand.sel.cards)
		apeTotal = apeValue * apeScore
	end
	local botValue = valueTotal(self.baize.botHand.sel.cards)
	local botScore = self.baize.botHand.sel.score
	local botTotal = botValue * botScore

	if botTotal > apeTotal then
		Flash.new(string.format('Bot wins hand %d to %d', botTotal, apeTotal))
	elseif apeTotal > botTotal then
		Flash.new(string.format('Ape wins hand %d to %d', apeTotal, botTotal))
	else
		Flash.new('Hand drawn')
	end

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

	-- move selected bot cards to discard
	local src = self.baize.botHand.cards
	for i = #src, 1, -1 do
		if src[i].selected then
			src[i]:unselect()
			local c = table.remove(src, i)
			self.baize.discard:pushFront(c)
		end
	end
	-- hide remaining bot cards
	for _, c in ipairs(self.baize.botHand.cards) do
		c:flipDown()
	end
	-- refill bot hand from stock
	while #self.baize.stock.cards > 0 and #self.baize.botHand.cards < self.baize.botHand.size do
		self.baize.botHand:push(self.baize.stock:pop())
	end
	self:botHandChanged()

	-- move selected ape cards to discard
	src = self.baize.apeHand.cards
	for i = #src, 1, -1 do
		if src[i].selected then
			src[i]:unselect()
			local c = table.remove(src, i)
			self.baize.discard:pushFront(c)
		end
	end
	-- refill ape hand from stock
	while #self.baize.stock.cards > 0 and #self.baize.apeHand.cards < self.baize.apeHand.size do
		self.baize.apeHand:push(self.baize.stock:pop())
	end
	self:apeHandChanged()

	if #self.baize.stock.cards <= 2 then
		-- from the Wikipedia Gin Rummy rules:
		-- "Players alternate taking turns until one player ends the round by declaring the hand over (*knocking*),
		-- or until only two cards remain in the stock pile,
		-- in which case the round ends in a draw and no points are awarded."
		-- TODO UI bling
		Flash.new('Round ended')

		-- no more hands possible, so this is the end of the round
		if self.apeScoreThisRound > self.botScoreThisRound then
			Flash.new(string.format('Ape wins round %d to %d', self.apeScoreThisRound, self.botScoreThisRound))
			self.apeRoundsWon = self.apeRoundsWon + 1
		elseif self.botScoreThisRound > self.apeScoreThisRound then
			Flash.new(string.format('Bot wins round %d to %d', self.botScoreThisRound, self.apeScoreThisRound))
			self.botRoundsWon = self.botRoundsWon + 1
		else
			Flash.new('Round drawn')
		end
		if #roundHandSizes == self.round then
			self.state = 'gameover'
		else
			self.state = 'setup'
		end
	else
		-- hand not finished (by stock exhaustion), go do another one
		self.hand = self.hand + 1
		self.baize.handLabel.text =  string.format('Hand %d', self.hand)
		if self.hand % 2 == 0 then
			self.state = 'botPlayOrDraw'
		else
			self.state = 'apePlayOrDraw'
		end
	end
end

function Jinn:action()

	if self.state == 'setup' then
		self.round = self.round + 1
		self.hand = 1
		self.botScoreThisRound = 0
		self.apeScoreThisRound = 0
		self.baize.botHand.size = roundHandSizes[self.round].bot
		self.baize.apeHand.size = roundHandSizes[self.round].ape
		self.baize:deal()
		self:botHandChanged()
		self:apeHandChanged()

		self.baize.roundLabel.text = string.format('Round %d of %d', self.round, #roundHandSizes)
		self.baize.roundProgressLabel.text = string.format('Bot %d, Ape %d',
			self.botRoundsWon,
			self.apeRoundsWon
		)
		self.baize.handLabel.text =  string.format('Hand %d', self.hand)
		self.baize.botScoreLabel.text = string.format('Bot %d', self.botScoreThisRound)
		self.baize.apeScoreLabel.text = string.format('Ape %d', self.apeScoreThisRound)

		self.baize.botSelLabel.state = 'hidden'

		self.baize.apeHand.sel = nil
		self.baize.playButton.state = 'disabled'
		self.baize.cashoutButton.state = 'hidden'

		if self.hand % 2 == 0 then
			self.state = 'botPlayOrDraw'
		else
			self.state = 'apePlayOrDraw'
		end
		Flash.new(string.format('Starting round %d', self.round))
	elseif self.state == 'gameover' then
		Flash.new('Game over')
		-- TODO UI bling
		if self.apeRoundsWon > self.botRoundsWon then
			log.info('ape wins game')
		elseif self.botRoundsWon > self.apeRoundsWon then
			log.info('bot wins game')
		else
			log.info('game drawn')
		end
		-- TODO UI bling
		PopScene()	-- pop Baize to go back to Menu TODO needs resize
	elseif self.state == 'apePlayOrDraw' then
		-- Flash.new('Draw a card or play a hand')
		self.baize.autoSelectButton.state = 'active'
		if self.baize.apeHand:numberSelected() > 0 then
			self.baize.playButton.state = 'active'
		else
			self.baize.playButton.state = 'disabled'
		end
		self.baize.cashoutButton.state = 'hidden'
	elseif self.state == 'apeDiscard' then
		-- Flash.new('Discard a card')
		self.baize.autoSelectButton.state = 'disabled'
		self.baize.playButton.state = 'disabled'
		self.baize.cashoutButton.state = 'hidden'
		-- waiting for player to discard, do nothing
	elseif self.state == 'botPlayOrDraw' then
		-- bot must play, or take a card from stock or discard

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

		-- to be sporting, because bot already cheats:
		-- if it's the bot's turn to play first,
		-- and it plays immediately (ie without drawing and discarding)
		-- then the ape won't have had time to select any cards
		-- and so won't score anything
		-- so, don't always let bot play if ape has nothing selected
		if botTotal > 120 and botTotal > apeTotal and math.random() > 0.5 then
			self:play()
		elseif #self.baize.stock.cards == 0 or #self.baize.discard.cards == 0 then
			-- if stock or discard empty, bot can't have a fair turn
			self.state = 'cashout'
		else
			-- move a card from stock or discard to botHand
			-- create a copy of hand, add peeked stock card, test (cheat)
			-- create a copy of hand, add peeked discard card, test
			-- use best source
			---@type Card[]
			local arr = self.baize.botHand:createCopy('all')
			---@type Card
			local c = self.baize.stock:peek()
			if c then
				table.insert(arr, {ord=c.ord, suit=c.suit})
				local info = poker.handTypeEx(arr)
				local stockScore = info.value * info.score

				arr = self.baize.botHand:createCopy('all')
				c = self.baize.discard:peek()
				if c then
					table.insert(arr, {ord=c.ord, suit=c.suit})
					info = poker.handTypeEx(arr)
					local discardScore = info.value * info.score

					if stockScore > discardScore then
						self.baize.botHand:push(self.baize.stock:pop())
						-- Flash.new('Bot draws from stock')
					else
						self.baize.botHand:push(self.baize.discard:pop())
						-- Flash.new('Bot draws from discard')
					end
					self:botHandChanged()
				end
			end
			self.state = 'botDiscard'
		end
	elseif self.state == 'botDiscard' then
		---@type Card[]
		local arr = self.baize.botHand:createCopy('all')
		---@type PokerHandInfo
		local info  = poker.handTypeEx(arr)
		---@type number
		local bestScore = info.value * info.score

		---@type integer
		local discardIndex = 1
		for i = 1, #arr do
			---@type Card[]
			local arr2 = {}
			for j = 1, #arr do
				if i ~= j then
					table.insert(arr2, arr[j])
				end
			end
			info = poker.handTypeEx(arr2)
			local score2 = info.value * info.score
			if score2 >= bestScore then
				discardIndex = i
				break
			end
		end
		assert(self.baize.botHand.cards[discardIndex])
		local c = self.baize.botHand:remove(discardIndex)
		-- log.trace(c, c.ord, c.suit)
		-- string.format() and string.concat don't like suit characters
		-- Flash.new('Bot discards')
		self.baize.discard:push(c)
		self:botHandChanged()
		self.baize.autoSelectButton.state = 'disabled'
		self.baize.playButton.state = 'disabled'
		self.baize.cashoutButton.state = 'hidden'
		self.state = 'apePlayOrDraw'
	elseif self.state == 'cashout' then
		self.baize.autoSelectButton.state = 'disabled'
		self.baize.playButton.state = 'hidden'
		self.baize.cashoutButton.state = 'active'
	end

end

return Jinn

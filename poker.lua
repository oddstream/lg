-- poker.lua

local util = require 'util'

local P = {}

---@class (exact) PokerInfo
---@field handType string
---@field ordSum integer
---@field scoreSum integer
---@field multiplier integer
---@field score integer scoreSum * multiplier
---@field cards Card[]

local handInfo = {
    -- https://en.wikipedia.org/wiki/List_of_poker_hands
    ['Royal Flush']     = {multiplier=100, cards=5},
    ['Straight Flush']  = {multiplier=75, cards=5},
    ['Four of a Kind']  = {multiplier=50, cards=4},
    ['Full House']      = {multiplier=25, cards=5},
    ['Flush']           = {multiplier=20, cards=5},
    ['Straight']        = {multiplier=15, cards=5},
    ['Three of a Kind'] = {multiplier=10, cards=3},
    ['Two Pair']        = {multiplier=5, cards=4},
    ['One Pair']        = {multiplier=2, cards=2},
    ['High Card']       = {multiplier=0, cards=1},
    -- a High Card does not score in this game
    -- also use multiplier=0 (not 1) for High Card to prevent pairs not being in melds
    -- when a deadwood High Card scores higher than a pair of cards
    -- pair of twos (2x2=4)
    -- pair of threes (3x2=6)
    -- pair of fours (2x4=8)
    -- pair of fives (2x5=10)
    -- two pair of 3 and 2 (6+4x5=50)
}

---@return boolean
local function isCard(card)
    return card
        and type(card.ord)=='number'
        and type(card.ordinal)=='string'
        and type(card.score)=='number'
        and type(card.suit)=='string'
end

---@param hand Card[]
---@return boolean
local function isFlush(hand)
    if #hand ~= 5 then
        return false
    end
    local suit = hand[1].suit
    for i = 2, #hand do
        if hand[i].suit ~= suit then
            return false
        end
    end
    return true
end

---@param hand Card[]
---@return boolean
local function isRoyal(hand)
    assert(#hand==5)
    local vals = {}
    for i = 1, 5 do
        vals[i] = hand[i].ord
    end
    table.sort(vals)        -- sort into increasing order
    -- assert(vals[1]<=vals[2], string.format('%d %d %d %d %d', vals[1], vals[2], vals[3], vals[4], vals[5]))
    return vals[1] == 10    -- 10, 11, 12, 13, 14
end

---@param hand Card[]
---@return boolean
local function isStraight(hand)
    if #hand ~= 5 then
        return false
    end

    local vals = {}
    for i = 1, 5 do
        vals[i] = hand[i].ord
    end
    table.sort(vals)    -- sort into increasing order
    -- assert(vals[1]<=vals[2], string.format('%d %d %d %d %d', vals[1], vals[2], vals[3], vals[4], vals[5]))

    -- check if in increasing order
    for i = 2, 5 do
        if vals[i-1] + 1 ~= vals[i] then
            return false
        end
    end

    return true

    -- for i = 2, 5 do
    --     if vals[i] == vals[i - 1] then
    --         return false, false
    --     end
    -- end

    -- if vals[5] - vals[1] == 4 then
    --     return true, (vals[1] == 10)
    -- end

    -- Wheel straight: A-2-3-4-5 -> sorted values are 2, 3, 4, 5, 14
    -- if vals[1] == 2 and vals[2] == 3 and vals[3] == 4 and vals[4] == 5 and vals[5] == 14 then
    --     return true, false
    -- end

    -- return false, false
end

-- Filters out kickers/unscored cards for rank-grouping hands.
---@param hand Card[]
---@param handType string
---@return Card[]
local function filterScoredCards(hand, handType)
    assert(handInfo[handType])
    if handInfo[handType].cards == 5 then
        return hand
    end

    -- the hand is NOT sorted into decreasing ord
    if handType == 'High Card' then
        table.sort(hand, function(a,b) return a.ord > b.ord end)
        return { hand[1] }
    end

    local rankCounts = {}
    for i = 1, #hand do
        local v = hand[i].ord
        rankCounts[v] = (rankCounts[v] or 0) + 1
    end

    local targetCount = nil
    if handType == 'Four of a Kind' then
        targetCount = 4
    elseif handType == 'Three of a Kind' then
        targetCount = 3
    elseif handType == 'Two Pair' or handType == 'One Pair' then
        targetCount = 2
    end
    local scored = {}
    for i = 1, #hand do
        local v = hand[i].ord
        if rankCounts[v] == targetCount then
            scored[#scored + 1] = hand[i]
        end
    end

    table.sort(scored, function(a,b) return a.ord > b.ord end)
    return scored
end

---@param hand Card[]
---@return PokerInfo
local function classifyHand(hand)
    local rankCounts = {}

    for i = 1, #hand do
        local v = hand[i].ord
        rankCounts[v] = (rankCounts[v] or 0) + 1
    end

    local fourCount, threeCount, pairCount = 0, 0, 0
    for _, count in pairs(rankCounts) do
        if count == 4 then
            fourCount = fourCount + 1
        elseif count == 3 then
            threeCount = threeCount + 1
        elseif count == 2 then
            pairCount = pairCount + 1
        end
    end
    local flush = isFlush(hand)
    local royal = flush and isRoyal(hand)
    local straight = isStraight(hand)

    local handType
    if flush and straight and royal then
        handType = 'Royal Flush'
    elseif flush and straight then
        handType = 'Straight Flush'
    elseif fourCount > 0 then
        handType = 'Four of a Kind'
    elseif threeCount > 0 and pairCount > 0 then
        handType = 'Full House'
    elseif flush then
        handType = 'Flush'
    elseif straight then
        handType = 'Straight'
    elseif threeCount > 0 then
        handType = 'Three of a Kind'
    elseif pairCount >= 2 then
        handType = 'Two Pair'
    elseif pairCount == 1 then
        handType = 'One Pair'
    else
        handType = 'High Card'
    end

    local scoredCards = filterScoredCards(hand, handType)
    local ordSum, scoreSum = 0, 0
    for _, c in ipairs(scoredCards) do
        ordSum = ordSum + c.ord         -- for internal scoring
        scoreSum = scoreSum + c.score   -- external (user-view) scoring
    end
    local multiplier = handInfo[handType].multiplier
    local score = scoreSum * multiplier

    return {
        handType = handType,
        ordSum = ordSum,
        scoreSum = scoreSum,
        multiplier = multiplier,
        score = score,
        cards = scoredCards,
    }
end

---@param arr Card[] of card objects
---@param k integer 5
---@return Card[][]
local function generateCombinations(arr, k)
  local results = {}
  local current = {}

  local function backtrack(startIdx)
    if #current == k then
      local combo = {}
      for i = 1, k do
        combo[i] = current[i]
      end
      table.insert(results, combo)
      return
    end

    local remainingNeeded = k - #current
    for i = startIdx, #arr - remainingNeeded + 1 do
      table.insert(current, arr[i])
      backtrack(i + 1)
      table.remove(current)
    end
  end

  backtrack(1)
  return results
end

---@param cards Card[]
---@return PokerInfo
function P.findBestHand(cards)
    assert(type(cards)=='table' and #cards>0)
    assert(isCard(cards[1]))

    ---@type Card[][]
    local candidates
    if #cards < 5 then
        candidates = { cards }
    else
        candidates = generateCombinations(cards, 5)
    end

    local best
    for i = 1, #candidates do
        local eval = classifyHand(candidates[i])
        if not best then
            best = eval
        elseif eval.ordSum * eval.multiplier > best.ordSum * best.multiplier then
            -- use ordSum (not scoreSum) so we can tell the difference between KKKJJ and QQJJJ
            best = eval
        end
    end

    assert(best)

    return best
end

return P

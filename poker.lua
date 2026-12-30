-- poker.lua

local bit = require("bit")
local band, bor, lshift = bit.band, bit.bor, bit.lshift
local log = require 'log'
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
---@return integer, PokerInfo[]
function P.meldomatic(cards)

    local startSeconds = love.timer.getTime()

    ---@type Card[][]
    local candidates
    if #cards < 5 then
        candidates = { cards }
    else
        candidates = generateCombinations(cards, 5)
    end

    ---@type PokerInfo[]
    local list = {}
    for i = 1, #candidates do
        local info = classifyHand(candidates[i])
        -- filter out high cards / non-scoring hands for warm start
        -- (single cards do not score)
        -- score is never negative
        if info.score > 0 then
            list[#list+1] = info
        end
    end
    table.sort(list, function(a,b) return a.score > b.score end)

    -- Precompute bitmasks, sizes, and scores into flat arrays for LuaJIT speed

    local n = #list
    local lo = {}
    local hi = {}
    local scores = {}
    local sizes = {}
    local suffix_sum = {}

    for i = 1, n do
        local entry = list[i]
        local mask_lo, mask_hi = 0, 0
        local set = entry.cards
        for j = 1, #set do
            local c = set[j]
            mask_lo = bor(mask_lo, c.bit_lo)
            mask_hi = bor(mask_hi, c.bit_hi)
        end
        lo[i] = mask_lo
        hi[i] = mask_hi
        scores[i] = entry.score
        sizes[i] = #set
    end

    -- Precompute suffix sums for fast upper-bound pruning
    suffix_sum[n + 1] = 0
    for i = n, 1, -1 do
        suffix_sum[i] = suffix_sum[i + 1] + scores[i]
    end

    -- greedy warm-start (list is already sorted descending by score)
    local best_score = 0
    local best_indices = {}
    do
        local g_lo, g_hi = 0, 0
        for i = 1, n do
            local item_lo, item_hi = lo[i], hi[i]
            if band(g_lo, item_lo) == 0 and band(g_hi, item_hi) == 0 then
                g_lo = bor(g_lo, item_lo)
                g_hi = bor(g_hi, item_hi)
                best_score = best_score + scores[i]
                best_indices[#best_indices + 1] = i
            end
        end
    end

    -- recursive branch and bound search
    local current_indices = {}
    local loops = 0

    local function dfs(idx, cur_lo, cur_hi, cur_score, cur_depth, rem_cards)

        loops = loops + 1
        -- check every 4096 loops 
        if band(loops, 4095) == 0 then
            if love.timer.getTime() - startSeconds > 0.333 then
                if _G.DEBUGGING then
                    util.play('fail')
                    log.warn('meld-o-matic timout')
                end
                return
            end
        end

        if cur_score > best_score then
            best_score = cur_score
            -- snapshot the winning indicies
            best_indices = {}
            for i = 1, cur_depth do
                best_indices[i] = current_indices[i]
            end
        end

        -- out of items or not enough card capacity for even a 2-card set
        if idx > n or rem_cards < 2 then
            return
        end

        -- bound 1: even taking all remaining sets can't beat best_score
        if cur_score + suffix_sum[idx] <= best_score then
            return
        end

        -- bound 2: tighter bound using remaining card capacity (each set has at least 2 cards)
        local max_picks = math.floor(rem_cards / 2)
        local end_idx = idx + max_picks - 1
        if end_idx < n then
            -- sum of the next max_picks highest scores (valid since sorting is descending)
            local optimistic_gain = suffix_sum[idx] - suffix_sum[end_idx + 1]
            if cur_score + optimistic_gain <= best_score then
                return
            end
        end

        -- branch A : try taking the current set (if no card overlap)
        local item_lo, item_hi = lo[idx], hi[idx]
        if band(cur_lo, item_lo) == 0 and band(cur_hi, item_hi) == 0 then
            current_indices[cur_depth + 1] = idx
            dfs(
                idx + 1,
                bor(cur_lo, item_lo),
                bor(cur_hi, item_hi),
                cur_score + scores[idx],
                cur_depth + 1,
                rem_cards - sizes[idx]
            )
        end

        -- branch B : skip the current set
        dfs(idx + 1, cur_lo, cur_hi, cur_score, cur_depth, rem_cards)
    end

    dfs(1, 0, 0, 0, 0, #cards)

    -- reconstruct the resulting entries from the original list
    local best_sets = {}
    for i = 1, #best_indices do
        best_sets[i] = list[best_indices[i]]
    end

    if _G.DEBUGGING then
        local stopSeconds = love.timer.getTime()
        log.info('loops:', util.formatThousands(loops), 'best_score:', best_score, 'seconds:', stopSeconds-startSeconds)
        for i = 1, #best_sets do
            local set = best_sets[i]
            log.info(util.cards(set.cards)) -- TODO why is this sometimes not sorted? is that ok?
        end
    end

    return best_score, best_sets
end

---@param cards Card[]
---@return PokerInfo[]
function P.findAllHands(cards)
    assert(type(cards)=='table' and #cards>0)
    assert(isCard(cards[1]))

    ---@type Card[][]
    local candidates
    if #cards < 5 then
        candidates = { cards }
    else
        candidates = generateCombinations(cards, 5)
    end

    local list = {}
    for i = 1, #candidates do
        table.insert(list, classifyHand(candidates[i]))
    end
    table.sort(list, function(a,b) return a.ordSum * a.multiplier > b.ordSum * b.multiplier end)

    return list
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

    -- local unscored = 0
    local best
    for i = 1, #candidates do
        -- #candidates 10 cards = 252
        -- #candidates 11 cards = 462
        local eval = classifyHand(candidates[i])
        -- if eval.multiplier == 0 then unscored = unscored + 1 end
        if not best then
            best = eval
        elseif eval.ordSum * eval.multiplier > best.ordSum * best.multiplier then
            -- use ordSum (not scoreSum) so we can tell the difference between KKKJJ and QQJJJ
            best = eval
        end
    end

    -- assert(best)
    -- log.info(#cards, 'cards:', #candidates, 'candidates, ', #candidates - unscored, 'scored')
    return best
end

return P

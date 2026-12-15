local poker = {}

poker.handScore = {
  ['Royal Flush'] = 100,
  ['Straight Flush'] = 75,
  ['Four of a Kind'] = 50,
  ['Full House'] = 25,
  ['Flush'] = 20,
  ['Straight'] = 15,
  ['Three of a Kind'] = 10,
  ['Two Pair'] = 5,
  ['One Pair'] = 2,
  ['High Card'] = 1,
}

local ORDINAL_VALUE = {
  ['2'] = 2,
  ['3'] = 3,
  ['4'] = 4,
  ['5'] = 5,
  ['6'] = 6,
  ['7'] = 7,
  ['8'] = 8,
  ['9'] = 9,
  ['10'] = 10,
  ['J'] = 11,
  ['Q'] = 12,
  ['K'] = 13,
  ['A'] = 14,
}

local function cardValue(card)
  -- local val = ORDINAL_VALUE[tostring(card.ordinal)]
  local val = ORDINAL_VALUE[card.ordinal]
  if not val then
    -- error('Unknown card ordinal: ' .. tostring(card.ordinal))
    error('Unknown card ordinal: ' .. card.ordinal)
  end
  return val
end

local function isFlush(hand)
  if #hand < 2 then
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

-- Returns isStraight (boolean), isRoyalStraight (boolean)
local function checkStraight(hand)
  if #hand ~= 5 then
    return false, false
  end

  local vals = {}
  for i = 1, 5 do
    vals[i] = cardValue(hand[i])
  end
  table.sort(vals)

  for i = 2, 5 do
    if vals[i] == vals[i - 1] then
      return false, false
    end
  end

  if vals[5] - vals[1] == 4 then
    return true, (vals[1] == 10)
  end

  -- Wheel straight: A-2-3-4-5 -> sorted values are 2, 3, 4, 5, 14
  if vals[1] == 2 and vals[2] == 3 and vals[3] == 4 and vals[4] == 5 and vals[5] == 14 then
    return true, false
  end

  return false, false
end

local function classifyHand(hand)
  local rankCounts = {}
  local ordinalSum = 0

  for i = 1, #hand do
    local v = cardValue(hand[i])
    ordinalSum = ordinalSum + v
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

  local flush = (#hand == 5) and isFlush(hand)
  local straight, royal = checkStraight(hand)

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

  local multiplier = poker.handScore[handType] or 1
  local score = ordinalSum * multiplier

  return {
    handType = handType,
    ordinalSum = ordinalSum,
    multiplier = multiplier,
    score = score,
    cards = hand,
  }
end

---@param arr table of card objects
---@param k integer 5
---@return table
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

---@param cards table
---@return integer[]
---@return integer best score
---@return string|nil = 'Flush'|'Four of a Kind'|'Full House'|'High Card'|'One Pair'|'Royal Flush'|'Straight Flush'|'Straight'|'Three of a Kind'|'Two Pair'
function poker.findBestHand(cards)
  if type(cards) ~= 'table' or #cards == 0 then
    return {}, 0, nil
  end
  if #cards > 10 then
    error('Expected between 1 and 10 cards, got ' .. tostring(#cards))
  end

  local candidates
  if #cards < 5 then
    candidates = { cards }
  else
    candidates = generateCombinations(cards, 5)
  end

  local best = nil
  for i = 1, #candidates do
    local eval = classifyHand(candidates[i])
    if not best or eval.score > best.score then
      best = eval
    end
  end

  return best.cards, best.score, best.handType
end

-- ==========================================
-- Test Runner
-- ==========================================
local function assertEqual(actual, expected, msg)
  if actual ~= expected then
    error(string.format('FAIL: %s | expected %s, got %s', msg, tostring(expected), tostring(actual)))
  end
end

local function makeCards(specs)
  local out = {}
  for i = 1, #specs do
    out[i] = { suit = specs[i][1], ordinal = specs[i][2] }
  end
  return out
end

local tests = {
  {
    name = 'Royal Flush (10+11+12+13+14 = 60 * 100)',
    cards = makeCards({
      { 'Spade', '10' }, { 'Spade', 'J' }, { 'Spade', 'Q' }, { 'Spade', 'K' }, { 'Spade', 'A' }
    }),
    expectedType = 'Royal Flush',
    expectedScore = 6000,
  },
  {
    name = 'Straight Flush (5+6+7+8+9 = 35 * 75)',
    cards = makeCards({
      { 'Heart', '5' }, { 'Heart', '6' }, { 'Heart', '7' }, { 'Heart', '8' }, { 'Heart', '9' }
    }),
    expectedType = 'Straight Flush',
    expectedScore = 2625,
  },
  {
    name = 'Wheel Straight Flush A-2-3-4-5 (14+2+3+4+5 = 28 * 75)',
    cards = makeCards({
      { 'Club', 'A' }, { 'Club', '2' }, { 'Club', '3' }, { 'Club', '4' }, { 'Club', '5' }
    }),
    expectedType = 'Straight Flush',
    expectedScore = 2100,
  },
  {
    name = 'Four of a Kind (9*4 + 3 = 39 * 50)',
    cards = makeCards({
      { 'Spade', '9' }, { 'Heart', '9' }, { 'Diamond', '9' }, { 'Club', '9' }, { 'Spade', '3' }
    }),
    expectedType = 'Four of a Kind',
    expectedScore = 1950,
  },
  {
    name = 'Full House (12*3 + 7*2 = 50 * 25)',
    cards = makeCards({
      { 'Spade', 'Q' }, { 'Heart', 'Q' }, { 'Diamond', 'Q' }, { 'Club', '7' }, { 'Heart', '7' }
    }),
    expectedType = 'Full House',
    expectedScore = 1250,
  },
  {
    name = 'Flush (2+4+6+8+13 = 33 * 20)',
    cards = makeCards({
      { 'Diamond', '2' }, { 'Diamond', '4' }, { 'Diamond', '6' }, { 'Diamond', '8' }, { 'Diamond', 'K' }
    }),
    expectedType = 'Flush',
    expectedScore = 660,
  },
  {
    name = 'Straight A-2-3-4-5 offsuit (14+2+3+4+5 = 28 * 15)',
    cards = makeCards({
      { 'Spade', 'A' }, { 'Heart', '2' }, { 'Diamond', '3' }, { 'Club', '4' }, { 'Spade', '5' }
    }),
    expectedType = 'Straight',
    expectedScore = 420,
  },
  {
    name = 'Three of a Kind (8*3 + 4 + 2 = 30 * 10)',
    cards = makeCards({
      { 'Spade', '8' }, { 'Heart', '8' }, { 'Diamond', '8' }, { 'Club', '4' }, { 'Heart', '2' }
    }),
    expectedType = 'Three of a Kind',
    expectedScore = 300,
  },
  {
    name = 'Two Pair (10*2 + 5*2 + 3 = 33 * 5)',
    cards = makeCards({
      { 'Spade', '10' }, { 'Heart', '10' }, { 'Diamond', '5' }, { 'Club', '5' }, { 'Spade', '3' }
    }),
    expectedType = 'Two Pair',
    expectedScore = 165,
  },
  {
    name = 'One Pair (11*2 + 9 + 6 + 2 = 39 * 2)',
    cards = makeCards({
      { 'Spade', 'J' }, { 'Heart', 'J' }, { 'Diamond', '9' }, { 'Club', '6' }, { 'Spade', '2' }
    }),
    expectedType = 'One Pair',
    expectedScore = 78,
  },
  {
    name = 'High Card (14 + 11 + 8 + 5 + 3 = 41 * 1)',
    cards = makeCards({
      { 'Spade', 'A' }, { 'Heart', 'J' }, { 'Diamond', '8' }, { 'Club', '5' }, { 'Spade', '3' }
    }),
    expectedType = 'High Card',
    expectedScore = 41,
  },

  -- Edge cases: 1 to 4 cards
  {
    name = '1 card -> High Card (A = 14 * 1)',
    cards = makeCards({
      { 'Spade', 'A' }
    }),
    expectedType = 'High Card',
    expectedScore = 14,
  },
  {
    name = '2 cards -> One Pair (6*2 + 4 = 16 * 2)',
    cards = makeCards({
      { 'Spade', '6' }, { 'Heart', '6' }
    }),
    expectedType = 'One Pair',
    expectedScore = 24,
  },
  {
    name = '3 cards -> Three of a Kind (5*3 = 15 * 10)',
    cards = makeCards({
      { 'Spade', '5' }, { 'Heart', '5' }, { 'Diamond', '5' }
    }),
    expectedType = 'Three of a Kind',
    expectedScore = 150,
  },
  {
    name = '4 cards -> Four of a Kind (7*4 = 28 * 50)',
    cards = makeCards({
      { 'Spade', '7' }, { 'Heart', '7' }, { 'Diamond', '7' }, { 'Club', '7' }
    }),
    expectedType = 'Four of a Kind',
    expectedScore = 1400,
  },

  -- Edge cases: 6 to 10 cards selecting best 5-card subset
  {
    name = '6 cards -> picks Flush (2+4+6+8+12 = 32 * 20) over junk',
    cards = makeCards({
      { 'Club', '2' }, { 'Club', '4' }, { 'Club', '6' }, { 'Club', '8' }, { 'Club', 'Q' }, { 'Heart', 'A' }
    }),
    expectedType = 'Flush',
    expectedScore = 640,
  },
  {
    name = '10 cards -> picks Royal Flush (60 * 100) from mixed hand',
    cards = makeCards({
      { 'Heart', '2' }, { 'Diamond', '3' }, { 'Club', '9' }, { 'Spade', '10' }, { 'Spade', 'J' },
      { 'Spade', 'Q' }, { 'Spade', 'K' }, { 'Spade', 'A' }, { 'Heart', 'K' }, { 'Diamond', 'K' }
    }),
    expectedType = 'Royal Flush',
    expectedScore = 6000,
  },
}

for i = 1, #tests do
  local t = tests[i]
  local bestCards, bestScore, bestType = poker.findBestHand(t.cards)
  assertEqual(bestType, t.expectedType, t.name .. ' (handType)')
  assertEqual(bestScore, t.expectedScore, t.name .. ' (score)')
  local expectedLen = (#t.cards < 5) and #t.cards or 5
  assertEqual(#bestCards, expectedLen, t.name .. ' (card count)')
end

print(string.format('All %d tests passed!', #tests))

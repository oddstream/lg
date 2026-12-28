local bit = require("bit")
local band, bor = bit.band, bit.bor

--- Finds the combination of disjoint fruit sets that maximizes total score.
-- @param list Table of { set = {fruit_names...}, score = number }, sorted descending by score.
-- @param fruits Table mapping fruit_name -> { bit_lo = int, bit_hi = int }.
-- @param max_fruits Optional integer representing total unique fruits available (defaults to 52).
-- @return best_score (number), best_selection (table of original list entries)
local function solve_fruit_basket(list, fruits, max_fruits)
    local n = #list
    max_fruits = max_fruits or 52

    -- 1. Precompute bitmasks, sizes, and scores into flat arrays for LuaJIT speed
    local lo = {}
    local hi = {}
    local scores = {}
    local sizes = {}
    local suffix_sum = {}

    for i = 1, n do
        local entry = list[i]
        local mask_lo, mask_hi = 0, 0
        local set = entry.set
        for j = 1, #set do
            local f = fruits[set[j]]
            mask_lo = bor(mask_lo, f.bit_lo)
            mask_hi = bor(mask_hi, f.bit_hi)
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

    local best_score = 0
    local best_indices = {}
    local current_indices = {}

    -- 2. Recursive Branch and Bound search
    local function dfs(idx, cur_lo, cur_hi, cur_score, cur_depth, rem_fruits)
        if cur_score > best_score then
            best_score = cur_score
            -- Snapshot the current winning indices
            best_indices = {}
            for i = 1, cur_depth do
                best_indices[i] = current_indices[i]
            end
        end

        -- Base cases: out of items or not enough fruit capacity for even a 2-fruit set
        if idx > n or rem_fruits < 2 then
            return
        end

        -- Bound 1: Even taking ALL remaining sets can't beat best_score
        if cur_score + suffix_sum[idx] <= best_score then
            return
        end

        -- Bound 2: Tighter bound using remaining fruit capacity (each set has at least 2 fruits)
        local max_picks = math.floor(rem_fruits / 2)
        local end_idx = idx + max_picks - 1
        if end_idx < n then
            -- Sum of the next `max_picks` highest scores (valid since list is sorted descending)
            local optimistic_gain = suffix_sum[idx] - suffix_sum[end_idx + 1]
            if cur_score + optimistic_gain <= best_score then
                return
            end
        end

        -- Branch A: Try taking the current set (if no fruit overlap)
        local item_lo, item_hi = lo[idx], hi[idx]
        if band(cur_lo, item_lo) == 0 and band(cur_hi, item_hi) == 0 then
            current_indices[cur_depth + 1] = idx
            dfs(
                idx + 1,
                bor(cur_lo, item_lo),
                bor(cur_hi, item_hi),
                cur_score + scores[idx],
                cur_depth + 1,
                rem_fruits - sizes[idx]
            )
        end

        -- Branch B: Skip the current set
        dfs(idx + 1, cur_lo, cur_hi, cur_score, cur_depth, rem_fruits)
    end

    dfs(1, 0, 0, 0, 0, max_fruits)

    -- 3. Reconstruct the resulting entries from the original list
    local best_sets = {}
    for i = 1, #best_indices do
        best_sets[i] = list[best_indices[i]]
    end

    return best_score, best_sets
end
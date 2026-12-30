-- baize.lua

-- “One of my most productive days was throwing away 1000 lines of code.” – Ken Thompson

local log = require 'log'

local Button = require 'ui_button'
local Label = require 'ui_label'
local Flash = require 'ui_flash'
local Cardshop = require 'cardshop'
local Scene = require 'scene'
local Pile = require 'pile'
local Stock = require 'stock'
local Discard = require 'discard'
local Hand = require 'hand'
local Card = require 'card'
local util = require 'util'
local jinn = require 'jinn'

-- require 'colors'

---@class (exact) Rect
---@field x number
---@field y number
---@field width number
---@field height number

---@class (exact) PileState
---@field botHand Card[]
---@field stock Card[]
---@field discard Card[]
---@field apeHand Card[]
---@field botHandMeldScore integer
---@field botDiscardBonus integer
---@field apeHandMeldScore integer
---@field apeDiscardBonus integer

---@class (exact) Baize
---@field __index Baize
---@field __tostring function
---@field stroke table
---@field allLabels Label[]
---@field roundLabels Label[]
---@field botHandLabels Label[]
---@field botHandTotalLabel Label
---@field apeHandLabels Label[]
---@field apeHandTotalLabel Label
---@field buttons Button[]
---@field widgets Widget[]
---@field undoButton Button
---@field knockButton Button
---@field cashoutButton Button
---@field cardshopButton Button
---@field roundLabel Label
---@field botRoundsWonLabel Label
---@field apeRoundsWonLabel Label
---@field stock Stock
---@field discard Discard
---@field botHand Hand
---@field apeHand Hand
---@field undoStack PileState
---@field jinn Jinn
---@field new function
---@field load function
---@field unload function
---@field recall function
---@field deal function
---@field findCardAt function
---@field findPileAt function
---@field findWidgetAt function
---@field largestIntersection function
---@field mousePressed function
---@field mouseMoved function
---@field mouseReleased function
---@field keyPressed function
---@field resize function
---@field update function
---@field draw function

local Baize = {}
Baize.__index = Baize
setmetatable(Baize, {__index = Scene})

---@param rounds integer
function Baize.new(rounds)
    local o = Scene.new('baize')

    o.backgroundCanvas = nil

    do  -- scope for layout rectangle
        -- kludge: temporary dummy rect and layout
        -- to place stock and cards in center of screen
        local r = {x=0, y=0, width=love.graphics.getWidth(), height=love.graphics.getHeight()}

        o.stock = Stock.new()
        o.stock:layout(r)
        o.stock:fill(1)

        o.discard = Discard.new()
        o.discard:layout(r)

        o.botHand = Hand.new('bot')
        o.botHand:layout(r)
        o.apeHand = Hand.new('ape')
        o.apeHand:layout(r)
    end

    o.allPiles = { o.stock, o.discard, o.botHand, o.apeHand }

    o.undoStack = {}

    o.buttons = {}

    o.undoButton = Button.new({
        state = 'disabled',
        icon = 'undo',
        -- text = 'Undo',
        radiusFactor = 3,
        backColor = 'Black',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apeKnockOrDraw']  = function()
                if #o.undoStack > 1 and o.jinn.state == 'apeKnockOrDraw' then
                    return 'enabled'
                else
                    return 'hidden'
                end
            end,
            ['apeDiscard']      = 'hidden',
            ['botKnockOrDraw']  = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'hidden',
        },
        fn = function()
            o:undoPop()
        end
        })
    table.insert(o.buttons, o.undoButton)

    o.knockButton = Button.new({
        state = 'enabled',
        text = 'Knock',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'disabled',
            ['gameover']        = 'hidden',
            -- ['apeKnockOrDraw']  = 'enabled',
            ['apeKnockOrDraw']  = function()
                if o.apeHand.deadwood <= 10 then
                    return 'enabled'
                else
                    return 'disabled'
                end
            end,
            ['apeDiscard']      = 'disabled',
            ['botKnockOrDraw']  = 'disabled',
            ['botDiscard']      = 'disabled',
            ['cashout']         = 'hidden',
        },
        fn = function()
            o.jinn:knock()
        end
    })
    table.insert(o.buttons, o.knockButton)

    o.cashoutButton = Button.new({
        state = 'hidden',
        text = 'Cashout',
        radiusFactor = 2,
        backColor = 'Gold',
        foreColor = 'Black',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apeKnockOrDraw']  = 'hidden',
            ['apeDiscard']      = 'hidden',
            ['botKnockOrDraw']  = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'enabled',
        },
        fn = function() o.jinn:cashout() end,
    })
    table.insert(o.buttons, o.cashoutButton)

    o.cardshopButton = Button.new({
        state = 'disabled',
        text = 'Shop',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apeKnockOrDraw']  = function()
                if o:cardshopOpen() then
                    return 'enabled'
                else
                    return 'hidden'
                end
            end,
            ['apeDiscard']      = 'hidden',
            ['botKnockOrDraw']  = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'hidden',
        },
        fn = function()
            TransitionToScene(Cardshop.new(o:cardshopCards(),
                ---@param c Card
                function(c)
                    log.info('card returned from shop is', tostring(c))
                    local idx = o.discard:indexOf(c)
                    o.discard:removeByIndex(idx)
                    o.apeHand:push(c)
                    o.jinn.apeDiscardBonus = o.jinn.apeDiscardBonus - c.score
                    o.jinn:notifyCardMove(c, o.discard, o.apeHand)
                    -- jinn setState 'apeDiscard' handled by notifyCardMove
                    -- reposition cards from cardshop positions to Baize.discard
                    for _, dc in ipairs(o.discard.cards) do
                        dc.x = dc.owner.x     -- c.owner == Baize.discard
                        dc.y = dc.owner.y
                    end

                end
        ))
        end,
    })
    table.insert(o.buttons, o.cardshopButton)

    o.roundLabel = Label.new({
        -- backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
        statemap = {
            ['setup']           = 'enabled',
            ['recall']          = 'hidden',
            ['gameover']        = 'enabled',
            ['apeKnockOrDraw']  = 'enabled',
            ['apeDiscard']      = 'enabled',
            ['botKnockOrDraw']  = 'enabled',
            ['botDiscard']      = 'enabled',
            ['cashout']         = 'hidden',
        },
    })
    o.botRoundsWonLabel = Label.new({
        -- backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
        statemap = {
            ['setup']           = 'enabled',
            ['recall']          = 'hidden',
            ['gameover']        = 'enabled',
            ['apeKnockOrDraw']  = 'enabled',
            ['apeDiscard']      = 'enabled',
            ['botKnockOrDraw']  = 'enabled',
            ['botDiscard']      = 'enabled',
            ['cashout']         = 'hidden',
        },
    })
    o.apeRoundsWonLabel = Label.new({
        -- backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
        statemap = {
            ['setup']           = 'enabled',
            ['recall']          = 'hidden',
            ['gameover']        = 'enabled',
            ['apeKnockOrDraw']  = 'enabled',
            ['apeDiscard']      = 'enabled',
            ['botKnockOrDraw']  = 'enabled',
            ['botDiscard']      = 'enabled',
            ['cashout']         = 'hidden',
        },
    })

    o.botHandLabels = {}
    o.apeHandLabels = {}
    for _ = 1, 5 do
        table.insert(o.botHandLabels,
            Label.new({
                font = _G.UI_FONT_SMALL,
                foreColor = 'Gold',
                -- backColor = 'Black',
                state = 'enabled',
                statemap = {
                    ['setup']           = 'hidden',
                    ['recall']          = 'enabled',
                    ['gameover']        = 'hidden',
                    ['apeKnockOrDraw']  = 'hidden',
                    ['apeDiscard']      = 'hidden',
                    ['botKnockOrDraw']  = 'hidden',
                    ['botDiscard']      = 'hidden',
                    ['cashout']         = 'enabled',
                },
            }))
        table.insert(o.apeHandLabels,
            Label.new({
                font = _G.UI_FONT_SMALL,
                foreColor = 'Gold',
                -- backColor = 'Black',
                state = 'enabled'
            }))
    end
    o.botHandTotalLabel = Label.new({
        foreColor = 'Ivory',
        -- backColor = 'Black',
        state = 'enabled',
            statemap = {
                ['setup']           = 'hidden',
                ['recall']          = 'enabled',
                ['gameover']        = 'hidden',
                ['apeKnockOrDraw']  = 'hidden',
                ['apeDiscard']      = 'hidden',
                ['botKnockOrDraw']  = 'hidden',
                ['botDiscard']      = 'hidden',
                ['cashout']         = 'enabled',
            }
    })
    o.apeHandTotalLabel = Label.new({
        foreColor = 'Ivory',
        -- backColor = 'Black',
        state = 'enabled',
    })

    o.allLabels = {
        o.roundLabel, o.botRoundsWonLabel, o.apeRoundsWonLabel,
        o.botHandTotalLabel, o.apeHandTotalLabel
    }
    for _, l in ipairs(o.botHandLabels) do
        table.insert(o.allLabels, l)
    end
    for _, l in ipairs(o.apeHandLabels) do
        table.insert(o.allLabels, l)
    end
    o.roundLabels = {
        o.roundLabel, o.botRoundsWonLabel, o.apeRoundsWonLabel,
    }

    o.widgets = {}
    for _, w in ipairs(o.buttons) do
        o.widgets[#o.widgets + 1] = w
    end
    for _, w in ipairs(o.allLabels) do
        o.widgets[#o.widgets + 1] = w
    end

    setmetatable(o, Baize)

    o.elapsed = 5.0	-- count down jinn action; start higher than 1.0 to get going immediately
    o.jinn = jinn.new(o, rounds)

    -- resize (==layout) called during jinn action() 'setup' -> Baize.deal()

    return o
end

function Baize:load()
    -- print "baize loaded"
end

function Baize:unload()
    -- print "baize unloaded"
    self.backgroundCanvas = nil
end

---@return boolean
function Baize:cardshopOpen()
    if self.jinn and self.jinn.botDiscardBonus and self.jinn.apeDiscardBonus then
        return #self.discard.cards > 1 and self.jinn.apeDiscardBonus >= 11 and self.jinn.botDiscardBonus >= 11
    end
    return false
end

---@return Card[]
function Baize:cardshopCards()
    -- which cards to display, and how many?

    -- could display a random selection, but we're trying to reduce the 'play against the
    -- random number generator' gameplay

    -- could display some of the highest value cards, but what if ape
    -- is trying to build a flush, or just needs a low card to make their hand?

    -- could display the most recently discarded cards, which would be topmost in ape's mind
    -- this would be at most two hands of 5 cards, which would fit across screen ok

    --- ooh look! an iterator!
    ---@param t table
    ---@param n integer
    ---@return function
    local function last(t, n)
        local start = math.max(1, #t - n + 1)
        local i = start - 1
        return function()
            i = i + 1
            if i <= #t then
                return i, t[i]
            end
        end
    end

    local arr = {}
    for _, c in last(self.discard.cards, 10) do
        if c ~= self.discard:peek() then
            arr[#arr+1] = c
        end
    end

    return arr
end

function Baize:undoPush()
    self.undoStack[#self.undoStack+1] = {
        botHand = self.botHand:copyCards(),
        stock = self.stock:copyCards(),
        discard = self.discard:copyCards(),
        apeHand = self.apeHand:copyCards(),
        botHandMeldScore = self.botHand.meldScore,
        botDiscardBonus = self.jinn.botDiscardBonus,
        apeHandMeldScore = self.apeHand.meldScore,
        apeDiscardBonus = self.jinn.apeDiscardBonus,
    }
end

function Baize:undoPop()
    if #self.undoStack < 2 then
        log.warn('attempt to pop undo stack when length is', #self.undoStack)
        return
    end
    if self.jinn.state ~= 'apeKnockOrDraw' then
        log.warn('cannot undo in state', self.jinn.state)
        return
    end

    -- remove top stack item
    table.remove(self.undoStack)

    -- replace piles with top item (popping it)
    ---@type PileState
    local ps = table.remove(self.undoStack)
    self.botHand:replaceCards(ps.botHand)
    self.stock:replaceCards(ps.stock)
    self.discard:replaceCards(ps.discard)
    self.apeHand:replaceCards(ps.apeHand)

    self.botHand.meldScore = ps.botHandMeldScore
    self.jinn.botDiscardBonus = ps.botDiscardBonus
    self.apeHand.meldScore = ps.apeHandMeldScore
    self.jinn.apeDiscardBonus = ps.apeDiscardBonus

    self.jinn:botHandChanged()
    self.stock:fan()
    self.discard:fan()
    self.jinn:apeHandChanged()

    -- push new top item
    self:undoPush()
end

function Baize:recall()
    -- recall all cards from all piles (not stock) to stock
    for _, p in ipairs({self.botHand, self.discard, self.apeHand}) do
        while next(p.cards) do
            self.stock:push(p:pop())
        end
    end
    -- log.info(#self.stock.cards, 'cards in stock after recall')
end

function Baize:deal()
    -- log.info(#self.stock.cards, 'cards in stock before deal')

    util.play('deal')

    self.stock:shuffle()

    assert(self.botHand.size<#self.stock.cards)
    for _ = 1, self.botHand.size do
        self.botHand:push(self.stock:pop())
    end

    assert(self.apeHand.size<#self.stock.cards)
    for _ = 1, self.apeHand.size do
        self.apeHand:push(self.stock:pop())
    end

    self.discard:push(self.stock:pop())

    -- TODO this doesn't belong here
    -- now only needed to set initial position of widgets
    self:resize(love.graphics.getWidth(), love.graphics.getHeight())
end

---@param x number
---@param y number
---@return Card|nil
function Baize:findCardAt(x, y)
    -- only look at top card of stock and discard Piles
    if #self.stock.cards > 0 then
        local c = self.stock.cards[#self.stock.cards]
        if not c.isCard(c) then
            log.error('Not a card at index', #self.stock.cards, 'of', self.stock)
            return nil
        end
        if util.inRect(x, y, c:getRect()) then
            return c
        end
    end
    if #self.discard.cards > 0 then
        local c = self.discard.cards[#self.discard.cards]
        if not c.isCard(c) then
            log.error('Not a card at index', #self.discard.cards, 'of', self.discard)
            return nil
        end
        if util.inRect(x, y, c:getRect()) then
            return c
        end
    end
    if #self.apeHand.cards > 0 then
        for i = #self.apeHand.cards, 1, -1 do
            local c = self.apeHand.cards[i]
            if not c.isCard(c) then
                log.error('Not a card at index', i, 'of', self.apeHand)
                return nil
            end
            if util.inRect(x, y, c:getRect()) then
                return c
            end
        end
    end
    return nil
end

---@param x number
---@param y number
---@return Pile|nil
function Baize:findPileAt(x, y)
    for _, pile in ipairs({self.apeHand, self.discard}) do
        if util.inRect(x, y, pile:getRect()) then
            return pile
        end
    end
    return nil
end

---@param x number
---@param y number
---@return Widget|Button|nil
function Baize:findWidgetAt(x, y)
    for _, b in ipairs(self.buttons) do
        if b:isPointOver(x, y) then
            return b
        end
    end
    return nil
end

---@param c Card|Widget|Label|Button
---@return Pile|nil
function Baize:largestIntersection(c)
    local largestArea = 0
    local pile
    local cx, cy, cw, ch = c:getRect()
    for _, p in ipairs({self.discard, self.apeHand}) do
        local px, py, pw, ph = p:getRect()
        local area = util.overlapArea(cx, cy, cw, ch, px, py, pw, ph)
        if area > largestArea then
            largestArea = area
            pile = p
        end
    end
    return pile
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Baize:mousePressed(x, y, button, istouch, presses)
    if self.stroke then
        log.warn('mousePressed', button, 'already a stroke')
        return
    end
    local c = self:findCardAt(x, y)
    if c then
        if not c:static() then
            log.warn('mousePressed', c, 'is not static')
        end
        self.stroke = {
            init = {x = x, y = y},
            object = c,
            objectType = 'card',
        }
        c:startDrag()
        love.mouse.setVisible(false)
        -- log.info('mousePressed', 'card', 'dragStart', c.dragStart.x, c.dragStart.y)
    else
        local widget = self:findWidgetAt(x, y)
        if widget then
            -- log.info('widget mousePressed', widget.state)
            if widget.state == 'enabled' then
                self.stroke = {
                    init = {x = x, y = y},
                    object = widget,
                    objectType = 'widget',
                }
                widget.state = 'pressed'
            else
                log.warn('widget is not active', widget.state)
            end
        end
    end
end

---@param x number
---@param y number
---@param dx number
---@param dy number
---@param istouch boolean
function Baize:mouseMoved(x, y, dx, dy, istouch)
    -- dx, dy The amount moved along the x- and y-axis since the last time love.mousemoved was called.
    if not self.stroke then
        return
    end
    local dx2, dy2 = x - self.stroke.init.x, y - self.stroke.init.y
    if self.stroke.objectType == 'card' then
        local c = self.stroke.object
        c:dragBy(dx2, dy2)
    end
    -- we don't drag widgets, so no action required
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
function Baize:mouseReleased(x, y, button, istouch, presses)
    -- do the card drag and tap moving logic at the Baize level
    -- because piles don't know about other piles
    if not self.stroke then
        return
    end
    love.mouse.setVisible(true)
    if self.stroke.objectType == 'card' then
        local c = self.stroke.object
        -- card:wasDragged allows the card to move a little when tapped
        if c:wasDragged() then
            -- log.info('mouseReleased', card, 'dragged to', card.x, card.y)
            local dst = self:largestIntersection(c)
            if not dst then
                -- dragging a hand card into nowhere - short cut for dragging to discard pile
                if self.jinn:isAllowed(c, c.owner, self.discard) then
                    local from, to = c.owner, self.discard
                    from:removeCard(c)
                    to:push(c)
                    c:stopDrag()
                    self.jinn:notifyCardMove(c, from, to)
                else
                    c:cancelDrag()
                    c.owner:fan() -- animate dragged card back to owner
                end
            else
                -- log.info('drag', card, 'from', card.owner, 'to', dst)
                if c.owner == dst then
                    c:stopDrag()
                    c.owner:cardDragged(c)
                    self.jinn:apeHandChanged()
                else -- dragging card to a different pile
                    if self.jinn:isAllowed(c, c.owner, dst) then
                        local from, to = c.owner, dst
                        from:removeCard(c)
                        dst:insertCard(c)
                        c:stopDrag()
                        self.jinn:notifyCardMove(c, from, to)
                    else
                        c:cancelDrag()
                        c.owner:fan() -- animate dragged card back to owner
                    end
                end
            end
        else -- card was not dragged, so we'll call that a tap
            -- log.info('mouseReleased', card, 'tapped (not dragged)')
            if c.owner == self.stock then
                if self.jinn:isAllowed(c, self.stock, self.apeHand) then
                    c:stopDrag()
                    self.stock:pop() -- .owner is now nil
                    self.apeHand:push(c)
                    self.jinn:notifyCardMove(c, self.stock, self.apeHand)
                else
                    c:cancelDrag()
                end
            elseif c.owner == self.discard then
                if self.jinn:isAllowed(c, self.discard, self.apeHand) then
                    c:stopDrag()
                    self.discard:pop()      assert(c.meld==0)
                    self.apeHand:push(c)    assert(c.meld==0)
                    self.jinn:notifyCardMove(c, self.discard, self.apeHand)
                else
                    c:cancelDrag()
                end
            elseif c.owner == self.apeHand and self.jinn.state == 'apeDiscard' then
                if self.jinn:isAllowed(c, self.apeHand, self.discard) then
                    c:stopDrag()
                    self.apeHand:removeCard(c)
                    self.discard:push(c)
                    self.jinn:notifyCardMove(c, self.apeHand, self.discard)
                else
                    c:cancelDrag()
                end
            else
                c:cancelDrag()
            end
        end
        assert(not c:dragging())
    elseif self.stroke.objectType == 'widget' then
        -- check mouse is still over button before triggering action
        local widget = self.stroke.object
        if widget:isPointOver(x, y) then
            if type(widget.fn) == 'function' then
                util.play('click')
                widget.fn()
            end
        end
        widget.state = 'enabled'
    end
    self.stroke = nil
end

--[[
---@param x number
---@param y number
---@param button number
function Baize:mouseTapped(x, y, button)
    if self.stroke.objectType == 'card' then
        local c = self.stroke.object
        -- log.info('mouseTapped on', c, 'at', c.x, c.y)
        -- tapping on stock, move top card to ape hand
        -- tapping on discard, move top card to ape hand
        -- tapping on ape hand, move card to discard pile
        c.owner:tapped(c)
    end
end
]]

---@param key string
function Baize:keyPressed(key)
    if key == 'escape' or key == 'backspace' then
        PopScene()	-- pop Baize to go back to Menu
    elseif key == 'f' then
        for _, c in ipairs(self.botHand.cards) do
            c:flip()
        end
        if next(self.stock.cards) then
            self.stock:peek():flip()
        end
    elseif key == 'm' then
        Flash.new('Message One')
        Flash.new('Message Two')
        Flash.new('Message Three')
        Flash.new('Message Four')
    elseif key == 'u' then
        self:undoPop()
    end
end

---@param w number
---@param h number
function Baize:resize(w, h)
    -- log.info("Baize resized to: " .. w .. "x" .. h)
    self.backgroundCanvas = nil	-- regenerate this at next draw()

    local rl = {x=0, y=0, width=_G.SETTINGS.labelWidth, height=h}
    local rc = {x=_G.SETTINGS.labelWidth, y=0, width=w-_G.SETTINGS.labelWidth, height=h}
    -- consider using love.window.getSafeArea()

    for _, p in ipairs(self.allPiles) do
        p:resize(w, h)
        p:layout(rc)
        p:fan()
    end

    local x, y

    -- center the buttons on a vertical line 3/4 of a card width from the right margin of rectangle
    -- knock, cashout buttons sit on top of each other
    x = rc.x + rc.width - _G.SETTINGS.cardWidth * 0.75

    self.undoButton:resize(w, h)
    self.undoButton:setPosition(x, rc.y + self.undoButton.radius * 2)

    y = rc.height / 2
    for _, b in ipairs({self.knockButton, self.cashoutButton}) do
        b:resize(w, h)	-- recalc radius
        b:setPosition(x, y)
    end

    -- put the shop button to the right of the discard pile
    x = self.discard.x + self.discard.width + self.discard.width
    y = rc.height / 2
    self.cardshopButton:resize(w, h)	-- recalc radius
    self.cardshopButton:setPosition(x, y)

    for _, l in ipairs(self.allLabels) do
        l:resize(w, h)
    end

    y = self.botHand.y
    for _, l in ipairs(self.roundLabels) do
        l:setPosition(rl.x, y)
        y = y + l.height
    end

    y = self.botHand.y
    self.botHandTotalLabel:setPosition(rl.x, y)
    for _, l in ipairs(self.botHandLabels) do
        y = y + l.height
        l:setPosition(rl.x, y)
    end

    -- gives enough space to show 4 of the 5 possible ape hand labels
    y = self.apeHand.y - self.apeHandTotalLabel.height
    self.apeHandTotalLabel:setPosition(rl.x, y)
    for _, l in ipairs(self.apeHandLabels) do
        y = y + l.height
        l:setPosition(rl.x, y)
    end

end

---@param dt_seconds number
function Baize:update(dt_seconds)

    for _, src in ipairs(self.allPiles) do
        src:update(dt_seconds)
    end
    if self.stroke and self.stroke.objectType == 'card' then
        local c = self.stroke.object
        c:update(dt_seconds)
    end

    self.elapsed = self.elapsed + dt_seconds
    if self.elapsed > 1.0 then
        self.jinn:action()
        self.elapsed = 0.0
    end

    for _, wgt in ipairs(self.widgets) do
        if wgt.state ~= 'pressed' then
            if wgt.statemap and wgt.statemap[self.jinn.state] then
                local wsm = wgt.statemap[self.jinn.state]
                if type(wsm) == 'string' then
                    wgt.state = wsm
                elseif type(wsm) == 'function' then
                    wgt.state = wsm()
                end
            end
        end
    end

    -- Fly.update(dt_seconds)
    Flash.update(dt_seconds)
end

function Baize:draw()
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.DarkGreen)
    end
    love.graphics.setColor(1,1,1,1)
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    for _, p in ipairs(self.allPiles) do
        p:draw()
    end

    for _, p in ipairs(self.allPiles) do
        for _, c in ipairs(p.cards) do
            if c:static() then
                c:draw()
            end
        end
    end
    for _, p in ipairs(self.allPiles) do
        for _, c in ipairs(p.cards) do
            if c:transitioning() then
                c:draw()
            end
        end
    end
    for _, p in ipairs(self.allPiles) do
        for _, c in ipairs(p.cards) do
            if c:flipping() then
                c:draw()
            end
        end
    end
    for _, p in ipairs(self.allPiles) do
        for _, c in ipairs(p.cards) do
            if c:dragging() then
                c:draw()
            end
        end
    end

    for _, b in ipairs(self.buttons) do
        b:draw()
    end
    for _, l in ipairs(self.allLabels) do
        l:draw()
    end

    -- Fly.draw()
    Flash.draw()

    -- drawn all the cards, now draw some bling on top of them
    for _, p in ipairs(self.allPiles) do
        p:drawBling()
    end

    if _G.DEBUGGING then
        util.setColor('Ivory', 0.5)
        local font = love.graphics.getFont()
        local w = love.graphics.getWidth()
        local tw = font:getWidth(self.jinn.state)
        local th = font:getHeight()
        love.graphics.print(self.jinn.state, w/2 - tw/2, 0)
    end
end

return Baize

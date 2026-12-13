-- baize.lua

-- “One of my most productive days was throwing away 1000 lines of code.” – Ken Thompson

local log = require 'log'

local Button = require 'ui_button'
local Label = require 'ui_label'
local Flash = require 'ui_flash'
local Fly = require 'ui_fly'
local Scene = require 'scene'
local Pile = require 'pile'
local Stock = require 'stock'
local Discard = require 'discard'
local Stash = require 'stash'
local Hand = require 'hand'
local Card = require 'card'
local Cardshop = require 'cardshop'
local util = require 'util'
local jinn = require 'jinn'

-- require 'colors'

---@class (exact) Rect
---@field x number
---@field y number
---@field width number
---@field height number

---@class (exact) Baize
---@field __index Baize
---@field __tostring function
---@field stroke table
---@field allLabels Label[]
---@field leftLabels Label[]
---@field buttons Button[]
---@field widgets Widget[]
---@field selectButton Widget
---@field playButton Widget
---@field cashoutButton Widget
---@field roundLabel Label
---@field botRoundsWonLabel Label
---@field apeRoundsWonLabel Label
---@field handLabel Label
---@field botSelLabel Label
---@field botScoreLabel Label
---@field apeSelLabel Label
---@field apeScoreLabel Label
---@field stateLabel Label
---@field new function
---@field load function
---@field unload function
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
---@field stock Stock
---@field discard Discard
---@field stash Pile
---@field botHand Hand
---@field apeHand Hand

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

        o.stash = Stash.new()
        o.stash:layout(r)

        o.botHand = Hand.new('bot')
        o.botHand:layout(r)
        o.apeHand = Hand.new('ape')
        o.apeHand:layout(r)
    end

    o.allPiles = { o.stock, o.discard, o.stash, o.botHand, o.apeHand }

    o.buttons = {}
    if love.system.getOS() == 'Android' then
        o.quitButton = Button.new({
            state = 'enabled',
            text = 'X',
            radiusFactor = 4,
            backColor = 'CornflowerBlue',
            foreColor = 'Ivory',
            fn = function() PopScene() end,
        })
        table.insert(o.buttons, o.quitButton)
    end

    o.cardshopButton = Button.new({
        state = 'disabled',
        text = 'Shop',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = function()
                if next(o.stash.cards) then
                    return 'enabled'
                else
                    return 'disabled'
                end
            end,
            ['apeDiscard']      = 'hidden',
            ['botPlayOrDraw']   = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'hidden',
        },
        fn = function()
            TransitionToScene(Cardshop.new(o.stash,
                ---@param c Card
                function(c)
                    -- log.info('card returned is', c)
                    local idx = o.stash:indexOf(c)
                    assert(idx, 'Cannot find card selected in shop in stash')
                    o.stash:removeByIndex(idx)
                    o.apeHand:push(c)
                    o.jinn:notifyCardMove(c, o.stash, o.apeHand)
                    -- o.jinn setState apeDiscard handled by notifyCardMove
                    -- local cost = c:value() * _G.SETTINGS.shopMarkup
                    local cost = math.pow(c:value(), 2) * 2
                    o.jinn.apeScoreThisRound = o.jinn.apeScoreThisRound - cost
                    Fly.new(o.apeHand,
                        o.apeScoreLabel,
                        string.format('-%d', cost),
                        function()
                            o.apeScoreLabel.text = string.format('Ape %d', o.jinn.apeScoreThisRound)
                        end
                    )
                end)
            )
        end,
    })
    table.insert(o.buttons, o.cardshopButton)

    o.selectButton = Button.new({
        state = 'enabled',
        text = 'Select',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']			= 'disabled',
            ['gameover']		= 'disabled',
            ['apePlayOrDraw']	= 'enabled',
            ['apeDiscard']		= 'enabled',
            ['botPlayOrDraw']	= 'enabled',
            ['botDiscard']		= 'enabled',
            ['cashout']			= 'enabled',
        },
        fn = function() o.jinn:autoSelect() end,
    })
    table.insert(o.buttons, o.selectButton)

    o.playButton = Button.new({
        state = 'enabled',
        text = 'Play',
        radiusFactor = 2,
        backColor = 'CornflowerBlue',
        foreColor = 'Ivory',
        statemap = {
            ['setup']           = 'disabled',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = function()
                if o.apeHand.sel == nil then
                    return 'disabled'
              	else
                  	return 'enabled'
                end
            end,
            ['apeDiscard']      = 'disabled',
            ['botPlayOrDraw']   = 'disabled',
            ['botDiscard']      = 'disabled',
            ['cashout']         = 'hidden',
        },
        fn = function()
            if o.apeHand.sel == nil then
                Flash.new('Select some cards then Play')
            else
                o.jinn:play()
            end
        end
    })
    table.insert(o.buttons, o.playButton)

    o.cashoutButton = Button.new({
        state = 'hidden',
        text = 'Cash Out',
        radiusFactor = 2,
        backColor = 'Gold',
        foreColor = 'Black',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = 'hidden',
            ['apeDiscard']      = 'hidden',
            ['botPlayOrDraw']   = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'enabled',
        },
        fn = function() o.jinn:cashout() end,
    })
    table.insert(o.buttons, o.cashoutButton)

    o.roundLabel =  Label.new({
        backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    o.botRoundsWonLabel = Label.new({
        backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    o.apeRoundsWonLabel = Label.new({
        backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    -- o.botTotalScoreLabel = Label.new({
    --     backColor = 'Black',
    --     foreColor = 'Ivory',
    --     state = 'enabled',
    -- })
    -- o.apeTotalScoreLabel = Label.new({
    --     backColor = 'Black',
    --     foreColor = 'Ivory',
    --     state = 'enabled',
    -- })

    o.handLabel = Label.new({
        backColor = 'DarkGreen',
        foreColor = 'Ivory',
        state = 'enabled',
    })

    o.botScoreLabel = Label.new({
        backColor = 'DarkGreen',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    o.botSelLabel = Label.new({
        -- backColor = 'DarkGreen',
        foreColor = 'Ivory',
        state = 'enabled',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = 'hidden',
            ['apeDiscard']      = 'hidden',
            ['botPlayOrDraw']   = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'enabled',
        },
    })

    o.apeScoreLabel = Label.new({
        backColor = 'DarkGreen',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    o.apeSelLabel = Label.new({
        -- backColor = 'DarkGreen',
        -- backColor = 'Black',
        foreColor = 'Ivory',
        state = 'enabled',
    })
    o.stateLabel = Label.new({
        -- backColor = 'DarkGreen',
        foreColor = 'Ivory',
        state = 'enabled',
        statemap = {
            ['setup']           = 'hidden',
            ['gameover']        = 'hidden',
            ['apePlayOrDraw']   = 'enabled',
            ['apeDiscard']      = 'enabled',
            ['botPlayOrDraw']   = 'hidden',
            ['botDiscard']      = 'hidden',
            ['cashout']         = 'hidden',
        },
    })
    o.allLabels = {
        o.roundLabel, o.botRoundsWonLabel, o.apeRoundsWonLabel,
        -- o.botTotalScoreLabel, o.apeTotalScoreLabel,
        o.handLabel,
        o.botScoreLabel, o.botSelLabel,
        o.apeScoreLabel, o.apeSelLabel,
        o.stateLabel
    }
    o.leftLabels = {
        o.roundLabel, o.botRoundsWonLabel, o.apeRoundsWonLabel,
        -- o.botTotalScoreLabel, o.apeTotalScoreLabel,
        o.handLabel,
        o.botScoreLabel,
        o.apeScoreLabel,
    }

    o.widgets = {}
    for _, w in ipairs(o.buttons) do
        o.widgets[#o.widgets + 1] = w
    end
    for _, w in ipairs(o.allLabels) do
        o.widgets[#o.widgets + 1] = w
    end

    setmetatable(o, Baize)

    o.elapsed = 1.0	-- count down jinn action; start high to get going immediately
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

function Baize:recall()
    -- recall all cards from all piles (not stock) to stock
    for _, p in ipairs({self.stash, self.botHand, self.discard, self.apeHand}) do
        while next(p.cards) do
            self.stock:push(p:pop())
        end
    end
    -- log.info(#self.stock.cards, 'cards in stock after recall')
end

function Baize:deal()
    -- log.info(#self.stock.cards, 'cards in stock before deal')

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
    if button == 2 then
        self.stroke = {init = {x = x, y = y}}
        love.mouse.setVisible(false)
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
    if button == 2 then
        for _, c in ipairs(self.apeHand.cards) do
            c:unselect()
        end
        self.jinn:apeHandChanged()
        self.stroke = nil
        return
    end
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
                    self.discard:pop()
                    self.apeHand:push(c)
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
            elseif c.owner == self.apeHand then
                c:stopDrag()
                if self.jinn:canToggleSelect(c) then
                    c:toggleSelect()
                    self.jinn:notifyCardTapped(c)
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
    elseif key == 'a' then
        self.jinn:autoSelect()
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
    end
end

---@param w number
---@param h number
function Baize:resize(w, h)
    -- log.info("Baize resized to: " .. w .. "x" .. h)
    self.backgroundCanvas = nil	-- regenerate this at next draw()

    local r = {x=0, y=0, width=w, height=h} -- rectangle to position cards within

    -- cardWidth has been resized by _G.SETTINGS.resize(w, h) in main.lua
    _G.UI_FONT = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardWidth / 4)

    for _, p in ipairs(self.allPiles) do
        p:resize(w, h)
        p:layout(r)
        p:fan()
    end

    -- center the buttons on a vertical line 3/4 of a card width from the right margin of rectangle
    local x = r.x + r.width - _G.SETTINGS.cardWidth * 0.75
    if self.quitButton then
        -- quit button at the top right
        self.quitButton:resize(w, h)	-- recalc radius
        local gap = self.quitButton.radius / 2
        self.quitButton:setPosition(
            x,
            r.y + self.quitButton.radius + gap
        )
    end

    -- cardshop button to right of discard pile
    self.cardshopButton:resize(w, h)
    local dx, dy, dw, dh = self.discard:getRect()
    self.cardshopButton:setPosition(
        dx + dw + (_G.SETTINGS.cardWidth * 0.75) + (self.cardshopButton.radius / 2),
        dy + dh / 2
    )

    -- play, cashout buttons sit at bottom of the screen/rectangle
    for _, b in ipairs({self.playButton, self.cashoutButton}) do
        b:resize(w, h)	-- recalc radius
        local gap = b.radius / 2
        b:setPosition(
            x,
            r.y + r.height - b.radius - gap
        )
    end
    -- select button sits above Play/Cashout buttons
    self.selectButton:resize(w, h)
    self.selectButton:setPosition(
        x,
        self.playButton.y - (self.selectButton.radius * 2) - (self.selectButton.radius / 2)
    )

    for _, l in ipairs(self.allLabels) do
        l:resize(w, h)
    end
    local y = r.y
    for _, l in ipairs(self.leftLabels) do
        l:setPosition(r.x, y)
        y = y + l.height
    end

    local hx, hy, hw, hh = self.botHand:getRect()
    -- self.botScoreLabel:setPosition(hx + hw, hy)
    self.botSelLabel:setPosition(hx + (hw/2) - (self.botSelLabel.width/2), hy + hh)

    hx, hy, hw, hh = self.apeHand:getRect()
    -- self.apeScoreLabel:setPosition(hx + hw, hy)
    self.apeSelLabel:setPosition(hx + (hw/2) - (self.apeSelLabel.width/2), hy + hh)

    self.stateLabel:setPosition(hx + (hw/2) - (self.apeSelLabel.width/2), hy - hh / 2)
end

---@return boolean
function Baize:allCardsStatic()
    -- experimental - wait for cards to stop animating
    for _, p in ipairs(self.allPiles) do
        for _, c in ipairs(p.cards) do
            if not c:static() then
                log.trace('...')
                return false
            end
        end
    end
    return true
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

    Fly.update(dt_seconds)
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

    Fly.draw()
    Flash.draw()

    -- drawn all the cards, now draw some bling on top of them
    for _, p in ipairs(self.allPiles) do
        p:drawBling()
    end
end

return Baize

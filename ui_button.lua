-- ui_button.lua

local Widget = require 'ui_widget'
local log = require 'log'
local util = require 'util'

---@class Button : Widget
---@field text? string
---@field icon? string 'assets/icons/' .. Button.icon .. '.png'
---@field img? love.Image
---@field radius number
---@field radiusFactor number
---@field foreColor string
---@field backColor? string

local Button = {}
Button.__index = Button
setmetatable(Button, {__index = Widget})

---@param o table
function Button.new(o)
    ---@class Button
    o = Widget.new(o)
    if o.icon then
        local fname = 'assets/icons/' .. o.icon .. '.png'
        local imageData = love.image.newImageData(fname)
        if not imageData then
            log.error('could not load', fname)
        else
            o.img = love.graphics.newImage(imageData)
            assert(o.img)
            -- o.imgWidth = imageData:getWidth()
            -- o.imgHeight = imageData:getHeight()
            -- log.trace('loaded', fname, o.imgWidth, o.imgHeight)
        end
	end

    return setmetatable(o, Button)
end

---@param x number
---@param y number
---@return boolean
function Button:isPointOver(x, y)
    if self.state == 'disabled' or self.state == 'hidden' then return false end
    local d = util.distance(self.x, self.y, x, y)
    return d <= self.radius
    -- return util.inRect(x, y, self:getRect())
end

---@param w number
---@param h number
function Button:resize(w, h)
    self.radius = _G.SETTINGS.cardWidth / self.radiusFactor
end

function Button:draw()
    if self.state == 'hidden' then return end

    local x, y = self.x, self.y
    if self.state == 'pressed' then
        x = x + 4
        y = y + 4
    end

    local backColor
    if self.state == 'disabled' then
        backColor = 'UiGrayedOut'
    elseif not util.isColor(self.backColor) then
        backColor = 'UiBackground'
    else
        backColor = self.backColor
    end

    if self.state == 'enabled' then
        love.graphics.setColor(0, 0, 0, 0.25)	-- shadow
        love.graphics.circle('fill', x + 4, y + 4, self.radius)
    end

    util.setColor(backColor)
    love.graphics.circle('fill', x, y, self.radius)

    if self.img then
        util.setColor('White')
        local imgWidth, imgHeight = self.img:getWidth(), self.img:getHeight()
        love.graphics.draw(self.img, self.x - imgWidth/2, self.y - imgHeight/2)
    elseif self.text then
        love.graphics.setFont(_G.UI_FONT)

        local foreColor
        if util.isColor(self.foreColor) then
            foreColor = self.foreColor
        else
            foreColor = 'UiForeground'
        end
        util.setColor(foreColor)
        -- center the text in the circle
        local textY = y - _G.UI_FONT:getHeight() / 2
        love.graphics.printf(self.text, x - self.radius, textY, self.radius * 2, 'center')
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return Button

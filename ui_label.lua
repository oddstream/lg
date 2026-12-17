-- ui_label.lua

local Widget = require 'ui_widget'
local util = require 'util'

---@class Label : Widget
---@field justify string

local Label = {}
Label.__index = Label
setmetatable(Label, {__index = Widget})

---@param o table
function Label.new(o)
    o = Widget.new(o)
    o.width = o.width or _G.SETTINGS.cardHeight
    o.height = o.height or _G.SETTINGS.cardWidth / 2
    o.backColor = o.backColor or ''
    o.foreColor = o.foreColor or 'CornflowerBlue'
    o.state = o.state or 'enabled'
    o.justify = o.justify or 'center'
    return setmetatable(o, Label)
end

---@param w number
---@param h number
function Label:resize(w, h)
    -- a label is half a card on it's side
    --- text wider than the label will overflow harmlessly
    self.width = _G.SETTINGS.cardHeight
    self.height = _G.SETTINGS.cardWidth / 2
end

function Label:draw()

    if self.state == 'hidden' then return end

    if self.backColor and _G.COLORS[self.backColor] then
        util.setColor(self.backColor)
        love.graphics.rectangle('fill', self.x, self.y, self.width, self.height)
    end

    if self.text then
        love.graphics.setFont(_G.UI_FONT)
        util.setColor(self.foreColor)
        if self.justify == 'left' then
            util.printLeft(self.text, self.x, self.y, self.width, self.height)
        else
            util.printCentered(self.text, self.x, self.y, self.width, self.height)
        end
        love.graphics.setColor(1, 1, 1, 1)
    end

end

return Label

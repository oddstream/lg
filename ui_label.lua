-- ui_label.lua

local Widget = require 'ui_widget'
local util = require 'util'

---@class Label : Widget

local Label = {}
Label.__index = Label
setmetatable(Label, {__index = Widget})

---@param o table
function Label.new(o)
    o = Widget.new(o)
    -- width and height are from _G.SETTINGS
    o.backColor = o.backColor or ''
    o.foreColor = o.foreColor or 'CornflowerBlue'
    o.state = o.state or 'enabled'
    o.align = o.align or 'center'
    return setmetatable(o, Label)
end

---@param w number
---@param h number
function Label:resize(w, h)
    self.width = _G.SETTINGS.labelWidth
    self.height = _G.SETTINGS.labelHeight
end

function Label:draw()

    if self.state == 'hidden' then return end

    if util.isColor(self.backColor) then
        util.setColor(self.backColor)
        love.graphics.rectangle('fill', self.x, self.y, self.width, self.height)
    end

    if self.text then
        love.graphics.setFont(_G.UI_FONT)
        util.setColor(self.foreColor)
        if self.align == 'left' then
            util.printLeft(self.text, self.x, self.y, self.width, self.height)
        else
            util.printCentered(self.text, self.x, self.y, self.width, self.height)
        end
        love.graphics.setColor(1, 1, 1, 1)
    end

end

return Label

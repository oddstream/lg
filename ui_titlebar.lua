-- ui_titlebar.lua

local Widget = require 'ui_widget'
local util = require 'util'

---@class Titlebar : Widget

local Titlebar = {}
Titlebar.__index = Titlebar
setmetatable(Titlebar, {__index = Widget})

---@param o table
function Titlebar.new(o)
    o = Widget.new(o)
    o.width = o.width or 1024
    o.height = o.height or _G.SETTINGS.cardWidth / 2
    o.backColor = o.backColor or 'Black'
    o.foreColor = o.foreColor or 'Ivory'
    o.state = o.state or 'enabled'
    return setmetatable(o, Titlebar)
end

---@param w number
---@param h number
function Titlebar:resize(w, h)
    self.width = w
    self.height = _G.SETTINGS.cardWidth / 2
end

function Titlebar:draw()

    if self.state == 'hidden' then return end

    if self.backColor and string.len(self.backColor) > 0 then
        local backColor
        if self.state == 'disabled' then
            backColor = 'UiGrayedOut'
        else
            backColor = self.backColor
        end
        util.setColor(backColor)
        love.graphics.rectangle('fill', self.x, self.y, self.width, self.height)
    end

    if self.text then
        love.graphics.setFont(_G.UI_FONT)

        local foreColor
        if not self.foreColor then
            foreColor = 'UiForeground'
        else
            foreColor = self.foreColor
        end
        util.setColor(foreColor)
        util.printCentered(self.text, self.x, self.y, self.width, self.height)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return Titlebar

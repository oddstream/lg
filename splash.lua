-- splash.lua

local util = require 'util'

local Scene = require 'scene'
local Menu = require 'menu'

require 'colors'

local Splash = {}
Splash.__index = Splash
setmetatable(Splash, {__index = Scene})

function Splash.new()
    local o = Scene.new('splash')
    o.logo = nil
    o.elapsed = 0.0	-- seconds since scene started
    o.hold = 0.1	-- nothing happens for this many seconds, then fade out starts
    o.fade = 0.5	-- fade out over this many seconds
    o.alpha = 1.0
    o.backgroundCanvas = nil
    return setmetatable(o, Splash)
end

function Splash:load()
    -- print 'splash loaded'
    self.logo = love.graphics.newImage('assets/love_icon_512x512.png')
end

function Splash:unload()
    -- print 'splash unloaded'
    self.logo = nil
    self.backgroundCanvas = nil
end

---@param key string
function Splash:keyPressed(key)
    PopScene()
    TransitionToScene(Menu.new())
end

function Splash:resize(w, h)
    self.backgroundCanvas = nil
end

function Splash:draw()
    -- create gradient canvas here so that it is recreated on resize
    if self.backgroundCanvas == nil then
        self.backgroundCanvas = util.createGradientCanvas(_G.COLORS.LoveLogoBlue)
    end
    love.graphics.setColor(1,1,1,1)
    love.graphics.draw(self.backgroundCanvas, 0, 0)

    love.graphics.setColor(1, 1, 1, self.alpha)
    love.graphics.draw(self.logo,
        love.graphics.getWidth()/2 - self.logo:getWidth()/2,
        love.graphics.getHeight()/2 - self.logo:getHeight()/2)
    love.graphics.setColor(1, 1, 1, 1) -- reset drawing color
end

---@param dt number
function Splash:update(dt)
    self.elapsed = self.elapsed + dt
    if self.elapsed > self.hold then
        self.alpha = math.max(0, 1 - (self.elapsed - self.hold) / self.fade)
    end
    if self.alpha <= 0.0 then
        PopScene()
        TransitionToScene(Menu.new())
    end
end

return Splash

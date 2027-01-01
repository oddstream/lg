-- main.lua

_G.DEBUGGING = false

if love.system.getOS() == 'Android' then
    -- we output all the interesting debugging information to the console
    _G.DEBUGGING = false
end

-- Local Lua Debugger extension by Tom Blind
-- search "lua love2d debugger in vscode"
if arg[2] == "debug" then
    -- require("lldebugger").start()
    _G.DEBUGGING = true
end

_G.MANUAL = true

-- _G.BOT_NAME = love.system.getOS()
_G.BOT_NAME = 'Roboto'

if os.getenv('USER') then
    _G.APE_NAME = os.getenv('USER')
elseif os.getenv('USERNAME') then
    _G.APE_NAME = os.getenv('USERNAME')
else
    _G.APE_NAME = 'Human'
end
_G.APE_NAME = _G.APE_NAME:gsub("^%l", string.upper)

require 'settings'
require 'cardfactory'

-- local log = require 'log'

local scenes = require 'scenes'
local splash = require 'splash'
local Flash = require 'ui_flash'
local util = require 'util'

---@type string
_G.LGRP_VERSION = '0'
---@type string
_G.LGRP_VERSION_DATE = '2027-01-01'

-- for k, v in pairs(package.loaded) do
-- 	print(k, v)
-- end

---@type love.Canvas[]
_G.cardFaceTextures = {}

---@type love.Canvas
_G.cardBackTexture = {}

---@type love.Canvas
_G.cardShadowTexture = {}

-- ♠ (Spade):	U+2660
-- ♣ (Club):	U+2663
-- ♥ (Heart):	U+2665
-- ♦ (Diamond):	U+2666
---@type string[]
_G.ALLSUITS = { '♣', '♦', '♥', '♠' }

_G.SUIT2STRING = {
     ['♣'] = 'Club',
     ['♦'] = 'Diamond',
     ['♥'] = 'Heart',
     ['♠'] = 'Spade'
}

-- each card has immutable properties:
-- an ordinal string '2' .. 'A' (external, drawn on card)
-- an ordinal/rank number 2 .. 14 (internal use, sorting and ranking)
-- a scoring value 2 .. 10 .. 11 (external)
-- a suit string

---@type string
_G.ORD_FONT_NAME = 'assets/fonts/Acme-Regular.ttf'

---@type string
_G.SUIT_FONT_NAME = 'assets/fonts/DejaVuSans.ttf'

---@type string
_G.UI_FONT_NAME = 'assets/fonts/Acme-Regular.ttf'

---@type love.Font | nil
_G.UI_FONT_SMALL = nil
---@type love.Font | nil
_G.UI_FONT = nil
---@type love.Font | nil
_G.UI_FONT_LARGE = nil

---@type table
_G.LGRP_SOUNDS = {
    deal = love.audio.newSource('assets/sounds/cardFan1.wav', 'static'),
    load = love.audio.newSource('assets/sounds/cardFan2.wav', 'static'),
    move1 = love.audio.newSource('assets/sounds/cardPlace3.wav', 'static'),
    move2 = love.audio.newSource('assets/sounds/cardPlace4.wav', 'static'),
    move3 = love.audio.newSource('assets/sounds/cardPlace1.wav', 'static'),
    move4 = love.audio.newSource('assets/sounds/cardPlace2.wav', 'static'),
    -- undo = love.audio.newSource('assets/sounds/cardOpenPackage2.wav', 'static'),
    -- menushow = love.audio.newSource('assets/sounds/cardSlide1.wav', 'static'),
    -- menuhide = love.audio.newSource('assets/sounds/cardSlide2.wav', 'static'),
    -- uitap =  love.audio.newSource('assets/sounds/cardSlide8.wav', 'static'),
    complete = love.audio.newSource('assets/sounds/complete.wav', 'static'),
    blip = love.audio.newSource('assets/sounds/249895__alienxxx__blip2.wav', 'static'),
    fail = love.audio.newSource('assets/sounds/237422__plasterbrain__hover-1.ogg', 'static'),
    click = love.audio.newSource('assets/sounds/mouse_button_click.mp3', 'static'),
}

love.audio.setVolume(0.5)

-- if not _G.table.contains then
--     function _G.table.contains(tab, val)
--         for index, value in ipairs(tab) do
--             if value == val then
--                 return true, index
--             end
--         end
--         return false, 0
--     end
-- end

-- instance of a Scenes object, holding stack of Scene objects, with the current scene at index 1
-- local to this file, but accessible to all scene files via the TransitionToScene() and
-- PopScene() functions below
---@type Scenes
local scenesObject

function TransitionToScene(scene)
    assert(scene and type(scene) == "table" and type(scene.name) == "string", "Invalid scene object")
    scenesObject:push(scene)
    Flash:flush()
end

function PopScene()
    scenesObject:pop()
    scenesObject:resize(love.graphics.getWidth(), love.graphics.getHeight())
    Flash:flush()
end

---@return love.ImageData
local function createWindowIcon()
    local size = 32	-- small size let the OS fuzz it up
    local heart = '♥'
    local canvas = love.graphics.newCanvas(size, size)
    love.graphics.setCanvas(canvas)	-- direct drawing operations to the canvas
    util.setColor('HotPink')
    local fnt = love.graphics.newFont(_G.SUIT_FONT_NAME, size)
    love.graphics.setFont(fnt)
    local w, h = fnt:getWidth(heart), fnt:getHeight()
    love.graphics.print(heart, size/2 - w/2, size/2 - h/2)
    love.graphics.setCanvas()	-- reset render target to the screen
    return canvas:newImageData()
end

---@param args table
---@diagnostic disable-next-line: duplicate-set-field
function love.load(args)
    math.randomseed(os.time() + love.mouse.getX() + love.mouse.getY())
    -- print(love.filesystem.getUserDirectory())	-- /home/gilbert/
    -- print(love.filesystem.getIdentity())		-- ginpoker
    -- print(love.system.getOS())					-- Linux

    -- love.window.setIcon(createWindowIcon())	-- no effect on Linux, GNOME 48

    scenesObject = scenes.new()

    local ww, wh, _ = love.window.getMode()
    -- log.trace('load, initial window size', ww, wh)
    _G.SETTINGS.resize(ww, wh)
    _G.cardFaceTextures, _G.cardBackTexture, _G.cardShadowTexture = cardTextureFactory()
    assert(_G.cardFaceTextures)
    assert(type(_G.cardFaceTextures) == 'table')
    assert(_G.cardFaceTextures[string.format('%02u%s', 2, '♠')])
    TransitionToScene(splash.new())
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
---@diagnostic disable-next-line: duplicate-set-field
function love.mousepressed(x, y, button, istouch, presses)
    scenesObject:mousePressed(x, y, button, istouch, presses)
end

---@param x number
---@param y number
---@param dx number
---@param dy number
---@param istouch boolean
---@diagnostic disable-next-line: duplicate-set-field
function love.mousemoved(x, y, dx, dy, istouch)
    scenesObject:mouseMoved(x, y, dx, dy, istouch)
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
---@diagnostic disable-next-line: duplicate-set-field
function love.mousereleased(x, y, button, istouch, presses)
    scenesObject:mouseReleased(x, y, button, istouch, presses)
end

---@param key string
---@diagnostic disable-next-line: duplicate-set-field
function love.keypressed(key)
    -- print('keypressed', key)
    scenesObject:keyPressed(key)
end

---@diagnostic disable-next-line: duplicate-set-field
function love.resize(w, h)
    _G.SETTINGS.resize(w, h)
    scenesObject:resize(w, h)
end

---@param dt_seconds number
---@diagnostic disable-next-line: duplicate-set-field
function love.update(dt_seconds)
    scenesObject:update(dt_seconds)
end

---@diagnostic disable-next-line: duplicate-set-field
function love.draw()
    scenesObject:draw()
end

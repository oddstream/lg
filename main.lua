-- main.lua

require 'settings'
local log = require 'log'
require 'cardfactory'

local scenes = require 'scenes'
local splash = require 'splash'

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

---@type integer[]
_G.ALLORDS = { 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 }

---@type string[]
_G.ORD2STRING = {'1','2','3','4','5','6','7','8','9','10','J','Q','K','A'}

---@type integer[]
_G.CARDVALUES = {0,2,3,4,5,6,7,8,9,10,10,10,10,11}

---@type string
_G.ORD_FONT = 'assets/fonts/Acme-Regular.ttf'

---@type string
_G.SUIT_FONT = 'assets/fonts/DejaVuSans.ttf'

---@type love.Font | nil
_G.UI_FONT = love.graphics.newFont(_G.ORD_FONT, _G.SETTINGS.cardWidth / 6)

-- instance of a Scenes object, holding stack of scenes, with the current scene at index 1
-- local to this file, but accessible to all scene files via the TransitionToScene() function below
local stage

function TransitionToScene(scene)
	assert(scene and type(scene) == "table" and type(scene.name) == "string", "Invalid scene object")
	stage:push(scene)
end

function PopScene()
	stage:pop()
end

---@param args table
---@diagnostic disable-next-line: duplicate-set-field
function love.load(args)
	math.randomseed(os.time())
	-- print(love.filesystem.getUserDirectory())	-- /home/gilbert/
	-- print(love.filesystem.getIdentity())		-- ginpoker
	-- print(love.system.getOS())					-- Linux

	stage = scenes.new()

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
	stage:mousePressed(x, y, button, istouch, presses)
end

---@param x number
---@param y number
---@param dx number
---@param dy number
---@param istouch boolean
---@diagnostic disable-next-line: duplicate-set-field
function love.mousemoved(x, y, dx, dy, istouch)
	stage:mouseMoved(x, y, dx, dy, istouch)
end

---@param x number
---@param y number
---@param button number
---@param istouch boolean
---@param presses number
---@diagnostic disable-next-line: duplicate-set-field
function love.mousereleased(x, y, button, istouch, presses)
	stage:mouseReleased(x, y, button, istouch, presses)
end

---@param key string
---@diagnostic disable-next-line: duplicate-set-field
function love.keypressed(key)
	stage:keyPressed(key)
end

---@diagnostic disable-next-line: duplicate-set-field
function love.resize(w, h)
	_G.SETTINGS.resize(w, h)
	stage:resize(w, h)
end

---@param dt_seconds number
---@diagnostic disable-next-line: duplicate-set-field
function love.update(dt_seconds)
	stage:update(dt_seconds)
end

---@diagnostic disable-next-line: duplicate-set-field
function love.draw()
	stage:draw()
end

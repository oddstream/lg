-- settings

local util = require 'util'

local DefaultRatio = 1.444
local BridgeRatio  = 1.561
local PokerRatio   = 1.39
local Ratio = DefaultRatio

_G.SETTINGS = {
    cardRatioPortrait = Ratio,
    cardHeight = 200,
    cardWidth = 200 / Ratio,
    cardRoundness = 200 / 16,
    cardRadius = 200 / Ratio / 16,

    -- aniSpeed needs to be less than updateSpeed
    updateSpeed = 1.2,
    aniSpeed = 0.8,
    fanFactor = 0.75,

    cardColors = {
        -- ['♦'] = 'Crimson',
        -- ['♥'] = 'Crimson',
        -- ['♣'] = 'Black',
        -- ['♠'] = 'Black',

        -- ['♦'] = 'Purple',
        -- ['♥'] = 'Crimson',
        -- ['♣'] = 'MidnightBlue',
        -- ['♠'] = 'Black',

        -- 'jewel tone set'
        ['♦'] = 'Navy',
        ['♥'] = 'Crimson',
        ['♣'] = 'Teal',
        ['♠'] = 'Purple',
    },
}

_G.SETTINGS.resize = function(ww, wh)
    -- everything scales around the window size
    -- first the card height, which gives card width according to a ratio
    _G.SETTINGS.cardHeight = wh / 5
    _G.SETTINGS.cardWidth = _G.SETTINGS.cardHeight / _G.SETTINGS.cardRatioPortrait
    _G.SETTINGS.cardRoundness = _G.SETTINGS.cardWidth / 16	-- make constant bigger to get rounder card corners
    _G.SETTINGS.cardRadius = _G.SETTINGS.cardWidth / _G.SETTINGS.cardRatioPortrait / _G.SETTINGS.cardRoundness

    _G.SETTINGS.labelHeight = _G.SETTINGS.cardHeight / 3
    _G.SETTINGS.labelWidth = _G.SETTINGS.cardWidth * 3

    _G.cardFaceTextures, _G.cardBackTexture, _G.cardShadowTexture = cardTextureFactory()

    _G.UI_FONT_SMALL = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 8)
    _G.UI_FONT = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 6)
    _G.UI_FONT_LARGE = love.graphics.newFont(_G.UI_FONT_NAME, _G.SETTINGS.cardHeight / 2)
end

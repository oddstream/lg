-- settings

local DefaultRatio = 1.444
local BridgeRatio  = 1.561
local PokerRatio   = 1.39

_G.SETTINGS = {
    cardRatioPortrait = DefaultRatio,
    cardHeight = 200,
    cardWidth = 200 / DefaultRatio,
    cardRoundness = 200 / 10,
    cardRadius = 200 / DefaultRatio / 10,

    -- aniSpeed needs to be less than baize.update.elapsed (1.0)
    aniSpeed = 0.9,

    cardColors = {
        -- ['♦'] = 'Crimson',
        ['♦'] = 'Firebrick',
        ['♥'] = 'Crimson',
        -- ['♣'] = 'Black',
        ['♣'] = 'MidnightBlue',
        ['♠'] = 'Black',
    },

    -- shopSize = 10,  -- maximum number of cards to display in card shop
    -- shopMarkup = 7, -- multiply by card value
}

_G.SETTINGS.resize = function(ww, wh)
    -- everything scales around the window size
    -- first the card height, which gives card width according to a ratio
    _G.SETTINGS.cardHeight = wh / 6
    _G.SETTINGS.cardWidth = _G.SETTINGS.cardHeight / _G.SETTINGS.cardRatioPortrait
    _G.SETTINGS.cardRoundness = _G.SETTINGS.cardWidth / 12	-- make constant bigger to get rounder card corners
    _G.SETTINGS.cardRadius = _G.SETTINGS.cardWidth / _G.SETTINGS.cardRatioPortrait / _G.SETTINGS.cardRoundness
    _G.cardFaceTextures, _G.cardBackTexture, _G.cardShadowTexture = cardTextureFactory()
end

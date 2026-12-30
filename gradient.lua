-- gradient
-- https://github.com/HugoBDesigner/love.gradient/blob/master/gradient.lua

love.gradient = {}

local img = love.image.newImageData(256, 256)
for x = 0, img:getWidth()-1 do
    for y = 0, img:getHeight()-1 do
        -- radial gradient
        local r, g, b, a = 1, 1, 1, 0
        local d = math.sqrt( (x-img:getWidth()/2)^2 + (y-img:getHeight()/2)^2 )
        a = 1-math.min(1, d/(img:getWidth()/2) )
        img:setPixel(x, y, r, g, b, a)
    end
end
love.gradient.image = love.graphics.newImage(img)

function love.gradient.draw(drawFunc, centerX, centerY, radialWidth, radialHeight, color1, color2, angle, scaleX, scaleY)
    angle = angle or 0
    scaleX = scaleX or 1
    scaleY = scaleY or 1

    love.graphics.push("all")
    love.graphics.setColor(color1)
    drawFunc() -- Sneaky sneaky!

    love.graphics.stencil(drawFunc)
    love.graphics.setStencilTest()

    love.graphics.translate(centerX, centerY)
    if angle ~= 0 then
        love.graphics.rotate(angle)
    end

    love.graphics.setColor(color2)
    local gradientImg = love.gradient.image
    love.graphics.draw(love.gradient.image, -radialWidth, -radialHeight, 0,
        radialWidth * 2 * scaleX / gradientImg:getWidth(), radialHeight * 2 * scaleY / gradientImg:getHeight())

    love.graphics.pop()
    love.graphics.setStencilTest()
end

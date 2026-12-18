
local Credits = {}

local font
local smallFont

function Credits.init(mainFont, secondaryFont)
    font = mainFont
    smallFont = secondaryFont
end

function Credits.update(dt)
end

function Credits.draw()
    love.graphics.setColor(0.025, 0.055, 0.045)
    love.graphics.rectangle("fill", 0, 0, 800, 600)

    love.graphics.setFont(font)
    love.graphics.setColor(1, 0.72, 0.38)
    love.graphics.printf("CREDITS", 0, 100, 800, "center")

    love.graphics.setFont(smallFont)
    love.graphics.setColor(0.85, 0.85, 0.78)

    love.graphics.printf("GAME DEVELOPER", 0, 220, 800, "center")
    love.graphics.setColor(1, 0.72, 0.38)
    love.graphics.printf("SMAK", 0, 250, 800, "center")

    love.graphics.setColor(0.85, 0.85, 0.78)
    love.graphics.printf("THANKS FOR PLAYING", 0, 330, 800, "center")

    love.graphics.setColor(0.65, 0.7, 0.62)
    love.graphics.printf(
        "PRESS ESCAPE TO RETURN",
        0,
        500,
        800,
        "center"
    )

    love.graphics.setColor(1, 1, 1)
end

function Credits.keypressed(key)
    if key == "escape" or key == "backspace" then
        return "menu"
    end

    return nil
end

function Credits.mousepressed(x, y, button)
    if button == 1 then
        return "menu"
    end

    return nil
end

return Credits

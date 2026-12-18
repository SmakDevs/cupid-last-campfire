
local Menu = {}

local font
local smallFont
local music

local musicEnabled = true
local buttons = {}

local particles = {}
local time = 0
local hoveredButton = nil

local FONT_PATH = "font/custonfont.ttf"
local MUSIC_PATH = "music/backgroundmusic.wav"


local function loadFont(size)
    local success, result = pcall(function()
        return love.graphics.newFont(FONT_PATH, size)
    end)

    if success and result then
        result:setFilter("nearest", "nearest")
        print("FONT LOADED: " .. FONT_PATH .. " (" .. size .. "px)")
        return result
    end

    print("FONT ERROR: " .. tostring(result))
    print("Using default font as fallback.")

    local fallback = love.graphics.newFont(size)
    fallback:setFilter("nearest", "nearest")
    return fallback
end

local function setupFonts(mainFont, secondaryFont)
    font = mainFont or loadFont(20)
    smallFont = secondaryFont or loadFont(10)
end

local function setupMusic(backgroundMusic)
    music = backgroundMusic

    if not music then
        local success, result = pcall(function()
            return love.audio.newSource(MUSIC_PATH, "stream")
        end)

        if success and result then
            music = result
            print("MENU MUSIC LOADED: " .. MUSIC_PATH)
        else
            print("MENU MUSIC LOAD ERROR: " .. tostring(result))
            return
        end
    end

    local success, err = pcall(function()
        music:setLooping(true)
        music:setVolume(0.20)
        music:stop()
    end)

    if success then
        print("MENU MUSIC READY")
    else
        print("MENU MUSIC SETUP ERROR: " .. tostring(err))
    end
end

local function playMusic()
    if not music or not musicEnabled then
        return
    end

    local success, err = pcall(function()
        music:setLooping(true)
        music:setVolume(0.20)

        if not music:isPlaying() then
            music:stop()
            music:play()
        end
    end)

    if success then
        print("MUSIC PLAY REQUESTED")
    else
        print("MUSIC PLAY ERROR: " .. tostring(err))
    end
end

local function stopMusic()
    if not music then
        return
    end

    local success, err = pcall(function()
        music:stop()
    end)

    if not success then
        print("MUSIC STOP ERROR: " .. tostring(err))
    end
end


local function createButtons()
    buttons = {
        {
            text = "PLAY",
            action = "play",
            x = 300,
            y = 300,
            width = 200,
            height = 48
        },
        {
            text = "MUSIC: ON",
            action = "music",
            x = 300,
            y = 365,
            width = 200,
            height = 42
        },
        {
            text = "CREDITS",
            action = "credits",
            x = 300,
            y = 423,
            width = 200,
            height = 42
        },
        {
            text = "QUIT",
            action = "quit",
            x = 300,
            y = 481,
            width = 200,
            height = 42
        }
    }
end

local function createParticles()
    particles = {}

    for i = 1, 45 do
        particles[i] = {
            x = math.random(0, 800),
            y = math.random(0, 600),
            speed = math.random(10, 35),
            size = math.random(1, 3),
            alpha = math.random(20, 75) / 100
        }
    end
end

function Menu.init(mainFont, secondaryFont, backgroundMusic)
    setupFonts(mainFont, secondaryFont)
    setupMusic(backgroundMusic)

    musicEnabled = true

    createButtons()
    createParticles()

    print("LAST CAMPFIRE MENU INITIALIZED")
end

function Menu.startMusic()
    playMusic()
end

function Menu.stopMusic()
    stopMusic()
end

function Menu.isMusicEnabled()
    return musicEnabled
end

function Menu.update(dt)
    time = time + dt

    for _, particle in ipairs(particles) do
        particle.y = particle.y - particle.speed * dt
        particle.x = particle.x + math.sin(time + particle.y) * 5 * dt

        if particle.y < -5 then
            particle.y = 605
            particle.x = math.random(0, 800)
        end
    end
end

function Menu.mousemoved(x, y)
    hoveredButton = nil

    for i, button in ipairs(buttons) do
        if x >= button.x and
           x <= button.x + button.width and
           y >= button.y and
           y <= button.y + button.height then

            hoveredButton = i
            break
        end
    end
end

function Menu.mousepressed(x, y, mouseButton)
    if mouseButton ~= 1 then
        return nil
    end

    if musicEnabled then
        playMusic()
    end

    for _, button in ipairs(buttons) do
        if x >= button.x and
           x <= button.x + button.width and
           y >= button.y and
           y <= button.y + button.height then

            if button.action == "music" then
                musicEnabled = not musicEnabled

                if musicEnabled then
                    playMusic()
                else
                    stopMusic()
                end

                return nil
            end

            return button.action
        end
    end

    return nil
end


function Menu.keypressed(key)
    if musicEnabled then
        playMusic()
    end

    if key == "return" or key == "space" then
        return "play"
    end

    if key == "escape" then
        return "quit"
    end

    return nil
end


function Menu.draw()
    love.graphics.setColor(0.025, 0.055, 0.045)
    love.graphics.rectangle("fill", 0, 0, 800, 600)

    love.graphics.setColor(0.035, 0.085, 0.06)
    love.graphics.circle("fill", 400, 390, 270)


    for _, particle in ipairs(particles) do
        love.graphics.setColor(1, 0.45, 0.12, particle.alpha)

        love.graphics.circle(
            "fill",
            particle.x,
            particle.y,
            particle.size
        )
    end


    local flame = math.sin(time * 7) * 5

    love.graphics.setColor(0.25, 0.12, 0.06)
    love.graphics.rectangle("fill", 355, 255, 90, 12)
    love.graphics.rectangle("fill", 365, 245, 70, 12)

    love.graphics.setColor(1, 0.25, 0.02, 0.9)
    love.graphics.circle("fill", 400, 230, 23 + flame)

    love.graphics.setColor(1, 0.55, 0.04, 0.95)
    love.graphics.circle("fill", 400, 230, 15 + flame * 0.5)

    love.graphics.setColor(1, 0.85, 0.3)
    love.graphics.circle("fill", 400, 230, 7)


    love.graphics.setFont(font)
    love.graphics.setColor(1, 0.72, 0.38)

    love.graphics.printf(
        "LAST CAMPFIRE",
        0,
        75,
        800,
        "center"
    )


    love.graphics.setFont(smallFont)
    love.graphics.setColor(0.72, 0.78, 0.68)

    love.graphics.printf(
        "SURVIVE THE NIGHT. PROTECT THE FIRE.",
        0,
        125,
        800,
        "center"
    )


    for i, button in ipairs(buttons) do
        local selected = hoveredButton == i

        if selected then
            love.graphics.setColor(0.28, 0.35, 0.19)
        else
            love.graphics.setColor(0.10, 0.19, 0.12)
        end

        love.graphics.rectangle(
            "fill",
            button.x,
            button.y,
            button.width,
            button.height,
            5,
            5
        )

        if selected then
            love.graphics.setColor(1, 0.68, 0.25)
        else
            love.graphics.setColor(0.38, 0.48, 0.31)
        end

        love.graphics.rectangle(
            "line",
            button.x,
            button.y,
            button.width,
            button.height,
            5,
            5
        )

        love.graphics.setFont(smallFont)
        love.graphics.setColor(1, 0.88, 0.68)

        if button.action == "music" then
            button.text = musicEnabled and "MUSIC: ON" or "MUSIC: OFF"
        end

        love.graphics.printf(
            button.text,
            button.x,
            button.y + 13,
            button.width,
            "center"
        )
    end


    love.graphics.setFont(smallFont)
    love.graphics.setColor(0.48, 0.55, 0.45)

    love.graphics.printf(
        "WASD TO MOVE  |  E TO INTERACT",
        0,
        565,
        800,
        "center"
    )

    love.graphics.setColor(1, 1, 1)
end

return Menu

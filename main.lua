
local Menu = require("menu")
local Credits = require("credits")

local gameState = "menu"

local pixelFont
local pixelFontSmall
local pixelFontLarge

local playerImage
local playerQuads = {}

local backgroundMusic
local musicError
local fontLoadError

local playerDirection = 1
local animationFrame = 1

local spriteScale = 0.3
local spriteWidth = 96
local spriteHeight = 176

local playerHealth = 100
local maxHealth = 100
local damageRate = 5
local healingRate = 3
local safeRadius = 110

local dayTime = 0
local dayDuration = 80
local nightDuration = 50
local isNight = false
local dayCount = 1
local nightsSurvived = 0

local fireFuel = 100
local maxFireFuel = 100
local fuelDrainRate = 2
local flameTimer = 0

local fireUpgradeLevel = 0
local fireUpgradeCosts = {5, 25, 125, 625, 3125}
local fireUpgradeIncrease = 100

local wood = 0
local woodValue = 10
local woodCost = 10
local fuelIncrease = 25
local maxCarryWood = 50

local rocks = 0
local rockValue = 1
local maxCarryRocks = 10

local woodSpawnTimer = 0
local rockSpawnTimer = 0
local woodSpawnInterval = 7
local rockSpawnInterval = 10
local maxWoodItems = 50
local maxRockItems = 40

local storageBuilt = false
local storageWood = 0
local storageRocks = 0
local storageUpgradeLevel = 0
local storageCapacities = {200, 300, 400, 600, 900}
local storageUpgradeCosts = {2, 4, 16, 256}

local storageCapacity = 200
local storageRockCapacity = 200

local storage = {
    x = 455,
    y = 185,
    width = 36,
    height = 32
}

local worldWidth = 2400
local worldHeight = 1800

local cameraX = 0
local cameraY = 0

local trees = {}
local woodItems = {}
local rockItems = {}
local grassDetails = {}

local player = {
    x = 400,
    y = 300,
    speed = 200,
    size = 20
}

local campfire = {
    x = 400,
    y = 200
}

local gameError = nil

local retryButton = {
    x = 325,
    y = 360,
    width = 150,
    height = 48
}

-- =========================================================
-- CUSTOM FONT
-- =========================================================

local FONT_PATH = "font/custonfont.ttf"

local function createFont(size)
    local fileInfo = love.filesystem.getInfo(FONT_PATH)

    if not fileInfo then
        fontLoadError = "Font file not found: " .. FONT_PATH
        print("====================================")
        print("FONT ERROR: " .. fontLoadError)
        print("Check the font folder and filename.")
        print("====================================")

        local fallback = love.graphics.newFont(size)
        fallback:setFilter("nearest", "nearest")
        return fallback
    end

    local success, result = pcall(function()
        return love.graphics.newFont(FONT_PATH, size)
    end)

    if success and result then
        result:setFilter("nearest", "nearest")

        print(
            "CUSTOM FONT LOADED: "
            .. FONT_PATH
            .. " ("
            .. size
            .. "px)"
        )

        return result
    end

    fontLoadError = tostring(result)

    print("====================================")
    print("CUSTOM FONT LOADING FAILED")
    print(fontLoadError)
    print("Using default LÖVE font.")
    print("====================================")

    local fallback = love.graphics.newFont(size)
    fallback:setFilter("nearest", "nearest")
    return fallback
end

local function loadCustomFont()
    fontLoadError = nil

    pixelFont = createFont(12)
    pixelFontSmall = createFont(10)
    pixelFontLarge = createFont(20)

    if fontLoadError then
        print("WARNING: CUSTOM FONT NOT FULLY LOADED.")
    else
        print("====================================")
        print("ALL CUSTOM FONT SIZES LOADED.")
        print("FONT: " .. FONT_PATH)
        print("====================================")
    end
end


local function loadBackgroundMusic()
    local success, result = pcall(function()
        return love.audio.newSource(
            "music/backgroundmusic.wav",
            "stream"
        )
    end)

    if success and result then
        backgroundMusic = result

        local settingsSuccess, settingsError = pcall(function()
            backgroundMusic:setLooping(true)
            backgroundMusic:setVolume(0.20)
        end)

        if not settingsSuccess then
            musicError = tostring(settingsError)
            print("MUSIC SETTINGS ERROR: " .. musicError)
        else
            musicError = nil
            print("BACKGROUND MUSIC LOADED SUCCESSFULLY.")
        end
    else
        backgroundMusic = nil
        musicError = tostring(result)

        print("====================================")
        print("MUSIC LOAD ERROR:")
        print(musicError)
        print("====================================")
    end
end

function handleMenuAction(action)
    if action == "play" then
        gameState = "game"

    elseif action == "credits" then
        gameState = "credits"

    elseif action == "menu" then
        gameState = "menu"

    elseif action == "quit" then
        love.event.quit()
    end
end


function love.load()
    love.window.setMode(800, 600)
    love.window.setTitle("LAST CAMPFIRE")

    love.graphics.setDefaultFilter("nearest", "nearest")

    math.randomseed(os.time())

    loadCustomFont()
    loadBackgroundMusic()

    Menu.init(pixelFontLarge, pixelFontSmall, backgroundMusic)
    Credits.init(pixelFontLarge, pixelFontSmall)

    local success, result = pcall(function()
        return love.graphics.newImage(
            "assests/player_spritesheet.png"
        )
    end)

    if not success then
        gameError =
            "PLAYER IMAGE NOT FOUND\nCheck assests/player_spritesheet.png"

        print("PLAYER IMAGE ERROR: " .. tostring(result))
        return
    end

    playerImage = result
    playerImage:setFilter("nearest", "nearest")

    local imageWidth, imageHeight = playerImage:getDimensions()

    if imageWidth % 3 ~= 0 or imageHeight % 4 ~= 0 then
        gameError =
            "INVALID SPRITE SHEET SIZE\nExpected 3 columns and 4 rows."

        print(gameError)
        return
    end

    spriteWidth = imageWidth / 3
    spriteHeight = imageHeight / 4

    for row = 0, 3 do
        playerQuads[row + 1] = {}

        for col = 0, 2 do
            playerQuads[row + 1][col + 1] = love.graphics.newQuad(
                col * spriteWidth,
                row * spriteHeight,
                spriteWidth,
                spriteHeight,
                imageWidth,
                imageHeight
            )
        end
    end

    generateWorld()
    updateCamera()

    print("LAST CAMPFIRE INITIALIZED SUCCESSFULLY.")
end


function resetGame()
    playerHealth = maxHealth

    dayTime = 0
    dayCount = 1
    nightsSurvived = 0
    isNight = false

    fireFuel = 100
    maxFireFuel = 100
    flameTimer = 0
    fireUpgradeLevel = 0

    wood = 0
    rocks = 0

    woodSpawnTimer = 0
    rockSpawnTimer = 0

    storageWood = 0
    storageRocks = 0
    storageBuilt = false
    storageUpgradeLevel = 0
    storageCapacity = 200
    storageRockCapacity = 200

    player.x = 400
    player.y = 300

    playerDirection = 1
    animationFrame = 1

    generateWorld()
    updateCamera()
end


function generateWorld()
    trees = {
        {x = 100, y = 100},
        {x = 200, y = 80},
        {x = 650, y = 100},
        {x = 720, y = 250},
        {x = 100, y = 450},
        {x = 700, y = 480},
        {x = 250, y = 500},
        {x = 550, y = 400}
    }

    woodItems = {
        {x = 150, y = 200},
        {x = 250, y = 400},
        {x = 600, y = 300},
        {x = 700, y = 150},
        {x = 500, y = 500}
    }

    rockItems = {}
    grassDetails = {}

    for i = 1, 450 do
        table.insert(grassDetails, {
            x = math.random(20, worldWidth - 20),
            y = math.random(20, worldHeight - 20),
            size = math.random(2, 5)
        })
    end

    local treeAttempts = 0

    while #trees < 180 and treeAttempts < 3000 do
        treeAttempts = treeAttempts + 1

        local x = math.random(40, worldWidth - 40)
        local y = math.random(40, worldHeight - 40)

        local valid = true

        local fireDistance = math.sqrt(
            (x - campfire.x)^2 + (y - campfire.y)^2
        )

        local playerDistance = math.sqrt(
            (x - player.x)^2 + (y - player.y)^2
        )

        if fireDistance < 130 or playerDistance < 100 then
            valid = false
        end

        if valid then
            for _, tree in ipairs(trees) do
                local dx = x - tree.x
                local dy = y - tree.y

                if math.sqrt(dx * dx + dy * dy) < 75 then
                    valid = false
                    break
                end
            end
        end

        if valid then
            table.insert(trees, {x = x, y = y})
        end
    end

    local woodAttempts = 0

    while #woodItems < 50 and woodAttempts < 3000 do
        woodAttempts = woodAttempts + 1

        local x = math.random(30, worldWidth - 30)
        local y = math.random(30, worldHeight - 30)

        if isValidResourceSpawn(x, y, 55) then
            table.insert(woodItems, {x = x, y = y})
        end
    end
end

function isValidResourceSpawn(x, y, minimumDistance)
    for _, tree in ipairs(trees) do
        local dx = x - (tree.x + 20)
        local dy = y - (tree.y + 20)

        if math.sqrt(dx * dx + dy * dy) < minimumDistance then
            return false
        end
    end

    local fireDistance = math.sqrt(
        (x - campfire.x)^2 + (y - campfire.y)^2
    )

    if fireDistance < 75 then
        return false
    end

    local playerDistance = math.sqrt(
        (x - player.x)^2 + (y - player.y)^2
    )

    if playerDistance < 100 then
        return false
    end

    for _, item in ipairs(woodItems) do
        local dx = x - item.x
        local dy = y - item.y

        if math.sqrt(dx * dx + dy * dy) < 30 then
            return false
        end
    end

    for _, item in ipairs(rockItems) do
        local dx = x - item.x
        local dy = y - item.y

        if math.sqrt(dx * dx + dy * dy) < 30 then
            return false
        end
    end

    return true
end

function spawnWood()
    if #woodItems >= maxWoodItems then
        return
    end

    for attempt = 1, 40 do
        local x = math.random(30, worldWidth - 30)
        local y = math.random(30, worldHeight - 30)

        if isValidResourceSpawn(x, y, 55) then
            table.insert(woodItems, {x = x, y = y})
            return
        end
    end
end

function spawnRock()
    if #rockItems >= maxRockItems then
        return
    end

    for attempt = 1, 40 do
        local x = math.random(30, worldWidth - 30)
        local y = math.random(30, worldHeight - 30)

        if isValidResourceSpawn(x, y, 55) then
            table.insert(rockItems, {x = x, y = y})
            return
        end
    end
end

function updateCamera()
    cameraX = player.x + player.size / 2 - 400
    cameraY = player.y + player.size / 2 - 300

    cameraX = math.max(0, math.min(worldWidth - 800, cameraX))
    cameraY = math.max(0, math.min(worldHeight - 600, cameraY))
end


function rectanglesOverlap(x1, y1, w1, h1, x2, y2, w2, h2)
    return x1 < x2 + w2 and
           x1 + w1 > x2 and
           y1 < y2 + h2 and
           y1 + h1 > y2
end

function isBlocked(x, y)
    for _, tree in ipairs(trees) do
        if rectanglesOverlap(
            x, y, player.size, player.size,
            tree.x + 12, tree.y + 20, 16, 30
        ) then
            return true
        end
    end

    if rectanglesOverlap(
        x, y, player.size, player.size,
        campfire.x - 18, campfire.y - 8, 36, 25
    ) then
        return true
    end

    if storageBuilt then
        if rectanglesOverlap(
            x, y, player.size, player.size,
            storage.x, storage.y, storage.width, storage.height
        ) then
            return true
        end
    end

    return false
end


function getNearestWood()
    local nearestItem = nil
    local nearestIndex = nil
    local nearestDistance = 35

    local playerCenterX = player.x + player.size / 2
    local playerCenterY = player.y + player.size / 2

    for i, item in ipairs(woodItems) do
        local dx = playerCenterX - item.x
        local dy = playerCenterY - item.y
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance < nearestDistance then
            nearestDistance = distance
            nearestItem = item
            nearestIndex = i
        end
    end

    return nearestItem, nearestIndex
end

function getNearestRock()
    local nearestItem = nil
    local nearestIndex = nil
    local nearestDistance = 35

    local playerCenterX = player.x + player.size / 2
    local playerCenterY = player.y + player.size / 2

    for i, item in ipairs(rockItems) do
        local dx = playerCenterX - item.x
        local dy = playerCenterY - item.y
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance < nearestDistance then
            nearestDistance = distance
            nearestItem = item
            nearestIndex = i
        end
    end

    return nearestItem, nearestIndex
end

function isNearCampfire()
    local playerCenterX = player.x + player.size / 2
    local playerCenterY = player.y + player.size / 2

    local dx = playerCenterX - campfire.x
    local dy = playerCenterY - campfire.y

    return math.sqrt(dx * dx + dy * dy) < 55
end

function isNearStorage()
    if not storageBuilt then
        return false
    end

    local playerCenterX = player.x + player.size / 2
    local playerCenterY = player.y + player.size / 2

    local storageCenterX = storage.x + storage.width / 2
    local storageCenterY = storage.y + storage.height / 2

    local dx = playerCenterX - storageCenterX
    local dy = playerCenterY - storageCenterY

    return math.sqrt(dx * dx + dy * dy) < 65
end

function depositResources()
    local woodSpace = storageCapacity - storageWood
    local woodAmount = math.min(wood, woodSpace)

    storageWood = storageWood + woodAmount
    wood = wood - woodAmount

    local rockSpace = storageRockCapacity - storageRocks
    local rockAmount = math.min(rocks, rockSpace)

    storageRocks = storageRocks + rockAmount
    rocks = rocks - rockAmount
end

function withdrawResources()
    local woodSpace = maxCarryWood - wood
    local woodAmount = math.min(storageWood, woodSpace)

    storageWood = storageWood - woodAmount
    wood = wood + woodAmount

    local rockSpace = maxCarryRocks - rocks
    local rockAmount = math.min(storageRocks, rockSpace)

    storageRocks = storageRocks - rockAmount
    rocks = rocks + rockAmount
end

function upgradeStorage()
    if not storageBuilt or storageUpgradeLevel >= 4 then
        return
    end

    local cost = storageUpgradeCosts[storageUpgradeLevel + 1]

    if rocks >= cost then
        rocks = rocks - cost
        storageUpgradeLevel = storageUpgradeLevel + 1

        storageCapacity = storageCapacities[storageUpgradeLevel + 1]
        storageRockCapacity = storageCapacities[storageUpgradeLevel + 1]
    end
end

function drawCampfireGlow()
    if fireFuel <= 0 then
        return
    end

    local flicker = math.sin(flameTimer * 5) * 8
    local radius = 440 + flicker

    for i = 12, 1, -1 do
        local glowRadius = radius * (i / 12)

        love.graphics.setColor(1, 0.43, 0.12, 0.012)
        love.graphics.circle(
            "fill",
            campfire.x,
            campfire.y,
            glowRadius
        )
    end

    love.graphics.setColor(1, 0.42, 0.12, 0.035)
    love.graphics.circle("fill", campfire.x, campfire.y, 115)
end

function drawTree(tree)
    love.graphics.setColor(0.25, 0.12, 0.055)
    love.graphics.rectangle(
        "fill",
        tree.x + 12,
        tree.y + 20,
        16,
        30
    )

    love.graphics.setColor(0.03, 0.20, 0.08)
    love.graphics.circle("fill", tree.x + 20, tree.y + 15, 27)

    love.graphics.setColor(0.04, 0.28, 0.10)
    love.graphics.circle("fill", tree.x + 8, tree.y + 17, 17)
    love.graphics.circle("fill", tree.x + 32, tree.y + 17, 17)

    love.graphics.setColor(0.06, 0.34, 0.12)
    love.graphics.circle("fill", tree.x + 20, tree.y + 5, 16)
end


function drawWood(item)
    love.graphics.setColor(0.35, 0.16, 0.06)
    love.graphics.rectangle("fill", item.x, item.y, 23, 10)

    love.graphics.setColor(0.65, 0.35, 0.12)
    love.graphics.rectangle("fill", item.x + 4, item.y + 2, 15, 6)

    love.graphics.setColor(0.85, 0.58, 0.28)
    love.graphics.rectangle("fill", item.x + 2, item.y + 1, 3, 8)
end


function drawRock(item)
    love.graphics.setColor(0.25, 0.27, 0.28)
    love.graphics.circle("fill", item.x, item.y, 10)

    love.graphics.setColor(0.43, 0.46, 0.47)
    love.graphics.polygon(
        "fill",
        item.x - 8, item.y,
        item.x - 4, item.y - 8,
        item.x + 4, item.y - 7,
        item.x + 9, item.y + 1,
        item.x + 4, item.y + 8,
        item.x - 5, item.y + 7
    )

    love.graphics.setColor(0.65, 0.67, 0.67)
    love.graphics.circle("fill", item.x - 3, item.y - 3, 3)
end


function drawCampfire()
    love.graphics.setColor(0.30, 0.15, 0.07)
    love.graphics.rectangle(
        "fill",
        campfire.x - 15,
        campfire.y + 5,
        30,
        8
    )

    love.graphics.rectangle(
        "fill",
        campfire.x - 15,
        campfire.y - 3,
        30,
        8
    )

    if fireFuel > 0 then
        local flicker = math.sin(flameTimer * 8) * 2

        love.graphics.setColor(1, 0.25, 0.02)
        love.graphics.circle(
            "fill",
            campfire.x,
            campfire.y,
            12 + flicker
        )

        love.graphics.setColor(1, 0.65, 0.05)
        love.graphics.circle(
            "fill",
            campfire.x,
            campfire.y,
            7 + flicker * 0.5
        )
    end
end


function drawStorage()
    if not storageBuilt then
        return
    end

    love.graphics.setColor(0.16, 0.17, 0.19)
    love.graphics.rectangle(
        "fill",
        storage.x,
        storage.y,
        storage.width,
        storage.height
    )

    love.graphics.setColor(0.35, 0.37, 0.40)
    love.graphics.rectangle(
        "fill",
        storage.x + 3,
        storage.y + 3,
        storage.width - 6,
        storage.height - 6
    )

    love.graphics.setColor(0.22, 0.23, 0.25)
    love.graphics.rectangle(
        "fill",
        storage.x + 7,
        storage.y + 7,
        storage.width - 14,
        storage.height - 14
    )

    love.graphics.setColor(0.65, 0.67, 0.70)
    love.graphics.rectangle(
        "fill",
        storage.x + 14,
        storage.y + 2,
        8,
        4
    )
end

function drawPlayer()
    local currentQuad =
        playerQuads[playerDirection] and
        playerQuads[playerDirection][1]

    local drawWidth = spriteWidth * spriteScale
    local drawHeight = spriteHeight * spriteScale

    local drawX = player.x + player.size / 2 - drawWidth / 2
    local drawY = player.y + player.size - drawHeight

    love.graphics.setColor(1, 1, 1, 1)

    if currentQuad and playerImage then
        love.graphics.draw(
            playerImage,
            currentQuad,
            drawX,
            drawY,
            0,
            spriteScale,
            spriteScale
        )
    end
end

function drawNavigationArrow()
    local targetX = campfire.x - cameraX
    local targetY = campfire.y - cameraY

    local arrowX = math.max(35, math.min(765, targetX))
    local arrowY = math.max(35, math.min(565, targetY))

    local dx = targetX - arrowX
    local dy = targetY - arrowY

    local angle

    if math.abs(dx) < 1 and math.abs(dy) < 1 then
        arrowY = math.max(45, targetY - 40)
        angle = math.pi / 2
    else
        angle = math.atan2(dy, dx)
    end

    love.graphics.push()
    love.graphics.translate(arrowX, arrowY)
    love.graphics.rotate(angle + math.pi / 2)

    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.polygon(
        "fill",
        1, -17,
        -12, 12,
        12, 12
    )

    love.graphics.setColor(1, 0.65, 0.1)
    love.graphics.polygon(
        "fill",
        0, -15,
        -8, 9,
        8, 9
    )

    love.graphics.pop()

    love.graphics.setColor(1, 0.85, 0.35)
    love.graphics.setFont(pixelFontSmall)

    love.graphics.printf(
        "CAMPFIRE",
        arrowX - 45,
        arrowY + 17,
        90,
        "center"
    )

    love.graphics.setFont(pixelFont)
end


function love.update(dt)
    if gameState == "menu" then
        Menu.update(dt)
        return

    elseif gameState == "credits" then
        Credits.update(dt)
        return
    end

    if gameError or playerHealth <= 0 then
        return
    end

    woodSpawnTimer = woodSpawnTimer + dt
    rockSpawnTimer = rockSpawnTimer + dt

    while woodSpawnTimer >= woodSpawnInterval do
        woodSpawnTimer = woodSpawnTimer - woodSpawnInterval
        spawnWood()
    end

    while rockSpawnTimer >= rockSpawnInterval do
        rockSpawnTimer = rockSpawnTimer - rockSpawnInterval
        spawnRock()
    end

    dayTime = dayTime + dt

    if not isNight and dayTime >= dayDuration then
        -- Day has ended. Night begins.
        isNight = true
        dayTime = 0

    elseif isNight and dayTime >= nightDuration then
        -- Night has ended. A new day begins.
        isNight = false
        dayTime = 0

        nightsSurvived = nightsSurvived + 1
        dayCount = dayCount + 1
    end

    if fireFuel > 0 then
        fireFuel = fireFuel - fuelDrainRate * dt
    end

    fireFuel = math.max(0, fireFuel)
    flameTimer = flameTimer + dt

    local playerCenterX = player.x + player.size / 2
    local playerCenterY = player.y + player.size / 2

    local dx = playerCenterX - campfire.x
    local dy = playerCenterY - campfire.y

    local distance = math.sqrt(dx * dx + dy * dy)

    if isNight then
        if fireFuel > 0 and distance <= safeRadius then
            playerHealth = playerHealth + healingRate * dt
        else
            playerHealth = playerHealth - damageRate * dt
        end
    end

    playerHealth = math.max(0, math.min(maxHealth, playerHealth))

    local moveX = 0
    local moveY = 0

    if love.keyboard.isDown("w") or love.keyboard.isDown("up") then
        moveY = moveY - 1
    end

    if love.keyboard.isDown("s") or love.keyboard.isDown("down") then
        moveY = moveY + 1
    end

    if love.keyboard.isDown("a") or love.keyboard.isDown("left") then
        moveX = moveX - 1
    end

    if love.keyboard.isDown("d") or love.keyboard.isDown("right") then
        moveX = moveX + 1
    end

    local length = math.sqrt(moveX * moveX + moveY * moveY)

    if length > 0 then
        moveX = moveX / length
        moveY = moveY / length

        if math.abs(moveX) > math.abs(moveY) then
            playerDirection = moveX > 0 and 3 or 2
        else
            playerDirection = moveY > 0 and 1 or 4
        end
    end

    local newX = player.x + moveX * player.speed * dt

    if newX >= 0 and newX <= worldWidth - player.size then
        if not isBlocked(newX, player.y) then
            player.x = newX
        end
    end

    local newY = player.y + moveY * player.speed * dt

    if newY >= 0 and newY <= worldHeight - player.size then
        if not isBlocked(player.x, newY) then
            player.y = newY
        end
    end

    updateCamera()
end

function love.keypressed(key)
    if gameState == "menu" then
        handleMenuAction(Menu.keypressed(key))
        return

    elseif gameState == "credits" then
        handleMenuAction(Credits.keypressed(key))
        return
    end

    if backgroundMusic and Menu.isMusicEnabled() then
        Menu.startMusic()
    end

    if gameError then
        return
    end

    if playerHealth <= 0 then
        if key == "r" then
            resetGame()
        end

        return
    end

    if key == "e" then
        local item, index = getNearestWood()

        if item then
            if wood + woodValue <= maxCarryWood then
                wood = wood + woodValue
                table.remove(woodItems, index)
            end

            return
        end

        local rock, rockIndex = getNearestRock()

        if rock then
            if rocks + rockValue <= maxCarryRocks then
                rocks = rocks + rockValue
                table.remove(rockItems, rockIndex)
            end

            return
        end

        if isNearCampfire() and wood >= woodCost and fireFuel < maxFireFuel then
            wood = wood - woodCost
            fireFuel = math.min(maxFireFuel, fireFuel + fuelIncrease)
            return
        end

        if isNearStorage() then
            depositResources()
        end
    end

    if key == "f" and isNearCampfire() then
        if fireUpgradeLevel < 5 then
            local cost = fireUpgradeCosts[fireUpgradeLevel + 1]

            if rocks >= cost then
                rocks = rocks - cost

                fireUpgradeLevel = fireUpgradeLevel + 1

                maxFireFuel = maxFireFuel + fireUpgradeIncrease

                fireFuel = math.min(
                    maxFireFuel,
                    fireFuel + fireUpgradeIncrease
                )
            end
        end
    end

    if key == "q" and isNearStorage() then
        withdrawResources()
    end

    if key == "g" and isNearStorage() then
        upgradeStorage()
    end

    if key == "h" and isNearCampfire() and not storageBuilt then
        if wood >= 50 then
            wood = wood - 50
            storageBuilt = true
        end
    end
end

function love.mousemoved(x, y, dx, dy)
    if gameState == "menu" then
        Menu.mousemoved(x, y)
    end
end

function love.mousepressed(x, y, button)
    if gameState == "menu" then
        handleMenuAction(Menu.mousepressed(x, y, button))
        return

    elseif gameState == "credits" then
        handleMenuAction(Credits.mousepressed(x, y, button))
        return
    end

    if backgroundMusic and Menu.isMusicEnabled() then
        Menu.startMusic()
    end

    if button ~= 1 or playerHealth > 0 or gameError then
        return
    end

    if x >= retryButton.x and
       x <= retryButton.x + retryButton.width and
       y >= retryButton.y and
       y <= retryButton.y + retryButton.height then
        resetGame()
    end
end

function love.draw()
    if gameError then
        love.graphics.setColor(0.02, 0.04, 0.03)
        love.graphics.rectangle("fill", 0, 0, 800, 600)

        love.graphics.setColor(1, 0.2, 0.2)

        love.graphics.setFont(
            pixelFontLarge or love.graphics.getFont()
        )

        love.graphics.printf(
            gameError,
            50,
            250,
            700,
            "center"
        )

        love.graphics.setColor(1, 1, 1)
        return
    end

    if gameState == "menu" then
        Menu.draw()
        return

    elseif gameState == "credits" then
        Credits.draw()
        return
    end

    love.graphics.setFont(pixelFont)
    love.graphics.setColor(1, 1, 1)

    love.graphics.setColor(0.08, 0.16, 0.10)
    love.graphics.rectangle("fill", 0, 0, 800, 600)

    love.graphics.push()
    love.graphics.translate(-cameraX, -cameraY)

    love.graphics.setColor(0.08, 0.16, 0.10)
    love.graphics.rectangle(
        "fill",
        0,
        0,
        worldWidth,
        worldHeight
    )

    for _, grass in ipairs(grassDetails) do
        love.graphics.setColor(0.12, 0.22, 0.12)

        love.graphics.rectangle(
            "fill",
            grass.x,
            grass.y,
            grass.size,
            2
        )
    end

    for _, item in ipairs(woodItems) do
        drawWood(item)
    end

    for _, item in ipairs(rockItems) do
        drawRock(item)
    end

    drawCampfire()
    drawStorage()

    local drawables = {}

    for _, tree in ipairs(trees) do
        table.insert(drawables, {
            y = tree.y + 45,
            type = "tree",
            object = tree
        })
    end

    table.insert(drawables, {
        y = player.y + player.size,
        type = "player"
    })

    table.sort(drawables, function(a, b)
        return a.y < b.y
    end)

    for _, drawable in ipairs(drawables) do
        if drawable.type == "tree" then
            drawTree(drawable.object)
        else
            drawPlayer()
        end
    end

    if isNight then
        love.graphics.setColor(0.02, 0.03, 0.12, 0.82)

        love.graphics.rectangle(
            "fill",
            0,
            0,
            worldWidth,
            worldHeight
        )

        love.graphics.setBlendMode("add")
        drawCampfireGlow()
        love.graphics.setBlendMode("alpha")
    end

    love.graphics.pop()

    love.graphics.setColor(1, 1, 1)

    love.graphics.setFont(pixelFontLarge)
    love.graphics.print("LAST CAMPFIRE", 20, 15)

    love.graphics.setFont(pixelFontSmall)

    love.graphics.print("DAY: " .. dayCount, 680, 20)
    love.graphics.print(isNight and "NIGHT" or "DAY", 680, 35)

    drawNavigationArrow()

    local fuelBarWidth = 140 * (fireFuel / maxFireFuel)

    love.graphics.setFont(pixelFontSmall)
    love.graphics.setColor(1, 1, 1)

    love.graphics.print(
        "CAMPFIRE FUEL: "
        .. math.floor(fireFuel)
        .. "/"
        .. maxFireFuel,
        20,
        505
    )

    love.graphics.setColor(0.15, 0.15, 0.15)
    love.graphics.rectangle("fill", 20, 520, 140, 8)

    love.graphics.setColor(1, 0.55, 0.05)
    love.graphics.rectangle("fill", 20, 520, fuelBarWidth, 8)

    love.graphics.setColor(1, 1, 1)

    love.graphics.print(
        "WOOD: " .. wood .. "/" .. maxCarryWood,
        20,
        445
    )

    love.graphics.print(
        "ROCKS: " .. rocks .. "/" .. maxCarryRocks,
        20,
        460
    )

    local item = getNearestWood()
    local rock = getNearestRock()

    if item then
        if wood < maxCarryWood then
            love.graphics.print("[E] COLLECT WOOD", 330, 530)
        else
            love.graphics.print("WOOD INVENTORY FULL", 320, 530)
        end

    elseif rock then
        if rocks < maxCarryRocks then
            love.graphics.print("[E] COLLECT ROCK", 330, 530)
        else
            love.graphics.print("ROCK INVENTORY FULL", 320, 530)
        end

    elseif isNearCampfire() then
        local promptX = 250
        local promptY = 480
        local lineSpacing = 18

        if fireUpgradeLevel < 5 then
            local cost = fireUpgradeCosts[fireUpgradeLevel + 1]

            if rocks >= cost then
                love.graphics.print(
                    "[F] UPGRADE FIRE (" .. cost .. " ROCKS)",
                    promptX,
                    promptY
                )
            else
                love.graphics.print(
                    "NEED " .. cost .. " ROCKS TO UPGRADE",
                    promptX,
                    promptY
                )
            end
        else
            love.graphics.print(
                "FIRE DURATION MAXED",
                promptX,
                promptY
            )
        end

        if not storageBuilt then
            if wood >= 50 then
                love.graphics.print(
                    "[H] BUILD STORAGE (50 WOOD)",
                    promptX,
                    promptY + lineSpacing
                )
            else
                love.graphics.print(
                    "NEED 50 WOOD TO BUILD STORAGE",
                    promptX,
                    promptY + lineSpacing
                )
            end

        elseif wood >= woodCost and fireFuel < maxFireFuel then
            love.graphics.print(
                "[E] ADD WOOD TO FIRE",
                promptX,
                promptY + lineSpacing
            )
        else
            love.graphics.print(
                "CAMPFIRE",
                promptX,
                promptY + lineSpacing
            )
        end

    elseif isNearStorage() then
        love.graphics.print(
            "[E] DEPOSIT WOOD + ROCKS",
            290,
            490
        )

        love.graphics.print(
            "[Q] WITHDRAW WOOD + ROCKS",
            280,
            510
        )

        if storageUpgradeLevel < 4 then
            local cost = storageUpgradeCosts[storageUpgradeLevel + 1]
            local nextCapacity = storageCapacities[storageUpgradeLevel + 2]

            love.graphics.print(
                "[G] UPGRADE STORAGE: " .. cost .. " ROCKS",
                280,
                530
            )

            love.graphics.print(
                "NEXT CAPACITY: " .. nextCapacity,
                300,
                550
            )
        else
            love.graphics.print(
                "STORAGE FULLY UPGRADED",
                300,
                530
            )
        end
    end

    if storageBuilt then
        love.graphics.setColor(1, 1, 1)

        love.graphics.print(
            "STORAGE WOOD: "
            .. storageWood
            .. "/"
            .. storageCapacity,
            20,
            380
        )

        love.graphics.print(
            "STORAGE ROCKS: "
            .. storageRocks
            .. "/"
            .. storageRockCapacity,
            20,
            395
        )

        love.graphics.print(
            "STORAGE LEVEL: "
            .. storageUpgradeLevel
            .. "/4",
            20,
            410
        )
    end

    local healthBarWidth = 140 * (playerHealth / maxHealth)

    love.graphics.setColor(1, 1, 1)

    love.graphics.print(
        "HEALTH: " .. math.floor(playerHealth) .. "%",
        20,
        545
    )

    love.graphics.setColor(0.15, 0.15, 0.15)
    love.graphics.rectangle("fill", 20, 560, 140, 6)

    love.graphics.setColor(0.85, 0.08, 0.08)
    love.graphics.rectangle(
        "fill",
        20,
        560,
        healthBarWidth,
        6
    )

    if musicError then
        love.graphics.setColor(1, 0.5, 0.3)
        love.graphics.print("MUSIC ERROR", 300, 20)
    end

    if playerHealth <= 0 then
        love.graphics.setColor(0, 0, 0, 0.85)
        love.graphics.rectangle("fill", 0, 0, 800, 600)

        love.graphics.setColor(1, 0.1, 0.1)
        love.graphics.setFont(pixelFontLarge)

        love.graphics.printf(
            "YOU DIED",
            0,
            205,
            800,
            "center"
        )

        love.graphics.setFont(pixelFont)
        love.graphics.setColor(1, 1, 1)

        love.graphics.printf(
            "THE FOREST CLAIMED YOU",
            0,
            250,
            800,
            "center"
        )

        love.graphics.printf(
            "NIGHTS SURVIVED: " .. nightsSurvived,
            0,
            300,
            800,
            "center"
        )

        love.graphics.setColor(0.15, 0.45, 0.18)

        love.graphics.rectangle(
            "fill",
            retryButton.x,
            retryButton.y,
            retryButton.width,
            retryButton.height,
            8,
            8
        )

        love.graphics.setColor(1, 1, 1)

        love.graphics.printf(
            "RETRY",
            retryButton.x,
            retryButton.y + 15,
            retryButton.width,
            "center"
        )

        love.graphics.printf(
            "OR PRESS R",
            0,
            425,
            800,
            "center"
        )
    end
end

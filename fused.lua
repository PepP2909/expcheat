if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local BASE_URL = "https://raw.githubusercontent.com/wadhiaubsjdh8yhwda/a/refs/heads/main/"

local games = {
    [7211666966] = {
        name = "Tower Of Jump",
        url = BASE_URL .. "TOJ"
    },
    [89469502395769] = {
        name = "Kick a Lucky Block",
        url = BASE_URL .. "KALB"
    },
    [5496455308] = {
        name = "Tower FL",
        url = BASE_URL .. "TowerFL"
    },
    [74023858073178] = {
        name = "Bike For Eggs",
        url = BASE_URL .. "BikeForEggs"
    },
    [95168737547508] = {
        name = "Steal a Pet and Ride it!",
        url = BASE_URL .. "StealaPetAndRideIt"
    },
    [71335623205843] = {
        name = "Night Rider 🏍️",
        url = BASE_URL .. "NightRider"
    },
    [98628861455414] = {
        name = "Bike Universe - Stunt Valley",
        url = BASE_URL .. "BikeUniverse"
    },
    [103376974041765] = {
        name = "Bike Universe - Sunset City",
        url = BASE_URL .. "BikeUniverse"
    },
    [134208374070897] = {
        name = "Monochrome",
        url = BASE_URL .. "Monochrome"
    },
    [122840796290491] = {
        name = "Kukirin Life",
        url = BASE_URL .. "KukirinLife"
    },
    [138381251771774] = {
        name = "Drain the Lake",
        url = BASE_URL .. "dtl"
    },
    [124216119978534] = {
        name = "Ride a Pet",
        url = BASE_URL .. "RideAPet"
    },
    [126987974021910] = {
        name = "Illegal Soccer",
        url = BASE_URL .. "IllegalSoccer"
    },
    [71704434889758] = {
        name = "Drive A Kukirin!",
        url = BASE_URL .. "DriveAKukirin"
    },
    [118805555015549] = {
        name = "+1 Loot To Forge",
        url = BASE_URL .. "LootToForge"
    },
    [85738654635245] = {
        name = "Climb For Animals Eggs🥚",
        url = BASE_URL .. "ClimbForAnimalsEggs"
    },
    [118915549367482] = {
        name = "Dont Wake The Brainrots",
        url = BASE_URL .. "dont%20wake%20the%20brainrots"
    },
    [136801880565837] = {
        name = "[FPS] Flick",
        url = BASE_URL .. "flick"
    },
    [136407404714539] = {
        name = "Find the Brainrot [256]",
        url = BASE_URL .. "findbrainrots"
    },
    [120135584963579] = {
        name = "Don't Steal the Bubu",
        url = BASE_URL .. "dstb"
    },
    [118614517739521] = {
        name = "Blind Shot",
        url = BASE_URL .. "blindshot"
    },
    [18799085098] = {
        name = "Hide or Die!",
        url = BASE_URL .. "hideordie"
    },
    [130594398886540] = {
        name = "Garden Horizons",
        url = BASE_URL .. "garden"
    },
    [131623223084840] = {
        name = "Escape Tsunami For Brainrots!",
        url = BASE_URL .. "etfb"
    },
    [86362492050446] = {
        name = "Escape Tsunami For Brainrots!",
        url = BASE_URL .. "etfb"
    },
    [111917342868480] = {
        name = "Escape Tsunami For Brainrots - Trading Plaza",
        url = BASE_URL .. "eftb2"
    },
    [123960881422056] = {
        name = "Escape Tsunami For Brainrots - Arena",
        url = BASE_URL .. "flick1"
    },
    [137629155365661] = {
        name = "Escape Tsunami For Brainrots!",
        url = BASE_URL .. "etfb"
    }
}

local TOH_IDS = {
    1962086868, 3582763398, 94971861814985, 2127551566, 7227293156,
    7237795212, 2203399276, 78061339299150, 90821256595907,
    130782057180437, 5253186791,
}

local TOH_URL = BASE_URL .. "TowerOfHell"

for _, id in ipairs(TOH_IDS) do
    games[id] = { name = "Tower of Hell", url = TOH_URL }
end

local universeGames = {
    [1202096104] = {
        name = "Driving Empire",
        url = BASE_URL .. "DrivingEmpire"
    },
    [10770284142] = {
        name = "Night Rider 🏍️",
        url = BASE_URL .. "NightRider"
    },
    [10770566869] = {
        name = "Be a Soccer Legend",
        url = BASE_URL .. "BeASoccerLegend"
    },
    [10777723589] = {
        name = "Unstable SMP FFA",
        url = BASE_URL .. "UnstableSMPFFA"
    },
    [10770730129] = {
        name = "Ragdoll Soccer",
        url = BASE_URL .. "RagdollSoccer"
    },
    [10774204862] = {
        name = "Volley Bomb",
        url = BASE_URL .. "VolleyBomb"
    },
    [10776692342] = {
        name = "Snipe For Animals",
        url = BASE_URL .. "SnipeForAnimals"
    },
    [10775233577] = {
        name = "Grow Wings",
        url = BASE_URL .. "GrowWings"
    },
    [10768172922] = {
        name = "RoWorld",
        url = "https://api.polsec.net/loader/ba8c7f69ac4f419a/77ead804f9e83ba8",
        fallback = "https://raw.githubusercontent.com/PepP2909/expcheat/main/roworld.lua",
    },
    [10766972131] = {
        name = "Throw Food For Animals",
        url = BASE_URL .. "ThrowFoodForAnimals"
    },
    [10774764208] = {
        name = "Anime Pixel Legends",
        url = BASE_URL .. "AnimePixelLegends"
    },
    [10775691788] = {
        name = "ThrowAnEggIntoSpace",
        url = BASE_URL .. "ThrowAnEggIntoSpace"
    },
}
local StarterGui = game:GetService("StarterGui")
local currentPlaceId = game.PlaceId
local currentUniverseId = game.GameId
local gameData = games[currentPlaceId] or universeGames[currentUniverseId]

local function notify(title, text, duration)
    StarterGui:SetCore("SendNotification", {
        Title = title or "expcheat",
        Text = text,
        Duration = duration or 5,
    })
end

if gameData then
    local urlToLoad = gameData.url

    if currentPlaceId == 123960881422056 then
        local isFishing = false
        pcall(function()
            isFishing = workspace:WaitForChild("GameObjects", 5)
                :WaitForChild("PlaceSpecific", 5)
                :WaitForChild("tsunami_arena", 5)
                :WaitForChild("FishingArenaMap", 5) ~= nil
        end)
        if isFishing then
            urlToLoad = BASE_URL .. "TOJ1"
        else
            local isMining = false
            pcall(function()
                isMining = workspace:WaitForChild("GameObjects", 5)
                    :WaitForChild("PlaceSpecific", 5)
                    :WaitForChild("tsunami_arena", 5)
                    :WaitForChild("MiningArenaMap", 5) ~= nil
            end)
            if isMining then
                urlToLoad = BASE_URL .. "Blindshot"
            end
        end
    end

    notify("expcheat", "Loading script: " .. gameData.name .. ". Please wait", 3)

    local success, err = pcall(function()
        local scriptContent = game:HttpGet(urlToLoad, true)
        loadstring(scriptContent, gameData.name)()
    end)

    if success then
        notify("expcheat", "Loaded.", 3)
    elseif gameData.fallback then
        notify("expcheat", "Primary failed, loading fallback...", 3)
        local ok2, err2 = pcall(function()
            local backup = game:HttpGet(gameData.fallback, true)
            loadstring(backup, gameData.name .. "-fallback")()
        end)
        if ok2 then
            notify("expcheat", "Fallback loaded.", 3)
        else
            notify("expcheat", "Both failed:\n" .. tostring(err) .. "\n" .. tostring(err2), 10)
        end
    else
        notify("expcheat", "Error loading script:\n" .. tostring(err), 8)
    end
else
    notify("Mystrix Hub", "Game not supported!\nPlace ID: " .. tostring(currentPlaceId) .. "\nUniverse ID: " .. tostring(currentUniverseId) .. "\nJoin our Discord for support: https://discord.gg/46JkThWjPB", 10)
end

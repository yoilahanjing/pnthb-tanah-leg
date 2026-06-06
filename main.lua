repeat task.wait() until game:IsLoaded()

-- =======================================================
-- PINATHUB | AUTO FISHING (WindUI v2)
-- =======================================================

-- ============================================
-- SERVICES
-- ============================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

-- ============================================
-- EXECUTOR COMPATIBILITY
-- ============================================
local function noop() end
local get_hui = gethui or (syn and syn.gethui) or noop
local set_clipboard = setclipboard or (syn and syn.setclipboard) or noop

-- ============================================
-- PLAYER VARIABLES
-- ============================================
local player = LocalPlayer
local UIS = UserInputService
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")

-- ============================================
-- LOAD FISHING MODULES
-- ============================================
local Modules = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Fishing")
local BaitHandler = require(Modules:WaitForChild("BaitHandler"))
local MiniGameHandler = require(Modules:WaitForChild("MiniGameHandler"))
local PowerBarHandler = require(Modules:WaitForChild("PowerBarHandler"))

-- Remote references
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RodShopRemote = Remotes:WaitForChild("RodShopRemote")
local SellFishRemote = Remotes:WaitForChild("SellFish")

-- ============================================
-- COORDINATES
-- ============================================
local Coordinates = {
    FishingSpot = CFrame.new(-1408.615, 355.505, -679.973),
    SafeFishingSpot = CFrame.new(-689.092, 351.419, -1505.130),
    SellNPC = CFrame.new(-1304.993, 360.967, -569.664),
    RodNPC = CFrame.new(-1307.439, 360.967, -591.393),
    Lobby = CFrame.new(-1492.992, 368.970, -176.482),
}

-- ============================================
-- LOGO LAUNCHER PINATHUB
-- ============================================
local logoGui = Instance.new("ScreenGui")
logoGui.Name = "PinatHubLogo"
logoGui.ResetOnSpawn = false
logoGui.Parent = player:WaitForChild("PlayerGui", 5)

local logoButton = Instance.new("ImageButton")
logoButton.Name = "LogoButton"
logoButton.Size = UDim2.new(0, 50, 0, 50)
logoButton.Position = UDim2.new(0.5, -25, 0.5, -25)
logoButton.BackgroundTransparency = 1
logoButton.Image = "rbxassetid://118264723961739"
logoButton.ImageColor3 = Color3.fromRGB(180, 0, 255)
logoButton.ScaleType = Enum.ScaleType.Fit
logoButton.Parent = logoGui

local uiCornerLogo = Instance.new("UICorner")
uiCornerLogo.CornerRadius = UDim.new(1, 0)
uiCornerLogo.Parent = logoButton

local hoverTween = TweenService:Create(logoButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 60, 0, 60)})
local unhoverTween = TweenService:Create(logoButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 50, 0, 50)})

logoButton.MouseEnter:Connect(function() hoverTween:Play() end)
logoButton.MouseLeave:Connect(function() unhoverTween:Play() end)

local dragging = false
local dragStart = nil
local startPos = nil

logoButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = logoButton.Position
    end
end)

logoButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
        dragStart = nil
        startPos = nil
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and dragStart and startPos then
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            local newX = startPos.X.Offset + delta.X
            local newY = startPos.Y.Offset + delta.Y
            logoButton.Position = UDim2.new(startPos.X.Scale, newX, startPos.Y.Scale, newY)
        end
    end
end)

-- ============================================
-- LOAD WINDUI
-- ============================================
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "PinatHub",
    Author = "@viunze",
    Folder = "pinathub_fishing",
    Size = UDim2.fromOffset(500, 350),
    Transparent = true,
    Theme = "Dark",
    IsOpenButtonEnabled = false,
    UserEnabled = true,
    HasOutline = true,
    SideBarWidth = 150,
})

local guiVisible = true
logoButton.MouseButton1Click:Connect(function()
    guiVisible = not guiVisible
    pcall(function()
        if guiVisible then Window:Open() else Window:Minimize() end
    end)
end)

-- ============================================
-- NOTIFICATION WRAPPER
-- ============================================
local function showNotification(title, text, duration)
    pcall(function()
        if Window and Window.Notify then
            Window:Notify(title, text, duration)
        else
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = title,
                Text = text,
                Duration = duration or 2
            })
        end
    end)
end

-- ============================================
-- CREATE TABS
-- ============================================
local Tabs = {
    MainTab = Window:Tab({ Title = "Auto Fishing", Icon = "fish" }),
    TeleportTab = Window:Tab({ Title = "Teleport", Icon = "map-pin" }),
    PlayersTab = Window:Tab({ Title = "Players", Icon = "users" }),
    SellTab = Window:Tab({ Title = "Auto Sell", Icon = "dollar-sign" }),
    RodTab = Window:Tab({ Title = "Rod Shop", Icon = "shopping-cart" }),
    SettingsTab = Window:Tab({ Title = "Settings", Icon = "cog" }),
}

-- ============================================
-- FISHING STATE VARIABLES
-- ============================================
local autoFishingEnabled = false
local isRunning = false
local fishCount = 0
local totalMoney = 0

local autoCastEnabled = true
local autoShakeEnabled = true
local autoBarEnabled = true
local autoReelEnabled = true
local autoTeleportToFishingSpot = false
local freezeCharacter = false
local noclipEnabled = false
local autoEquipRodEnabled = true

local autoUpgradeRodEnabled = false
local upgradeInterval = 5
local currentRodLevel = 0
local targetRodName = "Mythical Rod"

local SETTINGS = {
    POST_CATCH_DELAY = 0.8,
    CAST_DELAY = 0.3,
    AUTO_TAP_INTERVAL = 0.01,
}

local whitelistRarities = {}
local whitelistMutations = {}
local autoSellEnabled = false
local selectedRod = "Mythical Rod"

local validRods = {
    "Starter Rod", "Lucky Rod", "Swift Rod", "Pro Rod", 
    "Master Rod", "Legend Rod", "Mythical Rod"
}

local noclipConnection = nil
local freezeLoopConnection = nil

-- ============================================
-- ROD SHOP FUNCTIONS
-- ============================================

-- Inisialisasi Rod Shop
local function initRodShop()
    -- Cari NPC Rod dan buat proximity prompt
    local rodNPC = workspace:FindFirstChild("RodShop")
    if rodNPC then
        local npcRod = rodNPC:FindFirstChild("NPC Rod")
        if npcRod then
            local prompt = npcRod:FindFirstChildOfClass("ProximityPrompt")
            if not prompt then
                prompt = Instance.new("ProximityPrompt")
                prompt.Name = "ShopPrompt"
                prompt.ActionText = "Talk"
                prompt.ObjectText = "Rod Shop"
                prompt.HoldDuration = 0
                prompt.MaxActivationDistance = 5
                local humanoidRootPart = npcRod:FindFirstChild("HumanoidRootPart") or npcRod:FindFirstChild("Torso") or npcRod.PrimaryPart or npcRod
                prompt.Parent = humanoidRootPart
            end
        end
    end
end

-- ============================================
-- AUTO EQUIP ROD
-- ============================================
local function autoEquipBestRod()
    local character = player.Character
    if not character then return nil end
    
    for _, tool in ipairs(character:GetChildren()) do
        if tool:IsA("Tool") and tool:FindFirstChild("Mechanics") then
            return tool
        end
    end
    
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, rodName in ipairs(validRods) do
            local rod = backpack:FindFirstChild(rodName)
            if rod and rod:IsA("Tool") and rod:FindFirstChild("Mechanics") then
                local hum = character:FindFirstChildOfClass("Humanoid")
                if hum then
                    pcall(function()
                        hum:EquipTool(rod)
                    end)
                    task.wait(0.5)
                    return rod
                end
            end
        end
    end
    
    return nil
end

-- ============================================
-- FREEZE CHARACTER (HANYA GERAKAN, TIDAK GANGGU FISHING)
-- ============================================
local function toggleFreeze()
    freezeCharacter = not freezeCharacter
    
    if freezeLoopConnection then
        freezeLoopConnection:Disconnect()
        freezeLoopConnection = nil
    end
    
    if freezeCharacter then
        freezeLoopConnection = RunService.Heartbeat:Connect(function()
            local char = player.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.WalkSpeed = 0
                    hum.JumpPower = 0
                    hum:Move(Vector3.new(0, 0, 0), true)
                end
            end
        end)
    else
        local char = player.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = 16
                hum.JumpPower = 50
            end
        end
    end
end

-- ============================================
-- NOCLIP FUNCTION
-- ============================================
local function toggleNoclip()
    noclipEnabled = not noclipEnabled
    
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end
    
    if noclipEnabled then
        noclipConnection = RunService.Stepped:Connect(function()
            local char = player.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end
        end)
    else
        local char = player.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- ============================================
-- TELEPORT FUNCTIONS
-- ============================================
local function teleportTo(cframe)
    local char = player.Character
    if char then
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            root.CFrame = cframe
        end
    end
end

-- ============================================
-- CORE FISHING FUNCTIONS
-- ============================================
local function getEquippedRod()
    local character = player.Character
    if not character then return nil end
    for _, tool in ipairs(character:GetChildren()) do
        if tool:IsA("Tool") and tool:FindFirstChild("Mechanics") then
            return tool
        end
    end
    return nil
end

local function getRemotes(rod)
    local mechanics = rod and rod:FindFirstChild("Mechanics")
    return mechanics and mechanics:FindFirstChild("Remotes")
end

local function getStatus(rod)
    local mechanics = rod and rod:FindFirstChild("Mechanics")
    return mechanics and mechanics:FindFirstChild("Status")
end

local function isFishingActive()
    local rod = getEquippedRod()
    if not rod then return false end
    local status = getStatus(rod)
    if status then
        local fishingActive = status:FindFirstChild("FishingActive")
        if fishingActive then
            return fishingActive.Value
        end
    end
    return false
end

local function isMiniGameActive()
    return MiniGameHandler.IsActive and MiniGameHandler.IsActive() or false
end

local function getMiniGamePhase()
    if MiniGameHandler.GetPhase then
        return MiniGameHandler.GetPhase()
    end
    return "NONE"
end

local function instantCast()
    local rod = getEquippedRod()
    if not rod then return false end
    
    local remotes = getRemotes(rod)
    if not remotes then return false end
    
    local castEvent = remotes:FindFirstChild("CastEvent")
    if not castEvent then return false end
    
    pcall(function()
        if BaitHandler.RemoveBait then
            BaitHandler.RemoveBait(player)
        end
    end)
    
    pcall(function()
        castEvent:FireServer(true)
    end)
    
    task.wait(0.05)
    
    pcall(function()
        castEvent:FireServer(false, 100, nil)
    end)
    
    pcall(function()
        PowerBarHandler.Show(false)
        PowerBarHandler.Cleanup(true)
    end)
    
    return true
end

local function autoShakeClick()
    if not autoShakeEnabled then return end
    
    local success = false
    pcall(function()
        success = MiniGameHandler.AutoTapShake()
    end)
    
    if not success then
        local playerGui = player:FindFirstChildOfClass("PlayerGui")
        if playerGui then
            local miniGameGUI = playerGui:FindFirstChild("MiniGameGUI")
            if miniGameGUI then
                local circleContainer = miniGameGUI:FindFirstChild("CircleContainer")
                if circleContainer then
                    for _, child in ipairs(circleContainer:GetChildren()) do
                        if child:IsA("TextButton") and child.Name == "ShakeCircle" and child.Visible then
                            pcall(function() child:Activate() end)
                        end
                    end
                end
            end
        end
    end
end

local function autoBarClick()
    if not autoBarEnabled then return end
    
    pcall(function()
        MiniGameHandler.AutoTapBar()
    end)
end

local function autoReel()
    if not autoReelEnabled then return end
    
    pcall(function()
        if MiniGameHandler._isReeling ~= nil then
            MiniGameHandler._isReeling = true
        end
    end)
end

local autoTapRunning = false

local function runAutoTap()
    if autoTapRunning then return end
    autoTapRunning = true
    
    while autoFishingEnabled and isMiniGameActive() do
        local phase = getMiniGamePhase()
        
        if phase == "SHAKE" then
            autoShakeClick()
            task.wait(SETTINGS.AUTO_TAP_INTERVAL)
        elseif phase == "BAR" then
            autoBarClick()
            autoReel()
            task.wait(SETTINGS.AUTO_TAP_INTERVAL)
        else
            task.wait(0.05)
        end
    end
    
    autoTapRunning = false
end

local function shouldSellFish(fish)
    local rarity = fish:GetAttribute("Rarity") or "Common"
    local mutation = fish:GetAttribute("Mutation") or "Normal"
    
    local hasRarityFilter = false
    for _ in pairs(whitelistRarities) do hasRarityFilter = true break end
    
    local hasMutationFilter = false
    for _ in pairs(whitelistMutations) do hasMutationFilter = true break end
    
    if hasRarityFilter and not whitelistRarities[rarity] then
        return false
    end
    if hasMutationFilter and not whitelistMutations[mutation] then
        return false
    end
    
    return true
end

local function sellAllFish()
    if not SellFishRemote then return end
    
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and tool:GetAttribute("Weight") then
                if shouldSellFish(tool) then
                    SellFishRemote:FireServer("All")
                    return
                end
            end
        end
    end
end

local function upgradeRod()
    local rod = getEquippedRod()
    if not rod then return end
    
    local level = rod:GetAttribute("Level") or 0
    if level >= 100 then return end
    
    pcall(function()
        local upgradeRemote = ReplicatedStorage:FindFirstChild("Packages"):FindFirstChild("Knit"):FindFirstChild("Services"):FindFirstChild("StatUpgradeService"):FindFirstChild("RF"):FindFirstChild("Upgrade")
        if upgradeRemote then
            upgradeRemote:InvokeServer("Power", 1)
            currentRodLevel = currentRodLevel + 1
        end
    end)
end

-- ============================================
-- MAIN FISHING LOOP
-- ============================================
local function startAutoFishing()
    if isRunning then return end
    isRunning = true
    
    if autoEquipRodEnabled then
        local rod = autoEquipBestRod()
        if rod then
            showNotification("Rod", "Equipped: " .. rod.Name, 2)
        end
        task.wait(1)
    end
    
    if autoTeleportToFishingSpot then
        teleportTo(Coordinates.FishingSpot)
        task.wait(1)
    end
    
    while autoFishingEnabled and isRunning do
        local rod = getEquippedRod()
        
        if not rod then
            if autoEquipRodEnabled then
                autoEquipBestRod()
            end
            task.wait(1)
        else
            local miniGameActive = isMiniGameActive()
            
            if miniGameActive then
                task.spawn(runAutoTap)
                
                local startTime = tick()
                while autoFishingEnabled and isMiniGameActive() do
                    task.wait(0.1)
                    if tick() - startTime > 30 then break end
                end
                
                if autoFishingEnabled then
                    fishCount = fishCount + 1
                    
                    if autoSellEnabled then
                        task.wait(SETTINGS.POST_CATCH_DELAY)
                        sellAllFish()
                    end
                end
                
            else
                local active = isFishingActive()
                
                if not active and autoCastEnabled then
                    local success = instantCast()
                    if success then
                        local waitTime = 0
                        while autoFishingEnabled and waitTime < 8 do
                            if isFishingActive() then
                                break
                            end
                            task.wait(0.1)
                            waitTime = waitTime + 0.1
                        end
                    end
                    task.wait(SETTINGS.CAST_DELAY)
                else
                    task.wait(0.2)
                end
            end
        end
    end
    
    isRunning = false
end

local function stopAutoFishing()
    autoFishingEnabled = false
    isRunning = false
    autoTapRunning = false
    
    pcall(function()
        PowerBarHandler.Cleanup(true)
        PowerBarHandler.Show(false)
        if BaitHandler.RemoveBait then
            BaitHandler.RemoveBait(player)
        end
    end)
end

local function toggleAutoFishing()
    autoFishingEnabled = not autoFishingEnabled
    
    if autoFishingEnabled then
        task.spawn(startAutoFishing)
    else
        stopAutoFishing()
    end
end

-- ============================================
-- UI: MAIN TAB
-- ============================================
local mainSection = Tabs.MainTab:Section({Title = "Auto Fishing Control"})

local masterToggle = mainSection:Toggle({
    Title = "Master Toggle",
    Default = false,
    Callback = function(state)
        toggleAutoFishing()
    end
})

mainSection:Divider()

local autoTeleportToggle = mainSection:Toggle({
    Title = "Auto Teleport to Fishing Spot",
    Default = false,
    Callback = function(state)
        autoTeleportToFishingSpot = state
    end
})

local autoEquipToggle = mainSection:Toggle({
    Title = "Auto Equip Best Rod",
    Default = true,
    Callback = function(state)
        autoEquipRodEnabled = state
    end
})

mainSection:Divider()

local castToggle = mainSection:Toggle({
    Title = "Auto Cast",
    Default = true,
    Callback = function(state)
        autoCastEnabled = state
    end
})

local shakeToggle = mainSection:Toggle({
    Title = "Auto Shake",
    Default = true,
    Callback = function(state)
        autoShakeEnabled = state
    end
})

local barToggle = mainSection:Toggle({
    Title = "Auto Bar",
    Default = true,
    Callback = function(state)
        autoBarEnabled = state
    end
})

local reelToggle = mainSection:Toggle({
    Title = "Auto Reel",
    Default = true,
    Callback = function(state)
        autoReelEnabled = state
    end
})

mainSection:Divider()

mainSection:Slider({
    Title = "Cast Delay",
    Value = {Min = 0.1, Max = 2, Default = 0.3},
    Callback = function(value)
        SETTINGS.CAST_DELAY = value
    end
})

mainSection:Slider({
    Title = "Post Catch Delay",
    Value = {Min = 0.3, Max = 3, Default = 0.8},
    Callback = function(value)
        SETTINGS.POST_CATCH_DELAY = value
    end
})

mainSection:Slider({
    Title = "Auto Tap Speed",
    Value = {Min = 0.005, Max = 0.05, Default = 0.01},
    Callback = function(value)
        SETTINGS.AUTO_TAP_INTERVAL = value
    end
})

-- ============================================
-- UI: TELEPORT TAB
-- ============================================
local teleportSection = Tabs.TeleportTab:Section({Title = "Teleport Locations"})

teleportSection:Button({
    Title = "Teleport to Fishing Spot",
    Callback = function()
        teleportTo(Coordinates.FishingSpot)
    end
})

teleportSection:Button({
    Title = "Teleport to Safe Fishing Spot",
    Callback = function()
        teleportTo(Coordinates.SafeFishingSpot)
    end
})

teleportSection:Divider()

teleportSection:Button({
    Title = "Teleport to Sell NPC",
    Callback = function()
        teleportTo(Coordinates.SellNPC)
    end
})

teleportSection:Button({
    Title = "Teleport to Rod NPC",
    Callback = function()
        teleportTo(Coordinates.RodNPC)
    end
})

teleportSection:Divider()

teleportSection:Button({
    Title = "Teleport to Lobby",
    Callback = function()
        teleportTo(Coordinates.Lobby)
    end
})

-- ============================================
-- UI: PLAYERS TAB
-- ============================================
local playersSection = Tabs.PlayersTab:Section({Title = "Player Control"})

local selectedPlayer = nil
local playerDropdown = nil

local function updatePlayerList()
    local playerNames = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        table.insert(playerNames, plr.Name)
    end
    return playerNames
end

playerDropdown = playersSection:Dropdown({
    Title = "Select Player",
    Values = updatePlayerList(),
    Callback = function(value)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name == value then
                selectedPlayer = plr
                break
            end
        end
    end
})

task.spawn(function()
    while true do
        if playerDropdown then
            playerDropdown:SetValues(updatePlayerList())
        end
        task.wait(5)
    end
end)

playersSection:Button({
    Title = "Teleport to Selected Player",
    Callback = function()
        if selectedPlayer and selectedPlayer.Character then
            local root = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then
                teleportTo(root.CFrame + Vector3.new(0, 3, 0))
            end
        end
    end
})

playersSection:Button({
    Title = "View Selected Player",
    Callback = function()
        if selectedPlayer and selectedPlayer.Character then
            local camera = workspace.CurrentCamera
            local root = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then
                camera.CameraType = Enum.CameraType.Scriptable
                camera.CFrame = CFrame.new(root.Position + Vector3.new(0, 5, -10), root.Position)
                
                task.delay(5, function()
                    camera.CameraType = Enum.CameraType.Custom
                end)
            end
        end
    end
})

playersSection:Button({
    Title = "Reset Camera",
    Callback = function()
        workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    end
})

-- ============================================
-- UI: SELL TAB
-- ============================================
local sellSection = Tabs.SellTab:Section({Title = "Auto Sell Settings"})

local sellToggle = sellSection:Toggle({
    Title = "Auto Sell Fish",
    Default = false,
    Callback = function(state)
        autoSellEnabled = state
    end
})

sellSection:Divider()
sellSection:Paragraph({Title = "Sell Filters", Desc = "Only sell fish that match these filters"})

sellSection:Dropdown({
    Title = "Whitelist Rarities",
    Values = {"Common", "UnCommon", "Rare", "Epic", "Legendary", "Mythical", "Secret"},
    Multi = true,
    Callback = function(value)
        local t = {}
        for _, v in pairs(value) do
            t[v] = true
        end
        whitelistRarities = t
    end
})

sellSection:Dropdown({
    Title = "Whitelist Mutations",
    Values = {"Normal", "Golden", "Rainbow", "Vyrus", "Starlight", "Sunfire", "Nova", "Ghost"},
    Multi = true,
    Callback = function(value)
        local t = {}
        for _, v in pairs(value) do
            t[v] = true
        end
        whitelistMutations = t
    end
})

sellSection:Button({
    Title = "Sell All Fish Now",
    Callback = function()
        sellAllFish()
    end
})

-- ============================================
-- UI: ROD SHOP TAB
-- ============================================
local rodSection = Tabs.RodTab:Section({Title = "Rod Shop"})

rodSection:Dropdown({
    Title = "Select Rod",
    Values = validRods,
    Default = "Mythical Rod",
    Callback = function(value)
        selectedRod = value
        targetRodName = value
    end
})

rodSection:Button({
    Title = "Buy Selected Rod",
    Callback = function()
        if RodShopRemote then
            RodShopRemote:FireServer("Buy", selectedRod)
        end
    end
})

rodSection:Divider()

local autoUpgradeToggle = rodSection:Toggle({
    Title = "Auto Upgrade Rod",
    Default = false,
    Callback = function(state)
        autoUpgradeRodEnabled = state
        if state then
            task.spawn(function()
                while autoUpgradeRodEnabled do
                    upgradeRod()
                    task.wait(upgradeInterval)
                end
            end)
        end
    end
})

rodSection:Slider({
    Title = "Upgrade Interval (seconds)",
    Value = {Min = 1, Max = 10, Default = 5},
    Callback = function(value)
        upgradeInterval = value
    end
})

rodSection:Divider()

rodSection:Button({
    Title = "Open Rod Shop GUI",
    Callback = function()
        initRodShop()
        if _G.OpenRodShop then
            _G.OpenRodShop()
        else
            -- Fallback: coba panggil remote langsung
            if RodShopRemote then
                RodShopRemote:FireServer("GetInventory")
            end
        end
    end
})

rodSection:Button({
    Title = "Refresh Inventory",
    Callback = function()
        if RodShopRemote then
            RodShopRemote:FireServer("GetInventory")
        end
    end
})

-- ============================================
-- UI: SETTINGS TAB
-- ============================================

-- Movement Section
local moveSection = Tabs.SettingsTab:Section({Title = "Movement"})

local walkSpeedValue = 16
moveSection:Slider({
    Title = "Walk Speed",
    Value = {Min = 16, Max = 250, Default = 16},
    Callback = function(value)
        walkSpeedValue = value
        if humanoid and not freezeCharacter then humanoid.WalkSpeed = value end
    end
})

local jumpPowerValue = 50
moveSection:Slider({
    Title = "Jump Power",
    Value = {Min = 0, Max = 500, Default = 50},
    Callback = function(value)
        jumpPowerValue = value
        if humanoid and not freezeCharacter then
            humanoid.JumpPower = value
            humanoid.UseJumpPower = true
        end
    end
})

local infiniteJumpEnabled = false
moveSection:Toggle({
    Title = "Infinite Jump",
    Default = false,
    Callback = function(value)
        infiniteJumpEnabled = value
    end
})

UIS.JumpRequest:Connect(function()
    if infiniteJumpEnabled then
        local char = player.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState("Jumping") end
        end
    end
end)

local freezeToggle = moveSection:Toggle({
    Title = "Freeze Character",
    Default = false,
    Callback = function(state)
        toggleFreeze()
    end
})

local noclipToggle = moveSection:Toggle({
    Title = "Noclip",
    Default = false,
    Callback = function(state)
        toggleNoclip()
    end
})

moveSection:Button({
    Title = "Reset Character",
    Callback = function()
        if player.Character then
            player.Character:BreakJoints()
        end
    end
})

moveSection:Divider()

-- Server Section
local serverSection = Tabs.SettingsTab:Section({Title = "Server"})

local antiAFKActive = false
serverSection:Toggle({
    Title = "Anti AFK",
    Default = false,
    Callback = function(state)
        antiAFKActive = state
        if state then
            task.spawn(function()
                while antiAFKActive do
                    task.wait(60)
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton2(Vector2.new())
                    end)
                end
            end)
        end
    end
})

serverSection:Button({
    Title = "Server Hop",
    Callback = function()
        local req = syn and syn.request or http_request or request or httprequest
        local servers = {}
        local placeId = game.PlaceId

        if req then
            local cursor = ""
            for _ = 1, 3 do
                local url = "https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Asc&limit=100"
                if cursor ~= "" then url = url .. "&cursor=" .. cursor end
                local ok, response = pcall(req, { Url = url, Method = "GET" })
                if not ok or not response or not response.Body then break end
                local ok2, data = pcall(function() return HttpService:JSONDecode(response.Body) end)
                if not ok2 or not data or not data.data then break end
                for _, server in ipairs(data.data) do
                    if server.id ~= game.JobId and server.playing < server.maxPlayers then
                        table.insert(servers, server.id)
                    end
                end
                local nextCursor = data.nextPageCursor
                if not nextCursor or nextCursor == "" or nextCursor == "null" then break end
                cursor = tostring(nextCursor)
            end
        end

        if #servers > 0 then
            TeleportService:TeleportToPlaceInstance(placeId, servers[math.random(1, #servers)], player)
        else
            TeleportService:Teleport(placeId, player)
        end
    end
})

serverSection:Button({
    Title = "Rejoin Server",
    Callback = function()
        TeleportService:Teleport(game.PlaceId, player)
    end
})

-- ============================================
-- UI: COMMUNITY
-- ============================================
local miscSection = Tabs.SettingsTab:Section({Title = "Community"})

miscSection:Button({
    Title = "WhatsApp Group",
    Callback = function()
        if set_clipboard then
            set_clipboard("https://chat.whatsapp.com/Cxr7poqqID6Ha6C2MfFOMU")
        end
    end
})

miscSection:Button({
    Title = "Discord Server",
    Callback = function()
        if set_clipboard then
            set_clipboard("https://discord.gg/eDbaHKEf7G")
        end
    end
})

miscSection:Button({
    Title = "TikTok @viunze",
    Callback = function()
        if set_clipboard then
            set_clipboard("https://tiktok.com/@viunze")
        end
    end
})

-- ============================================
-- INITIALIZATION
-- ============================================

pcall(function()
    PowerBarHandler.Init()
    PowerBarHandler.Show(false, true)
end)

-- Inisialisasi Rod Shop
initRodShop()

player.CharacterAdded:Connect(function(char)
    character = char
    humanoid = char:WaitForChild("Humanoid")
    humanoidRootPart = char:WaitForChild("HumanoidRootPart")

    task.wait(0.5)
    if not freezeCharacter then
        pcall(function()
            humanoid.WalkSpeed = walkSpeedValue
            humanoid.JumpPower = jumpPowerValue
            humanoid.UseJumpPower = true
        end)
    else
        task.wait(0.1)
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = 0
            hum.JumpPower = 0
        end
    end
end)

UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.F6 then
        masterToggle:SetValue(not autoFishingEnabled)
    end
end)

task.wait(1)
showNotification("PinatHub", "Loaded! Press F6 to start", 3)

repeat task.wait() until game:IsLoaded()

-- =======================================================
-- PINATHUB | AUTO FISHING (WindUI v2)
-- =======================================================

-- ============================================
-- SERVICES
-- ============================================
local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local VirtualUser       = game:GetService("VirtualUser")

local player  = Players.LocalPlayer
local UIS     = UserInputService

-- ============================================
-- EXECUTOR COMPATIBILITY
-- ============================================
local set_clipboard = setclipboard or (syn and syn.setclipboard) or function() end

-- ============================================
-- PLAYER VARIABLES
-- ============================================
local character       = player.Character or player.CharacterAdded:Wait()
local humanoid        = character:WaitForChild("Humanoid")
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")

-- ============================================
-- LOAD FISHING MODULES
-- ============================================
local Modules         = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Fishing")
local BaitHandler     = require(Modules:WaitForChild("BaitHandler"))
local MiniGameHandler = require(Modules:WaitForChild("MiniGameHandler"))
local PowerBarHandler = require(Modules:WaitForChild("PowerBarHandler"))

local Remotes       = ReplicatedStorage:WaitForChild("Remotes")
local RodShopRemote = Remotes:WaitForChild("RodShopRemote")
local SellFishRemote = Remotes:WaitForChild("SellFish")

-- ============================================
-- COORDINATES
-- ============================================
local Coordinates = {
    FishingSpot     = CFrame.new(-1408.615, 355.505, -679.973),
    SafeFishingSpot = CFrame.new(-689.092, 351.419, -1505.130),
    SellNPC         = CFrame.new(-1304.993, 360.967, -569.664),
    RodNPC          = CFrame.new(-1307.439, 360.967, -591.393),
    Lobby           = CFrame.new(-1492.992, 368.970, -176.482),
}

-- ============================================
-- LOGO
-- ============================================
local logoGui = Instance.new("ScreenGui")
logoGui.Name = "PinatHubLogo"
logoGui.ResetOnSpawn = false
logoGui.Parent = player:WaitForChild("PlayerGui", 5)

local logoButton = Instance.new("ImageButton")
logoButton.Size = UDim2.new(0, 50, 0, 50)
logoButton.Position = UDim2.new(0.5, -25, 0.5, -25)
logoButton.BackgroundTransparency = 1
logoButton.Image = "rbxassetid://118264723961739"
logoButton.ImageColor3 = Color3.fromRGB(180, 0, 255)
logoButton.ScaleType = Enum.ScaleType.Fit
logoButton.Parent = logoGui
Instance.new("UICorner", logoButton).CornerRadius = UDim.new(1, 0)

local hoverTw   = TweenService:Create(logoButton, TweenInfo.new(0.2), {Size = UDim2.new(0,60,0,60)})
local unhoverTw = TweenService:Create(logoButton, TweenInfo.new(0.2), {Size = UDim2.new(0,50,0,50)})
logoButton.MouseEnter:Connect(function() hoverTw:Play() end)
logoButton.MouseLeave:Connect(function() unhoverTw:Play() end)

local dragging, dragStart, startPos = false, nil, nil
logoButton.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = i.Position; startPos = logoButton.Position
    end
end)
logoButton.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and dragStart and startPos and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        logoButton.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+d.X, startPos.Y.Scale, startPos.Y.Offset+d.Y)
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
    Size = UDim2.fromOffset(500, 400),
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
    pcall(function() if guiVisible then Window:Open() else Window:Minimize() end end)
end)

local function notify(title, text, dur)
    pcall(function() Window:Notify(title, text, dur or 2) end)
end

-- ============================================
-- TABS
-- ============================================
local Tabs = {
    MainTab     = Window:Tab({ Title = "Auto Fishing", Icon = "fish" }),
    TeleportTab = Window:Tab({ Title = "Teleport",     Icon = "map-pin" }),
    PlayersTab  = Window:Tab({ Title = "Players",      Icon = "users" }),
    SellTab     = Window:Tab({ Title = "Auto Sell",    Icon = "dollar-sign" }),
    RodTab      = Window:Tab({ Title = "Rod Shop",     Icon = "shopping-cart" }),
    SettingsTab = Window:Tab({ Title = "Settings",     Icon = "cog" }),
}

-- ============================================
-- STATE VARIABLES
-- ============================================
local autoFishingEnabled = false
local isRunning          = false
local fishCount          = 0
local fishingMode        = "Normal"

local subFeatures = {
    cast  = true,
    shake = true,
    bar   = true,
    reel  = true,
}

local autoTeleportToFishingSpot = false
local freezeCharacter           = false
local noclipEnabled             = false
local autoEquipRodEnabled       = true
local autoSellEnabled           = false

local BLATANT = {
    BAR_FORCE_DELAY = 0.3,
    RECAST_DELAY    = 0.05,
    RESET_DELAY     = 0.1,
    SPAM_CLICKS     = 5,
}

local NORMAL = {
    POST_CATCH_DELAY  = 0.8,
    CAST_DELAY        = 0.3,
    AUTO_TAP_INTERVAL = 0.01,
}

local validRods = {
    "Starter Rod","Lucky Rod","Swift Rod","Pro Rod",
    "Master Rod","Legend Rod","Mythical Rod"
}

local selectedRod    = "Mythical Rod"
local whitelistRarities  = {}
local whitelistMutations = {}

local noclipConn        = nil
local freezeConn        = nil
local blatantConn       = nil
local blatantFlag       = false
local autoTapRunning    = false

-- ============================================
-- CORE HELPERS
-- ============================================
local function getEquippedRod()
    local char = player.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t:FindFirstChild("Mechanics") then return t end
    end
    return nil
end

local function getRodRemotes(rod)
    local m = rod and rod:FindFirstChild("Mechanics")
    return m and m:FindFirstChild("Remotes")
end

local function getRodStatus(rod)
    local m = rod and rod:FindFirstChild("Mechanics")
    return m and m:FindFirstChild("Status")
end

local function isFishingActive()
    local rod = getEquippedRod()
    if not rod then return false end
    local s = getRodStatus(rod)
    if s then
        local fa = s:FindFirstChild("FishingActive")
        if fa then return fa.Value end
    end
    return false
end

local function isMiniGameActive()
    return MiniGameHandler.IsActive and MiniGameHandler.IsActive() or false
end

local function getMiniGamePhase()
    return MiniGameHandler.GetPhase and MiniGameHandler.GetPhase() or "NONE"
end

local function forceResetState()
    local rod = getEquippedRod()
    if not rod then return end
    local s = getRodStatus(rod)
    if s then
        local fa = s:FindFirstChild("FishingActive")
        if fa then fa.Value = false end
        local mga = s:FindFirstChild("MiniGameActive")
        if mga then mga.Value = false end
    end
end

local function instantCast()
    local rod = getEquippedRod()
    if not rod then return false end
    local rem = getRodRemotes(rod)
    if not rem then return false end
    local ce = rem:FindFirstChild("CastEvent")
    if not ce then return false end

    pcall(function() if BaitHandler.RemoveBait then BaitHandler.RemoveBait(player) end end)
    pcall(function() ce:FireServer(true) end)
    task.wait(0.05)
    pcall(function() ce:FireServer(false, 100, nil) end)
    pcall(function() PowerBarHandler.Show(false); PowerBarHandler.Cleanup(true) end)
    return true
end

local function doShake()
    if not subFeatures.shake then return end
    local ok = false
    pcall(function() ok = MiniGameHandler.AutoTapShake() end)
    if not ok then
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then
            local mg = pg:FindFirstChild("MiniGameGUI")
            if mg then
                local cc = mg:FindFirstChild("CircleContainer")
                if cc then
                    for _, c in ipairs(cc:GetChildren()) do
                        if c:IsA("TextButton") and c.Name == "ShakeCircle" and c.Visible then
                            pcall(function() c:Activate() end)
                        end
                    end
                end
            end
        end
    end
end

local function doBar()
    if not subFeatures.bar then return end
    pcall(function() MiniGameHandler.AutoTapBar() end)
end

local function doReel()
    if not subFeatures.reel then return end
    pcall(function()
        if MiniGameHandler._isReeling ~= nil then
            MiniGameHandler._isReeling = true
        end
    end)
end

local function forceMiniGameComplete()
    local rod = getEquippedRod()
    if not rod then return end
    local rem = getRodRemotes(rod)
    if not rem then return end
    for _, name in ipairs({"CatchEvent","Catch","EndMiniGame","MiniGameEnd","FinishMiniGame","CompleteMiniGame","MiniGame","ReelComplete","FishCatch","CatchFish"}) do
        local r = rem:FindFirstChild(name)
        if r then
            pcall(function()
                if r:IsA("RemoteEvent") then r:FireServer(true)
                elseif r:IsA("RemoteFunction") then r:InvokeServer(true) end
            end)
        end
    end
    pcall(function()
        if MiniGameHandler.Complete then MiniGameHandler.Complete() end
        if MiniGameHandler.End then MiniGameHandler.End(true) end
        if MiniGameHandler.Finish then MiniGameHandler.Finish(true) end
        if MiniGameHandler.Win then MiniGameHandler.Win() end
    end)
end

-- ============================================
-- SELL
-- ============================================
local function shouldSell(fish)
    local r = fish:GetAttribute("Rarity") or "Common"
    local m = fish:GetAttribute("Mutation") or "Normal"
    local hasR, hasM = false, false
    for _ in pairs(whitelistRarities) do hasR = true break end
    for _ in pairs(whitelistMutations) do hasM = true break end
    if hasR and not whitelistRarities[r] then return false end
    if hasM and not whitelistMutations[m] then return false end
    return true
end

local function sellAllFish()
    if not SellFishRemote then return end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute("Weight") and shouldSell(t) then
                SellFishRemote:FireServer("All")
                return
            end
        end
    end
end

-- ============================================
-- AUTO EQUIP
-- ============================================
local function autoEquipBestRod()
    local char = player.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t:FindFirstChild("Mechanics") then return t end
    end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        for i = #validRods, 1, -1 do
            local r = bp:FindFirstChild(validRods[i])
            if r and r:IsA("Tool") and r:FindFirstChild("Mechanics") then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then pcall(function() hum:EquipTool(r) end); task.wait(0.5); return r end
            end
        end
    end
    return nil
end

-- ============================================
-- FREEZE & NOCLIP
-- ============================================
local function setFreeze(state)
    freezeCharacter = state
    if freezeConn then freezeConn:Disconnect(); freezeConn = nil end
    if state then
        freezeConn = RunService.Heartbeat:Connect(function()
            local c = player.Character
            if c then
                local h = c:FindFirstChildOfClass("Humanoid")
                if h then h.WalkSpeed=0; h.JumpPower=0; h:Move(Vector3.new(0,0,0),true) end
            end
        end)
    else
        local c = player.Character
        if c then
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed=16; h.JumpPower=50 end
        end
    end
end

local function setNoclip(state)
    noclipEnabled = state
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    if state then
        noclipConn = RunService.Stepped:Connect(function()
            local c = player.Character
            if c then
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end
        end)
    else
        local c = player.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
    end
end

-- ============================================
-- TELEPORT
-- ============================================
local function teleportTo(cf)
    local c = player.Character
    if c then
        local r = c:FindFirstChild("HumanoidRootPart")
        if r then r.CFrame = cf end
    end
end

-- ============================================
-- BLATANT MONITOR
-- ============================================
local function startBlatantMonitor()
    if blatantConn then blatantConn:Disconnect(); blatantConn = nil end
    local lastPhase, barStart = "NONE", nil

    blatantConn = RunService.Heartbeat:Connect(function()
        if not autoFishingEnabled or fishingMode ~= "Blatant" then return end
        if blatantFlag then return end

        local active = isMiniGameActive()
        local phase  = getMiniGamePhase()

        if active and phase == "BAR" then
            if lastPhase ~= "BAR" then barStart = tick(); lastPhase = "BAR" end

            if barStart and (tick() - barStart) >= BLATANT.BAR_FORCE_DELAY then
                blatantFlag = true; lastPhase = "NONE"; barStart = nil

                task.spawn(function()
                    for _ = 1, BLATANT.SPAM_CLICKS do doBar(); doReel(); task.wait(0.008) end
                    forceMiniGameComplete()
                    task.wait(BLATANT.RESET_DELAY)
                    forceResetState()
                    task.wait(BLATANT.RECAST_DELAY)
                    if subFeatures.cast then instantCast() end
                    fishCount = fishCount + 1
                    if autoSellEnabled then task.wait(0.1); sellAllFish() end
                    task.wait(0.15)
                    blatantFlag = false
                end)
            end

        elseif active and phase == "SHAKE" then
            lastPhase = "SHAKE"; barStart = nil
        elseif not active then
            lastPhase = "NONE"; barStart = nil
        end
    end)
end

local function stopBlatantMonitor()
    if blatantConn then blatantConn:Disconnect(); blatantConn = nil end
end

-- ============================================
-- AUTO TAP LOOP
-- ============================================
local function runAutoTap()
    if autoTapRunning then return end
    autoTapRunning = true
    while autoFishingEnabled and isMiniGameActive() do
        local phase = getMiniGamePhase()
        if phase == "SHAKE" then
            doShake()
            task.wait(fishingMode == "Blatant" and 0.006 or NORMAL.AUTO_TAP_INTERVAL)
        elseif phase == "BAR" then
            if not blatantFlag then doBar(); doReel() end
            task.wait(fishingMode == "Blatant" and 0.005 or NORMAL.AUTO_TAP_INTERVAL)
        else
            task.wait(0.03)
        end
    end
    autoTapRunning = false
end

-- ============================================
-- MAIN FISHING LOOP
-- ============================================
local function startAutoFishing()
    if isRunning then return end
    isRunning = true

    if autoEquipRodEnabled then
        local r = autoEquipBestRod()
        if r then notify("Rod", "Equipped: " .. r.Name) end
        task.wait(0.5)
    end

    if autoTeleportToFishingSpot then
        teleportTo(Coordinates.FishingSpot)
        task.wait(0.5)
    end

    if fishingMode == "Blatant" then startBlatantMonitor() end

    while autoFishingEnabled and isRunning do
        local rod = getEquippedRod()

        if not rod then
            if autoEquipRodEnabled then autoEquipBestRod() end
            task.wait(0.5)
        else
            if isMiniGameActive() then
                task.spawn(runAutoTap)
                local t = tick()
                while autoFishingEnabled and isMiniGameActive() do
                    task.wait(0.05)
                    if tick()-t > 20 then break end
                end
                if autoFishingEnabled and fishingMode == "Normal" then
                    fishCount = fishCount + 1
                    if autoSellEnabled then task.wait(NORMAL.POST_CATCH_DELAY); sellAllFish() end
                end
            else
                if not isFishingActive() and subFeatures.cast then
                    local ok = instantCast()
                    if ok then
                        local wt, max = 0, fishingMode == "Blatant" and 4 or 8
                        while autoFishingEnabled and wt < max do
                            if isFishingActive() then break end
                            task.wait(0.05); wt = wt + 0.05
                        end
                    end
                    task.wait(fishingMode == "Blatant" and 0.05 or NORMAL.CAST_DELAY)
                else
                    task.wait(0.1)
                end
            end
        end
    end

    stopBlatantMonitor()
    isRunning = false
end

local function stopAutoFishing()
    autoFishingEnabled = false
    isRunning          = false
    autoTapRunning     = false
    blatantFlag        = false
    stopBlatantMonitor()
    pcall(function()
        PowerBarHandler.Cleanup(true)
        PowerBarHandler.Show(false)
        if BaitHandler.RemoveBait then BaitHandler.RemoveBait(player) end
    end)
end

-- ============================================
-- UI TOGGLE REFS
-- ============================================
local castToggleRef, shakeToggleRef, barToggleRef, reelToggleRef

-- ============================================
-- UI: MAIN TAB
-- ============================================
local mainSec = Tabs.MainTab:Section({Title = "Auto Fishing Control"})

mainSec:Dropdown({
    Title   = "Fishing Mode",
    Values  = {"Normal", "Blatant"},
    Default = "Normal",
    Callback = function(v)
        fishingMode = v
        notify("Mode", v == "Blatant" and "BLATANT MODE! Force complete BAR + instant recast" or "Normal mode aktif", 3)
    end
})

mainSec:Divider()

local masterToggle = mainSec:Toggle({
    Title    = "Auto Fishinng (F6)",
    Default  = false,
    Callback = function(state)
        if state and not autoFishingEnabled then
            autoFishingEnabled = true
            subFeatures.cast  = true
            subFeatures.shake = true
            subFeatures.bar   = true
            subFeatures.reel  = true
            pcall(function() if castToggleRef  then castToggleRef:SetValue(true)  end end)
            pcall(function() if shakeToggleRef then shakeToggleRef:SetValue(true) end end)
            pcall(function() if barToggleRef   then barToggleRef:SetValue(true)   end end)
            pcall(function() if reelToggleRef  then reelToggleRef:SetValue(true)  end end)
            task.spawn(startAutoFishing)
            notify("Auto Fishing", "Started! Mode: " .. fishingMode)
        elseif not state and autoFishingEnabled then
            stopAutoFishing()
            notify("Auto Fishing", "Stopped!")
        end
    end
})

mainSec:Divider()

mainSec:Toggle({
    Title    = "Auto Teleport to Fishing Spot",
    Default  = false,
    Callback = function(s) autoTeleportToFishingSpot = s end
})

mainSec:Toggle({
    Title    = "Auto Equip Best Rod",
    Default  = true,
    Callback = function(s) autoEquipRodEnabled = s end
})

mainSec:Divider()

castToggleRef = mainSec:Toggle({
    Title    = "Auto Cast",
    Default  = false,
    Callback = function(s)
        subFeatures.cast = s
        if s and not autoFishingEnabled then
            task.spawn(function()
                while subFeatures.cast and not autoFishingEnabled do
                    if not isFishingActive() and not isMiniGameActive() then
                        local rod = getEquippedRod()
                        if rod then instantCast()
                        elseif autoEquipRodEnabled then autoEquipBestRod() end
                    end
                    task.wait(0.5)
                end
            end)
        end
    end
})

shakeToggleRef = mainSec:Toggle({
    Title    = "Auto Shake",
    Default  = false,
    Callback = function(s)
        subFeatures.shake = s
        if s and not autoFishingEnabled then
            task.spawn(function()
                while subFeatures.shake and not autoFishingEnabled do
                    if isMiniGameActive() and getMiniGamePhase() == "SHAKE" then
                        doShake(); task.wait(0.01)
                    else task.wait(0.05) end
                end
            end)
        end
    end
})

barToggleRef = mainSec:Toggle({
    Title    = "Auto Bar",
    Default  = false,
    Callback = function(s)
        subFeatures.bar = s
        if s and not autoFishingEnabled then
            task.spawn(function()
                while subFeatures.bar and not autoFishingEnabled do
                    if isMiniGameActive() and getMiniGamePhase() == "BAR" then
                        doBar(); task.wait(0.01)
                    else task.wait(0.05) end
                end
            end)
        end
    end
})

reelToggleRef = mainSec:Toggle({
    Title    = "Auto Reel",
    Default  = false,
    Callback = function(s)
        subFeatures.reel = s
        if s and not autoFishingEnabled then
            task.spawn(function()
                while subFeatures.reel and not autoFishingEnabled do
                    if isMiniGameActive() then doReel(); task.wait(0.01)
                    else task.wait(0.05) end
                end
            end)
        end
    end
})

mainSec:Divider()
mainSec:Paragraph({Title = "Normal Mode Settings", Desc = "Hanya berlaku saat mode Normal"})

mainSec:Slider({ Title="Cast Delay (Normal)",       Value={Min=0.1,  Max=2,    Default=0.3},  Callback=function(v) NORMAL.CAST_DELAY=v end })
mainSec:Slider({ Title="Post Catch Delay (Normal)", Value={Min=0.3,  Max=3,    Default=0.8},  Callback=function(v) NORMAL.POST_CATCH_DELAY=v end })
mainSec:Slider({ Title="Auto Tap Speed (Normal)",   Value={Min=0.005,Max=0.05, Default=0.01}, Callback=function(v) NORMAL.AUTO_TAP_INTERVAL=v end })

mainSec:Divider()
mainSec:Paragraph({Title = "Blatant Mode Settings", Desc = "Makin kecil delay = makin cepat tapi makin risiko"})

mainSec:Slider({ Title="BAR Force Delay (Blatant)",        Value={Min=0.05,Max=1,  Default=0.3}, Callback=function(v) BLATANT.BAR_FORCE_DELAY=v end })
mainSec:Slider({ Title="Recast Delay (Blatant)",           Value={Min=0.01,Max=0.5,Default=0.05},Callback=function(v) BLATANT.RECAST_DELAY=v end })
mainSec:Slider({ Title="Spam Clicks Before Force (Blatant)",Value={Min=1,  Max=20, Default=5},   Callback=function(v) BLATANT.SPAM_CLICKS=math.floor(v) end })

-- ============================================
-- UI: TELEPORT TAB
-- ============================================
local tpSec = Tabs.TeleportTab:Section({Title = "Teleport Locations"})
tpSec:Button({ Title="Fishing Spot",       Callback=function() teleportTo(Coordinates.FishingSpot) end })
tpSec:Button({ Title="Safe Fishing Spot",  Callback=function() teleportTo(Coordinates.SafeFishingSpot) end })
tpSec:Divider()
tpSec:Button({ Title="Sell NPC",           Callback=function() teleportTo(Coordinates.SellNPC) end })
tpSec:Button({ Title="Rod NPC",            Callback=function() teleportTo(Coordinates.RodNPC) end })
tpSec:Divider()
tpSec:Button({ Title="Lobby",              Callback=function() teleportTo(Coordinates.Lobby) end })

-- ============================================
-- UI: PLAYERS TAB
-- ============================================
local plySec = Tabs.PlayersTab:Section({Title = "Player Control"})
local selectedPlayer = nil

plySec:Dropdown({
    Title    = "Select Player",
    Values   = (function()
        local t = {}
        for _, p in ipairs(Players:GetPlayers()) do table.insert(t, p.Name) end
        return t
    end)(),
    Callback = function(v)
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name == v then selectedPlayer = p; break end
        end
    end
})

plySec:Button({ Title="Teleport to Player", Callback=function()
    if selectedPlayer and selectedPlayer.Character then
        local r = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
        if r then teleportTo(r.CFrame + Vector3.new(0,3,0)) end
    end
end })

plySec:Button({ Title="View Player (5s)", Callback=function()
    if selectedPlayer and selectedPlayer.Character then
        local cam = workspace.CurrentCamera
        local r   = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
        if r then
            cam.CameraType = Enum.CameraType.Scriptable
            cam.CFrame = CFrame.new(r.Position + Vector3.new(0,5,-10), r.Position)
            task.delay(5, function() cam.CameraType = Enum.CameraType.Custom end)
        end
    end
end })

plySec:Button({ Title="Reset Camera", Callback=function()
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end })

-- ============================================
-- UI: SELL TAB
-- ============================================
local sellSec = Tabs.SellTab:Section({Title = "Auto Sell Settings"})

sellSec:Toggle({ Title="Auto Sell Fish", Default=false, Callback=function(s) autoSellEnabled=s end })
sellSec:Divider()
sellSec:Paragraph({Title="Sell Filters", Desc="Kosongkan = jual semua. Isi = hanya jual yang dipilih"})

sellSec:Dropdown({
    Title="Whitelist Rarities", Multi=true,
    Values={"Common","UnCommon","Rare","Epic","Legendary","Mythical","Secret"},
    Callback=function(v) local t={} for _,x in pairs(v) do t[x]=true end whitelistRarities=t end
})
sellSec:Dropdown({
    Title="Whitelist Mutations", Multi=true,
    Values={"Normal","Golden","Rainbow","Vyrus","Starlight","Sunfire","Nova","Ghost"},
    Callback=function(v) local t={} for _,x in pairs(v) do t[x]=true end whitelistMutations=t end
})
sellSec:Button({ Title="Sell All Fish Now", Callback=function() sellAllFish() end })

-- ============================================
-- UI: ROD SHOP TAB
-- ============================================
local rodSec = Tabs.RodTab:Section({Title = "Rod Shop"})

rodSec:Dropdown({
    Title="Select Rod", Values=validRods, Default="Mythical Rod",
    Callback=function(v) selectedRod=v end
})

rodSec:Button({ Title="Buy Selected Rod", Callback=function()
    if RodShopRemote then RodShopRemote:FireServer("Buy", selectedRod) end
    notify("Rod Shop", "Membeli " .. selectedRod, 2)
end })

rodSec:Divider()

rodSec:Button({ Title="Refresh Inventory", Callback=function()
    if RodShopRemote then RodShopRemote:FireServer("GetInventory") end
    notify("Rod Shop", "Inventory refreshed", 2)
end })

rodSec:Button({ Title="Open Rod Shop GUI", Callback=function()
    if _G.OpenRodShop then _G.OpenRodShop()
    elseif RodShopRemote then RodShopRemote:FireServer("GetInventory")
    end
end })

-- ============================================
-- UI: SETTINGS TAB
-- ============================================
local moveSec = Tabs.SettingsTab:Section({Title = "Movement"})

local wsVal = 16
moveSec:Slider({ Title="Walk Speed", Value={Min=16,Max=250,Default=16}, Callback=function(v)
    wsVal=v; if humanoid and not freezeCharacter then humanoid.WalkSpeed=v end
end })

local jpVal = 50
moveSec:Slider({ Title="Jump Power", Value={Min=0,Max=500,Default=50}, Callback=function(v)
    jpVal=v
    if humanoid and not freezeCharacter then humanoid.JumpPower=v; humanoid.UseJumpPower=true end
end })

local infJump = false
moveSec:Toggle({ Title="Infinite Jump", Default=false, Callback=function(v) infJump=v end })
UIS.JumpRequest:Connect(function()
    if infJump then
        local c = player.Character
        if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState("Jumping") end end
    end
end)

moveSec:Toggle({ Title="Freeze Character", Default=false, Callback=function(s) setFreeze(s) end })
moveSec:Toggle({ Title="Noclip",           Default=false, Callback=function(s) setNoclip(s) end })
moveSec:Button({ Title="Reset Character",  Callback=function()
    if player.Character then player.Character:BreakJoints() end
end })

moveSec:Divider()

local srvSec = Tabs.SettingsTab:Section({Title = "Server"})
local afkActive = false

srvSec:Toggle({ Title="Anti AFK", Default=false, Callback=function(s)
    afkActive = s
    if s then task.spawn(function()
        while afkActive do
            task.wait(60)
            pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
        end
    end) end
end })

srvSec:Button({ Title="Server Hop", Callback=function()
    local req = syn and syn.request or http_request or request or httprequest
    local servers, placeId = {}, game.PlaceId
    if req then
        local cursor = ""
        for _ = 1, 3 do
            local url = "https://games.roblox.com/v1/games/"..placeId.."/servers/Public?sortOrder=Asc&limit=100"
            if cursor ~= "" then url = url.."&cursor="..cursor end
            local ok, resp = pcall(req, {Url=url, Method="GET"})
            if not ok or not resp or not resp.Body then break end
            local ok2, data = pcall(function() return HttpService:JSONDecode(resp.Body) end)
            if not ok2 or not data or not data.data then break end
            for _, sv in ipairs(data.data) do
                if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then
                    table.insert(servers, sv.id)
                end
            end
            local nc = data.nextPageCursor
            if not nc or nc=="" or nc=="null" then break end
            cursor = tostring(nc)
        end
    end
    if #servers > 0 then
        TeleportService:TeleportToPlaceInstance(placeId, servers[math.random(1,#servers)], player)
    else
        TeleportService:Teleport(placeId, player)
    end
end })

srvSec:Button({ Title="Rejoin", Callback=function()
    TeleportService:Teleport(game.PlaceId, player)
end })

local commSec = Tabs.SettingsTab:Section({Title = "Community"})
commSec:Button({ Title="WhatsApp Group",  Callback=function() set_clipboard("https://chat.whatsapp.com/I8hG44FLgrRAwQcS3lvEft") end })
commSec:Button({ Title="Discord Server",  Callback=function() set_clipboard("https://discord.gg/eDbaHKEf7G") end })
commSec:Button({ Title="TikTok @viunze", Callback=function() set_clipboard("https://tiktok.com/@viunze") end })

-- ============================================
-- F6 KEYBIND
-- ============================================
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.F6 then
        pcall(function() masterToggle:SetValue(not autoFishingEnabled) end)
    end
end)

-- ============================================
-- CHARACTER RESPAWN
-- ============================================
player.CharacterAdded:Connect(function(char)
    character        = char
    humanoid         = char:WaitForChild("Humanoid")
    humanoidRootPart = char:WaitForChild("HumanoidRootPart")
    task.wait(0.5)
    if not freezeCharacter then
        pcall(function()
            humanoid.WalkSpeed    = wsVal
            humanoid.JumpPower    = jpVal
            humanoid.UseJumpPower = true
        end)
    else
        local h = char:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed=0; h.JumpPower=0 end
    end
end)

-- ============================================
-- INIT
-- ============================================
pcall(function() PowerBarHandler.Init(); PowerBarHandler.Show(false, true) end)

task.wait(1)
notify("PinatHub", "Loaded! F6 = start/stop", 3)

print("PinatHub Loaded!")

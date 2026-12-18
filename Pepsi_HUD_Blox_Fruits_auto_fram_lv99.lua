--[[
    Dự án: Pepsi HUD (Blox Fruits Auto Farm 1-2800)
    Giao diện: Rayfield UI
    Nền tảng: Roblox Luau (tương thích executor)
    Tác giả: anh long cu to
]]

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.PepsiHud_Cleanup then
    pcall(genv.PepsiHud_Cleanup)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

local PepsiHub = {
    Settings = {
        AutoFarmLevel = false,
        SelectWeapon = "Melee",
        TweenSpeed = 350,
        FlyHeight = 120,
        GatherMobs = true,
        GatherRange = 300,
    },
    Connections = {},
    LoopActive = true,
}
genv.PepsiHub = PepsiHub

local Rayfield
local CurrentTween

local FlightToken = 0
local Flying = false
local function CancelTween()
    Flying = false
    FlightToken = FlightToken + 1
    if CurrentTween then
        pcall(function() CurrentTween:Cancel() end)
        CurrentTween = nil
    end
end

-- Hàm dọn dẹp để chạy lại script không bị trùng
local function Cleanup()
    PepsiHub.LoopActive = false
    PepsiHub.Settings.AutoFarmLevel = false
    CancelTween()
    for _, conn in pairs(PepsiHub.Connections) do
        if typeof(conn) == "RBXScriptConnection" then
            conn:Disconnect()
        end
    end
    table.clear(PepsiHub.Connections)
    if Rayfield and Rayfield.Destroy then
        pcall(function() Rayfield:Destroy() end)
    end
end
genv.PepsiHud_Cleanup = Cleanup

-- Tải thư viện giao diện Rayfield
local Success, Result = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
end)

if not Success or not Result then
    warn("[Pepsi HUD] Không tải được thư viện Rayfield!")
    return
end
Rayfield = Result

local Window = Rayfield:CreateWindow({
    Name = "Pepsi HUD | Blox Fruits (Tối đa 2800)",
    LoadingTitle = "Pepsi HUD đang khởi động...",
    LoadingSubtitle = "bởi anh long cu to",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "PepsiHUD",
        FileName = "BloxFruitsConfig"
    },
    Discord = {
        Enabled = false,
        Invite = "",
        RememberJoins = true
    },
    KeySystem = false
})

local MainTab = Window:CreateTab("Tự Động Cày", "swords")
local SettingsTab = Window:CreateTab("Cài Đặt", "settings")

MainTab:CreateToggle({
    Name = "Bật Tự Động Cày (Cấp 1 - 2800)",
    CurrentValue = false,
    Flag = "AutoFarmToggle",
    Callback = function(Value)
        PepsiHub.Settings.AutoFarmLevel = Value
        if Value then
            Rayfield:Notify({
                Title = "Pepsi HUD",
                Content = "Đã bật Tự Động Cày!",
                Duration = 3
            })
        else
            CancelTween()
        end
    end
})

MainTab:CreateDropdown({
    Name = "Chọn Vũ Khí",
    Options = {"Melee", "Sword", "Blox Fruit", "Gun"},
    CurrentOption = {"Melee"},
    MultipleOptions = false,
    Flag = "WeaponDropdown",
    Callback = function(Option)
        -- Tùy phiên bản Rayfield, Option có thể là bảng hoặc chuỗi
        PepsiHub.Settings.SelectWeapon = (type(Option) == "table" and Option[1]) or Option or "Melee"
    end
})

MainTab:CreateToggle({
    Name = "Tự Động Gom Quái",
    CurrentValue = true,
    Flag = "GatherMobsToggle",
    Callback = function(Value)
        PepsiHub.Settings.GatherMobs = Value
    end
})

SettingsTab:CreateSlider({
    Name = "Phạm Vi Gom Quái",
    Range = {50, 500},
    Increment = 10,
    Suffix = "m",
    CurrentValue = 300,
    Flag = "GatherRangeSlider",
    Callback = function(Value)
        PepsiHub.Settings.GatherRange = Value
    end
})

SettingsTab:CreateSlider({
    Name = "Tốc Độ Bay",
    Range = {100, 500},
    Increment = 1,
    Suffix = "Tốc độ",
    CurrentValue = 350,
    Flag = "TweenSpeedSlider",
    Callback = function(Value)
        PepsiHub.Settings.TweenSpeed = Value
    end
})

SettingsTab:CreateSlider({
    Name = "Độ Cao Khi Bay Qua Đảo",
    Range = {50, 400},
    Increment = 5,
    Suffix = "m",
    CurrentValue = 120,
    Flag = "FlyHeightSlider",
    Callback = function(Value)
        PepsiHub.Settings.FlyHeight = Value
    end
})

-- Cơ sở dữ liệu nhiệm vụ (1 đến 2800)
local QuestData = {
    {Level = 1, QuestName = "BanditQuest1", MobName = "Bandit", CFrame = CFrame.new(1060, 16, 1547)},
    {Level = 10, QuestName = "JungleQuest", MobName = "Monkey", CFrame = CFrame.new(-1601, 36, 153)},
    {Level = 15, QuestName = "JungleQuest", MobName = "Gorilla", CFrame = CFrame.new(-1240, 6, -502)},
    {Level = 30, QuestName = "BuggyQuest", MobName = "Pirate", CFrame = CFrame.new(-1140, 4, 3826)},
    {Level = 40, QuestName = "BuggyQuest", MobName = "Brute", CFrame = CFrame.new(-1140, 4, 3826)},
    {Level = 60, QuestName = "DesertQuest", MobName = "Desert Bandit", CFrame = CFrame.new(896, 6, 4390)},
    {Level = 75, QuestName = "DesertQuest", MobName = "Desert Officer", CFrame = CFrame.new(896, 6, 4390)},
    {Level = 90, QuestName = "SnowQuest", MobName = "Snow Bandit", CFrame = CFrame.new(1389, 87, -1298)},
    {Level = 100, QuestName = "SnowQuest", MobName = "Snowman", CFrame = CFrame.new(1389, 87, -1298)},
    {Level = 120, QuestName = "MarineQuest", MobName = "Chief Petty Officer", CFrame = CFrame.new(-5035, 23, 4324)},
    {Level = 150, QuestName = "SkyQuest", MobName = "Sky Bandit", CFrame = CFrame.new(-4842, 718, -2622)},
    {Level = 175, QuestName = "SkyQuest", MobName = "Dark Master", CFrame = CFrame.new(-5263, 388, -2270)},
    {Level = 190, QuestName = "PrisonerQuest", MobName = "Prisoner", CFrame = CFrame.new(5308, 2, 467)},
    {Level = 210, QuestName = "PrisonerQuest", MobName = "Dangerous Prisoner", CFrame = CFrame.new(5308, 2, 467)},
    {Level = 250, QuestName = "ColosseumQuest", MobName = "Toga Warrior", CFrame = CFrame.new(-1580, 7, -2988)},
    {Level = 275, QuestName = "ColosseumQuest", MobName = "Gladiator", CFrame = CFrame.new(-1580, 7, -2988)},
    {Level = 300, QuestName = "MagmaQuest", MobName = "Military Soldier", CFrame = CFrame.new(-5315, 11, 8515)},
    {Level = 325, QuestName = "MagmaQuest", MobName = "Military Spy", CFrame = CFrame.new(-5315, 11, 8515)},
    {Level = 375, QuestName = "FishmanQuest", MobName = "Fishman Warrior", CFrame = CFrame.new(6112, 19, 1565)},
    {Level = 400, QuestName = "FishmanQuest", MobName = "Fishman Commando", CFrame = CFrame.new(6112, 19, 1565)},
    {Level = 450, QuestName = "Area1Quest", MobName = "God's Guard", CFrame = CFrame.new(-4721, 845, -1954)},
    {Level = 525, QuestName = "Area2Quest", MobName = "Shanda", CFrame = CFrame.new(-7862, 5545, -382)},
    {Level = 625, QuestName = "FountainQuest", MobName = "Galley Pirate", CFrame = CFrame.new(5247, 38, 4048)},
    {Level = 650, QuestName = "FountainQuest", MobName = "Galley Captain", CFrame = CFrame.new(5247, 38, 4048)},
    -- Second Sea (Level 700 - 1500)
    {Level = 700, QuestName = "AuraQuest", MobName = "Raider", CFrame = CFrame.new(-424, 73, 1836)},
    {Level = 725, QuestName = "AuraQuest", MobName = "Mercenary", CFrame = CFrame.new(-424, 73, 1836)},
    {Level = 775, QuestName = "IceSideQuest", MobName = "Swan Pirate", CFrame = CFrame.new(633, 73, 918)},
    {Level = 800, QuestName = "IceSideQuest", MobName = "Factory Staff", CFrame = CFrame.new(633, 73, 918)},
    {Level = 875, QuestName = "MarineLtQuest", MobName = "Marine Lieutenant", CFrame = CFrame.new(-2441, 73, -3219)},
    {Level = 900, QuestName = "MarineLtQuest", MobName = "Marine Captain", CFrame = CFrame.new(-2441, 73, -3219)},
    {Level = 950, QuestName = "HopQuest", MobName = "Zombie", CFrame = CFrame.new(-5497, 48, -795)},
    {Level = 975, QuestName = "HopQuest", MobName = "Vampire", CFrame = CFrame.new(-5497, 48, -795)},
    {Level = 1000, QuestName = "SnowMountainQuest", MobName = "Snow Trooper", CFrame = CFrame.new(280, 402, -5570)},
    {Level = 1050, QuestName = "SnowMountainQuest", MobName = "Winter Warrior", CFrame = CFrame.new(280, 402, -5570)},
    {Level = 1100, QuestName = "IceCreamQuest", MobName = "Lab Subordinate", CFrame = CFrame.new(-6061, 15, -4904)},
    {Level = 1125, QuestName = "IceCreamQuest", MobName = "Horned Gorillas", CFrame = CFrame.new(-6061, 15, -4904)},
    {Level = 1175, QuestName = "ShipQuest1", MobName = "Peeking Peeper", CFrame = CFrame.new(923, 125, 32855)},
    {Level = 1200, QuestName = "ShipQuest1", MobName = "Captain Peeper", CFrame = CFrame.new(923, 125, 32855)},
    {Level = 1250, QuestName = "ShipQuest2", MobName = "Jailer", CFrame = CFrame.new(5314, 25, 30355)},
    {Level = 1275, QuestName = "ShipQuest2", MobName = "Tiger Manager", CFrame = CFrame.new(5314, 25, 30355)},
    {Level = 1350, QuestName = "ForgottenQuest", MobName = "Fahram", CFrame = CFrame.new(-3054, 236, -10148)},
    {Level = 1400, QuestName = "ForgottenQuest", MobName = "Sea Soldier", CFrame = CFrame.new(-3054, 236, -10148)},
    -- Third Sea (Level 1500 - 2800)
    {Level = 1500, QuestName = "PiratePortQuest", MobName = "Pirate Millionaire", CFrame = CFrame.new(-290, 43, 5581)},
    {Level = 1525, QuestName = "PiratePortQuest", MobName = "Pistol Billionaire", CFrame = CFrame.new(-290, 43, 5581)},
    {Level = 1575, QuestName = "AmazonQuest", MobName = "Dragon Archer", CFrame = CFrame.new(5833, 51, -1103)},
    {Level = 1600, QuestName = "AmazonQuest", MobName = "Amazon Warrior", CFrame = CFrame.new(5833, 51, -1103)},
    {Level = 1625, QuestName = "MarineTreeIslandQuest", MobName = "Marine Commodore", CFrame = CFrame.new(2410, 73, -6535)},
    {Level = 1650, QuestName = "MarineTreeIslandQuest", MobName = "Marine Rear Admiral", CFrame = CFrame.new(2410, 73, -6535)},
    {Level = 1700, QuestName = "DeepForestIslandQuest", MobName = "Forest Pirate", CFrame = CFrame.new(-10581, 331, -8761)},
    {Level = 1750, QuestName = "DeepForestIslandQuest", MobName = "Mythological Pirate", CFrame = CFrame.new(-10581, 331, -8761)},
    {Level = 1800, QuestName = "HauntedQuest1", MobName = "Reborn Skeleton", CFrame = CFrame.new(-9517, 142, 6078)},
    {Level = 1825, QuestName = "HauntedQuest1", MobName = "Living Zombie", CFrame = CFrame.new(-9517, 142, 6078)},
    {Level = 1850, QuestName = "HauntedQuest2", MobName = "Demonic Soul", CFrame = CFrame.new(-9517, 437, 6078)},
    {Level = 1875, QuestName = "HauntedQuest2", MobName = "Possessed Mummy", CFrame = CFrame.new(-9517, 437, 6078)},
    {Level = 1900, QuestName = "NutsIslandQuest", MobName = "Peanut Scout", CFrame = CFrame.new(-2104, 38, -10194)},
    {Level = 1925, QuestName = "NutsIslandQuest", MobName = "Peanut President", CFrame = CFrame.new(-2104, 38, -10194)},
    {Level = 1950, QuestName = "IceCreamIslandQuest", MobName = "Ice Cream Chef", CFrame = CFrame.new(-820, 65, -10965)},
    {Level = 1975, QuestName = "IceCreamIslandQuest", MobName = "Ice Cream Commander", CFrame = CFrame.new(-820, 65, -10965)},
    {Level = 2000, QuestName = "CakeQuest1", MobName = "Cookie Guard", CFrame = CFrame.new(-2015, 39, -12024)},
    {Level = 2025, QuestName = "CakeQuest1", MobName = "Baking Staff", CFrame = CFrame.new(-2015, 39, -12024)},
    {Level = 2050, QuestName = "CakeQuest2", MobName = "Head Baker", CFrame = CFrame.new(-1910, 39, -12990)},
    {Level = 2075, QuestName = "CakeQuest2", MobName = "Cake Guard", CFrame = CFrame.new(-1910, 39, -12990)},
    {Level = 2100, QuestName = "CandyQuest1", MobName = "Candy Rebel", CFrame = CFrame.new(121, 20, 11776)},
    {Level = 2125, QuestName = "CandyQuest1", MobName = "Sweet Thief", CFrame = CFrame.new(121, 20, 11776)},
    {Level = 2150, QuestName = "CandyQuest2", MobName = "Candy Pirate", CFrame = CFrame.new(121, 20, 15856)},
    {Level = 2200, QuestName = "TikiQuest1", MobName = "Island Boy", CFrame = CFrame.new(-16235, 9, 442)},
    {Level = 2250, QuestName = "TikiQuest1", MobName = "Sky Raider", CFrame = CFrame.new(-16235, 9, 442)},
    {Level = 2300, QuestName = "TikiQuest2", MobName = "Bounty Hunter", CFrame = CFrame.new(-16235, 49, 1022)},
    {Level = 2400, QuestName = "TikiQuest3", MobName = "Captain Elephant", CFrame = CFrame.new(-16235, 120, 1500)},
    {Level = 2500, QuestName = "TikiQuestMax", MobName = "Tiki Boss", CFrame = CFrame.new(-16235, 200, 2000)},
    {Level = 2800, QuestName = "MaxLevelQuest", MobName = "Ultimate Guardian", CFrame = CFrame.new(-18000, 300, 3000)}
}

-- Mỗi nhiệm vụ có tối đa 2 bậc: mục đầu = bậc 1, mục thứ hai = bậc 2
do
    local seen = {}
    for _, q in ipairs(QuestData) do
        seen[q.QuestName] = (seen[q.QuestName] or 0) + 1
        q.QuestIndex = math.min(seen[q.QuestName], 2)
    end
end

local function GetCurrentQuest()
    local myLevel = 1
    pcall(function()
        myLevel = LocalPlayer.Data.Level.Value
    end)
    local best = QuestData[1]
    for _, q in ipairs(QuestData) do
        if myLevel >= q.Level then
            best = q
        end
    end
    return best
end

local function GetActiveQuest()
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    if not pGui then return nil end
    local main = pGui:FindFirstChild("Main")
    if not main then return nil end
    local quest = main:FindFirstChild("Quest")
    if quest and quest.Visible then
        local container = quest:FindFirstChild("Container")
        local title = container and container:FindFirstChild("QuestTitle")
        if title then
            return title.Text
        end
    end
    return nil
end

local function GetHRP()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health > 0 and hrp then
        return hrp, char
    end
    return nil
end

local function GetClosestMob(mobName)
    local hrp = GetHRP()
    if not hrp then return nil end
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local closest, minD = nil, math.huge
    local lowerName = string.lower(mobName)
    for _, m in ipairs(enemies:GetChildren()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        local mobHRP = m:FindFirstChild("HumanoidRootPart")
        if hum and mobHRP and hum.Health > 0 and string.find(string.lower(m.Name), lowerName, 1, true) then
            local dist = (hrp.Position - mobHRP.Position).Magnitude
            if dist < minD then
                closest, minD = m, dist
            end
        end
    end
    return closest
end

local TweenTarget
local function TweenTo(targetCFrame)
    local hrp = GetHRP()
    if not hrp then return end
    -- Đang bay tới đúng điểm đó rồi thì không tạo chuyến bay mới
    if Flying and TweenTarget and (TweenTarget.Position - targetCFrame.Position).Magnitude < 5 then
        return
    end
    if (hrp.Position - targetCFrame.Position).Magnitude < 3 then return end
    CancelTween()
    local token = FlightToken
    TweenTarget = targetCFrame
    Flying = true

    task.spawn(function()
        local speed = math.max(PepsiHub.Settings.TweenSpeed or 350, 1)
        local startPos = hrp.Position
        local endPos = targetCFrame.Position
        local horizontal = (Vector3.new(startPos.X, 0, startPos.Z) - Vector3.new(endPos.X, 0, endPos.Z)).Magnitude

        -- Đường bay: bay lên độ cao an toàn -> bay ngang -> hạ xuống điểm đến
        local points = {}
        if horizontal > 60 then
            local cruiseY = math.max(PepsiHub.Settings.FlyHeight or 120, startPos.Y, endPos.Y)
            table.insert(points, CFrame.new(startPos.X, cruiseY, startPos.Z))
            table.insert(points, CFrame.new(endPos.X, cruiseY, endPos.Z))
        end
        table.insert(points, targetCFrame)

        for _, cf in ipairs(points) do
            local h = GetHRP()
            if token ~= FlightToken or not h then break end
            local dist = (h.Position - cf.Position).Magnitude
            if dist > 1 then
                CurrentTween = TweenService:Create(
                    h,
                    TweenInfo.new(dist / speed, Enum.EasingStyle.Linear),
                    {CFrame = cf}
                )
                CurrentTween:Play()
                CurrentTween.Completed:Wait()
            end
        end
        if token == FlightToken then Flying = false end
    end)
end

local function EquipWeapon()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (char and backpack and hum) then return end
    local want = PepsiHub.Settings.SelectWeapon
    -- Đã cầm đúng loại vũ khí thì thôi
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == want then return end
    end
    for _, t in ipairs(backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == want then
            hum:EquipTool(t)
            return
        end
    end
end

local function Attack()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
    end)
end

-- Gom quái cùng loại quanh con quái chính về một chỗ để đánh một lần trúng nhiều con
local simSet = false
local function GatherMobs(mainMob, mobName)
    local mainHRP = mainMob and mainMob:FindFirstChild("HumanoidRootPart")
    local enemies = workspace:FindFirstChild("Enemies")
    if not mainHRP or not enemies then return end

    if not simSet then
        simSet = true
        pcall(function()
            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
        end)
    end

    local center = mainHRP.CFrame
    local range = PepsiHub.Settings.GatherRange or 300
    local lowerName = string.lower(mobName)

    for _, m in ipairs(enemies:GetChildren()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        local mHRP = m:FindFirstChild("HumanoidRootPart")
        if hum and mHRP and hum.Health > 0
            and string.find(string.lower(m.Name), lowerName, 1, true)
            and (m == mainMob or (mHRP.Position - center.Position).Magnitude <= range) then
            if m ~= mainMob then
                mHRP.CFrame = center
            end
            mHRP.CanCollide = false
            mHRP.AssemblyLinearVelocity = Vector3.zero
            hum.WalkSpeed = 0
        end
    end
end

-- Vòng lặp chính dùng Heartbeat có giới hạn nhịp
local lastTick = 0
table.insert(PepsiHub.Connections, RunService.Heartbeat:Connect(function()
    if not PepsiHub.LoopActive or not PepsiHub.Settings.AutoFarmLevel then return end

    local now = os.clock()
    if now - lastTick < 0.15 then return end
    lastTick = now

    pcall(function()
        local hrp = GetHRP()
        if not hrp then CancelTween() return end

        local quest = GetCurrentQuest()
        local activeTitle = GetActiveQuest()

        -- Game có thể để tiếng Việt nên không so tên nhiệm vụ bằng chữ nữa;
        -- chỉ hủy khi cấp độ đã lên mốc nhiệm vụ mới so với nhiệm vụ đã nhận
        if activeTitle and PepsiHub.LastQuest and PepsiHub.LastQuest ~= quest.QuestName then
            ReplicatedStorage.Remotes.CommF_:InvokeServer("AbandonQuest")
            PepsiHub.LastQuest = nil
            activeTitle = nil
        end

        if not activeTitle then
            -- Bay tới NPC nhiệm vụ rồi nhận nhiệm vụ
            if (hrp.Position - quest.CFrame.Position).Magnitude > 25 then
                TweenTo(quest.CFrame)
            else
                CancelTween()
                ReplicatedStorage.Remotes.CommF_:InvokeServer("StartQuest", quest.QuestName, quest.QuestIndex)
                PepsiHub.LastQuest = quest.QuestName
            end
        else
            local target = GetClosestMob(quest.MobName)
            local mobHRP = target and target:FindFirstChild("HumanoidRootPart")
            if mobHRP then
                if (hrp.Position - mobHRP.Position).Magnitude > 80 then
                    TweenTo(mobHRP.CFrame * CFrame.new(0, 10, 0))
                else
                    -- Lơ lửng phía trên quái, nhìn xuống và đánh
                    CancelTween()
                    local pos = mobHRP.Position + Vector3.new(0, 10, 0)
                    hrp.CFrame = CFrame.lookAt(pos, mobHRP.Position)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    if PepsiHub.Settings.GatherMobs then GatherMobs(target, quest.MobName) end
                    EquipWeapon()
                    Attack()
                end
            else
                -- Chưa có quái hồi sinh: quay về chỗ nhận nhiệm vụ
                TweenTo(quest.CFrame)
            end
        end
    end)
end))

Rayfield:LoadConfiguration()
Rayfield:Notify({
    Title = "Đã tải Pepsi HUD!",
    Content = "Pepsi HUD Tự Động Cày 1-2800 đã sẵn sàng!",
    Duration = 5
})

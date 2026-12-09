if typeof(getgenv) == "function" then
    local prevUnload = getgenv().__aevixUnload
    if type(prevUnload) == "function" then
        pcall(prevUnload)
    end
end

--// Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

--// Game Modules
local function safeRequire(inst)
    if not inst then
        return nil
    end
    local ok, mod = pcall(require, inst)
    if ok then
        return mod
    end
    return nil
end

local Controllers = ReplicatedStorage:WaitForChild("Controllers", 10)
local Components = ReplicatedStorage:WaitForChild("Components", 10)
local Common = Components and Components:FindFirstChild("Common")
local Shared = ReplicatedStorage:FindFirstChild("Shared")
local Classes = ReplicatedStorage:FindFirstChild("Classes")

local Participants = safeRequire(Common and Common:FindFirstChild("Participants"))
local CharacterResolver = safeRequire(Common and Common:FindFirstChild("CharacterResolver"))
local GetRayIgnore = safeRequire(Common and Common:FindFirstChild("GetRayIgnore"))
local HordeProtocol = safeRequire(Common and Common:FindFirstChild("HordeProtocol"))
local IsSurvivalMode = safeRequire(Common and Common:FindFirstChild("IsSurvivalMode"))
local GetWeaponProperties = safeRequire(Common and Common:FindFirstChild("GetWeaponProperties"))
local FlashEffect = safeRequire(Common and Common:FindFirstChild("VFXLibary") and Common.VFXLibary:FindFirstChild("FlashEffect"))
local CreateVoxelSmoke = safeRequire(Common and Common:FindFirstChild("VFXLibary") and Common.VFXLibary:FindFirstChild("CreateVoxelSmoke"))

local CameraController = safeRequire(Controllers and Controllers:FindFirstChild("CameraController"))
local CharacterController = safeRequire(Controllers and Controllers:FindFirstChild("CharacterController"))
local InventoryController = safeRequire(Controllers and Controllers:FindFirstChild("InventoryController"))
local DataController = safeRequire(Controllers and Controllers:FindFirstChild("DataController"))
local Database = ReplicatedStorage:FindFirstChild("Database")
local GameState = safeRequire(Database and Database:FindFirstChild("Components") and Database.Components:FindFirstChild("GameState"))
local StockLib = safeRequire(Database and Database:FindFirstChild("Components") and Database.Components:FindFirstChild("Libraries") and Database.Components.Libraries:FindFirstChild("Stock"))
local GameRemotes = safeRequire(Database and Database:FindFirstChild("Security") and Database.Security:FindFirstChild("Remotes"))
local InterfaceFolder = ReplicatedStorage:FindFirstChild("Interface")
local RadarMod = safeRequire(
    InterfaceFolder
    and InterfaceFolder:FindFirstChild("Screens")
    and InterfaceFolder.Screens:FindFirstChild("Gameplay")
    and InterfaceFolder.Screens.Gameplay:FindFirstChild("Middle")
    and InterfaceFolder.Screens.Gameplay.Middle:FindFirstChild("Radar")
)

local MovementV2 = ReplicatedStorage:FindFirstChild("MovementV2")
local MV2Buttons = safeRequire(MovementV2 and MovementV2:FindFirstChild("Buttons"))

local RaycastMod = safeRequire(Shared and Shared:FindFirstChild("Raycast"))
local CharacterClass = safeRequire(Classes and Classes:FindFirstChild("Character"))
local SoundClass = safeRequire(Classes and Classes:FindFirstChild("Sound"))
local WeaponComponentMod = Classes and Classes:FindFirstChild("WeaponComponent")
local ViewmodelClass = safeRequire(WeaponComponentMod and WeaponComponentMod:FindFirstChild("Classes") and WeaponComponentMod.Classes:FindFirstChild("Viewmodel"))
local WeaponMod = Components and Components:FindFirstChild("Weapon")
local BulletClass = safeRequire(WeaponMod and WeaponMod:FindFirstChild("Classes") and WeaponMod.Classes:FindFirstChild("Bullet"))

--// State & Configuration
local State = {
    Unloaded = false,
    HooksActive = true,
    MenuOpen = true,
    Minimized = false,
    MenuKey = Enum.KeyCode.RightShift,

    -- ESP
    ESPEnabled = false,
    ESPTeamCheck = true,
    ESPShowTeammates = false,
    ESPShowPVS = false,
    ESPSoundEnabled = true,
    ESPSoundTeamCheck = true,
    ESPSoundDuration = 1.6,
    ESPFOWSpawn = false,
    ESPZombies = false,
    ESPBox = true,
    ESPBoxStyle = "Corner",
    ESPName = true,
    ESPHealth = true,
    ESPDistance = true,
    ESPWeapon = true,
    ESPHeadDot = false,
    ESPTracers = false,
    ESPTracerOrigin = "Bottom",
    ESPSkeleton = false,
    ESPOffscreenArrows = false,
    ESPArrowRadius = 190,
    ESPArrowSize = 14,
    RadarReveal = false,
    ESPWallbangInfo = false,
    ESPMaxDistance = 750,
    ESPEnemyColor = Color3.fromRGB(255, 75, 75),
    ESPVisibleColor = Color3.fromRGB(115, 255, 115),
    ESPWallbangColor = Color3.fromRGB(255, 200, 60),
    ESPSoundColor = Color3.fromRGB(255, 210, 85),
    ESPTeammateColor = Color3.fromRGB(85, 175, 255),
    ESPZombieColor = Color3.fromRGB(255, 170, 50),
    ESPVisibleOverride = false,

    -- Aimbot
    AimbotEnabled = false,
    AimbotMethod = "Camera CFrame",
    AimbotKeyMode = "Hold Right Click",
    AimbotKey = Enum.KeyCode.E,
    AimbotTargetPart = "Head",
    AimbotTeamCheck = true,
    AimbotVisibleCheck = true,
    AimbotMultiPoint = true,
    AimbotBodyFallback = true,
    AimbotWallbang = false,
    AimbotWallbangMode = "Any Damage",
    AimbotTargetZombies = false,
    AimbotFOV = 160,
    AimbotShowFOV = true,
    AimbotFOVColor = Color3.fromRGB(255, 255, 255),
    AimbotSmoothness = 6,
    AimbotPrediction = false,
    AimbotPredictionScale = 0.06,

    -- Silent Aim
    SilentAimEnabled = false,
    SilentAimTargetPart = "Head",
    SilentAimTeamCheck = true,
    SilentAimVisibleCheck = true,
    SilentAimMultiPoint = true,
    SilentAimBodyFallback = true,
    SilentAimWallbang = false,
    SilentAimWallbangMode = "Any Damage",
    SilentAimTargetZombies = false,
    SilentAimFOV = 140,
    SilentAimShowFOV = false,
    SilentAimFOVColor = Color3.fromRGB(255, 110, 220),
    SilentAimHitchance = 100,

    -- Weapon Mods
    NoRecoil = false,
    NoSpread = false,
    NoJumpSpread = false,
    NoMoveSpread = false,
    NoFlash = false,
    NoSmoke = false,
    TriggerbotEnabled = false,
    TriggerWithSilent = false,
    TriggerbotKeyMode = "Always On",
    TriggerbotKey = Enum.KeyCode.X,
    TriggerbotDelayMs = 35,
    TriggerbotTeamCheck = true,
    TriggerbotWallbang = false,
    TriggerbotWallbangMode = "Lethal Only",
    TriggerbotZombies = false,

    -- Movement
    BhopEnabled = false,
    AutoStrafeEnabled = false,
    FastStopEnabled = false,
    EdgeJumpEnabled = false,
    AutoSprintEnabled = false,
    CrouchJumpAssist = false,

    -- Visuals
    FOVEnabled = false,
    CustomFOV = 90,
    KeepScopeFOV = true,
    ThirdPersonEnabled = false,
    ThirdPersonDistance = 8,
    ThirdPersonKey = Enum.KeyCode.V,

    SkyColorEnabled = false,
    SkyColor = Color3.fromRGB(115, 175, 255),
    AmbientEnabled = false,
    AmbientColor = Color3.fromRGB(165, 145, 235),
    FogEnabled = false,
    FogColor = Color3.fromRGB(185, 200, 225),
    FogEnd = 450,
    NoFog = false,
    TimeEnabled = false,
    ClockTime = 14,
    Fullbright = false,
    TintEnabled = false,
    TintColor = Color3.fromRGB(255, 235, 235),
    Saturation = 0,

    EnemyMatEnabled = false,
    EnemyMaterial = "ForceField",
    EnemyColor = Color3.fromRGB(255, 80, 80),
    EnemyChamsEnabled = false,
    EnemyChamsWall = true,
    EnemyChamsFill = Color3.fromRGB(255, 65, 65),
    EnemyChamsOutline = Color3.fromRGB(255, 255, 255),
    EnemyChamsTransp = 0.45,

    TeamMatEnabled = false,
    TeamMaterial = "ForceField",
    TeamColor = Color3.fromRGB(85, 175, 255),
    TeamChamsEnabled = false,
    TeamChamsWall = false,
    TeamChamsFill = Color3.fromRGB(70, 165, 255),
    TeamChamsOutline = Color3.fromRGB(255, 255, 255),
    TeamChamsTransp = 0.5,

    LocalMatEnabled = false,
    LocalMaterial = "ForceField",
    LocalColor = Color3.fromRGB(170, 120, 255),
    LocalChamsEnabled = false,
    LocalChamsFill = Color3.fromRGB(170, 120, 255),
    LocalChamsOutline = Color3.fromRGB(255, 255, 255),
    LocalChamsTransp = 0.45,

    ViewmodelMatEnabled = false,
    ViewmodelMaterial = "ForceField",
    ViewmodelColor = Color3.fromRGB(130, 190, 255),
    ViewmodelTransp = 0,

    -- Skin Changer (Client-Side)
    SkinChangerEnabled = false,
    SkinOwnWeaponsOnly = true,
    SkinStatTrack = true,
    SkinFloat = 0.001,
    SelectedSkinWeapon = "AK-47",
    SelectedSkinName = "Stock",
    SelectedKnife = "Default",
    SelectedKnifeSkin = "Vanilla",
    SelectedGlove = "Default",
    SelectedGloveSkin = "Taped",
    SkinOverrides = {},

    -- Menu UI
    MenuCursorEnabled = true,
}

local Runtime = {
    Connections = {},
    HookOriginals = {},
    ESPPools = {},
    ArrowPool = {},
    SoundEvents = {},
    SoundDrawPool = {},
    FOWSpawnDrawPool = {},
    FOVCircleAim = nil,
    FOVCircleSilent = nil,
    WatermarkText = nil,
    LastAirYawByChar = setmetatable({}, { __mode = "k" }),
    AirStrafeFlip = 1,
    LastTriggerShot = 0,
    TriggerHoverSince = 0,
    TriggerToggled = false,
    Window = nil,
    ScreenGui = nil,
    LastSyncedMenuOpen = nil,
    SavedMouseBehavior = nil,
    SavedMouseIconEnabled = nil,
    ModalCaptureButton = nil,
    InjectedSkinsCount = 0,
    LastPickupAt = 0,
    ThirdPersonRayParams = nil,
    VisualOrigLighting = nil,
    VisualOrigSky = nil,
    VisualOrigAtmos = nil,
    VisualOrigCC = nil,
    VisualLastSky = nil,
    VisualLastAtmos = nil,
    VisualLastCC = nil,
    VisualCreatedAtmos = nil,
    VisualCreatedCC = nil,
    VisualBackupFolder = nil,
    VisualPartBackups = {},
    VisualSABackups = {},
    VisualHighlights = {},
    VisualAppliedModels = {},
    LastVisualScanAt = 0,
    NeedRestoreFirstPerson = false,
    LastThirdPersonActive = false,
    HiddenViewmodelParts = {},
    CursorOuterRing = nil,
    CursorInnerRing = nil,
    CursorCenterOutline = nil,
    CursorCenterDot = nil,
    UIControls = {},
    AimKeybind = nil,
    TriggerKeybind = nil,
    ThirdPersonKeybind = nil,
    MenuKeybind = nil,
    ConfigName = "default",
    SelectedConfig = "default",
    LastMenuKeyStr = "RightShift",
}

--// Utility Helpers
local function addConnection(conn)
    table.insert(Runtime.Connections, conn)
    return conn
end

local function isFiniteNumber(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function isFiniteVector3(v)
    return typeof(v) == "Vector3"
        and isFiniteNumber(v.X)
        and isFiniteNumber(v.Y)
        and isFiniteNumber(v.Z)
end

local function isDeathmatch()
    return Workspace:GetAttribute("Gamemode") == "Deathmatch"
end

local function isEnemyParticipant(participant)
    if not participant or participant == LocalPlayer then
        return false
    end
    if isDeathmatch() then
        return true
    end
    local myTeam = LocalPlayer and LocalPlayer:GetAttribute("Team")
    local targetTeam = participant:GetAttribute("Team")
    if myTeam ~= nil and targetTeam ~= nil then
        return myTeam ~= targetTeam
    end
    return true
end

local function getLocalCharacterModel()
    if CharacterResolver and CharacterResolver.getLocalCharacter then
        local ok, res = pcall(CharacterResolver.getLocalCharacter)
        if ok and res then
            return res
        end
    end
    if LocalPlayer and LocalPlayer.Character then
        return LocalPlayer.Character
    end
    local chars = Workspace:FindFirstChild("Characters")
    if chars and LocalPlayer then
        return chars:FindFirstChild(LocalPlayer.Name)
    end
    return nil
end

local function getCharacterPart(model, partName)
    if not model then
        return nil
    end
    local part = model:FindFirstChild(partName)
    if part and part:IsA("BasePart") then
        return part
    end
    return nil
end

local function getRootPart(model)
    if not model then
        return nil
    end
    return getCharacterPart(model, "HumanoidRootPart")
        or model.PrimaryPart
        or getCharacterPart(model, "UpperTorso")
        or getCharacterPart(model, "Torso")
end

local function isModelAlive(model)
    if not model or not model.Parent then
        return false
    end
    if model:GetAttribute("Dead") == true then
        return false
    end
    local hp = model:GetAttribute("Health")
    if type(hp) == "number" and hp <= 0 then
        return false
    end
    return true
end

local function isModelActiveInWorld(model)
    if not model or not model:IsA("Model") or not model.Parent then
        return false
    end
    local pvs = ReplicatedStorage:FindFirstChild("_PVS_CulledCharacters")
    if pvs and (model.Parent == pvs or model:IsDescendantOf(pvs)) then
        return false
    end
    if not model:IsDescendantOf(Workspace) then
        return false
    end
    local chars = Workspace:FindFirstChild("Characters")
    if chars and not model:IsDescendantOf(chars) then
        return false
    end
    if model:GetAttribute("ClientCharacterPresentationVisible") == false then
        return false
    end
    return isModelAlive(model)
end

local function getModelHealth(model, participant)
    local hp = model and model:GetAttribute("Health")
    local maxHp = model and model:GetAttribute("MaxHealth")
    if type(hp) ~= "number" and participant then
        hp = participant:GetAttribute("Health")
    end
    if type(maxHp) ~= "number" and participant then
        maxHp = participant:GetAttribute("MaxHealth")
    end
    if type(hp) ~= "number" then
        hp = 100
    end
    if type(maxHp) ~= "number" or maxHp <= 0 then
        maxHp = 100
    end
    return math.clamp(hp, 0, maxHp), maxHp
end

--// Smoke Helper
local function clearActiveSmokes()
    if CreateVoxelSmoke and type(CreateVoxelSmoke.DestroyAll) == "function" then
        task.spawn(pcall, CreateVoxelSmoke.DestroyAll)
    end
    local debris = Workspace:FindFirstChild("Debris")
    if debris then
        for _, child in ipairs(debris:GetChildren()) do
            if string.sub(child.Name, 1, 11) == "VoxelSmoke_" then
                pcall(function()
                    for _, desc in ipairs(child:GetDescendants()) do
                        if desc:IsA("ParticleEmitter") then
                            desc.Enabled = false
                            desc:Clear()
                        end
                    end
                    child:Destroy()
                end)
            end
        end
    end
end

--// Custom Purple UI Library (aevix)
local AevixUI = {}

local Theme = {
    Background = Color3.fromRGB(18, 18, 24),
    Sidebar = Color3.fromRGB(14, 14, 19),
    Header = Color3.fromRGB(16, 16, 22),
    Element = Color3.fromRGB(26, 26, 35),
    ElementHover = Color3.fromRGB(34, 34, 46),
    Border = Color3.fromRGB(44, 42, 58),
    Accent = Color3.fromRGB(148, 86, 255),
    Danger = Color3.fromRGB(220, 75, 95),
    Text = Color3.fromRGB(242, 242, 248),
    SubText = Color3.fromRGB(150, 148, 168),
}

local FULL_SIZE = UDim2.new(0, 580, 0, 380)
local FULL_POS = UDim2.new(0.5, -290, 0.5, -190)
local MIN_SIZE = UDim2.new(0, 220, 0, 36)

local function makeCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 6)
    c.Parent = parent
    return c
end

local function makeStroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function getGuiParent()
    if typeof(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and typeof(res) == "Instance" then
            return res
        end
    end
    local coreOk, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if coreOk and coreGui then
        local testFrame = Instance.new("Frame")
        local canParent = pcall(function()
            testFrame.Parent = coreGui
        end)
        testFrame:Destroy()
        if canParent then
            return coreGui
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

function AevixUI:CreateWindow(options)
    options = options or {}
    local titleText = options.Title or "aevix"
    local guiParent = getGuiParent()

    local old = guiParent:FindFirstChild("aevix_UI")
    if old then
        old:Destroy()
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "aevix_UI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.DisplayOrder = 100
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = guiParent
    Runtime.ScreenGui = screenGui

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = FULL_SIZE
    main.Position = FULL_POS
    main.BackgroundColor3 = Theme.Background
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.Visible = true
    main.ZIndex = 2
    main.Parent = screenGui
    makeCorner(main, 8)
    makeStroke(main, Theme.Border, 1)

    -- Header Bar
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 42)
    header.Position = UDim2.new(0, 0, 0, 0)
    header.BackgroundColor3 = Theme.Header
    header.BorderSizePixel = 0
    header.Visible = true
    header.ZIndex = 3
    header.Parent = main

    local headerDivider = Instance.new("Frame")
    headerDivider.Size = UDim2.new(1, 0, 0, 1)
    headerDivider.Position = UDim2.new(0, 0, 1, -1)
    headerDivider.BackgroundColor3 = Theme.Border
    headerDivider.BorderSizePixel = 0
    headerDivider.ZIndex = 4
    headerDivider.Parent = header

    -- Title in Top Right
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "BrandTitle"
    titleLabel.Size = UDim2.new(0, 180, 1, 0)
    titleLabel.Position = UDim2.new(1, -196, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = titleText
    titleLabel.TextColor3 = Theme.Accent
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 18
    titleLabel.TextXAlignment = Enum.TextXAlignment.Right
    titleLabel.ZIndex = 4
    titleLabel.Parent = header

    -- Draggable Window
    local dragging, dragStart, startPos
    addConnection(header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end))
    addConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
    addConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))

    -- Left Sidebar
    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.new(0, 145, 1, -42)
    sidebar.Position = UDim2.new(0, 0, 0, 42)
    sidebar.BackgroundColor3 = Theme.Sidebar
    sidebar.BorderSizePixel = 0
    sidebar.AutomaticSize = Enum.AutomaticSize.None
    sidebar.ClipsDescendants = true
    sidebar.Visible = true
    sidebar.ZIndex = 3
    sidebar.Parent = main

    local sideDivider = Instance.new("Frame")
    sideDivider.Size = UDim2.new(0, 1, 1, 0)
    sideDivider.Position = UDim2.new(1, -1, 0, 0)
    sideDivider.BackgroundColor3 = Theme.Border
    sideDivider.BorderSizePixel = 0
    sideDivider.ZIndex = 5
    sideDivider.Parent = sidebar

    local tabListLayout = Instance.new("UIListLayout")
    tabListLayout.Padding = UDim.new(0, 4)
    tabListLayout.FillDirection = Enum.FillDirection.Vertical
    tabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tabListLayout.Parent = sidebar

    local sidePad = Instance.new("UIPadding")
    sidePad.PaddingTop = UDim.new(0, 8)
    sidePad.PaddingBottom = UDim.new(0, 8)
    sidePad.PaddingLeft = UDim.new(0, 8)
    sidePad.PaddingRight = UDim.new(0, 9)
    sidePad.Parent = sidebar

    -- Main Content Area
    local contentArea = Instance.new("Frame")
    contentArea.Name = "ContentArea"
    contentArea.Size = UDim2.new(1, -145, 1, -42)
    contentArea.Position = UDim2.new(0, 145, 0, 42)
    contentArea.BackgroundTransparency = 1
    contentArea.ClipsDescendants = true
    contentArea.Visible = true
    contentArea.ZIndex = 3
    contentArea.Parent = main

    -- Bottom-Right Minimize Button
    local minimizeBtn = Instance.new("TextButton")
    minimizeBtn.Name = "MinimizeButton"
    minimizeBtn.Size = UDim2.new(0, 26, 0, 22)
    minimizeBtn.Position = UDim2.new(1, -32, 1, -28)
    minimizeBtn.BackgroundColor3 = Theme.Element
    minimizeBtn.Text = "—"
    minimizeBtn.TextColor3 = Theme.Text
    minimizeBtn.Font = Enum.Font.GothamBold
    minimizeBtn.TextSize = 13
    minimizeBtn.AutoButtonColor = false
    minimizeBtn.ZIndex = 12
    minimizeBtn.Parent = main
    makeCorner(minimizeBtn, 5)
    makeStroke(minimizeBtn, Theme.Border, 1)

    local function applyMinimizedState(minimized)
        State.Minimized = minimized
        if minimized then
            sidebar.Visible = false
            contentArea.Visible = false
            header.Size = UDim2.new(1, 0, 1, 0)
            headerDivider.Visible = false
            titleLabel.Size = UDim2.new(1, -50, 1, 0)
            titleLabel.Position = UDim2.new(0, 12, 0, 0)
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            minimizeBtn.Text = "+"
            minimizeBtn.Size = UDim2.new(0, 26, 0, 22)
            minimizeBtn.Position = UDim2.new(1, -32, 0.5, -11)
            main.Size = MIN_SIZE
        else
            main.Size = FULL_SIZE
            header.Size = UDim2.new(1, 0, 0, 42)
            headerDivider.Visible = true
            titleLabel.Size = UDim2.new(0, 180, 1, 0)
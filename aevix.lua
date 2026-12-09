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

function AevixUI:CreateWindow(options)
    options = options or {}
    local titleText = options.Title or "aevix"
    local toggleKey = options.ToggleKey or State.MenuKey

    local guiParent = (typeof(gethui) == "function" and gethui())
        or game:GetService("CoreGui")
        or LocalPlayer:WaitForChild("PlayerGui")

    local old = guiParent:FindFirstChild("aevix_UI")
    if old then
        old:Destroy()
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "aevix_UI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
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
    header.ZIndex = 2
    header.Parent = main

    local headerDivider = Instance.new("Frame")
    headerDivider.Size = UDim2.new(1, 0, 0, 1)
    headerDivider.Position = UDim2.new(0, 0, 1, -1)
    headerDivider.BackgroundColor3 = Theme.Border
    headerDivider.BorderSizePixel = 0
    headerDivider.ZIndex = 3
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
    titleLabel.ZIndex = 3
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

    -- Left Sidebar (Tabs aligned neatly inside left panel)
    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.new(0, 145, 1, -42)
    sidebar.Position = UDim2.new(0, 0, 0, 42)
    sidebar.BackgroundColor3 = Theme.Sidebar
    sidebar.BorderSizePixel = 0
    sidebar.ClipsDescendants = true
    sidebar.ZIndex = 2
    sidebar.Parent = main

    local sideDivider = Instance.new("Frame")
    sideDivider.Size = UDim2.new(0, 1, 1, 0)
    sideDivider.Position = UDim2.new(1, -1, 0, 0)
    sideDivider.BackgroundColor3 = Theme.Border
    sideDivider.BorderSizePixel = 0
    sideDivider.ZIndex = 3
    sideDivider.Parent = sidebar

    local tabListLayout = Instance.new("UIListLayout")
    tabListLayout.Padding = UDim.new(0, 4)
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
    contentArea.ZIndex = 2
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
    minimizeBtn.ZIndex = 10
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
            TweenService:Create(main, TweenInfo.new(0.16), { Size = MIN_SIZE }):Play()
        else
            TweenService:Create(main, TweenInfo.new(0.16), { Size = FULL_SIZE }):Play()
            header.Size = UDim2.new(1, 0, 0, 42)
            headerDivider.Visible = true
            titleLabel.Size = UDim2.new(0, 180, 1, 0)
            titleLabel.Position = UDim2.new(1, -196, 0, 0)
            titleLabel.TextXAlignment = Enum.TextXAlignment.Right
            minimizeBtn.Text = "—"
            minimizeBtn.Size = UDim2.new(0, 26, 0, 22)
            minimizeBtn.Position = UDim2.new(1, -32, 1, -28)
            sidebar.Visible = true
            contentArea.Visible = true
        end
    end

    minimizeBtn.MouseButton1Click:Connect(function()
        applyMinimizedState(not State.Minimized)
    end)

    -- Toggle Keybind
    addConnection(UserInputService.InputBegan:Connect(function(input, gp)
        if not gp and input.KeyCode == State.MenuKey then
            State.MenuOpen = not State.MenuOpen
            main.Visible = State.MenuOpen
        end
    end))

    local WindowObj = {
        Tabs = {},
        ActiveTab = nil,
        ScreenGui = screenGui,
        MainFrame = main,
        SetMinimized = applyMinimizedState,
        ResetPosition = function()
            main.Position = FULL_POS
            if State.Minimized then
                applyMinimizedState(false)
            else
                main.Size = FULL_SIZE
            end
        end,
        SetVisible = function(vis)
            State.MenuOpen = not not vis
            main.Visible = State.MenuOpen
        end,
    }

    function WindowObj:AddTab(tabName)
        local tabBtn = Instance.new("TextButton")
        tabBtn.Name = tabName .. "_Tab"
        tabBtn.Size = UDim2.new(1, 0, 0, 32)
        tabBtn.BackgroundColor3 = Theme.Element
        tabBtn.BackgroundTransparency = 1
        tabBtn.Text = "   " .. tabName
        tabBtn.TextColor3 = Theme.SubText
        tabBtn.Font = Enum.Font.GothamMedium
        tabBtn.TextSize = 13
        tabBtn.TextXAlignment = Enum.TextXAlignment.Left
        tabBtn.AutoButtonColor = false
        tabBtn.ZIndex = 3
        tabBtn.Parent = sidebar
        makeCorner(tabBtn, 6)

        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.new(0, 3, 0, 18)
        indicator.Position = UDim2.new(0, 0, 0.5, -9)
        indicator.BackgroundColor3 = Theme.Accent
        indicator.BorderSizePixel = 0
        indicator.Visible = false
        indicator.ZIndex = 4
        indicator.Parent = tabBtn
        makeCorner(indicator, 2)

        local page = Instance.new("ScrollingFrame")
        page.Name = tabName .. "_Page"
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = Theme.Accent
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.ZIndex = 3
        page.Parent = contentArea

        local pageLayout = Instance.new("UIListLayout")
        pageLayout.Padding = UDim.new(0, 8)
        pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
        pageLayout.Parent = page

        local pagePad = Instance.new("UIPadding")
        pagePad.PaddingTop = UDim.new(0, 12)
        pagePad.PaddingBottom = UDim.new(0, 42)
        pagePad.PaddingLeft = UDim.new(0, 14)
        pagePad.PaddingRight = UDim.new(0, 14)
        pagePad.Parent = page

        local tabData = {
            Button = tabBtn,
            Indicator = indicator,
            Page = page,
        }

        local function selectTab()
            for _, t in ipairs(WindowObj.Tabs) do
                t.Page.Visible = false
                t.Indicator.Visible = false
                t.Button.BackgroundTransparency = 1
                t.Button.TextColor3 = Theme.SubText
            end
            page.Visible = true
            indicator.Visible = true
            tabBtn.BackgroundTransparency = 0
            tabBtn.TextColor3 = Theme.Text
            WindowObj.ActiveTab = tabData
        end

        tabBtn.MouseButton1Click:Connect(selectTab)
        table.insert(WindowObj.Tabs, tabData)
        if #WindowObj.Tabs == 1 then
            selectTab()
        end

        local TabAPI = {}

        function TabAPI:AddSection(sectionTitle)
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 20)
            lbl.BackgroundTransparency = 1
            lbl.Text = string.upper(sectionTitle)
            lbl.TextColor3 = Theme.Accent
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 11
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = page
        end

        function TabAPI:AddButton(label, callback, isDanger)
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 34)
            btn.BackgroundColor3 = isDanger and Theme.Danger or Theme.Element
            btn.BackgroundTransparency = isDanger and 0.15 or 0
            btn.BorderSizePixel = 0
            btn.Text = label
            btn.TextColor3 = Theme.Text
            btn.Font = Enum.Font.GothamMedium
            btn.TextSize = 13
            btn.AutoButtonColor = false
            btn.Parent = page
            makeCorner(btn, 6)
            if isDanger then
                makeStroke(btn, Theme.Danger, 1)
            end

            btn.MouseButton1Click:Connect(function()
                if callback then
                    callback()
                end
            end)
        end

        function TabAPI:AddToggle(label, default, callback)
            local state = default or false

            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 34)
            row.BackgroundColor3 = Theme.Element
            row.BorderSizePixel = 0
            row.Parent = page
            makeCorner(row, 6)

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -60, 1, 0)
            lbl.Position = UDim2.new(0, 12, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = label
            lbl.TextColor3 = Theme.Text
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 13
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = row

            local switchBg = Instance.new("TextButton")
            switchBg.Size = UDim2.new(0, 36, 0, 18)
            switchBg.Position = UDim2.new(1, -48, 0.5, -9)
            switchBg.BackgroundColor3 = state and Theme.Accent or Theme.Border
            switchBg.Text = ""
            switchBg.AutoButtonColor = false
            switchBg.Parent = row
            makeCorner(switchBg, 9)

            local knob = Instance.new("Frame")
            knob.Size = UDim2.new(0, 14, 0, 14)
            knob.Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
            knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            knob.BorderSizePixel = 0
            knob.Parent = switchBg
            makeCorner(knob, 7)

            switchBg.MouseButton1Click:Connect(function()
                state = not state
                TweenService:Create(switchBg, TweenInfo.new(0.15), {
                    BackgroundColor3 = state and Theme.Accent or Theme.Border,
                }):Play()
                TweenService:Create(knob, TweenInfo.new(0.15), {
                    Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                }):Play()
                if callback then
                    callback(state)
                end
            end)
        end

        function TabAPI:AddSlider(label, minVal, maxVal, defaultVal, callback)
            local value = math.clamp(defaultVal or minVal, minVal, maxVal)

            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 46)
            row.BackgroundColor3 = Theme.Element
            row.BorderSizePixel = 0
            row.Parent = page
            makeCorner(row, 6)

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -24, 0, 22)
            lbl.Position = UDim2.new(0, 12, 0, 4)
            lbl.BackgroundTransparency = 1
            lbl.Text = label .. ": " .. tostring(value)
            lbl.TextColor3 = Theme.Text
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 13
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = row

            local track = Instance.new("TextButton")
            track.Size = UDim2.new(1, -24, 0, 6)
            track.Position = UDim2.new(0, 12, 0, 31)
            track.BackgroundColor3 = Theme.Border
            track.Text = ""
            track.AutoButtonColor = false
            track.Parent = row
            makeCorner(track, 3)

            local fill = Instance.new("Frame")
            local initAlpha = (value - minVal) / math.max(0.001, maxVal - minVal)
            fill.Size = UDim2.new(initAlpha, 0, 1, 0)
            fill.BackgroundColor3 = Theme.Accent
            fill.BorderSizePixel = 0
            fill.Parent = track
            makeCorner(fill, 3)

            local sliding = false
            local function updateFromX(x)
                local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                value = math.floor((minVal + (maxVal - minVal) * alpha) * 10 + 0.5) / 10
                fill.Size = UDim2.new(alpha, 0, 1, 0)
                lbl.Text = label .. ": " .. tostring(value)
                if callback then
                    callback(value)
                end
            end

            addConnection(track.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    sliding = true
                    updateFromX(input.Position.X)
                end
            end))
            addConnection(UserInputService.InputChanged:Connect(function(input)
                if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
                    updateFromX(input.Position.X)
                end
            end))
            addConnection(UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    sliding = false
                end
            end))
        end

        function TabAPI:AddDropdown(label, optionsList, defaultVal, callback)
            local idx = 1
            for i, opt in ipairs(optionsList) do
                if opt == defaultVal then
                    idx = i
                    break
                end
            end

            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 34)
            btn.BackgroundColor3 = Theme.Element
            btn.BorderSizePixel = 0
            btn.Text = ""
            btn.AutoButtonColor = false
            btn.Parent = page
            makeCorner(btn, 6)

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(0.55, 0, 1, 0)
            lbl.Position = UDim2.new(0, 12, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = label
            lbl.TextColor3 = Theme.Text
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 13
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = btn

            local valLbl = Instance.new("TextLabel")
            valLbl.Size = UDim2.new(0.42, -12, 1, 0)
            valLbl.Position = UDim2.new(0.58, 0, 0, 0)
            valLbl.BackgroundTransparency = 1
            valLbl.Text = tostring(optionsList[idx])
            valLbl.TextColor3 = Theme.Accent
            valLbl.Font = Enum.Font.GothamMedium
            valLbl.TextSize = 13
            valLbl.TextXAlignment = Enum.TextXAlignment.Right
            valLbl.Parent = btn

            btn.MouseButton1Click:Connect(function()
                idx = (idx % #optionsList) + 1
                local selected = optionsList[idx]
                valLbl.Text = tostring(selected)
                if callback then
                    callback(selected)
                end
            end)
        end

        return TabAPI
    end

    function WindowObj:Destroy()
        if screenGui and screenGui.Parent then
            screenGui:Destroy()
        end
    end

    return WindowObj
end

--// Unload Cleanup
local function unloadAevix()
    State.Unloaded = true
    State.HooksActive = false
    for _, conn in ipairs(Runtime.Connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(Runtime.Connections)
    if Runtime.Window then
        pcall(function()
            Runtime.Window:Destroy()
        end)
        Runtime.Window = nil
    end
    if typeof(getgenv) == "function" and getgenv().__aevixUnload == unloadAevix then
        getgenv().__aevixUnload = nil
    end
end

if typeof(getgenv) == "function" then
    getgenv().__aevixUnload = unloadAevix
end

--// Initialize aevix UI & Bind Controls
local Window = AevixUI:CreateWindow({
    Title = "aevix",
    ToggleKey = State.MenuKey,
})
Runtime.Window = Window

local CombatTab = Window:AddTab("Combat")
CombatTab:AddSection("Aimbot")
CombatTab:AddToggle("Aimbot Enabled", State.AimbotEnabled, function(v) State.AimbotEnabled = v end)
CombatTab:AddDropdown("Aimbot Method", { "Camera CFrame", "Mouse (mousemoverel)" }, State.AimbotMethod, function(v) State.AimbotMethod = v end)
CombatTab:AddDropdown("Target Part", { "Head", "UpperTorso", "HumanoidRootPart", "Closest" }, State.AimbotTargetPart, function(v) State.AimbotTargetPart = v end)
CombatTab:AddToggle("Team Check", State.AimbotTeamCheck, function(v) State.AimbotTeamCheck = v end)
CombatTab:AddToggle("Visible Check", State.AimbotVisibleCheck, function(v) State.AimbotVisibleCheck = v end)
CombatTab:AddToggle("Wallbang", State.AimbotWallbang, function(v) State.AimbotWallbang = v end)
CombatTab:AddSlider("Aimbot FOV", 20, 400, State.AimbotFOV, function(v) State.AimbotFOV = v end)
CombatTab:AddSlider("Smoothness", 1, 20, State.AimbotSmoothness, function(v) State.AimbotSmoothness = v end)

CombatTab:AddSection("Silent Aim & Trigger")
CombatTab:AddToggle("Silent Aim", State.SilentAimEnabled, function(v) State.SilentAimEnabled = v end)
CombatTab:AddSlider("Silent FOV", 20, 400, State.SilentAimFOV, function(v) State.SilentAimFOV = v end)
CombatTab:AddSlider("Hitchance %", 1, 100, State.SilentAimHitchance, function(v) State.SilentAimHitchance = v end)
CombatTab:AddToggle("Triggerbot", State.TriggerbotEnabled, function(v) State.TriggerbotEnabled = v end)
CombatTab:AddSlider("Trigger Delay (ms)", 0, 250, State.TriggerbotDelayMs, function(v) State.TriggerbotDelayMs = v end)

local VisualsTab = Window:AddTab("Visuals")
VisualsTab:AddSection("ESP")
VisualsTab:AddToggle("ESP Enabled", State.ESPEnabled, function(v) State.ESPEnabled = v end)
VisualsTab:AddToggle("Box ESP", State.ESPBox, function(v) State.ESPBox = v end)
VisualsTab:AddDropdown("Box Style", { "Corner", "Full" }, State.ESPBoxStyle, function(v) State.ESPBoxStyle = v end)
VisualsTab:AddToggle("Show Name", State.ESPName, function(v) State.ESPName = v end)
VisualsTab:AddToggle("Show Health", State.ESPHealth, function(v) State.ESPHealth = v end)
VisualsTab:AddToggle("Show Distance", State.ESPDistance, function(v) State.ESPDistance = v end)
VisualsTab:AddToggle("Show Weapon", State.ESPWeapon, function(v) State.ESPWeapon = v end)
VisualsTab:AddToggle("Skeleton ESP", State.ESPSkeleton, function(v) State.ESPSkeleton = v end)
VisualsTab:AddToggle("Tracers", State.ESPTracers, function(v) State.ESPTracers = v end)
VisualsTab:AddSlider("Max Distance", 100, 1500, State.ESPMaxDistance, function(v) State.ESPMaxDistance = v end)

VisualsTab:AddSection("Chams & Camera")
VisualsTab:AddToggle("Enemy Chams", State.EnemyChamsEnabled, function(v) State.EnemyChamsEnabled = v end)
VisualsTab:AddToggle("Team Chams", State.TeamChamsEnabled, function(v) State.TeamChamsEnabled = v end)
VisualsTab:AddToggle("Custom FOV", State.FOVEnabled, function(v) State.FOVEnabled = v end)
VisualsTab:AddSlider("FOV Value", 60, 120, State.CustomFOV, function(v) State.CustomFOV = v end)
VisualsTab:AddToggle("Third Person", State.ThirdPersonEnabled, function(v) State.ThirdPersonEnabled = v end)

local MovementTab = Window:AddTab("Movement")
MovementTab:AddSection("Movement Assists")
MovementTab:AddToggle("Bhop", State.BhopEnabled, function(v) State.BhopEnabled = v end)
MovementTab:AddToggle("Auto Strafe", State.AutoStrafeEnabled, function(v) State.AutoStrafeEnabled = v end)
MovementTab:AddToggle("Fast Stop", State.FastStopEnabled, function(v) State.FastStopEnabled = v end)
MovementTab:AddToggle("Edge Jump", State.EdgeJumpEnabled, function(v) State.EdgeJumpEnabled = v end)
MovementTab:AddToggle("Auto Sprint", State.AutoSprintEnabled, function(v) State.AutoSprintEnabled = v end)

local MiscTab = Window:AddTab("Misc")
MiscTab:AddSection("Weapon & World")
MiscTab:AddToggle("No Recoil", State.NoRecoil, function(v) State.NoRecoil = v end)
MiscTab:AddToggle("No Spread", State.NoSpread, function(v) State.NoSpread = v end)
MiscTab:AddToggle("No Jump Spread", State.NoJumpSpread, function(v) State.NoJumpSpread = v end)
MiscTab:AddToggle("No Move Spread", State.NoMoveSpread, function(v) State.NoMoveSpread = v end)
MiscTab:AddToggle("No Flash", State.NoFlash, function(v) State.NoFlash = v end)
MiscTab:AddToggle("No Smoke", State.NoSmoke, function(v)
    State.NoSmoke = v
    if v then
        clearActiveSmokes()
    end
end)
MiscTab:AddToggle("Fullbright", State.Fullbright, function(v) State.Fullbright = v end)

local SettingsTab = Window:AddTab("Settings")
SettingsTab:AddSection("Menu & Window")
SettingsTab:AddToggle("Menu Cursor", State.MenuCursorEnabled, function(v) State.MenuCursorEnabled = v end)
SettingsTab:AddDropdown("Toggle Key", { "RightShift", "Insert", "F8", "Home" }, "RightShift", function(selected)
    local map = {
        RightShift = Enum.KeyCode.RightShift,
        Insert = Enum.KeyCode.Insert,
        F8 = Enum.KeyCode.F8,
        Home = Enum.KeyCode.Home,
    }
    if map[selected] then
        State.MenuKey = map[selected]
    end
end)
SettingsTab:AddButton("Reset Window Position", function()
    Window.ResetPosition()
end)

SettingsTab:AddSection("Cleanup & Script")
SettingsTab:AddButton("Clear Active Smokes", function()
    clearActiveSmokes()
end)
SettingsTab:AddButton("Reset Visual Toggles", function()
    State.ESPEnabled = false
    State.EnemyChamsEnabled = false
    State.TeamChamsEnabled = false
    State.FOVEnabled = false
    State.ThirdPersonEnabled = false
    State.Fullbright = false
    State.NoSmoke = false
end)
SettingsTab:AddButton("Unload Script", function()
    unloadAevix()
end, true)
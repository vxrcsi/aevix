local function safeTypeof(v)
    if type(typeof) == "function" then
        local ok, t = pcall(typeof, v)
        if ok and type(t) == "string" then
            return t
        end
    end
    return type(v)
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
    return pcall(fn, ...)
end

local okPrev, envPrev = pcall(function()
    if type(getgenv) == "function" then
        return getgenv()
    end
    return nil
end)
if okPrev and type(envPrev) == "table" then
    local prevUnload = envPrev.__aevixUnload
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
local Lighting = game:GetService("Lighting")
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

local function safeWaitChild(parent, name, timeout)
    if not parent then
        return nil
    end
    local found = parent:FindFirstChild(name)
    if found then
        return found
    end
    if type(parent.WaitForChild) == "function" then
        local ok, res = pcall(parent.WaitForChild, parent, name, timeout or 5)
        if ok then
            return res
        end
    end
    return nil
end

local Controllers = safeWaitChild(ReplicatedStorage, "Controllers", 10)
local Components = safeWaitChild(ReplicatedStorage, "Components", 10)
local Common = Components and Components:FindFirstChild("Common")
local Shared = ReplicatedStorage:FindFirstChild("Shared")
local Classes = ReplicatedStorage:FindFirstChild("Classes")

local Participants = safeRequire(Common and Common:FindFirstChild("Participants"))
local CharacterResolver = safeRequire(Common and Common:FindFirstChild("CharacterResolver"))
local GetRayIgnore = safeRequire(Common and Common:FindFirstChild("GetRayIgnore"))
local HordeProtocol = safeRequire(Common and Common:FindFirstChild("HordeProtocol"))
local GetWeaponProperties = safeRequire(Common and Common:FindFirstChild("GetWeaponProperties"))
local FlashEffect = safeRequire(Common and Common:FindFirstChild("VFXLibary") and Common.VFXLibary:FindFirstChild("FlashEffect"))
local CreateVoxelSmoke = safeRequire(Common and Common:FindFirstChild("VFXLibary") and Common.VFXLibary:FindFirstChild("CreateVoxelSmoke"))

local CameraController = safeRequire(Controllers and Controllers:FindFirstChild("CameraController"))
local CharacterController = safeRequire(Controllers and Controllers:FindFirstChild("CharacterController"))
local InventoryController = safeRequire(Controllers and Controllers:FindFirstChild("InventoryController"))
local Database = ReplicatedStorage:FindFirstChild("Database")
local GameState = safeRequire(Database and Database:FindFirstChild("Components") and Database.Components:FindFirstChild("GameState"))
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
    SilentAimShowFOV = true,
    SilentAimFOVColor = Color3.fromRGB(255, 110, 220),
    SilentAimHitchance = 100,

    -- Weapon Mods
    NoRecoil = false,
    NoSpread = false,
    NoJumpSpread = true,
    NoMoveSpread = true,
    InstantReload = false,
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

    -- Hands & Weapon Chams
    HandsChamsEnabled = false,
    HandsChamsMaterial = "ForceField",
    HandsChamsColor = Color3.fromRGB(148, 86, 255),
    HandsChamsTransp = 0.15,

    WeaponChamsEnabled = false,
    WeaponChamsMaterial = "ForceField",
    WeaponChamsColor = Color3.fromRGB(110, 200, 255),
    WeaponChamsTransp = 0.15,

    ViewmodelMatEnabled = false,
    ViewmodelMaterial = "ForceField",
    ViewmodelColor = Color3.fromRGB(130, 190, 255),
    ViewmodelTransp = 0,

    -- Skinchanger
    SkinEnabled = false,
    SkinWeapon = "All",
    SkinWear = "Factory New",
    SkinPreset = "Obsidian Pulse",
    SkinAssetId = "",
    SkinMaterial = "SmoothPlastic",
    SkinTint = Color3.fromRGB(148, 86, 255),
    SkinReflectance = 0.15,
    SkinTransparency = 0,
    SkinOverrideFinish = false,
    SkinApplyViewmodel = true,
    SkinApplyCharacter = true,
    SkinSyncGloves = true,

    -- Menu UI
    MenuCursorEnabled = true,

    -- Debug
    DebugLogToggles = true,
    DebugLogAim = true,
    DebugLogKills = true,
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
    LastAirYawByChar = setmetatable({}, { __mode = "k" }),
    AirStrafeFlip = 1,
    LastTriggerShot = 0,
    TriggerHoverSince = 0,
    TriggerToggled = false,
    Window = nil,
    ScreenGui = nil,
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
    SkinPartBackups = {},
    SkinTextureBackups = {},
    SkinSurfaceBackups = {},
    SkinCreatedDecals = {},
    SkinCreatedSurfaces = {},
    SkinAppliedModels = {},
    LastSkinScanAt = 0,
    CursorOuterRing = nil,
    CursorInnerRing = nil,
    CursorCenterOutline = nil,
    CursorCenterDot = nil,
    CloseActiveDropdown = nil,
    DebugLogs = {},
    DebugLogLabel = nil,
    DebugDirty = false,
    LastAimLockSig = "",
    LastAimLockAt = 0,
    LastSilentLockSig = "",
    LastSilentLockAt = 0,
    EntityKillState = {},
    RecentAimTarget = nil,
    RecentAimTargetAt = 0,
    ReloadHookedAnimators = setmetatable({}, { __mode = "k" }),
}

local function refreshDebugBox()
    Runtime.DebugDirty = true
    task.defer(function()
        if State.Unloaded or not Runtime.DebugDirty then
            return
        end
        Runtime.DebugDirty = false
        pcall(function()
            local lbl = Runtime.DebugLogLabel
            if lbl and lbl.Parent then
                lbl.Text = table.concat(Runtime.DebugLogs, "\n")
            end
        end)
    end)
end

local function pushDebugLog(category, message)
    if State.Unloaded then
        return
    end
    local okStamp, stamp = pcall(os.date, "%H:%M:%S")
    if not okStamp then
        stamp = "00:00:00"
    end
    local line = string.format("[%s][%s] %s", tostring(stamp), tostring(category), tostring(message))
    table.insert(Runtime.DebugLogs, line)
    if #Runtime.DebugLogs > 350 then
        table.remove(Runtime.DebugLogs, 1)
    end
    refreshDebugBox()
end

local function logToggle(name, enabled)
    if State.DebugLogToggles then
        pushDebugLog("TOGGLE", string.format("%s -> %s", tostring(name), enabled and "ON" or "OFF"))
    end
end

local function logAimAction(kind, targetName, partName, modeInfo, dist)
    if not State.DebugLogAim then
        return
    end
    local sig = string.format("%s|%s|%s|%s", tostring(kind), tostring(targetName), tostring(partName), tostring(modeInfo))
    local now = os.clock()
    if sig == Runtime.LastAimLockSig and (now - Runtime.LastAimLockAt) < 1.0 then
        return
    end
    Runtime.LastAimLockSig = sig
    Runtime.LastAimLockAt = now
    pushDebugLog(
        kind,
        string.format(
            "Detected & active on %s (Part: %s, Mode: %s, Dist: %.1fm)",
            tostring(targetName),
            tostring(partName),
            tostring(modeInfo),
            tonumber(dist) or 0
        )
    )
end

local function logSilentAction(targetName, partName, dist)
    if not State.DebugLogAim then
        return
    end
    local sig = string.format("%s|%s", tostring(targetName), tostring(partName))
    local now = os.clock()
    if sig == Runtime.LastSilentLockSig and (now - Runtime.LastSilentLockAt) < 1.0 then
        return
    end
    Runtime.LastSilentLockSig = sig
    Runtime.LastSilentLockAt = now
    pushDebugLog(
        "SILENT",
        string.format(
            "Player detected & shot redirected -> %s (Part: %s, Dist: %.1fm)",
            tostring(targetName),
            tostring(partName),
            tonumber(dist) or 0
        )
    )
end

local function addConnection(conn)
    if conn then
        table.insert(Runtime.Connections, conn)
    end
    return conn
end

local function isFiniteNumber(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function isFiniteVector3(v)
    return safeTypeof(v) == "Vector3"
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
    if CharacterResolver and type(CharacterResolver.getLocalCharacter) == "function" then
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

local function isLocalMovingOrJumping(bulletSelf)
    if bulletSelf and bulletSelf.isInAir then
        return true, true
    end
    local lc = getLocalCharacterModel()
    local root = lc and getRootPart(lc)
    if root then
        local vel = root.AssemblyLinearVelocity
        if isFiniteVector3(vel) then
            local airborne = math.abs(vel.Y) > 1.5
            local moving = Vector2.new(vel.X, vel.Z).Magnitude > 1.2
            return moving, airborne
        end
    end
    local hum = lc and lc:FindFirstChildOfClass("Humanoid")
    if hum then
        local airborne = hum.FloorMaterial == Enum.Material.Air or hum:GetState() == Enum.HumanoidStateType.Freefall or hum:GetState() == Enum.HumanoidStateType.Jumping
        local moving = hum.MoveDirection.Magnitude > 0.05
        return moving, airborne
    end
    return false, false
end

local function isModelAlive(model, participant)
    if not model or not model.Parent then
        return false
    end
    if model:GetAttribute("Dead") == true then
        return false
    end
    if participant and participant:GetAttribute("Dead") == true then
        return false
    end
    local hp = model:GetAttribute("Health")
    if type(hp) == "number" and hp <= 0 then
        return false
    end
    if participant then
        local pHp = participant:GetAttribute("Health")
        if type(pHp) == "number" and pHp <= 0 then
            return false
        end
        if Participants and type(Participants.IsAlive) == "function" then
            local ok, alive = pcall(Participants.IsAlive, participant)
            if ok and alive == false then
                return false
            end
        end
    end
    return true
end

local function isModelActiveInWorld(model, participant)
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
    return isModelAlive(model, participant)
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

local function getEquippedWeaponLabel(model, participant)
    local attrs = { "EquippedWeapon", "CurrentWeapon", "WeaponName", "Weapon" }
    for _, attr in ipairs(attrs) do
        local v = (model and model:GetAttribute(attr)) or (participant and participant:GetAttribute(attr))
        if type(v) == "string" and v ~= "" then
            return v
        end
    end
    if model then
        for _, child in ipairs(model:GetChildren()) do
            if child:IsA("Tool") or child:GetAttribute("WeaponType") ~= nil then
                return child.Name
            end
        end
    end
    return nil
end

local function resolveParticipantCharacter(participant)
    if not participant then
        return nil, false
    end
    local char = nil
    if Participants and type(Participants.Character) == "function" then
        local ok, res = pcall(Participants.Character, participant)
        if ok and res then
            char = res
        end
    end
    if not char and participant:IsA("Player") then
        char = participant.Character
    end
    if not char then
        local chars = Workspace:FindFirstChild("Characters")
        if chars then
            local pname = (Participants and type(Participants.Name) == "function" and Participants.Name(participant)) or participant.Name
            char = pname and chars:FindFirstChild(pname)
            if not char and participant:GetAttribute("CombatantId") ~= nil then
                local cid = participant:GetAttribute("CombatantId")
                for _, c in ipairs(chars:GetChildren()) do
                    if c:IsA("Model") and c:GetAttribute("CombatantId") == cid then
                        char = c
                        break
                    end
                end
            end
        end
    end
    if char and char:IsDescendantOf(Workspace) then
        local pvs = ReplicatedStorage:FindFirstChild("_PVS_CulledCharacters")
        local inPvs = pvs and (char.Parent == pvs or char:IsDescendantOf(pvs))
        if not inPvs and char:GetAttribute("ClientCharacterPresentationVisible") ~= false then
            return char, false
        end
    end
    if State.ESPShowPVS then
        local pvs = ReplicatedStorage:FindFirstChild("_PVS_CulledCharacters")
        if pvs then
            local pname = (Participants and type(Participants.Name) == "function" and Participants.Name(participant)) or participant.Name
            local culled = pname and pvs:FindFirstChild(pname)
            if not culled and participant:GetAttribute("CombatantId") ~= nil then
                local cid = participant:GetAttribute("CombatantId")
                for _, c in ipairs(pvs:GetChildren()) do
                    if c:IsA("Model") and c:GetAttribute("CombatantId") == cid then
                        culled = c
                        break
                    end
                end
            end
            if culled then
                return culled, true
            end
        end
    end
    return nil, false
end

local function buildRayIgnoreList(extraModel)
    local ignore = {}
    if type(GetRayIgnore) == "function" then
        local ok, list = pcall(GetRayIgnore)
        if ok and type(list) == "table" then
            ignore = list
        end
    end
    if #ignore == 0 then
        local cam = Workspace.CurrentCamera
        if cam then
            table.insert(ignore, cam)
        end
        local debris = Workspace:FindFirstChild("Debris")
        if debris then
            table.insert(ignore, debris)
        end
        local map = Workspace:FindFirstChild("Map")
        if map then
            for _, folderName in ipairs({ "Cameras", "Barriers", "Ambience" }) do
                local f = map:FindFirstChild(folderName)
                if f then
                    table.insert(ignore, f)
                end
            end
            local zones = map:FindFirstChild("Zones")
            if zones then
                for _, zName in ipairs({ "Spawns", "Sites" }) do
                    local z = zones:FindFirstChild(zName)
                    if z then
                        table.insert(ignore, z)
                    end
                end
            end
        end
        local lc = getLocalCharacterModel()
        if lc then
            table.insert(ignore, lc)
        end
    end
    local shells = Workspace:FindFirstChild("HordeShells")
    if shells and extraModel and not extraModel:IsDescendantOf(shells) then
        table.insert(ignore, shells)
    end
    return ignore
end

local function isPartTransparentOrAccessory(part)
    if not part then
        return true
    end
    if part:FindFirstAncestorWhichIsA("Accessory") ~= nil then
        return true
    end
    if type(part.HasTag) == "function" then
        local ok, tagged = pcall(part.HasTag, part, "CharacterAccessory")
        if ok and tagged then
            return true
        end
    end
    if part.Name == "CollisionCapsule" or part.Name == "HumanoidRootPart" then
        return true
    end
    return false
end

local function isPositionVisible(origin, targetPos, targetModel)
    if not (isFiniteVector3(origin) and isFiniteVector3(targetPos)) then
        return false
    end
    local delta = targetPos - origin
    local dist = delta.Magnitude
    if dist < 0.05 then
        return true
    end

    local filter = buildRayIgnoreList(targetModel)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    pcall(function()
        params.CollisionGroup = "Bullet"
    end)
    params.FilterDescendantsInstances = filter

    local curOrigin = origin
    local dir = delta.Unit
    local remaining = dist

    for _ = 1, 8 do
        if remaining <= 0.05 then
            return true
        end
        local okRay, result = pcall(Workspace.Raycast, Workspace, curOrigin, dir * remaining, params)
        if not okRay or not result then
            return true
        end
        local hitPart = result.Instance
        if targetModel and hitPart and hitPart:IsDescendantOf(targetModel) then
            return true
        end
        if isPartTransparentOrAccessory(hitPart) or (hitPart and not hitPart.CanCollide and hitPart.Transparency >= 0.9) then
            table.insert(filter, hitPart)
            params.FilterDescendantsInstances = filter
            local step = (result.Position - curOrigin).Magnitude + 0.02
            remaining = remaining - step
            curOrigin = result.Position + dir * 0.02
        else
            return false
        end
    end
    return false
end

local function getCurrentWeaponWallbangInfo()
    local eq = nil
    if InventoryController and type(InventoryController.peekCurrentEquippedForMovement) == "function" then
        local ok, res = pcall(InventoryController.peekCurrentEquippedForMovement)
        if ok then
            eq = res
        end
    end
    local props = eq and eq.Properties
    if not props and eq and type(eq.Name) == "string" and type(GetWeaponProperties) == "function" then
        local ok, p = pcall(GetWeaponProperties, eq.Name)
        if ok then
            props = p
        end
    end
    if type(props) ~= "table" then
        return nil
    end
    return {
        Penetration = tonumber(props.Penetration) or 0,
        Range = tonumber(props.Range) or 1200,
        WallbangMultiplier = tonumber(props.WallbangMultiplier) or 0.75,
        RangeModifier = tonumber(props.RangeModifier) or 0.98,
        ArmorPenetration = tonumber(props.ArmorPenetration) or 0.75,
        DamagePerPart = type(props.DamagePerPart) == "table" and props.DamagePerPart or nil,
    }
end

local function partToDamageGroup(partName)
    if partName == "Head" then
        return "Head"
    elseif partName == "UpperTorso" or partName == "LowerTorso" or partName == "Torso" or partName == "HumanoidRootPart" then
        return "Torso"
    elseif partName and (string.find(partName, "Leg", 1, true) or string.find(partName, "Foot", 1, true)) then
        return "Legs"
    end
    return "Arms"
end

local function estimateHitDamage(weaponInfo, partName, dist, wallCount, targetModel, targetParticipant)
    local dmgTable = weaponInfo and weaponInfo.DamagePerPart
    local group = partToDamageGroup(partName)
    local baseDmg = (dmgTable and (dmgTable[group] or dmgTable.Torso)) or (group == "Head" and 100 or 35)
    local rangeFalloff = (weaponInfo and weaponInfo.RangeModifier or 0.98) ^ (dist / 100)
    local wbScale = (wallCount > 0) and ((weaponInfo and weaponInfo.WallbangMultiplier or 0.75) ^ wallCount) or 1
    local est = baseDmg * rangeFalloff * wbScale
    local armor = (targetModel and targetModel:GetAttribute("Armor")) or (targetParticipant and targetParticipant:GetAttribute("Armor"))
    if type(armor) == "number" and armor > 0 and (group == "Head" or group == "Torso") then
        local hasHelmet = (targetModel and targetModel:GetAttribute("Helmet")) or (targetParticipant and targetParticipant:GetAttribute("Helmet"))
        if group ~= "Head" or hasHelmet ~= false then
            est = est * math.clamp(weaponInfo and weaponInfo.ArmorPenetration or 0.75, 0.35, 1)
        end
    end
    return est
end

local function evaluateShotToPart(origin, targetPos, targetModel, partName, targetParticipant, allowWallbang, wallbangMode)
    if not (isFiniteVector3(origin) and isFiniteVector3(targetPos) and targetModel) then
        return false, false, 0, false
    end
    if isPositionVisible(origin, targetPos, targetModel) then
        local dist = (targetPos - origin).Magnitude
        local wInfo = getCurrentWeaponWallbangInfo()
        local dmg = estimateHitDamage(wInfo, partName, dist, 0, targetModel, targetParticipant)
        local hp = select(1, getModelHealth(targetModel, targetParticipant))
        return true, false, dmg, dmg >= hp
    end
    if not allowWallbang or not RaycastMod or type(RaycastMod.castThroughDistance) ~= "function" then
        return false, false, 0, false
    end

    local wInfo = getCurrentWeaponWallbangInfo()
    local pen = wInfo and wInfo.Penetration or 0
    local maxRange = wInfo and wInfo.Range or 1200
    local delta = targetPos - origin
    local dist = delta.Magnitude
    if pen <= 0 or dist < 0.1 or dist > maxRange then
        return false, false, 0, false
    end

    local ignore = buildRayIgnoreList(nil)
    local okHits, rawHits = pcall(RaycastMod.castThroughDistance, origin, delta.Unit * math.min(dist + 2, maxRange), pen, ignore)
    if not okHits or type(rawHits) ~= "table" or #rawHits == 0 then
        return false, false, 0, false
    end

    local wallCount = 0
    local lastWall = nil
    local reachedTarget = false
    local hitPartName = partName

    for _, h in ipairs(rawHits) do
        local inst = h.instance
        if inst then
            if inst:IsDescendantOf(targetModel) then
                reachedTarget = true
                hitPartName = inst.Name
                break
            elseif inst ~= lastWall and not isPartTransparentOrAccessory(inst) then
                lastWall = inst
                wallCount = wallCount + 1
            end
        end
    end

    if not reachedTarget then
        return false, false, 0, false
    end

    local estDmg = estimateHitDamage(wInfo, hitPartName, dist, math.max(1, wallCount), targetModel, targetParticipant)
    local hp = select(1, getModelHealth(targetModel, targetParticipant))
    local isLethal = estDmg >= hp
    if wallbangMode == "Lethal Only" and not isLethal then
        return false, true, estDmg, false
    end
    return estDmg >= 1, true, estDmg, isLethal
end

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

--// Instant Reload System
local RELOAD_ANIMS = {
    Reload = true,
    ReloadStart = true,
    ReloadAction = true,
    ReloadEnd = true,
}
local RELOAD_SPEED = 199

local function accelerateReloadTracksOnAnimator(animCtrl)
    if not animCtrl or type(animCtrl) ~= "table" then
        return
    end
    if not Runtime.ReloadHookedAnimators[animCtrl] and type(animCtrl.play) == "function" then
        Runtime.ReloadHookedAnimators[animCtrl] = true
        local origPlay = animCtrl.play
        pcall(function()
            animCtrl.play = function(selfAnim, animName, ...)
                local track = origPlay(selfAnim, animName, ...)
                if State.HooksActive and State.InstantReload and track and RELOAD_ANIMS[animName] then
                    task.defer(function()
                        pcall(function()
                            if State.InstantReload and track.IsPlaying then
                                track:AdjustSpeed(RELOAD_SPEED)
                            end
                        end)
                    end)
                end
                return track
            end
        end)
    end
    if type(animCtrl.Animations) == "table" then
        for name, track in pairs(animCtrl.Animations) do
            if RELOAD_ANIMS[name] and track and track.IsPlaying then
                pcall(function()
                    track:AdjustSpeed(RELOAD_SPEED)
                end)
            end
        end
    end
end

local function stepInstantReload()
    if not (State.HooksActive and State.InstantReload) then
        return
    end
    if not InventoryController or type(InventoryController.peekCurrentEquippedForMovement) ~= "function" then
        return
    end
    local ok, eq = pcall(InventoryController.peekCurrentEquippedForMovement)
    if not ok or type(eq) ~= "table" then
        return
    end
    if eq.Viewmodel and eq.Viewmodel.Animation then
        accelerateReloadTracksOnAnimator(eq.Viewmodel.Animation)
    end
    if eq.CharacterAnimator then
        accelerateReloadTracksOnAnimator(eq.CharacterAnimator)
    end
    if eq.IsReloading then
        pcall(function()
            if type(eq.ReloadDuration) == "number" and eq.ReloadDuration > 0.02 then
                eq.ReloadDuration = 0.02
            end
        end)
    end
end

local function isHandOrArmPart(part)
    if not part or not part:IsA("BasePart") then
        return false
    end
    local n = string.lower(part.Name)
    if string.find(n, "arm", 1, true) or string.find(n, "hand", 1, true) or string.find(n, "glove", 1, true) or string.find(n, "sleeve", 1, true) then
        return true
    end
    local anc = part:FindFirstAncestorOfClass("Model")
    if anc then
        local an = string.lower(anc.Name)
        if string.find(an, "arm", 1, true) or string.find(an, "hand", 1, true) or string.find(an, "glove", 1, true) then
            return true
        end
    end
    return false
end

--// Skinchanger System
local REAL_SKIN_NAMES = {
    "Obsidian Pulse",
    "Crimson Viper",
    "Arctic Chrome",
    "Cyber Neon",
    "Gold Damascus",
    "Dragon Lore",
    "Printstream",
    "Asiimov",
    "Neon Rider",
    "Wild Lotus",
    "Fade",
    "Doppler",
    "Custom Asset",
}

local SKIN_PRESETS = {
    ["Obsidian Pulse"] = {
        Material = "Metal",
        Color = Color3.fromRGB(148, 86, 255),
        Reflectance = 0.25,
        TextureId = "",
    },
    ["Crimson Viper"] = {
        Material = "SmoothPlastic",
        Color = Color3.fromRGB(220, 48, 68),
        Reflectance = 0.18,
        TextureId = "",
    },
    ["Arctic Chrome"] = {
        Material = "Metal",
        Color = Color3.fromRGB(215, 232, 255),
        Reflectance = 0.55,
        TextureId = "",
    },
    ["Cyber Neon"] = {
        Material = "Neon",
        Color = Color3.fromRGB(80, 235, 255),
        Reflectance = 0.10,
        TextureId = "",
    },
    ["Gold Damascus"] = {
        Material = "Metal",
        Color = Color3.fromRGB(245, 192, 65),
        Reflectance = 0.42,
        TextureId = "",
    },
    ["Custom Asset"] = {
        Material = nil,
        Color = nil,
        Reflectance = nil,
        TextureId = "CUSTOM",
    },
}

local function collectSkinNames()
    local list = {}
    local seen = {}
    local assetsFolder = ReplicatedStorage:FindFirstChild("Assets")
    local skinsFolder = assetsFolder and assetsFolder:FindFirstChild("Skins")
    if skinsFolder then
        for _, weaponFolder in ipairs(skinsFolder:GetChildren()) do
            for _, skinNode in ipairs(weaponFolder:GetChildren()) do
                if not seen[skinNode.Name] then
                    seen[skinNode.Name] = true
                    table.insert(list, skinNode.Name)
                end
            end
        end
        table.sort(list)
    end
    for _, name in ipairs(REAL_SKIN_NAMES) do
        if not seen[name] then
            seen[name] = true
            table.insert(list, name)
        end
    end
    return list
end

local function collectSkinWeaponNames()
    local list = { "All" }
    local seen = { All = true }
    local assetsFolder = ReplicatedStorage:FindFirstChild("Assets")
    local skinsFolder = assetsFolder and assetsFolder:FindFirstChild("Skins")
    if skinsFolder then
        local dynamic = {}
        for _, weaponFolder in ipairs(skinsFolder:GetChildren()) do
            if not seen[weaponFolder.Name] then
                seen[weaponFolder.Name] = true
                table.insert(dynamic, weaponFolder.Name)
            end
        end
        table.sort(dynamic)
        for _, w in ipairs(dynamic) do
            table.insert(list, w)
        end
    end
    return list
end

local function normalizeAssetId(raw)
    if type(raw) ~= "string" then
        return ""
    end
    local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
    if trimmed == "" then
        return ""
    end
    if string.sub(trimmed, 1, 13) == "rbxassetid://" or string.sub(trimmed, 1, 8) == "http://" or string.sub(trimmed, 1, 9) == "https://" then
        return trimmed
    end
    local digits = string.match(trimmed, "%d+")
    if digits then
        return "rbxassetid://" .. digits
    end
    return trimmed
end

local function isSkinCandidatePart(part)
    if not part or not part:IsA("BasePart") then
        return false
    end
    if part.Name == "HumanoidRootPart" or part.Name == "CollisionCapsule" then
        return false
    end
    if isHandOrArmPart(part) then
        return false
    end
    return true
end

local function restoreSkinModel(model)
    for i = #Runtime.SkinCreatedDecals, 1, -1 do
        local dec = Runtime.SkinCreatedDecals[i]
        if not dec or not dec.Parent or dec.Parent == model or (model and dec:IsDescendantOf(model)) then
            pcall(function()
                if dec and dec.Parent then
                    dec:Destroy()
                end
            end)
            table.remove(Runtime.SkinCreatedDecals, i)
        end
    end

    for i = #Runtime.SkinCreatedSurfaces, 1, -1 do
        local surf = Runtime.SkinCreatedSurfaces[i]
        if not surf or not surf.Parent or surf.Parent == model or (model and surf:IsDescendantOf(model)) then
            pcall(function()
                if surf and surf.Parent then
                    surf:Destroy()
                end
            end)
            table.remove(Runtime.SkinCreatedSurfaces, i)
        end
    end

    for part, backup in pairs(Runtime.SkinPartBackups) do
        if backup.Owner == model or not part.Parent then
            if part.Parent then
                pcall(function()
                    part.Material = backup.Material
                    part.Color = backup.Color
                    part.Reflectance = backup.Reflectance
                    if backup.Transparency ~= nil then
                        part.Transparency = backup.Transparency
                    end
                end)
            end
            Runtime.SkinPartBackups[part] = nil
        end
    end

    for tex, info in pairs(Runtime.SkinTextureBackups) do
        if info.Owner == model or not tex.Parent then
            if tex.Parent then
                pcall(function()
                    if info.Texture ~= nil then
                        tex.Texture = info.Texture
                    end
                    if info.Color3 ~= nil then
                        tex.Color3 = info.Color3
                    end
                end)
            end
            Runtime.SkinTextureBackups[tex] = nil
        end
    end

    for surf, info in pairs(Runtime.SkinSurfaceBackups) do
        if info.Owner == model or not surf.Parent then
            if surf and surf.Parent and info.OrigParent and info.OrigParent.Parent then
                pcall(function()
                    surf.Parent = info.OrigParent
                end)
            end
            Runtime.SkinSurfaceBackups[surf] = nil
        end
    end

    pcall(function()
        if model and model.Parent then
            model:SetAttribute("SkinApplied", nil)
        end
    end)
    Runtime.SkinAppliedModels[model] = nil
end

local function restoreAllSkins()
    for i = #Runtime.SkinCreatedDecals, 1, -1 do
        local dec = Runtime.SkinCreatedDecals[i]
        if dec and dec.Parent then
            pcall(function()
                dec:Destroy()
            end)
        end
        table.remove(Runtime.SkinCreatedDecals, i)
    end

    for i = #Runtime.SkinCreatedSurfaces, 1, -1 do
        local surf = Runtime.SkinCreatedSurfaces[i]
        if surf and surf.Parent then
            pcall(function()
                surf:Destroy()
            end)
        end
        table.remove(Runtime.SkinCreatedSurfaces, i)
    end

    for part, backup in pairs(Runtime.SkinPartBackups) do
        if part and part.Parent then
            pcall(function()
                part.Material = backup.Material
                part.Color = backup.Color
                part.Reflectance = backup.Reflectance
                if backup.Transparency ~= nil then
                    part.Transparency = backup.Transparency
                end
            end)
        end
        Runtime.SkinPartBackups[part] = nil
    end

    for tex, info in pairs(Runtime.SkinTextureBackups) do
        if tex and tex.Parent then
            pcall(function()
                if info.Texture ~= nil then
                    tex.Texture = info.Texture
                end
                if info.Color3 ~= nil then
                    tex.Color3 = info.Color3
                end
            end)
        end
        Runtime.SkinTextureBackups[tex] = nil
    end

    for surf, info in pairs(Runtime.SkinSurfaceBackups) do
        if surf and surf.Parent and info.OrigParent and info.OrigParent.Parent then
            pcall(function()
                surf.Parent = info.OrigParent
            end)
        end
        Runtime.SkinSurfaceBackups[surf] = nil
    end

    for m in pairs(Runtime.SkinAppliedModels) do
        pcall(function()
            if m and m.Parent then
                m:SetAttribute("SkinApplied", nil)
            end
        end)
    end
    table.clear(Runtime.SkinAppliedModels)
end

local function resolveSkinParams()
    local preset = SKIN_PRESETS[State.SkinPreset]
    local matName = State.SkinMaterial
    local col = State.SkinTint
    local refl = State.SkinReflectance or 0.15
    local assetUrl = normalizeAssetId(State.SkinAssetId)

    if preset and preset.TextureId ~= "CUSTOM" then
        if matName == "Custom" or matName == nil then
            matName = preset.Material
        end
        if col == nil then
            col = preset.Color
        end
        if refl == nil then
            refl = preset.Reflectance or 0
        end
    end

    local matEnum = Enum.Material[matName] or Enum.Material.SmoothPlastic
    return matEnum, col or Color3.fromRGB(255, 255, 255), math.clamp(refl, 0, 1), assetUrl
end

local function findAssetSurfaceAppearance(modelName, partName)
    local assetsFolder = ReplicatedStorage:FindFirstChild("Assets")
    local skinsFolder = assetsFolder and assetsFolder:FindFirstChild("Skins")
    if not skinsFolder then
        return nil
    end
    local weaponSkins = skinsFolder:FindFirstChild(modelName)
    if not weaponSkins then
        return nil
    end
    local skinNode = weaponSkins:FindFirstChild(State.SkinPreset)
    if not skinNode then
        return nil
    end
    local wearNode = skinNode:FindFirstChild("Camera") and skinNode.Camera:FindFirstChild(State.SkinWear or "Factory New")
    if not wearNode then
        return nil
    end
    local candidate = wearNode:FindFirstChild(partName)
    if candidate and candidate:IsA("SurfaceAppearance") then
        return candidate
    end
    return wearNode:FindFirstChildWhichIsA("SurfaceAppearance", true)
end

local function applySkinToTargetModel(model, matEnum, col, refl, assetUrl)
    if not model or not model.Parent then
        return
    end
    if State.SkinWeapon and State.SkinWeapon ~= "All" and model.Name ~= State.SkinWeapon then
        return
    end

    local skinSig = string.format(
        "%s|%s|%s|%s|%.2f|%.2f|%s|%s",
        tostring(State.SkinWeapon),
        tostring(State.SkinPreset),
        tostring(State.SkinWear),
        tostring(matEnum),
        refl,
        State.SkinTransparency or 0,
        tostring(State.SkinOverrideFinish),
        assetUrl
    )
    local alreadyApplied = (model:GetAttribute("SkinApplied") == skinSig) and Runtime.SkinAppliedModels[model]

    for _, desc in ipairs(model:GetDescendants()) do
        if isSkinCandidatePart(desc) then
            local existing = Runtime.SkinPartBackups[desc]
            if not existing then
                Runtime.SkinPartBackups[desc] = {
                    Owner = model,
                    Material = desc.Material,
                    Color = desc.Color,
                    Reflectance = desc.Reflectance,
                    Transparency = desc.Transparency,
                }
                existing = Runtime.SkinPartBackups[desc]
            end

            local templateSurf = findAssetSurfaceAppearance(model.Name, desc.Name)
            local hasRealSurface = (templateSurf ~= nil) or (desc:FindFirstChildOfClass("SurfaceAppearance") ~= nil)
            local forceFinish = State.SkinOverrideFinish or (not hasRealSurface)

            pcall(function()
                if forceFinish then
                    desc.Material = matEnum
                    desc.Color = col
                    desc.Reflectance = refl
                else
                    desc.Material = existing.Material
                    desc.Color = existing.Color
                    desc.Reflectance = existing.Reflectance
                end
                if (State.SkinTransparency or 0) > 0.005 then
                    desc.Transparency = math.clamp(math.max(existing.Transparency or 0, State.SkinTransparency), 0, 0.92)
                else
                    desc.Transparency = existing.Transparency
                end
            end)

            if templateSurf then
                for _, child in ipairs(desc:GetChildren()) do
                    if child:IsA("SurfaceAppearance") and child.Name ~= "aevix_SkinSurface" then
                        if not Runtime.SkinSurfaceBackups[child] then
                            Runtime.SkinSurfaceBackups[child] = { Owner = model, OrigParent = desc }
                        end
                        pcall(function()
                            child.Parent = nil
                        end)
                    end
                end
                local curSurf = desc:FindFirstChild("aevix_SkinSurface")
                if not curSurf then
                    local okClone, cloned = pcall(function()
                        local s = templateSurf:Clone()
                        s.Name = "aevix_SkinSurface"
                        s.Parent = desc
                        return s
                    end)
                    if okClone and cloned then
                        table.insert(Runtime.SkinCreatedSurfaces, cloned)
                    end
                end
            end

            if assetUrl ~= "" then
                local existingDec = desc:FindFirstChild("aevix_SkinDecal")
                if not existingDec then
                    local okDec, dec = pcall(function()
                        local d = Instance.new("Texture")
                        d.Name = "aevix_SkinDecal"
                        d.Face = Enum.NormalId.Front
                        d.Texture = assetUrl
                        d.Color3 = col
                        d.Parent = desc
                        return d
                    end)
                    if okDec and dec then
                        table.insert(Runtime.SkinCreatedDecals, dec)
                    end
                else
                    pcall(function()
                        existingDec.Texture = assetUrl
                        existingDec.Color3 = col
                    end)
                end
            elseif alreadyApplied then
                local existingDec = desc:FindFirstChild("aevix_SkinDecal")
                if existingDec then
                    pcall(function()
                        existingDec:Destroy()
                    end)
                end
            end
        elseif desc:IsA("Texture") or desc:IsA("Decal") then
            if desc.Name ~= "aevix_SkinDecal" then
                local tInfo = Runtime.SkinTextureBackups[desc]
                if not tInfo then
                    Runtime.SkinTextureBackups[desc] = {
                        Owner = model,
                        Texture = desc.Texture,
                        Color3 = desc.Color3,
                    }
                    tInfo = Runtime.SkinTextureBackups[desc]
                end
                pcall(function()
                    if assetUrl ~= "" then
                        desc.Texture = assetUrl
                    end
                    if State.SkinOverrideFinish then
                        desc.Color3 = col
                    end
                end)
            end
        end
    end

    if State.SkinSyncGloves then
        local cam = Workspace.CurrentCamera
        local gloveSurf = findAssetSurfaceAppearance("Sports Gloves", "Glove") or findAssetSurfaceAppearance("CT Glove", "Glove") or findAssetSurfaceAppearance("T Glove", "Glove")
        if cam and gloveSurf then
            for _, obj in ipairs(cam:GetChildren()) do
                for _, sideName in ipairs({ "Left Arm", "Right Arm" }) do
                    local arm = obj:FindFirstChild(sideName)
                    local glovePart = arm and arm:FindFirstChild("Glove")
                    if glovePart and glovePart:IsA("BasePart") then
                        for _, gChild in ipairs(glovePart:GetChildren()) do
                            if gChild:IsA("SurfaceAppearance") and gChild.Name ~= "aevix_SkinSurface" then
                                if not Runtime.SkinSurfaceBackups[gChild] then
                                    Runtime.SkinSurfaceBackups[gChild] = { Owner = model, OrigParent = glovePart }
                                end
                                pcall(function()
                                    gChild.Parent = nil
                                end)
                            end
                        end
                        if not glovePart:FindFirstChild("aevix_SkinSurface") then
                            local okG, clonedG = pcall(function()
                                local s = gloveSurf:Clone()
                                s.Name = "aevix_SkinSurface"
                                s.Parent = glovePart
                                return s
                            end)
                            if okG and clonedG then
                                table.insert(Runtime.SkinCreatedSurfaces, clonedG)
                            end
                        end
                    end
                end
            end
        end
    end

    pcall(function()
        model:SetAttribute("SkinApplied", skinSig)
    end)
    Runtime.SkinAppliedModels[model] = true
end

local function stepSkinchanger()
    if not State.SkinEnabled or State.Unloaded then
        if next(Runtime.SkinAppliedModels) ~= nil or next(Runtime.SkinPartBackups) ~= nil or next(Runtime.SkinCreatedSurfaces) ~= nil then
            restoreAllSkins()
        end
        return
    end

    local now = os.clock()
    if (now - (Runtime.LastSkinScanAt or 0)) < 0.15 then
        return
    end
    Runtime.LastSkinScanAt = now

    local matEnum, col, refl, assetUrl = resolveSkinParams()
    local activeModels = {}

    if State.SkinApplyViewmodel then
        local cam = Workspace.CurrentCamera
        if cam then
            for _, child in ipairs(cam:GetChildren()) do
                if child:IsA("Model") and (State.SkinWeapon == "All" or child.Name == State.SkinWeapon) then
                    activeModels[child] = true
                    applySkinToTargetModel(child, matEnum, col, refl, assetUrl)
                end
            end
        end
    end

    if State.SkinApplyCharacter then
        local lc = getLocalCharacterModel()
        if lc and isModelAlive(lc, LocalPlayer) then
            for _, child in ipairs(lc:GetChildren()) do
                if (child:IsA("Tool") or (child:IsA("Model") and not isHandOrArmPart(child)))
                    and (State.SkinWeapon == "All" or child.Name == State.SkinWeapon) then
                    activeModels[child] = true
                    applySkinToTargetModel(child, matEnum, col, refl, assetUrl)
                end
            end
        end
    end

    local toClean = {}
    for m in pairs(Runtime.SkinAppliedModels) do
        if not activeModels[m] then
            table.insert(toClean, m)
        end
    end
    for _, m in ipairs(toClean) do
        restoreSkinModel(m)
    end
end

--// Target Selection & Accurate Kill Tracker
local function collectTargets(includeTeammates, includeZombies, allowPVS)
    local out = {}
    local cam = Workspace.CurrentCamera
    local camPos = cam and cam.CFrame.Position

    local allParticipants = {}
    if Participants and type(Participants.GetAll) == "function" then
        local ok, list = pcall(Participants.GetAll)
        if ok and type(list) == "table" then
            allParticipants = list
        end
    else
        allParticipants = Players:GetPlayers()
    end

    for _, p in ipairs(allParticipants) do
        if p ~= LocalPlayer then
            local enemy = isEnemyParticipant(p)
            if enemy or includeTeammates then
                local model, isPVS = resolveParticipantCharacter(p)
                if model and ((not isPVS and isModelActiveInWorld(model, p)) or (allowPVS and isPVS and isModelAlive(model, p))) then
                    local root = getRootPart(model)
                    if root and isFiniteVector3(root.Position) then
                        local dist = camPos and (root.Position - camPos).Magnitude or 0
                        local name = (Participants and type(Participants.DisplayName) == "function" and Participants.DisplayName(p)) or p.Name
                        local isBot = (Participants and type(Participants.IsBot) == "function" and Participants.IsBot(p)) or not p:IsA("Player")
                        table.insert(out, {
                            Kind = isBot and "Bot" or "Player",
                            Participant = p,
                            Model = model,
                            Root = root,
                            Head = getCharacterPart(model, "Head"),
                            Name = name,
                            IsEnemy = enemy,
                            IsBot = isBot,
                            IsPVS = isPVS,
                            Distance = dist,
                        })
                    end
                end
            end
        end
    end

    if includeZombies then
        local zombieFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.SHELL_FOLDER or "HordeShells")
        local hitboxFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.HITBOX_FOLDER or "Horde")
        local seenNames = {}

        local function pushZombiesFrom(folder)
            if not folder then
                return
            end
            for _, z in ipairs(folder:GetChildren()) do
                if z:IsA("Model") and not seenNames[z.Name] and isModelAlive(z, nil) then
                    local root = getRootPart(z)
                    if root and isFiniteVector3(root.Position) then
                        seenNames[z.Name] = true
                        local dist = camPos and (root.Position - camPos).Magnitude or 0
                        table.insert(out, {
                            Kind = "Zombie",
                            Participant = nil,
                            Model = z,
                            Root = root,
                            Head = getCharacterPart(z, "Head"),
                            Name = "Zombie",
                            IsEnemy = true,
                            IsBot = false,
                            IsPVS = false,
                            Distance = dist,
                        })
                    end
                end
            end
        end

        pushZombiesFrom(hitboxFolder)
        pushZombiesFrom(zombieFolder)
    end

    return out
end

local function isEntityConfirmedDead(_, entryInfo)
    local p = entryInfo.Participant
    local m = entryInfo.Model

    if p then
        if p:GetAttribute("Dead") == true then
            return true
        end
        local pHp = p:GetAttribute("Health")
        if type(pHp) == "number" and pHp <= 0 then
            return true
        end
        if Participants and type(Participants.IsAlive) == "function" then
            local ok, alive = pcall(Participants.IsAlive, p)
            if ok and alive == false then
                return true
            end
        end
    end

    if m and safeTypeof(m) == "Instance" then
        if m:GetAttribute("Dead") == true then
            return true
        end
        local mHp = m:GetAttribute("Health")
        if type(mHp) == "number" and mHp <= 0 then
            return true
        end
        local hum = m:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            return true
        end
    end

    return false
end

local function pollKillLogs()
    local allParticipants = {}
    if Participants and type(Participants.GetAll) == "function" then
        local ok, list = pcall(Participants.GetAll)
        if ok and type(list) == "table" then
            allParticipants = list
        end
    else
        allParticipants = Players:GetPlayers()
    end

    local activeKeys = {}

    for _, p in ipairs(allParticipants) do
        if p ~= LocalPlayer then
            local key = "P:" .. tostring(p)
            activeKeys[key] = true
            local rec = Runtime.EntityKillState[key]
            local displayName = (Participants and type(Participants.DisplayName) == "function" and Participants.DisplayName(p)) or p.Name
            if not rec then
                rec = {
                    Name = displayName,
                    Side = isEnemyParticipant(p) and "Enemy" or "Team",
                    Participant = p,
                    Model = nil,
                    WasAlive = false,
                    LoggedThisDeath = false,
                }
                Runtime.EntityKillState[key] = rec
            else
                rec.Name = displayName
                rec.Side = isEnemyParticipant(p) and "Enemy" or "Team"
                rec.Participant = p
            end

            local model = resolveParticipantCharacter(p)
            if model then
                rec.Model = model
            end

            local aliveNow = isModelAlive(model or rec.Model, p)
            if aliveNow then
                rec.WasAlive = true
                rec.LoggedThisDeath = false
            elseif rec.WasAlive and not rec.LoggedThisDeath and isEntityConfirmedDead(key, rec) then
                rec.WasAlive = false
                rec.LoggedThisDeath = true
                if State.DebugLogKills then
                    local recentLock = (Runtime.RecentAimTarget == rec.Name) and ((os.clock() - Runtime.RecentAimTargetAt) < 4.0)
                    pushDebugLog(
                        "KILL",
                        string.format(
                            "%s (%s) eliminated%s",
                            tostring(rec.Name),
                            tostring(rec.Side),
                            recentLock and " - recent aim/silent lock" or ""
                        )
                    )
                end
            end
        end
    end

    local zombieFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.SHELL_FOLDER or "HordeShells")
    local hitboxFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.HITBOX_FOLDER or "Horde")
    local function scanZombieContainer(folder)
        if not folder then
            return
        end
        for _, z in ipairs(folder:GetChildren()) do
            if z:IsA("Model") then
                local key = "Z:" .. z.Name
                activeKeys[key] = true
                local rec = Runtime.EntityKillState[key]
                if not rec then
                    rec = {
                        Name = "Zombie",
                        Side = "Enemy",
                        Participant = nil,
                        Model = z,
                        WasAlive = false,
                        LoggedThisDeath = false,
                    }
                    Runtime.EntityKillState[key] = rec
                else
                    rec.Model = z
                end

                local aliveNow = isModelAlive(z, nil)
                if aliveNow then
                    rec.WasAlive = true
                    rec.LoggedThisDeath = false
                elseif rec.WasAlive and not rec.LoggedThisDeath and isEntityConfirmedDead(key, rec) then
                    rec.WasAlive = false
                    rec.LoggedThisDeath = true
                    if State.DebugLogKills then
                        local recentLock = (Runtime.RecentAimTarget == rec.Name) and ((os.clock() - Runtime.RecentAimTargetAt) < 4.0)
                        pushDebugLog(
                            "KILL",
                            string.format(
                                "%s (%s) eliminated%s",
                                tostring(rec.Name),
                                tostring(rec.Side),
                                recentLock and " - recent aim/silent lock" or ""
                            )
                        )
                    end
                end
            end
        end
    end
    scanZombieContainer(hitboxFolder)
    scanZombieContainer(zombieFolder)

    for key, rec in pairs(Runtime.EntityKillState) do
        if not activeKeys[key] then
            if rec.WasAlive and not rec.LoggedThisDeath and isEntityConfirmedDead(key, rec) and State.DebugLogKills then
                rec.LoggedThisDeath = true
                pushDebugLog("KILL", string.format("%s (%s) eliminated", tostring(rec.Name), tostring(rec.Side)))
            end
            Runtime.EntityKillState[key] = nil
        end
    end
end

local TARGET_PART_FALLBACKS = {
    Head = { "Head", "UpperTorso", "Torso", "LowerTorso", "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm", "RightUpperLeg", "LeftUpperLeg", "HumanoidRootPart" },
    UpperTorso = { "UpperTorso", "Torso", "Head", "LowerTorso", "RightUpperArm", "LeftUpperArm", "HumanoidRootPart", "RightUpperLeg", "LeftUpperLeg" },
    HumanoidRootPart = { "HumanoidRootPart", "UpperTorso", "Torso", "Head", "LowerTorso", "RightUpperArm", "LeftUpperArm" },
}
local CLOSEST_PART_NAMES = {
    "Head", "UpperTorso", "Torso", "LowerTorso",
    "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm",
    "RightUpperLeg", "LeftUpperLeg", "RightLowerLeg", "LeftLowerLeg",
    "HumanoidRootPart",
}

local function getOrderedTargetParts(model, mode, bodyFallback, cam, vpCenter)
    local out = {}
    if not model then
        return out
    end
    if mode == "Closest" then
        local ranked = {}
        for _, name in ipairs(CLOSEST_PART_NAMES) do
            local part = getCharacterPart(model, name)
            if part and isFiniteVector3(part.Position) then
                local dist2d = math.huge
                if cam and vpCenter then
                    local sp, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen and sp.Z > 0.1 then
                        dist2d = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
                    end
                end
                table.insert(ranked, { Part = part, Dist = dist2d })
            end
        end
        table.sort(ranked, function(a, b)
            return a.Dist < b.Dist
        end)
        for i, item in ipairs(ranked) do
            table.insert(out, item.Part)
            if bodyFallback == false and i >= 1 then
                break
            end
        end
        if #out == 0 then
            local root = getRootPart(model)
            if root then
                table.insert(out, root)
            end
        end
        return out
    end

    local order = TARGET_PART_FALLBACKS[mode] or TARGET_PART_FALLBACKS.Head
    for _, name in ipairs(order) do
        local p = getCharacterPart(model, name)
        if p and isFiniteVector3(p.Position) then
            table.insert(out, p)
            if bodyFallback == false then
                return out
            end
        end
    end
    if #out == 0 then
        local root = getRootPart(model)
        if root then
            table.insert(out, root)
        end
    end
    return out
end

local function buildPartSamplePositions(part, includeEdges)
    local center = part.Position
    local points = { center }
    if not includeEdges then
        return points
    end
    local sz = part.Size
    if not isFiniteVector3(sz) or sz.Magnitude < 0.1 then
        return points
    end
    local cf = part.CFrame
    local hx = sz.X * 0.40
    local hy = sz.Y * 0.40
    local hz = sz.Z * 0.40
    local offsets = {
        Vector3.new(0, hy, 0),
        Vector3.new(hx, 0, 0),
        Vector3.new(-hx, 0, 0),
        Vector3.new(0, 0, hz),
        Vector3.new(0, 0, -hz),
        Vector3.new(hx * 0.78, hy * 0.78, 0),
        Vector3.new(-hx * 0.78, hy * 0.78, 0),
        Vector3.new(0, hy * 0.78, hz * 0.78),
        Vector3.new(0, hy * 0.78, -hz * 0.78),
        Vector3.new(0, -hy * 0.80, 0),
    }
    for _, off in ipairs(offsets) do
        table.insert(points, cf:PointToWorldSpace(off))
    end
    return points
end

local function findBestTarget(opts)
    local cam = Workspace.CurrentCamera
    if not cam then
        return nil, nil, nil
    end

    local vpCenter = cam.ViewportSize * 0.5
    local origin = cam.CFrame.Position
    local maxFov = opts.FOV or 150
    local multiPoint = opts.MultiPoint ~= false
    local bodyFallback = opts.BodyFallback ~= false
    local targets = collectTargets(not opts.TeamCheck, opts.TargetZombies, false)

    local bestEntry, bestPart, bestPos, bestFovDist = nil, nil, nil, maxFov

    for _, t in ipairs(targets) do
        local root = t.Root or t.Head
        if root and isFiniteVector3(root.Position) then
            local rsp, ron = cam:WorldToViewportPoint(root.Position)
            local coarseDist = (ron and rsp.Z > 0.1) and (Vector2.new(rsp.X, rsp.Y) - vpCenter).Magnitude or math.huge
            if coarseDist <= maxFov + 280 or rsp.Z <= 0.1 then
                local parts = getOrderedTargetParts(t.Model, opts.TargetPart, bodyFallback, cam, vpCenter)
                local foundPart, foundPos, foundFovDist = nil, nil, math.huge

                if not opts.VisibleCheck and not opts.Wallbang then
                    local p = parts[1]
                    if p then
                        local sp, onScreen = cam:WorldToViewportPoint(p.Position)
                        if onScreen and sp.Z > 0.1 then
                            local fd = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
                            if fd <= maxFov then
                                foundPart, foundPos, foundFovDist = p, p.Position, fd
                            end
                        end
                    end
                else
                    for _, part in ipairs(parts) do
                        local samples = buildPartSamplePositions(part, multiPoint)
                        for _, pt in ipairs(samples) do
                            local sp, onScreen = cam:WorldToViewportPoint(pt)
                            if onScreen and sp.Z > 0.1 then
                                local fd = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
                                if fd <= maxFov then
                                    if isPositionVisible(origin, pt, t.Model) then
                                        foundPart, foundPos, foundFovDist = part, pt, fd
                                        break
                                    end
                                end
                            end
                        end
                        if foundPart then
                            break
                        end
                    end

                    if not foundPart and opts.Wallbang then
                        local wbLimit = math.min(#parts, 2)
                        for i = 1, wbLimit do
                            local part = parts[i]
                            local pt = part.Position
                            local sp, onScreen = cam:WorldToViewportPoint(pt)
                            if onScreen and sp.Z > 0.1 then
                                local fd = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
                                if fd <= maxFov then
                                    if evaluateShotToPart(origin, pt, t.Model, part.Name, t.Participant, true, opts.WallbangMode) then
                                        foundPart, foundPos, foundFovDist = part, pt, fd
                                        break
                                    end
                                end
                            end
                        end
                    end
                end

                if foundPart and foundPos and foundFovDist <= bestFovDist then
                    bestFovDist = foundFovDist
                    bestEntry = t
                    bestPart = foundPart
                    bestPos = foundPos
                end
            end
        end
    end

    if bestEntry and bestPart and bestPos then
        return bestEntry, bestPart, bestPos
    end
    return nil, nil, nil
end

--// ESP Drawing System
local HAS_DRAWING = safeTypeof(Drawing) == "table" and type(Drawing.new) == "function"
local SKELETON_LINKS = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local function newDrawing(kind, props)
    if not HAS_DRAWING then
        return nil
    end
    local ok, obj = pcall(Drawing.new, kind)
    if not ok or not obj then
        return nil
    end
    for k, v in pairs(props) do
        pcall(function()
            obj[k] = v
        end)
    end
    return obj
end

local function removeDrawing(obj)
    if obj then
        pcall(function()
            obj.Visible = false
            obj:Remove()
        end)
    end
end

local function createESPPool()
    local pool = {
        BoxOutline = newDrawing("Square", { Visible = false, Filled = false, Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.8 }),
        Box = newDrawing("Square", { Visible = false, Filled = false, Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 1 }),
        Corners = {},
        CornerOutlines = {},
        Name = newDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 13, Font = 2, Color = Color3.new(1, 1, 1) }),
        Info = newDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 12, Font = 2, Color = Color3.fromRGB(215, 215, 215) }),
        HealthBG = newDrawing("Square", { Visible = false, Filled = true, Thickness = 1, Color = Color3.fromRGB(15, 15, 15), Transparency = 0.85 }),
        HealthFill = newDrawing("Square", { Visible = false, Filled = true, Thickness = 1, Color = Color3.fromRGB(70, 255, 90), Transparency = 1 }),
        TracerOutline = newDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.7 }),
        Tracer = newDrawing("Line", { Visible = false, Thickness = 1.2, Color = Color3.new(1, 1, 1), Transparency = 1 }),
        HeadDotOutline = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 2.5, NumSides = 16, Radius = 4, Color = Color3.new(0, 0, 0) }),
        HeadDot = newDrawing("Circle", { Visible = false, Filled = true, Thickness = 1, NumSides = 16, Radius = 3, Color = Color3.new(1, 1, 1) }),
        Skeleton = {},
    }
    for i = 1, 8 do
        pool.CornerOutlines[i] = newDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.8 })
        pool.Corners[i] = newDrawing("Line", { Visible = false, Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 1 })
    end
    for i = 1, #SKELETON_LINKS do
        pool.Skeleton[i] = newDrawing("Line", { Visible = false, Thickness = 1.3, Color = Color3.new(1, 1, 1), Transparency = 0.9 })
    end
    return pool
end

local function hideESPPool(pool)
    if not pool then
        return
    end
    if pool.BoxOutline then pool.BoxOutline.Visible = false end
    if pool.Box then pool.Box.Visible = false end
    if pool.Name then pool.Name.Visible = false end
    if pool.Info then pool.Info.Visible = false end
    if pool.HealthBG then pool.HealthBG.Visible = false end
    if pool.HealthFill then pool.HealthFill.Visible = false end
    if pool.TracerOutline then pool.TracerOutline.Visible = false end
    if pool.Tracer then pool.Tracer.Visible = false end
    if pool.HeadDotOutline then pool.HeadDotOutline.Visible = false end
    if pool.HeadDot then pool.HeadDot.Visible = false end
    for _, line in ipairs(pool.CornerOutlines) do
        if line then line.Visible = false end
    end
    for _, line in ipairs(pool.Corners) do
        if line then line.Visible = false end
    end
    for _, line in ipairs(pool.Skeleton) do
        if line then line.Visible = false end
    end
end

local function destroyESPPool(pool)
    if not pool then
        return
    end
    removeDrawing(pool.BoxOutline)
    removeDrawing(pool.Box)
    removeDrawing(pool.Name)
    removeDrawing(pool.Info)
    removeDrawing(pool.HealthBG)
    removeDrawing(pool.HealthFill)
    removeDrawing(pool.TracerOutline)
    removeDrawing(pool.Tracer)
    removeDrawing(pool.HeadDotOutline)
    removeDrawing(pool.HeadDot)
    for _, line in ipairs(pool.CornerOutlines) do removeDrawing(line) end
    for _, line in ipairs(pool.Corners) do removeDrawing(line) end
    for _, line in ipairs(pool.Skeleton) do removeDrawing(line) end
end

local function computeBoxScreenRect(cam, target)
    local rootPos = target.Root.Position
    local headPos = target.Head and target.Head.Position or (rootPos + Vector3.new(0, 1.5, 0))
    local topWorld = headPos + Vector3.new(0, 0.95, 0)
    local botWorld = rootPos - Vector3.new(0, 3.05, 0)

    local topSP, topOn = cam:WorldToViewportPoint(topWorld)
    local botSP, botOn = cam:WorldToViewportPoint(botWorld)
    if topSP.Z <= 0.1 or botSP.Z <= 0.1 then
        return nil
    end
    if not topOn and not botOn then
        return nil
    end

    local height = math.abs(botSP.Y - topSP.Y)
    if height < 4 then
        return nil
    end
    local width = height * 0.56
    local centerX = (topSP.X + botSP.X) * 0.5
    local x = centerX - width * 0.5
    local y = math.min(topSP.Y, botSP.Y)
    return x, y, width, height
end

local IGNORED_SOUND_CLASSES = {
    Interface = true,
    ["Main Menu"] = true,
    Store = true,
    ArmsDealer = true,
    Music = true,
    Survival = true,
    Round = true,
}

local function classifySoundEvent(soundClassName, soundName)
    local lowerClass = string.lower(tostring(soundClassName or ""))
    local lowerName = string.lower(tostring(soundName or ""))
    if lowerName == "" then
        return nil, nil
    end
    if lowerClass == "bullet"
        or string.find(lowerName, "impact", 1, true)
        or string.find(lowerName, "ricochet", 1, true)
        or string.find(lowerName, "whiz", 1, true)
        or string.find(lowerName, "flyby", 1, true)
        or string.find(lowerName, "shell", 1, true)
        or string.find(lowerName, "casing", 1, true)
        or string.find(lowerName, "equip", 1, true)
        or string.find(lowerName, "inspect", 1, true)
        or string.find(lowerName, "holster", 1, true)
        or string.find(lowerName, "breath", 1, true)
        or string.find(lowerName, "heartbeat", 1, true)
        or string.find(lowerName, "music", 1, true)
        or string.find(lowerName, "win", 1, true) then
        return nil, nil
    end
    if string.find(lowerName, "shoot", 1, true) or string.find(lowerName, "fire", 1, true)
        or string.find(lowerName, "shot", 1, true) or string.find(lowerName, "suppressed", 1, true) then
        return "SHOT", Color3.fromRGB(255, 95, 95)
    end
    local isFloorSoundClass = (lowerClass == "floorsounds" or lowerClass == "footsteps" or lowerClass == "movement")
    if isFloorSoundClass
        or string.find(lowerName, "footstep", 1, true)
        or string.find(lowerName, "step", 1, true)
        or string.find(lowerName, "landing", 1, true) then
        return "STEP", State.ESPSoundColor or Color3.fromRGB(255, 220, 95)
    end
    return nil, nil
end

local function resolveCharacterOwnerParticipant(model)
    if not model then
        return nil
    end
    local plr = Players:GetPlayerFromCharacter(model) or Players:FindFirstChild(model.Name)
    if plr then
        return plr
    end
    local cid = model:GetAttribute("CombatantId")
    if cid ~= nil and Participants and type(Participants.GetAll) == "function" then
        local ok, list = pcall(Participants.GetAll)
        if ok and type(list) == "table" then
            for _, p in ipairs(list) do
                if p:GetAttribute("CombatantId") == cid then
                    return p
                end
            end
        end
    end
    return nil
end

local function isAllyOrLocalSound(worldPos, parentInst, tag)
    local lc = getLocalCharacterModel()
    local cam = Workspace.CurrentCamera
    local localRoot = lc and getRootPart(lc)
    local refPos = (localRoot and localRoot.Position) or (cam and cam.CFrame.Position)

    if parentInst then
        if cam and (parentInst == cam or parentInst:IsDescendantOf(cam)) then
            return true
        end
        if LocalPlayer and parentInst:IsDescendantOf(LocalPlayer) then
            return true
        end
        if not parentInst:IsDescendantOf(Workspace) then
            return true
        end
        if lc and (parentInst == lc or parentInst:IsDescendantOf(lc)) then
            return true
        end
        local debris = Workspace:FindFirstChild("Debris")
        local localDebrisChar = debris and debris:FindFirstChild("Character")
        if localDebrisChar and parentInst:IsDescendantOf(localDebrisChar) then
            return true
        end
        if State.ESPSoundTeamCheck and not isDeathmatch() and tag ~= "BOMB" then
            local chars = Workspace:FindFirstChild("Characters")
            local cur = parentInst
            local charModel = nil
            while cur and cur ~= Workspace do
                if (chars and cur.Parent == chars and cur:IsA("Model")) or (cur:IsA("Model") and cur:FindFirstChild("HumanoidRootPart")) then
                    charModel = cur
                    break
                end
                cur = cur.Parent
            end
            if charModel then
                local owner = resolveCharacterOwnerParticipant(charModel)
                if owner and not isEnemyParticipant(owner) then
                    return true
                end
                local myTeam = LocalPlayer and LocalPlayer:GetAttribute("Team")
                local modelTeam = charModel:GetAttribute("Team")
                if myTeam ~= nil and modelTeam ~= nil and modelTeam == myTeam then
                    return true
                end
            end
        end
    end

    if refPos and (worldPos - refPos).Magnitude < 8.5 and tag ~= "BOMB" then
        return true
    end

    if State.ESPSoundTeamCheck and not isDeathmatch() and tag ~= "BOMB" then
        local nearestAlly = math.huge
        local nearestEnemy = math.huge
        local list = nil
        if Participants and type(Participants.GetAll) == "function" then
            local ok, res = pcall(Participants.GetAll)
            if ok and type(res) == "table" then
                list = res
            end
        end
        list = list or Players:GetPlayers()
        for _, p in ipairs(list) do
            if p ~= LocalPlayer and isModelAlive(nil, p) then
                local char = resolveParticipantCharacter(p)
                if char and isModelActiveInWorld(char, p) then
                    local root = getRootPart(char)
                    if root and isFiniteVector3(root.Position) then
                        local d = (root.Position - worldPos).Magnitude
                        if isEnemyParticipant(p) then
                            if d < nearestEnemy then
                                nearestEnemy = d
                            end
                        else
                            if d < nearestAlly then
                                nearestAlly = d
                            end
                        end
                    end
                end
            end
        end
        if nearestAlly <= 16 and nearestEnemy > math.min(9, nearestAlly * 0.65) then
            return true
        end
    end

    return false
end

local function recordSoundEvent(worldPos, className, soundName, parentInst)
    if not (State.HooksActive and State.ESPEnabled and State.ESPSoundEnabled) then
        return
    end
    if not isFiniteVector3(worldPos) then
        return
    end
    if IGNORED_SOUND_CLASSES[tostring(className or "")] then
        return
    end

    local tag, col = classifySoundEvent(className, soundName)
    if not tag or isAllyOrLocalSound(worldPos, parentInst, tag) then
        return
    end

    local now = os.clock()
    local ttl = math.clamp(State.ESPSoundDuration or 1.6, 0.5, 6)

    for i = #Runtime.SoundEvents, 1, -1 do
        local ev = Runtime.SoundEvents[i]
        if now >= ev.ExpiresAt then
            table.remove(Runtime.SoundEvents, i)
        elseif ev.Tag == tag and (ev.Pos - worldPos).Magnitude < 8.5 and (now - ev.CreatedAt) < 0.35 then
            ev.Pos = worldPos
            ev.CreatedAt = now
            ev.ExpiresAt = now + ttl
            return
        end
    end

    if #Runtime.SoundEvents >= 12 then
        table.remove(Runtime.SoundEvents, 1)
    end
    table.insert(Runtime.SoundEvents, {
        Pos = worldPos,
        Tag = tag,
        Color = col,
        CreatedAt = now,
        ExpiresAt = now + ttl,
    })
end

local function hideSoundAndSpawnDrawings()
    for _, item in ipairs(Runtime.SoundDrawPool) do
        if item.DotOutline then item.DotOutline.Visible = false end
        if item.Dot then item.Dot.Visible = false end
        if item.Label then item.Label.Visible = false end
    end
    for _, item in ipairs(Runtime.FOWSpawnDrawPool) do
        if item.Dot then item.Dot.Visible = false end
        if item.Label then item.Label.Visible = false end
    end
    for _, item in ipairs(Runtime.ArrowPool) do
        if item.Outline then item.Outline.Visible = false end
        if item.Fill then item.Fill.Visible = false end
        if item.Dist then item.Dist.Visible = false end
    end
end

local function destroySoundAndSpawnDrawings()
    for _, item in ipairs(Runtime.SoundDrawPool) do
        removeDrawing(item.DotOutline)
        removeDrawing(item.Dot)
        removeDrawing(item.Label)
    end
    table.clear(Runtime.SoundDrawPool)
    for _, item in ipairs(Runtime.FOWSpawnDrawPool) do
        removeDrawing(item.Dot)
        removeDrawing(item.Label)
    end
    table.clear(Runtime.FOWSpawnDrawPool)
    for _, item in ipairs(Runtime.ArrowPool) do
        removeDrawing(item.Outline)
        removeDrawing(item.Fill)
        removeDrawing(item.Dist)
    end
    table.clear(Runtime.ArrowPool)
    table.clear(Runtime.SoundEvents)
end

local function renderOffscreenArrows(cam, targets)
    if not HAS_DRAWING then
        return
    end
    if not (State.ESPEnabled and State.ESPOffscreenArrows and cam) then
        for _, item in ipairs(Runtime.ArrowPool) do
            if item.Outline then item.Outline.Visible = false end
            if item.Fill then item.Fill.Visible = false end
            if item.Dist then item.Dist.Visible = false end
        end
        return
    end

    local vp = cam.ViewportSize
    local center = vp * 0.5
    local radius = math.clamp(State.ESPArrowRadius or 190, 50, math.max(80, math.min(vp.X, vp.Y) * 0.48))
    local arrowSize = math.clamp(State.ESPArrowSize or 14, 8, 28)
    local margin = 12
    local camCF = cam.CFrame
    local slot = 0

    for _, t in ipairs(targets) do
        if not t.IsPVS and t.Distance <= State.ESPMaxDistance and (t.IsEnemy or State.ESPShowTeammates) then
            local pos = t.Root and t.Root.Position
            if isFiniteVector3(pos) then
                local sp, onScreen = cam:WorldToViewportPoint(pos)
                local inViewport = onScreen and sp.Z > 0.1
                    and sp.X >= margin and sp.X <= vp.X - margin
                    and sp.Y >= margin and sp.Y <= vp.Y - margin
                if not inViewport then
                    slot = slot + 1
                    if slot <= 16 then
                        local item = Runtime.ArrowPool[slot]
                        if not item then
                            item = {
                                Outline = newDrawing("Triangle", { Visible = false, Filled = false, Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.85 }),
                                Fill = newDrawing("Triangle", { Visible = false, Filled = true, Thickness = 1, Color = State.ESPEnemyColor, Transparency = 0.92 }),
                                Dist = newDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 11, Font = 2, Color = Color3.new(1, 1, 1) }),
                            }
                            Runtime.ArrowPool[slot] = item
                        end

                        local rel = camCF:PointToObjectSpace(pos)
                        local rawDir = Vector2.new(rel.X, rel.Z)
                        local dir2d = rawDir.Magnitude > 1e-4 and rawDir.Unit or Vector2.new(0, 1)
                        local perp = Vector2.new(-dir2d.Y, dir2d.X)

                        local tip = center + dir2d * radius
                        local baseCenter = tip - dir2d * arrowSize
                        local wingHalf = arrowSize * 0.58
                        local ptB = baseCenter + perp * wingHalf
                        local ptC = baseCenter - perp * wingHalf

                        local col = (t.Kind == "Zombie" and State.ESPZombieColor)
                            or (not t.IsEnemy and State.ESPTeammateColor)
                            or State.ESPEnemyColor

                        if item.Fill then
                            item.Fill.PointA = tip
                            item.Fill.PointB = ptB
                            item.Fill.PointC = ptC
                            item.Fill.Color = col
                            item.Fill.Visible = true
                        end
                        if item.Outline then
                            item.Outline.PointA = tip
                            item.Outline.PointB = ptB
                            item.Outline.PointC = ptC
                            item.Outline.Visible = true
                        end
                        if item.Dist then
                            if State.ESPDistance then
                                item.Dist.Text = string.format("%dm", math.floor(t.Distance + 0.5))
                                local labelPos = tip - dir2d * (arrowSize + 10)
                                item.Dist.Position = Vector2.new(labelPos.X, labelPos.Y - 6)
                                item.Dist.Color = col
                                item.Dist.Visible = true
                            else
                                item.Dist.Visible = false
                            end
                        end
                    end
                end
            end
        end
    end

    for idx = slot + 1, #Runtime.ArrowPool do
        local item = Runtime.ArrowPool[idx]
        if item.Outline then item.Outline.Visible = false end
        if item.Fill then item.Fill.Visible = false end
        if item.Dist then item.Dist.Visible = false end
    end
end

local function renderSoundAndFOWOverlays(cam)
    if not HAS_DRAWING then
        return
    end
    if not (State.ESPEnabled and State.ESPSoundEnabled) or not cam then
        for _, item in ipairs(Runtime.SoundDrawPool) do
            if item.DotOutline then item.DotOutline.Visible = false end
            if item.Dot then item.Dot.Visible = false end
            if item.Label then item.Label.Visible = false end
        end
    else
        local now = os.clock()
        local camPos = cam.CFrame.Position
        local slot = 0
        for i = #Runtime.SoundEvents, 1, -1 do
            local ev = Runtime.SoundEvents[i]
            if now >= ev.ExpiresAt then
                table.remove(Runtime.SoundEvents, i)
            else
                local dist = (ev.Pos - camPos).Magnitude
                if dist <= State.ESPMaxDistance then
                    local sp, onScreen = cam:WorldToViewportPoint(ev.Pos)
                    if onScreen and sp.Z > 0.1 then
                        slot = slot + 1
                        if slot <= 24 then
                            local item = Runtime.SoundDrawPool[slot]
                            if not item then
                                item = {
                                    DotOutline = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 2, NumSides = 14, Radius = 5, Color = Color3.new(0, 0, 0) }),
                                    Dot = newDrawing("Circle", { Visible = false, Filled = true, Thickness = 1, NumSides = 14, Radius = 3.5, Color = Color3.new(1, 1, 1) }),
                                    Label = newDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 12, Font = 2, Color = Color3.new(1, 1, 1) }),
                                }
                                Runtime.SoundDrawPool[slot] = item
                            end
                            local alpha = math.clamp((ev.ExpiresAt - now) / math.max(0.2, ev.ExpiresAt - ev.CreatedAt), 0.15, 1)
                            local p2 = Vector2.new(sp.X, sp.Y)
                            local rad = math.clamp(3 + alpha * 3, 2.5, 6)
                            if item.DotOutline then
                                item.DotOutline.Position = p2
                                item.DotOutline.Radius = rad + 1.2
                                item.DotOutline.Transparency = alpha * 0.85
                                item.DotOutline.Visible = true
                            end
                            if item.Dot then
                                item.Dot.Position = p2
                                item.Dot.Radius = rad
                                item.Dot.Color = ev.Color
                                item.Dot.Transparency = alpha
                                item.Dot.Visible = true
                            end
                            if item.Label then
                                item.Label.Text = string.format("%s - %dm", ev.Tag, math.floor(dist + 0.5))
                                item.Label.Position = Vector2.new(sp.X, sp.Y - rad - 14)
                                item.Label.Color = ev.Color
                                item.Label.Transparency = alpha
                                item.Label.Visible = true
                            end
                        end
                    end
                end
            end
        end
        for idx = slot + 1, #Runtime.SoundDrawPool do
            local item = Runtime.SoundDrawPool[idx]
            if item.DotOutline then item.DotOutline.Visible = false end
            if item.Dot then item.Dot.Visible = false end
            if item.Label then item.Label.Visible = false end
        end
    end

    if not (State.ESPEnabled and State.ESPFOWSpawn) or not cam then
        for _, item in ipairs(Runtime.FOWSpawnDrawPool) do
            if item.Dot then item.Dot.Visible = false end
            if item.Label then item.Label.Visible = false end
        end
    else
        local camPos = cam.CFrame.Position
        local slot = 0
        local list = Players:GetPlayers()
        if Participants and type(Participants.GetAll) == "function" then
            local ok, res = pcall(Participants.GetAll)
            if ok and type(res) == "table" then
                list = res
            end
        end
        if type(list) == "table" then
            for _, p in ipairs(list) do
                if p ~= LocalPlayer and isEnemyParticipant(p) and isModelAlive(nil, p) then
                    local model = resolveParticipantCharacter(p)
                    if not (model and isModelAlive(model, p)) then
                        local spawnPos = p:GetAttribute("PresentationSpawnPosition")
                        if isFiniteVector3(spawnPos) then
                            local dist = (spawnPos - camPos).Magnitude
                            if dist <= State.ESPMaxDistance then
                                local sp, onScreen = cam:WorldToViewportPoint(spawnPos + Vector3.new(0, 2, 0))
                                if onScreen and sp.Z > 0.1 then
                                    slot = slot + 1
                                    if slot <= 12 then
                                        local item = Runtime.FOWSpawnDrawPool[slot]
                                        if not item then
                                            item = {
                                                Dot = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 1.5, NumSides = 12, Radius = 5, Color = Color3.fromRGB(185, 185, 255), Transparency = 0.7 }),
                                                Label = newDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 12, Font = 2, Color = Color3.fromRGB(185, 185, 255), Transparency = 0.8 }),
                                            }
                                            Runtime.FOWSpawnDrawPool[slot] = item
                                        end
                                        local name = (Participants and type(Participants.DisplayName) == "function" and Participants.DisplayName(p)) or p.Name
                                        local p2 = Vector2.new(sp.X, sp.Y)
                                        if item.Dot then
                                            item.Dot.Position = p2
                                            item.Dot.Visible = true
                                        end
                                        if item.Label then
                                            item.Label.Text = string.format("%s - FOW SPAWN - %dm", name, math.floor(dist + 0.5))
                                            item.Label.Position = Vector2.new(sp.X, sp.Y - 16)
                                            item.Label.Visible = true
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        for idx = slot + 1, #Runtime.FOWSpawnDrawPool do
            local item = Runtime.FOWSpawnDrawPool[idx]
            if item.Dot then item.Dot.Visible = false end
            if item.Label then item.Label.Visible = false end
        end
    end
end

local function updateESP(cam)
    if not HAS_DRAWING then
        return
    end
    if not State.ESPEnabled or not cam then
        for _, pool in pairs(Runtime.ESPPools) do
            hideESPPool(pool)
        end
        hideSoundAndSpawnDrawings()
        return
    end

    local targets = collectTargets(State.ESPShowTeammates or not State.ESPTeamCheck, State.ESPZombies, State.ESPShowPVS)
    local activeKeys = {}
    local vp = cam.ViewportSize
    local camPos = cam.CFrame.Position

    for _, t in ipairs(targets) do
        if t.Distance <= State.ESPMaxDistance then
            local key = t.Model
            local pool = Runtime.ESPPools[key]
            if not pool then
                pool = createESPPool()
                Runtime.ESPPools[key] = pool
            end

            local x, y, w, h = computeBoxScreenRect(cam, t)
            if x then
                activeKeys[key] = true
                local color = State.ESPEnemyColor
                local wbTag = nil
                if t.Kind == "Zombie" then
                    color = State.ESPZombieColor
                elseif not t.IsEnemy then
                    color = State.ESPTeammateColor
                elseif (State.ESPVisibleOverride or State.ESPWallbangInfo) and not t.IsPVS then
                    local aimPos = t.Head and t.Head.Position or t.Root.Position
                    if isPositionVisible(camPos, aimPos, t.Model) then
                        if State.ESPVisibleOverride then
                            color = State.ESPVisibleColor
                        end
                    elseif State.ESPWallbangInfo then
                        local canHit, isWB, _, isLethal = evaluateShotToPart(camPos, aimPos, t.Model, t.Head and "Head" or "UpperTorso", t.Participant, true, "Any Damage")
                        if canHit and isWB then
                            wbTag = isLethal and " - WB KILL" or " - WB"
                            if State.ESPVisibleOverride then
                                color = State.ESPWallbangColor
                            end
                        end
                    end
                end

                if State.ESPBox then
                    if State.ESPBoxStyle == "Corner" then
                        if pool.BoxOutline then pool.BoxOutline.Visible = false end
                        if pool.Box then pool.Box.Visible = false end
                        local lenW = math.max(3, w * 0.25)
                        local lenH = math.max(3, h * 0.22)
                        local x2, y2 = x + w, y + h
                        local segs = {
                            { Vector2.new(x, y), Vector2.new(x + lenW, y) },
                            { Vector2.new(x, y), Vector2.new(x, y + lenH) },
                            { Vector2.new(x2, y), Vector2.new(x2 - lenW, y) },
                            { Vector2.new(x2, y), Vector2.new(x2, y + lenH) },
                            { Vector2.new(x, y2), Vector2.new(x + lenW, y2) },
                            { Vector2.new(x, y2), Vector2.new(x, y2 - lenH) },
                            { Vector2.new(x2, y2), Vector2.new(x2 - lenW, y2) },
                            { Vector2.new(x2, y2), Vector2.new(x2, y2 - lenH) },
                        }
                        for i = 1, 8 do
                            local outL = pool.CornerOutlines[i]
                            local inL = pool.Corners[i]
                            if outL and inL then
                                outL.From, outL.To, outL.Visible = segs[i][1], segs[i][2], true
                                inL.From, inL.To, inL.Color, inL.Visible = segs[i][1], segs[i][2], color, true
                            end
                        end
                    else
                        for i = 1, 8 do
                            if pool.CornerOutlines[i] then pool.CornerOutlines[i].Visible = false end
                            if pool.Corners[i] then pool.Corners[i].Visible = false end
                        end
                        if pool.BoxOutline and pool.Box then
                            pool.BoxOutline.Position = Vector2.new(x, y)
                            pool.BoxOutline.Size = Vector2.new(w, h)
                            pool.BoxOutline.Visible = true
                            pool.Box.Position = Vector2.new(x, y)
                            pool.Box.Size = Vector2.new(w, h)
                            pool.Box.Color = color
                            pool.Box.Visible = true
                        end
                    end
                else
                    if pool.BoxOutline then pool.BoxOutline.Visible = false end
                    if pool.Box then pool.Box.Visible = false end
                    for i = 1, 8 do
                        if pool.CornerOutlines[i] then pool.CornerOutlines[i].Visible = false end
                        if pool.Corners[i] then pool.Corners[i].Visible = false end
                    end
                end

                if State.ESPName and pool.Name then
                    local label = t.Name
                    if t.IsBot then label = label .. " - BOT" end
                    if t.IsPVS then label = label .. " - PVS" end
                    if wbTag then label = label .. wbTag end
                    pool.Name.Text = label
                    pool.Name.Position = Vector2.new(x + w * 0.5, y - 15)
                    pool.Name.Color = t.IsPVS and Color3.fromRGB(255, 225, 110) or Color3.new(1, 1, 1)
                    pool.Name.Visible = true
                elseif pool.Name then
                    pool.Name.Visible = false
                end

                if State.ESPHealth and pool.HealthBG and pool.HealthFill then
                    local hp, maxHp = getModelHealth(t.Model, t.Participant)
                    local frac = math.clamp(hp / maxHp, 0, 1)
                    local barW = 2.5
                    local barX = x - 6
                    local fillH = math.max(1, h * frac)
                    pool.HealthBG.Position = Vector2.new(barX - 1, y - 1)
                    pool.HealthBG.Size = Vector2.new(barW + 2, h + 2)
                    pool.HealthBG.Visible = true
                    pool.HealthFill.Position = Vector2.new(barX, y + (h - fillH))
                    pool.HealthFill.Size = Vector2.new(barW, fillH)
                    pool.HealthFill.Color = Color3.fromRGB(math.floor(255 * (1 - frac)), math.floor(255 * frac), 55)
                    pool.HealthFill.Visible = true
                else
                    if pool.HealthBG then pool.HealthBG.Visible = false end
                    if pool.HealthFill then pool.HealthFill.Visible = false end
                end

                if (State.ESPDistance or State.ESPWeapon) and pool.Info then
                    local parts = {}
                    if State.ESPWeapon then
                        local wpn = getEquippedWeaponLabel(t.Model, t.Participant)
                        if wpn then table.insert(parts, wpn) end
                    end
                    if State.ESPDistance then
                        table.insert(parts, string.format("%dm", math.floor(t.Distance + 0.5)))
                    end
                    pool.Info.Text = table.concat(parts, " - ")
                    pool.Info.Position = Vector2.new(x + w * 0.5, y + h + 2)
                    pool.Info.Visible = #parts > 0
                elseif pool.Info then
                    pool.Info.Visible = false
                end

                if State.ESPHeadDot and t.Head and pool.HeadDot and pool.HeadDotOutline then
                    local hsp, hon = cam:WorldToViewportPoint(t.Head.Position)
                    if hon and hsp.Z > 0.1 then
                        local pos2 = Vector2.new(hsp.X, hsp.Y)
                        local rad = math.clamp(h * 0.08, 2.2, 6)
                        pool.HeadDotOutline.Position = pos2
                        pool.HeadDotOutline.Radius = rad + 1
                        pool.HeadDotOutline.Visible = true
                        pool.HeadDot.Position = pos2
                        pool.HeadDot.Radius = rad
                        pool.HeadDot.Color = color
                        pool.HeadDot.Visible = true
                    else
                        pool.HeadDotOutline.Visible = false
                        pool.HeadDot.Visible = false
                    end
                else
                    if pool.HeadDotOutline then pool.HeadDotOutline.Visible = false end
                    if pool.HeadDot then pool.HeadDot.Visible = false end
                end

                if State.ESPTracers and pool.Tracer and pool.TracerOutline then
                    local originY = vp.Y
                    if State.ESPTracerOrigin == "Top" then
                        originY = 0
                    elseif State.ESPTracerOrigin == "Center" then
                        originY = vp.Y * 0.5
                    end
                    local fromVec = Vector2.new(vp.X * 0.5, originY)
                    local toVec = Vector2.new(x + w * 0.5, y + h)
                    pool.TracerOutline.From, pool.TracerOutline.To, pool.TracerOutline.Visible = fromVec, toVec, true
                    pool.Tracer.From, pool.Tracer.To, pool.Tracer.Color, pool.Tracer.Visible = fromVec, toVec, color, true
                else
                    if pool.TracerOutline then pool.TracerOutline.Visible = false end
                    if pool.Tracer then pool.Tracer.Visible = false end
                end

                if State.ESPSkeleton and not t.IsPVS then
                    for idx, pair in ipairs(SKELETON_LINKS) do
                        local line = pool.Skeleton[idx]
                        if line then
                            local pA = getCharacterPart(t.Model, pair[1])
                            local pB = getCharacterPart(t.Model, pair[2])
                            if pA and pB then
                                local sA, onA = cam:WorldToViewportPoint(pA.Position)
                                local sB, onB = cam:WorldToViewportPoint(pB.Position)
                                if (onA or onB) and sA.Z > 0.1 and sB.Z > 0.1 then
                                    line.From = Vector2.new(sA.X, sA.Y)
                                    line.To = Vector2.new(sB.X, sB.Y)
                                    line.Color = color
                                    line.Visible = true
                                else
                                    line.Visible = false
                                end
                            else
                                line.Visible = false
                            end
                        end
                    end
                else
                    for _, line in ipairs(pool.Skeleton) do
                        if line then line.Visible = false end
                    end
                end
            else
                hideESPPool(pool)
            end
        end
    end

    for key, pool in pairs(Runtime.ESPPools) do
        if not activeKeys[key] then
            if safeTypeof(key) ~= "Instance" or not key.Parent then
                destroyESPPool(pool)
                Runtime.ESPPools[key] = nil
            else
                hideESPPool(pool)
            end
        end
    end

    renderSoundAndFOWOverlays(cam)
    renderOffscreenArrows(cam, targets)
end

--// Aimbot Input & Camera Logic
local function isAimbotActive()
    if not State.AimbotEnabled or State.Unloaded then
        return false
    end
    if UserInputService:GetFocusedTextBox() ~= nil then
        return false
    end
    if State.AimbotKeyMode == "Always On" then
        return true
    elseif State.AimbotKeyMode == "Hold Right Click" then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif State.AimbotKeyMode == "Hold Left Click" then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    elseif State.AimbotKeyMode == "Custom Key" and safeTypeof(State.AimbotKey) == "EnumItem" then
        return UserInputService:IsKeyDown(State.AimbotKey)
    end
    return false
end

local function stepAimbot(dt)
    local cam = Workspace.CurrentCamera
    if not cam or not isAimbotActive() then
        return
    end
    if not isModelAlive(getLocalCharacterModel(), LocalPlayer) then
        return
    end

    local target, part, aimPos = findBestTarget({
        FOV = State.AimbotFOV,
        TargetPart = State.AimbotTargetPart,
        TeamCheck = State.AimbotTeamCheck,
        VisibleCheck = State.AimbotVisibleCheck,
        MultiPoint = State.AimbotMultiPoint,
        BodyFallback = State.AimbotBodyFallback,
        Wallbang = State.AimbotWallbang,
        WallbangMode = State.AimbotWallbangMode,
        TargetZombies = State.AimbotTargetZombies,
    })
    if not (target and part and aimPos) then
        return
    end

    Runtime.RecentAimTarget = target.Name
    Runtime.RecentAimTargetAt = os.clock()
    logAimAction("AIMBOT", target.Name, part.Name, State.AimbotMethod, target.Distance)

    if State.AimbotPrediction then
        local vel = part.AssemblyLinearVelocity
        if isFiniteVector3(vel) and vel.Magnitude < 250 then
            aimPos = aimPos + vel * State.AimbotPredictionScale
        end
    end

    if State.AimbotMethod == "Mouse (mousemoverel)" and type(mousemoverel) == "function" then
        local sp, onScreen = cam:WorldToViewportPoint(aimPos)
        if onScreen and sp.Z > 0.1 then
            local center = cam.ViewportSize * 0.5
            local dx = sp.X - center.X
            local dy = sp.Y - center.Y
            local smooth = math.max(1, State.AimbotSmoothness)
            local stepX = dx / smooth
            local stepY = dy / smooth
            if math.abs(stepX) >= 0.35 or math.abs(stepY) >= 0.35 then
                pcall(mousemoverel, stepX, stepY)
            end
        end
    else
        local camCF = cam.CFrame
        local dir = (aimPos - camCF.Position)
        if dir.Magnitude < 0.05 then
            return
        end
        local goalCF = CFrame.lookAt(camCF.Position, aimPos)
        local smooth = math.max(1, State.AimbotSmoothness)
        local alpha = (smooth <= 1.05) and 1 or math.clamp(1 - math.exp(-(math.max(dt, 1 / 240) * 60) / smooth), 0.02, 1)
        cam.CFrame = camCF:Lerp(goalCF, alpha)
    end
end

--// Hooks: Spread (Moving & Jumping), Silent Aim, Recoil, Movement, Camera, Smoke, Sound, Radar
local function shouldZeroSpreadForShot(bulletSelf)
    if State.NoSpread then
        return true
    end
    local moving, jumping = isLocalMovingOrJumping(bulletSelf)
    if State.NoJumpSpread and jumping then
        return true
    end
    if State.NoMoveSpread and moving then
        return true
    end
    return false
end

local function installHooks()
    if type(hookfunction) ~= "function" or type(newcclosure) ~= "function" then
        return false, "hookfunction/newcclosure unavailable"
    end

    local function tryHook(name, targetFn, hookFn)
        if type(targetFn) ~= "function" then
            return
        end
        local ok, origOrErr = pcall(hookfunction, targetFn, newcclosure(hookFn))
        if ok and type(origOrErr) == "function" then
            Runtime.HookOriginals[name] = { fn = targetFn, orig = origOrErr }
        end
        return ok and type(origOrErr) == "function" and origOrErr or nil
    end

    if BulletClass and type(BulletClass._performRaycast) == "function" then
        local origPerformRaycast
        origPerformRaycast = tryHook("PerformRaycast", BulletClass._performRaycast, function(self, spreadDeg, ...)
            if not State.HooksActive or type(origPerformRaycast) ~= "function" then
                return type(origPerformRaycast) == "function" and origPerformRaycast(self, spreadDeg, ...) or nil
            end

            local effectiveSpread = spreadDeg or 0
            if shouldZeroSpreadForShot(self) then
                effectiveSpread = 0
            end

            if State.SilentAimEnabled and self and self.Properties then
                local chance = State.SilentAimHitchance or 100
                if chance >= 100 or math.random(1, 100) <= chance then
                    local target, part, aimPos = findBestTarget({
                        FOV = State.SilentAimFOV,
                        TargetPart = State.SilentAimTargetPart,
                        TeamCheck = State.SilentAimTeamCheck,
                        VisibleCheck = State.SilentAimVisibleCheck,
                        MultiPoint = State.SilentAimMultiPoint,
                        BodyFallback = State.SilentAimBodyFallback,
                        Wallbang = State.SilentAimWallbang,
                        WallbangMode = State.SilentAimWallbangMode,
                        TargetZombies = State.SilentAimTargetZombies,
                    })
                    local cam = Workspace.CurrentCamera
                    if target and part and aimPos and cam and RaycastMod and type(RaycastMod.castThroughDistance) == "function" then
                        local vp = cam.ViewportSize * 0.5
                        local centerRay = cam:ViewportPointToRay(vp.X, vp.Y)
                        local origin = centerRay.Origin
                        local delta = aimPos - origin
                        if delta.Magnitude > 0.05 then
                            Runtime.RecentAimTarget = target.Name
                            Runtime.RecentAimTargetAt = os.clock()
                            logSilentAction(target.Name, part.Name, target.Distance)

                            local lookVec = delta.Unit
                            local ignore = (type(GetRayIgnore) == "function" and select(2, pcall(GetRayIgnore))) or {}
                            if type(ignore) ~= "table" then
                                ignore = {}
                            end
                            local range = self.Properties.Range or 500
                            local pen = self.Properties.Penetration or 0
                            local okHits, rawHits = pcall(RaycastMod.castThroughDistance, origin, lookVec * range, pen, ignore)
                            local out = {
                                Distance = range,
                                Origin = origin,
                                Direction = lookVec,
                                Hits = {},
                            }
                            local first = okHits and rawHits and rawHits[1]
                            if first and first.position then
                                out.Distance = (first.position - origin).Magnitude
                                for i = 1, #rawHits do
                                    local h = rawHits[i]
                                    if h.instance and h.material then
                                        table.insert(out.Hits, {
                                            Position = h.position,
                                            Instance = h.instance,
                                            Material = h.material.Name,
                                            Normal = h.normal or Vector3.new(0, 0, 0),
                                            Exit = (i % 2 == 0),
                                        })
                                    end
                                end
                            end
                            return out
                        end
                    end
                end
            end

            return origPerformRaycast(self, effectiveSpread, ...)
        end)
    end

    if BulletClass and type(BulletClass.getMovementSpreadForConfig) == "function" then
        local origMoveSpread
        origMoveSpread = tryHook("MoveSpread", BulletClass.getMovementSpreadForConfig, function(self, cfg, ...)
            if not State.HooksActive or type(origMoveSpread) ~= "function" then
                return type(origMoveSpread) == "function" and origMoveSpread(self, cfg, ...) or 0
            end
            if shouldZeroSpreadForShot(self) then
                return 0
            end
            return origMoveSpread(self, cfg, ...)
        end)
    end

    if CameraController and type(CameraController.setWeaponRecoil) == "function" then
        local origSetRecoil
        origSetRecoil = tryHook("SetRecoil", CameraController.setWeaponRecoil, function(profile, scale, ...)
            if type(origSetRecoil) ~= "function" then
                return nil
            end
            if State.HooksActive and State.NoRecoil and type(profile) == "table" then
                local zeroProfile = {
                    Damper = profile.Damper or 1,
                    Speed = profile.Speed or 1,
                    Value = Vector3.new(0, 0, 0),
                }
                return origSetRecoil(zeroProfile, 0, ...)
            end
            return origSetRecoil(profile, scale, ...)
        end)
    end

    if CameraController and type(CameraController.weaponKick) == "function" then
        local origWeaponKick
        origWeaponKick = tryHook("WeaponKick", CameraController.weaponKick, function(rotKick, posKick, ...)
            if State.HooksActive and State.NoRecoil then
                return
            end
            if type(origWeaponKick) == "function" then
                return origWeaponKick(rotKick, posKick, ...)
            end
        end)
    end

    if CharacterClass and type(CharacterClass.SampleInput) == "function" then
        local function setButtonBit(mask, bitVal, enabled)
            if MV2Buttons and type(MV2Buttons.with) == "function" then
                return MV2Buttons.with(mask, bitVal, enabled)
            end
            if enabled then
                return bit32.bor(mask, bitVal)
            end
            return bit32.band(mask, bit32.bnot(bitVal))
        end

        local JUMP_BIT = (MV2Buttons and MV2Buttons.Jump) or 1
        local DUCK_BIT = (MV2Buttons and MV2Buttons.Duck) or 2
        local SPRINT_BIT = (MV2Buttons and MV2Buttons.Sprint) or 16

        local origSampleInput
        origSampleInput = tryHook("SampleInput", CharacterClass.SampleInput, function(self, frameCtx, ...)
            if type(origSampleInput) ~= "function" then
                return nil
            end
            if not State.HooksActive or not self then
                return origSampleInput(self, frameCtx, ...)
            end

            local simState = frameCtx and frameCtx.State
            local onGround = simState and simState.OnGround
            local textFocused = UserInputService:GetFocusedTextBox() ~= nil

            if State.BhopEnabled and not textFocused and UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                if onGround then
                    self.JumpPulsePending = true
                    self.JumpPulseNeedsRelease = false
                else
                    self.JumpPulsePending = false
                    self.JumpPulseNeedsRelease = false
                end
            end

            if State.AutoSprintEnabled and not textFocused and not self.IsSprinting then
                self.IsSprinting = true
            end

            local cmd = origSampleInput(self, frameCtx, ...)
            if type(cmd) ~= "table" or textFocused then
                return cmd
            end

            local holdingSpace = UserInputService:IsKeyDown(Enum.KeyCode.Space)
            local curYaw = cmd.LookYaw or self.CurrentFrameLookYaw or 0
            local prevYaw = Runtime.LastAirYawByChar[self]
            Runtime.LastAirYawByChar[self] = curYaw

            if State.BhopEnabled and holdingSpace and simState then
                if simState.OnGround then
                    cmd.Buttons = setButtonBit(cmd.Buttons or 0, JUMP_BIT, true)
                else
                    cmd.Buttons = setButtonBit(cmd.Buttons or 0, JUMP_BIT, false)
                end
            end

            if State.EdgeJumpEnabled and simState and simState.OnGround and simState.Position and simState.Velocity then
                local vXZ = Vector3.new(simState.Velocity.X, 0, simState.Velocity.Z)
                if vXZ.Magnitude > 3.5 then
                    local probeStart = simState.Position + vXZ.Unit * 0.65
                    local filter = buildRayIgnoreList(nil)
                    local rp = RaycastParams.new()
                    rp.FilterType = Enum.RaycastFilterType.Exclude
                    rp.IgnoreWater = true
                    rp.FilterDescendantsInstances = filter
                    local okRay, hit = pcall(Workspace.Raycast, Workspace, probeStart, Vector3.new(0, -4.2, 0), rp)
                    if okRay and not hit then
                        cmd.Buttons = setButtonBit(cmd.Buttons or 0, JUMP_BIT, true)
                    end
                end
            end

            if State.CrouchJumpAssist and holdingSpace and simState and not simState.OnGround then
                cmd.Buttons = setButtonBit(cmd.Buttons or 0, DUCK_BIT, true)
            end

            if State.AutoSprintEnabled and cmd.Move and cmd.Move.Y < -0.1 then
                cmd.Buttons = setButtonBit(cmd.Buttons or 0, SPRINT_BIT, true)
            end

            if State.AutoStrafeEnabled and simState and not simState.OnGround and simState.MovementMode == "Walking" then
                local delta = prevYaw and math.atan2(math.sin(curYaw - prevYaw), math.cos(curYaw - prevYaw)) or 0
                if math.abs(delta) > 0.0001 then
                    cmd.Move = Vector2.new(delta < 0 and 1 or -1, 0)
                elseif simState.Velocity then
                    local vXZ = Vector3.new(simState.Velocity.X, 0, simState.Velocity.Z)
                    if vXZ.Magnitude > 2.0 then
                        local velDir = vXZ.Unit
                        local yawCF = CFrame.Angles(0, curYaw, 0)
                        local rightVec = yawCF.RightVector
                        local fwdVec = yawCF.LookVector
                        local perp = Vector3.new(-velDir.Z, 0, velDir.X)
                        local dotFwd = perp:Dot(fwdVec)
                        local sign = 1
                        if math.abs(dotFwd) > 0.05 then
                            sign = dotFwd >= 0 and 1 or -1
                        else
                            Runtime.AirStrafeFlip = -Runtime.AirStrafeFlip
                            sign = Runtime.AirStrafeFlip
                        end
                        local wish = perp * sign
                        cmd.Move = Vector2.new(math.clamp(wish:Dot(rightVec), -1, 1), math.clamp(-wish:Dot(fwdVec), -1, 1))
                    end
                end
            end

            if State.FastStopEnabled and simState and simState.OnGround and simState.Velocity and cmd.Move and cmd.Move.Magnitude < 0.05 and not holdingSpace then
                local vXZ = Vector3.new(simState.Velocity.X, 0, simState.Velocity.Z)
                if vXZ.Magnitude > 1.2 then
                    local yawCF = CFrame.Angles(0, curYaw, 0)
                    local rightVel = vXZ:Dot(yawCF.RightVector)
                    local fwdVel = vXZ:Dot(yawCF.LookVector)
                    cmd.Move = Vector2.new(
                        math.clamp(-rightVel / 6, -1, 1),
                        math.clamp(fwdVel / 6, -1, 1)
                    )
                end
            end

            return cmd
        end)
    end

    if CameraController and type(CameraController.updateCamera) == "function" then
        local origUpdateCamera
        origUpdateCamera = tryHook("CameraUpdate", CameraController.updateCamera, function(customCF, ...)
            local res = type(origUpdateCamera) == "function" and origUpdateCamera(customCF, ...) or nil
            if not State.HooksActive then
                return res
            end

            local cam = Workspace.CurrentCamera
            if not cam then
                return res
            end

            local localChar = getLocalCharacterModel()
            local isOwnGameplay = (
                cam.CameraType == Enum.CameraType.Custom
                and localChar ~= nil
                and isModelAlive(localChar, LocalPlayer)
                and cam.CameraSubject ~= nil
                and cam.CameraSubject:IsDescendantOf(localChar)
            )

            if State.FOVEnabled and isOwnGameplay then
                local nativeFov = cam.FieldOfView
                local isScopedZoom = nativeFov < 55
                if not (State.KeepScopeFOV and isScopedZoom) then
                    cam.FieldOfView = math.clamp(State.CustomFOV or 90, 40, 120)
                end
            end

            if State.ThirdPersonEnabled and isOwnGameplay then
                local eyeCF = cam.CFrame
                local dist = math.clamp(State.ThirdPersonDistance or 8, 3, 18)
                local targetPos = eyeCF.Position - eyeCF.LookVector * dist + eyeCF.UpVector * 0.85

                if not Runtime.ThirdPersonRayParams then
                    local rp = RaycastParams.new()
                    rp.FilterType = Enum.RaycastFilterType.Exclude
                    rp.IgnoreWater = true
                    Runtime.ThirdPersonRayParams = rp
                end

                local ignoreList = { localChar, cam }
                if type(GetRayIgnore) == "function" then
                    local okIg, gameIg = pcall(GetRayIgnore)
                    if okIg and type(gameIg) == "table" then
                        for _, item in ipairs(gameIg) do
                            table.insert(ignoreList, item)
                        end
                    end
                end
                Runtime.ThirdPersonRayParams.FilterDescendantsInstances = ignoreList

                local delta = targetPos - eyeCF.Position
                local okRay, hit = pcall(Workspace.Raycast, Workspace, eyeCF.Position, delta, Runtime.ThirdPersonRayParams)
                if okRay and hit and hit.Position then
                    local safeDist = math.max((hit.Position - eyeCF.Position).Magnitude - 0.5, 0.5)
                    targetPos = eyeCF.Position + delta.Unit * safeDist
                end

                cam.CFrame = CFrame.lookAt(targetPos, targetPos + eyeCF.LookVector, eyeCF.UpVector)
            end

            return res
        end)
    end

    if CreateVoxelSmoke and type(CreateVoxelSmoke.Create) == "function" then
        local origSmokeCreate
        origSmokeCreate = tryHook("SmokeCreate", CreateVoxelSmoke.Create, function(...)
            if State.HooksActive and State.NoSmoke then
                return
            end
            if type(origSmokeCreate) == "function" then
                return origSmokeCreate(...)
            end
        end)
    end

    if CreateVoxelSmoke and type(CreateVoxelSmoke.DoesRayIntersectActiveSmoke) == "function" then
        local origSmokeRay
        origSmokeRay = tryHook("SmokeRay", CreateVoxelSmoke.DoesRayIntersectActiveSmoke, function(...)
            if State.HooksActive and State.NoSmoke then
                return false
            end
            if type(origSmokeRay) == "function" then
                return origSmokeRay(...)
            end
            return false
        end)
    end

    if SoundClass and type(SoundClass.PlaySoundAtPosition) == "function" then
        local origPlayAtPos
        origPlayAtPos = tryHook("SoundPlayAtPos", SoundClass.PlaySoundAtPosition, function(self, opts, ...)
            if State.HooksActive and State.ESPEnabled and State.ESPSoundEnabled and type(opts) == "table" then
                local clsName = (type(opts.Class) == "string" and opts.Class ~= "" and opts.Class)
                    or (self and self.Sounds and self.Sounds.Name)
                    or ""
                pcall(recordSoundEvent, opts.Position, clsName, opts.Name, nil)
            end
            if type(origPlayAtPos) == "function" then
                return origPlayAtPos(self, opts, ...)
            end
        end)
    end

    if SoundClass and type(SoundClass.play) == "function" then
        local origSoundPlay
        origSoundPlay = tryHook("SoundPlay", SoundClass.play, function(self, opts, ...)
            local snd = type(origSoundPlay) == "function" and origSoundPlay(self, opts, ...) or nil
            if State.HooksActive and State.ESPEnabled and State.ESPSoundEnabled and type(opts) == "table" then
                pcall(function()
                    local parentInst = (snd and snd.Parent) or opts.Parent
                    if parentInst then
                        local pos = nil
                        if parentInst:IsA("BasePart") then
                            pos = parentInst.Position
                        elseif parentInst:IsA("Attachment") then
                            pos = parentInst.WorldPosition
                        elseif parentInst:IsA("Model") then
                            pos = parentInst:GetPivot().Position
                        end
                        if pos then
                            local clsName = (self and self.Sounds and self.Sounds.Name) or opts.Class or "Sound"
                            recordSoundEvent(pos, clsName, opts.Name, parentInst)
                        end
                    end
                end)
            end
            return snd
        end)
    end

    if RadarMod and type(RadarMod.UpdatePlayerIcons) == "function" then
        local origRadarUpdate
        origRadarUpdate = tryHook("RadarUpdate", RadarMod.UpdatePlayerIcons, function(self, ...)
            if State.HooksActive and State.RadarReveal and type(self) == "table" then
                if type(self.EnemyVisibilityCache) ~= "table" then
                    self.EnemyVisibilityCache = {}
                end
                local nowTick = tick()
                if type(self.Icons) == "table" then
                    for iconKey, _ in pairs(self.Icons) do
                        if type(iconKey) == "string" and string.sub(iconKey, -7) == "_Player" then
                            self.EnemyVisibilityCache[iconKey] = { Visible = true, UpdatedAt = nowTick }
                        end
                    end
                end
                if Participants and type(Participants.GetAll) == "function" and type(Participants.Key) == "function" then
                    local okList, list = pcall(Participants.GetAll)
                    if okList and type(list) == "table" then
                        for _, p in ipairs(list) do
                            local okKey, k = pcall(Participants.Key, p)
                            if okKey and k then
                                self.EnemyVisibilityCache[k .. "_Player"] = { Visible = true, UpdatedAt = nowTick }
                            end
                        end
                    end
                end
            end
            if type(origRadarUpdate) == "function" then
                return origRadarUpdate(self, ...)
            end
        end)
    end

    return true
end

--// Triggerbot
local function resolveHitTargetModel(hitPart)
    if not hitPart then
        return nil, nil, nil
    end
    local model = hitPart:FindFirstAncestorOfClass("Model")
    if not model or not isModelAlive(model, nil) then
        return nil, nil, nil
    end
    local zombieFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.SHELL_FOLDER or "HordeShells")
    local hitboxFolder = Workspace:FindFirstChild(HordeProtocol and HordeProtocol.HITBOX_FOLDER or "Horde")
    if State.TriggerbotZombies and ((zombieFolder and model:IsDescendantOf(zombieFolder)) or (hitboxFolder and model:IsDescendantOf(hitboxFolder))) then
        return model, nil, hitPart.Name
    end
    if not isModelActiveInWorld(model, nil) then
        return nil, nil, nil
    end
    local plr = Players:GetPlayerFromCharacter(model)
    if not plr and model.Name then
        plr = Players:FindFirstChild(model.Name)
    end
    if plr and plr ~= LocalPlayer and isModelAlive(model, plr) then
        if not State.TriggerbotTeamCheck or isEnemyParticipant(plr) then
            return model, plr, hitPart.Name
        end
    elseif model:GetAttribute("Bot") == true then
        local combatants = ReplicatedStorage:FindFirstChild("Combatants")
        local cid = model:GetAttribute("CombatantId")
        if combatants and cid ~= nil then
            for _, bot in ipairs(combatants:GetChildren()) do
                if bot:GetAttribute("CombatantId") == cid and isModelAlive(model, bot) then
                    if not State.TriggerbotTeamCheck or isEnemyParticipant(bot) then
                        return model, bot, hitPart.Name
                    end
                    break
                end
            end
        end
    end
    return nil, nil, nil
end

local function isTriggerbotActive()
    if not State.TriggerbotEnabled or State.Unloaded then
        return false
    end
    if UserInputService:GetFocusedTextBox() ~= nil or State.MenuOpen then
        return false
    end
    if State.TriggerbotKeyMode == "Always On" then
        return true
    elseif State.TriggerbotKeyMode == "Hold Key" and safeTypeof(State.TriggerbotKey) == "EnumItem" then
        return UserInputService:IsKeyDown(State.TriggerbotKey)
    elseif State.TriggerbotKeyMode == "Toggle Key" then
        return Runtime.TriggerToggled == true
    elseif State.TriggerbotKeyMode == "Hold Right Click" then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end
    return false
end

local function checkCrosshairTarget(cam)
    local vp = cam.ViewportSize * 0.5
    local ray = cam:ViewportPointToRay(vp.X, vp.Y)
    local filter = buildRayIgnoreList(nil)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    pcall(function()
        params.CollisionGroup = "Bullet"
    end)
    params.FilterDescendantsInstances = filter

    local curOrigin = ray.Origin
    local dir = ray.Direction.Unit
    local remaining = 600

    for _ = 1, 6 do
        local okRay, res = pcall(Workspace.Raycast, Workspace, curOrigin, dir * remaining, params)
        if not okRay or not res then
            return nil
        end
        local hit = res.Instance
        if isPartTransparentOrAccessory(hit) then
            table.insert(filter, hit)
            params.FilterDescendantsInstances = filter
            local step = (res.Position - curOrigin).Magnitude + 0.02
            remaining = remaining - step
            curOrigin = res.Position + dir * 0.02
        else
            local model = resolveHitTargetModel(hit)
            if model then
                return model
            end
            break
        end
    end

    if State.TriggerbotWallbang and RaycastMod and type(RaycastMod.castThroughDistance) == "function" then
        local wInfo = getCurrentWeaponWallbangInfo()
        local pen = wInfo and wInfo.Penetration or 0
        local maxRange = wInfo and wInfo.Range or 1200
        if pen > 0 then
            local okHits, rawHits = pcall(RaycastMod.castThroughDistance, ray.Origin, dir * math.min(600, maxRange), pen, buildRayIgnoreList(nil))
            if okHits and type(rawHits) == "table" and #rawHits > 0 then
                local wallCount = 0
                local lastWall = nil
                for _, h in ipairs(rawHits) do
                    local inst = h.instance
                    if inst then
                        local model, participant, partName = resolveHitTargetModel(inst)
                        if model then
                            if wallCount == 0 then
                                return model
                            end
                            local dist = h.position and (h.position - ray.Origin).Magnitude or 100
                            local estDmg = estimateHitDamage(wInfo, partName, dist, wallCount, model, participant)
                            local hp = select(1, getModelHealth(model, participant))
                            if State.TriggerbotWallbangMode == "Lethal Only" then
                                if estDmg >= hp then
                                    return model
                                end
                            elseif estDmg >= 1 then
                                return model
                            end
                            return nil
                        elseif inst ~= lastWall and not isPartTransparentOrAccessory(inst) then
                            lastWall = inst
                            wallCount = wallCount + 1
                        end
                    end
                end
            end
        end
    end
    return nil
end

--// Visuals System
local function captureProps(inst, propNames)
    local out = {}
    for _, p in ipairs(propNames) do
        local ok, val = pcall(function()
            return inst[p]
        end)
        if ok then
            out[p] = val
        end
    end
    return out
end

local function restoreProps(inst, saved)
    if not inst or not inst.Parent or type(saved) ~= "table" then
        return
    end
    for p, val in pairs(saved) do
        pcall(function()
            inst[p] = val
        end)
    end
end

local function ensureVisualBackupFolder()
    if Runtime.VisualBackupFolder and Runtime.VisualBackupFolder.Parent then
        return Runtime.VisualBackupFolder
    end
    local f = Instance.new("Folder")
    f.Name = "aevix_VisualBackups"
    f.Parent = ReplicatedStorage
    Runtime.VisualBackupFolder = f
    return f
end

local function getVisualGroupConfig(group)
    if group == "Enemy" then
        return {
            MatEnabled = State.EnemyMatEnabled,
            Material = State.EnemyMaterial,
            Color = State.EnemyColor,
            ChamsEnabled = State.EnemyChamsEnabled,
            ChamsWall = State.EnemyChamsWall,
            ChamsFill = State.EnemyChamsFill,
            ChamsOutline = State.EnemyChamsOutline,
            ChamsTransp = State.EnemyChamsTransp,
        }
    elseif group == "Team" then
        return {
            MatEnabled = State.TeamMatEnabled,
            Material = State.TeamMaterial,
            Color = State.TeamColor,
            ChamsEnabled = State.TeamChamsEnabled,
            ChamsWall = State.TeamChamsWall,
            ChamsFill = State.TeamChamsFill,
            ChamsOutline = State.TeamChamsOutline,
            ChamsTransp = State.TeamChamsTransp,
        }
    else
        return {
            MatEnabled = State.LocalMatEnabled,
            Material = State.LocalMaterial,
            Color = State.LocalColor,
            ChamsEnabled = State.LocalChamsEnabled,
            ChamsWall = false,
            ChamsFill = State.LocalChamsFill,
            ChamsOutline = State.LocalChamsOutline,
            ChamsTransp = State.LocalChamsTransp,
        }
    end
end

local function restoreModelVisuals(model)
    for part, backup in pairs(Runtime.VisualPartBackups) do
        if backup.Owner == model or not part.Parent then
            if part.Parent then
                pcall(function()
                    part.Material = backup.Material
                    part.Color = backup.Color
                    if backup.Transparency ~= nil then
                        part.Transparency = backup.Transparency
                    end
                    part.LocalTransparencyModifier = 0
                end)
            end
            Runtime.VisualPartBackups[part] = nil
        end
    end

    for sa, info in pairs(Runtime.VisualSABackups) do
        if info.Owner == model then
            if sa and sa.Parent and info.OrigParent and info.OrigParent.Parent then
                pcall(function()
                    sa.Parent = info.OrigParent
                end)
            end
            Runtime.VisualSABackups[sa] = nil
        end
    end

    local hl = Runtime.VisualHighlights[model]
    if hl then
        pcall(function()
            hl:Destroy()
        end)
        Runtime.VisualHighlights[model] = nil
    end

    Runtime.VisualAppliedModels[model] = nil
end

local function applyModelMaterialAndChams(model, cfg, forceTransp)
    if not model or not model.Parent then
        return
    end
    local matEnum = Enum.Material[cfg.Material] or Enum.Material.ForceField
    local backupFolder = nil

    if cfg.MatEnabled or (forceTransp ~= nil and forceTransp > 0.01) then
        for _, desc in ipairs(model:GetDescendants()) do
            if desc:IsA("BasePart") then
                local existing = Runtime.VisualPartBackups[desc]
                local baseTransp = existing and existing.Transparency or desc.Transparency
                if desc.Name ~= "HumanoidRootPart" and baseTransp < 0.98 then
                    if not existing then
                        Runtime.VisualPartBackups[desc] = {
                            Owner = model,
                            Material = desc.Material,
                            Color = desc.Color,
                            Transparency = desc.Transparency,
                        }
                        existing = Runtime.VisualPartBackups[desc]
                    end
                    if cfg.MatEnabled then
                        pcall(function()
                            desc.Material = matEnum
                            desc.Color = cfg.Color
                        end)
                    else
                        pcall(function()
                            desc.Material = existing.Material
                            desc.Color = existing.Color
                        end)
                    end
                    if forceTransp ~= nil then
                        pcall(function()
                            desc.Transparency = math.clamp(math.max(existing.Transparency, forceTransp), 0, 0.95)
                        end)
                    end
                end
            elseif cfg.MatEnabled and desc:IsA("SurfaceAppearance") then
                local p = desc.Parent
                if p and p:IsA("BasePart") then
                    if not Runtime.VisualSABackups[desc] then
                        Runtime.VisualSABackups[desc] = { Owner = model, OrigParent = p }
                    end
                    backupFolder = backupFolder or ensureVisualBackupFolder()
                    pcall(function()
                        desc.Parent = backupFolder
                    end)
                end
            end
        end
        if not cfg.MatEnabled then
            for sa, info in pairs(Runtime.VisualSABackups) do
                if info.Owner == model and sa and sa.Parent and info.OrigParent and info.OrigParent.Parent then
                    pcall(function()
                        sa.Parent = info.OrigParent
                    end)
                    Runtime.VisualSABackups[sa] = nil
                end
            end
        end
    else
        for part, backup in pairs(Runtime.VisualPartBackups) do
            if backup.Owner == model and part.Parent then
                pcall(function()
                    part.Material = backup.Material
                    part.Color = backup.Color
                    if backup.Transparency ~= nil then
                        part.Transparency = backup.Transparency
                    end
                end)
                Runtime.VisualPartBackups[part] = nil
            end
        end
        for sa, info in pairs(Runtime.VisualSABackups) do
            if info.Owner == model and sa and sa.Parent and info.OrigParent and info.OrigParent.Parent then
                pcall(function()
                    sa.Parent = info.OrigParent
                end)
                Runtime.VisualSABackups[sa] = nil
            end
        end
    end

    if cfg.ChamsEnabled then
        local hl = Runtime.VisualHighlights[model]
        if not hl or not hl.Parent then
            hl = model:FindFirstChild("aevix_Chams")
            if not hl then
                hl = Instance.new("Highlight")
                hl.Name = "aevix_Chams"
                hl.Parent = model
            end
            Runtime.VisualHighlights[model] = hl
        end
        pcall(function()
            hl.Adornee = model
            hl.FillColor = cfg.ChamsFill
            hl.FillTransparency = math.clamp(cfg.ChamsTransp or 0.45, 0, 1)
            hl.OutlineColor = cfg.ChamsOutline
            hl.OutlineTransparency = 0
            hl.DepthMode = cfg.ChamsWall and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
            hl.Enabled = true
        end)
    elseif Runtime.VisualHighlights[model] then
        pcall(function()
            Runtime.VisualHighlights[model]:Destroy()
        end)
        Runtime.VisualHighlights[model] = nil
    end

    Runtime.VisualAppliedModels[model] = true
end

local function applyHandsAndWeaponChams(cam, _, tpNow)
    if not cam then
        return
    end
    local handsActive = State.HandsChamsEnabled == true and not tpNow
    local weaponActive = State.WeaponChamsEnabled == true and not tpNow
    local handsMat = Enum.Material[State.HandsChamsMaterial] or Enum.Material.ForceField
    local weaponMat = Enum.Material[State.WeaponChamsMaterial] or Enum.Material.ForceField

    for _, child in ipairs(cam:GetChildren()) do
        if child:IsA("Model") then
            for _, desc in ipairs(child:GetDescendants()) do
                if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                    local isHand = isHandOrArmPart(desc)
                    local want = (isHand and handsActive) or ((not isHand) and weaponActive)
                    if want then
                        local existing = Runtime.VisualPartBackups[desc]
                        if not existing then
                            Runtime.VisualPartBackups[desc] = {
                                Owner = child,
                                Material = desc.Material,
                                Color = desc.Color,
                                Transparency = desc.Transparency,
                            }
                            existing = Runtime.VisualPartBackups[desc]
                        end
                        local mat = isHand and handsMat or weaponMat
                        local col = isHand and State.HandsChamsColor or State.WeaponChamsColor
                        local transp = isHand and (State.HandsChamsTransp or 0) or (State.WeaponChamsTransp or 0)
                        pcall(function()
                            desc.Material = mat
                            desc.Color = col
                            desc.Transparency = math.clamp(math.max(existing.Transparency or 0, transp), 0, 0.95)
                        end)
                    elseif Runtime.VisualPartBackups[desc] and Runtime.VisualPartBackups[desc].Owner == child then
                        local b = Runtime.VisualPartBackups[desc]
                        pcall(function()
                            desc.Material = b.Material
                            desc.Color = b.Color
                            if b.Transparency ~= nil then
                                desc.Transparency = b.Transparency
                            end
                        end)
                        Runtime.VisualPartBackups[desc] = nil
                    end
                elseif desc:IsA("SurfaceAppearance") then
                    local p = desc.Parent
                    if p and p:IsA("BasePart") then
                        local isHand = isHandOrArmPart(p)
                        local want = (isHand and handsActive) or ((not isHand) and weaponActive)
                        if want and not Runtime.VisualSABackups[desc] then
                            Runtime.VisualSABackups[desc] = { Owner = child, OrigParent = p }
                            local bf = ensureVisualBackupFolder()
                            pcall(function()
                                desc.Parent = bf
                            end)
                        end
                    end
                end
            end
        end
    end
end

local function restoreWorldVisuals()
    if Runtime.VisualOrigLighting then
        restoreProps(Lighting, Runtime.VisualOrigLighting)
        Runtime.VisualOrigLighting = nil
    end
    if Runtime.VisualLastSky and Runtime.VisualOrigSky then
        restoreProps(Runtime.VisualLastSky, Runtime.VisualOrigSky)
    end
    Runtime.VisualOrigSky = nil
    Runtime.VisualLastSky = nil

    if Runtime.VisualLastAtmos and Runtime.VisualOrigAtmos then
        restoreProps(Runtime.VisualLastAtmos, Runtime.VisualOrigAtmos)
    end
    Runtime.VisualOrigAtmos = nil
    Runtime.VisualLastAtmos = nil

    if Runtime.VisualCreatedAtmos then
        pcall(function()
            Runtime.VisualCreatedAtmos:Destroy()
        end)
        Runtime.VisualCreatedAtmos = nil
    end

    if Runtime.VisualLastCC and Runtime.VisualOrigCC then
        restoreProps(Runtime.VisualLastCC, Runtime.VisualOrigCC)
    end
    Runtime.VisualOrigCC = nil
    Runtime.VisualLastCC = nil

    if Runtime.VisualCreatedCC then
        pcall(function()
            Runtime.VisualCreatedCC:Destroy()
        end)
        Runtime.VisualCreatedCC = nil
    end
end

local function applyWorldVisuals()
    local sky = Lighting:FindFirstChildOfClass("Sky")
    if sky ~= Runtime.VisualLastSky then
        if Runtime.VisualLastSky and Runtime.VisualOrigSky then
            restoreProps(Runtime.VisualLastSky, Runtime.VisualOrigSky)
        end
        Runtime.VisualLastSky = sky
        Runtime.VisualOrigSky = sky and captureProps(sky, { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "CelestialBodiesShown" }) or nil
    end

    local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
    if atmos and atmos ~= Runtime.VisualCreatedAtmos and atmos ~= Runtime.VisualLastAtmos then
        if Runtime.VisualLastAtmos and Runtime.VisualOrigAtmos then
            restoreProps(Runtime.VisualLastAtmos, Runtime.VisualOrigAtmos)
        end
        Runtime.VisualLastAtmos = atmos
        Runtime.VisualOrigAtmos = captureProps(atmos, { "Color", "Decay", "Density", "Haze", "Glare" })
    end

    local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
    if cc and cc ~= Runtime.VisualCreatedCC and cc ~= Runtime.VisualLastCC then
        if Runtime.VisualLastCC and Runtime.VisualOrigCC then
            restoreProps(Runtime.VisualLastCC, Runtime.VisualOrigCC)
        end
        Runtime.VisualLastCC = cc
        Runtime.VisualOrigCC = captureProps(cc, { "TintColor", "Saturation", "Enabled" })
    end

    local anyWorld = State.SkyColorEnabled
        or State.AmbientEnabled
        or State.FogEnabled
        or State.NoFog
        or State.TimeEnabled
        or State.Fullbright
        or State.TintEnabled
        or math.abs(State.Saturation or 0) > 0.01

    if not anyWorld then
        restoreWorldVisuals()
        return
    end

    if not Runtime.VisualOrigLighting then
        Runtime.VisualOrigLighting = captureProps(Lighting, {
            "Ambient", "OutdoorAmbient", "ColorShift_Top",
            "FogColor", "FogEnd", "ClockTime",
            "Brightness", "GlobalShadows", "ExposureCompensation",
        })
    end
    local origL = Runtime.VisualOrigLighting

    Lighting.Ambient = State.AmbientEnabled and State.AmbientColor or origL.Ambient
    Lighting.OutdoorAmbient = State.AmbientEnabled and State.AmbientColor or origL.OutdoorAmbient
    Lighting.ColorShift_Top = State.SkyColorEnabled and State.SkyColor or origL.ColorShift_Top
    Lighting.ClockTime = State.TimeEnabled and State.ClockTime or origL.ClockTime
    Lighting.Brightness = State.Fullbright and 3.5 or origL.Brightness
    Lighting.GlobalShadows = (not State.Fullbright) and origL.GlobalShadows or false
    Lighting.ExposureCompensation = State.Fullbright and 0.3 or origL.ExposureCompensation

    if State.NoFog then
        Lighting.FogEnd = 100000
    elseif State.FogEnabled then
        Lighting.FogColor = State.FogColor
        Lighting.FogEnd = State.FogEnd
    else
        Lighting.FogColor = origL.FogColor
        Lighting.FogEnd = origL.FogEnd
    end

    if sky then
        if State.SkyColorEnabled then
            sky.SkyboxBk = ""
            sky.SkyboxDn = ""
            sky.SkyboxFt = ""
            sky.SkyboxLf = ""
            sky.SkyboxRt = ""
            sky.SkyboxUp = ""
            sky.CelestialBodiesShown = false
        elseif Runtime.VisualOrigSky then
            restoreProps(sky, Runtime.VisualOrigSky)
        end
    end

    local targetAtmos = Runtime.VisualLastAtmos or Runtime.VisualCreatedAtmos
    if (State.SkyColorEnabled or State.NoFog) and not targetAtmos then
        local a = Instance.new("Atmosphere")
        a.Name = "aevix_Atmosphere"
        a.Parent = Lighting
        Runtime.VisualCreatedAtmos = a
        targetAtmos = a
    end
    if targetAtmos and targetAtmos.Parent then
        local origA = Runtime.VisualOrigAtmos
        if State.SkyColorEnabled then
            targetAtmos.Color = State.SkyColor
            targetAtmos.Decay = State.SkyColor
            targetAtmos.Haze = State.NoFog and 0 or math.max(origA and origA.Haze or 0, 3.0)
            targetAtmos.Density = State.NoFog and 0 or math.max(origA and origA.Density or 0.25, 0.35)
        elseif State.NoFog then
            if origA then
                targetAtmos.Color = origA.Color
                targetAtmos.Decay = origA.Decay
            end
            targetAtmos.Haze = 0
            targetAtmos.Density = 0
        elseif origA then
            restoreProps(targetAtmos, origA)
        elseif targetAtmos == Runtime.VisualCreatedAtmos then
            targetAtmos:Destroy()
            Runtime.VisualCreatedAtmos = nil
        end
    end

    local wantCC = State.TintEnabled or math.abs(State.Saturation or 0) > 0.01
    local targetCC = Runtime.VisualLastCC or Runtime.VisualCreatedCC
    if wantCC and not targetCC then
        local c = Instance.new("ColorCorrectionEffect")
        c.Name = "aevix_ColorCorrection"
        c.Parent = Lighting
        Runtime.VisualCreatedCC = c
        targetCC = c
    end
    if targetCC and targetCC.Parent then
        local origC = Runtime.VisualOrigCC
        if wantCC then
            targetCC.Enabled = true
            targetCC.TintColor = State.TintEnabled and State.TintColor or (origC and origC.TintColor or Color3.new(1, 1, 1))
            targetCC.Saturation = (math.abs(State.Saturation or 0) > 0.01) and State.Saturation or (origC and origC.Saturation or 0)
        elseif origC then
            restoreProps(targetCC, origC)
        elseif targetCC == Runtime.VisualCreatedCC then
            targetCC:Destroy()
            Runtime.VisualCreatedCC = nil
        end
    end
end

local function restoreFirstPersonCharacter(localChar)
    if LocalPlayer then
        pcall(function()
            LocalPlayer.CameraMinZoomDistance = 0.5
            LocalPlayer.CameraMaxZoomDistance = 0.5
            LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
        end)
    end
    if CameraController and type(CameraController.setPerspective) == "function" and not State.MenuOpen then
        task.spawn(pcall, CameraController.setPerspective, true, false)
    end
    if localChar and localChar.Parent then
        for _, desc in ipairs(localChar:GetDescendants()) do
            if (desc:IsA("BasePart") or desc:IsA("Decal")) and not desc:FindFirstAncestorOfClass("Tool") then
                pcall(function()
                    desc.LocalTransparencyModifier = 1
                end)
            end
        end
    end
end

local function restoreAllVisuals()
    restoreWorldVisuals()

    for _, part in ipairs(Runtime.HiddenViewmodelParts) do
        if part and part.Parent then
            pcall(function()
                part.LocalTransparencyModifier = 0
            end)
        end
    end
    table.clear(Runtime.HiddenViewmodelParts)

    local copied = {}
    for m in pairs(Runtime.VisualAppliedModels) do
        table.insert(copied, m)
    end
    for _, m in ipairs(copied) do
        restoreModelVisuals(m)
    end

    if Runtime.VisualBackupFolder then
        pcall(function()
            Runtime.VisualBackupFolder:Destroy()
        end)
        Runtime.VisualBackupFolder = nil
    end

    if Runtime.NeedRestoreFirstPerson or Runtime.LastThirdPersonActive then
        Runtime.NeedRestoreFirstPerson = false
        Runtime.LastThirdPersonActive = false
        local localChar = getLocalCharacterModel()
        if isModelAlive(localChar, LocalPlayer) then
            restoreFirstPersonCharacter(localChar)
        end
    end
end

local function stepVisuals()
    applyWorldVisuals()

    local cam = Workspace.CurrentCamera
    local localChar = getLocalCharacterModel()
    local isOwnGameplay = (
        cam ~= nil
        and cam.CameraType == Enum.CameraType.Custom
        and localChar ~= nil
        and isModelAlive(localChar, LocalPlayer)
        and cam.CameraSubject ~= nil
        and cam.CameraSubject:IsDescendantOf(localChar)
    )

    for _, part in ipairs(Runtime.HiddenViewmodelParts) do
        if part and part.Parent then
            pcall(function()
                part.LocalTransparencyModifier = 0
            end)
        end
    end
    table.clear(Runtime.HiddenViewmodelParts)

    local tpNow = State.ThirdPersonEnabled == true and isOwnGameplay
    if tpNow then
        Runtime.LastThirdPersonActive = true
        if LocalPlayer and LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
            Runtime.NeedRestoreFirstPerson = true
        end
        if localChar then
            for _, desc in ipairs(localChar:GetDescendants()) do
                if (desc:IsA("BasePart") or desc:IsA("Decal")) and not desc:FindFirstAncestorOfClass("Tool") then
                    if desc:IsA("Decal") or (desc.Name ~= "HumanoidRootPart" and desc.Transparency < 0.98) then
                        desc.LocalTransparencyModifier = 0
                    end
                end
            end
        end
        if cam then
            for _, child in ipairs(cam:GetChildren()) do
                if child:IsA("Model") then
                    for _, desc in ipairs(child:GetDescendants()) do
                        if desc:IsA("BasePart") or desc:IsA("Decal") then
                            desc.LocalTransparencyModifier = 1
                            table.insert(Runtime.HiddenViewmodelParts, desc)
                        end
                    end
                end
            end
        end
    elseif Runtime.NeedRestoreFirstPerson or Runtime.LastThirdPersonActive then
        Runtime.NeedRestoreFirstPerson = false
        Runtime.LastThirdPersonActive = false
        if isModelAlive(localChar, LocalPlayer) then
            restoreFirstPersonCharacter(localChar)
        end
    end

    applyHandsAndWeaponChams(cam, isOwnGameplay, tpNow)

    local now = os.clock()
    if (now - (Runtime.LastVisualScanAt or 0)) < 0.12 then
        return
    end
    Runtime.LastVisualScanAt = now

    local activeModels = {}

    if localChar and isModelAlive(localChar, LocalPlayer) then
        local localCfg = getVisualGroupConfig("Local")
        if localCfg.MatEnabled or localCfg.ChamsEnabled then
            activeModels[localChar] = true
            applyModelMaterialAndChams(localChar, localCfg, nil)
        elseif Runtime.VisualAppliedModels[localChar] then
            restoreModelVisuals(localChar)
        end
    end

    local enemyCfg = getVisualGroupConfig("Enemy")
    local teamCfg = getVisualGroupConfig("Team")
    if enemyCfg.MatEnabled or enemyCfg.ChamsEnabled or teamCfg.MatEnabled or teamCfg.ChamsEnabled then
        local participants = collectTargets(true, false, false)
        for _, entry in ipairs(participants) do
            local m = entry.Model
            local cfg = entry.IsEnemy and enemyCfg or teamCfg
            if m and (cfg.MatEnabled or cfg.ChamsEnabled) then
                activeModels[m] = true
                applyModelMaterialAndChams(m, cfg, nil)
            elseif m and Runtime.VisualAppliedModels[m] then
                restoreModelVisuals(m)
            end
        end
    end

    if cam and not tpNow and (State.ViewmodelMatEnabled or (State.ViewmodelTransp or 0) > 0.01) then
        local vmCfg = {
            MatEnabled = State.ViewmodelMatEnabled,
            Material = State.ViewmodelMaterial,
            Color = State.ViewmodelColor,
            ChamsEnabled = false,
        }
        for _, child in ipairs(cam:GetChildren()) do
            if child:IsA("Model") then
                activeModels[child] = true
                applyModelMaterialAndChams(child, vmCfg, State.ViewmodelTransp or 0)
            end
        end
    end

    local toRestore = {}
    for m in pairs(Runtime.VisualAppliedModels) do
        if not activeModels[m] then
            table.insert(toRestore, m)
        end
    end
    for _, m in ipairs(toRestore) do
        restoreModelVisuals(m)
    end
end

local function stepOtherFeatures()
    local cam = Workspace.CurrentCamera
    stepVisuals()
    stepSkinchanger()
    stepInstantReload()
    pollKillLogs()

    if State.NoFlash and FlashEffect and type(FlashEffect.IsFlashed) == "function" and type(FlashEffect.CancelFlash) == "function" then
        local ok, flashed = pcall(FlashEffect.IsFlashed)
        if ok and flashed then
            pcall(FlashEffect.CancelFlash)
        end
    end

    if State.NoSmoke then
        local debris = Workspace:FindFirstChild("Debris")
        if debris and debris:FindFirstChildWhichIsA("Folder") then
            for _, child in ipairs(debris:GetChildren()) do
                if string.sub(child.Name, 1, 11) == "VoxelSmoke_" then
                    clearActiveSmokes()
                    break
                end
            end
        end
    end

    if isTriggerbotActive() and cam then
        local buyBlocked = Workspace:GetAttribute("GameState") == "Buy Period"
            or (GameState and type(GameState.GetState) == "function" and GameState.GetState() == "Buy Period")
        if not buyBlocked and isModelAlive(getLocalCharacterModel(), LocalPlayer) then
            local hitTarget = checkCrosshairTarget(cam)
            if not hitTarget and State.TriggerWithSilent and State.SilentAimEnabled and State.HooksActive then
                local sEntry = findBestTarget({
                    FOV = State.SilentAimFOV,
                    TargetPart = State.SilentAimTargetPart,
                    TeamCheck = State.TriggerbotTeamCheck or State.SilentAimTeamCheck,
                    VisibleCheck = State.SilentAimVisibleCheck,
                    MultiPoint = State.SilentAimMultiPoint,
                    BodyFallback = State.SilentAimBodyFallback,
                    Wallbang = State.SilentAimWallbang,
                    WallbangMode = State.SilentAimWallbangMode,
                    TargetZombies = State.TriggerbotZombies or State.SilentAimTargetZombies,
                })
                if sEntry then
                    hitTarget = sEntry.Model
                end
            end
            local now = os.clock()
            if hitTarget then
                if Runtime.TriggerHoverSince == 0 then
                    Runtime.TriggerHoverSince = now
                end
                if (now - Runtime.TriggerHoverSince) * 1000 >= State.TriggerbotDelayMs and (now - Runtime.LastTriggerShot) >= 0.09 then
                    Runtime.LastTriggerShot = now
                    if type(mouse1press) == "function" and type(mouse1release) == "function" then
                        task.spawn(function()
                            pcall(mouse1press)
                            task.wait(0.025)
                            pcall(mouse1release)
                        end)
                    end
                end
            else
                Runtime.TriggerHoverSince = 0
            end
        else
            Runtime.TriggerHoverSince = 0
        end
    else
        Runtime.TriggerHoverSince = 0
    end

    if HAS_DRAWING and cam then
        local vp = cam.ViewportSize
        local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        if Runtime.FOVCircleAim then
            Runtime.FOVCircleAim.Position = center
            Runtime.FOVCircleAim.Radius = math.clamp(tonumber(State.AimbotFOV) or 160, 10, 1200)
            Runtime.FOVCircleAim.Color = State.AimbotFOVColor or Color3.fromRGB(255, 255, 255)
            Runtime.FOVCircleAim.Visible = (State.AimbotEnabled and State.AimbotShowFOV) == true and not State.Unloaded
        end
        if Runtime.FOVCircleSilent then
            Runtime.FOVCircleSilent.Position = center
            Runtime.FOVCircleSilent.Radius = math.clamp(tonumber(State.SilentAimFOV) or 140, 10, 1200)
            Runtime.FOVCircleSilent.Color = State.SilentAimFOVColor or Color3.fromRGB(255, 110, 220)
            Runtime.FOVCircleSilent.Visible = (State.SilentAimEnabled and State.SilentAimShowFOV) == true and not State.Unloaded
        end
    end
end

local function updateMenuCursor(isMenuVisible)
    local show = HAS_DRAWING and isMenuVisible and State.MenuCursorEnabled and not State.Unloaded
    local pos = show and UserInputService:GetMouseLocation() or nil
    local parts = {
        Runtime.CursorOuterRing,
        Runtime.CursorInnerRing,
        Runtime.CursorCenterOutline,
        Runtime.CursorCenterDot,
    }
    for _, obj in ipairs(parts) do
        if obj then
            if show and pos then
                obj.Position = pos
                obj.Visible = true
            else
                obj.Visible = false
            end
        end
    end
end

--// Two-Column Groupbox UI Library
local LinoriaStyleUI = {}

local Palette = {
    WindowBg = Color3.fromRGB(16, 16, 22),
    TopBar = Color3.fromRGB(12, 12, 17),
    TabStrip = Color3.fromRGB(20, 20, 28),
    GroupBg = Color3.fromRGB(22, 22, 30),
    ControlBg = Color3.fromRGB(30, 30, 40),
    ControlHover = Color3.fromRGB(38, 38, 50),
    Border = Color3.fromRGB(48, 45, 66),
    Accent = Color3.fromRGB(148, 86, 255),
    AccentDark = Color3.fromRGB(98, 52, 185),
    Danger = Color3.fromRGB(215, 70, 92),
    Text = Color3.fromRGB(240, 240, 248),
    MutedText = Color3.fromRGB(152, 149, 172),
}

local WIN_SIZE = UDim2.new(0, 680, 0, 460)
local WIN_POS = UDim2.new(0.5, -340, 0.5, -230)
local MIN_WIN_SIZE = UDim2.new(0, 260, 0, 34)
local CHAM_MATERIALS = { "ForceField", "Neon", "Glass", "Metal", "SmoothPlastic" }
local SKIN_WEAR_OPTIONS = { "Factory New", "Minimal Wear", "Field-Tested", "Well-Worn", "Battle-Scarred" }

local COLOR_PRESETS = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(148, 86, 255),
    Color3.fromRGB(255, 75, 75),
    Color3.fromRGB(255, 110, 220),
    Color3.fromRGB(115, 255, 115),
    Color3.fromRGB(85, 175, 255),
    Color3.fromRGB(255, 205, 75),
    Color3.fromRGB(255, 130, 55),
}

local function corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 4)
    c.Parent = parent
    return c
end

local function stroke(parent, col, thick)
    local s = Instance.new("UIStroke")
    s.Color = col or Palette.Border
    s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function resolveGuiParent()
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and safeTypeof(res) == "Instance" then
            return res
        end
    end
    local okCore, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okCore and coreGui then
        local probe = Instance.new("Frame")
        local canParent = pcall(function()
            probe.Parent = coreGui
        end)
        probe:Destroy()
        if canParent then
            return coreGui
        end
    end
    if LocalPlayer then
        local okPg, pg = pcall(function()
            return LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        end)
        if okPg and pg then
            return pg
        end
    end
    return nil
end

function LinoriaStyleUI:CreateWindow(opts)
    opts = opts or {}
    local titleStr = opts.Title or "aevix  //  overlay"
    local parent = resolveGuiParent()
    if not parent then
        return nil
    end

    local old = parent:FindFirstChild("aevix_OverlayUI")
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "aevix_OverlayUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent
    Runtime.ScreenGui = gui

    local root = Instance.new("Frame")
    root.Name = "Window"
    root.Size = WIN_SIZE
    root.Position = WIN_POS
    root.BackgroundColor3 = Palette.WindowBg
    root.BorderSizePixel = 0
    root.ClipsDescendants = true
    root.ZIndex = 2
    root.Parent = gui
    corner(root, 5)
    stroke(root, Palette.Accent, 1)

    local topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Size = UDim2.new(1, 0, 0, 32)
    topBar.BackgroundColor3 = Palette.TopBar
    topBar.BorderSizePixel = 0
    topBar.ZIndex = 3
    topBar.Parent = root

    local topLine = Instance.new("Frame")
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.Position = UDim2.new(0, 0, 1, -1)
    topLine.BackgroundColor3 = Palette.Border
    topLine.BorderSizePixel = 0
    topLine.ZIndex = 4
    topLine.Parent = topBar

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -80, 1, 0)
    titleLbl.Position = UDim2.new(0, 12, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = titleStr
    titleLbl.TextColor3 = Palette.Text
    titleLbl.Font = Enum.Font.Code
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 4
    titleLbl.Parent = topBar

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 24, 0, 20)
    minBtn.Position = UDim2.new(1, -58, 0.5, -10)
    minBtn.BackgroundColor3 = Palette.ControlBg
    minBtn.Text = "-"
    minBtn.TextColor3 = Palette.Text
    minBtn.Font = Enum.Font.Code
    minBtn.TextSize = 14
    minBtn.AutoButtonColor = false
    minBtn.ZIndex = 5
    minBtn.Parent = topBar
    corner(minBtn, 3)
    stroke(minBtn, Palette.Border, 1)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 24, 0, 20)
    closeBtn.Position = UDim2.new(1, -30, 0.5, -10)
    closeBtn.BackgroundColor3 = Palette.ControlBg
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Palette.MutedText
    closeBtn.Font = Enum.Font.Code
    closeBtn.TextSize = 13
    closeBtn.AutoButtonColor = false
    closeBtn.ZIndex = 5
    closeBtn.Parent = topBar
    corner(closeBtn, 3)
    stroke(closeBtn, Palette.Border, 1)

    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.Size = UDim2.new(1, -16, 0, 30)
    tabBar.Position = UDim2.new(0, 8, 0, 38)
    tabBar.BackgroundColor3 = Palette.TabStrip
    tabBar.BorderSizePixel = 0
    tabBar.ZIndex = 3
    tabBar.Parent = root
    corner(tabBar, 4)
    stroke(tabBar, Palette.Border, 1)

    local tabListLayout = Instance.new("UIListLayout")
    tabListLayout.FillDirection = Enum.FillDirection.Horizontal
    tabListLayout.Padding = UDim.new(0, 4)
    tabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tabListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tabListLayout.Parent = tabBar

    local tabPad = Instance.new("UIPadding")
    tabPad.PaddingLeft = UDim.new(0, 4)
    tabPad.PaddingRight = UDim.new(0, 4)
    tabPad.Parent = tabBar

    local bodyHolder = Instance.new("Frame")
    bodyHolder.Name = "BodyHolder"
    bodyHolder.Size = UDim2.new(1, -16, 1, -76)
    bodyHolder.Position = UDim2.new(0, 8, 0, 72)
    bodyHolder.BackgroundTransparency = 1
    bodyHolder.ClipsDescendants = true
    bodyHolder.ZIndex = 3
    bodyHolder.Parent = root

    local dragging, dragOrigin, winOrigin = false, nil, nil
    addConnection(topBar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            if type(Runtime.CloseActiveDropdown) == "function" then
                pcall(Runtime.CloseActiveDropdown)
            end
            dragging = true
            dragOrigin = inp.Position
            winOrigin = root.Position
        end
    end))
    addConnection(UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dragOrigin
            root.Position = UDim2.new(
                winOrigin.X.Scale,
                winOrigin.X.Offset + d.X,
                winOrigin.Y.Scale,
                winOrigin.Y.Offset + d.Y
            )
        end
    end))
    addConnection(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))

    local function setMinimized(minim)
        if type(Runtime.CloseActiveDropdown) == "function" then
            pcall(Runtime.CloseActiveDropdown)
        end
        State.Minimized = minim
        if minim then
            tabBar.Visible = false
            bodyHolder.Visible = false
            topBar.Size = UDim2.new(1, 0, 1, 0)
            topLine.Visible = false
            minBtn.Text = "+"
            root.Size = MIN_WIN_SIZE
        else
            root.Size = WIN_SIZE
            topBar.Size = UDim2.new(1, 0, 0, 32)
            topLine.Visible = true
            minBtn.Text = "-"
            tabBar.Visible = true
            bodyHolder.Visible = true
        end
    end

    minBtn.MouseButton1Click:Connect(function()
        setMinimized(not State.Minimized)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        if type(Runtime.CloseActiveDropdown) == "function" then
            pcall(Runtime.CloseActiveDropdown)
        end
        State.MenuOpen = false
        root.Visible = false
    end)

    addConnection(UserInputService.InputBegan:Connect(function(inp, gp)
        if not gp and inp.KeyCode == State.MenuKey then
            if type(Runtime.CloseActiveDropdown) == "function" then
                pcall(Runtime.CloseActiveDropdown)
            end
            State.MenuOpen = not State.MenuOpen
            root.Visible = State.MenuOpen
        end
    end))

    local winObj = {
        Tabs = {},
        ActiveTab = nil,
        ScreenGui = gui,
        MainFrame = root,
        SetMinimized = setMinimized,
        ResetPosition = function()
            root.Position = WIN_POS
            if State.Minimized then
                setMinimized(false)
            else
                root.Size = WIN_SIZE
            end
        end,
    }

    function winObj:AddTab(tabName)
        local tabBtn = Instance.new("TextButton")
        tabBtn.Name = tabName .. "_Tab"
        tabBtn.Size = UDim2.new(0, 92, 1, -6)
        tabBtn.BackgroundColor3 = Palette.ControlBg
        tabBtn.BackgroundTransparency = 1
        tabBtn.Text = tabName
        tabBtn.TextColor3 = Palette.MutedText
        tabBtn.Font = Enum.Font.Code
        tabBtn.TextSize = 11
        tabBtn.AutoButtonColor = false
        tabBtn.ZIndex = 4
        tabBtn.Parent = tabBar
        corner(tabBtn, 3)

        local underline = Instance.new("Frame")
        underline.Size = UDim2.new(1, -12, 0, 2)
        underline.Position = UDim2.new(0, 6, 1, -2)
        underline.BackgroundColor3 = Palette.Accent
        underline.BorderSizePixel = 0
        underline.Visible = false
        underline.ZIndex = 5
        underline.Parent = tabBtn

        local page = Instance.new("ScrollingFrame")
        page.Name = tabName .. "_Page"
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = Palette.Accent
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.ZIndex = 4
        page.Parent = bodyHolder

        local leftCol = Instance.new("Frame")
        leftCol.Name = "LeftColumn"
        leftCol.Size = UDim2.new(0.5, -5, 0, 0)
        leftCol.Position = UDim2.new(0, 0, 0, 4)
        leftCol.AutomaticSize = Enum.AutomaticSize.Y
        leftCol.BackgroundTransparency = 1
        leftCol.ZIndex = 4
        leftCol.Parent = page

        local leftLayout = Instance.new("UIListLayout")
        leftLayout.Padding = UDim.new(0, 8)
        leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
        leftLayout.Parent = leftCol

        local rightCol = Instance.new("Frame")
        rightCol.Name = "RightColumn"
        rightCol.Size = UDim2.new(0.5, -5, 0, 0)
        rightCol.Position = UDim2.new(0.5, 5, 0, 4)
        rightCol.AutomaticSize = Enum.AutomaticSize.Y
        rightCol.BackgroundTransparency = 1
        rightCol.ZIndex = 4
        rightCol.Parent = page

        local rightLayout = Instance.new("UIListLayout")
        rightLayout.Padding = UDim.new(0, 8)
        rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
        rightLayout.Parent = rightCol

        local pagePad = Instance.new("UIPadding")
        pagePad.PaddingBottom = UDim.new(0, 18)
        pagePad.Parent = page

        local tabRec = {
            Button = tabBtn,
            Underline = underline,
            Page = page,
        }

        local function activate()
            if type(Runtime.CloseActiveDropdown) == "function" then
                pcall(Runtime.CloseActiveDropdown)
            end
            for _, t in ipairs(winObj.Tabs) do
                t.Page.Visible = false
                t.Underline.Visible = false
                t.Button.BackgroundTransparency = 1
                t.Button.TextColor3 = Palette.MutedText
            end
            page.Visible = true
            underline.Visible = true
            tabBtn.BackgroundTransparency = 0
            tabBtn.TextColor3 = Palette.Text
            winObj.ActiveTab = tabRec
        end

        tabBtn.MouseButton1Click:Connect(activate)
        table.insert(winObj.Tabs, tabRec)
        if #winObj.Tabs == 1 then
            activate()
        end

        local function makeGroupbox(parentCol, boxTitle)
            local box = Instance.new("Frame")
            box.Name = boxTitle .. "_Groupbox"
            box.Size = UDim2.new(1, 0, 0, 0)
            box.AutomaticSize = Enum.AutomaticSize.Y
            box.BackgroundColor3 = Palette.GroupBg
            box.BorderSizePixel = 0
            box.ZIndex = 5
            box.Parent = parentCol
            corner(box, 4)
            stroke(box, Palette.Border, 1)

            local header = Instance.new("TextLabel")
            header.Size = UDim2.new(1, -16, 0, 22)
            header.Position = UDim2.new(0, 8, 0, 2)
            header.BackgroundTransparency = 1
            header.Text = string.upper(boxTitle)
            header.TextColor3 = Palette.Accent
            header.Font = Enum.Font.Code
            header.TextSize = 11
            header.TextXAlignment = Enum.TextXAlignment.Left
            header.ZIndex = 6
            header.Parent = box

            local sep = Instance.new("Frame")
            sep.Size = UDim2.new(1, -12, 0, 1)
            sep.Position = UDim2.new(0, 6, 0, 24)
            sep.BackgroundColor3 = Palette.Border
            sep.BorderSizePixel = 0
            sep.ZIndex = 6
            sep.Parent = box

            local items = Instance.new("Frame")
            items.Size = UDim2.new(1, -12, 0, 0)
            items.Position = UDim2.new(0, 6, 0, 29)
            items.AutomaticSize = Enum.AutomaticSize.Y
            items.BackgroundTransparency = 1
            items.ZIndex = 6
            items.Parent = box

            local itemsLayout = Instance.new("UIListLayout")
            itemsLayout.Padding = UDim.new(0, 5)
            itemsLayout.SortOrder = Enum.SortOrder.LayoutOrder
            itemsLayout.Parent = items

            local itemsPad = Instance.new("UIPadding")
            itemsPad.PaddingBottom = UDim.new(0, 8)
            itemsPad.Parent = items

            local gbAPI = {}

            function gbAPI:AddToggle(label, defaultVal, callback)
                local val = defaultVal or false

                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 0, 22)
                btn.BackgroundTransparency = 1
                btn.Text = ""
                btn.AutoButtonColor = false
                btn.ZIndex = 7
                btn.Parent = items

                local boxTick = Instance.new("Frame")
                boxTick.Size = UDim2.new(0, 14, 0, 14)
                boxTick.Position = UDim2.new(0, 2, 0.5, -7)
                boxTick.BackgroundColor3 = val and Palette.Accent or Palette.ControlBg
                boxTick.BorderSizePixel = 0
                boxTick.ZIndex = 8
                boxTick.Parent = btn
                corner(boxTick, 3)
                stroke(boxTick, val and Palette.Accent or Palette.Border, 1)

                local checkMark = Instance.new("TextLabel")
                checkMark.Size = UDim2.new(1, 0, 1, 0)
                checkMark.BackgroundTransparency = 1
                checkMark.Text = val and "v" or ""
                checkMark.TextColor3 = Color3.new(1, 1, 1)
                checkMark.Font = Enum.Font.Code
                checkMark.TextSize = 11
                checkMark.ZIndex = 9
                checkMark.Parent = boxTick

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -24, 1, 0)
                lbl.Position = UDim2.new(0, 22, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = label
                lbl.TextColor3 = val and Palette.Text or Palette.MutedText
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 12
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = btn

                btn.MouseButton1Click:Connect(function()
                    val = not val
                    boxTick.BackgroundColor3 = val and Palette.Accent or Palette.ControlBg
                    checkMark.Text = val and "v" or ""
                    lbl.TextColor3 = val and Palette.Text or Palette.MutedText
                    logToggle(label, val)
                    if type(callback) == "function" then
                        pcall(callback, val)
                    end
                end)
            end

            function gbAPI:AddSlider(label, minV, maxV, defaultV, callback)
                local cur = math.clamp(defaultV or minV, minV, maxV)

                local holder = Instance.new("Frame")
                holder.Size = UDim2.new(1, 0, 0, 32)
                holder.BackgroundTransparency = 1
                holder.ZIndex = 7
                holder.Parent = items

                local topRow = Instance.new("Frame")
                topRow.Size = UDim2.new(1, 0, 0, 15)
                topRow.BackgroundTransparency = 1
                topRow.ZIndex = 8
                topRow.Parent = holder

                local nameLbl = Instance.new("TextLabel")
                nameLbl.Size = UDim2.new(0.7, 0, 1, 0)
                nameLbl.BackgroundTransparency = 1
                nameLbl.Text = label
                nameLbl.TextColor3 = Palette.MutedText
                nameLbl.Font = Enum.Font.Code
                nameLbl.TextSize = 11
                nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                nameLbl.ZIndex = 8
                nameLbl.Parent = topRow

                local numLbl = Instance.new("TextLabel")
                numLbl.Size = UDim2.new(0.3, 0, 1, 0)
                numLbl.Position = UDim2.new(0.7, 0, 0, 0)
                numLbl.BackgroundTransparency = 1
                numLbl.Text = tostring(cur)
                numLbl.TextColor3 = Palette.Text
                numLbl.Font = Enum.Font.Code
                numLbl.TextSize = 11
                numLbl.TextXAlignment = Enum.TextXAlignment.Right
                numLbl.ZIndex = 8
                numLbl.Parent = topRow

                local bar = Instance.new("TextButton")
                bar.Size = UDim2.new(1, 0, 0, 10)
                bar.Position = UDim2.new(0, 0, 0, 18)
                bar.BackgroundColor3 = Palette.ControlBg
                bar.BorderSizePixel = 0
                bar.Text = ""
                bar.AutoButtonColor = false
                bar.ZIndex = 8
                bar.Parent = holder
                corner(bar, 3)
                stroke(bar, Palette.Border, 1)

                local fill = Instance.new("Frame")
                local initFrac = (cur - minV) / math.max(0.001, maxV - minV)
                fill.Size = UDim2.new(initFrac, 0, 1, 0)
                fill.BackgroundColor3 = Palette.Accent
                fill.BorderSizePixel = 0
                fill.ZIndex = 9
                fill.Parent = bar
                corner(fill, 3)

                local draggingSlider = false
                local function applyX(px)
                    local a = math.clamp((px - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
                    cur = math.floor((minV + (maxV - minV) * a) * 10 + 0.5) / 10
                    fill.Size = UDim2.new(a, 0, 1, 0)
                    numLbl.Text = tostring(cur)
                    if type(callback) == "function" then
                        pcall(callback, cur)
                    end
                end

                addConnection(bar.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        draggingSlider = true
                        applyX(inp.Position.X)
                    end
                end))
                addConnection(UserInputService.InputChanged:Connect(function(inp)
                    if draggingSlider and inp.UserInputType == Enum.UserInputType.MouseMovement then
                        applyX(inp.Position.X)
                    end
                end))
                addConnection(UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        draggingSlider = false
                    end
                end))
            end

            function gbAPI:AddDropdown(label, listOpts, defaultOpt, callback)
                local chosen = defaultOpt or listOpts[1]
                local open = false

                local holder = Instance.new("Frame")
                holder.Size = UDim2.new(1, 0, 0, 38)
                holder.BackgroundTransparency = 1
                holder.ZIndex = 7
                holder.Parent = items

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 0, 14)
                lbl.BackgroundTransparency = 1
                lbl.Text = label
                lbl.TextColor3 = Palette.MutedText
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 11
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = holder

                local ddBtn = Instance.new("TextButton")
                ddBtn.Size = UDim2.new(1, 0, 0, 22)
                ddBtn.Position = UDim2.new(0, 0, 0, 15)
                ddBtn.BackgroundColor3 = Palette.ControlBg
                ddBtn.BorderSizePixel = 0
                ddBtn.Text = "  " .. tostring(chosen)
                ddBtn.TextColor3 = Palette.Text
                ddBtn.Font = Enum.Font.Code
                ddBtn.TextSize = 11
                ddBtn.TextXAlignment = Enum.TextXAlignment.Left
                ddBtn.AutoButtonColor = false
                ddBtn.ZIndex = 8
                ddBtn.Parent = holder
                corner(ddBtn, 3)
                stroke(ddBtn, Palette.Border, 1)

                local chev = Instance.new("TextLabel")
                chev.Size = UDim2.new(0, 16, 1, 0)
                chev.Position = UDim2.new(1, -18, 0, 0)
                chev.BackgroundTransparency = 1
                chev.Text = "v"
                chev.TextColor3 = Palette.Accent
                chev.Font = Enum.Font.Code
                chev.TextSize = 11
                chev.ZIndex = 9
                chev.Parent = ddBtn

                local maxVisible = 8
                local visibleCount = math.min(#listOpts, maxVisible)
                local popupH = visibleCount * 22 + 6
                local popup = Instance.new("ScrollingFrame")
                popup.Size = UDim2.new(0, 160, 0, popupH)
                popup.BackgroundColor3 = Palette.TopBar
                popup.BorderSizePixel = 0
                popup.ScrollBarThickness = 3
                popup.ScrollBarImageColor3 = Palette.Accent
                popup.CanvasSize = UDim2.new(0, 0, 0, #listOpts * 22 + 6)
                popup.Visible = false
                popup.ZIndex = 50
                popup.Parent = gui
                corner(popup, 4)
                stroke(popup, Palette.Accent, 1)

                local popLayout = Instance.new("UIListLayout")
                popLayout.Padding = UDim.new(0, 2)
                popLayout.SortOrder = Enum.SortOrder.LayoutOrder
                popLayout.Parent = popup

                local popPad = Instance.new("UIPadding")
                popPad.PaddingTop = UDim.new(0, 3)
                popPad.PaddingBottom = UDim.new(0, 3)
                popPad.PaddingLeft = UDim.new(0, 3)
                popPad.PaddingRight = UDim.new(0, 3)
                popPad.Parent = popup

                local function closePop()
                    open = false
                    popup.Visible = false
                    chev.Text = "v"
                    if Runtime.CloseActiveDropdown == closePop then
                        Runtime.CloseActiveDropdown = nil
                    end
                end

                local function openPop()
                    if type(Runtime.CloseActiveDropdown) == "function" and Runtime.CloseActiveDropdown ~= closePop then
                        pcall(Runtime.CloseActiveDropdown)
                    end
                    local ap = ddBtn.AbsolutePosition
                    local asz = ddBtn.AbsoluteSize
                    popup.Size = UDim2.new(0, asz.X, 0, popupH)
                    popup.Position = UDim2.fromOffset(ap.X, ap.Y + asz.Y + 2)
                    open = true
                    popup.Visible = true
                    chev.Text = "^"
                    Runtime.CloseActiveDropdown = closePop
                end

                local btns = {}
                for _, itemVal in ipairs(listOpts) do
                    local ob = Instance.new("TextButton")
                    ob.Size = UDim2.new(1, -6, 0, 20)
                    ob.BackgroundColor3 = (itemVal == chosen) and Palette.Accent or Palette.ControlBg
                    ob.BorderSizePixel = 0
                    ob.Text = tostring(itemVal)
                    ob.TextColor3 = Color3.new(1, 1, 1)
                    ob.Font = Enum.Font.Code
                    ob.TextSize = 11
                    ob.AutoButtonColor = false
                    ob.ZIndex = 52
                    ob.Parent = popup
                    corner(ob, 3)
                    btns[itemVal] = ob

                    ob.MouseButton1Click:Connect(function()
                        chosen = itemVal
                        ddBtn.Text = "  " .. tostring(chosen)
                        for k, b in pairs(btns) do
                            b.BackgroundColor3 = (k == chosen) and Palette.Accent or Palette.ControlBg
                        end
                        closePop()
                        pushDebugLog("SELECT", string.format("%s -> %s", tostring(label), tostring(chosen)))
                        if type(callback) == "function" then
                            pcall(callback, chosen)
                        end
                    end)
                end

                ddBtn.MouseButton1Click:Connect(function()
                    if open then
                        closePop()
                    else
                        openPop()
                    end
                end)
            end

            function gbAPI:AddInput(label, placeholder, defaultText, callback)
                local holder = Instance.new("Frame")
                holder.Size = UDim2.new(1, 0, 0, 38)
                holder.BackgroundTransparency = 1
                holder.ZIndex = 7
                holder.Parent = items

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 0, 14)
                lbl.BackgroundTransparency = 1
                lbl.Text = label
                lbl.TextColor3 = Palette.MutedText
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 11
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = holder

                local boxIn = Instance.new("TextBox")
                boxIn.Size = UDim2.new(1, 0, 0, 22)
                boxIn.Position = UDim2.new(0, 0, 0, 15)
                boxIn.BackgroundColor3 = Palette.ControlBg
                boxIn.BorderSizePixel = 0
                boxIn.Text = tostring(defaultText or "")
                boxIn.PlaceholderText = tostring(placeholder or "")
                boxIn.PlaceholderColor3 = Palette.MutedText
                boxIn.TextColor3 = Palette.Text
                boxIn.Font = Enum.Font.Code
                boxIn.TextSize = 11
                boxIn.TextXAlignment = Enum.TextXAlignment.Left
                boxIn.ClearTextOnFocus = false
                boxIn.ZIndex = 8
                boxIn.Parent = holder
                corner(boxIn, 3)
                stroke(boxIn, Palette.Border, 1)

                local pad = Instance.new("UIPadding")
                pad.PaddingLeft = UDim.new(0, 6)
                pad.PaddingRight = UDim.new(0, 6)
                pad.Parent = boxIn

                boxIn.FocusLost:Connect(function()
                    if type(callback) == "function" then
                        pcall(callback, boxIn.Text)
                    end
                end)
            end

            function gbAPI:AddColorPicker(label, defaultCol, callback)
                local curCol = safeTypeof(defaultCol) == "Color3" and defaultCol or Color3.fromRGB(255, 255, 255)
                local h, s, v = Color3.toHSV(curCol)
                if h ~= h then h = 0 end
                if s ~= s then s = 0 end
                if v ~= v then v = 1 end

                local row = Instance.new("Frame")
                row.Size = UDim2.new(1, 0, 0, 22)
                row.BackgroundTransparency = 1
                row.ZIndex = 7
                row.Parent = items

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -34, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = label
                lbl.TextColor3 = Palette.MutedText
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 12
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = row

                local chip = Instance.new("TextButton")
                chip.Size = UDim2.new(0, 26, 0, 16)
                chip.Position = UDim2.new(1, -28, 0.5, -8)
                chip.BackgroundColor3 = curCol
                chip.BorderSizePixel = 0
                chip.Text = ""
                chip.AutoButtonColor = false
                chip.ZIndex = 8
                chip.Parent = row
                corner(chip, 3)
                stroke(chip, Palette.Border, 1)

                local popW, popH = 216, 168
                local pop = Instance.new("Frame")
                pop.Size = UDim2.new(0, popW, 0, popH)
                pop.BackgroundColor3 = Palette.TopBar
                pop.BorderSizePixel = 0
                pop.Visible = false
                pop.ZIndex = 55
                pop.Parent = gui
                corner(pop, 4)
                stroke(pop, Palette.Accent, 1)

                local popHeader = Instance.new("Frame")
                popHeader.Size = UDim2.new(1, 0, 0, 22)
                popHeader.BackgroundColor3 = Palette.ControlBg
                popHeader.BorderSizePixel = 0
                popHeader.ZIndex = 56
                popHeader.Parent = pop
                corner(popHeader, 4)

                local popTitle = Instance.new("TextLabel")
                popTitle.Size = UDim2.new(1, -28, 1, 0)
                popTitle.Position = UDim2.new(0, 8, 0, 0)
                popTitle.BackgroundTransparency = 1
                popTitle.Text = label
                popTitle.TextColor3 = Palette.Text
                popTitle.Font = Enum.Font.Code
                popTitle.TextSize = 11
                popTitle.TextXAlignment = Enum.TextXAlignment.Left
                popTitle.ZIndex = 57
                popTitle.Parent = popHeader

                local popCloseX = Instance.new("TextButton")
                popCloseX.Size = UDim2.new(0, 18, 0, 18)
                popCloseX.Position = UDim2.new(1, -20, 0.5, -9)
                popCloseX.BackgroundColor3 = Palette.Danger
                popCloseX.BorderSizePixel = 0
                popCloseX.Text = "X"
                popCloseX.TextColor3 = Color3.new(1, 1, 1)
                popCloseX.Font = Enum.Font.Code
                popCloseX.TextSize = 11
                popCloseX.AutoButtonColor = false
                popCloseX.ZIndex = 58
                popCloseX.Parent = popHeader
                corner(popCloseX, 3)

                local wheel = Instance.new("Frame")
                wheel.Size = UDim2.new(0, 96, 0, 96)
                wheel.Position = UDim2.new(0, 10, 0, 28)
                wheel.BackgroundColor3 = Color3.new(1, 1, 1)
                wheel.BorderSizePixel = 0
                wheel.ZIndex = 56
                wheel.Parent = pop
                corner(wheel, 48)
                stroke(wheel, Palette.Border, 1)

                local wGrad = Instance.new("UIGradient")
                wGrad.Rotation = 0
                wGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
                    ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
                    ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
                    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
                    ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                    ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
                    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
                })
                wGrad.Parent = wheel

                local knob = Instance.new("Frame")
                knob.Size = UDim2.new(0, 8, 0, 8)
                knob.AnchorPoint = Vector2.new(0.5, 0.5)
                knob.Position = UDim2.new(0.5, 0, 0.5, 0)
                knob.BackgroundColor3 = Color3.new(1, 1, 1)
                knob.BorderSizePixel = 0
                knob.ZIndex = 58
                knob.Parent = wheel
                corner(knob, 4)
                stroke(knob, Color3.new(0, 0, 0), 1.5)

                local wheelHit = Instance.new("TextButton")
                wheelHit.Size = UDim2.new(1, 0, 1, 0)
                wheelHit.BackgroundTransparency = 1
                wheelHit.Text = ""
                wheelHit.ZIndex = 59
                wheelHit.Parent = wheel

                local valSlider = Instance.new("TextButton")
                valSlider.Size = UDim2.new(0, 14, 0, 96)
                valSlider.Position = UDim2.new(0, 114, 0, 28)
                valSlider.BackgroundColor3 = Color3.new(1, 1, 1)
                valSlider.BorderSizePixel = 0
                valSlider.Text = ""
                valSlider.AutoButtonColor = false
                valSlider.ZIndex = 56
                valSlider.Parent = pop
                corner(valSlider, 3)
                stroke(valSlider, Palette.Border, 1)

                local vGrad = Instance.new("UIGradient")
                vGrad.Rotation = 90
                vGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)),
                })
                vGrad.Parent = valSlider

                local previewCube = Instance.new("Frame")
                previewCube.Name = "PickedColorCube"
                previewCube.Size = UDim2.new(0, 34, 0, 34)
                previewCube.Position = UDim2.new(0, 155, 0, 28)
                previewCube.BackgroundColor3 = curCol
                previewCube.BorderSizePixel = 0
                previewCube.ZIndex = 57
                previewCube.Parent = pop
                corner(previewCube, 5)
                stroke(previewCube, Palette.Text, 1.5)

                local hexLbl = Instance.new("TextLabel")
                hexLbl.Size = UDim2.new(0, 72, 0, 16)
                hexLbl.Position = UDim2.new(0, 136, 0, 68)
                hexLbl.BackgroundTransparency = 1
                hexLbl.Text = "#FFFFFF"
                hexLbl.TextColor3 = Palette.Text
                hexLbl.Font = Enum.Font.Code
                hexLbl.TextSize = 10
                hexLbl.TextXAlignment = Enum.TextXAlignment.Center
                hexLbl.ZIndex = 57
                hexLbl.Parent = pop

                local rgbLbl = Instance.new("TextLabel")
                rgbLbl.Size = UDim2.new(0, 72, 0, 28)
                rgbLbl.Position = UDim2.new(0, 136, 0, 86)
                rgbLbl.BackgroundTransparency = 1
                rgbLbl.Text = "255,255,255"
                rgbLbl.TextColor3 = Palette.MutedText
                rgbLbl.Font = Enum.Font.Code
                rgbLbl.TextSize = 9
                rgbLbl.TextXAlignment = Enum.TextXAlignment.Center
                rgbLbl.ZIndex = 57
                rgbLbl.Parent = pop

                local swatchStrip = Instance.new("Frame")
                swatchStrip.Size = UDim2.new(1, -20, 0, 16)
                swatchStrip.Position = UDim2.new(0, 10, 0, 140)
                swatchStrip.BackgroundTransparency = 1
                swatchStrip.ZIndex = 56
                swatchStrip.Parent = pop

                local swLayout = Instance.new("UIListLayout")
                swLayout.FillDirection = Enum.FillDirection.Horizontal
                swLayout.Padding = UDim.new(0, 4)
                swLayout.Parent = swatchStrip

                local pickingWheel, pickingVal = false, false

                local function refreshColor(emit)
                    local ch = math.clamp(h, 0, 1)
                    local cs = math.clamp(s, 0, 1)
                    local cv = math.clamp(v, 0, 1)
                    curCol = Color3.fromHSV(ch, cs, cv)

                    chip.BackgroundColor3 = curCol
                    previewCube.BackgroundColor3 = curCol

                    local r8 = math.floor(curCol.R * 255 + 0.5)
                    local g8 = math.floor(curCol.G * 255 + 0.5)
                    local b8 = math.floor(curCol.B * 255 + 0.5)
                    hexLbl.Text = string.format("#%02X%02X%02X", r8, g8, b8)
                    rgbLbl.Text = string.format("%d,%d,%d", r8, g8, b8)

                    local pureHue = Color3.fromHSV(ch, 1, 1)
                    vGrad.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, pureHue),
                        ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)),
                    })
                    vGrad.Rotation = 90
                    wGrad.Rotation = 0

                    local rad = cs * 44
                    local ang = ch * math.pi * 2
                    knob.Position = UDim2.fromOffset(48 + math.cos(ang) * rad, 48 + math.sin(ang) * rad)

                    if emit and type(callback) == "function" then
                        pcall(callback, curCol)
                    end
                end

                refreshColor(false)

                for _, pc in ipairs(COLOR_PRESETS) do
                    local sb = Instance.new("TextButton")
                    sb.Size = UDim2.new(0, 20, 1, 0)
                    sb.BackgroundColor3 = pc
                    sb.BorderSizePixel = 0
                    sb.Text = ""
                    sb.AutoButtonColor = false
                    sb.ZIndex = 57
                    sb.Parent = swatchStrip
                    corner(sb, 2)
                    sb.MouseButton1Click:Connect(function()
                        h, s, v = Color3.toHSV(pc)
                        refreshColor(true)
                    end)
                end

                local isOpen = false
                local function closePicker()
                    isOpen = false
                    pickingWheel = false
                    pickingVal = false
                    pop.Visible = false
                    if Runtime.CloseActiveDropdown == closePicker then
                        Runtime.CloseActiveDropdown = nil
                    end
                end

                local function openPicker()
                    if type(Runtime.CloseActiveDropdown) == "function" and Runtime.CloseActiveDropdown ~= closePicker then
                        pcall(Runtime.CloseActiveDropdown)
                    end
                    local ap = chip.AbsolutePosition
                    local asz = chip.AbsoluteSize
                    local px = math.clamp(ap.X + asz.X - popW, 8, gui.AbsoluteSize.X - popW - 8)
                    local py = math.clamp(ap.Y + asz.Y + 3, 8, gui.AbsoluteSize.Y - popH - 8)
                    pop.Position = UDim2.fromOffset(px, py)
                    refreshColor(false)
                    isOpen = true
                    pop.Visible = true
                    Runtime.CloseActiveDropdown = closePicker
                end

                popCloseX.MouseButton1Click:Connect(closePicker)

                local function setFromWheel(mx, my)
                    local wp = wheel.AbsolutePosition
                    local ws = wheel.AbsoluteSize
                    local ctr = Vector2.new(wp.X + ws.X * 0.5, wp.Y + ws.Y * 0.5)
                    local d = Vector2.new(mx, my) - ctr
                    if d.Magnitude > 0.001 then
                        local ang = math.atan2(d.Y, d.X)
                        if ang < 0 then ang = ang + math.pi * 2 end
                        h = ang / (math.pi * 2)
                    end
                    s = math.clamp(d.Magnitude / (ws.X * 0.46), 0, 1)
                    refreshColor(true)
                end

                local function setFromVal(my)
                    local vp = valSlider.AbsolutePosition
                    local vs = valSlider.AbsoluteSize
                    local frac = math.clamp((my - vp.Y) / math.max(1, vs.Y), 0, 1)
                    if frac <= 0.5 then
                        v = 1
                        s = math.clamp(frac * 2, 0, 1)
                    else
                        v = math.clamp(1 - ((frac - 0.5) * 2), 0, 1)
                    end
                    refreshColor(true)
                end

                addConnection(wheelHit.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        pickingWheel = true
                        setFromWheel(inp.Position.X, inp.Position.Y)
                    end
                end))
                addConnection(valSlider.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        pickingVal = true
                        setFromVal(inp.Position.Y)
                    end
                end))
                addConnection(UserInputService.InputChanged:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseMovement then
                        if pickingWheel then
                            setFromWheel(inp.Position.X, inp.Position.Y)
                        elseif pickingVal then
                            setFromVal(inp.Position.Y)
                        end
                    end
                end))
                addConnection(UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        pickingWheel = false
                        pickingVal = false
                    end
                end))

                chip.MouseButton1Click:Connect(function()
                    if isOpen then
                        closePicker()
                    else
                        openPicker()
                    end
                end)
            end

            function gbAPI:AddButton(label, callback, danger)
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, 0, 0, 24)
                b.BackgroundColor3 = danger and Palette.Danger or Palette.ControlBg
                b.BorderSizePixel = 0
                b.Text = label
                b.TextColor3 = Color3.new(1, 1, 1)
                b.Font = Enum.Font.Code
                b.TextSize = 12
                b.AutoButtonColor = false
                b.ZIndex = 7
                b.Parent = items
                corner(b, 3)
                stroke(b, danger and Palette.Danger or Palette.Border, 1)

                b.MouseButton1Click:Connect(function()
                    if type(callback) == "function" then
                        pcall(callback)
                    end
                end)
            end

            return gbAPI, box
        end

        return {
            Page = page,
            AddLeftGroupbox = function(_, title)
                return makeGroupbox(leftCol, title)
            end,
            AddRightGroupbox = function(_, title)
                return makeGroupbox(rightCol, title)
            end,
        }
    end

    function winObj:Destroy()
        if type(Runtime.CloseActiveDropdown) == "function" then
            pcall(Runtime.CloseActiveDropdown)
        end
        if gui and gui.Parent then
            gui:Destroy()
        end
    end

    return winObj
end

local function unloadAevix()
    if State.Unloaded then
        return
    end
    State.Unloaded = true
    State.HooksActive = false

    if type(Runtime.CloseActiveDropdown) == "function" then
        pcall(Runtime.CloseActiveDropdown)
    end
    pcall(restoreAllSkins)
    pcall(restoreAllVisuals)
    pcall(function()
        RunService:UnbindFromRenderStep("aevix_Aimbot")
    end)

    for _, conn in ipairs(Runtime.Connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(Runtime.Connections)

    for _, pool in pairs(Runtime.ESPPools) do
        destroyESPPool(pool)
    end
    table.clear(Runtime.ESPPools)
    destroySoundAndSpawnDrawings()

    removeDrawing(Runtime.FOVCircleAim)
    removeDrawing(Runtime.FOVCircleSilent)
    removeDrawing(Runtime.CursorOuterRing)
    removeDrawing(Runtime.CursorInnerRing)
    removeDrawing(Runtime.CursorCenterOutline)
    removeDrawing(Runtime.CursorCenterDot)
    Runtime.FOVCircleAim = nil
    Runtime.FOVCircleSilent = nil
    Runtime.CursorOuterRing = nil
    Runtime.CursorInnerRing = nil
    Runtime.CursorCenterOutline = nil
    Runtime.CursorCenterDot = nil

    if type(restorefunction) == "function" then
        for _, rec in pairs(Runtime.HookOriginals) do
            if rec.fn then
                pcall(restorefunction, rec.fn)
            end
        end
    end
    table.clear(Runtime.HookOriginals)

    if Runtime.Window then
        pcall(function()
            Runtime.Window:Destroy()
        end)
        Runtime.Window = nil
    end
    local okG, gEnv = pcall(function()
        return type(getgenv) == "function" and getgenv() or nil
    end)
    if okG and type(gEnv) == "table" and gEnv.__aevixUnload == unloadAevix then
        gEnv.__aevixUnload = nil
    end
end

do
    local okG, gEnv = pcall(function()
        return type(getgenv) == "function" and getgenv() or nil
    end)
    if okG and type(gEnv) == "table" then
        gEnv.__aevixUnload = unloadAevix
    end
end

if HAS_DRAWING then
    Runtime.FOVCircleAim = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 1.6, NumSides = 64, Radius = State.AimbotFOV, Color = State.AimbotFOVColor, Transparency = 0.9 })
    Runtime.FOVCircleSilent = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 1.6, NumSides = 64, Radius = State.SilentAimFOV, Color = State.SilentAimFOVColor, Transparency = 0.9 })
    Runtime.CursorOuterRing = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 2.4, NumSides = 28, Radius = 10, Color = Color3.new(0, 0, 0), Transparency = 0.85, ZIndex = 998 })
    Runtime.CursorInnerRing = newDrawing("Circle", { Visible = false, Filled = false, Thickness = 1.4, NumSides = 28, Radius = 9, Color = Color3.new(1, 1, 1), Transparency = 0.95, ZIndex = 999 })
    Runtime.CursorCenterOutline = newDrawing("Circle", { Visible = false, Filled = true, NumSides = 16, Radius = 3.2, Color = Color3.new(0, 0, 0), Transparency = 0.9, ZIndex = 1000 })
    Runtime.CursorCenterDot = newDrawing("Circle", { Visible = false, Filled = true, NumSides = 16, Radius = 2.0, Color = Color3.fromRGB(148, 86, 255), Transparency = 1, ZIndex = 1001 })
end

pcall(installHooks)

pcall(function()
    RunService:BindToRenderStep("aevix_Aimbot", Enum.RenderPriority.Camera.Value, function(dt)
        if State.Unloaded then
            return
        end
        pcall(stepAimbot, dt)
    end)
end)

addConnection(RunService.RenderStepped:Connect(function()
    if State.Unloaded then
        return
    end
    local menuVis = State.MenuOpen and Runtime.Window and Runtime.Window.MainFrame and Runtime.Window.MainFrame.Visible == true
    pcall(updateMenuCursor, menuVis)
    pcall(updateESP, Workspace.CurrentCamera)
    pcall(stepOtherFeatures)
end))

local Window = LinoriaStyleUI:CreateWindow({
    Title = "aevix  //  overlay",
})
Runtime.Window = Window

if Window then
    -- Combat Tab
    local CombatTab = Window:AddTab("Combat")
    local AimBox = CombatTab:AddLeftGroupbox("Aim Assist")
    AimBox:AddToggle("Enable Aimbot", State.AimbotEnabled, function(v) State.AimbotEnabled = v end)
    AimBox:AddDropdown("Aim Method", { "Camera CFrame", "Mouse (mousemoverel)" }, State.AimbotMethod, function(v) State.AimbotMethod = v end)
    AimBox:AddDropdown("Activation Mode", { "Hold Right Click", "Hold Left Click", "Always On" }, State.AimbotKeyMode, function(v) State.AimbotKeyMode = v end)
    AimBox:AddDropdown("Target Bone", { "Head", "UpperTorso", "HumanoidRootPart", "Closest" }, State.AimbotTargetPart, function(v) State.AimbotTargetPart = v end)
    AimBox:AddToggle("Team Check", State.AimbotTeamCheck, function(v) State.AimbotTeamCheck = v end)
    AimBox:AddToggle("Visible Check", State.AimbotVisibleCheck, function(v) State.AimbotVisibleCheck = v end)
    AimBox:AddToggle("Wallbang", State.AimbotWallbang, function(v) State.AimbotWallbang = v end)
    AimBox:AddSlider("Aimbot FOV", 20, 400, State.AimbotFOV, function(v) State.AimbotFOV = v end)
    AimBox:AddToggle("Show Aimbot FOV", State.AimbotShowFOV, function(v) State.AimbotShowFOV = v end)
    AimBox:AddColorPicker("Aimbot FOV Color", State.AimbotFOVColor, function(c) State.AimbotFOVColor = c end)
    AimBox:AddSlider("Smoothness", 1, 20, State.AimbotSmoothness, function(v) State.AimbotSmoothness = v end)

    local SilentBox = CombatTab:AddRightGroupbox("Silent Aim & Trigger")
    SilentBox:AddToggle("Enable Silent Aim", State.SilentAimEnabled, function(v) State.SilentAimEnabled = v end)
    SilentBox:AddSlider("Silent FOV", 20, 400, State.SilentAimFOV, function(v) State.SilentAimFOV = v end)
    SilentBox:AddToggle("Show Silent FOV", State.SilentAimShowFOV, function(v) State.SilentAimShowFOV = v end)
    SilentBox:AddColorPicker("Silent FOV Color", State.SilentAimFOVColor, function(c) State.SilentAimFOVColor = c end)
    SilentBox:AddSlider("Hitchance %", 1, 100, State.SilentAimHitchance, function(v) State.SilentAimHitchance = v end)
    SilentBox:AddToggle("Enable Triggerbot", State.TriggerbotEnabled, function(v) State.TriggerbotEnabled = v end)
    SilentBox:AddSlider("Trigger Delay (ms)", 0, 250, State.TriggerbotDelayMs, function(v) State.TriggerbotDelayMs = v end)

    -- Visuals Tab
    local VisualsTab = Window:AddTab("Visuals")
    local EspBox = VisualsTab:AddLeftGroupbox("ESP")
    EspBox:AddToggle("ESP Enabled", State.ESPEnabled, function(v) State.ESPEnabled = v end)
    EspBox:AddToggle("Box ESP", State.ESPBox, function(v) State.ESPBox = v end)
    EspBox:AddDropdown("Box Style", { "Corner", "Full" }, State.ESPBoxStyle, function(v) State.ESPBoxStyle = v end)
    EspBox:AddToggle("Show Name", State.ESPName, function(v) State.ESPName = v end)
    EspBox:AddToggle("Show Health", State.ESPHealth, function(v) State.ESPHealth = v end)
    EspBox:AddToggle("Show Distance", State.ESPDistance, function(v) State.ESPDistance = v end)
    EspBox:AddToggle("Show Weapon", State.ESPWeapon, function(v) State.ESPWeapon = v end)
    EspBox:AddToggle("Skeleton ESP", State.ESPSkeleton, function(v) State.ESPSkeleton = v end)
    EspBox:AddToggle("Tracers", State.ESPTracers, function(v) State.ESPTracers = v end)
    EspBox:AddSlider("Max Distance", 100, 1500, State.ESPMaxDistance, function(v) State.ESPMaxDistance = v end)

    local ChamsBox = VisualsTab:AddRightGroupbox("Hands, Weapon & Player Chams")
    ChamsBox:AddToggle("Hands Chams", State.HandsChamsEnabled, function(v) State.HandsChamsEnabled = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddDropdown("Hands Material", CHAM_MATERIALS, State.HandsChamsMaterial, function(v) State.HandsChamsMaterial = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddColorPicker("Hands Color", State.HandsChamsColor, function(c) State.HandsChamsColor = c; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddSlider("Hands Transparency", 0, 0.9, State.HandsChamsTransp, function(v) State.HandsChamsTransp = v; Runtime.LastVisualScanAt = 0 end)

    ChamsBox:AddToggle("Weapon Chams", State.WeaponChamsEnabled, function(v) State.WeaponChamsEnabled = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddDropdown("Weapon Material", CHAM_MATERIALS, State.WeaponChamsMaterial, function(v) State.WeaponChamsMaterial = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddColorPicker("Weapon Color", State.WeaponChamsColor, function(c) State.WeaponChamsColor = c; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddSlider("Weapon Transparency", 0, 0.9, State.WeaponChamsTransp, function(v) State.WeaponChamsTransp = v; Runtime.LastVisualScanAt = 0 end)

    ChamsBox:AddToggle("Enemy Chams", State.EnemyChamsEnabled, function(v) State.EnemyChamsEnabled = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddToggle("Team Chams", State.TeamChamsEnabled, function(v) State.TeamChamsEnabled = v; Runtime.LastVisualScanAt = 0 end)
    ChamsBox:AddToggle("Custom FOV", State.FOVEnabled, function(v) State.FOVEnabled = v end)
    ChamsBox:AddSlider("FOV Value", 60, 120, State.CustomFOV, function(v) State.CustomFOV = v end)
    ChamsBox:AddToggle("Third Person", State.ThirdPersonEnabled, function(v) State.ThirdPersonEnabled = v end)

    -- Skinchanger Tab
    local SkinsTab = Window:AddTab("Skins")
    local SkinMainBox = SkinsTab:AddLeftGroupbox("Skinchanger")
    local skinNames = collectSkinNames()
    local skinWeapons = collectSkinWeaponNames()
    SkinMainBox:AddToggle("Enable Skinchanger", State.SkinEnabled, function(v)
        State.SkinEnabled = v
        Runtime.LastSkinScanAt = 0
        if not v then
            restoreAllSkins()
        end
    end)
    SkinMainBox:AddDropdown("Weapon Filter", skinWeapons, State.SkinWeapon, function(v)
        State.SkinWeapon = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinMainBox:AddDropdown(
        "Skin Preset",
        skinNames,
        State.SkinPreset,
        function(v)
            State.SkinPreset = v
            local p = SKIN_PRESETS[v]
            if p and p.Color then
                State.SkinTint = p.Color
            end
            if p and p.Material then
                State.SkinMaterial = p.Material
            end
            if p and p.Reflectance ~= nil then
                State.SkinReflectance = p.Reflectance
            end
            Runtime.LastSkinScanAt = 0
        end
    )
    SkinMainBox:AddDropdown("Wear", SKIN_WEAR_OPTIONS, State.SkinWear, function(v)
        State.SkinWear = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinMainBox:AddInput("Texture / Decal Asset ID", "rbxassetid:// or ID", State.SkinAssetId, function(txt)
        State.SkinAssetId = txt or ""
        Runtime.LastSkinScanAt = 0
    end)
    SkinMainBox:AddToggle("Apply To Viewmodel", State.SkinApplyViewmodel, function(v)
        State.SkinApplyViewmodel = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinMainBox:AddToggle("Apply To Equipped Tool", State.SkinApplyCharacter, function(v)
        State.SkinApplyCharacter = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinMainBox:AddToggle("Sync Glove Surface", State.SkinSyncGloves, function(v)
        State.SkinSyncGloves = v
        Runtime.LastSkinScanAt = 0
    end)

    local SkinStyleBox = SkinsTab:AddRightGroupbox("Surface & Finish")
    SkinStyleBox:AddToggle("Override Surface Finish", State.SkinOverrideFinish, function(v)
        State.SkinOverrideFinish = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinStyleBox:AddDropdown("Finish Material", CHAM_MATERIALS, State.SkinMaterial, function(v)
        State.SkinMaterial = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinStyleBox:AddColorPicker("Skin Tint", State.SkinTint, function(c)
        State.SkinTint = c
        Runtime.LastSkinScanAt = 0
    end)
    SkinStyleBox:AddSlider("Reflectance", 0, 1, State.SkinReflectance, function(v)
        State.SkinReflectance = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinStyleBox:AddSlider("Transparency", 0, 0.9, State.SkinTransparency, function(v)
        State.SkinTransparency = v
        Runtime.LastSkinScanAt = 0
    end)
    SkinStyleBox:AddButton("Force Refresh Skins", function()
        Runtime.LastSkinScanAt = 0
        pcall(stepSkinchanger)
    end)
    SkinStyleBox:AddButton("Clear Applied Skins", function()
        restoreAllSkins()
        Runtime.LastSkinScanAt = 0
    end)

    -- Movement Tab
    local MovementTab = Window:AddTab("Movement")
    local MoveBox = MovementTab:AddLeftGroupbox("Movement Assists")
    MoveBox:AddToggle("Bhop", State.BhopEnabled, function(v) State.BhopEnabled = v end)
    MoveBox:AddToggle("Auto Strafe", State.AutoStrafeEnabled, function(v) State.AutoStrafeEnabled = v end)
    MoveBox:AddToggle("Fast Stop", State.FastStopEnabled, function(v) State.FastStopEnabled = v end)
    MoveBox:AddToggle("Edge Jump", State.EdgeJumpEnabled, function(v) State.EdgeJumpEnabled = v end)
    MoveBox:AddToggle("Auto Sprint", State.AutoSprintEnabled, function(v)
        State.AutoSprintEnabled = v
        if not v and CharacterController and type(CharacterController.sprint) == "function" then
            task.spawn(pcall, CharacterController.sprint, false)
        end
    end)

    -- Misc Tab
    local MiscTab = Window:AddTab("Misc")
    local GunModsBox = MiscTab:AddLeftGroupbox("Recoil & Spread Control")
    GunModsBox:AddToggle("No Recoil", State.NoRecoil, function(v) State.NoRecoil = v end)
    GunModsBox:AddToggle("No Spread (All)", State.NoSpread, function(v) State.NoSpread = v end)
    GunModsBox:AddToggle("No Spread While Moving", State.NoMoveSpread, function(v) State.NoMoveSpread = v end)
    GunModsBox:AddToggle("No Spread While Jumping", State.NoJumpSpread, function(v) State.NoJumpSpread = v end)
    GunModsBox:AddToggle("Instant Reload", State.InstantReload, function(v) State.InstantReload = v end)

    local WorldBox = MiscTab:AddRightGroupbox("World & Utility")
    WorldBox:AddToggle("No Flash", State.NoFlash, function(v) State.NoFlash = v end)
    WorldBox:AddToggle("No Smoke", State.NoSmoke, function(v)
        State.NoSmoke = v
        if v then
            clearActiveSmokes()
        end
    end)
    WorldBox:AddToggle("Fullbright", State.Fullbright, function(v) State.Fullbright = v; applyWorldVisuals() end)

    -- Debug Tab
    local DebugTab = Window:AddTab("Debug")
    local LogCtrlBox = DebugTab:AddLeftGroupbox("Filters & Actions")
    LogCtrlBox:AddToggle("Log Feature Toggles", State.DebugLogToggles, function(v) State.DebugLogToggles = v end)
    LogCtrlBox:AddToggle("Log Aim / Silent Locks", State.DebugLogAim, function(v) State.DebugLogAim = v end)
    LogCtrlBox:AddToggle("Log Kills", State.DebugLogKills, function(v) State.DebugLogKills = v end)
    LogCtrlBox:AddButton("Copy All Logs", function()
        local fullText = table.concat(Runtime.DebugLogs, "\n")
        if type(setclipboard) == "function" then
            pcall(setclipboard, fullText)
            pushDebugLog("DEBUG", "Copied " .. tostring(#Runtime.DebugLogs) .. " log lines to clipboard.")
        else
            pushDebugLog("DEBUG", "setclipboard unavailable; select text in log output.")
        end
    end)
    LogCtrlBox:AddButton("Clear Logs", function()
        table.clear(Runtime.DebugLogs)
        refreshDebugBox()
    end)

    local _, logBoxFrame = DebugTab:AddRightGroupbox("Live Log Output")
    if logBoxFrame then
        local logContainer = Instance.new("Frame")
        logContainer.Size = UDim2.new(1, -12, 0, 175)
        logContainer.Position = UDim2.new(0, 6, 0, 29)
        logContainer.BackgroundColor3 = Palette.TopBar
        logContainer.BorderSizePixel = 0
        logContainer.ZIndex = 7
        logContainer.Parent = logBoxFrame
        corner(logContainer, 3)
        stroke(logContainer, Palette.Border, 1)

        local logScroll = Instance.new("ScrollingFrame")
        logScroll.Size = UDim2.new(1, -8, 1, -8)
        logScroll.Position = UDim2.new(0, 4, 0, 4)
        logScroll.BackgroundTransparency = 1
        logScroll.BorderSizePixel = 0
        logScroll.ScrollBarThickness = 3
        logScroll.ScrollBarImageColor3 = Palette.Accent
        logScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        logScroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
        logScroll.ZIndex = 8
        logScroll.Parent = logContainer

        local logLabel = Instance.new("TextBox")
        logLabel.Size = UDim2.new(1, -6, 0, 0)
        logLabel.AutomaticSize = Enum.AutomaticSize.XY
        logLabel.BackgroundTransparency = 1
        logLabel.ClearTextOnFocus = false
        logLabel.MultiLine = true
        logLabel.TextEditable = false
        logLabel.Text = table.concat(Runtime.DebugLogs, "\n")
        logLabel.TextColor3 = Palette.Text
        logLabel.Font = Enum.Font.Code
        logLabel.TextSize = 11
        logLabel.TextXAlignment = Enum.TextXAlignment.Left
        logLabel.TextYAlignment = Enum.TextYAlignment.Top
        logLabel.ZIndex = 9
        logLabel.Parent = logScroll
        Runtime.DebugLogLabel = logLabel
    end

    -- Settings Tab
    local SettingsTab = Window:AddTab("Settings")
    local MenuCfgBox = SettingsTab:AddLeftGroupbox("Menu & Window")
    MenuCfgBox:AddToggle("Menu Cursor", State.MenuCursorEnabled, function(v) State.MenuCursorEnabled = v end)
    MenuCfgBox:AddDropdown("Toggle Key", { "RightShift", "Insert", "F8", "Home" }, "RightShift", function(selected)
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
    MenuCfgBox:AddButton("Reset Window Position", function()
        Window.ResetPosition()
    end)

    local CleanupBox = SettingsTab:AddRightGroupbox("Cleanup & Script")
    CleanupBox:AddButton("Clear Active Smokes", function()
        clearActiveSmokes()
    end)
    CleanupBox:AddButton("Reset Visual Toggles", function()
        State.ESPEnabled = false
        State.HandsChamsEnabled = false
        State.WeaponChamsEnabled = false
        State.EnemyChamsEnabled = false
        State.TeamChamsEnabled = false
        State.FOVEnabled = false
        State.ThirdPersonEnabled = false
        State.Fullbright = false
        State.NoSmoke = false
        Runtime.LastVisualScanAt = 0
        restoreAllVisuals()
    end)
    CleanupBox:AddButton("Unload Script", function()
        unloadAevix()
    end, true)
end

pushDebugLog("INIT", "aevix initialized.")
print("aevix initialized")
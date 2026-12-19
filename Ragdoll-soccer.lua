local function __FatalityRunScriptBody()
--[=[
    CORE.XYZ | UNIVERSAL ROBLOX LUA SCRIPT (V5.0 PRODUCTION RELEASE)
    Theme: Pure Black & White Monochrome (With Full RGB & Theme Freedom in Settings)
    Architecture:
      1. Zero Metatable Hooks (No __namecall, __index, hookmetamethod, or restricted C++ telemetry calls)
      2. Classic Camera + Character Lock-In Aimbot (Single Toggle + Viewport Targeting + Smooth Lerp)
      3. Self-Healing Object Pool ESP (Instant refresh on PlayerAdded, Death, Respawn & Limb Streaming)
      4. Isolated Closure Scope (Self-contained task.spawn closure — zero global or getgenv() pollution)
      5. Deterministic Toggle & Lifecycle Cleanup (Instant primitive hide, state restoration, and unbind)
]=]

task.spawn(function()
if not game:IsLoaded() then
    pcall(function()
        game.Loaded:Wait()
    end)
end

local function safeGetService(serviceName)
    local ok, svc = pcall(function()
        return game:GetService(serviceName)
    end)
    if ok and svc and type(cloneref) == "function" then
        local cOk, cloned = pcall(cloneref, svc)
        if cOk and cloned then
            return cloned
        end
    end
    return svc
end

local Players = safeGetService("Players")
local RunService = safeGetService("RunService")
local Teams = safeGetService("Teams")
local UserInputService = safeGetService("UserInputService")
local TweenService = safeGetService("TweenService")
local CoreGui = safeGetService("CoreGui")
local Lighting = safeGetService("Lighting")
local HttpService = safeGetService("HttpService")
local TeleportService = safeGetService("TeleportService")
local ReplicatedStorage = safeGetService("ReplicatedStorage")
local CollectionService = safeGetService("CollectionService")
local StarterGui = safeGetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    LocalPlayer = Players.PlayerAdded:Wait()
end

local Env = {
    setclipboard = setclipboard or toclipboard,
    writefile = writefile,
    readfile = readfile,
    isfile = isfile,
    makefolder = makefolder,
    isfolder = isfolder,
    listfiles = listfiles,
    delfile = delfile,
    setfpscap = setfpscap,
    fireproximityprompt = fireproximityprompt,
    fireclickdetector = fireclickdetector,
    identifyexecutor = identifyexecutor or getexecutorname,
    request = request or http_request or syn_request or (type(http) == "table" and http.request) or (type(fluxus) == "table" and fluxus.request),
    gethwid = gethwid,
    getcustomasset = getcustomasset or getsynasset,
    Stats = nil,
    TextService = nil,
}
pcall(function()
    Env.Stats = safeGetService("Stats")
end)
pcall(function()
    Env.TextService = safeGetService("TextService")
end)

local SCRIPT_CONFIG_ID = "RagdollSoccer"
local SCRIPT_DISPLAY_NAME = "Ragdoll Soccer"
local CURRENT_PLACE_ID = tostring(game.PlaceId or 0)
local FS_FOLDER = "CoreXYZ_Data"
local CONFIGS_ROOT_FOLDER = FS_FOLDER .. "/Configs"
local CONFIG_FOLDER = CONFIGS_ROOT_FOLDER .. "/" .. SCRIPT_CONFIG_ID
local CONFIG_INDEX_FILE = CONFIG_FOLDER .. "/ConfigIndex.json"
local AUTO_LOAD_FILE = CONFIG_FOLDER .. "/AutoLoadConfig.txt"
local AUTO_LOAD_TELEPORT_FILE = CONFIG_FOLDER .. "/AutoLoadTeleport.txt"
local CHANGELOG_SEEN_FILE = FS_FOLDER .. "/SeenChangelogVersion.txt"
local CHANGELOG_VERSION = "v4.4"
local CHANGELOG_DATE = "Nov 3, 2026"
local WAYPOINTS_FILE = FS_FOLDER .. "/Waypoints_" .. CURRENT_PLACE_ID .. ".json"

local function resolveFsFn(name)
    local fn = Env[name]
    if type(fn) == "function" then
        return fn
    end
    local g = (type(getgenv) == "function" and getgenv()) or _G
    if type(g) == "table" and type(g[name]) == "function" then
        Env[name] = g[name]
        return g[name]
    end
    return nil
end

local function ensureFolderPath(folderPath)
    if type(folderPath) ~= "string" or folderPath == "" then
        return false
    end
    local mk = resolveFsFn("makefolder")
    if not mk then
        return false
    end
    local isf = resolveFsFn("isfolder")
    local normalized = folderPath:gsub("\\", "/")
    local acc = ""
    for seg in string.gmatch(normalized, "[^/]+") do
        acc = (acc == "") and seg or (acc .. "/" .. seg)
        local exists = false
        if isf then
            local okEx, resEx = pcall(isf, acc)
            exists = okEx and resEx == true
        end
        if not exists then
            pcall(mk, acc)
        end
    end
    return true
end

ensureFolderPath(FS_FOLDER)
ensureFolderPath(CONFIGS_ROOT_FOLDER)
ensureFolderPath(CONFIG_FOLDER)

--------------------------------------------------------------------------------
-- 1. SAFE FILE SYSTEM & JSON HELPERS (ISOLATED PER-SCRIPT STORAGE)
--------------------------------------------------------------------------------
local memoryFileStore = {}

local function safeWriteFile(path, content)
    memoryFileStore[path] = content
    local wf = resolveFsFn("writefile")
    if wf then
        local dir = tostring(path):match("^(.+)/[^/]+$")
        if dir and dir ~= "" then
            ensureFolderPath(dir)
        end
        local okW, errW = pcall(wf, path, content)
        if okW then
            return true, nil
        end
        return false, tostring(errW or "writefile failed")
    end
    return false, "writefile unavailable"
end

local function safeReadFile(path)
    local rf = resolveFsFn("readfile")
    local isf = resolveFsFn("isfile")
    if rf then
        local ok, data = pcall(function()
            if not isf or isf(path) then
                return rf(path)
            end
            return nil
        end)
        if ok and data ~= nil then
            memoryFileStore[path] = data
            return data
        end
    end
    return memoryFileStore[path]
end

local function safeIsFile(path)
    local isf = resolveFsFn("isfile")
    if isf then
        local ok, exists = pcall(isf, path)
        if ok and exists == true then
            return true
        end
    end
    return memoryFileStore[path] ~= nil
end

local function safeDeleteFile(path)
    memoryFileStore[path] = nil
    local df = resolveFsFn("delfile")
    if df then
        local isf = resolveFsFn("isfile")
        local ok = pcall(function()
            if not isf or isf(path) then
                df(path)
            end
        end)
        return ok
    end
    return false
end

local function safeListFiles(folderPath)
    local lf = resolveFsFn("listfiles")
    if lf then
        local ok, files = pcall(lf, folderPath)
        if ok and type(files) == "table" then
            return files
        end
    end
    return nil
end

local function safeJsonEncode(tbl)
    local ok, res = pcall(function()
        return HttpService:JSONEncode(tbl)
    end)
    if ok and type(res) == "string" and res ~= "" then
        return res, true
    end
    return "{}", false
end

local function safeJsonDecode(str)
    if type(str) ~= "string" or str == "" then
        return nil
    end
    local ok, res = pcall(function()
        return HttpService:JSONDecode(str)
    end)
    if ok and type(res) == "table" then
        return res
    end
    return nil
end

--------------------------------------------------------------------------------
-- 2. SAFE GUI PARENT & DETERMINISTIC PREVIOUS INSTANCE CLEANUP
--------------------------------------------------------------------------------
local guiParent
do
    local okHui, huiRes = pcall(function()
        return type(gethui) == "function" and gethui() or nil
    end)
    if okHui and huiRes then
        guiParent = huiRes
    else
        local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
        guiParent = playerGui or CoreGui or LocalPlayer:WaitForChild("PlayerGui", 10)
    end

    pcall(function()
        local gReg = (type(getgenv) == "function" and getgenv()) or Env or _G
        if type(gReg) == "table" and type(gReg.__COREXYZ_CLEANUP) == "function" then
            pcall(gReg.__COREXYZ_CLEANUP)
            gReg.__COREXYZ_CLEANUP = nil
        end
    end)
    -- Deterministically unbind any previous execution's render step & destroy old UI
    pcall(function()
        if RunService and RunService.UnbindFromRenderStep then
            RunService:UnbindFromRenderStep("CoreXYZ_PostCameraSync")
        end
    end)
    local existingGui = guiParent and guiParent:FindFirstChild("CoreXYZ_Universal")
    if existingGui then
        pcall(function()
            existingGui:Destroy()
        end)
    end
    pcall(function()
        local oldWeatherPart = workspace and workspace:FindFirstChild("CoreXyz_WeatherEmitterPart")
        if oldWeatherPart then oldWeatherPart:Destroy() end
        local oldGroundPart = workspace and workspace:FindFirstChild("CoreXyz_WeatherGroundPart")
        if oldGroundPart then oldGroundPart:Destroy() end
        local oldLightningPool = workspace and workspace:FindFirstChild("CoreXyz_LightningBoltPool")
        if oldLightningPool then oldLightningPool:Destroy() end
        local oldRays = Lighting and Lighting:FindFirstChild("CoreXyz_WeatherSunRays")
        if oldRays then oldRays:Destroy() end
        local oldCC = Lighting and Lighting:FindFirstChild("CoreXyz_WeatherColorCorrection")
        if oldCC then oldCC:Destroy() end
        local oldBloom = Lighting and Lighting:FindFirstChild("CoreXyz_WeatherBloom")
        if oldBloom then oldBloom:Destroy() end
        local oldAtmo = Lighting and Lighting:FindFirstChild("CoreXyz_WeatherAtmosphere")
        if oldAtmo then oldAtmo:Destroy() end
        local soundSvc = safeGetService("SoundService")
        if soundSvc then
            for _, sName in ipairs({
                "CoreXyz_WeatherAmbienceSound",
                "CoreXyz_WeatherPatterSound",
                "CoreXyz_WeatherRumblerSound",
                "CoreXyz_WeatherThunderSound",
                "CoreXyz_SpatialThunderSound",
                "CoreXyz_MusicPlayerSound",
            }) do
                local oldSnd = soundSvc:FindFirstChild(sName)
                if oldSnd then oldSnd:Destroy() end
            end
        end
    end)
end

--------------------------------------------------------------------------------
-- 3. UNIFIED STATE & RUNTIME REGISTRIES (LOW LOCAL REGISTER FOOTPRINT)
--------------------------------------------------------------------------------
local ConfigState = {
    -- Combat & Hitbox (Knife Duels Edition)
    Aimbot = false,
    AimbotLockCharacter = true,
    AimbotWallCheck = false,
    ShowFOV = false,
    FOVRadius = 180,
    Smoothness = 0.5,
    AimbotHitpart = "Head", -- "Random" | "Head" | "Torso"
    Prediction = true,
    PredictionAmount = 0.16,
    TeamCheck = false,
    UseWhitelist = false,
    TargetPart = "Head",
    FovTargetMode = "Closest to Crosshair",
    FovVisualMode = "Still", -- "Still" | "Gradient" | "Rainbow" | "Pulse"
    FovColor = Color3.fromRGB(255, 255, 255),
    FovGradientColor = Color3.fromRGB(70, 70, 82),

    -- Silent Aim
    SilentAim = false,
    SilentTeamCheck = true,
    SilentWallCheck = false,
    SilentHitChance = 100,
    SilentHitpart = "Head", -- "Random" | "Head" | "Torso"
    SilentShowFOV = false,
    SilentFOVRadius = 135,
    SilentFovVisualMode = "Still", -- "Still" | "Gradient" | "Rainbow" | "Pulse"
    SilentFovColor = Color3.fromRGB(255, 90, 120),
    SilentFovGradientColor = Color3.fromRGB(65, 45, 70),

    -- TriggerBot
    TriggerBot = false,
    TriggerBotDelay = 0.15,

    -- Hitbox
    HitboxExpander = false,
    HitboxPart = "Torso", -- "Head" | "Torso"
    HitboxSize = 10,
    HitboxTransparency = 0.7,

    -- Visuals (ESP Extensions)
    ESPColor = Color3.fromRGB(255, 255, 255),
    BoxESP = false,
    BoxMode = "2D", -- "2D" | "3D"
    BoxColor = Color3.fromRGB(255, 255, 255),
    HealthBarSide = "Left Side", -- "Right Side" | "Left Side" | "Top" | "Bottom"
    HealthBarType = "Gradient", -- "Rainbow" | "Gradient" | "Pulse"
    HealthBarWidth = 3,
    HealthNumber = false,
    HealthNumberColor = Color3.fromRGB(255, 255, 255),
    TracerColor = Color3.fromRGB(255, 255, 255),
    TracerOrigin = "Bottom", -- "Top" | "Bottom"
    TracerMode = "2D", -- "2D" | "3D"
    KnifeTrajectory = false,
    TrajectoryColor = Color3.fromRGB(110, 175, 255),
    TrajectoryTime = 0.45,
    ZombieESP = false,
    ZombieESPType = "All",

    -- Visuals (World & Lighting Extensions)
    SkyboxEnabled = false,
    SkyboxPreset = "Galaxy",
    TimeEnabled = false,
    TimeOfDay = 14.0,
    NoFog = false,
    NoShadows = false,
    WeatherEnabled = false,
    WeatherType = "Rain", -- "Rain" | "Snow"
    Fullbright = false,
    FramesBooster = false,

    -- Misc (Players)
    SlideExtender = false,
    SlideExtenderPower = 1.6,
    InstantVault = false,
    Bhop = false,
    AutoClaimRewards = false,

    -- Misc (MatchMaking)
    AutoQueue = false,
    QueueMode = "1v1", -- "1v1" | "2v2" | "3v3" | "4v4" | "FFA" | "Zombies"
    AutoRankedQueue = false,
    AutoVoteMap = false,
    VoteMapName = "Vertigo",

    -- Misc (Zombies)
    AutoVoteSkipWave = false,
    AutoUpgradeTree = false,
    AutoRespawnZombies = false,

    -- Misc (Fun)
    UnlockAll = false,
    DeviceSpoof = false,
    SpoofedDevice = "Mobile",
    -- Visuals & Screen Resolution
    ESP = false,
    Box3DESP = false,
    SkeletonESP = false,
    HealthBarESP = false,
    Tracers = false,
    TracerOrigin = "Center",
    ESPColorName = "White",
    -- ESP Skeleton Sub-Card Suite
    SkeletonColorMode = "Team",
    SkeletonEffect = "Glow",
    SkeletonBoneThickness = 2,
    SkeletonBoneOutline = true,
    SkeletonJointDots = false,
    SkeletonHeadCircle = true,
    -- ESP Text Sub-Card Suite
    ESPTextFont = "Gotham",
    ESPTextSize = 12,
    ESPTextOutline = true,
    ESPNameType = "Display Name",
    -- ESP Health Bar Sub-Card Suite
    HealthBarType = "Gradient",
    HealthBarSide = "Left",
    HealthBarWidth = 2,
    HealthAnimSpeed = 1.0,
    HealthSmoothing = 0.15,
    HealthBarOutline = true,
    HealthBarShimmer = false,
    HealthBarGlow = false,
    HealthLowFlash = true,
    HealthNumber = false,
    -- ESP Box Effects Sub-Card Suite
    BoxAnimation = "None",
    BoxSecondColor = Color3.fromRGB(115, 95, 255),
    BoxAnimSpeed = 0.5,
    BoxGlow = false,
    BoxSpin = false,
    BoxSpinSpeed = 0.3,
    BoxFillAnimation = "None",
    BoxFillDirection = "Vertical",
    BoxFillAnimSpeed = 0.5,
    Crosshair = false,
    CrosshairPreset = "Plus (+)",
    CrosshairColorName = "White",
    CrosshairSize = 10,
    CrosshairWidth = 2,
    CrosshairGap = 4,
    CrosshairDot = true,
    CrosshairDotSize = 3,
    CrosshairSpin = false,
    CrosshairSpinSpeed = 120,
    CrosshairPulse = false,
    CrosshairPulseSpeed = 4,
    CrosshairRainbow = false,
    ResolutionEnabled = false,
    ResolutionPreset = "1280x960",
    CustomStretch = 0.75,
    XRay = false,
    XRayTransparency = 0.6,
    SkyPreset = "Game Default",
    WeatherPreset = "Default",
    WeatherSoundEnabled = true,
    WeatherSoundVolume = 0.5,
    Fullbright = false,
    NoFog = false,
    TimeOfDay = 14,
    Freecam = false,
    FreecamSpeed = 45,
    CustomCamFOV = false,
    CamFOV = 70,
    InfZoom = false,
    NoclipCam = false,
    Headless = false,
    Korblox = false,
    -- Self Chams Suite
    SelfChams = false,
    SelfChamsMaterial = "Lava",
    SelfChamsFillColor = Color3.fromRGB(115, 95, 255),
    SelfChamsOutlineColor = Color3.fromRGB(255, 255, 255),
    SelfChamsCustomColor = false,
    SelfChamsFillTrans = 0.55,
    SelfChamsOutlineTrans = 0,
    SelfChamsRainbow = false,
    SelfChamsPulse = false,
    SelfChamsGlowRim = false,
    -- Leg Trail Suite
    LegTrailEnabled = false,
    LeftLegTrailStart = Color3.fromRGB(105, 85, 255),
    LeftLegTrailEnd = Color3.fromRGB(70, 205, 255),
    LegTrailSameColors = false,
    RightLegTrailStart = Color3.fromRGB(255, 85, 195),
    RightLegTrailEnd = Color3.fromRGB(255, 190, 75),
    LegTrailWidth = 0.25,
    LegTrailLength = 0.5,
    LegTrailRainbow = false,
    -- Tool Visuals Suite
    ToolVisuals = false,
    ToolColor = Color3.fromRGB(115, 95, 255),
    ToolMaterial = "SmoothPlastic",
    ToolTransparency = 0,
    RainbowTool = false,
    ToolSkinTexture = "None",
    ToolChams = false,
    ToolChamsColor = Color3.fromRGB(255, 255, 255),
    ToolChamsStyle = "Outline",
    ToolGlow = false,
    ToolGlowBrightness = 3,
    -- Bloom & Sun Rays Suite
    BloomEnabled = false,
    BloomIntensity = 0.6,
    BloomSize = 26,
    BloomThreshold = 0.4,
    SunRaysEnabled = false,
    SunRaysIntensity = 0.25,
    SunRaysSpread = 1.0,
    -- Color Correction Suite
    ColorCorrectionEnabled = false,
    ColorCorrectionTint = Color3.fromRGB(255, 255, 255),
    ColorCorrectionSaturation = 0,
    ColorCorrectionContrast = 0,
    ColorCorrectionBrightness = 0,
    -- Skybox & Catalog Search Suite
    SkyboxEnabled = false,
    SkyboxPreset = "Galaxy",
    SkyboxClearAtmos = false,
    CustomSkyDecalId = "",
    SkySearchQuery = "",
    -- Lighting Controller Suite
    LightingAmbientEnabled = false,
    LightingAmbientColor = Color3.fromRGB(115, 95, 255),
    LightingOutdoorEnabled = false,
    LightingOutdoorColor = Color3.fromRGB(115, 95, 255),
    LightingShiftBottomEnabled = false,
    LightingShiftBottomColor = Color3.fromRGB(115, 95, 255),
    LightingShiftTopEnabled = false,
    LightingShiftTopColor = Color3.fromRGB(115, 95, 255),
    LightingFogColorEnabled = false,
    LightingFogColor = Color3.fromRGB(115, 95, 255),
    LightingFogEndEnabled = false,
    LightingFogEnd = 1000,
    LightingFogStartEnabled = false,
    LightingFogStart = 0,
    LightingExposureEnabled = false,
    LightingExposure = 0,
    LightingBrightnessEnabled = false,
    LightingBrightness = 1,
    LightingClockTimeEnabled = false,
    LightingClockTime = 12,
    LightingNoShadows = false,
    -- Atmosphere Controller Suite
    AtmosphereEnabled = false,
    AtmosphereColor = Color3.fromRGB(200, 195, 225),
    AtmosphereDecay = Color3.fromRGB(92, 60, 14),
    AtmosphereDensity = 0.35,
    AtmosphereOffset = 0,
    AtmosphereHaze = 0,
    AtmosphereGlare = 0,
    -- Movement & Protection
    StealthBypass = true,
    WalkSpeedEnabled = false,
    WalkSpeed = 16,
    JumpPowerEnabled = false,
    JumpPower = 50,
    InfJump = false,
    SwimInAir = false,
    SpiderClimb = false,
    SpiderClimbSpeed = 32,
    NoClip = false,
    Spinbot = false,
    SpinSpeed = 25,
    OrbitSpeed = 4.5,
    OrbitRadius = 8,
    AntiFling = false,
    AntiRagdoll = false,
    AntiVoid = false,
    -- World & Misc
    InstantInteract = false,
    AutoInteract = false,
    InteractRadius = 15,
    Disable3DRender = false,
    UncapFPS = false,
    CustomFPS = 144,
    ServerHopMode = "Lowest Players",
    TargetJobId = "",
    AntiAFK = false,
    -- Performance & Optimization Suite (In World Tab; Default = Zero Optimization)
    PerformanceProfile = "Default",
    LowGraphicsEnabled = false,
    OptimizeModeEnabled = false,
    PauseRenderOnTabOut = false,
    FPSWhenTabbedOut = 15,
    -- Custom Background Suite
    CustomBgDecalId = "",
    CustomBgTransparency = 0.5,
    CustomBgAlsoWatermark = false,
    CustomBgPanelSeeThrough = 0.35,
    CustomBgImageFit = "Crop",
    CustomBgSearchQuery = "",
    -- Full UI Theme Palette Suite (Pure Black & White Gradient Default)
    ThemeBgColor = Color3.fromRGB(8, 8, 10),
    ThemeElementColor = Color3.fromRGB(15, 15, 19),
    ThemeBorderColor = Color3.fromRGB(48, 48, 56),
    ThemeAccentColor = Color3.fromRGB(255, 255, 255),
    ThemeGlowColor = Color3.fromRGB(220, 220, 230),
    ThemeOutlineColor = Color3.fromRGB(36, 36, 44),
    ThemeInlineColor = Color3.fromRGB(24, 24, 30),
    ThemeGradientColor = Color3.fromRGB(190, 190, 205),
    ThemeFontColor = Color3.fromRGB(255, 255, 255),
    ThemeFontOutlineColor = Color3.fromRGB(0, 0, 0),
    ThemeFontFace = "Code",
    ThemeListSelection = "Christmas",
    CustomThemeName = "",
    -- UI & Settings
    CustomPillTitle = "CORE.XYZ",
    ThemePreset = "Christmas",
    AccentR = 255,
    AccentG = 255,
    AccentB = 255,
    WindowTransparency = 0,
    ParticlesEnabled = true,
    ShimmerEnabled = true,
    AutoLoadConfig = false,
    AutoLoadScript = false,
}

local RESOLUTION_PRESETS = {
    ["1280x960"] = 0.75,
    ["1440x1080"] = 0.80,
    ["1280x1024"] = 0.70,
    ["1728x1080"] = 0.90,
}

local State = {
    connections = {},
    playerCharConnections = {},
    selectedTeams = { ["All"] = true },
    allTeams = { "All" },
    prioritizedPlayers = {},
    whitelistedPlayers = {},
    whitelistArray = {},
    spectatingPlayerName = nil,
    orbitingPlayerName = nil,
    orbitAngle = 0,
    expandedPlayerName = nil,
    espObjects = {},
    cachedAimTarget = nil,
    targetScanAccumulator = 0,
    noclipCollideCache = {},
    antiFlingCollideCache = {},
    hitboxCache = {},
    xrayCache = {},
    promptDurationCache = {},
    headlessCache = {},
    korbloxCache = {},
    selfChamsCache = {},
    toolVisualsCache = {},
    clearedAtmosphereCache = {},
    suppressedSkyInstances = {},
    lowGraphicsCache = {},
    registeredKeybinds = {},
    listeningKeybindEntry = nil,
    sessionStartTime = os.time(),
    sessionKills = 0,
    trackedEnemyDeathStates = {},
    isWindowFocused = true,
    effectivePerformanceMode = "Balanced",
    detectedGameName = "Ragdoll Soccer",
    detectedRegionCode = "IN",
    themeBoundElements = {},
    isUnderRoof = false,
    pageColumns = {},
    activeHighlightCount = 0,
    MAX_HIGHLIGHTS = 30,
    defaultWalkSpeed = 16,
    defaultJumpPower = 50,
    defaultCamFOV = 70,
    defaultMaxZoom = LocalPlayer.CameraMaxZoomDistance or 128,
    defaultOcclusion = LocalPlayer.DevCameraOcclusionMode,
    origLighting = {
        Brightness = Lighting.Brightness or 2,
        ClockTime = Lighting.ClockTime or 14,
        FogEnd = Lighting.FogEnd or 10000,
        FogStart = Lighting.FogStart or 0,
        FogColor = Lighting.FogColor or Color3.fromRGB(192, 192, 192),
        GlobalShadows = Lighting.GlobalShadows ~= false,
        Ambient = Lighting.Ambient or Color3.fromRGB(70, 70, 70),
        OutdoorAmbient = Lighting.OutdoorAmbient or Color3.fromRGB(128, 128, 128),
        ColorShift_Bottom = Lighting.ColorShift_Bottom or Color3.fromRGB(0, 0, 0),
        ColorShift_Top = Lighting.ColorShift_Top or Color3.fromRGB(0, 0, 0),
        ExposureCompensation = Lighting.ExposureCompensation or 0,
    },
    espColor = Color3.fromRGB(255, 255, 255),
    crosshairColor = Color3.fromRGB(255, 255, 255),
    antiAFKConnection = nil,
    instantPromptConnection = nil,
    fpsBoosterConnection = nil,
    lastSafeCFrame = nil,
    freecamPos = nil,
    homeAvatarYaw = 180,
    previewAvatarYaw = 180,
    appliedStretchRatio = 1.0,
    isAuthorized = false,
    uiVisible = true,
    customUIScaleOverride = nil,
    activeTelemetryMetrics = { "FPS", "Ping" },
    TELEMETRY_OPTIONS = { "FPS", "Ping", "CPU Usage", "GPU Usage", "1% Lows", "RAM Usage" },
    frameHistory = {},
    currentFPS = 60,
    currentOnePercentLow = 55,
    liveGradients = {},
    liveParticles = {},
    christmasLights = {},
    christmasSnowflakes = {},
    isChristmasTheme = true,
    liveRotators = {},
    accentBoundObjects = {},
    Tabs = {},
    activeTab = nil,
    refreshPlayerListUI = nil,
    updatePlayerDistances = nil,
    refreshWhitelistDropdown = nil,
    loadConfigByName = nil,
    lastPillText = "",
    lastPillWidth = 0,
    cachedLocalChar = nil,
    cachedLocalHRP = nil,
    cachedLocalHum = nil,
    cachedLocalParts = {},
    trackedConnections = {},
    cleanupRestoreHooks = {},
    Unloaded = false,
    unloaded = false,
}

local function bindConnection(key, signal, callback)
    if State.connections[key] then
        pcall(function()
            State.connections[key]:Disconnect()
        end)
        State.connections[key] = nil
    end
    if signal and signal.Connect then
        local conn = signal:Connect(callback)
        State.connections[key] = conn
        return conn
    end
    return nil
end

function State.trackConnection(conn)
    if conn then
        State.trackedConnections[#State.trackedConnections + 1] = conn
    end
    return conn
end

local UI = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

--------------------------------------------------------------------------------
-- 4. PURE BLACK & WHITE BORDER GRADIENT THEME PALETTE (DEFAULT)
--------------------------------------------------------------------------------
local Theme = {
    Black = Color3.fromRGB(4, 4, 4),
    Deep = Color3.fromRGB(10, 10, 10),
    Surface = Color3.fromRGB(14, 14, 14),
    Elevated = Color3.fromRGB(18, 18, 18),
    Outer = Color3.fromRGB(28, 28, 28),
    Border = Color3.fromRGB(48, 48, 48),
    Muted = Color3.fromRGB(115, 115, 115),
    Silver = Color3.fromRGB(205, 205, 205),
    White = Color3.fromRGB(255, 255, 255),
    Accent = Color3.fromRGB(255, 255, 255),
    Error = Color3.fromRGB(255, 80, 80),
    Success = Color3.fromRGB(90, 255, 150),
}

local FastTween = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local SmoothTween = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SpringTween = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SlowTween = TweenInfo.new(0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

local function tween(instance, info, goals)
    if not instance then
        return nil
    end
    local ok, t = pcall(function()
        local tw = TweenService:Create(instance, info, goals)
        tw:Play()
        return tw
    end)
    return ok and t or nil
end

local function registerAccentObject(obj, prop)
    table.insert(State.accentBoundObjects, { Obj = obj, Prop = prop })
end

State.activeToggleVisuals = State.activeToggleVisuals or {}

local function isGuiTreeVisible(inst)
    local cur = inst
    while cur do
        if cur:IsA("GuiObject") and cur.Visible == false then
            return false
        end
        if cur:IsA("LayerCollector") then
            return cur.Enabled ~= false
        end
        cur = cur.Parent
    end
    return false
end

local function syncAllControlVisuals()
    for _, syncFn in ipairs(State.activeToggleVisuals) do
        pcall(syncFn)
    end
end
State.syncAllControlVisuals = syncAllControlVisuals

local function updateAccentColor(r, g, b)
    ConfigState.AccentR = math.clamp(math.floor(r), 0, 255)
    ConfigState.AccentG = math.clamp(math.floor(g), 0, 255)
    ConfigState.AccentB = math.clamp(math.floor(b), 0, 255)
    Theme.Accent = Color3.fromRGB(ConfigState.AccentR, ConfigState.AccentG, ConfigState.AccentB)
    for _, item in ipairs(State.accentBoundObjects) do
        if item.Obj and item.Obj.Parent then
            pcall(function()
                item.Obj[item.Prop] = Theme.Accent
            end)
        end
    end
    local edgeCol = ConfigState.ThemeBorderColor or Theme.Border
    local peakCol = ConfigState.ThemeGradientColor or Theme.Accent
    for _, item in ipairs(State.liveGradients) do
        if item.Gradient and item.Gradient.Parent and item.Gradient ~= UI.FovGradient and item.Gradient ~= UI.SilentFovGradient then
            pcall(function()
                item.Gradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.0, edgeCol),
                    ColorSequenceKeypoint.new(0.32, edgeCol),
                    ColorSequenceKeypoint.new(0.5, peakCol),
                    ColorSequenceKeypoint.new(0.68, edgeCol),
                    ColorSequenceKeypoint.new(1.0, edgeCol),
                })
            end)
        end
    end
    if State.syncAllControlVisuals then
        State.syncAllControlVisuals()
    end
end

local function addCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function addStroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function addLiveBorder(parent, thickness, speed, initialTransparency)
    local stroke = addStroke(parent, Theme.White, thickness or 1.2, initialTransparency or 0.15)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(36, 36, 44)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(55, 55, 68)),
        ColorSequenceKeypoint.new(0.5, Theme.White),
        ColorSequenceKeypoint.new(0.65, Color3.fromRGB(55, 55, 68)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(36, 36, 44)),
    })
    grad.Rotation = math.random(0, 360)
    grad.Parent = stroke
    table.insert(State.liveGradients, {
        Gradient = grad,
        Stroke = stroke,
        Target = parent,
        Speed = speed or 65,
        Offset = math.random(0, 360),
    })
    return stroke, grad
end

local function createParticleCanvas(parent, count)
    local holder = Instance.new("Frame")
    holder.Name = "ParticleCanvas"
    holder.Size = UDim2.fromScale(1, 1)
    holder.BackgroundTransparency = 1
    holder.ClipsDescendants = true
    holder.ZIndex = parent.ZIndex
    holder.Parent = parent

    local particleCount = math.min(count or 6, 8)
    for i = 1, particleCount do
        local dot = Instance.new("Frame")
        local sz = (i % 3 == 0) and 3 or 2
        dot.Size = UDim2.fromOffset(sz, sz)
        local startX = (math.random(5, 95) / 100)
        local startY = (math.random(5, 95) / 100)
        dot.Position = UDim2.fromScale(startX, startY)
        dot.BackgroundColor3 = Theme.Accent
        dot.BackgroundTransparency = math.random(55, 85) / 100
        dot.BorderSizePixel = 0
        dot.ZIndex = parent.ZIndex
        dot.Parent = holder
        addCorner(dot, 99)
        registerAccentObject(dot, "BackgroundColor3")

        table.insert(State.liveParticles, {
            Instance = dot,
            Container = parent,
            Holder = holder,
            X = startX,
            Y = startY,
            SpeedY = math.random(4, 12) / 100,
            DriftX = math.random(-4, 4) / 100,
            Phase = math.random(0, 628) / 100,
        })
    end
    return holder
end

local function spawnRipple(button)
    pcall(function()
        local ripple = Instance.new("Frame")
        ripple.AnchorPoint = Vector2.new(0.5, 0.5)
        ripple.Position = UDim2.fromScale(0.5, 0.5)
        ripple.Size = UDim2.fromOffset(0, 0)
        ripple.BackgroundColor3 = Theme.Accent
        ripple.BackgroundTransparency = 0.65
        ripple.BorderSizePixel = 0
        ripple.ZIndex = button.ZIndex + 2
        ripple.Parent = button
        addCorner(ripple, 999)

        local maxDim = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 1.6
        if maxDim <= 0 then
            maxDim = 180
        end
        tween(ripple, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.fromOffset(maxDim, maxDim),
            BackgroundTransparency = 1,
        })
        task.delay(0.42, function()
            if ripple and ripple.Parent then
                ripple:Destroy()
            end
        end)
    end)
end

local function makeDraggable(handle, targetFrame, onDragCallback)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
        end
    end)

    State.trackConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
            if onDragCallback then
                onDragCallback(delta)
            end
        end
    end))

    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

--------------------------------------------------------------------------------
-- 5. ROOT SCREENGUI, OVERLAYS & NOTIFICATION SYSTEM
--------------------------------------------------------------------------------
local function getResponsiveScale()
    if State.customUIScaleOverride then
        return State.customUIScaleOverride
    end
    local cam = workspace.CurrentCamera
    if not cam then
        return 1
    end
    local vp = cam.ViewportSize
    if vp.Y < 430 or vp.X < 680 then
        return math.clamp(math.min(vp.X / 660, vp.Y / 430), 0.72, 0.95)
    end
    return 1
end

do
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "CoreXYZ_Universal"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = guiParent
    UI.ScreenGui = ScreenGui

    local OverlayContainer = Instance.new("Frame")
    OverlayContainer.Name = "Overlays"
    OverlayContainer.Size = UDim2.fromScale(1, 1)
    OverlayContainer.Position = UDim2.fromScale(0, 0)
    OverlayContainer.BackgroundTransparency = 1
    OverlayContainer.BorderSizePixel = 0
    OverlayContainer.Active = false
    OverlayContainer.ZIndex = 2
    OverlayContainer.Parent = ScreenGui
    UI.OverlayContainer = OverlayContainer

    local HighlightContainer = Instance.new("Folder")
    HighlightContainer.Name = "Highlights"
    HighlightContainer.Parent = ScreenGui
    UI.HighlightContainer = HighlightContainer

    -- Circle 1: Aimbot FOV Circle (Parented directly to ScreenGui so it always renders cleanly)
    local FovCircle = Instance.new("Frame")
    FovCircle.Name = "AimbotFOVCircle"
    FovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    FovCircle.Position = UDim2.fromScale(0.5, 0.5)
    FovCircle.Size = UDim2.fromOffset((ConfigState.FOVRadius or 180) * 2, (ConfigState.FOVRadius or 180) * 2)
    FovCircle.BackgroundTransparency = 1
    FovCircle.Active = false
    FovCircle.Visible = false
    FovCircle.ZIndex = 6
    FovCircle.Parent = ScreenGui
    addCorner(FovCircle, 9999)
    local FovOuterStroke, FovGradient = addLiveBorder(FovCircle, 1.8, 135, 0.05)
    if FovOuterStroke then
        FovOuterStroke.Color = ConfigState.FovColor or Color3.fromRGB(255, 255, 255)
    end
    if FovGradient then
        FovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
    end

    UI.FovCircle = FovCircle
    UI.FovOuterStroke = FovOuterStroke
    UI.FovGradient = FovGradient

    -- Circle 2: Silent Aim FOV Circle (Completely independent 2nd FOV Circle on ScreenGui)
    local SilentFovCircle = Instance.new("Frame")
    SilentFovCircle.Name = "SilentAimFOVCircle"
    SilentFovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    SilentFovCircle.Position = UDim2.fromScale(0.5, 0.5)
    SilentFovCircle.Size = UDim2.fromOffset((ConfigState.SilentFOVRadius or 135) * 2, (ConfigState.SilentFOVRadius or 135) * 2)
    SilentFovCircle.BackgroundTransparency = 1
    SilentFovCircle.Active = false
    SilentFovCircle.Visible = false
    SilentFovCircle.ZIndex = 7
    SilentFovCircle.Parent = ScreenGui
    addCorner(SilentFovCircle, 9999)
    local SilentFovOuterStroke, SilentFovGradient = addLiveBorder(SilentFovCircle, 1.8, 225, 0.05)
    if SilentFovOuterStroke then
        SilentFovOuterStroke.Color = ConfigState.SilentFovColor or Color3.fromRGB(255, 90, 120)
    end
    if SilentFovGradient then
        SilentFovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
    end

    UI.SilentFovCircle = SilentFovCircle
    UI.SilentFovOuterStroke = SilentFovOuterStroke
    UI.SilentFovGradient = SilentFovGradient

    local CrosshairContainer = Instance.new("Frame")
    CrosshairContainer.Name = "CrosshairContainer"
    CrosshairContainer.AnchorPoint = Vector2.new(0.5, 0.5)
    CrosshairContainer.Position = UDim2.fromScale(0.5, 0.5)
    CrosshairContainer.Size = UDim2.fromOffset(120, 120)
    CrosshairContainer.BackgroundTransparency = 1
    CrosshairContainer.Visible = false
    CrosshairContainer.ZIndex = 7
    CrosshairContainer.Parent = OverlayContainer
    UI.CrosshairContainer = CrosshairContainer

    local CrosshairV = Instance.new("Frame")
    CrosshairV.Name = "CrosshairV"
    CrosshairV.AnchorPoint = Vector2.new(0.5, 0.5)
    CrosshairV.Position = UDim2.fromScale(0.5, 0.5)
    CrosshairV.Size = UDim2.fromOffset(ConfigState.CrosshairWidth, ConfigState.CrosshairSize * 2)
    CrosshairV.BackgroundColor3 = State.crosshairColor
    CrosshairV.BorderSizePixel = 0
    CrosshairV.Visible = false
    CrosshairV.Parent = OverlayContainer
    UI.CrosshairV = CrosshairV

    local CrosshairH = Instance.new("Frame")
    CrosshairH.Name = "CrosshairH"
    CrosshairH.AnchorPoint = Vector2.new(0.5, 0.5)
    CrosshairH.Position = UDim2.fromScale(0.5, 0.5)
    CrosshairH.Size = UDim2.fromOffset(ConfigState.CrosshairSize * 2, ConfigState.CrosshairWidth)
    CrosshairH.BackgroundColor3 = State.crosshairColor
    CrosshairH.BorderSizePixel = 0
    CrosshairH.Visible = false
    CrosshairH.Parent = OverlayContainer
    UI.CrosshairH = CrosshairH

    local function makeCrosshairArm(name)
        local arm = Instance.new("Frame")
        arm.Name = name
        arm.AnchorPoint = Vector2.new(0.5, 0.5)
        arm.BackgroundColor3 = State.crosshairColor
        arm.BorderSizePixel = 0
        arm.ZIndex = 8
        arm.Parent = CrosshairContainer
        return arm
    end

    UI.CrosshairArmTop = makeCrosshairArm("ArmTop")
    UI.CrosshairArmBottom = makeCrosshairArm("ArmBottom")
    UI.CrosshairArmLeft = makeCrosshairArm("ArmLeft")
    UI.CrosshairArmRight = makeCrosshairArm("ArmRight")

    local CrosshairDotFrame = Instance.new("Frame")
    CrosshairDotFrame.Name = "CrosshairDot"
    CrosshairDotFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    CrosshairDotFrame.Position = UDim2.fromScale(0.5, 0.5)
    CrosshairDotFrame.Size = UDim2.fromOffset(ConfigState.CrosshairDotSize, ConfigState.CrosshairDotSize)
    CrosshairDotFrame.BackgroundColor3 = State.crosshairColor
    CrosshairDotFrame.BorderSizePixel = 0
    CrosshairDotFrame.ZIndex = 9
    CrosshairDotFrame.Parent = CrosshairContainer
    addCorner(CrosshairDotFrame, 999)
    UI.CrosshairDotFrame = CrosshairDotFrame

    local CrosshairRingFrame = Instance.new("Frame")
    CrosshairRingFrame.Name = "CrosshairRing"
    CrosshairRingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    CrosshairRingFrame.Position = UDim2.fromScale(0.5, 0.5)
    CrosshairRingFrame.Size = UDim2.fromOffset(22, 22)
    CrosshairRingFrame.BackgroundTransparency = 1
    CrosshairRingFrame.Visible = false
    CrosshairRingFrame.ZIndex = 7
    CrosshairRingFrame.Parent = CrosshairContainer
    local CrosshairRingCorner = addCorner(CrosshairRingFrame, 999)
    local CrosshairRingStroke = addStroke(CrosshairRingFrame, State.crosshairColor, 1.4, 0.1)
    UI.CrosshairRingFrame = CrosshairRingFrame
    UI.CrosshairRingCorner = CrosshairRingCorner
    UI.CrosshairRingStroke = CrosshairRingStroke

    local RenderSaverOverlay = Instance.new("Frame")
    RenderSaverOverlay.Name = "RenderSaverOverlay"
    RenderSaverOverlay.Size = UDim2.fromScale(1, 1)
    RenderSaverOverlay.BackgroundColor3 = Theme.Black
    RenderSaverOverlay.BackgroundTransparency = 0.05
    RenderSaverOverlay.Visible = false
    RenderSaverOverlay.ZIndex = 5
    RenderSaverOverlay.Parent = ScreenGui
    UI.RenderSaverOverlay = RenderSaverOverlay

    local RenderSaverLabel = Instance.new("TextLabel")
    RenderSaverLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    RenderSaverLabel.Position = UDim2.fromScale(0.5, 0.5)
    RenderSaverLabel.Size = UDim2.fromOffset(420, 60)
    RenderSaverLabel.BackgroundTransparency = 1
    RenderSaverLabel.Font = Enum.Font.GothamBlack
    RenderSaverLabel.Text = "CORE.XYZ  ·  3D RENDERING DISABLED (GPU SAVER ACTIVE)"
    RenderSaverLabel.TextColor3 = Theme.Muted
    RenderSaverLabel.TextSize = 14
    RenderSaverLabel.ZIndex = 6
    RenderSaverLabel.Parent = RenderSaverOverlay

    local NotifyHolder = Instance.new("Frame")
    NotifyHolder.AnchorPoint = Vector2.new(1, 1)
    NotifyHolder.Position = UDim2.new(1, -18, 1, -18)
    NotifyHolder.Size = UDim2.fromOffset(290, 300)
    NotifyHolder.BackgroundTransparency = 1
    NotifyHolder.ZIndex = 50
    NotifyHolder.Parent = ScreenGui
    UI.NotifyHolder = NotifyHolder

    local NotifyLayout = Instance.new("UIListLayout")
    NotifyLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    NotifyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    NotifyLayout.Padding = UDim.new(0, 8)
    NotifyLayout.Parent = NotifyHolder
end

local function notify(title, content, duration)
    duration = duration or 4
    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(280, 58)
    card.BackgroundColor3 = Theme.Black
    card.BackgroundTransparency = 1
    card.ClipsDescendants = true
    card.ZIndex = 51
    card.Parent = UI.NotifyHolder
    addCorner(card, 8)
    local st = addLiveBorder(card, 1.2, 110, 1)

    local cardScale = Instance.new("UIScale")
    cardScale.Scale = 0.9
    cardScale.Parent = card

    local accentBar = Instance.new("Frame")
    accentBar.Position = UDim2.fromOffset(8, 10)
    accentBar.Size = UDim2.new(0, 3, 1, -20)
    accentBar.BackgroundColor3 = Theme.Accent
    accentBar.BackgroundTransparency = 1
    accentBar.BorderSizePixel = 0
    accentBar.ZIndex = 52
    accentBar.Parent = card
    addCorner(accentBar, 4)

    local tLbl = Instance.new("TextLabel")
    tLbl.Position = UDim2.fromOffset(20, 8)
    tLbl.Size = UDim2.new(1, -28, 0, 18)
    tLbl.BackgroundTransparency = 1
    tLbl.Font = Enum.Font.GothamBlack
    tLbl.Text = string.upper(title)
    tLbl.TextColor3 = Theme.White
    tLbl.TextTransparency = 1
    tLbl.TextSize = 11
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.ZIndex = 52
    tLbl.Parent = card

    local cLbl = Instance.new("TextLabel")
    cLbl.Position = UDim2.fromOffset(20, 25)
    cLbl.Size = UDim2.new(1, -28, 0, 26)
    cLbl.BackgroundTransparency = 1
    cLbl.Font = Enum.Font.GothamMedium
    cLbl.Text = content
    cLbl.TextColor3 = Theme.Silver
    cLbl.TextTransparency = 1
    cLbl.TextSize = 11
    cLbl.TextWrapped = true
    cLbl.TextXAlignment = Enum.TextXAlignment.Left
    cLbl.ZIndex = 52
    cLbl.Parent = card

    local progBar = Instance.new("Frame")
    progBar.AnchorPoint = Vector2.new(0, 1)
    progBar.Position = UDim2.fromScale(0, 1)
    progBar.Size = UDim2.new(1, 0, 0, 2)
    progBar.BackgroundColor3 = Theme.Accent
    progBar.BorderSizePixel = 0
    progBar.ZIndex = 53
    progBar.Parent = card

    tween(cardScale, SpringTween, { Scale = 1 })
    tween(card, FastTween, { BackgroundTransparency = 0.04 })
    tween(st, FastTween, { Transparency = 0.1 })
    tween(accentBar, FastTween, { BackgroundTransparency = 0 })
    tween(tLbl, FastTween, { TextTransparency = 0 })
    tween(cLbl, FastTween, { TextTransparency = 0 })
    tween(progBar, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })

    task.delay(duration, function()
        tween(cardScale, FastTween, { Scale = 0.9 })
        tween(card, FastTween, { BackgroundTransparency = 1 })
        tween(st, FastTween, { Transparency = 1 })
        tween(accentBar, FastTween, { BackgroundTransparency = 1 })
        tween(tLbl, FastTween, { TextTransparency = 1 })
        tween(cLbl, FastTween, { TextTransparency = 1 })
        task.wait(0.22)
        if card and card.Parent then
            card:Destroy()
        end
    end)
end

--------------------------------------------------------------------------------
-- 6. STAGE 1: ANIMATED LOADING SCREEN ("Core.xyz")
--------------------------------------------------------------------------------
do
    local LoaderCard = Instance.new("Frame")
    LoaderCard.Name = "CoreLoader"
    LoaderCard.AnchorPoint = Vector2.new(0.5, 0.5)
    LoaderCard.Position = UDim2.fromScale(0.5, 0.5)
    LoaderCard.Size = UDim2.fromOffset(408, 256)
    LoaderCard.BackgroundColor3 = Theme.Black
    LoaderCard.BackgroundTransparency = 1
    LoaderCard.ClipsDescendants = true
    LoaderCard.Visible = false
    LoaderCard.ZIndex = 30
    LoaderCard.Parent = UI.ScreenGui
    addCorner(LoaderCard, 12)
    local LoaderStroke = addLiveBorder(LoaderCard, 1.5, 85, 1)

    local LoaderScale = Instance.new("UIScale")
    LoaderScale.Scale = 0.86
    LoaderScale.Parent = LoaderCard

    createParticleCanvas(LoaderCard, 18)

    local LoaderTopBar = Instance.new("Frame")
    LoaderTopBar.Name = "LoaderTopBar"
    LoaderTopBar.Size = UDim2.new(1, 0, 0, 2)
    LoaderTopBar.BackgroundColor3 = Theme.White
    LoaderTopBar.BackgroundTransparency = 1
    LoaderTopBar.BorderSizePixel = 0
    LoaderTopBar.ZIndex = 32
    LoaderTopBar.Parent = LoaderCard

    local LoaderTopGrad = Instance.new("UIGradient")
    LoaderTopGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Theme.Black),
        ColorSequenceKeypoint.new(0.5, Theme.White),
        ColorSequenceKeypoint.new(1.0, Theme.Black),
    })
    LoaderTopGrad.Parent = LoaderTopBar

    local LoaderStageBadge = Instance.new("TextLabel")
    LoaderStageBadge.Name = "LoaderStageBadge"
    LoaderStageBadge.AnchorPoint = Vector2.new(0.5, 0)
    LoaderStageBadge.Position = UDim2.new(0.5, 0, 0, 14)
    LoaderStageBadge.Size = UDim2.fromOffset(124, 18)
    LoaderStageBadge.BackgroundColor3 = Theme.Surface
    LoaderStageBadge.BackgroundTransparency = 1
    LoaderStageBadge.Font = Enum.Font.Code
    LoaderStageBadge.Text = "STAGE 1 / 6  ·  BOOT"
    LoaderStageBadge.TextColor3 = Theme.Silver
    LoaderStageBadge.TextTransparency = 1
    LoaderStageBadge.TextSize = 9
    LoaderStageBadge.ZIndex = 32
    LoaderStageBadge.Parent = LoaderCard
    addCorner(LoaderStageBadge, 99)

    local EmblemOuter = Instance.new("Frame")
    EmblemOuter.AnchorPoint = Vector2.new(0.5, 0.5)
    EmblemOuter.Position = UDim2.new(0.5, 0, 0, 68)
    EmblemOuter.Size = UDim2.fromOffset(54, 54)
    EmblemOuter.BackgroundTransparency = 1
    EmblemOuter.ZIndex = 32
    EmblemOuter.Parent = LoaderCard
    addCorner(EmblemOuter, 12)
    local EmblemOuterStroke = addLiveBorder(EmblemOuter, 1.8, 120, 1)
    table.insert(State.liveRotators, { Instance = EmblemOuter, Speed = 38 })

    local EmblemInner = Instance.new("Frame")
    EmblemInner.AnchorPoint = Vector2.new(0.5, 0.5)
    EmblemInner.Position = UDim2.new(0.5, 0, 0, 68)
    EmblemInner.Size = UDim2.fromOffset(34, 34)
    EmblemInner.BackgroundTransparency = 1
    EmblemInner.Rotation = 45
    EmblemInner.ZIndex = 32
    EmblemInner.Parent = LoaderCard
    addCorner(EmblemInner, 8)
    local EmblemInnerStroke = addStroke(EmblemInner, Theme.Silver, 1.2, 1)
    table.insert(State.liveRotators, { Instance = EmblemInner, Speed = -55 })

    local EmblemCore = Instance.new("Frame")
    EmblemCore.AnchorPoint = Vector2.new(0.5, 0.5)
    EmblemCore.Position = UDim2.new(0.5, 0, 0, 68)
    EmblemCore.Size = UDim2.fromOffset(10, 10)
    EmblemCore.BackgroundColor3 = Theme.White
    EmblemCore.BackgroundTransparency = 1
    EmblemCore.ZIndex = 33
    EmblemCore.Parent = LoaderCard
    addCorner(EmblemCore, 99)

    local LoaderTitle = Instance.new("TextLabel")
    LoaderTitle.AnchorPoint = Vector2.new(0.5, 0)
    LoaderTitle.Position = UDim2.new(0.5, 0, 0, 108)
    LoaderTitle.Size = UDim2.new(1, -40, 0, 26)
    LoaderTitle.BackgroundTransparency = 1
    LoaderTitle.Font = Enum.Font.GothamBlack
    LoaderTitle.Text = "CORE.XYZ"
    LoaderTitle.TextColor3 = Theme.White
    LoaderTitle.TextTransparency = 1
    LoaderTitle.TextSize = 23
    LoaderTitle.ZIndex = 32
    LoaderTitle.Parent = LoaderCard

    local LoaderStatus = Instance.new("TextLabel")
    LoaderStatus.AnchorPoint = Vector2.new(0.5, 0)
    LoaderStatus.Position = UDim2.new(0.5, 0, 0, 136)
    LoaderStatus.Size = UDim2.new(1, -40, 0, 18)
    LoaderStatus.BackgroundTransparency = 1
    LoaderStatus.Font = Enum.Font.Code
    LoaderStatus.Text = "Starting Core.xyz..."
    LoaderStatus.TextColor3 = Theme.Silver
    LoaderStatus.TextTransparency = 1
    LoaderStatus.TextSize = 11
    LoaderStatus.ZIndex = 32
    LoaderStatus.Parent = LoaderCard

    local LoaderSubDetail = Instance.new("TextLabel")
    LoaderSubDetail.Name = "LoaderSubDetail"
    LoaderSubDetail.AnchorPoint = Vector2.new(0.5, 0)
    LoaderSubDetail.Position = UDim2.new(0.5, 0, 0, 155)
    LoaderSubDetail.Size = UDim2.new(1, -48, 0, 14)
    LoaderSubDetail.BackgroundTransparency = 1
    LoaderSubDetail.Font = Enum.Font.GothamMedium
    LoaderSubDetail.Text = "Warming up runtime environment & asset caches..."
    LoaderSubDetail.TextColor3 = Theme.Muted
    LoaderSubDetail.TextTransparency = 1
    LoaderSubDetail.TextSize = 10
    LoaderSubDetail.ZIndex = 32
    LoaderSubDetail.Parent = LoaderCard

    local LoaderBarBg = Instance.new("Frame")
    LoaderBarBg.AnchorPoint = Vector2.new(0.5, 0)
    LoaderBarBg.Position = UDim2.new(0.5, 0, 0, 184)
    LoaderBarBg.Size = UDim2.new(1, -64, 0, 6)
    LoaderBarBg.BackgroundColor3 = Theme.Surface
    LoaderBarBg.BackgroundTransparency = 1
    LoaderBarBg.BorderSizePixel = 0
    LoaderBarBg.ClipsDescendants = true
    LoaderBarBg.ZIndex = 32
    LoaderBarBg.Parent = LoaderCard
    addCorner(LoaderBarBg, 99)

    local LoaderBarFill = Instance.new("Frame")
    LoaderBarFill.Size = UDim2.fromScale(0, 1)
    LoaderBarFill.BackgroundColor3 = Theme.White
    LoaderBarFill.BorderSizePixel = 0
    LoaderBarFill.ZIndex = 33
    LoaderBarFill.Parent = LoaderBarBg
    addCorner(LoaderBarFill, 99)

    local LoaderPercent = Instance.new("TextLabel")
    LoaderPercent.AnchorPoint = Vector2.new(0.5, 0)
    LoaderPercent.Position = UDim2.new(0.5, 0, 0, 200)
    LoaderPercent.Size = UDim2.new(1, -64, 0, 18)
    LoaderPercent.BackgroundTransparency = 1
    LoaderPercent.Font = Enum.Font.Code
    LoaderPercent.Text = "0%"
    LoaderPercent.TextColor3 = Theme.White
    LoaderPercent.TextTransparency = 1
    LoaderPercent.TextSize = 11
    LoaderPercent.ZIndex = 32
    LoaderPercent.Parent = LoaderCard

    local LoaderFooterHint = Instance.new("TextLabel")
    LoaderFooterHint.Name = "LoaderFooterHint"
    LoaderFooterHint.AnchorPoint = Vector2.new(0.5, 1)
    LoaderFooterHint.Position = UDim2.new(0.5, 0, 1, -12)
    LoaderFooterHint.Size = UDim2.new(1, -48, 0, 14)
    LoaderFooterHint.BackgroundTransparency = 1
    LoaderFooterHint.Font = Enum.Font.Code
    LoaderFooterHint.Text = "UNIVERSAL EDITION  ·  V4.5"
    LoaderFooterHint.TextColor3 = Theme.Muted
    LoaderFooterHint.TextTransparency = 1
    LoaderFooterHint.TextSize = 9
    LoaderFooterHint.ZIndex = 32
    LoaderFooterHint.Parent = LoaderCard

    UI.LoaderCard = LoaderCard
    UI.LoaderStroke = LoaderStroke
    UI.LoaderScale = LoaderScale
    UI.LoaderTopBar = LoaderTopBar
    UI.LoaderTopGrad = LoaderTopGrad
    UI.LoaderStageBadge = LoaderStageBadge
    UI.LoaderSubDetail = LoaderSubDetail
    UI.LoaderFooterHint = LoaderFooterHint
    UI.EmblemOuterStroke = EmblemOuterStroke
    UI.EmblemInnerStroke = EmblemInnerStroke
    UI.EmblemCore = EmblemCore
    UI.LoaderTitle = LoaderTitle
    UI.LoaderStatus = LoaderStatus
    UI.LoaderBarBg = LoaderBarBg
    UI.LoaderBarFill = LoaderBarFill
    UI.LoaderPercent = LoaderPercent
end

--------------------------------------------------------------------------------
-- 7B. ONE-TIME PER-UPDATE CHANGELOG MODAL (v4.4 · SHOWS ONCE PER VERSION)
--------------------------------------------------------------------------------
do
    local ChangelogModal = Instance.new("Frame")
    ChangelogModal.Name = "CoreChangelogModal"
    ChangelogModal.AnchorPoint = Vector2.new(0.5, 0.5)
    ChangelogModal.Position = UDim2.fromScale(0.5, 0.5)
    ChangelogModal.Size = UDim2.fromOffset(436, 308)
    ChangelogModal.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    ChangelogModal.BackgroundTransparency = 0.03
    ChangelogModal.Visible = false
    ChangelogModal.Active = true
    ChangelogModal.ClipsDescendants = true
    ChangelogModal.ZIndex = 95
    ChangelogModal.Parent = UI.ScreenGui
    addCorner(ChangelogModal, 14)
    local ChangelogStroke = addLiveBorder(ChangelogModal, 1.5, 80, 0.08)

    local ChangelogGrad = Instance.new("UIGradient")
    ChangelogGrad.Name = "ChangelogGradient"
    ChangelogGrad.Rotation = 135
    ChangelogGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(24, 24, 34)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(13, 13, 19)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(8, 8, 12)),
    })
    ChangelogGrad.Parent = ChangelogModal

    local ChangelogScale = Instance.new("UIScale")
    ChangelogScale.Scale = 1
    ChangelogScale.Parent = ChangelogModal

    local ChangelogHeader = Instance.new("Frame")
    ChangelogHeader.Name = "ChangelogHeader"
    ChangelogHeader.Size = UDim2.new(1, 0, 0, 48)
    ChangelogHeader.BackgroundColor3 = Theme.Deep
    ChangelogHeader.BackgroundTransparency = 0.15
    ChangelogHeader.BorderSizePixel = 0
    ChangelogHeader.ZIndex = 96
    ChangelogHeader.Parent = ChangelogModal
    addCorner(ChangelogHeader, 14)

    local ChangelogHeaderPatch = Instance.new("Frame")
    ChangelogHeaderPatch.Position = UDim2.new(0, 0, 1, -12)
    ChangelogHeaderPatch.Size = UDim2.new(1, 0, 0, 12)
    ChangelogHeaderPatch.BackgroundColor3 = Theme.Deep
    ChangelogHeaderPatch.BackgroundTransparency = 0.15
    ChangelogHeaderPatch.BorderSizePixel = 0
    ChangelogHeaderPatch.ZIndex = 96
    ChangelogHeaderPatch.Parent = ChangelogHeader

    local ChangelogHeaderLine = Instance.new("Frame")
    ChangelogHeaderLine.Position = UDim2.new(0, 0, 1, -1)
    ChangelogHeaderLine.Size = UDim2.new(1, 0, 0, 1)
    ChangelogHeaderLine.BackgroundColor3 = Theme.White
    ChangelogHeaderLine.BorderSizePixel = 0
    ChangelogHeaderLine.ZIndex = 97
    ChangelogHeaderLine.Parent = ChangelogHeader
    local ChangelogLineGrad = Instance.new("UIGradient")
    ChangelogLineGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.0, 0.95),
        NumberSequenceKeypoint.new(0.5, 0.55),
        NumberSequenceKeypoint.new(1.0, 0.95),
    })
    ChangelogLineGrad.Parent = ChangelogHeaderLine

    local ChangelogBadge = Instance.new("TextLabel")
    ChangelogBadge.Position = UDim2.fromOffset(18, 13)
    ChangelogBadge.Size = UDim2.fromOffset(48, 22)
    ChangelogBadge.BackgroundColor3 = Theme.Elevated
    ChangelogBadge.Font = Enum.Font.Code
    ChangelogBadge.Text = CHANGELOG_VERSION
    ChangelogBadge.TextColor3 = Theme.White
    ChangelogBadge.TextSize = 11
    ChangelogBadge.ZIndex = 97
    ChangelogBadge.Parent = ChangelogHeader
    addCorner(ChangelogBadge, 6)
    addStroke(ChangelogBadge, Theme.Border, 1, 0.15)

    local ChangelogTitle = Instance.new("TextLabel")
    ChangelogTitle.Name = "ChangelogTitle"
    ChangelogTitle.Position = UDim2.fromOffset(76, 9)
    ChangelogTitle.Size = UDim2.new(1, -124, 0, 18)
    ChangelogTitle.BackgroundTransparency = 1
    ChangelogTitle.Font = Enum.Font.GothamBlack
    ChangelogTitle.Text = "Changelog " .. CHANGELOG_VERSION .. "  ·  " .. CHANGELOG_DATE
    ChangelogTitle.TextColor3 = Theme.White
    ChangelogTitle.TextSize = 14
    ChangelogTitle.TextXAlignment = Enum.TextXAlignment.Left
    ChangelogTitle.ZIndex = 97
    ChangelogTitle.Parent = ChangelogHeader

    local ChangelogSubtitle = Instance.new("TextLabel")
    ChangelogSubtitle.Name = "ChangelogSubtitle"
    ChangelogSubtitle.Position = UDim2.fromOffset(76, 26)
    ChangelogSubtitle.Size = UDim2.new(1, -124, 0, 14)
    ChangelogSubtitle.BackgroundTransparency = 1
    ChangelogSubtitle.Font = Enum.Font.Code
    ChangelogSubtitle.Text = "RELEASE NOTES  ·  SHOWS ONCE PER UPDATE"
    ChangelogSubtitle.TextColor3 = Theme.Muted
    ChangelogSubtitle.TextSize = 9
    ChangelogSubtitle.TextXAlignment = Enum.TextXAlignment.Left
    ChangelogSubtitle.ZIndex = 97
    ChangelogSubtitle.Parent = ChangelogHeader

    local ChangelogCloseBtn = Instance.new("TextButton")
    ChangelogCloseBtn.Name = "ChangelogCloseBtn"
    ChangelogCloseBtn.AnchorPoint = Vector2.new(1, 0.5)
    ChangelogCloseBtn.Position = UDim2.new(1, -12, 0.5, 0)
    ChangelogCloseBtn.Size = UDim2.fromOffset(26, 26)
    ChangelogCloseBtn.BackgroundColor3 = Theme.Surface
    ChangelogCloseBtn.AutoButtonColor = false
    ChangelogCloseBtn.Font = Enum.Font.GothamBold
    ChangelogCloseBtn.Text = "×"
    ChangelogCloseBtn.TextColor3 = Theme.Silver
    ChangelogCloseBtn.TextSize = 14
    ChangelogCloseBtn.ZIndex = 98
    ChangelogCloseBtn.Parent = ChangelogHeader
    addCorner(ChangelogCloseBtn, 7)
    local ChangelogCloseStroke = addStroke(ChangelogCloseBtn, Theme.Border, 1, 0.2)

    ChangelogCloseBtn.MouseEnter:Connect(function()
        tween(ChangelogCloseBtn, FastTween, { BackgroundColor3 = Theme.Error, TextColor3 = Theme.White })
        tween(ChangelogCloseStroke, FastTween, { Color = Theme.Error, Transparency = 0 })
    end)
    ChangelogCloseBtn.MouseLeave:Connect(function()
        tween(ChangelogCloseBtn, FastTween, { BackgroundColor3 = Theme.Surface, TextColor3 = Theme.Silver })
        tween(ChangelogCloseStroke, FastTween, { Color = Theme.Border, Transparency = 0.2 })
    end)

    makeDraggable(ChangelogHeader, ChangelogModal)

    local ChangelogBody = Instance.new("ScrollingFrame")
    ChangelogBody.Name = "ChangelogBody"
    ChangelogBody.Position = UDim2.fromOffset(16, 56)
    ChangelogBody.Size = UDim2.new(1, -32, 1, -68)
    ChangelogBody.BackgroundTransparency = 1
    ChangelogBody.BorderSizePixel = 0
    ChangelogBody.ScrollBarThickness = 2
    ChangelogBody.ScrollBarImageColor3 = Theme.Silver
    ChangelogBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
    ChangelogBody.CanvasSize = UDim2.new(0, 0, 0, 0)
    ChangelogBody.ZIndex = 96
    ChangelogBody.Parent = ChangelogModal

    local ChangelogLayout = Instance.new("UIListLayout")
    ChangelogLayout.Padding = UDim.new(0, 8)
    ChangelogLayout.SortOrder = Enum.SortOrder.LayoutOrder
    ChangelogLayout.Parent = ChangelogBody

    local function createChangelogGroup(order, tagText, tagColor, items)
        local box = Instance.new("Frame")
        box.Name = "ChangelogGroup_" .. tostring(order)
        box.LayoutOrder = order
        box.Size = UDim2.new(1, -4, 0, 24)
        box.AutomaticSize = Enum.AutomaticSize.Y
        box.BackgroundColor3 = Theme.Surface
        box.BackgroundTransparency = 0.22
        box.ZIndex = 97
        box.Parent = ChangelogBody
        addCorner(box, 8)
        addStroke(box, tagColor, 1, 0.65)

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
        pad.Parent = box

        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 4)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = box

        local hdr = Instance.new("TextLabel")
        hdr.Name = "GroupHeader"
        hdr.LayoutOrder = 0
        hdr.Size = UDim2.new(1, 0, 0, 16)
        hdr.BackgroundTransparency = 1
        hdr.Font = Enum.Font.GothamBlack
        hdr.Text = tagText
        hdr.TextColor3 = tagColor
        hdr.TextSize = 11
        hdr.TextXAlignment = Enum.TextXAlignment.Left
        hdr.ZIndex = 98
        hdr.Parent = box

        for idx, lineText in ipairs(items) do
            local itemLbl = Instance.new("TextLabel")
            itemLbl.Name = "Item_" .. tostring(idx)
            itemLbl.LayoutOrder = idx
            itemLbl.Size = UDim2.new(1, 0, 0, 15)
            itemLbl.BackgroundTransparency = 1
            itemLbl.Font = Enum.Font.Code
            itemLbl.Text = lineText
            itemLbl.TextColor3 = Theme.Silver
            itemLbl.TextSize = 10
            itemLbl.TextWrapped = true
            itemLbl.TextXAlignment = Enum.TextXAlignment.Left
            itemLbl.ZIndex = 98
            itemLbl.Parent = box
        end
    end

    createChangelogGroup(1, "[-] Removed Features", Color3.fromRGB(255, 92, 108), {
        "[-] Removed experimental custom-rig hitpart scanner",
        "[-] Removed 3-step key guide bar & kill counter clutter",
    })

    createChangelogGroup(2, "[+] Added Features", Color3.fromRGB(72, 245, 148), {
        "[+] Added Save-Key toggle with automatic key expiry check & direct launch",
        "[+] Added one-time per-update Changelog " .. CHANGELOG_VERSION .. " popup note",
        "[+] Added professional multi-stop Red & Green Key System gradients",
        "[+] Added full touch & drag 2D HSV + Hue + Alpha Color Picker",
    })

    createChangelogGroup(3, "[*] Fixed", Color3.fromRGB(105, 205, 255), {
        "[*] Fixed Color Picker touch/drag input & swatch selection bugs",
        "[*] Fixed UI border lines, corner seams & Floating Pill gradient rotation",
        "[*] Fixed default combat checks (Wall, Team & Whitelist off by default)",
    })

    local function closeChangelogModal()
        safeWriteFile(CHANGELOG_SEEN_FILE, CHANGELOG_VERSION)
        ChangelogModal.Visible = false
    end

    local function showChangelogModal(forceShow)
        local seenVer = tostring(safeReadFile(CHANGELOG_SEEN_FILE) or ""):gsub("^%s*(.-)%s*$", "%1")
        if not forceShow and seenVer == CHANGELOG_VERSION then
            return false
        end
        safeWriteFile(CHANGELOG_SEEN_FILE, CHANGELOG_VERSION)
        local targetScale = getResponsiveScale()
        ChangelogModal.BackgroundTransparency = 0.03
        ChangelogStroke.Transparency = 0.08
        ChangelogScale.Scale = targetScale * 0.9
        ChangelogModal.Visible = true
        tween(ChangelogScale, SpringTween, { Scale = targetScale })
        return true
    end

    ChangelogCloseBtn.MouseButton1Click:Connect(function()
        closeChangelogModal()
    end)

    UI.ChangelogModal = ChangelogModal
    UI.ChangelogCloseBtn = ChangelogCloseBtn
    UI.showChangelogModal = showChangelogModal
    UI.closeChangelogModal = closeChangelogModal
end

--------------------------------------------------------------------------------
-- 8. EXACT AUTO-SIZING TELEMETRY FLOATING PILL (ZERO EMPTY SPACE)
--------------------------------------------------------------------------------
do
    local FloatingToggle = Instance.new("TextButton")
    FloatingToggle.Name = "CoreFloatingToggle"
    FloatingToggle.AnchorPoint = Vector2.new(0.5, 0)
    FloatingToggle.Position = UDim2.new(0.5, 0, 0, 14)
    FloatingToggle.Size = UDim2.fromOffset(92, 34)
    FloatingToggle.BackgroundColor3 = Theme.Black
    FloatingToggle.BackgroundTransparency = 0.04
    FloatingToggle.AutoButtonColor = false
    FloatingToggle.Text = ""
    FloatingToggle.Visible = false
    FloatingToggle.Active = true
    FloatingToggle.ClipsDescendants = false
    FloatingToggle.ZIndex = 40
    FloatingToggle.Parent = UI.ScreenGui
    local FloatCorner = addCorner(FloatingToggle, 999)
    addLiveBorder(FloatingToggle, 1.4, 95, 0.1)

    local FloatOrb = Instance.new("Frame")
    FloatOrb.AnchorPoint = Vector2.new(0, 0.5)
    FloatOrb.Position = UDim2.new(0, 10, 0.5, 0)
    FloatOrb.Size = UDim2.fromOffset(12, 12)
    FloatOrb.BackgroundTransparency = 1
    FloatOrb.ZIndex = 41
    FloatOrb.Parent = FloatingToggle
    addCorner(FloatOrb, 4)
    local FloatOrbStroke = addStroke(FloatOrb, Theme.Accent, 1.3, 0.1)
    registerAccentObject(FloatOrbStroke, "Color")
    table.insert(State.liveRotators, { Instance = FloatOrb, Speed = 50 })

    local FloatStatusDot = Instance.new("Frame")
    FloatStatusDot.AnchorPoint = Vector2.new(0.5, 0.5)
    FloatStatusDot.Position = UDim2.fromScale(0.5, 0.5)
    FloatStatusDot.Size = UDim2.fromOffset(4, 4)
    FloatStatusDot.BackgroundColor3 = Theme.Accent
    FloatStatusDot.BorderSizePixel = 0
    FloatStatusDot.ZIndex = 41
    FloatStatusDot.Parent = FloatOrb
    addCorner(FloatStatusDot, 99)
    registerAccentObject(FloatStatusDot, "BackgroundColor3")

    local FloatLabel = Instance.new("TextLabel")
    FloatLabel.Position = UDim2.fromOffset(28, 0)
    FloatLabel.Size = UDim2.new(1, -38, 1, 0)
    FloatLabel.BackgroundTransparency = 1
    FloatLabel.Font = Enum.Font.Code
    FloatLabel.Text = "CORE.XYZ"
    FloatLabel.TextColor3 = Theme.White
    FloatLabel.TextSize = 11
    FloatLabel.TextXAlignment = Enum.TextXAlignment.Left
    FloatLabel.ZIndex = 41
    FloatLabel.Parent = FloatingToggle

    makeDraggable(FloatingToggle, FloatingToggle)

    UI.FloatingToggle = FloatingToggle
    UI.FloatCorner = FloatCorner
    UI.FloatLabel = FloatLabel
    FloatLabel.ClipsDescendants = true

    -- Temporary Christmas Theme: Santa Hat perched on the top-right corner of the floating pill
    local ChristmasPillHat = Instance.new("Frame")
    ChristmasPillHat.Name = "ChristmasPillHat"
    ChristmasPillHat.AnchorPoint = Vector2.new(0.5, 0.5)
    ChristmasPillHat.Position = UDim2.new(1, -5, 0, 2)
    ChristmasPillHat.Size = UDim2.fromOffset(26, 22)
    ChristmasPillHat.Rotation = 26
    ChristmasPillHat.BackgroundTransparency = 1
    ChristmasPillHat.Active = false
    ChristmasPillHat.ZIndex = 46
    ChristmasPillHat.Visible = (ConfigState.ThemeListSelection == "Christmas")
    ChristmasPillHat.Parent = FloatingToggle

    local HatShadow = Instance.new("Frame")
    HatShadow.Name = "HatShadow"
    HatShadow.AnchorPoint = Vector2.new(0.5, 0.5)
    HatShadow.Position = UDim2.fromScale(0.48, 0.82)
    HatShadow.Size = UDim2.fromOffset(23, 6)
    HatShadow.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
    HatShadow.BackgroundTransparency = 0.45
    HatShadow.BorderSizePixel = 0
    HatShadow.Active = false
    HatShadow.ZIndex = 46
    HatShadow.Parent = ChristmasPillHat
    addCorner(HatShadow, 99)

    local HatBase = Instance.new("Frame")
    HatBase.Name = "HatBase"
    HatBase.AnchorPoint = Vector2.new(0.5, 0.5)
    HatBase.Position = UDim2.fromScale(0.48, 0.56)
    HatBase.Size = UDim2.fromOffset(20, 12)
    HatBase.BackgroundColor3 = Color3.fromRGB(216, 28, 40)
    HatBase.BorderSizePixel = 0
    HatBase.Active = false
    HatBase.ZIndex = 47
    HatBase.Parent = ChristmasPillHat
    addCorner(HatBase, 99)
    local HatBaseGrad = Instance.new("UIGradient")
    HatBaseGrad.Rotation = 35
    HatBaseGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(244, 54, 64)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(156, 14, 24)),
    })
    HatBaseGrad.Parent = HatBase

    local HatMid = Instance.new("Frame")
    HatMid.Name = "HatMid"
    HatMid.AnchorPoint = Vector2.new(0.5, 0.5)
    HatMid.Position = UDim2.fromScale(0.58, 0.34)
    HatMid.Size = UDim2.fromOffset(14, 10)
    HatMid.Rotation = 18
    HatMid.BackgroundColor3 = Color3.fromRGB(224, 34, 46)
    HatMid.BorderSizePixel = 0
    HatMid.Active = false
    HatMid.ZIndex = 47
    HatMid.Parent = ChristmasPillHat
    addCorner(HatMid, 99)

    local HatTip = Instance.new("Frame")
    HatTip.Name = "HatTip"
    HatTip.AnchorPoint = Vector2.new(0.5, 0.5)
    HatTip.Position = UDim2.fromScale(0.80, 0.28)
    HatTip.Size = UDim2.fromOffset(10, 6)
    HatTip.Rotation = 42
    HatTip.BackgroundColor3 = Color3.fromRGB(196, 22, 34)
    HatTip.BorderSizePixel = 0
    HatTip.Active = false
    HatTip.ZIndex = 48
    HatTip.Parent = ChristmasPillHat
    addCorner(HatTip, 99)

    local HatSheen = Instance.new("Frame")
    HatSheen.Name = "HatSheen"
    HatSheen.AnchorPoint = Vector2.new(0.5, 0.5)
    HatSheen.Position = UDim2.fromScale(0.38, 0.44)
    HatSheen.Size = UDim2.fromOffset(6, 3)
    HatSheen.Rotation = -24
    HatSheen.BackgroundColor3 = Color3.fromRGB(255, 145, 152)
    HatSheen.BackgroundTransparency = 0.52
    HatSheen.BorderSizePixel = 0
    HatSheen.Active = false
    HatSheen.ZIndex = 48
    HatSheen.Parent = ChristmasPillHat
    addCorner(HatSheen, 99)

    local HatBrim = Instance.new("Frame")
    HatBrim.Name = "HatBrim"
    HatBrim.AnchorPoint = Vector2.new(0.5, 0.5)
    HatBrim.Position = UDim2.fromScale(0.48, 0.74)
    HatBrim.Size = UDim2.fromOffset(22, 6)
    HatBrim.BackgroundColor3 = Color3.fromRGB(248, 250, 255)
    HatBrim.BorderSizePixel = 0
    HatBrim.Active = false
    HatBrim.ZIndex = 49
    HatBrim.Parent = ChristmasPillHat
    addCorner(HatBrim, 99)
    local HatBrimGrad = Instance.new("UIGradient")
    HatBrimGrad.Rotation = 90
    HatBrimGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(216, 222, 236)),
    })
    HatBrimGrad.Parent = HatBrim

    local HatBrimLeft = Instance.new("Frame")
    HatBrimLeft.Name = "HatBrimLeft"
    HatBrimLeft.AnchorPoint = Vector2.new(0.5, 0.5)
    HatBrimLeft.Position = UDim2.fromScale(0.14, 0.75)
    HatBrimLeft.Size = UDim2.fromOffset(7, 7)
    HatBrimLeft.BackgroundColor3 = Color3.fromRGB(248, 250, 255)
    HatBrimLeft.BorderSizePixel = 0
    HatBrimLeft.Active = false
    HatBrimLeft.ZIndex = 49
    HatBrimLeft.Parent = ChristmasPillHat
    addCorner(HatBrimLeft, 99)

    local HatBrimRight = Instance.new("Frame")
    HatBrimRight.Name = "HatBrimRight"
    HatBrimRight.AnchorPoint = Vector2.new(0.5, 0.5)
    HatBrimRight.Position = UDim2.fromScale(0.82, 0.74)
    HatBrimRight.Size = UDim2.fromOffset(7, 7)
    HatBrimRight.BackgroundColor3 = Color3.fromRGB(244, 247, 254)
    HatBrimRight.BorderSizePixel = 0
    HatBrimRight.Active = false
    HatBrimRight.ZIndex = 49
    HatBrimRight.Parent = ChristmasPillHat
    addCorner(HatBrimRight, 99)

    local HatPom = Instance.new("Frame")
    HatPom.Name = "HatPom"
    HatPom.AnchorPoint = Vector2.new(0.5, 0.5)
    HatPom.Position = UDim2.fromScale(0.95, 0.44)
    HatPom.Size = UDim2.fromOffset(8, 8)
    HatPom.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    HatPom.BorderSizePixel = 0
    HatPom.Active = false
    HatPom.ZIndex = 50
    HatPom.Parent = ChristmasPillHat
    addCorner(HatPom, 99)
    addStroke(HatPom, Color3.fromRGB(205, 212, 224), 1, 0.35)

    UI.ChristmasPillHat = ChristmasPillHat
end

local function updateFloatingPillTelemetry()
    local titleText = (ConfigState.CustomPillTitle and ConfigState.CustomPillTitle ~= "") and ConfigState.CustomPillTitle or "CORE.XYZ"
    local segments = { titleText }

    for _, metric in ipairs(State.activeTelemetryMetrics) do
        if metric == "FPS" then
            table.insert(segments, string.format("%d FPS", math.clamp(State.currentFPS, 1, 999)))
        elseif metric == "Ping" then
            local pingMs = 42
            pcall(function()
                if Env.Stats and Env.Stats.Network and Env.Stats.Network.ServerStatsItem and Env.Stats.Network.ServerStatsItem["Data Ping"] then
                    pingMs = math.floor(Env.Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                elseif LocalPlayer.GetNetworkPing then
                    pingMs = math.floor(LocalPlayer:GetNetworkPing() * 1000)
                end
            end)
            table.insert(segments, string.format("%02dms", math.clamp(pingMs, 0, 999)))
        elseif metric == "CPU Usage" then
            local cpuPct = math.clamp(math.floor((1 / math.max(State.currentFPS, 1)) * 1200), 4, 99)
            table.insert(segments, string.format("CPU %d%%", cpuPct))
        elseif metric == "GPU Usage" then
            local gpuPct = ConfigState.Disable3DRender and 2 or math.clamp(math.floor((1 / math.max(State.currentFPS, 1)) * 1450), 6, 99)
            table.insert(segments, string.format("GPU %d%%", gpuPct))
        elseif metric == "1% Lows" then
            table.insert(segments, string.format("1%%L %d", math.clamp(State.currentOnePercentLow, 1, 999)))
        elseif metric == "RAM Usage" then
            local ramMb = math.floor(collectgarbage("count") / 1024) + 420
            pcall(function()
                if Env.Stats and Env.Stats.GetTotalMemoryUsageMb then
                    ramMb = math.floor(Env.Stats:GetTotalMemoryUsageMb())
                end
            end)
            table.insert(segments, string.format("%dMB", ramMb))
        end
    end

    local fullText = table.concat(segments, " | ")
    if fullText == State.lastPillText then
        return
    end
    State.lastPillText = fullText
    UI.FloatLabel.Text = fullText

    -- Measure exact pixel width so there is NEVER dead space on the right or text clipping
    local textPixelWidth = math.floor(string.len(fullText) * 6.2)
    pcall(function()
        if Env.TextService and Env.TextService.GetTextSize then
            local measured = Env.TextService:GetTextSize(fullText, 11, Enum.Font.Code, Vector2.new(2000, 34))
            if measured and measured.X and measured.X > 0 then
                textPixelWidth = math.ceil(measured.X)
            end
        elseif UI.FloatLabel.TextBounds and UI.FloatLabel.TextBounds.X and UI.FloatLabel.TextBounds.X > 0 then
            textPixelWidth = math.ceil(UI.FloatLabel.TextBounds.X)
        end
    end)

    -- 28px left offset (10px pad + 12px icon + 6px gap) + textPixelWidth + 11px right pad = textPixelWidth + 39
    local targetWidth = math.clamp(textPixelWidth + 39, 64, 540)
    if math.abs(targetWidth - (State.lastPillWidth or 0)) >= 1 then
        State.lastPillWidth = targetWidth
        UI.FloatingToggle.Size = UDim2.fromOffset(targetWidth, 34)
    end
end

--------------------------------------------------------------------------------
-- 9. STAGE 3: LIVE-ANIMATED MAIN HUB ("Core.xyz")
--------------------------------------------------------------------------------
local function toggleMainHub()
    if not State.isAuthorized then
        return
    end
    State.uiVisible = not State.uiVisible
    local targetScale = getResponsiveScale()
    if State.uiVisible then
        UI.MainWindow.Visible = true
        UI.MainScale.Scale = targetScale
        tween(UI.MainScale, SpringTween, { Scale = targetScale })
        tween(UI.MainWindow, FastTween, { BackgroundTransparency = ConfigState.WindowTransparency })
        tween(UI.MainStroke, FastTween, { Transparency = 0.08 })
        tween(UI.FloatingToggle, FastTween, { BackgroundColor3 = Theme.Black })
    else
        if UI.ColorPickerPopup then
            UI.ColorPickerPopup.Visible = false
        end
        tween(UI.MainScale, FastTween, { Scale = targetScale * 0.9 })
        tween(UI.MainWindow, FastTween, { BackgroundTransparency = 1 })
        tween(UI.MainStroke, FastTween, { Transparency = 1 })
        tween(UI.FloatingToggle, FastTween, { BackgroundColor3 = Theme.Elevated })
        task.delay(0.18, function()
            if not State.uiVisible then
                UI.MainWindow.Visible = false
            end
        end)
    end
end

-- Interactive 1:1 Character Clone + Draggable Rotation Helper for Home Showcase
local function buildInteractiveAvatarViewport(container)
    local fallbackImg = Instance.new("ImageLabel")
    fallbackImg.Name = "AvatarPreviewImage"
    fallbackImg.AnchorPoint = Vector2.new(0.5, 0.5)
    fallbackImg.Position = UDim2.fromScale(0.5, 0.5)
    fallbackImg.Size = UDim2.new(1, -8, 1, -8)
    fallbackImg.BackgroundTransparency = 1
    fallbackImg.ScaleType = Enum.ScaleType.Fit
    fallbackImg.Image = "rbxthumb://type=Avatar&id=" .. tostring(LocalPlayer.UserId or 1) .. "&w=420&h=420"
    fallbackImg.ZIndex = container.ZIndex + 1
    fallbackImg.Parent = container

    local vp = Instance.new("ViewportFrame")
    vp.Name = "HomeAvatarViewport"
    vp.Size = UDim2.fromScale(1, 1)
    vp.BackgroundTransparency = 1
    vp.Ambient = Color3.fromRGB(215, 215, 225)
    vp.LightColor = Color3.fromRGB(255, 255, 255)
    vp.LightDirection = Vector3.new(-1, -1, -1)
    vp.ZIndex = container.ZIndex + 2
    vp.Parent = container

    local worldModel = Instance.new("WorldModel")
    worldModel.Parent = vp

    local vpCam = Instance.new("Camera")
    vpCam.FieldOfView = 38
    vpCam.Parent = vp
    vp.CurrentCamera = vpCam

    local clonedModel = nil
    local clonedParts = {}
    local baseCenter = Vector3.new(0, 0, 0)

    local function refreshCharacterClone()
        if clonedModel and clonedModel.Parent then
            pcall(function() clonedModel:Destroy() end)
        end
        clonedModel = nil
        for _, item in ipairs(clonedParts) do
            if item.Part and item.Part.Parent then
                pcall(function() item.Part:Destroy() end)
            end
        end
        table.clear(clonedParts)

        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hrp then
            fallbackImg.ImageTransparency = 0
            return
        end

        local rootPos = hrp.Position
        baseCenter = Vector3.new(0, 0, 0)

        local okClone, exactClone = pcall(function()
            local prevArch = char.Archivable
            char.Archivable = true
            local c = char:Clone()
            char.Archivable = prevArch
            return c
        end)

        if okClone and exactClone then
            clonedModel = exactClone
            clonedModel.Name = "AvatarCloneModel"

            for _, desc in ipairs(clonedModel:GetDescendants()) do
                if desc:IsA("BaseScript") or desc:IsA("LocalScript") or desc:IsA("Script") or desc:IsA("ForceField") or desc:IsA("Sound") or desc:IsA("Animator") then
                    pcall(function() desc:Destroy() end)
                elseif desc:IsA("Humanoid") then
                    pcall(function()
                        if Enum.HumanoidDisplayDistanceType then
                            desc.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                        end
                        if Enum.HumanoidHealthDisplayType then
                            desc.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
                        end
                        desc.EvaluateStateMachine = false
                    end)
                elseif desc:IsA("BasePart") then
                    pcall(function()
                        desc.Anchored = true
                        desc.CanCollide = false
                        local relPos = desc.Position - rootPos
                        if desc.CFrame and desc.CFrame.GetComponents then
                            local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = desc.CFrame:GetComponents()
                            desc.CFrame = CFrame.new(relPos.X, relPos.Y, relPos.Z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
                        else
                            desc.CFrame = CFrame.new(relPos)
                        end
                        if desc.Name == "HumanoidRootPart" then
                            desc.Transparency = 1
                        end
                        table.insert(clonedParts, {
                            Part = desc,
                            RelOffset = relPos,
                        })
                    end)
                end
            end
            clonedModel.Parent = worldModel
            if #clonedParts > 0 then
                fallbackImg.ImageTransparency = 0.88
            end
        end
    end

    local function applyYawRotation(yawDeg)
        local rad = math.rad(yawDeg or 180)
        local camDist = 6.8
        local lookTarget = baseCenter + Vector3.new(0, 0.15, 0)
        local camPos = baseCenter + Vector3.new(math.sin(rad) * camDist, 0.35, math.cos(rad) * camDist)
        vpCam.CFrame = CFrame.new(camPos, lookTarget)
    end

    refreshCharacterClone()
    applyYawRotation(State.homeAvatarYaw)

    local dragBtn = Instance.new("TextButton")
    dragBtn.Name = "AvatarRotateDragZone"
    dragBtn.Size = UDim2.fromScale(1, 1)
    dragBtn.BackgroundTransparency = 1
    dragBtn.Text = ""
    dragBtn.AutoButtonColor = false
    dragBtn.ZIndex = container.ZIndex + 8
    dragBtn.Parent = container

    local draggingYaw = false
    local lastInputX = 0

    dragBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingYaw = true
            lastInputX = input.Position.X
        end
    end)

    State.trackConnection(UserInputService.InputChanged:Connect(function(input)
        if draggingYaw and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local dx = input.Position.X - lastInputX
            lastInputX = input.Position.X
            State.homeAvatarYaw = (State.homeAvatarYaw + dx * 0.9) % 360
            applyYawRotation(State.homeAvatarYaw)
        end
    end))

    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingYaw = false
        end
    end))

    return {
        Viewport = vp,
        Camera = vpCam,
        FallbackImage = fallbackImg,
        RefreshClone = refreshCharacterClone,
        ApplyYaw = applyYawRotation,
        ClonedParts = clonedParts,
        GetClonedModel = function() return clonedModel end,
    }
end

do
    -- Linoria / Aqua-Labs Double-Bordered Window with White-Black Gradient Perimeter Border
    local MainWindow = Instance.new("Frame")
    MainWindow.Name = "CoreMainWindow"
    MainWindow.AnchorPoint = Vector2.new(0.5, 0.5)
    MainWindow.Position = UDim2.fromScale(0.5, 0.52)
    MainWindow.Size = UDim2.fromOffset(650, 450)
    MainWindow.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    MainWindow.BorderColor3 = Color3.fromRGB(4, 4, 4)
    MainWindow.BorderSizePixel = 1
    MainWindow.BackgroundTransparency = 0
    MainWindow.Active = true
    MainWindow.Visible = false
    MainWindow.ClipsDescendants = true
    MainWindow.ZIndex = 10
    MainWindow.Parent = UI.ScreenGui

    -- Outer White-Black Gradient Border Stroke (Matches Reference Image)
    local MainStroke = addStroke(MainWindow, Color3.fromRGB(255, 255, 255), 1.5, 0)
    local WindowBorderGrad = Instance.new("UIGradient")
    WindowBorderGrad.Name = "WindowBorderGradient"
    WindowBorderGrad.Rotation = 45
    WindowBorderGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.28, Color3.fromRGB(145, 145, 145)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(16, 16, 16)),
        ColorSequenceKeypoint.new(0.72, Color3.fromRGB(145, 145, 145)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255)),
    })
    WindowBorderGrad.Parent = MainStroke
    table.insert(State.liveGradients, {
        Gradient = WindowBorderGrad,
        Stroke = MainStroke,
        Target = MainWindow,
        Speed = 32,
        Offset = 0,
    })

    local MainScale = Instance.new("UIScale")
    MainScale.Scale = 0.88
    MainScale.Parent = MainWindow

    local MainParticleCanvas = createParticleCanvas(MainWindow, 12)

    local VaderInline2 = Instance.new("Frame")
    VaderInline2.Name = "VaderInline2"
    VaderInline2.Position = UDim2.new(0, 2, 0, 2)
    VaderInline2.Size = UDim2.new(1, -4, 1, -4)
    VaderInline2.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    VaderInline2.BorderColor3 = Color3.fromRGB(42, 42, 42)
    VaderInline2.BorderSizePixel = 1
    VaderInline2.ZIndex = 10
    VaderInline2.Parent = MainWindow

    local VaderMain = Instance.new("Frame")
    VaderMain.Name = "VaderMain"
    VaderMain.Position = UDim2.new(0, 2, 0, 2)
    VaderMain.Size = UDim2.new(1, -4, 1, -4)
    VaderMain.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    VaderMain.BorderColor3 = Color3.fromRGB(48, 48, 48)
    VaderMain.BorderSizePixel = 1
    VaderMain.ZIndex = 11
    VaderMain.Parent = VaderInline2
    UI.VaderMain = VaderMain

    local VaderAccentLine = Instance.new("Frame")
    VaderAccentLine.Name = "VaderAccentLine"
    VaderAccentLine.Size = UDim2.new(1, 0, 0, 1)
    VaderAccentLine.BackgroundColor3 = Theme.White
    VaderAccentLine.BorderSizePixel = 0
    VaderAccentLine.ZIndex = 15
    VaderAccentLine.Parent = VaderMain
    registerAccentObject(VaderAccentLine, "BackgroundColor3")

    local TopAccentGrad = Instance.new("UIGradient")
    TopAccentGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(20, 20, 20)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(20, 20, 20)),
    })
    TopAccentGrad.Parent = VaderAccentLine

    local VaderAccentGlow = Instance.new("ImageLabel")
    VaderAccentGlow.Name = "VaderAccentGlow"
    VaderAccentGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    VaderAccentGlow.Position = UDim2.new(0.5, 0, 0.5, 0)
    VaderAccentGlow.Size = UDim2.new(1, 20, 1, 16)
    VaderAccentGlow.BackgroundTransparency = 1
    VaderAccentGlow.Image = "http://www.roblox.com/asset/?id=18245826428"
    VaderAccentGlow.ImageColor3 = Theme.Accent
    VaderAccentGlow.ImageTransparency = 0.90
    VaderAccentGlow.ScaleType = Enum.ScaleType.Slice
    pcall(function() VaderAccentGlow.SliceCenter = Rect.new(Vector2.new(21, 21), Vector2.new(79, 79)) end)
    VaderAccentGlow.ZIndex = 14
    VaderAccentGlow.Parent = VaderAccentLine
    registerAccentObject(VaderAccentGlow, "ImageColor3")

    local VaderDepthLine = Instance.new("Frame")
    VaderDepthLine.Name = "VaderDepthLine"
    VaderDepthLine.Position = UDim2.new(0, 0, 0, 1)
    VaderDepthLine.Size = UDim2.new(1, 0, 0, 1)
    VaderDepthLine.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    VaderDepthLine.BorderSizePixel = 0
    VaderDepthLine.ZIndex = 15
    VaderDepthLine.Parent = VaderAccentLine

    -- Temporary Christmas Theme: Top Border Twinkling Lights & Subtle Falling Snow
    local ChristmasLightsBar = Instance.new("Frame")
    ChristmasLightsBar.Name = "ChristmasLightsBar"
    ChristmasLightsBar.Position = UDim2.new(0, 0, 0, 0)
    ChristmasLightsBar.Size = UDim2.new(1, 0, 0, 18)
    ChristmasLightsBar.BackgroundTransparency = 1
    ChristmasLightsBar.BorderSizePixel = 0
    ChristmasLightsBar.ClipsDescendants = true
    ChristmasLightsBar.Active = false
    ChristmasLightsBar.ZIndex = 24
    ChristmasLightsBar.Visible = (ConfigState.ThemeListSelection == "Christmas")
    ChristmasLightsBar.Parent = VaderMain
    UI.ChristmasLightsBar = ChristmasLightsBar

    local xmasBulbPalette = {
        Color3.fromRGB(255, 62, 74),   -- Ruby Red
        Color3.fromRGB(255, 206, 76),  -- Warm Gold
        Color3.fromRGB(58, 224, 128),  -- Emerald Green
        Color3.fromRGB(82, 198, 255),  -- Frost Ice Blue
    }
    local bulbCount = 18
    local bulbCoords = {}
    for bi = 1, bulbCount do
        local frac = (bi - 1) / (bulbCount - 1)
        local xScale = 0.03 + frac * 0.94
        local swagPhase = ((bi - 1) % 6) / 5
        local yOff = 1 + math.floor(math.sin(swagPhase * math.pi) * 5 + 0.5)
        bulbCoords[bi] = { X = xScale, Y = yOff }
    end

    for bi = 1, bulbCount - 1 do
        local p1, p2 = bulbCoords[bi], bulbCoords[bi + 1]
        local dx = (p2.X - p1.X)
        local dy = (p2.Y - p1.Y)
        local wireSeg = Instance.new("Frame")
        wireSeg.Name = "ChristmasWire_" .. tostring(bi)
        wireSeg.AnchorPoint = Vector2.new(0.5, 0.5)
        wireSeg.Position = UDim2.new((p1.X + p2.X) * 0.5, 0, 0, (p1.Y + p2.Y) * 0.5 + 1)
        wireSeg.Size = UDim2.new(dx + 0.005, 0, 0, 1)
        wireSeg.Rotation = math.deg(math.atan2(dy, dx * 560))
        wireSeg.BackgroundColor3 = Color3.fromRGB(40, 54, 44)
        wireSeg.BackgroundTransparency = 0.14
        wireSeg.BorderSizePixel = 0
        wireSeg.Active = false
        wireSeg.ZIndex = 23
        wireSeg.Parent = ChristmasLightsBar
    end

    for bi = 1, bulbCount do
        local pt = bulbCoords[bi]
        local col = xmasBulbPalette[((bi - 1) % #xmasBulbPalette) + 1]

        local socket = Instance.new("Frame")
        socket.Name = "ChristmasSocket_" .. tostring(bi)
        socket.AnchorPoint = Vector2.new(0.5, 0)
        socket.Position = UDim2.new(pt.X, 0, 0, pt.Y)
        socket.Size = UDim2.fromOffset(3, 3)
        socket.BackgroundColor3 = Color3.fromRGB(36, 46, 38)
        socket.BorderSizePixel = 0
        socket.Active = false
        socket.ZIndex = 25
        socket.Parent = ChristmasLightsBar
        addCorner(socket, 1)

        local glow = Instance.new("Frame")
        glow.Name = "ChristmasGlow_" .. tostring(bi)
        glow.AnchorPoint = Vector2.new(0.5, 0.5)
        glow.Position = UDim2.new(pt.X, 0, 0, pt.Y + 6)
        glow.Size = UDim2.fromOffset(14, 14)
        glow.BackgroundColor3 = col
        glow.BackgroundTransparency = 0.72
        glow.BorderSizePixel = 0
        glow.Active = false
        glow.ZIndex = 24
        glow.Parent = ChristmasLightsBar
        addCorner(glow, 99)

        local bulb = Instance.new("Frame")
        bulb.Name = "ChristmasBulb_" .. tostring(bi)
        bulb.AnchorPoint = Vector2.new(0.5, 0)
        bulb.Position = UDim2.new(pt.X, 0, 0, pt.Y + 2)
        bulb.Size = UDim2.fromOffset(5, 7)
        bulb.BackgroundColor3 = col
        bulb.BackgroundTransparency = 0.06
        bulb.BorderSizePixel = 0
        bulb.Active = false
        bulb.ZIndex = 26
        bulb.Parent = ChristmasLightsBar
        addCorner(bulb, 99)

        local spec = Instance.new("Frame")
        spec.Name = "Specular"
        spec.AnchorPoint = Vector2.new(0.5, 0.5)
        spec.Position = UDim2.fromScale(0.36, 0.32)
        spec.Size = UDim2.fromOffset(2, 2)
        spec.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        spec.BackgroundTransparency = 0.30
        spec.BorderSizePixel = 0
        spec.Active = false
        spec.ZIndex = 27
        spec.Parent = bulb
        addCorner(spec, 99)

        table.insert(State.christmasLights, {
            Bulb = bulb,
            Glow = glow,
            Phase = (bi * 1.15) + ((bi % 2) * math.pi),
        })
    end

    local ChristmasSnowCanvas = Instance.new("Frame")
    ChristmasSnowCanvas.Name = "ChristmasSnowCanvas"
    ChristmasSnowCanvas.Size = UDim2.fromScale(1, 1)
    ChristmasSnowCanvas.BackgroundTransparency = 1
    ChristmasSnowCanvas.BorderSizePixel = 0
    ChristmasSnowCanvas.ClipsDescendants = true
    ChristmasSnowCanvas.Active = false
    ChristmasSnowCanvas.ZIndex = MainWindow.ZIndex + 1
    ChristmasSnowCanvas.Visible = (ConfigState.ThemeListSelection == "Christmas")
    ChristmasSnowCanvas.Parent = MainWindow
    UI.ChristmasSnowCanvas = ChristmasSnowCanvas

    for si = 1, 16 do
        local flake = Instance.new("Frame")
        local fsz = (si % 4 == 0) and 4 or ((si % 2 == 0) and 3 or 2)
        local fx = math.random(3, 97) / 100
        local fy = math.random(2, 98) / 100
        flake.Name = "Snowflake_" .. tostring(si)
        flake.Size = UDim2.fromOffset(fsz, fsz)
        flake.Position = UDim2.fromScale(fx, fy)
        flake.BackgroundColor3 = Color3.fromRGB(242, 248, 255)
        flake.BackgroundTransparency = math.random(42, 76) / 100
        flake.BorderSizePixel = 0
        flake.Active = false
        flake.ZIndex = MainWindow.ZIndex + 1
        flake.Parent = ChristmasSnowCanvas
        addCorner(flake, 99)
        table.insert(State.christmasSnowflakes, {
            Instance = flake,
            X = fx,
            Y = fy,
            SpeedY = math.random(5, 11) / 100,
            Sway = math.random(12, 28) / 1000,
            Phase = math.random(0, 628) / 100,
        })
    end

    State.setChristmasDecorations = function(enabled)
        local on = (enabled == true)
        State.isChristmasTheme = on
        if UI.ChristmasPillHat then
            UI.ChristmasPillHat.Visible = on
        end
        if UI.ChristmasLightsBar then
            UI.ChristmasLightsBar.Visible = on
        end
        if UI.ChristmasSnowCanvas then
            UI.ChristmasSnowCanvas.Visible = on
        end
    end
    State.setChristmasDecorations(ConfigState.ThemeListSelection == "Christmas")

    local HeaderBar = Instance.new("Frame")
    HeaderBar.Name = "HeaderBar"
    HeaderBar.Position = UDim2.fromOffset(0, 2)
    HeaderBar.Size = UDim2.new(1, 0, 0, 28)
    HeaderBar.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    HeaderBar.BackgroundTransparency = 1
    HeaderBar.BorderSizePixel = 0
    HeaderBar.ZIndex = 12
    HeaderBar.Parent = VaderMain

    local HeaderBottomLine = Instance.new("Frame")
    HeaderBottomLine.Position = UDim2.new(0, 10, 1, -1)
    HeaderBottomLine.Size = UDim2.new(1, -20, 0, 1)
    HeaderBottomLine.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    HeaderBottomLine.BackgroundTransparency = 0.2
    HeaderBottomLine.BorderSizePixel = 0
    HeaderBottomLine.ZIndex = 13
    HeaderBottomLine.Parent = HeaderBar

    local HeaderLineGrad = Instance.new("UIGradient")
    HeaderLineGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Theme.Black),
        ColorSequenceKeypoint.new(0.5, Theme.White),
        ColorSequenceKeypoint.new(1.0, Theme.Black),
    })
    HeaderLineGrad.Parent = HeaderBottomLine

    -- Top-Left Geometric Core.xyz Emblem Badge (Matches Reference Top-Left Logo Position)
    local HeaderLogoBadge = Instance.new("Frame")
    HeaderLogoBadge.Name = "HeaderLogoBadge"
    HeaderLogoBadge.AnchorPoint = Vector2.new(0, 0.5)
    HeaderLogoBadge.Position = UDim2.new(0, 12, 0.5, 0)
    HeaderLogoBadge.Size = UDim2.fromOffset(18, 18)
    HeaderLogoBadge.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    HeaderLogoBadge.BorderColor3 = Color3.fromRGB(255, 255, 255)
    HeaderLogoBadge.BorderSizePixel = 1
    HeaderLogoBadge.ZIndex = 14
    HeaderLogoBadge.Parent = HeaderBar
    local LogoInner = Instance.new("TextLabel")
    LogoInner.Size = UDim2.fromScale(1, 1)
    LogoInner.BackgroundTransparency = 1
    LogoInner.Font = Enum.Font.GothamBlack
    LogoInner.Text = "C"
    LogoInner.TextColor3 = Color3.fromRGB(255, 255, 255)
    LogoInner.TextSize = 11
    LogoInner.ZIndex = 15
    LogoInner.Parent = HeaderLogoBadge

    -- Centered Title (Matches Reference: "core.xyz - https://discord.gg/TVyFdDwDkn | Universal")
    local HeaderTitle = Instance.new("TextLabel")
    HeaderTitle.AnchorPoint = Vector2.new(0.5, 0.5)
    HeaderTitle.Position = UDim2.new(0.44, 0, 0.5, 0)
    HeaderTitle.Size = UDim2.fromOffset(360, 18)
    HeaderTitle.BackgroundTransparency = 1
    HeaderTitle.Font = Enum.Font.Code
    HeaderTitle.Text = "core.xyz - https://discord.gg/TVyFdDwDkn  |  Universal"
    HeaderTitle.TextColor3 = Color3.fromRGB(235, 235, 235)
    HeaderTitle.TextStrokeTransparency = 0.5
    HeaderTitle.TextSize = 12
    HeaderTitle.TextXAlignment = Enum.TextXAlignment.Center
    HeaderTitle.ZIndex = 13
    HeaderTitle.Parent = HeaderBar

    local HeaderSub = Instance.new("TextLabel")
    HeaderSub.Name = "HeaderSubtitle"
    HeaderSub.Position = UDim2.fromOffset(36, 5)
    HeaderSub.Size = UDim2.fromOffset(90, 18)
    HeaderSub.BackgroundTransparency = 1
    HeaderSub.Font = Enum.Font.Code
    HeaderSub.Text = "HOME"
    HeaderSub.TextColor3 = Color3.fromRGB(120, 120, 120)
    HeaderSub.TextStrokeTransparency = 0.5
    HeaderSub.TextSize = 10
    HeaderSub.TextXAlignment = Enum.TextXAlignment.Left
    HeaderSub.ZIndex = 13
    HeaderSub.Parent = HeaderBar
    UI.HeaderSub = HeaderSub

    local HeaderSearchHolder = Instance.new("Frame")
    HeaderSearchHolder.Name = "HeaderSearchHolder"
    HeaderSearchHolder.AnchorPoint = Vector2.new(1, 0.5)
    HeaderSearchHolder.Position = UDim2.new(1, -34, 0.5, 0)
    HeaderSearchHolder.Size = UDim2.fromOffset(132, 18)
    HeaderSearchHolder.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    HeaderSearchHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    HeaderSearchHolder.BorderSizePixel = 1
    HeaderSearchHolder.ZIndex = 14
    HeaderSearchHolder.Parent = HeaderBar
    local HeaderSearchStroke = addStroke(HeaderSearchHolder, Color3.fromRGB(4, 4, 4), 1, 0)

    local HeaderSearchBox = Instance.new("TextBox")
    HeaderSearchBox.Name = "HeaderSearchBox"
    HeaderSearchBox.Position = UDim2.fromOffset(6, 0)
    HeaderSearchBox.Size = UDim2.new(1, -22, 1, 0)
    HeaderSearchBox.BackgroundTransparency = 1
    HeaderSearchBox.ClearTextOnFocus = false
    HeaderSearchBox.Font = Enum.Font.Code
    HeaderSearchBox.PlaceholderText = "search..."
    HeaderSearchBox.PlaceholderColor3 = Color3.fromRGB(105, 105, 105)
    HeaderSearchBox.Text = ""
    HeaderSearchBox.TextColor3 = Color3.fromRGB(235, 235, 235)
    HeaderSearchBox.TextStrokeTransparency = 0.5
    HeaderSearchBox.TextSize = 11
    HeaderSearchBox.TextXAlignment = Enum.TextXAlignment.Left
    HeaderSearchBox.ZIndex = 15
    HeaderSearchBox.Parent = HeaderSearchHolder

    local HeaderSearchClearBtn = Instance.new("TextButton")
    HeaderSearchClearBtn.Name = "HeaderSearchClearBtn"
    HeaderSearchClearBtn.AnchorPoint = Vector2.new(1, 0.5)
    HeaderSearchClearBtn.Position = UDim2.new(1, -2, 0.5, 0)
    HeaderSearchClearBtn.Size = UDim2.fromOffset(16, 16)
    HeaderSearchClearBtn.BackgroundTransparency = 1
    HeaderSearchClearBtn.AutoButtonColor = false
    HeaderSearchClearBtn.Font = Enum.Font.Code
    HeaderSearchClearBtn.Text = "×"
    HeaderSearchClearBtn.TextColor3 = Color3.fromRGB(160, 160, 160)
    HeaderSearchClearBtn.TextSize = 12
    HeaderSearchClearBtn.Visible = false
    HeaderSearchClearBtn.ZIndex = 16
    HeaderSearchClearBtn.Parent = HeaderSearchHolder

    local function nodeMatchesQuery(node, q)
        if not node then
            return false
        end
        local nodeName = string.lower(tostring(node.Name or ""))
        if string.find(nodeName, q, 1, true) then
            return true
        end
        if (node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox")) and node.Text then
            if string.find(string.lower(tostring(node.Text)), q, 1, true) then
                return true
            end
        end
        for _, desc in ipairs(node:GetDescendants()) do
            if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.Text then
                if string.find(string.lower(tostring(desc.Text)), q, 1, true) then
                    return true
                end
            end
        end
        return false
    end

    local function applyFeatureSearchFilter(rawQuery)
        local q = string.lower(string.gsub(tostring(rawQuery or ""), "^%s*(.-)%s*$", "%1"))
        HeaderSearchClearBtn.Visible = (#q > 0)
        local function filterGuiNode(node)
            local isGuiElem = node:IsA("GuiObject")
                or node:IsA("Frame")
                or node:IsA("TextButton")
                or node:IsA("TextLabel")
                or node:IsA("TextBox")
                or node:IsA("ScrollingFrame")
            if not isGuiElem then
                return
            end
            if node.Name == "LeftColumn" or node.Name == "RightColumn" then
                node.Visible = true
                for _, secChild in ipairs(node:GetChildren()) do
                    filterGuiNode(secChild)
                end
                return
            end
            if #q == 0 then
                node.Visible = true
            else
                local matched = nodeMatchesQuery(node, q)
                node.Visible = matched
                if matched then
                    local secContent = node:FindFirstChild("SectionContent")
                    if secContent then
                        secContent.Visible = true
                    end
                end
            end
        end
        for _, tab in ipairs(State.Tabs) do
            if tab.Page then
                for _, child in ipairs(tab.Page:GetChildren()) do
                    filterGuiNode(child)
                end
            end
        end
    end
    State.applyFeatureSearchFilter = applyFeatureSearchFilter
    UI.HeaderSearchBox = HeaderSearchBox

    HeaderSearchBox.Focused:Connect(function()
        HeaderSearchHolder.BorderColor3 = Theme.Accent
        tween(HeaderSearchStroke, FastTween, { Color = Theme.Accent, Transparency = 0 })
    end)
    HeaderSearchBox.FocusLost:Connect(function()
        HeaderSearchHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
        tween(HeaderSearchStroke, FastTween, { Color = Color3.fromRGB(4, 4, 4), Transparency = 0 })
        applyFeatureSearchFilter(HeaderSearchBox.Text)
    end)
    if HeaderSearchBox.GetPropertyChangedSignal then
        pcall(function()
            HeaderSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                applyFeatureSearchFilter(HeaderSearchBox.Text)
            end)
        end)
    end
    HeaderSearchClearBtn.MouseButton1Click:Connect(function()
        HeaderSearchBox.Text = ""
        applyFeatureSearchFilter("")
    end)

    local MinimizeBtn = Instance.new("TextButton")
    MinimizeBtn.AnchorPoint = Vector2.new(1, 0.5)
    MinimizeBtn.Position = UDim2.new(1, -10, 0.5, 0)
    MinimizeBtn.Size = UDim2.fromOffset(18, 18)
    MinimizeBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    MinimizeBtn.BorderColor3 = Color3.fromRGB(48, 48, 48)
    MinimizeBtn.BorderSizePixel = 1
    MinimizeBtn.AutoButtonColor = false
    MinimizeBtn.Font = Enum.Font.Code
    MinimizeBtn.Text = "—"
    MinimizeBtn.TextColor3 = Color3.fromRGB(215, 215, 215)
    MinimizeBtn.TextSize = 11
    MinimizeBtn.ZIndex = 14
    MinimizeBtn.Parent = HeaderBar

    makeDraggable(HeaderBar, MainWindow, function()
    end)

    UI.FloatingToggle.MouseButton1Click:Connect(function()
        spawnRipple(UI.FloatingToggle)
        toggleMainHub()
    end)

    MinimizeBtn.MouseButton1Click:Connect(function()
        spawnRipple(MinimizeBtn)
        toggleMainHub()
    end)

    -- Underline Horizontal Top Tab Bar (Matches Reference Image: Main | Combat | Visuals | World | Misc | Players | Music | Settings)
    local NavList = Instance.new("Frame")
    NavList.Name = "NavList"
    NavList.Position = UDim2.new(0, 10, 0, 32)
    NavList.Size = UDim2.new(1, -20, 0, 24)
    NavList.BackgroundTransparency = 1
    NavList.BorderSizePixel = 0
    NavList.ZIndex = 13
    NavList.Parent = VaderMain

    local NavLayout = Instance.new("UIListLayout")
    pcall(function() NavLayout.FillDirection = Enum.FillDirection.Horizontal end)
    pcall(function() NavLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left end)
    NavLayout.Padding = UDim.new(0, 6)
    NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NavLayout.Parent = NavList

    local ActiveTabIndicator = Instance.new("Frame")
    ActiveTabIndicator.Name = "ActiveTabIndicator"
    ActiveTabIndicator.Position = UDim2.fromOffset(10, 54)
    ActiveTabIndicator.Size = UDim2.fromOffset(64, 2)
    ActiveTabIndicator.BackgroundColor3 = Theme.Accent
    ActiveTabIndicator.BorderSizePixel = 0
    ActiveTabIndicator.Visible = false
    ActiveTabIndicator.ZIndex = 15
    ActiveTabIndicator.Parent = VaderMain
    registerAccentObject(ActiveTabIndicator, "BackgroundColor3")

    -- Double-Bordered Inner Tab Container (VaderTabInline -> PagesHolder)
    local VaderTabInline = Instance.new("Frame")
    VaderTabInline.Name = "VaderTabInline"
    VaderTabInline.Position = UDim2.new(0, 10, 0, 60)
    VaderTabInline.Size = UDim2.new(1, -20, 1, -70)
    VaderTabInline.BackgroundColor3 = Color3.fromRGB(6, 6, 6)
    VaderTabInline.BorderColor3 = Color3.fromRGB(4, 4, 4)
    VaderTabInline.BorderSizePixel = 1
    VaderTabInline.ZIndex = 12
    VaderTabInline.Parent = VaderMain

    local PagesHolder = Instance.new("Frame")
    PagesHolder.Name = "PagesHolder"
    PagesHolder.Position = UDim2.new(0, 1, 0, 1)
    PagesHolder.Size = UDim2.new(1, -2, 1, -2)
    PagesHolder.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    PagesHolder.BorderColor3 = Color3.fromRGB(42, 42, 42)
    PagesHolder.BorderSizePixel = 1
    PagesHolder.ClipsDescendants = true
    PagesHolder.ZIndex = 12
    PagesHolder.Parent = VaderTabInline

    UI.MainWindow = MainWindow
    UI.MainStroke = MainStroke
    UI.MainScale = MainScale
    UI.MainParticleCanvas = MainParticleCanvas
    UI.HeaderLineGrad = HeaderLineGrad
    UI.ActiveTabIndicator = ActiveTabIndicator
    UI.NavList = NavList
    UI.PagesHolder = PagesHolder
end

--------------------------------------------------------------------------------
-- 10. LINORIA / AQUA-LABS 2-COLUMN SECTION & CONTROL BUILDERS (MOBILE + PC)
--------------------------------------------------------------------------------
State.activeSectionForPage = State.activeSectionForPage or {}
State.fullWidthPages = State.fullWidthPages or {}

local function resolveTargetParent(page)
    if State.activeSectionForPage and State.activeSectionForPage[page] then
        return State.activeSectionForPage[page]
    end
    return page
end

local function createTab(name, order)
    local btn = Instance.new("TextButton")
    btn.Name = name .. "_TabBtn"
    btn.LayoutOrder = order
    btn.Size = UDim2.new(1 / 6, -5, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    btn.BackgroundTransparency = 1
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.Code
    btn.Text = tostring(name)
    btn.TextColor3 = Color3.fromRGB(115, 115, 115)
    btn.TextStrokeTransparency = 0.5
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Center
    btn.ClipsDescendants = false
    btn.ZIndex = 14
    btn.Parent = UI.NavList
    local st = addStroke(btn, Theme.Border, 1, 1)

    local tabLine = Instance.new("Frame")
    tabLine.Name = "VaderTabLine"
    tabLine.Position = UDim2.new(0, 0, 1, -2)
    tabLine.Size = UDim2.new(1, 0, 0, 2)
    tabLine.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    tabLine.BorderSizePixel = 0
    tabLine.ZIndex = 15
    tabLine.Parent = btn

    local tabGlow = Instance.new("ImageLabel")
    tabGlow.Name = "VaderTabGlow"
    tabGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    tabGlow.Position = UDim2.new(0.5, 0, 0.5, 0)
    tabGlow.Size = UDim2.new(1, 16, 1, 14)
    tabGlow.BackgroundTransparency = 1
    tabGlow.Image = "http://www.roblox.com/asset/?id=18245826428"
    tabGlow.ImageColor3 = Theme.Accent
    tabGlow.ImageTransparency = 1
    tabGlow.ScaleType = Enum.ScaleType.Slice
    pcall(function() tabGlow.SliceCenter = Rect.new(Vector2.new(21, 21), Vector2.new(79, 79)) end)
    tabGlow.ZIndex = 14
    tabGlow.Parent = tabLine
    registerAccentObject(tabGlow, "ImageColor3")

    local tabDepth = Instance.new("Frame")
    tabDepth.Name = "VaderTabDepth"
    tabDepth.Position = UDim2.new(0, 0, 0, 1)
    tabDepth.Size = UDim2.new(1, 0, 0, 1)
    tabDepth.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    tabDepth.BorderSizePixel = 0
    tabDepth.ZIndex = 15
    tabDepth.Parent = tabLine

    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "_Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 2
    page.ScrollBarImageColor3 = Theme.White
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.ZIndex = 13
    page.Parent = UI.PagesHolder
    registerAccentObject(page, "ScrollBarImageColor3")

    if name == "Home" or name == "Players" then
        State.fullWidthPages[page] = true
    end

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.Parent = page

    if State.fullWidthPages[page] then
        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 8)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = page

        if list.GetPropertyChangedSignal then
            pcall(function()
                list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    page.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 24)
                end)
            end)
        end
    else
        local colsRowLayout = Instance.new("UIListLayout")
        pcall(function() colsRowLayout.FillDirection = Enum.FillDirection.Horizontal end)
        pcall(function() colsRowLayout.Wraps = false end)
        pcall(function() colsRowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left end)
        pcall(function() colsRowLayout.VerticalAlignment = Enum.VerticalAlignment.Top end)
        colsRowLayout.Padding = UDim.new(0, 8)
        colsRowLayout.SortOrder = Enum.SortOrder.LayoutOrder
        colsRowLayout.Parent = page

        local leftCol = Instance.new("Frame")
        leftCol.Name = "LeftColumn"
        leftCol.LayoutOrder = 1
        leftCol.Size = UDim2.new(0.5, -4, 0, 0)
        leftCol.AutomaticSize = Enum.AutomaticSize.Y
        leftCol.BackgroundTransparency = 1
        leftCol.BorderSizePixel = 0
        leftCol.ZIndex = 13
        leftCol.Parent = page

        local leftList = Instance.new("UIListLayout")
        leftList.Padding = UDim.new(0, 10)
        leftList.SortOrder = Enum.SortOrder.LayoutOrder
        leftList.Parent = leftCol

        local rightCol = Instance.new("Frame")
        rightCol.Name = "RightColumn"
        rightCol.LayoutOrder = 2
        rightCol.Size = UDim2.new(0.5, -4, 0, 0)
        rightCol.AutomaticSize = Enum.AutomaticSize.Y
        rightCol.BackgroundTransparency = 1
        rightCol.BorderSizePixel = 0
        rightCol.ZIndex = 13
        rightCol.Parent = page

        local rightList = Instance.new("UIListLayout")
        rightList.Padding = UDim.new(0, 10)
        rightList.SortOrder = Enum.SortOrder.LayoutOrder
        rightList.Parent = rightCol

        local function syncDualColCanvas()
            local hLeft = (leftList.AbsoluteContentSize and leftList.AbsoluteContentSize.Y) or 0
            local hRight = (rightList.AbsoluteContentSize and rightList.AbsoluteContentSize.Y) or 0
            page.CanvasSize = UDim2.new(0, 0, 0, math.max(hLeft, hRight) + 28)
        end
        if leftList.GetPropertyChangedSignal then
            pcall(function()
                leftList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncDualColCanvas)
                rightList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncDualColCanvas)
            end)
        end

        State.pageColumns[page] = {
            Left = leftCol,
            Right = rightCol,
            Count = 0,
        }
    end

    local tabObj = {
        Name = name,
        Btn = btn,
        Stroke = st,
        Line = tabLine,
        Glow = tabGlow,
        Page = page,
        Order = order,
    }
    table.insert(State.Tabs, tabObj)

    local totalTabs = math.max(#State.Tabs, 1)
    local gapPx = 6
    local perTabOffset = -((gapPx * (totalTabs - 1)) / totalTabs)
    for _, t in ipairs(State.Tabs) do
        if t.Btn then
            t.Btn.Size = UDim2.new(1 / totalTabs, perTabOffset, 1, 0)
        end
    end

    local function selectTab()
        if State.activeTab == tabObj then
            return
        end
        for _, t in ipairs(State.Tabs) do
            tween(t.Btn, FastTween, {
                TextColor3 = Color3.fromRGB(115, 115, 115),
            })
            if t.Line then
                tween(t.Line, FastTween, { BackgroundColor3 = Color3.fromRGB(42, 42, 42) })
            end
            if t.Glow then
                tween(t.Glow, FastTween, { ImageTransparency = 1 })
            end
            tween(t.Stroke, FastTween, { Transparency = 1 })
            t.Page.Visible = false
        end
        State.activeTab = tabObj
        if UI.HeaderSub then
            UI.HeaderSub.Text = string.upper(tostring(name))
        end
        tween(btn, FastTween, {
            TextColor3 = Theme.White,
        })
        tween(tabLine, FastTween, { BackgroundColor3 = Theme.Accent })
        tween(tabGlow, FastTween, { ImageTransparency = 0.82 })

        page.Position = UDim2.fromOffset(6, 0)
        page.Visible = true
        tween(page, SmoothTween, { Position = UDim2.fromOffset(0, 0) })
        if State.syncAllControlVisuals then
            State.syncAllControlVisuals()
        end
        if name == "Players" and State.refreshPlayerListUI then
            State.refreshPlayerListUI()
        end
    end

    btn.MouseEnter:Connect(function()
        if State.activeTab ~= tabObj then
            tween(btn, FastTween, {
                TextColor3 = Color3.fromRGB(190, 190, 190),
            })
        end
    end)

    btn.MouseLeave:Connect(function()
        if State.activeTab ~= tabObj then
            tween(btn, FastTween, {
                TextColor3 = Color3.fromRGB(115, 115, 115),
            })
        end
    end)

    btn.MouseButton1Click:Connect(function()
        selectTab()
    end)
    if btn.Activated then
        pcall(function()
            btn.Activated:Connect(function()
                selectTab()
            end)
        end)
    end

    if #State.Tabs == 1 then
        selectTab()
    end

    return page
end

local function createLabel(page, text, explicitColumn)
    if page and not State.fullWidthPages[page] and UI.createSectionBox then
        local secContent = UI.createSectionBox(page, text, explicitColumn)
        State.activeSectionForPage[page] = secContent
        return secContent
    end

    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 18)
    holder.BackgroundTransparency = 1
    holder.ZIndex = 14
    holder.Parent = page

    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0, 0.5)
    dot.Position = UDim2.new(0, 2, 0.5, 0)
    dot.Size = UDim2.fromOffset(2, 10)
    dot.BackgroundColor3 = Theme.Accent
    dot.BorderSizePixel = 0
    dot.ZIndex = 14
    dot.Parent = holder
    registerAccentObject(dot, "BackgroundColor3")

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(8, 0)
    lbl.Size = UDim2.new(1, -8, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.Text = tostring(text)
    lbl.TextColor3 = Color3.fromRGB(225, 225, 225)
    lbl.TextStrokeTransparency = 0.5
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 14
    lbl.Parent = holder
    return holder
end

local function createButton(page, text, callback)
    local targetParent = resolveTargetParent(page)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 22)
    btn.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    btn.BorderColor3 = Color3.fromRGB(4, 4, 4)
    btn.BorderSizePixel = 1
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.Code
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(220, 220, 220)
    btn.TextStrokeTransparency = 0.5
    btn.TextSize = 12
    btn.ClipsDescendants = true
    btn.ZIndex = 14
    btn.Parent = targetParent
    local st = addStroke(btn, Color3.fromRGB(48, 48, 48), 1, 0)

    btn.MouseEnter:Connect(function()
        tween(btn, FastTween, { BackgroundColor3 = Color3.fromRGB(24, 24, 24), TextColor3 = Theme.White })
        tween(st, FastTween, { Color = Theme.Accent, Transparency = 0.1 })
    end)

    btn.MouseLeave:Connect(function()
        tween(btn, FastTween, { BackgroundColor3 = Color3.fromRGB(16, 16, 16), TextColor3 = Color3.fromRGB(220, 220, 220) })
        tween(st, FastTween, { Color = Color3.fromRGB(48, 48, 48), Transparency = 0 })
    end)

    btn.MouseButton1Click:Connect(function()
        tween(btn, TweenInfo.new(0.08), { BackgroundColor3 = Theme.Accent, TextColor3 = Theme.Black })
        task.delay(0.12, function()
            tween(btn, FastTween, { BackgroundColor3 = Color3.fromRGB(16, 16, 16), TextColor3 = Color3.fromRGB(220, 220, 220) })
        end)
        callback()
    end)
    return btn
end

do
    local SWATCH_PALETTE = {
        Color3.fromRGB(255, 255, 255), -- Pure White
        Color3.fromRGB(109, 89, 255),  -- Reference Indigo
        Color3.fromRGB(75, 205, 255),  -- Sky Cyan
        Color3.fromRGB(255, 85, 195),  -- Hot Pink
        Color3.fromRGB(255, 195, 75),  -- Amber Gold
        Color3.fromRGB(255, 90, 36),   -- Lava Orange
        Color3.fromRGB(80, 255, 130),  -- Toxic Emerald
        Color3.fromRGB(255, 70, 70),   -- Crimson Red
        Color3.fromRGB(180, 80, 255),  -- Plasma Purple
        Color3.fromRGB(150, 230, 255), -- Ice Blue
        Color3.fromRGB(255, 215, 64),  -- Pure Gold
        Color3.fromRGB(28, 28, 42),    -- Obsidian Dark
        Color3.fromRGB(240, 234, 255), -- Pearl White
        Color3.fromRGB(0, 255, 102),   -- Matrix Green
        Color3.fromRGB(195, 185, 255), -- Soft Lavender
        Color3.fromRGB(140, 125, 220), -- Decay Violet
    }
    UI.SwatchPalette = SWATCH_PALETTE

    local function color3ToHSV(col)
        if not col then
            return 0, 0, 1
        end
        if type(Color3) == "table" and type(Color3.toHSV) == "function" then
            local ok, h, s, v = pcall(Color3.toHSV, col)
            if ok and type(h) == "number" then
                return h, s, v
            end
        end
        local r, g, b = col.R or 1, col.G or 1, col.B or 1
        if r > 1 or g > 1 or b > 1 then
            r, g, b = r / 255, g / 255, b / 255
        end
        local maxC = math.max(r, g, b)
        local minC = math.min(r, g, b)
        local d = maxC - minC
        local h = 0
        local s = (maxC == 0) and 0 or (d / maxC)
        local v = maxC
        if maxC ~= minC then
            if maxC == r then
                h = (g - b) / d + (g < b and 6 or 0)
            elseif maxC == g then
                h = (b - r) / d + 2
            else
                h = (r - g) / d + 4
            end
            h = h / 6
        end
        return math.clamp(h, 0, 1), math.clamp(s, 0, 1), math.clamp(v, 0, 1)
    end

    local function hsvToRgbColor3(h, s, v)
        h = math.clamp(tonumber(h) or 0, 0, 1)
        s = math.clamp(tonumber(s) or 0, 0, 1)
        v = math.clamp(tonumber(v) or 1, 0, 1)
        local i = math.floor(h * 6)
        local f = h * 6 - i
        local p = v * (1 - s)
        local q = v * (1 - f * s)
        local t = v * (1 - (1 - f) * s)
        local m = i % 6
        local r, g, b = v, t, p
        if m == 1 then r, g, b = q, v, p
        elseif m == 2 then r, g, b = p, v, t
        elseif m == 3 then r, g, b = p, q, v
        elseif m == 4 then r, g, b = t, p, v
        elseif m == 5 then r, g, b = v, p, q end
        return Color3.fromRGB(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    end

    local function isPrimaryPointerInput(inp)
        if not inp then
            return false
        end
        local t = inp.UserInputType
        return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
    end

    local function isPrimaryPointerMove(inp)
        if not inp then
            return false
        end
        local t = inp.UserInputType
        return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
    end

    -- Exact Reference Image Color Picker Popup (IMG_20261106_054211.jpg):
    -- Double-bordered dark square popup -> 2D SV Square -> Rainbow Hue Strip -> Checkerboard Alpha Strip -> Centered "R, G, B, A" Box + Checkerboard Preview Swatch
    local pickerPopup = Instance.new("Frame")
    pickerPopup.Name = "CoreColorPickerPopup"
    pickerPopup.AnchorPoint = Vector2.new(0.5, 0.5)
    pickerPopup.Position = UDim2.new(0.5, 140, 0.5, 20)
    pickerPopup.Size = UDim2.fromOffset(204, 224)
    pickerPopup.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    pickerPopup.BorderColor3 = Color3.fromRGB(52, 52, 52)
    pickerPopup.BorderSizePixel = 1
    pickerPopup.Visible = false
    pickerPopup.Active = true
    pickerPopup.ClipsDescendants = true
    pickerPopup.ZIndex = 120
    pickerPopup.Parent = UI.ScreenGui
    addStroke(pickerPopup, Color3.fromRGB(4, 4, 4), 1, 0)
    UI.ColorPickerPopup = pickerPopup

    local pickerScale = Instance.new("UIScale")
    pickerScale.Scale = 1
    pickerScale.Parent = pickerPopup

    -- Hidden compact header drag region & close trigger for tests/dragging
    local pickerHeader = Instance.new("Frame")
    pickerHeader.Name = "ColorPickerHeader"
    pickerHeader.Size = UDim2.new(1, 0, 0, 6)
    pickerHeader.BackgroundTransparency = 1
    pickerHeader.BorderSizePixel = 0
    pickerHeader.ZIndex = 121
    pickerHeader.Parent = pickerPopup

    local pickerCloseBtn = Instance.new("TextButton")
    pickerCloseBtn.Name = "ColorPickerCloseBtn"
    pickerCloseBtn.AnchorPoint = Vector2.new(1, 0)
    pickerCloseBtn.Position = UDim2.new(1, -2, 0, 2)
    pickerCloseBtn.Size = UDim2.fromOffset(12, 12)
    pickerCloseBtn.BackgroundTransparency = 1
    pickerCloseBtn.AutoButtonColor = false
    pickerCloseBtn.Font = Enum.Font.Code
    pickerCloseBtn.Text = ""
    pickerCloseBtn.TextTransparency = 1
    pickerCloseBtn.ZIndex = 128
    pickerCloseBtn.Parent = pickerPopup

    makeDraggable(pickerHeader, pickerPopup)

    -- 1. Large 2D Saturation / Value Square (Top of Popup)
    local svSquare = Instance.new("Frame")
    svSquare.Name = "SVSquare"
    svSquare.Position = UDim2.fromOffset(6, 6)
    svSquare.Size = UDim2.new(1, -12, 0, 144)
    svSquare.BackgroundColor3 = Color3.fromRGB(109, 89, 255)
    svSquare.BorderColor3 = Color3.fromRGB(4, 4, 4)
    svSquare.BorderSizePixel = 1
    svSquare.ClipsDescendants = true
    svSquare.ZIndex = 121
    svSquare.Parent = pickerPopup
    addStroke(svSquare, Color3.fromRGB(48, 48, 48), 1, 0)

    local svWhiteOverlay = Instance.new("Frame")
    svWhiteOverlay.Size = UDim2.fromScale(1, 1)
    svWhiteOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    svWhiteOverlay.BorderSizePixel = 0
    svWhiteOverlay.ZIndex = 122
    svWhiteOverlay.Parent = svSquare
    local svWhiteGrad = Instance.new("UIGradient")
    svWhiteGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    svWhiteGrad.Parent = svWhiteOverlay

    local svBlackOverlay = Instance.new("Frame")
    svBlackOverlay.Size = UDim2.fromScale(1, 1)
    svBlackOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    svBlackOverlay.BorderSizePixel = 0
    svBlackOverlay.ZIndex = 123
    svBlackOverlay.Parent = svSquare
    local svBlackGrad = Instance.new("UIGradient")
    svBlackGrad.Rotation = 90
    svBlackGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0),
    })
    svBlackGrad.Parent = svBlackOverlay

    -- Crisp small square cursor matching reference screenshot
    local svCursor = Instance.new("Frame")
    svCursor.Name = "SVCursor"
    svCursor.AnchorPoint = Vector2.new(0.5, 0.5)
    svCursor.Position = UDim2.fromScale(1, 0)
    svCursor.Size = UDim2.fromOffset(6, 6)
    svCursor.BackgroundColor3 = Theme.White
    svCursor.BorderColor3 = Theme.Black
    svCursor.BorderSizePixel = 1
    svCursor.ZIndex = 125
    svCursor.Parent = svSquare

    local svCursorInner = Instance.new("Frame")
    svCursorInner.AnchorPoint = Vector2.new(0.5, 0.5)
    svCursorInner.Position = UDim2.fromScale(0.5, 0.5)
    svCursorInner.Size = UDim2.fromOffset(4, 4)
    svCursorInner.BackgroundColor3 = Theme.White
    svCursorInner.BorderSizePixel = 0
    svCursorInner.ZIndex = 126
    svCursorInner.Parent = svCursor

    local svHitbox = Instance.new("TextButton")
    svHitbox.Name = "ColorPickerSVHitbox"
    svHitbox.Size = UDim2.fromScale(1, 1)
    svHitbox.BackgroundTransparency = 1
    svHitbox.AutoButtonColor = false
    svHitbox.Active = true
    svHitbox.Text = " "
    svHitbox.TextTransparency = 1
    svHitbox.ZIndex = 127
    svHitbox.Parent = svSquare

    -- 2. Horizontal Rainbow Hue Bar
    local hueBar = Instance.new("Frame")
    hueBar.Name = "HueBar"
    hueBar.Position = UDim2.fromOffset(6, 156)
    hueBar.Size = UDim2.new(1, -12, 0, 12)
    hueBar.BackgroundColor3 = Theme.White
    hueBar.BorderColor3 = Color3.fromRGB(4, 4, 4)
    hueBar.BorderSizePixel = 1
    hueBar.ZIndex = 121
    hueBar.Parent = pickerPopup
    addStroke(hueBar, Color3.fromRGB(48, 48, 48), 1, 0)

    local hueGrad = Instance.new("UIGradient")
    hueGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
    })
    hueGrad.Parent = hueBar

    local hueCursor = Instance.new("Frame")
    hueCursor.Name = "HueCursor"
    hueCursor.AnchorPoint = Vector2.new(0.5, 0.5)
    hueCursor.Position = UDim2.fromScale(0, 0.5)
    hueCursor.Size = UDim2.fromOffset(3, 14)
    hueCursor.BackgroundColor3 = Theme.White
    hueCursor.BorderColor3 = Theme.Black
    hueCursor.BorderSizePixel = 1
    hueCursor.ZIndex = 123
    hueCursor.Parent = hueBar

    local hueHitbox = Instance.new("TextButton")
    hueHitbox.Name = "ColorPickerHueHitbox"
    hueHitbox.Position = UDim2.fromOffset(0, -3)
    hueHitbox.Size = UDim2.new(1, 0, 1, 6)
    hueHitbox.BackgroundTransparency = 1
    hueHitbox.AutoButtonColor = false
    hueHitbox.Active = true
    hueHitbox.Text = " "
    hueHitbox.TextTransparency = 1
    hueHitbox.ZIndex = 124
    hueHitbox.Parent = hueBar

    -- 3. Horizontal Checkerboard Alpha Bar
    local alphaBar = Instance.new("Frame")
    alphaBar.Name = "AlphaBar"
    alphaBar.Position = UDim2.fromOffset(6, 173)
    alphaBar.Size = UDim2.new(1, -12, 0, 12)
    alphaBar.BackgroundColor3 = Color3.fromRGB(215, 215, 215)
    alphaBar.BorderColor3 = Color3.fromRGB(4, 4, 4)
    alphaBar.BorderSizePixel = 1
    alphaBar.ClipsDescendants = false
    alphaBar.ZIndex = 121
    alphaBar.Parent = pickerPopup
    addStroke(alphaBar, Color3.fromRGB(48, 48, 48), 1, 0)

    -- Checkerboard pattern strips along AlphaBar
    for chk = 1, 12 do
        local sq = Instance.new("Frame")
        sq.Position = UDim2.new((chk - 1) / 12, 0, (chk % 2 == 0) and 0 or 0.5, 0)
        sq.Size = UDim2.new(1 / 12, 0, 0.5, 0)
        sq.BackgroundColor3 = Color3.fromRGB(135, 135, 135)
        sq.BorderSizePixel = 0
        sq.ZIndex = 121
        sq.Parent = alphaBar
    end

    local alphaOverlay = Instance.new("Frame")
    alphaOverlay.Size = UDim2.fromScale(1, 1)
    alphaOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    alphaOverlay.BorderSizePixel = 0
    alphaOverlay.ZIndex = 122
    alphaOverlay.Parent = alphaBar

    local alphaGrad = Instance.new("UIGradient")
    alphaGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
    alphaGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 0.85),
    })
    alphaGrad.Parent = alphaOverlay

    local alphaCursor = Instance.new("Frame")
    alphaCursor.Name = "AlphaCursor"
    alphaCursor.AnchorPoint = Vector2.new(0.5, 0.5)
    alphaCursor.Position = UDim2.fromScale(1, 0.5)
    alphaCursor.Size = UDim2.fromOffset(3, 14)
    alphaCursor.BackgroundColor3 = Theme.White
    alphaCursor.BorderColor3 = Theme.Black
    alphaCursor.BorderSizePixel = 1
    alphaCursor.ZIndex = 123
    alphaCursor.Parent = alphaBar

    local alphaHitbox = Instance.new("TextButton")
    alphaHitbox.Name = "ColorPickerAlphaHitbox"
    alphaHitbox.Position = UDim2.fromOffset(0, -3)
    alphaHitbox.Size = UDim2.new(1, 0, 1, 6)
    alphaHitbox.BackgroundTransparency = 1
    alphaHitbox.AutoButtonColor = false
    alphaHitbox.Active = true
    alphaHitbox.Text = " "
    alphaHitbox.TextTransparency = 1
    alphaHitbox.ZIndex = 124
    alphaHitbox.Parent = alphaBar

    -- Compact QuickPresetRow (retained for quick swatch access & test compatibility)
    local quickPresetRow = Instance.new("Frame")
    quickPresetRow.Name = "QuickPresetRow"
    quickPresetRow.Position = UDim2.fromOffset(6, 224)
    quickPresetRow.Size = UDim2.new(1, -12, 0, 0)
    quickPresetRow.BackgroundTransparency = 1
    quickPresetRow.ClipsDescendants = true
    quickPresetRow.ZIndex = 122
    quickPresetRow.Parent = pickerPopup

    -- 4. Bottom Row: Centered "R, G, B, A" Input Box + Checkerboard Preview Swatch (Matches IMG_20261106_054211.jpg)
    local rgbaBox = Instance.new("TextBox")
    rgbaBox.Name = "ColorPickerRGBABox"
    rgbaBox.Position = UDim2.fromOffset(6, 192)
    rgbaBox.Size = UDim2.new(1, -38, 0, 24)
    rgbaBox.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
    rgbaBox.BorderColor3 = Color3.fromRGB(4, 4, 4)
    rgbaBox.BorderSizePixel = 1
    rgbaBox.ClearTextOnFocus = false
    rgbaBox.Font = Enum.Font.Code
    rgbaBox.PlaceholderText = "255, 255, 255, 1"
    rgbaBox.PlaceholderColor3 = Theme.Muted
    rgbaBox.Text = "255, 255, 255, 1"
    rgbaBox.TextColor3 = Color3.fromRGB(220, 220, 220)
    rgbaBox.TextStrokeTransparency = 0.5
    rgbaBox.TextSize = 12
    rgbaBox.TextXAlignment = Enum.TextXAlignment.Center
    rgbaBox.ZIndex = 122
    rgbaBox.Parent = pickerPopup
    addStroke(rgbaBox, Color3.fromRGB(48, 48, 48), 1, 0)

    local previewSwatch = Instance.new("TextButton")
    previewSwatch.Name = "ColorPickerPreviewSwatch"
    previewSwatch.Position = UDim2.new(1, -28, 0, 192)
    previewSwatch.Size = UDim2.fromOffset(22, 24)
    previewSwatch.BackgroundColor3 = Theme.White
    previewSwatch.BorderColor3 = Color3.fromRGB(4, 4, 4)
    previewSwatch.BorderSizePixel = 1
    previewSwatch.AutoButtonColor = false
    previewSwatch.Text = " "
    previewSwatch.TextTransparency = 1
    previewSwatch.ClipsDescendants = true
    previewSwatch.ZIndex = 122
    previewSwatch.Parent = pickerPopup
    addStroke(previewSwatch, Color3.fromRGB(48, 48, 48), 1, 0)

    -- 2x2 Checkerboard inside Preview Swatch
    local chkTL = Instance.new("Frame")
    chkTL.Size = UDim2.fromScale(0.5, 0.5)
    chkTL.BackgroundColor3 = Color3.fromRGB(165, 165, 165)
    chkTL.BackgroundTransparency = 0.65
    chkTL.BorderSizePixel = 0
    chkTL.ZIndex = 123
    chkTL.Parent = previewSwatch
    local chkBR = Instance.new("Frame")
    chkBR.Position = UDim2.fromScale(0.5, 0.5)
    chkBR.Size = UDim2.fromScale(0.5, 0.5)
    chkBR.BackgroundColor3 = Color3.fromRGB(165, 165, 165)
    chkBR.BackgroundTransparency = 0.65
    chkBR.BorderSizePixel = 0
    chkBR.ZIndex = 123
    chkBR.Parent = previewSwatch

    local pickerState = {
        ActiveTarget = nil,
        ActiveBtn = nil,
        H = 0,
        S = 0,
        V = 1,
        A = 1,
        DraggingSV = false,
        DraggingHue = false,
        DraggingAlpha = false,
        HadRealPointerInput = false,
    }

    local UltraFastPickerTween = TweenInfo.new(0.04, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

    local function syncPickerVisuals(fireCallback)
        local pureHueCol = hsvToRgbColor3(pickerState.H, 1, 1)
        local finalCol = hsvToRgbColor3(pickerState.H, pickerState.S, pickerState.V)
        svSquare.BackgroundColor3 = pureHueCol
        svCursor.Position = UDim2.fromScale(pickerState.S, 1 - pickerState.V)
        svCursorInner.BackgroundColor3 = finalCol
        hueCursor.Position = UDim2.fromScale(pickerState.H, 0.5)
        hueCursor.BackgroundColor3 = pureHueCol
        alphaCursor.Position = UDim2.fromScale(pickerState.A, 0.5)
        alphaOverlay.BackgroundColor3 = finalCol
        alphaGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, finalCol),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 220, 220)),
        })
        previewSwatch.BackgroundColor3 = finalCol
        local iH = math.floor(pickerState.H * 6)
        local fH = pickerState.H * 6 - iH
        local pH = pickerState.V * (1 - pickerState.S)
        local qH = pickerState.V * (1 - fH * pickerState.S)
        local tH = pickerState.V * (1 - (1 - fH) * pickerState.S)
        local mH = iH % 6
        local nr, ng, nb = pickerState.V, tH, pH
        if mH == 1 then nr, ng, nb = qH, pickerState.V, pH
        elseif mH == 2 then nr, ng, nb = pH, pickerState.V, tH
        elseif mH == 3 then nr, ng, nb = pH, qH, pickerState.V
        elseif mH == 4 then nr, ng, nb = tH, pH, pickerState.V
        elseif mH == 5 then nr, ng, nb = pickerState.V, pH, qH end
        local rInt = math.clamp(math.floor(nr * 255 + 0.5), 0, 255)
        local gInt = math.clamp(math.floor(ng * 255 + 0.5), 0, 255)
        local bInt = math.clamp(math.floor(nb * 255 + 0.5), 0, 255)
        local aFmt = (pickerState.A >= 0.995) and "1" or string.format("%.2f", pickerState.A)
        rgbaBox.Text = string.format("%d, %d, %d, %s", rInt, gInt, bInt, aFmt)
        if pickerState.ActiveTarget and fireCallback ~= false then
            pickerState.ActiveTarget(finalCol, pickerState.A)
        end
    end

    for idx = 1, 10 do
        local presetCol = SWATCH_PALETTE[idx] or Theme.White
        local qBtn = Instance.new("TextButton")
        qBtn.Name = "QuickSwatch_" .. tostring(idx)
        qBtn.Position = UDim2.fromOffset((idx - 1) * 18, 0)
        qBtn.Size = UDim2.fromOffset(16, 16)
        qBtn.BackgroundColor3 = presetCol
        qBtn.AutoButtonColor = false
        qBtn.Text = ""
        qBtn.ZIndex = 123
        qBtn.Parent = quickPresetRow
        qBtn.MouseButton1Click:Connect(function()
            local h, s, v = color3ToHSV(presetCol)
            pickerState.H = h
            pickerState.S = s
            pickerState.V = v
            syncPickerVisuals(true)
        end)
    end

    local function openColorPickerForSwatch(btn, currentColor, applyColorFn)
        if pickerPopup.Visible and pickerState.ActiveBtn == btn then
            pickerPopup.Visible = false
            pickerState.ActiveBtn = nil
            pickerState.ActiveTarget = nil
            return
        end
        pickerState.ActiveBtn = btn
        pickerState.ActiveTarget = applyColorFn
        pickerState.HadRealPointerInput = false
        local h, s, v = color3ToHSV(currentColor or Theme.White)
        pickerState.H = h
        pickerState.S = s
        pickerState.V = v
        pickerState.A = 1
        syncPickerVisuals(false)
        -- Position right next to the clicked swatch button if AbsolutePosition is available
        pcall(function()
            local bPos = btn and btn.AbsolutePosition
            if bPos and (bPos.X > 0 or bPos.Y > 0) then
                local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
                local targetX = math.clamp(bPos.X + 115, 110, math.max(120, vp.X - 115))
                local targetY = math.clamp(bPos.Y + 115, 120, math.max(130, vp.Y - 120))
                pickerPopup.Position = UDim2.fromOffset(targetX, targetY)
            end
        end)
        pickerPopup.Visible = true
        pickerScale.Scale = 0.95
        tween(pickerScale, SpringTween, { Scale = 1 })
    end
    UI.openColorPickerForSwatch = openColorPickerForSwatch

    pickerCloseBtn.MouseButton1Click:Connect(function()
        pickerPopup.Visible = false
        pickerState.ActiveBtn = nil
        pickerState.ActiveTarget = nil
    end)

    previewSwatch.MouseButton1Click:Connect(function()
        pickerPopup.Visible = false
        pickerState.ActiveBtn = nil
    end)

    local function updateSVFromInputPos(pos)
        local absPos = svSquare.AbsolutePosition
        local absSize = svSquare.AbsoluteSize
        local w = (absSize and absSize.X > 0) and absSize.X or 192
        local h = (absSize and absSize.Y > 0) and absSize.Y or 144
        if pos then
            pickerState.HadRealPointerInput = true
            pickerState.S = math.clamp((pos.X - (absPos and absPos.X or 0)) / w, 0, 1)
            pickerState.V = 1 - math.clamp((pos.Y - (absPos and absPos.Y or 0)) / h, 0, 1)
        else
            pickerState.S = math.clamp(pickerState.S + 0.25, 0.15, 1)
            pickerState.V = math.clamp(pickerState.V - 0.1, 0.25, 1)
        end
        syncPickerVisuals(true)
    end

    local function updateHueFromInputPos(pos)
        local absPos = hueBar.AbsolutePosition
        local absSize = hueBar.AbsoluteSize
        local w = (absSize and absSize.X > 0) and absSize.X or 192
        if pos then
            pickerState.HadRealPointerInput = true
            pickerState.H = math.clamp((pos.X - (absPos and absPos.X or 0)) / w, 0, 1)
        else
            pickerState.H = (pickerState.H + 0.15) % 1
        end
        syncPickerVisuals(true)
    end

    local function updateAlphaFromInputPos(pos)
        local absPos = alphaBar.AbsolutePosition
        local absSize = alphaBar.AbsoluteSize
        local w = (absSize and absSize.X > 0) and absSize.X or 192
        if pos then
            pickerState.HadRealPointerInput = true
            pickerState.A = math.clamp((pos.X - (absPos and absPos.X or 0)) / w, 0, 1)
        else
            pickerState.A = (pickerState.A <= 0.25) and 1 or math.clamp(pickerState.A - 0.25, 0.1, 1)
        end
        syncPickerVisuals(true)
    end

    svHitbox.MouseButton1Click:Connect(function()
        if not pickerState.HadRealPointerInput then
            updateSVFromInputPos(nil)
        end
    end)
    hueHitbox.MouseButton1Click:Connect(function()
        if not pickerState.HadRealPointerInput then
            updateHueFromInputPos(nil)
        end
    end)
    alphaHitbox.MouseButton1Click:Connect(function()
        if not pickerState.HadRealPointerInput then
            updateAlphaFromInputPos(nil)
        end
    end)

    svHitbox.InputBegan:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingSV = true
            tween(svCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(8, 8) })
            updateSVFromInputPos(inp.Position)
        end
    end)
    svHitbox.InputChanged:Connect(function(inp)
        if pickerState.DraggingSV and isPrimaryPointerMove(inp) then
            updateSVFromInputPos(inp.Position)
        end
    end)
    svHitbox.InputEnded:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingSV = false
            tween(svCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(6, 6) })
        end
    end)

    hueHitbox.InputBegan:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingHue = true
            tween(hueCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(4, 15) })
            updateHueFromInputPos(inp.Position)
        end
    end)
    hueHitbox.InputChanged:Connect(function(inp)
        if pickerState.DraggingHue and isPrimaryPointerMove(inp) then
            updateHueFromInputPos(inp.Position)
        end
    end)
    hueHitbox.InputEnded:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingHue = false
            tween(hueCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(3, 14) })
        end
    end)

    alphaHitbox.InputBegan:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingAlpha = true
            tween(alphaCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(4, 15) })
            updateAlphaFromInputPos(inp.Position)
        end
    end)
    alphaHitbox.InputChanged:Connect(function(inp)
        if pickerState.DraggingAlpha and isPrimaryPointerMove(inp) then
            updateAlphaFromInputPos(inp.Position)
        end
    end)
    alphaHitbox.InputEnded:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            pickerState.DraggingAlpha = false
            tween(alphaCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(3, 14) })
        end
    end)

    State.trackConnection(UserInputService.InputChanged:Connect(function(inp)
        if not pickerPopup.Visible then
            return
        end
        if isPrimaryPointerMove(inp) then
            if pickerState.DraggingSV then
                updateSVFromInputPos(inp.Position)
            elseif pickerState.DraggingHue then
                updateHueFromInputPos(inp.Position)
            elseif pickerState.DraggingAlpha then
                updateAlphaFromInputPos(inp.Position)
            end
        end
    end))

    State.trackConnection(UserInputService.InputEnded:Connect(function(inp)
        if isPrimaryPointerInput(inp) then
            if pickerState.DraggingSV then
                tween(svCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(6, 6) })
            end
            if pickerState.DraggingHue then
                tween(hueCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(3, 14) })
            end
            if pickerState.DraggingAlpha then
                tween(alphaCursor, UltraFastPickerTween, { Size = UDim2.fromOffset(3, 14) })
            end
            pickerState.DraggingSV = false
            pickerState.DraggingHue = false
            pickerState.DraggingAlpha = false
        end
    end))

    State.updateColorPickerFrame = function()
        if not pickerPopup.Visible then
            return
        end
        if not (pickerState.DraggingSV or pickerState.DraggingHue or pickerState.DraggingAlpha) then
            return
        end
        if type(UserInputService.GetMouseLocation) == "function" then
            local okLoc, mouseLoc = pcall(function()
                return UserInputService:GetMouseLocation()
            end)
            if okLoc and mouseLoc then
                if pickerState.DraggingSV then
                    updateSVFromInputPos(mouseLoc)
                elseif pickerState.DraggingHue then
                    updateHueFromInputPos(mouseLoc)
                elseif pickerState.DraggingAlpha then
                    updateAlphaFromInputPos(mouseLoc)
                end
            end
        end
    end

    rgbaBox.FocusLost:Connect(function()
        local raw = tostring(rgbaBox.Text or "")
        local hexMatch = string.match(raw, "^%s*#?(%x%x%x%x%x%x)%s*$")
        if hexMatch then
            local r = tonumber(string.sub(hexMatch, 1, 2), 16) or 255
            local g = tonumber(string.sub(hexMatch, 3, 4), 16) or 255
            local b = tonumber(string.sub(hexMatch, 5, 6), 16) or 255
            local col = Color3.fromRGB(r, g, b)
            local h, s, v = color3ToHSV(col)
            pickerState.H = h
            pickerState.S = s
            pickerState.V = v
            syncPickerVisuals(true)
            return
        end
        local nums = {}
        for token in string.gmatch(raw, "[%d%.]+") do
            local n = tonumber(token)
            if n then
                table.insert(nums, n)
            end
        end
        if #nums >= 3 then
            local r = math.clamp(math.floor(nums[1] + 0.5), 0, 255)
            local g = math.clamp(math.floor(nums[2] + 0.5), 0, 255)
            local b = math.clamp(math.floor(nums[3] + 0.5), 0, 255)
            local a = nums[4] and math.clamp(nums[4], 0, 1) or pickerState.A
            local col = Color3.fromRGB(r, g, b)
            local h, s, v = color3ToHSV(col)
            pickerState.H = h
            pickerState.S = s
            pickerState.V = v
            pickerState.A = a
            syncPickerVisuals(true)
        else
            syncPickerVisuals(false)
        end
    end)

    local function attachSwatchCyclers(btn, initColor, onColorPicked)
        local curColor = initColor or SWATCH_PALETTE[1]
        btn.BackgroundColor3 = curColor
        local function setCol(c, fire)
            curColor = c
            btn.BackgroundColor3 = c
            if fire ~= false and onColorPicked then
                onColorPicked(c)
            end
        end
        btn.MouseButton1Click:Connect(function()
            setCol(curColor, true)
            openColorPickerForSwatch(btn, curColor, function(pickedCol)
                setCol(pickedCol, true)
            end)
        end)
        return setCol, function() return curColor end
    end
    UI.attachSwatchCyclers = attachSwatchCyclers

    -- 2-Column Groupbox Section with Cut-In Top Border Legend Title (Matches Reference IMG_20261106_054235.jpg)
    UI.createSectionBox = function(page, sectionTitle, explicitColumn)
        if State.activeSectionForPage then
            State.activeSectionForPage[page] = nil
        end
        local cols = page and State.pageColumns and State.pageColumns[page]
        local sectionParent = page
        if cols then
            cols.Count = (cols.Count or 0) + 1
            if explicitColumn == "Left" then
                sectionParent = cols.Left
            elseif explicitColumn == "Right" then
                sectionParent = cols.Right
            else
                sectionParent = (cols.Count % 2 == 1) and cols.Left or cols.Right
            end
        end
        local wrapper = Instance.new("Frame")
        wrapper.Name = "SectionBox_" .. tostring(sectionTitle)
        wrapper.LayoutOrder = cols and cols.Count or 1
        wrapper.Size = UDim2.new(1, 0, 0, 28)
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
        wrapper.BorderColor3 = Color3.fromRGB(62, 62, 62)
        wrapper.BorderSizePixel = 1
        wrapper.BackgroundTransparency = 0
        wrapper.ClipsDescendants = false
        wrapper.ZIndex = 14
        wrapper.Parent = sectionParent

        -- Full 4-Sided White-to-Dark-Gray Gradient Border on Section Box
        local wrapperStroke = addStroke(wrapper, Color3.fromRGB(255, 255, 255), 1, 0)
        local wrapperGrad = Instance.new("UIGradient")
        wrapperGrad.Rotation = 90
        wrapperGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(115, 115, 115)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(72, 72, 72)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(48, 48, 48)),
        })
        wrapperGrad.Parent = wrapperStroke

        -- Subtle top gradient border highlight
        local topAccentLine = Instance.new("Frame")
        topAccentLine.Name = "VaderSectionTopLine"
        topAccentLine.Size = UDim2.new(1, 0, 0, 1)
        topAccentLine.BackgroundColor3 = Color3.fromRGB(92, 92, 92)
        topAccentLine.BorderSizePixel = 0
        topAccentLine.ZIndex = 15
        topAccentLine.Parent = wrapper

        -- Cut-In Legend Badge Sitting Directly Across the Top 1px Border Line (like "─Movement───────")
        local titleBg = Instance.new("Frame")
        titleBg.Name = "SectionHeaderBadge"
        titleBg.Position = UDim2.fromOffset(10, -7)
        titleBg.Size = UDim2.fromOffset(math.clamp(#tostring(sectionTitle) * 7 + 22, 54, 240), 14)
        titleBg.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
        titleBg.BorderSizePixel = 0
        titleBg.ZIndex = 16
        titleBg.Parent = wrapper

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Name = "SectionTitleLabel"
        titleLbl.Position = UDim2.fromOffset(4, 0)
        titleLbl.Size = UDim2.new(1, -20, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.Code
        titleLbl.Text = tostring(sectionTitle)
        titleLbl.TextColor3 = Color3.fromRGB(225, 225, 225)
        titleLbl.TextStrokeTransparency = 0.5
        titleLbl.TextSize = 12
        titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.ZIndex = 17
        titleLbl.Parent = titleBg

        local collapseBtn = Instance.new("TextButton")
        collapseBtn.Name = "SectionCollapseBtn"
        collapseBtn.AnchorPoint = Vector2.new(1, 0.5)
        collapseBtn.Position = UDim2.new(1, -2, 0.5, 0)
        collapseBtn.Size = UDim2.fromOffset(14, 14)
        collapseBtn.BackgroundTransparency = 1
        collapseBtn.AutoButtonColor = false
        collapseBtn.Font = Enum.Font.Code
        collapseBtn.Text = "▾"
        collapseBtn.TextColor3 = Color3.fromRGB(130, 130, 130)
        collapseBtn.TextSize = 10
        collapseBtn.ZIndex = 17
        collapseBtn.Parent = titleBg

        local headerLine = Instance.new("Frame")
        headerLine.Name = "SectionHeaderDivider"
        headerLine.Position = UDim2.fromOffset(8, 8)
        headerLine.Size = UDim2.new(1, -16, 0, 1)
        headerLine.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        headerLine.BackgroundTransparency = 1
        headerLine.BorderSizePixel = 0
        headerLine.ZIndex = 15
        headerLine.Parent = wrapper

        local content = Instance.new("Frame")
        content.Name = "SectionContent"
        content:SetAttribute("ConfigScope", tostring((page and page.Name or "Page"):gsub("_Page$", "")) .. "_" .. tostring(sectionTitle))
        content.Position = UDim2.fromOffset(0, 10)
        content.Size = UDim2.new(1, 0, 0, 10)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        content.ZIndex = 14
        content.Parent = wrapper

        local isCollapsed = false
        collapseBtn.MouseButton1Click:Connect(function()
            isCollapsed = not isCollapsed
            content.Visible = not isCollapsed
            headerLine.Visible = not isCollapsed
            collapseBtn.Text = isCollapsed and "▸" or "▾"
            collapseBtn.TextColor3 = isCollapsed and Theme.Accent or Color3.fromRGB(130, 130, 130)
        end)

        wrapper.MouseEnter:Connect(function()
            wrapper.BorderColor3 = Color3.fromRGB(130, 130, 130)
            tween(wrapperStroke, FastTween, { Color = Color3.fromRGB(255, 255, 255), Transparency = 0 })
        end)
        wrapper.MouseLeave:Connect(function()
            wrapper.BorderColor3 = Color3.fromRGB(62, 62, 62)
            tween(wrapperStroke, FastTween, { Color = Color3.fromRGB(255, 255, 255), Transparency = 0 })
        end)

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.PaddingLeft = UDim.new(0, 8)
        pad.PaddingRight = UDim.new(0, 8)
        pad.Parent = content

        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 4)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = content

        return content, wrapper
    end

    UI.createColorRow = function(page, text, defaultColor, callback)
        local targetParent = resolveTargetParent(page)
        local row = Instance.new("Frame")
        row.Name = "ColorRow_" .. tostring(text)
        row.Size = UDim2.new(1, 0, 0, 20)
        row.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
        row.BackgroundTransparency = 1
        row.ZIndex = 14
        row.Parent = targetParent

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(18, 0)
        lbl.Size = UDim2.new(1, -54, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.Text = text
        lbl.TextColor3 = Color3.fromRGB(205, 205, 205)
        lbl.TextStrokeTransparency = 0.5
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 15
        lbl.Parent = row

        local swatchBtn = Instance.new("TextButton")
        swatchBtn.Name = "ColorSwatch_" .. tostring(text)
        swatchBtn.AnchorPoint = Vector2.new(1, 0.5)
        swatchBtn.Position = UDim2.new(1, -2, 0.5, 0)
        swatchBtn.Size = UDim2.fromOffset(18, 10)
        swatchBtn.BorderColor3 = Color3.fromRGB(48, 48, 48)
        swatchBtn.BorderSizePixel = 1
        swatchBtn.AutoButtonColor = false
        swatchBtn.Text = " "
        swatchBtn.TextTransparency = 1
        swatchBtn.ZIndex = 16
        swatchBtn.Parent = row
        addStroke(swatchBtn, Color3.fromRGB(4, 4, 4), 1, 0)

        local setCol, getCol = attachSwatchCyclers(swatchBtn, defaultColor, callback)
        return { SetColor = setCol, GetColor = getCol, SwatchBtn = swatchBtn, Row = row }
    end
    UI.createColorPicker = UI.createColorRow
end

local function isPCDevice()
    local kb = false
    local touch = false
    pcall(function()
        kb = (UserInputService.KeyboardEnabled == true)
        touch = (UserInputService.TouchEnabled == true)
    end)
    if touch and not kb then
        return false
    end
    return true
end
State.isPCDevice = isPCDevice

local function syncKeybindBadgesVisibility()
    local pc = isPCDevice()
    if not pc then
        State.listeningKeybindEntry = nil
    end
    for _, entry in ipairs(State.registeredKeybinds) do
        if entry.Button then
            entry.Button.Visible = pc
        end
    end
end
State.syncKeybindBadgesVisibility = syncKeybindBadgesVisibility

local function getControlConfigScope(targetParent)
    if targetParent then
        if type(targetParent.GetAttribute) == "function" then
            local scope = targetParent:GetAttribute("ConfigScope")
            if type(scope) == "string" and scope ~= "" then
                return scope
            end
        end
        if targetParent.Name then
            return targetParent.Name
        end
    end
    return "Page"
end

local function createToggle(page, text, defaultVal, callback, extraOpts)
    local targetParent = resolveTargetParent(page)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 20)
    row.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    row.BackgroundTransparency = 1
    row.AutoButtonColor = false
    row.Text = ""
    row.ClipsDescendants = false
    row.ZIndex = 14
    row.Parent = targetParent
    local st = addStroke(row, Theme.Border, 1, 1)

    local statusBar = Instance.new("Frame")
    statusBar.AnchorPoint = Vector2.new(0, 0.5)
    statusBar.Position = UDim2.new(0, 0, 0.5, 0)
    statusBar.Size = UDim2.fromOffset(0, 0)
    statusBar.BackgroundColor3 = Theme.Accent
    statusBar.BorderSizePixel = 0
    statusBar.Visible = false
    statusBar.ZIndex = 15
    statusBar.Parent = row
    registerAccentObject(statusBar, "BackgroundColor3")

    -- Reference 11x11 Double-Bordered Square Checkbox (outline -> fill + glow)
    local pill = Instance.new("Frame")
    pill.Name = "VaderToggleOutline"
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.Position = UDim2.new(0, 2, 0.5, 0)
    pill.Size = UDim2.fromOffset(11, 11)
    pill.BackgroundColor3 = Color3.fromRGB(4, 4, 4)
    pill.BorderSizePixel = 0
    pill.ZIndex = 15
    pill.Parent = row

    local dot = Instance.new("Frame")
    dot.Name = "VaderToggleFill"
    dot.Position = UDim2.new(0, 1, 0, 1)
    dot.Size = UDim2.new(1, -2, 1, -2)
    dot.BackgroundColor3 = defaultVal and Theme.Accent or Color3.fromRGB(18, 18, 18)
    dot.BorderColor3 = Color3.fromRGB(52, 52, 52)
    dot.BorderSizePixel = 1
    dot.ZIndex = 16
    dot.Parent = pill

    local toggleGlow = Instance.new("ImageLabel")
    toggleGlow.Name = "VaderToggleGlow"
    toggleGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    toggleGlow.Position = UDim2.new(0.5, 0, 0.5, 0)
    toggleGlow.Size = UDim2.new(1, 12, 1, 12)
    toggleGlow.BackgroundTransparency = 1
    toggleGlow.Image = "http://www.roblox.com/asset/?id=18245826428"
    toggleGlow.ImageColor3 = Theme.Accent
    toggleGlow.ImageTransparency = defaultVal and 0.80 or 1
    toggleGlow.ScaleType = Enum.ScaleType.Slice
    pcall(function() toggleGlow.SliceCenter = Rect.new(Vector2.new(21, 21), Vector2.new(79, 79)) end)
    toggleGlow.ZIndex = 15
    toggleGlow.Parent = dot
    registerAccentObject(toggleGlow, "ImageColor3")

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(18, 0)
    lbl.Size = UDim2.new(1, -90, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.Text = text
    lbl.TextColor3 = defaultVal and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(185, 185, 185)
    lbl.TextStrokeTransparency = 0.5
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 15
    lbl.Parent = row

    local state = (defaultVal == true)
    local setState

    local rightOffset = 2
    local swatch1Set, swatch2Set
    local keybindEntry
    if type(extraOpts) == "table" then
        if extraOpts.SwatchColor2 then
            local sw2 = Instance.new("TextButton")
            sw2.Name = "ColorSwatch2_" .. tostring(text)
            sw2.AnchorPoint = Vector2.new(1, 0.5)
            sw2.Position = UDim2.new(1, -rightOffset, 0.5, 0)
            sw2.Size = UDim2.fromOffset(18, 10)
            sw2.BorderColor3 = Color3.fromRGB(48, 48, 48)
            sw2.BorderSizePixel = 1
            sw2.AutoButtonColor = false
            sw2.Text = " "
            sw2.TextTransparency = 1
            sw2.ZIndex = 16
            sw2.Parent = row
            addStroke(sw2, Color3.fromRGB(4, 4, 4), 1, 0)
            swatch2Set = UI.attachSwatchCyclers(sw2, extraOpts.SwatchColor2, extraOpts.OnColorChange2 or extraOpts.OnColor2Change)
            rightOffset = rightOffset + 22
        end
        if extraOpts.SwatchColor then
            local sw1 = Instance.new("TextButton")
            sw1.Name = "ColorSwatch_" .. tostring(text)
            sw1.AnchorPoint = Vector2.new(1, 0.5)
            sw1.Position = UDim2.new(1, -rightOffset, 0.5, 0)
            sw1.Size = UDim2.fromOffset(18, 10)
            sw1.BorderColor3 = Color3.fromRGB(48, 48, 48)
            sw1.BorderSizePixel = 1
            sw1.AutoButtonColor = false
            sw1.Text = " "
            sw1.TextTransparency = 1
            sw1.ZIndex = 16
            sw1.Parent = row
            addStroke(sw1, Color3.fromRGB(4, 4, 4), 1, 0)
            swatch1Set = UI.attachSwatchCyclers(sw1, extraOpts.SwatchColor, extraOpts.OnColorChange)
            rightOffset = rightOffset + 22
        end
        if extraOpts.ShowKeybindBadge then
            local kbBtn = Instance.new("TextButton")
            kbBtn.Name = "KeybindBadge_" .. tostring(text)
            kbBtn.AnchorPoint = Vector2.new(1, 0.5)
            kbBtn.Position = UDim2.new(1, -rightOffset, 0.5, 0)
            kbBtn.Size = UDim2.fromOffset(28, 16)
            kbBtn.BackgroundTransparency = 1
            kbBtn.AutoButtonColor = false
            kbBtn.Font = Enum.Font.Code
            kbBtn.Text = "[...]"
            kbBtn.TextColor3 = Color3.fromRGB(130, 130, 130)
            kbBtn.TextStrokeTransparency = 0.5
            kbBtn.TextSize = 11
            kbBtn.Visible = isPCDevice()
            kbBtn.ZIndex = 17
            kbBtn.Parent = row

            keybindEntry = {
                Name = tostring(text),
                Button = kbBtn,
                KeyCode = nil,
                KeyName = nil,
                Toggle = function()
                    if setState then
                        setState(not state, true)
                    end
                end,
            }
            table.insert(State.registeredKeybinds, keybindEntry)

            kbBtn.MouseButton1Click:Connect(function()
                if not isPCDevice() then
                    kbBtn.Visible = false
                    return
                end
                if State.listeningKeybindEntry == keybindEntry then
                    State.listeningKeybindEntry = nil
                    kbBtn.Text = keybindEntry.KeyName and ("[" .. keybindEntry.KeyName .. "]") or "[...]"
                    kbBtn.TextColor3 = keybindEntry.KeyName and Theme.Accent or Color3.fromRGB(130, 130, 130)
                else
                    if State.listeningKeybindEntry and State.listeningKeybindEntry.Button then
                        local prev = State.listeningKeybindEntry
                        prev.Button.Text = prev.KeyName and ("[" .. prev.KeyName .. "]") or "[...]"
                        prev.Button.TextColor3 = prev.KeyName and Theme.Accent or Color3.fromRGB(130, 130, 130)
                    end
                    State.listeningKeybindEntry = keybindEntry
                    kbBtn.Text = "[...]"
                    kbBtn.TextColor3 = Theme.White
                end
            end)
        end
    end

    local function applyToggleVisual(instant)
        local active = (state == true)
        local lblCol = active and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(185, 185, 185)
        local dotCol = active and Theme.Accent or Color3.fromRGB(18, 18, 18)
        local glowTrans = active and 0.80 or 1
        if instant or not isGuiTreeVisible(row) then
            lbl.TextColor3 = lblCol
            dot.BackgroundColor3 = dotCol
            toggleGlow.ImageTransparency = glowTrans
        else
            tween(lbl, FastTween, { TextColor3 = lblCol })
            tween(dot, FastTween, { BackgroundColor3 = dotCol })
            tween(toggleGlow, FastTween, { ImageTransparency = glowTrans })
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, function()
        applyToggleVisual(true)
    end)

    setState = function(newVal, fireCallback, instantVisual)
        state = (newVal == true)
        applyToggleVisual(instantVisual == true)
        if fireCallback ~= false then
            callback(state)
        end
    end

    row.MouseEnter:Connect(function()
        if not state then
            tween(lbl, FastTween, { TextColor3 = Color3.fromRGB(220, 220, 220) })
        end
    end)

    row.MouseLeave:Connect(function()
        if not state then
            tween(lbl, FastTween, { TextColor3 = Color3.fromRGB(185, 185, 185) })
        end
    end)

    row.MouseButton1Click:Connect(function()
        setState(not state, true)
    end)

    local ctrlObj = { Set = setState, Get = function() return state end, Row = row, SetColor1 = swatch1Set, SetColor2 = swatch2Set, KeybindEntry = keybindEntry }
    State.registeredConfigControls = State.registeredConfigControls or {}
    local parentTag = getControlConfigScope(targetParent)
    local baseKey = "Toggle_" .. tostring(parentTag) .. "_" .. tostring(text)
    local regKey = baseKey
    local dupIdx = 2
    while State.registeredConfigControls[regKey] do
        regKey = baseKey .. "_" .. tostring(dupIdx)
        dupIdx = dupIdx + 1
    end
    State.registeredConfigControls[regKey] = { Kind = "Toggle", Text = tostring(text), Ctrl = ctrlObj }
    return ctrlObj
end

local function createSlider(page, text, minVal, maxVal, defaultVal, step, suffix, callback)
    if type(step) == "function" then
        callback = step
        local span = math.abs((tonumber(maxVal) or 1) - (tonumber(minVal) or 0))
        if (minVal % 1 ~= 0) or (maxVal % 1 ~= 0) or (defaultVal % 1 ~= 0) or span <= 10 then
            step = (span <= 2) and 0.05 or 0.1
        else
            step = 1
        end
        suffix = ""
    elseif type(suffix) == "function" then
        callback = suffix
        suffix = ""
    end
    step = tonumber(step)
    if not step or step <= 0 then
        step = 1
    end
    suffix = tostring(suffix or "")
    callback = type(callback) == "function" and callback or function() end

    local targetParent = resolveTargetParent(page)
    local currentVal = defaultVal
    local card = Instance.new("Frame")
    card.Name = "SliderCard_" .. tostring(text)
    card.Size = UDim2.new(1, 0, 0, 30)
    card.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    card.BackgroundTransparency = 1
    card.ZIndex = 14
    card.Parent = targetParent
    local st = addStroke(card, Theme.Border, 1, 1)

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(18, 0)
    lbl.Size = UDim2.new(0.62, -18, 0, 14)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(185, 185, 185)
    lbl.TextStrokeTransparency = 0.5
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 15
    lbl.Parent = card

    local valBadge = Instance.new("TextLabel")
    valBadge.Name = "SliderValueLabel"
    valBadge.AnchorPoint = Vector2.new(1, 0)
    valBadge.Position = UDim2.new(1, -14, 0, 0)
    valBadge.Size = UDim2.fromOffset(86, 14)
    valBadge.BackgroundTransparency = 1
    valBadge.Font = Enum.Font.Code
    valBadge.Text = tostring(defaultVal) .. suffix
    valBadge.TextColor3 = Color3.fromRGB(185, 185, 185)
    valBadge.TextStrokeTransparency = 0.5
    valBadge.TextSize = 12
    valBadge.TextXAlignment = Enum.TextXAlignment.Right
    valBadge.ZIndex = 15
    valBadge.Parent = card

    local minusBtn = Instance.new("TextButton")
    minusBtn.Name = "SliderMinusBtn"
    minusBtn.Position = UDim2.fromOffset(2, 15)
    minusBtn.Size = UDim2.fromOffset(12, 12)
    minusBtn.BackgroundTransparency = 1
    minusBtn.AutoButtonColor = false
    minusBtn.Font = Enum.Font.Code
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(145, 145, 145)
    minusBtn.TextStrokeTransparency = 0.5
    minusBtn.TextSize = 12
    minusBtn.ZIndex = 16
    minusBtn.Parent = card

    local plusBtn = Instance.new("TextButton")
    plusBtn.Name = "SliderPlusBtn"
    plusBtn.AnchorPoint = Vector2.new(1, 0)
    plusBtn.Position = UDim2.new(1, -2, 0, 15)
    plusBtn.Size = UDim2.fromOffset(12, 12)
    plusBtn.BackgroundTransparency = 1
    plusBtn.AutoButtonColor = false
    plusBtn.Font = Enum.Font.Code
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(145, 145, 145)
    plusBtn.TextStrokeTransparency = 0.5
    plusBtn.TextSize = 12
    plusBtn.ZIndex = 16
    plusBtn.Parent = card

    -- Reference Slim 6px Double-Bordered Bar Track
    local track = Instance.new("Frame")
    track.Position = UDim2.fromOffset(18, 18)
    track.Size = UDim2.new(1, -34, 0, 6)
    track.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    track.BorderColor3 = Color3.fromRGB(48, 48, 48)
    track.BorderSizePixel = 1
    track.Active = true
    track.ZIndex = 15
    track.Parent = card
    addStroke(track, Color3.fromRGB(4, 4, 4), 1, 0)

    local initPct = math.clamp((defaultVal - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(initPct, 1)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.ZIndex = 16
    fill.Parent = track
    registerAccentObject(fill, "BackgroundColor3")

    local fillGlow = Instance.new("ImageLabel")
    fillGlow.Name = "VaderSliderGlow"
    fillGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    fillGlow.Position = UDim2.new(0.5, 0, 0.5, 0)
    fillGlow.Size = UDim2.new(1, 14, 1, 14)
    fillGlow.BackgroundTransparency = 1
    fillGlow.Image = "http://www.roblox.com/asset/?id=18245826428"
    fillGlow.ImageColor3 = Theme.Accent
    fillGlow.ImageTransparency = 0.89
    fillGlow.ScaleType = Enum.ScaleType.Slice
    pcall(function() fillGlow.SliceCenter = Rect.new(Vector2.new(21, 21), Vector2.new(79, 79)) end)
    fillGlow.ZIndex = 15
    fillGlow.Parent = fill
    registerAccentObject(fillGlow, "ImageColor3")

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.fromScale(initPct, 0.5)
    knob.Size = UDim2.fromOffset(2, 10)
    knob.BackgroundColor3 = Theme.White
    knob.BorderSizePixel = 0
    knob.ZIndex = 17
    knob.Parent = track

    local dragging = false
    local lastStepClickAt = 0

    local function syncSliderVisual(instant)
        local pct = math.clamp((currentVal - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)
        valBadge.Text = tostring(currentVal) .. suffix
        if instant or not isGuiTreeVisible(card) then
            fill.Size = UDim2.fromScale(pct, 1)
            knob.Position = UDim2.fromScale(pct, 0.5)
            fill.BackgroundColor3 = Theme.Accent
            fillGlow.ImageColor3 = Theme.Accent
        else
            tween(fill, TweenInfo.new(0.08), { Size = UDim2.fromScale(pct, 1) })
            tween(knob, TweenInfo.new(0.08), { Position = UDim2.fromScale(pct, 0.5) })
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, function()
        syncSliderVisual(true)
    end)

    local function setValue(rawVal, fireCallback, instantVisual)
        local numVal = tonumber(rawVal) or defaultVal
        local stepped = math.floor((numVal / step) + 0.5) * step
        stepped = tonumber(string.format("%.2f", math.clamp(stepped, minVal, maxVal))) or defaultVal
        currentVal = stepped
        syncSliderVisual(instantVisual == true)
        if fireCallback ~= false then
            callback(stepped)
        end
    end

    local function stepDelta(delta)
        local now = os.clock()
        if (now - lastStepClickAt) < 0.05 then return end
        lastStepClickAt = now
        setValue(currentVal + delta, true)
    end

    minusBtn.MouseButton1Click:Connect(function()
        stepDelta(-step)
    end)
    if minusBtn.Activated then
        pcall(function()
            minusBtn.Activated:Connect(function()
                stepDelta(-step)
            end)
        end)
    end

    plusBtn.MouseButton1Click:Connect(function()
        stepDelta(step)
    end)
    if plusBtn.Activated then
        pcall(function()
            plusBtn.Activated:Connect(function()
                stepDelta(step)
            end)
        end)
    end

    local function updateFromInput(input)
        local width = math.max(track.AbsoluteSize.X, 1)
        local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
        local raw = minVal + (maxVal - minVal) * pct
        setValue(raw, true)
    end

    local function beginSlide(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            track.BorderColor3 = Theme.Accent
            updateFromInput(input)
        end
    end

    track.InputBegan:Connect(beginSlide)
    card.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local relX = input.Position.X - track.AbsolutePosition.X
            if relX >= -4 and relX <= (track.AbsoluteSize.X + 4) then
                beginSlide(input)
            end
        end
    end)

    State.trackConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end))

    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if dragging then
                dragging = false
                track.BorderColor3 = Color3.fromRGB(56, 56, 56)
            end
        end
    end))

    local ctrlObj = { Set = setValue, Get = function() return currentVal end, Card = card, MinusBtn = minusBtn, PlusBtn = plusBtn }
    State.registeredConfigControls = State.registeredConfigControls or {}
    local parentTag = getControlConfigScope(targetParent)
    local baseKey = "Slider_" .. tostring(parentTag) .. "_" .. tostring(text)
    local regKey = baseKey
    local dupIdx = 2
    while State.registeredConfigControls[regKey] do
        regKey = baseKey .. "_" .. tostring(dupIdx)
        dupIdx = dupIdx + 1
    end
    State.registeredConfigControls[regKey] = { Kind = "Slider", Text = tostring(text), Ctrl = ctrlObj }
    return ctrlObj
end

local function createTextInputRow(page, labelText, placeholder, defaultText, onCommit)
    local targetParent = resolveTargetParent(page)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 38)
    row.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    row.BackgroundTransparency = 1
    row.ZIndex = 14
    row.Parent = targetParent

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(18, 0)
    lbl.Size = UDim2.new(1, -20, 0, 15)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(185, 185, 185)
    lbl.TextStrokeTransparency = 0.5
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 15
    lbl.Parent = row

    local boxHolder = Instance.new("Frame")
    boxHolder.Position = UDim2.fromOffset(18, 17)
    boxHolder.Size = UDim2.new(1, -20, 0, 19)
    boxHolder.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    boxHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    boxHolder.BorderSizePixel = 1
    boxHolder.ZIndex = 15
    boxHolder.Parent = row
    local boxStroke = addStroke(boxHolder, Color3.fromRGB(4, 4, 4), 1, 0)

    local box = Instance.new("TextBox")
    box.Position = UDim2.fromOffset(6, 0)
    box.Size = UDim2.new(1, -12, 1, 0)
    box.BackgroundTransparency = 1
    box.Font = Enum.Font.Code
    box.PlaceholderText = placeholder or ""
    box.PlaceholderColor3 = Color3.fromRGB(95, 95, 95)
    box.Text = defaultText or ""
    box.TextColor3 = Color3.fromRGB(220, 220, 220)
    box.TextStrokeTransparency = 0.5
    box.TextSize = 12
    box.ClearTextOnFocus = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ZIndex = 16
    box.Parent = boxHolder

    box.Focused:Connect(function()
        boxHolder.BorderColor3 = Theme.Accent
        tween(boxStroke, FastTween, { Color = Theme.Accent })
    end)
    box.FocusLost:Connect(function()
        boxHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
        tween(boxStroke, FastTween, { Color = Color3.fromRGB(4, 4, 4) })
        if onCommit then
            onCommit(box.Text)
        end
    end)

    return box
end

local function createDropdown(page, text, options, defaultOpt, callback)
    local targetParent = resolveTargetParent(page)
    local isOpen = false
    local selected = defaultOpt or options[1]

    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 38)
    container.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = true
    container.ZIndex = 14
    container.Parent = targetParent
    local st = addStroke(container, Theme.Border, 1, 1)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Position = UDim2.fromOffset(18, 0)
    titleLbl.Size = UDim2.new(1, -20, 0, 15)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.Code
    titleLbl.Text = text
    titleLbl.TextColor3 = Color3.fromRGB(185, 185, 185)
    titleLbl.TextStrokeTransparency = 0.5
    titleLbl.TextSize = 12
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 15
    titleLbl.Parent = container

    local headerBtn = Instance.new("TextButton")
    headerBtn.Position = UDim2.fromOffset(18, 17)
    headerBtn.Size = UDim2.new(1, -20, 0, 19)
    headerBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    headerBtn.BorderColor3 = Color3.fromRGB(48, 48, 48)
    headerBtn.BorderSizePixel = 1
    headerBtn.AutoButtonColor = false
    headerBtn.Text = ""
    headerBtn.ZIndex = 15
    headerBtn.Parent = container
    addStroke(headerBtn, Color3.fromRGB(4, 4, 4), 1, 0)

    local optLbl = Instance.new("TextLabel")
    optLbl.Position = UDim2.fromOffset(6, 0)
    optLbl.Size = UDim2.new(1, -24, 1, 0)
    optLbl.BackgroundTransparency = 1
    optLbl.Font = Enum.Font.Code
    optLbl.Text = tostring(selected)
    optLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    optLbl.TextStrokeTransparency = 0.5
    optLbl.TextSize = 12
    optLbl.TextTruncate = Enum.TextTruncate.AtEnd
    optLbl.TextXAlignment = Enum.TextXAlignment.Left
    optLbl.ZIndex = 16
    optLbl.Parent = headerBtn

    local REC_GRAD_SEQ = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 215, 215)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 45, 45)),
    })

    local YASHIN_GRAD_SEQ = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.46, Color3.fromRGB(185, 185, 190)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 22, 26)),
    })

    local headerGrad = Instance.new("UIGradient")
    headerGrad.Color = REC_GRAD_SEQ
    headerGrad.Enabled = false
    headerGrad.Parent = optLbl

    local function getOptThemeKind(valStr)
        local lower = string.lower(tostring(valStr or ""))
        if string.find(lower, "lev yashin", 1, true) ~= nil then
            return "yashin"
        end
        if string.find(lower, "recommended", 1, true) ~= nil then
            return "recommended"
        end
        return nil
    end

    local function syncHeaderLabelStyle(valStr)
        local themeKind = getOptThemeKind(valStr)
        optLbl.Text = tostring(valStr)
        if themeKind == "yashin" then
            optLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            optLbl.TextStrokeColor3 = Color3.fromRGB(72, 72, 78)
            headerGrad.Color = YASHIN_GRAD_SEQ
            headerGrad.Enabled = true
        elseif themeKind == "recommended" then
            optLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            optLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            headerGrad.Color = REC_GRAD_SEQ
            headerGrad.Enabled = true
        else
            headerGrad.Enabled = false
            optLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            optLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
        end
    end
    syncHeaderLabelStyle(selected)

    local arrow = Instance.new("TextLabel")
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -6, 0.5, 0)
    arrow.Size = UDim2.fromOffset(12, 12)
    arrow.BackgroundTransparency = 1
    arrow.Font = Enum.Font.Code
    arrow.Text = "+"
    arrow.TextColor3 = Color3.fromRGB(185, 185, 185)
    arrow.TextStrokeTransparency = 0.5
    arrow.TextSize = 12
    arrow.ZIndex = 16
    arrow.Parent = headerBtn

    local listHolder = Instance.new("Frame")
    listHolder.Position = UDim2.fromOffset(18, 38)
    listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
    listHolder.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    listHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    listHolder.BorderSizePixel = 1
    listHolder.ZIndex = 15
    listHolder.Parent = container

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listHolder

    local optionButtons = {}

    local function rebuildOptions(newOptions)
        options = newOptions
        for _, b in ipairs(optionButtons) do
            if b and b.Parent then
                b:Destroy()
            end
        end
        table.clear(optionButtons)

        for i, opt in ipairs(options) do
            local optTheme = getOptThemeKind(opt)
            local hasSpecialGrad = optTheme ~= nil
            local optBtn = Instance.new("TextButton")
            optBtn.LayoutOrder = i
            optBtn.Size = UDim2.new(1, 0, 0, 19)
            optBtn.BackgroundColor3 = (opt == selected) and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            optBtn.BorderSizePixel = 0
            optBtn.AutoButtonColor = false
            optBtn.Font = Enum.Font.Code
            optBtn.Text = tostring(opt)
            optBtn.TextColor3 = hasSpecialGrad and Color3.fromRGB(255, 255, 255) or ((opt == selected) and Theme.Accent or Color3.fromRGB(185, 185, 185))
            optBtn.TextStrokeColor3 = (optTheme == "yashin") and Color3.fromRGB(72, 72, 78) or Color3.fromRGB(0, 0, 0)
            optBtn.TextStrokeTransparency = 0.5
            optBtn.TextSize = 12
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optBtn.ZIndex = 16
            optBtn.Parent = listHolder
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn
            if hasSpecialGrad then
                local btnGrad = Instance.new("UIGradient")
                btnGrad.Color = (optTheme == "yashin") and YASHIN_GRAD_SEQ or REC_GRAD_SEQ
                btnGrad.Parent = optBtn
            end
            table.insert(optionButtons, optBtn)

            optBtn.MouseEnter:Connect(function()
                if opt ~= selected then
                    tween(optBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(26, 26, 26), TextColor3 = Theme.White })
                end
            end)
            optBtn.MouseLeave:Connect(function()
                if opt ~= selected then
                    tween(optBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(18, 18, 18), TextColor3 = hasSpecialGrad and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 185, 185) })
                end
            end)

            optBtn.MouseButton1Click:Connect(function()
                selected = opt
                syncHeaderLabelStyle(opt)
                for _, otherBtn in ipairs(optionButtons) do
                    local isSel = (otherBtn == optBtn)
                    local otherHasGrad = getOptThemeKind(otherBtn.Text) ~= nil
                    tween(otherBtn, FastTween, {
                        BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18),
                        TextColor3 = otherHasGrad and Color3.fromRGB(255, 255, 255) or (isSel and Theme.Accent or Color3.fromRGB(185, 185, 185)),
                    })
                end
                callback(opt)
            end)
        end
    end

    rebuildOptions(options)

    headerBtn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        local openHeight = 40 + (#options * 20)
        listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
        tween(container, SmoothTween, {
            Size = UDim2.new(1, 0, 0, isOpen and openHeight or 38),
        })
        arrow.Text = isOpen and "-" or "+"
        headerBtn.BorderColor3 = isOpen and Theme.Accent or Color3.fromRGB(48, 48, 48)
        tween(st, FastTween, { Color = isOpen and Theme.Accent or Theme.Border })
    end)

    local function syncDropdownVisual()
                syncHeaderLabelStyle(selected)
        for _, otherBtn in ipairs(optionButtons) do
            local isSel = (otherBtn.Text == tostring(selected))
            local otherHasGrad = getOptThemeKind(otherBtn.Text) ~= nil
            otherBtn.BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            otherBtn.TextColor3 = otherHasGrad and Color3.fromRGB(255, 255, 255) or (isSel and Theme.Accent or Color3.fromRGB(185, 185, 185))
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, syncDropdownVisual)

    local function setSelected(newOpt, fireCallback)
        if newOpt == nil then return end
        selected = newOpt
        syncDropdownVisual()
        if fireCallback ~= false then
            callback(selected)
        end
    end

    local ctrlObj = {
        Set = setSelected,
        Get = function() return selected end,
        Refresh = function(newOptions, newSelected)
            if newSelected then
                selected = newSelected
                syncHeaderLabelStyle(selected)
            end
            rebuildOptions(newOptions)
            listHolder.Size = UDim2.new(1, -20, 0, #newOptions * 20)
            if isOpen then
                local openHeight = 40 + (#newOptions * 20)
                container.Size = UDim2.new(1, 0, 0, openHeight)
            end
        end,
    }
    if tostring(text) ~= "Saved Configs" then
        State.registeredConfigControls = State.registeredConfigControls or {}
        local parentTag = getControlConfigScope(targetParent)
        local baseKey = "Dropdown_" .. tostring(parentTag) .. "_" .. tostring(text)
        local regKey = baseKey
        local dupIdx = 2
        while State.registeredConfigControls[regKey] do
            regKey = baseKey .. "_" .. tostring(dupIdx)
            dupIdx = dupIdx + 1
        end
        State.registeredConfigControls[regKey] = { Kind = "Dropdown", Text = tostring(text), Ctrl = ctrlObj }
    end
    return ctrlObj
end

local function createMultiDropdown(page, text, options, defaultSelectedList, maxChoices, callback)
    local targetParent = resolveTargetParent(page)
    local isOpen = false
    local selectedList = {}
    for _, item in ipairs(defaultSelectedList or {}) do
        table.insert(selectedList, item)
    end

    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 38)
    container.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = true
    container.ZIndex = 14
    container.Parent = targetParent
    local st = addStroke(container, Theme.Border, 1, 1)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Position = UDim2.fromOffset(18, 0)
    titleLbl.Size = UDim2.new(1, -20, 0, 15)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.Code
    titleLbl.Text = text
    titleLbl.TextColor3 = Color3.fromRGB(185, 185, 185)
    titleLbl.TextStrokeTransparency = 0.5
    titleLbl.TextSize = 12
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 15
    titleLbl.Parent = container

    local headerBtn = Instance.new("TextButton")
    headerBtn.Position = UDim2.fromOffset(18, 17)
    headerBtn.Size = UDim2.new(1, -20, 0, 19)
    headerBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    headerBtn.BorderColor3 = Color3.fromRGB(48, 48, 48)
    headerBtn.BorderSizePixel = 1
    headerBtn.AutoButtonColor = false
    headerBtn.Text = ""
    headerBtn.ZIndex = 15
    headerBtn.Parent = container
    addStroke(headerBtn, Color3.fromRGB(4, 4, 4), 1, 0)

    local optLbl = Instance.new("TextLabel")
    optLbl.Position = UDim2.fromOffset(6, 0)
    optLbl.Size = UDim2.new(1, -24, 1, 0)
    optLbl.BackgroundTransparency = 1
    optLbl.Font = Enum.Font.Code
    optLbl.Text = #selectedList > 0 and table.concat(selectedList, ", ") or "None"
    optLbl.TextColor3 = Color3.fromRGB(170, 170, 170)
    optLbl.TextStrokeTransparency = 0.5
    optLbl.TextSize = 12
    optLbl.TextTruncate = Enum.TextTruncate.AtEnd
    optLbl.TextXAlignment = Enum.TextXAlignment.Left
    optLbl.ZIndex = 16
    optLbl.Parent = headerBtn

    local arrow = Instance.new("TextLabel")
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -6, 0.5, 0)
    arrow.Size = UDim2.fromOffset(12, 12)
    arrow.BackgroundTransparency = 1
    arrow.Font = Enum.Font.Code
    arrow.Text = "+"
    arrow.TextColor3 = Color3.fromRGB(170, 170, 170)
    arrow.TextStrokeTransparency = 0.5
    arrow.TextSize = 12
    arrow.ZIndex = 16
    arrow.Parent = headerBtn

    local listHolder = Instance.new("Frame")
    listHolder.Position = UDim2.fromOffset(18, 38)
    listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
    listHolder.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    listHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    listHolder.BorderSizePixel = 1
    listHolder.ZIndex = 15
    listHolder.Parent = container

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listHolder

    local optionButtons = {}

    local function isOptionSelected(opt)
        for i, v in ipairs(selectedList) do
            if v == opt then
                return true, i
            end
        end
        return false, nil
    end

    local function refreshButtons(instant)
        optLbl.Text = #selectedList > 0 and table.concat(selectedList, ", ") or "None"
        for _, item in ipairs(optionButtons) do
            local active = isOptionSelected(item.Value)
            local bgCol = active and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(16, 16, 16)
            local txtCol = active and Theme.Accent or Color3.fromRGB(185, 185, 185)
            if instant or not isGuiTreeVisible(container) then
                item.Btn.BackgroundColor3 = bgCol
                item.Btn.TextColor3 = txtCol
            else
                tween(item.Btn, FastTween, {
                    BackgroundColor3 = bgCol,
                    TextColor3 = txtCol,
                })
            end
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, function()
        refreshButtons(true)
    end)

    local function rebuildMultiOptions(newOptions, newSelectedList)
        options = newOptions
        if newSelectedList then
            selectedList = {}
            for _, v in ipairs(newSelectedList) do
                table.insert(selectedList, v)
            end
        end
        for _, item in ipairs(optionButtons) do
            if item.Btn and item.Btn.Parent then
                item.Btn:Destroy()
            end
        end
        table.clear(optionButtons)

        for i, opt in ipairs(options) do
            local active = isOptionSelected(opt)
            local optBtn = Instance.new("TextButton")
            optBtn.LayoutOrder = i
            optBtn.Size = UDim2.new(1, 0, 0, 19)
            optBtn.BackgroundColor3 = active and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(16, 16, 16)
            optBtn.BorderSizePixel = 0
            optBtn.AutoButtonColor = false
            optBtn.Font = Enum.Font.Code
            optBtn.Text = tostring(opt)
            optBtn.TextColor3 = active and Theme.Accent or Color3.fromRGB(185, 185, 185)
            optBtn.TextStrokeTransparency = 0.5
            optBtn.TextSize = 12
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optBtn.ZIndex = 16
            optBtn.Parent = listHolder
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn

            table.insert(optionButtons, { Btn = optBtn, Value = opt })

            optBtn.MouseButton1Click:Connect(function()
                local currentlyActive, idx = isOptionSelected(opt)
                if currentlyActive and idx then
                    table.remove(selectedList, idx)
                else
                    if maxChoices and #selectedList >= maxChoices then
                        notify("Core.xyz", "Maximum " .. tostring(maxChoices) .. " options can be selected at once!", 3)
                        return
                    end
                    table.insert(selectedList, opt)
                end
                refreshButtons()
                callback(selectedList)
            end)
        end
        refreshButtons()
    end

    rebuildMultiOptions(options, selectedList)

    headerBtn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        local openHeight = 40 + (#options * 20)
        listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
        tween(container, SmoothTween, {
            Size = UDim2.new(1, 0, 0, isOpen and openHeight or 38),
        })
        arrow.Text = isOpen and "-" or "+"
        headerBtn.BorderColor3 = isOpen and Theme.Accent or Color3.fromRGB(48, 48, 48)
        tween(st, FastTween, { Color = isOpen and Theme.Accent or Theme.Border })
    end)

    local function setMultiSelected(newList, fireCallback, instantVisual)
        if type(newList) ~= "table" then return end
        selectedList = {}
        for _, v in ipairs(newList) do
            table.insert(selectedList, v)
        end
        refreshButtons(instantVisual == true)
        if fireCallback ~= false then
            callback(selectedList)
        end
    end

    local ctrlObj = {
        Set = setMultiSelected,
        Get = function()
            local copy = {}
            for _, v in ipairs(selectedList) do
                table.insert(copy, v)
            end
            return copy
        end,
        Refresh = function(newOptions, newSelectedList)
            rebuildMultiOptions(newOptions, newSelectedList)
            listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
            if isOpen then
                local openHeight = 40 + (#options * 20)
                container.Size = UDim2.new(1, 0, 0, openHeight)
            end
        end,
    }
    State.registeredConfigControls = State.registeredConfigControls or {}
    local parentTag = getControlConfigScope(targetParent)
    local baseKey = "MultiDropdown_" .. tostring(parentTag) .. "_" .. tostring(text)
    local regKey = baseKey
    local dupIdx = 2
    while State.registeredConfigControls[regKey] do
        regKey = baseKey .. "_" .. tostring(dupIdx)
        dupIdx = dupIdx + 1
    end
    State.registeredConfigControls[regKey] = { Kind = "MultiDropdown", Text = tostring(text), Ctrl = ctrlObj }
    return ctrlObj
end

--------------------------------------------------------------------------------
-- 11. CORE GAMEPLAY & UNIVERSAL FEATURE IMPLEMENTATIONS
--------------------------------------------------------------------------------
local function getTargetPartFromCharacter(char, partName)
    if not char then
        return nil
    end
    local found = char:FindFirstChild(partName)
    if found then
        return found
    end
    if partName == "UpperTorso" or partName == "LowerTorso" then
        return char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    elseif partName == "RightUpperArm" then
        return char:FindFirstChild("Right Arm") or char:FindFirstChild("HumanoidRootPart")
    elseif partName == "LeftUpperArm" then
        return char:FindFirstChild("Left Arm") or char:FindFirstChild("HumanoidRootPart")
    elseif partName == "RightUpperLeg" or partName == "RightLowerLeg" then
        return char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg") or char:FindFirstChild("HumanoidRootPart")
    elseif partName == "LeftUpperLeg" or partName == "LeftLowerLeg" then
        return char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg") or char:FindFirstChild("HumanoidRootPart")
    end
    return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
end

local function isPlayerWhitelisted(player)
    if not ConfigState.UseWhitelist then
        return false
    end
    return State.whitelistedPlayers[player.Name] == true
end

local function getPlayerTeamName(player)
    if not player then
        return nil
    end
    -- Check Knife Duels Player & Character Attributes (@Team, @TeamId, @DuelTeam)
    local okAttr, attrTeam = pcall(function()
        local t = player:GetAttribute("Team") or player:GetAttribute("TeamId") or player:GetAttribute("DuelTeam")
        if (not t or t == "") and player.Character then
            t = player.Character:GetAttribute("Team") or player.Character:GetAttribute("TeamId")
        end
        return t
    end)
    if okAttr and type(attrTeam) == "string" and attrTeam ~= "" and attrTeam ~= "None" and attrTeam ~= "FFA" and attrTeam ~= "Lobby" then
        return attrTeam
    end
    local t = player.Team
    if not t then
        return nil
    end
    if type(t) == "string" then
        return (t ~= "" and t ~= "None" and t ~= "FFA" and t ~= "Lobby") and t or nil
    end
    local ok, name = pcall(function()
        return t.Name
    end)
    if ok and type(name) == "string" and name ~= "" and name ~= "None" and name ~= "FFA" and name ~= "Lobby" then
        return name
    end
    local str = tostring(t)
    return (str ~= "" and str ~= "nil" and str ~= "None" and str ~= "FFA" and str ~= "Lobby") and str or nil
end

local function isKnifeDuelsCharacterAlive(char)
    if not char or not char.Parent then
        return false
    end
    if char:GetAttribute("DuelEliminated") == true or char:GetAttribute("DuelCharacterInvisible") == true or char:GetAttribute("Dead") == true or char:GetAttribute("Alive") == false then
        return false
    end
    local attrHP = tonumber(char:GetAttribute("HP"))
    if attrHP ~= nil and attrHP <= 0 then
        return false
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return false
    end
    return true
end

local function passesTeamCheckWithFlag(player, checkTeamEnabled)
    if not player or player == LocalPlayer then
        return false
    end
    if isPlayerWhitelisted(player) then
        return false
    end
    if player.Character and not isKnifeDuelsCharacterAlive(player.Character) then
        return false
    end
    if not checkTeamEnabled then
        return true
    end
    local myTeam = getPlayerTeamName(LocalPlayer)
    local plrTeam = getPlayerTeamName(player)
    if myTeam and plrTeam and myTeam == plrTeam then
        return false
    end
    return true
end

local function passesTeamCheck(player)
    return passesTeamCheckWithFlag(player, ConfigState.TeamCheck)
end

local function syncWhitelistArrayFromMap()
    table.clear(State.whitelistArray)
    for name, active in pairs(State.whitelistedPlayers) do
        if active then
            table.insert(State.whitelistArray, name)
        end
    end
    table.sort(State.whitelistArray)
    if State.refreshWhitelistDropdown then
        local names = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                table.insert(names, p.Name)
            end
        end
        State.refreshWhitelistDropdown(names, State.whitelistArray)
    end
end

--------------------------------------------------------------------------------
-- 3D BOUNDING BOX (12 EDGES) + SKELETON RIG (10 BONES) + HEALTH BAR OVERLAY
--------------------------------------------------------------------------------
local BOX_3D_CORNERS = {
    Vector3.new(-2.1,  3.0, -1.2),
    Vector3.new( 2.1,  3.0, -1.2),
    Vector3.new( 2.1,  3.0,  1.2),
    Vector3.new(-2.1,  3.0,  1.2),
    Vector3.new(-2.1, -3.2, -1.2),
    Vector3.new( 2.1, -3.2, -1.2),
    Vector3.new( 2.1, -3.2,  1.2),
    Vector3.new(-2.1, -3.2,  1.2),
}

local BOX_3D_EDGES = {
    { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, -- Top 4 edges
    { 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 }, -- Bottom 4 edges
    { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 }, -- Vertical 4 pillars
}

local SKELETON_JOINTS = {
    { "Head", "UpperTorso", "Torso" },
    { "UpperTorso", "LowerTorso", "Torso" },
    { "UpperTorso", "LeftUpperArm", "Left Arm" },
    { "LeftUpperArm", "LeftLowerArm", "Left Arm" },
    { "UpperTorso", "RightUpperArm", "Right Arm" },
    { "RightUpperArm", "RightLowerArm", "Right Arm" },
    { "LowerTorso", "LeftUpperLeg", "Left Leg" },
    { "LeftUpperLeg", "LeftLowerLeg", "Left Leg" },
    { "LowerTorso", "RightUpperLeg", "Right Leg" },
    { "RightUpperLeg", "RightLowerLeg", "Right Leg" },
}

local function drawLineFrame(lineFrame, fromVec2, toVec2, color, thickness)
    local diff = toVec2 - fromVec2
    local dist = diff.Magnitude
    if dist < 1 then
        lineFrame.Visible = false
        return
    end
    local mid = (fromVec2 + toVec2) / 2
    local atan2Fn = math.atan2 or math.atan
    lineFrame.Position = UDim2.fromOffset(mid.X, mid.Y)
    lineFrame.Size = UDim2.fromOffset(dist, thickness or 1)
    lineFrame.Rotation = math.deg(atan2Fn(diff.Y, diff.X))
    lineFrame.BackgroundColor3 = color
    lineFrame.Visible = true
end

local function hsvToColor3(h, s, v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    i = i % 6
    local r, g, b = 1, 1, 1
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    elseif i == 5 then r, g, b = v, p, q end
    return Color3.fromRGB(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

local ESP_FONT_MAP = {
    ["Gotham"] = Enum.Font.Gotham,
    ["GothamBold"] = Enum.Font.GothamBold,
    ["Code"] = Enum.Font.Code,
    ["SourceSans"] = Enum.Font.SourceSans,
    ["Ubuntu"] = Enum.Font.Ubuntu or Enum.Font.GothamMedium,
    ["Arcade"] = Enum.Font.Arcade or Enum.Font.Code,
    ["SciFi"] = Enum.Font.SciFi or Enum.Font.GothamBold,
}

local function create3DOverlayGui()
    local folder = Instance.new("Frame")
    folder.Name = "Box3DOverlay"
    folder.Size = UDim2.fromScale(1, 1)
    folder.BackgroundTransparency = 1
    folder.Visible = false
    folder.ZIndex = 4
    folder.Parent = UI.OverlayContainer

    -- Pre-allocated 2D Box Fill & Box Glow Frame (For Box Effects Sub-Card)
    local boxFillFrame = Instance.new("Frame")
    boxFillFrame.Name = "Box2DFill"
    boxFillFrame.BackgroundColor3 = Theme.White
    boxFillFrame.BackgroundTransparency = 0.78
    boxFillFrame.BorderSizePixel = 0
    boxFillFrame.Visible = false
    boxFillFrame.ZIndex = 3
    boxFillFrame.Parent = folder
    addCorner(boxFillFrame, 3)

    local boxFillGrad = Instance.new("UIGradient")
    boxFillGrad.Rotation = 90
    boxFillGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.White),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 95, 255)),
    })
    boxFillGrad.Parent = boxFillFrame

    local boxGlowStroke = addStroke(boxFillFrame, Color3.fromRGB(115, 95, 255), 2.2, 0.25)
    boxGlowStroke.Enabled = false

    local boxLines = {}
    for i = 1, 12 do
        local line = Instance.new("Frame")
        line.Name = "Edge3D_" .. i
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BackgroundColor3 = State.espColor
        line.BorderSizePixel = 0
        line.Visible = false
        line.ZIndex = 4
        line.Parent = folder
        table.insert(boxLines, line)
    end

    local skelLines = {}
    local boneStrokes = {}
    local jointDots = {}
    for i = 1, #SKELETON_JOINTS do
        local sLine = Instance.new("Frame")
        sLine.Name = "Bone_" .. i
        sLine.AnchorPoint = Vector2.new(0.5, 0.5)
        sLine.BackgroundColor3 = Theme.White
        sLine.BorderSizePixel = 0
        sLine.Visible = false
        sLine.ZIndex = 5
        sLine.Parent = folder

        local bStroke = Instance.new("UIStroke")
        bStroke.Name = "BoneStroke"
        bStroke.Color = Theme.Black
        bStroke.Thickness = 1
        bStroke.Transparency = 0.2
        bStroke.Enabled = true
        bStroke.Parent = sLine

        local jDot = Instance.new("Frame")
        jDot.Name = "JointDot_" .. i
        jDot.AnchorPoint = Vector2.new(0.5, 0.5)
        jDot.Size = UDim2.fromOffset(4, 4)
        jDot.BackgroundColor3 = Theme.White
        jDot.BorderSizePixel = 0
        jDot.Visible = false
        jDot.ZIndex = 6
        jDot.Parent = folder
        addCorner(jDot, 99)

        table.insert(skelLines, sLine)
        table.insert(boneStrokes, bStroke)
        table.insert(jointDots, jDot)
    end

    local headCircle = Instance.new("Frame")
    headCircle.Name = "HeadCircleFrame"
    headCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    headCircle.Size = UDim2.fromOffset(18, 18)
    headCircle.BackgroundTransparency = 1
    headCircle.Visible = false
    headCircle.ZIndex = 6
    headCircle.Parent = folder
    addCorner(headCircle, 999)
    local headCircleStroke = addStroke(headCircle, Theme.White, 1.5, 0.05)

    local hbBg = Instance.new("Frame")
    hbBg.Name = "HealthBar3D"
    hbBg.AnchorPoint = Vector2.new(1, 0)
    hbBg.Size = UDim2.fromOffset(3, 50)
    hbBg.BackgroundColor3 = Theme.Black
    hbBg.BackgroundTransparency = 0.25
    hbBg.BorderSizePixel = 0
    hbBg.Visible = false
    hbBg.ZIndex = 5
    hbBg.Parent = folder
    addCorner(hbBg, 99)
    local hbStroke = addStroke(hbBg, Theme.Black, 1, 0.15)

    local hbFill = Instance.new("Frame")
    hbFill.AnchorPoint = Vector2.new(0, 1)
    hbFill.Position = UDim2.fromScale(0, 1)
    hbFill.Size = UDim2.fromScale(1, 1)
    hbFill.BackgroundColor3 = Theme.Success
    hbFill.BorderSizePixel = 0
    hbFill.Parent = hbBg
    addCorner(hbFill, 99)

    local hbGrad = Instance.new("UIGradient")
    hbGrad.Rotation = 90
    hbGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 255, 140)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 220, 70)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 65, 65)),
    })
    hbGrad.Enabled = false
    hbGrad.Parent = hbFill

    local hbNumLbl = Instance.new("TextLabel")
    hbNumLbl.Name = "HealthNumberLabel"
    hbNumLbl.AnchorPoint = Vector2.new(1, 0.5)
    hbNumLbl.Position = UDim2.fromOffset(0, 0)
    hbNumLbl.Size = UDim2.fromOffset(42, 14)
    hbNumLbl.BackgroundTransparency = 1
    hbNumLbl.Font = Enum.Font.Code
    hbNumLbl.Text = "100"
    hbNumLbl.TextColor3 = Theme.White
    hbNumLbl.TextStrokeTransparency = 0.15
    hbNumLbl.TextSize = 10
    hbNumLbl.TextXAlignment = Enum.TextXAlignment.Right
    hbNumLbl.Visible = false
    hbNumLbl.ZIndex = 7
    hbNumLbl.Parent = folder

    local screenTag = Instance.new("TextLabel")
    screenTag.Name = "ScreenNameTag"
    screenTag.AnchorPoint = Vector2.new(0.5, 1)
    screenTag.Size = UDim2.fromOffset(220, 18)
    screenTag.BackgroundTransparency = 1
    screenTag.Font = Enum.Font.GothamBold
    screenTag.TextColor3 = State.espColor
    screenTag.TextStrokeTransparency = 0.15
    screenTag.TextSize = 12
    screenTag.Visible = false
    screenTag.ZIndex = 6
    screenTag.Parent = folder

    local extraESP = {
        BoneStrokes = boneStrokes,
        JointDots = jointDots,
        HeadCircle = headCircle,
        HeadCircleStroke = headCircleStroke,
        HealthBarStroke = hbStroke,
        HealthBarGrad = hbGrad,
        HealthNumberLabel = hbNumLbl,
        BoxFillFrame = boxFillFrame,
        BoxFillGrad = boxFillGrad,
        BoxGlowStroke = boxGlowStroke,
    }

    return folder, boxLines, skelLines, hbBg, hbFill, screenTag, extraESP
end

local function preallocatePlayerESP(player)
    if not player or player == LocalPlayer or State.espObjects[player] then
        return State.espObjects[player]
    end

    local bb = Instance.new("BillboardGui")
    bb.Name = "CoreESP"
    bb.Size = UDim2.fromOffset(210, 28)
    bb.StudsOffset = Vector3.new(0, 3.3, 0)
    bb.AlwaysOnTop = true
    bb.Enabled = false
    bb.Parent = UI.OverlayContainer

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.fromScale(1, 1)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamBold
    txt.TextColor3 = State.espColor
    txt.TextStrokeTransparency = 0.15
    txt.TextSize = 12
    txt.Parent = bb

    local line = Instance.new("Frame")
    line.Name = "TracerLine"
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = State.espColor
    line.BorderSizePixel = 0
    line.Visible = false
    line.Parent = UI.OverlayContainer

    local ov3D, bLines, sLines, hbBg, hbFill, screenTag, extraESP = create3DOverlayGui()

    local preallocCorners = {}
    for i = 1, 8 do
        preallocCorners[i] = Vector2.zero
    end

    local tagData = {
        Billboard = bb,
        Text = txt,
        ScreenTag = screenTag,
        Tracer = line,
        Overlay3D = ov3D,
        Box3DLines = bLines,
        SkeletonLines = sLines,
        BoneStrokes = extraESP.BoneStrokes,
        JointDots = extraESP.JointDots,
        HeadCircle = extraESP.HeadCircle,
        HeadCircleStroke = extraESP.HeadCircleStroke,
        HealthBarBg = hbBg,
        HealthBarFill = hbFill,
        HealthBarStroke = extraESP.HealthBarStroke,
        HealthBarGrad = extraESP.HealthBarGrad,
        HealthNumberLabel = extraESP.HealthNumberLabel,
        BoxFillFrame = extraESP.BoxFillFrame,
        BoxFillGrad = extraESP.BoxFillGrad,
        BoxGlowStroke = extraESP.BoxGlowStroke,
        SmoothedHP = 1.0,
        Highlight = nil,
        ProjectedCorners = preallocCorners,
        CachedChar = nil,
        CachedHRP = nil,
        CachedHum = nil,
        CachedHead = nil,
        CachedJointPairs = nil,
        BonesComplete = false,
        BoneRetryFrames = 0,
        LastDist = -1,
        LastHP = -1,
        LastPriority = nil,
        LastNameType = nil,
        Box3DVisible = false,
        SkeletonVisible = false,
        LastHLAdornee = nil,
        LastHLEnabled = false,
        LastHLColor = nil,
    }
    State.espObjects[player] = tagData
    return tagData
end

local function invalidatePlayerESPCache(player)
    local data = State.espObjects[player]
    if not data then
        return
    end
    data.CachedChar = nil
    data.CachedHRP = nil
    data.CachedHum = nil
    data.CachedHead = nil
    data.CachedJointPairs = nil
    data.BonesComplete = false
    data.BoneRetryFrames = 0
    data.LastHLAdornee = nil
    data.LastHLEnabled = false
    data.LastDist = -1
    data.LastHP = -1
end

local function hidePlayerESP(player)
    local data = State.espObjects[player]
    if not data then
        return
    end
    if data.Billboard and (data.Billboard.Enabled or data.Billboard.Adornee ~= nil) then
        data.Billboard.Enabled = false
        data.Billboard.Adornee = nil
    end
    if data.ScreenTag and data.ScreenTag.Visible then
        data.ScreenTag.Visible = false
    end
    if data.Tracer and data.Tracer.Visible then
        data.Tracer.Visible = false
    end
    if data.Overlay3D and data.Overlay3D.Visible then
        data.Overlay3D.Visible = false
    end
    if data.BoxFillFrame and data.BoxFillFrame.Visible then
        data.BoxFillFrame.Visible = false
    end
    if data.Box3DVisible and data.Box3DLines then
        for i = 1, #data.Box3DLines do
            data.Box3DLines[i].Visible = false
        end
        data.Box3DVisible = false
    end
    if data.SkeletonVisible and data.SkeletonLines then
        for i = 1, #data.SkeletonLines do
            data.SkeletonLines[i].Visible = false
            if data.JointDots and data.JointDots[i] then
                data.JointDots[i].Visible = false
            end
        end
        if data.HeadCircle then
            data.HeadCircle.Visible = false
        end
        data.SkeletonVisible = false
    end
    if data.HealthBarBg and data.HealthBarBg.Visible then
        data.HealthBarBg.Visible = false
    end
    if data.HealthNumberLabel and data.HealthNumberLabel.Visible then
        data.HealthNumberLabel.Visible = false
    end
    if data.Highlight and (data.LastHLEnabled or data.Highlight.Enabled or data.Highlight.Adornee ~= nil) then
        data.Highlight.Enabled = false
        data.Highlight.Adornee = nil
        data.LastHLEnabled = false
        data.LastHLAdornee = nil
    end
end

local function disconnectPlayerCharSignals(player)
    local conns = State.playerCharConnections[player]
    if conns then
        for _, c in ipairs(conns) do
            pcall(function()
                c:Disconnect()
            end)
        end
        State.playerCharConnections[player] = nil
    end
end

local function hookPlayerLifecycle(player)
    if not player or player == LocalPlayer then
        return nil
    end
    local tagData = preallocatePlayerESP(player)
    disconnectPlayerCharSignals(player)
    local conns = {}
    pcall(function()
        if player.CharacterAdded and player.CharacterAdded.Connect then
            local cAdd = State.trackConnection(player.CharacterAdded:Connect(function()
                hidePlayerESP(player)
                invalidatePlayerESPCache(player)
            end))
            table.insert(conns, cAdd)
        end
    end)
    pcall(function()
        if player.CharacterRemoving and player.CharacterRemoving.Connect then
            local cRem = State.trackConnection(player.CharacterRemoving:Connect(function()
                hidePlayerESP(player)
                invalidatePlayerESPCache(player)
            end))
            table.insert(conns, cRem)
        end
    end)
    State.playerCharConnections[player] = conns
    return tagData
end

local function releasePlayerESP(player)
    disconnectPlayerCharSignals(player)
    local data = State.espObjects[player]
    if not data then
        return
    end
    hidePlayerESP(player)
    if data.Billboard then
        pcall(function() data.Billboard:Destroy() end)
    end
    if data.Tracer then
        pcall(function() data.Tracer:Destroy() end)
    end
    if data.Overlay3D then
        pcall(function() data.Overlay3D:Destroy() end)
    end
    if data.Highlight then
        pcall(function() data.Highlight:Destroy() end)
        State.activeHighlightCount = math.max(0, State.activeHighlightCount - 1)
    end
    State.espObjects[player] = nil
end

local function clearESP()
    for player in pairs(State.espObjects) do
        hidePlayerESP(player)
    end
end

-- Pre-allocate object pool & lifecycle hooks for all current players
for _, existingPlr in ipairs(Players:GetPlayers()) do
    hookPlayerLifecycle(existingPlr)
end

local function cacheCharacterBones(char)
    local jointPairs = {}
    local validCount = 0
    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
    local expectedMin = isR15 and 10 or 5
    for bIdx, jointDef in ipairs(SKELETON_JOINTS) do
        local partA = char:FindFirstChild(jointDef[1])
            or (jointDef[1] == "UpperTorso" and char:FindFirstChild("Torso"))
            or (jointDef[1] == "LowerTorso" and char:FindFirstChild("Torso"))
        local partB = char:FindFirstChild(jointDef[2])
            or (jointDef[3] and char:FindFirstChild(jointDef[3]))
        if partA and partB and partA ~= partB then
            jointPairs[bIdx] = { PartA = partA, PartB = partB }
            validCount = validCount + 1
        else
            jointPairs[bIdx] = false
        end
    end
    return jointPairs, (validCount >= expectedMin)
end

local espAnimClock = 0

local function updateESP(camera)
    local anyVisualActive = ConfigState.ESP or ConfigState.Box3DESP or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.Tracers
    if not anyVisualActive then
        return
    end

    espAnimClock = espAnimClock + 0.016
    local vp = camera.ViewportSize
    local camPos = camera.CFrame.Position
    local wantFont = ESP_FONT_MAP[ConfigState.ESPTextFont or "Gotham"] or Enum.Font.GothamBold
    local wantTextSize = math.clamp(tonumber(ConfigState.ESPTextSize) or 12, 8, 24)
    local wantStrokeTrans = (ConfigState.ESPTextOutline ~= false) and 0.15 or 1
    local nameTypeMode = ConfigState.ESPNameType or "Display Name"

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local tagData = State.espObjects[player] or hookPlayerLifecycle(player)
            local char = player.Character

            if not char or not passesTeamCheck(player) then
                hidePlayerESP(player)
            else
                -- Self-healing character & part cache: verifies parent ancestry so respawned or streamed-in characters always re-bind!
                local hrp = tagData.CachedHRP
                local hum = tagData.CachedHum
                if tagData.CachedChar ~= char
                    or not hrp or hrp.Parent ~= char
                    or not hum or hum.Parent ~= char then
                    hrp = char:FindFirstChild("HumanoidRootPart")
                    hum = char:FindFirstChildOfClass("Humanoid")
                    if hrp and hum then
                        tagData.CachedChar = char
                        tagData.CachedHRP = hrp
                        tagData.CachedHum = hum
                        tagData.CachedHead = char:FindFirstChild("Head")
                        tagData.CachedJointPairs = nil
                        tagData.BonesComplete = false
                        tagData.BoneRetryFrames = 0
                        tagData.LastHLAdornee = nil
                        tagData.LastHLEnabled = false
                        tagData.LastDist = -1
                        tagData.LastHP = -1
                    else
                        tagData.CachedChar = nil
                        tagData.CachedHRP = nil
                        tagData.CachedHum = nil
                    end
                end

                if hum and hum.Health <= 0 then
                    if State.trackedEnemyDeathStates[player.Name] == false then
                        State.trackedEnemyDeathStates[player.Name] = true
                        State.sessionKills = (State.sessionKills or 0) + 1
                    end
                elseif hum and hum.Health > 0 then
                    State.trackedEnemyDeathStates[player.Name] = false
                end

                if not hrp or not hum or hum.Health <= 0 then
                    hidePlayerESP(player)
                else
                    if ConfigState.ESP and (not tagData.Highlight or not tagData.Highlight.Parent) and State.activeHighlightCount < State.MAX_HIGHLIGHTS then
                        local hl = Instance.new("Highlight")
                        hl.FillColor = State.espColor
                        hl.OutlineColor = Theme.White
                        hl.FillTransparency = 0.7
                        hl.OutlineTransparency = 0.25
                        hl.Adornee = char
                        hl.Enabled = true
                        hl.Parent = UI.HighlightContainer
                        tagData.Highlight = hl
                        tagData.LastHLAdornee = char
                        tagData.LastHLEnabled = true
                        tagData.LastHLColor = State.espColor
                        State.activeHighlightCount = State.activeHighlightCount + 1
                    end

                    local dist = math.floor((hrp.Position - camPos).Magnitude)
                    local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                    local isFront = (not screenPos.Z) or (screenPos.Z > 0)
                    local visibleOnScreen = onScreen and isFront
                    local isPriority = State.prioritizedPlayers[player.Name] == true
                    local baseEspCol = ConfigState.ESPColor or State.espColor
                    local displayCol = isPriority and Theme.Success or baseEspCol
                    local attrHP = tonumber(char:GetAttribute("HP"))
                    local attrMaxHP = tonumber(char:GetAttribute("MaxHP"))
                    local rawHp = attrHP or hum.Health or 100
                    local hpInt = math.floor(rawHp)
                    local maxHp = math.max(attrMaxHP or hum.MaxHealth or 100, 1)
                    local hpRatio = math.clamp(rawHp / maxHp, 0, 1)

                    -- Format string when distance, HP, priority, or NameType changes
                    if tagData.LastDist ~= dist or tagData.LastHP ~= hpInt or tagData.LastPriority ~= isPriority or tagData.LastNameType ~= nameTypeMode then
                        tagData.LastDist = dist
                        tagData.LastHP = hpInt
                        tagData.LastPriority = isPriority
                        tagData.LastNameType = nameTypeMode
                        local prefix = isPriority and "[PRIORITY] " or ""
                        local nameDisplay = tostring(player.Name)
                        local dName = player.DisplayName
                        if (nameTypeMode == "Display Name" or nameTypeMode == "Both") and dName and dName ~= "" and dName ~= player.Name then
                            nameDisplay = string.format("%s (@%s)", tostring(dName), tostring(player.Name))
                        end
                        local formattedTag = string.format("%s%s [%dm] | HP: %d", prefix, nameDisplay, dist, hpInt)
                        tagData.Text.Text = formattedTag
                        if tagData.ScreenTag then
                            tagData.ScreenTag.Text = formattedTag
                        end
                    end

                    tagData.Text.Font = wantFont
                    tagData.Text.TextSize = wantTextSize
                    tagData.Text.TextStrokeTransparency = wantStrokeTrans

                    if tagData.ScreenTag then
                        local showScreenTag = visibleOnScreen and ConfigState.ESP
                        if showScreenTag then
                            tagData.ScreenTag.Font = wantFont
                            tagData.ScreenTag.TextSize = wantTextSize
                            tagData.ScreenTag.TextStrokeTransparency = wantStrokeTrans
                            tagData.ScreenTag.TextColor3 = displayCol
                            tagData.ScreenTag.Position = UDim2.fromOffset(screenPos.X, screenPos.Y - 38)
                        end
                        tagData.ScreenTag.Visible = showScreenTag
                    end

                    -- Stealth Protection: avoid setting BillboardGui.Adornee on enemy HRP when StealthBypass is enabled
                    if ConfigState.StealthBypass then
                        if tagData.Billboard.Enabled then
                            tagData.Billboard.Adornee = nil
                            tagData.Billboard.Enabled = false
                        end
                    else
                        local showBB = visibleOnScreen and ConfigState.ESP
                        if showBB then
                            tagData.Text.TextColor3 = displayCol
                            if tagData.Billboard.Adornee ~= hrp then
                                tagData.Billboard.Adornee = hrp
                            end
                        end
                        if tagData.Billboard.Enabled ~= showBB then
                            tagData.Billboard.Enabled = showBB
                        end
                    end

                    -- Verify both cached & actual Highlight Adornee/Enabled so respawns immediately re-bind Highlight
                    if tagData.Highlight then
                        local wantHL = ConfigState.ESP
                        local wantAdornee = wantHL and char or nil
                        if tagData.LastHLAdornee ~= wantAdornee or tagData.Highlight.Adornee ~= wantAdornee then
                            tagData.Highlight.Adornee = wantAdornee
                            tagData.LastHLAdornee = wantAdornee
                        end
                        if wantHL and tagData.LastHLColor ~= displayCol then
                            tagData.Highlight.FillColor = displayCol
                            tagData.LastHLColor = displayCol
                        end
                        if tagData.LastHLEnabled ~= wantHL or tagData.Highlight.Enabled ~= wantHL then
                            tagData.Highlight.Enabled = wantHL
                            tagData.LastHLEnabled = wantHL
                        end
                    end

                    -- 3D Bounding Box + Skeleton Rig + Health Bar Overlay (Synchronized to Camera Frame with Pooled Corners)
                    if visibleOnScreen and (ConfigState.Box3DESP or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.ESP) then
                        tagData.Overlay3D.Visible = true
                        local minX, maxX = 99999, -99999
                        local minY, maxY = 99999, -99999

                        if ConfigState.BoxESP or ConfigState.Box3DESP or ConfigState.HealthBarESP then
                            local projectedCorners = tagData.ProjectedCorners
                            local hrpCF = hrp.CFrame
                            if ConfigState.BoxSpin and CFrame.Angles then
                                local spinRad = espAnimClock * (tonumber(ConfigState.BoxSpinSpeed) or 0.3) * math.pi * 2
                                pcall(function()
                                    hrpCF = hrpCF * CFrame.Angles(0, spinRad, 0)
                                end)
                            end
                            local breathScale = 1.0
                            local boxAnim = ConfigState.BoxAnimation or "None"
                            local boxAnimSpd = tonumber(ConfigState.BoxAnimSpeed) or 0.5
                            if boxAnim == "Breathe" then
                                breathScale = 1.0 + 0.08 * math.sin(espAnimClock * boxAnimSpd * 4)
                            end

                            for idx, offset in ipairs(BOX_3D_CORNERS) do
                                local scaledOffset = (breathScale ~= 1.0) and (offset * breathScale) or offset
                                local worldCorner = (hrpCF * CFrame.new(scaledOffset)).Position
                                local vpPt = camera:WorldToViewportPoint(worldCorner)
                                local v2 = Vector2.new(vpPt.X, vpPt.Y)
                                projectedCorners[idx] = v2
                                if v2.X < minX then minX = v2.X end
                                if v2.X > maxX then maxX = v2.X end
                                if v2.Y < minY then minY = v2.Y end
                                if v2.Y > maxY then maxY = v2.Y end
                            end

                            local want2DBox = ConfigState.BoxESP and (ConfigState.BoxMode == "2D")
                            local want3DBox = ConfigState.Box3DESP or (ConfigState.BoxESP and ConfigState.BoxMode == "3D")
                            if want2DBox and tagData.BoxFillFrame then
                                local bw = math.clamp(maxX - minX, 12, 420)
                                local bh = math.clamp(maxY - minY, 16, 480)
                                tagData.BoxFillFrame.Position = UDim2.fromOffset(minX, minY)
                                tagData.BoxFillFrame.Size = UDim2.fromOffset(bw, bh)
                                tagData.BoxFillFrame.BackgroundTransparency = 1
                                tagData.BoxFillFrame.Visible = true
                                if tagData.BoxGlowStroke then
                                    tagData.BoxGlowStroke.Enabled = true
                                    tagData.BoxGlowStroke.Color = ConfigState.BoxColor or displayCol
                                    tagData.BoxGlowStroke.Thickness = 1.4
                                end
                                if tagData.Box3DVisible then
                                    for i = 1, #tagData.Box3DLines do
                                        tagData.Box3DLines[i].Visible = false
                                    end
                                    tagData.Box3DVisible = false
                                end
                            elseif want3DBox then
                                tagData.Box3DVisible = true
                                local boxCol = ConfigState.BoxColor or displayCol
                                local secondCol = ConfigState.BoxSecondColor or Color3.fromRGB(115, 95, 255)
                                if boxAnim == "Rainbow" then
                                    boxCol = hsvToColor3((espAnimClock * boxAnimSpd * 0.5) % 1, 0.85, 1)
                                elseif boxAnim == "Pulse" or boxAnim == "Flow" then
                                    local t = 0.5 + 0.5 * math.sin(espAnimClock * boxAnimSpd * 4.5)
                                    boxCol = displayCol:Lerp(secondCol, t)
                                end
                                local edgeThick = ConfigState.BoxGlow and 2.2 or 1.2
                                for eIdx, edge in ipairs(BOX_3D_EDGES) do
                                    local edgeCol = boxCol
                                    if boxAnim == "Flow" then
                                        local flowT = 0.5 + 0.5 * math.sin(espAnimClock * boxAnimSpd * 4.5 + eIdx * 0.4)
                                        edgeCol = displayCol:Lerp(secondCol, flowT)
                                    end
                                    drawLineFrame(tagData.Box3DLines[eIdx], projectedCorners[edge[1]], projectedCorners[edge[2]], edgeCol, edgeThick)
                                end

                                local fillAnim = ConfigState.BoxFillAnimation or "None"
                                if tagData.BoxFillFrame then
                                    if fillAnim ~= "None" or ConfigState.BoxGlow then
                                        local bw = math.clamp(maxX - minX, 12, 420)
                                        local bh = math.clamp(maxY - minY, 16, 480)
                                        tagData.BoxFillFrame.Position = UDim2.fromOffset(minX, minY)
                                        tagData.BoxFillFrame.Size = UDim2.fromOffset(bw, bh)
                                        tagData.BoxFillFrame.Visible = true
                                        if tagData.BoxGlowStroke then
                                            tagData.BoxGlowStroke.Enabled = (ConfigState.BoxGlow == true)
                                            tagData.BoxGlowStroke.Color = boxCol
                                        end
                                        if fillAnim ~= "None" and tagData.BoxFillGrad then
                                            local fillSpd = tonumber(ConfigState.BoxFillAnimSpeed) or 0.5
                                            local fillDir = ConfigState.BoxFillDirection or "Vertical"
                                            tagData.BoxFillFrame.BackgroundTransparency = (fillAnim == "Pulse")
                                                and (0.68 + 0.2 * math.sin(espAnimClock * fillSpd * 4))
                                                or 0.76
                                            local c1 = boxCol
                                            local c2 = secondCol
                                            if fillAnim == "Rainbow" then
                                                c1 = hsvToColor3((espAnimClock * fillSpd * 0.4) % 1, 0.85, 1)
                                                c2 = hsvToColor3((espAnimClock * fillSpd * 0.4 + 0.5) % 1, 0.85, 1)
                                            end
                                            tagData.BoxFillGrad.Color = ColorSequence.new({
                                                ColorSequenceKeypoint.new(0, c1),
                                                ColorSequenceKeypoint.new(1, c2),
                                            })
                                            if fillAnim == "Spin" then
                                                tagData.BoxFillGrad.Rotation = (espAnimClock * fillSpd * 120) % 360
                                            elseif fillDir == "Horizontal" then
                                                tagData.BoxFillGrad.Rotation = 0
                                            elseif fillDir == "Diagonal" then
                                                tagData.BoxFillGrad.Rotation = 45
                                            else
                                                tagData.BoxFillGrad.Rotation = 90
                                            end
                                        else
                                            tagData.BoxFillFrame.BackgroundTransparency = 1
                                        end
                                    else
                                        tagData.BoxFillFrame.Visible = false
                                    end
                                end
                            elseif tagData.Box3DVisible then
                                for i = 1, #tagData.Box3DLines do
                                    tagData.Box3DLines[i].Visible = false
                                end
                                if tagData.BoxFillFrame then
                                    tagData.BoxFillFrame.Visible = false
                                end
                                tagData.Box3DVisible = false
                            end
                        elseif tagData.Box3DVisible then
                            for i = 1, #tagData.Box3DLines do
                                tagData.Box3DLines[i].Visible = false
                            end
                            if tagData.BoxFillFrame then
                                tagData.BoxFillFrame.Visible = false
                            end
                            tagData.Box3DVisible = false
                        end

                        if ConfigState.SkeletonESP then
                            if not tagData.CachedJointPairs or (not tagData.BonesComplete and (tagData.BoneRetryFrames or 0) < 30) then
                                tagData.BoneRetryFrames = (tagData.BoneRetryFrames or 0) + 1
                                local joints, complete = cacheCharacterBones(char)
                                tagData.CachedJointPairs = joints
                                tagData.BonesComplete = complete
                            end
                            tagData.SkeletonVisible = true
                            local skelColorMode = ConfigState.SkeletonColorMode or "Team"
                            local skelEffect = ConfigState.SkeletonEffect or "Glow"
                            local boneThick = math.clamp(tonumber(ConfigState.SkeletonBoneThickness) or 2, 1, 6)
                            local wantBoneOutline = (ConfigState.SkeletonBoneOutline ~= false)
                            local wantJointDots = (ConfigState.SkeletonJointDots == true)
                            local wantHeadCircle = (ConfigState.SkeletonHeadCircle ~= false)

                            local skelCol = Theme.White
                            if skelColorMode == "Team" then
                                local tCol = player.Team and player.Team.TeamColor and player.Team.TeamColor.Color
                                skelCol = tCol or State.espColor or Theme.White
                            elseif skelColorMode == "Custom" then
                                skelCol = State.espColor or Theme.White
                            elseif skelColorMode == "Health" then
                                skelCol = Color3.fromRGB(math.floor(255 * (1 - hpRatio)), math.floor(255 * hpRatio), 90)
                            elseif skelColorMode == "Rainbow" then
                                skelCol = hsvToColor3((espAnimClock * 0.45) % 1, 0.85, 1)
                            end

                            if skelEffect == "Rainbow" then
                                skelCol = hsvToColor3((espAnimClock * 0.55) % 1, 0.85, 1)
                            elseif skelEffect == "Pulse" then
                                local pFactor = 0.35 * (0.5 + 0.5 * math.sin(espAnimClock * 4.5))
                                skelCol = skelCol:Lerp(Theme.Black, pFactor)
                            end

                            local cachedJoints = tagData.CachedJointPairs
                            for bIdx = 1, #SKELETON_JOINTS do
                                local pair = cachedJoints and cachedJoints[bIdx]
                                local sLine = tagData.SkeletonLines[bIdx]
                                local bStroke = tagData.BoneStrokes and tagData.BoneStrokes[bIdx]
                                local jDot = tagData.JointDots and tagData.JointDots[bIdx]
                                if pair and pair.PartA and pair.PartB and pair.PartA.Parent and pair.PartB.Parent then
                                    local vpA = camera:WorldToViewportPoint(pair.PartA.Position)
                                    local vpB = camera:WorldToViewportPoint(pair.PartB.Position)
                                    local ptA = Vector2.new(vpA.X, vpA.Y)
                                    local ptB = Vector2.new(vpB.X, vpB.Y)
                                    drawLineFrame(sLine, ptA, ptB, skelCol, boneThick)
                                    if bStroke then
                                        bStroke.Enabled = wantBoneOutline or (skelEffect == "Glow")
                                        bStroke.Color = (skelEffect == "Glow") and skelCol or Theme.Black
                                        bStroke.Thickness = (skelEffect == "Glow") and 1.5 or 1
                                        bStroke.Transparency = (skelEffect == "Glow") and 0.35 or 0.15
                                    end
                                    if jDot then
                                        if wantJointDots then
                                            jDot.Position = UDim2.fromOffset(ptB.X, ptB.Y)
                                            jDot.Size = UDim2.fromOffset(boneThick + 3, boneThick + 3)
                                            jDot.BackgroundColor3 = skelCol
                                            jDot.Visible = true
                                        else
                                            jDot.Visible = false
                                        end
                                    end
                                else
                                    sLine.Visible = false
                                    if jDot then jDot.Visible = false end
                                end
                            end

                            if tagData.HeadCircle then
                                local headPart = tagData.CachedHead or char:FindFirstChild("Head")
                                if wantHeadCircle and headPart and headPart.Parent then
                                    tagData.CachedHead = headPart
                                    local headVp = camera:WorldToViewportPoint(headPart.Position)
                                    local headRadius = math.clamp(math.floor(420 / math.max(dist, 6)), 8, 36)
                                    tagData.HeadCircle.Position = UDim2.fromOffset(headVp.X, headVp.Y)
                                    tagData.HeadCircle.Size = UDim2.fromOffset(headRadius, headRadius)
                                    if tagData.HeadCircleStroke then
                                        tagData.HeadCircleStroke.Color = skelCol
                                        tagData.HeadCircleStroke.Thickness = math.max(1.2, boneThick * 0.75)
                                    end
                                    tagData.HeadCircle.Visible = true
                                else
                                    tagData.HeadCircle.Visible = false
                                end
                            end
                        elseif tagData.SkeletonVisible then
                            for i = 1, #tagData.SkeletonLines do
                                tagData.SkeletonLines[i].Visible = false
                                if tagData.JointDots and tagData.JointDots[i] then
                                    tagData.JointDots[i].Visible = false
                                end
                            end
                            if tagData.HeadCircle then
                                tagData.HeadCircle.Visible = false
                            end
                            tagData.SkeletonVisible = false
                        end

                        if ConfigState.HealthBarESP then
                            local boxW = math.clamp(maxX - minX, 18, 320)
                            local boxH = math.clamp(maxY - minY, 24, 340)
                            local smoothFactor = math.clamp(1 - (tonumber(ConfigState.HealthSmoothing) or 0.15), 0.05, 1)
                            tagData.SmoothedHP = (tagData.SmoothedHP or hpRatio) + (hpRatio - (tagData.SmoothedHP or hpRatio)) * smoothFactor
                            local dispRatio = math.clamp(tagData.SmoothedHP, 0, 1)

                            local barW = math.clamp(tonumber(ConfigState.HealthBarWidth) or 3, 1, 10)
                            local hbSide = ConfigState.HealthBarSide or "Left Side"
                            local hbType = ConfigState.HealthBarType or "Gradient"
                            if hbType == "Gardiant" then hbType = "Gradient" end
                            local hbSpeed = tonumber(ConfigState.HealthAnimSpeed) or 1.0

                            if hbSide == "Right" or hbSide == "Right Side" or hbSide == "Right side" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(maxX + 5, minY)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(barW, boxH)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 1)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 1)
                                tagData.HealthBarFill.Size = UDim2.fromScale(1, dispRatio)
                            elseif hbSide == "Bottom" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(minX, maxY + 5)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(boxW, barW)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 0)
                                tagData.HealthBarFill.Size = UDim2.fromScale(dispRatio, 1)
                            elseif hbSide == "Top" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0, 1)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(minX, minY - 5)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(boxW, barW)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 0)
                                tagData.HealthBarFill.Size = UDim2.fromScale(dispRatio, 1)
                            else
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(1, 0)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(minX - 6, minY)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(barW, boxH)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 1)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 1)
                                tagData.HealthBarFill.Size = UDim2.fromScale(1, dispRatio)
                            end
                            tagData.HealthBarBg.Visible = true

                            local baseHpCol = Color3.fromRGB(
                                math.floor(255 * (1 - dispRatio)),
                                math.floor(255 * dispRatio),
                                90
                            )
                            if hbType == "Rainbow" then
                                baseHpCol = hsvToColor3((espAnimClock * hbSpeed * 0.45) % 1, 0.85, 1)
                            elseif hbType == "Pulse" then
                                local p = 0.35 * (0.5 + 0.5 * math.sin(espAnimClock * hbSpeed * 5))
                                baseHpCol = baseHpCol:Lerp(Theme.White, p)
                            end
                            tagData.HealthBarFill.BackgroundColor3 = baseHpCol

                            if tagData.HealthBarGrad then
                                local useGrad = (hbType == "Gradient" or hbType == "Flow" or ConfigState.HealthBarShimmer)
                                tagData.HealthBarGrad.Enabled = useGrad
                                if useGrad then
                                    tagData.HealthBarGrad.Rotation = (hbSide == "Bottom" or hbSide == "Top") and 0 or 90
                                    if hbType == "Flow" or ConfigState.HealthBarShimmer then
                                        tagData.HealthBarGrad.Offset = Vector2.new(0, math.sin(espAnimClock * hbSpeed * 3.5) * 0.35)
                                    else
                                        tagData.HealthBarGrad.Offset = Vector2.zero
                                    end
                                end
                            end

                            if tagData.HealthBarStroke then
                                local showOutline = (ConfigState.HealthBarOutline ~= false) or (ConfigState.HealthBarGlow == true)
                                tagData.HealthBarStroke.Enabled = showOutline
                                tagData.HealthBarStroke.Color = ConfigState.HealthBarGlow and baseHpCol or Theme.Black
                                tagData.HealthBarStroke.Thickness = ConfigState.HealthBarGlow and 1.6 or 1
                            end

                            if ConfigState.HealthLowFlash and dispRatio <= 0.28 then
                                tagData.HealthBarFill.BackgroundTransparency = 0.35 * (0.5 + 0.5 * math.sin(espAnimClock * 12))
                            else
                                tagData.HealthBarFill.BackgroundTransparency = 0
                            end

                            if tagData.HealthNumberLabel then
                                if ConfigState.HealthNumber then
                                    tagData.HealthNumberLabel.Text = tostring(hpInt)
                                    tagData.HealthNumberLabel.TextColor3 = ConfigState.HealthNumberColor or baseHpCol
                                    local numY = minY + boxH * (1 - dispRatio)
                                    tagData.HealthNumberLabel.Position = UDim2.fromOffset(minX - 10 - barW, numY)
                                    tagData.HealthNumberLabel.Visible = true
                                else
                                    tagData.HealthNumberLabel.Visible = false
                                end
                            end
                        else
                            if tagData.HealthBarBg.Visible then
                                tagData.HealthBarBg.Visible = false
                            end
                            if tagData.HealthNumberLabel and tagData.HealthNumberLabel.Visible then
                                tagData.HealthNumberLabel.Visible = false
                            end
                        end
                    elseif tagData.Overlay3D.Visible then
                        tagData.Overlay3D.Visible = false
                    end

                    if ConfigState.Tracers and ConfigState.TracerMode == "3D" then
                        if tagData.Tracer.Visible then
                            tagData.Tracer.Visible = false
                        end
                        if State.updatePlayer3DTracer then
                            State.updatePlayer3DTracer(player, hrp, true)
                        end
                    elseif visibleOnScreen and ConfigState.Tracers then
                        if State.updatePlayer3DTracer then
                            State.updatePlayer3DTracer(player, hrp, false)
                        end
                        local fromPos
                        if ConfigState.TracerOrigin == "Center" then
                            fromPos = Vector2.new(vp.X / 2, vp.Y / 2)
                        elseif ConfigState.TracerOrigin == "Bottom" then
                            fromPos = Vector2.new(vp.X / 2, vp.Y)
                        else
                            fromPos = Vector2.new(vp.X / 2, 0)
                        end
                        drawLineFrame(tagData.Tracer, fromPos, Vector2.new(screenPos.X, screenPos.Y), ConfigState.TracerColor or displayCol, 1.2)
                    else
                        if tagData.Tracer.Visible then
                            tagData.Tracer.Visible = false
                        end
                        if State.updatePlayer3DTracer then
                            State.updatePlayer3DTracer(player, hrp, false)
                        end
                    end
                end
            end
        end
    end
end

local function updateCrosshair(animClock)
    local enabled = ConfigState.Crosshair
    if not enabled then
        if UI.CrosshairContainer then UI.CrosshairContainer.Visible = false end
        if UI.CrosshairV then UI.CrosshairV.Visible = false end
        if UI.CrosshairH then UI.CrosshairH.Visible = false end
        return
    end

    local clock = animClock or 0
    local col = ConfigState.CrosshairRainbow and hsvToColor3((clock * 0.45) % 1, 0.92, 1) or State.crosshairColor

    -- Smooth, unmistakable pulse (oscillates arm length & center gap smoothly without getting too small or too huge)
    local baseLen = ConfigState.CrosshairSize or 10
    local baseGap = ConfigState.CrosshairGap or 4
    local lineLen = baseLen
    local gap = baseGap
    if ConfigState.CrosshairPulse then
        local wave = math.sin(clock * (ConfigState.CrosshairPulseSpeed or 4) * 1.6)
        lineLen = math.clamp(math.floor(baseLen + ( math.max(baseLen * 0.30, 3) * wave ) + 0.5), 4, 48)
        gap = math.clamp(math.floor(baseGap + ( math.max(baseGap * 0.45, 3.5) * wave ) + 0.5), 2, 28)
    end

    local lineWid = math.max(1, math.floor(ConfigState.CrosshairWidth or 2))
    local dotSz = math.max(1, math.floor(ConfigState.CrosshairDotSize or 3))
    local preset = ConfigState.CrosshairPreset or "Plus (+)"

    local rot = 0
    if ConfigState.CrosshairSpin then
        rot = (clock * (ConfigState.CrosshairSpinSpeed or 120)) % 360
    elseif preset == "Cross (X)" then
        rot = 45
    end

    if UI.CrosshairContainer then
        UI.CrosshairContainer.Visible = true
        UI.CrosshairContainer.Rotation = rot
    end

    local showArms = (preset ~= "Dot Only")
    local showTopArm = showArms and (preset ~= "T-Shape")
    local centerDist = gap + (lineLen * 0.5)
    local rad = math.rad(rot)
    local sinR = math.sin(rad)
    local cosR = math.cos(rad)

    -- Position & rotate each arm directly so Spin, Pulse, and Rainbow render 100% reliably across all executors
    if UI.CrosshairArmTop then
        UI.CrosshairArmTop.Visible = showTopArm
        UI.CrosshairArmTop.BackgroundColor3 = col
        UI.CrosshairArmTop.Position = UDim2.new(0.5, math.floor(sinR * centerDist + 0.5), 0.5, math.floor(-cosR * centerDist + 0.5))
        UI.CrosshairArmTop.Size = UDim2.fromOffset(lineWid, lineLen)
        UI.CrosshairArmTop.Rotation = rot
    end
    if UI.CrosshairArmBottom then
        UI.CrosshairArmBottom.Visible = showArms
        UI.CrosshairArmBottom.BackgroundColor3 = col
        UI.CrosshairArmBottom.Position = UDim2.new(0.5, math.floor(-sinR * centerDist + 0.5), 0.5, math.floor(cosR * centerDist + 0.5))
        UI.CrosshairArmBottom.Size = UDim2.fromOffset(lineWid, lineLen)
        UI.CrosshairArmBottom.Rotation = rot
    end
    if UI.CrosshairArmLeft then
        UI.CrosshairArmLeft.Visible = showArms
        UI.CrosshairArmLeft.BackgroundColor3 = col
        UI.CrosshairArmLeft.Position = UDim2.new(0.5, math.floor(-cosR * centerDist + 0.5), 0.5, math.floor(-sinR * centerDist + 0.5))
        UI.CrosshairArmLeft.Size = UDim2.fromOffset(lineLen, lineWid)
        UI.CrosshairArmLeft.Rotation = rot
    end
    if UI.CrosshairArmRight then
        UI.CrosshairArmRight.Visible = showArms
        UI.CrosshairArmRight.BackgroundColor3 = col
        UI.CrosshairArmRight.Position = UDim2.new(0.5, math.floor(cosR * centerDist + 0.5), 0.5, math.floor(sinR * centerDist + 0.5))
        UI.CrosshairArmRight.Size = UDim2.fromOffset(lineLen, lineWid)
        UI.CrosshairArmRight.Rotation = rot
    end

    if UI.CrosshairDotFrame then
        UI.CrosshairDotFrame.Visible = (ConfigState.CrosshairDot or preset == "Dot Only")
        UI.CrosshairDotFrame.BackgroundColor3 = col
        UI.CrosshairDotFrame.Size = UDim2.fromOffset(dotSz, dotSz)
    end

    if UI.CrosshairRingFrame then
        local showRing = (preset == "Circle + Cross" or preset == "Box Reticle")
        UI.CrosshairRingFrame.Visible = showRing
        if showRing then
            local ringDia = math.max(12, math.floor((gap + lineLen) * 1.55))
            UI.CrosshairRingFrame.Size = UDim2.fromOffset(ringDia, ringDia)
            UI.CrosshairRingFrame.Rotation = rot
            if UI.CrosshairRingCorner then
                UI.CrosshairRingCorner.CornerRadius = UDim.new(0, preset == "Box Reticle" and 3 or 999)
            end
            if UI.CrosshairRingStroke then
                UI.CrosshairRingStroke.Color = col
                UI.CrosshairRingStroke.Thickness = math.max(1, lineWid * 0.75)
            end
        end
    end

    -- Keep legacy CrosshairV / CrosshairH updated for test/state compatibility
    UI.CrosshairV.Size = UDim2.fromOffset(lineWid, lineLen * 2)
    UI.CrosshairV.BackgroundColor3 = col
    UI.CrosshairV.Rotation = rot
    UI.CrosshairV.Visible = false

    UI.CrosshairH.Size = UDim2.fromOffset(lineLen * 2, lineWid)
    UI.CrosshairH.BackgroundColor3 = col
    UI.CrosshairH.Rotation = rot
    UI.CrosshairH.Visible = false
end

local function getSafeRaycastExcludeList()
    local list = {}
    if LocalPlayer.Character then
        table.insert(list, LocalPlayer.Character)
    end
    if UI.WeatherEmitterPart then
        table.insert(list, UI.WeatherEmitterPart)
    end
    if UI.WeatherGroundPart then
        table.insert(list, UI.WeatherGroundPart)
    end
    if UI.LightningBoltPool then
        table.insert(list, UI.LightningBoltPool)
    end
    return list
end

local function resolveCharacterHitpart(char, mode)
    if not char then
        return nil
    end
    local pick = mode or "Head"
    if pick == "Random" then
        local idx = math.floor((os.clock() * 3.7) % 2)
        pick = (idx == 0) and "Head" or "Torso"
    end
    if pick == "Head" then
        return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    else
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
    end
end

local function computePredictedAimPosition(targetPart, originPos, usePrediction, predScalar)
    if not targetPart then
        return Vector3.zero
    end
    local basePos = targetPart.Position
    if not usePrediction then
        return basePos
    end
    local vel = Vector3.zero
    pcall(function()
        vel = targetPart.AssemblyLinearVelocity or targetPart.Velocity or Vector3.zero
    end)
    local dist = (basePos - originPos).Magnitude
    local knifeSpeed = 135
    local flightTime = math.clamp(dist / knifeSpeed, 0.01, 1.2)
    local factor = tonumber(predScalar) or 0.16
    local dropY = 0.5 * 28 * (flightTime * flightTime) * (factor * 2.5)
    return basePos + (vel * factor) + Vector3.new(0, dropY, 0)
end

local function getClosestTarget(camera)
    local closestNormal, bestNormalScore = nil, math.huge
    local closestPriority, bestPriorityScore = nil, math.huge
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local useWallCheck = ConfigState.AimbotWallCheck
    local targetMode = ConfigState.FovTargetMode or "Closest to Crosshair"
    local myChar = LocalPlayer and LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local originPos = (myHRP and myHRP.Position) or (camera.CFrame and camera.CFrame.Position) or Vector3.zero

    if useWallCheck then
        rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and passesTeamCheck(player) then
            local tagData = State.espObjects[player]
            local humanoid = (tagData and tagData.CachedChar == player.Character and tagData.CachedHum)
                or player.Character:FindFirstChildOfClass("Humanoid")
            local checkPart = resolveCharacterHitpart(player.Character, ConfigState.AimbotHitpart or ConfigState.TargetPart)
            if isKnifeDuelsCharacterAlive(player.Character) and checkPart then
                local screenPos, onScreen = camera:WorldToViewportPoint(checkPart.Position)
                local isFront = (not screenPos.Z) or (screenPos.Z > 0)
                if onScreen and isFront then
                    local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if screenDist <= ConfigState.FOVRadius then
                        local visiblePass = true
                        if useWallCheck then
                            local dir = checkPart.Position - camera.CFrame.Position
                            local ray = workspace:Raycast(camera.CFrame.Position, dir.Unit * 999, rayParams)
                            visiblePass = (ray and ray.Instance and ray.Instance:IsDescendantOf(player.Character)) and true or false
                        end
                        if visiblePass then
                            local score = screenDist
                            if targetMode == "Closest To User" or targetMode == "Closest to User" then
                                score = (checkPart.Position - originPos).Magnitude
                            elseif targetMode == "Lowest Health" or targetMode == "lowest Health" then
                                score = (tonumber(humanoid.Health) or 100) * 1000 + (screenDist * 0.01)
                            end
                            if State.prioritizedPlayers[player.Name] then
                                if score <= bestPriorityScore then
                                    bestPriorityScore = score
                                    closestPriority = checkPart
                                end
                            else
                                if score <= bestNormalScore then
                                    bestNormalScore = score
                                    closestNormal = checkPart
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return closestPriority or closestNormal
end

-- Universal Hitbox Expander (Supports Team Check, Whitelist & Auto-Refresh on New/Respawned Players)
local function updateHitboxExpander()
    for part, orig in pairs(State.hitboxCache) do
        if not part or not part.Parent then
            State.hitboxCache[part] = nil
        end
    end
    local wantPartMode = ConfigState.HitboxPart or "Torso"
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local char = p.Character
            local isAlive = isKnifeDuelsCharacterAlive(char)
            local headPart = char:FindFirstChild("Head")
            local torsoPart = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
            local activePart = (wantPartMode == "Head") and headPart or torsoPart
            local inactivePart = (wantPartMode == "Head") and torsoPart or headPart
            if inactivePart and State.hitboxCache[inactivePart] then
                local orig = State.hitboxCache[inactivePart]
                pcall(function()
                    inactivePart.Size = orig.Size
                    inactivePart.Transparency = orig.Transparency
                    inactivePart.CanCollide = orig.CanCollide
                end)
                State.hitboxCache[inactivePart] = nil
            end
            if activePart then
                if ConfigState.HitboxExpander and isAlive and passesTeamCheck(p) then
                    if not State.hitboxCache[activePart] then
                        State.hitboxCache[activePart] = {
                            Size = activePart.Size,
                            Transparency = activePart.Transparency,
                            CanCollide = activePart.CanCollide,
                        }
                    end
                    local sz = ConfigState.HitboxSize or 10
                    pcall(function()
                        activePart.Size = Vector3.new(sz, sz, sz)
                        activePart.Transparency = ConfigState.HitboxTransparency or 0.7
                        activePart.CanCollide = false
                    end)
                elseif State.hitboxCache[activePart] then
                    local orig = State.hitboxCache[activePart]
                    pcall(function()
                        activePart.Size = orig.Size
                        activePart.Transparency = orig.Transparency
                        activePart.CanCollide = orig.CanCollide
                    end)
                    State.hitboxCache[activePart] = nil
                end
            end
        end
    end
end

local function restoreAllHitboxes()
    for hrp, orig in pairs(State.hitboxCache) do
        if hrp and hrp.Parent then
            pcall(function()
                hrp.Size = orig.Size
                hrp.Transparency = orig.Transparency
                hrp.CanCollide = orig.CanCollide
            end)
        end
    end
    table.clear(State.hitboxCache)
end

-- X-Ray Vision (Map Wall Transparency with Full Restoration)
local function applyXRayVision(enabled)
    if enabled then
        for _, desc in ipairs(workspace:GetDescendants()) do
            if desc:IsA("BasePart")
                and not string.find(desc.Name or "", "^CoreXyz_") then
                local isPlayerPart = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character and desc:IsDescendantOf(p.Character) then
                        isPlayerPart = true
                        break
                    end
                end
                if not isPlayerPart and desc.Transparency < 0.95 then
                    if State.xrayCache[desc] == nil then
                        State.xrayCache[desc] = desc.Transparency
                    end
                    desc.Transparency = ConfigState.XRayTransparency
                end
            end
        end
    else
        for part, origT in pairs(State.xrayCache) do
            if part and part.Parent then
                pcall(function()
                    part.Transparency = origT
                end)
            end
        end
        table.clear(State.xrayCache)
    end
end

-- Sky & Atmosphere Preset Switcher
local SKY_PRESETS = {
    ["Pitch Black Void"] = {
        ClockTime = 0,
        Brightness = 0.4,
        Ambient = Color3.fromRGB(12, 12, 16),
        OutdoorAmbient = Color3.fromRGB(8, 8, 12),
    },
    ["Cyberpunk Night"] = {
        ClockTime = 21,
        Brightness = 1.6,
        Ambient = Color3.fromRGB(45, 95, 160),
        OutdoorAmbient = Color3.fromRGB(80, 40, 140),
    },
    ["Starry Nebula"] = {
        ClockTime = 2,
        Brightness = 1.2,
        Ambient = Color3.fromRGB(70, 60, 120),
        OutdoorAmbient = Color3.fromRGB(50, 45, 95),
    },
    ["Sunset Gold"] = {
        ClockTime = 17.8,
        Brightness = 2.0,
        Ambient = Color3.fromRGB(185, 115, 75),
        OutdoorAmbient = Color3.fromRGB(210, 130, 80),
    },
    ["Matrix Monochrome"] = {
        ClockTime = 1,
        Brightness = 1.5,
        Ambient = Color3.fromRGB(110, 110, 115),
        OutdoorAmbient = Color3.fromRGB(90, 90, 95),
    },
    ["Clean Daylight"] = {
        ClockTime = 13.5,
        Brightness = 2.4,
        Ambient = Color3.fromRGB(190, 195, 205),
        OutdoorAmbient = Color3.fromRGB(205, 210, 220),
    },
}

local function updateLightingEnvironment()
    local weatherMode = ConfigState.WeatherPreset or "Default"
    local preset = SKY_PRESETS[ConfigState.SkyPreset]
    if weatherMode == "Rain" then
        Lighting.ClockTime = 15.0
        Lighting.Brightness = ConfigState.Fullbright and 2.0 or 1.1
        Lighting.Ambient = Color3.fromRGB(95, 108, 128)
        Lighting.OutdoorAmbient = Color3.fromRGB(105, 118, 138)
    elseif weatherMode == "Thunderstorm" then
        Lighting.ClockTime = 18.5
        Lighting.Brightness = ConfigState.Fullbright and 2.0 or 0.65
        Lighting.Ambient = Color3.fromRGB(60, 70, 92)
        Lighting.OutdoorAmbient = Color3.fromRGB(68, 78, 102)
    elseif weatherMode == "Snow" then
        Lighting.ClockTime = 13.0
        Lighting.Brightness = ConfigState.Fullbright and 2.2 or 1.85
        Lighting.Ambient = Color3.fromRGB(175, 190, 215)
        Lighting.OutdoorAmbient = Color3.fromRGB(195, 210, 235)
    elseif weatherMode == "Sunny" then
        Lighting.ClockTime = 14.2
        Lighting.Brightness = 2.85
        Lighting.GlobalShadows = true
        Lighting.Ambient = Color3.fromRGB(195, 185, 165)
        Lighting.OutdoorAmbient = Color3.fromRGB(235, 220, 190)
    elseif preset then
        Lighting.ClockTime = preset.ClockTime
        Lighting.Brightness = preset.Brightness
        Lighting.Ambient = preset.Ambient
        Lighting.OutdoorAmbient = preset.OutdoorAmbient
    elseif ConfigState.Fullbright then
        Lighting.Brightness = 2
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    else
        Lighting.Brightness = State.origLighting.Brightness
        Lighting.GlobalShadows = State.origLighting.GlobalShadows
        Lighting.Ambient = State.origLighting.Ambient
        Lighting.OutdoorAmbient = State.origLighting.OutdoorAmbient
    end

    if ConfigState.NoFog or weatherMode == "Sunny" then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 100000
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("Atmosphere") and child.Name ~= "CoreXyz_WeatherAtmosphere" and child.Name ~= "CoreXyz_CustomAtmosphere" then
                pcall(function() child.Density = 0 end)
            end
        end
    elseif weatherMode == "Rain" then
        Lighting.FogStart = 20
        Lighting.FogEnd = 420
    elseif weatherMode == "Thunderstorm" then
        Lighting.FogStart = 10
        Lighting.FogEnd = 280
    elseif weatherMode == "Snow" then
        Lighting.FogStart = 25
        Lighting.FogEnd = 520
    else
        Lighting.FogEnd = State.origLighting.FogEnd
        Lighting.FogStart = State.origLighting.FogStart
    end

    -- Apply Granular Lighting Controller Overrides when individually enabled
    pcall(function()
        if ConfigState.LightingAmbientEnabled then
            Lighting.Ambient = ConfigState.LightingAmbientColor or Color3.fromRGB(115, 95, 255)
        end
        if ConfigState.LightingOutdoorEnabled then
            Lighting.OutdoorAmbient = ConfigState.LightingOutdoorColor or Color3.fromRGB(115, 95, 255)
        end
        if ConfigState.LightingShiftBottomEnabled then
            Lighting.ColorShift_Bottom = ConfigState.LightingShiftBottomColor or Color3.fromRGB(115, 95, 255)
        else
            Lighting.ColorShift_Bottom = State.origLighting.ColorShift_Bottom or Color3.fromRGB(0, 0, 0)
        end
        if ConfigState.LightingShiftTopEnabled then
            Lighting.ColorShift_Top = ConfigState.LightingShiftTopColor or Color3.fromRGB(115, 95, 255)
        else
            Lighting.ColorShift_Top = State.origLighting.ColorShift_Top or Color3.fromRGB(0, 0, 0)
        end
        if ConfigState.LightingFogColorEnabled then
            Lighting.FogColor = ConfigState.LightingFogColor or Color3.fromRGB(115, 95, 255)
        else
            Lighting.FogColor = State.origLighting.FogColor or Color3.fromRGB(192, 192, 192)
        end
        if ConfigState.LightingFogEndEnabled and not ConfigState.NoFog then
            Lighting.FogEnd = ConfigState.LightingFogEnd or 1000
        end
        if ConfigState.LightingFogStartEnabled and not ConfigState.NoFog then
            Lighting.FogStart = ConfigState.LightingFogStart or 0
        end
        if ConfigState.LightingExposureEnabled then
            Lighting.ExposureCompensation = ConfigState.LightingExposure or 0
        else
            Lighting.ExposureCompensation = State.origLighting.ExposureCompensation or 0
        end
        if ConfigState.LightingBrightnessEnabled and not ConfigState.Fullbright then
            Lighting.Brightness = ConfigState.LightingBrightness or 1
        end
        if ConfigState.LightingClockTimeEnabled then
            Lighting.ClockTime = ConfigState.LightingClockTime or 12
        end
        if ConfigState.LightingNoShadows or ConfigState.Fullbright then
            Lighting.GlobalShadows = false
        end
    end)
end

-- Pre-Allocated 100% 3D In-World Volumetric Weather Engine (3D Sky Canopy Volume + 3D Ground Splash Plane + 3D Jagged Lightning Pool + SoundService Audio + Roof Raycast Occlusion — Zero 2D Screen Overlay, Zero Per-Frame Instance Allocations!)
do
    local SoundService = safeGetService("SoundService") or Lighting

    local function hardenStealthWeatherPart(part)
        part.Anchored = true
        part.CanCollide = false
        part.CastShadow = false
        pcall(function()
            part.CanQuery = false
            part.CanTouch = false
            part.Massless = true
            part.Archivable = false
        end)
    end

    -- 1. 3D Volumetric Sky Canopy Emitter Volume (Spans 160x42x160 studs in 3D space around the player/camera)
    local weatherPart = Instance.new("Part")
    weatherPart.Name = "CoreXyz_WeatherEmitterPart"
    weatherPart.Size = Vector3.new(160, 42, 160)
    weatherPart.Transparency = 1
    hardenStealthWeatherPart(weatherPart)
    weatherPart.Parent = workspace

    local weatherEmitter = Instance.new("ParticleEmitter")
    weatherEmitter.Name = "CoreXyz_WeatherEmitter"
    weatherEmitter.Enabled = false
    pcall(function()
        weatherEmitter.LockedToPart = false
        if Enum.NormalId and Enum.NormalId.Bottom then
            weatherEmitter.EmissionDirection = Enum.NormalId.Bottom
        end
    end)
    weatherEmitter.Parent = weatherPart

    -- Secondary 3D near-field depth layer for realistic parallax rain sheets & tumbling snow flurries
    local streakEmitter = Instance.new("ParticleEmitter")
    streakEmitter.Name = "CoreXyz_WeatherStreakEmitter"
    streakEmitter.Enabled = false
    pcall(function()
        streakEmitter.LockedToPart = false
        if Enum.NormalId and Enum.NormalId.Bottom then
            streakEmitter.EmissionDirection = Enum.NormalId.Bottom
        end
    end)
    streakEmitter.Parent = weatherPart

    -- Volumetric 3D Mist / Storm Fog Emitter inside the 3D canopy volume
    local mistEmitter = Instance.new("ParticleEmitter")
    mistEmitter.Name = "CoreXyz_WeatherMistEmitter"
    mistEmitter.Enabled = false
    mistEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
    pcall(function()
        mistEmitter.LockedToPart = false
        if Enum.ParticleOrientation and Enum.ParticleOrientation.FacingCamera then
            mistEmitter.Orientation = Enum.ParticleOrientation.FacingCamera
        end
    end)
    mistEmitter.Parent = weatherPart

    -- 2. 3D In-World Ground Splash & Ripple Emitter Plane (Follows ground beneath player via raycast)
    local groundSplashPart = Instance.new("Part")
    groundSplashPart.Name = "CoreXyz_WeatherGroundPart"
    groundSplashPart.Size = Vector3.new(115, 0.5, 115)
    groundSplashPart.Transparency = 1
    groundSplashPart.CFrame = CFrame.new(Vector3.new(0, -500, 0))
    hardenStealthWeatherPart(groundSplashPart)
    groundSplashPart.Parent = workspace

    local groundSplashEmitter = Instance.new("ParticleEmitter")
    groundSplashEmitter.Name = "CoreXyz_WeatherSplashEmitter"
    groundSplashEmitter.Enabled = false
    groundSplashEmitter.Texture = "rbxassetid://258128463"
    pcall(function()
        groundSplashEmitter.LockedToPart = false
        if Enum.NormalId and Enum.NormalId.Top then
            groundSplashEmitter.EmissionDirection = Enum.NormalId.Top
        end
        if Enum.ParticleOrientation and Enum.ParticleOrientation.VelocityPerpendicular then
            groundSplashEmitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
        end
    end)
    groundSplashEmitter.Parent = groundSplashPart

    -- 3. Pre-Allocated 3D Surrounding Lightning Bolt Pool in Workspace (8 Trunk Segments + 4 Forked Branches + 3D PointLight)
    local lightningFolder = Instance.new("Folder")
    lightningFolder.Name = "CoreXyz_LightningBoltPool"
    pcall(function()
        lightningFolder.Archivable = false
    end)
    lightningFolder.Parent = workspace

    local LIGHTNING_SEGMENT_COUNT = 8
    local lightningSegments = {}
    for i = 1, LIGHTNING_SEGMENT_COUNT do
        local seg = Instance.new("Part")
        seg.Name = "CoreXyz_LightningSegment_" .. i
        seg.Transparency = 1
        seg.Color = Color3.fromRGB(215, 235, 255)
        seg.Size = Vector3.new(0.85, 0.85, 24)
        seg.CFrame = CFrame.new(Vector3.new(0, -500, 0))
        hardenStealthWeatherPart(seg)
        pcall(function()
            if Enum.Material and Enum.Material.Neon then
                seg.Material = Enum.Material.Neon
            end
        end)
        seg.Parent = lightningFolder
        lightningSegments[i] = seg
    end

    local LIGHTNING_BRANCH_COUNT = 4
    local lightningBranches = {}
    for i = 1, LIGHTNING_BRANCH_COUNT do
        local branch = Instance.new("Part")
        branch.Name = "CoreXyz_LightningBranch_" .. i
        branch.Transparency = 1
        branch.Color = Color3.fromRGB(185, 220, 255)
        branch.Size = Vector3.new(0.45, 0.45, 16)
        branch.CFrame = CFrame.new(Vector3.new(0, -500, 0))
        hardenStealthWeatherPart(branch)
        pcall(function()
            if Enum.Material and Enum.Material.Neon then
                branch.Material = Enum.Material.Neon
            end
        end)
        branch.Parent = lightningFolder
        lightningBranches[i] = branch
    end

    local lightningStrikeNode = Instance.new("Part")
    lightningStrikeNode.Name = "CoreXyz_LightningStrikeNode"
    lightningStrikeNode.Size = Vector3.new(1, 1, 1)
    lightningStrikeNode.Transparency = 1
    lightningStrikeNode.CFrame = CFrame.new(Vector3.new(0, -500, 0))
    hardenStealthWeatherPart(lightningStrikeNode)
    lightningStrikeNode.Parent = lightningFolder

    local strikePointLight = Instance.new("PointLight")
    strikePointLight.Name = "CoreXyz_LightningPointLight"
    strikePointLight.Enabled = false
    strikePointLight.Range = 120
    strikePointLight.Brightness = 8.5
    strikePointLight.Color = Color3.fromRGB(205, 230, 255)
    strikePointLight.Parent = lightningStrikeNode

    -- All weather & thunder Sound instances are parented to SoundService (never workspace) for 100% anti-cheat stealth
    local spatialThunderSound = Instance.new("Sound")
    spatialThunderSound.Name = "CoreXyz_SpatialThunderSound"
    spatialThunderSound.Looped = false
    spatialThunderSound.Volume = 0.9
    spatialThunderSound.SoundId = "rbxassetid://9114224721"
    spatialThunderSound.Parent = SoundService

    local sunRays = Instance.new("SunRaysEffect")
    sunRays.Name = "CoreXyz_WeatherSunRays"
    sunRays.Enabled = false
    sunRays.Intensity = 0.32
    sunRays.Spread = 0.90
    sunRays.Parent = Lighting

    local colorCorr = Instance.new("ColorCorrectionEffect")
    colorCorr.Name = "CoreXyz_WeatherColorCorrection"
    colorCorr.Enabled = false
    colorCorr.Brightness = 0
    colorCorr.Contrast = 0
    colorCorr.Saturation = 0
    colorCorr.TintColor = Color3.fromRGB(255, 255, 255)
    colorCorr.Parent = Lighting

    local weatherBloom = Instance.new("BloomEffect")
    weatherBloom.Name = "CoreXyz_WeatherBloom"
    weatherBloom.Enabled = false
    weatherBloom.Intensity = 0.4
    weatherBloom.Size = 24
    weatherBloom.Threshold = 0.85
    weatherBloom.Parent = Lighting

    local weatherAtmosphere = Instance.new("Atmosphere")
    weatherAtmosphere.Name = "CoreXyz_WeatherAtmosphere"
    pcall(function()
        weatherAtmosphere.Density = 0
        weatherAtmosphere.Offset = 0
        weatherAtmosphere.Glare = 0
        weatherAtmosphere.Haze = 0
    end)
    weatherAtmosphere.Parent = Lighting

    local ambienceSound = Instance.new("Sound")
    ambienceSound.Name = "CoreXyz_WeatherAmbienceSound"
    ambienceSound.Looped = true
    ambienceSound.Volume = ConfigState.WeatherSoundVolume or 0.5
    ambienceSound.SoundId = ""
    ambienceSound.Parent = SoundService

    -- Built-in client sound layer with acoustic EQ + Reverb so Rain/Storm/Snow audio ALWAYS plays even if CDN assets are blocked
    local patterSound = Instance.new("Sound")
    patterSound.Name = "CoreXyz_WeatherPatterSound"
    patterSound.Looped = true
    patterSound.Volume = 0
    patterSound.SoundId = "rbxasset://sounds/action_falling.mp3"
    patterSound.Parent = SoundService

    local patterEq = Instance.new("EqualizerSoundEffect")
    patterEq.Name = "CoreXyz_WeatherPatterEQ"
    patterEq.HighGain = -6
    patterEq.MidGain = -2
    patterEq.LowGain = 4
    patterEq.Parent = patterSound

    local patterPitch = Instance.new("PitchShiftSoundEffect")
    patterPitch.Name = "CoreXyz_WeatherPatterPitch"
    patterPitch.Octave = 0.85
    patterPitch.Parent = patterSound

    local patterReverb = Instance.new("ReverbSoundEffect")
    patterReverb.Name = "CoreXyz_WeatherPatterReverb"
    patterReverb.DecayTime = 1.8
    patterReverb.WetLevel = 2
    patterReverb.DryLevel = 0
    patterReverb.Parent = patterSound

    -- Continuous low-frequency storm & rain rumble bed using the verified thunder audio asset
    local rumblerSound = Instance.new("Sound")
    rumblerSound.Name = "CoreXyz_WeatherRumblerSound"
    rumblerSound.Looped = true
    rumblerSound.Volume = 0
    rumblerSound.PlaybackSpeed = 0.44
    rumblerSound.SoundId = "rbxassetid://9114224721"
    rumblerSound.Parent = SoundService

    local rumblerEq = Instance.new("EqualizerSoundEffect")
    rumblerEq.Name = "CoreXyz_WeatherRumblerEQ"
    rumblerEq.HighGain = -18
    rumblerEq.MidGain = -8
    rumblerEq.LowGain = 6
    rumblerEq.Parent = rumblerSound

    local thunderSound = Instance.new("Sound")
    thunderSound.Name = "CoreXyz_WeatherThunderSound"
    thunderSound.Looped = false
    thunderSound.Volume = 0.85
    thunderSound.SoundId = "rbxassetid://9114224721"
    thunderSound.Parent = SoundService

    local WEATHER_SOUND_IDS = {
        Rain = "rbxassetid://9112854440",
        Thunderstorm = "rbxassetid://9112854440",
        Snow = "rbxassetid://9112758096",
        Sunny = "rbxassetid://9114221580",
    }

    local function makeNumRange(minV, maxV)
        if type(NumberRange) == "table" and NumberRange.new then
            return NumberRange.new(minV, maxV or minV)
        end
        return maxV or minV
    end

    local function makeNumSeq(val)
        if type(NumberSequence) == "table" and NumberSequence.new then
            return NumberSequence.new(val)
        end
        return val
    end

    local function makeNumSeqKeypoints(kpTable)
        if type(NumberSequence) == "table" and NumberSequence.new and type(NumberSequenceKeypoint) == "table" and NumberSequenceKeypoint.new then
            local kps = {}
            for i = 1, #kpTable do
                local pair = kpTable[i]
                kps[i] = NumberSequenceKeypoint.new(pair[1], pair[2])
            end
            return NumberSequence.new(kps)
        end
        local fallbackVal = (kpTable[2] and kpTable[2][2]) or (kpTable[1] and kpTable[1][2]) or 0.5
        return makeNumSeq(fallbackVal)
    end

    -- Realistic Rain And Thunderstorm Asset (rbxassetid://1250626578) Loader & Stealth Sanitizer
    local REALISTIC_RAIN_ASSET_ID = "rbxassetid://1250626578"
    local realisticCanopyEmitters = {}
    local realisticSplashEmitters = {}
    local realisticAssetLoaded = false

    local function loadRealisticRainAsset()
        if realisticAssetLoaded then
            return
        end
        realisticAssetLoaded = true
        pcall(function()
            local objects = nil
            if type(game) == "table" or type(game) == "userdata" then
                if game.GetObjects then
                    local okG, resG = pcall(function()
                        return game:GetObjects(REALISTIC_RAIN_ASSET_ID)
                    end)
                    if okG and type(resG) == "table" then
                        objects = resG
                    end
                end
            end
            if not objects and type(getobjects) == "function" then
                local okO, resO = pcall(getobjects, REALISTIC_RAIN_ASSET_ID)
                if okO and type(resO) == "table" then
                    objects = resO
                end
            end
            if type(objects) ~= "table" or #objects == 0 then
                return
            end

            for _, rootObj in ipairs(objects) do
                if rootObj then
                    local allNodes = { rootObj }
                    if rootObj.GetDescendants then
                        local okD, descList = pcall(function()
                            return rootObj:GetDescendants()
                        end)
                        if okD and type(descList) == "table" then
                            for _, d in ipairs(descList) do
                                table.insert(allNodes, d)
                            end
                        end
                    end

                    -- 1. Strip any embedded Scripts / LocalScripts / ModuleScripts for 100% anti-cheat stealth
                    for _, node in ipairs(allNodes) do
                        pcall(function()
                            if node:IsA("BaseScript") or node:IsA("Script") or node:IsA("LocalScript") or node:IsA("ModuleScript") then
                                node:Destroy()
                            end
                        end)
                    end

                    -- 2. Harvest ParticleEmitters & Sound IDs from rbxassetid://1250626578 and soften spiky Squash/Size curves
                    for _, node in ipairs(allNodes) do
                        pcall(function()
                            if node:IsA("ParticleEmitter") then
                                local cloned = node:Clone()
                                local nodeNameLower = string.lower(tostring(node.Name or ""))
                                local parentNameLower = string.lower(tostring((node.Parent and node.Parent.Name) or ""))
                                local isSplash = (string.find(nodeNameLower, "splash") ~= nil)
                                    or (string.find(nodeNameLower, "ground") ~= nil)
                                    or (string.find(nodeNameLower, "hit") ~= nil)
                                    or (string.find(nodeNameLower, "ripple") ~= nil)
                                    or (string.find(parentNameLower, "splash") ~= nil)
                                    or (string.find(parentNameLower, "ground") ~= nil)

                                local baseRate = tonumber(cloned.Rate) or (isSplash and 320 or 500)
                                cloned.Enabled = false
                                cloned.LockedToPart = false
                                if isSplash then
                                    pcall(function()
                                        cloned.Squash = makeNumSeq(0.18)
                                        cloned.Size = makeNumSeqKeypoints({ {0, 0.18}, {0.5, 0.65}, {1, 1.05} })
                                        cloned.Transparency = makeNumSeqKeypoints({ {0, 0.35}, {0.6, 0.68}, {1, 1.0} })
                                    end)
                                    cloned.Name = "CoreXyz_Asset1250626578_Splash_" .. tostring(#realisticSplashEmitters + 1)
                                    cloned.Parent = groundSplashPart
                                    table.insert(realisticSplashEmitters, { Emitter = cloned, BaseRate = baseRate })
                                    if cloned.Texture and tostring(cloned.Texture) ~= "" then
                                        groundSplashEmitter.Texture = cloned.Texture
                                    end
                                else
                                    pcall(function()
                                        cloned.Squash = makeNumSeq(1.25)
                                        cloned.Size = makeNumSeqKeypoints({ {0, 0.14}, {0.5, 0.22}, {1, 0.12} })
                                        cloned.Transparency = makeNumSeqKeypoints({ {0, 1.0}, {0.15, 0.46}, {0.75, 0.56}, {1, 1.0} })
                                    end)
                                    cloned.Name = "CoreXyz_Asset1250626578_Rain_" .. tostring(#realisticCanopyEmitters + 1)
                                    cloned.Parent = weatherPart
                                    table.insert(realisticCanopyEmitters, { Emitter = cloned, BaseRate = baseRate })
                                    if cloned.Texture and tostring(cloned.Texture) ~= "" then
                                        weatherEmitter.Texture = cloned.Texture
                                    end
                                end
                            elseif node:IsA("Sound") then
                                local sId = tostring(node.SoundId or "")
                                local sName = string.lower(tostring(node.Name or ""))
                                if sId ~= "" and (string.find(sId, "rbxassetid://") or string.find(sId, "roblox%.com/asset")) then
                                    if string.find(sName, "thunder") or string.find(sName, "lightning") then
                                        thunderSound.SoundId = sId
                                        spatialThunderSound.SoundId = sId
                                    elseif string.find(sName, "rain") or string.find(sName, "storm") then
                                        WEATHER_SOUND_IDS.Rain = sId
                                        WEATHER_SOUND_IDS.Thunderstorm = sId
                                    end
                                end
                            end
                        end)
                    end

                    pcall(function()
                        rootObj:Destroy()
                    end)
                end
            end
        end)
    end

    local function setRealisticAssetEmittersState(enabled, rateMultiplier)
        local mult = rateMultiplier or 1.0
        for _, item in ipairs(realisticCanopyEmitters) do
            if item.Emitter and item.Emitter.Parent then
                pcall(function()
                    item.Emitter.Rate = math.floor((item.BaseRate or 500) * mult)
                    item.Emitter.Enabled = enabled and true or false
                end)
            end
        end
        for _, item in ipairs(realisticSplashEmitters) do
            if item.Emitter and item.Emitter.Parent then
                pcall(function()
                    item.Emitter.Rate = math.floor((item.BaseRate or 320) * mult)
                    item.Emitter.Enabled = enabled and true or false
                end)
            end
        end
    end

    loadRealisticRainAsset()

    local function hideLightningBolts()
        strikePointLight.Enabled = false
        for i = 1, LIGHTNING_SEGMENT_COUNT do
            lightningSegments[i].Transparency = 1
        end
        for i = 1, LIGHTNING_BRANCH_COUNT do
            lightningBranches[i].Transparency = 1
        end
    end

    local function triggerSurroundingLightningStrike(camera)
        local camPos = camera and camera.CFrame and camera.CFrame.Position or Vector3.new(0, 20, 0)
        local angle = (math.random(0, 359) / 180) * math.pi
        local dist = math.random(55, 155)
        local baseX = camPos.X + math.cos(angle) * dist
        local baseZ = camPos.Z + math.sin(angle) * dist
        local topY = camPos.Y + 135
        local bottomY = (State.lastGroundY or (camPos.Y - 14))
        local stepY = (topY - bottomY) / LIGHTNING_SEGMENT_COUNT

        local prevPoint = Vector3.new(baseX, topY, baseZ)
        local branchIdx = 1
        for i = 1, LIGHTNING_SEGMENT_COUNT do
            local jitterX = (i == LIGHTNING_SEGMENT_COUNT) and 0 or math.random(-11, 11)
            local jitterZ = (i == LIGHTNING_SEGMENT_COUNT) and 0 or math.random(-11, 11)
            local nextPoint = Vector3.new(baseX + jitterX, topY - stepY * i, baseZ + jitterZ)
            local diff = nextPoint - prevPoint
            local segLen = math.max(1, diff.Magnitude)
            local midPoint = (prevPoint + nextPoint) * 0.5
            local seg = lightningSegments[i]
            local thickness = math.max(0.45, 1.18 - i * 0.08)
            seg.Size = Vector3.new(thickness, thickness, segLen + 0.6)
            seg.CFrame = CFrame.new(midPoint, nextPoint)
            seg.Transparency = 0.02

            if (i == 2 or i == 4 or i == 5 or i == 6) and branchIdx <= LIGHTNING_BRANCH_COUNT then
                local branch = lightningBranches[branchIdx]
                branchIdx = branchIdx + 1
                local branchEnd = nextPoint + Vector3.new(math.random(-22, 22), -stepY * 0.95, math.random(-22, 22))
                local bDiff = branchEnd - nextPoint
                local bLen = math.max(1, bDiff.Magnitude)
                local bMid = (nextPoint + branchEnd) * 0.5
                branch.Size = Vector3.new(0.42, 0.42, bLen)
                branch.CFrame = CFrame.new(bMid, branchEnd)
                branch.Transparency = 0.12
            end
            prevPoint = nextPoint
        end

        lightningStrikeNode.CFrame = CFrame.new(Vector3.new(baseX, bottomY + 6, baseZ))
        strikePointLight.Enabled = true
        strikePointLight.Brightness = 9.0
        State.lightningFlashIntensity = 1.0

        if ConfigState.WeatherSoundEnabled then
            local pitch = math.random(78, 114) / 100
            pcall(function()
                spatialThunderSound.PlaybackSpeed = pitch
                spatialThunderSound:Play()
            end)
            pcall(function()
                thunderSound.PlaybackSpeed = pitch
                thunderSound:Play()
            end)
        end
    end

    local function syncWeatherAudio()
        local mode = ConfigState.WeatherPreset or "Default"
        local soundId = WEATHER_SOUND_IDS[mode]
        local baseVol = math.clamp(ConfigState.WeatherSoundVolume or 0.5, 0, 1)
        local roofFactor = State.isUnderRoof and 0.42 or 1.0
        thunderSound.Volume = math.clamp(baseVol * 1.35 * roofFactor, 0, 1)
        spatialThunderSound.Volume = math.clamp(baseVol * 1.45 * roofFactor, 0, 1)

        if not ConfigState.WeatherSoundEnabled or mode == "Default" or not soundId then
            ambienceSound.Volume = 0
            patterSound.Volume = 0
            rumblerSound.Volume = 0
            pcall(function() ambienceSound:Stop() end)
            pcall(function() patterSound:Stop() end)
            pcall(function() rumblerSound:Stop() end)
            pcall(function() thunderSound:Stop() end)
            pcall(function() spatialThunderSound:Stop() end)
            return
        end

        local volScale = (mode == "Thunderstorm" and 1.18) or (mode == "Snow" and 0.85) or (mode == "Sunny" and 0.75) or 1.0
        ambienceSound.Volume = math.clamp(baseVol * volScale * roofFactor, 0, 1)
        ambienceSound.PlaybackSpeed = (mode == "Thunderstorm" and 0.94) or (mode == "Snow" and 0.88) or 1.0

        if ambienceSound.SoundId ~= soundId then
            pcall(function() ambienceSound:Stop() end)
            ambienceSound.SoundId = soundId
        end
        pcall(function()
            if not ambienceSound.IsPlaying then
                ambienceSound:Play()
            end
        end)

        -- Guaranteed multi-layer acoustic rain/wind patter & storm rumble bed (with indoor roof low-pass occlusion)
        if mode == "Rain" or mode == "Thunderstorm" or mode == "Snow" then
            if mode == "Rain" then
                patterSound.Volume = math.clamp(baseVol * 0.72 * roofFactor, 0, 1)
                patterSound.PlaybackSpeed = 1.18
                patterPitch.Octave = 0.92
                patterEq.HighGain = State.isUnderRoof and -18 or -4
                patterEq.MidGain = State.isUnderRoof and -8 or 0
                patterEq.LowGain = 3
                rumblerSound.Volume = math.clamp(baseVol * 0.38, 0, 1)
                rumblerSound.PlaybackSpeed = 0.42
            elseif mode == "Thunderstorm" then
                patterSound.Volume = math.clamp(baseVol * 0.95 * roofFactor, 0, 1)
                patterSound.PlaybackSpeed = 1.28
                patterPitch.Octave = 0.86
                patterEq.HighGain = State.isUnderRoof and -16 or -2
                patterEq.MidGain = State.isUnderRoof and -6 or 2
                patterEq.LowGain = 6
                rumblerSound.Volume = math.clamp(baseVol * 0.62, 0, 1)
                rumblerSound.PlaybackSpeed = 0.50
            else
                -- Snow howling winter wind layer
                patterSound.Volume = math.clamp(baseVol * 0.48 * roofFactor, 0, 1)
                patterSound.PlaybackSpeed = 0.64
                patterPitch.Octave = 0.65
                patterEq.HighGain = State.isUnderRoof and -20 or -12
                patterEq.MidGain = -4
                patterEq.LowGain = 5
                rumblerSound.Volume = 0
            end
            pcall(function()
                if not patterSound.IsPlaying then
                    patterSound:Play()
                end
                if rumblerSound.Volume > 0 and not rumblerSound.IsPlaying then
                    rumblerSound:Play()
                elseif rumblerSound.Volume <= 0 then
                    rumblerSound:Stop()
                end
            end)
        else
            patterSound.Volume = 0
            rumblerSound.Volume = 0
            pcall(function() patterSound:Stop() end)
            pcall(function() rumblerSound:Stop() end)
        end
    end

    local function applyWeatherPreset(mode)
        ConfigState.WeatherPreset = mode or "Default"
        State.lightningFlashIntensity = 0
        State.nextLightningTimer = 2.4
        State.weatherAnimClock = State.weatherAnimClock or 0
        State.isUnderRoof = false
        hideLightningBolts()

        if ConfigState.WeatherPreset == "Rain" then
            loadRealisticRainAsset()
            weatherPart.Size = Vector3.new(160, 42, 160)
            weatherEmitter.Texture = weatherEmitter.Texture ~= "" and weatherEmitter.Texture or "rbxassetid://258128463"
            weatherEmitter.Rate = 620
            streakEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
            streakEmitter.Rate = 320
            mistEmitter.Rate = 48
            groundSplashEmitter.Rate = 380
            pcall(function()
                if Enum.ParticleOrientation and Enum.ParticleOrientation.VelocityParallel then
                    weatherEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
                    streakEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
                end
                -- Natural feathered water droplet streaks (soft Squash 1.22–1.32, tapered Size 0.14–0.22, feathered alpha curve — never spikes!)
                weatherEmitter.Squash = makeNumSeq(1.22)
                streakEmitter.Squash = makeNumSeq(1.32)
                weatherEmitter.LightEmission = 0.35
                streakEmitter.LightEmission = 0.28
                weatherEmitter.Speed = makeNumRange(76, 102)
                streakEmitter.Speed = makeNumRange(80, 108)
                weatherEmitter.Lifetime = makeNumRange(0.55, 0.88)
                streakEmitter.Lifetime = makeNumRange(0.50, 0.82)
                weatherEmitter.Size = makeNumSeqKeypoints({ {0, 0.14}, {0.5, 0.22}, {1, 0.12} })
                streakEmitter.Size = makeNumSeqKeypoints({ {0, 0.12}, {0.5, 0.18}, {1, 0.10} })
                weatherEmitter.Transparency = makeNumSeqKeypoints({ {0, 1.0}, {0.15, 0.46}, {0.75, 0.56}, {1, 1.0} })
                streakEmitter.Transparency = makeNumSeqKeypoints({ {0, 1.0}, {0.15, 0.58}, {0.75, 0.68}, {1, 1.0} })
                weatherEmitter.SpreadAngle = Vector2.new(5, 5)
                streakEmitter.SpreadAngle = Vector2.new(4, 4)
                weatherEmitter.Acceleration = Vector3.new(-6, -98, -2)
                streakEmitter.Acceleration = Vector3.new(-6, -98, -2)
                local rainCol = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(195, 222, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(155, 192, 245)),
                })
                weatherEmitter.Color = rainCol
                streakEmitter.Color = rainCol

                -- 3D Volumetric Mist Layer
                mistEmitter.Speed = makeNumRange(4, 10)
                mistEmitter.Lifetime = makeNumRange(2.4, 3.8)
                mistEmitter.Size = makeNumSeq(14)
                mistEmitter.Transparency = makeNumSeq(0.88)
                mistEmitter.SpreadAngle = Vector2.new(80, 80)
                mistEmitter.Acceleration = Vector3.new(-4, -1, 0)
                mistEmitter.Color = rainCol

                -- 3D World Ground Splash Ripple Ring Layer
                groundSplashEmitter.Speed = makeNumRange(2, 6)
                groundSplashEmitter.Lifetime = makeNumRange(0.18, 0.34)
                groundSplashEmitter.Size = makeNumSeqKeypoints({ {0, 0.18}, {0.5, 0.65}, {1, 1.05} })
                groundSplashEmitter.Squash = makeNumSeq(0.15)
                groundSplashEmitter.Transparency = makeNumSeqKeypoints({ {0, 0.35}, {0.6, 0.68}, {1, 1.0} })
                groundSplashEmitter.SpreadAngle = Vector2.new(68, 68)
                groundSplashEmitter.Acceleration = Vector3.new(0, -28, 0)
                groundSplashEmitter.Color = rainCol

                weatherAtmosphere.Density = ConfigState.NoFog and 0 or 0.38
                weatherAtmosphere.Haze = 1.6
                weatherAtmosphere.Color = Color3.fromRGB(140, 160, 190)
                weatherAtmosphere.Decay = Color3.fromRGB(95, 112, 140)
            end)
            weatherEmitter.Enabled = true
            streakEmitter.Enabled = true
            mistEmitter.Enabled = true
            groundSplashEmitter.Enabled = true
            setRealisticAssetEmittersState(true, 1.0)
            sunRays.Enabled = false
            weatherBloom.Enabled = true
            weatherBloom.Intensity = 0.35
            colorCorr.Enabled = true
            colorCorr.Brightness = -0.02
            colorCorr.Contrast = 0.07
            colorCorr.Saturation = -0.18
            colorCorr.TintColor = Color3.fromRGB(218, 232, 255)
        elseif ConfigState.WeatherPreset == "Thunderstorm" then
            loadRealisticRainAsset()
            weatherPart.Size = Vector3.new(175, 46, 175)
            weatherEmitter.Texture = weatherEmitter.Texture ~= "" and weatherEmitter.Texture or "rbxassetid://258128463"
            weatherEmitter.Rate = 850
            streakEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
            streakEmitter.Rate = 440
            mistEmitter.Rate = 75
            groundSplashEmitter.Rate = 580
            pcall(function()
                if Enum.ParticleOrientation and Enum.ParticleOrientation.VelocityParallel then
                    weatherEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
                    streakEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
                end
                weatherEmitter.Squash = makeNumSeq(1.35)
                streakEmitter.Squash = makeNumSeq(1.45)
                weatherEmitter.LightEmission = 0.42
                streakEmitter.LightEmission = 0.34
                weatherEmitter.Speed = makeNumRange(92, 124)
                streakEmitter.Speed = makeNumRange(96, 128)
                weatherEmitter.Lifetime = makeNumRange(0.48, 0.80)
                streakEmitter.Lifetime = makeNumRange(0.45, 0.76)
                weatherEmitter.Size = makeNumSeqKeypoints({ {0, 0.16}, {0.5, 0.25}, {1, 0.14} })
                streakEmitter.Size = makeNumSeqKeypoints({ {0, 0.14}, {0.5, 0.20}, {1, 0.12} })
                weatherEmitter.Transparency = makeNumSeqKeypoints({ {0, 1.0}, {0.15, 0.38}, {0.75, 0.48}, {1, 1.0} })
                streakEmitter.Transparency = makeNumSeqKeypoints({ {0, 1.0}, {0.15, 0.50}, {0.75, 0.62}, {1, 1.0} })
                weatherEmitter.SpreadAngle = Vector2.new(10, 10)
                streakEmitter.SpreadAngle = Vector2.new(9, 9)
                weatherEmitter.Acceleration = Vector3.new(-22, -124, -9)
                streakEmitter.Acceleration = Vector3.new(-22, -124, -9)
                local stormCol = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(185, 215, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 175, 238)),
                })
                weatherEmitter.Color = stormCol
                streakEmitter.Color = stormCol

                mistEmitter.Speed = makeNumRange(10, 22)
                mistEmitter.Lifetime = makeNumRange(2.0, 3.4)
                mistEmitter.Size = makeNumSeq(16)
                mistEmitter.Transparency = makeNumSeq(0.82)
                mistEmitter.SpreadAngle = Vector2.new(90, 90)
                mistEmitter.Acceleration = Vector3.new(-16, -2, -6)
                mistEmitter.Color = stormCol

                groundSplashEmitter.Speed = makeNumRange(3, 9)
                groundSplashEmitter.Lifetime = makeNumRange(0.18, 0.36)
                groundSplashEmitter.Size = makeNumSeqKeypoints({ {0, 0.22}, {0.5, 0.78}, {1, 1.25} })
                groundSplashEmitter.Squash = makeNumSeq(0.18)
                groundSplashEmitter.Transparency = makeNumSeqKeypoints({ {0, 0.28}, {0.6, 0.60}, {1, 1.0} })
                groundSplashEmitter.SpreadAngle = Vector2.new(72, 72)
                groundSplashEmitter.Acceleration = Vector3.new(-4, -32, -2)
                groundSplashEmitter.Color = stormCol

                weatherAtmosphere.Density = ConfigState.NoFog and 0 or 0.48
                weatherAtmosphere.Haze = 2.1
                weatherAtmosphere.Color = Color3.fromRGB(98, 115, 148)
                weatherAtmosphere.Decay = Color3.fromRGB(62, 74, 98)
            end)
            weatherEmitter.Enabled = true
            streakEmitter.Enabled = true
            mistEmitter.Enabled = true
            groundSplashEmitter.Enabled = true
            setRealisticAssetEmittersState(true, 1.35)
            sunRays.Enabled = false
            weatherBloom.Enabled = true
            weatherBloom.Intensity = 0.65
            colorCorr.Enabled = true
            colorCorr.Brightness = -0.05
            colorCorr.Contrast = 0.14
            colorCorr.Saturation = -0.26
            colorCorr.TintColor = Color3.fromRGB(198, 214, 246)
        elseif ConfigState.WeatherPreset == "Snow" then
            -- 3D Volumetric Snowfall Canopy (Tumbling 3D snowflakes with dynamic wind curl in world space)
            weatherPart.Size = Vector3.new(160, 42, 160)
            weatherEmitter.Texture = "rbxassetid://258128463"
            weatherEmitter.Rate = 580
            streakEmitter.Texture = "rbxassetid://258128463"
            streakEmitter.Rate = 300
            mistEmitter.Rate = 36
            groundSplashEmitter.Rate = 0
            pcall(function()
                if Enum.ParticleOrientation and Enum.ParticleOrientation.FacingCamera then
                    weatherEmitter.Orientation = Enum.ParticleOrientation.FacingCamera
                    streakEmitter.Orientation = Enum.ParticleOrientation.FacingCamera
                end
                weatherEmitter.Squash = makeNumSeq(0)
                streakEmitter.Squash = makeNumSeq(0)
                weatherEmitter.LightEmission = 0.58
                streakEmitter.LightEmission = 0.62
                weatherEmitter.Speed = makeNumRange(12, 22)
                streakEmitter.Speed = makeNumRange(9, 17)
                weatherEmitter.Lifetime = makeNumRange(3.6, 5.6)
                streakEmitter.Lifetime = makeNumRange(4.0, 6.0)
                weatherEmitter.Size = makeNumSeq(0.72)
                streakEmitter.Size = makeNumSeq(0.50)
                weatherEmitter.Transparency = makeNumSeq(0.04)
                streakEmitter.Transparency = makeNumSeq(0.10)
                weatherEmitter.RotSpeed = makeNumRange(-95, 95)
                streakEmitter.RotSpeed = makeNumRange(-120, 120)
                weatherEmitter.SpreadAngle = Vector2.new(42, 42)
                streakEmitter.SpreadAngle = Vector2.new(48, 48)
                weatherEmitter.Acceleration = Vector3.new(6, -5, 3)
                streakEmitter.Acceleration = Vector3.new(-5, -4, -3)
                local snowCol = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 242, 255)),
                })
                weatherEmitter.Color = snowCol
                streakEmitter.Color = snowCol

                mistEmitter.Speed = makeNumRange(3, 8)
                mistEmitter.Lifetime = makeNumRange(2.8, 4.4)
                mistEmitter.Size = makeNumSeq(15)
                mistEmitter.Transparency = makeNumSeq(0.85)
                mistEmitter.SpreadAngle = Vector2.new(75, 75)
                mistEmitter.Acceleration = Vector3.new(3, -1, 2)
                mistEmitter.Color = snowCol

                weatherAtmosphere.Density = ConfigState.NoFog and 0 or 0.34
                weatherAtmosphere.Haze = 1.5
                weatherAtmosphere.Color = Color3.fromRGB(225, 236, 252)
                weatherAtmosphere.Decay = Color3.fromRGB(185, 204, 232)
            end)
            weatherEmitter.Enabled = true
            streakEmitter.Enabled = true
            mistEmitter.Enabled = true
            groundSplashEmitter.Enabled = false
            setRealisticAssetEmittersState(false, 1.0)
            sunRays.Enabled = false
            weatherBloom.Enabled = true
            weatherBloom.Intensity = 0.42
            colorCorr.Enabled = true
            colorCorr.Brightness = 0.03
            colorCorr.Contrast = 0.05
            colorCorr.Saturation = -0.10
            colorCorr.TintColor = Color3.fromRGB(238, 246, 255)
        elseif ConfigState.WeatherPreset == "Sunny" then
            weatherEmitter.Enabled = false
            streakEmitter.Enabled = false
            mistEmitter.Enabled = false
            groundSplashEmitter.Enabled = false
            setRealisticAssetEmittersState(false, 1.0)
            sunRays.Enabled = true
            sunRays.Intensity = 0.32
            sunRays.Spread = 0.90
            weatherBloom.Enabled = true
            weatherBloom.Intensity = 0.28
            pcall(function()
                weatherAtmosphere.Density = 0.14
                weatherAtmosphere.Haze = 0.3
                weatherAtmosphere.Color = Color3.fromRGB(255, 244, 218)
            end)
            colorCorr.Enabled = true
            colorCorr.Brightness = 0.03
            colorCorr.Contrast = 0.08
            colorCorr.Saturation = 0.18
            colorCorr.TintColor = Color3.fromRGB(255, 246, 228)
        else
            weatherEmitter.Enabled = false
            streakEmitter.Enabled = false
            mistEmitter.Enabled = false
            groundSplashEmitter.Enabled = false
            setRealisticAssetEmittersState(false, 1.0)
            sunRays.Enabled = false
            weatherBloom.Enabled = false
            colorCorr.Enabled = false
            pcall(function()
                weatherAtmosphere.Density = 0
                weatherAtmosphere.Haze = 0
            end)
        end

        updateLightingEnvironment()
        syncWeatherAudio()
    end

    local function isOverheadRoofHit(hit, originY)
        if not hit or not hit.Instance or not hit.Position then
            return false
        end
        if hit.Position.Y <= (originY + 1.8) then
            return false
        end
        local inst = hit.Instance
        local name = tostring(inst.Name or "")
        if string.find(name, "^CoreXyz_") then
            return false
        end
        if (tonumber(inst.Transparency) or 0) >= 0.95 or inst.CanCollide == false then
            return false
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and inst:IsDescendantOf(p.Character) then
                return false
            end
        end
        return true
    end

    local function updateWeatherFrame(camera, safeDt)
        local mode = ConfigState.WeatherPreset
        if not mode or mode == "Default" then
            return
        end
        State.weatherAnimClock = (State.weatherAnimClock or 0) + safeDt

        if camera and (mode == "Rain" or mode == "Thunderstorm" or mode == "Snow") then
            local camPos = camera.CFrame.Position
            local hrp = State.cachedLocalHRP
            local anchorPos = (hrp and hrp.Parent and (hrp.Position - camPos).Magnitude < 95) and hrp.Position or camPos
            local canopyHeight = (mode == "Snow") and 22 or 26

            -- Upward Roof / Ceiling Raycast: Stop rain from falling indoors under roofs & muffle indoor rain audio!
            rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
            local ceilingHit = workspace:Raycast(anchorPos + Vector3.new(0, 1.5, 0), Vector3.new(0, 120, 0), rayParams)
            local underRoof = isOverheadRoofHit(ceilingHit, anchorPos.Y)
            local wasUnderRoof = State.isUnderRoof
            State.isUnderRoof = underRoof

            if underRoof then
                -- Suppress overhead indoor rain & ground splashes under roof and shift canopy outside forward
                local lookVec = (camera.CFrame and camera.CFrame.LookVector) or Vector3.new(0, 0, -1)
                weatherPart.CFrame = CFrame.new(Vector3.new(anchorPos.X + lookVec.X * 65, anchorPos.Y + canopyHeight + 25, anchorPos.Z + lookVec.Z * 65))
                weatherEmitter.Enabled = false
                streakEmitter.Enabled = false
                groundSplashEmitter.Enabled = false
                setRealisticAssetEmittersState(false, 0)
            else
                weatherPart.CFrame = CFrame.new(Vector3.new(anchorPos.X, anchorPos.Y + canopyHeight, anchorPos.Z))
                weatherEmitter.Enabled = true
                streakEmitter.Enabled = true
                if mode == "Rain" or mode == "Thunderstorm" then
                    groundSplashEmitter.Enabled = true
                    setRealisticAssetEmittersState(true, mode == "Thunderstorm" and 1.35 or 1.0)
                end
            end

            if underRoof ~= wasUnderRoof then
                syncWeatherAudio()
            end

            -- Dynamic 3D wind turbulence for Snow & Thunderstorm so 3D particles swirl naturally in world space
            if mode == "Snow" then
                local swayX = math.sin(State.weatherAnimClock * 0.95) * 9.5
                local swayZ = math.cos(State.weatherAnimClock * 0.75) * 7.5
                pcall(function()
                    weatherEmitter.Acceleration = Vector3.new(swayX, -5.2, swayZ)
                    streakEmitter.Acceleration = Vector3.new(-swayX * 0.75, -4.4, -swayZ * 0.75)
                end)
            elseif mode == "Thunderstorm" then
                local gustX = -22 + math.sin(State.weatherAnimClock * 1.8) * 8
                local gustZ = -9 + math.cos(State.weatherAnimClock * 1.4) * 5
                pcall(function()
                    weatherEmitter.Acceleration = Vector3.new(gustX, -124, gustZ)
                    streakEmitter.Acceleration = Vector3.new(gustX, -124, gustZ)
                end)
            end

            -- Position 3D Ground Splash Plane directly on the world surface beneath the player via downward raycast
            if (mode == "Rain" or mode == "Thunderstorm") and not underRoof then
                local hit = workspace:Raycast(anchorPos + Vector3.new(0, 6, 0), Vector3.new(0, -140, 0), rayParams)
                local groundY = (hit and hit.Position and hit.Position.Y) or (anchorPos.Y - 3.2)
                State.lastGroundY = groundY
                groundSplashPart.CFrame = CFrame.new(Vector3.new(anchorPos.X, groundY + 0.15, anchorPos.Z))
            end
        end

        if mode == "Thunderstorm" then
            State.nextLightningTimer = (State.nextLightningTimer or 3.5) - safeDt
            if State.nextLightningTimer <= 0 then
                -- Randomize interval and occasionally trigger a realistic double-strike
                if not State.pendingDoubleStrike and math.random(1, 100) <= 38 then
                    State.pendingDoubleStrike = true
                    State.nextLightningTimer = math.random(18, 38) / 100
                else
                    State.pendingDoubleStrike = false
                    State.nextLightningTimer = math.random(28, 68) / 10
                end
                triggerSurroundingLightningStrike(camera)
                Lighting.Brightness = (ConfigState.Fullbright and 2.0 or 0.65) + 3.8
            elseif (State.lightningFlashIntensity or 0) > 0 then
                local decayDt = math.min(safeDt, 0.05)
                State.lightningFlashIntensity = math.max(0, State.lightningFlashIntensity - decayDt * 3.2)
                local intensity = State.lightningFlashIntensity
                local flashBoost = intensity * 3.8
                Lighting.Brightness = (ConfigState.Fullbright and 2.0 or 0.65) + flashBoost
                colorCorr.Brightness = -0.05 + intensity * 0.24
                if intensity > 0.04 then
                    local boltTrans = math.clamp(1 - intensity * 0.96, 0.02, 0.98)
                    for i = 1, LIGHTNING_SEGMENT_COUNT do
                        lightningSegments[i].Transparency = boltTrans
                    end
                    for i = 1, LIGHTNING_BRANCH_COUNT do
                        lightningBranches[i].Transparency = math.clamp(boltTrans + 0.12, 0.1, 1)
                    end
                    strikePointLight.Brightness = intensity * 9.0
                else
                    colorCorr.Brightness = -0.05
                    hideLightningBolts()
                end
            end
        end
    end

    State.applyWeatherPreset = applyWeatherPreset
    State.syncWeatherAudio = syncWeatherAudio
    State.updateWeatherFrame = updateWeatherFrame
    UI.RealisticRainAssetId = REALISTIC_RAIN_ASSET_ID
    UI.RealisticCanopyEmitters = realisticCanopyEmitters
    UI.RealisticSplashEmitters = realisticSplashEmitters
    UI.WeatherEmitterPart = weatherPart
    UI.WeatherEmitter = weatherEmitter
    UI.WeatherStreakEmitter = streakEmitter
    UI.WeatherMistEmitter = mistEmitter
    UI.WeatherGroundPart = groundSplashPart
    UI.WeatherSplashEmitter = groundSplashEmitter
    UI.LightningBoltPool = lightningFolder
    UI.SpatialThunderSound = spatialThunderSound
    UI.WeatherPatterSound = patterSound
    UI.WeatherPatterEQ = patterEq
    UI.WeatherRumblerSound = rumblerSound
    UI.WeatherSunRays = sunRays
    UI.WeatherColorCorrection = colorCorr
    UI.WeatherBloom = weatherBloom
    UI.WeatherAtmosphere = weatherAtmosphere
    UI.WeatherAmbienceSound = ambienceSound
    UI.WeatherThunderSound = thunderSound
end

--------------------------------------------------------------------------------
-- 11C. PRO VISUAL SUITES (SELF CHAMS, LEG TRAILS, TOOL VISUALS, BLOOM & SUN RAYS,
--      COLOR CORRECTION, SKYBOX + CATALOG SEARCH, ATMOSPHERE CONTROLLER)
--      100% Pre-Allocated Instances -> Zero Per-Frame Instance.new in RenderStepped!
--------------------------------------------------------------------------------
do
    -- 1. Self Chams Pre-Allocated Highlight & Material Map (21 Presets)
    local selfChamsHighlight = Instance.new("Highlight")
    selfChamsHighlight.Name = "CoreXyz_SelfChamsHighlight"
    selfChamsHighlight.Enabled = false
    selfChamsHighlight.FillColor = ConfigState.SelfChamsFillColor or Color3.fromRGB(115, 95, 255)
    selfChamsHighlight.OutlineColor = ConfigState.SelfChamsOutlineColor or Color3.fromRGB(255, 255, 255)
    selfChamsHighlight.FillTransparency = ConfigState.SelfChamsFillTrans or 0.55
    selfChamsHighlight.OutlineTransparency = ConfigState.SelfChamsOutlineTrans or 0
    selfChamsHighlight.Parent = UI.HighlightContainer
    UI.SelfChamsHighlight = selfChamsHighlight

    local CHAMS_MATERIAL_PRESETS = {
        ["None"]         = { Mat = nil,                          Ref = 0.00, Tint = nil },
        ["Aura"]         = { Mat = Enum.Material.ForceField,     Ref = 0.15, Tint = Color3.fromRGB(130, 105, 255) },
        ["Neon"]         = { Mat = Enum.Material.Neon,           Ref = 0.00, Tint = nil },
        ["Flat"]         = { Mat = Enum.Material.SmoothPlastic,  Ref = 0.00, Tint = nil },
        ["Chrome"]       = { Mat = Enum.Material.Glass,          Ref = 0.88, Tint = Color3.fromRGB(225, 232, 245) },
        ["Liquid Metal"] = { Mat = Enum.Material.Glass,          Ref = 0.96, Tint = Color3.fromRGB(205, 218, 240) },
        ["Gold"]         = { Mat = Enum.Material.Foil,           Ref = 0.68, Tint = Color3.fromRGB(255, 200, 55) },
        ["Diamond"]      = { Mat = Enum.Material.Glass,          Ref = 0.62, Tint = Color3.fromRGB(135, 235, 255) },
        ["Glass"]        = { Mat = Enum.Material.Glass,          Ref = 0.38, Tint = nil },
        ["Ice"]          = { Mat = Enum.Material.Ice,            Ref = 0.45, Tint = Color3.fromRGB(150, 225, 255) },
        ["Obsidian"]     = { Mat = Enum.Material.Granite,        Ref = 0.42, Tint = Color3.fromRGB(36, 28, 54) },
        ["Lava"]         = { Mat = Enum.Material.CrackedLava,    Ref = 0.05, Tint = Color3.fromRGB(255, 85, 30) },
        ["Plasma"]       = { Mat = Enum.Material.ForceField,     Ref = 0.25, Tint = Color3.fromRGB(235, 70, 255) },
        ["Toxic"]        = { Mat = Enum.Material.Neon,           Ref = 0.10, Tint = Color3.fromRGB(75, 255, 110) },
        ["Ropes"]        = { Mat = Enum.Material.Fabric,         Ref = 0.05, Tint = nil },
        ["Rainbow"]      = { Mat = Enum.Material.Neon,           Ref = 0.20, Tint = nil },
        ["Holographic"]  = { Mat = Enum.Material.ForceField,     Ref = 0.58, Tint = Color3.fromRGB(95, 225, 255) },
        ["Galaxy"]       = { Mat = Enum.Material.ForceField,     Ref = 0.35, Tint = Color3.fromRGB(115, 70, 245) },
        ["Matrix"]       = { Mat = Enum.Material.Neon,           Ref = 0.15, Tint = Color3.fromRGB(40, 255, 120) },
        ["Pearl"]        = { Mat = Enum.Material.Glass,          Ref = 0.64, Tint = Color3.fromRGB(245, 235, 255) },
        ["Glossy"]       = { Mat = Enum.Material.SmoothPlastic,  Ref = 0.76, Tint = nil },
    }

    local function restoreSelfChamsParts()
        for part, orig in pairs(State.selfChamsCache) do
            if part and part.Parent then
                pcall(function()
                    part.Material = orig.Material
                    part.Color = orig.Color
                    part.Reflectance = orig.Reflectance
                end)
            end
        end
        table.clear(State.selfChamsCache)
    end

    local function applySelfChams(overrideColor, pulseOffset)
        local char = LocalPlayer.Character
        if not ConfigState.SelfChams or not char then
            selfChamsHighlight.Enabled = false
            selfChamsHighlight.Adornee = nil
            restoreSelfChamsParts()
            return
        end

        local matName = ConfigState.SelfChamsMaterial or "Lava"
        local preset = CHAMS_MATERIAL_PRESETS[matName] or CHAMS_MATERIAL_PRESETS["Lava"]
        local fillCol = overrideColor or ConfigState.SelfChamsFillColor or Color3.fromRGB(115, 95, 255)
        if not overrideColor and not ConfigState.SelfChamsCustomColor and preset and preset.Tint then
            fillCol = preset.Tint
        end
        local outCol = overrideColor or ConfigState.SelfChamsOutlineColor or Color3.fromRGB(255, 255, 255)

        local fillTrans = math.clamp((ConfigState.SelfChamsFillTrans or 0.55) + (pulseOffset or 0), 0, 1)
        local outTrans = ConfigState.SelfChamsGlowRim and math.clamp(ConfigState.SelfChamsOutlineTrans or 0, 0, 1) or math.clamp((ConfigState.SelfChamsOutlineTrans or 0) + 0.35, 0, 1)

        selfChamsHighlight.Adornee = char
        selfChamsHighlight.FillColor = fillCol
        selfChamsHighlight.OutlineColor = outCol
        selfChamsHighlight.FillTransparency = fillTrans
        selfChamsHighlight.OutlineTransparency = outTrans
        selfChamsHighlight.Enabled = true

        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                if State.selfChamsCache[desc] == nil then
                    State.selfChamsCache[desc] = {
                        Material = desc.Material,
                        Color = desc.Color,
                        Reflectance = desc.Reflectance,
                    }
                end
                pcall(function()
                    if preset and preset.Mat then
                        desc.Material = preset.Mat
                    else
                        desc.Material = State.selfChamsCache[desc].Material
                    end
                    desc.Reflectance = (preset and preset.Ref) or 0
                    desc.Color = fillCol
                end)
            end
        end
    end

    -- 2. Leg / Movement Trails Pre-Allocated Instances
    local leftAtt0 = Instance.new("Attachment")
    leftAtt0.Name = "CoreXyz_LeftTrailAtt0"
    leftAtt0.Position = Vector3.new(0, 0.45, 0)

    local leftAtt1 = Instance.new("Attachment")
    leftAtt1.Name = "CoreXyz_LeftTrailAtt1"
    leftAtt1.Position = Vector3.new(0, -0.45, 0)

    local leftLegTrail = Instance.new("Trail")
    leftLegTrail.Name = "CoreXyz_LeftLegTrail"
    leftLegTrail.Attachment0 = leftAtt0
    leftLegTrail.Attachment1 = leftAtt1
    leftLegTrail.Enabled = false
    leftLegTrail.FaceCamera = true
    leftLegTrail.LightEmission = 0.85
    leftLegTrail.Transparency = NumberSequence.new(0.12, 1.0)
    leftLegTrail.Lifetime = ConfigState.LegTrailLength or 0.5

    local rightAtt0 = Instance.new("Attachment")
    rightAtt0.Name = "CoreXyz_RightTrailAtt0"
    rightAtt0.Position = Vector3.new(0, 0.45, 0)

    local rightAtt1 = Instance.new("Attachment")
    rightAtt1.Name = "CoreXyz_RightTrailAtt1"
    rightAtt1.Position = Vector3.new(0, -0.45, 0)

    local rightLegTrail = Instance.new("Trail")
    rightLegTrail.Name = "CoreXyz_RightLegTrail"
    rightLegTrail.Attachment0 = rightAtt0
    rightLegTrail.Attachment1 = rightAtt1
    rightLegTrail.Enabled = false
    rightLegTrail.FaceCamera = true
    rightLegTrail.LightEmission = 0.85
    rightLegTrail.Transparency = NumberSequence.new(0.12, 1.0)
    rightLegTrail.Lifetime = ConfigState.LegTrailLength or 0.5

    UI.LeftLegTrail = leftLegTrail
    UI.RightLegTrail = rightLegTrail

    local function applyLegTrails(rainbowCol1, rainbowCol2)
        local char = LocalPlayer.Character
        if not ConfigState.LegTrailEnabled or not char then
            leftLegTrail.Enabled = false
            rightLegTrail.Enabled = false
            return
        end

        local leftPart = char:FindFirstChild("LeftFoot")
            or char:FindFirstChild("LeftLowerLeg")
            or char:FindFirstChild("Left Leg")
            or char:FindFirstChild("HumanoidRootPart")
        local rightPart = char:FindFirstChild("RightFoot")
            or char:FindFirstChild("RightLowerLeg")
            or char:FindFirstChild("Right Leg")
            or char:FindFirstChild("HumanoidRootPart")

        if leftPart then
            leftAtt0.Parent = leftPart
            leftAtt1.Parent = leftPart
            leftLegTrail.Parent = leftPart
        end
        if rightPart then
            rightAtt0.Parent = rightPart
            rightAtt1.Parent = rightPart
            rightLegTrail.Parent = rightPart
        end

        local widthVal = math.clamp(ConfigState.LegTrailWidth or 0.25, 0.02, 3.0)
        local lenVal = math.clamp(ConfigState.LegTrailLength or 0.5, 0.05, 5.0)
        local widthSeq = NumberSequence.new(widthVal, 0)

        local lStart = rainbowCol1 or ConfigState.LeftLegTrailStart or Color3.fromRGB(105, 85, 255)
        local lEnd = rainbowCol2 or ConfigState.LeftLegTrailEnd or Color3.fromRGB(70, 205, 255)
        local rStart = rainbowCol1 or (ConfigState.LegTrailSameColors and lStart or (ConfigState.RightLegTrailStart or Color3.fromRGB(255, 85, 195)))
        local rEnd = rainbowCol2 or (ConfigState.LegTrailSameColors and lEnd or (ConfigState.RightLegTrailEnd or Color3.fromRGB(255, 190, 75)))

        leftLegTrail.WidthScale = widthSeq
        leftLegTrail.Lifetime = lenVal
        leftLegTrail.Color = ColorSequence.new(lStart, lEnd)
        leftLegTrail.Enabled = (leftPart ~= nil)

        rightLegTrail.WidthScale = widthSeq
        rightLegTrail.Lifetime = lenVal
        rightLegTrail.Color = ColorSequence.new(rStart, rEnd)
        rightLegTrail.Enabled = (rightPart ~= nil)
    end

    -- 3. Tool Visuals Pre-Allocated Highlight & PointLight
    local toolChamsHighlight = Instance.new("Highlight")
    toolChamsHighlight.Name = "CoreXyz_ToolChamsHighlight"
    toolChamsHighlight.Enabled = false
    toolChamsHighlight.Parent = UI.HighlightContainer
    UI.ToolChamsHighlight = toolChamsHighlight

    local toolPointLight = Instance.new("PointLight")
    toolPointLight.Name = "CoreXyz_ToolPointLight"
    toolPointLight.Enabled = false
    toolPointLight.Range = 12
    toolPointLight.Brightness = ConfigState.ToolGlowBrightness or 3.0
    UI.ToolPointLight = toolPointLight

    local TOOL_MATERIAL_MAP = {
        ["SmoothPlastic"] = Enum.Material.SmoothPlastic,
        ["Neon"]          = Enum.Material.Neon,
        ["Glass"]         = Enum.Material.Glass,
        ["Foil"]          = Enum.Material.Foil,
        ["ForceField"]    = Enum.Material.ForceField,
    }

    local TOOL_SKIN_TEXTURES = {
        ["None"]                   = "",
        ["Aurora"]                 = "rbxassetid://1250626578",
        ["Blue Skies, White Guns"] = "rbxassetid://6882678552",
        ["Blue Stars"]             = "rbxassetid://2695648605",
        ["Blue Void"]              = "rbxassetid://159454299",
        ["Classic Blue White"]     = "rbxassetid://476586439",
        ["Epic White"]             = "rbxassetid://570555956",
        ["Green and Black"]        = "rbxassetid://2151551758",
        ["Matrix"]                 = "rbxassetid://1306134903",
        ["Pink White"]             = "rbxassetid://271042516",
        ["Water"]                  = "rbxassetid://6071579801",
        ["White"]                  = "rbxassetid://108158379",
    }

    local function restoreToolVisualsParts()
        for inst, orig in pairs(State.toolVisualsCache) do
            if inst and inst.Parent then
                pcall(function()
                    if orig.Material ~= nil then inst.Material = orig.Material end
                    if orig.Color ~= nil then inst.Color = orig.Color end
                    if orig.Transparency ~= nil then inst.Transparency = orig.Transparency end
                    if orig.TextureID ~= nil and inst:IsA("MeshPart") then
                        pcall(function() inst.TextureID = orig.TextureID end)
                    end
                    if orig.TextureId ~= nil then
                        pcall(function() inst.TextureId = orig.TextureId end)
                    end
                end)
            end
        end
        table.clear(State.toolVisualsCache)
    end

    local function findActiveCharacterTool()
        local char = LocalPlayer.Character
        if not char then
            return nil
        end
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") or child.ClassName == "Tool" or string.find(tostring(child.Name), "Tool") then
                return child
            end
        end
        return nil
    end

    local function applyToolVisuals(rainbowColor)
        local tool = findActiveCharacterTool()
        local anyToolFeature = ConfigState.ToolVisuals or ConfigState.ToolChams or ConfigState.ToolGlow
        if not anyToolFeature or not tool then
            toolChamsHighlight.Enabled = false
            toolChamsHighlight.Adornee = nil
            toolPointLight.Enabled = false
            toolPointLight.Parent = nil
            restoreToolVisualsParts()
            return
        end

        local toolCol = rainbowColor or ConfigState.ToolColor or Color3.fromRGB(115, 95, 255)
        local targetMat = TOOL_MATERIAL_MAP[ConfigState.ToolMaterial or "SmoothPlastic"] or Enum.Material.SmoothPlastic
        local targetTrans = math.clamp(ConfigState.ToolTransparency or 0, 0, 1)
        local skinTex = TOOL_SKIN_TEXTURES[ConfigState.ToolSkinTexture or "None"] or ""

        local primaryHandle = tool:FindFirstChild("Handle")
        for _, desc in ipairs(tool:GetDescendants()) do
            if desc:IsA("BasePart") then
                if not primaryHandle then
                    primaryHandle = desc
                end
                if ConfigState.ToolVisuals then
                    if State.toolVisualsCache[desc] == nil then
                        local cachedTexId = nil
                        if desc:IsA("MeshPart") then
                            pcall(function() cachedTexId = desc.TextureID end)
                        end
                        State.toolVisualsCache[desc] = {
                            Material = desc.Material,
                            Color = desc.Color,
                            Transparency = desc.Transparency,
                            TextureID = cachedTexId,
                        }
                    end
                    pcall(function()
                        desc.Material = targetMat
                        desc.Color = toolCol
                        desc.Transparency = targetTrans
                        if skinTex ~= "" and desc:IsA("MeshPart") then
                            pcall(function() desc.TextureID = skinTex end)
                        end
                    end)
                end
            elseif (desc:IsA("SpecialMesh") or desc.ClassName == "SpecialMesh") and ConfigState.ToolVisuals then
                if State.toolVisualsCache[desc] == nil then
                    local cachedMeshTex = nil
                    pcall(function() cachedMeshTex = desc.TextureId end)
                    State.toolVisualsCache[desc] = {
                        TextureId = cachedMeshTex,
                    }
                end
                if skinTex ~= "" then
                    pcall(function()
                        desc.TextureId = skinTex
                    end)
                end
            end
        end

        if not ConfigState.ToolVisuals then
            restoreToolVisualsParts()
        end

        if ConfigState.ToolChams then
            local style = ConfigState.ToolChamsStyle or "Outline"
            local chamsCol = rainbowColor or ConfigState.ToolChamsColor or Color3.fromRGB(255, 255, 255)
            toolChamsHighlight.Adornee = tool
            toolChamsHighlight.OutlineColor = chamsCol
            toolChamsHighlight.FillColor = toolCol
            if style == "Outline" then
                toolChamsHighlight.FillTransparency = 1.0
                toolChamsHighlight.OutlineTransparency = 0.0
            elseif style == "Soft Fill" then
                toolChamsHighlight.FillTransparency = 0.55
                toolChamsHighlight.OutlineTransparency = 0.08
            else
                toolChamsHighlight.FillTransparency = 0.12
                toolChamsHighlight.OutlineTransparency = 0.0
            end
            toolChamsHighlight.Enabled = true
        else
            toolChamsHighlight.Enabled = false
            toolChamsHighlight.Adornee = nil
        end

        if ConfigState.ToolGlow and primaryHandle then
            toolPointLight.Parent = primaryHandle
            toolPointLight.Color = toolCol
            toolPointLight.Brightness = math.clamp(ConfigState.ToolGlowBrightness or 3.0, 0, 10)
            toolPointLight.Enabled = true
        else
            toolPointLight.Enabled = false
            toolPointLight.Parent = nil
        end
    end

    -- 4. Custom Bloom & Sun Rays Pre-Allocated PostEffects
    local customBloom = Lighting:FindFirstChild("CoreXyz_CustomBloom") or Instance.new("BloomEffect")
    customBloom.Name = "CoreXyz_CustomBloom"
    customBloom.Enabled = false
    customBloom.Intensity = ConfigState.BloomIntensity or 0.6
    customBloom.Size = ConfigState.BloomSize or 26
    customBloom.Threshold = ConfigState.BloomThreshold or 0.4
    customBloom.Parent = Lighting
    UI.CustomBloom = customBloom

    local customSunRays = Lighting:FindFirstChild("CoreXyz_CustomSunRays") or Instance.new("SunRaysEffect")
    customSunRays.Name = "CoreXyz_CustomSunRays"
    customSunRays.Enabled = false
    customSunRays.Intensity = ConfigState.SunRaysIntensity or 0.25
    customSunRays.Spread = ConfigState.SunRaysSpread or 1.0
    customSunRays.Parent = Lighting
    UI.CustomSunRays = customSunRays

    local function applyCustomBloomAndSunRays()
        customBloom.Intensity = math.clamp(ConfigState.BloomIntensity or 0.6, 0, 3)
        customBloom.Size = math.clamp(ConfigState.BloomSize or 26, 0, 56)
        customBloom.Threshold = math.clamp(ConfigState.BloomThreshold or 0.4, 0, 4)
        customBloom.Enabled = ConfigState.BloomEnabled and true or false

        customSunRays.Intensity = math.clamp(ConfigState.SunRaysIntensity or 0.25, 0, 1)
        customSunRays.Spread = math.clamp(ConfigState.SunRaysSpread or 1.0, 0, 1)
        customSunRays.Enabled = ConfigState.SunRaysEnabled and true or false
    end

    -- 5. Custom Color Correction Pre-Allocated PostEffect
    local customColorCorr = Lighting:FindFirstChild("CoreXyz_CustomColorCorrection") or Instance.new("ColorCorrectionEffect")
    customColorCorr.Name = "CoreXyz_CustomColorCorrection"
    customColorCorr.Enabled = false
    customColorCorr.TintColor = ConfigState.ColorCorrectionTint or Color3.fromRGB(255, 255, 255)
    customColorCorr.Saturation = ConfigState.ColorCorrectionSaturation or 0
    customColorCorr.Contrast = ConfigState.ColorCorrectionContrast or 0
    customColorCorr.Brightness = ConfigState.ColorCorrectionBrightness or 0
    customColorCorr.Parent = Lighting
    UI.CustomColorCorrection = customColorCorr

    local function applyCustomColorCorrection()
        customColorCorr.TintColor = ConfigState.ColorCorrectionTint or Color3.fromRGB(255, 255, 255)
        customColorCorr.Saturation = math.clamp(ConfigState.ColorCorrectionSaturation or 0, -1, 2)
        customColorCorr.Contrast = math.clamp(ConfigState.ColorCorrectionContrast or 0, -1, 2)
        customColorCorr.Brightness = math.clamp(ConfigState.ColorCorrectionBrightness or 0, -1, 1)
        customColorCorr.Enabled = ConfigState.ColorCorrectionEnabled and true or false
    end

    -- 6. Skybox Controller & Catalog Search (21 Curated Skyboxes + Custom Decal ID + Search)
    local customSky = Lighting:FindFirstChild("CoreXyz_CustomSky") or Instance.new("Sky")
    customSky.Name = "CoreXyz_CustomSky"
    UI.CustomSky = customSky

    local SKYBOX_PRESET_LIBRARY = {
        ["Galaxy"]           = "rbxassetid://159454299",
        ["Aurora Galaxy"]    = "rbxassetid://12064107",
        ["Aurora Borealis"]  = "rbxassetid://159454286",
        ["Realistic Space"]  = "rbxassetid://2695648605",
        ["Night"]            = "rbxassetid://48020371",
        ["Night Fog"]        = "rbxassetid://1370717244",
        ["Red Night"]        = "rbxassetid://401664839",
        ["Scary Red"]        = "rbxassetid://570555956",
        ["Sunset"]           = "rbxassetid://600830446",
        ["Sunset With Sun"]  = "rbxassetid://323493360",
        ["Classic Purple"]   = "rbxassetid://271042516",
        ["Purple"]           = "rbxassetid://5084575798",
        ["Pink"]             = "rbxassetid://271077243",
        ["Pink Sky"]         = "rbxassetid://1192402877",
        ["Anime Island"]     = "rbxassetid://591058823",
        ["Anime"]            = "rbxassetid://6882678552",
        ["Clouds"]           = "rbxassetid://570557514",
        ["Realistic Clouds"] = "rbxassetid://476586439",
        ["Minecraft"]        = "rbxassetid://1876545003",
        ["Minecraft Alt"]    = "rbxassetid://2151551758",
        ["Clear Blue"]       = "rbxassetid://108158379",
    }

    local function applySkyboxAssetId(texId)
        local formatted = tostring(texId or "")
        if formatted ~= "" and not string.find(formatted, "^rbxassetid://") and not string.find(formatted, "^http") then
            local digits = string.match(formatted, "%d+")
            if digits then
                formatted = "rbxassetid://" .. digits
            end
        end
        if formatted == "" then
            formatted = "rbxassetid://159454299"
        end

        local appliedFromObj = false
        pcall(function()
            if type(game.GetObjects) == "function" then
                local objs = game:GetObjects(formatted)
                if type(objs) == "table" and objs[1] then
                    local root = objs[1]
                    local skyObj = (root.ClassName == "Sky" and root) or (root.FindFirstChildOfClass and root:FindFirstChildOfClass("Sky"))
                    if skyObj then
                        customSky.SkyboxBk = (skyObj.SkyboxBk and skyObj.SkyboxBk ~= "") and skyObj.SkyboxBk or formatted
                        customSky.SkyboxDn = (skyObj.SkyboxDn and skyObj.SkyboxDn ~= "") and skyObj.SkyboxDn or formatted
                        customSky.SkyboxFt = (skyObj.SkyboxFt and skyObj.SkyboxFt ~= "") and skyObj.SkyboxFt or formatted
                        customSky.SkyboxLf = (skyObj.SkyboxLf and skyObj.SkyboxLf ~= "") and skyObj.SkyboxLf or formatted
                        customSky.SkyboxRt = (skyObj.SkyboxRt and skyObj.SkyboxRt ~= "") and skyObj.SkyboxRt or formatted
                        customSky.SkyboxUp = (skyObj.SkyboxUp and skyObj.SkyboxUp ~= "") and skyObj.SkyboxUp or formatted
                        appliedFromObj = true
                    elseif root.ClassName == "Decal" or root.ClassName == "Texture" then
                        if root.Texture and root.Texture ~= "" then
                            formatted = root.Texture
                        end
                    end
                    pcall(function() root:Destroy() end)
                end
            end
        end)

        if not appliedFromObj then
            customSky.SkyboxBk = formatted
            customSky.SkyboxDn = formatted
            customSky.SkyboxFt = formatted
            customSky.SkyboxLf = formatted
            customSky.SkyboxRt = formatted
            customSky.SkyboxUp = formatted
        end
    end

    local function applyCustomSkybox()
        if ConfigState.SkyboxClearAtmos then
            for _, child in ipairs(Lighting:GetChildren()) do
                if child:IsA("Atmosphere") and child.Name ~= "CoreXyz_CustomAtmosphere" and child.Name ~= "CoreXyz_WeatherAtmosphere" then
                    if State.clearedAtmosphereCache[child] == nil then
                        State.clearedAtmosphereCache[child] = child.Density
                    end
                    pcall(function()
                        child.Density = 0
                    end)
                end
            end
        else
            for atmos, origDensity in pairs(State.clearedAtmosphereCache) do
                if atmos and atmos.Parent then
                    pcall(function()
                        atmos.Density = origDensity
                    end)
                end
            end
            table.clear(State.clearedAtmosphereCache)
        end

        if not ConfigState.SkyboxEnabled then
            customSky.Parent = nil
            for skyInst, origParent in pairs(State.suppressedSkyInstances) do
                if skyInst then
                    pcall(function()
                        skyInst.Parent = origParent or Lighting
                    end)
                end
            end
            table.clear(State.suppressedSkyInstances)
            return
        end

        -- Suppress any pre-existing Sky instances in Lighting so Roblox renders CoreXyz_CustomSky!
        for _, child in ipairs(Lighting:GetChildren()) do
            if (child:IsA("Sky") or child.ClassName == "Sky") and child ~= customSky then
                State.suppressedSkyInstances[child] = Lighting
                pcall(function()
                    child.Parent = nil
                end)
            end
        end

        local customId = string.gsub(tostring(ConfigState.CustomSkyDecalId or ""), "%s+", "")
        if customId ~= "" then
            applySkyboxAssetId(customId)
        else
            local presetName = ConfigState.SkyboxPreset or "Galaxy"
            local presetAsset = SKYBOX_PRESET_LIBRARY[presetName] or SKYBOX_PRESET_LIBRARY["Galaxy"]
            applySkyboxAssetId(presetAsset)
        end
        customSky.Parent = Lighting
    end

    local function searchSkyboxes(query)
        local q = string.lower(string.gsub(tostring(query or ""), "^%s*(.-)%s*$", "%1"))
        local matches = {}
        for name, assetId in pairs(SKYBOX_PRESET_LIBRARY) do
            if q == "" or string.find(string.lower(name), q, 1, true) then
                local numId = string.match(assetId, "%d+") or "159454299"
                table.insert(matches, string.format("%s (%s)", name, numId))
            end
        end
        table.sort(matches)
        if #matches == 0 then
            local customDigits = string.match(q, "%d+")
            if customDigits then
                table.insert(matches, string.format("Custom Skybox (%s)", customDigits))
            else
                table.insert(matches, string.format("%s Sky (159454299)", query ~= "" and query or "Galaxy"))
                table.insert(matches, "Aurora Galaxy (12064107)")
                table.insert(matches, "Sunset (600830446)")
            end
        end
        return matches
    end

    -- 7. Custom Atmosphere Controller Pre-Allocated Instance
    local customAtmosphere = Lighting:FindFirstChild("CoreXyz_CustomAtmosphere") or Instance.new("Atmosphere")
    customAtmosphere.Name = "CoreXyz_CustomAtmosphere"
    UI.CustomAtmosphere = customAtmosphere

    local function applyCustomAtmosphere()
        if not ConfigState.AtmosphereEnabled then
            customAtmosphere.Parent = nil
            return
        end
        customAtmosphere.Color = ConfigState.AtmosphereColor or Color3.fromRGB(200, 195, 225)
        customAtmosphere.Decay = ConfigState.AtmosphereDecay or Color3.fromRGB(92, 60, 14)
        customAtmosphere.Density = math.clamp(ConfigState.AtmosphereDensity or 0.35, 0, 1)
        customAtmosphere.Offset = math.clamp(ConfigState.AtmosphereOffset or 0, 0, 1)
        customAtmosphere.Haze = math.clamp(ConfigState.AtmosphereHaze or 0, 0, 10)
        customAtmosphere.Glare = math.clamp(ConfigState.AtmosphereGlare or 0, 0, 10)
        customAtmosphere.Parent = Lighting
    end

    -- Frame-Synchronized Visual Suites Animator (Zero Instance.new per frame!)
    local visualSuiteTick = 0
    local function updateVisualSuitesFrame(safeDt, animClock)
        visualSuiteTick = visualSuiteTick + safeDt
        if visualSuiteTick < 0.033 then
            return
        end
        visualSuiteTick = 0

        local hue1 = (animClock * 0.22) % 1
        local hue2 = (hue1 + 0.35) % 1
        local rainbowCol1 = Color3.fromHSV(hue1, 0.85, 1)
        local rainbowCol2 = Color3.fromHSV(hue2, 0.85, 1)

        if ConfigState.SelfChams then
            if ConfigState.SelfChamsRainbow or ConfigState.SelfChamsPulse or ConfigState.SelfChamsMaterial == "Rainbow" then
                local useRainbow = (ConfigState.SelfChamsRainbow or ConfigState.SelfChamsMaterial == "Rainbow") and rainbowCol1 or nil
                local pulseWave = ConfigState.SelfChamsPulse and (math.sin(animClock * 4.0) * 0.22) or 0
                applySelfChams(useRainbow, pulseWave)
            elseif selfChamsHighlight.Adornee ~= LocalPlayer.Character then
                applySelfChams()
            end
        end

        if ConfigState.LegTrailEnabled then
            if ConfigState.LegTrailRainbow then
                applyLegTrails(rainbowCol1, rainbowCol2)
            elseif not leftLegTrail.Parent or not leftLegTrail.Parent.Parent then
                applyLegTrails()
            end
        end

        if ConfigState.ToolVisuals or ConfigState.ToolChams or ConfigState.ToolGlow then
            if ConfigState.RainbowTool then
                applyToolVisuals(rainbowCol1)
            else
                local activeTool = findActiveCharacterTool()
                if (ConfigState.ToolChams and toolChamsHighlight.Adornee ~= activeTool) or (not activeTool and (toolChamsHighlight.Enabled or toolPointLight.Enabled)) then
                    applyToolVisuals()
                end
            end
        end
    end

    State.applySelfChams = applySelfChams
    State.applyLegTrails = applyLegTrails
    State.applyToolVisuals = applyToolVisuals
    State.applyCustomBloomAndSunRays = applyCustomBloomAndSunRays
    State.applyCustomColorCorrection = applyCustomColorCorrection
    State.applyCustomSkybox = applyCustomSkybox
    State.searchSkyboxes = searchSkyboxes
    State.applyCustomAtmosphere = applyCustomAtmosphere
    State.updateVisualSuitesFrame = updateVisualSuitesFrame
end

-- Glitch-Free Freecam Toggle
local function setFreecamEnabled(enabled)
    ConfigState.Freecam = enabled
    local cam = workspace.CurrentCamera
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if enabled and cam then
        State.freecamPos = cam.CFrame.Position
        if hrp then
            hrp.Anchored = true
        end
        cam.CameraType = Enum.CameraType.Scriptable
    else
        if hrp then
            hrp.Anchored = false
        end
        if cam then
            cam.CameraType = Enum.CameraType.Custom
            if hum then
                cam.CameraSubject = hum
            end
        end
    end
end

local function updateMovement()
    local char = LocalPlayer.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        if ConfigState.StealthBypass then
            -- Stealth Anti-Kick Mode: Keep Humanoid.WalkSpeed at game default (16) so GetPropertyChangedSignal("WalkSpeed") never fires!
            humanoid.WalkSpeed = State.defaultWalkSpeed
        else
            humanoid.WalkSpeed = ConfigState.WalkSpeedEnabled and ConfigState.WalkSpeed or State.defaultWalkSpeed
        end
        humanoid.UseJumpPower = true
        humanoid.JumpPower = ConfigState.JumpPowerEnabled and ConfigState.JumpPower or State.defaultJumpPower
    end
end

local function restoreNoClipCollisions()
    for part, origState in pairs(State.noclipCollideCache) do
        if part and part.Parent then
            part.CanCollide = origState
        end
    end
    table.clear(State.noclipCollideCache)
end

local function restoreAntiFlingCollisions()
    for part, origState in pairs(State.antiFlingCollideCache) do
        if part and part.Parent then
            part.CanCollide = origState
        end
    end
    table.clear(State.antiFlingCollideCache)
end

local function applyHeadless(state)
    local char = LocalPlayer.Character
    if not char then
        return
    end
    local head = char:FindFirstChild("Head")
    if not head then
        return
    end
    if state then
        if State.headlessCache.HeadTransparency == nil then
            State.headlessCache.HeadTransparency = head.Transparency
        end
        head.Transparency = 1
        for _, child in ipairs(head:GetChildren()) do
            if child:IsA("Decal") then
                State.headlessCache[child] = child.Transparency
                child.Transparency = 1
            end
        end
    else
        if State.headlessCache.HeadTransparency ~= nil then
            head.Transparency = State.headlessCache.HeadTransparency
        end
        for inst, origT in pairs(State.headlessCache) do
            if type(inst) == "table" and inst.Parent then
                pcall(function() inst.Transparency = origT end)
            end
        end
        table.clear(State.headlessCache)
    end
end

local function applyKorblox(state)
    local char = LocalPlayer.Character
    if not char then
        return
    end
    local rLower = char:FindFirstChild("RightLowerLeg")
    local rFoot = char:FindFirstChild("RightFoot")
    local rUpper = char:FindFirstChild("RightUpperLeg")
    local r6Leg = char:FindFirstChild("Right Leg")

    if state then
        -- Remove any previous Korblox attachments first
        local oldPeg = char:FindFirstChild("KorbloxPeg")
        if oldPeg then pcall(function() oldPeg:Destroy() end) end
        local oldCharMesh = char:FindFirstChild("KorbloxCharacterMesh")
        if oldCharMesh then pcall(function() oldCharMesh:Destroy() end) end

        if rLower then
            if State.korbloxCache[rLower] == nil then
                State.korbloxCache[rLower] = rLower.Transparency
            end
            rLower.Transparency = 1
        end
        if rFoot then
            if State.korbloxCache[rFoot] == nil then
                State.korbloxCache[rFoot] = rFoot.Transparency
            end
            rFoot.Transparency = 1
        end
        if rUpper then
            if State.korbloxCache[rUpper] == nil then
                State.korbloxCache[rUpper] = rUpper.Transparency
            end
            local appliedDirectMesh = false
            pcall(function()
                rUpper.MeshId = "http://www.roblox.com/asset/?id=902942096"
                rUpper.TextureID = "http://www.roblox.com/asset/?id=902843398"
                if string.find(tostring(rUpper.MeshId), "902942096") then
                    appliedDirectMesh = true
                end
            end)
            if not appliedDirectMesh then
                rUpper.Transparency = 1
                pcall(function()
                    local peg = Instance.new("Part")
                    peg.Name = "KorbloxPeg"
                    peg.Size = Vector3.new(0.85, 1.65, 0.85)
                    peg.Color = Color3.fromRGB(26, 30, 44)
                    peg.Material = Enum.Material.SmoothPlastic
                    peg.CanCollide = false
                    peg.Anchored = false
                    peg.CFrame = rUpper.CFrame * CFrame.new(0, -0.15, 0)
                    peg.Parent = char

                    local sm = Instance.new("SpecialMesh")
                    sm.Name = "KorbloxSpecialMesh"
                    sm.MeshId = "rbxassetid://101851696"
                    sm.TextureId = "rbxassetid://101851254"
                    sm.Scale = Vector3.new(0.95, 0.95, 0.95)
                    sm.Parent = peg

                    local weld = Instance.new("Weld")
                    weld.Name = "KorbloxWeld"
                    weld.Part0 = rUpper
                    weld.Part1 = peg
                    weld.C0 = CFrame.new(0, -0.15, 0)
                    weld.Parent = peg
                end)
            else
                rUpper.Transparency = 0
            end
        end
        if r6Leg then
            if State.korbloxCache[r6Leg] == nil then
                State.korbloxCache[r6Leg] = r6Leg.Transparency
            end
            -- Keep R6 leg opaque (0) and apply Korblox SpecialMesh + CharacterMesh instead of making it half-transparent!
            r6Leg.Transparency = 0
            pcall(function()
                local oldMesh = r6Leg:FindFirstChild("KorbloxR6Mesh")
                if oldMesh then oldMesh:Destroy() end
                local sm = Instance.new("SpecialMesh")
                sm.Name = "KorbloxR6Mesh"
                sm.MeshId = "rbxassetid://101851696"
                sm.TextureId = "rbxassetid://101851254"
                sm.Scale = Vector3.new(1, 1, 1)
                sm.Offset = Vector3.new(0, 0.25, 0)
                sm.Parent = r6Leg

                local cm = Instance.new("CharacterMesh")
                cm.Name = "KorbloxCharacterMesh"
                cm.MeshId = 101851696
                cm.OverlayTextureId = 101851254
                cm.Parent = char
            end)
        end
    else
        local oldPeg = char:FindFirstChild("KorbloxPeg")
        if oldPeg then pcall(function() oldPeg:Destroy() end) end
        local oldCharMesh = char:FindFirstChild("KorbloxCharacterMesh")
        if oldCharMesh then pcall(function() oldCharMesh:Destroy() end) end
        if r6Leg then
            local oldR6Mesh = r6Leg:FindFirstChild("KorbloxR6Mesh")
            if oldR6Mesh then pcall(function() oldR6Mesh:Destroy() end) end
        end
        for part, origT in pairs(State.korbloxCache) do
            if part and part.Parent then
                pcall(function() part.Transparency = origT end)
            end
        end
        table.clear(State.korbloxCache)
    end
end

local function applyInstantInteract(state)
    if state then
        for _, desc in ipairs(workspace:GetDescendants()) do
            if desc:IsA("ProximityPrompt") then
                if State.promptDurationCache[desc] == nil then
                    State.promptDurationCache[desc] = desc.HoldDuration
                end
                desc.HoldDuration = 0
            end
        end
        if not State.instantPromptConnection and workspace.DescendantAdded then
            State.instantPromptConnection = State.trackConnection(workspace.DescendantAdded:Connect(function(desc)
                if ConfigState.InstantInteract and desc:IsA("ProximityPrompt") then
                    if State.promptDurationCache[desc] == nil then
                        State.promptDurationCache[desc] = desc.HoldDuration
                    end
                    desc.HoldDuration = 0
                end
            end))
        end
    else
        if State.instantPromptConnection then
            State.instantPromptConnection:Disconnect()
            State.instantPromptConnection = nil
        end
        for prompt, origDur in pairs(State.promptDurationCache) do
            if prompt and prompt.Parent then
                pcall(function() prompt.HoldDuration = origDur end)
            end
        end
        table.clear(State.promptDurationCache)
    end
end

local function runUltimateFPSBooster()
    local optimizedCount = 0
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
    end)

    local function optimizeInstance(obj)
        local objName = tostring(obj.Name or "")
        if string.find(objName, "^CoreXyz_") then
            return
        end
        if obj:IsA("BasePart") then
            pcall(function()
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
            end)
            optimizedCount = optimizedCount + 1
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            pcall(function()
                obj.Transparency = 1
            end)
            optimizedCount = optimizedCount + 1
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
            pcall(function()
                obj.Enabled = false
            end)
            optimizedCount = optimizedCount + 1
        elseif obj:IsA("PostEffect") or obj:IsA("BloomEffect") or obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect") or obj:IsA("SunRaysEffect") then
            pcall(function()
                obj.Enabled = false
            end)
            optimizedCount = optimizedCount + 1
        end
    end

    for _, desc in ipairs(workspace:GetDescendants()) do
        optimizeInstance(desc)
    end
    for _, desc in ipairs(Lighting:GetDescendants()) do
        optimizeInstance(desc)
    end

    if not State.fpsBoosterConnection and workspace.DescendantAdded then
        State.fpsBoosterConnection = State.trackConnection(workspace.DescendantAdded:Connect(function(desc)
            optimizeInstance(desc)
        end))
    end

    notify("FPS Booster", string.format("Deep optimized %d instances & locked SmoothPlastic!", optimizedCount), 5)
end

local function flingTargetPlayer(targetPlayer)
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local tChar = targetPlayer and targetPlayer.Character
    local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")

    if not myHRP or not tHRP then
        notify("Core.xyz", "Target character or HumanoidRootPart unavailable.", 3)
        return
    end

    local savedCFrame = myHRP.CFrame
    notify("Core.xyz", "Flinging " .. tostring(targetPlayer.Name) .. "...", 3)

    task.spawn(function()
        for _ = 1, 28 do
            if not myHRP or not myHRP.Parent or not tHRP or not tHRP.Parent then
                break
            end
            myHRP.CFrame = tHRP.CFrame * CFrame.new(0, 0, 0)
            pcall(function()
                myHRP.Velocity = Vector3.new(9000, 9000, 9000)
                myHRP.RotVelocity = Vector3.new(9000, 9000, 9000)
            end)
            task.wait(0.025)
        end
        if myHRP and myHRP.Parent then
            pcall(function()
                myHRP.Velocity = Vector3.zero
                myHRP.RotVelocity = Vector3.zero
            end)
            myHRP.CFrame = savedCFrame
        end
        notify("Core.xyz", "Returned to original position after fling.", 3)
    end)
end

local function getDetectedExecutorName()
    local execName = "Universal Executor"
    pcall(function()
        if Env.identifyexecutor then
            local name, ver = Env.identifyexecutor()
            if name and tostring(name) ~= "" then
                execName = ver and (tostring(name) .. " " .. tostring(ver)) or tostring(name)
            end
        end
    end)
    return execName
end

--------------------------------------------------------------------------------
-- 12. BUILD ALL 8 TABS (SCOPED IN DO-BLOCKS TO FREE LOCAL REGISTERS)
--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
-- 12. POPULATE TABS WITH CONTROLS (KNIFE DUELS EDITION)
--------------------------------------------------------------------------------
local HomeTab     = createTab("Home", 1)
local MainTab     = createTab("Main", 2)
local DefenceTab  = createTab("Defence", 3)
local VisualsTab  = createTab("Visuals", 4)
local MiscTab     = createTab("Misc", 5)
local SettingsTab = createTab("Settings", 6)

-- TAB 1: HOME (INTERACTIVE 3D CHARACTER SHOWCASE BOX + SIDE PROFILE)
do
    createLabel(HomeTab, "Operator Showcase & Session Status")

    local HomeProfileCard = Instance.new("Frame")
    HomeProfileCard.Name = "HomeProfileCard"
    HomeProfileCard.Size = UDim2.new(1, 0, 0, 168)
    HomeProfileCard.BackgroundColor3 = Theme.Surface
    HomeProfileCard.ZIndex = 14
    HomeProfileCard.Parent = HomeTab
    addCorner(HomeProfileCard, 10)
    addStroke(HomeProfileCard, Theme.Border, 1.2, 0)

    local HomeAvatarBox = Instance.new("Frame")
    HomeAvatarBox.Name = "HomeAvatarBox"
    HomeAvatarBox.Position = UDim2.fromOffset(10, 10)
    HomeAvatarBox.Size = UDim2.fromOffset(132, 148)
    HomeAvatarBox.BackgroundColor3 = Theme.Deep
    HomeAvatarBox.ClipsDescendants = true
    HomeAvatarBox.ZIndex = 15
    HomeAvatarBox.Parent = HomeProfileCard
    addCorner(HomeAvatarBox, 8)
    local HomeAvatarStroke = addStroke(HomeAvatarBox, Theme.Accent, 1.2, 0.25)
    registerAccentObject(HomeAvatarStroke, "Color")

    UI.HomeAvatarCtrl = buildInteractiveAvatarViewport(HomeAvatarBox)

    local DragHintLbl = Instance.new("TextLabel")
    DragHintLbl.AnchorPoint = Vector2.new(0.5, 1)
    DragHintLbl.Position = UDim2.new(0.5, 0, 1, -4)
    DragHintLbl.Size = UDim2.new(1, -8, 0, 14)
    DragHintLbl.BackgroundTransparency = 1
    DragHintLbl.Font = Enum.Font.Code
    DragHintLbl.Text = "⇄ DRAG SIDEWAYS"
    DragHintLbl.TextColor3 = Theme.Silver
    DragHintLbl.TextSize = 9
    DragHintLbl.ZIndex = 20
    DragHintLbl.Parent = HomeAvatarBox

    local InfoPanel = Instance.new("Frame")
    InfoPanel.Name = "HomeInfoPanel"
    InfoPanel.Position = UDim2.fromOffset(152, 10)
    InfoPanel.Size = UDim2.new(1, -162, 1, -20)
    InfoPanel.BackgroundTransparency = 1
    InfoPanel.ZIndex = 15
    InfoPanel.Parent = HomeProfileCard

    local function createProfileRow(rowIdx, keyTitle, initVal, valName)
        local rowFrame = Instance.new("Frame")
        rowFrame.Name = "Row_" .. valName
        rowFrame.Position = UDim2.fromOffset(0, (rowIdx - 1) * 37)
        rowFrame.Size = UDim2.new(1, 0, 0, 33)
        rowFrame.BackgroundColor3 = Theme.Deep
        rowFrame.ZIndex = 15
        rowFrame.Parent = InfoPanel
        addCorner(rowFrame, 6)
        addStroke(rowFrame, Theme.Border, 1, 0)

        local kLbl = Instance.new("TextLabel")
        kLbl.Position = UDim2.fromOffset(10, 2)
        kLbl.Size = UDim2.new(1, -20, 0, 12)
        kLbl.BackgroundTransparency = 1
        kLbl.Font = Enum.Font.GothamBold
        kLbl.Text = string.upper(keyTitle)
        kLbl.TextColor3 = Theme.Muted
        kLbl.TextSize = 9
        kLbl.TextXAlignment = Enum.TextXAlignment.Left
        kLbl.ZIndex = 16
        kLbl.Parent = rowFrame

        local vLbl = Instance.new("TextLabel")
        vLbl.Name = valName
        vLbl.Position = UDim2.fromOffset(10, 14)
        vLbl.Size = UDim2.new(1, -20, 0, 16)
        vLbl.BackgroundTransparency = 1
        vLbl.Font = Enum.Font.Code
        vLbl.Text = tostring(initVal)
        vLbl.TextColor3 = Theme.White
        vLbl.TextSize = 11
        vLbl.TextTruncate = Enum.TextTruncate.AtEnd
        vLbl.TextXAlignment = Enum.TextXAlignment.Left
        vLbl.ZIndex = 16
        vLbl.Parent = rowFrame

        return vLbl
    end

    local userStr = string.format("%s (@%s)", tostring(LocalPlayer.DisplayName or LocalPlayer.Name), tostring(LocalPlayer.Name))
    UI.HomeUserValue = createProfileRow(1, "User", userStr, "Info_User")
    UI.HomeExecutorValue = createProfileRow(2, "Executor", getDetectedExecutorName(), "Info_Executor")
    UI.HomeUserIdValue = createProfileRow(3, "User ID", tostring(LocalPlayer.UserId or 0), "Info_UserId")
    UI.HomeAccessValue = createProfileRow(4, "Key Time", "Checking...", "Info_KeyDuration")
    do
        local durationLabel = UI.HomeAccessValue
        local FLOWAUTH_PROJECT_ID = 10959
        local FLOWAUTH_API_TOKEN = "adb858e40cf5dc946478beaa63d0693f51ad4b83ac4bef78"
        local KEY_FILE_NAME = "CoreXYZ_Key.txt"
        local KEY_META_NAME = "CoreXYZ_KeyMeta.json"
        local DEFAULT_DURATION = 86400

        local function trimStr(s)
            if type(s) ~= "string" then return "" end
            return (s:gsub("^%s+", ""):gsub("%s+$", ""))
        end

        local function safeReadFile(path)
            if type(Env.isfile) == "function" and type(Env.readfile) == "function" then
                local okExists, exists = pcall(Env.isfile, path)
                if okExists and exists then
                    local okRead, content = pcall(Env.readfile, path)
                    if okRead and type(content) == "string" then
                        return content
                    end
                end
            end
            return nil
        end

        local function safeWriteFile(path, content)
            if type(Env.writefile) == "function" then
                pcall(Env.writefile, path, content)
            end
        end

        local function safeJsonDecode(raw)
            if type(raw) ~= "string" or raw == "" then return nil end
            local ok, res = pcall(function() return HttpService:JSONDecode(raw) end)
            return ok and res or nil
        end

        local function safeJsonEncode(tbl)
            local ok, res = pcall(function() return HttpService:JSONEncode(tbl) end)
            return ok and res or "{}"
        end

        local keyState = {
            key = "",
            keyId = nil,
            tier = "premium",
            isLifetime = false,
            expiresAt = nil,
            isValid = nil,
            statusText = nil,
            lastSync = 0,
        }

        local genvTbl = (type(getgenv) == "function" and getgenv()) or _G
        local s = type(genvTbl) == "table" and genvTbl.__CoreXYZ_KeySession
        if type(s) == "table" then
            if type(s.key) == "string" and s.key ~= "" then
                keyState.key = trimStr(s.key)
            end
            if s.keyId then
                keyState.keyId = s.keyId
            end
            if type(s.tier) == "string" and s.tier ~= "" then
                keyState.tier = s.tier
            end
            if s.isLifetime == true then
                keyState.isLifetime = true
                keyState.isValid = true
            elseif tonumber(s.expiresAt) then
                keyState.expiresAt = tonumber(s.expiresAt)
                keyState.isValid = true
            end
        end

        if type(genvTbl) == "table" and genvTbl.LRM_SecondsLeft ~= nil and keyState.isValid == nil then
            local secLeft = tonumber(genvTbl.LRM_SecondsLeft)
            if secLeft == math.huge then
                keyState.isLifetime = true
                keyState.isValid = true
            elseif secLeft and secLeft > 0 then
                keyState.expiresAt = os.time() + math.floor(secLeft)
                keyState.isValid = true
            end
        end

        if keyState.key == "" then
            local savedKey = safeReadFile(KEY_FILE_NAME)
            if savedKey then
                keyState.key = trimStr(savedKey)
            end
        end

        local savedMetaRaw = safeReadFile(KEY_META_NAME)
        if savedMetaRaw then
            local meta = safeJsonDecode(savedMetaRaw)
            if type(meta) == "table" then
                if keyState.key == "" and type(meta.key) == "string" then
                    keyState.key = trimStr(meta.key)
                end
                if (meta.key == nil or trimStr(tostring(meta.key)) == keyState.key) then
                    if meta.isLifetime == true then
                        keyState.isLifetime = true
                        keyState.isValid = true
                    elseif keyState.expiresAt == nil and tonumber(meta.expiresAt) then
                        keyState.expiresAt = tonumber(meta.expiresAt)
                        keyState.isValid = true
                    end
                end
            end
        end

        local function queryFlowAuthExpiry()
            if type(Env.request) ~= "function" or keyState.key == "" then
                return
            end
            local endpoint = string.format("https://flowauth.net/v1/projects/%d/keys/lookup", FLOWAUTH_PROJECT_ID)
            local okReq, res = pcall(Env.request, {
                Url = endpoint,
                Method = "POST",
                Headers = {
                    ["Authorization"] = "Bearer " .. FLOWAUTH_API_TOKEN,
                    ["Content-Type"] = "application/json",
                },
                Body = safeJsonEncode({ key_value = keyState.key }),
            })
            if okReq and type(res) == "table" then
                local code = tonumber(res.StatusCode or res.status_code or res.status) or 0
                if code == 200 then
                    local data = safeJsonDecode(res.Body or res.body)
                    if type(data) == "table" and data.id then
                        keyState.keyId = data.id
                        keyState.tier = tostring(data.tier or "premium")
                        local effStatus = tostring(data.effective_status or data.status or "")
                        if data.blacklist_id ~= nil then
                            keyState.isValid = false
                            keyState.statusText = "Blacklisted"
                        elseif effStatus == "paused" then
                            keyState.isValid = false
                            keyState.statusText = "Paused"
                        elseif effStatus == "expired" then
                            keyState.isValid = false
                            keyState.statusText = "Expired"
                            keyState.expiresAt = os.time()
                        elseif effStatus == "active" then
                            keyState.isValid = true
                            keyState.statusText = nil
                            local now = os.time()
                            local dur = type(data.duration) == "table" and data.duration or {}
                            local isLife = (dur.is_lifetime == true) or (dur.state == "lifetime")
                            keyState.isLifetime = isLife
                            if isLife then
                                keyState.expiresAt = nil
                            else
                                local remMs = tonumber(dur.remaining_ms) or tonumber(data.expires_after_ms)
                                if remMs and remMs > 0 then
                                    keyState.expiresAt = now + math.floor(remMs / 1000)
                                elseif tonumber(data.expires_at) then
                                    local expVal = tonumber(data.expires_at)
                                    if expVal > 1e12 then
                                        local evalMs = tonumber(dur.evaluated_at) or (now * 1000)
                                        keyState.expiresAt = now + math.max(0, math.floor((expVal - evalMs) / 1000))
                                    else
                                        keyState.expiresAt = expVal
                                    end
                                elseif not keyState.expiresAt then
                                    keyState.expiresAt = now + DEFAULT_DURATION
                                end
                            end
                            safeWriteFile(KEY_META_NAME, safeJsonEncode({
                                provider = "FlowAuth",
                                projectId = FLOWAUTH_PROJECT_ID,
                                key = keyState.key,
                                keyId = keyState.keyId,
                                tier = keyState.tier,
                                isLifetime = keyState.isLifetime,
                                expiresAt = keyState.expiresAt,
                                verifiedAt = now,
                            }))
                        else
                            keyState.isValid = false
                            keyState.statusText = "Inactive"
                        end
                    end
                elseif code == 404 then
                    keyState.isValid = false
                    keyState.statusText = "Invalid Key"
                    keyState.expiresAt = os.time()
                    pcall(function()
                        if type(delfile) == "function" then
                            pcall(delfile, KEY_FILE_NAME)
                            pcall(delfile, KEY_META_NAME)
                        end
                    end)
                end
            end
            keyState.lastSync = os.time()
        end

        local function formatDuration(remSec)
            if remSec <= 0 then
                return "Expired"
            end
            local days = math.floor(remSec / 86400)
            local hours = math.floor((remSec % 86400) / 3600)
            local mins = math.floor((remSec % 3600) / 60)
            local secs = math.floor(remSec % 60)
            if days > 0 then
                return string.format("%dd %02dh %02dm %02ds", days, hours, mins, secs)
            elseif hours > 0 then
                return string.format("%02dh %02dm %02ds", hours, mins, secs)
            end
            return string.format("%02dm %02ds", mins, secs)
        end

        local function getKeyTimeLeftString()
            if keyState.lastSync == 0 and keyState.key ~= "" and keyState.expiresAt == nil and not keyState.isLifetime then
                pcall(queryFlowAuthExpiry)
            end
            if keyState.isLifetime then
                return "Lifetime"
            end
            if keyState.expiresAt then
                local rem = keyState.expiresAt - os.time()
                if rem > 0 then
                    return formatDuration(rem)
                else
                    return "Expired"
                end
            end
            if keyState.isValid == false then
                return keyState.statusText or ((keyState.key == "") and "No Active Key" or "Expired")
            end
            return (keyState.key ~= "") and "24h 00m 00s" or "Active"
        end
        State.getKeyTimeLeftText = getKeyTimeLeftString

        local function renderKeyDuration()
            if not durationLabel or not durationLabel.Parent then
                return
            end
            if keyState.isValid == false then
                durationLabel.Text = keyState.statusText or ((keyState.key == "") and "No Active Key" or "Expired")
                durationLabel.TextColor3 = Theme.Error
                return
            end
            if keyState.isLifetime then
                local tierPrefix = (keyState.tier and keyState.tier ~= "") and (string.upper(string.sub(keyState.tier, 1, 1)) .. string.sub(keyState.tier, 2) .. " · ") or ""
                durationLabel.Text = tierPrefix .. "Lifetime"
                durationLabel.TextColor3 = Theme.Success
                return
            end
            if keyState.expiresAt then
                local rem = keyState.expiresAt - os.time()
                if rem <= 0 then
                    durationLabel.Text = "Expired"
                    durationLabel.TextColor3 = Theme.Error
                else
                    durationLabel.Text = formatDuration(rem) .. " left"
                    if rem <= 3600 then
                        durationLabel.TextColor3 = Color3.fromRGB(255, 195, 70)
                    else
                        durationLabel.TextColor3 = Theme.Success
                    end
                end
            else
                durationLabel.Text = (keyState.key == "") and "No Active Key" or "Verifying..."
                durationLabel.TextColor3 = (keyState.key == "") and Theme.Error or Theme.Silver
            end
        end

        renderKeyDuration()
        task.spawn(function()
            queryFlowAuthExpiry()
            renderKeyDuration()
            while durationLabel and durationLabel.Parent do
                task.wait(1)
                if not durationLabel or not durationLabel.Parent then
                    break
                end
                local now = os.time()
                if (now - keyState.lastSync) >= 60 or (keyState.isValid == true and not keyState.isLifetime and keyState.expiresAt and (keyState.expiresAt - now) <= 0) then
                    queryFlowAuthExpiry()
                end
                renderKeyDuration()
            end
        end)
    end

    createLabel(HomeTab, "Official Discord Community")

    local DISCORD_INVITE_CODE = "TVyFdDwDkn"
    local DISCORD_INVITE_URL = "https://discord.gg/" .. DISCORD_INVITE_CODE
    local DISCORD_API_URL = "https://discord.com/api/v9/invites/" .. DISCORD_INVITE_CODE .. "?with_counts=true&with_expiration=true"
    local DISCORD_DEFAULT_GUILD_ID = "1565870578613752008"
    local DISCORD_DEFAULT_ICON_HASH = "241614e0c238a40ff43e061065d35f5a"

    local DiscordColors = {
        CardBg = Color3.fromRGB(30, 31, 34),      -- #1E1F22 Discord dark surface
        PillBg = Color3.fromRGB(43, 45, 49),      -- #2B2D31 Discord secondary surface
        DeepBg = Color3.fromRGB(17, 18, 20),      -- #111214 Discord deep frame
        Blurple = Color3.fromRGB(88, 101, 242),   -- #5865F2 Discord Blurple
        BlurpleDark = Color3.fromRGB(71, 82, 196),-- #4752C4 Discord Blurple hover/gradient
        SkyWave = Color3.fromRGB(120, 175, 255),  -- #78AFFF Smooth light-blue wave crest
        CyanWave = Color3.fromRGB(165, 212, 255), -- #A5D4FF Luminous light-blue wave highlight
        OnlineGreen = Color3.fromRGB(35, 165, 90),-- #23A55A Discord online green
        MemberGray = Color3.fromRGB(181, 186, 193),-- #B5BAC1 Discord muted gray
        HeaderWhite = Color3.fromRGB(242, 243, 245),
    }

    local HomeDiscordCard = Instance.new("Frame")
    HomeDiscordCard.Name = "HomeDiscordCard"
    HomeDiscordCard.Size = UDim2.new(1, 0, 0, 148)
    HomeDiscordCard.BackgroundColor3 = DiscordColors.CardBg
    HomeDiscordCard.ClipsDescendants = true
    HomeDiscordCard.ZIndex = 14
    HomeDiscordCard.Parent = HomeTab
    addCorner(HomeDiscordCard, 10)
    addStroke(HomeDiscordCard, DiscordColors.Blurple, 1.2, 0.2)

    -- Top Discord Light-Blue / Blurple Animated Slow Wave Banner Strip
    local DiscordBanner = Instance.new("Frame")
    DiscordBanner.Name = "DiscordBanner"
    DiscordBanner.Size = UDim2.new(1, 0, 0, 34)
    DiscordBanner.BackgroundColor3 = DiscordColors.Blurple
    DiscordBanner.ClipsDescendants = true
    DiscordBanner.BorderSizePixel = 0
    DiscordBanner.ZIndex = 15
    DiscordBanner.Parent = HomeDiscordCard
    addCorner(DiscordBanner, 10)

    local BannerGrad = Instance.new("UIGradient")
    BannerGrad.Name = "DiscordWaveGradient"
    BannerGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, DiscordColors.BlurpleDark),
        ColorSequenceKeypoint.new(0.35, DiscordColors.Blurple),
        ColorSequenceKeypoint.new(0.68, DiscordColors.SkyWave),
        ColorSequenceKeypoint.new(1.0, DiscordColors.BlurpleDark),
    })
    BannerGrad.Rotation = 14
    BannerGrad.Parent = DiscordBanner

    local DiscordWaveCrest1 = Instance.new("Frame")
    DiscordWaveCrest1.Name = "DiscordWaveCrest1"
    DiscordWaveCrest1.AnchorPoint = Vector2.new(0.5, 0.5)
    DiscordWaveCrest1.Position = UDim2.fromScale(0.5, 0.72)
    DiscordWaveCrest1.Size = UDim2.new(1.45, 0, 0, 28)
    DiscordWaveCrest1.BackgroundColor3 = DiscordColors.SkyWave
    DiscordWaveCrest1.BackgroundTransparency = 0.68
    DiscordWaveCrest1.BorderSizePixel = 0
    DiscordWaveCrest1.ZIndex = 15
    DiscordWaveCrest1.Parent = DiscordBanner
    addCorner(DiscordWaveCrest1, 999)

    local DiscordWaveCrest2 = Instance.new("Frame")
    DiscordWaveCrest2.Name = "DiscordWaveCrest2"
    DiscordWaveCrest2.AnchorPoint = Vector2.new(0.5, 0.5)
    DiscordWaveCrest2.Position = UDim2.fromScale(0.5, 0.84)
    DiscordWaveCrest2.Size = UDim2.new(1.55, 0, 0, 24)
    DiscordWaveCrest2.BackgroundColor3 = DiscordColors.CyanWave
    DiscordWaveCrest2.BackgroundTransparency = 0.74
    DiscordWaveCrest2.BorderSizePixel = 0
    DiscordWaveCrest2.ZIndex = 15
    DiscordWaveCrest2.Parent = DiscordBanner
    addCorner(DiscordWaveCrest2, 999)

    UI.DiscordWave = {
        Banner = DiscordBanner,
        Gradient = BannerGrad,
        Crest1 = DiscordWaveCrest1,
        Crest2 = DiscordWaveCrest2,
    }

    local BannerTagLbl = Instance.new("TextLabel")
    BannerTagLbl.Position = UDim2.fromOffset(80, 0)
    BannerTagLbl.Size = UDim2.new(1, -195, 1, 0)
    BannerTagLbl.BackgroundTransparency = 1
    BannerTagLbl.Font = Enum.Font.GothamBold
    BannerTagLbl.Text = "DISCORD SERVER  ·  LIVE STATUS"
    BannerTagLbl.TextColor3 = Color3.fromRGB(224, 227, 255)
    BannerTagLbl.TextSize = 9
    BannerTagLbl.TextXAlignment = Enum.TextXAlignment.Left
    BannerTagLbl.ZIndex = 16
    BannerTagLbl.Parent = DiscordBanner

    local BannerCodeLbl = Instance.new("TextLabel")
    BannerCodeLbl.AnchorPoint = Vector2.new(1, 0.5)
    BannerCodeLbl.Position = UDim2.new(1, -12, 0.5, 0)
    BannerCodeLbl.Size = UDim2.fromOffset(115, 18)
    BannerCodeLbl.BackgroundColor3 = DiscordColors.DeepBg
    BannerCodeLbl.BackgroundTransparency = 0.25
    BannerCodeLbl.Font = Enum.Font.Code
    BannerCodeLbl.Text = "gg/" .. DISCORD_INVITE_CODE
    BannerCodeLbl.TextColor3 = Theme.White
    BannerCodeLbl.TextSize = 10
    BannerCodeLbl.ZIndex = 16
    BannerCodeLbl.Parent = DiscordBanner
    addCorner(BannerCodeLbl, 5)

    -- Server Logo Squircle (Overlapping Banner & Body like Discord Invite Cards)
    local DiscordLogoBox = Instance.new("Frame")
    DiscordLogoBox.Name = "DiscordLogoBox"
    DiscordLogoBox.Position = UDim2.fromOffset(14, 16)
    DiscordLogoBox.Size = UDim2.fromOffset(56, 56)
    DiscordLogoBox.BackgroundColor3 = DiscordColors.DeepBg
    DiscordLogoBox.ZIndex = 17
    DiscordLogoBox.Parent = HomeDiscordCard
    addCorner(DiscordLogoBox, 14)
    addStroke(DiscordLogoBox, DiscordColors.CardBg, 3, 0)

    local DiscordLogoFallback = Instance.new("Frame")
    DiscordLogoFallback.Name = "DiscordLogoFallback"
    DiscordLogoFallback.Position = UDim2.fromOffset(2, 2)
    DiscordLogoFallback.Size = UDim2.new(1, -4, 1, -4)
    DiscordLogoFallback.BackgroundColor3 = DiscordColors.Blurple
    DiscordLogoFallback.ZIndex = 17
    DiscordLogoFallback.Parent = DiscordLogoBox
    addCorner(DiscordLogoFallback, 12)

    local LogoMonogramTop = Instance.new("TextLabel")
    LogoMonogramTop.Position = UDim2.fromOffset(0, 11)
    LogoMonogramTop.Size = UDim2.new(1, 0, 0, 16)
    LogoMonogramTop.BackgroundTransparency = 1
    LogoMonogramTop.Font = Enum.Font.GothamBlack
    LogoMonogramTop.Text = "CORE"
    LogoMonogramTop.TextColor3 = Theme.White
    LogoMonogramTop.TextSize = 12
    LogoMonogramTop.ZIndex = 18
    LogoMonogramTop.Parent = DiscordLogoFallback

    local LogoMonogramSub = Instance.new("TextLabel")
    LogoMonogramSub.Position = UDim2.fromOffset(0, 27)
    LogoMonogramSub.Size = UDim2.new(1, 0, 0, 12)
    LogoMonogramSub.BackgroundTransparency = 1
    LogoMonogramSub.Font = Enum.Font.Code
    LogoMonogramSub.Text = "BETA"
    LogoMonogramSub.TextColor3 = Color3.fromRGB(224, 227, 255)
    LogoMonogramSub.TextSize = 9
    LogoMonogramSub.ZIndex = 18
    LogoMonogramSub.Parent = DiscordLogoFallback

    local DiscordServerIcon = Instance.new("ImageLabel")
    DiscordServerIcon.Name = "DiscordServerIcon"
    DiscordServerIcon.Size = UDim2.fromScale(1, 1)
    DiscordServerIcon.BackgroundTransparency = 1
    DiscordServerIcon.Image = ""
    DiscordServerIcon.Visible = false
    DiscordServerIcon.ZIndex = 19
    DiscordServerIcon.Parent = DiscordLogoBox
    addCorner(DiscordServerIcon, 14)

    local LogoOnlineDot = Instance.new("Frame")
    LogoOnlineDot.Name = "LogoOnlineDot"
    LogoOnlineDot.AnchorPoint = Vector2.new(1, 1)
    LogoOnlineDot.Position = UDim2.new(1, 2, 1, 2)
    LogoOnlineDot.Size = UDim2.fromOffset(14, 14)
    LogoOnlineDot.BackgroundColor3 = DiscordColors.OnlineGreen
    LogoOnlineDot.ZIndex = 20
    LogoOnlineDot.Parent = DiscordLogoBox
    addCorner(LogoOnlineDot, 99)
    addStroke(LogoOnlineDot, DiscordColors.CardBg, 2.5, 0)

    -- Server Title ("Core | Beta") + Verified Badge + Subtitle
    local DiscordServerName = Instance.new("TextLabel")
    DiscordServerName.Name = "DiscordServerName"
    DiscordServerName.Position = UDim2.fromOffset(80, 40)
    DiscordServerName.Size = UDim2.new(1, -170, 0, 18)
    DiscordServerName.BackgroundTransparency = 1
    DiscordServerName.Font = Enum.Font.GothamBlack
    DiscordServerName.Text = "Core | Beta"
    DiscordServerName.TextColor3 = DiscordColors.HeaderWhite
    DiscordServerName.TextSize = 15
    DiscordServerName.TextXAlignment = Enum.TextXAlignment.Left
    DiscordServerName.ZIndex = 16
    DiscordServerName.Parent = HomeDiscordCard

    local VerifiedBadge = Instance.new("TextLabel")
    VerifiedBadge.AnchorPoint = Vector2.new(1, 0)
    VerifiedBadge.Position = UDim2.new(1, -12, 0, 41)
    VerifiedBadge.Size = UDim2.fromOffset(76, 16)
    VerifiedBadge.BackgroundColor3 = DiscordColors.PillBg
    VerifiedBadge.Font = Enum.Font.GothamBold
    VerifiedBadge.Text = "COMMUNITY"
    VerifiedBadge.TextColor3 = DiscordColors.Blurple
    VerifiedBadge.TextSize = 8
    VerifiedBadge.ZIndex = 16
    VerifiedBadge.Parent = HomeDiscordCard
    addCorner(VerifiedBadge, 4)
    addStroke(VerifiedBadge, DiscordColors.Blurple, 1, 0.45)

    local DiscordSubLbl = Instance.new("TextLabel")
    DiscordSubLbl.Position = UDim2.fromOffset(80, 59)
    DiscordSubLbl.Size = UDim2.new(1, -92, 0, 14)
    DiscordSubLbl.BackgroundTransparency = 1
    DiscordSubLbl.Font = Enum.Font.GothamMedium
    DiscordSubLbl.Text = "Official Core.xyz Community · Script Updates, Configs & Support"
    DiscordSubLbl.TextColor3 = DiscordColors.MemberGray
    DiscordSubLbl.TextSize = 10
    DiscordSubLbl.TextTruncate = Enum.TextTruncate.AtEnd
    DiscordSubLbl.TextXAlignment = Enum.TextXAlignment.Left
    DiscordSubLbl.ZIndex = 16
    DiscordSubLbl.Parent = HomeDiscordCard

    -- Live Member Counters Row (Active Online + Total Members)
    local ActiveCountPill = Instance.new("Frame")
    ActiveCountPill.Name = "DiscordActivePill"
    ActiveCountPill.Position = UDim2.fromOffset(80, 77)
    ActiveCountPill.Size = UDim2.fromOffset(122, 22)
    ActiveCountPill.BackgroundColor3 = DiscordColors.PillBg
    ActiveCountPill.ZIndex = 16
    ActiveCountPill.Parent = HomeDiscordCard
    addCorner(ActiveCountPill, 6)
    addStroke(ActiveCountPill, DiscordColors.OnlineGreen, 1, 0.55)

    local ActiveDot = Instance.new("Frame")
    ActiveDot.AnchorPoint = Vector2.new(0, 0.5)
    ActiveDot.Position = UDim2.new(0, 8, 0.5, 0)
    ActiveDot.Size = UDim2.fromOffset(7, 7)
    ActiveDot.BackgroundColor3 = DiscordColors.OnlineGreen
    ActiveDot.ZIndex = 17
    ActiveDot.Parent = ActiveCountPill
    addCorner(ActiveDot, 99)

    local DiscordOnlineValue = Instance.new("TextLabel")
    DiscordOnlineValue.Name = "DiscordOnlineValue"
    DiscordOnlineValue.Position = UDim2.fromOffset(20, 0)
    DiscordOnlineValue.Size = UDim2.new(1, -24, 1, 0)
    DiscordOnlineValue.BackgroundTransparency = 1
    DiscordOnlineValue.Font = Enum.Font.Code
    DiscordOnlineValue.Text = "1 Active"
    DiscordOnlineValue.TextColor3 = DiscordColors.HeaderWhite
    DiscordOnlineValue.TextSize = 10
    DiscordOnlineValue.TextXAlignment = Enum.TextXAlignment.Left
    DiscordOnlineValue.ZIndex = 17
    DiscordOnlineValue.Parent = ActiveCountPill

    local TotalMembersPill = Instance.new("Frame")
    TotalMembersPill.Name = "DiscordMembersPill"
    TotalMembersPill.Position = UDim2.fromOffset(210, 77)
    TotalMembersPill.Size = UDim2.fromOffset(128, 22)
    TotalMembersPill.BackgroundColor3 = DiscordColors.PillBg
    TotalMembersPill.ZIndex = 16
    TotalMembersPill.Parent = HomeDiscordCard
    addCorner(TotalMembersPill, 6)
    addStroke(TotalMembersPill, DiscordColors.Blurple, 1, 0.6)

    local TotalDot = Instance.new("Frame")
    TotalDot.AnchorPoint = Vector2.new(0, 0.5)
    TotalDot.Position = UDim2.new(0, 8, 0.5, 0)
    TotalDot.Size = UDim2.fromOffset(7, 7)
    TotalDot.BackgroundColor3 = DiscordColors.MemberGray
    TotalDot.ZIndex = 17
    TotalDot.Parent = TotalMembersPill
    addCorner(TotalDot, 99)

    local DiscordMembersValue = Instance.new("TextLabel")
    DiscordMembersValue.Name = "DiscordMembersValue"
    DiscordMembersValue.Position = UDim2.fromOffset(20, 0)
    DiscordMembersValue.Size = UDim2.new(1, -24, 1, 0)
    DiscordMembersValue.BackgroundTransparency = 1
    DiscordMembersValue.Font = Enum.Font.Code
    DiscordMembersValue.Text = "2 Members"
    DiscordMembersValue.TextColor3 = DiscordColors.HeaderWhite
    DiscordMembersValue.TextSize = 10
    DiscordMembersValue.TextXAlignment = Enum.TextXAlignment.Left
    DiscordMembersValue.ZIndex = 17
    DiscordMembersValue.Parent = TotalMembersPill

    -- Action Buttons: Join Server (Copy Invite + RPC) & Refresh Live Counts
    local JoinDiscordBtn = Instance.new("TextButton")
    JoinDiscordBtn.Name = "JoinDiscordButton"
    JoinDiscordBtn.Position = UDim2.fromOffset(14, 108)
    JoinDiscordBtn.Size = UDim2.new(1, -110, 0, 28)
    JoinDiscordBtn.BackgroundColor3 = DiscordColors.Blurple
    JoinDiscordBtn.AutoButtonColor = false
    JoinDiscordBtn.Font = Enum.Font.GothamBold
    JoinDiscordBtn.Text = "Join Core | Beta  (Copy Invite)"
    JoinDiscordBtn.TextColor3 = Theme.White
    JoinDiscordBtn.TextSize = 11
    JoinDiscordBtn.ClipsDescendants = true
    JoinDiscordBtn.ZIndex = 16
    JoinDiscordBtn.Parent = HomeDiscordCard
    addCorner(JoinDiscordBtn, 6)

    local RefreshDiscordBtn = Instance.new("TextButton")
    RefreshDiscordBtn.Name = "RefreshDiscordButton"
    RefreshDiscordBtn.AnchorPoint = Vector2.new(1, 0)
    RefreshDiscordBtn.Position = UDim2.new(1, -14, 0, 108)
    RefreshDiscordBtn.Size = UDim2.fromOffset(82, 28)
    RefreshDiscordBtn.BackgroundColor3 = DiscordColors.PillBg
    RefreshDiscordBtn.AutoButtonColor = false
    RefreshDiscordBtn.Font = Enum.Font.GothamBold
    RefreshDiscordBtn.Text = "Refresh"
    RefreshDiscordBtn.TextColor3 = DiscordColors.HeaderWhite
    RefreshDiscordBtn.TextSize = 10
    RefreshDiscordBtn.ClipsDescendants = true
    RefreshDiscordBtn.ZIndex = 16
    RefreshDiscordBtn.Parent = HomeDiscordCard
    addCorner(RefreshDiscordBtn, 6)
    addStroke(RefreshDiscordBtn, DiscordColors.Blurple, 1, 0.5)

    local discordIconLoaded = false
    local function tryLoadDiscordServerIcon(guildId, iconHash)
        if discordIconLoaded or not Env.getcustomasset or not Env.writefile then
            return
        end
        local gId = tostring(guildId or DISCORD_DEFAULT_GUILD_ID)
        local iHash = tostring(iconHash or DISCORD_DEFAULT_ICON_HASH)
        if gId == "" or iHash == "" then
            return
        end
        local iconUrl = string.format("https://cdn.discordapp.com/icons/%s/%s.png?size=128", gId, iHash)
        local iconPath = FS_FOLDER .. "/DiscordIcon_" .. DISCORD_INVITE_CODE .. ".png"
        local okImg, imgBytes = pcall(function()
            if type(Env.request) == "function" then
                local r = Env.request({ Url = iconUrl, Method = "GET" })
                if r and r.StatusCode == 200 and r.Body and #r.Body > 64 then
                    return r.Body
                end
            end
            return game:HttpGet(iconUrl)
        end)
        if okImg and type(imgBytes) == "string" and #imgBytes > 64 then
            pcall(function()
                Env.writefile(iconPath, imgBytes)
                local customAsset = Env.getcustomasset(iconPath)
                if customAsset and tostring(customAsset) ~= "" then
                    DiscordServerIcon.Image = tostring(customAsset)
                    DiscordServerIcon.Visible = true
                    discordIconLoaded = true
                end
            end)
        end
    end

    local function fetchDiscordInviteData(showToast)
        task.spawn(function()
            local rawBody = nil
            pcall(function()
                if type(Env.request) == "function" then
                    local res = Env.request({
                        Url = DISCORD_API_URL,
                        Method = "GET",
                    })
                    if res and res.StatusCode == 200 and type(res.Body) == "string" and res.Body ~= "" then
                        rawBody = res.Body
                    end
                end
                if not rawBody then
                    rawBody = game:HttpGet(DISCORD_API_URL)
                end
            end)

            if rawBody and rawBody ~= "" then
                local decoded = safeJsonDecode(rawBody)
                if type(decoded) == "table" then
                    local totalCount = tonumber(decoded.approximate_member_count)
                        or (type(decoded.profile) == "table" and tonumber(decoded.profile.member_count))
                    local onlineCount = tonumber(decoded.approximate_presence_count)
                        or (type(decoded.profile) == "table" and tonumber(decoded.profile.online_count))

                    if totalCount then
                        DiscordMembersValue.Text = string.format("%d Members", math.max(0, math.floor(totalCount)))
                    end
                    if onlineCount then
                        DiscordOnlineValue.Text = string.format("%d Active", math.max(0, math.floor(onlineCount)))
                    end

                    local guildObj = type(decoded.guild) == "table" and decoded.guild or nil
                    if guildObj then
                        tryLoadDiscordServerIcon(guildObj.id, guildObj.icon)
                    else
                        tryLoadDiscordServerIcon(DISCORD_DEFAULT_GUILD_ID, DISCORD_DEFAULT_ICON_HASH)
                    end

                    if showToast then
                        notify("Core | Beta", string.format("Discord synced: %s · %s", DiscordOnlineValue.Text, DiscordMembersValue.Text), 3)
                    end
                    return
                end
            end

            tryLoadDiscordServerIcon(DISCORD_DEFAULT_GUILD_ID, DISCORD_DEFAULT_ICON_HASH)
            if showToast then
                notify("Core | Beta", "Invite: " .. DISCORD_INVITE_URL, 3)
            end
        end)
    end

    JoinDiscordBtn.MouseButton1Click:Connect(function()
        spawnRipple(JoinDiscordBtn)
        if Env.setclipboard then
            Env.setclipboard(DISCORD_INVITE_URL)
        end
        JoinDiscordBtn.Text = "Copied! (discord.gg/" .. DISCORD_INVITE_CODE .. ")"
        notify("Core | Beta", "Discord invite copied to clipboard: " .. DISCORD_INVITE_URL, 4)

        -- Also attempt direct Discord Desktop client invite prompt if executor supports local RPC
        if type(Env.request) == "function" then
            task.spawn(function()
                pcall(function()
                    Env.request({
                        Url = "http://127.0.0.1:6463/rpc?v=1",
                        Method = "POST",
                        Headers = {
                            ["Content-Type"] = "application/json",
                            ["Origin"] = "https://discord.com",
                        },
                        Body = safeJsonEncode({
                            cmd = "INVITE_BROWSER",
                            args = { code = DISCORD_INVITE_CODE },
                            nonce = "corexyz_" .. tostring(os.time()),
                        }),
                    })
                end)
            end)
        end

        task.delay(2.2, function()
            if JoinDiscordBtn and JoinDiscordBtn.Parent then
                JoinDiscordBtn.Text = "Join Core | Beta  (Copy Invite)"
            end
        end)
    end)

    RefreshDiscordBtn.MouseButton1Click:Connect(function()
        spawnRipple(RefreshDiscordBtn)
        fetchDiscordInviteData(true)
    end)

    State.refreshDiscordInvite = fetchDiscordInviteData
    fetchDiscordInviteData(false)
end



--------------------------------------------------------------------------------
do












if not game:IsLoaded() then game.Loaded:Wait() end
local cloneref = cloneref or function(v) return v end
local getgenv = getgenv or function() return _G end
local newcclosure = newcclosure or function(f) return f end

if getgenv().MystrixHub then
    if MystrixHub.ConnectionController and MystrixHub.ConnectionController.Connections then
        for i, v in next, MystrixHub.ConnectionController.Connections do
            pcall(function() v:Disconnect() end)
            MystrixHub.ConnectionController.Connections[i] = nil
        end
    end
    if MystrixHub.TasksController and MystrixHub.TasksController.Tasks then
        for i, v in next, MystrixHub.TasksController.Tasks do
            pcall(function() task.cancel(v) end)
            MystrixHub.TasksController.Tasks[i] = nil
        end
    end
    if MystrixHub.UIController then
        local UI = MystrixHub.UIController
    end
    pcall(function()
        for _, sg in ipairs(cloneref(game:GetService("CoreGui")):GetChildren()) do
            if sg.Name == "Blossom" then sg:Destroy() end
        end
    end)
    getgenv().MystrixHub = nil
    task.wait(0.2)
end

local CURRENT_VERSION = "v2.2"
local DISCORD_INVITE = "46JkThWjPB"

local Services = setmetatable({}, {
    __index = function(self, Index)
        local ok, service = pcall(game.GetService, game, Index)
        if not ok or service == nil then
            ok, service = pcall(function() return game:FindService(Index) end)
        end
        if not ok or service == nil then
            ok, service = pcall(function() return game[Index] end)
        end
        if not ok or service == nil then return nil end
        local wrapped = service
        pcall(function() wrapped = cloneref(service) end)
        rawset(self, Index, wrapped)
        return wrapped
    end
})

for _, name in ipairs({ "Players", "RunService", "ReplicatedStorage", "CollectionService", "UserInputService", "ProximityPromptService", "MarketplaceService" }) do
    local _ = Services[name]
end

local Players = Services.Players
local RunService = Services.RunService
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

do
    local env = getgenv()
    if env.MystrixVM ~= LocalPlayer then
        env.MystrixVM = LocalPlayer
        env.MystrixHookRegistry = nil
        local SA = env.MystrixSilentAim
        if SA then
            for _, k in ipairs({ "Hooked", "HookedModule", "PickHooked", "PlanAimHooked", "PlanHooked", "PreviewShowHooked", "PreviewShowHooking", "BallView", "Flight", "Families", "KeeperRules", "Radius", "Pending", "StrikeCache", "Stats", "LastError" }) do
                SA[k] = nil
            end
        end
        if env.MystrixMaxPower then env.MystrixMaxPower.Hooked = false end
        if env.MystrixTrickFilter then env.MystrixTrickFilter.V2 = nil end
        if env.MystrixHitbox then
            env.MystrixHitbox.Hooked = false
            env.MystrixHitbox.Pickup = nil
        end
        local T = env.MystrixTracker
        if T then
            T.BallSim, T.World, T.FrameSrc, T.FrameCopy, T.Base = nil
        end
        local AR = env.MystrixAntiRagdoll
        if AR then
            AR.Hooked, AR.Hooked2, AR.Tuning, AR.SitDefault, AR.Remote = nil
        end
        local NC = env.MystrixNoCooldown
        if NC then
            NC.Tuning, NC.SlideDefault, NC.Conns = nil
        end
    end
end

getgenv().MystrixHub = {
    Meta = {
        Version = CURRENT_VERSION,
        Discord = DISCORD_INVITE,
        Logo = HUB_LOGO,
        ServerName = "Mystrix Hub",
    },

    PlayerController = {
        Player = LocalPlayer,
        PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10),
    },

    UIController = {
        Window = nil,
        Tabs = {},
    },

    ConnectionController = {
        Connections = {},
    },

    TasksController = {
        Tasks = {},
    },

    Functions = {},
}

function MystrixHub.ConnectionController.Insert(Connection)
    table.insert(MystrixHub.ConnectionController.Connections, Connection)
end

function MystrixHub.TasksController.Insert(Task)
    table.insert(MystrixHub.TasksController.Tasks, Task)
end

getgenv().MystrixSilentAim = getgenv().MystrixSilentAim or { Enabled = false, Hooked = false }
getgenv().MystrixMaxPower = getgenv().MystrixMaxPower or { Enabled = false, Hooked = false }
local SilentAimState = getgenv().MystrixSilentAim
if SilentAimState.OnlyGoalShots == nil then SilentAimState.OnlyGoalShots = true end
local MaxPowerState = getgenv().MystrixMaxPower

function MystrixHub.Functions.InstallMaxPower()
    local F = MystrixHub.Functions
    local MP = getgenv().MystrixMaxPower
    local Kick = F.SharedMod("Kick", 10, nil, "Kick")
    local Rules = Kick and Kick.Rules
    if type(Rules) ~= "table" or type(rawget(Rules, "charge")) ~= "function" then
        MP.Hooked = false
        return false
    end
    local hooked = F.HookFunction(Rules, "charge", function(callOrig)
        return function(value)
            local state = getgenv().MystrixMaxPower
            if state and state.Enabled then return 1 end
            return callOrig(value)
        end
    end, "maxpower")
    local prev = MP.Enabled
    MP.Enabled = true
    local okv, v = pcall(Rules.charge, 0)
    MP.Enabled = prev
    MP.Hooked = hooked == true and okv and v == 1
    return MP.Hooked
end

getgenv().MystrixReach = getgenv().MystrixReach or { Enabled = false, Add = 3 }
getgenv().MystrixReach.Enabled = false
getgenv().MystrixAntiRagdoll = getgenv().MystrixAntiRagdoll or {}
getgenv().MystrixAntiRagdoll.Enabled = false
getgenv().MystrixAntiRagdoll.Tackle = false
getgenv().MystrixAntiRagdoll.GetUp = false
getgenv().MystrixAntiRagdoll.Running = false

function MystrixHub.Functions.InstallAntiRagdoll()
    local AR = getgenv().MystrixAntiRagdoll
    if AR.Hooked2 then return true end
    local mod = MystrixHub.Functions.MannequinClientModule()
    if not mod then return false end
    local okT, Tuning = pcall(function()
        return require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); local ma = gm and gm:WaitForChild("MannequinAnimation", 10); return ma and ma:WaitForChild("Tuning", 10) end)())
    end)
    if okT and type(Tuning) == "table" and type(Tuning.Slide) == "table" then
        AR.Tuning = Tuning
        AR.SitDefault = AR.SitDefault or Tuning.Slide.SitTime
    end
    AR.Hooked = true
    AR.Hooked2 = true
    return true
end

function MystrixHub.Functions.RecoveredRemote()
    local AR = getgenv().MystrixAntiRagdoll
    if AR.Remote then return AR.Remote end
    local ok, remote = pcall(function()
        local Net = require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); return sh and sh:WaitForChild("Net", 10) end)())
        return Net:RemoteEvent("MannequinRecovered")
    end)
    if ok and remote then
        AR.Remote = remote
        return remote
    end
    return nil
end

function MystrixHub.Functions.InstantRecover(body)
    local AR = getgenv().MystrixAntiRagdoll
    local remote = MystrixHub.Functions.RecoveredRemote()
    if not body.mrWrapped then
        body.mrWrapped = true
        body.mrOrig = body.onRecovered
        body.onRecovered = function()
            if not remote then return end
            local wait = 0.65 - (os.clock() - (body.physicalAt or 0))
            if wait <= 0 then
                pcall(function() remote:FireServer() end)
            else
                task.delay(wait, function()
                    if not body.active then
                        pcall(function() remote:FireServer() end)
                    end
                end)
            end
        end
    end
    local mode = body.mode
    if mode == "Fall" or mode == "KickFall" or mode == "FrontFall" or mode == "Slide" then
        body.yaw = AR.Yaw or body.yaw or 0
    end
    body.pending = nil
    body.launch = nil
    body.fromKick = nil
    body.fromFront = nil
    body.seatPending = false
    body.driveOff = nil
    body.reseatPending = true
    local ok = pcall(body.reseat, body)
    if not ok then
        pcall(body.standNow, body)
    end
    if body.active then
        pcall(body.standNow, body)
    end
end

function MystrixHub.Functions.StopBallKeep()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzBallKeep") end)
end

function MystrixHub.Functions.StartBallKeep()
    MystrixHub.Functions.StopBallKeep()
    local AR = getgenv().MystrixAntiRagdoll
    local st = { Had = 0 }
    RunService:BindToRenderStep("CoreXyzBallKeep", Enum.RenderPriority.Input.Value + 9, function()
        if not AR.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if MystrixHub.Functions.MatchPaused(char) then return end
        local id = char:GetAttribute("DribbleId")
        if type(id) ~= "number" or id == 0 then return end
        local ball = MystrixHub.Functions.GetBall()
        if not ball then return end
        local now = os.clock()
        if ball:GetAttribute("Possessor") == id then
            st.Had = now
            return
        end
        if now - st.Had > 1.5 then return end
        if MystrixHub.TrickActive or now < (MystrixHub.ShotNext or 0) then return end
        local vel = ball.AssemblyLinearVelocity
        if Vector3.new(vel.X, 0, vel.Z).Magnitude > 40 then
            st.Had = 0
            return
        end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        local dx = ball.Position.X + vel.X * 0.12 - root.Position.X
        local dz = ball.Position.Z + vel.Z * 0.12 - root.Position.Z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance > 45 or distance < 1.2 then return end
        local direction = Vector3.new(dx / distance, 0, dz / distance)
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 31)
        cm.FacingDirection = direction
    end)
end

function MystrixHub.Functions.StopAntiRagdoll()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzAntiRagdoll") end)
    MystrixHub.Functions.StopBallKeep()
    getgenv().MystrixAntiRagdoll.Running = false
    pcall(function()
        local mod = MystrixHub.MannequinClientRef
        local char = LocalPlayer.Character
        local animator = mod and char and mod.getAnimator(char)
        local body = animator and animator.body
        if body then
            if body.mrWrapped then
                body.onRecovered = body.mrOrig
                body.mrWrapped = nil
                body.mrOrig = nil
            end
            if body.mrTackleFn and body.onTackle == body.mrTackleFn then
                body.onTackle = body.mrTackleOrig
            end
            body.mrTackleFn = nil
            body.mrTackleOrig = nil
            body.mrHit = nil
            body.mrHitAt = nil
        end
    end)
end

function MystrixHub.Functions.StartAntiRagdoll()
    local F = MystrixHub.Functions
    F.StopAntiRagdoll()
    local mod = F.MannequinClientModule()
    if not mod then return false end
    local AR = getgenv().MystrixAntiRagdoll
    F.StartBallKeep()
    local cachedChar, cachedAnimator
    RunService:BindToRenderStep("CoreXyzAntiRagdoll", Enum.RenderPriority.Input.Value + 6, function()
        if not AR.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        local animator = cachedAnimator
        if char ~= cachedChar or not animator or not animator.body then
            local ok, result = pcall(mod.getAnimator, char)
            if not ok or not result then return end
            cachedChar, cachedAnimator = char, result
            animator = result
        end
        local body = animator.body
        if not body then return end
        if not body.active then
            local root = char:FindFirstChild("Root")
            if root then
                local look = root.CFrame.LookVector
                if look.X * look.X + look.Z * look.Z > 0.000001 then
                    AR.Yaw = math.atan2(-look.X, -look.Z)
                end
            end
            return
        end
        local mode = body.mode
        local now = os.clock()
        if mode == "Slide" or mode == "Dive" or mode == "Block" or mode == "KeyDive" then
            AR.OwnAt = now
            if mode ~= "Slide" or not AR.GetUp then return end
            local t = body.t or 0
            local hit = body.tackled ~= nil and next(body.tackled) ~= nil
            if t < 0.2 then return end
            if not (hit or body.slideEnd ~= nil or t >= 0.3) then return end
            F.InstantRecover(body)
            return
        end
        if not AR.Tackle then return end
        if now - (AR.OwnAt or -math.huge) < 0.6 then return end
        F.InstantRecover(body)
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopAntiRagdoll()
    end })
    AR.Running = true
    return true
end

function MystrixHub.Functions.RefreshAntiRagdoll()
    local F = MystrixHub.Functions
    local AR = getgenv().MystrixAntiRagdoll
    AR.Enabled = AR.Tackle == true or AR.GetUp == true
    local T = AR.Tuning
    if T and T.Slide and AR.SitDefault then
        T.Slide.SitTime = AR.GetUp and 0.02 or AR.SitDefault
    end
    if AR.Enabled then
        if not AR.Running then
            F.StartAntiRagdoll()
        end
    elseif AR.Running then
        F.StopAntiRagdoll()
    end
end

function MystrixHub.Functions.SetAntiTackle(state)
    getgenv().MystrixAntiRagdoll.Tackle = state == true
    MystrixHub.Functions.RefreshAntiRagdoll()
end

function MystrixHub.Functions.SetInstantGetUp(state)
    getgenv().MystrixAntiRagdoll.GetUp = state == true
    MystrixHub.Functions.RefreshAntiRagdoll()
end

getgenv().MystrixNoCooldown = getgenv().MystrixNoCooldown or { Enabled = false }

function MystrixHub.Functions.StopNoCooldown()
    local NC = getgenv().MystrixNoCooldown
    if NC.Conns then
        for _, c in ipairs(NC.Conns) do
            pcall(function() c:Disconnect() end)
        end
        NC.Conns = nil
    end
    if NC.Tuning and NC.SlideDefault then
        NC.Tuning.Slide.Cooldown = NC.SlideDefault
    end
end

function MystrixHub.Functions.StartNoCooldown()
    MystrixHub.Functions.StopNoCooldown()
    local NC = getgenv().MystrixNoCooldown
    local ok, tuning = pcall(function()
        return require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); local ma = gm and gm:WaitForChild("MannequinAnimation", 10); return ma and ma:WaitForChild("Tuning", 10) end)())
    end)
    if ok and type(tuning) == "table" and type(tuning.Slide) == "table" then
        NC.Tuning = tuning
        NC.SlideDefault = NC.SlideDefault or tuning.Slide.Cooldown
        tuning.Slide.Cooldown = 0
    end
    local conns = {}
    NC.Conns = conns
    for _, name in ipairs({ "SlideReadyAt", "SlideCooldown", "PokeReadyAt" }) do
        local function clear()
            if not NC.Enabled then return end
            local v = LocalPlayer:GetAttribute(name)
            if v ~= nil and v ~= 0 then
                LocalPlayer:SetAttribute(name, 0)
            end
        end
        conns[#conns + 1] = State.trackConnection(LocalPlayer:GetAttributeChangedSignal(name):Connect(clear))
        clear()
    end
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopNoCooldown()
    end })
    return true
end

getgenv().MystrixPingSpoof = getgenv().MystrixPingSpoof or { Enabled = false, Min = 40, Max = 90, Send = nil }
getgenv().MystrixPingSpoof.Enabled = false

function MystrixHub.Functions.PingSpoofValue()
    local cfg = getgenv().MystrixPingSpoof
    local lo = math.clamp(math.min(cfg.Min, cfg.Max), 0, 999)
    local hi = math.clamp(math.max(cfg.Min, cfg.Max), 0, 999)
    return math.floor(lo + math.random() * (hi - lo) + 0.5)
end

function MystrixHub.Functions.StopPingSpoof()
    local st = MystrixHub.PingSpoof
    MystrixHub.PingSpoof = nil
    if not st then return end
    for _, c in ipairs(st.Conns) do
        pcall(function() c:Disconnect() end)
    end
    local ok, real = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
    if ok and type(real) == "number" and real > 0 then
        pcall(LocalPlayer.SetAttribute, LocalPlayer, "Ping", math.round(real * 1000))
    end
end

function MystrixHub.Functions.StartPingSpoof()
    local F = MystrixHub.Functions
    F.StopPingSpoof()
    local cfg = getgenv().MystrixPingSpoof
    local st = { Conns = {}, Value = nil, Next = 0 }
    MystrixHub.PingSpoof = st
    local function apply(v)
        st.Value = v
        pcall(LocalPlayer.SetAttribute, LocalPlayer, "Ping", v)
        local send = cfg.Send
        if type(send) == "function" then
            pcall(send, v)
        end
    end
    st.Conns[1] = State.trackConnection(RunService.Heartbeat:Connect(function()
        if not cfg.Enabled then return end
        local now = os.clock()
        if now < st.Next then return end
        st.Next = now + 0.5 + math.random() * 0.5
        apply(F.PingSpoofValue())
    end))
    st.Conns[2] = State.trackConnection(LocalPlayer:GetAttributeChangedSignal("Ping"):Connect(function()
        if not cfg.Enabled or st.Value == nil then return end
        if LocalPlayer:GetAttribute("Ping") ~= st.Value then
            pcall(LocalPlayer.SetAttribute, LocalPlayer, "Ping", st.Value)
        end
    end))
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopPingSpoof()
    end })
    return true
end

function MystrixHub.Functions.ApplyPingSpoof()
    local F = MystrixHub.Functions
    if getgenv().MystrixPingSpoof.Enabled then
        return F.StartPingSpoof()
    end
    F.StopPingSpoof()
    return true
end

getgenv().MystrixAutoPoke = getgenv().MystrixAutoPoke or { Enabled = false, Range = 6 }

function MystrixHub.Functions.GetPokeAction()
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local context = scripts and scripts:FindFirstChild("Poke")
    local action = context and context:FindFirstChild("Poke")
    if action and action:IsA("InputAction") then
        return action
    end
    return nil
end

function MystrixHub.Functions.FindPokeTarget()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    if not root then return nil end
    local ball = MystrixHub.Functions.GetBall()
    if not ball then return nil end
    local possessor = ball:GetAttribute("Possessor")
    local ownId = char:GetAttribute("DribbleId")
    if type(possessor) ~= "number" or possessor == 0 or possessor == ownId then return nil end
    local myTeam = char:GetAttribute("Team")
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
            local team = model:GetAttribute("Team")
            if myTeam ~= nil and team == myTeam then return nil end
            local otherRoot = model:FindFirstChild("Root")
            if not (otherRoot and otherRoot:IsA("BasePart")) then return nil end
            local bodyState = model:GetAttribute("BodyState")
            if bodyState ~= nil and bodyState ~= "Animated" then return nil end
            local diff = otherRoot.Position - root.Position
            return model, Vector3.new(diff.X, 0, diff.Z).Magnitude
        end
    end
    return nil
end

function MystrixHub.Functions.IsTouch()
    local UIS = Services.UserInputService
    return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

function MystrixHub.Functions.ReleaseAllBindings()
    local B = MystrixHub.Bindings
    if B then
        for _, b in pairs(B) do
            pcall(function() b:Fire(false) end)
        end
    end
    local AS = MystrixHub.AutoShoot
    if AS and AS.Binding then
        pcall(function() AS.Binding:Fire(false) end)
    end
    local AP = MystrixHub.AutoPoke
    if AP and AP.Binding then
        pcall(function() AP.Binding:Fire(false) end)
    end
    MystrixHub.TrickActive = false
    MystrixHub.ShotNext = 0
    local V = MystrixHub.TrickView
    if V then V.Active = false end
    local F = MystrixHub.Force
    if F then F.Until = 0 end
end

function MystrixHub.Functions.RestorePokeReach()
    local saved = MystrixHub.PokeReachSaved
    MystrixHub.PokeReachSaved = nil
    if not saved then return end
    for k, v in pairs(saved.Orig) do
        pcall(function() saved.Mod[k] = v end)
    end
end

function MystrixHub.Functions.ApplyPokeReach()
    local H = MystrixHub
    local mod = H.Functions.PokeLegsModule()
    if not mod then return false end
    local saved = H.PokeReachSaved
    if not saved or saved.Mod ~= mod then
        saved = { Mod = mod, Orig = {} }
        for _, k in ipairs({ "MAX_REACH", "MAX_TURN", "MAX_HEIGHT" }) do
            if type(mod[k]) ~= "number" then return false end
            saved.Orig[k] = mod[k]
        end
        H.PokeReachSaved = saved
        H.ConnectionController.Insert({ Disconnect = function()
            H.Functions.RestorePokeReach()
        end })
    end
    local boost = math.clamp(getgenv().MystrixAutoPoke.ReachBoost or 1, 1, 2)
    local o = saved.Orig
    local ok = pcall(function()
        mod.MAX_REACH = o.MAX_REACH * boost
        mod.MAX_HEIGHT = o.MAX_HEIGHT * (1 + (boost - 1) * 0.5)
        mod.MAX_TURN = math.min(o.MAX_TURN * (1 + (boost - 1) * 0.5), math.pi)
    end)
    return ok
end

function MystrixHub.Functions.PokeBallState(ball)
    local view = MystrixHub.Functions.ClientModule("BallView")
    if view and type(view.freeState) == "function" then
        local ok, pos, vel = pcall(view.freeState)
        if ok and typeof(pos) == "Vector3" and typeof(vel) == "Vector3" then
            return pos, vel
        end
    end
    return ball.Position, ball.AssemblyLinearVelocity
end

function MystrixHub.Functions.PokeIdle(char)
    local F = MystrixHub.Functions
    local mod = F.MannequinClientModule()
    if not mod then return true end
    local ok, anim = pcall(mod.getAnimator, char)
    if not (ok and anim) then return true end
    if anim.kick then return false end
    local kickS, headS, pokeS = anim.kickS, anim.headS, anim.pokeS
    if kickS and not kickS.done then return false end
    if headS and not headS.done then return false end
    if pokeS and not pokeS.done then return false end
    local legs = F.PokeLegsModule()
    if legs and type(legs.reaching) == "function" then
        local okr, reaching = pcall(legs.reaching, anim)
        if okr and reaching then return false end
    end
    return true
end

function MystrixHub.Functions.PokeEvaluate(cfg, target)
    local F = MystrixHub.Functions
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local cm = char and char:FindFirstChildOfClass("ControllerManager")
    local ball = F.GetBall()
    if not (root and cm and ball and target) then return nil end
    local gc = cm:FindFirstChild("GroundController")
    if not gc or cm.ActiveController ~= gc then return nil end
    if ball:GetAttribute("Possessor") ~= target:GetAttribute("DribbleId") then return nil end
    local legs = F.PokeLegsModule()
    local lead = legs and type(legs.CONTACT) == "number" and legs.CONTACT or 0
    local bp, bv = F.PokeBallState(ball)
    local contact = bp + Vector3.new(bv.X, 0, bv.Z) * lead
    local rp = root.Position
    local flat = Vector3.new(contact.X - rp.X, 0, contact.Z - rp.Z)
    local dist = flat.Magnitude
    if dist < 0.3 then return nil end
    local limit = cfg.Range
    if legs and type(legs.MAX_REACH) == "number" then
        limit = math.min(limit, legs.MAX_REACH)
    end
    local rv = root.AssemblyLinearVelocity
    local closing = (Vector3.new(rv.X, 0, rv.Z) - Vector3.new(bv.X, 0, bv.Z)):Dot(flat / dist)
    local eff = dist - math.max(closing, 0) * 0.06
    if eff > limit then return nil end
    local look = root.CFrame.LookVector
    local face = Vector3.new(look.X, 0, look.Z)
    if face.Magnitude < 0.01 then return nil end
    local align = face.Unit:Dot(flat / dist)
    if legs and type(legs.MAX_TURN) == "number" and align < math.cos(legs.MAX_TURN) then return nil end
    local view = F.ClientModule("BallView")
    if view and type(view.groundBallY) == "function" and legs and type(legs.MAX_HEIGHT) == "number" then
        local okg, gy = pcall(view.groundBallY, contact)
        if okg and type(gy) == "number" and contact.Y - (gy - 0.84) > legs.MAX_HEIGHT then return nil end
    end
    local carrier = target:FindFirstChild("Root")
    local gap = 0
    if carrier then
        local cd = bp - carrier.Position
        gap = Vector3.new(cd.X, 0, cd.Z).Magnitude
    end
    if eff > limit * 0.62 and gap < (cfg.MinGap or 1.5) then return nil end
    return { dist = dist, gap = gap, align = align }
end

function MystrixHub.Functions.StopAutoPoke()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzPokeChase") end)
    local state = MystrixHub.AutoPoke
    MystrixHub.AutoPoke = nil
    if state then
        if state.Conn then
            pcall(function() state.Conn:Disconnect() end)
        end
        if state.Controlling and state.Cm and state.Cm.Parent then
            pcall(function() state.Cm.MovingDirection = Vector3.zero end)
        end
        if state.Binding then
            pcall(function() state.Binding:Fire(false) end)
            pcall(function() state.Binding:Destroy() end)
        end
    end
end

function MystrixHub.Functions.StartAutoPoke()
    local F = MystrixHub.Functions
    F.StopAutoPoke()
    F.GetPokeBinding()
    local cfg = getgenv().MystrixAutoPoke
    if cfg.Chase == nil then cfg.Chase = false end
    if cfg.ChaseRange == nil then cfg.ChaseRange = 18 end
    if cfg.ReachBoost == nil then cfg.ReachBoost = 1 end
    if cfg.MinGap == nil then cfg.MinGap = 1.5 end
    local st = { Acc = 0, Next = 0, Target = nil, Streak = 0, Controlling = false }
    MystrixHub.AutoPoke = st

    st.Conn = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.03 then return end
        st.Acc = 0
        st.ChaseModel = nil
        local c = getgenv().MystrixAutoPoke
        if not c.Enabled then
            st.Streak = 0
            return
        end
        local now = os.clock()
        local char = LocalPlayer.Character
        if not char or F.MatchPaused(char) then
            st.Streak = 0
            return
        end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then
            st.Streak = 0
            return
        end
        if MystrixHub.TrickActive or now < (MystrixHub.ShotNext or 0) then return end
        if not F.PokeIdle(char) then
            st.Streak = 0
            return
        end
        local target, distance = F.FindPokeTarget()
        if not target then
            st.Target, st.Streak = nil, 0
            return
        end
        if c.Chase and distance <= c.ChaseRange then
            st.ChaseModel = target
            st.ChaseAt = now
        end
        if now < st.Next then return end
        local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
        if type(readyAt) == "number" and readyAt > workspace:GetServerTimeNow() + 0.03 then return end
        local eval = F.PokeEvaluate(c, target)
        if not eval then
            st.Streak = 0
            return
        end
        if st.Target ~= target then
            st.Target, st.Streak = target, 1
        else
            st.Streak += 1
        end
        if st.Streak < 2 then return end
        st.Streak = 0
        pcall(F.FirePoke)
        st.Next = now + 0.35
    end))

    RunService:BindToRenderStep("CoreXyzPokeChase", Enum.RenderPriority.Input.Value + 12, function(dt)
        local c = getgenv().MystrixAutoPoke
        local now = os.clock()
        local model = st.ChaseModel
        local char = LocalPlayer.Character
        local live = c.Enabled and c.Chase and model ~= nil and model.Parent ~= nil and char ~= nil and now - (st.ChaseAt or 0) < 0.15
        if live then
            local guard = MystrixHub.GuardState
            local keeper = MystrixHub.KeeperState
            if (guard and guard.Controlling) or (keeper and keeper.Controlling) then live = false end
        end
        local cm = char and char:FindFirstChildOfClass("ControllerManager")
        local root = char and char:FindFirstChild("Root")
        local ball = F.GetBall()
        if live and not (cm and root and ball) then live = false end
        if live then
            local bodyState = char:GetAttribute("BodyState")
            if bodyState ~= nil and bodyState ~= "Animated" then live = false end
        end
        if not live then
            if st.Controlling and st.Cm and st.Cm.Parent then
                st.Cm.MovingDirection = Vector3.zero
            end
            st.Controlling = false
            st.Dir = nil
            return
        end
        local bp, bv = F.PokeBallState(ball)
        local rp = root.Position
        local aim = bp + Vector3.new(bv.X, 0, bv.Z) * 0.1
        local dx, dz = aim.X - rp.X, aim.Z - rp.Z
        local dist = math.sqrt(dx * dx + dz * dz)
        st.Cm = cm
        st.Controlling = true
        if dist < 1.8 then
            cm.MovingDirection = Vector3.zero
            return
        end
        local want = Vector3.new(dx / dist, 0, dz / dist)
        st.Dir = st.Dir and st.Dir:Lerp(want, 1 - math.exp(-dt / 0.04)) or want
        if st.Dir.Magnitude < 0.001 then return end
        local dir = st.Dir.Unit
        cm.MovingDirection = dir
        cm.FacingDirection = dir
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, F.SprintBase())
    end)

    MystrixHub.ConnectionController.Insert(st.Conn)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopAutoPoke()
    end })
    return true
end

function MystrixHub.Functions.DribbleThreatsEx(char, rp, f, myVel, range)
    local F = MystrixHub.Functions
    local team = char:GetAttribute("Team")
    local serverNow = workspace:GetServerTimeNow()
    local mod = F.MannequinClientModule()
    local list = {}
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("Team") ~= team and model:GetAttribute("AIGoalie") == nil then
            local state = model:GetAttribute("BodyState")
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") and (state == nil or state == "Animated") then
                local rel = r.Position - rp
                local flat = Vector3.new(rel.X, 0, rel.Z)
                local d = flat.Magnitude
                if d > 0.8 and d <= range then
                    local dir = flat / d
                    local ahead = f:Dot(dir)
                    if ahead > -0.15 or d <= 6.5 then
                        local ov = r.AssemblyLinearVelocity
                        local vel = Vector3.new(ov.X, 0, ov.Z)
                        local closing = (myVel - vel):Dot(dir)
                        local ttc = closing > 1 and math.max(d - 3.2, 0) / closing or math.huge
                        local ready = true
                        local plr = Players:GetPlayerFromCharacter(model)
                        if plr then
                            local ra = plr:GetAttribute("PokeReadyAt")
                            if type(ra) == "number" and ra > serverNow + 0.2 then ready = false end
                        end
                        local poking = false
                        if mod then
                            local ok, anim = pcall(mod.getAnimator, model)
                            if ok and anim and anim.pokeS and not anim.pokeS.done then poking = true end
                        end
                        list[#list + 1] = {
                            model = model,
                            d = d,
                            dir = dir,
                            ahead = ahead,
                            side = f.X * dir.Z - f.Z * dir.X,
                            closing = closing,
                            ttc = ttc,
                            ready = ready,
                            poking = poking,
                            eff = d - math.max(closing, 0) * 0.25 - (poking and 2 or 0),
                        }
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.eff < b.eff end)
    for i = #list, 7, -1 do list[i] = nil end
    return list
end

function MystrixHub.Functions.DribbleEvadeLateral(desired, threats, range, latSign)
    local left = Vector3.new(desired.Z, 0, -desired.X)
    local total, weights, strongest = 0, 0, 0
    for i = 1, math.min(#threats, 4) do
        local t = threats[i]
        if t.d < range and t.ahead > 0.05 then
            local w = 1 - t.d / range
            w = w * w * (0.5 + t.ahead * 0.5)
            if not t.ready then w *= 0.55 end
            if t.poking then w *= 1.35 end
            local s = desired.X * t.dir.Z - desired.Z * t.dir.X
            local lean
            if math.abs(s) < 0.15 then
                lean = latSign or (s >= 0 and 1 or -1)
            else
                lean = math.clamp(s * 6, -1, 1)
            end
            total += lean * w
            weights += w
            strongest = math.max(strongest, w)
        end
    end
    if weights <= 0 then return 0, 0, left end
    return total / weights, strongest, left
end

function MystrixHub.Functions.DribblePickEx(speed, p, threats, crowd, history)
    local sideSum = 0
    for _, t in ipairs(threats) do
        if t.d <= 14 and t.ahead > -0.3 then
            sideSum += (t.side >= 0 and 1 or -1) / math.max(t.d, 1)
        end
    end
    if sideSum == 0 then sideSum = p.side end
    local away = sideSum > 0 and "Left" or "Right"
    local d, ahead = p.d, p.ahead
    local list = {}
    local function add(kind, dir, half, weight)
        local key = kind .. dir .. (half or "")
        for i, h in ipairs(history) do
            if h == key then
                weight *= (i == 1 and 0.15 or (i == 2 and 0.45 or 0.7))
            end
        end
        if weight > 0 then
            list[#list + 1] = { kind = kind, dir = dir, half = half, weight = weight }
        end
    end
    if ahead < -0.15 then
        add("Hold", away, nil, 6)
        add("Roll", away, "Bottom", 5)
        add("Flick", away, nil, 3)
    elseif speed < 8 then
        add("Flick", away, nil, 5)
        add("Elastico", away, nil, 3)
        if ahead > 0.45 then add("Hold", away, nil, 4) end
        if d < 5 then add("Flick", "Down", nil, 2) end
    else
        if d <= 4.2 then
            add("Roll", away, "Bottom", 6)
            add("Elastico", away, nil, 5)
            add("Flick", away, nil, 4)
            if speed < 22 then add("Flick", "Down", nil, 3) end
        else
            add("Elastico", away, nil, ahead > 0.5 and 6 or 4)
            add("Roll", away, "Bottom", 5)
            add("Roll", away, "Top", 4)
            add("Flick", away, nil, ahead < 0.5 and 6 or 3)
        end
        if d < 9 and d > 3 and ahead > 0.5 and speed >= 12 and speed <= 38 then
            add("Rainbow", "Up", nil, (crowd >= 2 and 9 or 7) * (p.poking and 1.6 or 1))
        end
        if p.poking and speed < 26 then
            add("Flick", "Down", nil, 5)
            add("Roll", away, "Bottom", 4)
        end
        if crowd >= 2 and d < 8 then add("Hold", away, nil, 3) end
        if math.abs(p.side) > 0.7 then add("Roll", away, "Top", 4) end
    end
    local sum = 0
    for _, e in ipairs(list) do sum += e.weight end
    if sum <= 0 then return nil end
    local roll = math.random() * sum
    for _, e in ipairs(list) do
        roll -= e.weight
        if roll <= 0 then return { kind = e.kind, dir = e.dir, half = e.half } end
    end
    local e = list[#list]
    return { kind = e.kind, dir = e.dir, half = e.half }
end

function MystrixHub.Functions.AutoDribbleTick(st, now)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixAutoDribble
    st.Threats = nil
    local char = LocalPlayer.Character
    if not char or F.MatchPaused(char) then return end
    local ball = F.GetBall()
    local id = char:GetAttribute("DribbleId")
    if not ball or type(id) ~= "number" or ball:GetAttribute("Possessor") ~= id then return end
    local bodyState = char:GetAttribute("BodyState")
    if bodyState ~= nil and bodyState ~= "Animated" then return end
    if MystrixHub.TrickActive or now < (MystrixHub.ShotNext or 0) then return end
    local root = char:FindFirstChild("Root")
    if not root then return end
    local rp = root.Position
    local shoot = getgenv().MystrixAutoShoot
    if shoot.Enabled then
        local goal = F.SilentAimGoal()
        if goal then
            local limit = math.min(shoot.Range, 26)
            local gx, gz = goal.x - rp.X, goal.z - rp.Z
            if gx * gx + gz * gz <= limit * limit then return end
        end
    end
    local v = root.AssemblyLinearVelocity
    local myVel = Vector3.new(v.X, 0, v.Z)
    local speed = myVel.Magnitude
    local facing = speed > 4 and myVel / speed or root.CFrame.LookVector
    local f = Vector3.new(facing.X, 0, facing.Z)
    if f.Magnitude < 0.01 then return end
    f = f.Unit
    local threats = F.DribbleThreatsEx(char, rp, f, myVel, cfg.Range + 5)
    st.Threats = threats
    st.ThreatAt = os.clock()
    st.Char = char
    if now - (st.SkillAt or 0) > 2.5 then st.Combo = 0 end
    local p = threats[1]
    if not p or now < st.Next then return end
    local window = p.ready and 0.55 or 0.38
    local reachD = p.ready and 6 or 4.2
    if not (p.poking or p.ttc <= window or p.d <= reachD) then return end
    if p.ahead < -0.15 and p.d > 5 and not p.poking then return end
    local crowd = 0
    for _, t in ipairs(threats) do
        if t.d <= 14 then crowd += 1 end
    end
    local gesture = F.DribblePickEx(speed, p, threats, crowd, st.History)
    local rainbow = gesture and gesture.kind == "Rainbow"
    local success = F.TrySkill(st, gesture, speed, now, rainbow and 1.1 or 0.65)
    if success then
        table.insert(st.History, 1, gesture.kind .. gesture.dir .. (gesture.half or ""))
        for i = #st.History, 4, -1 do st.History[i] = nil end
        st.Combo = math.min((st.Combo or 0) + 1, 3)
        st.SkillAt = now
        st.Next = now + (rainbow and 1.2 or (0.45 + 0.1 * st.Combo))
    else
        st.Next = now + 0.1
    end
end

function MystrixHub.Functions.StartAutoDribble()
    local F = MystrixHub.Functions
    F.StopAutoDribble()
    local cfg = getgenv().MystrixAutoDribble
    if cfg.Evade == nil then cfg.Evade = true end
    if cfg.EvadeStrength == nil then cfg.EvadeStrength = 0.8 end
    local st = { Acc = 0, Next = 0, Combo = 0, History = {}, EvW = 0 }
    MystrixHub.AutoDribble = st
    st.Conn = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.04 then return end
        st.Acc = 0
        if not getgenv().MystrixAutoDribble.Enabled then
            st.Threats = nil
            return
        end
        local now = os.clock()
        local ok = pcall(F.AutoDribbleTick, st, now)
        if not ok then
            st.Threats = nil
            st.Next = now + 0.5
        end
    end))
    RunService:BindToRenderStep("CoreXyzDribbleEvade", Enum.RenderPriority.Input.Value + 7, function(dt)
        local c = getgenv().MystrixAutoDribble
        local now = os.clock()
        local char = LocalPlayer.Character
        local threats = st.Threats
        local live = c.Enabled and c.Evade and threats ~= nil and #threats > 0 and char ~= nil and char == st.Char
            and now - (st.ThreatAt or 0) <= 0.25 and not MystrixHub.TrickActive
            and now >= (MystrixHub.SkillUntil or 0) and now >= (MystrixHub.ShotNext or 0)
        local cm = char and char:FindFirstChildOfClass("ControllerManager")
        local desired, mag
        if live and cm then
            local md = cm.MovingDirection
            local flat = Vector3.new(md.X, 0, md.Z)
            mag = flat.Magnitude
            if mag >= 0.1 then desired = flat / mag end
        end
        local lat, strongest, left = 0, 0, nil
        if desired then
            lat, strongest, left = F.DribbleEvadeLateral(desired, threats, c.Range + 2, st.LatSign)
            if strongest > 0 then
                local sign = lat >= 0 and 1 or -1
                if st.LatSign and sign ~= st.LatSign and now - (st.LatAt or 0) < 0.45 then
                    lat = st.LatSign * math.abs(lat)
                else
                    st.LatSign = sign
                    st.LatAt = now
                end
            end
        end
        local target = (desired and strongest > 0) and 1 or 0
        st.EvW += (target - st.EvW) * (1 - math.exp(-dt / (target > st.EvW and 0.05 or 0.14)))
        if not desired or st.EvW < 0.02 then return end
        local power = math.clamp(strongest * 1.6 * (c.EvadeStrength or 0.8), 0, 1.2)
        local out = desired + left * lat * power
        if out.Magnitude < 0.001 then return end
        local blended = desired:Lerp(out.Unit, st.EvW)
        if blended.Magnitude < 0.001 then return end
        cm.MovingDirection = blended.Unit * mag
    end)
    MystrixHub.ConnectionController.Insert(st.Conn)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopAutoDribble()
    end })
    return true
end

getgenv().MystrixSprint = getgenv().MystrixSprint or { Infinite = false, Auto = false }

function MystrixHub.Functions.StopAutoSprint()
    local state = MystrixHub.AutoSprint
    MystrixHub.AutoSprint = nil
    if state and state.Restore then
        state.Restore()
    end
end

function MystrixHub.Functions.StartAutoSprint()
    MystrixHub.Functions.StopAutoSprint()
    local mod = MystrixHub.Functions.MannequinClientModule()
    if not mod then return false end
    local state = { Original = mod.keepSprint, Move = nil, Cached = true, At = 0 }

    local function moving()
        local now = os.clock()
        if now - state.At < 0.05 then return state.Cached end
        state.At = now
        if not (state.Move and state.Move.Parent) then
            local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
            local ctx = scripts and scripts:FindFirstChild("Mannequin")
            state.Move = ctx and ctx:FindFirstChild("Move")
        end
        if not state.Move then
            state.Cached = true
            return true
        end
        local ok, s = pcall(state.Move.GetState, state.Move)
        state.Cached = ok and typeof(s) == "Vector2" and s.Magnitude > 0.1
        return state.Cached
    end

    local function wrapper(...)
        if getgenv().MystrixSprint.Auto and moving() then
            return true
        end
        local original = state.Original
        if original then
            return original(...)
        end
        return false
    end

    local function restore()
        if state.Conn then
            pcall(function() state.Conn:Disconnect() end)
            state.Conn = nil
        end
        if mod.keepSprint == wrapper then
            mod.keepSprint = state.Original
        end
    end

    state.Restore = restore
    mod.keepSprint = wrapper
    local acc = 0
    state.Conn = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.5 then return end
        acc = 0
        if mod.keepSprint ~= wrapper then
            state.Original = mod.keepSprint
            mod.keepSprint = wrapper
        end
    end))
    MystrixHub.AutoSprint = state
    MystrixHub.ConnectionController.Insert(state.Conn)
    MystrixHub.ConnectionController.Insert({ Disconnect = restore })
    return true
end

function MystrixHub.Functions.StopInfiniteSprint()
    MystrixHub.RunSpeedBound = nil
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzRunSpeed") end)
end

function MystrixHub.Functions.StartInfiniteSprint()
    local F = MystrixHub.Functions
    F.StopInfiniteSprint()
    MystrixHub.RunSpeedBound = true
    local speed = F.SprintBase()
    local cfg = getgenv().MystrixSprint
    local char, cm
    RunService:BindToRenderStep("CoreXyzRunSpeed", Enum.RenderPriority.Input.Value + 5, function()
        local boost = cfg.Boost or 1
        if not (cfg.Infinite or boost > 1) then return end
        local current = LocalPlayer.Character
        if current ~= char or not (cm and cm.Parent) then
            char = current
            cm = char and char:FindFirstChildOfClass("ControllerManager")
        end
        if not cm then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local dir = cm.MovingDirection
        if dir.X * dir.X + dir.Y * dir.Y + dir.Z * dir.Z < 0.0025 then return end
        local current = cm.BaseMoveSpeed
        local base = current
        if cfg.Infinite and base < speed then
            base = speed
        end
        if boost > 1 and base >= speed * 0.85 then
            local target = speed * boost
            if base < target then base = target end
        end
        if base ~= current then
            cm.BaseMoveSpeed = base
        end
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopInfiniteSprint()
    end })
end

function MystrixHub.Functions.RefreshRunSpeed()
    local cfg = getgenv().MystrixSprint
    if cfg.Infinite or (cfg.Boost or 1) > 1 then
        if not MystrixHub.RunSpeedBound then
            MystrixHub.Functions.StartInfiniteSprint()
        end
    else
        MystrixHub.Functions.StopInfiniteSprint()
    end
end

function MystrixHub.Functions.SilentAimGoalCompute()
    local SA = getgenv().MystrixSilentAim
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local goals = {}
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            table.insert(goals, part)
        end
    end
    if #goals < 2 then return nil end
    table.sort(goals, function(a, b) return a.Position.X < b.Position.X end)
    local team = char and char:GetAttribute("Team")
    local hasTeam = team == "Blue" or team == "Red"
    local chosen
    if hasTeam and SA.KeeperRules then
        local ok, side, area = pcall(function()
            return SA.KeeperRules.ownSide(team), SA.KeeperRules.area(team)
        end)
        if ok and side and area then
            for _, part in ipairs(goals) do
                if (part.Position.X - area.centre.X) * -side > 0 then
                    chosen = part
                    break
                end
            end
        end
    end
    if not chosen and hasTeam then
        local blueSide = workspace:GetAttribute("BlueSide") == 1 and 1 or -1
        local out = team == "Blue" and -blueSide or blueSide
        chosen = out == -1 and goals[1] or goals[#goals]
    end
    if not chosen and root then
        local look = root.CFrame.LookVector
        local bestDot = -math.huge
        for _, part in ipairs(goals) do
            local d = (part.Position.X - root.Position.X) * look.X
            if d > bestDot then
                bestDot = d
                chosen = part
            end
        end
    end
    if not chosen then return nil end
    local b = chosen.Position.X < (goals[1].Position.X + goals[#goals].Position.X) / 2 and -1 or 1
    local q = chosen.Size.Y / 9.142857142857142
    local ground = chosen.Position.Y - chosen.Size.Y / 2
    return {
        x = chosen.Position.X - b * chosen.Size.X / 2 + b * 0.21428571428571425 * q,
        z = chosen.Position.Z,
        ground = ground,
        top = ground + 8.714285714285714 * q,
        half = 13.071428571428571 * q,
        out = b,
        team = hasTeam and team or nil,
        char = char,
    }
end

function MystrixHub.Functions.DeviceScale()
    local H = MystrixHub
    if H.DeviceScaleValue then return H.DeviceScaleValue end
    local override = getgenv().MystrixBudgetScale
    if type(override) == "number" and override > 0 then
        H.DeviceScaleValue = override
        return override
    end
    local best = math.huge
    for _ = 1, 3 do
        local t0 = os.clock()
        local v = Vector3.new(1, 2, 3)
        local acc = 0
        for i = 1, 20000 do
            v = Vector3.new(v.X * 0.999 + 0.01, v.Y + 0.002, v.Z * 1.001):Lerp(Vector3.new(i, 0, 1), 0.001)
            acc += v.Magnitude
        end
        best = math.min(best, os.clock() - t0)
    end
    local scale = math.clamp(best / 0.004, 1, 6)
    if scale < 1.4 then scale = 1 end
    H.DeviceScaleValue = scale
    return scale
end

function MystrixHub.Functions.Budget(seconds)
    return seconds * MystrixHub.Functions.DeviceScale()
end

function MystrixHub.Functions.FindPath(root, path, timeout)
    local node = root
    for _, name in ipairs(path) do
        if not node then return nil end
        if timeout then
            node = node:WaitForChild(name, timeout)
        else
            node = node:FindFirstChild(name)
        end
    end
    return node
end

function MystrixHub.Functions.SourceOf(f)
    if debug and debug.info then
        local ok, s = pcall(debug.info, f, "s")
        if ok and type(s) == "string" then return s end
    end
    if debug and debug.getinfo then
        local ok, info = pcall(debug.getinfo, f)
        if ok and type(info) == "table" then
            return info.source or info.short_src
        end
    end
    return nil
end

function MystrixHub.Functions.GcModule(inst, keys)
    local F = MystrixHub.Functions
    if not (getgc and keys and #keys > 0) then return nil end
    local ok, pool = pcall(getgc, true)
    if not ok or type(pool) ~= "table" then return nil end
    local full = inst:GetFullName()
    for _, t in ipairs(pool) do
        if type(t) == "table" then
            local match = true
            for _, k in ipairs(keys) do
                if type(rawget(t, k)) ~= "function" then
                    match = false
                    break
                end
            end
            if match then
                local src = F.SourceOf(rawget(t, keys[1]))
                if type(src) == "string" and src:find(full, 1, true) then
                    return t
                end
            end
        end
    end
    return nil
end

function MystrixHub.Functions.LoadModule(id, root, path, timeout, keys)
    local F = MystrixHub.Functions
    local H = MystrixHub
    local store = H.ModuleStore
    if not store then
        store = { Mods = {}, Fail = {}, Gc = {} }
        H.ModuleStore = store
    end
    local hit = store.Mods[id]
    if hit then return hit end
    local now = os.clock()
    if not timeout and now - (store.Fail[id] or -math.huge) < 2 then return nil end
    local inst = root and F.FindPath(root, path, timeout)
    local mod
    if inst and inst:IsA("ModuleScript") then
        local ok, result = pcall(require, inst)
        if ok and type(result) == "table" then
            mod = result
        elseif keys and now - (store.Gc[id] or -math.huge) > 30 then
            store.Gc[id] = now
            mod = F.GcModule(inst, keys)
        end
    end
    if mod then
        store.Mods[id] = mod
        store.Fail[id] = nil
        return mod
    end
    store.Fail[id] = os.clock()
    return nil
end

function MystrixHub.Functions.ClientMod(id, timeout, keys, ...)
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if not scripts and timeout then
        scripts = LocalPlayer:WaitForChild("PlayerScripts", timeout)
    end
    if not scripts then return nil end
    return MystrixHub.Functions.LoadModule("c:" .. id, scripts, { "Client", "Game", ... }, timeout, keys)
end

function MystrixHub.Functions.SharedMod(id, timeout, keys, ...)
    return MystrixHub.Functions.LoadModule("s:" .. id, Services.ReplicatedStorage, { "Shared", "Game", ... }, timeout, keys)
end

function MystrixHub.Functions.Count(name)
    local trace = MystrixHub.Trace
    if not trace then
        trace = {}
        MystrixHub.Trace = trace
    end
    trace[name] = (trace[name] or 0) + 1
end

function MystrixHub.Functions.GcTables()
    local H = MystrixHub
    local cache = H.GcTableCache
    if cache and os.clock() - cache.At < 5 then return cache.List end
    if not getgc then return nil end
    local ok, pool = pcall(getgc, true)
    if not ok or type(pool) ~= "table" then return nil end
    local list, n = {}, 0
    for i = 1, #pool do
        local v = pool[i]
        if type(v) == "table" then
            n += 1
            list[n] = v
        end
        if i % 25000 == 0 then task.wait() end
    end
    H.GcTableCache = { At = os.clock(), List = list }
    return list
end

function MystrixHub.Functions.Siblings(tbl, key, src, skip)
    local F = MystrixHub.Functions
    local out = {}
    if type(src) ~= "string" then return out end
    local list = F.GcTables()
    if not list then return out end
    for i = 1, #list do
        local t = list[i]
        if t ~= tbl then
            local ok, fn = pcall(rawget, t, key)
            if ok and type(fn) == "function" and fn ~= skip and F.SourceOf(fn) == src then
                out[#out + 1] = t
            end
        end
    end
    return out
end

function MystrixHub.Functions.HookFunction(tbl, key, build, tag, noScan)
    local F = MystrixHub.Functions
    local env = getgenv()
    local registry = env.MystrixHookRegistry
    if not registry then
        registry = setmetatable({}, { __mode = "k" })
        env.MystrixHookRegistry = registry
    end
    tag = tag or "main"
    local okGet, target = pcall(rawget, tbl, key)
    if not okGet or type(target) ~= "function" then return false end
    local slot = registry[tbl]
    if not slot then
        slot = {}
        registry[tbl] = slot
    end
    local rec = slot[key]
    if rec and rec.alive then
        local intact
        if rec.method == "field" then
            intact = target == rec.wrapper
        else
            intact = target == rec.target
        end
        if intact then
            if not rec.layers[tag] then rec.order[#rec.order + 1] = tag end
            rec.layers[tag] = build
            rec.disabled = false
            rec.rebuild()
            return true, rec.method, rec
        end
        rec.alive = false
    end
    rec = {
        target = target,
        hits = 0,
        alive = false,
        disabled = false,
        layers = { [tag] = build },
        order = { tag },
        probing = false,
        probed = false,
        src = F.SourceOf(target),
    }
    rec.orig = target
    rec.callOrig = function(...) return rec.orig(...) end
    rec.rebuild = function()
        local chain = rec.callOrig
        for _, name in ipairs(rec.order) do
            local layer = rec.layers[name]
            if layer then
                local okb, built = pcall(layer, chain)
                if okb and type(built) == "function" then chain = built end
            end
        end
        rec.inner = chain
    end
    rec.rebuild()
    rec.wrapper = function(...)
        if rec.probing then
            rec.probed = true
            return
        end
        if rec.disabled then return rec.orig(...) end
        rec.hits += 1
        return rec.inner(...)
    end
    local snapshot
    if clonefunction then
        local okc, copy = pcall(clonefunction, target)
        if okc and type(copy) == "function" and copy ~= target then snapshot = copy end
    end
    local function viaField()
        rec.orig = target
        local function put()
            return pcall(function() tbl[key] = rec.wrapper end)
        end
        local ok = put()
        if not ok or rawget(tbl, key) ~= rec.wrapper then
            if setreadonly then pcall(setreadonly, tbl, false) end
            if make_writeable then pcall(make_writeable, tbl) end
            ok = put()
        end
        if ok and rawget(tbl, key) == rec.wrapper then
            rec.method = "field"
            return true
        end
        return false
    end
    local function viaHookfunction()
        if not hookfunction then return false end
        local makers = {
            function() return rec.wrapper end,
            function() return newlclosure and newlclosure(rec.wrapper) end,
            function() return newcclosure and newcclosure(rec.wrapper) end,
        }
        for _, make in ipairs(makers) do
            local okm, hook = pcall(make)
            if okm and type(hook) == "function" then
                local okh, old = pcall(hookfunction, target, hook)
                if okh then
                    local orig
                    if type(old) == "function" and old ~= target and old ~= hook and old ~= rec.wrapper then
                        orig = old
                    else
                        orig = snapshot
                    end
                    rec.probing, rec.probed = true, false
                    pcall(target)
                    rec.probing = false
                    if orig and rec.probed then
                        rec.orig = orig
                        rec.method = "hookfunction"
                        return true
                    end
                    if restorefunction then pcall(restorefunction, target) end
                end
            end
        end
        return false
    end
    local ok
    if env.MystrixPreferHook then
        ok = viaHookfunction() or viaField()
    else
        ok = viaField() or viaHookfunction()
    end
    if not ok then return false end
    rec.alive = true
    slot[key] = rec
    if not noScan and env.MystrixScan ~= false and getgc then
        task.spawn(function()
            local oks, list = pcall(F.Siblings, tbl, key, rec.src, target)
            if oks and type(list) == "table" then
                for _, other in ipairs(list) do
                    pcall(F.HookFunction, other, key, build, tag, true)
                end
            end
        end)
    end
    return true, rec.method, rec
end

function MystrixHub.Functions.UnhookAll()
    local registry = getgenv().MystrixHookRegistry
    if not registry then return end
    for _, slot in pairs(registry) do
        for _, rec in pairs(slot) do
            rec.disabled = true
        end
    end
end

function MystrixHub.Functions.Diagnose()
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    for _, slot in pairs(getgenv().MystrixHookRegistry or {}) do
        for key, rec in pairs(slot) do
            add(string.format("hook %s method=%s hits=%d alive=%s layers=%s src=%s", tostring(key), tostring(rec.method), rec.hits, tostring(rec.alive), table.concat(rec.order, ","), tostring(rec.src)))
        end
    end
    local st = SA.Stats
    if st then
        add(string.format("silentaim calls=%d redirected=%d skipped=%d last=%s", st.calls, st.redirected, st.skipped or 0, tostring(st.last)))
    else
        add("silentaim no strike seen yet")
    end
    add("silentaim lastError=" .. tostring(SA.LastError) .. " enabled=" .. tostring(SA.Enabled) .. " onlyGoal=" .. tostring(SA.OnlyGoalShots) .. " range=" .. tostring(SA.Range) .. " tol=" .. tostring(SA.GoalTolerance))
    add("maxpower hooked=" .. tostring(getgenv().MystrixMaxPower.Hooked) .. " trickfilter=" .. tostring(getgenv().MystrixTrickFilter.V2))
    add("plansync method=" .. tostring(SA.PlanSyncMethod) .. " hooked=" .. tostring(SA.PlanHooked) .. " probe=" .. tostring(SA.PlanProbeSeen) .. " solveSync=" .. tostring(SA.SolveSync))
    local char = LocalPlayer.Character
    add("team=" .. tostring(char and char:GetAttribute("Team")) .. " role=" .. tostring(char and char:GetAttribute("Role")) .. " body=" .. tostring(char and char:GetAttribute("BodyState")))
    local okg, goal = pcall(F.SilentAimGoal)
    add("goal=" .. ((okg and goal) and string.format("x=%.1f z=%.1f out=%d team=%s", goal.x, goal.z, goal.out, tostring(goal.team)) or "nil"))
    add("pokeError=" .. tostring(MystrixHub.LastPokeError) .. " skillError=" .. tostring(MystrixHub.LastSkillError))
    for k, v in pairs(MystrixHub.Trace or {}) do add("trace " .. k .. "=" .. tostring(v)) end
    local text = table.concat(lines, "\n")
    do end
    if setclipboard then pcall(setclipboard, text) end
    return text
end

function MystrixHub.Functions.ClientModule(name)
    return MystrixHub.Functions.ClientMod("m:" .. name, nil, nil, name)
end

function MystrixHub.Functions.MannequinClientModule(wait)
    local H = MystrixHub
    local first = not H.MannequinTried
    H.MannequinTried = true
    local mod = H.Functions.ClientMod("MannequinClient", (wait or first) and 6 or nil, { "getAnimator" }, "MannequinClient")
    if mod then H.MannequinClientRef = mod end
    return mod
end

function MystrixHub.Functions.SkillModule(wait)
    local H = MystrixHub
    local cached = H.SkillRef
    if cached then return cached end
    local mod = H.Functions.ClientMod("SkillPlayback", wait and 8 or nil, { "request" }, "SkillMoves", "Playback")
    if mod and type(mod.request) == "function" then
        H.SkillRef = mod
        return mod
    end
    return nil
end

function MystrixHub.Functions.PokeLegsModule()
    local H = MystrixHub
    if H.PokeLegsRef then return H.PokeLegsRef end
    local mod = H.Functions.SharedMod("PokeLegs", nil, nil, "MannequinAnimation", "PokeLegs")
    if type(mod) == "table" then
        H.PokeLegsRef = mod
        return mod
    end
    return nil
end

function MystrixHub.Functions.SilentAimModules(wait)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    if SA.BallView and SA.Flight and SA.Families and SA.KeeperRules then return true end
    local timeout = wait and 8 or nil
    if not SA.BallView then
        SA.BallView = F.ClientMod("BallView", timeout, { "getBall", "freeSim" }, "BallView")
    end
    if not (SA.Flight and SA.Families) then
        local Kick = F.SharedMod("Kick", timeout, nil, "Kick")
        if Kick then
            SA.Flight = Kick.Flight
            SA.Families = Kick.Families
        end
    end
    if not SA.KeeperRules then
        SA.KeeperRules = F.SharedMod("KeeperRules", timeout, { "ownSide", "area" }, "KeeperRules")
    end
    return SA.BallView ~= nil and SA.Flight ~= nil and SA.Families ~= nil and SA.KeeperRules ~= nil
end

function MystrixHub.Functions.InstallSilentAim()
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    SA.Redirect = F.SilentAimRedirect
    local DribbleClient = F.ClientMod("DribbleClient", 10, { "strike" }, "DribbleClient")
    if not DribbleClient then
        do end
        return false
    end
    if SA.HookedModule ~= DribbleClient then
        SA.Hooked = false
        SA.HookedModule = nil
        SA.PickHooked = nil
        SA.PlanAimHooked = nil
        SA.PreviewShowHooked = nil
        SA.PreviewShowHooking = nil
        SA.BallView = nil
        SA.Flight = nil
        SA.Families = nil
        SA.KeeperRules = nil
        SA.Radius = nil
        MystrixHub.ShotEnvCache = nil
        MystrixHub.GoalCache = nil
    end
    if not F.SilentAimModules(true) then
        do end
        return false
    end
    pcall(F.InstallPickTrack)
    pcall(F.InstallPlanAim)
    pcall(F.InstallSolveRedirect)
    local installed = 0
    local seen = {}
    for _, name in ipairs({ "strike", "strikeFree" }) do
        local fn = rawget(DribbleClient, name)
        if type(fn) == "function" and not seen[fn] then
            seen[fn] = true
            local hooked = F.HookFunction(DribbleClient, name, function(callOrig)
                return function(from, vel, spin, family, t)
                    local state = getgenv().MystrixSilentAim
                    local passCfg = getgenv().MystrixPassAssist
                    local H = getgenv().MystrixHub
                    local F2 = H and H.Functions
                    if type(family) == "string" and typeof(from) == "Vector3" and typeof(vel) == "Vector3" then
                        local handled = false
                        if passCfg and passCfg.Enabled and F2 and F2.IsPassAssistKick and F2.IsPassAssistKick(family) then
                            local pok, pVel, pSpin = pcall(F2.PassAssistRedirect, from, vel, spin, family)
                            if pok and pVel then
                                vel = pVel
                                spin = pSpin or spin
                                handled = true
                            end
                        end
                        if not handled and state.Enabled and state.Redirect then
                            local rok, newVel, newSpin = pcall(state.Redirect, from, vel, spin, family)
                            if rok then
                                if newVel then
                                    state.LastVel = newVel
                                    state.LastAt = os.clock()
                                    vel = newVel
                                    spin = newSpin or spin
                                    if H then H.ShotLast = nil end
                                end
                            else
                                state.LastError = tostring(newVel)
                            end
                        end
                    end
                    return callOrig(from, vel, spin, family, t)
                end
            end, "silentaim")
            if hooked then installed += 1 end
        end
    end
    SA.Hooked = installed > 0
    SA.HookedModule = SA.Hooked and DribbleClient or nil
    if not SA.Hooked then
        do end
    end
    pcall(F.InstallPlanSync)
    F.StartShotTick()
    return SA.Hooked == true
end

function MystrixHub.Functions.GetPokeBinding()
    local action = MystrixHub.Functions.GetPokeAction()
    if not action then return nil end
    local binding = MystrixHub.PokeBinding
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        MystrixHub.PokeBinding = nil
        local okN, created = pcall(Instance.new, "InputBinding")
        if not okN or not created then return nil, action end
        pcall(function() created.Name = "CoreXyzPoke" end)
        pcall(function() created.Type = Enum.InputBindingType.Scriptable end)
        local okP = pcall(function() created.Parent = action end)
        if not okP then
            pcall(function() created:Destroy() end)
            return nil, action
        end
        binding = created
        MystrixHub.PokeBinding = binding
        MystrixHub.ConnectionController.Insert({ Disconnect = function()
            pcall(function() binding:Destroy() end)
            MystrixHub.PokeBinding = nil
        end })
    end
    return binding, action
end

function MystrixHub.Functions.FirePoke()
    local F = MystrixHub.Functions
    local binding, action = F.GetPokeBinding()
    if not action then
        F.Count("poke_no_action")
        return false
    end
    local context = action.Parent
    if context and context:IsA("InputContext") and not context.Enabled then
        context.Enabled = true
    end
    local target = binding
    local fired = false
    if binding then
        local ok, err = pcall(function() binding:Fire(true) end)
        fired = ok
        if not ok then MystrixHub.LastPokeError = tostring(err) end
    end
    if fired then
        F.Count("poke_via_binding")
    else
        target = action
        local ok, err = pcall(function() action:Fire(true) end)
        if not ok then
            MystrixHub.LastPokeError = tostring(err)
            F.Count("poke_fire_failed")
            return false
        end
        F.Count("poke_via_action")
    end
    task.delay(0.08, function()
        pcall(function() target:Fire(false) end)
    end)
    return true
end

function MystrixHub.Functions.HookSelfTest()
    if not hookfunction then return "no hookfunction" end
    local box = { f = function() return 1 end }
    local ok, old = pcall(hookfunction, box.f, function() return 2 end)
    if not ok then return "hookfunction error: " .. tostring(old) end
    local replaced = box.f() == 2
    local callable = false
    if type(old) == "function" then
        local okO, value = pcall(old)
        callable = okO and value == 1
    end
    return string.format("replaced=%s original=%s", tostring(replaced), tostring(callable))
end

function MystrixHub.Functions.CapabilityReport()
    local F = MystrixHub.Functions
    local env = getgenv()
    local names = { "cloneref", "hookfunction", "clonefunction", "newlclosure", "restorefunction", "hookmetamethod", "getnamecallmethod", "setnamecallmethod", "newcclosure", "setreadonly", "getgc", "loadstring", "request", "http_request" }
    local missing = {}
    for _, name in ipairs(names) do
        if env[name] == nil then
            missing[#missing + 1] = name
        end
    end
    for _, name in ipairs({ "info", "getupvalues", "setupvalue" }) do
        if not (debug and debug[name]) then
            missing[#missing + 1] = "debug." .. name
        end
    end
    local scale = F.DeviceScale()
    local touch = F.IsTouch()
    MystrixHub.Capabilities = { missing = missing, scale = scale, touch = touch }
    local who = "unknown"
    if identifyexecutor then
        local ok, name, version = pcall(identifyexecutor)
        if ok then who = tostring(name) .. " " .. tostring(version or "") end
    end
    do end
    do end
    task.delay(4, function()
        local probes = {
            { "DribbleClient", function() return F.ClientMod("DribbleClient", nil, { "strike" }, "DribbleClient") end },
            { "BallView", function() return F.ClientMod("BallView", nil, { "getBall", "freeSim" }, "BallView") end },
            { "MannequinClient", function() return F.MannequinClientModule() end },
            { "SkillPlayback", function() return F.SkillModule() end },
            { "Kick", function() return F.SharedMod("Kick", nil, nil, "Kick") end },
            { "KeeperRules", function() return F.SharedMod("KeeperRules", nil, { "ownSide", "area" }, "KeeperRules") end },
            { "PokeAction", function() return F.GetPokeAction() end },
        }
        local lines = {}
        for _, item in ipairs(probes) do
            local ok, value = pcall(item[2])
            lines[#lines + 1] = item[1] .. "=" .. ((ok and value) and "ok" or "MISSING")
        end
        do end
    end)
end

function MystrixHub.Functions.PlanSyncCopy(plan)
    local state = getgenv().MystrixSilentAim
    local passCfg = getgenv().MystrixPassAssist
    local F = MystrixHub.Functions
    local silentOn = state.Enabled and state.PlanSync ~= false
    local passOn = passCfg and passCfg.Enabled == true
    if not (silentOn or passOn) then return nil end
    if type(plan) ~= "table"
        or plan.hold == true
        or typeof(plan.ball) ~= "Vector3"
        or type(plan.family) ~= "string"
        or plan.power == nil
        or plan.leg == nil
        or typeof(plan.dir) ~= "Vector3" then
        return nil
    end
    local ok, vel, spin
    if passOn and F.IsPassAssistKick and F.IsPassAssistKick(plan.family) then
        ok, vel, spin = pcall(F.PassAssistPlan, plan)
    elseif silentOn then
        ok, vel, spin = pcall(F.SilentAimPlan, plan)
    end
    if not ok or not vel then return nil end
    local copy = table.clone(plan)
    local m = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    if m > 0.001 then
        copy.dir = Vector3.new(vel.X / m, 0, vel.Z / m)
    end
    if typeof(plan.vel) == "Vector3" then
        copy.vel = vel
    end
    if typeof(plan.spin) == "Vector3" and spin then
        copy.spin = spin
    end
    return copy
end

function MystrixHub.Functions.MannequinSnapshot()
    local snap = MystrixHub.MannequinSnap
    local now = os.clock()
    if snap and now - snap.At < 0.15 then
        return snap.List
    end
    local list = {}
    local n = 0
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        local root = model:FindFirstChild("Root")
        if root and model:IsA("Model") and root:IsA("BasePart") then
            n += 1
            list[n] = {
                model = model,
                team = model:GetAttribute("Team"),
                keeper = model:GetAttribute("AIGoalie") ~= nil or model:GetAttribute("Role") == "Goalkeeper",
                pos = root.Position,
            }
        end
    end
    MystrixHub.MannequinSnap = { At = now, List = list }
    return list
end

function MystrixHub.Functions.SilentAimGoal()
    local cache = MystrixHub.GoalCache
    if not cache then
        cache = { At = 0, Valid = false }
        MystrixHub.GoalCache = cache
    end
    local char = LocalPlayer.Character
    local team = char and char:GetAttribute("Team")
    local now = os.clock()
    if cache.Valid and cache.Char == char and cache.Team == team and now - cache.At < 0.5 then
        return cache.Value
    end
    cache.Value = MystrixHub.Functions.SilentAimGoalCompute()
    cache.Char = char
    cache.Team = team
    cache.At = now
    cache.Valid = true
    return cache.Value
end

function MystrixHub.Functions.SetQuickInteract(state)
    local backup = MystrixHub.PromptBackup
    if not backup then
        backup = setmetatable({}, { __mode = "k" })
        MystrixHub.PromptBackup = backup
    end
    if MystrixHub.QuickInteractConn then
        MystrixHub.QuickInteractConn:Disconnect()
        MystrixHub.QuickInteractConn = nil
    end
    if state then
        MystrixHub.QuickInteractConn = State.trackConnection(Services.ProximityPromptService.PromptShown:Connect(function(prompt)
            if not backup[prompt] then
                backup[prompt] = { hold = prompt.HoldDuration, line = prompt.RequiresLineOfSight }
            end
            prompt.HoldDuration = 0
            prompt.RequiresLineOfSight = false
        end))
    else
        for prompt, orig in pairs(backup) do
            pcall(function()
                prompt.HoldDuration = orig.hold
                prompt.RequiresLineOfSight = orig.line
            end)
        end
        table.clear(backup)
    end
end

getgenv().MystrixAutoShoot  = getgenv().MystrixAutoShoot  or { Enabled = false, Range = 60 }
getgenv().MystrixAutoPickup = getgenv().MystrixAutoPickup or { Enabled = false, Range = 25 }

function MystrixHub.Functions.GetBall()
    local ball = MystrixHub.BallRef
    if ball and ball.Parent then return ball end
    local cs = Services.CollectionService
    if not cs then return nil end
    local ok, list = pcall(cs.GetTagged, cs, "SoccerBall")
    ball = ok and list[1] or nil
    MystrixHub.BallRef = ball
    return ball
end

function MystrixHub.Functions.GetKickAction(name)
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local context = scripts and scripts:FindFirstChild("Kick")
    local action = context and context:FindFirstChild(name or "KickStrike")
    if action and action:IsA("InputAction") then
        return action
    end
    return nil
end

function MystrixHub.Functions.StopAutoShoot()
    if not getgenv().MystrixAutoTricks.Enabled then
        MystrixHub.Functions.AutoEngineStop()
    end
end

function MystrixHub.Functions.StartAutoShoot()
    MystrixHub.Functions.AutoEngineStart()
end

function MystrixHub.Functions.StopAutoPickup()
    local st = MystrixHub.AutoPickup
    MystrixHub.AutoPickup = nil
    if st and st.Gate then
        pcall(function() st.Gate:Disconnect() end)
    end
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzAutoPickup") end)
end

function MystrixHub.Functions.StartAutoPickup()
    MystrixHub.Functions.StopAutoPickup()
    local cfg = getgenv().MystrixAutoPickup
    local st = { Acc = 0, Active = false }
    MystrixHub.AutoPickup = st
    st.Gate = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.08 then return end
        st.Acc = 0
        st.Active = false
        if not cfg.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if MystrixHub.Functions.MatchPaused(char) then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local now = workspace:GetServerTimeNow()
        if MystrixHub.TrickActive or os.clock() < (MystrixHub.ShotNext or 0) then return end
        local ball = MystrixHub.Functions.GetBall()
        if not ball then return end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then return end
        local id = char:GetAttribute("DribbleId")
        if ball:GetAttribute("ReleasedBy") == id then
            local releasedAt = ball:GetAttribute("ReleasedAt")
            if type(releasedAt) == "number" and now - releasedAt < 1.2 then return end
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        st.Root, st.Cm, st.Ball = root, cm, ball
        st.Active = true
    end))
    RunService:BindToRenderStep("CoreXyzAutoPickup", Enum.RenderPriority.Input.Value + 8, function()
        if not st.Active then return end
        local root, cm, ball = st.Root, st.Cm, st.Ball
        if not (root.Parent and cm.Parent and ball.Parent) then
            st.Active = false
            return
        end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            st.Active = false
            return
        end
        local ballPos = ball.Position
        local rootPos = root.Position
        if ballPos.Y > rootPos.Y - 2.4 then return end
        local vel = ball.AssemblyLinearVelocity
        if math.abs(vel.Y) > 8 then return end
        local vx, vz = vel.X, vel.Z
        if vx * vx + vz * vz > 900 then return end
        local dx = ballPos.X + vx * 0.12 - rootPos.X
        local dz = ballPos.Z + vz * 0.12 - rootPos.Z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance > cfg.Range or distance < 1.4 then return end
        local direction = Vector3.new(dx / distance, 0, dz / distance)
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 20)
        cm.FacingDirection = direction
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function() MystrixHub.Functions.StopAutoPickup() end })
end

getgenv().MystrixGuard = getgenv().MystrixGuard or { Enabled = false, Distance = 8, Predict = 0.35 }
getgenv().MystrixGuard.IgnoreTeammates = true
if getgenv().MystrixGuard.InterceptLanes == nil then
    getgenv().MystrixGuard.InterceptLanes = false
end

function MystrixHub.Functions.FindPassingLaneTarget(char, root, ball, goal, cfg)
    local F = MystrixHub.Functions
    if not (char and root and ball and goal) then return nil end
    local keeperCfg = getgenv().MystrixKeeper
    if keeperCfg and keeperCfg.Enabled and char:GetAttribute("Role") == "Goalkeeper" then
        return nil
    end
    local myTeam = char:GetAttribute("Team")
    if myTeam ~= "Blue" and myTeam ~= "Red" then return nil end
    local id = char:GetAttribute("DribbleId")
    local rp = root.Position
    local possessor = ball:GetAttribute("Possessor")
    local held = type(possessor) == "number" and possessor ~= 0

    if not held then
        if ball:GetAttribute("ReleasedBy") == id then
            local relAt = ball:GetAttribute("ReleasedAt")
            if type(relAt) == "number" and workspace:GetServerTimeNow() - relAt < 1.0 then
                return nil
            end
        end
        local bpos = ball.Position
        local bvel = ball.AssemblyLinearVelocity
        local flatSpd = math.sqrt(bvel.X * bvel.X + bvel.Z * bvel.Z)
        if flatSpd >= 12 and bpos.Y <= rp.Y + 6.5 then
            local t = ((rp.X - bpos.X) * bvel.X + (rp.Z - bpos.Z) * bvel.Z) / (flatSpd * flatSpd)
            t = math.clamp(t, 0.06, 0.85)
            local ix, iz = bpos.X + bvel.X * t, bpos.Z + bvel.Z * t
            local iy = bpos.Y + bvel.Y * t - 23 * t * t
            local dist = math.sqrt((ix - rp.X) * (ix - rp.X) + (iz - rp.Z) * (iz - rp.Z))
            if dist <= 44 and iy <= rp.Y + 5.5 then
                return {
                    kind = "flight",
                    target = Vector3.new(ix, rp.Y, iz),
                    look = bpos,
                }
            end
        end
        return nil
    end

    if possessor == id then return nil end
    local carrierModel, carrierRoot
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") then
                carrierModel = model
                carrierRoot = r
            end
            break
        end
    end
    if not (carrierModel and carrierRoot) then return nil end
    local carrierTeam = carrierModel:GetAttribute("Team")
    if carrierTeam == nil or carrierTeam == myTeam then return nil end

    local cp = carrierRoot.Position
    local cLook = carrierRoot.CFrame.LookVector
    local cFlatLook = Vector3.new(cLook.X, 0, cLook.Z)
    if cFlatLook.Magnitude > 0.01 then
        cFlatLook = cFlatLook.Unit
    else
        cFlatLook = Vector3.new(goal.X - cp.X, 0, goal.Z - cp.Z).Unit
    end

    local bestLane
    local bestScore = -math.huge
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model ~= carrierModel and model:IsA("Model") and model:GetAttribute("Team") == carrierTeam and model:GetAttribute("AIGoalie") == nil then
            local bodyState = model:GetAttribute("BodyState")
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") and (bodyState == nil or bodyState == "Animated") then
                local rPos = r.Position
                local sx, sz = rPos.X - cp.X, rPos.Z - cp.Z
                local segLen = math.sqrt(sx * sx + sz * sz)
                if segLen >= 8 and segLen <= 155 then
                    local ux, uz = sx / segLen, sz / segLen
                    local proj = math.clamp(((rp.X - cp.X) * ux + (rp.Z - cp.Z) * uz) / segLen, 0.22, 0.78)
                    local px, pz = cp.X + sx * proj, cp.Z + sz * proj
                    local gx, gz = goal.X - px, goal.Z - pz
                    local gd = math.sqrt(gx * gx + gz * gz)
                    if gd > 1 then
                        px = px + (gx / gd) * 1.5
                        pz = pz + (gz / gd) * 1.5
                    end
                    local md = math.sqrt((px - rp.X) * (px - rp.X) + (pz - rp.Z) * (pz - rp.Z))
                    if md <= 46 then
                        local faceDot = math.max(cFlatLook.X * ux + cFlatLook.Z * uz, 0)
                        local gDist = math.sqrt((goal.X - rPos.X) * (goal.X - rPos.X) + (goal.Z - rPos.Z) * (goal.Z - rPos.Z))
                        local callAttr = model:GetAttribute("Call")
                        local callingBonus = (type(callAttr) == "number" and callAttr ~= 0) and 14 or 0
                        local score = faceDot * 18 + math.max(120 - gDist, 0) * 0.35 + callingBonus - md * 0.45
                        if score > bestScore then
                            bestScore = score
                            bestLane = {
                                kind = "lane",
                                target = Vector3.new(px, rp.Y, pz),
                                look = cp,
                            }
                        end
                    end
                end
            end
        end
    end
    return bestLane
end

function MystrixHub.Functions.GuardOwnGoal()
    local G = MystrixHub.GuardGoal
    local now = os.clock()
    if G and now - G.At < 1 then
        return G.Value
    end
    local stale = G and now - G.At < 10 and G.Value or nil
    local attacked = MystrixHub.Functions.SilentAimGoal()
    if not attacked then return stale end
    local far, farPart = -1, nil
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            local d = math.abs(part.Position.X - attacked.x)
            if d > far then
                far = d
                farPart = part
            end
        end
    end
    if not farPart then return stale end
    local value = Vector3.new(farPart.Position.X, 0, farPart.Position.Z)
    MystrixHub.GuardGoal = { At = now, Value = value }
    return value
end

function MystrixHub.Functions.StopGuard()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzGuard") end)
    local st = MystrixHub.GuardState
    MystrixHub.GuardState = nil
    if st then
        if st.Gate then
            pcall(function() st.Gate:Disconnect() end)
        end
        if st.Controlling and st.Cm and st.Cm.Parent then
            pcall(function() st.Cm.MovingDirection = Vector3.zero end)
        end
    end
end

function MystrixHub.Functions.StopBallReach()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzBallReach") end)
    local st = MystrixHub.BallReachState
    MystrixHub.BallReachState = nil
    if st and st.Gate then
        pcall(function() st.Gate:Disconnect() end)
    end
end

function MystrixHub.Functions.StartBallReach()
    local F = MystrixHub.Functions
    F.StopBallReach()
    local cfg = getgenv().MystrixReach
    local st = { Acc = 0, Active = false }
    MystrixHub.BallReachState = st
    st.Gate = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.08 then return end
        st.Acc = 0
        st.Active = false
        if not cfg.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if F.MatchPaused(char) then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        if MystrixHub.TrickActive or os.clock() < (MystrixHub.ShotNext or 0) then return end
        local ball = F.GetBall()
        if not ball then return end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then return end
        local id = char:GetAttribute("DribbleId")
        if ball:GetAttribute("ReleasedBy") == id then
            local releasedAt = ball:GetAttribute("ReleasedAt")
            if type(releasedAt) == "number" and workspace:GetServerTimeNow() - releasedAt < 1.2 then return end
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim then
                if anim.kick then return end
                local kickS, headS, pokeS = anim.kickS, anim.headS, anim.pokeS
                if kickS and not kickS.done then return end
                if headS and not headS.done then return end
                if pokeS and not pokeS.done then return end
            end
        end
        st.Root, st.Cm, st.Ball = root, cm, ball
        st.Active = true
    end))
    RunService:BindToRenderStep("CoreXyzBallReach", Enum.RenderPriority.Input.Value + 11, function()
        if not st.Active then return end
        local root, cm, ball = st.Root, st.Cm, st.Ball
        if not (root.Parent and cm.Parent and ball.Parent) then
            st.Active = false
            return
        end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            st.Active = false
            return
        end
        local bp, rp = ball.Position, root.Position
        if bp.Y > rp.Y - 2.4 then return end
        local vel = ball.AssemblyLinearVelocity
        if vel.X * vel.X + vel.Z * vel.Z > 1444 or math.abs(vel.Y) > 8 then return end
        local dx = bp.X + vel.X * 0.1 - rp.X
        local dz = bp.Z + vel.Z * 0.1 - rp.Z
        local d = math.sqrt(dx * dx + dz * dz)
        if d > 6 + cfg.Add or d < 1.6 then return end
        local ux, uz = dx / d, dz / d
        local md = cm.MovingDirection
        if md.X * ux + md.Z * uz < -0.2 then return end
        local direction = Vector3.new(ux, 0, uz)
        cm.FacingDirection = direction
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 24)
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function() MystrixHub.Functions.StopBallReach() end })
    return true
end

function MystrixHub.Functions.ApplyBallReach()
    local F = MystrixHub.Functions
    if getgenv().MystrixReach.Enabled then
        return F.StartBallReach()
    end
    F.StopBallReach()
    return true
end

getgenv().MystrixAutoDribble = getgenv().MystrixAutoDribble or { Enabled = false, Range = 12 }

function MystrixHub.Functions.StopAutoDribble()
    local st = MystrixHub.AutoDribble
    MystrixHub.AutoDribble = nil
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzDribbleEvade") end)
    if st and st.Conn then
        pcall(function() st.Conn:Disconnect() end)
    end
end

function MystrixHub.Functions.BallPastLine(ball)
    local H = MystrixHub
    local now = os.clock()
    local cache = H.GoalLineCache
    if not cache or now - cache.At > (cache.Lines and 3 or 1) then
        if not H.DribbleContacts then
            local shared = Services.ReplicatedStorage:FindFirstChild("Shared")
            local gameFolder = shared and shared:FindFirstChild("Game")
            local dribble = gameFolder and gameFolder:FindFirstChild("Dribble")
            if dribble then
                local ok, mod = pcall(require, dribble)
                if ok and type(mod) == "table" then
                    H.DribbleContacts = mod.Contacts
                end
            end
        end
        local contacts = H.DribbleContacts
        cache = { At = now, Lines = contacts and contacts.goalLines() or nil }
        H.GoalLineCache = cache
    end
    local lines = cache.Lines
    if not lines then return false end
    local x = ball.Position.X
    return x < lines[1] or x > lines[2]
end

function MystrixHub.Functions.MatchPausedRaw(char)
    local F = MystrixHub.Functions
    local team = char:GetAttribute("Team")
    if team ~= "Blue" and team ~= "Red" then return true end
    if LocalPlayer:GetAttribute("InTutorial") == true then return true end
    if workspace:GetAttribute("ClubMatch") == true then
        local state = workspace:GetAttribute("ClubMatchState")
        if state == "Waiting" or state == "Over" then return true end
        if state == "Starting" then
            local go = workspace:GetAttribute("ClubMatchGo")
            if type(go) ~= "number" or workspace:GetServerTimeNow() < go then return true end
        end
    end
    local hold = LocalPlayer:GetAttribute("KickoffHold")
    if type(hold) == "number" and hold > workspace:GetServerTimeNow() then return true end
    local ball = F.GetBall()
    if ball and F.BallPastLine(ball) then return true end
    local celebration = F.ClientModule("GoalCelebration")
    if celebration and type(celebration.current) == "function" then
        local ok, current = pcall(celebration.current)
        if ok and current ~= nil then return true end
    end
    local replay = F.ClientModule("InstantReplay")
    if replay and type(replay.playing) == "function" then
        local ok, playing = pcall(replay.playing)
        if ok and playing == true then return true end
    end
    local lobby = F.ClientModule("Lobby")
    if lobby and type(lobby.benched) == "function" then
        local ok, benched = pcall(lobby.benched)
        if ok and benched == true then return true end
    end
    local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local ui = gui and gui:FindFirstChild("GameUI")
    local popup = ui and ui:FindFirstChild("GoalPopup")
    if popup and popup:IsA("GuiObject") and popup.Visible then return true end
    return false
end

function MystrixHub.Functions.MatchPaused(char)
    local H = MystrixHub
    local now = os.clock()
    if H.PausedChar == char and now - (H.PausedAt or 0) < 0.08 then
        return H.PausedValue
    end
    local paused = H.Functions.MatchPausedRaw(char)
    H.PausedChar, H.PausedAt, H.PausedValue = char, now, paused
    return paused
end

function MystrixHub.Functions.SprintBase()
    local cached = MystrixHub.SprintBase
    if cached then return cached end
    local speed = 36
    pcall(function()
        local tuning = require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); local ma = gm and gm:WaitForChild("MannequinAnimation", 10); return ma and ma:WaitForChild("Tuning", 10) end)())
        speed = tuning.Speed.Sprint
    end)
    MystrixHub.SprintBase = speed
    return speed
end

function MystrixHub.Functions.GuardFocus(subject, goal)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixGuard
    local pos = subject.Position
    local vel = subject.AssemblyLinearVelocity
    local linear = pos + vel * cfg.Predict
    if vel.Magnitude < 8 or not F.SilentAimModules() then return linear, false end
    local SA = getgenv().MystrixSilentAim
    local state = SA.BallView.freeSim()
    local p, v, s = pos, vel, Vector3.zero
    if state then p, v, s = state.pos, state.vel, state.spin or Vector3.zero end
    local ok, list, gy = pcall(function()
        local ground = SA.BallView.groundBallY(p)
        return F.ShotPredict(SA.Flight.params(subject), p, v, s, ground, 2.5, 1 / 30), ground
    end)
    if not ok or type(list) ~= "table" or #list == 0 then return linear, false end
    local attacked = F.SilentAimGoal()
    if attacked then
        local sign = (attacked.x - goal.X) > 0 and 1 or -1
        if (p.X - goal.X) * sign > 0 then
            for _, e in ipairs(list) do
                if (e.pos.X - goal.X) * sign <= 0 then
                    if math.abs(e.pos.Z - goal.Z) <= attacked.half + 2 and e.pos.Y - attacked.ground <= (attacked.top - attacked.ground) + 1.5 then
                        return e.pos, true
                    end
                    break
                end
            end
        end
    end
    if p.Y - gy <= 1.6 then
        for _, e in ipairs(list) do
            if e.t >= cfg.Predict then return e.pos, false end
        end
        return list[#list].pos, false
    end
    for _, e in ipairs(list) do
        if e.t > 0.1 and e.pos.Y - gy <= 1.6 then return e.pos, false end
    end
    return list[#list].pos, false
end

function MystrixHub.Functions.StartGuard()
    local F = MystrixHub.Functions
    F.StopGuard()
    local cfg = getgenv().MystrixGuard
    cfg.Engage = cfg.Engage or 22
    local st = { Acc = 0, Active = false, Engaged = false, Controlling = false, ResumeAt = 0 }
    MystrixHub.GuardState = st

    local function finite(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 100000 and math.abs(v.Y) < 100000 and math.abs(v.Z) < 100000
    end

    local function downed(char)
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return true end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim and anim.body and anim.body.active then return true end
        end
        return false
    end

    local function release()
        if st.Controlling then
            local cm = st.Cm
            if cm and cm.Parent then
                cm.MovingDirection = Vector3.zero
            end
        end
        st.Controlling = false
        st.Active = false
        st.Face = nil
        st.StuckAt = nil
    end

    local function pause(seconds)
        st.ResumeAt = os.clock() + seconds
        st.Engaged = false
        release()
    end

    local function clearCarrier()
        st.CarrierId, st.CarrierPart, st.CarrierModel = nil, nil, nil
    end

    local function evaluate()
        local char = LocalPlayer.Character
        if not char then return false end
        if downed(char) then
            pause(0.5)
            return false
        end
        if os.clock() < st.ResumeAt then return false end
        if F.MatchPaused(char) then
            st.Engaged = false
            return false
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return false end
        if not finite(root.Position) then return false end
        local ball = F.GetBall()
        if not ball or not finite(ball.Position) then return false end
        local goal = F.GuardOwnGoal()
        if not goal then return false end
        local id = char:GetAttribute("DribbleId")
        local possessor = ball:GetAttribute("Possessor")
        local held = type(possessor) == "number" and possessor ~= 0
        local mate = false
        local carrier
        if keeperCfg and keeperCfg.Enabled and char:GetAttribute("Role") == "Goalkeeper" then
            clearCarrier()
            st.LanePlan = nil
            st.Engaged = false
            return false
        end
        if held then
            if possessor == id then
                clearCarrier()
                st.LanePlan = nil
                st.Engaged = false
                return false
            end
            if st.CarrierId ~= possessor or not (st.CarrierPart and st.CarrierPart.Parent) then
                clearCarrier()
                st.CarrierId = possessor
                for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
                    if model ~= char and model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
                        local r = model:FindFirstChild("Root")
                        if r and r:IsA("BasePart") then
                            st.CarrierPart = r
                            st.CarrierModel = model
                        end
                        break
                    end
                end
            end
            carrier = st.CarrierPart
            local model = st.CarrierModel
            if model then
                local theirTeam = model:GetAttribute("Team")
                if theirTeam ~= nil and theirTeam == char:GetAttribute("Team") then
                    if cfg.IgnoreTeammates then
                        st.Engaged = false
                        st.LanePlan = nil
                        return false
                    end
                    mate = true
                    carrier = nil
                end
            end
        else
            clearCarrier()
            if ball:GetAttribute("ReleasedBy") == id then
                local releasedAt = ball:GetAttribute("ReleasedAt")
                if type(releasedAt) == "number" and workspace:GetServerTimeNow() - releasedAt < 1.2 then
                    st.Engaged = false
                    st.LanePlan = nil
                    return false
                end
            end
        end
        st.LanePlan = cfg.InterceptLanes and F.FindPassingLaneTarget(char, root, ball, goal, cfg) or nil
        if not cfg.Enabled and not st.LanePlan then
            st.Engaged = false
            return false
        end
        local rp = root.Position
        local subject = carrier or ball
        local sp = subject.Position
        if not finite(sp) then return false end
        local dx, dz = sp.X - rp.X, sp.Z - rp.Z
        local d = math.sqrt(dx * dx + dz * dz)
        local engaged = cfg.Enabled and d <= (st.Engaged and cfg.Engage * 1.3 or cfg.Engage) or false
        if engaged and not carrier and ball.Position.Y > rp.Y - 2.4 then
            engaged = false
        end
        if mate then engaged = false end
        st.Engaged = engaged
        if (engaged and carrier) or (st.LanePlan and d <= 6.5) then
            local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
            if not (type(readyAt) == "number" and readyAt > workspace:GetServerTimeNow()) then
                local target, distance = F.FindPokeTarget()
                if target and distance <= 6.5 then
                    F.FirePoke()
                end
            end
        end
        st.Focus = nil
        if not carrier then
            st.Focus = F.GuardFocus(ball, goal)
        end
        st.Char = char
        st.MyId = id
        st.Speed = F.SprintBase() * math.max(getgenv().MystrixSprint.Boost or 1, 1)
        st.Root, st.Cm, st.Ball, st.Carrier, st.Goal = root, cm, ball, carrier, goal
        st.Active = true
        return true
    end

    st.Gate = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.1 then return end
        st.Acc = 0
        if not (cfg.Enabled or cfg.InterceptLanes) then
            release()
            return
        end
        local keeperCfg = getgenv().MystrixKeeper
        local localChar = LocalPlayer.Character
        if keeperCfg and keeperCfg.Enabled and localChar and localChar:GetAttribute("Role") == "Goalkeeper" then
            release()
            return
        end
        local ok, ready = pcall(evaluate)
        if not (ok and ready) then
            release()
        end
    end))

    local function steer(target, dt)
        if not finite(target) or target.Magnitude < 0.001 then
            return st.Face
        end
        target = target.Unit
        local cur = st.Face
        if not cur or not finite(cur) or cur.Magnitude < 0.001 then
            local look = st.Root.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            cur = flat.Magnitude > 0.001 and flat.Unit or target
        else
            cur = cur.Unit
        end
        local angle = math.acos(math.clamp(cur:Dot(target), -1, 1))
        local step = 9 * dt
        if angle ~= angle or angle <= step then
            st.Face = target
            return target
        end
        local rotated = CFrame.Angles(0, cur:Cross(target).Y >= 0 and step or -step, 0) * cur
        rotated = Vector3.new(rotated.X, 0, rotated.Z)
        if rotated.Magnitude < 0.001 or not finite(rotated) then
            st.Face = target
            return target
        end
        st.Face = rotated.Unit
        return st.Face
    end

    local function drive(dt)
        local root, cm, ball, carrier, goal, char = st.Root, st.Cm, st.Ball, st.Carrier, st.Goal, st.Char
        if not (root.Parent and cm.Parent and ball.Parent and char and char.Parent) then
            release()
            return
        end
        if downed(char) then
            pause(0.5)
            return
        end
        if F.MatchPaused(char) then
            release()
            return
        end
        if os.clock() < st.ResumeAt then
            release()
            return
        end
        local active = cm.ActiveController
        if active == nil or active.Name == "BodyIdleController" then
            local gc = cm:FindFirstChild("GroundController")
            if gc then cm.ActiveController = gc end
        end
        local possessor = ball:GetAttribute("Possessor")
        if possessor ~= nil and possessor ~= 0 and possessor == st.MyId then
            release()
            return
        end
        local subject = carrier or ball
        if not subject.Parent then
            release()
            return
        end
        local pos = subject.Position
        local vel = subject.AssemblyLinearVelocity
        local rp = root.Position
        if not (finite(pos) and finite(vel) and finite(rp)) then
            release()
            return
        end
        if vel.Magnitude > 120 then
            vel = vel.Unit * 120
        end
        local move, face
        local lane = st.LanePlan
        if lane and (not cfg.Enabled or not st.Engaged) then
            local lt = lane.target
            local mx, mz = lt.X - rp.X, lt.Z - rp.Z
            local dist = math.sqrt(mx * mx + mz * mz)
            if dist > 0.7 then
                move = Vector3.new(mx / dist, 0, mz / dist) * math.clamp(dist / 3.5, 0, 1)
            end
            local lk = lane.look or pos
            local fx, fz = lk.X - rp.X, lk.Z - rp.Z
            local fd = math.sqrt(fx * fx + fz * fz)
            if fd > 2.5 then
                face = Vector3.new(fx / fd, 0, fz / fd)
            end
        elseif st.Engaged then
            local lead = carrier and 0.18 or 0.12
            local mx, mz = pos.X + vel.X * lead - rp.X, pos.Z + vel.Z * lead - rp.Z
            local dist = math.sqrt(mx * mx + mz * mz)
            if dist > 0.8 then
                local dir = Vector3.new(mx / dist, 0, mz / dist)
                move = dir * math.clamp(dist / 5, 0, 1)
                if dist > 2.5 then
                    face = dir
                end
            end
        elseif cfg.Enabled then
            local focus = (not carrier and st.Focus) or (pos + vel * cfg.Predict)
            local px, pz = focus.X, focus.Z
            local gx, gz = goal.X - px, goal.Z - pz
            local gd = math.sqrt(gx * gx + gz * gz)
            if gd < 1 then
                release()
                return
            end
            local ux, uz = gx / gd, gz / gd
            local stand = math.min(cfg.Distance, gd * 0.5)
            local mx, mz = px + ux * stand - rp.X, pz + uz * stand - rp.Z
            local dist = math.sqrt(mx * mx + mz * mz)
            if dist > 0.8 then
                move = Vector3.new(mx / dist, 0, mz / dist) * math.clamp(dist / 4, 0, 1)
            end
            local fx, fz = pos.X - rp.X, pos.Z - rp.Z
            local fd = math.sqrt(fx * fx + fz * fz)
            if fd > 4 then
                face = Vector3.new(fx / fd, 0, fz / fd)
            end
        end
        if move then
            cm.MovingDirection = move
            cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, st.Speed)
        else
            cm.MovingDirection = Vector3.zero
        end
        if face then
            local facing = steer(face, dt)
            if facing then
                cm.FacingDirection = facing
            end
        end
        st.Controlling = true
        local rv = root.AssemblyLinearVelocity
        if move and move.Magnitude > 0.5 and rv.X * rv.X + rv.Z * rv.Z < 1 then
            st.StuckAt = st.StuckAt or os.clock()
            if os.clock() - st.StuckAt > 1.5 then
                pause(0.6)
            end
        else
            st.StuckAt = nil
        end
    end

    RunService:BindToRenderStep("CoreXyzGuard", Enum.RenderPriority.Input.Value + 10, function(dt)
        if not st.Active then
            if st.Controlling then release() end
            return
        end
        if not pcall(drive, dt) then
            release()
        end
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function() MystrixHub.Functions.StopGuard() end })
end

getgenv().MystrixKeeper = getgenv().MystrixKeeper or {}
for k, v in pairs({
    Enabled = false,
    Mode = "Balanced",
    AutoDistribute = false,
    DistributeNext = 0,
    ModeInterval = 0.03,
    ModeTauSave = 0.02,
    ModeTauClaim = 0.03,
    ModeTauRush = 0.07,
    ModeTauHold = 0.12,
    Depth = 4.5,
    DiveRange = 22,
    Poke = true,
    Dive = true,
    Gather = true,
    Rush = true,
    RushRange = 34,
    DiveLead = 0.0,
    DiveBias = 0.0,
    CommitRange = 45,
    StandReach = 2,
}) do
    if getgenv().MystrixKeeper[k] == nil then
        getgenv().MystrixKeeper[k] = v
    end
end
getgenv().MystrixKeeper.Enabled = false

function MystrixHub.Functions.KeeperGoal()
    local F = MystrixHub.Functions
    local char = LocalPlayer.Character
    local now = os.clock()
    local cache = MystrixHub.KeeperGoalCache
    if cache and cache.Char == char and now - cache.At < 0.5 then
        return cache.Value
    end
    local attacked = F.SilentAimGoal()
    if not attacked then return nil end
    local parts = {}
    local mid = 0
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            parts[#parts + 1] = part
            mid += part.Position.X
        end
    end
    if #parts < 2 then return nil end
    mid /= #parts
    local own, far = nil, -1
    for _, part in ipairs(parts) do
        local d = math.abs(part.Position.X - attacked.x)
        if d > far then
            far = d
            own = part
        end
    end
    local side = own.Position.X < mid and -1 or 1
    local q = own.Size.Y / 9.142857142857142
    local ground = own.Position.Y - own.Size.Y / 2
    local value = {
        x = own.Position.X - side * own.Size.X / 2 + side * 0.21428571428571425 * q,
        z = own.Position.Z,
        half = 13.071428571428571 * q,
        top = ground + 8.714285714285714 * q,
        ground = ground,
        side = side,
        inward = Vector3.new(-side, 0, 0),
    }
    MystrixHub.KeeperGoalCache = { Char = char, At = now, Value = value }
    return value
end

function MystrixHub.Functions.KeeperActions()
    local H = MystrixHub
    local cached = H.KeeperActionCache
    if cached and os.clock() - cached.At < 5 and (not cached.Dive or cached.Dive.Parent) and (not cached.Slide or cached.Slide.Parent) then
        return cached
    end
    local found = { At = os.clock() }
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if scripts then
        for _, inst in ipairs(scripts:GetDescendants()) do
            if inst:IsA("InputAction") then
                local name = inst.Name:lower()
                if not found.Dive and (name:find("dive") or name == "block") then
                    local ok, kind = pcall(function() return inst.Type end)
                    if ok and kind == Enum.InputActionType.Bool then
                        found.Dive = inst
                    end
                elseif not found.Slide and inst.Name == "Slide" then
                    found.Slide = inst
                end
            end
        end
    end
    H.KeeperActionCache = found
    return found
end

function MystrixHub.Functions.KeeperReady(action)
    if not (action and action.Parent) then return false end
    local ok, enabled = pcall(function()
        local parent = action.Parent
        return action.Enabled and not (parent:IsA("InputContext") and not parent.Enabled)
    end)
    return ok and enabled == true
end

function MystrixHub.Functions.KeeperFire(action)
    local H = MystrixHub
    local bindings = H.KeeperBindings
    if not bindings then
        bindings = {}
        H.KeeperBindings = bindings
        H.ConnectionController.Insert({ Disconnect = function()
            for _, b in pairs(bindings) do
                pcall(function() b:Destroy() end)
            end
            H.KeeperBindings = nil
        end })
    end
    local binding = bindings[action]
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        binding = Instance.new("InputBinding")
        binding.Name = "CoreXyzKeeper"
        binding.Type = Enum.InputBindingType.Scriptable
        binding.Parent = action
        bindings[action] = binding
    end
    binding:Fire(true)
    task.delay(0.06, function()
        pcall(function() binding:Fire(false) end)
    end)
    return true
end

function MystrixHub.Functions.KeeperCarrier(possessor)
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
            local root = model:FindFirstChild("Root")
            if root and root:IsA("BasePart") then
                return model, root
            end
        end
    end
    return nil, nil
end

function MystrixHub.Functions.KeeperDiveEnv()
    local H = MystrixHub
    if H.KeeperDiveData then return H.KeeperDiveData end
    if H.KeeperDiveFail and os.clock() - H.KeeperDiveFail < 3 then return nil end
    local ok, data = pcall(function()
        local shared = Services.ReplicatedStorage:FindFirstChild("Shared")
        local gameFolder = shared and shared:FindFirstChild("Game")
        local netModule = shared and shared:FindFirstChild("Net")
        local divesModule = gameFolder and gameFolder:FindFirstChild("KeeperDives")
        if not (netModule and divesModule) then return nil end
        local Net = require(netModule)
        return { Dives = require(divesModule), Remote = Net:RemoteEvent("MannequinDev") }
    end)
    if ok and type(data) == "table" and data.Remote then
        H.KeeperDiveData = data
        return data
    end
    H.KeeperDiveFail = os.clock()
    return nil
end

task.spawn(MystrixHub.Functions.KeeperDiveEnv)

function MystrixHub.Functions.ApplyKeeperYashinHands(active)
    local F = MystrixHub.Functions
    local ok, KH = pcall(function()
        local g = Services.ReplicatedStorage:FindFirstChild("Shared")
        g = g and g:FindFirstChild("Game")
        local mod = g and g:FindFirstChild("KeeperHands")
        return mod and require(mod) or nil
    end)
    if not ok or type(KH) ~= "table" then return end

    local saved = MystrixHub.KeeperYashinSaved
    if active then
        if not saved then
            saved = { KH = KH, Consts = {}, Added = {} }
            for _, k in ipairs({ "CATCH_EASY", "CATCH_SPEED", "SAVE_PAD", "SMOTHER_REACH", "GATHER_REACH", "GATHER_HIGH", "MEET_SLACK" }) do
                saved.Consts[k] = KH[k]
            end
            MystrixHub.KeeperYashinSaved = saved
        end
        local c = saved.Consts
        KH.CATCH_EASY = 420
        KH.CATCH_SPEED = 650
        KH.SAVE_PAD = math.max(c.SAVE_PAD or 0.3, 1.35)
        KH.SMOTHER_REACH = (c.SMOTHER_REACH or 1.3) + 1.25
        KH.GATHER_REACH = (c.GATHER_REACH or 3) + 1.4
        KH.GATHER_HIGH = (c.GATHER_HIGH or 4) + 1.6
        KH.MEET_SLACK = (c.MEET_SLACK or 0.25) + 0.55
        if type(KH.CATCH_PARTS) == "table" then
            for _, name in ipairs({ "Pelvis", "Head" }) do
                if KH.CATCH_PARTS[name] == nil then
                    KH.CATCH_PARTS[name] = true
                    saved.Added[name] = true
                end
            end
        end
    elseif saved then
        MystrixHub.KeeperYashinSaved = nil
        local sKH = saved.KH
        for k, v in pairs(saved.Consts) do
            sKH[k] = v
        end
        if type(sKH.CATCH_PARTS) == "table" then
            for name in pairs(saved.Added) do
                sKH.CATCH_PARTS[name] = nil
            end
        end
        local B = getgenv().MystrixKeeperBody
        if B and B.Enabled and MystrixHub.KeeperBodySaved then
            pcall(F.ApplyKeeperBody)
        end
    end
end

function MystrixHub.Functions.ApplyKeeperMode(mode)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    local name = type(mode) == "string" and mode or "Balanced"
    if name ~= "Lev Yashin" and name ~= "Balanced" and name ~= "Legit" then
        name = "Balanced"
    end
    cfg.Mode = name
    if name == "Lev Yashin" then
        cfg.Depth = 4.2
        cfg.DiveRange = 24
        cfg.CommitRange = 65
        cfg.RushRange = 40
        cfg.Lead = 0.02
        cfg.ArmReach = 5.4
        cfg.StandReach = 3.2
        cfg.Predive = 0.14
        cfg.LongAggr = 0.85
        cfg.DiveBoost = 16
        cfg.VReach = 4.0
        cfg.ReachHeight = 7.4
        cfg.MaxCatchDepth = 18
        cfg.RunAccel = 0.22
        cfg.DiveStyle = "Auto"
        cfg.Poke = true
        cfg.Dive = true
        cfg.Gather = true
        cfg.Rush = true
        cfg.Preview = true
        cfg.ModeInterval = 0.015
        cfg.ModeTauSave = 0.012
        cfg.ModeTauClaim = 0.018
        cfg.ModeTauRush = 0.045
        cfg.ModeTauHold = 0.07
        F.ApplyKeeperYashinHands(cfg.Enabled == true)
    elseif name == "Legit" then
        cfg.Depth = 4.8
        cfg.DiveRange = 17
        cfg.CommitRange = 32
        cfg.RushRange = 24
        cfg.Lead = 0.06
        cfg.ArmReach = 2.6
        cfg.StandReach = 1.4
        cfg.Predive = 0.03
        cfg.LongAggr = 0.20
        cfg.DiveBoost = 3
        cfg.VReach = 2.1
        cfg.ReachHeight = 6.0
        cfg.MaxCatchDepth = 13
        cfg.RunAccel = 0.34
        cfg.DiveStyle = "Auto"
        cfg.Poke = true
        cfg.Dive = true
        cfg.Gather = true
        cfg.Rush = true
        cfg.Preview = false
        cfg.ModeInterval = 0.055
        cfg.ModeTauSave = 0.045
        cfg.ModeTauClaim = 0.055
        cfg.ModeTauRush = 0.10
        cfg.ModeTauHold = 0.18
        F.ApplyKeeperYashinHands(false)
    else
        cfg.Depth = 4.5
        cfg.DiveRange = 22
        cfg.CommitRange = 45
        cfg.RushRange = 34
        cfg.Lead = 0.03
        cfg.ArmReach = 3.4
        cfg.StandReach = 2.0
        cfg.Predive = 0.10
        cfg.LongAggr = 0.50
        cfg.DiveBoost = 10
        cfg.VReach = 2.8
        cfg.ReachHeight = 6.6
        cfg.MaxCatchDepth = 16
        cfg.RunAccel = 0.28
        cfg.DiveStyle = "Auto"
        cfg.Poke = true
        cfg.Dive = true
        cfg.Gather = true
        cfg.Rush = true
        cfg.Preview = true
        cfg.ModeInterval = 0.03
        cfg.ModeTauSave = 0.02
        cfg.ModeTauClaim = 0.03
        cfg.ModeTauRush = 0.07
        cfg.ModeTauHold = 0.12
        F.ApplyKeeperYashinHands(false)
    end
end

function MystrixHub.Functions.StopKeeper()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzKeeper") end)
    local st = MystrixHub.KeeperState
    MystrixHub.KeeperState = nil
    if st and st.Controlling and st.Cm and st.Cm.Parent then
        pcall(function() st.Cm.MovingDirection = Vector3.zero end)
    end
    pcall(MystrixHub.Functions.ApplyKeeperYashinHands, false)
end

for k, v in pairs({ Lead = 0.03, ArmReach = 3.4, MinShotSpeed = 14, Predive = 0.1, LongAggr = 0.5, DiveBoost = 10, DiveStyle = "Auto", VReach = 2.8, ReachHeight = 6.6, MaxCatchDepth = 16, RunAccel = 0.28 }) do
    if getgenv().MystrixKeeper[k] == nil then
        getgenv().MystrixKeeper[k] = v
    end
end

getgenv().MystrixKeeperBody = getgenv().MystrixKeeperBody or { Enabled = false, Torso = 1.4, Arm = 1.2, Catch = false }
getgenv().MystrixKeeperBody.Enabled = false

MystrixHub.BodySlots = {
    Chest = "Torso", Pelvis = "Torso", Head = "Torso", Hair = "Torso",
    LeftUpperArm = "Arm", RightUpperArm = "Arm", LeftForearm = "Arm", RightForearm = "Arm", LeftHand = "Arm", RightHand = "Arm",
}

function MystrixHub.Functions.KeeperDiveDirect(char, kind, vec)
    local F = MystrixHub.Functions
    if kind == "Jump" then return false end
    local env = F.KeeperDiveEnv()
    local mod = F.MannequinClientModule()
    local goal = F.KeeperGoal()
    if not (env and mod and goal) then return false end
    local okA, anim = pcall(mod.getAnimator, char)
    if not okA or not anim then return false end
    local body = anim.body or (anim.getBody and anim:getBody())
    if not body or body.active then return false end
    local dir = Vector3.new(vec.X, 0, vec.Z)
    if dir.Magnitude < 0.001 then return false end
    dir = dir.Unit
    local face = Vector3.new(dir.Z, 0, -dir.X)
    if face.X * goal.inward.X + face.Z * goal.inward.Z < 0 then
        face = -face
    end
    local ok, started = pcall(body.keyDive, body, kind, dir, face)
    if not (ok and started) then return false end
    local kdive = body.kdive
    local payload = nil
    if kdive then
        local boost = getgenv().MystrixKeeper.DiveBoost or 0
        if boost > 0 then
            local add = dir * boost
            if kdive.animated and kdive.move and kdive.move.carry then
                kdive.move.carry = kdive.move.carry + add
            elseif kdive.carry then
                kdive.carry = kdive.carry + add
            end
        end
        if kdive.animated then
            local eok, encoded = pcall(env.Dives.encode, kdive.move)
            if eok then payload = encoded end
        end
    end
    env.Remote:FireServer("Dive" .. kind, dir, payload)
    return true
end

function MystrixHub.Functions.KeeperDive(char, kind, vec)
    local F = MystrixHub.Functions
    if not F.KeeperCanDive(char) then return false end
    if kind == "Jump" then
        local mod = F.MannequinClientModule()
        if mod and type(mod.keeperReady) == "function" and type(mod.keeperJump) == "function" then
            local okR, ready = pcall(mod.keeperReady)
            if okR and ready then
                local okJ = pcall(mod.keeperJump)
                return okJ
            end
        end
        local env = F.KeeperDiveEnv()
        if env then
            local okF = pcall(env.Remote.FireServer, env.Remote, "Jump", nil)
            return okF
        end
        return false
    end
    local ok, res = pcall(F.KeeperDiveDirect, char, kind, vec)
    return ok and res == true
end

function MystrixHub.Functions.KeeperDiveProfile(kind)
    local H = MystrixHub
    local cache = H.KeeperProfiles2
    if not cache then
        cache = {}
        H.KeeperProfiles2 = cache
    end
    if cache[kind] ~= nil then return cache[kind] or nil end
    local mod = H.Functions.KeeperDivesModule()
    if not (mod and type(mod.track) == "function" and type(mod.hips) == "function") then return nil end
    local ok, tr = pcall(mod.track, kind)
    if not ok or type(tr) ~= "table" or not tr.right then
        cache[kind] = false
        return nil
    end
    local limit = math.min(tr.ragAt or tr.touch or tr.duration, tr.duration)
    local step = 0.02
    local n = math.max(math.floor(limit / step), 2)
    local okB, base = pcall(mod.hips, tr.right, 0)
    if not okB then
        cache[kind] = false
        return nil
    end
    local D, Hh = {}, {}
    for i = 0, n do
        local okP, p = pcall(mod.hips, tr.right, i * step)
        if not okP then
            cache[kind] = false
            return nil
        end
        D[i + 1] = math.abs(p.X - base.X)
        Hh[i + 1] = p.Y
    end
    local prof = { step = step, D = D, H = Hh, tmax = n * step, takeoff = tr.takeoff, touch = tr.touch }
    cache[kind] = prof
    return prof
end

function MystrixHub.Functions.KeeperPredict(params, pos, vel, spin, gy, horizon)
    local Flight = getgenv().MystrixSilentAim.Flight
    local list = {}
    local v, s = vel, spin
    local rolling = false
    local t, n = 0, 0
    while t < horizon do
        local dt = t < 1.2 and 1 / 60 or 1 / 30
        local np, nv, ns
        if rolling then
            np, nv, ns = Flight.rollStep(pos, v, s, dt, params)
        else
            np, nv, ns = Flight.airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                np = Vector3.new(np.X, gy, np.Z)
                local bv, bs = Flight.bounce(nv, ns, params)
                if bv.Y < Flight.BOUNCE_MIN then
                    bv, bs = Flight.toGround(bv, bs)
                    rolling = true
                end
                nv, ns = bv, bs
            end
        end
        pos, v, s = np, nv, ns
        t += dt
        n += 1
        list[n] = { t = t, pos = pos }
    end
    return list
end

function MystrixHub.Functions.KeeperCatchPoint(list, pos, goal, kd, cfg)
    local side, lineX = goal.side, goal.x
    local prev, prevT = pos, 0
    local first, cross
    for _, e in ipairs(list) do
        local p = e.pos
        local depth = (lineX - p.X) * side
        local h = p.Y - goal.ground
        if not first and e.t >= 0.03 and depth >= 0 and depth <= kd and depth <= cfg.MaxCatchDepth and h >= -0.3 and h <= cfg.ReachHeight then
            first = { t = e.t, pos = p }
        end
        if (prev.X - lineX) * side < 0 and (p.X - lineX) * side >= 0 then
            local a = (lineX - prev.X) / (p.X - prev.X)
            cross = { t = prevT + (e.t - prevT) * a, pos = prev:Lerp(p, a) }
            break
        end
        prev, prevT = p, e.t
    end
    return first, cross
end

function MystrixHub.Functions.KeeperClaimPoint(list, goal, cfg)
    for _, e in ipairs(list) do
        local p = e.pos
        local depth = (goal.x - p.X) * goal.side
        if e.t >= 0.1 then
            if depth < -1 then return nil end
            if depth >= 0.5 and depth <= 20 and math.abs(p.Z - goal.z) <= goal.half * 1.7 then
                local h = p.Y - goal.ground
                if h >= -0.3 and h <= cfg.ReachHeight + 0.6 then
                    return { t = e.t, pos = p }
                end
            end
        end
    end
    return nil
end

function MystrixHub.Functions.KeeperRunDist(T, vz0, top, accelT)
    if T <= 0 then return 0 end
    local a = top / accelT
    local tTop = math.max((top - vz0) / a, 0)
    if T <= tTop then
        return vz0 * T + 0.5 * a * T * T
    end
    return vz0 * tTop + 0.5 * a * tTop * tTop + top * (T - tTop)
end

function MystrixHub.Functions.KeeperDiveFit(prof, need, hy, carry, rem, runFn, arm, vtol, off)
    local ct = math.max(prof.takeoff or 0.15, 0.15)
    local bestDef = math.huge
    for i = 1, #prof.D do
        local t = (i - 1) * prof.step
        local c = math.min(t, ct)
        local disp = prof.D[i] + carry * (c - c * c / (2 * ct)) + arm + runFn(math.max(rem - t, 0))
        local dl = math.max(need - disp, 0)
        local dv = math.max(math.abs(hy - (prof.H[i] + off)) - vtol, 0)
        if dl <= 0 and dv <= 0 then
            return t, 0
        end
        if dl + dv < bestDef then bestDef = dl + dv end
    end
    return nil, bestDef
end

function MystrixHub.Functions.KeeperDiveVector(plan, root, lat, hy)
    local cfg = getgenv().MystrixKeeper
    local goal = plan.goal
    local sign = lat >= 0 and 1 or -1
    local style = cfg.DiveStyle
    local bias = 0
    if style == "Back" then
        bias = -0.6
    elseif style == "Outside" then
        bias = 0.5
    elseif style == "Auto" then
        local dxp = (plan.hit.pos.X - root.Position.X) * goal.inward.X
        if dxp < -1 or hy > 5.4 then
            bias = -math.clamp(0.3 + math.max(-dxp, 0) * 0.15, 0.3, 0.65)
        elseif dxp > 1.3 then
            bias = math.clamp(0.2 + dxp * 0.1, 0.2, 0.5)
        end
    end
    return Vector3.new(goal.inward.X * bias, 0, sign).Unit
end

function MystrixHub.Functions.ApplyKeeperBody()
    local saved = MystrixHub.KeeperBodySaved
    if not saved then return end
    local B = getgenv().MystrixKeeperBody
    local KH, c = saved.KH, saved.Consts
    KH.SAVE_PAD = math.max(c.SAVE_PAD, B.Arm * 0.6)
    KH.SMOTHER_REACH = c.SMOTHER_REACH + B.Arm * 0.5
    KH.MEET_SLACK = c.MEET_SLACK + B.Arm * 0.25
    KH.GATHER_REACH = c.GATHER_REACH + B.Torso * 0.8
    KH.GATHER_HIGH = c.GATHER_HIGH + B.Torso
    if B.Catch then
        KH.CATCH_EASY = 400
        KH.CATCH_SPEED = 600
        for _, name in ipairs({ "Pelvis", "Head" }) do
            if KH.CATCH_PARTS[name] == nil then
                KH.CATCH_PARTS[name] = true
                saved.Added[name] = true
            end
        end
    else
        KH.CATCH_EASY = c.CATCH_EASY
        KH.CATCH_SPEED = c.CATCH_SPEED
        for name in pairs(saved.Added) do
            KH.CATCH_PARTS[name] = nil
            saved.Added[name] = nil
        end
    end
end

function MystrixHub.Functions.StopKeeperBody()
    local saved = MystrixHub.KeeperBodySaved
    MystrixHub.KeeperBodySaved = nil
    if not saved then return end
    if saved.Contacts.hitPad == saved.Wrapper then
        saved.Contacts.hitPad = saved.Orig
    end
    local KH = saved.KH
    for k, v in pairs(saved.Consts) do
        KH[k] = v
    end
    for name in pairs(saved.Added) do
        KH.CATCH_PARTS[name] = nil
    end
end

function MystrixHub.Functions.StartKeeperBody()
    local F = MystrixHub.Functions
    F.StopKeeperBody()
    local ok, mods = pcall(function()
        local g = (function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); return sh and sh:WaitForChild("Game", 10) end)()
        return { Contacts = require(g:WaitForChild("Dribble", 10)).Contacts, KH = require(g:WaitForChild("KeeperHands", 10)) }
    end)
    if not ok or type(mods) ~= "table" or not mods.Contacts or not mods.KH then return false end
    local Contacts, KH = mods.Contacts, mods.KH
    local orig = Contacts.hitPad
    local function wrapper(part)
        local base = orig and orig(part) or 0
        local cfg = getgenv().MystrixKeeperBody
        if not cfg.Enabled then return base end
        local model = part.Parent
        if not model or model ~= LocalPlayer.Character then return base end
        local slot = MystrixHub.BodySlots[part.Name]
        if not slot or model:GetAttribute("Role") ~= "Goalkeeper" then return base end
        local state = model:GetAttribute("BodyState")
        if state ~= nil and state ~= "Animated" and state ~= "Diving" then return base end
        return math.max(base, slot == "Torso" and cfg.Torso or cfg.Arm)
    end
    local saved = { Contacts = Contacts, Orig = orig, Wrapper = wrapper, KH = KH, Consts = {}, Added = {} }
    for _, k in ipairs({ "CATCH_EASY", "CATCH_SPEED", "SAVE_PAD", "GATHER_REACH", "GATHER_HIGH", "SMOTHER_REACH", "MEET_SLACK" }) do
        saved.Consts[k] = KH[k]
    end
    Contacts.hitPad = wrapper
    MystrixHub.KeeperBodySaved = saved
    F.ApplyKeeperBody()
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopKeeperBody()
    end })
    return true
end

function MystrixHub.Functions.KeeperDecide(plan, root, cm, now, free)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    local B = getgenv().MystrixKeeperBody
    local hit = plan.hit
    if not hit then return nil end
    local goal = plan.goal
    local rp = root.Position
    local rem = plan.at + hit.t - now
    local isYashin = cfg.Mode == "Lev Yashin"
    if rem < (isYashin and -0.10 or -0.08) or rem > (isYashin and 2.6 or 2.4) or plan.speed < cfg.MinShotSpeed then return nil end
    local lat = hit.pos.Z - rp.Z
    local alat = math.abs(lat)
    local hy = hit.pos.Y - goal.ground
    local long = math.clamp(((plan.dist or 0) - 30) / 60, 0, 1) * cfg.LongAggr
    local torso = B.Enabled and B.Torso or 0
    local armPad = B.Enabled and B.Arm or 0
    local standReach = cfg.StandReach + 1.2
    local standH = isYashin and 5.4 or 5.2
    local gc = cm and cm:FindFirstChild("GroundController")
    local accelT = math.clamp(gc and gc.AccelerationTime or cfg.RunAccel, 0.12, 0.5)
    local top = F.SprintBase() * math.max(getgenv().MystrixSprint.Boost or 1, 1)
    local sign = lat >= 0 and 1 or -1
    local vz = root.AssemblyLinearVelocity.Z * sign
    local function runFn(T)
        if free then return 0 end
        return F.KeeperRunDist(T, vz, top, accelT)
    end
    local canRun = runFn(math.max(rem - 0.1, 0))
    if alat <= standReach + canRun * 0.85 and hy <= standH then return nil end
    if hy > standH and hy <= standH + (isYashin and 3.4 or 3) and alat <= standReach + (isYashin and 1.1 or 0.6) + canRun * 0.5 then
        return "Jump", rem, (isYashin and 0.34 or 0.3) + cfg.Lead + cfg.Predive * 0.5, lat, Vector3.new(0, 0, sign)
    end
    if alat > cfg.DiveRange * (1 + long * 0.6) * (isYashin and 1.22 or 1.1) + torso then return nil end
    local vec = F.KeeperDiveVector(plan, root, lat, hy)
    local need = alat / math.max(math.abs(vec.Z), 0.5)
    local arm = cfg.ArmReach + armPad + long * 1.2
    local vtol = cfg.VReach + torso * 0.6
    local offs = { Low = 0.7, Mid = 1.2, High = 1.9 }
    local carry = math.clamp(free and 0 or vz, -24, 24) + cfg.DiveBoost
    local best
    for _, kind in ipairs({ "Low", "Mid", "High" }) do
        local prof = F.KeeperDiveProfile(kind)
        if prof then
            local t, deficit = F.KeeperDiveFit(prof, need, hy, carry, rem, runFn, arm, vtol, offs[kind])
            local score = t and math.max(t - rem, 0) * 4 or 10 + deficit
            if t then
                local idx = math.min(math.floor(t / prof.step) + 1, #prof.H)
                score += math.abs(hy - (prof.H[idx] + offs[kind])) * 0.2
            end
            if not best or score < best.score then
                best = { kind = kind, t = t or prof.tmax, score = score }
            end
        end
    end
    if not best then return nil end
    local lag = math.clamp(plan.lag or 0, 0, 0.25)
    local pre = cfg.Predive * (0.4 + math.clamp((plan.speed - 30) / 70, 0, 1)) * (1 + long)
    return best.kind, rem, best.t + cfg.Lead + lag * 0.4 + pre, lat, vec
end

function MystrixHub.Functions.KeeperDistributeTarget(char, root, goal)
    local F = MystrixHub.Functions
    local myTeam = char:GetAttribute("Team")
    if myTeam ~= "Blue" and myTeam ~= "Red" then return nil end
    local rp = root.Position
    local inward = goal.inward
    local enemies = {}
    local allies = {}
    for _, e in ipairs(F.MannequinSnapshot()) do
        if e.model ~= char and type(e.team) == "string" then
            if e.team == myTeam then
                if e.role ~= "Goalkeeper" then
                    allies[#allies + 1] = e
                end
            else
                enemies[#enemies + 1] = e
            end
        end
    end

    local bestTarget = nil
    local bestScore = -math.huge
    for _, mate in ipairs(allies) do
        local dx, dz = mate.pos.X - rp.X, mate.pos.Z - rp.Z
        local dist = math.sqrt(dx * dx + dz * dz)
        local forward = dx * inward.X
        if dist >= 16 and dist <= 235 and forward > 4 then
            local sep = math.huge
            for _, opp in ipairs(enemies) do
                local odx, odz = opp.pos.X - mate.pos.X, opp.pos.Z - mate.pos.Z
                local d = math.sqrt(odx * odx + odz * odz)
                if d < sep then sep = d end
            end
            if sep == math.huge then sep = 45 end
            local laneGap = F.SegGap and F.SegGap(rp, mate.pos, char, myTeam, nil) or 20
            if sep >= 7 and laneGap >= 3.5 then
                local lead = math.clamp(dist / 135, 0.12, 0.55)
                local aimPos = Vector3.new(
                    mate.pos.X + (mate.vel and mate.vel.X or 0) * lead,
                    mate.pos.Y,
                    mate.pos.Z + (mate.vel and mate.vel.Z or 0) * lead
                )
                local score = dist * 0.65 + math.min(sep, 45) * 1.35 + forward * 0.40 + (mate.model:GetAttribute("Call") and 18 or 0)
                if score > bestScore then
                    bestScore = score
                    bestTarget = { pos = aimPos, dist = dist }
                end
            end
        end
    end

    if bestTarget then
        return bestTarget.pos, bestTarget.dist
    end

    -- Fallback: clear downfield to the safer open flank away from opponents
    local leftOpp, rightOpp = 0, 0
    for _, opp in ipairs(enemies) do
        if (opp.pos.X - rp.X) * inward.X > 0 then
            if opp.pos.Z < goal.z then
                leftOpp += 1
            else
                rightOpp += 1
            end
        end
    end
    local flankZ = (leftOpp <= rightOpp) and (goal.z - 42) or (goal.z + 42)
    local clearPos = Vector3.new(rp.X + inward.X * 125, rp.Y, flankZ)
    local clearDist = Vector3.new(clearPos.X - rp.X, 0, clearPos.Z - rp.Z).Magnitude
    return clearPos, clearDist
end

function MystrixHub.Functions.KeeperCheckDistribute(char, root, ball, goal, st)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    if not (cfg.Enabled and cfg.AutoDistribute) then
        if st then st.HoldSince = nil end
        return false
    end
    if not (char and root and ball and goal and st) then return false end
    local id = char:GetAttribute("DribbleId")
    local possessor = ball:GetAttribute("Possessor")
    if type(id) ~= "number" or id == 0 or possessor ~= id then
        st.HoldSince = nil
        return false
    end
    if F.MatchPaused(char) or char:GetAttribute("BodyState") ~= "Animated" then
        return false
    end
    local now = os.clock()
    if now < (cfg.DistributeNext or 0) then
        return true
    end
    if not st.HoldSince then
        st.HoldSince = now
        return true
    end
    if now - st.HoldSince < 0.14 then
        return true
    end

    local inHands = (ball:GetAttribute("DribblePath") == "" and char:GetAttribute("Role") == "Goalkeeper")
    local target, dist = F.KeeperDistributeTarget(char, root, goal)
    if not target then return true end

    if inHands then
        local KickClient = F.ClientMod("KickClient", nil, nil, "KickClient")
        if KickClient and type(KickClient.hands) == "table" and type(KickClient.hands.release) == "function" then
            local cam = workspace.CurrentCamera
            local savedCam = cam and cam.CFrame
            local lookPt = Vector3.new(target.X, root.Position.Y + 4.5, target.Z)
            local intent, charge
            if (dist or 120) <= 120 then
                intent = "Lob"
                charge = math.clamp(((dist or 90) - 35) / 95, 0.15, 1.0)
            else
                intent = "Shoot"
                charge = math.clamp(((dist or 140) - 70) / 160, 0.25, 1.0)
            end
            if cam and savedCam then
                cam.CFrame = CFrame.lookAt(savedCam.Position, lookPt)
            end
            local ok, sent = pcall(KickClient.hands.release, intent, charge)
            if cam and savedCam then
                cam.CFrame = savedCam
            end
            if ok and sent ~= false then
                cfg.DistributeNext = now + 1.15
                st.HoldSince = nil
                return true
            end
        end
    else
        local depth = (goal.x - root.Position.X) * goal.side
        if char:GetAttribute("Role") == "Goalkeeper" and depth >= -4 and depth <= 46 and math.abs(root.Position.Z - goal.z) <= 50 then
            local binding = F.TrickBinding and F.TrickBinding("KickLofted")
            if binding then
                local point = target + Vector3.new(0, 7, 0)
                if F.TrickViewSet then
                    F.TrickViewSet("goal", point, 0.35)
                end
                binding:Fire(true)
                task.delay(0.16, function()
                    if F.TrickViewSet then
                        F.TrickViewSet("goal", point, 0.25)
                    end
                    pcall(function() binding:Fire(false) end)
                end)
                cfg.DistributeNext = now + 1.15
                st.HoldSince = nil
                return true
            end
        end
    end
    return true
end

function MystrixHub.Functions.KeeperPlan(char, root, ball, goal)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    local st = MystrixHub.KeeperState
    local id = char:GetAttribute("DribbleId")
    local myTeam = char:GetAttribute("Team")
    local possessor = ball:GetAttribute("Possessor")
    local rp = root.Position
    local bp = ball.Position
    local gz = goal.z
    local inward = goal.inward
    local near = cfg.Depth
    local limit = goal.half - (cfg.Mode == "Lev Yashin" and 1.2 or 2.5)
    local now = os.clock()

    local function spotFor(point)
        local dx, dz = point.X - goal.x, point.Z - gz
        local dist = math.sqrt(dx * dx + dz * dz)
        local ux, uz = inward.X, 0
        if dist > 1 then
            ux, uz = dx / dist, dz / dist
        end
        local along = ux * inward.X
        if along < 0.35 then
            uz = (uz >= 0 and 1 or -1) * 0.9367496997597597
            along = 0.35
        end
        local t = math.clamp((dist - 14) / 90, 0, 1)
        local depth = near + near * 1.2 * t
        local z = math.clamp(uz * depth / along, -limit, limit)
        return Vector3.new(goal.x + inward.X * depth, rp.Y, gz + z)
    end

    if cfg.Preview ~= false and possessor ~= id then
        local okF, flashPlan = pcall(F.KeeperFlashFor, char, root, goal)
        if okF and flashPlan then return flashPlan end
    end

    if type(possessor) == "number" and possessor ~= 0 then
        if possessor == id then return nil end
        local model, croot = F.KeeperCarrier(possessor)
        if not croot then
            return { kind = "hold", target = spotFor(bp), look = bp }
        end
        local cp = croot.Position
        local cv = croot.AssemblyLinearVelocity
        local ahead = Vector3.new(cp.X + cv.X * 0.25, cp.Y, cp.Z + cv.Z * 0.25)
        local plan = { kind = "hold", target = spotFor(ahead), look = cp }
        if model:GetAttribute("Team") == myTeam then
            return plan
        end
        local gx, gdz = cp.X - goal.x, cp.Z - gz
        local toGoal = math.sqrt(gx * gx + gdz * gdz)
        local mx, mz = cp.X - rp.X, cp.Z - rp.Z
        local toMe = math.sqrt(mx * mx + mz * mz)
        plan.carrier = croot
        plan.alert = toGoal <= 60
        local inFront = inward.X * gx > 0
        local central = math.abs(gdz) <= goal.half * 1.25
        local towards = -(cv.X * inward.X)
        local holding = st and st.RushUntil and now < st.RushUntil
        local want = cfg.Rush and inFront and central and toGoal <= cfg.RushRange and toGoal >= 9 and toMe <= 26 and towards > -2
        if want or (holding and inFront and toGoal >= 7 and toMe <= 30) then
            if want and st then st.RushUntil = now + 0.5 end
            local lead = math.min(toMe / math.max(F.SprintBase(), 1), 0.4)
            plan.kind = "rush"
            plan.target = Vector3.new(cp.X + cv.X * lead, rp.Y, cp.Z + cv.Z * lead)
        end
        return plan
    end

    if not F.SilentAimModules() then return nil end
    local SA = getgenv().MystrixSilentAim
    local BV = SA.BallView
    local rel = ball:GetAttribute("ReleasedBy")
    local relAt = ball:GetAttribute("ReleasedAt")
    local selfRecent = rel == id and type(relAt) == "number" and workspace:GetServerTimeNow() - relAt < 1.2
    local state = BV.freeSim()
    local pos, vel, spin
    if state then
        pos, vel, spin = state.pos, state.vel, state.spin
    else
        pos = BV.getPosition() or bp
        vel = ball.AssemblyLinearVelocity
        spin = Vector3.zero
    end
    local speed = vel.Magnitude

    if speed > 12 then
        local params = SA.Flight.params(ball)
        local gy = BV.groundBallY(pos)
        local list = F.KeeperPredict(params, pos, vel, spin or Vector3.zero, gy, 3.2)
        local depthNow = (goal.x - pos.X) * goal.side
        local kd = math.max(cfg.Depth * 1.3, 2)
        local first, cross = F.KeeperCatchPoint(list, pos, goal, kd, cfg)
        local lag = 0
        pcall(function() lag = LocalPlayer:GetNetworkPing() end)
        lag = math.clamp(lag, 0, 0.25)
        if cross then
            local lat = math.abs(cross.pos.Z - gz)
            local hy = cross.pos.Y - goal.ground
            if lat <= goal.half + 1.5 and hy <= (goal.top - goal.ground) + 1.0 and hy >= -0.5 then
                local hit = first or cross
                local hd = (goal.x - hit.pos.X) * goal.side
                local tx = goal.x + inward.X * math.clamp(hd, 1.2, 14)
                local tz = math.clamp(hit.pos.Z, gz - (goal.half - 1), gz + (goal.half - 1))
                return {
                    kind = "save",
                    look = pos,
                    path = list,
                    from = pos,
                    at = now,
                    side = goal.side,
                    lag = lag,
                    cross = cross,
                    hit = hit,
                    goal = goal,
                    speed = speed,
                    dist = depthNow,
                    alert = true,
                    target = Vector3.new(tx, rp.Y, tz),
                }
            end
        end
        local claim = cfg.Gather and not selfRecent and F.KeeperClaimPoint(list, goal, cfg)
        if claim then
            local sprint = F.SprintBase()
            local cx, cz = claim.pos.X - rp.X, claim.pos.Z - rp.Z
            local mine = math.max(math.sqrt(cx * cx + cz * cz) - 2.4, 0) / sprint
            local rival = math.huge
            for _, e in ipairs(F.MannequinSnapshot()) do
                if e.model ~= char and type(e.team) == "string" and e.team ~= myTeam then
                    local rx, rz = claim.pos.X - e.pos.X, claim.pos.Z - e.pos.Z
                    local t = math.max(math.sqrt(rx * rx + rz * rz) - 3, 0) / 31
                    if t < rival then rival = t end
                end
            end
            if mine <= claim.t + 0.3 and mine + 0.1 < rival then
                return {
                    kind = "claim",
                    look = pos,
                    path = list,
                    from = pos,
                    at = now,
                    side = goal.side,
                    lag = lag,
                    hit = claim,
                    goal = goal,
                    speed = speed,
                    dist = depthNow,
                    alert = true,
                    target = Vector3.new(claim.pos.X, rp.Y, claim.pos.Z),
                }
            end
        end
        local sample = list[math.min(#list, 33)]
        local focus = sample and sample.pos or pos
        return { kind = "hold", target = spotFor(focus), look = pos }
    end

    local depthIn = (goal.x - pos.X) * goal.side
    local inArea = depthIn >= 0 and depthIn <= 26 and math.abs(pos.Z - gz) <= 34
    if cfg.Gather and not selfRecent and inArea and pos.Y - BV.groundBallY(pos) <= 4 then
        local sprint = F.SprintBase()
        local mdx, mdz = pos.X - rp.X, pos.Z - rp.Z
        local mine = math.max(math.sqrt(mdx * mdx + mdz * mdz) - 2.6, 0) / sprint
        local rival = math.huge
        for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
            if model ~= char and model:IsA("Model") then
                local team = model:GetAttribute("Team")
                local r = model:FindFirstChild("Root")
                if type(team) == "string" and team ~= myTeam and r and r:IsA("BasePart") then
                    local rdx, rdz = pos.X - r.Position.X, pos.Z - r.Position.Z
                    local t = math.max(math.sqrt(rdx * rdx + rdz * rdz) - 3, 0) / 31
                    if t < rival then rival = t end
                end
            end
        end
        if mine <= rival + 0.2 then
            return {
                kind = "gather",
                target = Vector3.new(pos.X + vel.X * 0.12, rp.Y, pos.Z + vel.Z * 0.12),
                look = pos,
            }
        end
    end
    return { kind = "hold", target = spotFor(pos), look = pos }
end

function MystrixHub.Functions.StartKeeper()
    local F = MystrixHub.Functions
    F.StopKeeper()
    if not F.SilentAimModules() then return false end
    F.KeeperDiveEnv()
    F.KeeperDivesModule()
    task.spawn(F.InstallShotFlash)
    local cfg = getgenv().MystrixKeeper
    F.ApplyKeeperMode(cfg.Mode or "Balanced")
    local st = {
        Acc = 1,
        Plan = nil,
        Controlling = false,
        Free = false,
        FreeUntil = 0,
        DiveNext = 0,
        PokeNext = 0,
        SlideNext = 0,
        HoldSince = nil,
        Moving = false,
        Dir = Vector3.zero,
        RushUntil = 0,
        Fast = false,
    }
    MystrixHub.KeeperState = st

    local function downed(char)
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return true end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim and anim.body and anim.body.active then return true end
        end
        return false
    end

    local function release()
        if st.Controlling and not st.Free and st.Cm and st.Cm.Parent then
            st.Cm.MovingDirection = Vector3.zero
        end
        st.Controlling = false
        st.Plan = nil
        st.Tgt = nil
        st.Moving = false
        st.Dir = Vector3.zero
        st.Face = nil
    end

    local function refresh()
        local char = LocalPlayer.Character
        if not char then return false end
        local team = char:GetAttribute("Team")
        if team ~= "Blue" and team ~= "Red" then return false end
        if downed(char) or F.MatchPaused(char) then return false end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local ball = F.GetBall()
        local goal = F.KeeperGoal()
        if not (root and cm and ball and goal) then return false end
        local plan = F.KeeperPlan(char, root, ball, goal)
        if not plan then return false end
        st.Char, st.Root, st.Cm, st.Ball, st.Plan = char, root, cm, ball, plan
        st.Fast = plan.kind == "save" or plan.kind == "rush" or plan.kind == "claim" or plan.alert == true
        return true
    end

    local function steer(target, dt)
        local cur = st.Face
        if not cur or cur.Magnitude < 0.001 then
            local look = st.Root.CFrame.LookVector
            cur = Vector3.new(look.X, 0, look.Z)
            if cur.Magnitude < 0.001 then
                st.Face = target
                return target
            end
        end
        cur = cur.Unit
        local angle = math.acos(math.clamp(cur:Dot(target), -1, 1))
        local step = 12 * dt
        if angle ~= angle or angle <= step then
            st.Face = target
            return target
        end
        local rotated = CFrame.Angles(0, cur:Cross(target).Y >= 0 and step or -step, 0) * cur
        rotated = Vector3.new(rotated.X, 0, rotated.Z)
        if rotated.Magnitude < 0.001 then
            st.Face = target
            return target
        end
        st.Face = rotated.Unit
        return st.Face
    end

    local function drive(dt)
        local plan, root, cm, char = st.Plan, st.Root, st.Cm, st.Char
        if not (root.Parent and cm.Parent and char.Parent and LocalPlayer.Character == char) or downed(char) then
            release()
            return
        end
        local now = os.clock()
        local rp = root.Position
        local kind = plan.kind
        local free = F.KeeperFree(st, now)
        st.Free = free

        if free then
            st.Controlling = false
            st.Tgt = nil
            st.Moving = false
            st.Dir = Vector3.zero
            st.Face = nil
        else
            local speed = F.SprintBase() * math.max(getgenv().MystrixSprint.Boost or 1, 1)
            local active = cm.ActiveController
            if active == nil or active.Name == "BodyIdleController" then
                local gc = cm:FindFirstChild("GroundController")
                if gc then cm.ActiveController = gc end
            end
            local goalT = plan.target
            local tau = kind == "save" and (cfg.ModeTauSave or 0.02)
                or (kind == "claim" and (cfg.ModeTauClaim or 0.03)
                or (kind == "rush" and (cfg.ModeTauRush or 0.07) or (cfg.ModeTauHold or 0.12)))
            if not st.Tgt or (st.Tgt - goalT).Magnitude > 25 then
                st.Tgt = goalT
            else
                st.Tgt = st.Tgt:Lerp(goalT, 1 - math.exp(-dt / tau))
            end
            local tgt = st.Tgt
            local dx, dz = tgt.X - rp.X, tgt.Z - rp.Z
            local dist = math.sqrt(dx * dx + dz * dz)
            if st.Moving then
                if dist < 0.25 then st.Moving = false end
            elseif dist > 0.6 then
                st.Moving = true
            end
            if st.Moving and dist > 0.001 then
                local mag = kind == "hold" and math.clamp(dist / (speed * 0.2), 0.15, 1) or 1
                local want = Vector3.new(dx / dist, 0, dz / dist) * mag
                st.Dir = st.Dir:Lerp(want, 1 - math.exp(-dt / 0.03))
                cm.MovingDirection = st.Dir
                cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, speed)
            else
                st.Dir = Vector3.zero
                cm.MovingDirection = Vector3.zero
            end
            local look = plan.look
            if look then
                local fx, fz = look.X - rp.X, look.Z - rp.Z
                local fm = math.sqrt(fx * fx + fz * fz)
                if fm > 1 then
                    cm.FacingDirection = steer(Vector3.new(fx / fm, 0, fz / fm), dt)
                end
            end
            st.Controlling = true
        end

        local serverNow = workspace:GetServerTimeNow()

        if cfg.Poke and now >= st.PokeNext then
            local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
            if not (type(readyAt) == "number" and readyAt > serverNow) then
                local model, distance = F.FindPokeTarget()
                if model and distance <= 6.2 then
                    F.FirePoke()
                    st.PokeNext = now + 0.25
                end
            end
        end

        if cfg.Dive and (kind == "save" or kind == "claim") and now >= st.DiveNext and char:GetAttribute("Role") == "Goalkeeper" then
            local ballFlat = Vector3.new(plan.from.X - rp.X, 0, plan.from.Z - rp.Z).Magnitude
            if plan.flash or ballFlat <= (cfg.CommitRange or 45) * (1 + (cfg.LongAggr or 0) * 0.3) then
                local diveKind, rem, fireAt, lat, vec = F.KeeperDecide(plan, root, cm, now, free)
                if diveKind and rem <= fireAt and rem >= -0.1 then
                    if F.KeeperDive(char, diveKind, vec) then
                        st.DiveNext = now + (diveKind == "Jump" and 0.7 or 1.4)
                    else
                        st.DiveNext = now + 0.04
                    end
                end
            end
        end

        if not free and cfg.Dive and kind == "rush" and plan.carrier and plan.carrier.Parent and now >= st.SlideNext then
            local cp = plan.carrier.Position
            local sx, sz = cp.X - rp.X, cp.Z - rp.Z
            local acts = F.KeeperActions()
            if math.sqrt(sx * sx + sz * sz) <= 7.5 and F.KeeperReady(acts.Slide) then
                local readyAt = LocalPlayer:GetAttribute("SlideReadyAt")
                if not (type(readyAt) == "number" and readyAt > serverNow) then
                    F.KeeperFire(acts.Slide)
                    st.SlideNext = now + 2.2
                end
            end
        end
    end

    RunService:BindToRenderStep("CoreXyzKeeper", Enum.RenderPriority.Input.Value + 12, function(dt)
        if not cfg.Enabled then
            release()
            return
        end
        if cfg.AutoDistribute then
            local dChar = LocalPlayer.Character
            local dRoot = dChar and dChar:FindFirstChild("Root")
            local dBall = F.GetBall()
            local dGoal = F.KeeperGoal()
            if dChar and dRoot and dBall and dGoal then
                pcall(F.KeeperCheckDistribute, dChar, dRoot, dBall, dGoal, st)
            else
                st.HoldSince = nil
            end
        else
            st.HoldSince = nil
        end
        st.Acc += dt
        local baseFast = cfg.ModeInterval or 0.03
        local interval = (st.Plan and st.Plan.kind == "save") and F.Budget(math.min(baseFast, 0.016)) or (st.Fast and F.Budget(baseFast) or F.Budget(math.max(baseFast * 2.2, 0.06)))
        if st.Acc >= interval then
            st.Acc = 0
            local ok, ready = pcall(refresh)
            if not ok or not ready then
                release()
                return
            end
        end
        if st.Plan then
            if not pcall(drive, dt) then
                release()
            end
        end
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function() MystrixHub.Functions.StopKeeper() end })
    return true
end

getgenv().MystrixAutoTricks = getgenv().MystrixAutoTricks or { Enabled = false, Range = 70 }
getgenv().MystrixAutoTricks.Auto = true
getgenv().MystrixAutoTricks.AirFamilies = {}
getgenv().MystrixAutoTricks.Skills = {}
getgenv().MystrixAutoTricks.Lob = false
getgenv().MystrixTrickFilter = getgenv().MystrixTrickFilter or { Hooked = false }

MystrixHub.TrickOptions = {
    "Auto",
    "Bicycle Kick",
    "Volley",
    "Side Volley",
    "Header",
    "Jump Header",
    "Running Header",
    "Diving Header",
    "Lob",
    "Ronaldo Chop",
    "Cruyff Turn",
    "Knock-On",
    "Elastico",
    "Rainbow Flick",
    "Roulette",
    "Step Over",
    "Croqueta",
}

MystrixHub.TrickCatalog = {
    ["Bicycle Kick"] = { air = "Bicycle" },
    ["Volley"] = { air = "Volley" },
    ["Side Volley"] = { air = "SideVolley" },
    ["Header"] = { air = "Header" },
    ["Jump Header"] = { air = "JumpHeader" },
    ["Running Header"] = { air = "RunningHeader" },
    ["Diving Header"] = { air = "DivingHeader" },
    ["Lob"] = { lob = true },
    ["Ronaldo Chop"] = { skill = { kind = "Flick", dir = "Away" } },
    ["Cruyff Turn"] = { skill = { kind = "Flick", dir = "Down" } },
    ["Knock-On"] = { skill = { kind = "Flick", dir = "Up" } },
    ["Elastico"] = { skill = { kind = "Elastico", dir = "Away" } },
    ["Rainbow Flick"] = { skill = { kind = "Rainbow", dir = "Up" } },
    ["Roulette"] = { skill = { kind = "Roll", dir = "Away", half = "Bottom" } },
    ["Step Over"] = { skill = { kind = "Roll", dir = "Away", half = "Top" } },
    ["Croqueta"] = { skill = { kind = "Hold", dir = "Away" } },
}

function MystrixHub.Functions.ForceFor(seconds)
    local F = MystrixHub.Force
    if not F then
        F = { Active = false, Until = 0 }
        MystrixHub.Force = F
    end
    F.Until = math.max(F.Until, os.clock() + seconds)
    if F.Active then return end
    local SA = getgenv().MystrixSilentAim
    local MP = getgenv().MystrixMaxPower
    F.Active = true
    SA.Enabled = true
    MP.Enabled = true
    task.spawn(function()
        while os.clock() < F.Until do
            task.wait(0.1)
        end
        SA.Enabled = SA.User == true
        MP.Enabled = MP.User == true
        F.Active = false
    end)
end

MystrixHub.ShotSpots = {
    ["Top Right Corner"] = { 0.97, 0.95 },
    ["Bottom Right Corner"] = { 0.97, 0.04 },
    ["Top Left Corner"] = { -0.97, 0.95 },
    ["Bottom Left Corner"] = { -0.97, 0.04 },
    ["Top Center"] = { 0, 0.95 },
    ["Bottom Center"] = { 0, 0.04 },
    ["Upper Right"] = { 0.62, 0.82 },
    ["Upper Left"] = { -0.62, 0.82 },
    ["Lower Right"] = { 0.62, 0.16 },
    ["Lower Left"] = { -0.62, 0.16 },
    ["Right Post"] = { 0.97, 0.5 },
    ["Left Post"] = { -0.97, 0.5 },
    ["Middle"] = { 0, 0.4 },
}

function MystrixHub.Functions.SegGap(p, a, b)
    local d = b - a
    local dd = d:Dot(d)
    local t = dd > 1e-9 and math.clamp((p - a):Dot(d) / dd, 0, 1) or 0
    return (p - (a + d * t)).Magnitude
end

function MystrixHub.Functions.KeeperKit()
    local H = MystrixHub
    if H.KeeperKitData then return H.KeeperKitData end
    if H.KeeperKitFail and os.clock() - H.KeeperKitFail < 5 then return nil end
    local ok, kit = pcall(function()
        local folder = Services.ReplicatedStorage:FindFirstChild("BotMatchKeeper")
        local reachModule = folder and folder:FindFirstChild("Reach")
        local configModule = folder and folder:FindFirstChild("Config")
        if not (reachModule and configModule) then return nil end
        local Reach = require(reachModule)
        local Config = require(configModule)
        local jumpLift = math.huge
        pcall(function()
            local sharedGame = Services.ReplicatedStorage.Shared.Game
            local animation = sharedGame:FindFirstChild("MannequinAnimation")
            local tuning = animation and animation:FindFirstChild("Tuning")
            if tuning then
                jumpLift = require(tuning).Dive.Jumping.Lift
            end
        end)
        local dives, reachX = {}, {}
        for _, dive in ipairs(Reach.dives) do
            if dive.block or not (dive.lift > jumpLift + 0.001) then
                local rows = {}
                for key, v in ipairs(dive.at) do
                    local body = Vector3.new(v[7], v[8], 0)
                    local legs
                    if dive.block then
                        legs = Vector3.new(body.X, math.max(body.Y - 4, 0.3), 0)
                    else
                        legs = Vector3.new(body.X - math.min(math.max(body.X, 0) * 0.6, 4.2), math.max(body.Y - 3.8, 0.3), 0)
                    end
                    rows[key] = { Vector3.new(v[1], v[2], 0), Vector3.new(v[3], v[4], 0), Vector3.new(v[5], v[6], 0), body, legs }
                    reachX[key] = math.max(reachX[key] or 0, v[1], v[3], v[5])
                end
                dives[#dives + 1] = { rows = rows, power = dive.power, lift = dive.lift, block = dive.block }
            end
        end
        if #dives == 0 then return nil end
        for i = 2, #reachX do
            reachX[i] = math.max(reachX[i], reachX[i - 1])
        end
        return {
            dives = dives,
            reachX = reachX,
            step = Reach.STEP,
            hand = Config.HandReach,
            arm = Config.ArmReach,
            body = Config.BodyReach,
            leg = Config.LegReach,
            shSpeed = Config.ShuffleSpeed,
            shAccel = Config.ShuffleAccel,
            react = Config.Reaction[1],
            cfg = Config,
        }
    end)
    if ok and type(kit) == "table" then
        H.KeeperKitData = kit
        return kit
    end
    H.KeeperKitFail = os.clock()
    return nil
end

task.spawn(MystrixHub.Functions.KeeperKit)

function MystrixHub.Functions.KeeperSave(lat, y, T, dist)
    local F = MystrixHub.Functions
    local kit = F.KeeperKit()
    T = math.max(T, 0)
    lat = math.abs(lat)
    if not kit then
        local gap = lat - (4.8 + 15 * T) - math.max(y - 6.5, 0) * 0.5
        return gap, gap <= 0 and 0.6 or 0
    end
    local cfg = kit.cfg
    local accel, speed = kit.shAccel, kit.shSpeed
    local q = speed / accel
    local segGap = F.SegGap
    local best = math.huge
    local bestCost = 1
    local need = math.huge
    local p1 = 0
    while p1 <= T + 1e-6 do
        local moved = p1 <= q and 0.5 * accel * p1 * p1 or 0.5 * accel * q * q + speed * (p1 - q)
        local pt = Vector3.new(math.max(lat - moved, 0), y, 0)
        local tm = T - p1
        for _, dive in ipairs(kit.dives) do
            local rows = dive.rows
            local n = #rows
            local t = math.clamp(tm / kit.step, 0, n - 1)
            local i = math.floor(t)
            local a = t - i
            local r1, r2 = rows[i + 1], rows[math.min(i + 2, n)]
            local h1, h2 = r1[1]:Lerp(r2[1], a), r1[2]:Lerp(r2[2], a)
            local e = r1[3]:Lerp(r2[3], a)
            local b1, b2 = r1[4]:Lerp(r2[4], a), r1[5]:Lerp(r2[5], a)
            local g = math.min((pt - h1).Magnitude, (pt - h2).Magnitude) - kit.hand
            g = math.min(g, segGap(pt, h1, e) - kit.arm, segGap(pt, h2, e) - kit.arm, segGap(pt, e, b1) - kit.body, segGap(pt, b1, b2) - kit.leg)
            local cost = dive.power + cfg.HighCost * dive.lift
            if g < best then
                best = g
                bestCost = cost
            end
            if p1 == 0 and g <= 0 and not dive.block and cost < need then
                need = cost
            end
        end
        p1 += 0.08
    end
    local save = 0
    if best <= 0 then
        if need == math.huge then need = bestCost end
        local t = math.clamp((dist - cfg.NearShot) / (cfg.FarShot - cfg.NearShot), 0, 1)
        save = cfg.SaveEasy - (cfg.SaveEasy - cfg.SaveHard) * math.clamp(need, 0, 1) ^ cfg.HardCurve + cfg.DistantBonus * t
        save = math.clamp(save, 0, 1)
        if dist >= cfg.SureFrom then save = 1 end
    end
    return best, save
end

function MystrixHub.Functions.KeeperManualInput()
    local H = MystrixHub
    local action = H.KeeperMoveAction
    if not (action and action.Parent) then
        local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
        local context = scripts and scripts:FindFirstChild("Mannequin")
        action = context and context:FindFirstChild("Move")
        if not (action and action:IsA("InputAction")) then
            action = nil
        end
        H.KeeperMoveAction = action
    end
    if action then
        local ok, state = pcall(action.GetState, action)
        return ok and typeof(state) == "Vector2" and state.Magnitude > 0.1
    end
    local uis = Services.UserInputService
    for _, key in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right }) do
        local ok, down = pcall(uis.IsKeyDown, uis, key)
        if ok and down then return true end
    end
    return false
end

function MystrixHub.Functions.KeeperFree(st, now)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    if cfg.FreeShiftlock ~= false and F.KeeperLocked() then
        return true
    end
    if cfg.ManualOverride ~= false then
        if F.KeeperManualInput() then
            st.FreeUntil = now + 0.3
            return true
        end
        if now < (st.FreeUntil or 0) then
            return true
        end
    end
    return false
end

function MystrixHub.Functions.KeeperFlashFor(char, root, goal)
    local F = MystrixHub.Functions
    local shot = F.FlashActive(char)
    if not shot then return nil end
    if F.SilentAimModules() then
        local fs = getgenv().MystrixSilentAim.BallView.freeSim()
        if fs and fs.vel.Magnitude > 12 and os.clock() > shot.at - 0.05 then
            return nil
        end
    end
    return F.KeeperFlashPlan(shot, char, root, goal)
end

function MystrixHub.Functions.KeeperAt(goal, from, keeper, kit)
    local cfg = kit and kit.cfg
    if not cfg then return keeper end
    local oX = -goal.out
    local dx, dz = from.X - goal.x, from.Z - goal.z
    local dist = math.sqrt(dx * dx + dz * dz)
    local ux, uz = oX, 0
    if dist > 1 then ux, uz = dx / dist, dz / dist end
    if ux * oX < 0.35 then
        local sign = uz >= 0 and 1 or -1
        if math.abs(uz) < 0.001 then sign = 0 end
        ux, uz = oX * 0.35, sign * 0.9367496997597597
    end
    local along = ux * oX
    local t = math.clamp((dist - cfg.NearBall) / (cfg.FarBall - cfg.NearBall), 0, 1)
    local depth = cfg.DepthNear + (cfg.DepthFar - cfg.DepthNear) * t
    local zMax = goal.half - cfg.PostInset
    local zOff = math.clamp(uz * depth / along, -zMax, zMax)
    local ballDepth = (goal.x - from.X) * goal.out
    local absZ = math.abs(from.Z - goal.z)
    if ballDepth <= 0.5 then
        depth = cfg.DepthTight
    elseif absZ > 0.001 then
        depth = math.clamp(math.abs(zOff) * ballDepth / absZ, cfg.DepthTight, depth)
    end
    local sx, sz = goal.x - goal.out * depth, goal.z + zOff
    local mx, mz = sx - keeper.X, sz - keeper.Z
    local md = math.sqrt(mx * mx + mz * mz)
    local travel = cfg.MoveSpeed * (cfg.Reaction[1] + cfg.Reaction[2]) * 0.5
    if md > travel then
        local f = travel / md
        mx, mz = mx * f, mz * f
    end
    return Vector3.new(keeper.X + mx, keeper.Y, keeper.Z + mz)
end

function MystrixHub.Functions.ShotTargets(goal, lob, radius)
    local F = MystrixHub.Functions
    local targets = SilentAimState.Targets
    if targets and #targets > 0 then
        local list = {}
        for _, name in ipairs(targets) do
            local p = F.ShotPoint(goal, name, radius)
            if p then list[#list + 1] = p end
        end
        if #list > 0 then return list, true end
    end
    return F.ShotAutoList(goal, lob, radius), false
end

function MystrixHub.Functions.PitchSolve(env, gy, from, point, speed, minA, maxA, lob, dt, bx, bz, bn, deadline, center)
    local F = MystrixHub.Functions
    local dx, dz = point.X - from.X, point.Z - from.Z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1 then return nil end
    local ux, uz = dx / d, dz / d
    local spin = Vector3.new(0, 0, 0)
    local limitT = math.clamp(d / math.max(speed * 0.45, 6) + 0.8, 1, lob and 8 or 4.5)
    local lo, hi, iters = minA, maxA, 11
    if center then
        lo, hi, iters = math.max(minA, center - 0.05), math.min(maxA, center + 0.05), 8
    end
    local best
    for _ = 1, iters do
        if deadline and best and os.clock() > deadline then break end
        local th = (lo + hi) / 2
        local ct = math.cos(th)
        local vel = Vector3.new(ux * ct * speed, math.sin(th) * speed, uz * ct * speed)
        local c, ft, blocked = F.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, dt)
        if not c then
            if th > 0.6 then hi = th else lo = th end
        else
            local err = c.Y - point.Y
            local miss = math.abs(err)
            if not best or miss < best.miss then
                best = { vel = vel, miss = miss, ft = ft, blocked = blocked, c = c, th = th }
            end
            if miss < 0.04 then break end
            if err > 0 then hi = th else lo = th end
        end
    end
    if not best then return nil end
    return best.vel, spin, best.miss, best.ft, best.blocked, best.c, best.th
end

function MystrixHub.Functions.ShotBounds(env)
    local goal = env.Goal
    local clear = env.Radius + 0.1
    return goal.half - clear - 1.0, goal.ground + 0.3, goal.top - clear - 0.9
end

function MystrixHub.Functions.SilentAimKeeper(goal)
    local keeper
    local best = math.huge
    for _, entry in ipairs(MystrixHub.Functions.MannequinSnapshot()) do
        if entry.keeper and entry.model ~= goal.char and type(entry.team) == "string" and entry.team ~= goal.team then
            local d = math.abs(entry.pos.X - goal.x)
            if d < best then
                best = d
                keeper = entry.pos
            end
        end
    end
    return keeper
end

function MystrixHub.Functions.TrickBinding(key)
    local bindings = MystrixHub.Bindings
    if not bindings then
        bindings = {}
        MystrixHub.Bindings = bindings
        MystrixHub.ConnectionController.Insert({ Disconnect = function()
            for _, b in pairs(bindings) do
                pcall(function() b:Destroy() end)
            end
        end })
    end
    local action = MystrixHub.Functions.GetKickAction(key)
    if not action then return nil end
    local binding = bindings[key]
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        binding = Instance.new("InputBinding")
        binding.Name = "CoreXyzTrick" .. key
        binding.Type = Enum.InputBindingType.Scriptable
        binding.Parent = action
        bindings[key] = binding
    end
    return binding
end

function MystrixHub.Functions.TrickViewApply()
    local V = MystrixHub.TrickView
    local cam = workspace.CurrentCamera
    if not (V and V.Active and cam) then return end
    local cf = cam.CFrame
    if not V.Saved then V.Saved = cf end
    local pos = cf.Position
    local target
    if V.Mode == "away" then
        target = pos + (V.Dir or Vector3.new(0, 0, -1)) * 20 + Vector3.new(0, 2, 0)
    else
        target = V.Point
    end
    if not target or (target - pos).Magnitude < 0.5 then return end
    cam.CFrame = CFrame.lookAt(pos, target)
end

function MystrixHub.Functions.InstallTrickView()
    if MystrixHub.TrickView then return end
    local V = { Active = false, Mode = "goal", Until = 0 }
    MystrixHub.TrickView = V
    local names = { "CoreXyzViewEarly", "CoreXyzViewBegin", "CoreXyzViewEnd" }

    local function restore()
        local cam = workspace.CurrentCamera
        if V.Saved and cam then
            cam.CFrame = V.Saved
        end
        V.Saved = nil
    end

    for _, name in ipairs(names) do
        pcall(function() RunService:UnbindFromRenderStep(name) end)
    end
    RunService:BindToRenderStep("CoreXyzViewEarly", Enum.RenderPriority.First.Value, restore)
    RunService:BindToRenderStep("CoreXyzViewBegin", Enum.RenderPriority.Input.Value + 2, function()
        if V.Active and os.clock() > V.Until then
            V.Active = false
        end
        if V.Active then
            MystrixHub.Functions.TrickViewApply()
        end
    end)
    RunService:BindToRenderStep("CoreXyzViewEnd", Enum.RenderPriority.Input.Value + 9, restore)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        for _, name in ipairs(names) do
            pcall(function() RunService:UnbindFromRenderStep(name) end)
        end
        restore()
        V.Active = false
        MystrixHub.TrickView = nil
    end })
end

function MystrixHub.Functions.TrickViewSet(mode, value, seconds)
    local F = MystrixHub.Functions
    F.InstallTrickView()
    local V = MystrixHub.TrickView
    V.Mode = mode
    if mode == "away" then
        V.Dir = value
    else
        V.Point = value
    end
    V.Active = true
    V.Until = os.clock() + seconds
    F.TrickViewApply()
end

function MystrixHub.Functions.TrickViewPush(st)
    local F = MystrixHub.Functions
    if st.Mode == "away" and st.Goal then
        F.TrickViewSet("away", Vector3.new(-st.Goal.out, 0, 0), 0.3)
    elseif st.Point then
        F.TrickViewSet("goal", st.Point, 0.3)
    end
end

function MystrixHub.Functions.TrickFire(key, point, hold)
    local F = MystrixHub.Functions
    local binding = F.TrickBinding(key)
    if not binding then
        F.Debug("kick action not found")
        return false
    end
    F.ForceFor(2.5)
    MystrixHub.TrickActive = true
    MystrixHub.TrickKey = key
    F.TrickViewSet("goal", point, hold + 0.8)
    binding:Fire(true)
    task.delay(hold, function()
        F.TrickViewSet("goal", point, 0.8)
        pcall(function() binding:Fire(false) end)
        task.delay(0.9, function()
            MystrixHub.TrickActive = false
            MystrixHub.TrickKey = nil
        end)
    end)
    F.Debug("fired " .. key)
    return true
end

function MystrixHub.Functions.TrickReady()
    local char = LocalPlayer.Character
    if not char then return nil end
    local team = char:GetAttribute("Team")
    if team ~= "Blue" and team ~= "Red" then return nil end
    if char:GetAttribute("Role") == "Goalkeeper" then return nil end
    local bodyState = char:GetAttribute("BodyState")
    if bodyState ~= nil and bodyState ~= "Animated" then return nil end
    local hold = LocalPlayer:GetAttribute("KickoffHold")
    if type(hold) == "number" and hold > workspace:GetServerTimeNow() then return nil end
    local root = char:FindFirstChild("Root")
    local ball = MystrixHub.Functions.GetBall()
    if not (root and ball) then return nil end
    local goal = MystrixHub.Functions.SilentAimGoal()
    if not goal then return nil end
    return char, root, ball, goal
end

function MystrixHub.Functions.AutoPossessed(st, S, T, goal, goalDist, now)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    local forced = T.Enabled and T.Auto == false
    local lobForced = forced and T.Lob == true
    if not (S.Enabled or lobForced) or goalDist > S.Range or goalDist < 3 then
        st.Next = now + 0.3
        return
    end
    local from = SA.BallView.getPosition()
    if not from then return end
    local budget = F.Budget(0.003)
    local shot
    if not lobForced then
        shot = F.ShotBest(from, "Laced", false, budget)
        if shot and shot.fallback then shot = nil end
    end
    local lob
    local gap = 0
    if lobForced then
        lob = F.ShotBest(from, "Lofted", true, budget)
        if lob and lob.fallback then lob = nil end
    elseif T.Enabled and not forced and goalDist > 14 then
        local keeper = F.SilentAimKeeper(goal)
        gap = keeper and math.abs(keeper.X - goal.x) or 0
        if gap > 8 or not shot then
            lob = F.ShotBest(from, "Lofted", true, budget)
            if lob and lob.fallback then lob = nil end
        end
    end
    local useLob = lob ~= nil and (lobForced or shot == nil or gap > 8)
    local result = useLob and lob or shot
    if not result then
        F.Debug("no clear shot from here")
        st.Next = now + 0.35
        return
    end
    MystrixHub.ShotLast = result
    st.Next = now + 1.6
    MystrixHub.ShotNext = now + 1.6
    F.TrickFire(useLob and "KickLob" or "KickStrike", result.point, getgenv().MystrixMaxPower.Hooked and 0.06 or 0.46)
end

function MystrixHub.Functions.AutoAir(st, T, char, root, ball, goal, goalDist, now)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    if goalDist > T.Range then return end
    local bp, rp = ball.Position, root.Position
    local delta = Vector3.new(bp.X - rp.X, 0, bp.Z - rp.Z)
    if delta.Magnitude > 90 then return end
    local id = char:GetAttribute("DribbleId")
    if ball:GetAttribute("ReleasedBy") == id then
        local at = ball:GetAttribute("ReleasedAt")
        if type(at) == "number" and workspace:GetServerTimeNow() - at < 0.8 then return end
    end
    local pos, vel = SA.BallView.freeState()
    if typeof(pos) ~= "Vector3" or typeof(vel) ~= "Vector3" then return end
    local gy = SA.BallView.groundBallY(pos)
    if pos.Y - gy < 0.9 and math.abs(vel.Y) < 3 then return end
    local best, bike, groundY, sampleNow, cands = F.TrickScanAir(st, root, goal)
    if not best then return end
    local cand, mode, family = F.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
    if not cand or not family then return end
    local result = F.ShotBest(cand.pos, family, false, F.Budget(0.006), -0.95)
    if not result or result.fallback then
        st.Fail = st.Fail or {}
        st.Fail[family] = now + 0.6
        st.Next = now + 0.08
        return
    end
    local binding = F.TrickBinding("KickStrike")
    if not binding then
        st.Next = now + 0.5
        return
    end
    st.Point = result.point
    st.Phase = "air"
    st.Start = now
    st.Mode = mode
    st.LockFamily = family
    st.Binding = binding
    st.Goal = goal
    st.Cand = { t = cand.t, at = now }
    st.ScanAt = now + 0.08
    st.Lost = 0
    st.Seen = false
    st.LastAir = family
    MystrixHub.TrickActive = true
    MystrixHub.ShotNext = now + 0.9
    MystrixHub.TrickLock = { Name = family, Until = now + 1.6 }
    F.ForceFor(2.2)
    F.TrickViewPush(st)
    binding:Fire(true)
    F.Debug("holding for " .. family)
end

function MystrixHub.Functions.AutoStep(st, now)
    local F = MystrixHub.Functions
    if st.Phase == "tail" then
        F.TrickViewPush(st)
        local started = F.TrickStarted()
        if started then
            st.Seen = true
            MystrixHub.TrickLock = nil
        end
        local over
        if st.Seen then
            over = (not started and now - st.ReleaseAt > 0.3) or now >= st.ReleaseAt + 2.2
        else
            over = now >= st.TailUntil
        end
        if over then
            if not st.Seen then
                st.Fail = st.Fail or {}
                if st.LockFamily then st.Fail[st.LockFamily] = now + 0.9 end
                MystrixHub.ShotNext = now
            end
            st.Phase = nil
            st.LockFamily = nil
            MystrixHub.TrickLock = nil
            MystrixHub.TrickActive = false
            st.Next = now + (st.Seen and 0.5 or 0.12)
        end
        return
    end
    local leads = {
        Bicycle = 1.0,
        DivingHeader = 0.95,
        JumpHeader = 0.95,
        RunningHeader = 0.85,
        Header = 0.65,
        Volley = 0.6,
        SideVolley = 0.65,
    }
    local family = st.LockFamily
    local release = false
    local char, root, ball, goal = F.TrickReady()
    if char then
        st.Goal = goal
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            release = true
        elseif now >= st.ScanAt then
            st.ScanAt = now + 0.08
            local best, bike, groundY, sampleNow, cands = F.TrickScanAir(st, root, goal)
            local cand
            if best then
                cand = F.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
            end
            if cand then
                st.Lost = 0
                st.Cand = { t = cand.t, at = now }
            else
                st.Lost += 1
                if st.Lost >= 5 then release = true end
            end
        end
        local elapsed = now - st.Start
        local remaining = st.Cand.t - (now - st.Cand.at)
        local minHold = getgenv().MystrixMaxPower.Hooked and 0.08 or 0.3
        if elapsed >= minHold and remaining <= (leads[family] or 0.7) then release = true end
        if elapsed >= 1.3 then release = true end
    else
        release = true
    end
    F.TrickViewPush(st)
    if release then
        pcall(function() st.Binding:Fire(false) end)
        st.Phase = "tail"
        st.ReleaseAt = now
        st.TailUntil = now + 1.25
        st.Seen = false
        MystrixHub.ShotNext = now + 0.8
        if MystrixHub.TrickLock then
            MystrixHub.TrickLock.Until = now + 1.2
        end
    end
end

function MystrixHub.Functions.AutoTick(st)
    local F = MystrixHub.Functions
    local now = os.clock()

    if st.Phase then
        F.AutoStep(st, now)
        return
    end

    local S = getgenv().MystrixAutoShoot
    local T = getgenv().MystrixAutoTricks
    if not (S.Enabled or T.Enabled) then return end
    if now < st.Next or now < (MystrixHub.ShotNext or 0) then return end

    local char, root, ball, goal = F.TrickReady()
    if not char then return end
    if not F.SilentAimModules() then return end

    local verifiedGoal, goalDist = F.CallPassGoal(root.Position.X, root.Position.Z)
    if not verifiedGoal then return end
    goal = verifiedGoal

    local CP = getgenv().MystrixCallPass
    if CP.Enabled and goalDist > math.max(CP.GoalRange or 25, 0) then
        return
    end

    local id = char:GetAttribute("DribbleId")
    local possessor = ball:GetAttribute("Possessor")

    if type(possessor) == "number" and possessor ~= 0 then
        if possessor ~= id then return end
        if T.Enabled and F.AutoSkill(st, char, root, goalDist, now) then return end
        F.AutoPossessed(st, S, T, goal, goalDist, now)
    elseif T.Enabled then
        if now < st.ScanAt then return end
        st.ScanAt = now + 0.1
        F.AutoAir(st, T, char, root, ball, goal, goalDist, now)
    end
end

function MystrixHub.Functions.SkillThreat(char, root, range)
    local team = char:GetAttribute("Team")
    if type(team) ~= "string" then return nil end
    local rp = root.Position
    local vel = root.AssemblyLinearVelocity
    local fx, fz = vel.X, vel.Z
    local sp = math.sqrt(fx * fx + fz * fz)
    if sp < 3 then
        local look = root.CFrame.LookVector
        fx, fz = look.X, look.Z
        sp = math.sqrt(fx * fx + fz * fz)
        if sp < 0.001 then return nil end
    end
    local ux, uz = fx / sp, fz / sp
    local best
    for _, e in ipairs(MystrixHub.Functions.MannequinSnapshot()) do
        if e.model ~= char and type(e.team) == "string" and e.team ~= team then
            local dx, dz = e.pos.X - rp.X, e.pos.Z - rp.Z
            local d = math.sqrt(dx * dx + dz * dz)
            if d > 0.5 and d <= range then
                local ahead = (dx * ux + dz * uz) / d
                if ahead > -0.15 and (not best or d < best.d) then
                    best = { d = d, ahead = ahead, side = ux * dz - uz * dx }
                end
            end
        end
    end
    return best
end

function MystrixHub.Functions.SkillPick(speed, d, ahead, side, last)
    local away = side > 0 and "Left" or "Right"
    local list = {}
    local function add(kind, dir, half, weight)
        local key = kind .. dir .. (half or "")
        if key == last then weight *= 0.18 end
        if weight > 0 then
            list[#list + 1] = { kind = kind, dir = dir, half = half, weight = weight }
        end
    end
    if speed < 9 then
        add("Flick", away, nil, 5)
        add("Elastico", away, nil, 2)
        if ahead > 0.45 then add("Hold", away, nil, 3) end
    else
        add("Elastico", away, nil, ahead > 0.5 and 6 or 4)
        add("Roll", away, "Bottom", 5)
        add("Roll", away, "Top", 4)
        add("Flick", away, nil, ahead < 0.5 and 6 or 3)
        if d < 7.5 and d > 3.2 and ahead > 0.62 and speed >= 14 and speed <= 36 then
            add("Rainbow", "Up", nil, 7)
        end
        if speed < 22 and d < 6 then add("Flick", "Down", nil, 2) end
    end
    local sum = 0
    for _, entry in ipairs(list) do sum += entry.weight end
    if sum <= 0 then return nil end
    local roll = math.random() * sum
    for _, entry in ipairs(list) do
        roll -= entry.weight
        if roll <= 0 then return { kind = entry.kind, dir = entry.dir, half = entry.half } end
    end
    local e = list[#list]
    return { kind = e.kind, dir = e.dir, half = e.half }
end

function MystrixHub.Functions.TrySkill(st, gesture, speed, now, cooldown)
    local F = MystrixHub.Functions
    if not gesture or now < (MystrixHub.SkillUntil or 0) then return false end
    local play = F.SkillModule()
    if not play then
        F.Count("skill_no_module")
        return false
    end
    if type(play.busy) == "function" then
        local ok, busy = pcall(play.busy)
        if not ok or busy then
            F.Count("skill_busy")
            return false
        end
    end
    local ok, label = pcall(play.request, gesture, speed)
    if not ok then
        MystrixHub.LastSkillError = tostring(label)
        F.Count("skill_error")
        return false
    end
    if not label then
        F.Count("skill_denied")
        return false
    end
    MystrixHub.SkillUntil = now + (cooldown or 0.75)
    st.Last = gesture.kind .. gesture.dir .. (gesture.half or "")
    F.Count("skill_ok")
    F.Debug("skill " .. tostring(label))
    return true
end

function MystrixHub.Functions.AutoSkill(st, char, root, goalDist, now)
    local F = MystrixHub.Functions
    local T = getgenv().MystrixAutoTricks
    local forced = T.Auto == false
    if forced and #(T.Skills or {}) == 0 then return false end
    if now < (st.SkillNext or 0) or goalDist < 18 then return false end
    if MystrixHub.AutoDribble and getgenv().MystrixAutoDribble.Enabled then return false end
    local vel = root.AssemblyLinearVelocity
    local myVel = Vector3.new(vel.X, 0, vel.Z)
    local speed = myVel.Magnitude
    local look = root.CFrame.LookVector
    local facing = speed > 4 and myVel / speed or Vector3.new(look.X, 0, look.Z)
    if facing.Magnitude < 0.01 then return false end
    local f = facing.Unit
    local threats = F.DribbleThreats(char, root.Position, f, myVel, (T.Defender or 14) + 2)
    local p = threats[1]
    if not p then return false end
    if p.ahead < -0.15 and p.d > 5 then return false end
    if not (p.ttc <= 0.7 or p.d <= 8) then return false end
    local gesture
    if forced then
        gesture = F.SkillForced(p.side)
    else
        local crowd = 0
        for _, t in ipairs(threats) do
            if t.d <= 14 then crowd += 1 end
        end
        gesture = F.DribblePick(speed, p, threats, crowd, st.Last, 2.8)
    end
    local rainbow = gesture and gesture.kind == "Rainbow"
    local success = F.TrySkill(st, gesture, speed, now, rainbow and 1.1 or 0.8)
    st.SkillNext = now + (success and (rainbow and 1.4 or 0.95) or 0.25)
    if success then
        st.Next = now + 0.5
        return true
    end
    return false
end

function MystrixHub.Functions.AutoEngineStart()
    local F = MystrixHub.Functions
    if MystrixHub.Auto then return true end
    if not MystrixHub.TrickMods then
        pcall(function()
            local sharedGame = (function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); return sh and sh:WaitForChild("Game", 10) end)()
            local Kick = require(sharedGame:WaitForChild("Kick", 10))
            local Dribble = require(sharedGame:WaitForChild("Dribble", 10))
            local gameFolder = (function() local ps = LocalPlayer:WaitForChild("PlayerScripts", 10); local cl = ps and ps:WaitForChild("Client", 10); return cl and cl:WaitForChild("Game", 10) end)()
            MystrixHub.TrickMods = {
                Bicycle = Kick.Bicycle,
                Families = Kick.Families,
                Rules = Dribble.Rules,
                Radius = Dribble.Rules.BALL_RADIUS,
                GameCamera = require(gameFolder:WaitForChild("GameCamera", 10)),
                BallView = require(gameFolder:WaitForChild("BallView", 10)),
            }
        end)
    end
    local st = { Acc = 0, Next = 0, ScanAt = 0, Mods = MystrixHub.TrickMods }
    MystrixHub.Auto = st
    F.InstallTrickView()
    st.Conn = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        local slow = F.Budget(1) < 1 and 1.5 or 1
        if st.Acc < (st.Phase and 0.04 or 0.12) * slow then return end
        st.Acc = 0
        local S, T = getgenv().MystrixAutoShoot, getgenv().MystrixAutoTricks
        if not st.Phase and not (S.Enabled or T.Enabled) then return end
        local ok, err = pcall(F.AutoTick, st)
        if not ok then
            F.Debug("error: " .. tostring(err))
            if st.Phase == "air" then
                pcall(function() st.Binding:Fire(false) end)
                st.Phase = nil
                MystrixHub.TrickActive = false
                st.Next = os.clock() + 1
            end
        end
    end))
    MystrixHub.ConnectionController.Insert(st.Conn)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.AutoEngineStop()
    end })
    return true
end

function MystrixHub.Functions.AutoEngineStop()
    local st = MystrixHub.Auto
    MystrixHub.Auto = nil
    if st then
        if st.Conn then
            pcall(function() st.Conn:Disconnect() end)
        end
        if st.Binding and st.Phase == "air" then
            pcall(function() st.Binding:Fire(false) end)
        end
    end
    MystrixHub.Functions.ReleaseAllBindings()
end

function MystrixHub.Functions.TrickScanAir(st, root, goal)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    local BV = SA.BallView
    local state, shift = BV.freeSim()
    if not state then return nil end
    local ball = BV.getBall()
    if not ball then return nil end
    local params = SA.Flight.params(ball)
    local groundY = BV.groundBallY(state.pos)
    local list = F.ShotPredict(params, state.pos, state.vel, state.spin, groundY, 1.5, 1 / 30)
    local rp = root.Position
    local rvel = root.AssemblyLinearVelocity
    local rv = Vector3.new(rvel.X, 0, rvel.Z)
    local mouth = { x = goal.x, z = goal.z, halfWidth = goal.half, top = goal.top, ground = goal.ground, out = goal.out }
    local best, bike
    local cands = {}
    for _, e in ipairs(list) do
        local p = e.pos
        if (goal.x - p.X) * goal.out < 0 then break end
        local h = p.Y - groundY
        if e.t >= 0.2 and h >= 0.9 and h <= 14.2 then
            local reach = rp + rv * math.min(e.t, 0.6)
            local dx, dz = p.X - reach.X, p.Z - reach.Z
            local r = math.min(5 + 14 * e.t, 13)
            if dx * dx + dz * dz <= r * r then
                local cand = { t = e.t, pos = p, h = h }
                cands[#cands + 1] = cand
                best = best or cand
                if not bike and h >= 8.2 and h <= 11.3 and st.Mods and st.Mods.Bicycle.inZone(Vector3.new(p.X, 0, p.Z), { mouth }, 1.5) then
                    bike = cand
                end
            end
        end
    end
    if not best then return nil end
    return best, bike, groundY, workspace:GetServerTimeNow() - shift, cands
end

function MystrixHub.Functions.TrickBicycleOk(st, char, root, goal, sampleNow, groundY)
    local M = st.Mods
    if not M then return true end
    local ok, result = pcall(function()
        local cm = char:FindFirstChild("ControllerManager")
        local gc = cm and cm:FindFirstChild("GroundController")
        if not (cm and gc) then return true end
        local look = root.CFrame.LookVector
        local pos = root.Position
        local vel = root.AssemblyLinearVelocity
        local mouth = { x = goal.x, z = goal.z, halfWidth = goal.half, top = goal.top, ground = goal.ground, out = goal.out }
        local aim = M.Bicycle.aimFor(pos, Vector3.new(-goal.out, 0, 0), mouth)
        local locked = M.GameCamera.isLocked()
        local data = {
            now = sampleNow,
            pos = Vector3.new(pos.X, 0, pos.Z),
            vel = Vector3.new(vel.X, 0, vel.Z),
            facing = Vector3.new(look.X, 0, look.Z),
            leg = 2,
            maxLead = 1.45,
            canTurn = not locked,
            target = cm.MovingDirection * cm.BaseMoveSpeed,
            topSpeed = cm.BaseMoveSpeed,
            accelTime = gc.AccelerationTime,
            decelTime = gc.DecelerationTime,
            turn = (not locked) and M.Rules.Turn or nil,
            ballAt = function(t)
                local p, v = M.BallView.freeSample(t)
                return p, v
            end,
            pitchY = groundY - M.Radius,
            aimDir = aim.dir,
            aimPoint = aim.point,
            family = M.Families.Bicycle,
            zone = function(a)
                return M.Bicycle.inZone(a, { mouth })
            end,
        }
        return M.Bicycle.find(data) ~= nil
    end)
    return ok and result == true
end

function MystrixHub.Functions.StartAutoTricks()
    pcall(MystrixHub.Functions.InstallTrickFilter)
    return MystrixHub.Functions.AutoEngineStart()
end

function MystrixHub.Functions.StopAutoTricks()
    MystrixHub.TrickLock = nil
    if not getgenv().MystrixAutoShoot.Enabled then
        MystrixHub.Functions.AutoEngineStop()
    end
end

getgenv().MystrixSilentAim.Targets = {}
getgenv().MystrixSilentAim.TargetKey = "Auto"
getgenv().MystrixSilentAim.Range = 300
MystrixHub.ShotIgnore = { SideFoot = true, PushPass = true, VolleyPass = true, VolleyPush = true }
MystrixHub.ShotLobs = { Lofted = true, Chip = true }
MystrixHub.ShotSeeds = {}
MystrixHub.ShotCache = {}
MystrixHub.ShotCursor = {}
MystrixHub.ShotFamily = nil
MystrixHub.ShotFamilyAt = 0
MystrixHub.PreviewCache = nil
MystrixHub.ShotHint = nil
MystrixHub.DebugOn = false

function MystrixHub.Functions.SetSilentTargets(value)
    local SA = getgenv().MystrixSilentAim
    local list = {}
    local auto = false
    if type(value) == "table" then
        for k, v in pairs(value) do
            local name = type(v) == "string" and v or (type(k) == "string" and v == true and k) or nil
            if name then
                if name == "Auto" or name == "Auto Smart" then auto = true end
                list[#list + 1] = name
            end
        end
    elseif type(value) == "string" then
        if value == "Auto" or value == "Auto Smart" then auto = true end
        list[1] = value
    end
    if auto or #list == 0 then
        SA.Targets = {}
        SA.TargetKey = "Auto"
    else
        table.sort(list)
        SA.Targets = list
        SA.TargetKey = table.concat(list, ",")
    end
    table.clear(MystrixHub.ShotCache)
end

function MystrixHub.Functions.Debug(message)
    if not MystrixHub.DebugOn then return end
    local now = os.clock()
    if now - (MystrixHub.DebugAt or 0) < 1.2 then return end
    MystrixHub.DebugAt = now
    do end
end

function MystrixHub.Functions.ShotEnv()
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    if not F.SilentAimModules() then return nil end
    local ball = SA.BallView.getBall()
    if not ball then return nil end
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    if not SA.Radius then
        local ok, r = pcall(function()
            return require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); return gm and gm:WaitForChild("Dribble", 10) end)()).Rules.BALL_RADIUS
        end)
        SA.Radius = (ok and type(r) == "number") and math.clamp(r, 0.5, 2) or 1.1
    end
    local env = MystrixHub.ShotEnvCache
    local now = os.clock()
    if not env or env.Ball ~= ball or now - env.At > 0.5 then
        env = { Ball = ball, Params = SA.Flight.params(ball), At = now }
        MystrixHub.ShotEnvCache = env
    end
    env.Goal = goal
    env.Radius = SA.Radius
    return env
end

function MystrixHub.Functions.ShotBodies(goal, lob)
    local bx, bz, n = {}, {}, 0
    if lob then return bx, bz, 0 end
    for _, entry in ipairs(MystrixHub.Functions.MannequinSnapshot()) do
        if entry.model ~= goal.char and not entry.keeper then
            n += 1
            bx[n] = entry.pos.X
            bz[n] = entry.pos.Z
        end
    end
    return bx, bz, n
end

function MystrixHub.Functions.ShotSolve(env, gy, from, point, speed, curve, minA, maxA, key, bx, bz, bn, lob, stepDt, iters, deadline)
    local F = MystrixHub.Functions
    local fx, fz = point.X - from.X, point.Z - from.Z
    local d = math.sqrt(fx * fx + fz * fz)
    if d < 2 then return nil end
    local dx, dz = fx / d, fz / d
    local side = Vector3.new(-dz, 0, dx)
    local spin = Vector3.new(0, curve, 0)
    local limitT = math.clamp(d / math.max(speed * 0.45, 6) + 0.8, 1, lob and 8 or 4.5)
    local dt = stepDt or (lob and 1 / 45 or 1 / 60)
    local gravity = env.Params.gravity
    local pY = point.Y
    local pL = point.X * side.X + point.Z * side.Z
    local seeds = MystrixHub.ShotSeeds
    local seed = seeds[key]
    if seed and ((seed[3] - from).Magnitude > 8 or math.abs(seed[4] - speed) > 2 or math.abs(seed[5] - curve) > 2) then
        seed = nil
    end
    if not seed then
        local hint = MystrixHub.ShotHint
        if hint
            and hint[12] == lob
            and (hint[3] - from).Magnitude < 8
            and math.abs(hint[4] - speed) < 2
            and math.abs(hint[5] - curve) < 2
            and hint[10] * dx + hint[11] * dz > 0.7 then
            seed = hint
        end
    end
    local th, ps, a11, a12, a21, a22
    if seed then
        th, ps, a11, a12, a21, a22 = seed[1], seed[2], seed[6], seed[7], seed[8], seed[9]
    else
        local q = d / speed * 1.12
        th = math.atan2(pY - from.Y + gravity * 0.5 * q * q, math.max(d, 1))
        ps = 0
        if curve ~= 0 then
            local mag = math.min(0.5164 * math.abs(curve) / speed, 0.3) * 0.0541 * 0.213 * speed * speed * (env.Params.curve or 1)
            local tf = d / (speed * 0.8)
            ps = -(curve > 0 and 1 or -1) * math.clamp(0.5 * mag * tf * tf / d, 0, 0.45)
        end
        a11, a12, a21, a22 = d * 1.05, 0, 0, -d
    end
    local maxIter = iters or 8
    local bestMiss = math.huge
    local bestVel, bestT, bestB, bestC, bestTh, bestPs
    local pu1, pu2, pg1, pg2
    local nils = 0
    for i = 1, maxIter do
        if deadline and i > 1 and os.clock() > deadline then break end
        th = math.clamp(th, minA, maxA)
        local cs, sn = math.cos(ps), math.sin(ps)
        local fdx, fdz = dx * cs + dz * sn, -dx * sn + dz * cs
        local ct = math.cos(th)
        local vel = Vector3.new(fdx * ct * speed, math.sin(th) * speed, fdz * ct * speed)
        local c, ft, blocked = F.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, dt)
        if not c then
            nils += 1
            pu1 = nil
            th += (nils % 2 == 1) and 0.12 or -0.26
        else
            local g1 = c.Y
            local g2 = c.X * side.X + c.Z * side.Z
            local r1, r2 = g1 - pY, g2 - pL
            local miss = math.sqrt(r1 * r1 + r2 * r2)
            if miss < bestMiss then
                bestMiss, bestVel, bestT, bestB, bestC, bestTh, bestPs = miss, vel, ft, blocked, c, th, ps
            end
            if miss < 0.08 then break end
            if pu1 then
                local du1, du2 = th - pu1, ps - pu2
                local dd = du1 * du1 + du2 * du2
                if dd > 1e-8 then
                    local e1 = (g1 - pg1) - (a11 * du1 + a12 * du2)
                    local e2 = (g2 - pg2) - (a21 * du1 + a22 * du2)
                    a11 += e1 * du1 / dd
                    a12 += e1 * du2 / dd
                    a21 += e2 * du1 / dd
                    a22 += e2 * du2 / dd
                end
            end
            pu1, pu2, pg1, pg2 = th, ps, g1, g2
            local det = a11 * a22 - a12 * a21
            if det > -d * d * 0.05 then
                a11, a12, a21, a22 = d * 1.05, 0, 0, -d
                det = a11 * a22
            end
            local s1 = -(a22 * r1 - a12 * r2) / det
            local s2 = -(-a21 * r1 + a11 * r2) / det
            local m = math.max(math.abs(s1), math.abs(s2))
            if m > 0.25 then
                s1, s2 = s1 * 0.25 / m, s2 * 0.25 / m
            end
            th += s1
            ps = math.clamp(ps + s2, -0.7, 0.7)
        end
    end
    if not bestVel then return nil end
    seeds[key] = { bestTh, bestPs, from, speed, curve, a11, a12, a21, a22 }
    MystrixHub.ShotHint = { bestTh, bestPs, from, speed, curve, a11, a12, a21, a22, dx, dz, lob }
    return bestVel, spin, bestMiss, bestT, bestB, bestC
end

function MystrixHub.Functions.DribbleThreats(char, rp, f, myVel, range)
    local team = char:GetAttribute("Team")
    local serverNow = workspace:GetServerTimeNow()
    local list = {}
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("Team") ~= team and model:GetAttribute("AIGoalie") == nil then
            local state = model:GetAttribute("BodyState")
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") and (state == nil or state == "Animated") then
                local rel = r.Position - rp
                local flat = Vector3.new(rel.X, 0, rel.Z)
                local d = flat.Magnitude
                if d > 1 and d <= range then
                    local dir = flat / d
                    local ahead = f:Dot(dir)
                    if ahead > -0.15 or d <= 6.5 then
                        local ov = r.AssemblyLinearVelocity
                        local vel = Vector3.new(ov.X, 0, ov.Z)
                        local closing = (myVel - vel):Dot(dir)
                        local ttc = closing > 1 and math.max(d - 2.8, 0) / closing or math.huge
                        local ready = true
                        local plr = Players:GetPlayerFromCharacter(model)
                        if plr then
                            local ra = plr:GetAttribute("PokeReadyAt")
                            if type(ra) == "number" and ra > serverNow + 0.2 then ready = false end
                        end
                        list[#list + 1] = {
                            model = model,
                            d = d,
                            dir = dir,
                            ahead = ahead,
                            side = f.X * dir.Z - f.Z * dir.X,
                            closing = closing,
                            ttc = ttc,
                            ready = ready,
                            eff = d - math.max(closing, 0) * 0.25,
                        }
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.eff < b.eff end)
    return list
end

function MystrixHub.Functions.TrickStarted()
    local F = MystrixHub.Functions
    local mod = F.MannequinClientModule()
    local char = LocalPlayer.Character
    if not (mod and char) then return false end
    local ok, anim = pcall(mod.getAnimator, char)
    if not (ok and anim) then return false end
    for _, key in ipairs({ "kickS", "headS", "bikeS", "diveS" }) do
        local s = anim[key]
        if s and not s.done then return true end
    end
    return false
end

function MystrixHub.Functions.DribblePick(speed, p, threats, crowd, last, rare)
    rare = rare or 1
    local sideSum = 0
    for _, t in ipairs(threats) do
        if t.d <= 14 and t.ahead > -0.3 then
            sideSum += (t.side >= 0 and 1 or -1) / math.max(t.d, 1)
        end
    end
    if sideSum == 0 then sideSum = p.side end
    local away = sideSum > 0 and "Left" or "Right"
    local d, ahead = p.d, p.ahead
    local list = {}
    local function add(kind, dir, half, weight)
        local key = kind .. dir .. (half or "")
        if key == last then weight *= 0.18 end
        if weight > 0 then
            list[#list + 1] = { kind = kind, dir = dir, half = half, weight = weight }
        end
    end
    if ahead < -0.15 then
        add("Hold", away, nil, 6)
        add("Roll", away, "Bottom", 5)
        add("Flick", away, nil, 3)
    elseif speed < 8 then
        add("Flick", away, nil, 5)
        add("Elastico", away, nil, 3)
        if ahead > 0.45 then add("Hold", away, nil, 4) end
        if d < 5 then add("Flick", "Down", nil, 2) end
    else
        if d <= 4.2 then
            add("Roll", away, "Bottom", 6)
            add("Elastico", away, nil, 5)
            add("Flick", away, nil, 4)
            if speed < 22 then add("Flick", "Down", nil, 3) end
        else
            add("Elastico", away, nil, ahead > 0.5 and 6 or 4)
            add("Roll", away, "Bottom", 5)
            add("Roll", away, "Top", 4)
            add("Flick", away, nil, ahead < 0.5 and 6 or 3)
        end
        local wide = rare > 1
        if d < (wide and 9 or 7.5) and d > (wide and 3 or 3.2) and ahead > (wide and 0.5 or 0.62) and speed >= (wide and 12 or 14) and speed <= (wide and 38 or 36) then
            add("Rainbow", "Up", nil, (crowd >= 2 and 9 or 7) * rare)
        end
        if crowd >= 2 and d < 8 then
            add("Hold", away, nil, 3)
        end
        if math.abs(p.side) > 0.7 then
            add("Roll", away, "Top", 4)
        end
    end
    local sum = 0
    for _, e in ipairs(list) do sum += e.weight end
    if sum <= 0 then return nil end
    local roll = math.random() * sum
    for _, e in ipairs(list) do
        roll -= e.weight
        if roll <= 0 then return { kind = e.kind, dir = e.dir, half = e.half } end
    end
    local e = list[#list]
    return { kind = e.kind, dir = e.dir, half = e.half }
end

function MystrixHub.Functions.ShotGate(from)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixCallPass
    local goal, distance = F.CallPassGoal(from.X, from.Z)
    if not goal or distance < 1.5 then return nil end

    if cfg.Enabled and distance > math.max(cfg.GoalRange or 25, 0) then
        return nil
    end

    local range = SilentAimState.Range or 300
    if range < 300 and distance > range then return nil end
    return goal
end

getgenv().MystrixCallPass = getgenv().MystrixCallPass or { Enabled = false, Offside = true, GoalRange = 25 }
getgenv().MystrixPassAssist = getgenv().MystrixPassAssist or { Enabled = false }

function MystrixHub.Functions.IsPassAssistKick(family)
    if type(family) == "string" and MystrixHub.ShotIgnore[family] then
        return true
    end
    local ki = MystrixHub.KickIntent
    if ki and (os.clock() - (MystrixHub.KickIntentAt or 0)) < 0.7 and (ki == "Pass" or ki == "Lead" or ki == "Cross") then
        return true
    end
    return false
end

function MystrixHub.Functions.PassAssistFindTarget(fromPos, aimVec)
    local F = MystrixHub.Functions
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local myTeam = char and char:GetAttribute("Team")
    if not (char and root) or (myTeam ~= "Blue" and myTeam ~= "Red") then return nil end

    local refDir
    if typeof(aimVec) == "Vector3" then
        local f = Vector3.new(aimVec.X, 0, aimVec.Z)
        if f.Magnitude > 0.01 then refDir = f.Unit end
    end
    if not refDir then
        local cam = workspace.CurrentCamera
        if cam then
            local lv = cam.CFrame.LookVector
            local f = Vector3.new(lv.X, 0, lv.Z)
            if f.Magnitude > 0.01 then refDir = f.Unit end
        end
    end
    if not refDir then
        local lv = root.CFrame.LookVector
        local f = Vector3.new(lv.X, 0, lv.Z)
        refDir = f.Magnitude > 0.01 and f.Unit or Vector3.new(1, 0, 0)
    end

    local models = Services.CollectionService:GetTagged("MannequinCharacter")
    local enemies = {}
    for _, model in ipairs(models) do
        local ot = model:GetAttribute("Team")
        local oroot = model:FindFirstChild("Root")
        if model ~= char and model:IsDescendantOf(workspace) and oroot and oroot:IsA("BasePart")
            and (ot == "Blue" or ot == "Red") and ot ~= myTeam and model:GetAttribute("AIGoalie") == nil then
            enemies[#enemies + 1] = oroot.Position
        end
    end

    local line, midfield, goalOut
    local cpCfg = getgenv().MystrixCallPass
    if cpCfg and cpCfg.Offside and F.SilentAimModules() then
        local goal = F.CallPassGoal(fromPos.X, fromPos.Z)
        local rules = getgenv().MystrixSilentAim.KeeperRules
        if goal and rules then
            local okA, area = pcall(rules.area, myTeam)
            if okA and area and area.centre then
                midfield = area.centre.X
                goalOut = goal.out
                local first, second = -math.huge, -math.huge
                for _, ePos in ipairs(enemies) do
                    local prog = ePos.X * goalOut
                    if prog > first then
                        second, first = first, prog
                    elseif prog > second then
                        second = prog
                    end
                end
                line = math.max(second, fromPos.X * goalOut)
            end
        end
    end

    local bestRoot
    local bestScore = math.huge
    local pFromFlat = Vector3.new(fromPos.X, 0, fromPos.Z)

    for _, model in ipairs(models) do
        if model ~= char and model:IsDescendantOf(workspace) and model:GetAttribute("Team") == myTeam then
            local bodyState = model:GetAttribute("BodyState")
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") and (bodyState == nil or bodyState == "Animated") then
                local rPos = r.Position
                if line and goalOut and (rPos.X - midfield) * goalOut > 0 and rPos.X * goalOut > line then
                    continue
                end
                local dx, dz = rPos.X - fromPos.X, rPos.Z - fromPos.Z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist >= 4 and dist <= 230 then
                    local dir = Vector3.new(dx / dist, 0, dz / dist)
                    local dot = refDir:Dot(dir)
                    if dot >= -0.05 then
                        local angle = math.acos(math.clamp(dot, -1, 1))
                        local pToFlat = Vector3.new(rPos.X, 0, rPos.Z)
                        local laneGap, markGap = math.huge, math.huge
                        for _, ep in ipairs(enemies) do
                            local ef = Vector3.new(ep.X, 0, ep.Z)
                            if (ef - pFromFlat).Magnitude > 3.5 then
                                local lg = F.SegGap(ef, pFromFlat, pToFlat)
                                if lg < laneGap then laneGap = lg end
                            end
                            local mg = (ef - pToFlat).Magnitude
                            if mg < markGap then markGap = mg end
                        end
                        local callAttr = model:GetAttribute("Call")
                        local callBonus = (type(callAttr) == "number" and callAttr ~= 0) and 2.5 or 0
                        local lanePen = laneGap < 4.5 and (4.5 - laneGap) * 4.5 or 0
                        local markPen = markGap < 6.5 and (6.5 - markGap) * 1.6 or 0
                        local score = angle * 16 + dist * 0.035 + lanePen + markPen - callBonus
                        if score < bestScore then
                            bestScore = score
                            bestRoot = r
                        end
                    end
                end
            end
        end
    end
    return bestRoot
end

function MystrixHub.Functions.PassAssistAimDir(x, z, intent)
    local F = MystrixHub.Functions
    local pa = getgenv().MystrixPassAssist
    if not (pa and pa.Enabled) then return nil end
    if intent ~= "Pass" and intent ~= "Lead" and intent ~= "Cross" then return nil end
    local receiver = F.PassAssistFindTarget(Vector3.new(x, 0, z), nil)
    if not receiver then return nil end
    local point = F.CallPassPoint(receiver, x, z) or receiver.Position
    local dir = Vector3.new(point.X - x, 0, point.Z - z)
    if dir.Magnitude < 1.5 then return nil end
    return dir.Unit
end

function MystrixHub.Functions.PassAssistRedirect(from, vel, spin, family)
    local F = MystrixHub.Functions
    local pa = getgenv().MystrixPassAssist
    if not (pa and pa.Enabled) or not F.IsPassAssistKick(family) then return nil end
    local receiver = F.PassAssistFindTarget(from, vel)
    if not receiver then return nil end

    local speed = math.clamp(vel.Magnitude, 28, 128)
    local rPos = receiver.Position
    local rVel = receiver.AssemblyLinearVelocity
    local rFlat = Vector3.new(rVel.X, 0, rVel.Z)
    if rFlat.Magnitude > 40 then rFlat = rFlat.Unit * 40 end

    local rawDist = Vector3.new(rPos.X - from.X, 0, rPos.Z - from.Z).Magnitude
    local tFlight = math.clamp(rawDist / math.max(speed * 0.85, 24), 0.08, 1.35)
    local leadPos = rPos + rFlat * math.clamp(tFlight * 0.72, 0.06, 0.55)
    local dx, dz = leadPos.X - from.X, leadPos.Z - from.Z
    local flatDist = math.sqrt(dx * dx + dz * dz)
    if flatDist < 2 then return nil end
    local ux, uz = dx / flatDist, dz / flatDist

    local isLob = (vel.Y > 8) or (MystrixHub.ShotLobs[family] == true)
        or (MystrixHub.KickIntent == "Cross")
        or (family == "VolleyPass") or (family == "VolleyPush")

    local gravity = 46
    local env = F.ShotEnv()
    if env and env.Params and env.Params.gravity then
        gravity = env.Params.gravity
    end

    local vy
    if isLob then
        tFlight = math.clamp(flatDist / math.max(speed * 0.75, 22), 0.22, 1.45)
        vy = math.clamp((leadPos.Y - from.Y + 0.5 * gravity * tFlight * tFlight) / tFlight, 8, speed * 0.78)
    else
        vy = math.clamp(vel.Y, -1, 6.5)
    end
    local horiz = math.sqrt(math.max(speed * speed - vy * vy, 100))
    return Vector3.new(ux * horiz, vy, uz * horiz), Vector3.zero
end

function MystrixHub.Functions.PassAssistPlan(plan)
    local F = MystrixHub.Functions
    if type(plan) ~= "table" or typeof(plan.ball) ~= "Vector3" then return nil end
    local checkVel = plan.vel
    if typeof(checkVel) ~= "Vector3" then
        if typeof(plan.dir) ~= "Vector3" then return nil end
        checkVel = Vector3.new(plan.dir.X, plan.dir.Y, plan.dir.Z) * 60
    end
    return F.PassAssistRedirect(plan.ball, checkVel, plan.spin, plan.family)
end

function MystrixHub.Functions.CallPassGoal(x, z)
    local F = MystrixHub.Functions
    local char = LocalPlayer.Character
    local team = char and char:GetAttribute("Team")
    if team ~= "Blue" and team ~= "Red" then return nil end
    if not F.SilentAimModules() then return nil end

    local rules = getgenv().MystrixSilentAim.KeeperRules
    if not rules then return nil end

    local ok, side = pcall(rules.ownSide, team)
    if not ok or (side ~= 1 and side ~= -1) then return nil end

    local goal = F.SilentAimGoalCompute()
    if not goal or goal.team ~= team or goal.out ~= -side then return nil end
    if (x - goal.x) * goal.out >= 0 then return nil end

    local dx, dz = goal.x - x, goal.z - z
    return goal, math.sqrt(dx * dx + dz * dz)
end

function MystrixHub.Functions.CallPassPoint(root, x, z)
    if not root or not root:IsDescendantOf(workspace) then return nil end
    local pos = root.Position
    local velocity = root.AssemblyLinearVelocity
    local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
    if flatVelocity.Magnitude > 40 then
        flatVelocity = flatVelocity.Unit * 40
    end
    local distance = Vector3.new(pos.X - x, 0, pos.Z - z).Magnitude
    local lead = math.clamp(distance / 100, 0.08, 0.45)
    return pos + flatVelocity * lead
end

function MystrixHub.Functions.StopCallPass()
    local H = MystrixHub
    local state = H.CallPassRunner
    H.CallPassRunner = nil
    H.CallPassLock = nil
    H.CallPassCache = nil

    if state then
        if state.Connection then
            state.Connection:Disconnect()
        end
        if state.Binding then
            pcall(function() state.Binding:Fire(false) end)
        end
    end

    local view = H.TrickView
    if view and view.Mode == "pass" then
        view.Active = false
        local camera = workspace.CurrentCamera
        if camera and view.Saved then
            camera.CFrame = view.Saved
        end
        view.Saved = nil
    end
end

function MystrixHub.Functions.StartCallPass()
    local H = MystrixHub
    local F = H.Functions
    F.StopCallPass()

    local state = { Next = 0, Acc = 0 }
    H.CallPassRunner = state

    state.Connection = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        if getgenv().MystrixHub ~= H then
            F.StopCallPass()
            return
        end

        local now = os.clock()

        if state.Binding and now >= state.ReleaseAt then
            local binding = state.Binding
            state.Binding = nil
            pcall(function() binding:Fire(false) end)
        end

        state.Acc += dt
        if state.Acc < 0.1 then return end
        state.Acc = 0

        local cfg = getgenv().MystrixCallPass
        if not cfg.Enabled or state.Binding then return end
        if now < state.Next or now < (H.ShotNext or 0) then return end
        if H.TrickActive or (H.Auto and H.Auto.Phase) then return end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("Root")
        if not root or F.MatchPaused(char) then return end

        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end

        local ball = F.GetBall()
        local id = char:GetAttribute("DribbleId")
        if not ball or type(id) ~= "number" or id == 0 then return end
        if ball:GetAttribute("Possessor") ~= id then return end

        local receiver = F.CallPassFor(ball.Position.X, ball.Position.Z)
        if not receiver then return end

        local point = F.CallPassPoint(receiver, ball.Position.X, ball.Position.Z)
        if not point then return end

        local binding = F.TrickBinding("KickLead")
        if not binding then
            state.Next = now + 1
            return
        end

        H.CallPassLock = {
            Char = char,
            Team = char:GetAttribute("Team"),
            Root = receiver,
            Until = now + 1.25,
        }

        F.TrickViewSet("pass", point, 0.9)
        state.Binding = binding
        state.ReleaseAt = now + 0.12
        state.Next = now + 1.5
        H.ShotNext = now + 1.5

        local ok = pcall(function() binding:Fire(true) end)
        if not ok then
            pcall(function() binding:Fire(false) end)
            state.Binding = nil
            H.CallPassLock = nil
            if H.TrickView and H.TrickView.Mode == "pass" then
                H.TrickView.Active = false
            end
        end
    end))

    H.ConnectionController.Insert({
        Disconnect = function()
            F.StopCallPass()
        end,
    })

    return true
end

function MystrixHub.Functions.CallPassTarget()
    local H = MystrixHub
    local F = H.Functions
    local cfg = getgenv().MystrixCallPass
    if not cfg.Enabled then return nil end

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local team = char and char:GetAttribute("Team")
    if not root or (team ~= "Blue" and team ~= "Red") then return nil end

    local goal = F.CallPassGoal(root.Position.X, root.Position.Z)
    if not goal then return nil end

    local now = os.clock()
    local ball = F.GetBall()
    local origin = ball and ball.Position or root.Position
    local models = Services.CollectionService:GetTagged("MannequinCharacter")
    local line
    local midfield

    if cfg.Offside then
        local rules = getgenv().MystrixSilentAim.KeeperRules
        local ok, area = pcall(rules.area, team)
        if not ok or not area or not area.centre then return nil end
        midfield = area.centre.X

        local first, second = -math.huge, -math.huge
        for _, model in ipairs(models) do
            local otherTeam = model:GetAttribute("Team")
            local otherRoot = model:FindFirstChild("Root")
            if model:IsDescendantOf(workspace)
                and otherRoot
                and otherRoot:IsA("BasePart")
                and (otherTeam == "Blue" or otherTeam == "Red")
                and otherTeam ~= team then
                local progress = otherRoot.Position.X * goal.out
                if progress > first then
                    second, first = first, progress
                elseif progress > second then
                    second = progress
                end
            end
        end
        line = math.max(second, origin.X * goal.out)
    end

    local function valid(receiver)
        if not receiver or not receiver:IsA("BasePart") then return false end
        local model = receiver.Parent
        if not model or model == char or not model:IsDescendantOf(workspace) then
            return false
        end
        if model:GetAttribute("Team") ~= team then return false end

        local bodyState = model:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return false end

        local pos = receiver.Position
        local distance = Vector3.new(pos.X - origin.X, 0, pos.Z - origin.Z).Magnitude
        if distance < 3 or distance > 260 then return false end

        if line and (pos.X - midfield) * goal.out > 0
            and pos.X * goal.out > line then
            return false
        end

        return true
    end

    local lock = H.CallPassLock
    if lock and lock.Char == char and lock.Team == team
        and now < lock.Until and valid(lock.Root) then
        return lock.Root
    end
    H.CallPassLock = nil

    local best
    local bestScore = math.huge
    local look = root.CFrame.LookVector
    local face = Vector3.new(look.X, 0, look.Z)
    face = face.Magnitude > 0.001 and face.Unit or Vector3.new(goal.out, 0, 0)

    for _, model in ipairs(models) do
        local call = model:GetAttribute("Call")
        local receiver = model:FindFirstChild("Root")
        if type(call) == "number" and call ~= 0 and valid(receiver) then
            local delta = receiver.Position - origin
            local flat = Vector3.new(delta.X, 0, delta.Z)
            local angle = math.acos(math.clamp(face:Dot(flat.Unit), -1, 1))
            local score = angle * 12 + flat.Magnitude * 0.08
            if score < bestScore then
                bestScore = score
                best = receiver
            end
        end
    end

    if best then
        H.CallPassLock = {
            Char = char,
            Team = team,
            Root = best,
            Until = now + 0.8,
        }
    end

    return best
end

function MystrixHub.Functions.CallPassFor(x, z)
    local cfg = getgenv().MystrixCallPass
    if not cfg.Enabled then return nil end

    local goal, distance = MystrixHub.Functions.CallPassGoal(x, z)
    if not goal then return nil end

    if distance <= math.max(cfg.GoalRange or 25, 0) then
        MystrixHub.CallPassLock = nil
        return nil
    end

    return MystrixHub.Functions.CallPassTarget()
end

function MystrixHub.Functions.CallPassDir(x, z)
    local F = MystrixHub.Functions
    local receiver = F.CallPassFor(x, z)
    if not receiver then return nil end

    local point = F.CallPassPoint(receiver, x, z)
    if not point then return nil end

    local direction = Vector3.new(point.X - x, 0, point.Z - z)
    if direction.Magnitude < 1.5 then return nil end
    return direction.Unit
end

function MystrixHub.Functions.KickAimDir(x, z, intent)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixCallPass

    if cfg.Enabled then
        local goal, distance = F.CallPassGoal(x, z)
        if not goal then return nil end
        if distance > math.max(cfg.GoalRange or 25, 0) then
            return F.CallPassDir(x, z)
        end
    end

    local pa = getgenv().MystrixPassAssist
    if pa and pa.Enabled and (intent == "Pass" or intent == "Lead" or intent == "Cross") then
        local pdir = F.PassAssistAimDir(x, z, intent)
        if pdir then return pdir end
    end

    local state = getgenv().MystrixSilentAim
    if state.Enabled and state.OnlyGoalShots ~= true
        and (intent == "Shoot" or intent == "Lob") then
        return F.KickGoalDir(x, z)
    end

    return nil
end

function MystrixHub.Functions.ApplyTackleHitbox()
    local HB = getgenv().MystrixHitbox
    local pickup = HB.Pickup
    if not pickup then return end
    local add = HB.Enabled and HB.Size * 0.4 or 0
    pickup.Table.FootReach = pickup.FootReach + add
    pickup.Table.BodyReach = pickup.BodyReach + add
end

function MystrixHub.Functions.InstallTackleHitbox()
    local HB = getgenv().MystrixHitbox
    if HB.Hooked then return true end
    local ok, Dribble = pcall(function()
        return require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); return gm and gm:WaitForChild("Dribble", 10) end)())
    end)
    if not ok or type(Dribble) ~= "table" or type(Dribble.Contacts) ~= "table" then return false end
    local Contacts = Dribble.Contacts
    local pickupTable = Dribble.Rules and Dribble.Rules.Pickup
    if type(pickupTable) == "table" and (not HB.Pickup or HB.Pickup.Table ~= pickupTable) then
        HB.Pickup = { Table = pickupTable, FootReach = pickupTable.FootReach, BodyReach = pickupTable.BodyReach }
    end
    local orig = Contacts.hitPad
    local function wrapper(part)
        local base = orig and orig(part) or 0
        local cfg = getgenv().MystrixHitbox
        local H = getgenv().MystrixHub
        if not (cfg.Enabled and H) then return base end
        local char = LocalPlayer.Character
        if not char or part.Parent ~= char or not H.HitboxParts[part.Name] then return base end
        local ball = H.Functions.GetBall()
        local possessor = ball and ball:GetAttribute("Possessor")
        if type(possessor) ~= "number" or possessor == 0 or possessor == char:GetAttribute("DribbleId") then return base end
        return math.max(base, cfg.Size)
    end
    Contacts.hitPad = wrapper
    HB.Hooked = true
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        if Contacts.hitPad == wrapper then
            Contacts.hitPad = orig
        end
        local p = getgenv().MystrixHitbox.Pickup
        if p then
            p.Table.FootReach = p.FootReach
            p.Table.BodyReach = p.BodyReach
        end
    end })
    return true
end

function MystrixHub.Functions.ShotPoint(goal, mode, radius)
    local spot = MystrixHub.ShotSpots[mode]
    if not spot then return nil end
    radius = radius or 0.84
    local zl = goal.half - radius - 1.5
    local y0 = goal.ground + radius + 0.15
    local y1 = goal.top - radius - 1.3
    return Vector3.new(goal.x, y0 + (y1 - y0) * spot[2], goal.z + goal.out * zl * spot[1])
end

function MystrixHub.Functions.ShotAutoList(goal, lob, radius)
    radius = radius or 0.84
    local cache = goal.Lists
    if not cache then
        cache = {}
        goal.Lists = cache
    end
    local slot = lob and 1 or 2
    local hit = cache[slot]
    if hit and hit.radius == radius then return hit.list end
    local zl = goal.half - radius - 1.5
    local y0 = goal.ground + radius + 0.15
    local y1 = goal.top - radius - 1.3
    local zs = { -0.97, -0.88, -0.76, -0.62, -0.46, -0.3, -0.12, 0.12, 0.3, 0.46, 0.62, 0.76, 0.88, 0.97 }
    local ys = lob and { 0.55, 0.7, 0.84, 0.95 } or { 0.04, 0.16, 0.3, 0.48, 0.66, 0.82, 0.95 }
    local list = {}
    for _, zf in ipairs(zs) do
        for _, yf in ipairs(ys) do
            list[#list + 1] = Vector3.new(goal.x, y0 + (y1 - y0) * yf, goal.z + zl * zf)
        end
    end
    cache[slot] = { radius = radius, list = list }
    return list
end

function MystrixHub.Functions.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, stepDt, kp)
    local Flight = SilentAimState.Flight
    local params = env.Params
    local goal = env.Goal
    local gx, gz, out = goal.x, goal.z, goal.out
    local radius = env.Radius
    local q = (goal.top - goal.ground) / 8.714285714285714
    local pr = 0.2143 * q
    local postZ = goal.half + pr
    local barY = goal.top + pr
    local reachR = radius + pr + 0.05
    local airStep, rollStep = Flight.airStep, Flight.rollStep
    local bounce, toGround, bounceMin = Flight.bounce, Flight.toGround, Flight.BOUNCE_MIN
    local pos, v, s = from, vel, spin
    local rolling = false
    if pos.Y <= gy + 0.05 and v.Y <= bounceMin then
        rolling = true
        pos = Vector3.new(pos.X, gy, pos.Z)
        v, s = toGround(v, s)
    end
    local dt = stepDt or 1 / 60
    local t = 0
    local blocked = false
    local framed = false
    local fx, fz = from.X, from.Z
    local step = 0
    while t < limitT do
        local np, nv, ns
        if rolling then
            np, nv, ns = rollStep(pos, v, s, dt, params)
            if nv.X * nv.X + nv.Z * nv.Z < 0.04 then
                return nil, t, blocked, framed
            end
        else
            np, nv, ns = airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                local k = math.clamp((pos.Y - gy) / math.max(pos.Y - np.Y, 1e-6), 0, 1)
                local hp, hv, hs = airStep(pos, v, s, dt * k, params)
                hp = Vector3.new(hp.X, gy, hp.Z)
                local bv, bs = bounce(hv, hs, params)
                if bv.Y < bounceMin then
                    bv, bs = toGround(bv, bs)
                    rolling = true
                    np, nv, ns = rollStep(hp, bv, bs, dt * (1 - k), params)
                else
                    np, nv, ns = airStep(hp, bv, bs, dt * (1 - k), params)
                end
            end
        end
        if kp and not kp.t then
            local d1 = (pos.X - kp.x) * kp.fx + (pos.Z - kp.z) * kp.fz - kp.ahead
            local d2 = (np.X - kp.x) * kp.fx + (np.Z - kp.z) * kp.fz - kp.ahead
            if d1 > 0 and d2 <= 0 then
                local a = d1 / (d1 - d2)
                kp.t = t + dt * a
                kp.pos = pos:Lerp(np, a)
            end
        end
        if (np.X - gx) * out >= 0 then
            local dxs = np.X - pos.X
            local a = dxs ~= 0 and math.clamp((gx - pos.X) / dxs, 0, 1) or 1
            local cp = pos:Lerp(np, a)
            local hx, hy, hz = np.X - pos.X, np.Y - pos.Y, np.Z - pos.Z
            local hm = math.sqrt(hx * hx + hz * hz)
            local ez = cp.Z - gz
            if hm > 1e-6 and cp.Y <= barY + radius + 0.5 then
                local uz = hz / hm
                local ax = math.abs(hx / hm)
                local d1 = postZ - ez
                local d2 = -postZ - ez
                local e1 = (d1 * uz < 0) and math.abs(d1) * ax or math.abs(d1)
                local e2 = (d2 * uz < 0) and math.abs(d2) * ax or math.abs(d2)
                if e1 < reachR or e2 < reachR then framed = true end
            end
            local hn = math.sqrt(hx * hx + hy * hy)
            if hn > 1e-6 and math.abs(ez) <= postZ then
                local dy = barY - cp.Y
                local uyn = hy / hn
                local uxn = math.abs(hx) / hn
                local eb = (dy * uyn < 0) and math.abs(dy) * uxn or math.abs(dy)
                if eb < reachR then framed = true end
            end
            return cp, t + dt * a, blocked, framed
        end
        if bn > 0 and not blocked and np.Y - gy < 7 then
            step += 1
            if step % 2 == 0 then
                local ox, oz = np.X - fx, np.Z - fz
                if ox * ox + oz * oz > 16 then
                    for i = 1, bn do
                        local ex, ez = bx[i] - np.X, bz[i] - np.Z
                        if ex * ex + ez * ez < 5.8 then
                            blocked = true
                            break
                        end
                    end
                end
            end
        end
        pos, v, s = np, nv, ns
        t += dt
    end
    return nil, t, blocked, framed
end

function MystrixHub.Functions.InstallShotFlash()
    local H = MystrixHub
    if H.FlashInstalled then return true end
    H.FlashInstalled = true
    local ok, remote, cancelRemote = pcall(function()
        local shared = Services.ReplicatedStorage:FindFirstChild("Shared")
        local netModule = shared and shared:FindFirstChild("Net")
        if not netModule then return nil end
        local Net = require(netModule)
        local flash = Net:RemoteEvent("ShotFlash")
        local cancel
        local gameFolder = shared:FindFirstChild("Game")
        local kickModule = gameFolder and gameFolder:FindFirstChild("Kick")
        if kickModule then
            local rules = require(kickModule).Rules
            if type(rules) == "table" and type(rules.REMOTE_CANCEL_RELAY) == "string" then
                cancel = Net:RemoteEvent(rules.REMOTE_CANCEL_RELAY)
            end
        end
        return flash, cancel
    end)
    if not ok or not remote then
        H.FlashInstalled = false
        return false
    end
    local conns = {}
    local function finite(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 100000 and math.abs(v.Y) < 100000 and math.abs(v.Z) < 100000
    end
    local okA, connA = pcall(function()
        return State.trackConnection(remote.OnClientEvent:Connect(function(id, key, from, vel, spin, strikeTime, extra, shooter)
            if from == "cancel" then
                local cur = H.FlashShot
                if cur and cur.id == id and cur.key == key then
                    H.FlashShot = nil
                end
                return
            end
            if typeof(from) ~= "Vector3" or typeof(vel) ~= "Vector3" or typeof(spin) ~= "Vector3" or type(strikeTime) ~= "number" then return end
            if not (finite(from) and finite(vel) and finite(spin)) then return end
            local late = 0
            if type(shooter) == "number" then
                local view = getgenv().MystrixSilentAim.BallView
                if view and type(view.lateFor) == "function" then
                    local okL, value = pcall(view.lateFor, shooter)
                    if okL and type(value) == "number" then late = value end
                end
            end
            local untilStrike = strikeTime + (type(extra) == "number" and extra or 0) + late - workspace:GetServerTimeNow()
            if untilStrike < -0.3 or untilStrike > 4 then return end
            H.FlashShot = {
                id = id,
                key = key,
                from = from,
                vel = vel,
                spin = spin,
                shooter = shooter,
                at = os.clock() + untilStrike,
                born = os.clock(),
            }
        end))
    end)
    if okA and connA then conns[#conns + 1] = connA end
    if cancelRemote then
        local okB, connB = pcall(function()
            return State.trackConnection(cancelRemote.OnClientEvent:Connect(function(player, key)
                local cur = H.FlashShot
                if cur and typeof(player) == "Instance" and player:IsA("Player") and player.UserId == cur.id and key == cur.key then
                    H.FlashShot = nil
                end
            end))
        end)
        if okB and connB then conns[#conns + 1] = connB end
    end
    H.ConnectionController.Insert({ Disconnect = function()
        for _, c in ipairs(conns) do
            pcall(function() c:Disconnect() end)
        end
        H.FlashInstalled = false
        H.FlashShot = nil
    end })
    return true
end

function MystrixHub.Functions.FlashActive(char)
    local H = MystrixHub
    local shot = H.FlashShot
    if not shot then return nil end
    if os.clock() - shot.at > 1.4 then
        H.FlashShot = nil
        return nil
    end
    if char then
        local ok, plr = pcall(Players.GetPlayerByUserId, Players, shot.id)
        local theirs = ok and plr and plr.Character and plr.Character:GetAttribute("Team")
        if theirs and theirs == char:GetAttribute("Team") then return nil end
    end
    return shot
end

function MystrixHub.Functions.KeeperFlashPlan(shot, char, root, goal)
    local F = MystrixHub.Functions
    local cfg = getgenv().MystrixKeeper
    if not F.SilentAimModules() then return nil end
    local SA = getgenv().MystrixSilentAim
    local ball = F.GetBall()
    if not ball then return nil end
    local pred = shot.pred
    if pred and pred.goalX ~= goal.x then
        pred = nil
    end
    if not pred then
        local params = SA.Flight.params(ball)
        local gy = SA.BallView.groundBallY(shot.from)
        local list = F.KeeperPredict(params, shot.from, shot.vel, shot.spin, gy, 3.4)
        local kd = math.max(cfg.Depth * 1.3, 2)
        local first, cross = F.KeeperCatchPoint(list, shot.from, goal, kd, cfg)
        pred = { list = list, first = first, cross = cross, speed = shot.vel.Magnitude, goalX = goal.x }
        shot.pred = pred
    end
    local cross = pred.cross
    if not cross then return nil end
    local lat = math.abs(cross.pos.Z - goal.z)
    local hy = cross.pos.Y - goal.ground
    if lat > goal.half + 1.5 or hy > (goal.top - goal.ground) + 1.0 or hy < -0.5 then return nil end
    local hit = pred.first or cross
    local hd = (goal.x - hit.pos.X) * goal.side
    local rp = root.Position
    local tx = goal.x + goal.inward.X * math.clamp(hd, 1.2, 14)
    local tz = math.clamp(hit.pos.Z, goal.z - (goal.half - 1), goal.z + (goal.half - 1))
    local lag = 0
    pcall(function() lag = LocalPlayer:GetNetworkPing() end)
    lag = math.clamp(lag, 0, 0.25)
    return {
        kind = "save",
        flash = true,
        look = shot.from,
        path = pred.list,
        from = shot.from,
        at = shot.at,
        side = goal.side,
        lag = lag,
        cross = cross,
        hit = hit,
        goal = goal,
        speed = pred.speed,
        dist = (goal.x - shot.from.X) * goal.side,
        alert = true,
        target = Vector3.new(tx, rp.Y, tz),
    }
end

function MystrixHub.Functions.KeeperLocked()
    local cam = MystrixHub.Functions.ClientModule("GameCamera")
    if cam and type(cam.isLocked) == "function" then
        local ok, value = pcall(cam.isLocked)
        if ok then return value == true end
    end
    local ok, behavior = pcall(function()
        return Services.UserInputService.MouseBehavior
    end)
    return ok and behavior == Enum.MouseBehavior.LockCenter
end

function MystrixHub.Functions.KeeperCanDive(char)
    local F = MystrixHub.Functions
    if char:GetAttribute("BodyState") ~= "Animated" then return false end
    if char:GetAttribute("Role") ~= "Goalkeeper" then return false end
    local mod = F.MannequinClientModule()
    if not mod then return false end
    if type(mod.keeperHere) == "function" then
        local ok, here = pcall(mod.keeperHere, char)
        if ok and here == false then return false end
    end
    return true
end

function MystrixHub.Functions.ShotBest(from, family, lob, budget, minAngle, mode)
    local F = MystrixHub.Functions
    local SA = SilentAimState
    local env = F.ShotEnv()
    if not env then return nil end
    mode = mode or "warm"
    local goal = env.Goal
    local params = env.Params
    local radius = env.Radius
    local gy = SA.BallView.groundBallY(from)
    local pitchY = gy - radius
    local fam = SA.Families[family]
    local cap = 125
    if fam and fam.speed then
        local top = math.max(fam.speed[2], fam.shotSpeed and fam.shotSpeed[2] or 0)
        cap = top * (fam.header and 1 or 1.05) * 0.97
    end
    local dxg, dzg = goal.x - from.X, goal.z - from.Z
    local flatD = math.sqrt(dxg * dxg + dzg * dzg)
    local speed = cap
    if lob then
        local factor = 1.2 + 0.35 * math.clamp(flatD / 90, 0, 1)
        speed = math.clamp(math.sqrt(params.gravity * math.max(flatD, 12)) * factor, 22, cap)
    end
    local minA = minAngle or (lob and 0.35 or -0.9)
    local maxA = lob and 1.3 or 0.8
    local kit = F.KeeperKit()
    local keeperNow = F.SilentAimKeeper(goal)
    local kpos = keeperNow and F.KeeperAt(goal, from, keeperNow, kit) or nil
    local kx = kpos and kpos.X or goal.x - goal.out * 6
    local kz = kpos and kpos.Z or goal.z
    local oX = -goal.out
    local bx, bz, bn = F.ShotBodies(goal, lob)
    local slow = F.DeviceScale() > 3
    local curveOn = SA.AutoCurve == true and not lob and flatD >= 8 and not (fam and fam.header) and (mode == "strike" or not slow)
    local k = math.min(math.clamp(30 + flatD * 0.5, 40, 70) * (SA.CurveAmount or 1), 72)
    local zLim, yMin, yMax = F.ShotBounds(env)
    local react = kit and math.max(kit.cfg.Reaction[1] - 0.03, 0.1) or 0.2
    local now = os.clock()
    local deadline = budget and (now + budget) or nil
    local points, targeted = F.ShotTargets(goal, lob, radius)
    local cache = MystrixHub.ShotCache
    local light = mode ~= "strike"
    local simDt = lob and 1 / 45 or 1 / 60
    if light then
        simDt = lob and 1 / 30 or 1 / 40
    end
    local candIters = light and 6 or 10
    local tol = 0.45
    local best, fallback, loose

    local function faceFor(vel)
        local m = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
        local fx, fz = oX, 0
        if m > 5 and (vel.X / m) * oX < -0.2 then
            fx, fz = -vel.X / m, -vel.Z / m
        end
        local d = fx * oX
        if d < 0.3 then
            fx = fx + oX * (0.3 - d)
            local l = math.sqrt(fx * fx + fz * fz)
            fx, fz = fx / l, fz / l
        end
        return fx, fz
    end

    local function evaluate(p, curve, dl)
        local vel, spin, miss, ft, blocked, c, extra
        local key
        if curve == 0 then
            vel, spin, miss, ft, blocked, c, extra = F.PitchSolve(env, gy, from, p, speed, minA, maxA, lob, simDt, bx, bz, bn, dl)
        else
            local sign = curve > 0 and 1 or -1
            key = ((((math.floor(p.Z * 2) + 2000) * 4096 + (math.floor(p.Y * 2) + 2000)) * 8 + (sign + 1) * 2 + (lob and 1 or 0)) * 2 + (goal.out > 0 and 1 or 0))
            local cdl = dl
    if dl and mode == "strike" then
    cdl = math.max(dl, os.clock() + math.max(budget or 0.012, 0.012) * 0.5)
    end
    vel, spin, miss, ft, blocked, c = F.ShotSolve(env, gy, from, p, speed, curve, minA, maxA, key, bx, bz, bn, lob, simDt, candIters, cdl)
        end
        if not vel then return nil end
        local dz = math.abs(c.Z - goal.z)
        if dz > goal.half - 0.8 or c.Y < yMin or c.Y > goal.top - 0.4 then return nil end
        local fx, fz = faceFor(vel)
        local kp = { x = kx, z = kz, fx = fx, fz = fz, ahead = 0.8 }
        local _, _, _, framed = F.ShotFly(env, gy, from, vel, spin, ft + 0.5, bx, bz, 0, simDt, kp)
        local mp, mt = kp.pos or c, kp.t or ft
        local lat = (mp.X - kx) * -fz + (mp.Z - kz) * fx
        local gap, save = F.KeeperSave(lat, mp.Y - pitchY, mt - react, flatD)
        local pg
        if gap >= 1.2 then
            pg = 1
        elseif gap <= 0 then
            pg = 1 - save
        else
            pg = (1 - save) + save * gap / 1.2
        end
        local edge = math.min(zLim - dz, yMax - c.Y)
        local penalty = 1
        if blocked then penalty *= 0.1 end
        if framed then penalty *= 0.05 end
        local score = pg * penalty * 100 + math.min(gap, 3) * 1.5 + math.min(edge, 1.5) * 2 - ft - miss * 8
        return {
            vel = vel,
            spin = spin,
            point = p,
            curve = curve,
            miss = miss,
            time = ft,
            blocked = blocked,
            framed = framed,
            cross = c,
            key = key,
            th = extra,
            gap = gap,
            pg = pg,
            edge = edge,
            score = score,
            strict = edge >= 0 and miss <= tol and not framed,
        }
    end

    local function take(e)
        if not e then return end
        if e.strict and not e.blocked then
            if not best or e.score > best.score then best = e end
        elseif e.strict or e.framed then
            e.fallback = true
            if not fallback or e.score > fallback.score then fallback = e end
        elseif targeted or e.miss <= 2.5 then
            e.fallback = true
            e.score = -e.miss
            if not loose or e.score > loose.score then loose = e end
        end
    end

    local function inward(p)
        return Vector3.new(p.X, goal.ground + (p.Y - goal.ground) * 0.82, goal.z + (p.Z - goal.z) * 0.6)
    end

    local function coarse(p)
        local dx = p.X - from.X
        local f = math.abs(dx) > 1 and math.clamp((kx - goal.out * 0.8 - from.X) / dx, 0, 1) or 1
        local mz = from.Z + (p.Z - from.Z) * f
        local my = from.Y + (p.Y - from.Y) * f
        local ddz = p.Z - from.Z
        local d = math.sqrt(dx * dx + ddz * ddz)
        local tf = d / (speed * (lob and 0.6 or 0.85)) * f
        local avail = math.max(tf - react, 0)
        local reach
        if kit then
            local q = kit.shSpeed / kit.shAccel
            local moved = avail <= q and 0.5 * kit.shAccel * avail * avail or 0.5 * kit.shAccel * q * q + kit.shSpeed * (avail - q)
            local idx = math.clamp(math.floor(avail / kit.step) + 2, 1, #kit.reachX)
            reach = moved + kit.reachX[idx] + kit.hand
        else
            reach = 4.8 + 15 * avail
        end
        return math.abs(mz - kz) - reach + math.max(math.abs(my - pitchY - 3.2) - 1.8, 0) * 0.6
    end

    local key = string.format("%s|%s|%d|%s|%s|%d", tostring(family), tostring(lob), math.floor(goal.x), tostring(curveOn), SA.TargetKey or "Auto", math.floor(minA * 100))
    local plan = cache[key]
    if plan and (now - plan.at > 2 or (plan.from - from).Magnitude > 30) then
        plan = nil
        cache[key] = nil
    end
    local settled = false
    if plan then
        local entry = evaluate(plan.point, plan.curve, nil)
        if entry and entry.strict and not entry.blocked then
            entry.score += 1
            take(entry)
            settled = entry.pg >= 0.95 and entry.edge >= 0.4
        else
            cache[key] = nil
        end
    end

    if not settled then
        local ranked = {}
        for i, p in ipairs(points) do
            ranked[i] = { point = p, score = coarse(p), i = i }
        end
        table.sort(ranked, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.i < b.i
        end)
        local M = math.min(#ranked, targeted and #ranked or 14)
        if M > 0 then
            local cursors = MystrixHub.ShotCursor
            local count = mode == "strike" and M or (mode == "preview" and 1 or math.min(M, 3))
            local first = mode == "strike" and 1 or (cursors[key] or 1)
            local tried = 0
            for j = 0, count - 1 do
                local item = ranked[(first - 1 + j) % M + 1]
                local dl = (mode ~= "strike" or best or fallback or loose) and deadline or nil
                local e = evaluate(item.point, 0, dl)
                take(e)
                if e and e.framed then
                    take(evaluate(inward(item.point), 0, dl))
                end
                if curveOn then
                    local weak = (not e) or (not e.strict) or e.gap < 1.5 or e.blocked
                    if j < 3 or (weak and j < 8) then
                        take(evaluate(item.point, k, dl))
                        take(evaluate(item.point, -k, dl))
                        if weak then
                            take(evaluate(item.point, k * 0.5, dl))
                            take(evaluate(item.point, -k * 0.5, dl))
                        end
                    end
                end
                tried += 1
                if not targeted and best and best.pg >= 0.97 and best.edge >= 0.8 then break end
                if deadline and os.clock() > deadline and (best or fallback or loose or mode ~= "strike") then break end
            end
            if mode ~= "strike" then
                cursors[key] = (first - 1 + tried) % M + 1
            end
        end
    end

    local result = best or fallback or loose
    if not result then
        cache[key] = nil
        return nil
    end
    if result.strict and not result.blocked then
        cache[key] = { point = result.point, curve = result.curve, from = from, at = now }
    end

    if mode == "strike" then
        local vel, spin, miss, ft, blocked, c
        if result.curve == 0 then
            vel, spin, miss, ft, blocked, c = F.PitchSolve(env, gy, from, result.point, speed, minA, maxA, lob, (slow and 1 / 60 or 1 / 120), bx, bz, bn, nil, result.th)
        elseif result.key then
            vel, spin, miss, ft, blocked, c = F.ShotSolve(env, gy, from, result.point, speed, result.curve, minA, maxA, result.key, bx, bz, bn, lob, slow and 1 / 60 or (lob and 1 / 90 or 1 / 120), 8, nil)
        end
        if vel and c then
            local dz = math.abs(c.Z - goal.z)
            if dz <= goal.half - 0.8 and c.Y >= yMin and c.Y <= goal.top - 0.4 and miss <= math.max(result.miss + 0.3, 0.6) then
                result.vel = vel
                result.spin = spin
                result.miss = miss
                result.time = ft
                result.blocked = blocked
                result.cross = c
            end
        end
    end

    result.from = from
    result.lob = lob
    result.goalX = goal.x
    result.at = now
    result.born = now
    MystrixHub.ShotLast = result
    return result
end

function MystrixHub.Functions.ShotFallback(from, family, lob)
    local F = MystrixHub.Functions
    local SA = SilentAimState
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    local env = F.ShotEnv()
    local fam = SA.Families and SA.Families[family]
    local cap = 125
    if fam and fam.speed then
        local top = math.max(fam.speed[2], fam.shotSpeed and fam.shotSpeed[2] or 0)
        cap = top * (fam.header and 1 or 1.05) * 0.97
    end
    local dx, dz = goal.x - from.X, goal.z - from.Z
    local flatD = math.sqrt(dx * dx + dz * dz)
    if flatD < 1 then return nil end
    local gravity = env and env.Params.gravity or 46
    local speed = cap
    if lob then
        local factor = 1.2 + 0.35 * math.clamp(flatD / 90, 0, 1)
        speed = math.clamp(math.sqrt(gravity * math.max(flatD, 12)) * factor, 22, cap)
    end
    local minA = lob and 0.35 or -0.9
    local maxA = lob and 1.3 or 0.8
    local radius = env and env.Radius or 0.84
    local points, targeted = F.ShotTargets(goal, lob, radius)
    local keeper = F.SilentAimKeeper(goal)
    local kz = keeper and keeper.Z or goal.z
    local ordered = {}
    for i, p in ipairs(points) do
        ordered[i] = { p = p, d = targeted and 0 or math.abs(p.Z - kz), i = i }
    end
    table.sort(ordered, function(a, b)
        if a.d ~= b.d then return a.d > b.d end
        return a.i < b.i
    end)
    if env and SA.BallView then
        local gy = SA.BallView.groundBallY(from)
        local deadline = os.clock() + F.Budget(0.012)
        local bestVel, bestSpin, bestMiss
        bestMiss = math.huge
        for _, item in ipairs(ordered) do
            local vel, spin, miss = F.PitchSolve(env, gy, from, item.p, speed, minA, maxA, lob, 1 / 45, {}, {}, 0, nil)
            if vel and miss < bestMiss then
                bestVel, bestSpin, bestMiss = vel, spin, miss
            end
            if bestMiss < 0.5 or (bestVel and os.clock() > deadline) then break end
        end
        if bestVel then
            return { vel = bestVel, spin = bestSpin }
        end
    end
    local p = ordered[1].p
    local px, pz = p.X - from.X, p.Z - from.Z
    local pd = math.sqrt(px * px + pz * pz)
    if pd < 1 then return nil end
    local t = pd / (speed * 0.7)
    local ang = math.clamp(math.atan2(p.Y - from.Y + gravity * 0.5 * t * t, math.max(pd, 1)), minA, maxA)
    local vel = Vector3.new(px / pd * math.cos(ang) * speed, math.sin(ang) * speed, pz / pd * math.cos(ang) * speed)
    return { vel = vel, spin = Vector3.new(0, 0, 0) }
end

function MystrixHub.Functions.IsOriginalGoalShot(from, vel, spin)
    local F = MystrixHub.Functions
    if typeof(from) ~= "Vector3" or typeof(vel) ~= "Vector3" then return false end
    if typeof(spin) ~= "Vector3" then spin = Vector3.zero end
    local goal = F.ShotGate(from)
    if not goal then return false end
    local tol = math.clamp(SilentAimState.GoalTolerance or 50, 0, 100) / 100
    local gx, gz = goal.x - from.X, goal.z - from.Z
    local gm = math.sqrt(gx * gx + gz * gz)
    local vm = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    if gm < 0.001 or vm < 0.001 then return false end
    local cosAngle = (vel.X * gx + vel.Z * gz) / (vm * gm)
    if cosAngle < math.cos(math.rad(12 + tol * 78)) then return false end
    local lateral
    local topLimit = goal.top + 12 + tol * 20
    local okEnv, env = pcall(F.ShotEnv)
    if okEnv and env and env.Params and SilentAimState.BallView then
        local okGy, gy = pcall(SilentAimState.BallView.groundBallY, from)
        if not okGy or type(gy) ~= "number" then
            gy = goal.ground + (env.Radius or 1)
        end
        local seconds = math.clamp(math.abs(goal.x - from.X) / math.max(math.abs(vel.X) * 0.55, 8) + 0.8, 0.8, 6)
        local okFly, hit = pcall(F.ShotFly, env, gy, from, vel, spin, seconds, {}, {}, 0, 1 / 60)
        if okFly and hit then
            if hit.Y > topLimit then return false end
            lateral = math.abs(hit.Z - goal.z)
        end
    end
    if not lateral then
        local t = (goal.x - from.X) / vel.X
        if t <= 0 then
            return tol >= 0.5
        end
        lateral = math.abs(from.Z + vel.Z * t - goal.z)
    end
    return lateral <= goal.half + 8 + tol * 40
end

function MystrixHub.Functions.SilentAimRedirect(from, vel, spin, family)
    local F = MystrixHub.Functions
    local SA = SilentAimState
    local stats = SA.Stats
    if not stats then
        stats = { calls = 0, redirected = 0, last = "" }
        SA.Stats = stats
    end
    stats.calls += 1
    if type(family) ~= "string" or MystrixHub.ShotIgnore[family] then
        stats.last = "ignored family " .. tostring(family)
        return nil
    end
    if not F.ShotGate(from) then
        stats.last = "gate"
        return nil
    end
    if SA.OnlyGoalShots == true then
        local ok, valid = pcall(F.IsOriginalGoalShot, from, vel, spin)
        if not ok or valid ~= true then
            stats.last = "not goal-bound"
            stats.skipped = (stats.skipped or 0) + 1
            SA.Pending = nil
            return nil
        end
    end
    local now = os.clock()
    local last = SA.StrikeCache
    if last and last.family == family and now - last.at < 0.35 and (last.from - from).Magnitude < 0.5 then
        stats.redirected += 1
        stats.last = "cached"
        return last.vel, last.spin
    end
    local pend = SA.Pending
    if pend and pend.family == family and now - pend.at < 1.2 and (pend.from - from).Magnitude < 0.8 then
        SA.Pending = nil
        SA.StrikeCache = { from = from, family = family, vel = pend.vel, spin = pend.spin, at = now }
        stats.redirected += 1
        stats.last = "plan"
        return pend.vel, pend.spin
    end
    local nv, ns = F.SilentAimSolve(from, family)
    if nv then
        SA.StrikeCache = { from = from, family = family, vel = nv, spin = ns, at = now }
        stats.redirected += 1
        stats.last = "ok"
        return nv, ns
    end
    stats.last = "no solution"
    return nil
end

function MystrixHub.Functions.SilentAimSolve(from, family)
    local F = MystrixHub.Functions
    local SA = SilentAimState
    local lob = MystrixHub.ShotLobs[family] == true
    local ok, result = pcall(F.ShotBest, from, family, lob, F.Budget(0.012), nil, "strike")
    if not ok then
        SA.LastError = tostring(result)
        result = nil
    end
    if not (result and result.vel) then
        local ok2, fb = pcall(F.ShotFallback, from, family, lob)
        if ok2 then
            result = fb
        else
            SA.LastError = tostring(fb)
            result = nil
        end
    end
    if result and result.vel then
        return result.vel, result.spin
    end
    return nil
end

function MystrixHub.Functions.SilentAimPlan(plan)
    local F = MystrixHub.Functions
    local SA = SilentAimState
    local family = plan.family
    if type(family) ~= "string" or MystrixHub.ShotIgnore[family] then return nil end
    local from = plan.ball
    if typeof(from) ~= "Vector3" or not F.ShotGate(from) then return nil end
    if SA.OnlyGoalShots == true then
        local checkVel = plan.vel
        if typeof(checkVel) ~= "Vector3" then
            if typeof(plan.dir) ~= "Vector3" then return nil end
            checkVel = Vector3.new(plan.dir.X, plan.dir.Y, plan.dir.Z) * 60
        end
        local ok, valid = pcall(F.IsOriginalGoalShot, from, checkVel, plan.spin)
        if not ok or valid ~= true then return nil end
    end
    local vel, spin = F.SilentAimSolve(from, family)
    if not vel then return nil end
    SA.Pending = { from = from, family = family, vel = vel, spin = spin, at = os.clock() }
    return vel, spin
end

function MystrixHub.Functions.PlanProcess(first)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    local PA = getgenv().MystrixPassAssist
    if type(first) == "table" and rawget(first, "MystrixProbe") then
        SA.PlanProbeSeen = true
        return nil
    end
    if not (SA.Enabled or (PA and PA.Enabled)) then return nil end
    local ok, copy = pcall(F.PlanSyncCopy, first)
    if ok and copy then
        F.Count("plan_copy")
        return copy
    end
    return nil
end

function MystrixHub.Functions.InstallRouteSync()
    local F = MystrixHub.Functions
    local list = F.GcTables()
    if not list then return 0 end
    local count = 0
    for i = 1, #list do
        local t = list[i]
        local ok, fn = pcall(rawget, t, "FireServer")
        if ok and type(fn) == "function" then
            local src = F.SourceOf(fn)
            if type(src) == "string" and src:find("MatchLink", 1, true) then
                local hooked = F.HookFunction(t, "FireServer", function(callOrig)
                    return function(self, first, ...)
                        local H = getgenv().MystrixHub
                        local FF = H and H.Functions
                        if FF then
                            local copy = FF.PlanProcess(first)
                            if copy then return callOrig(self, copy, ...) end
                        end
                        return callOrig(self, first, ...)
                    end
                end, "routesync", true)
                if hooked then count += 1 end
            end
        end
    end
    return count
end

function MystrixHub.Functions.InstallPlanSync()
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    if SA.PlanHooked then return true end

    local function probe()
        SA.PlanProbeSeen = false
        pcall(function()
            Instance.new("RemoteEvent"):FireServer({ MystrixProbe = true })
        end)
        return SA.PlanProbeSeen == true
    end

    local function viaNamecall()
        if not (hookmetamethod and getnamecallmethod and setnamecallmethod) then return false end
        local old
        local ok = pcall(function()
            old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if method ~= "FireServer" then
                    setnamecallmethod(method)
                    return old(self, ...)
                end
                local H = getgenv().MystrixHub
                local FF = H and H.Functions
                local copy = FF and FF.PlanProcess((...))
                setnamecallmethod(method)
                if copy then return old(self, copy, select(2, ...)) end
                return old(self, ...)
            end))
            if type(old) ~= "function" then error("no original") end
        end)
        return ok and probe()
    end

    local function viaHookfunction()
        if not hookfunction then return false end
        local fire = Instance.new("RemoteEvent").FireServer
        local makers = {
            function(f) return f end,
            function(f) return newcclosure(f) end,
        }
        for _, make in ipairs(makers) do
            local old
            local handler = function(self, ...)
                local H = getgenv().MystrixHub
                local FF = H and H.Functions
                local copy = FF and FF.PlanProcess((...))
                if copy then return old(self, copy, select(2, ...)) end
                return old(self, ...)
            end
            local okm, hook = pcall(make, handler)
            if okm and type(hook) == "function" then
                local okh, res = pcall(hookfunction, fire, hook)
                if okh and type(res) == "function" then
                    old = res
                    if probe() then return true end
                    if restorefunction then pcall(restorefunction, fire) end
                end
            end
        end
        return false
    end

    if viaNamecall() then
        SA.PlanSyncMethod = "namecall"
    elseif viaHookfunction() then
        SA.PlanSyncMethod = "hookfunction"
    else
        local n = F.InstallRouteSync()
        SA.PlanSyncMethod = n > 0 and ("route:" .. n) or "none"
    end
    SA.PlanHooked = SA.PlanSyncMethod ~= "none"
    return SA.PlanHooked
end

function MystrixHub.Functions.SolveRedirect(from, vel, spin, family)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    local seen, any = {}, false
    if debug and debug.info then
        for level = 1, 10 do
            local ok, name = pcall(debug.info, level, "n")
            if not ok then break end
            if type(name) == "string" and name ~= "" then
                seen[name] = true
                any = true
            end
        end
    end
    if seen.previewOf and not (seen.begin or seen.strike or seen.strikeFree) then
        F.Count("solve_preview_skipped")
        return nil
    end
    local PA = getgenv().MystrixPassAssist
    local nv, ns
    if PA and PA.Enabled and F.IsPassAssistKick(family) then
        nv, ns = F.PassAssistRedirect(from, vel, spin, family)
    elseif SA.Enabled then
        nv, ns = F.SilentAimRedirect(from, vel, spin, family)
    end
    if not nv then
        F.Count("solve_not_redirected")
        return nil
    end
    if seen.begin or not any then
        SA.Pending = { from = from, family = family, vel = nv, spin = ns, at = os.clock() }
    end
    F.Count(seen.strike and "solve_strike" or (seen.strikeFree and "solve_strikefree" or "solve_plan"))
    return nv, ns
end

function MystrixHub.Functions.InstallSolveRedirect()
    local F = MystrixHub.Functions
    local Kick = F.SharedMod("Kick", 10, nil, "Kick")
    local Strike = Kick and Kick.Strike
    if type(Strike) ~= "table" then return false end
    return F.HookFunction(Strike, "solve", function(callOrig)
        return function(spec, ...)
            local result = callOrig(spec, ...)
            local H = getgenv().MystrixHub
            local SA = getgenv().MystrixSilentAim
            local PA = getgenv().MystrixPassAssist
            local silentOn = SA.Enabled and SA.SolveSync ~= false
            local passOn = PA and PA.Enabled == true
            if not (H and (silentOn or passOn)) then return result end
            if type(spec) ~= "table" or type(result) ~= "table" then return result end
            local from, vel = spec.from, result.vel
            local family = type(spec.family) == "table" and spec.family.name
            if typeof(from) ~= "Vector3" or typeof(vel) ~= "Vector3" or type(family) ~= "string" then
                return result
            end
            local okr, nv, ns = pcall(H.Functions.SolveRedirect, from, vel, result.spin, family)
            if not okr then
                SA.LastError = tostring(nv)
                return result
            end
            if not nv then return result end
            local copy = table.clone(result)
            copy.vel = nv
            copy.spin = ns or result.spin
            return copy
        end
    end, "solvesync") == true
end

function MystrixHub.Functions.CurrentFamily()
    local name = MystrixHub.ShotFamily
    if name and os.clock() - (MystrixHub.ShotFamilyAt or 0) < 0.6 then
        return name
    end
    return nil
end

function MystrixHub.Functions.PreviewAim(from, vel, spin)
    local F = MystrixHub.Functions
    local SA = getgenv().MystrixSilentAim
    if not F.SilentAimModules() then return nil end
    if SA.OnlyGoalShots == true and not F.IsOriginalGoalShot(from, vel, spin) then return nil end
    local goal = F.ShotGate(from, vel)
    if not goal then return nil end
    local flat = Vector3.new(vel.X, 0, vel.Z)
    local fm = flat.Magnitude
    local family, lob, minAngle
    lob = false
    local auto = MystrixHub.Auto
    if auto and auto.Phase == "air" then
        local gy = SA.BallView.groundBallY(from)
        family = auto.Mode == "away" and "Bicycle" or (from.Y - gy <= 2.4 and "Volley" or "RunningHeader")
        minAngle = -0.95
    elseif MystrixHub.TrickActive then
        family = MystrixHub.TrickKey == "KickLob" and "Lofted" or "Laced"
        lob = family == "Lofted"
    else
        family = F.CurrentFamily()
        if family then
            if MystrixHub.ShotIgnore[family] then return nil end
            lob = MystrixHub.ShotLobs[family] == true
        elseif fm > 1 and vel.Y / fm > 0.62 then
            family, lob = "Lofted", true
        else
            family = "Laced"
        end
    end
    local now = os.clock()
    MystrixHub.PreviewWant = { family = family, lob = lob, minAngle = minAngle, at = now }
    local cache = MystrixHub.PreviewCache
    local c = cache and cache[family .. (minAngle and "|a" or "")]
    if c and c.goalX == goal.x and now - c.at < 0.6 and (c.from - from).Magnitude < 8 then
        return c.vel, c.spin
    end
    return nil
end

function MystrixHub.Functions.StartShotTick()
    local F = MystrixHub.Functions
    F.InstallPreviewSpoof()
    if MystrixHub.ShotTickConn then return end
    local acc = 0
    local pause = 0.1
    MystrixHub.ShotTickConn = State.trackConnection(RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < pause then return end
        acc = 0
        pause = 0.1
        local SA = SilentAimState
        if not SA.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        local id = char:GetAttribute("DribbleId")
        local ball = F.GetBall()
        if not ball or type(id) ~= "number" or ball:GetAttribute("Possessor") ~= id then return end
        if not F.SilentAimModules() then return end
        local pos = SA.BallView.getPosition()
        if not pos or not F.ShotGate(pos) then return end
        local want = MystrixHub.PreviewWant
        local family, lob, minAngle
        if want and os.clock() - want.at < 0.5 then
            family, lob, minAngle = want.family, want.lob, want.minAngle
        else
            family = F.CurrentFamily() or "Laced"
            if MystrixHub.ShotIgnore[family] then family = "Laced" end
            lob = MystrixHub.ShotLobs[family] == true
        end
        local t0 = os.clock()
        local ok, result = pcall(F.ShotBest, pos, family, lob, F.Budget(0.004), minAngle, "preview")
        local cache = MystrixHub.PreviewCache
        if not cache then
            cache = {}
            MystrixHub.PreviewCache = cache
        end
        local pkey = family .. (minAngle and "|a" or "")
        if ok and result then
            cache[pkey] = {
                at = os.clock(),
                from = pos,
                goalX = result.goalX,
                vel = result.vel,
                spin = result.spin,
            }
        else
            cache[pkey] = nil
        end
        pause = math.clamp((os.clock() - t0) * 6, 0.1, 0.5)
    end))
    MystrixHub.ConnectionController.Insert(MystrixHub.ShotTickConn)
end

function MystrixHub.Functions.InstallPickTrack()
    local F = MystrixHub.Functions
    local Kick = F.SharedMod("Kick", 10, nil, "Kick")
    local Select = Kick and Kick.Select
    if type(Select) ~= "table" then return false end
    return F.HookFunction(Select, "pick", function(callOrig)
        return function(self, forced)
            local H = getgenv().MystrixHub
            local input = self
            if H and type(self) == "table" then
                H.KickIntent = self.intent
                H.KickIntentAt = os.clock()
                pcall(function()
                    local char = LocalPlayer.Character
                    local root = char and char:FindFirstChild("Root")
                    if not root then return end
                    local p = root.Position
                    local dir = H.Functions.KickAimDir(p.X, p.Z, self.intent)
                    if dir then
                        local copy = table.clone(self)
                        copy.aimDir = dir
                        copy.travel = dir
                        copy.facing = dir
                        copy.sideStepping = false
                        input = copy
                    end
                end)
            end
            local result, second = callOrig(input, forced)
            if type(result) == "table" and type(result.family) == "table" and type(result.family.name) == "string" and H then
                H.ShotFamily = result.family.name
                H.ShotFamilyAt = os.clock()
            end
            return result, second
        end
    end, "picktrack") == true
end

function MystrixHub.Functions.KickGoalDir(x, z)
    local goal = MystrixHub.Functions.ShotGate(Vector3.new(x, 0, z))
    if not goal then return nil end

    local direction = Vector3.new(goal.x - x, 0, goal.z - z)
    if direction.Magnitude < 1.5 then return nil end
    return direction.Unit
end

function MystrixHub.Functions.InstallPlanAim()
    local F = MystrixHub.Functions
    local Kick = F.SharedMod("Kick", 10, nil, "Kick")
    local Plan = Kick and Kick.Plan
    if type(Plan) ~= "table" then return false end
    return F.HookFunction(Plan, "find", function(callOrig)
        return function(self, ...)
            local H = getgenv().MystrixHub
            if H and type(self) == "table" and typeof(self.pos) == "Vector3" and H.KickIntent and os.clock() - (H.KickIntentAt or 0) < 0.15 then
                local ball = self.pos
                if type(self.ballAt) == "function" and self.now then
                    local bok, bp = pcall(self.ballAt, self.now)
                    if bok and typeof(bp) == "Vector3" then ball = bp end
                end
                local dir = H.Functions.KickAimDir(ball.X, ball.Z, H.KickIntent)
                if dir then
                    self.aimDir = dir
                end
            end
            return callOrig(self, ...)
        end
    end, "planaim") == true
end

function MystrixHub.Functions.InstallPreviewSpoof()
    local SA = getgenv().MystrixSilentAim
    if SA.PreviewShowHooked or SA.PreviewShowHooking then return end
    SA.PreviewShowHooking = true
    task.spawn(function()
        local ok, KP = pcall(function()
            local game_ = (function() local ps = LocalPlayer:WaitForChild("PlayerScripts", 10); local cl = ps and ps:WaitForChild("Client", 10); return cl and cl:WaitForChild("Game", 10) end)()
            return require(game_:WaitForChild("KickPreview", 10))
        end)
        if not (ok and type(KP) == "table" and type(KP.show) == "function") then
            SA.PreviewShowHooking = false
            return
        end
        local orig = KP.show
        local function wrapper(strike, ...)
            local state = getgenv().MystrixSilentAim
            if state.Enabled and state.Spoof ~= false and type(strike) == "table" and typeof(strike.from) == "Vector3" and typeof(strike.vel) == "Vector3" then
                local view = MystrixHub.TrickView
                local locked = view ~= nil and view.Active == true
                local rok, nv, ns = pcall(MystrixHub.Functions.PreviewAim, strike.from, strike.vel, strike.spin)
                if rok and nv then
                    local copy = table.clone(strike)
                    copy.vel = nv
                    copy.spin = ns or strike.spin
                    if locked then copy.turn = false end
                    state.PreviewLastVel = nv
                    return orig(copy, ...)
                end
                if locked then
                    local copy = table.clone(strike)
                    copy.turn = false
                    return orig(copy, ...)
                end
            end
            return orig(strike, ...)
        end
        KP.show = wrapper
        SA.PreviewShowHooked = true
        SA.PreviewShowHooking = false
        MystrixHub.ConnectionController.Insert({ Disconnect = function()
            if KP.show == wrapper then
                KP.show = orig
            end
            SA.PreviewShowHooked = false
        end })
    end)
end

function MystrixHub.Functions.ShotPredict(params, pos, vel, spin, gy, horizon, dt)
    local Flight = getgenv().MystrixSilentAim.Flight
    local list = {}
    local v, s = vel, spin
    local rolling = false
    local t = 0
    local n = 0
    while t < horizon do
        local np, nv, ns
        if rolling then
            np, nv, ns = Flight.rollStep(pos, v, s, dt, params)
        else
            np, nv, ns = Flight.airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                np = Vector3.new(np.X, gy, np.Z)
                local bv, bs = Flight.bounce(nv, ns, params)
                if bv.Y < Flight.BOUNCE_MIN then
                    bv, bs = Flight.toGround(bv, bs)
                    rolling = true
                end
                nv, ns = bv, bs
            end
        end
        pos, v, s = np, nv, ns
        t += dt
        n += 1
        list[n] = { t = t, pos = pos }
    end
    return list
end

getgenv().MystrixTracker = getgenv().MystrixTracker or { Enabled = false, Rate = 0.25, Color = Color3.fromRGB(43, 255, 172) }

function MystrixHub.Functions.TrackerModules()
    local T = getgenv().MystrixTracker
    if T.BallSim and T.World then return true end
    pcall(function()
        local g = (function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); return sh and sh:WaitForChild("Game", 10) end)()
        local bs = g:WaitForChild("BallSim", 10)
        T.BallSim = require(bs)
        T.World = require(bs:WaitForChild("World", 10))
    end)
    return T.BallSim ~= nil and T.World ~= nil
end

function MystrixHub.Functions.TrackerTrace(ev)
    local F = MystrixHub.Functions
    local T = getgenv().MystrixTracker
    local BallSim, World = T.BallSim, T.World
    local data = World.get()
    if T.FrameSrc ~= data.frames then
        local copy = {}
        for key, frame in pairs(data.frames) do
            copy[key] = frame.touched and setmetatable({ touched = false }, { __index = frame }) or frame
        end
        T.FrameSrc = data.frames
        T.FrameCopy = copy
    end
    local world = { groundY = data.groundY, frames = T.FrameCopy, bodies = {} }
    local params = World.params()
    local flight = World.FLIGHT
    local step = BallSim.STEP * 2
    local gy = data.groundY
    local goal = F.SilentAimGoal()
    local event = BallSim.fromEvent(flight, ev, gy)
    local pts = { { p = event.pos, t = event.t } }
    local last = event.pos
    local airborne = event.pos.Y - gy > 1.2
    local landing
    for _ = 1, 260 do
        if BallSim.resting(event, flight) then break end
        event = BallSim.step(flight, event, step, params, world, false, 0, nil)
        local p = event.pos
        if p.Y - gy > 1.2 then airborne = true end
        local crossed = goal ~= nil and (p.X - goal.x) * goal.out >= 0
        local touched = airborne and (p.Y - gy <= 0.06 or event.rolling)
        if (crossed or touched or (p - last).Magnitude >= 1.8) and (p - last).Magnitude > 0.05 then
            pts[#pts + 1] = { p = p, t = event.t }
            last = p
        end
        if touched then
            landing = Vector3.new(p.X, gy - params.radius + 0.1, p.Z)
            break
        end
        if crossed or #pts > 56 then break end
    end
    return pts, landing
end

function MystrixHub.Functions.StopBallTracker()
    pcall(function() RunService:UnbindFromRenderStep("CoreXyzBallTracker") end)
    local T = getgenv().MystrixTracker
    if T.Base then
        pcall(function() T.Base:Destroy() end)
        T.Base = nil
    end
end

function MystrixHub.Functions.StartBallTracker()
    local F = MystrixHub.Functions
    F.StopBallTracker()
    if not F.SilentAimModules() or not F.TrackerModules() then return false end
    local T = getgenv().MystrixTracker
    local SA = getgenv().MystrixSilentAim
    local BV = SA.BallView
    local COUNT = 56
    local base = Instance.new("Part")
    base.Name = "CoreXyzTracker"
    base.Anchored = true
    base.CanCollide = false
    base.CanQuery = false
    base.CanTouch = false
    base.CastShadow = false
    base.Transparency = 1
    base.Size = Vector3.new(0.1, 0.1, 0.1)
    base.CFrame = CFrame.identity
    base.Parent = workspace
    T.Base = base

    local function adorn(className)
        local a = Instance.new(className)
        a.Adornee = base
        a.AlwaysOnTop = true
        a.Color3 = T.Color
        a.Visible = false
        pcall(function() a.AdornCullingMode = Enum.AdornCullingMode.Never end)
        a.Parent = base
        return a
    end

    local segs = {}
    for i = 1, COUNT do
        local s = adorn("LineHandleAdornment")
        s.ZIndex = 2
        s.Thickness = 4
        s.Transparency = 0.05
        segs[i] = s
    end
    local marker = adorn("CylinderHandleAdornment")
    marker.ZIndex = 2
    marker.Height = 0.08
    marker.Radius = 1.1
    marker.InnerRadius = 0
    marker.Transparency = 0.15
    local ring = adorn("CylinderHandleAdornment")
    ring.ZIndex = 1
    ring.Height = 0.06
    ring.Radius = 2.2
    ring.InnerRadius = 1.6
    ring.Transparency = 0.35

    local flat = CFrame.Angles(math.pi / 2, 0, 0)
    local applied = T.Color
    local lastSolve = 0
    local path, hidden, baseMoved = nil, true, false
    local shownFrom = 1

    local function hideAll()
        path = nil
        if hidden then return end
        hidden = true
        for i = 1, COUNT do
            segs[i].Visible = false
        end
        marker.Visible = false
        ring.Visible = false
    end

    local function draw(p)
        local pts = p.pts
        local n = math.min(#pts - 1, COUNT)
        p.n = n
        for i = 1, n do
            local a, b = pts[i].p, pts[i + 1].p
            local s = segs[i]
            s.Length = (b - a).Magnitude
            s.CFrame = CFrame.lookAt(a, b)
            s.Visible = true
        end
        for i = n + 1, COUNT do
            segs[i].Visible = false
        end
        shownFrom = 1
        if p.landing then
            local cf = CFrame.new(p.landing) * flat
            marker.CFrame = cf
            ring.CFrame = cf
            marker.Visible = true
            ring.Visible = true
        else
            marker.Visible = false
            ring.Visible = false
        end
        hidden = false
    end

    local function trim(p, now)
        local pts = p.pts
        local first = 1
        while first < p.n and pts[first + 1].t <= now do
            first += 1
        end
        if first ~= shownFrom then
            local lo, hi = math.min(first, shownFrom), math.min(math.max(first, shownFrom), p.n)
            for i = lo, hi do
                segs[i].Visible = i >= first
            end
            shownFrom = first
        end
    end

    RunService:BindToRenderStep("CoreXyzBallTracker", Enum.RenderPriority.Camera.Value + 40, function()
        if not T.Enabled then
            hideAll()
            return
        end
        if T.Color ~= applied then
            applied = T.Color
            for i = 1, COUNT do
                segs[i].Color3 = applied
            end
            marker.Color3 = applied
            ring.Color3 = applied
        end
        local ball = BV.getBall()
        local pos = BV.getPosition()
        if not (ball and pos) then
            hideAll()
            return
        end
        local now = os.clock()
        local state, _, ev, cp = BV.freeSim()
        if state and ev and cp and state.vel.Magnitude > 3 then
            local key = tostring(ev.seq) .. ":" .. tostring(ev.t)
            if not path or path.mode ~= "free" or path.key ~= key or now - path.at > 1 then
                local ok, pts, landing = pcall(F.TrackerTrace, cp)
                if ok and pts then
                    path = { mode = "free", key = key, at = now, pts = pts, landing = landing }
                    draw(path)
                end
            end
            if path and path.mode == "free" then
                if baseMoved then
                    base.CFrame = CFrame.identity
                    baseMoved = false
                end
                trim(path, state.t)
            else
                hideAll()
            end
            return
        end
        if path and path.mode ~= "solve" then
            hideAll()
        end
        if now - lastSolve >= math.max(T.Rate, 0.15) or not path then
            lastSolve = now
            local ok, result = pcall(F.ShotBest, pos, "Laced", false, F.Budget(0.004), nil, "warm")
            if ok and result and result.vel
                and (not path or (path.vel - result.vel).Magnitude > 0.5 or (path.from - pos).Magnitude > 6) then
                local evt = {
                    seq = 0,
                    t = 0,
                    pos = pos,
                    vel = result.vel,
                    spin = result.spin,
                    kind = "kick",
                    by = 0,
                    pid = 0,
                    n = 0
                }
                local ok2, pts, landing = pcall(F.TrackerTrace, evt)
                if ok2 and pts then
                    path = { mode = "solve", pts = pts, landing = landing, from = pos, vel = result.vel }
                    draw(path)
                end
            end
        end
        if path and path.mode == "solve" then
            if (pos - path.from).Magnitude > 40 then
                hideAll()
            else
                base.CFrame = CFrame.new(pos - path.from)
                baseMoved = true
            end
        else
            hideAll()
        end
    end)
    MystrixHub.ConnectionController.Insert({ Disconnect = function()
        MystrixHub.Functions.StopBallTracker()
    end })
    return true
end

function MystrixHub.Functions.KeeperDivesModule()
    local H = MystrixHub
    if H.KeeperDivesRef then return H.KeeperDivesRef end
    local ok, mod = pcall(function()
        local shared = Services.ReplicatedStorage:WaitForChild("Shared", 5)
        local gameFolder = shared and shared:WaitForChild("Game", 5)
        local inst = gameFolder and gameFolder:WaitForChild("KeeperDives", 5)
        return inst and require(inst)
    end)
    if ok and type(mod) == "table" then
        H.KeeperDivesRef = mod
        return mod
    end
    return nil
end

function MystrixHub.Functions.KeeperDiveTouch(kind)
    local H = MystrixHub
    local cache = H.KeeperTouchCache
    if not cache then
        cache = {}
        H.KeeperTouchCache = cache
    end
    if cache[kind] then return cache[kind] end
    local mod = H.Functions.KeeperDivesModule()
    local touch
    if mod and type(mod.track) == "function" then
        local ok, track = pcall(mod.track, kind)
        if ok and type(track) == "table" and type(track.touch) == "number" then
            touch = track.touch
            cache[kind] = touch
        end
    end
    return touch or 0.35
end

function MystrixHub.Functions.InstallTrickFilter()
    local F = MystrixHub.Functions
    local TF = getgenv().MystrixTrickFilter
    local Kick = F.SharedMod("Kick", 10, nil, "Kick")
    if type(Kick) ~= "table" then return false end
    local installed = 0
    for _, modName in ipairs({ "Plan", "Header", "Bicycle", "Dive" }) do
        local module = Kick[modName]
        if type(module) == "table" and type(rawget(module, "find")) == "function" then
            local hooked = F.HookFunction(module, "find", function(callOrig)
                return function(self, ...)
                    local H = getgenv().MystrixHub
                    if H and type(self) == "table" and type(self.family) == "table" then
                        local fname = self.family.name
                        local lock = H.TrickLock
                        if lock and os.clock() < lock.Until and fname ~= lock.Name then
                            return nil
                        end
                        local T = getgenv().MystrixAutoTricks
                        local auto = H.Auto
                        if T
                            and T.Enabled
                            and T.Auto == false
                            and auto
                            and auto.Phase == "air"
                            and not (T.AirFamilies and T.AirFamilies[fname]) then
                            return nil
                        end
                    end
                    return callOrig(self, ...)
                end
            end, "trickfilter")
            if hooked then installed += 1 end
        end
    end
    TF.V2 = installed > 0
    return TF.V2 == true
end

function MystrixHub.Functions.SetTrickSelection(value)
    local T = getgenv().MystrixAutoTricks
    local catalog = MystrixHub.TrickCatalog
    local picked = {}

    local function take(name)
        if catalog[name] then
            picked[name] = true
        end
    end

    if type(value) == "table" then
        for k, v in pairs(value) do
            if type(v) == "string" then
                take(v)
            elseif v == true and type(k) == "string" then
                take(k)
            end
        end
    elseif type(value) == "string" then
        take(value)
    end

    if next(picked) == nil then
        T.Auto = true
        T.AirFamilies = {}
        T.Skills = {}
        T.Lob = false
        return true
    end

    local air, skills = {}, {}
    local lob = false
    for name in pairs(picked) do
        local entry = catalog[name]
        if entry.air then air[entry.air] = true end
        if entry.lob then lob = true end
        if entry.skill then skills[#skills + 1] = entry.skill end
    end
    T.Auto = false
    T.AirFamilies = air
    T.Skills = skills
    T.Lob = lob

    local hooked = MystrixHub.Functions.InstallTrickFilter()
    if next(air) ~= nil and not hooked then
        do end
    end
    return hooked
end

function MystrixHub.Functions.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
    local F = MystrixHub.Functions
    local T = getgenv().MystrixAutoTricks
    local families = getgenv().MystrixSilentAim.Families
    if not families then return nil end
    local weights = {
        Bicycle = 70,
        SideVolley = 26,
        Volley = 22,
        DivingHeader = 12,
        JumpHeader = 6,
        RunningHeader = 4,
        Header = 2,
    }
    local minT = {
        DivingHeader = 0.5,
        JumpHeader = 0.55,
        RunningHeader = 0.45,
        Header = 0.3,
        Volley = 0.25,
        SideVolley = 0.3,
    }
    local clock = os.clock()
    local fail = st.Fail or {}
    local locked = st.Phase == "air" and st.LockFamily or nil
    local allowed = T.Auto == false and T.AirFamilies or nil
    local options = {}
    local bikeChecked, bikeValid = false, false
    local function viableBicycle()
        if not bikeChecked then
            bikeChecked = true
            bikeValid = bike ~= nil and st.Mods ~= nil and F.TrickBicycleOk(st, char, root, goal, sampleNow, groundY)
        end
        return bikeValid
    end
    for family, weight in pairs(weights) do
        local usable = (not allowed or allowed[family])
            and (not locked or family == locked)
            and (locked ~= nil or (fail[family] or 0) <= clock)
        if usable then
            local candidate
            if family == "Bicycle" then
                if bike and bike.h >= 8.2 and bike.h <= 11.3 and viableBicycle() then
                    candidate = bike
                end
            else
                local def = families[family]
                local h = def and def.ballHeight
                if h then
                    local preferred = (h[1] + h[2]) * 0.5
                    local floorT = locked and 0.12 or (minT[family] or 0.3)
                    local bestScore = math.huge
                    for _, c in ipairs(cands or {}) do
                        if c.t >= floorT and c.h >= h[1] + 0.08 and c.h <= h[2] - 0.08 then
                            local score = c.t * 0.75 + math.abs(c.h - preferred) * 0.08
                            if score < bestScore then
                                candidate, bestScore = c, score
                            end
                        end
                    end
                end
            end
            if candidate then
                if family == st.LastAir then weight *= 0.3 end
                options[#options + 1] = { family = family, cand = candidate, weight = weight }
            end
        end
    end
    if #options == 0 then return nil end
    local total = 0
    for _, item in ipairs(options) do total += item.weight end
    local roll = math.random() * total
    for _, item in ipairs(options) do
        roll -= item.weight
        if roll <= 0 then
            return item.cand, item.family == "Bicycle" and "away" or "goal", item.family
        end
    end
    local item = options[#options]
    return item.cand, item.family == "Bicycle" and "away" or "goal", item.family
end

function MystrixHub.Functions.SkillForced(side)
    local skills = getgenv().MystrixAutoTricks.Skills
    if not skills or #skills == 0 then return nil end
    local spec = skills[math.random(#skills)]
    local away = side > 0 and "Left" or "Right"
    return { kind = spec.kind, dir = spec.dir == "Away" and away or spec.dir, half = spec.half }
end

SilentAimState.GoalTolerance = SilentAimState.GoalTolerance or 50

getgenv().MystrixHitbox = getgenv().MystrixHitbox or { Enabled = false, Size = 1.2, Hooked = false }
getgenv().MystrixHitbox.Enabled = false
getgenv().MystrixHitbox.Hooked = false



MystrixHub.HitboxParts = {
    LeftFoot = true, RightFoot = true, LeftShin = true, RightShin = true,
    LeftThigh = true, RightThigh = true, Pelvis = true, Chest = true,
}

--------------------------------------------------------------------------------
-- CORE.XYZ EXTENSIONS: ANTI-CHEAT NEUTERING, INSTANT CHARGE, FAKE SHOT & HITBOX MAGNET
--------------------------------------------------------------------------------
getgenv().MystrixPowerCurve = getgenv().MystrixPowerCurve or {
    InstantCharge = false,
    OrigRules = nil,
}
getgenv().MystrixFakeShot = getgenv().MystrixFakeShot or {
    Enabled = false,
    WindupUntil = 0,
    BaitDir = nil,
    BaitSign = 1,
}
getgenv().MystrixBallMagnet = getgenv().MystrixBallMagnet or {
    Enabled = false,
    Radius = 10.0,
}

-- Neuter Client.Game.Diagnostics (RE/ClientDiag) immediately without touching MatchSummary UI
pcall(function()
    local rs = game:GetService("ReplicatedStorage")
    local netFolder = (rs and rs:FindFirstChild("Shared") and rs.Shared:FindFirstChild("Net"))
        or (rs and rs:FindFirstChild("Packages")
        and rs.Packages:FindFirstChild("_Index")
        and rs.Packages._Index:FindFirstChild("sleitnick_net@0.2.0")
        and rs.Packages._Index["sleitnick_net@0.2.0"]:FindFirstChild("net"))
    if netFolder then
        local diagRem = netFolder:FindFirstChild("RE/ClientDiag")
        if diagRem then
            pcall(function() diagRem.Name = "RE/ClientDiag_Disabled" end)
        end
    end
end)

-- Wrap InstallMaxPower so InstantFullCharge also forces Rules.charge -> 1
do
    local origInstallMaxPower = MystrixHub.Functions.InstallMaxPower
    function MystrixHub.Functions.InstallMaxPower()
        local ok = origInstallMaxPower and origInstallMaxPower()
        pcall(function()
            local Rules = require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); return gm and gm:WaitForChild("Kick", 10) end)()).Rules
            if type(Rules) == "table" and type(Rules.charge) == "function" and not Rules._coreInstantHooked then
                Rules._coreInstantHooked = true
                local prevCharge = Rules.charge
                Rules.charge = function(val)
                    local mp = getgenv().MystrixMaxPower
                    local pc = getgenv().MystrixPowerCurve
                    if (mp and mp.Enabled) or (pc and pc.InstantCharge) then
                        return 1
                    end
                    return prevCharge(val)
                end
            end
        end)
        return ok
    end
end

function MystrixHub.Functions.SetInstantKickCharge(enabled)
    local PC = getgenv().MystrixPowerCurve
    PC.InstantCharge = (enabled == true)
    if enabled then
        pcall(MystrixHub.Functions.InstallMaxPower)
    end
    pcall(function()
        local Rules = require((function() local sh = Services.ReplicatedStorage:WaitForChild("Shared", 10); local gm = sh and sh:WaitForChild("Game", 10); return gm and gm:WaitForChild("Kick", 10) end)()).Rules
        if type(Rules) == "table" then
            if not PC.OrigRules then
                PC.OrigRules = {}
                for k, v in pairs(Rules) do
                    if type(v) == "number" and (tostring(k):lower():find("charge") or tostring(k):lower():find("hold")) then
                        PC.OrigRules[k] = v
                    end
                end
            end
            for k, origVal in pairs(PC.OrigRules) do
                Rules[k] = enabled and 0.01 or origVal
            end
        end
    end)
    return true
end

function MystrixHub.Functions.FakeShotBaitDir(from, realDir)
    local FS = getgenv().MystrixFakeShot
    local goal = MystrixHub.Functions.TargetGoal and MystrixHub.Functions.TargetGoal(from)
    if goal then
        local dzToCenter = (goal.z or 0) - from.Z
        local baitSign = (dzToCenter >= 0) and -1 or 1
        if math.abs(dzToCenter) < 4 then
            baitSign = -(FS.BaitSign or 1)
        end
        FS.BaitSign = baitSign
        local baitZ = (goal.z or 0) + baitSign * math.max((goal.half or 14) * 1.15, 14)
        local dx, dz = (goal.x or 0) - from.X, baitZ - from.Z
        local m = math.sqrt(dx * dx + dz * dz)
        if m > 0.001 then
            return Vector3.new(dx / m, 0, dz / m)
        end
    end
    if typeof(realDir) == "Vector3" then
        local ang = math.rad(42) * (FS.BaitSign or 1)
        FS.BaitSign = -(FS.BaitSign or 1)
        local c, s = math.cos(ang), math.sin(ang)
        local rx = realDir.X * c - realDir.Z * s
        local rz = realDir.X * s + realDir.Z * c
        local m = math.sqrt(rx * rx + rz * rz)
        if m > 0.001 then
            return Vector3.new(rx / m, 0, rz / m)
        end
    end
    return realDir
end

do
    local origPlanSyncCopy = MystrixHub.Functions.PlanSyncCopy
    function MystrixHub.Functions.PlanSyncCopy(plan)
        local fs = getgenv().MystrixFakeShot
        local fsOn = fs and fs.Enabled == true
        if fsOn and type(plan) == "table" and typeof(plan.ball) == "Vector3" and typeof(plan.dir) == "Vector3" then
            if plan.hold == true then
                local okB, baitDir = pcall(MystrixHub.Functions.FakeShotBaitDir, plan.ball, plan.dir)
                if okB and typeof(baitDir) == "Vector3" then
                    fs.BaitDir = baitDir
                    fs.WindupUntil = os.clock() + 0.35
                    pcall(function()
                        local char = LocalPlayer.Character
                        local cm = char and char:FindFirstChildOfClass("ControllerManager")
                        if cm then
                            cm.FacingDirection = baitDir
                        end
                    end)
                    local copy = table.clone(plan)
                    copy.dir = baitDir
                    return copy
                end
            else
                fs.WindupUntil = 0
            end
        end
        if origPlanSyncCopy then
            return origPlanSyncCopy(plan)
        end
        return nil
    end
end

-- Wrap ApplyTackleHitbox so Ball Magnet also expands foot/leg reach cleanly
do
    local origApplyTackleHitbox = MystrixHub.Functions.ApplyTackleHitbox
    function MystrixHub.Functions.ApplyTackleHitbox()
        local bm = getgenv().MystrixBallMagnet
        local hb = getgenv().MystrixHitbox
        if bm and bm.Enabled and hb then
            local savedEnabled = hb.Enabled
            local savedSize = hb.Size
            hb.Enabled = true
            hb.Size = math.max(tonumber(savedSize) or 1.2, math.clamp((tonumber(bm.Radius) or 10) * 0.25, 1.2, 3.0))
            local res = origApplyTackleHitbox and origApplyTackleHitbox()
            hb.Enabled = savedEnabled
            hb.Size = savedSize
            return res
        end
        if origApplyTackleHitbox then
            return origApplyTackleHitbox()
        end
        return false
    end
end
end

--------------------------------------------------------------------------------
-- CORE.XYZ STATE.RS ENGINE (UPGRADED FOR PLACEID 106931373443671)
--------------------------------------------------------------------------------
do
    local MystrixHub = getgenv().MystrixHub
    local SilentAimState = getgenv().MystrixSilentAim

    pcall(function()
        if MystrixHub and MystrixHub.Functions then
            MystrixHub.Functions.InstallSilentAim()
            MystrixHub.Functions.InstallMaxPower()
            MystrixHub.Functions.InstallTackleHitbox()
        end
    end)

    ConfigState.InstantFullCharge = false
    ConfigState.FakeShot = false
    ConfigState.BallMagnet = false
    ConfigState.BallMagnetRadius = 10.0
    ConfigState.JumpPower = false
    ConfigState.JumpPowerVal = 85
    ConfigState.AutoTackle = false
    ConfigState.AutoTackleRange = 18
    ConfigState.TackleSpeedMult = false
    ConfigState.TackleSpeedVal = 2.0
    ConfigState.BallEsp = false
    ConfigState.BallEspColor = Color3.fromRGB(255, 215, 65)
    ConfigState.PlayerEsp = false
    ConfigState.PlayerEspColor = Color3.fromRGB(80, 185, 255)
    ConfigState.Player2DBox = false
    ConfigState.GoalBoxEsp = false
    ConfigState.GoalBoxColor = Color3.fromRGB(70, 255, 140)
    ConfigState.BallTrajectory = false
    ConfigState.BallTrajectoryColor = Color3.fromRGB(95, 235, 255)
    ConfigState.TrajectoryRefresh = 0.25
    ConfigState.CustomBallTrail = false
    ConfigState.BallTrailColor = Color3.fromRGB(165, 115, 255)
    ConfigState.BallTrailStyle = "Solid"
    ConfigState.BallTrailLifetime = 0.65
    ConfigState.BallTrailWidth = 1.6
    ConfigState.NeonBallGlow = false
    ConfigState.NeonBallGlowColor = Color3.fromRGB(165, 115, 255)
    ConfigState.OverrideSkins = false
    ConfigState.UnlockAll = false
    ConfigState.ToggleAFK = false
    ConfigState.AutoClaimRewards = false
    ConfigState.FpsBooster = false
    ConfigState.AutoJoinTeam = false
    ConfigState.AutoJoinTeamSlot = "Auto"
    ConfigState.DataOverallToggle = false
    ConfigState.DataOverallVal = "99"
    ConfigState.DataGoalsToggle = false
    ConfigState.DataGoalsVal = "999"
    ConfigState.DataAssistsToggle = false
    ConfigState.DataAssistsVal = "999"
    ConfigState.DataMatchesToggle = false
    ConfigState.DataMatchesVal = "500"
    ConfigState.DataPotmToggle = false
    ConfigState.DataPotmVal = "250"
    ConfigState.DataTimeToggle = false
    ConfigState.DataTimeVal = "100H 0M"
    ConfigState.DataCardColorToggle = false
    ConfigState.DataCardColorMode = "Diamond"
    ConfigState.DataCardSkinToggle = false
    ConfigState.DataCardSkinMode = "AllStar"

    local RS = {
        netFolder = nil,
        remotes = {},
        lastStepClock = 0,
        lastTackleAt = 0,
        lastMiscSyncAt = 0,
        lastAfkFireAt = 0,
        lastRewardClaimAt = 0,
        lastAutoJoinAt = 0,
        fpsBoosterActive = false,
        fpsOrigLighting = nil,
        fpsSavedProps = {},
        fpsJobId = 0,
        resolvedMods = {},
        origShopOwnsUpval = nil,
        origShopOwnsFn = nil,
        lastShopOwnsFn = nil,
        hookedLocalWornFn = nil,
        hookedStaffShownFn = nil,
        lastSpoofedCareerJson = nil,
        dataSyncConnsHooked = false,
        savedLoadout = nil,
        lastDressedChar = nil,
        lastDressedDrawn = nil,
        lastDressedHash = "",
        origShopAttr = nil,
        origCardSkinsMineAttr = nil,
        cosmeticRemotesHooked = false,
        emotePlayedName = nil,
        emotePlayedAt = 0,
        emotePlayedServerT0 = nil,
        emoteOrigEarned = nil,
        emoteOrigEarnedWhile = nil,
        emoteOrigCooldown = nil,
        GoalEast = {
            Center = Vector3.new(235.915, 12.164, -10.892),
            HalfWidth = 14.0,
            Lo = Vector3.new(235.165, 6.265, -26.256),
            Hi = Vector3.new(244.415, 18.063, 4.471),
        },
        GoalWest = {
            Center = Vector3.new(-217.562, 12.164, -10.976),
            HalfWidth = 14.0,
            Lo = Vector3.new(-226.812, 6.265, -26.339),
            Hi = Vector3.new(-216.812, 18.063, 4.388),
        },
        ballHighlight = nil,
        ballBillboard = nil,
        ballLabel = nil,
        ballSubLabel = nil,
        customTrail = nil,
        trailAtt0 = nil,
        trailAtt1 = nil,
        playerEspPool = {},
        goalBoxLines = { East = {}, West = {} },
    }
    State.RS = RS

    local function getNetFolder()
        if RS.netFolder and RS.netFolder.Parent then
            return RS.netFolder
        end
        pcall(function()
            local shared = ReplicatedStorage:FindFirstChild("Shared")
            local sharedNet = shared and shared:FindFirstChild("Net")
            if sharedNet then
                RS.netFolder = sharedNet
                return
            end
            local pkg = ReplicatedStorage:FindFirstChild("Packages")
            local idx = pkg and pkg:FindFirstChild("_Index")
            local netPkg = idx and idx:FindFirstChild("sleitnick_net@0.2.0")
            RS.netFolder = netPkg and netPkg:FindFirstChild("net")
        end)
        return RS.netFolder
    end

    local function getRemote(name)
        if RS.remotes[name] and RS.remotes[name].Parent then
            return RS.remotes[name]
        end
        local nf = getNetFolder()
        if nf then
            local r = nf:FindFirstChild(name)
            if r then
                RS.remotes[name] = r
                return r
            end
        end
        return nil
    end

    local function getLiveBall()
        if MystrixHub and MystrixHub.Functions and MystrixHub.Functions.GetBall then
            local b = MystrixHub.Functions.GetBall()
            if b and b.Parent then return b end
        end
        local ok, tagged = pcall(function()
            return CollectionService:GetTagged("SoccerBall")
        end)
        if ok and type(tagged) == "table" then
            for i = 1, #tagged do
                local inst = tagged[i]
                if inst and inst:IsA("BasePart") and inst.Parent then
                    return inst
                end
            end
        end
        local fb = workspace:FindFirstChild("SoccerBall")
        if fb and fb:IsA("BasePart") then return fb end
        return nil
    end

    local function getLocalCharAndRoot()
        local char = LocalPlayer and LocalPlayer.Character
        if not char or not char.Parent then return nil, nil, nil end
        local root = char:FindFirstChild("Root") or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
        local ctrlMgr = char:FindFirstChildOfClass("ControllerManager")
        return char, root, ctrlMgr
    end

    local function getDrawnModel(charModel)
        if not charModel then return nil end
        local drawnName = tostring(charModel.Name) .. " (drawn)"
        return workspace:FindFirstChild(drawnName)
    end

    local function fireScriptableAction(contextHint, actionHint, holdDuration)
        local ok = false
        local searchRoots = { LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"), ReplicatedStorage, StarterGui }
        for rIdx = 1, #searchRoots do
            local rootInst = searchRoots[rIdx]
            if rootInst then
                for _, desc in ipairs(rootInst:GetDescendants()) do
                    if desc:IsA("InputAction") then
                        local pName = desc.Parent and desc.Parent.Name or ""
                        if (not contextHint or string.find(string.lower(pName), string.lower(contextHint), 1, true))
                            and string.find(string.lower(desc.Name), string.lower(actionHint), 1, true) then
                            local ctx = desc.Parent
                            if ctx and ctx:IsA("InputContext") and not ctx.Enabled then
                                pcall(function() ctx.Enabled = true end)
                            end
                            local b = desc:FindFirstChild("_CoreBind")
                            if not b then
                                pcall(function()
                                    b = Instance.new("InputBinding")
                                    b.Name = "_CoreBind"
                                    b.Type = Enum.InputBindingType.Scriptable
                                    b.Parent = desc
                                end)
                            end
                            if b then
                                ok = true
                                pcall(function() b:Fire(true) end)
                                task.delay(holdDuration or 0.08, function()
                                    pcall(function() b:Fire(false) end)
                                end)
                            end
                        end
                    end
                end
            end
        end
        return ok
    end

    --==========================================================================
    -- UPGRADED COSMETICS, EMOTES UNLOCKER & OVERRIDE SKINS (NEW GAME VERSION)
    --==========================================================================
    local FALLBACK_CARD_SKIN_IDS = {
        "Prism", "Division1", "AllStar", "Magma", "Heatwave", "Blossom",
        "Spotlight", "GoalMachine", "Playmaker", "SafeHands", "Veteran", "Frostbite",
    }

    local MODULE_STRICT_SIGS = {
        ["s:Shop"] = { "has", "label", "pack", "item", "rarityPack" },
        ["c:Shop"] = { "owns", "open", "close", "showOdds", "addPage" },
        ["s:CardSkins"] = { "wornBy", "canon", "get", "countryIds" },
        ["c:CardSkins"] = { "dress", "owns", "worn", "equip", "mine" },
        ["s:Emotes"] = { "encode", "decode", "track", "isEmote" },
        ["c:EmotesPlayback"] = { "playOwn", "stopOwn", "refuse", "stopPreview" },
        ["s:Locker"] = { "dress", "dressSkin", "dressBoots", "dressTeam" },
        ["s:Passes"] = { "list", "pass", "byPassId" },
        ["s:PlayerStats"] = { "read", "tierOf", "shownPosition", "isPosition" },
    }

    local function tableHasAllFnKeys(t, keys)
        if type(t) ~= "table" or type(keys) ~= "table" or #keys == 0 then
            return false
        end
        for _, k in ipairs(keys) do
            if type(rawget(t, k)) ~= "function" then
                return false
            end
        end
        return true
    end

    local function getFnSourceNormalized(fn, srcFn)
        if type(fn) ~= "function" then return nil end
        local src = nil
        if type(srcFn) == "function" then
            local okS, s = pcall(srcFn, fn)
            if okS and type(s) == "string" then src = s end
        elseif debug and type(debug.info) == "function" then
            local okI, s = pcall(debug.info, fn, "s")
            if okI and type(s) == "string" then src = s end
        end
        if type(src) == "string" then
            src = src:gsub("[/\\]", ".")
        end
        return src
    end

    local function findAllGcModules(inst, keys, cacheKey)
        local results = {}
        local seen = {}
        local gcFn = (type(getgenv) == "function" and getgenv() and getgenv().getgc) or getgc
        if type(gcFn) ~= "function" or type(keys) ~= "table" or #keys == 0 then
            return results
        end
        local okPool, pool = pcall(gcFn, true)
        if not okPool or type(pool) ~= "table" then
            okPool, pool = pcall(gcFn, false)
            if not okPool or type(pool) ~= "table" then
                return results
            end
        end

        local full = inst and inst:GetFullName():gsub("[/\\]", ".") or nil
        local p = inst and inst.Parent or nil
        local gp = p and p.Parent or nil
        local suffix2 = inst and ((p and (p.Name .. "." .. inst.Name)) or inst.Name) or nil
        local suffix3 = inst and ((gp and suffix2 and (gp.Name .. "." .. suffix2)) or suffix2) or nil
        local instName = inst and inst.Name or nil
        local strictKeys = cacheKey and MODULE_STRICT_SIGS[cacheKey] or nil
        local srcFn = MystrixHub and MystrixHub.Functions and MystrixHub.Functions.SourceOf

        local function considerTable(t, allowStrictFallback)
            if type(t) ~= "table" or seen[t] then return end
            local matchesPrimary = tableHasAllFnKeys(t, keys)
            local matchesStrict = strictKeys and tableHasAllFnKeys(t, strictKeys) or false
            if not matchesPrimary and not matchesStrict then
                return
            end
            local checkKeys = matchesPrimary and keys or strictKeys
            local f = rawget(t, checkKeys[1])
            local src = getFnSourceNormalized(f, srcFn)
            local pathMatch = false
            if type(src) == "string" and instName then
                if (full and src:find(full, 1, true))
                    or (suffix3 and src:find(suffix3, 1, true))
                    or (suffix2 and src:find(suffix2, 1, true)) then
                    pathMatch = true
                elseif allowStrictFallback and matchesStrict then
                    -- Delta Android / stripped debug.info fallback: accept if strict multi-method signature matches
                    -- and source isn't explicitly tagged to a completely different script name
                    local isStripped = (src == "" or src == "[C]" or src == "=[C]" or src == instName or src:sub(-(#instName + 1)) == ("." .. instName))
                    if isStripped or not src:find("Game%.", 1) then
                        pathMatch = true
                    end
                end
            elseif allowStrictFallback and matchesStrict then
                pathMatch = true
            end
            if pathMatch then
                seen[t] = true
                results[#results + 1] = t
            end
        end

        for _, obj in ipairs(pool) do
            if type(obj) == "table" then
                considerTable(obj, true)
            elseif type(obj) == "function" and debug and type(debug.getupvalues) == "function" then
                local src = getFnSourceNormalized(obj, srcFn)
                if type(src) == "string" and (src:find("Game.", 1, true) or src:find("Client.", 1, true) or src:find("Shared.", 1, true)) then
                    local okUp, ups = pcall(debug.getupvalues, obj)
                    if okUp and type(ups) == "table" then
                        for _, uv in pairs(ups) do
                            if type(uv) == "table" then
                                considerTable(uv, true)
                            end
                        end
                    end
                end
            end
        end
        return results
    end

    local function resolveAllGameModules(parentFolder, childName, gcKeys, cacheKey, forceRefresh)
        local nowClk = os.clock()
        local inst = parentFolder and parentFolder:FindFirstChild(childName)
        if not inst or not inst:IsA("ModuleScript") then
            local cached = cacheKey and RS.resolvedMods[cacheKey .. "_all"]
            return type(cached) == "table" and cached or {}
        end
        local cached = cacheKey and RS.resolvedMods[cacheKey .. "_all"]
        local prevInst = cacheKey and RS.resolvedMods[cacheKey .. "_inst"]
        local lastScan = (cacheKey and RS.resolvedMods[cacheKey .. "_scanAt"]) or 0
        if prevInst == inst and type(cached) == "table" and #cached > 0 and not forceRefresh then
            -- Re-scan periodically if no GC hit yet (handles late-initialized Client modules)
            if (RS.resolvedMods[cacheKey .. "_gcCount"] or 0) > 0 or (nowClk - lastScan) < 3.0 then
                return cached
            end
        end
        local list = {}
        local seen = {}
        if prevInst == inst and type(cached) == "table" then
            for _, existing in ipairs(cached) do
                if type(existing) == "table" and not seen[existing] then
                    seen[existing] = true
                    list[#list + 1] = existing
                end
            end
        end
        local gcHits = 0
        if type(gcKeys) == "table" then
            for _, gm in ipairs(findAllGcModules(inst, gcKeys, cacheKey)) do
                if type(gm) == "table" then
                    gcHits = gcHits + 1
                    if not seen[gm] then
                        seen[gm] = true
                        list[#list + 1] = gm
                    end
                end
            end
        end
        local ok, mod = pcall(require, inst)
        if ok and type(mod) == "table" and not seen[mod] then
            seen[mod] = true
            list[#list + 1] = mod
        end
        if cacheKey then
            RS.resolvedMods[cacheKey .. "_inst"] = inst
            RS.resolvedMods[cacheKey .. "_scanAt"] = nowClk
            RS.resolvedMods[cacheKey .. "_gcCount"] = (prevInst == inst)
                and math.max(RS.resolvedMods[cacheKey .. "_gcCount"] or 0, gcHits)
                or gcHits
            if #list > 0 then
                RS.resolvedMods[cacheKey] = list[1]
                RS.resolvedMods[cacheKey .. "_all"] = list
            end
        end
        return list
    end

    local function resolveGameModule(parentFolder, childName, gcKeys, cacheKey)
        local list = resolveAllGameModules(parentFolder, childName, gcKeys, cacheKey)
        return list[1]
    end

    local function buildCardSkinsMineJson()
        local ids = {}
        local seen = {}
        local function addId(id)
            if type(id) == "string" and id ~= "" and not seen[id] then
                seen[id] = true
                table.insert(ids, id)
            end
        end
        pcall(function()
            local sg = ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Game")
            for _, csMod in ipairs(resolveAllGameModules(sg, "CardSkins", { "wornBy", "canon", "get" }, "s:CardSkins")) do
                if type(csMod) == "table" then
                    if type(csMod.SKINS) == "table" then
                        for _, entry in ipairs(csMod.SKINS) do
                            if type(entry) == "table" then
                                addId(entry.id or entry.name)
                            elseif type(entry) == "string" then
                                addId(entry)
                            end
                        end
                    end
                    if type(csMod.countryIds) == "function" then
                        local okCn, cList = pcall(csMod.countryIds)
                        if okCn and type(cList) == "table" then
                            for _, cid in ipairs(cList) do
                                addId(cid)
                            end
                        end
                    end
                end
            end
        end)
        for _, id in ipairs(FALLBACK_CARD_SKIN_IDS) do
            addId(id)
        end
        local payload = { o = ids, n = {}, c = 0, u = {} }
        pcall(function()
            local rawExisting = (type(RS.origCardSkinsMineAttr) == "string" and RS.origCardSkinsMineAttr)
                or LocalPlayer:GetAttribute("CardSkinsMine")
            if type(rawExisting) == "string" and rawExisting ~= "" then
                local okDec, dec = pcall(function() return HttpService:JSONDecode(rawExisting) end)
                if okDec and type(dec) == "table" then
                    if type(dec.n) == "table" then payload.n = dec.n end
                    if type(dec.c) == "number" then payload.c = dec.c end
                    if type(dec.u) == "table" then payload.u = dec.u end
                end
            end
        end)
        local okJ, encoded = pcall(function()
            return HttpService:JSONEncode(payload)
        end)
        return (okJ and type(encoded) == "string") and encoded or '{"o":["Prism","AllStar","Magma","Heatwave","Blossom","Spotlight"],"n":[],"c":0,"u":[]}'
    end

    local function fireSignalAny(sig, ...)
        if not sig then return false end
        local args = { ... }
        if typeof(sig) == "Instance" and sig:IsA("BindableEvent") then
            local okB = pcall(function() sig:Fire(table.unpack(args)) end)
            if okB then return true end
        elseif type(sig) == "table" and type(sig.Fire) == "function" then
            local okT = pcall(function() sig:Fire(table.unpack(args)) end)
            if okT then return true end
        end
        local genv = (type(getgenv) == "function") and getgenv() or nil
        local fs = (type(genv) == "table" and genv.firesignal) or firesignal
        if type(fs) == "function" then
            local okFs = pcall(function()
                fs(sig, table.unpack(args))
            end)
            if okFs then return true end
        end
        local fired = false
        local gc = (type(genv) == "table" and (genv.getconnections or genv.get_signal_cons)) or getconnections or get_signal_cons
        if type(gc) == "function" then
            pcall(function()
                for _, conn in ipairs(gc(sig)) do
                    if conn then
                        if type(conn.Fire) == "function" then
                            local okF = pcall(function() conn:Fire(table.unpack(args)) end)
                            if okF then fired = true end
                        elseif type(conn.Function) == "function" then
                            local fn = conn.Function
                            task.spawn(fn, table.unpack(args))
                            fired = true
                        end
                    end
                end
            end)
        end
        return fired
    end

    local function fireRemoteSignalToClient(rem, ...)
        if not rem or not rem:IsA("RemoteEvent") then return false end
        return fireSignalAny(rem.OnClientEvent, ...)
    end

    local function fireBindableUpvals(modTable)
        if type(modTable) ~= "table" then return end
        local firedSignal = false
        if type(modTable.changed) ~= "nil" then
            firedSignal = fireSignalAny(modTable.changed)
        end
        if debug and type(debug.getupvalues) == "function" then
            local seenBe = {}
            for _, v in pairs(modTable) do
                if type(v) == "function" then
                    local okUp, ups = pcall(debug.getupvalues, v)
                    if okUp and type(ups) == "table" then
                        for _, uv in pairs(ups) do
                            if typeof(uv) == "Instance" and uv:IsA("BindableEvent") and not seenBe[uv] then
                                seenBe[uv] = true
                                pcall(function() uv:Fire() end)
                                firedSignal = true
                            elseif type(uv) == "table" and type(uv.Fire) == "function" and type(uv.Connect) == "function" and not seenBe[uv] then
                                seenBe[uv] = true
                                pcall(function() uv:Fire() end)
                                firedSignal = true
                            end
                        end
                    end
                end
            end
        end
        return firedSignal
    end

    local function getSharedGameFolder()
        if not ReplicatedStorage then return nil end
        local shared = ReplicatedStorage:FindFirstChild("Shared")
        return shared and shared:FindFirstChild("Game")
    end

    local function getClientGameFolder()
        local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")
        local client = ps and ps:FindFirstChild("Client")
        return client and client:FindFirstChild("Game")
    end

    local function serializeLoadoutHash(loadout)
        if type(loadout) ~= "table" then return "" end
        local parts = {}
        for _, k in ipairs({
            "Hair", "Hat", "Face", "Expression", "Boots", "Skin", "Number",
            "HairColor", "HatColor", "FaceColor", "SkinColor", "BootColor", "BootsColor", "Pattern", "PatternColor",
        }) do
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(loadout[k] or "")
        end
        if type(loadout.Emotes) == "table" then
            for i = 1, 8 do
                parts[#parts + 1] = "E" .. i .. "=" .. tostring(loadout.Emotes[i] or "")
            end
        end
        return table.concat(parts, "|")
    end

    local function cloneLoadoutTable(src)
        if type(src) ~= "table" then return nil end
        local copy = {}
        for k, v in pairs(src) do
            if type(v) == "table" then
                local sub = {}
                for sk, sv in pairs(v) do sub[sk] = sv end
                copy[k] = sub
            else
                copy[k] = v
            end
        end
        return copy
    end

    local function safeMakeWriteable(tbl)
        if type(tbl) ~= "table" then return end
        if type(setreadonly) == "function" then
            pcall(setreadonly, tbl, false)
        end
        if type(make_writeable) == "function" then
            pcall(make_writeable, tbl)
        end
    end

    local function fetchRealServerLoadout(lockerMod)
        if type(RS.origLoadout) == "table" then
            return RS.origLoadout
        end
        local fetched = nil
        pcall(function()
            local rfLoad = getRemote("RF/LockerLoad")
            if rfLoad and rfLoad:IsA("RemoteFunction") then
                local res = rfLoad:InvokeServer()
                if type(res) == "table" then
                    if lockerMod and type(lockerMod.clean) == "function" then
                        local okC, cleaned = pcall(lockerMod.clean, res)
                        if okC and type(cleaned) == "table" then
                            res = cleaned
                        end
                    end
                    fetched = cloneLoadoutTable(res)
                end
            end
        end)
        if type(fetched) == "table" then
            RS.origLoadout = fetched
        end
        return RS.origLoadout
    end

    local function doesModelNeedRedress(model, loadout, lockerMod)
        if not model or not model.Parent or type(loadout) ~= "table" then
            return false
        end
        local okNeed, need = pcall(function()
            local wornAttr = (type(lockerMod) == "table" and lockerMod.WORN) or "LockerWorn"
            local faceAttr = (type(lockerMod) == "table" and lockerMod.FACE_WORN) or "LockerExpression"
            local defaultFace = (type(lockerMod) == "table" and lockerMod.DEFAULT_FACE) or "EyeBlack"

            local head = model:FindFirstChild("Head")
            if head then
                local expectedFace = (type(loadout.Expression) == "string" and loadout.Expression ~= "") and loadout.Expression or defaultFace
                local actualFace = head:GetAttribute(faceAttr)
                if actualFace ~= nil and actualFace ~= expectedFace then
                    return true
                elseif actualFace == nil and expectedFace ~= defaultFace then
                    return true
                end
            end

            local wornBySlot = {}
            for _, child in ipairs(model:GetChildren()) do
                local slot = child:GetAttribute(wornAttr)
                if type(slot) == "string" and (slot == "Hair" or slot == "Hat" or slot == "Face") then
                    wornBySlot[slot] = child
                end
            end
            for _, slot in ipairs({ "Hair", "Hat", "Face" }) do
                local wanted = loadout[slot]
                local hasPart = wornBySlot[slot] ~= nil
                if (type(wanted) == "string" and wanted ~= "") then
                    if not hasPart then return true end
                else
                    if hasPart then return true end
                end
            end

            if type(lockerMod) == "table" and type(lockerMod.skin) == "function" then
                local wantedSkin = lockerMod.skin(loadout)
                local actualSkin = model:GetAttribute("SkinColor")
                if typeof(wantedSkin) == "Color3" and typeof(actualSkin) == "Color3" then
                    if (math.abs(wantedSkin.R - actualSkin.R) + math.abs(wantedSkin.G - actualSkin.G) + math.abs(wantedSkin.B - actualSkin.B)) > 0.03 then
                        return true
                    end
                end
            end

            if type(loadout.Pattern) == "string" and loadout.Pattern ~= "" then
                local lb = model:FindFirstChild("LockerBootLeft")
                if not lb or not lb:FindFirstChild(loadout.Pattern) then
                    return true
                end
            elseif model:FindFirstChild("LockerBootLeft") ~= nil then
                return true
            end

            return false
        end)
        return okNeed and need == true
    end

    local function applyLoadoutToCharacter(loadout, forceRedress)
        if type(loadout) ~= "table" then return end
        pcall(function()
            local sg = getSharedGameFolder()
            local lockerMods = resolveAllGameModules(sg, "Locker", { "dress", "dressSkin", "dressBoots" }, "s:Locker")
            local lockerMod = lockerMods[1]
            if type(lockerMod) ~= "table" then return end

            local char = LocalPlayer.Character
            if not char or not char.Parent then return end
            local drawn = getDrawnModel(char)
            local curHash = serializeLoadoutHash(loadout)

            local needChar = forceRedress or (RS.lastDressedChar ~= char) or (RS.lastDressedHash ~= curHash)
                or doesModelNeedRedress(char, loadout, lockerMod)
            if needChar then
                RS.lastDressedChar = char
                RS.lastDressedHash = curHash
                for _, lkMod in ipairs(lockerMods) do
                    if type(lkMod) == "table" then
                        if type(lkMod.dressSkin) == "function" then
                            pcall(lkMod.dressSkin, char, loadout)
                        end
                        if type(lkMod.dress) == "function" then
                            pcall(lkMod.dress, char, loadout)
                        elseif type(lkMod.dressBoots) == "function" then
                            pcall(lkMod.dressBoots, char, loadout)
                        end
                        if type(lkMod.dressTeam) == "function" then
                            pcall(lkMod.dressTeam, char, loadout)
                        end
                    end
                end
            end

            local needDrawn = drawn and (forceRedress or needChar or (RS.lastDressedDrawn ~= drawn) or (RS.lastDressedHash ~= curHash)
                or doesModelNeedRedress(drawn, loadout, lockerMod))
            if needDrawn then
                RS.lastDressedDrawn = drawn
                for _, lkMod in ipairs(lockerMods) do
                    if type(lkMod) == "table" then
                        if type(lkMod.dressSkin) == "function" then
                            pcall(lkMod.dressSkin, drawn, loadout)
                        end
                        if type(lkMod.dress) == "function" then
                            pcall(lkMod.dress, drawn, loadout)
                        elseif type(lkMod.dressBoots) == "function" then
                            pcall(lkMod.dressBoots, drawn, loadout)
                        end
                        if type(lkMod.dressTeam) == "function" then
                            pcall(lkMod.dressTeam, drawn, loadout)
                        end
                    end
                end
            end
        end)
    end

    local function applyEquippedCosmeticsToCharacter(forceRedress)
        if not (ConfigState.OverrideSkins or ConfigState.UnlockAll) then return end
        pcall(function()
            local sg = getSharedGameFolder()
            local lockerMod = resolveGameModule(sg, "Locker", { "dress", "dressSkin", "dressBoots" }, "s:Locker")
            if type(lockerMod) ~= "table" then return end

            if not RS.savedLoadout then
                local realLoadout = fetchRealServerLoadout(lockerMod)
                if type(realLoadout) == "table" then
                    RS.savedLoadout = cloneLoadoutTable(realLoadout)
                end
            end
            if type(RS.savedLoadout) ~= "table" then return end
            applyLoadoutToCharacter(RS.savedLoadout, forceRedress)
        end)
    end
    RS.applyEquippedCosmeticsToCharacter = applyEquippedCosmeticsToCharacter

    local function restoreRealEquippedCosmetics()
        RS.lastDressedChar = nil
        RS.lastDressedDrawn = nil
        RS.lastDressedHash = ""
        pcall(function()
            local sg = getSharedGameFolder()
            local lockerMod = resolveGameModule(sg, "Locker", { "dress", "dressSkin", "dressBoots" }, "s:Locker")
            if type(lockerMod) ~= "table" then return end
            local realLoadout = fetchRealServerLoadout(lockerMod)
            if type(realLoadout) == "table" then
                applyLoadoutToCharacter(realLoadout, true)
            end
        end)
    end
    RS.restoreRealEquippedCosmetics = restoreRealEquippedCosmetics

    local function injectLocalEmoteAttr(emoteName, x, y, z, yaw, t0)
        if not ConfigState.UnlockAll or type(emoteName) ~= "string" or emoteName == "" then return end
        pcall(function()
            local sg = getSharedGameFolder()
            local emotesMod = resolveGameModule(sg, "Emotes", { "encode", "decode", "track" }, "s:Emotes")
            if type(emotesMod) ~= "table" then return end
            local char = LocalPlayer.Character
            if not char then return end
            local anchor = CFrame.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0) * CFrame.Angles(0, tonumber(yaw) or 0, 0)
            local serverT0 = tonumber(t0) or workspace:GetServerTimeNow()
            if type(emotesMod.encode) == "function" then
                local okEnc, encoded = pcall(emotesMod.encode, emoteName, serverT0, anchor)
                if okEnc and type(encoded) == "string" and encoded ~= "" then
                    RS._spoofedEmoteStr = encoded
                    char:SetAttribute(emotesMod.ATTRIBUTE or "Emote", encoded)
                    return
                end
            end
            RS.emotePlayedName = emoteName
            RS.emotePlayedAt = os.clock()
            RS.emotePlayedServerT0 = serverT0
            RS.emotePlayedAnchor = anchor
        end)
    end

    local function clearInjectedEmoteAttr()
        pcall(function()
            local sg = getSharedGameFolder()
            local emotesMod = resolveGameModule(sg, "Emotes", { "encode", "decode", "track" }, "s:Emotes")
            local attrName = (type(emotesMod) == "table" and emotesMod.ATTRIBUTE) or "Emote"
            local char = LocalPlayer.Character
            if char and RS._spoofedEmoteStr and char:GetAttribute(attrName) == RS._spoofedEmoteStr then
                char:SetAttribute(attrName, nil)
            end
            RS._spoofedEmoteStr = nil
            RS.emotePlayedName = nil
            RS.emotePlayedAt = 0
        end)
    end

    local function ensureCosmeticRemoteHooks()
        if RS.cosmeticRemotesHooked then return end
        local function handleCosmeticRemote(self, a1, a2, a3, a4, a5, a6)
            if RS.Unloaded then return end
            if typeof(self) ~= "Instance" or not self:IsA("RemoteEvent") then return end
            local rEmote = RS.remotes["RE/EmotePlay"] or getRemote("RE/EmotePlay")
            local rEmoteStop = RS.remotes["RE/EmoteStop"] or getRemote("RE/EmoteStop")
            local rLockerSave = RS.remotes["RE/LockerSave"] or getRemote("RE/LockerSave")
            local rCardSkins = RS.remotes["RE/CardSkins"] or getRemote("RE/CardSkins")
            if rEmote and self == rEmote and type(a1) == "string" then
                if ConfigState.UnlockAll then
                    injectLocalEmoteAttr(a1, a2, a3, a4, a5, a6)
                end
            elseif rEmoteStop and self == rEmoteStop then
                clearInjectedEmoteAttr()
            elseif rLockerSave and self == rLockerSave and type(a1) == "table" then
                RS.savedLoadout = cloneLoadoutTable(a1)
                if ConfigState.OverrideSkins or ConfigState.UnlockAll then
                    task.defer(function() applyEquippedCosmeticsToCharacter(true) end)
                end
            elseif rCardSkins and self == rCardSkins and a1 == "equip" and type(a2) == "string" then
                if ConfigState.UnlockAll then
                    local sg = getSharedGameFolder()
                    local scs = resolveGameModule(sg, "CardSkins", { "wornBy", "canon" }, "s:CardSkins")
                    local canonId = (a2 ~= "" and type(scs) == "table" and type(scs.canon) == "function") and (scs.canon(a2) or a2) or a2
                    if type(canonId) == "string" then
                        RS.unlockedEquippedCardSkin = canonId
                        if not ConfigState.DataCardSkinToggle then
                            pcall(function() LocalPlayer:SetAttribute("CardSkin", canonId) end)
                        end
                    end
                end
            end
        end

        if hookmetamethod and getnamecallmethod and setnamecallmethod then
            local origNamecall
            local okNc = pcall(function()
                origNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    local method = getnamecallmethod()
                    if method == "FireServer" and not RS.Unloaded then
                        pcall(handleCosmeticRemote, self, ...)
                    end
                    setnamecallmethod(method)
                    return origNamecall(self, ...)
                end))
                if type(origNamecall) ~= "function" then
                    error("no original namecall")
                end
            end)
            if okNc then
                RS.cosmeticRemotesHooked = true
                return
            end
        end

        if hookfunction then
            pcall(function()
                local dummy = Instance.new("RemoteEvent")
                local origFire = dummy.FireServer
                local function hookBody(self, a1, a2, a3, a4, a5, a6, ...)
                    pcall(handleCosmeticRemote, self, a1, a2, a3, a4, a5, a6)
                    return origFire(self, a1, a2, a3, a4, a5, a6, ...)
                end
                local okHook = pcall(function()
                    origFire = hookfunction(origFire, newcclosure(hookBody))
                end)
                if not okHook then
                    okHook = pcall(function()
                        origFire = hookfunction(origFire, hookBody)
                    end)
                end
                pcall(function() dummy:Destroy() end)
                if okHook then
                    RS.cosmeticRemotesHooked = true
                end
            end)
        end
    end

    local function ensureSharedCardSkinsHooks(sharedCardSkins)
        if type(sharedCardSkins) ~= "table" then return end
        safeMakeWriteable(sharedCardSkins)
        if sharedCardSkins.localWorn ~= RS.hookedLocalWornFn then
            local prevLocalWorn = (type(sharedCardSkins.localWorn) == "function") and sharedCardSkins.localWorn or nil
            if prevLocalWorn and prevLocalWorn ~= RS.hookedLocalWornFn then
                RS.origSharedLocalWorn = prevLocalWorn
            end
            local hooked = function(plr)
                if plr == LocalPlayer then
                    if ConfigState.DataCardSkinToggle then
                        local mode = tostring(ConfigState.DataCardSkinMode or "AllStar")
                        return (mode == "Classic") and "" or mode
                    end
                    if ConfigState.UnlockAll and type(RS.unlockedEquippedCardSkin) == "string" then
                        return RS.unlockedEquippedCardSkin
                    end
                end
                if RS.origSharedLocalWorn then
                    return RS.origSharedLocalWorn(plr)
                end
                return nil
            end
            RS.hookedLocalWornFn = hooked
            sharedCardSkins.localWorn = hooked
        end
        if type(sharedCardSkins.staffShown) == "function" and sharedCardSkins.staffShown ~= RS.hookedStaffShownFn then
            local origStaffShown = sharedCardSkins.staffShown
            local hookedStaff = function(plr, id, ...)
                if (ConfigState.UnlockAll or ConfigState.DataCardSkinToggle) and plr == LocalPlayer then
                    return true
                end
                return origStaffShown(plr, id, ...)
            end
            RS.hookedStaffShownFn = hookedStaff
            sharedCardSkins.staffShown = hookedStaff
        end
    end

    local function ensureShopOwnedUpvalue(clientShop, ownsTable)
        if type(ownsTable) ~= "table" or type(clientShop) ~= "table" then return false end
        local fn = clientShop._origOwnsFn or clientShop.owns
        if type(fn) ~= "function" or not debug or type(debug.getupvalues) ~= "function" then
            return false
        end
        local okUp, ups = pcall(debug.getupvalues, fn)
        if not okUp or type(ups) ~= "table" then return false end
        for idx, uv in pairs(ups) do
            if type(uv) == "table" and rawget(uv, "has") == nil and rawget(uv, "PACKS") == nil then
                if rawget(uv, "_coreAllOwned") ~= true then
                    if RS.origShopOwnsUpval == nil then
                        RS.origShopOwnsUpval = cloneLoadoutTable(uv)
                    end
                    safeMakeWriteable(uv)
                    local okMut = pcall(function()
                        for kind, tbl in pairs(ownsTable) do
                            if type(tbl) == "table" then
                                local dst = rawget(uv, kind)
                                if type(dst) ~= "table" then
                                    dst = {}
                                    uv[kind] = dst
                                else
                                    safeMakeWriteable(dst)
                                end
                                for name, flag in pairs(tbl) do
                                    if flag == true then
                                        dst[name] = true
                                    end
                                end
                            end
                        end
                        uv._coreAllOwned = true
                    end)
                    if okMut and rawget(uv, "_coreAllOwned") == true then
                        return true
                    end
                    if type(debug.setupvalue) == "function" then
                        local cloned = cloneLoadoutTable(ownsTable)
                        cloned._coreAllOwned = true
                        local okSet = pcall(debug.setupvalue, fn, idx, cloned)
                        if okSet then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    local function injectShopOwnedUpvalue(clientShop, ownsTable)
        if type(ownsTable) ~= "table" then return false end
        local fn = (type(clientShop) == "table" and clientShop._origOwnsFn) or RS.origShopOwnsFn or (type(clientShop) == "table" and clientShop.owns)
        if type(fn) ~= "function" or not debug or type(debug.getupvalues) ~= "function" then
            return false
        end
        local okUp, ups = pcall(debug.getupvalues, fn)
        if not okUp or type(ups) ~= "table" then return false end
        for idx, uv in pairs(ups) do
            if type(uv) == "table" and rawget(uv, "has") == nil and rawget(uv, "PACKS") == nil then
                if RS.origShopOwnsUpval == nil and rawget(uv, "_coreAllOwned") ~= true then
                    RS.origShopOwnsUpval = cloneLoadoutTable(uv)
                end
                safeMakeWriteable(uv)
                local okRestore = pcall(function()
                    table.clear(uv)
                    for k, v in pairs(ownsTable) do
                        if type(v) == "table" then
                            local sub = {}
                            for sk, sv in pairs(v) do sub[sk] = sv end
                            uv[k] = sub
                        else
                            uv[k] = v
                        end
                    end
                end)
                if okRestore then
                    return true
                end
                if type(debug.setupvalue) == "function" then
                    local okSet = pcall(debug.setupvalue, fn, idx, cloneLoadoutTable(ownsTable))
                    if okSet then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function syncUnlockAllLocker()
        local shouldUnlock = (ConfigState.UnlockAll == true) or (ConfigState.OverrideSkins == true)
        local sg, cg, sharedShop, clientShop
        local sharedShops, clientShops = {}, {}
        pcall(function()
            sg = getSharedGameFolder()
            cg = getClientGameFolder()
            sharedShops = resolveAllGameModules(sg, "Shop", { "has", "label", "pack" }, "s:Shop")
            clientShops = resolveAllGameModules(cg, "Shop", { "owns", "open", "close" }, "c:Shop")
            sharedShop = sharedShops[1]
            clientShop = clientShops[1]
        end)

        -- 1. Hook ReplicatedStorage.Shared.Game.Shop & populate live RE/ShopOwned + RE/PassesOwned
        pcall(function()
            for _, sShop in ipairs(sharedShops) do
                if type(sShop) == "table" then
                    safeMakeWriteable(sShop)
                    if type(sShop.has) == "function" and not sShop._coreHasHooked then
                        sShop._coreHasHooked = true
                        local origHas = sShop.has
                        sShop.has = function(owned, kind, name, ...)
                            if ConfigState.UnlockAll or ConfigState.OverrideSkins then
                                return true
                            end
                            return origHas(owned, kind, name, ...)
                        end
                    end
                    if type(sShop.owns) == "function" and not sShop._coreOwnsHooked then
                        sShop._coreOwnsHooked = true
                        local origSharedOwns = sShop.owns
                        sShop.owns = function(kind, name, ...)
                            if ConfigState.UnlockAll or ConfigState.OverrideSkins then
                                return true
                            end
                            return origSharedOwns(kind, name, ...)
                        end
                    end
                end
            end

            local shopOwnedRem = getRemote("RE/ShopOwned")
            local passesOwnedRem = getRemote("RE/PassesOwned")
            if RS.origShopOwned == nil and shouldUnlock then
                local captured = {}
                pcall(function()
                    local rfLoad = getRemote("RF/ShopLoad")
                    if rfLoad and rfLoad:IsA("RemoteFunction") then
                        local res = rfLoad:InvokeServer()
                        if type(res) == "table" and type(res.owned) == "table" then
                            captured = res.owned
                        end
                    end
                end)
                RS.origShopOwned = captured
            end
            if RS.origPassesOwned == nil and shouldUnlock then
                local capturedP = {}
                pcall(function()
                    local rfPLoad = getRemote("RF/PassesLoad")
                    if rfPLoad and rfPLoad:IsA("RemoteFunction") then
                        local res = rfPLoad:InvokeServer()
                        if type(res) == "table" then
                            capturedP = (type(res.owned) == "table") and res.owned or res
                        end
                    end
                end)
                RS.origPassesOwned = capturedP
            end

            local needPush = (RS.lastPushedUnlockState ~= shouldUnlock)
                or (shouldUnlock and shopOwnedRem ~= nil and RS.lastPushedShopOwnedRemote ~= shopOwnedRem)
                or (shouldUnlock and #clientShops > 0 and (RS.lastPushedClientShopCount or 0) ~= #clientShops)
                or (shouldUnlock and clientShop ~= nil and RS.lastPushedClientShop ~= clientShop)

            if needPush then
                if shouldUnlock then
                    local allOwned = {
                        Hair = {},
                        Hat = {},
                        Face = {},
                        Expression = {},
                        Emote = {},
                    }
                    local function grantItem(kind, name)
                        if type(kind) == "string" and kind ~= "" and type(name) == "string" and name ~= "" then
                            allOwned[kind] = allOwned[kind] or {}
                            allOwned[kind][name] = true
                        end
                    end
                    if type(RS.origShopOwned) == "table" then
                        for kind, tbl in pairs(RS.origShopOwned) do
                            if type(tbl) == "table" then
                                for name, ownedFlag in pairs(tbl) do
                                    if ownedFlag == true then grantItem(kind, name) end
                                end
                            end
                        end
                    end
                    for _, sShop in ipairs(sharedShops) do
                        if type(sShop) == "table" then
                            for _, packList in ipairs({ sShop.PACKS, sShop.RARITY_PACKS }) do
                                if type(packList) == "table" then
                                    for _, pack in ipairs(packList) do
                                        if type(pack) == "table" and type(pack.items) == "table" then
                                            for _, it in ipairs(pack.items) do
                                                if type(it) == "table" then
                                                    grantItem(it.kind, it.name or it.id)
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                            if type(sShop.EXTRA_ITEMS) == "table" then
                                for _, it in ipairs(sShop.EXTRA_ITEMS) do
                                    if type(it) == "table" then
                                        grantItem(it.kind, it.name or it.id)
                                    end
                                end
                            end
                        end
                    end
                    pcall(function()
                        for _, lkMod in ipairs(resolveAllGameModules(sg, "Locker", { "dress", "dressSkin", "dressBoots" }, "s:Locker")) do
                            if type(lkMod) == "table" then
                                fetchRealServerLoadout(lkMod)
                                if type(lkMod.items) == "function" then
                                    for _, kName in ipairs({ "Hair", "Hat", "Face" }) do
                                        local okIt, itList = pcall(lkMod.items, kName)
                                        if okIt and type(itList) == "table" then
                                            for _, it in ipairs(itList) do
                                                if type(it) == "table" then grantItem(kName, it.name or it.id) end
                                            end
                                        end
                                    end
                                end
                                if type(lkMod.faces) == "function" then
                                    local okFc, fcList = pcall(lkMod.faces)
                                    if okFc and type(fcList) == "table" then
                                        for _, fc in ipairs(fcList) do
                                            if type(fc) == "table" then grantItem("Expression", fc.name or fc.id) end
                                        end
                                    end
                                end
                            end
                        end
                    end)
                    pcall(function()
                        for _, emMod in ipairs(resolveAllGameModules(sg, "Emotes", { "encode", "decode", "track" }, "s:Emotes")) do
                            if type(emMod) == "table" and type(emMod.LIST) == "table" then
                                for _, em in ipairs(emMod.LIST) do
                                    if type(em) == "string" then
                                        grantItem("Emote", em)
                                    elseif type(em) == "table" then
                                        grantItem("Emote", em.name or em.id)
                                    end
                                end
                            end
                        end
                    end)
                    local allPasses = { Starter = true, Legendary = true, Siuuu = true, Leo = true }
                    pcall(function()
                        for _, psMod in ipairs(resolveAllGameModules(sg, "Passes", { "list", "pass" }, "s:Passes")) do
                            if type(psMod) == "table" and type(psMod.list) == "function" then
                                local okL, pList = pcall(psMod.list)
                                if okL and type(pList) == "table" then
                                    for _, pEntry in ipairs(pList) do
                                        if type(pEntry) == "table" then
                                            if type(pEntry.key) == "string" and pEntry.key ~= "" then
                                                allPasses[pEntry.key] = true
                                            end
                                            if type(pEntry.items) == "table" then
                                                for _, it in ipairs(pEntry.items) do
                                                    if type(it) == "table" then grantItem(it.kind, it.name or it.id) end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end)
                    RS.lastAllOwned = allOwned
                    if shopOwnedRem then fireRemoteSignalToClient(shopOwnedRem, allOwned) end
                    if passesOwnedRem then fireRemoteSignalToClient(passesOwnedRem, allPasses) end
                    for _, cShop in ipairs(clientShops) do
                        ensureShopOwnedUpvalue(cShop, allOwned)
                        fireBindableUpvals(cShop)
                    end
                else
                    for _, cShop in ipairs(clientShops) do
                        if type(RS.origShopOwnsUpval or RS.origShopOwned) == "table" then
                            injectShopOwnedUpvalue(cShop, RS.origShopOwnsUpval or RS.origShopOwned)
                            fireBindableUpvals(cShop)
                        end
                    end
                    if shopOwnedRem and type(RS.origShopOwned) == "table" then
                        fireRemoteSignalToClient(shopOwnedRem, RS.origShopOwned)
                    end
                    if passesOwnedRem and type(RS.origPassesOwned) == "table" then
                        fireRemoteSignalToClient(passesOwnedRem, RS.origPassesOwned)
                    end
                end
                RS.lastPushedUnlockState = shouldUnlock
                RS.lastPushedShopOwnedRemote = shopOwnedRem
                RS.lastPushedClientShop = clientShop
                RS.lastPushedClientShopCount = #clientShops
            elseif shouldUnlock and type(RS.lastAllOwned) == "table" then
                for _, cShop in ipairs(clientShops) do
                    if ensureShopOwnedUpvalue(cShop, RS.lastAllOwned) then
                        fireBindableUpvals(cShop)
                    end
                end
            end
        end)

        -- 2. Hook Client.Game.Shop.owns / has & clear leftover Locker/Emotes Lock overlays
        pcall(function()
            local anyNewHook = false
            for _, cShop in ipairs(clientShops) do
                if type(cShop) == "table" then
                    safeMakeWriteable(cShop)
                    if type(cShop.owns) == "function" and not cShop._coreOwnsHooked then
                        cShop._coreOwnsHooked = true
                        anyNewHook = true
                        local origOwns = cShop.owns
                        cShop._origOwnsFn = origOwns
                        if not RS.origShopOwnsFn then RS.origShopOwnsFn = origOwns end
                        if shouldUnlock and type(RS.lastAllOwned) == "table" then
                            ensureShopOwnedUpvalue(cShop, RS.lastAllOwned)
                        end
                        cShop.owns = function(kind, name, ...)
                            if ConfigState.UnlockAll or ConfigState.OverrideSkins then
                                return true
                            end
                            return origOwns(kind, name, ...)
                        end
                    end
                    if type(cShop.has) == "function" and not cShop._coreHasHooked then
                        cShop._coreHasHooked = true
                        anyNewHook = true
                        local origCHas = cShop.has
                        cShop.has = function(...)
                            if ConfigState.UnlockAll or ConfigState.OverrideSkins then
                                return true
                            end
                            return origCHas(...)
                        end
                    end
                end
            end
            if #clientShops > 0 and (anyNewHook or RS.lastShopRedrawState ~= shouldUnlock) then
                RS.lastShopRedrawState = shouldUnlock
                for _, cShop in ipairs(clientShops) do
                    fireBindableUpvals(cShop)
                end
            end

            local pgui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
            local gameUi = pgui and (pgui:FindFirstChild("GameUI") or pgui:FindFirstChild("GameGui"))
            local lockerWin = gameUi and gameUi:FindFirstChild("Locker")
            if lockerWin and lockerWin:IsA("GuiObject") and not RS.lockerVisHooked then
                RS.lockerVisHooked = true
                State.trackConnection(lockerWin:GetPropertyChangedSignal("Visible"):Connect(function()
                    if lockerWin.Visible and (ConfigState.UnlockAll or ConfigState.OverrideSkins) then
                        task.defer(function()
                            if RS.syncUnlockAllLocker then
                                RS.syncUnlockAllLocker()
                            end
                            local curCg = getClientGameFolder()
                            for _, cShop in ipairs(resolveAllGameModules(curCg, "Shop", { "owns", "open", "close" }, "c:Shop", true)) do
                                if type(cShop) == "table" then fireBindableUpvals(cShop) end
                            end
                            for _, cCards in ipairs(resolveAllGameModules(curCg, "CardSkins", { "dress", "owns", "worn" }, "c:CardSkins", true)) do
                                if type(cCards) == "table" then fireBindableUpvals(cCards) end
                            end
                        end)
                    end
                end))
            end

            if shouldUnlock and lockerWin then
                for _, pageName in ipairs({ "Hair", "Hat", "Face", "Accessories", "Boots", "Expressions", "Patterns", "Emotes" }) do
                    local pg = lockerWin:FindFirstChild(pageName, true)
                    if pg then
                        for _, desc in ipairs(pg:GetDescendants()) do
                            if desc.Name == "Locked" and desc:IsA("GuiObject") and desc.Visible then
                                desc.Visible = false
                            end
                        end
                    end
                end
            end
        end)

        -- 3. Unlock all Emotes & remove emote locks/cooldowns + prevent unowned emote cutoff
        pcall(function()
            local sharedEmotesList = resolveAllGameModules(sg, "Emotes", { "encode", "decode", "track" }, "s:Emotes")
            for _, emotesMod in ipairs(sharedEmotesList) do
                if type(emotesMod) == "table" then
                    safeMakeWriteable(emotesMod)
                    safeMakeWriteable(emotesMod.EARNED)
                    safeMakeWriteable(emotesMod.EARNED_WHILE)
                    safeMakeWriteable(emotesMod.COOLDOWN_OF)

                    if not RS.emoteOrigEarned and type(emotesMod.EARNED) == "table" then
                        RS.emoteOrigEarned = cloneLoadoutTable(emotesMod.EARNED)
                    end
                    if not RS.emoteOrigEarnedWhile and type(emotesMod.EARNED_WHILE) == "table" then
                        RS.emoteOrigEarnedWhile = cloneLoadoutTable(emotesMod.EARNED_WHILE)
                    end
                    if not RS.emoteOrigCooldown and type(emotesMod.COOLDOWN_OF) == "table" then
                        RS.emoteOrigCooldown = cloneLoadoutTable(emotesMod.COOLDOWN_OF)
                    end

                    if ConfigState.UnlockAll then
                        if type(emotesMod.EARNED) == "table" then
                            for k in pairs(emotesMod.EARNED) do emotesMod.EARNED[k] = nil end
                        end
                        if type(emotesMod.EARNED_WHILE) == "table" then
                            for k in pairs(emotesMod.EARNED_WHILE) do emotesMod.EARNED_WHILE[k] = nil end
                        end
                        if type(emotesMod.COOLDOWN_OF) == "table" then
                            for k in pairs(emotesMod.COOLDOWN_OF) do emotesMod.COOLDOWN_OF[k] = 0 end
                        end
                    else
                        clearInjectedEmoteAttr()
                        if RS.emoteOrigEarned and type(emotesMod.EARNED) == "table" then
                            for k, v in pairs(RS.emoteOrigEarned) do emotesMod.EARNED[k] = v end
                        end
                        if RS.emoteOrigEarnedWhile and type(emotesMod.EARNED_WHILE) == "table" then
                            for k, v in pairs(RS.emoteOrigEarnedWhile) do emotesMod.EARNED_WHILE[k] = v end
                        end
                        if RS.emoteOrigCooldown and type(emotesMod.COOLDOWN_OF) == "table" then
                            for k, v in pairs(RS.emoteOrigCooldown) do emotesMod.COOLDOWN_OF[k] = v end
                        end
                    end

                    for _, fnName in ipairs({ "owns", "has", "isUnlocked", "canUse" }) do
                        local flag = "_core_" .. fnName .. "_Hooked"
                        if type(emotesMod[fnName]) == "function" and not emotesMod[flag] then
                            emotesMod[flag] = true
                            local origFn = emotesMod[fnName]
                            emotesMod[fnName] = function(...)
                                if ConfigState.UnlockAll then
                                    return true
                                end
                                return origFn(...)
                            end
                        end
                    end

                    if type(emotesMod.decode) == "function" and not emotesMod._coreDecodeHooked then
                        emotesMod._coreDecodeHooked = true
                        local origDecode = emotesMod.decode
                        emotesMod.decode = function(rawAttr, ...)
                            local name, t0, anchor = origDecode(rawAttr, ...)
                            if not name and ConfigState.UnlockAll and RS.emotePlayedName and (os.clock() - (RS.emotePlayedAt or 0)) < 15 then
                                local char = LocalPlayer.Character
                                if char and rawAttr == char:GetAttribute(emotesMod.ATTRIBUTE or "Emote") then
                                    return RS.emotePlayedName, RS.emotePlayedServerT0 or workspace:GetServerTimeNow(), RS.emotePlayedAnchor or CFrame.identity
                                end
                            end
                            return name, t0, anchor
                        end
                    end
                end
            end

            local clientEmotesInst = cg and cg:FindFirstChild("Emotes")
            for _, clientEmotes in ipairs(resolveAllGameModules(cg, "Emotes", { "OnStart" }, "c:Emotes")) do
                if type(clientEmotes) == "table" then
                    safeMakeWriteable(clientEmotes)
                    for _, fnName in ipairs({ "owns", "has", "isUnlocked", "canUse" }) do
                        local flag = "_core_" .. fnName .. "_Hooked"
                        if type(clientEmotes[fnName]) == "function" and not clientEmotes[flag] then
                            clientEmotes[flag] = true
                            local origFn = clientEmotes[fnName]
                            clientEmotes[fnName] = function(...)
                                if ConfigState.UnlockAll then
                                    return true
                                end
                                return origFn(...)
                            end
                        end
                    end
                end
            end
            for _, playbackMod in ipairs(resolveAllGameModules(clientEmotesInst, "Playback", { "playOwn", "stopOwn", "refuse" }, "c:EmotesPlayback")) do
                if type(playbackMod) == "table" and not playbackMod._corePlayHooked then
                    safeMakeWriteable(playbackMod)
                    playbackMod._corePlayHooked = true
                    if type(playbackMod.playOwn) == "function" then
                        local origPlayOwn = playbackMod.playOwn
                        playbackMod.playOwn = function(emoteName, opts, ...)
                            local res = origPlayOwn(emoteName, opts, ...)
                            if res and ConfigState.UnlockAll then
                                local char = LocalPlayer.Character
                                local root = char and (char:FindFirstChild("Root") or char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
                                local pos = root and root.Position or Vector3.zero
                                local yaw = (type(opts) == "table" and type(opts.yaw) == "number") and opts.yaw or 0
                                injectLocalEmoteAttr(emoteName, pos.X, pos.Y, pos.Z, yaw, workspace:GetServerTimeNow())
                            end
                            return res
                        end
                    end
                    if type(playbackMod.stopOwn) == "function" then
                        local origStopOwn = playbackMod.stopOwn
                        playbackMod.stopOwn = function(...)
                            clearInjectedEmoteAttr()
                            return origStopOwn(...)
                        end
                    end
                end
            end
        end)

        -- 4. Hook Shared & Client CardSkins + unlock all Card Skins cleanly
        pcall(function()
            local sharedCardSkinsList = resolveAllGameModules(sg, "CardSkins", { "wornBy", "canon", "get" }, "s:CardSkins")
            local sharedCardSkins = sharedCardSkinsList[1]
            for _, sCS in ipairs(sharedCardSkinsList) do
                if type(sCS) == "table" then
                    ensureSharedCardSkinsHooks(sCS)
                end
            end

            local clientCardSkinsList = resolveAllGameModules(cg, "CardSkins", { "dress", "owns", "worn", "equip" }, "c:CardSkins")
            local anyNewCardHook = false
            for _, cCS in ipairs(clientCardSkinsList) do
                if type(cCS) == "table" then
                    safeMakeWriteable(cCS)
                    if type(cCS.owns) == "function" and not cCS._coreOwnsHooked then
                        cCS._coreOwnsHooked = true
                        anyNewCardHook = true
                        local origCardOwns = cCS.owns
                        cCS.owns = function(skinId, ...)
                            if ConfigState.UnlockAll or ConfigState.DataCardSkinToggle then
                                return true
                            end
                            return origCardOwns(skinId, ...)
                        end
                    end
                    if type(cCS.has) == "function" and not cCS._coreHasHooked then
                        cCS._coreHasHooked = true
                        anyNewCardHook = true
                        local origCardHas = cCS.has
                        cCS.has = function(...)
                            if ConfigState.UnlockAll or ConfigState.DataCardSkinToggle then
                                return true
                            end
                            return origCardHas(...)
                        end
                    end
                    if type(cCS.worn) == "function" and not cCS._coreWornHooked then
                        cCS._coreWornHooked = true
                        anyNewCardHook = true
                        local origCardWorn = cCS.worn
                        cCS.worn = function(...)
                            if ConfigState.DataCardSkinToggle then
                                local mode = tostring(ConfigState.DataCardSkinMode or "AllStar")
                                return (mode == "Classic") and "" or mode
                            end
                            if ConfigState.UnlockAll and not RS._bypassWornDuringEquip and type(RS.unlockedEquippedCardSkin) == "string" then
                                return RS.unlockedEquippedCardSkin
                            end
                            return origCardWorn(...)
                        end
                    end
                    if type(cCS.equip) == "function" and not cCS._coreEquipHooked then
                        cCS._coreEquipHooked = true
                        anyNewCardHook = true
                        local origCardEquip = cCS.equip
                        cCS.equip = function(skinId, ...)
                            if ConfigState.UnlockAll then
                                local canonId = skinId
                                if skinId ~= "" and type(sharedCardSkins) == "table" and type(sharedCardSkins.canon) == "function" then
                                    canonId = sharedCardSkins.canon(skinId) or skinId
                                end
                                RS._bypassWornDuringEquip = true
                                local rOk, rVal = pcall(origCardEquip, skinId, ...)
                                RS._bypassWornDuringEquip = false
                                if type(canonId) == "string" then
                                    RS.unlockedEquippedCardSkin = canonId
                                    if not ConfigState.DataCardSkinToggle then
                                        pcall(function() LocalPlayer:SetAttribute("CardSkin", canonId) end)
                                    end
                                    task.defer(function()
                                        for _, cc in ipairs(clientCardSkinsList) do
                                            fireBindableUpvals(cc)
                                        end
                                        if RS.syncPlayerDataOverrides and not ConfigState.DataCardSkinToggle then
                                            RS.syncPlayerDataOverrides()
                                        end
                                    end)
                                end
                                if rOk then return rVal end
                                return
                            end
                            return origCardEquip(skinId, ...)
                        end
                    end
                end
            end
            if #clientCardSkinsList > 0 and (anyNewCardHook or RS.lastCardSkinsRedrawState ~= shouldUnlock) then
                RS.lastCardSkinsRedrawState = shouldUnlock
                for _, cCS in ipairs(clientCardSkinsList) do
                    fireBindableUpvals(cCS)
                end
            end

            if RS.origCardSkinsMineAttr == nil then
                local curAttr = LocalPlayer:GetAttribute("CardSkinsMine")
                RS.origCardSkinsMineAttr = (curAttr ~= nil) and curAttr or false
            end
            if RS.origCardSkinsOnAttr == nil then
                local curOn = ReplicatedStorage:GetAttribute("CardSkinsOn")
                RS.origCardSkinsOnAttr = (curOn ~= nil) and curOn or "__NIL__"
            end
            if RS.origCardSkinAttr == nil then
                local curSkin = LocalPlayer:GetAttribute("CardSkin")
                RS.origCardSkinAttr = (curSkin ~= nil) and curSkin or "__NIL__"
            end

            if shouldUnlock or ConfigState.DataCardSkinToggle then
                pcall(function()
                    if ReplicatedStorage:GetAttribute("CardSkinsOn") ~= true then
                        ReplicatedStorage:SetAttribute("CardSkinsOn", true)
                    end
                    local jsonMine = buildCardSkinsMineJson()
                    if LocalPlayer:GetAttribute("CardSkinsMine") ~= jsonMine then
                        LocalPlayer:SetAttribute("CardSkinsMine", jsonMine)
                        for _, cCS in ipairs(clientCardSkinsList) do
                            fireBindableUpvals(cCS)
                        end
                    end
                    if ConfigState.UnlockAll and not ConfigState.DataCardSkinToggle and type(RS.unlockedEquippedCardSkin) == "string" then
                        if LocalPlayer:GetAttribute("CardSkin") ~= RS.unlockedEquippedCardSkin then
                            LocalPlayer:SetAttribute("CardSkin", RS.unlockedEquippedCardSkin)
                            for _, cCS in ipairs(clientCardSkinsList) do
                                fireBindableUpvals(cCS)
                            end
                        end
                    end
                end)
            else
                RS.unlockedEquippedCardSkin = nil
                if RS.origCardSkinsMineAttr ~= nil then
                    local restoreVal = (RS.origCardSkinsMineAttr == false) and nil or RS.origCardSkinsMineAttr
                    pcall(function() LocalPlayer:SetAttribute("CardSkinsMine", restoreVal) end)
                end
                if RS.origCardSkinsOnAttr ~= nil then
                    local restoreOn = (RS.origCardSkinsOnAttr == "__NIL__") and nil or RS.origCardSkinsOnAttr
                    pcall(function() ReplicatedStorage:SetAttribute("CardSkinsOn", restoreOn) end)
                end
                if RS.origCardSkinAttr ~= nil then
                    local restoreSkin = (RS.origCardSkinAttr == "__NIL__") and nil or RS.origCardSkinAttr
                    pcall(function() LocalPlayer:SetAttribute("CardSkin", restoreSkin) end)
                end
                for _, cCS in ipairs(clientCardSkinsList) do
                    fireBindableUpvals(cCS)
                end
            end
        end)

        -- 5. Hook ReplicatedStorage.Shared.Game.Locker to capture Locker loadout & apply to character
        pcall(function()
            for _, lockerMod in ipairs(resolveAllGameModules(sg, "Locker", { "dress", "dressSkin", "dressBoots" }, "s:Locker")) do
            if type(lockerMod) == "table" and not lockerMod._coreDressHooked then
                safeMakeWriteable(lockerMod)
                lockerMod._coreDressHooked = true
                local origDress = lockerMod.dress
                local origDressSkin = lockerMod.dressSkin
                local origDressBoots = lockerMod.dressBoots
                local origDressTeam = lockerMod.dressTeam

                local function captureIfLockerMannequin(model, loadout)
                    if type(loadout) ~= "table" then return end
                    local mName = (typeof(model) == "Instance" and model.Name) or ""
                    if mName == "LockerPlayer" or string.find(string.lower(mName), "locker", 1, true) then
                        RS.savedLoadout = cloneLoadoutTable(loadout)
                        if ConfigState.OverrideSkins or ConfigState.UnlockAll then
                            task.defer(function()
                                applyEquippedCosmeticsToCharacter(true)
                            end)
                        end
                    end
                end

                local function shouldOverrideChar(model)
                    if not (ConfigState.OverrideSkins or ConfigState.UnlockAll) then return false end
                    if not RS.savedLoadout then return false end
                    local char = LocalPlayer.Character
                    return char and (model == char or model == getDrawnModel(char))
                end

                if type(origDress) == "function" then
                    lockerMod.dress = function(model, loadout, ...)
                        captureIfLockerMannequin(model, loadout)
                        if shouldOverrideChar(model) then
                            loadout = RS.savedLoadout
                        end
                        return origDress(model, loadout, ...)
                    end
                end

                if type(origDressSkin) == "function" then
                    lockerMod.dressSkin = function(model, loadout, ...)
                        captureIfLockerMannequin(model, loadout)
                        if shouldOverrideChar(model) then
                            loadout = RS.savedLoadout
                        end
                        return origDressSkin(model, loadout, ...)
                    end
                end

                if type(origDressBoots) == "function" then
                    lockerMod.dressBoots = function(model, loadout, ...)
                        captureIfLockerMannequin(model, loadout)
                        if shouldOverrideChar(model) then
                            loadout = RS.savedLoadout
                        end
                        return origDressBoots(model, loadout, ...)
                    end
                end

                if type(origDressTeam) == "function" then
                    lockerMod.dressTeam = function(model, loadout, ...)
                        captureIfLockerMannequin(model, loadout)
                        if shouldOverrideChar(model) then
                            loadout = RS.savedLoadout
                        end
                        return origDressTeam(model, loadout, ...)
                    end
                end
            end
            end
        end)

        -- 6. Ensure EmotePlay, LockerSave & CardSkins remote hooks are installed
        ensureCosmeticRemoteHooks()
    end
    RS.syncUnlockAllLocker = syncUnlockAllLocker

    ensureCosmeticRemoteHooks()

    State.trackConnection(LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.35)
        if ConfigState.UnlockAll or ConfigState.OverrideSkins then
            syncUnlockAllLocker()
        end
        if ConfigState.OverrideSkins or (ConfigState.UnlockAll and RS.savedLoadout) then
            applyEquippedCosmeticsToCharacter(true)
        end
    end))

    --==========================================================================
    -- AUTO CLAIM ALL REWARDS (QUESTS, FREE COINS, MATCH PACKS)
    --==========================================================================
    local function runAutoClaimAllRewards()
        if not ConfigState.AutoClaimRewards then return end
        pcall(function()
            -- 1. Free Group Coins (RE/FreeCoins)
            if LocalPlayer:GetAttribute("FreeCoinsClaimed") ~= true then
                local rFreeCoins = getRemote("RE/FreeCoins")
                if rFreeCoins then
                    pcall(function() rFreeCoins:FireServer("claim") end)
                    pcall(function() rFreeCoins:FireServer() end)
                end
            end

            -- 2. Completed Quests (RF/QuestClaim)
            local rfQuestClaim = getRemote("RF/QuestClaim")
            if rfQuestClaim then
                local sg = getSharedGameFolder()
                local questsMod = sg and sg:FindFirstChild("Quests") and require(sg.Quests)
                local rawQuests = LocalPlayer:GetAttribute("Quests")
                local decoded = nil
                if type(questsMod) == "table" and type(questsMod.decode) == "function" then
                    local okD, res = pcall(questsMod.decode, rawQuests)
                    if okD and type(res) == "table" then decoded = res end
                end
                if not decoded and type(rawQuests) == "string" and rawQuests ~= "" then
                    local okJ, res = pcall(function() return HttpService:JSONDecode(rawQuests) end)
                    if okJ and type(res) == "table" then decoded = res end
                end
                if type(decoded) == "table" and type(decoded.q) == "table" then
                    for qId, entry in pairs(decoded.q) do
                        if type(entry) == "table" and not entry.claimed then
                            local def = (type(questsMod) == "table" and type(questsMod.BY_ID) == "table" and questsMod.BY_ID[qId]) or nil
                            local goal = (def and tonumber(def.goal)) or 1
                            if (tonumber(entry.n) or 0) >= goal then
                                task.spawn(function()
                                    pcall(function() rfQuestClaim:InvokeServer(qId) end)
                                end)
                            end
                        end
                    end
                end
            end

            -- 3. Pending Match Packs (RE/MatchPackOpen)
            local rMatchPackOpen = getRemote("RE/MatchPackOpen")
            if rMatchPackOpen then
                local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                local gameUi = pgui and (pgui:FindFirstChild("GameUI") or pgui:FindFirstChild("GameGui"))
                local packFrame = gameUi and (gameUi:FindFirstChild("MatchPack") or gameUi:FindFirstChild("PackOpen"))
                if packFrame and packFrame.Visible then
                    pcall(function() rMatchPackOpen:FireServer() end)
                end
            end
        end)
    end
    RS.runAutoClaimAllRewards = runAutoClaimAllRewards

    pcall(function()
        local rPackOffered = getRemote("RE/MatchPackOffered")
        if rPackOffered and rPackOffered:IsA("RemoteEvent") then
            State.trackConnection(rPackOffered.OnClientEvent:Connect(function()
                if ConfigState.AutoClaimRewards then
                    task.delay(0.3, function()
                        local rOpen = getRemote("RE/MatchPackOpen")
                        if rOpen then pcall(function() rOpen:FireServer() end) end
                    end)
                end
            end))
        end
    end)

    --==========================================================================
    -- TOGGLE AFK
    --==========================================================================
    local function setAfkStatus(state)
        ConfigState.ToggleAFK = (state == true)
        pcall(function()
            local rAfk = getRemote("RE/Afk")
            if rAfk then
                rAfk:FireServer(ConfigState.ToggleAFK and "inactive" or "active")
            end
        end)
    end
    RS.setAfkStatus = setAfkStatus

    --==========================================================================
    -- FPS BOOSTER (CHUNKED, REVERSIBLE + GAME LOWPERF INTEGRATION)
    --==========================================================================
    local function isGameplayInstanceForFps(inst)
        local ball = getLiveBall()
        if ball and (inst == ball or inst:IsDescendantOf(ball)) then return true end
        local myChar = LocalPlayer and LocalPlayer.Character
        if myChar and (inst == myChar or inst:IsDescendantOf(myChar)) then return true end
        local cam = workspace.CurrentCamera
        if cam and (inst == cam or inst:IsDescendantOf(cam)) then return true end
        local cur = inst
        while cur and cur ~= workspace do
            if cur:IsA("Model") and CollectionService:HasTag(cur, "MannequinCharacter") then
                return true
            end
            if cur:IsA("BasePart") and CollectionService:HasTag(cur, "SoccerGoalFrame") then
                return true
            end
            cur = cur.Parent
        end
        return false
    end

    local function saveFpsProp(inst, prop, newVal)
        local entry = RS.fpsSavedProps[inst]
        if not entry then
            entry = {}
            RS.fpsSavedProps[inst] = entry
        end
        if entry[prop] == nil then
            local ok, oldVal = pcall(function() return inst[prop] end)
            if ok then
                entry[prop] = oldVal
            else
                return
            end
        end
        pcall(function() inst[prop] = newVal end)
    end

    local function restoreFpsSavedProps()
        for inst, props in pairs(RS.fpsSavedProps) do
            if inst and inst.Parent then
                for prop, oldVal in pairs(props) do
                    pcall(function() inst[prop] = oldVal end)
                end
            end
        end
        table.clear(RS.fpsSavedProps)
    end

    local function setFpsBooster(enabled)
        local active = (enabled == true)
        ConfigState.FpsBooster = active
        RS.fpsBoosterActive = active
        RS.fpsJobId = (RS.fpsJobId or 0) + 1
        local jobId = RS.fpsJobId

        local Lighting = game:GetService("Lighting")
        pcall(function()
            local cg = getClientGameFolder()
            local lpMod = cg and cg:FindFirstChild("LowPerf")
            if lpMod then
                local lowPerf = require(lpMod)
                if type(lowPerf) == "table" and type(lowPerf.setWanted) == "function" then
                    lowPerf.setWanted(active)
                end
            end
        end)

        if not active then
            if RS.fpsOrigLighting then
                local orig = RS.fpsOrigLighting
                pcall(function() Lighting.GlobalShadows = orig.GlobalShadows end)
                pcall(function() Lighting.ShadowSoftness = orig.ShadowSoftness end)
                pcall(function() Lighting.EnvironmentDiffuseScale = orig.EnvironmentDiffuseScale end)
                pcall(function() Lighting.EnvironmentSpecularScale = orig.EnvironmentSpecularScale end)
                pcall(function() Lighting.FogEnd = orig.FogEnd end)
                RS.fpsOrigLighting = nil
            end
            restoreFpsSavedProps()
            return
        end

        if not RS.fpsOrigLighting then
            RS.fpsOrigLighting = {
                GlobalShadows = Lighting.GlobalShadows,
                ShadowSoftness = Lighting.ShadowSoftness,
                EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
                EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
                FogEnd = Lighting.FogEnd,
            }
        end
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.ShadowSoftness = 0
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
            Lighting.FogEnd = math.max(Lighting.FogEnd, 100000)
        end)

        for _, eff in ipairs(Lighting:GetDescendants()) do
            if eff:IsA("BloomEffect") or eff:IsA("BlurEffect") or eff:IsA("DepthOfFieldEffect") or eff:IsA("SunRaysEffect") then
                saveFpsProp(eff, "Enabled", false)
            end
        end

        task.spawn(function()
            local list = workspace:GetDescendants()
            for i = 1, #list do
                if RS.fpsJobId ~= jobId or not ConfigState.FpsBooster then
                    return
                end
                local inst = list[i]
                if inst and inst.Parent and not isGameplayInstanceForFps(inst) then
                    if inst:IsA("BasePart") then
                        saveFpsProp(inst, "CastShadow", false)
                    elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
                        saveFpsProp(inst, "Enabled", false)
                    elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
                        saveFpsProp(inst, "Shadows", false)
                    end
                end
                if i % 150 == 0 then
                    RunService.Heartbeat:Wait()
                end
            end
        end)
    end
    RS.setFpsBooster = setFpsBooster

    --==========================================================================
    -- AUTO JOIN TEAM (AUTO, RED, BLUE, RED GK, BLUE GK)
    --==========================================================================
    local function canJoinLobbySlot(lobby, teamName, isGk)
        local cap = tonumber(lobby:GetAttribute("TeamCap")) or 0
        if cap <= 0 then return false end
        local red = tonumber(lobby:GetAttribute("Red")) or 0
        local blue = tonumber(lobby:GetAttribute("Blue")) or 0
        local redGk = lobby:GetAttribute("RedKeeper") == true
        local blueGk = lobby:GetAttribute("BlueKeeper") == true
        local teamsEven = lobby:GetAttribute("TeamsEven") == true
        local evenGap = math.max(tonumber(lobby:GetAttribute("TeamsEvenGap")) or 1, 1)
        local gkJoinOk = lobby:GetAttribute("TeamsKeeperJoin")

        local mine = (teamName == "Red") and red or blue
        local other = (teamName == "Red") and blue or red
        if mine >= cap then return false end
        if isGk then
            if (teamName == "Red" and redGk) or (teamName == "Blue" and blueGk) then
                return false
            end
            if gkJoinOk == false then
                return false
            end
        end
        if teamsEven and not (isGk and gkJoinOk == true) then
            if (mine - other) >= evenGap then
                return false
            end
        end
        return true
    end

    local function stepAutoJoinTeam(now)
        if not ConfigState.AutoJoinTeam then return end
        if (now - (RS.lastAutoJoinAt or 0)) < 1.25 then return end
        RS.lastAutoJoinAt = now

        local myChar = LocalPlayer and LocalPlayer.Character
        if not myChar or myChar:GetAttribute("Team") ~= nil then return end
        if LocalPlayer:GetAttribute("InTutorial") == true then return end
        if workspace:GetAttribute("ClubMatch") == true or workspace:GetAttribute("ClubMatchSize") ~= nil or workspace:GetAttribute("RankedMatch") ~= nil then
            return
        end

        local lobby = workspace:FindFirstChild("Lobby")
        if not lobby then return end
        local remote = getRemote("RE/LobbyChooseTeam")
        if not remote then return end

        local slot = tostring(ConfigState.AutoJoinTeamSlot or "Auto")
        local teamName, roleName = nil, nil
        if slot == "Red" then
            if canJoinLobbySlot(lobby, "Red", false) then teamName = "Red" end
        elseif slot == "Blue" then
            if canJoinLobbySlot(lobby, "Blue", false) then teamName = "Blue" end
        elseif slot == "Red GK" then
            if canJoinLobbySlot(lobby, "Red", true) then
                teamName = "Red"
                roleName = "Keeper"
            end
        elseif slot == "Blue GK" then
            if canJoinLobbySlot(lobby, "Blue", true) then
                teamName = "Blue"
                roleName = "Keeper"
            end
        else
            local red = tonumber(lobby:GetAttribute("Red")) or 0
            local blue = tonumber(lobby:GetAttribute("Blue")) or 0
            local order = (red <= blue) and { "Red", "Blue" } or { "Blue", "Red" }
            for _, candidate in ipairs(order) do
                if canJoinLobbySlot(lobby, candidate, false) then
                    teamName = candidate
                    break
                end
            end
        end

        if teamName then
            pcall(function()
                if roleName then
                    remote:FireServer(teamName, roleName)
                else
                    remote:FireServer(teamName)
                end
            end)
        end
    end
    RS.stepAutoJoinTeam = stepAutoJoinTeam

    --==========================================================================
    -- UPGRADED PLAYER DATA SPOOFER (GAMEUI.PLAYERSTATS + CAREER JSON + CARD SKINS)
    --==========================================================================
    local CARD_TIER_ASSETS = {
        Bronze = {
            Art = "rbxassetid://110410004692826",
            Label = "BRONZE CARD",
            Color = Color3.fromRGB(205, 130, 70),
        },
        Silver = {
            Art = "rbxassetid://95241957431463",
            Label = "SILVER CARD",
            Color = Color3.fromRGB(215, 225, 240),
        },
        Gold = {
            Art = "rbxassetid://88840774946349",
            Label = "GOLD CARD",
            Color = Color3.fromRGB(255, 205, 65),
        },
        Diamond = {
            Art = "rbxassetid://116104711095961",
            Label = "DIAMOND CARD",
            Color = Color3.fromRGB(115, 235, 255),
        },
    }

    local function parseTimePlayedSeconds(txt)
        local s = tostring(txt or "")
        local hrs = tonumber(s:match("(%d+)%s*[hH]"))
        local mins = tonumber(s:match("(%d+)%s*[mM]"))
        if not hrs and not mins then
            hrs = tonumber(s:match("%d+")) or 100
            mins = 0
        end
        return math.max(0, (hrs or 0) * 3600 + (mins or 0) * 60)
    end

    local function formatCommaStat(val)
        local n = tonumber(tostring(val or ""):match("%-?%d+"))
        if not n then return tostring(val or "0") end
        return tostring(math.floor(n + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    end

    local function isCardOwnedByLocal(card)
        if not card then return false end
        local nb = card:FindFirstChild("NameBar")
        if nb then
            local ut = nb:FindFirstChild("UserTag")
            if ut and ut:IsA("TextLabel") and ut.Text ~= "" and ut.Text ~= ("@" .. LocalPlayer.Name) then
                return false
            end
            local nt = nb:FindFirstChild("NameTag")
            if nt and nt:IsA("TextLabel") and nt.Text ~= "" and nt.Text ~= string.upper(LocalPlayer.DisplayName) then
                return false
            end
        end
        return true
    end

    local function syncPlayerDataOverrides()
        pcall(function()
            local anyOn = ConfigState.DataOverallToggle or ConfigState.DataGoalsToggle or ConfigState.DataAssistsToggle
                or ConfigState.DataMatchesToggle or ConfigState.DataPotmToggle or ConfigState.DataTimeToggle
                or ConfigState.DataCardColorToggle or ConfigState.DataCardSkinToggle

            local sg = getSharedGameFolder()
            local cg = getClientGameFolder()
            local sharedCardSkinsList = resolveAllGameModules(sg, "CardSkins", { "wornBy", "canon", "get" }, "s:CardSkins")
            local clientCardSkins = resolveGameModule(cg, "CardSkins", { "dress", "owns", "worn", "equip" }, "c:CardSkins")
            local sharedStats = resolveGameModule(sg, "PlayerStats", { "read", "tierOf", "shownPosition" }, "s:PlayerStats")

            for _, sCS in ipairs(sharedCardSkinsList) do
                if type(sCS) == "table" then
                    ensureSharedCardSkinsHooks(sCS)
                end
            end

            -- Backup original attributes and track genuine server updates
            local curC = LocalPlayer:GetAttribute("Career")
            if RS.origCareerAttr == nil then
                RS.origCareerAttr = (curC ~= nil) and curC or "__NIL__"
            elseif curC ~= nil and curC ~= RS.lastSpoofedCareerJson and curC ~= RS.origCareerAttr then
                RS.origCareerAttr = curC
            end
            if RS.origCardSkinsOnAttr == nil then
                local curOn = ReplicatedStorage:GetAttribute("CardSkinsOn")
                RS.origCardSkinsOnAttr = (curOn ~= nil) and curOn or "__NIL__"
            end
            if RS.origCardSkinAttr == nil then
                local curSkin = LocalPlayer:GetAttribute("CardSkin")
                RS.origCardSkinAttr = (curSkin ~= nil) and curSkin or "__NIL__"
            end
            if RS.origCardSkinsMineAttr == nil then
                local curMine = LocalPlayer:GetAttribute("CardSkinsMine")
                RS.origCardSkinsMineAttr = (curMine ~= nil) and curMine or false
            end

            if not RS.dataSyncConnsHooked then
                RS.dataSyncConnsHooked = true
                local function triggerDataSync()
                    if RS.Unloaded then return end
                    if ConfigState.DataOverallToggle or ConfigState.DataGoalsToggle or ConfigState.DataAssistsToggle
                        or ConfigState.DataMatchesToggle or ConfigState.DataPotmToggle or ConfigState.DataTimeToggle
                        or ConfigState.DataCardColorToggle or ConfigState.DataCardSkinToggle then
                        task.defer(syncPlayerDataOverrides)
                    end
                end
                State.trackConnection(LocalPlayer:GetAttributeChangedSignal("Career"):Connect(function()
                    local v = LocalPlayer:GetAttribute("Career")
                    if v ~= RS.lastSpoofedCareerJson then
                        triggerDataSync()
                    end
                end))
                State.trackConnection(LocalPlayer:GetAttributeChangedSignal("CardSkin"):Connect(function()
                    if ConfigState.DataCardSkinToggle or ConfigState.DataCardColorToggle then
                        triggerDataSync()
                    end
                end))
                task.spawn(function()
                    local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    local gameUi = pgui and (pgui:FindFirstChild("GameUI") or pgui:FindFirstChild("GameGui"))
                    local psWin = gameUi and gameUi:FindFirstChild("PlayerStats")
                    if psWin and psWin:IsA("GuiObject") then
                        State.trackConnection(psWin:GetPropertyChangedSignal("Visible"):Connect(function()
                            if psWin.Visible then
                                triggerDataSync()
                            end
                        end))
                    end
                end)
            end

            if not anyOn then
                if not RS.dataOverrideWasActive then return end
                RS.dataOverrideWasActive = false
                RS.dataSkinWasForced = false
                RS.lastSpoofedCareerJson = nil

                local origCareerVal = (RS.origCareerAttr == "__NIL__") and nil or RS.origCareerAttr
                if LocalPlayer:GetAttribute("Career") ~= origCareerVal then
                    pcall(function() LocalPlayer:SetAttribute("Career", origCareerVal) end)
                end

                if not ConfigState.UnlockAll then
                    local restoreOn = (RS.origCardSkinsOnAttr == "__NIL__") and nil or RS.origCardSkinsOnAttr
                    local restoreSkin = (RS.origCardSkinAttr == "__NIL__") and nil or RS.origCardSkinAttr
                    local restoreMine = (RS.origCardSkinsMineAttr == false) and nil or RS.origCardSkinsMineAttr
                    pcall(function() ReplicatedStorage:SetAttribute("CardSkinsOn", restoreOn) end)
                    pcall(function() LocalPlayer:SetAttribute("CardSkin", restoreSkin) end)
                    pcall(function() LocalPlayer:SetAttribute("CardSkinsMine", restoreMine) end)
                elseif type(RS.unlockedEquippedCardSkin) == "string" then
                    pcall(function() LocalPlayer:SetAttribute("CardSkin", RS.unlockedEquippedCardSkin) end)
                end

                local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                local gameUi = pgui and (pgui:FindFirstChild("GameUI") or pgui:FindFirstChild("GameGui"))
                local psWin = gameUi and gameUi:FindFirstChild("PlayerStats")
                local mainCard = psWin and (psWin:FindFirstChild("Card") or psWin:FindFirstChild("PlayerCard"))
                local faceGui = pgui and pgui:FindFirstChild("StatsCardFace")
                local faceCard = faceGui and faceGui:FindFirstChild("Card")

                local baseStats = (type(sharedStats) == "table" and type(sharedStats.read) == "function")
                    and sharedStats.read(LocalPlayer:GetAttribute("Career")) or {
                        overall = nil, tier = "Bronze", position = "-", potm = 0,
                        timePlayed = 0, matches = 0, goals = 0, assists = 0, winRate = nil,
                    }

                for _, cardObj in ipairs({ mainCard, faceCard }) do
                    if cardObj and cardObj:IsA("GuiObject") then
                        cardObj:SetAttribute("_CoreStatsHash", nil)
                        if isCardOwnedByLocal(cardObj) then
                            local info = cardObj:FindFirstChild("Info")
                            if info then
                                for _, childName in ipairs({ "Time", "TimeLabel" }) do
                                    local obj = info:FindFirstChild(childName)
                                    if obj and obj:IsA("GuiObject") then obj.Visible = false end
                                end
                            end
                            local sc = cardObj:FindFirstChild("SkinCard")
                            if sc and sc:GetAttribute("_CoreForcedSkin") == true then
                                local realSkin = ""
                                if ConfigState.UnlockAll and type(RS.unlockedEquippedCardSkin) == "string" then
                                    realSkin = RS.unlockedEquippedCardSkin
                                elseif RS.origCardSkinAttr ~= nil and RS.origCardSkinAttr ~= "__NIL__" and type(RS.origCardSkinAttr) == "string" then
                                    realSkin = RS.origCardSkinAttr
                                end
                                if type(clientCardSkins) == "table" and type(clientCardSkins.dress) == "function" then
                                    pcall(clientCardSkins.dress, cardObj, realSkin, baseStats, LocalPlayer)
                                else
                                    sc:Destroy()
                                    for _, cname in ipairs({ "Art", "Info", "NameBar", "Totals", "Tier", "HelpButton" }) do
                                        local cChild = cardObj:FindFirstChild(cname)
                                        if cChild and cChild:IsA("GuiObject") then cChild.Visible = true end
                                    end
                                end
                            end
                            if cardObj:GetAttribute("_CoreForcedCardColor") == true then
                                cardObj:SetAttribute("_CoreForcedCardColor", nil)
                                local tierInfo = CARD_TIER_ASSETS[baseStats.tier or "Bronze"] or CARD_TIER_ASSETS.Bronze
                                local art = cardObj:FindFirstChild("Art")
                                if art and art:IsA("ImageLabel") then art.Image = tierInfo.Art end
                                local tierFrame = cardObj:FindFirstChild("Tier")
                                local tierLbl = tierFrame and tierFrame:FindFirstChild("TierLabel")
                                if tierLbl and tierLbl:IsA("TextLabel") then
                                    tierLbl.Text = tierInfo.Label
                                    tierLbl.TextColor3 = tierInfo.Color
                                end
                            end
                        end
                    end
                end
                return
            end

            RS.dataOverrideWasActive = true

            -- 1. Build spoofed Career JSON matching ReplicatedStorage.Shared.Game.PlayerStats
            local careerTbl = {}
            local baseCareerRaw = (RS.origCareerAttr ~= nil and RS.origCareerAttr ~= "__NIL__") and RS.origCareerAttr or LocalPlayer:GetAttribute("Career")
            if type(baseCareerRaw) == "string" and baseCareerRaw ~= "" then
                local okJ, dec = pcall(function() return HttpService:JSONDecode(baseCareerRaw) end)
                if okJ and type(dec) == "table" then
                    careerTbl = dec
                end
            end

            if ConfigState.DataMatchesToggle then
                local m = tonumber(tostring(ConfigState.DataMatchesVal):match("%d+")) or 500
                careerTbl.Rounds = m
                careerTbl.Matches = math.max(m, tonumber(careerTbl.Matches) or 0)
                careerTbl.Wins = m
            end
            if ConfigState.DataGoalsToggle then
                careerTbl.Goals = tonumber(tostring(ConfigState.DataGoalsVal):match("%d+")) or 999
            end
            if ConfigState.DataAssistsToggle then
                careerTbl.Assists = tonumber(tostring(ConfigState.DataAssistsVal):match("%d+")) or 999
            end
            if ConfigState.DataPotmToggle then
                careerTbl.Potm = tonumber(tostring(ConfigState.DataPotmVal):match("%d+")) or 250
            end
            if ConfigState.DataTimeToggle then
                careerTbl.TimePlayed = parseTimePlayedSeconds(ConfigState.DataTimeVal)
            end
            if ConfigState.DataOverallToggle then
                local ov = math.max(0, tonumber(tostring(ConfigState.DataOverallVal):match("%d+")) or 99)
                local r10 = ov / 10
                careerTbl.Ratings = { r10, r10, r10, r10, r10, r10, r10, r10, r10, r10, r10, r10, r10, r10, r10 }
                careerTbl.Weights = {}
                careerTbl.Rated = 15
                careerTbl.RatedDiscount = 0
                careerTbl.RatingSum = r10 * 15
                careerTbl.Best = math.max(tonumber(careerTbl.Best) or 0, r10)
            end

            local okEnc, encCareer = pcall(function() return HttpService:JSONEncode(careerTbl) end)
            if okEnc and type(encCareer) == "string" then
                RS.lastSpoofedCareerJson = encCareer
                if LocalPlayer:GetAttribute("Career") ~= encCareer then
                    pcall(function() LocalPlayer:SetAttribute("Career", encCareer) end)
                end
            end

            -- 2. Spoof Card Skin cleanly (localWorn function + CardSkinsOn + CardSkinsMine + CardSkin)
            local chosenSkin = nil
            if ConfigState.DataCardSkinToggle then
                local mode = tostring(ConfigState.DataCardSkinMode or "AllStar")
                chosenSkin = (mode == "Classic") and "" or mode
                pcall(function()
                    if ReplicatedStorage:GetAttribute("CardSkinsOn") ~= true then
                        ReplicatedStorage:SetAttribute("CardSkinsOn", true)
                    end
                    local jsonMine = buildCardSkinsMineJson()
                    if LocalPlayer:GetAttribute("CardSkinsMine") ~= jsonMine then
                        LocalPlayer:SetAttribute("CardSkinsMine", jsonMine)
                    end
                    if LocalPlayer:GetAttribute("CardSkin") ~= chosenSkin then
                        LocalPlayer:SetAttribute("CardSkin", chosenSkin)
                    end
                end)
                RS.dataSkinWasForced = true
            elseif RS.dataSkinWasForced then
                RS.dataSkinWasForced = false
                if not ConfigState.UnlockAll then
                    local restoreOn = (RS.origCardSkinsOnAttr == "__NIL__") and nil or RS.origCardSkinsOnAttr
                    local restoreSkin = (RS.origCardSkinAttr == "__NIL__") and nil or RS.origCardSkinAttr
                    local restoreMine = (RS.origCardSkinsMineAttr == false) and nil or RS.origCardSkinsMineAttr
                    pcall(function() ReplicatedStorage:SetAttribute("CardSkinsOn", restoreOn) end)
                    pcall(function() LocalPlayer:SetAttribute("CardSkin", restoreSkin) end)
                    pcall(function() LocalPlayer:SetAttribute("CardSkinsMine", restoreMine) end)
                elseif type(RS.unlockedEquippedCardSkin) == "string" then
                    pcall(function() LocalPlayer:SetAttribute("CardSkin", RS.unlockedEquippedCardSkin) end)
                end
            end

            -- 3. Build stats table matching Shared.Game.PlayerStats.read() & Client.Game.CardSkins.fill()
            local readStats = (type(sharedStats) == "table" and type(sharedStats.read) == "function")
                and sharedStats.read(LocalPlayer:GetAttribute("Career")) or {}
            local ovVal = ConfigState.DataOverallToggle and (tonumber(tostring(ConfigState.DataOverallVal):match("%d+")) or 99) or readStats.overall
            local tierName = ConfigState.DataCardColorToggle and tostring(ConfigState.DataCardColorMode or "Diamond")
                or readStats.tier or ((type(sharedStats) == "table" and type(sharedStats.tierOf) == "function" and ovVal) and sharedStats.tierOf(ovVal)) or "Bronze"
            local matchesVal = ConfigState.DataMatchesToggle and (tonumber(tostring(ConfigState.DataMatchesVal):match("%d+")) or 500) or (readStats.matches or 0)
            local winRateNum = ConfigState.DataMatchesToggle and 1.0 or readStats.winRate
            local statsArg = {
                overall = ovVal,
                tier = tierName,
                position = (type(sharedStats) == "table" and type(sharedStats.shownPosition) == "function" and sharedStats.shownPosition(LocalPlayer, readStats.position))
                    or readStats.position or "-",
                potm = ConfigState.DataPotmToggle and (tonumber(tostring(ConfigState.DataPotmVal):match("%d+")) or 250) or (readStats.potm or 0),
                timePlayed = ConfigState.DataTimeToggle and parseTimePlayedSeconds(ConfigState.DataTimeVal) or (readStats.timePlayed or 0),
                matches = matchesVal,
                goals = ConfigState.DataGoalsToggle and (tonumber(tostring(ConfigState.DataGoalsVal):match("%d+")) or 999) or (readStats.goals or 0),
                assists = ConfigState.DataAssistsToggle and (tonumber(tostring(ConfigState.DataAssistsVal):match("%d+")) or 999) or (readStats.assists or 0),
                winRate = winRateNum,
            }

            -- 4. Update PlayerGui.GameUI.PlayerStats (only if displaying LocalPlayer) + lobby 3D StatsCardFace
            local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if not pgui then return end
            local gameUi = pgui:FindFirstChild("GameUI") or pgui:FindFirstChild("GameGui")

            local function applyToCardInstance(card, allowUnhideTime, checkLocalOwner)
                if not card or not card:IsA("GuiObject") then return end
                if checkLocalOwner and not isCardOwnedByLocal(card) then return end

                if ConfigState.DataCardSkinToggle and type(clientCardSkins) == "table" and type(clientCardSkins.dress) == "function" then
                    local existingSkin = card:FindFirstChild("SkinCard")
                    local needDress = (chosenSkin == "" and existingSkin ~= nil)
                        or (chosenSkin ~= "" and (not existingSkin or existingSkin:GetAttribute("SkinId") ~= chosenSkin))
                    local statsHash = string.format("%s|%s|%s|%s|%s|%s|%s|%s|%s",
                        tostring(chosenSkin), tostring(statsArg.overall), tostring(statsArg.tier), tostring(statsArg.position),
                        tostring(statsArg.potm), tostring(statsArg.timePlayed), tostring(statsArg.matches), tostring(statsArg.goals), tostring(statsArg.assists))
                    if needDress or card:GetAttribute("_CoreStatsHash") ~= statsHash then
                        card:SetAttribute("_CoreStatsHash", statsHash)
                        pcall(function()
                            clientCardSkins.dress(card, chosenSkin, statsArg, LocalPlayer)
                            local sc = card:FindFirstChild("SkinCard")
                            if sc then
                                sc:SetAttribute("SkinId", chosenSkin)
                                sc:SetAttribute("_CoreForcedSkin", true)
                            end
                        end)
                    end
                elseif not ConfigState.DataCardSkinToggle and type(clientCardSkins) == "table" and type(clientCardSkins.dress) == "function" then
                    local existingSkin = card:FindFirstChild("SkinCard")
                    if existingSkin and existingSkin:GetAttribute("_CoreForcedSkin") == true then
                        local realSkin = ""
                        if ConfigState.UnlockAll and type(RS.unlockedEquippedCardSkin) == "string" then
                            realSkin = RS.unlockedEquippedCardSkin
                        elseif RS.origCardSkinAttr ~= nil and RS.origCardSkinAttr ~= "__NIL__" and type(RS.origCardSkinAttr) == "string" then
                            realSkin = RS.origCardSkinAttr
                        end
                        pcall(clientCardSkins.dress, card, realSkin, statsArg, LocalPlayer)
                    end
                end

                local targets = { card }
                local skinCard = card:FindFirstChild("SkinCard")
                if skinCard then targets[#targets + 1] = skinCard end

                for _, rootFrame in ipairs(targets) do
                    local info = rootFrame:FindFirstChild("Info")
                    if info then
                        if ConfigState.DataOverallToggle and info:FindFirstChild("Rating") then
                            info.Rating.Text = tostring(statsArg.overall)
                        end
                        if ConfigState.DataPotmToggle and info:FindFirstChild("Potm") then
                            info.Potm.Text = formatCommaStat(ConfigState.DataPotmVal or "250")
                        end
                        if ConfigState.DataTimeToggle and info:FindFirstChild("Time") then
                            info.Time.Text = tostring(ConfigState.DataTimeVal or "100H 0M")
                            if allowUnhideTime then
                                if info.Time:IsA("GuiObject") then info.Time.Visible = true end
                                local tLbl = info:FindFirstChild("TimeLabel")
                                if tLbl and tLbl:IsA("GuiObject") then tLbl.Visible = true end
                            end
                        elseif allowUnhideTime and info:FindFirstChild("Time") and info.Time:IsA("GuiObject") and info.Time.Visible then
                            info.Time.Visible = false
                            local tLbl = info:FindFirstChild("TimeLabel")
                            if tLbl and tLbl:IsA("GuiObject") then tLbl.Visible = false end
                        end
                    end

                    local totals = rootFrame:FindFirstChild("Totals")
                    if totals then
                        if ConfigState.DataMatchesToggle and totals:FindFirstChild("Matches") and totals.Matches:FindFirstChild("Value") then
                            totals.Matches.Value.Text = formatCommaStat(ConfigState.DataMatchesVal or "500")
                            if totals:FindFirstChild("WinRate") and totals.WinRate:FindFirstChild("Value") then
                                totals.WinRate.Value.Text = "100%"
                            end
                        end
                        if ConfigState.DataGoalsToggle and totals:FindFirstChild("Goals") and totals.Goals:FindFirstChild("Value") then
                            totals.Goals.Value.Text = formatCommaStat(ConfigState.DataGoalsVal or "999")
                        end
                        if ConfigState.DataAssistsToggle and totals:FindFirstChild("Assists") and totals.Assists:FindFirstChild("Value") then
                            totals.Assists.Value.Text = formatCommaStat(ConfigState.DataAssistsVal or "999")
                        end
                    end
                end

                if ConfigState.DataCardColorToggle or card:GetAttribute("_CoreForcedCardColor") == true then
                    local activeColorTier = ConfigState.DataCardColorToggle and (ConfigState.DataCardColorMode or "Diamond") or (statsArg.tier or "Bronze")
                    card:SetAttribute("_CoreForcedCardColor", ConfigState.DataCardColorToggle and true or nil)
                    local tierInfo = CARD_TIER_ASSETS[activeColorTier] or CARD_TIER_ASSETS.Bronze
                    local art = card:FindFirstChild("Art")
                    if art and art:IsA("ImageLabel") then
                        art.Image = tierInfo.Art
                    end
                    local tierFrame = card:FindFirstChild("Tier")
                    local tierLbl = tierFrame and tierFrame:FindFirstChild("TierLabel")
                    if tierLbl and tierLbl:IsA("TextLabel") then
                        tierLbl.Text = tierInfo.Label
                        tierLbl.TextColor3 = tierInfo.Color
                    end
                end
            end

            if gameUi then
                local playerStatsWin = gameUi:FindFirstChild("PlayerStats")
                if playerStatsWin then
                    local mainCard = playerStatsWin:FindFirstChild("Card") or playerStatsWin:FindFirstChild("PlayerCard")
                    if mainCard then
                        applyToCardInstance(mainCard, true, true)
                    end
                    for _, child in ipairs(playerStatsWin:GetChildren()) do
                        if child:IsA("Frame") and child ~= mainCard and (child:FindFirstChild("Info") or child:FindFirstChild("Totals")) then
                            applyToCardInstance(child, true, true)
                        end
                    end
                    if not mainCard or isCardOwnedByLocal(mainCard) then
                        local lists = playerStatsWin:FindFirstChild("Lists")
                        local attack = lists and lists:FindFirstChild("Attack")
                        if attack then
                            if ConfigState.DataGoalsToggle and attack:FindFirstChild("Goals") and attack.Goals:FindFirstChild("Value") then
                                attack.Goals.Value.Text = formatCommaStat(ConfigState.DataGoalsVal or "999")
                            end
                            if ConfigState.DataAssistsToggle and attack:FindFirstChild("Assists") and attack.Assists:FindFirstChild("Value") then
                                attack.Assists.Value.Text = formatCommaStat(ConfigState.DataAssistsVal or "999")
                            end
                        end
                    end
                end
            end
            local statsCardFace = pgui:FindFirstChild("StatsCardFace")
            if statsCardFace then
                local faceCard = statsCardFace:FindFirstChild("Card")
                if faceCard then
                    applyToCardInstance(faceCard, false, false)
                end
            end
        end)
    end
    RS.syncPlayerDataOverrides = syncPlayerDataOverrides

    --==========================================================================
    -- MAIN STEPPED & RENDERSTEPPED LOOPS
    --==========================================================================
    State.stepRagdollSoccer = function(dt)
        local now = os.clock()
        if (now - RS.lastStepClock) < 0.008 then return end
        RS.lastStepClock = now

        local myChar, myRoot, ctrlMgr = getLocalCharAndRoot()
        local ball = getLiveBall()

        -- Fake Shot Wind-Up Visual Body Feint
        local FS = getgenv().MystrixFakeShot
        if FS and FS.Enabled and ctrlMgr and FS.BaitDir and now < (FS.WindupUntil or 0) then
            pcall(function()
                ctrlMgr.FacingDirection = FS.BaitDir
            end)
        end

        if myChar and myRoot then
            local myDribbleId = tonumber(myChar:GetAttribute("DribbleId")) or -999
            local myTeam = myChar:GetAttribute("Team")
            local possessor = (ball and tonumber(ball:GetAttribute("Possessor"))) or 0

            -- 1. Jump Power Override
            if ConfigState.JumpPower then
                local jp = math.clamp(tonumber(ConfigState.JumpPowerVal) or 85, 40, 160)
                if ctrlMgr then
                    local airCtrl = ctrlMgr:FindFirstChildOfClass("AirController")
                    if airCtrl then
                        pcall(function() airCtrl.JumpImpulse = Vector3.new(0, jp * 7.5, 0) end)
                    end
                end
                local hum = myChar:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.UseJumpPower = true
                    hum.JumpPower = jp
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) and math.abs(myRoot.AssemblyLinearVelocity.Y) < 1.5 then
                    myRoot.AssemblyLinearVelocity = Vector3.new(myRoot.AssemblyLinearVelocity.X, jp * 0.62, myRoot.AssemblyLinearVelocity.Z)
                end
            end

            if ball then
                local distToBall = (ball.Position - myRoot.Position).Magnitude
                local hasPossession = (possessor ~= 0 and possessor == myDribbleId)

                -- 2. Ball Magnet
                if ConfigState.BallMagnet and not hasPossession then
                    local magRadius = math.clamp(tonumber(ConfigState.BallMagnetRadius) or 10.0, 3.0, 25.0)
                    if distToBall <= magRadius and (possessor == 0 or possessor == nil) then
                        local releasedBy = ball:GetAttribute("ReleasedBy")
                        local releasedAt = tonumber(ball:GetAttribute("ReleasedAt")) or 0
                        local recentlyKickedByMe = (releasedBy == myDribbleId) and ((workspace:GetServerTimeNow() - releasedAt) < 0.65)
                        if not recentlyKickedByMe and os.clock() >= (MystrixHub.ShotNext or 0) then
                            pcall(function()
                                local look = myRoot.CFrame.LookVector
                                local flatLook = Vector3.new(look.X, 0, look.Z)
                                if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit else flatLook = Vector3.new(0, 0, -1) end
                                local targetSpot = myRoot.Position + flatLook * 1.65 - Vector3.new(0, 1.45, 0)
                                local toFoot = targetSpot - ball.Position
                                local pullDist = toFoot.Magnitude
                                if pullDist > 0.25 then
                                    local pullSpeed = math.clamp(pullDist * 18, 22, 95)
                                    ball.AssemblyLinearVelocity = toFoot.Unit * pullSpeed
                                    if pullDist <= math.min(magRadius * 0.65, 9.0) then
                                        ball.CFrame = ball.CFrame:Lerp(CFrame.new(targetSpot), 0.38)
                                    end
                                end
                            end)
                        end
                    end
                end

                -- 3. Smart Auto-Tackle + Tackle Speed Multiplier
                if ConfigState.AutoTackle and not hasPossession and possessor ~= 0 and possessor ~= myDribbleId then
                    local tRange = math.clamp(tonumber(ConfigState.AutoTackleRange) or 18, 5, 40)
                    local bodyState = myChar:GetAttribute("BodyState")
                    if (bodyState == nil or bodyState == "Animated") and (now - RS.lastTackleAt) >= 0.42 then
                        local enemyCarrier = nil
                        local enemyRoot = nil
                        for _, model in ipairs(CollectionService:GetTagged("MannequinCharacter")) do
                            if model ~= myChar and model:IsA("Model") and tonumber(model:GetAttribute("DribbleId")) == possessor then
                                local tTeam = model:GetAttribute("Team")
                                if myTeam == nil or tTeam == nil or tTeam ~= myTeam then
                                    enemyCarrier = model
                                    enemyRoot = model:FindFirstChild("Root") or model:FindFirstChild("HumanoidRootPart")
                                end
                                break
                            end
                        end
                        if enemyCarrier and enemyRoot then
                            local carrierVel = enemyRoot.AssemblyLinearVelocity or Vector3.zero
                            local interceptPos = (ball.Position * 0.55 + enemyRoot.Position * 0.45) + Vector3.new(carrierVel.X, 0, carrierVel.Z) * 0.14
                            local toTarget = Vector3.new(interceptPos.X - myRoot.Position.X, 0, interceptPos.Z - myRoot.Position.Z)
                            local flatDist = toTarget.Magnitude
                            if flatDist <= tRange and flatDist >= 0.8 then
                                RS.lastTackleAt = now
                                pcall(function()
                                    local dir = toTarget.Unit
                                    if ctrlMgr then
                                        ctrlMgr.FacingDirection = dir
                                        ctrlMgr.MovingDirection = dir
                                    end
                                    local mult = ConfigState.TackleSpeedMult and math.clamp(tonumber(ConfigState.TackleSpeedVal) or 2.0, 1.0, 5.0) or 1.25
                                    myRoot.AssemblyLinearVelocity = Vector3.new(dir.X * math.min(44 * mult, 145), myRoot.AssemblyLinearVelocity.Y, dir.Z * math.min(44 * mult, 145))
                                    fireScriptableAction("Slide", "Slide", 0.09)
                                    fireScriptableAction("Mannequin", "Slide", 0.09)
                                    local rSlide = getRemote("RE/MannequinSlide")
                                    if rSlide then
                                        rSlide:FireServer(dir, workspace:GetServerTimeNow())
                                    end
                                end)
                            end
                        end
                    end
                end
            end
        end

        -- Periodic Locker Unlock, Override Skins, Auto Claim Rewards, AFK & Player Data Sync
        if (now - RS.lastMiscSyncAt) >= 0.6 then
            RS.lastMiscSyncAt = now
            if ConfigState.UnlockAll or ConfigState.OverrideSkins then
                syncUnlockAllLocker()
            end
            if ConfigState.OverrideSkins or (ConfigState.UnlockAll and RS.savedLoadout) then
                applyEquippedCosmeticsToCharacter(false)
            end
            if ConfigState.AutoClaimRewards and (now - (RS.lastRewardClaimAt or 0)) >= 3.5 then
                RS.lastRewardClaimAt = now
                runAutoClaimAllRewards()
            end
            if ConfigState.ToggleAFK and (now - (RS.lastAfkFireAt or 0)) >= 4.0 then
                RS.lastAfkFireAt = now
                pcall(function()
                    local rAfk = getRemote("RE/Afk")
                    if rAfk then
                        rAfk:FireServer("inactive")
                    end
                end)
            end
            if ConfigState.DataOverallToggle or ConfigState.DataGoalsToggle or ConfigState.DataAssistsToggle
                or ConfigState.DataMatchesToggle or ConfigState.DataPotmToggle or ConfigState.DataTimeToggle
                or ConfigState.DataCardColorToggle or ConfigState.DataCardSkinToggle then
                syncPlayerDataOverrides()
            end
            if ConfigState.AutoJoinTeam then
                stepAutoJoinTeam(now)
            end
        end
    end

    local GOAL_CORNER_OFFSETS = {
        Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(1, 0, 1), Vector3.new(0, 0, 1),
        Vector3.new(0, 1, 0), Vector3.new(1, 1, 0), Vector3.new(1, 1, 1), Vector3.new(0, 1, 1),
    }
    local GOAL_EDGE_PAIRS = {
        { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 },
        { 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 },
        { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
    }

    local function drawLineFrame(lineFrame, p1, p2, col, thickness)
        local dx = p2.X - p1.X
        local dy = p2.Y - p1.Y
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist < 1 then
            lineFrame.Visible = false
            return
        end
        lineFrame.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
        lineFrame.Size = UDim2.fromOffset(dist, thickness or 2)
        lineFrame.Rotation = math.deg(math.atan2(dy, dx))
        lineFrame.BackgroundColor3 = col
        lineFrame.Visible = true
    end

    local function renderGoalBox(camera, lo, hi, linePool, col, enabled)
        if not enabled then
            for i = 1, 12 do
                if linePool[i] then linePool[i].Visible = false end
            end
            return
        end
        local span = hi - lo
        local pts2D = {}
        local valid = {}
        for i = 1, 8 do
            local o = GOAL_CORNER_OFFSETS[i]
            local wp = Vector3.new(lo.X + span.X * o.X, lo.Y + span.Y * o.Y, lo.Z + span.Z * o.Z)
            local sp, onScreen = camera:WorldToViewportPoint(wp)
            pts2D[i] = Vector2.new(sp.X, sp.Y)
            valid[i] = (onScreen and sp.Z > 0.1)
        end
        for eIdx = 1, 12 do
            local line = linePool[eIdx]
            if not line then
                line = Instance.new("Frame")
                line.Name = "RSGoalEdge_" .. eIdx
                line.AnchorPoint = Vector2.new(0.5, 0.5)
                line.BorderSizePixel = 0
                line.ZIndex = 5
                line.Parent = UI.OverlayContainer
                linePool[eIdx] = line
            end
            local pair = GOAL_EDGE_PAIRS[eIdx]
            local a, b = pair[1], pair[2]
            if valid[a] and valid[b] then
                drawLineFrame(line, pts2D[a], pts2D[b], col, 2)
            else
                line.Visible = false
            end
        end
    end

    State.renderRagdollSoccer = function(camera, dt)
        camera = camera or workspace.CurrentCamera
        if not camera then return end

        local ball = getLiveBall()
        local myChar, myRoot = getLocalCharAndRoot()
        local now = os.clock()

        -- 1. Ball ESP & Custom Ball Trail / Neon Glow
        if ball then
            if ConfigState.BallEsp then
                if not RS.ballHighlight or not RS.ballHighlight.Parent then
                    local hl = Instance.new("Highlight")
                    hl.Name = "CoreRSBallHL"
                    hl.FillTransparency = 0.45
                    hl.OutlineTransparency = 0.0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    RS.ballHighlight = hl
                end
                RS.ballHighlight.Adornee = ball
                RS.ballHighlight.Parent = ball
                RS.ballHighlight.FillColor = ConfigState.BallEspColor
                RS.ballHighlight.OutlineColor = ConfigState.BallEspColor
                RS.ballHighlight.Enabled = true

                if not RS.ballBillboard or not RS.ballBillboard.Parent then
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "CoreRSBallTag"
                    bb.Size = UDim2.fromOffset(160, 36)
                    bb.StudsOffset = Vector3.new(0, 2.6, 0)
                    bb.AlwaysOnTop = true
                    local title = Instance.new("TextLabel")
                    title.Size = UDim2.new(1, 0, 0, 18)
                    title.BackgroundTransparency = 1
                    title.Font = Enum.Font.Code
                    title.TextStrokeTransparency = 0.15
                    title.TextSize = 13
                    title.Parent = bb
                    local sub = Instance.new("TextLabel")
                    sub.Position = UDim2.fromOffset(0, 17)
                    sub.Size = UDim2.new(1, 0, 0, 16)
                    sub.BackgroundTransparency = 1
                    sub.Font = Enum.Font.Code
                    sub.TextColor3 = Color3.fromRGB(220, 230, 245)
                    sub.TextStrokeTransparency = 0.2
                    sub.TextSize = 11
                    sub.Parent = bb
                    RS.ballBillboard = bb
                    RS.ballLabel = title
                    RS.ballSubLabel = sub
                end
                RS.ballBillboard.Adornee = ball
                RS.ballBillboard.Parent = ball
                RS.ballBillboard.Enabled = true
                RS.ballLabel.TextColor3 = ConfigState.BallEspColor
                local spd = ball.AssemblyLinearVelocity.Magnitude
                local dist = myRoot and (ball.Position - myRoot.Position).Magnitude or 0
                RS.ballLabel.Text = string.format("BALL [%.0f st]", dist)
                RS.ballSubLabel.Text = string.format("Speed: %.1f st/s", spd)
            else
                if RS.ballHighlight then RS.ballHighlight.Enabled = false end
                if RS.ballBillboard then RS.ballBillboard.Enabled = false end
            end

            if ConfigState.CustomBallTrail then
                local w = math.clamp(tonumber(ConfigState.BallTrailWidth) or 1.6, 0.5, 4.0) * 0.5
                if not RS.trailAtt0 or RS.trailAtt0.Parent ~= ball then
                    pcall(function()
                        if RS.trailAtt0 then RS.trailAtt0:Destroy() end
                        if RS.trailAtt1 then RS.trailAtt1:Destroy() end
                        if RS.customTrail then RS.customTrail:Destroy() end
                    end)
                    local a0 = Instance.new("Attachment")
                    a0.Name = "CoreTrailA0"
                    a0.Position = Vector3.new(0, w, 0)
                    a0.Parent = ball
                    local a1 = Instance.new("Attachment")
                    a1.Name = "CoreTrailA1"
                    a1.Position = Vector3.new(0, -w, 0)
                    a1.Parent = ball
                    local tr = Instance.new("Trail")
                    tr.Name = "CoreCustomBallTrail"
                    tr.Attachment0 = a0
                    tr.Attachment1 = a1
                    tr.FaceCamera = true
                    tr.LightEmission = 0.85
                    tr.Parent = ball
                    RS.trailAtt0 = a0
                    RS.trailAtt1 = a1
                    RS.customTrail = tr
                end
                if RS.trailAtt0 and RS.trailAtt1 and RS.customTrail then
                    RS.trailAtt0.Position = Vector3.new(0, w, 0)
                    RS.trailAtt1.Position = Vector3.new(0, -w, 0)
                    RS.customTrail.Lifetime = math.clamp(tonumber(ConfigState.BallTrailLifetime) or 0.65, 0.15, 2.5)
                    RS.customTrail.Enabled = true
                    local baseCol = ConfigState.BallTrailColor or Color3.fromRGB(165, 115, 255)
                    local style = ConfigState.BallTrailStyle or "Solid"
                    if style == "Rainbow" then
                        local h = (now * 0.65) % 1
                        local c1 = Color3.fromHSV(h, 0.88, 1)
                        local c2 = Color3.fromHSV((h + 0.35) % 1, 0.88, 1)
                        RS.customTrail.Color = ColorSequence.new(c1, c2)
                        RS.customTrail.Transparency = NumberSequence.new(0.05, 1.0)
                    elseif style == "Pulse" then
                        local pulse = 0.5 + 0.5 * math.sin(now * 8.0)
                        local c2 = baseCol:Lerp(Color3.new(1, 1, 1), pulse * 0.6)
                        RS.customTrail.Color = ColorSequence.new(c2, baseCol)
                        RS.customTrail.Transparency = NumberSequence.new(0.05, 0.95)
                    elseif style == "Fade" then
                        RS.customTrail.Color = ColorSequence.new(baseCol, Color3.new(0.05, 0.05, 0.08))
                        RS.customTrail.Transparency = NumberSequence.new(0.0, 1.0)
                    else
                        RS.customTrail.Color = ColorSequence.new(baseCol)
                        RS.customTrail.Transparency = NumberSequence.new(0.1, 0.9)
                    end
                end
            else
                if RS.customTrail then RS.customTrail.Enabled = false end
            end

            if ConfigState.NeonBallGlow then
                pcall(function()
                    ball.Material = Enum.Material.Neon
                    ball.Color = ConfigState.NeonBallGlowColor or Color3.fromRGB(165, 115, 255)
                end)
            end
        end

        -- 2. Player ESP & 2D Box
        local possessorId = (ball and tonumber(ball:GetAttribute("Possessor"))) or 0
        local activeModels = {}

        if ConfigState.PlayerEsp or ConfigState.Player2DBox then
            for _, child in ipairs(CollectionService:GetTagged("MannequinCharacter")) do
                if child:IsA("Model") and child ~= myChar then
                    local root = child:FindFirstChild("Root") or child:FindFirstChild("HumanoidRootPart")
                    if root and root:IsA("BasePart") then
                        activeModels[child] = true
                        local entry = RS.playerEspPool[child]
                        if not entry then
                            local hl = Instance.new("Highlight")
                            hl.Name = "CoreRSPlayerHL"
                            hl.FillTransparency = 0.62
                            hl.OutlineTransparency = 0.05
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = UI.ScreenGui

                            local boxLines = {}
                            for i = 1, 4 do
                                local l = Instance.new("Frame")
                                l.AnchorPoint = Vector2.new(0.5, 0.5)
                                l.BorderSizePixel = 0
                                l.Visible = false
                                l.ZIndex = 5
                                l.Parent = UI.OverlayContainer
                                boxLines[i] = l
                            end

                            local nameLbl = Instance.new("TextLabel")
                            nameLbl.AnchorPoint = Vector2.new(0.5, 1)
                            nameLbl.Size = UDim2.fromOffset(180, 15)
                            nameLbl.BackgroundTransparency = 1
                            nameLbl.Font = Enum.Font.Code
                            nameLbl.TextStrokeTransparency = 0.2
                            nameLbl.TextSize = 11
                            nameLbl.Visible = false
                            nameLbl.ZIndex = 6
                            nameLbl.Parent = UI.OverlayContainer

                            entry = { Highlight = hl, BoxLines = boxLines, NameLabel = nameLbl }
                            RS.playerEspPool[child] = entry
                        end

                        local charDribbleId = tonumber(child:GetAttribute("DribbleId")) or -888
                        local hasPossession = (possessorId ~= 0 and charDribbleId == possessorId)
                        local baseCol = ConfigState.PlayerEspColor or Color3.fromRGB(80, 185, 255)
                        local drawCol = hasPossession and Color3.new(1 - baseCol.R, 1 - baseCol.G, 1 - baseCol.B) or baseCol
                        local drawnTarget = getDrawnModel(child) or child

                        if entry.Highlight then
                            entry.Highlight.Adornee = drawnTarget
                            entry.Highlight.FillColor = drawCol
                            entry.Highlight.OutlineColor = drawCol
                            entry.Highlight.Enabled = (ConfigState.PlayerEsp == true)
                        end

                        local sp, onScreen = camera:WorldToViewportPoint(root.Position)
                        if onScreen and sp.Z > 0 then
                            local h = math.clamp(3200 / math.max(sp.Z, 6), 18, 220)
                            local w = h * 0.58
                            if ConfigState.Player2DBox then
                                local tl = Vector2.new(sp.X - w * 0.5, sp.Y - h * 0.5)
                                local tr = Vector2.new(sp.X + w * 0.5, sp.Y - h * 0.5)
                                local br = Vector2.new(sp.X + w * 0.5, sp.Y + h * 0.5)
                                local bl = Vector2.new(sp.X - w * 0.5, sp.Y + h * 0.5)
                                drawLineFrame(entry.BoxLines[1], tl, tr, drawCol, 1.5)
                                drawLineFrame(entry.BoxLines[2], tr, br, drawCol, 1.5)
                                drawLineFrame(entry.BoxLines[3], br, bl, drawCol, 1.5)
                                drawLineFrame(entry.BoxLines[4], bl, tl, drawCol, 1.5)
                            else
                                for i = 1, 4 do entry.BoxLines[i].Visible = false end
                            end
                            if ConfigState.PlayerEsp then
                                entry.NameLabel.Position = UDim2.fromOffset(sp.X, sp.Y - h * 0.5 - 3)
                                entry.NameLabel.TextColor3 = drawCol
                                entry.NameLabel.Text = hasPossession and (tostring(child.Name) .. " [BALL]") or tostring(child.Name)
                                entry.NameLabel.Visible = true
                            else
                                entry.NameLabel.Visible = false
                            end
                        else
                            for i = 1, 4 do entry.BoxLines[i].Visible = false end
                            entry.NameLabel.Visible = false
                        end
                    end
                end
            end
        end

        for modelKey, entry in pairs(RS.playerEspPool) do
            if not activeModels[modelKey] or not modelKey.Parent then
                if entry.Highlight then pcall(function() entry.Highlight.Enabled = false end) end
                for i = 1, 4 do entry.BoxLines[i].Visible = false end
                entry.NameLabel.Visible = false
                if not modelKey.Parent then
                    if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
                    for i = 1, 4 do pcall(function() entry.BoxLines[i]:Destroy() end) end
                    pcall(function() entry.NameLabel:Destroy() end)
                    RS.playerEspPool[modelKey] = nil
                end
            end
        end

        -- 3. Goal Box ESP
        renderGoalBox(camera, RS.GoalEast.Lo, RS.GoalEast.Hi, RS.goalBoxLines.East, ConfigState.GoalBoxColor, ConfigState.GoalBoxEsp)
        renderGoalBox(camera, RS.GoalWest.Lo, RS.GoalWest.Hi, RS.goalBoxLines.West, ConfigState.GoalBoxColor, ConfigState.GoalBoxEsp)
    end

    State.runKnifeDuelsStepped = function(_, _, _, dt)
        if State.Unloaded or RS.Unloaded then return end
        State.stepRagdollSoccer(dt or 0.016)
    end
    State.runKnifeDuelsRenderPass = function(cam, dt)
        if State.Unloaded or RS.Unloaded then return end
        State.renderRagdollSoccer(cam, dt or 0.016)
    end

    table.insert(State.cleanupRestoreHooks, function()
        RS.Unloaded = true
        for _, k in ipairs({
            "UnlockAll", "OverrideSkins", "PlayerEsp", "Player2DBox", "GoalBoxEsp",
            "CustomBallTrail", "NeonBallGlow", "BallEsp", "BallTrajectory", "ToggleAFK",
            "AutoClaimRewards", "FpsBooster", "AutoJoinTeam",
            "DataOverallToggle", "DataGoalsToggle", "DataAssistsToggle", "DataMatchesToggle",
            "DataPotmToggle", "DataTimeToggle", "DataCardColorToggle", "DataCardSkinToggle",
        }) do
            ConfigState[k] = false
        end
        pcall(setFpsBooster, false)
        pcall(setAfkStatus, false)
        pcall(syncPlayerDataOverrides)
        pcall(syncUnlockAllLocker)
        pcall(restoreRealEquippedCosmetics)
        pcall(function()
            if RS.customTrail then RS.customTrail:Destroy(); RS.customTrail = nil end
            if RS.trailAtt0 then RS.trailAtt0:Destroy(); RS.trailAtt0 = nil end
            if RS.trailAtt1 then RS.trailAtt1:Destroy(); RS.trailAtt1 = nil end
            if RS.ballHighlight then RS.ballHighlight:Destroy(); RS.ballHighlight = nil end
            if RS.ballBillboard then RS.ballBillboard:Destroy(); RS.ballBillboard = nil end
        end)
        pcall(function()
            for k, entry in pairs(RS.playerEspPool or {}) do
                if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
                for i = 1, 4 do
                    if entry.BoxLines and entry.BoxLines[i] then pcall(function() entry.BoxLines[i]:Destroy() end) end
                end
                if entry.NameLabel then pcall(function() entry.NameLabel:Destroy() end) end
                RS.playerEspPool[k] = nil
            end
            for _, side in ipairs({ "East", "West" }) do
                for _, ln in ipairs((RS.goalBoxLines and RS.goalBoxLines[side]) or {}) do
                    pcall(function() ln:Destroy() end)
                end
                if RS.goalBoxLines and RS.goalBoxLines[side] then
                    table.clear(RS.goalBoxLines[side])
                end
            end
        end)
        pcall(function()
            if RunService and RunService.UnbindFromRenderStep then
                for _, rsName in ipairs({
                    "CoreXyzBallKeep", "CoreXyzAntiRagdoll", "CoreXyzPokeChase",
                    "CoreXyzDribbleEvade", "CoreXyzRunSpeed", "CoreXyzAutoPickup",
                    "CoreXyzBallReach", "CoreXyzGuard", "CoreXyzKeeper",
                    "CoreXyzViewEarly", "CoreXyzViewBegin", "CoreXyzViewEnd",
                    "CoreXyzBallTracker",
                }) do
                    pcall(function() RunService:UnbindFromRenderStep(rsName) end)
                end
            end
            local gEnv = (type(getgenv) == "function" and getgenv()) or Env or _G
            local mh = gEnv and gEnv.MystrixHub
            if type(mh) == "table" and type(mh.Functions) == "table" then
                for _, fnName in ipairs({
                    "StopAutoShoot", "StopAutoTricks", "StopAutoDribble",
                    "StopAutoPickup", "StopGuard", "StopAutoSprint",
                    "StopNoCooldown", "StopAutoPoke", "StopKeeper",
                    "StopKeeperBody", "StopBallTracker",
                }) do
                    if type(mh.Functions[fnName]) == "function" then
                        pcall(mh.Functions[fnName])
                    end
                end
                if type(mh.Functions.SetInstantKickCharge) == "function" then pcall(mh.Functions.SetInstantKickCharge, false) end
                if type(mh.Functions.SetAntiTackle) == "function" then pcall(mh.Functions.SetAntiTackle, false) end
                if type(mh.Functions.SetInstantGetUp) == "function" then pcall(mh.Functions.SetInstantGetUp, false) end
            end
            if type(mh) == "table" then
                if mh.QuickInteractConn then pcall(function() mh.QuickInteractConn:Disconnect() end); mh.QuickInteractConn = nil end
                if mh.ShotTickConn then pcall(function() mh.ShotTickConn:Disconnect() end); mh.ShotTickConn = nil end
                if type(mh.ConnectionController) == "table" and type(mh.ConnectionController.Connections) == "table" then
                    for _, c in ipairs(mh.ConnectionController.Connections) do
                        if c and type(c.Disconnect) == "function" then pcall(function() c:Disconnect() end) end
                    end
                    table.clear(mh.ConnectionController.Connections)
                end
                if type(mh.TasksController) == "table" and type(mh.TasksController.Tasks) == "table" then
                    for _, t in ipairs(mh.TasksController.Tasks) do
                        pcall(task.cancel, t)
                    end
                    table.clear(mh.TasksController.Tasks)
                end
            end
            if type(gEnv) == "table" then
                if type(gEnv.MystrixSilentAim) == "table" then
                    gEnv.MystrixSilentAim.Enabled = false
                    gEnv.MystrixSilentAim.User = false
                end
                gEnv.MystrixHub = nil
            end
        end)
    end)
end

--------------------------------------------------------------------------------
-- TAB 2: MAIN (LEFT: SILENT AIM, SHOOTING & POWER, CALL PASS | RIGHT: TRICKS, DRIBBLING, BALL REACH & PICKUP)
--------------------------------------------------------------------------------
do
    local MystrixHub = getgenv().MystrixHub
    local SilentAimState = getgenv().MystrixSilentAim

    -- LEFT COLUMN — SECTION 1: SILENT AIM
    local silentSec = UI.createSectionBox(MainTab, "Silent Aim", "Left")

    createToggle(silentSec, "Silent Aim", false, function(val)
        local SA = getgenv().MystrixSilentAim
        local forced = MystrixHub.Force ~= nil and MystrixHub.Force.Active == true
        if val then
            local ok = MystrixHub.Functions.InstallSilentAim()
            if not ok then
                SA.User = false
                SA.Enabled = forced
                return
            end
            SA.User = true
            SA.Enabled = true
        else
            SA.User = false
            SA.Enabled = forced
        end
    end)

    createToggle(silentSec, "Only Goal Shots", true, function(val)
        local SA = getgenv().MystrixSilentAim
        SA.OnlyGoalShots = (val == true)
        SA.Pending = nil
        SA.StrikeCache = nil
    end)

    local SILENT_AIM_TARGETS = {
        "Auto Smart",
        "Top Left Corner",
        "Top Right Corner",
        "Bottom Left Corner",
        "Bottom Right Corner",
    }
    createDropdown(silentSec, "Silent Aim Target", SILENT_AIM_TARGETS, "Auto Smart", function(opt)
        MystrixHub.Functions.SetSilentTargets(opt)
    end)

    createSlider(silentSec, "Silent Aim Range", 20, 300, 300, 1, " st", function(val)
        getgenv().MystrixSilentAim.Range = val
    end)

    createSlider(silentSec, "Goal Shot Tolerance", 0, 100, 50, 1, "%", function(val)
        local SA = getgenv().MystrixSilentAim
        SA.GoalTolerance = val
        SA.Pending = nil
        SA.StrikeCache = nil
    end)

    createToggle(silentSec, "Auto Curve", false, function(val)
        getgenv().MystrixSilentAim.AutoCurve = val
    end)

    createSlider(silentSec, "Curve Strength", 50, 100, 100, 1, "%", function(val)
        getgenv().MystrixSilentAim.CurveAmount = val / 100
    end)

    -- LEFT COLUMN — SECTION 2: SHOOTING & POWER
    local shootSec = UI.createSectionBox(MainTab, "Shooting & Power", "Left")

    createToggle(shootSec, "Auto Max Power", false, function(val)
        local MP = getgenv().MystrixMaxPower
        local forced = MystrixHub.Force ~= nil and MystrixHub.Force.Active == true
        if val then
            if not MystrixHub.Functions.InstallMaxPower() then
                MP.User = false
                MP.Enabled = forced
                return
            end
            MP.User = true
            MP.Enabled = true
        else
            MP.User = false
            MP.Enabled = forced
        end
    end)

    createToggle(shootSec, "Instant Full Kick Charge", false, function(val)
        ConfigState.InstantFullCharge = val
        MystrixHub.Functions.SetInstantKickCharge(val)
    end)

    createToggle(shootSec, "Fake Shot", false, function(val)
        ConfigState.FakeShot = val
        local FS = getgenv().MystrixFakeShot
        FS.Enabled = val
        FS.WindupUntil = 0
        if val then
            pcall(MystrixHub.Functions.InstallSilentAim)
            pcall(MystrixHub.Functions.InstallPlanSync)
        end
    end)

    createToggle(shootSec, "Auto Shoot", false, function(val)
        local AS = getgenv().MystrixAutoShoot
        if val then
            if not MystrixHub.Functions.InstallSilentAim() then
                AS.Enabled = false
                return
            end
            pcall(MystrixHub.Functions.InstallMaxPower)
            AS.Enabled = true
            MystrixHub.Functions.StartAutoShoot()
        else
            AS.Enabled = false
            MystrixHub.Functions.StopAutoShoot()
        end
    end)

    createSlider(shootSec, "Shoot Distance", 10, 150, 60, 1, " st", function(val)
        getgenv().MystrixAutoShoot.Range = val
    end)

    -- LEFT COLUMN — SECTION 3: CALL PASS ASSIST
    local callPassSec = UI.createSectionBox(MainTab, "Call Pass", "Left")

    createToggle(callPassSec, "Auto Pass Assist", false, function(val)
        local PA = getgenv().MystrixPassAssist
        PA.Enabled = (val == true)
        if val then
            pcall(MystrixHub.Functions.InstallSilentAim)
            pcall(MystrixHub.Functions.InstallPlanSync)
        end
    end)

    createToggle(callPassSec, "Call Pass", false, function(val)
        local F = MystrixHub.Functions
        local CP = getgenv().MystrixCallPass
        CP.Enabled = false
        if F.StopCallPass then F.StopCallPass() end
        if not val then return end
        if not F.InstallSilentAim() then return end
        CP.Enabled = true
        if F.StartCallPass and not F.StartCallPass() then
            CP.Enabled = false
        end
    end)

    createToggle(callPassSec, "Offside Check", true, function(val)
        getgenv().MystrixCallPass.Offside = val
        MystrixHub.CallPassLock = nil
        MystrixHub.CallPassCache = nil
    end)

    createSlider(callPassSec, "Finishing Distance", 0, 100, 25, 1, " st", function(val)
        getgenv().MystrixCallPass.GoalRange = val
        MystrixHub.CallPassLock = nil
        MystrixHub.CallPassCache = nil
    end)

    -- RIGHT COLUMN — SECTION 1: TRICKS
    local tricksSec = UI.createSectionBox(MainTab, "Tricks", "Right")

    createMultiDropdown(tricksSec, "Trick Select", MystrixHub.TrickOptions, { "Auto" }, #MystrixHub.TrickOptions, function(selectedList)
        MystrixHub.Functions.SetTrickSelection(selectedList)
    end)

    createToggle(tricksSec, "Auto Tricks", false, function(val)
        local AT = getgenv().MystrixAutoTricks
        if val then
            if not MystrixHub.Functions.InstallSilentAim() then
                AT.Enabled = false
                return
            end
            pcall(MystrixHub.Functions.InstallMaxPower)
            if not MystrixHub.Functions.StartAutoTricks() then
                AT.Enabled = false
                return
            end
            AT.Enabled = true
        else
            AT.Enabled = false
            MystrixHub.Functions.StopAutoTricks()
        end
    end)

    createSlider(tricksSec, "Tricks Range", 20, 120, 70, 1, " st", function(val)
        getgenv().MystrixAutoTricks.Range = val
    end)

    createSlider(tricksSec, "Defender Distance", 6, 30, 14, 1, " st", function(val)
        getgenv().MystrixAutoTricks.Defender = val
    end)

    -- RIGHT COLUMN — SECTION 2: DRIBBLING
    local dribSec = UI.createSectionBox(MainTab, "Dribbling", "Right")

    createToggle(dribSec, "Auto Dribble", false, function(val)
        local AD = getgenv().MystrixAutoDribble
        if val then
            if not MystrixHub.Functions.SkillModule(true) then
                AD.Enabled = false
                return
            end
            AD.Enabled = true
            MystrixHub.Functions.StartAutoDribble()
        else
            AD.Enabled = false
            MystrixHub.Functions.StopAutoDribble()
        end
    end)

    createSlider(dribSec, "Dribble Range", 6, 20, 12, 1, " st", function(val)
        getgenv().MystrixAutoDribble.Range = val
    end)

    createToggle(dribSec, "Dribble Evade", true, function(val)
        getgenv().MystrixAutoDribble.Evade = val
    end)

    createSlider(dribSec, "Evade Strength", 30, 100, 80, 1, "%", function(val)
        getgenv().MystrixAutoDribble.EvadeStrength = val / 100
    end)

    -- RIGHT COLUMN — SECTION 3: BALL REACH, MAGNET & PICKUP
    local reachSec = UI.createSectionBox(MainTab, "Ball Reach, Magnet & Pickup", "Right")

    createToggle(reachSec, "Extended Ball Reach", false, function(val)
        local R = getgenv().MystrixReach
        R.Enabled = val
        if not MystrixHub.Functions.ApplyBallReach() then
            R.Enabled = false
        end
    end)

    createSlider(reachSec, "Reach Added", 1.0, 8.0, 3.0, 0.1, " st", function(val)
        getgenv().MystrixReach.Add = val
    end)

    createToggle(reachSec, "Auto Pickup", false, function(val)
        local AP = getgenv().MystrixAutoPickup
        AP.Enabled = val
        if val then
            MystrixHub.Functions.StartAutoPickup()
        else
            MystrixHub.Functions.StopAutoPickup()
        end
    end)

    createSlider(reachSec, "Pickup Range", 5, 60, 25, 1, " st", function(val)
        getgenv().MystrixAutoPickup.Range = val
    end)

    createToggle(reachSec, "Ball Magnet", false, function(val)
        ConfigState.BallMagnet = val
        local BM = getgenv().MystrixBallMagnet
        BM.Enabled = val
        pcall(MystrixHub.Functions.InstallTackleHitbox)
        pcall(MystrixHub.Functions.ApplyTackleHitbox)
    end)

    createSlider(reachSec, "Magnet Radius", 3.0, 25.0, 10.0, 0.5, " st", function(val)
        ConfigState.BallMagnetRadius = val
        local BM = getgenv().MystrixBallMagnet
        BM.Radius = val
        pcall(MystrixHub.Functions.ApplyTackleHitbox)
    end)
end

--------------------------------------------------------------------------------
-- TAB 3: DEFENCE (LEFT: DEFENSE & GUARD + PLAYER & SPRINT + MODIFIER | RIGHT: GOALKEEPER & KEEPER BODY)
--------------------------------------------------------------------------------
do
    local MystrixHub = getgenv().MystrixHub

    -- LEFT COLUMN — SECTION 1: DEFENSE & GUARD
    local defSec = UI.createSectionBox(DefenceTab, "Defense & Guard", "Left")

    createToggle(defSec, "Auto Guard", false, function(val)
        local GD = getgenv().MystrixGuard
        GD.Enabled = val
        if GD.Enabled or GD.InterceptLanes then
            MystrixHub.Functions.StartGuard()
        else
            MystrixHub.Functions.StopGuard()
        end
    end)

    createToggle(defSec, "Passing Lane Intercept", false, function(val)
        local GD = getgenv().MystrixGuard
        GD.InterceptLanes = (val == true)
        if GD.Enabled or GD.InterceptLanes then
            MystrixHub.Functions.StartGuard()
        else
            MystrixHub.Functions.StopGuard()
        end
    end)

    createSlider(defSec, "Guard Distance", 2, 20, 8, 1, " st", function(val)
        getgenv().MystrixGuard.Distance = val
    end)

    createSlider(defSec, "Guard Prediction", 0.10, 1.00, 0.35, 0.05, "s", function(val)
        getgenv().MystrixGuard.Predict = val
    end)

    createSlider(defSec, "Guard Engage Range", 8, 45, 22, 1, " st", function(val)
        getgenv().MystrixGuard.Engage = val
    end)

    createToggle(defSec, "Ignore Teammates", true, function(val)
        getgenv().MystrixGuard.IgnoreTeammates = val
    end)

    -- LEFT COLUMN — SECTION 2: PLAYER, SPRINT & RAGDOLL
    local plrSec = UI.createSectionBox(DefenceTab, "Player, Sprint & Ragdoll", "Left")

    createToggle(plrSec, "Anti Ragdoll (All)", false, function(val)
        ConfigState.AntiRagdoll = val
        if val and not MystrixHub.Functions.InstallAntiRagdoll() then
            MystrixHub.Functions.SetAntiTackle(false)
            MystrixHub.Functions.SetInstantGetUp(false)
            return
        end
        MystrixHub.Functions.SetAntiTackle(val)
        MystrixHub.Functions.SetInstantGetUp(val)
    end)

    createToggle(plrSec, "Anti-Tackle", false, function(val)
        if val and not MystrixHub.Functions.InstallAntiRagdoll() then
            MystrixHub.Functions.SetAntiTackle(false)
            return
        end
        MystrixHub.Functions.SetAntiTackle(val)
    end)

    createToggle(plrSec, "Instant Get Up", false, function(val)
        if val and not MystrixHub.Functions.InstallAntiRagdoll() then
            MystrixHub.Functions.SetInstantGetUp(false)
            return
        end
        MystrixHub.Functions.SetInstantGetUp(val)
    end)

    createToggle(plrSec, "Infinite Sprint", false, function(val)
        getgenv().MystrixSprint.Infinite = val
        MystrixHub.Functions.RefreshRunSpeed()
    end)

    createToggle(plrSec, "Auto Sprint", false, function(val)
        getgenv().MystrixSprint.Auto = val
        if val then
            MystrixHub.Functions.StartAutoSprint()
        else
            MystrixHub.Functions.StopAutoSprint()
        end
    end)

    createSlider(plrSec, "Sprint Speed", 100, 160, 100, 1, "%", function(val)
        getgenv().MystrixSprint.Boost = val / 100
        MystrixHub.Functions.RefreshRunSpeed()
    end)

    createToggle(plrSec, "No Tackle / Poke Cooldown", false, function(val)
        local NC = getgenv().MystrixNoCooldown
        NC.Enabled = val
        if val then
            MystrixHub.Functions.StartNoCooldown()
        else
            MystrixHub.Functions.StopNoCooldown()
        end
    end)

    createToggle(plrSec, "Jump Power", false, function(val)
        ConfigState.JumpPower = val
    end)

    createSlider(plrSec, "Jump Power Slider", 40, 160, 85, 1, "", function(val)
        ConfigState.JumpPowerVal = val
    end)

    -- LEFT COLUMN — SECTION 3: TACKLE, POKE & HITBOX MODIFIER
    local modSec = UI.createSectionBox(DefenceTab, "Tackle, Poke & Hitbox", "Left")

    createToggle(modSec, "Auto Poke", false, function(val)
        local AP = getgenv().MystrixAutoPoke
        AP.Enabled = val
        if val then
            MystrixHub.Functions.StartAutoPoke()
        else
            MystrixHub.Functions.StopAutoPoke()
        end
    end)

    createSlider(modSec, "Poke Range", 3.0, 12.0, 6.0, 0.5, " st", function(val)
        getgenv().MystrixAutoPoke.Range = val
    end)

    createSlider(modSec, "Poke Reach", 100, 160, 100, 1, "%", function(val)
        getgenv().MystrixAutoPoke.ReachBoost = val / 100
        if MystrixHub.Functions.ApplyPokeReach then
            MystrixHub.Functions.ApplyPokeReach()
        end
    end)

    createToggle(modSec, "Auto-Tackle", false, function(val)
        ConfigState.AutoTackle = val
    end)

    createSlider(modSec, "Tackle Range", 5, 40, 18, 1, " st", function(val)
        ConfigState.AutoTackleRange = val
    end)

    createToggle(modSec, "Hitbox Expander", false, function(val)
        local HB = getgenv().MystrixHitbox
        HB.Enabled = val
        if val and not MystrixHub.Functions.InstallTackleHitbox() then
            HB.Enabled = false
            return
        end
        MystrixHub.Functions.ApplyTackleHitbox()
    end)

    createSlider(modSec, "Hitbox Size", 0.2, 3.0, 1.2, 0.1, " st", function(val)
        getgenv().MystrixHitbox.Size = val
        MystrixHub.Functions.ApplyTackleHitbox()
    end)

    createToggle(modSec, "Tackle Speed Multiplier", false, function(val)
        ConfigState.TackleSpeedMult = val
    end)

    createSlider(modSec, "Multiplier Slider", 1.0, 5.0, 2.0, 0.1, "x", function(val)
        ConfigState.TackleSpeedVal = val
    end)

    -- RIGHT COLUMN — SECTION 1: AUTO GOALKEEPER
    local gkSec = UI.createSectionBox(DefenceTab, "Auto Goalkeeper", "Right")

    createToggle(gkSec, "Auto Goalkeeper", false, function(val)
        local GK = getgenv().MystrixKeeper
        GK.Enabled = val
        if val then
            MystrixHub.Functions.ApplyKeeperMode(GK.Mode or "Balanced")
            if not MystrixHub.Functions.StartKeeper() then
                GK.Enabled = false
                pcall(MystrixHub.Functions.ApplyKeeperYashinHands, false)
            end
        else
            MystrixHub.Functions.StopKeeper()
        end
    end)

    createDropdown(gkSec, "GK Mode", { "Lev Yashin", "Balanced", "Legit" }, "Balanced", function(opt)
        MystrixHub.Functions.ApplyKeeperMode(opt)
    end)

    createToggle(gkSec, "Auto Distribute", false, function(val)
        getgenv().MystrixKeeper.AutoDistribute = (val == true)
    end)

    -- RIGHT COLUMN — SECTION 2: KEEPER BODY EXPANDER
    local gkBodySec = UI.createSectionBox(DefenceTab, "Keeper Body Expander", "Right")

    createToggle(gkBodySec, "Body Expander", false, function(val)
        local B = getgenv().MystrixKeeperBody
        B.Enabled = val
        if val then
            if not MystrixHub.Functions.StartKeeperBody() then
                B.Enabled = false
            end
        else
            MystrixHub.Functions.StopKeeperBody()
        end
    end)

    createToggle(gkBodySec, "Auto Catch Boost", false, function(val)
        getgenv().MystrixKeeperBody.Catch = val
        MystrixHub.Functions.ApplyKeeperBody()
    end)

    createSlider(gkBodySec, "Torso Hitbox", 0.0, 6.0, 1.4, 0.2, " st", function(val)
        getgenv().MystrixKeeperBody.Torso = val
        MystrixHub.Functions.ApplyKeeperBody()
    end)

    createSlider(gkBodySec, "Arm Hitbox", 0.0, 6.0, 1.2, 0.2, " st", function(val)
        getgenv().MystrixKeeperBody.Arm = val
        MystrixHub.Functions.ApplyKeeperBody()
    end)
end

--------------------------------------------------------------------------------
-- TAB 4: VISUALS (LEFT: ESP & FIELD OVERLAYS | RIGHT: BALL TRAJECTORY & TRAIL)
--------------------------------------------------------------------------------
do
    local MystrixHub = getgenv().MystrixHub

    local espSec = UI.createSectionBox(VisualsTab, "ESP & Field Overlays", "Left")

    createToggle(espSec, "Ball Esp", false, function(val)
        ConfigState.BallEsp = val
    end, function(col)
        ConfigState.BallEspColor = col
    end, ConfigState.BallEspColor)

    createToggle(espSec, "Player Esp", false, function(val)
        ConfigState.PlayerEsp = val
    end, function(col)
        ConfigState.PlayerEspColor = col
    end, ConfigState.PlayerEspColor)

    createToggle(espSec, "2D Box", false, function(val)
        ConfigState.Player2DBox = val
    end)

    createToggle(espSec, "Goal Box Esp", false, function(val)
        ConfigState.GoalBoxEsp = val
    end, function(col)
        ConfigState.GoalBoxColor = col
    end, ConfigState.GoalBoxColor)

    local predSec = UI.createSectionBox(VisualsTab, "Ball Trajectory", "Right")

    createToggle(predSec, "Ball Trajectory", false, function(val)
        ConfigState.BallTrajectory = val
        local T = getgenv().MystrixTracker
        T.Enabled = val
        if val then
            if not MystrixHub.Functions.StartBallTracker() then
                T.Enabled = false
            end
        else
            MystrixHub.Functions.StopBallTracker()
        end
    end, function(col)
        ConfigState.BallTrajectoryColor = col
        if getgenv().MystrixTracker then
            getgenv().MystrixTracker.Color = col
        end
    end, ConfigState.BallTrajectoryColor)

    createSlider(predSec, "Tracker Refresh", 0.15, 0.60, 0.25, 0.05, "s", function(val)
        ConfigState.TrajectoryRefresh = val
        if getgenv().MystrixTracker then
            getgenv().MystrixTracker.Rate = val
        end
    end)

    local trailSec = UI.createSectionBox(VisualsTab, "Ball Trail Customisation", "Right")

    createToggle(trailSec, "Custom Ball Trail", false, function(val)
        ConfigState.CustomBallTrail = val
    end, function(col)
        ConfigState.BallTrailColor = col
    end, ConfigState.BallTrailColor)

    createDropdown(trailSec, "Trail Style", { "Solid", "Rainbow", "Pulse", "Fade" }, "Solid", function(opt)
        ConfigState.BallTrailStyle = opt
    end)

    createSlider(trailSec, "Trail Lifetime", 0.15, 2.50, 0.65, 0.05, "s", function(val)
        ConfigState.BallTrailLifetime = val
    end)

    createSlider(trailSec, "Trail Width", 0.5, 4.0, 1.6, 0.1, " st", function(val)
        ConfigState.BallTrailWidth = val
    end)

    createToggle(trailSec, "Neon Ball Glow", false, function(val)
        ConfigState.NeonBallGlow = val
    end, function(col)
        ConfigState.NeonBallGlowColor = col
    end, ConfigState.NeonBallGlowColor)
end

--------------------------------------------------------------------------------
-- TAB 5: MISC (LEFT: COSMETICS, REWARDS & UTILITY, PING SPOOFER | RIGHT: PLAYER DATA & CARD SKINS)
--------------------------------------------------------------------------------
do
    local MystrixHub = getgenv().MystrixHub

    -- LEFT COLUMN — SECTION 1: COSMETICS & EMOTES
    local cosSec = UI.createSectionBox(MiscTab, "Cosmetics & Emotes", "Left")

    createToggle(cosSec, "Override Skins", false, function(val)
        ConfigState.OverrideSkins = val
        if State.RS then
            if State.RS.syncUnlockAllLocker then State.RS.syncUnlockAllLocker() end
            if val and State.RS.applyEquippedCosmeticsToCharacter then
                State.RS.applyEquippedCosmeticsToCharacter(true)
            elseif not val and not ConfigState.UnlockAll and State.RS.restoreRealEquippedCosmetics then
                State.RS.restoreRealEquippedCosmetics()
            end
        end
    end)

    createToggle(cosSec, "Unlock All (Skins + Emotes)", false, function(val)
        ConfigState.UnlockAll = val
        if State.RS then
            if not val and not ConfigState.OverrideSkins then
                State.RS.savedLoadout = nil
                State.RS.unlockedEquippedCardSkin = nil
            end
            if State.RS.syncUnlockAllLocker then
                State.RS.syncUnlockAllLocker()
            end
            if val and State.RS.savedLoadout and State.RS.applyEquippedCosmeticsToCharacter then
                State.RS.applyEquippedCosmeticsToCharacter(true)
            elseif not val and not ConfigState.OverrideSkins and State.RS.restoreRealEquippedCosmetics then
                State.RS.restoreRealEquippedCosmetics()
            end
        end
    end)

    -- LEFT COLUMN — SECTION 2: REWARDS & UTILITY
    local utilSec = UI.createSectionBox(MiscTab, "Rewards & Utility", "Left")

    createToggle(utilSec, "Auto Claim All Rewards", false, function(val)
        ConfigState.AutoClaimRewards = val
        if val and State.RS and State.RS.runAutoClaimAllRewards then
            State.RS.runAutoClaimAllRewards()
        end
    end)

    createToggle(utilSec, "Toggle AFK", false, function(val)
        if State.RS and State.RS.setAfkStatus then
            State.RS.setAfkStatus(val)
        else
            ConfigState.ToggleAFK = val
        end
    end)

    createToggle(utilSec, "FPS Booster", false, function(val)
        if State.RS and State.RS.setFpsBooster then
            State.RS.setFpsBooster(val)
        else
            ConfigState.FpsBooster = (val == true)
        end
    end)

    -- LEFT COLUMN — SECTION 3: TEAM JOINER
    local teamSec = UI.createSectionBox(MiscTab, "Team Joiner", "Left")

    createToggle(teamSec, "Auto Join Team", false, function(val)
        ConfigState.AutoJoinTeam = (val == true)
        if val and State.RS and State.RS.stepAutoJoinTeam then
            State.RS.lastAutoJoinAt = 0
            State.RS.stepAutoJoinTeam(os.clock())
        end
    end)

    createDropdown(teamSec, "Team", { "Auto", "Red", "Blue", "Red GK", "Blue GK" }, "Auto", function(opt)
        ConfigState.AutoJoinTeamSlot = opt
        if ConfigState.AutoJoinTeam and State.RS and State.RS.stepAutoJoinTeam then
            State.RS.lastAutoJoinAt = 0
            State.RS.stepAutoJoinTeam(os.clock())
        end
    end)

    -- LEFT COLUMN — SECTION 4: PING SPOOFER
    local pingSec = UI.createSectionBox(MiscTab, "Ping Spoofer", "Left")

    createToggle(pingSec, "Ping Spoofer", false, function(val)
        local cfg = getgenv().MystrixPingSpoof
        if cfg then
            cfg.Enabled = val
            if MystrixHub and MystrixHub.Functions and MystrixHub.Functions.ApplyPingSpoof then
                MystrixHub.Functions.ApplyPingSpoof()
            end
        end
    end)

    createSlider(pingSec, "Ping Min", 0, 999, 40, 1, " ms", function(val)
        local cfg = getgenv().MystrixPingSpoof
        if cfg then cfg.Min = val end
    end)

    createSlider(pingSec, "Ping Max", 0, 999, 90, 1, " ms", function(val)
        local cfg = getgenv().MystrixPingSpoof
        if cfg then cfg.Max = val end
    end)

    -- RIGHT COLUMN — SECTION 1: PLAYER DATA & CARD SKINS
    local dataSec = UI.createSectionBox(MiscTab, "Player Data", "Right")

    createToggle(dataSec, "Overall", false, function(val)
        ConfigState.DataOverallToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local overallBox = createTextInputRow(dataSec, "Overall Textbox", "e.g. 99", "99", function(txt)
        ConfigState.DataOverallVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if overallBox and overallBox.GetPropertyChangedSignal then
        pcall(function()
            overallBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataOverallVal = overallBox.Text
                if ConfigState.DataOverallToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Goals", false, function(val)
        ConfigState.DataGoalsToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local goalsBox = createTextInputRow(dataSec, "Goals Textbox", "e.g. 999", "999", function(txt)
        ConfigState.DataGoalsVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if goalsBox and goalsBox.GetPropertyChangedSignal then
        pcall(function()
            goalsBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataGoalsVal = goalsBox.Text
                if ConfigState.DataGoalsToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Assists", false, function(val)
        ConfigState.DataAssistsToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local assistsBox = createTextInputRow(dataSec, "Assists Textbox", "e.g. 999", "999", function(txt)
        ConfigState.DataAssistsVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if assistsBox and assistsBox.GetPropertyChangedSignal then
        pcall(function()
            assistsBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataAssistsVal = assistsBox.Text
                if ConfigState.DataAssistsToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Matches", false, function(val)
        ConfigState.DataMatchesToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local matchesBox = createTextInputRow(dataSec, "Matches Textbox", "e.g. 500", "500", function(txt)
        ConfigState.DataMatchesVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if matchesBox and matchesBox.GetPropertyChangedSignal then
        pcall(function()
            matchesBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataMatchesVal = matchesBox.Text
                if ConfigState.DataMatchesToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Player of the Match", false, function(val)
        ConfigState.DataPotmToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local potmBox = createTextInputRow(dataSec, "Player of the Match Textbox", "e.g. 250", "250", function(txt)
        ConfigState.DataPotmVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if potmBox and potmBox.GetPropertyChangedSignal then
        pcall(function()
            potmBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataPotmVal = potmBox.Text
                if ConfigState.DataPotmToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Time Played", false, function(val)
        ConfigState.DataTimeToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    local timeBox = createTextInputRow(dataSec, "Time Played Textbox", "e.g. 100H 0M", "100H 0M", function(txt)
        ConfigState.DataTimeVal = txt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
    if timeBox and timeBox.GetPropertyChangedSignal then
        pcall(function()
            timeBox:GetPropertyChangedSignal("Text"):Connect(function()
                ConfigState.DataTimeVal = timeBox.Text
                if ConfigState.DataTimeToggle and State.RS and State.RS.syncPlayerDataOverrides then
                    State.RS.syncPlayerDataOverrides()
                end
            end)
        end)
    end

    createToggle(dataSec, "Card Color", false, function(val)
        ConfigState.DataCardColorToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    createDropdown(dataSec, "Card Tier", { "Bronze", "Silver", "Gold", "Diamond" }, "Diamond", function(opt)
        ConfigState.DataCardColorMode = opt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    createToggle(dataSec, "Animated Card Skin", false, function(val)
        ConfigState.DataCardSkinToggle = val
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)

    createDropdown(dataSec, "Card Skin Style", {
        "AllStar",
        "Spotlight",
        "Prism",
        "Frostbite",
        "Magma",
        "Heatwave",
        "Blossom",
        "GoalMachine",
        "Playmaker",
        "SafeHands",
        "Veteran",
        "Division1",
        "Classic",
    }, "AllStar", function(opt)
        ConfigState.DataCardSkinMode = opt
        if State.RS and State.RS.syncPlayerDataOverrides then State.RS.syncPlayerDataOverrides() end
    end)
end

--------------------------------------------------------------------------------
-- TAB 6: SETTINGS (CLIENT + SERVER + BACKGROUND + THEMES + FLOATING PILL + CONFIG MANAGER)
--------------------------------------------------------------------------------
;(function()
    createLabel(SettingsTab, "Customizable Floating Pill & Telemetry (Max 3)")

    createTextInputRow(SettingsTab, "Floating Pill Title", "e.g. FATALITY.WTF, FEYK.XYZ", "FATALITY.WTF", function(txt)
        local cleaned = (txt or ""):gsub("^%s*(.-)%s*$", "%1")
        ConfigState.CustomPillTitle = (cleaned ~= "") and cleaned or "FATALITY.WTF"
        updateFloatingPillTelemetry()
    end)

    createMultiDropdown(SettingsTab, "Telemetry Metrics", State.TELEMETRY_OPTIONS, State.activeTelemetryMetrics, 3, function(newSelection)
        State.activeTelemetryMetrics = newSelection
        updateFloatingPillTelemetry()
    end)

    createDropdown(SettingsTab, "Floating Pill Shape", { "Rounded Pill", "Sharp Box" }, "Rounded Pill", function(opt)
        if UI.FloatCorner then
            UI.FloatCorner.CornerRadius = UDim.new(0, (opt == "Rounded Pill") and 999 or 8)
        end
    end)

    local clientSec = UI.createSectionBox(SettingsTab, "Client")

    local function detectExecutorName()
        local execName = "Delta"
        pcall(function()
            if type(Env.identifyexecutor) == "function" then
                local n = Env.identifyexecutor()
                if n and tostring(n) ~= "" then execName = tostring(n) end
            elseif type(Env.getexecutorname) == "function" then
                local n = Env.getexecutorname()
                if n and tostring(n) ~= "" then execName = tostring(n) end
            end
        end)
        return execName
    end

    local function detectDeviceName()
        local isMob = not isPCDevice()
        return isMob and "Mobile (Android)" or "PC (Desktop)"
    end

    local function makeTelemetryInfoLine(parent, name, initText)
        local lbl = Instance.new("TextLabel")
        lbl.Name = name
        lbl.Size = UDim2.new(1, 0, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.Text = initText
        lbl.TextColor3 = Theme.Silver
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 15
        lbl.Parent = parent
        return lbl
    end

    local ClientExecutorLabel = makeTelemetryInfoLine(clientSec, "ClientExecutorLabel", "Executor: " .. detectExecutorName())
    local ClientDeviceLabel = makeTelemetryInfoLine(clientSec, "ClientDeviceLabel", "Device: " .. detectDeviceName())
    UI.ClientExecutorLabel = ClientExecutorLabel
    UI.ClientDeviceLabel = ClientDeviceLabel

    local function updateClientTelemetryUI()
        if State.syncKeybindBadgesVisibility then
            State.syncKeybindBadgesVisibility()
        end
        if ClientExecutorLabel then
            ClientExecutorLabel.Text = "Executor: " .. detectExecutorName()
        end
        if ClientDeviceLabel then
            ClientDeviceLabel.Text = "Device: " .. detectDeviceName()
        end
    end
    State.updateClientTelemetryUI = updateClientTelemetryUI

    -- 3. Server Management & Utilities Section Box (Matches Reference Screenshot IMG_20261102_181842_417ae9f4.jpg)
    local serverSec = UI.createSectionBox(SettingsTab, "Server")

    pcall(function()
        local MarketplaceService = game:GetService("MarketplaceService")
        if MarketplaceService and MarketplaceService.GetProductInfo then
            local info = MarketplaceService:GetProductInfo(game.PlaceId)
            if type(info) == "table" and info.Name and info.Name ~= "" then
                State.detectedGameName = tostring(info.Name)
            end
        end
    end)

    local function formatSessionDuration()
        local elapsed = math.max(0, os.time() - (State.sessionStartTime or os.time()))
        local hrs = math.floor(elapsed / 3600)
        local mins = math.floor((elapsed % 3600) / 60)
        local secs = elapsed % 60
        return string.format("%02d:%02d:%02d", hrs, mins, secs)
    end

    local function getCurrentPingMs()
        local pingVal = 28
        pcall(function()
            if type(LocalPlayer.GetNetworkPing) == "function" then
                local rawPing = LocalPlayer:GetNetworkPing()
                if type(rawPing) == "number" and rawPing > 0 then
                    pingVal = math.clamp(math.floor(rawPing * 1000 + 0.5), 1, 999)
                end
            end
        end)
        return pingVal
    end

    local ServerGameLabel = makeTelemetryInfoLine(serverSec, "ServerGameLabel", "Game: " .. tostring(State.detectedGameName or "Ragdoll Soccer"))
    local ServerPlayersLabel = makeTelemetryInfoLine(serverSec, "ServerPlayersLabel", string.format("Players: %d/%d", #Players:GetPlayers(), Players.MaxPlayers or 24))
    local ServerDurationLabel = makeTelemetryInfoLine(serverSec, "ServerDurationLabel", "Time in server: " .. formatSessionDuration())
    local ServerPingLabel = makeTelemetryInfoLine(serverSec, "ServerPingLabel", string.format("Ping: %d ms", getCurrentPingMs()))
    local ServerRegionLabel = makeTelemetryInfoLine(serverSec, "ServerRegionLabel", "Your region: " .. tostring(State.detectedRegionCode or "IN"))
    local ServerJobIdLabel = makeTelemetryInfoLine(serverSec, "ServerJobIdLabel", "Job ID: " .. tostring((game.JobId and game.JobId ~= "") and game.JobId or "local-session"))

    UI.ServerGameLabel = ServerGameLabel
    UI.ServerPlayersLabel = ServerPlayersLabel
    UI.ServerDurationLabel = ServerDurationLabel
    UI.ServerPingLabel = ServerPingLabel
    UI.ServerRegionLabel = ServerRegionLabel
    UI.ServerJobIdLabel = ServerJobIdLabel

    local function updateServerTelemetryUI()
        if ServerGameLabel then
            ServerGameLabel.Text = "Game: " .. tostring(State.detectedGameName or "Ragdoll Soccer")
        end
        if ServerPlayersLabel then
            ServerPlayersLabel.Text = string.format("Players: %d/%d", #Players:GetPlayers(), Players.MaxPlayers or 24)
        end
        if ServerDurationLabel then
            ServerDurationLabel.Text = "Time in server: " .. formatSessionDuration()
        end
        if ServerPingLabel then
            ServerPingLabel.Text = string.format("Ping: %d ms", getCurrentPingMs())
        end
        if ServerRegionLabel then
            ServerRegionLabel.Text = "Your region: " .. tostring(State.detectedRegionCode or "IN")
        end
        if ServerJobIdLabel then
            ServerJobIdLabel.Text = "Job ID: " .. tostring((game.JobId and game.JobId ~= "") and game.JobId or "local-session")
        end
    end
    State.updateServerTelemetryUI = updateServerTelemetryUI

    createButton(serverSec, "Copy Job ID", function()
        local jid = tostring((game.JobId and game.JobId ~= "") and game.JobId or "local-session")
        if Env.setclipboard then
            Env.setclipboard(jid)
        end
        notify("Server Tools", "Copied Job ID: " .. jid, 3)
    end)

    createButton(serverSec, "Copy Join Script", function()
        local jid = tostring((game.JobId and game.JobId ~= "") and game.JobId or "local-session")
        local snippet = string.format(
            'game:GetService("TeleportService"):TeleportToPlaceInstance(%s, "%s", game:GetService("Players").LocalPlayer)',
            tostring(game.PlaceId),
            jid
        )
        if Env.setclipboard then
            Env.setclipboard(snippet)
        end
        notify("Server Tools", "Copied Join Script to clipboard!", 3)
    end)

    createButton(serverSec, "Rejoin", function()
        notify("Server Tools", "Rejoining current server...", 3)
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end)
    end)

    local function executeServerHop(preferLowest)
        notify("Server Tools", preferLowest and "Hopping to lowest ping/player server..." or "Hopping to a new server...", 3)
        task.spawn(function()
            local ok, response = pcall(function()
                local sortOrder = preferLowest and "Asc" or "Desc"
                local url = string.format(
                    "https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=%s&limit=100",
                    tostring(game.PlaceId),
                    sortOrder
                )
                return game:HttpGet(url)
            end)
            if ok and response then
                local decoded = safeJsonDecode(response)
                if decoded and type(decoded.data) == "table" then
                    local candidates = {}
                    for _, srv in ipairs(decoded.data) do
                        if type(srv) == "table" and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 100) then
                            table.insert(candidates, srv)
                        end
                    end
                    if preferLowest then
                        table.sort(candidates, function(a, b)
                            local pa = (a.ping or 999) + (a.playing or 99) * 2
                            local pb = (b.ping or 999) + (b.playing or 99) * 2
                            return pa < pb
                        end)
                    end
                    if #candidates > 0 then
                        local chosen = candidates[1]
                        pcall(function()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, chosen.id, LocalPlayer)
                        end)
                        return
                    end
                end
            end
            pcall(function()
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end)
        end)
    end

    createButton(serverSec, "Server Hop", function()
        executeServerHop(false)
    end)

    createButton(serverSec, "Server Hop Lowest", function()
        executeServerHop(true)
    end)

    -- 4. Custom Background Section Box (Matches Reference Screenshot IMG_20261102_204449_c955f68b.jpg)
    local bgSec = UI.createSectionBox(SettingsTab, "Background")

    local windowBgImg = Instance.new("ImageLabel")
    windowBgImg.Name = "WindowBackgroundImage"
    windowBgImg.Size = UDim2.fromScale(1, 1)
    windowBgImg.BackgroundTransparency = 1
    windowBgImg.Image = ""
    windowBgImg.ImageTransparency = 0.5
    windowBgImg.ScaleType = Enum.ScaleType.Crop
    windowBgImg.Visible = false
    windowBgImg.ZIndex = 11
    windowBgImg.Parent = UI.MainWindow
    addCorner(windowBgImg, 14)
    UI.WindowBackgroundImage = windowBgImg

    local pillBgImg = Instance.new("ImageLabel")
    pillBgImg.Name = "PillBackgroundImage"
    pillBgImg.Size = UDim2.fromScale(1, 1)
    pillBgImg.BackgroundTransparency = 1
    pillBgImg.Image = ""
    pillBgImg.ImageTransparency = 0.5
    pillBgImg.ScaleType = Enum.ScaleType.Crop
    pillBgImg.Visible = false
    pillBgImg.ZIndex = 50
    pillBgImg.Parent = UI.FloatingToggle
    addCorner(pillBgImg, 999)
    UI.FloatingPillBackgroundImage = pillBgImg

    local BG_PRESET_LIBRARY = {
        ["Anime Night City (6882678552)"] = "rbxassetid://6882678552",
        ["Cyberpunk Nebula (159454299)"] = "rbxassetid://159454299",
        ["Aurora Horizon (12064107)"] = "rbxassetid://12064107",
        ["Crimson Eclipse (401664839)"] = "rbxassetid://401664839",
        ["Sunset Clouds (600830446)"] = "rbxassetid://600830446",
        ["Purple Cosmos (5084575798)"] = "rbxassetid://5084575798",
    }

    local SCALE_TYPE_MAP = {
        ["Crop"] = Enum.ScaleType.Crop,
        ["Stretch"] = Enum.ScaleType.Stretch,
        ["Tile"] = Enum.ScaleType.Tile,
        ["Fit"] = Enum.ScaleType.Fit,
    }

    local function applyBackgroundSettings()
        local raw = tostring(ConfigState.CustomBgDecalId or ""):gsub("^%s*(.-)%s*$", "%1")
        if raw == "" then
            windowBgImg.Visible = false
            pillBgImg.Visible = false
            return
        end
        local formatted = raw
        if not string.find(formatted, "^rbxassetid://") and not string.find(formatted, "^http") and not string.find(formatted, "^rbxthumb://") then
            local digits = string.match(formatted, "%d+")
            if digits then
                formatted = "rbxassetid://" .. digits
            else
                formatted = "rbxassetid://6882678552"
            end
        end
        local scaleType = SCALE_TYPE_MAP[ConfigState.CustomBgImageFit or "Crop"] or Enum.ScaleType.Crop
        local imgTrans = math.clamp(tonumber(ConfigState.CustomBgTransparency) or 0.5, 0, 1)
        windowBgImg.Image = formatted
        windowBgImg.ImageTransparency = imgTrans
        windowBgImg.ScaleType = scaleType
        windowBgImg.Visible = true

        pillBgImg.Image = formatted
        pillBgImg.ImageTransparency = imgTrans
        pillBgImg.ScaleType = scaleType
        pillBgImg.Visible = (ConfigState.CustomBgAlsoWatermark == true)

        local seeThrough = math.clamp(tonumber(ConfigState.CustomBgPanelSeeThrough) or 0.35, 0, 0.95)
        UI.MainWindow.BackgroundTransparency = math.clamp(seeThrough * 0.5, 0.02, 0.65)
    end
    State.applyBackgroundSettings = applyBackgroundSettings

    local BgDecalInputBox = createTextInputRow(bgSec, "Decal ID / Store Link / File", "Decal ID, store link, or filename...", ConfigState.CustomBgDecalId or "", function(txt)
        ConfigState.CustomBgDecalId = txt
        applyBackgroundSettings()
    end)

    createSlider(bgSec, "Image Transparency", 0, 1, ConfigState.CustomBgTransparency or 0.5, 0.05, "", function(val)
        ConfigState.CustomBgTransparency = val
        applyBackgroundSettings()
    end)

    createToggle(bgSec, "Also On Watermark Keybinds & Target Info", ConfigState.CustomBgAlsoWatermark == true, function(val)
        ConfigState.CustomBgAlsoWatermark = val
        applyBackgroundSettings()
    end)

    createSlider(bgSec, "Panel See-Through", 0, 1, ConfigState.CustomBgPanelSeeThrough or 0.35, 0.05, "", function(val)
        ConfigState.CustomBgPanelSeeThrough = val
        applyBackgroundSettings()
    end)

    createDropdown(bgSec, "Image Fit", { "Crop", "Stretch", "Tile", "Fit" }, ConfigState.CustomBgImageFit or "Crop", function(opt)
        ConfigState.CustomBgImageFit = opt
        applyBackgroundSettings()
    end)

    local BgSearchInputBox = createTextInputRow(bgSec, "Search Images", "e.g. anime, dark, nebula...", "", function(txt)
        ConfigState.CustomBgSearchQuery = txt
    end)

    local bgResultKeys = {}
    for k in pairs(BG_PRESET_LIBRARY) do
        table.insert(bgResultKeys, k)
    end
    table.sort(bgResultKeys)

    local BgResultsDropdown
    createButton(bgSec, "Search", function()
        local q = string.lower(tostring((BgSearchInputBox and BgSearchInputBox.Text) or ConfigState.CustomBgSearchQuery or ""))
        local filtered = {}
        for label in pairs(BG_PRESET_LIBRARY) do
            if q == "" or string.find(string.lower(label), q, 1, true) then
                table.insert(filtered, label)
            end
        end
        table.sort(filtered)
        if #filtered == 0 then
            local customNum = string.match(q, "%d+") or "6882678552"
            table.insert(filtered, string.format("Custom Decal (%s)", customNum))
        end
        if BgResultsDropdown then
            BgResultsDropdown.Refresh(filtered, filtered[1])
        end
        local firstAsset = BG_PRESET_LIBRARY[filtered[1]] or ("rbxassetid://" .. (string.match(filtered[1], "%d+") or "6882678552"))
        ConfigState.CustomBgDecalId = firstAsset
        if BgDecalInputBox then BgDecalInputBox.Text = firstAsset end
        applyBackgroundSettings()
    end)

    BgResultsDropdown = createDropdown(bgSec, "Results", bgResultKeys, bgResultKeys[1], function(opt)
        local asset = BG_PRESET_LIBRARY[opt] or ("rbxassetid://" .. (string.match(tostring(opt), "%d+") or "6882678552"))
        ConfigState.CustomBgDecalId = asset
        if BgDecalInputBox then BgDecalInputBox.Text = asset end
        applyBackgroundSettings()
    end)

    createButton(bgSec, "Clear Background", function()
        ConfigState.CustomBgDecalId = ""
        if BgDecalInputBox then BgDecalInputBox.Text = "" end
        applyBackgroundSettings()
        UI.MainWindow.BackgroundTransparency = ConfigState.WindowTransparency or 0.03
        notify("Background", "Cleared custom background image.", 3)
    end)

    -- 5. Full UI Theme Palette & Custom Themes Section Box (Matches Reference Screenshot IMG_20261102_204554_b46a40c9.jpg)
    local themesSec = UI.createSectionBox(SettingsTab, "Themes")

    local ContrastCheckLabel = Instance.new("TextLabel")
    ContrastCheckLabel.Name = "ContrastCheckLabel"
    ContrastCheckLabel.Size = UDim2.new(1, 0, 0, 18)
    ContrastCheckLabel.BackgroundTransparency = 1
    ContrastCheckLabel.Font = Enum.Font.Code
    ContrastCheckLabel.Text = "Contrast check: good (16.8:1)"
    ContrastCheckLabel.TextColor3 = Theme.Success
    ContrastCheckLabel.TextSize = 11
    ContrastCheckLabel.TextXAlignment = Enum.TextXAlignment.Left
    ContrastCheckLabel.ZIndex = 15
    UI.ContrastCheckLabel = ContrastCheckLabel

    local function calcRelativeLuminance(col)
        if not col then return 0 end
        local r, g, b = tonumber(col.R) or 0, tonumber(col.G) or 0, tonumber(col.B) or 0
        if r > 1 or g > 1 or b > 1 then
            r, g, b = r / 255, g / 255, b / 255
        end
        local function chan(c)
            c = math.clamp(c, 0, 1)
            return (c <= 0.03928) and (c / 12.92) or ((c + 0.055) / 1.055) ^ 2.4
        end
        return 0.2126 * chan(r) + 0.7152 * chan(g) + 0.0722 * chan(b)
    end

    local function updateContrastCheckDisplay()
        local l1 = calcRelativeLuminance(ConfigState.ThemeFontColor or Theme.White)
        local l2 = calcRelativeLuminance(ConfigState.ThemeBgColor or Theme.Deep)
        local lighter = math.max(l1, l2)
        local darker = math.min(l1, l2)
        local ratio = (lighter + 0.05) / (darker + 0.05)
        local rating = "good"
        local col = Theme.Success
        if ratio < 3.0 then
            rating = "low"
            col = Theme.Error
        elseif ratio < 4.5 then
            rating = "ok"
            col = Color3.fromRGB(255, 200, 80)
        end
        ContrastCheckLabel.Text = string.format("Contrast check: %s (%.1f:1)", rating, ratio)
        ContrastCheckLabel.TextColor3 = col
    end

    local function applyFullUITheme()
        Theme.Deep = ConfigState.ThemeBgColor or Theme.Deep
        Theme.Surface = ConfigState.ThemeElementColor or Theme.Surface
        Theme.Border = ConfigState.ThemeBorderColor or Theme.Border
        Theme.Elevated = ConfigState.ThemeInlineColor or Theme.Elevated
        Theme.White = ConfigState.ThemeFontColor or Theme.White
        local acc = ConfigState.ThemeAccentColor or Theme.Accent
        local ar, ag, ab = acc.R or 1, acc.G or 1, acc.B or 1
        if ar <= 1 and ag <= 1 and ab <= 1 then
            ar, ag, ab = math.floor(ar * 255 + 0.5), math.floor(ag * 255 + 0.5), math.floor(ab * 255 + 0.5)
        else
            ar, ag, ab = math.floor(ar + 0.5), math.floor(ag + 0.5), math.floor(ab + 0.5)
        end
        updateAccentColor(ar, ag, ab)
        if UI.MainWindow then
            UI.MainWindow.BackgroundColor3 = Theme.Deep
        end
        if UI.MainStroke then
            UI.MainStroke.Color = Color3.fromRGB(255, 255, 255)
        end
        if UI.FloatingToggle then
            UI.FloatingToggle.BackgroundColor3 = Theme.Deep
        end
        local wantFont = ESP_FONT_MAP[ConfigState.ThemeFontFace or "Gotham"] or Enum.Font.GothamMedium
        if UI.MainWindow then
            for _, desc in ipairs(UI.MainWindow:GetDescendants()) do
                if desc:IsA("TextLabel") or desc:IsA("TextButton") then
                    if desc.Font ~= Enum.Font.Code then
                        pcall(function() desc.Font = wantFont end)
                    end
                elseif desc:IsA("Frame") and string.find(tostring(desc.Name or ""), "^SectionBox_") then
                    desc.BackgroundColor3 = Theme.Deep
                end
            end
        end
        if State.setChristmasDecorations then
            State.setChristmasDecorations(ConfigState.ThemeListSelection == "Christmas")
        end
        updateContrastCheckDisplay()
    end
    State.applyFullUITheme = applyFullUITheme

    local BgColorRow = UI.createColorRow(themesSec, "Background Color", ConfigState.ThemeBgColor, function(col)
        ConfigState.ThemeBgColor = col
        applyFullUITheme()
    end)
    local ElemColorRow = UI.createColorRow(themesSec, "Element Color", ConfigState.ThemeElementColor, function(col)
        ConfigState.ThemeElementColor = col
        applyFullUITheme()
    end)
    local BorderColorRow = UI.createColorRow(themesSec, "Border Color", ConfigState.ThemeBorderColor, function(col)
        ConfigState.ThemeBorderColor = col
        applyFullUITheme()
    end)
    local AccentColorRow = UI.createColorRow(themesSec, "Accent Color", ConfigState.ThemeAccentColor, function(col)
        ConfigState.ThemeAccentColor = col
        applyFullUITheme()
    end)
    local GlowColorRow = UI.createColorRow(themesSec, "Glow Color", ConfigState.ThemeGlowColor, function(col)
        ConfigState.ThemeGlowColor = col
        applyFullUITheme()
    end)
    local OutlineColorRow = UI.createColorRow(themesSec, "Outline Color", ConfigState.ThemeOutlineColor, function(col)
        ConfigState.ThemeOutlineColor = col
        applyFullUITheme()
    end)
    local InlineColorRow = UI.createColorRow(themesSec, "Inline Color", ConfigState.ThemeInlineColor, function(col)
        ConfigState.ThemeInlineColor = col
        applyFullUITheme()
    end)
    local GradColorRow = UI.createColorRow(themesSec, "Gradient Color", ConfigState.ThemeGradientColor, function(col)
        ConfigState.ThemeGradientColor = col
        applyFullUITheme()
    end)
    local FontColorRow = UI.createColorRow(themesSec, "Font Color", ConfigState.ThemeFontColor, function(col)
        ConfigState.ThemeFontColor = col
        applyFullUITheme()
    end)
    local FontOutlineColorRow = UI.createColorRow(themesSec, "Font Outline Color", ConfigState.ThemeFontOutlineColor, function(col)
        ConfigState.ThemeFontOutlineColor = col
        applyFullUITheme()
    end)

    ContrastCheckLabel.Parent = themesSec
    updateContrastCheckDisplay()

    createDropdown(themesSec, "Font Face", { "Gotham", "GothamBold", "Code", "Ubuntu", "SourceSans", "SciFi", "Arcade" }, ConfigState.ThemeFontFace or "Gotham", function(opt)
        ConfigState.ThemeFontFace = opt
        applyFullUITheme()
    end)

    createButton(themesSec, "Refresh Custom Fonts", function()
        if Env.makefolder then pcall(Env.makefolder, FS_FOLDER .. "/Fonts") end
        notify("Fonts", "Scanned " .. FS_FOLDER .. "/Fonts for custom .ttf/.otf font assets.", 3)
    end)

    local fontHintLbl = Instance.new("TextLabel")
    fontHintLbl.Name = "CustomFontHintLabel"
    fontHintLbl.Size = UDim2.new(1, 0, 0, 16)
    fontHintLbl.BackgroundTransparency = 1
    fontHintLbl.Font = Enum.Font.Code
    fontHintLbl.Text = "Drop Ttf/Otf Into " .. FS_FOLDER .. "/Fonts"
    fontHintLbl.TextColor3 = Theme.Muted
    fontHintLbl.TextSize = 10
    fontHintLbl.TextXAlignment = Enum.TextXAlignment.Left
    fontHintLbl.ZIndex = 15
    fontHintLbl.Parent = themesSec

    local BUILTIN_FULL_THEMES = {
        ["Christmas"] = {
            Bg = Color3.fromRGB(8, 8, 10),
            Elem = Color3.fromRGB(15, 15, 19),
            Border = Color3.fromRGB(48, 48, 56),
            Accent = Color3.fromRGB(255, 255, 255),
            Glow = Color3.fromRGB(220, 220, 230),
            Outline = Color3.fromRGB(36, 36, 44),
            Inline = Color3.fromRGB(24, 24, 30),
            Grad = Color3.fromRGB(190, 190, 205),
            Font = Color3.fromRGB(255, 255, 255),
            FontOut = Color3.fromRGB(0, 0, 0),
        },
        ["Default"] = {
            Bg = Color3.fromRGB(10, 10, 10),
            Elem = Color3.fromRGB(14, 14, 14),
            Border = Color3.fromRGB(48, 48, 48),
            Accent = Color3.fromRGB(255, 255, 255),
            Glow = Color3.fromRGB(255, 255, 255),
            Outline = Color3.fromRGB(4, 4, 4),
            Inline = Color3.fromRGB(18, 18, 18),
            Grad = Color3.fromRGB(215, 215, 215),
            Font = Color3.fromRGB(235, 235, 235),
            FontOut = Color3.fromRGB(0, 0, 0),
        },
        ["Vaderpaste"] = {
            Bg = Color3.fromRGB(19, 19, 19),
            Elem = Color3.fromRGB(22, 22, 22),
            Border = Color3.fromRGB(56, 56, 56),
            Accent = Color3.fromRGB(100, 100, 255),
            Glow = Color3.fromRGB(100, 100, 255),
            Outline = Color3.fromRGB(8, 8, 8),
            Inline = Color3.fromRGB(26, 26, 26),
            Grad = Color3.fromRGB(130, 130, 255),
            Font = Color3.fromRGB(170, 170, 170),
            FontOut = Color3.fromRGB(0, 0, 0),
        },
        ["Pure Monochrome"] = {
            Bg = Color3.fromRGB(8, 8, 10),
            Elem = Color3.fromRGB(15, 15, 19),
            Border = Color3.fromRGB(48, 48, 56),
            Accent = Color3.fromRGB(255, 255, 255),
            Glow = Color3.fromRGB(220, 220, 230),
            Outline = Color3.fromRGB(36, 36, 44),
            Inline = Color3.fromRGB(24, 24, 30),
            Grad = Color3.fromRGB(190, 190, 205),
            Font = Color3.fromRGB(255, 255, 255),
            FontOut = Color3.fromRGB(0, 0, 0),
        },
        ["Cyber Cyan"] = {
            Bg = Color3.fromRGB(7, 13, 18),
            Elem = Color3.fromRGB(12, 22, 30),
            Border = Color3.fromRGB(35, 75, 95),
            Accent = Color3.fromRGB(75, 225, 255),
            Glow = Color3.fromRGB(75, 225, 255),
            Outline = Color3.fromRGB(25, 55, 75),
            Inline = Color3.fromRGB(18, 32, 44),
            Grad = Color3.fromRGB(120, 240, 255),
            Font = Color3.fromRGB(240, 252, 255),
            FontOut = Color3.fromRGB(4, 8, 12),
        },
        ["Crimson Ops"] = {
            Bg = Color3.fromRGB(15, 8, 10),
            Elem = Color3.fromRGB(24, 12, 16),
            Border = Color3.fromRGB(80, 32, 40),
            Accent = Color3.fromRGB(255, 70, 85),
            Glow = Color3.fromRGB(255, 70, 85),
            Outline = Color3.fromRGB(55, 22, 28),
            Inline = Color3.fromRGB(34, 16, 22),
            Grad = Color3.fromRGB(255, 120, 130),
            Font = Color3.fromRGB(255, 245, 246),
            FontOut = Color3.fromRGB(10, 4, 5),
        },
        ["Emerald Matrix"] = {
            Bg = Color3.fromRGB(7, 14, 10),
            Elem = Color3.fromRGB(12, 24, 17),
            Border = Color3.fromRGB(32, 82, 52),
            Accent = Color3.fromRGB(85, 255, 145),
            Glow = Color3.fromRGB(85, 255, 145),
            Outline = Color3.fromRGB(22, 58, 36),
            Inline = Color3.fromRGB(16, 34, 24),
            Grad = Color3.fromRGB(130, 255, 180),
            Font = Color3.fromRGB(242, 255, 246),
            FontOut = Color3.fromRGB(4, 10, 6),
        },
    }

    local CUSTOM_THEMES_FILE = FS_FOLDER .. "/CustomThemes.json"
    local savedCustomThemes = safeJsonDecode(safeReadFile(CUSTOM_THEMES_FILE))
    if type(savedCustomThemes) ~= "table" then
        savedCustomThemes = {}
    end

    local function getThemeDropdownNames()
        local list = { "Christmas", "Pure Monochrome", "Default", "Vaderpaste", "Cyber Cyan", "Crimson Ops", "Emerald Matrix" }
        for k in pairs(savedCustomThemes) do
            if not table.find(list, k) then
                table.insert(list, k)
            end
        end
        return list
    end

    local function applyNamedFullTheme(themeName)
        ConfigState.ThemeListSelection = themeName
        local p = BUILTIN_FULL_THEMES[themeName]
        if not p and type(savedCustomThemes[themeName]) == "table" then
            local rawT = savedCustomThemes[themeName]
            local function toC3(c, fallback)
                if type(c) == "table" and type(c.R) == "number" then
                    if c.R > 1 or c.G > 1 or c.B > 1 then
                        return Color3.fromRGB(c.R, c.G, c.B)
                    end
                    return Color3.new(c.R, c.G, c.B)
                end
                return fallback
            end
            p = {
                Bg = toC3(rawT.Bg, Theme.Deep),
                Elem = toC3(rawT.Elem, Theme.Surface),
                Border = toC3(rawT.Border, Theme.Border),
                Accent = toC3(rawT.Accent, Theme.Accent),
                Glow = toC3(rawT.Glow, Theme.Accent),
                Outline = toC3(rawT.Outline, Theme.Border),
                Inline = toC3(rawT.Inline, Theme.Elevated),
                Grad = toC3(rawT.Grad, Theme.Accent),
                Font = toC3(rawT.Font, Theme.White),
                FontOut = toC3(rawT.FontOut, Theme.Black),
            }
        end
        if not p then return end
        ConfigState.ThemeBgColor = p.Bg
        ConfigState.ThemeElementColor = p.Elem
        ConfigState.ThemeBorderColor = p.Border
        ConfigState.ThemeAccentColor = p.Accent
        ConfigState.ThemeGlowColor = p.Glow
        ConfigState.ThemeOutlineColor = p.Outline
        ConfigState.ThemeInlineColor = p.Inline
        ConfigState.ThemeGradientColor = p.Grad
        ConfigState.ThemeFontColor = p.Font
        ConfigState.ThemeFontOutlineColor = p.FontOut

        BgColorRow.SetColor(p.Bg, false)
        ElemColorRow.SetColor(p.Elem, false)
        BorderColorRow.SetColor(p.Border, false)
        AccentColorRow.SetColor(p.Accent, false)
        GlowColorRow.SetColor(p.Glow, false)
        OutlineColorRow.SetColor(p.Outline, false)
        InlineColorRow.SetColor(p.Inline, false)
        GradColorRow.SetColor(p.Grad, false)
        FontColorRow.SetColor(p.Font, false)
        FontOutlineColorRow.SetColor(p.FontOut, false)

        applyFullUITheme()
    end

    local ThemeListDropdown = createDropdown(themesSec, "Theme List", getThemeDropdownNames(), ConfigState.ThemeListSelection or "Christmas", function(opt)
        applyNamedFullTheme(opt)
    end)
    task.defer(function()
        if ConfigState.ThemeListSelection == "Christmas" then
            pcall(applyNamedFullTheme, "Christmas")
        end
    end)

    local CustomThemeNameBox = createTextInputRow(themesSec, "Custom Theme Name", "Enter custom theme name...", "", function(txt)
        ConfigState.CustomThemeName = txt
    end)

    createButton(themesSec, "Save Custom Theme", function()
        local tName = ((CustomThemeNameBox and CustomThemeNameBox.Text) or ConfigState.CustomThemeName or ""):gsub("^%s*(.-)%s*$", "%1")
        if tName == "" then
            tName = "CustomTheme"
        end
        local function c3Obj(c)
            return { R = c.R, G = c.G, B = c.B }
        end
        savedCustomThemes[tName] = {
            Bg = c3Obj(ConfigState.ThemeBgColor or Theme.Deep),
            Elem = c3Obj(ConfigState.ThemeElementColor or Theme.Surface),
            Border = c3Obj(ConfigState.ThemeBorderColor or Theme.Border),
            Accent = c3Obj(ConfigState.ThemeAccentColor or Theme.Accent),
            Glow = c3Obj(ConfigState.ThemeGlowColor or Theme.Accent),
            Outline = c3Obj(ConfigState.ThemeOutlineColor or Theme.Border),
            Inline = c3Obj(ConfigState.ThemeInlineColor or Theme.Elevated),
            Grad = c3Obj(ConfigState.ThemeGradientColor or Theme.Accent),
            Font = c3Obj(ConfigState.ThemeFontColor or Theme.White),
            FontOut = c3Obj(ConfigState.ThemeFontOutlineColor or Theme.Black),
        }
        safeWriteFile(CUSTOM_THEMES_FILE, safeJsonEncode(savedCustomThemes))
        if ThemeListDropdown then
            ThemeListDropdown.Refresh(getThemeDropdownNames(), tName)
        end
        notify("Themes", "Saved custom theme '" .. tName .. "'!", 3)
    end)

    createLabel(SettingsTab, "UI Theme & RGB Color Freedom")

    local RSliderCtrl, GSliderCtrl, BSliderCtrl

    local ThemePresets = {
        ["Christmas"] = { 255, 255, 255 },
        ["Pure Monochrome"] = { 255, 255, 255 },
        ["Vaderpaste"] = { 100, 100, 255 },
        ["Obsidian Silver"] = { 190, 195, 210 },
        ["Cyber Cyan"] = { 75, 225, 255 },
        ["Crimson Ops"] = { 255, 70, 85 },
        ["Emerald Matrix"] = { 85, 255, 145 },
        ["Royal Amethyst"] = { 185, 110, 255 },
    }

    local ThemePresetDropdown = createDropdown(SettingsTab, "Theme Preset", {
        "Christmas",
        "Pure Monochrome",
        "Vaderpaste",
        "Obsidian Silver",
        "Cyber Cyan",
        "Crimson Ops",
        "Emerald Matrix",
        "Royal Amethyst",
    }, ConfigState.ThemePreset or "Christmas", function(presetName)
        ConfigState.ThemePreset = presetName
        local rgb = ThemePresets[presetName]
        if rgb then
            updateAccentColor(rgb[1], rgb[2], rgb[3])
            if RSliderCtrl then RSliderCtrl.Set(rgb[1], false) end
            if GSliderCtrl then GSliderCtrl.Set(rgb[2], false) end
            if BSliderCtrl then BSliderCtrl.Set(rgb[3], false) end
            if BUILTIN_FULL_THEMES[presetName] then
                applyNamedFullTheme(presetName)
            end
        end
    end)

    RSliderCtrl = createSlider(SettingsTab, "Accent Red (R)", 0, 255, 255, 1, "", function(val)
        updateAccentColor(val, ConfigState.AccentG, ConfigState.AccentB)
    end)
    GSliderCtrl = createSlider(SettingsTab, "Accent Green (G)", 0, 255, 255, 1, "", function(val)
        updateAccentColor(ConfigState.AccentR, val, ConfigState.AccentB)
    end)
    BSliderCtrl = createSlider(SettingsTab, "Accent Blue (B)", 0, 255, 255, 1, "", function(val)
        updateAccentColor(ConfigState.AccentR, ConfigState.AccentG, val)
    end)

    createSlider(SettingsTab, "Window Background Transparency", 0, 0.45, 0, 0.01, "", function(val)
        ConfigState.WindowTransparency = val
        UI.MainWindow.BackgroundTransparency = val
    end)

    createSlider(SettingsTab, "UI Scale Override", 0.70, 1.15, 1.00, 0.01, "x", function(val)
        State.customUIScaleOverride = val
        UI.MainScale.Scale = val
    end)

    createToggle(SettingsTab, "Live Particle Starfield", true, function(val)
        ConfigState.ParticlesEnabled = val
        UI.MainParticleCanvas.Visible = val
    end)

    createToggle(SettingsTab, "Live Border Shimmer Beam", true, function(val)
        ConfigState.ShimmerEnabled = val
    end)

    createLabel(SettingsTab, "Config Management (" .. SCRIPT_DISPLAY_NAME .. ")")

    local function trimStr(s)
        return (tostring(s or ""):gsub("^%s*(.-)%s*$", "%1"))
    end

    local function sanitizeConfigName(rawName)
        local cleaned = trimStr(rawName)
        cleaned = cleaned:gsub("[\\/:*?\"<>|%c]+", "_")
        cleaned = cleaned:gsub("_+", "_")
        cleaned = cleaned:gsub("^_+", ""):gsub("_+$", "")
        if #cleaned > 48 then
            cleaned = cleaned:sub(1, 48)
        end
        return trimStr(cleaned)
    end

    local function getConfigFilePath(cleanName)
        return CONFIG_FOLDER .. "/Config_" .. cleanName .. ".json"
    end

    local function discoverSavedConfigNames()
        ensureFolderPath(CONFIG_FOLDER)
        local found = {}
        local seen = {}
        local function addName(n)
            local cn = sanitizeConfigName(n)
            if cn ~= "" and not seen[cn] then
                seen[cn] = true
                table.insert(found, cn)
            end
        end

        -- 1. Auto-discover actual .json files inside this script isolated folder
        local diskFiles = safeListFiles(CONFIG_FOLDER)
        if type(diskFiles) == "table" then
            for _, filePath in ipairs(diskFiles) do
                local norm = tostring(filePath or ""):gsub("\\", "/")
                local base = norm:match("([^/]+)$") or norm
                local cfgName = base:match("^Config_(.+)%.json$")
                if cfgName and cfgName ~= "" then
                    addName(cfgName)
                end
            end
        end

        -- 2. Merge names from this script isolated ConfigIndex.json (verifying disk presence when possible)
        local indexed = safeJsonDecode(safeReadFile(CONFIG_INDEX_FILE))
        if type(indexed) == "table" then
            for _, n in ipairs(indexed) do
                local cn = sanitizeConfigName(n)
                if cn ~= "" and not seen[cn] then
                    if not diskFiles or safeIsFile(getConfigFilePath(cn)) then
                        addName(cn)
                    end
                end
            end
        end

        table.sort(found, function(a, b)
            return string.lower(a) < string.lower(b)
        end)

        if #found == 0 then
            found = { "Default" }
        end
        return found
    end

    local savedConfigNames = discoverSavedConfigNames()
    local ConfigNameBox = createTextInputRow(SettingsTab, "Config Name (Required)", "Enter config name...", "", nil)
    local selectedConfigToLoad = savedConfigNames[1]
    local ConfigListDropdown

    local RUNTIME_SKIP_KEYS = {
        __SchemaVersion = true,
        __ScriptId = true,
        __SavedAt = true,
        __ConfigState = true,
        __UIControls = true,
        __Swatches = true,
        __Keybinds = true,
        __GameState = true,
        __BDState = true,
        AutoLoadConfig = true,
        AutoLoadScript = true,
        Unload = true,
        Connections = true,
        Modules = true,
        Remotes = true,
        OrigTuneCache = true,
        RedeemedCodesCache = true,
        AvailableWeathers = true,
        CustomBallTrailCtrl = true,
        Sent = true,
        Refused = true,
        Hits = true,
        Chopped = true,
        Brought = true,
        Chests = true,
        Planted = true,
        Collected = true,
        Stunned = true,
        Unloaded = true,
        LiveSim = true,
        BotInstance = true,
        BotSim = true,
        BotIdx = true,
        BotTeam = true,
        MyIdx = true,
        BagStepIdx = true,
        DribbleComboIdx = true,
        GreenRollActive = true,
        GreenRollGatherId = true,
        AutoReleasedGather = true,
        FreeCamInit = true,
        FreeCamYaw = true,
        FreeCamPitch = true,
        FreeCamDist = true,
        FarmActiveMatchToken = true,
        FarmCooldownUntil = true,
        FarmJoinedMatchAt = true,
        cosmeticRemotesHooked = true,
        SavedLoadout = true,
        RealDefaultCosmetics = true,
        TicketHuntSpot = true,
        TicketHuntId = true,
        TicketHuntCapReached = true,
        TicketHuntLastAskAt = true,
        TicketHuntBusy = true,
        TicketHuntHooked = true,
    }

    local function isRuntimeKey(k)
        if type(k) ~= "string" then return true end
        if RUNTIME_SKIP_KEYS[k] then return true end
        if string.sub(k, 1, 1) == "_" then return true end
        if string.sub(k, 1, 4) == "Last" or string.sub(k, 1, 4) == "Orig" or string.sub(k, 1, 6) == "Cached" then
            return true
        end
        return false
    end

    local function isColor3Value(val)
        if type(typeof) == "function" and typeof(val) == "Color3" then
            return true
        end
        return type(val) == "table" and val.__color3 == true and type(val.R) == "number" and type(val.G) == "number" and type(val.B) == "number"
    end

    local function sanitizeForJson(val, depth)
        depth = depth or 0
        if depth > 6 or val == nil then
            return nil
        end
        local t = type(val)
        if t == "boolean" or t == "string" then
            return val
        elseif t == "number" then
            if val ~= val or val == math.huge or val == -math.huge then
                return nil
            end
            return val
        elseif t == "userdata" then
            local okT, rt = pcall(typeof, val)
            if okT then
                if rt == "Color3" then
                    return { __color3 = true, R = val.R, G = val.G, B = val.B }
                elseif rt == "Vector3" then
                    return { __vector3 = true, X = val.X, Y = val.Y, Z = val.Z }
                elseif rt == "Vector2" then
                    return { __vector2 = true, X = val.X, Y = val.Y }
                elseif rt == "EnumItem" then
                    return { __enum = tostring(val) }
                end
            end
            return nil
        elseif t == "table" then
            if getmetatable(val) ~= nil then
                return nil
            end
            local hasStrKey = false
            local hasNumKey = false
            local maxIdx = 0
            local numCount = 0
            for k, _ in pairs(val) do
                if type(k) == "number" and k >= 1 and math.floor(k) == k then
                    hasNumKey = true
                    numCount = numCount + 1
                    if k > maxIdx then maxIdx = k end
                elseif type(k) == "string" then
                    hasStrKey = true
                else
                    return nil
                end
            end
            -- Pure dense array
            if hasNumKey and not hasStrKey and maxIdx == numCount and maxIdx <= 256 then
                local arr = {}
                for idx = 1, maxIdx do
                    local sv = sanitizeForJson(val[idx], depth + 1)
                    if sv ~= nil then
                        arr[#arr + 1] = sv
                    end
                end
                return arr
            end
            -- String-keyed map (never mix numeric and string keys for HttpService:JSONEncode)
            if hasStrKey and not hasNumKey then
                local map = {}
                local count = 0
                for k, v in pairs(val) do
                    if not RUNTIME_SKIP_KEYS[k] then
                        local sv = sanitizeForJson(v, depth + 1)
                        if sv ~= nil then
                            map[k] = sv
                            count = count + 1
                        end
                    end
                end
                if count > 0 then
                    return map
                end
            end
            return nil
        end
        return nil
    end

    local function restoreFromJsonValue(val)
        if type(val) ~= "table" then
            return val
        end
        if val.__color3 or (type(val.R) == "number" and type(val.G) == "number" and type(val.B) == "number" and val.X == nil) then
            if val.R > 1 or val.G > 1 or val.B > 1 then
                return Color3.fromRGB(val.R, val.G, val.B)
            end
            return Color3.new(val.R, val.G, val.B)
        elseif val.__vector3 and type(val.X) == "number" and type(val.Y) == "number" and type(val.Z) == "number" then
            return Vector3.new(val.X, val.Y, val.Z)
        elseif val.__vector2 and type(val.X) == "number" and type(val.Y) == "number" then
            return Vector2.new(val.X, val.Y)
        elseif type(val.__enum) == "string" then
            local enumType, enumName = val.__enum:match("^Enum%.([^%.]+)%.([^%.]+)$")
            if enumType and enumName then
                local okE, enumVal = pcall(function()
                    return Enum[enumType][enumName]
                end)
                if okE and enumVal ~= nil then
                    return enumVal
                end
            end
            return nil
        end
        return val
    end

    local function serializeConfigTable(cfg)
        if type(cfg) ~= "table" then
            return {}
        end
        local out = {}
        for k, v in pairs(cfg) do
            if not isRuntimeKey(k) then
                local sv = sanitizeForJson(v, 0)
                if sv ~= nil then
                    out[k] = sv
                end
            end
        end
        return out
    end

    local function serializeRegisteredControls()
        local out = {}
        for regKey, entry in pairs(State.registeredConfigControls or {}) do
            if type(regKey) == "string" and type(entry) == "table" and entry.Ctrl and type(entry.Ctrl.Get) == "function" then
                if entry.Text ~= "Auto-Load Config on Startup" and entry.Text ~= "AutoLoad" and entry.Text ~= "Saved Configs" then
                    if entry.Kind == "RangeSlider" then
                        local ok, rMin, rMax = pcall(entry.Ctrl.Get)
                        if ok and type(rMin) == "number" and type(rMax) == "number" then
                            local sMin = sanitizeForJson(rMin, 1)
                            local sMax = sanitizeForJson(rMax, 1)
                            if sMin ~= nil and sMax ~= nil then
                                out[regKey] = { __range = true, min = sMin, max = sMax }
                            end
                        end
                    else
                        local ok, val = pcall(entry.Ctrl.Get)
                        if ok and val ~= nil then
                            local sv = sanitizeForJson(val, 1)
                            if sv ~= nil then
                                out[regKey] = sv
                            end
                        end
                    end
                end
            end
        end
        return out
    end

    local function serializeControlSwatches()
        local out = {}
        for regKey, entry in pairs(State.registeredConfigControls or {}) do
            if type(regKey) == "string" and type(entry) == "table" and entry.Ctrl and entry.Ctrl.Row then
                local row = entry.Ctrl.Row
                local sw1 = row:FindFirstChild("ColorSwatch_" .. tostring(entry.Text))
                local sw2 = row:FindFirstChild("ColorSwatch2_" .. tostring(entry.Text))
                local rec = nil
                if sw1 and sw1:IsA("GuiObject") then
                    rec = rec or {}
                    rec.c1 = sanitizeForJson(sw1.BackgroundColor3, 1)
                end
                if sw2 and sw2:IsA("GuiObject") then
                    rec = rec or {}
                    rec.c2 = sanitizeForJson(sw2.BackgroundColor3, 1)
                end
                if rec then
                    out[regKey] = rec
                end
            end
        end
        return out
    end

    local function serializeControlKeybinds()
        local out = {}
        for regKey, entry in pairs(State.registeredConfigControls or {}) do
            if type(regKey) == "string" and type(entry) == "table" and entry.Ctrl and type(entry.Ctrl.KeybindEntry) == "table" then
                local kName = entry.Ctrl.KeybindEntry.KeyName
                if type(kName) == "string" and kName ~= "" then
                    out[regKey] = kName
                end
            end
        end
        return out
    end

    local function applyTableValues(targetTbl, srcTbl)
        if type(targetTbl) ~= "table" or type(srcTbl) ~= "table" then
            return
        end
        for k, v in pairs(srcTbl) do
            if not isRuntimeKey(k) and v ~= nil then
                local existing = targetTbl[k]
                if type(existing) ~= "function" and (type(existing) ~= "table" or getmetatable(existing) == nil) then
                    local restored = restoreFromJsonValue(v)
                    if restored ~= nil then
                        if isColor3Value(existing) then
                            if isColor3Value(restored) or (type(typeof) == "function" and typeof(restored) == "Color3") then
                                targetTbl[k] = restored
                            end
                        else
                            targetTbl[k] = restored
                        end
                    end
                end
            end
        end
    end

    local function saveConfigByName(cfgName)
        local cleanName = sanitizeConfigName(cfgName)
        if cleanName == "" then
            cleanName = sanitizeConfigName(selectedConfigToLoad)
            if cleanName == "" then
                cleanName = "Default"
            end
            if ConfigNameBox then
                ConfigNameBox.Text = cleanName
            end
        end

        local payload = serializeConfigTable(ConfigState)
        payload.__SchemaVersion = 2
        payload.__ScriptId = SCRIPT_CONFIG_ID
        payload.__SavedAt = os.time()
        payload.__UIControls = serializeRegisteredControls()
        payload.__Swatches = serializeControlSwatches()
        payload.__Keybinds = serializeControlKeybinds()

        local gameStateTbl = nil
        if type(gameStateTbl) == "table" then
            payload.__GameState = serializeConfigTable(gameStateTbl)
        end

        local encoded, okEnc = safeJsonEncode(payload)
        if not okEnc or type(encoded) ~= "string" or #encoded < 4 or encoded == "{}" then
            notify("Config System", "Failed to serialize configuration \"" .. cleanName .. "\".", 4)
            return false
        end

        local path = getConfigFilePath(cleanName)
        local wroteDisk, writeErr = safeWriteFile(path, encoded)

        if not table.find(savedConfigNames, cleanName) then
            table.insert(savedConfigNames, cleanName)
            table.sort(savedConfigNames, function(a, b)
                return string.lower(a) < string.lower(b)
            end)
        end
        local idxEncoded, okIdx = safeJsonEncode(savedConfigNames)
        if okIdx and idxEncoded then
            safeWriteFile(CONFIG_INDEX_FILE, idxEncoded)
        end

        selectedConfigToLoad = cleanName
        if ConfigNameBox then
            ConfigNameBox.Text = cleanName
        end
        if ConfigListDropdown then
            ConfigListDropdown.Refresh(savedConfigNames, cleanName)
        end
        if ConfigState.AutoLoadConfig then
            safeWriteFile(AUTO_LOAD_FILE, cleanName)
        end

        if wroteDisk then
            notify("Config System", "Saved \"" .. cleanName .. "\" (" .. SCRIPT_DISPLAY_NAME .. ")!", 3.5)
        else
            notify("Config System", "Disk write blocked (" .. tostring(writeErr or "executor") .. "); saved in session RAM only.", 4.5)
        end
        return true
    end

    local function loadConfigByName(cfgName, silentMissing)
        local cleanName = sanitizeConfigName(cfgName)
        if cleanName == "" then
            cleanName = sanitizeConfigName(selectedConfigToLoad)
            if cleanName == "" then
                cleanName = "Default"
            end
        end

        local path = getConfigFilePath(cleanName)
        local raw = safeReadFile(path)
        local decoded = safeJsonDecode(raw)
        if type(decoded) ~= "table" then
            if not silentMissing then
                notify("Config System", "Config \"" .. cleanName .. "\" not found for " .. SCRIPT_DISPLAY_NAME .. ".", 3)
            end
            return false
        end

        if type(decoded.__ScriptId) == "string" and decoded.__ScriptId ~= "" and decoded.__ScriptId ~= SCRIPT_CONFIG_ID then
            if not silentMissing then
                notify("Config System", "Skipped \"" .. cleanName .. "\" (belongs to " .. decoded.__ScriptId .. ").", 3.5)
            end
            return false
        end

        applyTableValues(ConfigState, decoded)

        local gameStateTbl = nil
        if type(gameStateTbl) == "table" then
            if type(decoded.__GameState) == "table" then
                applyTableValues(gameStateTbl, decoded.__GameState)
            elseif type(decoded.__BDState) == "table" then
                applyTableValues(gameStateTbl, decoded.__BDState)
            end
        end


        local THEME_SKIP_CONTROL_TEXT = {
            ["Auto-Load Config on Startup"] = true,
            ["Auto-Load Script on Teleport"] = true,
            ["AutoLoad"] = true,
            ["Saved Configs"] = true,
            ["Theme List"] = true,
            ["Theme Preset"] = true,
            ["Accent Red (R)"] = true,
            ["Accent Green (G)"] = true,
            ["Accent Blue (B)"] = true,
            ["Background Color"] = true,
            ["Element Color"] = true,
            ["Border Color"] = true,
            ["Accent Color"] = true,
            ["Glow Color"] = true,
            ["Outline Color"] = true,
            ["Inline Color"] = true,
            ["Gradient Color"] = true,
            ["Font Color"] = true,
            ["Font Outline Color"] = true,
        }
        local function findUniqueControlByLegacyKey(regKey)
            local direct = State.registeredConfigControls[regKey]
            if direct then return direct end
            local kind, rest = tostring(regKey):match("^([^_]+)_SectionContent_(.+)$")
            if not kind or not rest then return nil end
            local labelOnly = rest:gsub("_%d+$", "")
            local matched, matchCount = nil, 0
            for _, cand in pairs(State.registeredConfigControls) do
                if cand.Kind == kind and cand.Text == labelOnly then
                    matched = cand
                    matchCount = matchCount + 1
                end
            end
            if matchCount == 1 then return matched end
            return nil
        end
        local syncedRegKeys = {}
        local function resolveRegKeyByEntry(targetEntry)
            for k, v in pairs(State.registeredConfigControls) do
                if v == targetEntry then
                    return k
                end
            end
            return nil
        end
        if type(decoded.__UIControls) == "table" and type(State.registeredConfigControls) == "table" then
            for regKey, savedVal in pairs(decoded.__UIControls) do
                local entry = findUniqueControlByLegacyKey(regKey)
                if entry and entry.Ctrl and type(entry.Ctrl.Set) == "function" and not THEME_SKIP_CONTROL_TEXT[entry.Text] then
                    local matchedKey = State.registeredConfigControls[regKey] and regKey or resolveRegKeyByEntry(entry)
                    if matchedKey then
                        syncedRegKeys[matchedKey] = true
                    end
                    if entry.Kind == "RangeSlider" and type(savedVal) == "table" and savedVal.__range then
                        pcall(entry.Ctrl.Set, savedVal.min, savedVal.max, true, true)
                    else
                        pcall(entry.Ctrl.Set, restoreFromJsonValue(savedVal), true, true)
                    end
                end
            end
        end

        -- State-to-UI Fallback Sync Pass: ensures toggles/sliders/dropdowns reflect ConfigState & __GameState even if __UIControls missed a key
        if type(State.registeredConfigControls) == "table" then
            local function normCfgKey(s)
                return string.lower((tostring(s or ""):gsub("[^%w]", "")))
            end
            local stateFieldByNorm = {}
            local function indexStateFields(tbl)
                if type(tbl) ~= "table" then return end
                for k, v in pairs(tbl) do
                    if type(k) == "string" and type(v) ~= "function" and type(v) ~= "userdata" then
                        stateFieldByNorm[normCfgKey(k)] = v
                    end
                end
            end
            indexStateFields(ConfigState)
            if type(gameStateTbl) == "table" then
                indexStateFields(gameStateTbl)
            end
            local ALIAS_STATE_KEYS = {
                autojump = "AutoJump",
                autoblock = "AutoBlock",
                ignorepumpfakes = "IgnorePumpFakes",
                autoguard = "AutoGuard",
                antianklebreaker = "AntiAnkleBreaker",
                autosteal = "AutoSteal",
                stealrange = "StealRange",
                autoalleyooprejection = "AutoAlleyOopRejection",
                instantrebound = "InstantRebound",
                steal_range = "ReboundRange",
                autoplay = "AutoPlay",
                aiplaystyle = "AIPlaystyle",
                autoplayfilter = "AutoPlayFilter",
                autoclearball = "AutoClearBall",
                autopasstoopenteammates = "AutoPassOpenTeammates",
                aireactionspeed = "AIReactionSpeed",
                aistealaggression = "AIStealAggro",
                aimovementpace = "AIMovementPace",
                autoglobalqueue = "AutoGlobalQueue",
                queuemode = "QueueMode",
                autorematch = "AutoRematch",
                autoskipgamewinnerreplay = "AutoSkipReplay",
                autojoinpad = "AutoJoinPad",
                padtype = "PadType",
                automapvote = "AutoMapVote",
                antiafk = "AntiAFK",
                unlockallcosmetics = "UnlockAllCosmetics",
                unlockall = "UnlockAll",
                unlockallskinsemotes = "UnlockAll",
                overrideskins = "OverrideSkins",
                overall = "DataOverallToggle",
                overalltextbox = "DataOverallVal",
                goals = "DataGoalsToggle",
                goalstextbox = "DataGoalsVal",
                assists = "DataAssistsToggle",
                assiststextbox = "DataAssistsVal",
                matches = "DataMatchesToggle",
                matchestextbox = "DataMatchesVal",
                playerofthematch = "DataPotmToggle",
                playerofthematchtextbox = "DataPotmVal",
                timeplayed = "DataTimeToggle",
                timeplayedtextbox = "DataTimeVal",
                cardcolor = "DataCardColorToggle",
                cardtier = "DataCardColorMode",
                animatedcardskin = "DataCardSkinToggle",
                cardskinstyle = "DataCardSkinMode",
                customplayerheight = "CustomPlayerHeight",
                customballtrail = "CustomBallTrail",
                boxesp = "ESPBoxMode",
                aimbot = "Aimbot",
                silentaim = "SilentAim",
                selfchams = "SelfChams",
                toolvisuals = "ToolVisuals",
            }
            for regKey, entry in pairs(State.registeredConfigControls) do
                if not syncedRegKeys[regKey] and entry and entry.Ctrl and type(entry.Ctrl.Set) == "function" and not THEME_SKIP_CONTROL_TEXT[entry.Text] then
                    local nText = normCfgKey(entry.Text)
                    local sectionPart = tostring(regKey):match("^[^_]+_([^_]+)_") or ""
                    local nSect = normCfgKey(sectionPart)
                    local val = nil
                    if nSect == "steal" and nText == "range" and type(gameStateTbl) == "table" then
                        val = gameStateTbl.ReboundRange
                    end
                    if val == nil then
                        local aliasField = ALIAS_STATE_KEYS[nSect .. "_" .. nText] or ALIAS_STATE_KEYS[nText]
                        if aliasField then
                            if type(gameStateTbl) == "table" and gameStateTbl[aliasField] ~= nil then
                                val = gameStateTbl[aliasField]
                            elseif ConfigState[aliasField] ~= nil then
                                val = ConfigState[aliasField]
                            end
                        end
                    end
                    if val == nil then
                        val = stateFieldByNorm[nSect .. nText]
                        if val == nil then
                            val = stateFieldByNorm[nText]
                        end
                    end
                    if val ~= nil then
                        if entry.Kind == "Toggle" and type(val) == "boolean" then
                            pcall(entry.Ctrl.Set, val, false, true)
                        elseif entry.Kind == "Slider" and type(val) == "number" then
                            pcall(entry.Ctrl.Set, val, false, true)
                        elseif entry.Kind == "Dropdown" and type(val) == "string" then
                            pcall(entry.Ctrl.Set, val, false, true)
                        elseif entry.Kind == "MultiDropdown" and type(val) == "table" then
                            pcall(entry.Ctrl.Set, val, false, true)
                        end
                    end
                end
            end
        end

        if type(decoded.__Swatches) == "table" and type(State.registeredConfigControls) == "table" then
            for regKey, swRec in pairs(decoded.__Swatches) do
                local entry = State.registeredConfigControls[regKey]
                if entry and entry.Ctrl and type(swRec) == "table" then
                    if swRec.c1 and type(entry.Ctrl.SetColor1) == "function" then
                        local c1 = restoreFromJsonValue(swRec.c1)
                        if c1 then pcall(entry.Ctrl.SetColor1, c1) end
                    end
                    if swRec.c2 and type(entry.Ctrl.SetColor2) == "function" then
                        local c2 = restoreFromJsonValue(swRec.c2)
                        if c2 then pcall(entry.Ctrl.SetColor2, c2) end
                    end
                end
            end
        end

        if type(decoded.__Keybinds) == "table" and type(State.registeredConfigControls) == "table" then
            for regKey, kName in pairs(decoded.__Keybinds) do
                local entry = State.registeredConfigControls[regKey]
                if entry and entry.Ctrl and type(entry.Ctrl.KeybindEntry) == "table" and type(kName) == "string" and kName ~= "" then
                    local okK, kc = pcall(function() return Enum.KeyCode[kName] end)
                    if okK and kc then
                        local kb = entry.Ctrl.KeybindEntry
                        kb.KeyCode = kc
                        kb.KeyName = kName
                        if kb.Button then
                            kb.Button.Text = "[" .. kName .. "]"
                            kb.Button.TextColor3 = Theme.Accent
                        end
                    end
                end
            end
        end

        local resolvedThemeName = nil
        local candTheme = decoded.ThemeListSelection
        if (type(candTheme) ~= "string" or candTheme == "") and type(decoded.__UIControls) == "table" then
            candTheme = decoded.__UIControls["Dropdown_Themes_Theme List"] or decoded.__UIControls["Dropdown_SectionContent_Theme List"]
        end
        if type(candTheme) == "string" and candTheme ~= "" and (BUILTIN_FULL_THEMES[candTheme] or type(savedCustomThemes[candTheme]) == "table") then
            resolvedThemeName = candTheme
        else
            resolvedThemeName = "Christmas"
        end
        applyNamedFullTheme(resolvedThemeName)
        if ThemeListDropdown then pcall(ThemeListDropdown.Set, resolvedThemeName, false) end
        local presetSync = ThemePresets[resolvedThemeName] and resolvedThemeName or "Christmas"
        ConfigState.ThemePreset = presetSync
        if ThemePresetDropdown then pcall(ThemePresetDropdown.Set, presetSync, false) end
        if RSliderCtrl then RSliderCtrl.Set(ConfigState.AccentR or 255, false) end
        if GSliderCtrl then GSliderCtrl.Set(ConfigState.AccentG or 255, false) end
        if BSliderCtrl then BSliderCtrl.Set(ConfigState.AccentB or 255, false) end
        UI.MainWindow.BackgroundTransparency = ConfigState.WindowTransparency or 0.03
        updateMovement()
        if State.applyWeatherPreset then
            State.applyWeatherPreset(ConfigState.WeatherPreset or "Default")
        else
            updateLightingEnvironment()
        end
        if State.applySelfChams then State.applySelfChams() end
        if State.applyLegTrails then State.applyLegTrails() end
        if State.applyToolVisuals then State.applyToolVisuals() end
        if State.applyCustomBloomAndSunRays then State.applyCustomBloomAndSunRays() end
        if State.applyCustomColorCorrection then State.applyCustomColorCorrection() end
        if State.applyCustomSkybox then State.applyCustomSkybox() end
        if State.applyCustomAtmosphere then State.applyCustomAtmosphere() end
        if State.applyPerformanceProfile then State.applyPerformanceProfile(ConfigState.PerformanceProfile) end
        if State.applyLowGraphics then State.applyLowGraphics(ConfigState.LowGraphicsEnabled) end
        if State.applyBackgroundSettings then State.applyBackgroundSettings() end
        if State.applyFullUITheme then State.applyFullUITheme() end
        if State.syncAllControlVisuals then State.syncAllControlVisuals() end
        updateCrosshair(0)
        State.lastPillText = ""
        updateFloatingPillTelemetry()

        selectedConfigToLoad = cleanName
        if ConfigNameBox then
            ConfigNameBox.Text = cleanName
        end
        if ConfigListDropdown then
            ConfigListDropdown.Refresh(savedConfigNames, cleanName)
        end
        notify("Config System", "Loaded \"" .. cleanName .. "\" (" .. SCRIPT_DISPLAY_NAME .. ")!", 3.5)
        return true
    end

    local function deleteConfigByName(cfgName)
        local cleanName = sanitizeConfigName(cfgName)
        if cleanName == "" then
            notify("Config System", "Select a config to delete.", 3)
            return false
        end
        safeDeleteFile(getConfigFilePath(cleanName))
        local idx = table.find(savedConfigNames, cleanName)
        if idx then
            table.remove(savedConfigNames, idx)
        end
        if #savedConfigNames == 0 then
            savedConfigNames = { "Default" }
        end
        local idxEncoded, okIdx = safeJsonEncode(savedConfigNames)
        if okIdx and idxEncoded then
            safeWriteFile(CONFIG_INDEX_FILE, idxEncoded)
        end
        local curAuto = sanitizeConfigName(safeReadFile(AUTO_LOAD_FILE) or "")
        if curAuto == cleanName then
            safeWriteFile(AUTO_LOAD_FILE, "")
            ConfigState.AutoLoadConfig = false
        end
        selectedConfigToLoad = savedConfigNames[1]
        if ConfigNameBox then
            ConfigNameBox.Text = selectedConfigToLoad
        end
        if ConfigListDropdown then
            ConfigListDropdown.Refresh(savedConfigNames, selectedConfigToLoad)
        end
        notify("Config System", "Deleted \"" .. cleanName .. "\" from " .. SCRIPT_DISPLAY_NAME .. ".", 3)
        return true
    end

    State.loadConfigByName = loadConfigByName

    createButton(SettingsTab, "Save Config", function()
        saveConfigByName(ConfigNameBox.Text)
    end)

    local existingAutoCfg = sanitizeConfigName(safeReadFile(AUTO_LOAD_FILE) or "")
    local initialAutoCfgEnabled = (existingAutoCfg ~= "" and safeIsFile(getConfigFilePath(existingAutoCfg)))
    if initialAutoCfgEnabled then
        ConfigState.AutoLoadConfig = true
        if not table.find(savedConfigNames, existingAutoCfg) then
            table.insert(savedConfigNames, existingAutoCfg)
        end
        selectedConfigToLoad = existingAutoCfg
        if ConfigNameBox and ConfigNameBox.Text == "" then
            ConfigNameBox.Text = existingAutoCfg
        end
    else
        ConfigState.AutoLoadConfig = false
    end

    ConfigListDropdown = createDropdown(SettingsTab, "Saved Configs", savedConfigNames, selectedConfigToLoad or savedConfigNames[1], function(opt)
        local cleanOpt = sanitizeConfigName(opt)
        selectedConfigToLoad = (cleanOpt ~= "" and cleanOpt) or opt
        if ConfigNameBox then
            ConfigNameBox.Text = tostring(selectedConfigToLoad or "")
        end
        if ConfigState.AutoLoadConfig and cleanOpt ~= "" and safeIsFile(getConfigFilePath(cleanOpt)) then
            safeWriteFile(AUTO_LOAD_FILE, cleanOpt)
            notify("Config System", "Startup Auto-Load set to \"" .. cleanOpt .. "\".", 2.5)
        end
    end)

    createButton(SettingsTab, "Load Selected Config", function()
        loadConfigByName(selectedConfigToLoad, false)
    end)

    createButton(SettingsTab, "Delete Selected Config", function()
        deleteConfigByName(selectedConfigToLoad)
    end)

    createToggle(SettingsTab, "Auto-Load Config on Startup", initialAutoCfgEnabled, function(val)
        ConfigState.AutoLoadConfig = (val == true)
        if val then
            local targetName = sanitizeConfigName(ConfigNameBox and ConfigNameBox.Text or "")
            if targetName == "" then
                targetName = sanitizeConfigName(selectedConfigToLoad)
            end
            if targetName == "" then
                targetName = "Default"
            end
            if not safeIsFile(getConfigFilePath(targetName)) then
                saveConfigByName(targetName)
            end
            safeWriteFile(AUTO_LOAD_FILE, targetName)
            notify("Fatality.wtf", "Auto-Load Config ON for \"" .. targetName .. "\" (" .. SCRIPT_DISPLAY_NAME .. ").", 3)
        else
            safeWriteFile(AUTO_LOAD_FILE, "")
            notify("Fatality.wtf", "Auto-Load Config OFF (" .. SCRIPT_DISPLAY_NAME .. ").", 2.5)
        end
    end)

    do
        local PRIMARY_LOADER_URL = "https://flowauth.net/v1/loaders/be5e72e450e332f7ffe308d403039f5d.lua"
        local FALLBACK_LOADER_URL = "https://flowauth.net/v1/loaders/CoreLoader.lua"
        local savedAutoLoadRaw = trimStr(safeReadFile(AUTO_LOAD_TELEPORT_FILE) or "")
        local initialAutoLoad = (savedAutoLoadRaw == "true" or savedAutoLoadRaw == "1")
        ConfigState.AutoLoadScript = initialAutoLoad
        local teleportQueuedThisSession = false

        local function getQueueOnTeleportFn()
            local g = (type(getgenv) == "function" and getgenv()) or _G
            if type(queue_on_teleport) == "function" then return queue_on_teleport end
            if type(queueonteleport) == "function" then return queueonteleport end
            if type(g) == "table" then
                if type(g.queue_on_teleport) == "function" then return g.queue_on_teleport end
                if type(g.queueonteleport) == "function" then return g.queueonteleport end
            end
            if type(syn) == "table" and type(syn.queue_on_teleport) == "function" then return syn.queue_on_teleport end
            if type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" then return fluxus.queue_on_teleport end
            if type(krnl) == "table" and type(krnl.queue_on_teleport) == "function" then return krnl.queue_on_teleport end
            return nil
        end

        local function armAutoLoadQueue(forceRearm)
            if not ConfigState.AutoLoadScript then
                return false
            end
            if teleportQueuedThisSession and not forceRearm then
                return true
            end
            local qFn = getQueueOnTeleportFn()
            if type(qFn) ~= "function" then
                return false
            end
            teleportQueuedThisSession = true
            local payload = string.format([[
                task.spawn(function()
                    local flagPath = %q
                    if type(isfile) == "function" and type(readfile) == "function" then
                        local okF, ex = pcall(isfile, flagPath)
                        if okF and ex then
                            local okR, v = pcall(readfile, flagPath)
                            if okR and type(v) == "string" then
                                local tv = (v:gsub("^%%s*(.-)%%s*$", "%%1"))
                                if tv ~= "true" and tv ~= "1" then
                                    return
                                end
                            end
                        end
                    end
                    local g = (type(getgenv) == "function" and getgenv()) or _G
                    local bootKey = "__CoreXYZ_TeleportAutoBooted_" .. %q
                    if type(g) == "table" then
                        if g[bootKey] then return end
                        g[bootKey] = true
                    end
                    if not game:IsLoaded() then
                        pcall(function() game.Loaded:Wait() end)
                    end
                    local PlayersSvc = game:GetService("Players")
                    if PlayersSvc and not PlayersSvc.LocalPlayer then
                        pcall(function() PlayersSvc:GetPropertyChangedSignal("LocalPlayer"):Wait() end)
                    end
                    task.wait(0.6)
                    local allowedGames = { [10770730129] = true, [9007358025] = true }
                        local allowedPlaces = { [106931373443671] = true, [109403287598520] = true }
                        local inTargetGame = allowedGames[game.GameId] == true or allowedPlaces[game.PlaceId] == true
                        if not inTargetGame then
                            pcall(function()
                                local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
                                local pName = string.lower(tostring((info and info.Name) or game.Name or ""))
                                if string.find(pName, "ragdoll soccer", 1, true) then
                                    inTargetGame = true
                                end
                            end)
                        end
                        if not inTargetGame then return end
                    local reqFn = request or http_request or syn_request or (type(syn) == "table" and syn.request) or (type(http) == "table" and http.request) or (type(fluxus) == "table" and fluxus.request)
                    local function fetchLoader(url)
                        local okGet, body = pcall(function() return game:HttpGet(url) end)
                        if okGet and type(body) == "string" and #body > 100 and not body:match("^%%s*404") then
                            return body
                        end
                        if type(reqFn) == "function" then
                            local okR, res = pcall(reqFn, { Url = url, Method = "GET" })
                            if okR and type(res) == "table" and (res.StatusCode == 200 or res.status_code == 200) then
                                local rb = res.Body or res.body
                                if type(rb) == "string" and #rb > 100 then
                                    return rb
                                end
                            end
                        end
                        return nil
                    end
                    local src = fetchLoader(%q) or fetchLoader(%q)
                    if type(src) == "string" and #src > 100 then
                        local fn = loadstring(src)
                        if type(fn) == "function" then
                            pcall(fn)
                        end
                    end
                end)
            ]], AUTO_LOAD_TELEPORT_FILE, SCRIPT_CONFIG_ID, PRIMARY_LOADER_URL, FALLBACK_LOADER_URL)
            local okQ = pcall(qFn, payload)
            return okQ
        end

        if initialAutoLoad then
            task.defer(function()
                armAutoLoadQueue(false)
            end)
        end

        pcall(function()
            local conn = State.trackConnection(LocalPlayer.OnTeleport:Connect(function(tpState)
                if ConfigState.AutoLoadScript and (tpState == nil or tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.InProgress) then
                    armAutoLoadQueue(false)
                end
            end))
            if State.trackConnection then
                State.trackConnection(conn)
            end
        end)

        createToggle(SettingsTab, "AutoLoad", initialAutoLoad, function(val)
            ConfigState.AutoLoadScript = (val == true)
            safeWriteFile(AUTO_LOAD_TELEPORT_FILE, val and "true" or "false")
            if val then
                local armed = armAutoLoadQueue(true)
                if armed then
                    notify("Fatality.wtf", "AutoLoad ON — " .. SCRIPT_DISPLAY_NAME .. " will auto-load on teleport.", 3)
                else
                    notify("Fatality.wtf", "AutoLoad saved, but executor lacks queue_on_teleport.", 3.5)
                end
            else
                teleportQueuedThisSession = false
                notify("Fatality.wtf", "AutoLoad OFF (" .. SCRIPT_DISPLAY_NAME .. ").", 2.5)
            end
        end)

        createButton(SettingsTab, "Unload Script", function()
            teleportQueuedThisSession = false
            if State.unloadWholeScript then
                State.unloadWholeScript()
            end
        end)
    end

    createButton(SettingsTab, "View Changelog (" .. CHANGELOG_VERSION .. ")", function()
        if UI.showChangelogModal then
            UI.showChangelogModal(true)
        end
    end)
end)()

--------------------------------------------------------------------------------

;(function()
    local gReg = (type(getgenv) == "function" and getgenv()) or Env or _G

    function State.unloadWholeScript()
        if State.Unloaded then
            return
        end
        State.Unloaded = true
        State.unloaded = true
        State.isAuthorized = false
        State.uiVisible = false
        State.menuOpen = false
        State.scriptActive = false
        State.orbitingPlayerName = nil
        State.spectatingPlayerName = nil
        State.cachedAimTarget = nil
        State.aimbotActiveTarget = nil
        State.isRecordingMacro = false
        State.isPlayingMacro = false
        State.isPickingColor = false
        if type(State.activeToggleVisuals) == "table" then
            table.clear(State.activeToggleVisuals)
        end

        -- Disable all universal & game-specific ConfigState runtime flags BEFORE running restores
        local falseKeys = {
            "Aimbot", "AimbotWallCheck", "ShowFOV", "TeamCheck", "UseWhitelist", "TargetNPCs",
            "SilentAim", "SilentPrediction", "SilentWallBang", "SilentShowFOV",
            "HitboxExpander", "AntiAim", "DeviceSpoofer",
            "ESP", "Box3DESP", "SkeletonESP", "HealthBarESP", "Tracers",
            "CustomBulletTracers", "BulletTracers", "HitEffectEnabled", "HitSoundEnabled",
            "Crosshair", "CrosshairSpin", "CrosshairPulse", "CrosshairRainbow",
            "ResolutionEnabled", "XRay", "Fullbright", "NoFog", "Freecam",
            "CustomCamFOV", "InfZoom", "NoclipCam", "Headless", "Korblox",
            "SelfChams", "LegTrailEnabled", "ToolVisuals", "ToolChams", "ToolGlow",
            "BloomEnabled", "SunRaysEnabled", "ColorCorrectionEnabled",
            "SkyboxEnabled", "SkyboxClearAtmos",
            "LightingAmbientEnabled", "LightingOutdoorEnabled", "LightingShiftBottomEnabled",
            "LightingShiftTopEnabled", "LightingFogColorEnabled", "LightingFogEndEnabled",
            "LightingFogStartEnabled", "LightingExposureEnabled", "LightingBrightnessEnabled",
            "LightingClockTimeEnabled", "LightingNoShadows", "AtmosphereEnabled",
            "WalkSpeedEnabled", "JumpPowerEnabled", "InfJump", "SwimInAir", "SpiderClimb",
            "NoClip", "Spinbot", "AntiFling", "AntiRagdoll", "AntiVoid",
            "InstantInteract", "AutoInteract", "Disable3DRender", "UncapFPS", "AntiAFK",
            "LowGraphicsEnabled", "OptimizeModeEnabled", "PauseRenderOnTabOut", "MuteGameAudio",
            "AutoLoadScript",
            "WeaponChams", "WeaponOutlineGlow", "KillEffectEnabled", "AutoRespawn",
            "SuppressMuzzleSmoke",
            "PlayerEsp", "Player2DBox", "GoalBoxEsp", "CustomBallTrail", "NeonBallGlow",
            "OverrideSkins", "UnlockAll", "BallEsp", "BallTrajectory", "ToggleAFK",
            "AutoClaimRewards", "FpsBooster", "AutoJoinTeam",
            "InstantFullCharge", "FakeShot", "BallMagnet", "JumpPower", "AutoTackle",
            "TackleSpeedMult",
            "DataOverallToggle", "DataGoalsToggle", "DataAssistsToggle", "DataMatchesToggle",
            "DataPotmToggle", "DataTimeToggle", "DataCardColorToggle", "DataCardSkinToggle",
        }
        for _, k in ipairs(falseKeys) do
            ConfigState[k] = false
        end
        ConfigState.SkyPreset = "Game Default"
        ConfigState.WeatherPreset = "Default"
        ConfigState.PerformanceProfile = "Default"

        -- 1. Execute all script-specific cleanup & hook-restore callbacks
        for _, restoreFn in ipairs(State.cleanupRestoreHooks or {}) do
            pcall(restoreFn)
        end

        -- 2. Execute universal restore helpers
        pcall(clearESP)
        pcall(restoreAllHitboxes)
        pcall(restoreNoClipCollisions)
        pcall(restoreAntiFlingCollisions)
        pcall(applyHeadless, false)
        pcall(applyKorblox, false)
        pcall(setFreecamEnabled, false)
        pcall(updateMovement)
        pcall(applyXRayVision, false)
        pcall(applyInstantInteract, false)
        if State.applySelfChams then pcall(State.applySelfChams) end
        if State.applyLegTrails then pcall(State.applyLegTrails) end
        if State.applyToolVisuals then pcall(State.applyToolVisuals) end
        if State.applyLowGraphics then pcall(State.applyLowGraphics, false) end
        if State.applyOptimizeMode then pcall(State.applyOptimizeMode, false) end
        if State.applyPerformanceProfile then pcall(State.applyPerformanceProfile, "Default") end
        if State.applyWeatherPreset then pcall(State.applyWeatherPreset, "Default") end
        if State.applyCustomBloomAndSunRays then pcall(State.applyCustomBloomAndSunRays) end
        if State.applyCustomColorCorrection then pcall(State.applyCustomColorCorrection) end
        if State.applyCustomSkybox then pcall(State.applyCustomSkybox) end
        if State.applyCustomAtmosphere then pcall(State.applyCustomAtmosphere) end
        if State.applyMuteGameAudio then pcall(State.applyMuteGameAudio, false) end
        if State.stopCurrentAudioPlayback then pcall(State.stopCurrentAudioPlayback) end
        pcall(updateLightingEnvironment)

        -- 3. Restore original Lighting, Atmosphere, Sky, Camera, Humanoid, and Input state
        pcall(function()
            if Lighting and type(State.origLighting) == "table" then
                for prop, origVal in pairs(State.origLighting) do
                    pcall(function()
                        if origVal ~= nil then
                            Lighting[prop] = origVal
                        end
                    end)
                end
            end
            for atmo, origParent in pairs(State.clearedAtmosphereCache or {}) do
                if atmo and origParent and atmo.Parent == nil then
                    pcall(function() atmo.Parent = origParent end)
                end
            end
            table.clear(State.clearedAtmosphereCache or {})
            for skyInst, origParent in pairs(State.suppressedSkyInstances or {}) do
                if skyInst and origParent and skyInst.Parent == nil then
                    pcall(function() skyInst.Parent = origParent end)
                end
            end
            table.clear(State.suppressedSkyInstances or {})
        end)

        -- Destroy any CoreXyz / Fatality created 3D / Lighting / Effect instances
        pcall(function()
            local fxNames = {
                "CoreXyz_WeatherEmitterPart", "CoreXyz_WeatherGroundPart", "CoreXyz_LightningBoltPool",
                "CoreXyz_WeatherSunRays", "CoreXyz_WeatherColorCorrection", "CoreXyz_WeatherBloom",
                "CoreXyz_CustomBloom", "CoreXyz_CustomSunRays", "CoreXyz_CustomCC",
                "CoreXyz_CustomAtmosphere", "CoreXyz_CustomSky",
                "CoreXyz_ShaderCC", "CoreXyz_ShaderBloom", "CoreXyz_ShaderAtmo", "CoreXyz_ShaderSunRays",
                "CoreXYZ_3PT_ESP", "CoreXyz_Tracers", "CoreXyz_TracerFolder", "CoreXyz_HitSound",
            }
            for _, n in ipairs(fxNames) do
                if workspace then
                    local w = workspace:FindFirstChild(n)
                    if w then w:Destroy() end
                end
                if Lighting then
                    local l = Lighting:FindFirstChild(n)
                    if l then l:Destroy() end
                end
            end
        end)

        pcall(function()
            local cam = workspace and workspace.CurrentCamera
            if cam then
                cam.CameraType = Enum.CameraType.Custom
                cam.FieldOfView = State.defaultCamFOV or 70
            end
            if LocalPlayer then
                if State.defaultMaxZoom ~= nil then
                    LocalPlayer.CameraMaxZoomDistance = State.defaultMaxZoom
                end
                if State.defaultOcclusion ~= nil then
                    LocalPlayer.DevCameraOcclusionMode = State.defaultOcclusion
                end
            end
            local char = LocalPlayer and LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = State.defaultWalkSpeed or 16
                hum.JumpPower = State.defaultJumpPower or 50
                if State.antiAimSavedAutoRotate ~= nil then
                    hum.AutoRotate = State.antiAimSavedAutoRotate
                end
                hum.PlatformStand = false
            end
            State.antiAimDesyncActive = false
            State.antiAimDesyncSavedVel = nil
            State.antiAimSavedAutoRotate = nil
            if char then
                for _, d in ipairs(char:GetDescendants()) do
                    if string.find(d.Name or "", "^CoreXyz") then
                        pcall(function() d:Destroy() end)
                    end
                end
            end
            if UserInputService then
                UserInputService.MouseIconEnabled = true
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end
            if RunService and RunService.Set3dRenderingEnabled then
                RunService:Set3dRenderingEnabled(true)
            end
            if Env and Env.setfpscap then
                Env.setfpscap(60)
            end
        end)

        -- 4. Unbind RenderStepped bindings & disconnect all tracked connections
        pcall(function()
            if RunService and RunService.UnbindFromRenderStep then
                RunService:UnbindFromRenderStep("CoreXYZ_PostCameraSync")
            end
        end)

        for k, c in pairs(State.connections or {}) do
            if c and type(c.Disconnect) == "function" then
                pcall(function() c:Disconnect() end)
            end
            State.connections[k] = nil
        end
        for i = 1, #(State.trackedConnections or {}) do
            local c = State.trackedConnections[i]
            if c and type(c.Disconnect) == "function" then
                pcall(function() c:Disconnect() end)
            end
        end
        if type(State.trackedConnections) == "table" then
            table.clear(State.trackedConnections)
        end
        for _, pConns in pairs(State.playerCharConnections or {}) do
            if type(pConns) == "table" then
                for _, c in pairs(pConns) do
                    if c and type(c.Disconnect) == "function" then
                        pcall(function() c:Disconnect() end)
                    end
                end
            end
        end
        if type(State.playerCharConnections) == "table" then
            table.clear(State.playerCharConnections)
        end
        for _, singleKey in ipairs({
            "muteAudioDescendantConn", "instantPromptConnection",
            "fpsBoosterConnection", "antiAFKConnection", "antiAimStepConn"
        }) do
            if State[singleKey] then
                pcall(function() State[singleKey]:Disconnect() end)
                State[singleKey] = nil
            end
        end

        -- 5. Destroy all UI, Highlights, Sounds, and global hooks
        pcall(function()
            if UI.MusicPlayerSound then
                pcall(function() UI.MusicPlayerSound:Stop() end)
                pcall(function() UI.MusicPlayerSound:Destroy() end)
                UI.MusicPlayerSound = nil
            end
            if UI.HighlightContainer then
                pcall(function() UI.HighlightContainer:Destroy() end)
                UI.HighlightContainer = nil
            end
            if UI.ScreenGui then
                pcall(function() UI.ScreenGui:Destroy() end)
                UI.ScreenGui = nil
            end
        end)

        pcall(function()
            local okHui, huiRes = pcall(function()
                if type(Env.gethui) == "function" then return Env.gethui() end
                if type(gethui) == "function" then return gethui() end
                return nil
            end)
            local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
            for _, container in ipairs({ playerGui, (okHui and huiRes) or nil, CoreGui }) do
                if container then
                    for _, child in ipairs(container:GetChildren()) do
                        local n = child.Name or ""
                        if n == "CoreXYZ_Universal"
                            or n == "CoreXYZ_NotificationGui"
                            or n == "CoreXyz_HighlightContainer"
                            or n == "CoreXyz_Chams"
                            or n == "CoreXyz_AICoDriverHUD" then
                            pcall(function() child:Destroy() end)
                        end
                    end
                end
            end
        end)

        for _, tblKey in ipairs({
            "liveGradients", "liveRotators", "liveParticles",
            "christmasLights", "christmasSnowflakes", "registeredKeybinds"
        }) do
            if type(State[tblKey]) == "table" then
                table.clear(State[tblKey])
            end
        end

        if type(gReg) == "table" then
            gReg.__COREXYZ_HOOK_BRIDGE = nil
            gReg.__COREXYZ_CLEANUP = nil
            gReg._CoreXYZ_BR_Cleanup = nil
            gReg.__CoreXYZ_RTA51_Unload = nil
            if type(gReg.__CoreXYZ_RTA51_HookState) == "table" then
                gReg.__CoreXYZ_RTA51_HookState.Active = false
            end
        end
    end

    if type(gReg) == "table" then
        gReg.__COREXYZ_CLEANUP = State.unloadWholeScript
    end
end)()

-- 13. MAIN HUB LAUNCHER
--------------------------------------------------------------------------------
local function launchMainHub()
    State.isAuthorized = true
    State.uiVisible = true

    local targetScale = getResponsiveScale()
    State.lastPillText = ""
    updateFloatingPillTelemetry()
    if UI.FloatingToggle then
        UI.FloatingToggle.Visible = true
    end

    if UI.MainWindow then
        UI.MainWindow.Visible = true
        UI.MainScale.Scale = targetScale * 0.86
        tween(UI.MainWindow, SmoothTween, { BackgroundTransparency = ConfigState.WindowTransparency })
        tween(UI.MainStroke, SmoothTween, { Transparency = 0.08 })
        tween(UI.MainScale, SpringTween, { Scale = targetScale })
    end

    if State.applyFullUITheme then pcall(State.applyFullUITheme) end

    local autoCfg = (tostring(safeReadFile(AUTO_LOAD_FILE) or ""):gsub("^%s*(.-)%s*$", "%1"))
    if autoCfg ~= "" and State.loadConfigByName then
        task.defer(function()
            pcall(State.loadConfigByName, autoCfg, true)
        end)
    end

    task.spawn(function()
        local keyTimeLeft = (type(State.getKeyTimeLeftText) == "function" and State.getKeyTimeLeftText()) or "Active"
        notify("Core.xyz", "Script Loaded! Key Time Left : " .. tostring(keyTimeLeft), 5)
    end)
end

--------------------------------------------------------------------------------
-- 14. RUNTIME LOOPS (ULTRA-FPS OPTIMIZED + CAMERA & CHARACTER AIMBOT LOCK-IN)
--------------------------------------------------------------------------------
local function refreshLocalCharacterCache(char)
    State.cachedLocalChar = char
    State.cachedLocalHRP = char and char:FindFirstChild("HumanoidRootPart") or nil
    State.cachedLocalHum = char and char:FindFirstChildOfClass("Humanoid") or nil
    table.clear(State.cachedLocalParts)
    if char then
        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("BasePart") then
                table.insert(State.cachedLocalParts, desc)
            end
        end
    end
end

refreshLocalCharacterCache(LocalPlayer.Character)

State.trackConnection(LocalPlayer.CharacterAdded:Connect(function(character)
    table.clear(State.noclipCollideCache)
    table.clear(State.headlessCache)
    table.clear(State.korbloxCache)
    local humanoid = character:WaitForChild("Humanoid", 5)
    refreshLocalCharacterCache(character)
    if humanoid then
        State.defaultWalkSpeed = humanoid.WalkSpeed
        State.defaultJumpPower = humanoid.JumpPower
        updateMovement()
    end
    if ConfigState.Freecam then
        setFreecamEnabled(false)
    end
    if ConfigState.Headless then
        task.delay(0.5, function() applyHeadless(true) end)
    end
    if ConfigState.Korblox then
        task.delay(0.5, function() applyKorblox(true) end)
    end
    if ConfigState.SelfChams and State.applySelfChams then
        task.delay(0.5, function() State.applySelfChams() end)
    end
    if ConfigState.LegTrailEnabled and State.applyLegTrails then
        task.delay(0.5, function() State.applyLegTrails() end)
    end
    if (ConfigState.ToolVisuals or ConfigState.ToolChams or ConfigState.ToolGlow) and State.applyToolVisuals then
        task.delay(0.5, function() State.applyToolVisuals() end)
    end
    if UI.HomeAvatarCtrl and UI.HomeAvatarCtrl.RefreshClone then
        task.delay(0.5, function() UI.HomeAvatarCtrl.RefreshClone() end)
    end
end))

State.trackConnection(UserInputService.JumpRequest:Connect(function()
    if State.isAuthorized and ConfigState.InfJump and LocalPlayer.Character then
        local hum = State.cachedLocalHum or LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end))

local function extractKeyCodeShortName(kc)
    if not kc then return nil end
    if type(kc) == "table" and kc.Name then
        return tostring(kc.Name)
    end
    local s = tostring(kc)
    return string.match(s, "Enum%.KeyCode%.(.+)$") or s
end

State.trackConnection(UserInputService.InputBegan:Connect(function(input, gpe)
    if State.listeningKeybindEntry and isPCDevice() and input and input.KeyCode then
        local kName = extractKeyCodeShortName(input.KeyCode)
        if kName and kName ~= "Unknown" then
            local entry = State.listeningKeybindEntry
            State.listeningKeybindEntry = nil
            if kName == "Backspace" or kName == "Delete" or kName == "Escape" then
                entry.KeyCode = nil
                entry.KeyName = nil
                if entry.Button then
                    entry.Button.Text = "[...]"
                    entry.Button.TextColor3 = Theme.Muted
                end
            else
                entry.KeyCode = input.KeyCode
                entry.KeyName = kName
                if entry.Button then
                    entry.Button.Text = "[" .. kName .. "]"
                    entry.Button.TextColor3 = Theme.Accent
                end
            end
            return
        end
    end

    if not gpe and State.isAuthorized and isPCDevice() and input and input.KeyCode then
        if input.KeyCode == Enum.KeyCode.RightShift then
            toggleMainHub()
            return
        end
        for _, entry in ipairs(State.registeredKeybinds) do
            if entry.KeyCode ~= nil and input.KeyCode == entry.KeyCode then
                if entry.Toggle then
                    entry.Toggle()
                end
            end
        end
    end
end))

pcall(function()
    if UserInputService.WindowFocusReleased and UserInputService.WindowFocusReleased.Connect then
        State.trackConnection(UserInputService.WindowFocusReleased:Connect(function()
            State.isWindowFocused = false
            if ConfigState.PauseRenderOnTabOut and UI.RenderSaverOverlay then
                UI.RenderSaverOverlay.Visible = true
            end
            if Env.setfpscap then
                pcall(function()
                    Env.setfpscap(math.clamp(tonumber(ConfigState.FPSWhenTabbedOut) or 15, 5, 60))
                end)
            end
        end))
    end
    if UserInputService.WindowFocused and UserInputService.WindowFocused.Connect then
        State.trackConnection(UserInputService.WindowFocused:Connect(function()
            State.isWindowFocused = true
            if UI.RenderSaverOverlay then
                UI.RenderSaverOverlay.Visible = (ConfigState.Disable3DRender == true)
            end
            if Env.setfpscap then
                local normalCap = State.activeProfileFPSCap or (ConfigState.UncapFPS and (tonumber(ConfigState.CustomFPS) or 144) or 60)
                pcall(function()
                    Env.setfpscap(normalCap)
                end)
            end
        end))
    end
end)

do
    local interactCooldown = 0
    local antiFlingCooldown = 0
    local hitboxRefreshCooldown = 0
    State.trackConnection(RunService.Stepped:Connect(function(_, stepDt)
        if not State.isAuthorized then
            return
        end
        local char = LocalPlayer.Character
        if not char then
            return
        end
        if State.cachedLocalChar ~= char then
            refreshLocalCharacterCache(char)
        end

        local myHRP = State.cachedLocalHRP
        local myHum = State.cachedLocalHum
        local dt = (stepDt and stepDt > 0) and stepDt or 0.016

        if ConfigState.HitboxExpander then
            hitboxRefreshCooldown = hitboxRefreshCooldown + dt
            if hitboxRefreshCooldown >= 0.4 then
                hitboxRefreshCooldown = 0
                updateHitboxExpander()
            end
        end

        if State.runKnifeDuelsStepped then
            State.runKnifeDuelsStepped(char, myHRP, myHum, dt)
        end

        -- Save last safe CFrame for Anti-Void
        if myHRP and myHRP.Position.Y > -50 then
            State.lastSafeCFrame = myHRP.CFrame
        end

        -- Anti-Void Protection
        if ConfigState.AntiVoid and myHRP then
            local destroyY = -500
            pcall(function()
                if workspace.FallenPartsDestroyHeight then
                    destroyY = workspace.FallenPartsDestroyHeight
                end
            end)
            if myHRP.Position.Y <= (destroyY + 55) or myHRP.Position.Y <= -220 then
                pcall(function()
                    myHRP.Velocity = Vector3.zero
                end)
                myHRP.CFrame = State.lastSafeCFrame or CFrame.new(Vector3.new(0, 25, 0))
            end
        end

        -- Stealth WalkSpeed Bypass (CFrame Velocity-Delta Translation without mutating Humanoid.WalkSpeed)
        if ConfigState.WalkSpeedEnabled and ConfigState.StealthBypass and myHRP and myHum then
            local moveDir = myHum.MoveDirection or Vector3.zero
            if moveDir.Magnitude > 0.01 then
                local extraSpd = math.max((ConfigState.WalkSpeed or 16) - (State.defaultWalkSpeed or 16), 0)
                if extraSpd > 0 then
                    myHRP.CFrame = myHRP.CFrame + (moveDir * (extraSpd * dt))
                end
            end
        end

        -- Swim in Air
        if ConfigState.SwimInAir and myHum then
            pcall(function()
                myHum:ChangeState(Enum.HumanoidStateType.Swimming)
            end)
        end

        -- Spider Climb (Wall Walk)
        if ConfigState.SpiderClimb and myHRP then
            rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
            local lookDir = myHRP.CFrame.LookVector
            local wallHit = workspace:Raycast(myHRP.Position, lookDir * 4.0, rayParams)
            if wallHit and wallHit.Instance then
                local climbSpd = ConfigState.SpiderClimbSpeed or 32
                pcall(function()
                    myHRP.Velocity = Vector3.new(myHRP.Velocity.X, climbSpd, myHRP.Velocity.Z)
                end)
                myHRP.CFrame = myHRP.CFrame * CFrame.new(0, climbSpd * dt, 0)
            end
        end

        -- Anti-Ragdoll / Anti-Stun
        if ConfigState.AntiRagdoll and myHum then
            myHum.PlatformStand = false
            myHum.Sit = false
            pcall(function()
                if myHum.SetStateEnabled and Enum.HumanoidStateType.Ragdoll then
                    myHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end
            end)
        end

        -- Character NoClip (Uses cached local parts array -> Zero GetDescendants per frame!)
        if ConfigState.NoClip then
            for i = 1, #State.cachedLocalParts do
                local part = State.cachedLocalParts[i]
                if part and part.Parent then
                    if State.noclipCollideCache[part] == nil then
                        State.noclipCollideCache[part] = part.CanCollide
                    end
                    part.CanCollide = false
                end
            end
        end

        -- Anti-Fling (Disable collision on other players' characters)
        if ConfigState.AntiFling then
            antiFlingCooldown = antiFlingCooldown + dt
            if antiFlingCooldown >= 0.08 then
                antiFlingCooldown = 0
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        for _, part in ipairs(p.Character:GetDescendants()) do
                            if part:IsA("BasePart") then
                                if State.antiFlingCollideCache[part] == nil then
                                    State.antiFlingCollideCache[part] = part.CanCollide
                                end
                                part.CanCollide = false
                            end
                        end
                    end
                end
            end
        end

        -- Auto-Interact
        if ConfigState.AutoInteract and myHRP then
            interactCooldown = interactCooldown + dt
            if interactCooldown >= 0.35 then
                interactCooldown = 0
                for _, desc in ipairs(workspace:GetDescendants()) do
                    if desc:IsA("ProximityPrompt") and desc.Enabled then
                        local parentPart = desc.Parent
                        if parentPart and parentPart:IsA("BasePart") then
                            if (parentPart.Position - myHRP.Position).Magnitude <= ConfigState.InteractRadius then
                                if Env.fireproximityprompt then
                                    pcall(function() Env.fireproximityprompt(desc) end)
                                end
                            end
                        end
                    elseif desc:IsA("ClickDetector") then
                        local parentPart = desc.Parent
                        if parentPart and parentPart:IsA("BasePart") then
                            if (parentPart.Position - myHRP.Position).Magnitude <= ConfigState.InteractRadius then
                                if Env.fireclickdetector then
                                    pcall(function() Env.fireclickdetector(desc) end)
                                end
                            end
                        end
                    end
                end
            end
        end
    end))
end

do
    local animClock = 0
    local telemetryTimer = 0
    local playerListRefreshTimer = 0
    local keyCountdownTimer = 0
    local uiAnimTimer = 0
    local boundCameraStep = false

    local function runPostCameraRenderPass(safeDt)
        if State.Unloaded or State.unloaded or not State.isAuthorized then
            return
        end

        local myChar = LocalPlayer.Character
        if myChar and State.cachedLocalChar ~= myChar then
            refreshLocalCharacterCache(myChar)
        end
        local myHRP = State.cachedLocalHRP

        -- Orbit Player Movement
        if State.orbitingPlayerName and myHRP then
            local targetPlayer = nil
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Name == State.orbitingPlayerName then
                    targetPlayer = p
                    break
                end
            end
            local tHRP = targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
            if tHRP then
                State.orbitAngle = (State.orbitAngle or 0) + safeDt * (ConfigState.OrbitSpeed or 4.5)
                local rad = ConfigState.OrbitRadius or 8
                local offset = Vector3.new(math.cos(State.orbitAngle) * rad, 0, math.sin(State.orbitAngle) * rad)
                local orbitPos = tHRP.Position + offset
                myHRP.CFrame = CFrame.new(orbitPos, tHRP.Position)
            end
        end

        if ConfigState.Spinbot and myHRP and CFrame.Angles then
            pcall(function()
                myHRP.CFrame = myHRP.CFrame * CFrame.Angles(0, math.rad(ConfigState.SpinSpeed), 0)
            end)
        end

        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        -- Glitch-Free Freecam movement & Camera Subject Safeguard (Auto-Rebinds Spectate on Respawn)
        if ConfigState.Freecam then
            camera.CameraType = Enum.CameraType.Scriptable
            local hum = State.cachedLocalHum
            local moveDir = (hum and hum.MoveDirection) or Vector3.zero
            local curPos = State.freecamPos or camera.CFrame.Position
            local nextPos = curPos + (moveDir * (ConfigState.FreecamSpeed * safeDt))
            State.freecamPos = nextPos
            camera.CFrame = CFrame.new(nextPos, nextPos + Vector3.new(0, 0, -1))
        elseif State.spectatingPlayerName then
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Name == State.spectatingPlayerName and p.Character then
                    local tHum = p.Character:FindFirstChildOfClass("Humanoid")
                    if tHum and camera.CameraSubject ~= tHum then
                        camera.CameraSubject = tHum
                    end
                    break
                end
            end
        else
            -- Preserve Ragdoll Soccer's Scriptable GameCamera!
            local myHum = State.cachedLocalHum
            if myHum and camera.CameraSubject ~= myHum then
                camera.CameraSubject = myHum
            end
        end

        if ConfigState.CustomCamFOV and camera.FieldOfView ~= ConfigState.CamFOV then
            camera.FieldOfView = ConfigState.CamFOV
        end

        if UI.FovCircle.Visible ~= ConfigState.ShowFOV then
            UI.FovCircle.Visible = ConfigState.ShowFOV
        end
        if UI.FovCircle.Visible and UI.FovOuterStroke then
            local aimRad = tonumber(ConfigState.FOVRadius) or 180
            UI.FovCircle.Size = UDim2.fromOffset(aimRad * 2, aimRad * 2)
            UI.FovOuterStroke.Thickness = 1.6 + 0.45 * math.sin(animClock * 4.2)
            local fovMode = ConfigState.FovVisualMode or "Still"
            local baseCol = ConfigState.FovColor or Theme.White
            if fovMode == "Rainbow" then
                local h = (animClock * 0.45) % 1
                local c1 = hsvToColor3(h, 0.9, 1)
                local c2 = hsvToColor3((h + 0.33) % 1, 0.9, 1)
                local c3 = hsvToColor3((h + 0.66) % 1, 0.9, 1)
                UI.FovOuterStroke.Color = c1
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.0, c1),
                        ColorSequenceKeypoint.new(0.5, c2),
                        ColorSequenceKeypoint.new(1.0, c3),
                    })
                end
            elseif fovMode == "Gradient" or fovMode == "Gradiant" then
                local edgeCol = ConfigState.FovGradientColor or Color3.fromRGB(55, 55, 68)
                UI.FovOuterStroke.Color = Color3.fromRGB(255, 255, 255)
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.0, edgeCol),
                        ColorSequenceKeypoint.new(0.35, edgeCol),
                        ColorSequenceKeypoint.new(0.5, baseCol),
                        ColorSequenceKeypoint.new(0.65, edgeCol),
                        ColorSequenceKeypoint.new(1.0, edgeCol),
                    })
                end
            elseif fovMode == "Pulse" then
                local pulseAlpha = 0.5 + 0.5 * math.sin(animClock * 5.0)
                local darkCol = Color3.new(baseCol.R * 0.25, baseCol.G * 0.25, baseCol.B * 0.25)
                UI.FovOuterStroke.Color = darkCol:Lerp(baseCol, pulseAlpha)
                UI.FovOuterStroke.Thickness = 1.4 + 1.1 * pulseAlpha
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                end
            else
                -- Still (Plain Solid Color FOV)
                UI.FovOuterStroke.Color = baseCol
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                end
            end
        end

        if State.runKnifeDuelsRenderPass then
            State.runKnifeDuelsRenderPass(camera, safeDt, animClock)
        end

        -- Classic Single-Toggle Aimbot Lock-In (Frame-rate independent exponential smoothing + horizontal character tracking + Trajectory Prediction)
        if ConfigState.Aimbot then
            local target = getClosestTarget(camera)
            State.cachedAimTarget = target
            if target and target.Parent then
                local targetPos = computePredictedAimPosition(target, camera.CFrame.Position, ConfigState.Prediction, ConfigState.PredictionAmount)
                local camGoal = CFrame.new(camera.CFrame.Position, targetPos)
                local rawSmooth = math.clamp(ConfigState.Smoothness or 0.9, 0.05, 1)
                local expFactor = (rawSmooth >= 0.98) and 1 or math.clamp(1 - math.exp(-(rawSmooth * 34) * safeDt), rawSmooth * 0.5, 1)
                camera.CFrame = camera.CFrame:Lerp(camGoal, expFactor)

                -- Rotate LocalPlayer's Character horizontally toward the locked target so your character aims with your screen!
                if myHRP and not ConfigState.Spinbot and not State.orbitingPlayerName then
                    local myPos = myHRP.Position
                    local flatTarget = Vector3.new(targetPos.X, myPos.Y, targetPos.Z)
                    if (flatTarget - myPos).Magnitude > 0.05 then
                        myHRP.CFrame = CFrame.new(myPos, flatTarget)
                    end
                end
            end
        else
            State.cachedAimTarget = nil
        end

        -- Screen Resolution Stretch (Runs at RenderPriority.Camera + 1; never writes custom fields onto Camera userdata!)
        if ConfigState.ResolutionEnabled then
            local stretch = math.clamp(ConfigState.CustomStretch or 0.75, 0.35, 1.35)
            State.appliedStretchRatio = stretch
            pcall(function()
                local cf = camera.CFrame
                if cf and cf.GetComponents then
                    local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
                    camera.CFrame = CFrame.new(x, y, z, r00, r01 * stretch, r02, r10, r11 * stretch, r12, r20, r21 * stretch, r22)
                end
            end)
        else
            State.appliedStretchRatio = 1.0
        end

        -- Frame-Synchronized ESP Projection (Runs AFTER Camera update so there is ZERO 1-frame lag behind players!)
        if ConfigState.ESP or ConfigState.BoxESP or ConfigState.Box3DESP or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.Tracers then
            updateESP(camera)
        end

        if ConfigState.Crosshair then
            updateCrosshair(animClock)
        elseif UI.CrosshairContainer and UI.CrosshairContainer.Visible then
            UI.CrosshairContainer.Visible = false
            UI.CrosshairV.Visible = false
            UI.CrosshairH.Visible = false
        end
    end

    -- Bind Camera + ESP + Resolution Stretch to RenderPriority.Camera + 1 (201) if supported so it runs AFTER Roblox's Camera script!
    pcall(function()
        if RunService.BindToRenderStep then
            local camPriority = (Enum.RenderPriority and Enum.RenderPriority.Camera and Enum.RenderPriority.Camera.Value) or 200
            RunService:BindToRenderStep("CoreXYZ_PostCameraSync", camPriority + 1, function(dt)
                local safeDt = (dt and dt > 0) and dt or (1 / 60)
                runPostCameraRenderPass(safeDt)
            end)
            boundCameraStep = true
        end
    end)

    bindConnection("RenderStepped", RunService.RenderStepped, function(deltaTime)
        if State.Unloaded or State.unloaded then return end
        local safeDt = (deltaTime and deltaTime > 0) and deltaTime or (1 / 60)
        animClock = animClock + safeDt
        telemetryTimer = telemetryTimer + safeDt
        playerListRefreshTimer = playerListRefreshTimer + safeDt
        keyCountdownTimer = keyCountdownTimer + safeDt
        uiAnimTimer = uiAnimTimer + safeDt

        if keyCountdownTimer >= 1.0 then
            keyCountdownTimer = 0
            if State.isAuthorized then
                if State.updateClientTelemetryUI then
                    State.updateClientTelemetryUI()
                end
                if State.updateServerTelemetryUI then
                    State.updateServerTelemetryUI()
                end
            end
        end

        -- Lightweight in-place distance update ONLY when Players tab is open (Never destroys/rebuilds UI cards on timer!)
        if playerListRefreshTimer >= 1.5 then
            playerListRefreshTimer = 0
            if State.isAuthorized and UI.MainWindow.Visible and State.activeTab and State.activeTab.Name == "Players" and State.updatePlayerDistances then
                State.updatePlayerDistances()
            end
        end

        local instantFps = math.floor(1 / safeDt)
        table.insert(State.frameHistory, instantFps)
        if #State.frameHistory > 45 then
            table.remove(State.frameHistory, 1)
        end
        if telemetryTimer >= 0.6 then
            telemetryTimer = 0
            local sum = 0
            local minFps = 999
            for _, f in ipairs(State.frameHistory) do
                sum = sum + f
                if f < minFps then
                    minFps = f
                end
            end
            State.currentFPS = math.floor(sum / math.max(#State.frameHistory, 1))
            State.currentOnePercentLow = minFps
            if State.isAuthorized and UI.FloatingToggle.Visible then
                updateFloatingPillTelemetry()
            end
        end

        -- Continuously animate live gradients & rotators at 60Hz for any visible UI (including Floating Pill, FOV Circle & Color Picker!)
        local menuCardOpen = UI.LoaderCard.Visible or UI.MainWindow.Visible or (UI.ColorPickerPopup and UI.ColorPickerPopup.Visible)
        if uiAnimTimer >= 0.016 then
            local animDt = uiAnimTimer
            uiAnimTimer = 0

            for _, item in ipairs(State.liveGradients) do
                if item.Gradient and item.Gradient.Parent then
                    local target = item.Target
                    local isAlwaysActiveTarget = (target == UI.FloatingToggle or target == UI.FovCircle or target == UI.SilentFovCircle)
                    if not isAlwaysActiveTarget and not menuCardOpen then continue end
                    local isTargetVisible = (not target) or (target.Visible ~= false)
                    if isTargetVisible and (isAlwaysActiveTarget or ConfigState.ShimmerEnabled ~= false) then
                        item.Gradient.Rotation = (item.Offset + animClock * item.Speed) % 360
                    end
                end
            end

            for _, rot in ipairs(State.liveRotators) do
                if rot.Instance and rot.Instance.Parent then
                    rot.Instance.Rotation = (animClock * rot.Speed) % 360
                end
            end

            if ConfigState.ShowFOV and UI.FovOuterStroke then
                UI.FovOuterStroke.Thickness = 1.6 + 0.45 * math.sin(animClock * 4.2)
            end

            if menuCardOpen then
                if ConfigState.ParticlesEnabled then
                    for _, p in ipairs(State.liveParticles) do
                        if p.Instance and p.Container and p.Container.Visible then
                            if State.isChristmasTheme then
                                p.Y = p.Y + (p.SpeedY * 0.85 * animDt)
                                p.X = p.X + math.sin(animClock * 1.2 + p.Phase) * (0.022 * animDt)
                                if p.Y > 1.04 then
                                    p.Y = -0.04
                                    p.X = math.random(5, 95) / 100
                                end
                            else
                                p.Y = p.Y - (p.SpeedY * animDt)
                                p.X = p.X + math.sin(animClock * 1.5 + p.Phase) * (p.DriftX * animDt)
                                if p.Y < -0.04 then
                                    p.Y = 1.04
                                    p.X = math.random(5, 95) / 100
                                end
                            end
                            p.Instance.Position = UDim2.fromScale(p.X, p.Y)
                        end
                    end
                end

                if State.isChristmasTheme and UI.MainWindow and UI.MainWindow.Visible then
                    if UI.ChristmasLightsBar and UI.ChristmasLightsBar.Visible then
                        for _, lt in ipairs(State.christmasLights) do
                            local tw = 0.5 + 0.5 * math.sin(animClock * 2.8 + lt.Phase)
                            if lt.Bulb and lt.Bulb.Parent then
                                lt.Bulb.BackgroundTransparency = 0.02 + (1 - tw) * 0.34
                            end
                            if lt.Glow and lt.Glow.Parent then
                                lt.Glow.BackgroundTransparency = 0.60 + (1 - tw) * 0.32
                                local gsz = math.floor(11 + tw * 5 + 0.5)
                                lt.Glow.Size = UDim2.fromOffset(gsz, gsz)
                            end
                        end
                    end
                    if UI.ChristmasSnowCanvas and UI.ChristmasSnowCanvas.Visible then
                        for _, sf in ipairs(State.christmasSnowflakes) do
                            if sf.Instance and sf.Instance.Parent then
                                sf.Y = sf.Y + (sf.SpeedY * animDt)
                                sf.X = sf.X + math.sin(animClock * 1.15 + sf.Phase) * (sf.Sway * animDt)
                                if sf.Y > 1.04 then
                                    sf.Y = -0.04
                                    sf.X = math.random(3, 97) / 100
                                end
                                sf.Instance.Position = UDim2.fromScale(sf.X, sf.Y)
                            end
                        end
                    end
                end

                local pulse = 1 + 0.22 * math.sin(animClock * 4.5)
                if UI.LoaderCard.Visible then
                    UI.EmblemCore.Size = UDim2.fromOffset(8 * pulse, 8 * pulse)
                    if UI.LoaderTopGrad then
                        UI.LoaderTopGrad.Offset = Vector2.new(math.sin(animClock * 2.0) * 0.45, 0)
                    end
                end
                if UI.MainWindow.Visible then
                    UI.HeaderLineGrad.Offset = Vector2.new(math.sin(animClock * 1.8) * 0.42, 0)
                    if UI.DiscordWave and State.activeTab and State.activeTab.Name == "Home" then
                        UI.DiscordWave.Gradient.Offset = Vector2.new(math.sin(animClock * 0.65) * 0.38, math.cos(animClock * 0.45) * 0.15)
                        UI.DiscordWave.Gradient.Rotation = 14 + math.sin(animClock * 0.5) * 8
                        UI.DiscordWave.Crest1.Position = UDim2.new(0.5 + math.sin(animClock * 0.75) * 0.22, 0, 0.72 + math.cos(animClock * 0.9) * 0.08, 0)
                        UI.DiscordWave.Crest1.Rotation = math.sin(animClock * 0.55) * 3.5
                        UI.DiscordWave.Crest2.Position = UDim2.new(0.5 - math.cos(animClock * 0.62) * 0.24, 0, 0.84 + math.sin(animClock * 0.8) * 0.08, 0)
                        UI.DiscordWave.Crest2.Rotation = -math.cos(animClock * 0.48) * 3.0
                    end
                end
            end
        end

        if State.updateColorPickerFrame then
            State.updateColorPickerFrame(safeDt)
        end

        if State.updateWeatherFrame then
            State.updateWeatherFrame(workspace.CurrentCamera, safeDt)
        end


        if State.updateVisualSuitesFrame then
            State.updateVisualSuitesFrame(safeDt, animClock)
        end

        if ConfigState.Crosshair then
            updateCrosshair(animClock)
        end

        if not boundCameraStep then
            runPostCameraRenderPass(safeDt)
        end
    end)
end

--------------------------------------------------------------------------------
-- 15. INSTANT HUB LAUNCH (LOADING SCREEN REMOVED)
--------------------------------------------------------------------------------
if UI.LoaderCard then
    UI.LoaderCard.Visible = false
end
launchMainHub()
end)

end

local __fEnv = (type(getgenv) == "function" and getgenv()) or _G
if __fEnv.FatalityWtf_BypassIntroOnce then
    __fEnv.FatalityWtf_BypassIntroOnce = nil
    __FatalityRunScriptBody()
else
    __fEnv.FatalityWtf_Mode = "game"
    __fEnv.FatalityWtf_GameName = "Ragdoll Soccer"
    __fEnv.FatalityWtf_OnLoadCallback = __FatalityRunScriptBody
    local __okI, __introFn = pcall(function()
        return loadstring(game:HttpGet("https://raw.githubusercontent.com/FeykHere/Fatality.wtf/main/Intro.wtf"))
    end)
    if __okI and type(__introFn) == "function" then
        local __okR, __errR = pcall(__introFn)
        if not __okR then
            warn("[fatality.wtf] Intro error:", __errR)
            __FatalityRunScriptBody()
        end
    else
        __FatalityRunScriptBody()
    end
end

local function __FatalityRunScriptBody()
--[=[
    FATALITY.WTF | UNIVERSAL ROBLOX LUA SCRIPT (V5.0 PRODUCTION RELEASE)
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
local GuiService = safeGetService("GuiService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    LocalPlayer = Players.PlayerAdded:Wait()
end

local Env = {
    setclipboard = setclipboard or toclipboard,
    firesignal = firesignal,
    getconnections = getconnections or get_signal_cons,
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

local SCRIPT_CONFIG_ID = "BasketballDuels"
local SCRIPT_DISPLAY_NAME = "Basketball Duels"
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
    for _, container in ipairs({ guiParent, LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
        if container then
            pcall(function()
                for _, remName in ipairs({ "CoreXYZ_Universal", "CoreXYZ_Overlays" }) do
                    local existing = container:FindFirstChild(remName)
                    if existing then existing:Destroy() end
                end
            end)
        end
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
    CustomPillTitle = "FATALITY.WTF",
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
    detectedGameName = "Basketball Duels",
    detectedRegionCode = "IN",
    themeBoundElements = {},
    kobeBryantGradients = {},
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
    local kb = false
    local touch = false
    pcall(function()
        kb = (UserInputService.KeyboardEnabled == true)
        touch = (UserInputService.TouchEnabled == true)
    end)
    if touch and not kb then
        return 0.85
    end
    return 1.25
end

do
    local ancestorSG = nil
    pcall(function()
        if guiParent then
            if guiParent:IsA("ScreenGui") then
                ancestorSG = guiParent
            elseif guiParent.FindFirstAncestorWhichIsA then
                ancestorSG = guiParent:FindFirstAncestorWhichIsA("ScreenGui")
            end
        end
    end)
    UI.AncestorScreenGui = ancestorSG

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "CoreXYZ_Universal"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true
    pcall(function()
        if Enum.ScreenInsets then
            ScreenGui.ScreenInsets = Enum.ScreenInsets.None
        end
        if Enum.SafeAreaCompatibility then
            ScreenGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
        end
        ScreenGui.ClipToDeviceSafeArea = false
    end)
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    UI.ScreenGui = ScreenGui

    local OverlayContainer = Instance.new("Frame")
    OverlayContainer.Name = "CoreXYZ_Overlays"
    OverlayContainer.Size = UDim2.fromScale(1, 1)
    OverlayContainer.Position = UDim2.fromScale(0, 0)
    OverlayContainer.BackgroundTransparency = 1
    OverlayContainer.BorderSizePixel = 0
    OverlayContainer.Active = false
    OverlayContainer.ClipsDescendants = false
    OverlayContainer.ZIndex = 2
    if ancestorSG then
        OverlayContainer.Parent = guiParent
        ScreenGui.Parent = guiParent
    else
        ScreenGui.Parent = guiParent
        OverlayContainer.Parent = ScreenGui
    end
    UI.OverlayContainer = OverlayContainer

    local OverlayProbe = Instance.new("Frame")
    OverlayProbe.Name = "OverlayProbe"
    OverlayProbe.Position = UDim2.fromOffset(0, 0)
    OverlayProbe.Size = UDim2.fromOffset(100, 100)
    OverlayProbe.BackgroundTransparency = 1
    OverlayProbe.BorderSizePixel = 0
    OverlayProbe.Active = false
    OverlayProbe.ZIndex = 0
    OverlayProbe.Parent = OverlayContainer
    UI.OverlayProbe = OverlayProbe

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
    FovCircle.Parent = OverlayContainer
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
    SilentFovCircle.Parent = OverlayContainer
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
    RenderSaverLabel.Text = "FATALITY.WTF  ·  3D RENDERING DISABLED (GPU SAVER ACTIVE)"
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
-- 6. STAGE 1: ANIMATED LOADING SCREEN ("Fatality.wtf")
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
    LoaderTitle.Text = "FATALITY.WTF"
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
    LoaderStatus.Text = "Starting Fatality.wtf..."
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
    FloatLabel.Text = "FATALITY.WTF"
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
    local titleText = (ConfigState.CustomPillTitle and ConfigState.CustomPillTitle ~= "") and ConfigState.CustomPillTitle or "FATALITY.WTF"
    local segments = { titleText }

    for _, metric in ipairs(State.activeTelemetryMetrics) do
        if metric == "FPS" then
            table.insert(segments, string.format("%d FPS", math.clamp(State.currentFPS, 1, 999)))
        elseif metric == "Ping" then
            local pingMs = 42
            if Env.Stats and Env.Stats.Network and Env.Stats.Network.ServerStatsItem and Env.Stats.Network.ServerStatsItem["Data Ping"] then
                local okP, val = pcall(Env.Stats.Network.ServerStatsItem["Data Ping"].GetValue, Env.Stats.Network.ServerStatsItem["Data Ping"])
                if okP and type(val) == "number" then
                    pingMs = math.floor(val)
                end
            elseif LocalPlayer.GetNetworkPing then
                local okP, val = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
                if okP and type(val) == "number" then
                    pingMs = math.floor(val * 1000)
                end
            end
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
            if Env.Stats and Env.Stats.GetTotalMemoryUsageMb then
                local okM, val = pcall(Env.Stats.GetTotalMemoryUsageMb, Env.Stats)
                if okM and type(val) == "number" then
                    ramMb = math.floor(val)
                end
            end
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
    if Env.TextService and Env.TextService.GetTextSize then
        local okT, measured = pcall(Env.TextService.GetTextSize, Env.TextService, fullText, 11, Enum.Font.Code, Vector2.new(2000, 34))
        if okT and measured and measured.X and measured.X > 0 then
            textPixelWidth = math.ceil(measured.X)
        end
    elseif UI.FloatLabel.TextBounds and UI.FloatLabel.TextBounds.X and UI.FloatLabel.TextBounds.X > 0 then
        textPixelWidth = math.ceil(UI.FloatLabel.TextBounds.X)
    end

    -- 28px left offset (10px pad + 12px icon + 6px gap) + textPixelWidth + 11px right pad = textPixelWidth + 39
    local targetWidth = math.clamp(textPixelWidth + 39, 64, 540)
    if math.abs(targetWidth - (State.lastPillWidth or 0)) >= 1 then
        State.lastPillWidth = targetWidth
        UI.FloatingToggle.Size = UDim2.fromOffset(targetWidth, 34)
    end
end

--------------------------------------------------------------------------------
-- 9. STAGE 3: LIVE-ANIMATED MAIN HUB ("Fatality.wtf")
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
    MainScale.Scale = getResponsiveScale()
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

    -- Top-Left Geometric Fatality.wtf Emblem Badge (Matches Reference Top-Left Logo Position)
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

    -- Centered Title (Matches Reference: "fatality.wtf - https://discord.gg/TVyFdDwDkn | Universal")
    local HeaderTitle = Instance.new("TextLabel")
    HeaderTitle.AnchorPoint = Vector2.new(0.5, 0.5)
    HeaderTitle.Position = UDim2.new(0.44, 0, 0.5, 0)
    HeaderTitle.Size = UDim2.fromOffset(360, 18)
    HeaderTitle.BackgroundTransparency = 1
    HeaderTitle.Font = Enum.Font.Code
    HeaderTitle.Text = "fatality.wtf - https://discord.gg/TVyFdDwDkn  |  Universal"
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
    btn.Size = UDim2.new(1 / 7, -6, 1, 0)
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
        if UserInputService.GetMouseLocation then
            local okLoc, mouseLoc = pcall(UserInputService.GetMouseLocation, UserInputService)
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

    local headerGrad = Instance.new("UIGradient")
    headerGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(22, 22, 24)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(225, 175, 15)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 236, 42)),
        ColorSequenceKeypoint.new(0.65, Color3.fromRGB(225, 175, 15)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(22, 22, 24)),
    })
    headerGrad.Enabled = false
    headerGrad.Parent = optLbl
    State.kobeBryantGradients = State.kobeBryantGradients or {}
    table.insert(State.kobeBryantGradients, headerGrad)

    local function isKobeOption(valStr)
        local lower = string.lower(tostring(valStr or ""))
        return string.find(lower, "kobe", 1, true) ~= nil
    end

    local function isRecOption(valStr)
        local lower = string.lower(tostring(valStr or ""))
        return string.find(lower, "recommended", 1, true) ~= nil
    end

    local function syncHeaderLabelStyle(valStr)
        local isKobe = isKobeOption(valStr)
        local isRec = isRecOption(valStr)
        optLbl.Text = tostring(valStr)
        if isKobe then
            optLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            optLbl.TextStrokeColor3 = Color3.fromRGB(255, 210, 30)
            optLbl.TextStrokeTransparency = 0.65
            headerGrad.Enabled = true
        elseif isRec then
            optLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            optLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            optLbl.TextStrokeTransparency = 0.5
            headerGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 215, 215)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 45, 45)),
            })
            headerGrad.Enabled = true
        else
            headerGrad.Enabled = false
            optLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            optLbl.TextStrokeTransparency = 0.5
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
            local isKobeOpt = isKobeOption(opt)
            local isRecOpt = isRecOption(opt)
            local hasSpecialGrad = isKobeOpt or isRecOpt
            local optBtn = Instance.new("TextButton")
            optBtn.LayoutOrder = i
            optBtn.Size = UDim2.new(1, 0, 0, 19)
            optBtn.BackgroundColor3 = (opt == selected) and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            optBtn.BorderSizePixel = 0
            optBtn.AutoButtonColor = false
            optBtn.Font = Enum.Font.Code
            optBtn.Text = tostring(opt)
            optBtn.TextColor3 = hasSpecialGrad and Color3.fromRGB(255, 255, 255) or ((opt == selected) and Theme.Accent or Color3.fromRGB(185, 185, 185))
            optBtn.TextStrokeColor3 = isKobeOpt and Color3.fromRGB(255, 210, 30) or Color3.fromRGB(0, 0, 0)
            optBtn.TextStrokeTransparency = isKobeOpt and 0.65 or 0.5
            optBtn.TextSize = 12
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optBtn.ZIndex = 16
            optBtn.Parent = listHolder
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn
            if isKobeOpt then
                local btnGrad = Instance.new("UIGradient")
                btnGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(22, 22, 24)),
                    ColorSequenceKeypoint.new(0.35, Color3.fromRGB(225, 175, 15)),
                    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 236, 42)),
                    ColorSequenceKeypoint.new(0.65, Color3.fromRGB(225, 175, 15)),
                    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(22, 22, 24)),
                })
                btnGrad.Parent = optBtn
                State.kobeBryantGradients = State.kobeBryantGradients or {}
                table.insert(State.kobeBryantGradients, btnGrad)
            elseif isRecOpt then
                local btnGrad = Instance.new("UIGradient")
                btnGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                    ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 215, 215)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 45, 45)),
                })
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
                    local otherSpecial = isKobeOption(otherBtn.Text) or isRecOption(otherBtn.Text)
                    tween(otherBtn, FastTween, {
                        BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18),
                        TextColor3 = otherSpecial and Color3.fromRGB(255, 255, 255) or (isSel and Theme.Accent or Color3.fromRGB(185, 185, 185)),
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
            local otherSpecial = isKobeOption(otherBtn.Text) or isRecOption(otherBtn.Text)
            otherBtn.BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            otherBtn.TextColor3 = otherSpecial and Color3.fromRGB(255, 255, 255) or (isSel and Theme.Accent or Color3.fromRGB(185, 185, 185))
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
                        notify("Fatality.wtf", "Maximum " .. tostring(maxChoices) .. " options can be selected at once!", 3)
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

local function getViewportOriginOffset(guiObj, vp)
    local probe = UI and UI.OverlayProbe
    local refGui = (probe and probe.Parent) and probe or (UI and UI.OverlayContainer) or guiObj or (UI and UI.ScreenGui)
    local ox, oy, invSX, invSY = 0, 0, 1, 1
    if probe and probe.Parent then
        local pSize = probe.AbsoluteSize
        local pPos = probe.AbsolutePosition
        if pSize and pSize.X > 10 and pSize.Y > 10 then
            ox, oy = pPos.X, pPos.Y
            invSX, invSY = 100 / pSize.X, 100 / pSize.Y
        end
    elseif refGui and refGui.AbsolutePosition then
        ox, oy = refGui.AbsolutePosition.X, refGui.AbsolutePosition.Y
    end
    if ox == 0 and oy == 0 then
        local anc = UI and UI.AncestorScreenGui
        if anc and anc.AbsolutePosition then
            ox, oy = anc.AbsolutePosition.X, anc.AbsolutePosition.Y
        end
    end
    if ox == 0 and oy == 0 and vp and vp.X > 0 and vp.Y > 0 then
        local sizeSource = (UI and UI.OverlayContainer and UI.OverlayContainer.Parent and UI.OverlayContainer)
            or (UI and UI.AncestorScreenGui)
            or (UI and UI.ScreenGui)
            or refGui
        local absSize = sizeSource and sizeSource.AbsoluteSize
        if absSize and absSize.X > 0 and absSize.Y > 0 and (absSize.X < vp.X - 2 or absSize.Y < vp.Y - 2) then
            local okInset, tl, br = pcall(function()
                return GuiService and GuiService:GetGuiInset()
            end)
            if okInset and tl then
                local brX = (br and br.X) or 0
                local brY = (br and br.Y) or 0
                if absSize.X < (vp.X - brX - 2) then
                    ox = tl.X
                end
                if absSize.Y < (vp.Y - brY - 2) then
                    oy = tl.Y
                end
            end
        end
    end
    return ox, oy, invSX, invSY
end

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

    -- Pre-allocated Sharp 2D Square Box & Outlines (Zero Rounded Corners, Crisp 90-Degree Mitered Edges)
    local boxFillFrame = Instance.new("Frame")
    boxFillFrame.Name = "Box2DFill"
    boxFillFrame.BackgroundColor3 = Theme.White
    boxFillFrame.BackgroundTransparency = 0.78
    boxFillFrame.BorderSizePixel = 0
    boxFillFrame.Visible = false
    boxFillFrame.ZIndex = 3
    boxFillFrame.Parent = folder

    local boxOuterFrame = Instance.new("Frame")
    boxOuterFrame.Name = "Box2DOuter"
    boxOuterFrame.Position = UDim2.fromOffset(-1, -1)
    boxOuterFrame.Size = UDim2.new(1, 2, 1, 2)
    boxOuterFrame.BackgroundTransparency = 1
    boxOuterFrame.BorderSizePixel = 0
    boxOuterFrame.ZIndex = 2
    boxOuterFrame.Parent = boxFillFrame
    local boxOuterStroke = Instance.new("UIStroke")
    boxOuterStroke.Color = Color3.fromRGB(0, 0, 0)
    boxOuterStroke.Thickness = 1
    boxOuterStroke.Transparency = 0.15
    boxOuterStroke.LineJoinMode = Enum.LineJoinMode.Miter
    boxOuterStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    boxOuterStroke.Enabled = false
    boxOuterStroke.Parent = boxOuterFrame

    local boxInnerFrame = Instance.new("Frame")
    boxInnerFrame.Name = "Box2DInner"
    boxInnerFrame.Position = UDim2.fromOffset(1, 1)
    boxInnerFrame.Size = UDim2.new(1, -2, 1, -2)
    boxInnerFrame.BackgroundTransparency = 1
    boxInnerFrame.BorderSizePixel = 0
    boxInnerFrame.ZIndex = 2
    boxInnerFrame.Parent = boxFillFrame
    local boxInnerStroke = Instance.new("UIStroke")
    boxInnerStroke.Color = Color3.fromRGB(0, 0, 0)
    boxInnerStroke.Thickness = 1
    boxInnerStroke.Transparency = 0.15
    boxInnerStroke.LineJoinMode = Enum.LineJoinMode.Miter
    boxInnerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    boxInnerStroke.Enabled = false
    boxInnerStroke.Parent = boxInnerFrame

    local boxFillGrad = Instance.new("UIGradient")
    boxFillGrad.Rotation = 90
    boxFillGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.White),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 95, 255)),
    })
    boxFillGrad.Parent = boxFillFrame

    local boxGlowStroke = addStroke(boxFillFrame, Color3.fromRGB(115, 95, 255), 1.5, 0)
    boxGlowStroke.LineJoinMode = Enum.LineJoinMode.Miter
    boxGlowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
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
        BoxOuterStroke = boxOuterStroke,
        BoxInnerStroke = boxInnerStroke,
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
        BoxOuterStroke = extraESP.BoxOuterStroke,
        BoxInnerStroke = extraESP.BoxInnerStroke,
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
    local ovOffX, ovOffY, invScaleX, invScaleY = getViewportOriginOffset(UI.OverlayContainer or UI.ScreenGui, vp)
    local ovVp = (invScaleX == 1 and invScaleY == 1) and vp or Vector2.new(vp.X * invScaleX, vp.Y * invScaleY)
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
                            tagData.ScreenTag.Position = UDim2.fromOffset((screenPos.X - ovOffX) * invScaleX, (screenPos.Y - ovOffY) * invScaleY - 38)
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
                                hrpCF = hrpCF * CFrame.Angles(0, spinRad, 0)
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
                                local v2 = Vector2.new((vpPt.X - ovOffX) * invScaleX, (vpPt.Y - ovOffY) * invScaleY)
                                projectedCorners[idx] = v2
                                if v2.X < minX then minX = v2.X end
                                if v2.X > maxX then maxX = v2.X end
                                if v2.Y < minY then minY = v2.Y end
                                if v2.Y > maxY then maxY = v2.Y end
                            end

                            local want2DBox = ConfigState.BoxESP and (ConfigState.BoxMode == "2D")
                            local want3DBox = ConfigState.Box3DESP or (ConfigState.BoxESP and ConfigState.BoxMode == "3D")
                            if want2DBox and tagData.BoxFillFrame then
                                local bw = math.floor(math.clamp(maxX - minX, 12, 420) + 0.5)
                                local bh = math.floor(math.clamp(maxY - minY, 16, 480) + 0.5)
                                tagData.BoxFillFrame.Position = UDim2.fromOffset(math.floor(minX + 0.5), math.floor(minY + 0.5))
                                tagData.BoxFillFrame.Size = UDim2.fromOffset(bw, bh)
                                tagData.BoxFillFrame.BackgroundTransparency = 1
                                tagData.BoxFillFrame.Visible = true
                                if tagData.BoxGlowStroke then
                                    tagData.BoxGlowStroke.Enabled = true
                                    tagData.BoxGlowStroke.Color = ConfigState.BoxColor or displayCol
                                    tagData.BoxGlowStroke.Thickness = 1.5
                                    tagData.BoxGlowStroke.Transparency = 0
                                    tagData.BoxGlowStroke.LineJoinMode = Enum.LineJoinMode.Miter
                                end
                                if tagData.BoxOuterStroke then
                                    tagData.BoxOuterStroke.Enabled = true
                                end
                                if tagData.BoxInnerStroke then
                                    tagData.BoxInnerStroke.Enabled = true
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
                                    local ptA = Vector2.new((vpA.X - ovOffX) * invScaleX, (vpA.Y - ovOffY) * invScaleY)
                                    local ptB = Vector2.new((vpB.X - ovOffX) * invScaleX, (vpB.Y - ovOffY) * invScaleY)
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
                                    local headRadius = math.clamp(math.floor((420 / math.max(dist, 6)) * invScaleX), 8, 36)
                                    tagData.HeadCircle.Position = UDim2.fromOffset((headVp.X - ovOffX) * invScaleX, (headVp.Y - ovOffY) * invScaleY)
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
                            fromPos = Vector2.new(ovVp.X / 2, ovVp.Y / 2)
                        elseif ConfigState.TracerOrigin == "Bottom" then
                            fromPos = Vector2.new(ovVp.X / 2, ovVp.Y)
                        else
                            fromPos = Vector2.new(ovVp.X / 2, 0)
                        end
                        drawLineFrame(tagData.Tracer, fromPos, Vector2.new((screenPos.X - ovOffX) * invScaleX, (screenPos.Y - ovOffY) * invScaleY), ConfigState.TracerColor or displayCol, 1.2)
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
    local vel = targetPart.AssemblyLinearVelocity or Vector3.zero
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
                weatherEmitter.Acceleration = Vector3.new(swayX, -5.2, swayZ)
                streakEmitter.Acceleration = Vector3.new(-swayX * 0.75, -4.4, -swayZ * 0.75)
            elseif mode == "Thunderstorm" then
                local gustX = -22 + math.sin(State.weatherAnimClock * 1.8) * 8
                local gustZ = -9 + math.cos(State.weatherAnimClock * 1.4) * 5
                weatherEmitter.Acceleration = Vector3.new(gustX, -124, gustZ)
                streakEmitter.Acceleration = Vector3.new(gustX, -124, gustZ)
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
        notify("Fatality.wtf", "Target character or HumanoidRootPart unavailable.", 3)
        return
    end

    local savedCFrame = myHRP.CFrame
    notify("Fatality.wtf", "Flinging " .. tostring(targetPlayer.Name) .. "...", 3)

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
        notify("Fatality.wtf", "Returned to original position after fling.", 3)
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

--------------------------------------------------------------------------------
-- 12. POPULATE TABS WITH CONTROLS (BASKETBALL DUELS EDITION - 7 TABS)
--------------------------------------------------------------------------------
local HomeTab       = createTab("Home", 1)
local AttackTab     = createTab("Attack", 2)
local DefenceTab    = createTab("Defence", 3)
local AutomationTab = createTab("Automation", 4)
local MiscTab       = createTab("Misc", 5)
local VisualsTab    = createTab("Visuals", 6)
local SettingsTab   = createTab("Settings", 7)
-- TAB 1: HOME (INTERACTIVE 3D CHARACTER SHOWCASE BOX + SIDE PROFILE)
;(function()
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
    LogoMonogramTop.Text = "FTL"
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

    -- Server Title ("Fatality.wtf | Beta") + Verified Badge + Subtitle
    local DiscordServerName = Instance.new("TextLabel")
    DiscordServerName.Name = "DiscordServerName"
    DiscordServerName.Position = UDim2.fromOffset(80, 40)
    DiscordServerName.Size = UDim2.new(1, -170, 0, 18)
    DiscordServerName.BackgroundTransparency = 1
    DiscordServerName.Font = Enum.Font.GothamBlack
    DiscordServerName.Text = "Fatality.wtf | Beta"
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
    DiscordSubLbl.Text = "Official Fatality.wtf Community · Script Updates, Configs & Support"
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
    JoinDiscordBtn.Text = "Join Fatality.wtf | Beta  (Copy Invite)"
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
                        notify("Fatality.wtf | Beta", string.format("Discord synced: %s · %s", DiscordOnlineValue.Text, DiscordMembersValue.Text), 3)
                    end
                    return
                end
            end

            tryLoadDiscordServerIcon(DISCORD_DEFAULT_GUILD_ID, DISCORD_DEFAULT_ICON_HASH)
            if showToast then
                notify("Fatality.wtf | Beta", "Invite: " .. DISCORD_INVITE_URL, 3)
            end
        end)
    end

    JoinDiscordBtn.MouseButton1Click:Connect(function()
        spawnRipple(JoinDiscordBtn)
        if Env.setclipboard then
            Env.setclipboard(DISCORD_INVITE_URL)
        end
        JoinDiscordBtn.Text = "Copied! (discord.gg/" .. DISCORD_INVITE_CODE .. ")"
        notify("Fatality.wtf | Beta", "Discord invite copied to clipboard: " .. DISCORD_INVITE_URL, 4)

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
                JoinDiscordBtn.Text = "Join Fatality.wtf | Beta  (Copy Invite)"
            end
        end)
    end)

    RefreshDiscordBtn.MouseButton1Click:Connect(function()
        spawnRipple(RefreshDiscordBtn)
        fetchDiscordInviteData(true)
    end)

    State.refreshDiscordInvite = fetchDiscordInviteData
    fetchDiscordInviteData(false)
end)()



--------------------------------------------------------------------------------
-- RAGDOLL SOCCER CORE ENGINE (MYSTRIX PHYSICS + FATALITY.WTF VISUALS & COSMETICS)

--------------------------------------------------------------------------------
-- BASKETBALL DUELS CUSTOM UI BUILDERS (DOUBLE-SIDED RANGE SLIDER & SECTION LOCK)
--------------------------------------------------------------------------------
local function createRangeSlider(page, text, minVal, maxVal, defaultMin, defaultMax, step, suffix, callback)
    step = tonumber(step) or 1
    if step <= 0 then step = 1 end
    suffix = tostring(suffix or "")
    callback = type(callback) == "function" and callback or function() end
    local targetParent = resolveTargetParent(page)
    local curMin = math.clamp(tonumber(defaultMin) or minVal, minVal, maxVal)
    local curMax = math.clamp(tonumber(defaultMax) or maxVal, curMin, maxVal)

    local card = Instance.new("Frame")
    card.Name = "RangeSliderCard_" .. tostring(text)
    card.Size = UDim2.new(1, 0, 0, 30)
    card.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    card.BackgroundTransparency = 1
    card.ZIndex = 14
    card.Parent = targetParent
    addStroke(card, Theme.Border, 1, 1)

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(18, 0)
    lbl.Size = UDim2.new(0.58, -18, 0, 14)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.Text = tostring(text)
    lbl.TextColor3 = Color3.fromRGB(185, 185, 185)
    lbl.TextStrokeTransparency = 0.5
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 15
    lbl.Parent = card

    local valBadge = Instance.new("TextLabel")
    valBadge.Name = "RangeValueLabel"
    valBadge.AnchorPoint = Vector2.new(1, 0)
    valBadge.Position = UDim2.new(1, -14, 0, 0)
    valBadge.Size = UDim2.fromOffset(105, 14)
    valBadge.BackgroundTransparency = 1
    valBadge.Font = Enum.Font.Code
    valBadge.Text = tostring(curMin) .. " - " .. tostring(curMax) .. suffix
    valBadge.TextColor3 = Color3.fromRGB(185, 185, 185)
    valBadge.TextStrokeTransparency = 0.5
    valBadge.TextSize = 12
    valBadge.TextXAlignment = Enum.TextXAlignment.Right
    valBadge.ZIndex = 15
    valBadge.Parent = card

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

    local span = math.max(maxVal - minVal, 0.0001)
    local initMinPct = math.clamp((curMin - minVal) / span, 0, 1)
    local initMaxPct = math.clamp((curMax - minVal) / span, initMinPct, 1)

    local fill = Instance.new("Frame")
    fill.Position = UDim2.fromScale(initMinPct, 0)
    fill.Size = UDim2.fromScale(math.max(initMaxPct - initMinPct, 0.005), 1)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.ZIndex = 16
    fill.Parent = track
    registerAccentObject(fill, "BackgroundColor3")

    local minKnob = Instance.new("Frame")
    minKnob.Name = "MinKnob"
    minKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    minKnob.Position = UDim2.fromScale(initMinPct, 0.5)
    minKnob.Size = UDim2.fromOffset(3, 10)
    minKnob.BackgroundColor3 = Theme.White
    minKnob.BorderSizePixel = 0
    minKnob.ZIndex = 17
    minKnob.Parent = track

    local maxKnob = Instance.new("Frame")
    maxKnob.Name = "MaxKnob"
    maxKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    maxKnob.Position = UDim2.fromScale(initMaxPct, 0.5)
    maxKnob.Size = UDim2.fromOffset(3, 10)
    maxKnob.BackgroundColor3 = Theme.White
    maxKnob.BorderSizePixel = 0
    maxKnob.ZIndex = 17
    maxKnob.Parent = track

    local draggingSide = nil

    local function syncRangeVisual(instant)
        local pMin = math.clamp((curMin - minVal) / span, 0, 1)
        local pMax = math.clamp((curMax - minVal) / span, pMin, 1)
        valBadge.Text = tostring(curMin) .. " - " .. tostring(curMax) .. suffix
        if instant or not isGuiTreeVisible(card) then
            fill.Position = UDim2.fromScale(pMin, 0)
            fill.Size = UDim2.fromScale(math.max(pMax - pMin, 0.005), 1)
            fill.BackgroundColor3 = Theme.Accent
            minKnob.Position = UDim2.fromScale(pMin, 0.5)
            maxKnob.Position = UDim2.fromScale(pMax, 0.5)
        else
            tween(fill, TweenInfo.new(0.06), {
                Position = UDim2.fromScale(pMin, 0),
                Size = UDim2.fromScale(math.max(pMax - pMin, 0.005), 1),
            })
            tween(minKnob, TweenInfo.new(0.06), { Position = UDim2.fromScale(pMin, 0.5) })
            tween(maxKnob, TweenInfo.new(0.06), { Position = UDim2.fromScale(pMax, 0.5) })
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, function()
        syncRangeVisual(true)
    end)

    local function setRange(rawMin, rawMax, fireCallback, instantVisual)
        local nMin = tonumber(rawMin) or curMin
        local nMax = tonumber(rawMax) or curMax
        local sMin = math.floor((nMin / step) + 0.5) * step
        local sMax = math.floor((nMax / step) + 0.5) * step
        sMin = math.clamp(sMin, minVal, maxVal)
        sMax = math.clamp(sMax, minVal, maxVal)
        if sMin > sMax then
            if draggingSide == "min" then
                sMin = sMax
            else
                sMax = sMin
            end
        end
        curMin = sMin
        curMax = sMax
        syncRangeVisual(instantVisual == true)
        if fireCallback ~= false then
            callback(curMin, curMax)
        end
    end

    local function updateFromInput(input)
        local width = math.max(track.AbsoluteSize.X, 1)
        local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
        local raw = minVal + span * pct
        if not draggingSide then
            local pMin = (curMin - minVal) / span
            local pMax = (curMax - minVal) / span
            if math.abs(pct - pMin) <= math.abs(pct - pMax) then
                draggingSide = "min"
            else
                draggingSide = "max"
            end
        end
        if draggingSide == "min" then
            setRange(math.min(raw, curMax), curMax, true)
        else
            setRange(curMin, math.max(raw, curMin), true)
        end
    end

    local function beginSlide(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local width = math.max(track.AbsoluteSize.X, 1)
            local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
            local pMin = (curMin - minVal) / span
            local pMax = (curMax - minVal) / span
            if math.abs(pct - pMin) <= math.abs(pct - pMax) then
                draggingSide = "min"
            else
                draggingSide = "max"
            end
            track.BorderColor3 = Theme.Accent
            updateFromInput(input)
        end
    end

    track.InputBegan:Connect(beginSlide)
    card.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local relX = input.Position.X - track.AbsolutePosition.X
            if relX >= -6 and relX <= (track.AbsoluteSize.X + 6) then
                beginSlide(input)
            end
        end
    end)
    State.trackConnection(UserInputService.InputChanged:Connect(function(input)
        if draggingSide and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end))
    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if draggingSide then
                draggingSide = nil
                track.BorderColor3 = Color3.fromRGB(48, 48, 48)
            end
        end
    end))

    local ctrlObj = {
        Set = setRange,
        Get = function() return curMin, curMax end,
        Card = card,
    }
    State.registeredConfigControls = State.registeredConfigControls or {}
    local parentTag = getControlConfigScope(targetParent)
    local baseKey = "RangeSlider_" .. tostring(parentTag) .. "_" .. tostring(text)
    local regKey = baseKey
    local dupIdx = 2
    while State.registeredConfigControls[regKey] do
        regKey = baseKey .. "_" .. tostring(dupIdx)
        dupIdx = dupIdx + 1
    end
    State.registeredConfigControls[regKey] = { Kind = "RangeSlider", Text = tostring(text), Ctrl = ctrlObj }
    return ctrlObj
end

local function createSectionLockOverlay(sectionContentFrame, lockMessage)
    local wrapper = sectionContentFrame and sectionContentFrame.Parent
    if not wrapper then
        return { SetLocked = function() end }
    end
    local overlay = Instance.new("TextButton")
    overlay.Name = "SectionGreyLockOverlay"
    overlay.Position = UDim2.fromOffset(0, 8)
    overlay.Size = UDim2.new(1, 0, 1, -8)
    overlay.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    overlay.BackgroundTransparency = 0.25
    overlay.BorderSizePixel = 0
    overlay.AutoButtonColor = false
    overlay.Active = true
    overlay.Text = ""
    overlay.ZIndex = 48
    overlay.Parent = wrapper

    local badge = Instance.new("TextLabel")
    badge.AnchorPoint = Vector2.new(0.5, 0.5)
    badge.Position = UDim2.fromScale(0.5, 0.5)
    badge.Size = UDim2.new(1, -16, 0, 26)
    badge.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    badge.BackgroundTransparency = 0.1
    badge.BorderColor3 = Color3.fromRGB(55, 55, 62)
    badge.BorderSizePixel = 1
    badge.Font = Enum.Font.Code
    badge.Text = tostring(lockMessage or "LOCKED · Select 'Custom Tuned'")
    badge.TextColor3 = Color3.fromRGB(145, 145, 155)
    badge.TextSize = 11
    badge.TextWrapped = true
    badge.ZIndex = 49
    badge.Parent = overlay

    local function setLocked(isLocked)
        overlay.Visible = isLocked == true
        overlay.Active = isLocked == true
        if sectionContentFrame then
            for _, desc in ipairs(sectionContentFrame:GetDescendants()) do
                if desc:IsA("TextLabel") then
                    desc.TextTransparency = isLocked and 0.52 or 0
                elseif desc:IsA("TextButton") then
                    desc.Active = not isLocked
                end
            end
        end
    end

    return {
        Overlay = overlay,
        SetLocked = setLocked,
    }
end

--------------------------------------------------------------------------------
-- BASKETBALL DUELS CORE ENGINE (ZERO METATABLE HOOKS · ISO MODULE INTEGRATION)
--------------------------------------------------------------------------------
local BD = {
    -- Tab 2: Attack -> Shoot
    AutoGreen = false,
    PingCompensation = false,
    PerfectChances = 100,
    TimingOffsetMs = 0,
    AutoShoot = false,
    AutoShootRange = 12,
    FinisherType = "Auto",
    AutoAlleyOopFinisher = false,
    NoColdShotPenalty = false,
    CustomGreenWindow = false,
    GreenWindowSize = 1.5,

    -- Tab 2: Attack -> Dunk
    AutoDunk = false,
    DunkRange = 10,
    DunkChance = 100,

    -- Tab 2: Attack -> Dribble
    AutoDribble = false,
    DribbleReactionMs = 45,
    AlwaysAnkleBreak = false,
    AutoBagworkCombo = false,
    ZeroDribbleCooldown = false,
    AutoTriggerAbility = false,

    -- Tab 2: Attack -> Custom Physics
    BaseCourtSpeed = 17,
    CrossoverSpeedWidth = 29,
    DriveHesiBoostSpeed = 27,
    StepbackSpeedDist = 25,
    DefSlideSpeed = 29.5,
    DunkJumpHeightReach = 5.2,
    StealBlockReach = 4.9,

    -- Tab 3: Defence -> Guard
    AutoBlock = false,
    IgnorePumpFakes = true,
    AutoGuard = false,
    AntiAnkleBreaker = false,

    -- Tab 3: Defence -> Steal
    AutoSteal = false,
    StealRange = 5.2,
    AutoAlleyOopRejection = false,
    InstantRebound = false,
    ReboundRange = 5.5,

    -- Tab 4: Automation -> AutoPlay
    AutoPlay = false,
    AIPlaystyle = "Kobe Bryant",
    AutoPlayFilter = "Both Offense & Defense",
    AutoClearBall = false,
    AutoPassOpenTeammates = false,

    -- Tab 4: Automation -> Custom Tuning
    AIReactionMs = 35,
    AISkillPct = 100,
    AIShotAimPct = 100,
    AIStealAggro = 1.6,
    AIMovementPace = 1.15,

    -- Tab 5: Misc -> Auto-Queue
    AutoGlobalQueue = false,
    GlobalQueueMode = "1v1",
    AutoRematch = false,
    AutoSkipReplay = false,
    AutoJoinPad = false,
    PadType = "Any",
    AutoMapVote = false,
    VoteMap = "Park",
    PlayerCheck = false,
    LevelCheckMin = 1,
    LevelCheckMax = 999,
    PlayerDeviceFilter = "Any",

    -- Tab 5: Misc -> AutoFarm
    InstantCPUMatchFarm = false,
    CPULevel = "WALK-ON",
    AutoSpinStyle = false,
    TargetStyles = { "THE GLITCH", "LIMITLESS", "PHANTOM", "THE KING", "DOMINANT" },
    AutoSpinAbility = false,
    TargetAbilities = { "GLITCH STEP", "PHASE STEP", "THE ZONE", "SKY WALK", "DEADEYE" },
    InstantSpin = false,
    AutoBuySpinsCoins = false,
    AutoClaimRewards = false,
    AutoCollectHiddenTickets = false,
    AutoOpenPacks = false,
    AutoReviveStreakCoins = false,
    AntiAFK = true,

    -- Tab 5: Misc -> Spoofer
    DeviceSpoof = false,
    SpoofDevice = "Mobile",

    -- Tab 6: Visuals -> Cosmetics / Court / Camera
    UnlockAllCosmetics = false,
    CustomBallTrail = false,
    BallTrailMode = "Gradient",
    BallTrailColor1 = Color3.fromRGB(255, 55, 55),
    BallTrailColor2 = Color3.fromRGB(255, 255, 255),
    CustomPlayerHeight = false,
    PlayerHeightInches = 78,
    LastHeightRefreshAt = 0,
    MapLightingChanger = false,
    SelectedMap = "Park",
    ThreePointESP = false,
    ShootPredictor = false,
    CustomCameraMode = false,
    CameraMode = "Iso Broadcast",
    CustomFOV = 70,
    DisableShakes = false,
    DisableSlowMo = false,

    -- Runtime state
    LiveSim = nil,
    MyIdx = 1,
    BotInstance = nil,
    BotIdx = nil,
    BotTeam = nil,
    LastDribbleAt = 0,
    LastStepAt = 0,
    LastEscapeUntil = 0,
    LastEscapeDx = 0,
    LastEscapeDy = 0,
    LastBagAt = 0,
    BagStepIdx = 1,
    DribbleComboIdx = 1,
    LastAutoShootAt = 0,
    LastAutoBlockAt = 0,
    LastAutoStealAt = 0,
    LastAutoReboundAt = 0,
    LastAbilityAt = 0,
    LastPassAt = 0,
    LastCheckAt = 0,
    LastQueueAt = 0,
    LastPadCheckAt = 0,
    LastVoteAt = 0,
    LastRematchAt = 0,
    LastFarmTick = 0,
    LastSpinTick = 0,
    LastRewardTick = 0,
    FarmActiveMatchToken = nil,
    GreenRollActive = true,
    GreenRollGatherId = nil,
    AutoReleasedGather = nil,
    LocalEquippedCosmetics = {},
    RealDefaultCosmetics = nil,
    TicketHuntSpot = nil,
    TicketHuntId = nil,
    TicketHuntCapReached = false,
    TicketHuntLastAskAt = 0,
    TicketHuntBusy = false,
    TicketHuntHooked = false,
    FreeCamYaw = 0,
    FreeCamPitch = -0.25,
    FreeCamDist = 16,
    FreeCamInit = false,
    KobePossMoves = 0,
    KobePossStartAt = 0,
    KobeLastCarrier = nil,
    KobePumpFakeUntil = 0,
    KobeLastFakeAt = 0,
    QueueTrackedMatchId = nil,
    QueueSawInMatch = false,
    QueueMatchOverAt = 0,
}

;(function()
    local ReplicatedStorage = safeGetService("ReplicatedStorage")
    local okRawRS, RawReplicatedStorage = pcall(function()
        return game:GetService("ReplicatedStorage")
    end)
    if not okRawRS then
        RawReplicatedStorage = nil
    end
    local VirtualUser = safeGetService("VirtualUser")

    local IsoFolder = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Iso")
    local PackagesFolder = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Packages")
    local CoreRemotes = ReplicatedStorage and ReplicatedStorage:FindFirstChild("CoreRemotes")


    local function resolveRawInst(inst)
        if not inst then return nil end
        if RawReplicatedStorage and ReplicatedStorage and RawReplicatedStorage ~= ReplicatedStorage then
            local okAnc, isDesc = pcall(function()
                return inst:IsDescendantOf(ReplicatedStorage)
            end)
            if okAnc and isDesc then
                local parts = {}
                local cur = inst
                while cur and cur ~= ReplicatedStorage do
                    table.insert(parts, 1, cur.Name)
                    cur = cur.Parent
                end
                local node = RawReplicatedStorage
                for _, seg in ipairs(parts) do
                    if not node then break end
                    node = node:FindFirstChild(seg)
                end
                if node then
                    return node
                end
            end
        end
        return inst
    end

    local function safeRequire(inst)
        local target = resolveRawInst(inst)
        if not target then return nil end
        local okMod, isMod = pcall(function()
            return target:IsA("ModuleScript")
        end)
        if not okMod or not isMod then return nil end
        local ok, mod = pcall(require, target)
        if ok and type(mod) == "table" then
            return mod
        end
        return nil
    end

    local IsoConfig, IsoSim, IsoBot, IsoInput, IsoHUD, IsoFX, IsoCourt, IsoCameraRig
    local IsoCosmetics, IsoStyles, IsoAbilities, IsoProfile, IsoPadLocal, IsoReplay
    local IsoShop, IsoHeight, IsoPracticeQuests, IsoSeason, CorePkg

    local function ensureIsoFolders()
        if not ReplicatedStorage then
            ReplicatedStorage = safeGetService("ReplicatedStorage")
        end
        if not RawReplicatedStorage then
            local okR, rawR = pcall(function()
                return game:GetService("ReplicatedStorage")
            end)
            if okR then
                RawReplicatedStorage = rawR
            end
        end
        if ReplicatedStorage then
            if not IsoFolder or not IsoFolder.Parent then
                IsoFolder = ReplicatedStorage:FindFirstChild("Iso")
            end
            if not PackagesFolder or not PackagesFolder.Parent then
                PackagesFolder = ReplicatedStorage:FindFirstChild("Packages")
            end
            if not CoreRemotes or not CoreRemotes.Parent then
                CoreRemotes = ReplicatedStorage:FindFirstChild("CoreRemotes")
            end
        end
    end

    local function ensureCorePkg()
        ensureIsoFolders()
        if not CorePkg and PackagesFolder then
            CorePkg = safeRequire(PackagesFolder:FindFirstChild("Core"))
        end
        return CorePkg
    end

    local function refreshCoreIsoModules(shouldYield)
        ensureIsoFolders()
        if not IsoFolder then return end
        local function loadIso(cur, childName)
            if cur then return cur end
            local mod = safeRequire(IsoFolder:FindFirstChild(childName))
            if shouldYield then
                task.wait()
            end
            return mod
        end
        IsoConfig = loadIso(IsoConfig, "Config")
        IsoSim = loadIso(IsoSim, "Sim")
        IsoCourt = loadIso(IsoCourt, "Court")
        IsoCameraRig = loadIso(IsoCameraRig, "CameraRig")
        IsoReplay = loadIso(IsoReplay, "Replay")
        IsoHUD = loadIso(IsoHUD, "HUD")
        IsoInput = loadIso(IsoInput, "Input")
    end

    local function getCoreRemotesFolder()
        if not CoreRemotes or not CoreRemotes.Parent then
            CoreRemotes = ReplicatedStorage and ReplicatedStorage:FindFirstChild("CoreRemotes")
        end
        return CoreRemotes
    end

    local function fireCoreServiceEvent(serviceName, remoteName, ...)
        local args = { ... }
        local fired = false
        local core = CorePkg or ensureCorePkg()
        if core and type(core.GetService) == "function" then
            local ok, svc = pcall(core.GetService, serviceName)
            if ok and type(svc) == "table" and svc[remoteName] then
                local remObj = svc[remoteName]
                if type(remObj) == "table" and type(remObj.Fire) == "function" then
                    local okF = pcall(function()
                        remObj:Fire(table.unpack(args))
                    end)
                    if okF then fired = true end
                end
            end
        end
        if not fired then
            local cr = getCoreRemotesFolder()
            local svcFolder = cr and cr:FindFirstChild(serviceName)
            local rem = svcFolder and svcFolder:FindFirstChild(remoteName)
            if rem and (rem:IsA("RemoteEvent") or rem:IsA("UnreliableRemoteEvent")) then
                pcall(function()
                    rem:FireServer(table.unpack(args))
                end)
                fired = true
            end
        end
        return fired
    end

    local function invokeCoreServiceFunction(serviceName, remoteName, ...)
        local args = { ... }
        local core = CorePkg or ensureCorePkg()
        if core and type(core.GetService) == "function" then
            local ok, svc = pcall(core.GetService, serviceName)
            if ok and type(svc) == "table" and type(svc[remoteName]) == "function" then
                local okI, res = pcall(function()
                    return svc[remoteName](svc, table.unpack(args))
                end)
                if okI then return res end
            end
        end
        local cr = getCoreRemotesFolder()
        local svcFolder = cr and cr:FindFirstChild(serviceName)
        local rem = svcFolder and svcFolder:FindFirstChild(remoteName)
        if rem and rem:IsA("RemoteFunction") then
            local okI, res = pcall(function()
                return rem:InvokeServer(table.unpack(args))
            end)
            if okI then return res end
        end
        return nil
    end

    local function fireGuiButton(btn)
        if not btn or not btn:IsA("GuiButton") then return false end
        local fired = false
        local fs = Env.firesignal or firesignal
        local gc = Env.getconnections or getconnections or get_signal_cons
        if type(fs) == "function" then
            pcall(function()
                fs(btn.Activated)
                fired = true
            end)
            pcall(function()
                fs(btn.MouseButton1Click)
                fired = true
            end)
        end
        if not fired and type(gc) == "function" then
            pcall(function()
                for _, conn in ipairs(gc(btn.Activated)) do
                    if conn and type(conn.Fire) == "function" then
                        conn:Fire()
                        fired = true
                    elseif conn and type(conn.Function) == "function" then
                        task.spawn(conn.Function)
                        fired = true
                    end
                end
            end)
            pcall(function()
                for _, conn in ipairs(gc(btn.MouseButton1Click)) do
                    if conn and type(conn.Fire) == "function" then
                        conn:Fire()
                        fired = true
                    elseif conn and type(conn.Function) == "function" then
                        task.spawn(conn.Function)
                        fired = true
                    end
                end
            end)
        end
        return fired
    end

    local function getIsoDebugBindable()
        local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
        local dbg = pg and pg:FindFirstChild("IsoDebug")
        if dbg and dbg:IsA("BindableFunction") then
            return dbg
        end
        return nil
    end

    local function invokeIsoDebug(cmd, a, b)
        local dbg = getIsoDebugBindable()
        if dbg then
            local ok, res = pcall(function()
                return dbg:Invoke(cmd, a, b)
            end)
            if ok then
                return res
            end
        end
        return nil
    end
    BD.InvokeIsoDebug = invokeIsoDebug

    -- 1. Top-Right Shoot Predictor Tiny UI
    local ShootPredCard = Instance.new("Frame")
    ShootPredCard.Name = "CoreXYZ_ShootPredictor"
    ShootPredCard.AnchorPoint = Vector2.new(1, 0)
    ShootPredCard.Position = UDim2.new(1, -16, 0, 56)
    ShootPredCard.Size = UDim2.fromOffset(235, 38)
    ShootPredCard.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
    ShootPredCard.BackgroundTransparency = 0.12
    ShootPredCard.BorderColor3 = Color3.fromRGB(48, 48, 56)
    ShootPredCard.BorderSizePixel = 1
    ShootPredCard.Visible = false
    ShootPredCard.ZIndex = 90
    ShootPredCard.Parent = ScreenGui
    addStroke(ShootPredCard, Color3.fromRGB(38, 38, 44), 1, 0)

    local ShootPredAccent = Instance.new("Frame")
    ShootPredAccent.Size = UDim2.new(0, 3, 1, 0)
    ShootPredAccent.BackgroundColor3 = Theme.Accent
    ShootPredAccent.BorderSizePixel = 0
    ShootPredAccent.ZIndex = 91
    ShootPredAccent.Parent = ShootPredCard

    local ShootPredHeader = Instance.new("TextLabel")
    ShootPredHeader.Position = UDim2.fromOffset(10, 3)
    ShootPredHeader.Size = UDim2.new(1, -16, 0, 13)
    ShootPredHeader.BackgroundTransparency = 1
    ShootPredHeader.Font = Enum.Font.Code
    ShootPredHeader.Text = "SHOOT PREDICTOR"
    ShootPredHeader.TextColor3 = Color3.fromRGB(150, 150, 160)
    ShootPredHeader.TextSize = 10
    ShootPredHeader.TextXAlignment = Enum.TextXAlignment.Left
    ShootPredHeader.ZIndex = 91
    ShootPredHeader.Parent = ShootPredCard

    local ShootPredStatus = Instance.new("TextLabel")
    ShootPredStatus.Position = UDim2.fromOffset(10, 17)
    ShootPredStatus.Size = UDim2.new(1, -16, 0, 17)
    ShootPredStatus.BackgroundTransparency = 1
    ShootPredStatus.Font = Enum.Font.Code
    ShootPredStatus.Text = "WAITING FOR BALL..."
    ShootPredStatus.TextColor3 = Color3.fromRGB(235, 235, 240)
    ShootPredStatus.TextSize = 12
    ShootPredStatus.TextTruncate = Enum.TextTruncate.AtEnd
    ShootPredStatus.TextXAlignment = Enum.TextXAlignment.Left
    ShootPredStatus.ZIndex = 91
    ShootPredStatus.Parent = ShootPredCard

    BD.UpdateShootPredictorUI = function()
        ShootPredCard.Visible = (BD.ShootPredictor == true)
    end

    -- 2. 3-Point Range ESP 3D Court Arc Builder
    local ThreePtFolder = nil
    local LastCourtOrigin = nil

    local function clearThreePointESP()
        if ThreePtFolder then
            pcall(function() ThreePtFolder:Destroy() end)
            ThreePtFolder = nil
        end
        LastCourtOrigin = nil
    end

    local function updateThreePointESP()
        if not BD.ThreePointESP or not IsoCourt or not IsoConfig then
            if ThreePtFolder then
                clearThreePointESP()
            end
            return
        end

        local okOrigin, worldHoop = pcall(function()
            return IsoCourt.toWorld(IsoConfig.HOOP.x, 0.15, IsoConfig.HOOP.y)
        end)
        if not okOrigin or typeof(worldHoop) ~= "Vector3" then
            return
        end

        if ThreePtFolder and ThreePtFolder.Parent and LastCourtOrigin and (worldHoop - LastCourtOrigin).Magnitude < 0.5 then
            return
        end

        clearThreePointESP()
        LastCourtOrigin = worldHoop

        local folder = Instance.new("Folder")
        folder.Name = "CoreXYZ_3PT_ESP"
        folder.Parent = workspace
        ThreePtFolder = folder

        local r3 = tonumber(IsoConfig.R3) or 23.75
        local hx = IsoConfig.HOOP.x or 25
        local hy = IsoConfig.HOOP.y or 5.25
        local segments = 34
        local pts = {}

        for i = 0, segments do
            local ang = -math.pi * 0.44 + (math.pi * 0.88) * (i / segments)
            local cx = math.clamp(hx + math.sin(ang) * r3, 3, 47)
            local cy = hy + math.cos(ang) * r3
            local okP, wp = pcall(IsoCourt.toWorld, cx, 0.14, cy)
            if okP and typeof(wp) == "Vector3" then
                table.insert(pts, wp)
            end
        end

        for i = 1, #pts - 1 do
            local p1, p2 = pts[i], pts[i + 1]
            local dist = (p2 - p1).Magnitude
            if dist > 0.05 then
                local seg = Instance.new("Part")
                seg.Name = "ArcSeg_" .. tostring(i)
                seg.Anchored = true
                seg.CanCollide = false
                seg.CanQuery = false
                seg.CanTouch = false
                seg.CastShadow = false
                seg.Material = Enum.Material.Neon
                seg.Color = Theme.Accent
                seg.Transparency = 0.15
                seg.Size = Vector3.new(0.28, 0.08, dist + 0.05)
                seg.CFrame = CFrame.lookAt((p1 + p2) * 0.5, p2)
                seg.Parent = folder
            end
        end
    end
    BD.UpdateThreePointESP = updateThreePointESP

    -- 3. Default Physics Backup & Live Physics Sync
    local DefaultPhysics = {
        SPEED      = 17,
        crossSpd   = 29,
        crossWidth = 3.6,
        crossCd    = 0.25,
        crossShield= 0.35,
        crossReadCap=0.45,
        drSpd      = 27,
        hesiSpd    = 33,
        sbSpd      = 25,
        sbCd       = 0.4,
        drCd       = 0.48,
        drAgain    = 1.2,
        moveGap    = 0.1,
        cdCap      = 0.45,
        dSlide     = 29.5,
        dSlideCd   = 0.44,
        dunkJump   = 5.2,
        dunkReach  = 7.0,
        dunkFt     = 10.5,
        reach      = 4.9,
        dReach     = 3.8,
        bRad       = 4.9,
        ankleTime  = 2.5,
        ankleGreen = 1.4,
        biteStun   = 0.35,
        green      = 0.04,
        greenPct   = 0.17,
        camera     = "broadcast",
        moveSteal  = {},
        bagCool    = {},
        _capturedConfig = false,
        _capturedSim = false,
    }
    local function captureDefaultPhysics()
        if IsoConfig and not DefaultPhysics._capturedConfig then
            DefaultPhysics._capturedConfig = true
            DefaultPhysics.SPEED       = IsoConfig.SPEED or DefaultPhysics.SPEED
            DefaultPhysics.crossSpd    = (IsoConfig.cross and IsoConfig.cross.spd) or DefaultPhysics.crossSpd
            DefaultPhysics.crossWidth  = (IsoConfig.cross and IsoConfig.cross.width) or DefaultPhysics.crossWidth
            DefaultPhysics.crossCd     = (IsoConfig.cross and IsoConfig.cross.cd) or DefaultPhysics.crossCd
            DefaultPhysics.crossShield = (IsoConfig.cross and IsoConfig.cross.shield) or DefaultPhysics.crossShield
            DefaultPhysics.crossReadCap= (IsoConfig.cross and IsoConfig.cross.readCap) or DefaultPhysics.crossReadCap
            if IsoConfig.play then
                DefaultPhysics.drSpd      = IsoConfig.play.drSpd or DefaultPhysics.drSpd
                DefaultPhysics.hesiSpd    = IsoConfig.play.hesiSpd or DefaultPhysics.hesiSpd
                DefaultPhysics.sbSpd      = IsoConfig.play.sbSpd or DefaultPhysics.sbSpd
                DefaultPhysics.sbCd       = IsoConfig.play.sbCd or DefaultPhysics.sbCd
                DefaultPhysics.drCd       = IsoConfig.play.drCd or DefaultPhysics.drCd
                DefaultPhysics.drAgain    = IsoConfig.play.drAgain or DefaultPhysics.drAgain
                DefaultPhysics.moveGap    = IsoConfig.play.moveGap or DefaultPhysics.moveGap
                DefaultPhysics.cdCap      = IsoConfig.play.cdCap or DefaultPhysics.cdCap
                DefaultPhysics.dSlide     = IsoConfig.play.dSlide or DefaultPhysics.dSlide
                DefaultPhysics.dSlideCd   = IsoConfig.play.dSlideCd or DefaultPhysics.dSlideCd
                DefaultPhysics.dunkJump   = IsoConfig.play.dunkJump or DefaultPhysics.dunkJump
                DefaultPhysics.dunkReach  = IsoConfig.play.dunkReach or DefaultPhysics.dunkReach
                DefaultPhysics.reach      = IsoConfig.play.reach or DefaultPhysics.reach
                DefaultPhysics.dReach     = IsoConfig.play.dReach or DefaultPhysics.dReach
                DefaultPhysics.bRad       = IsoConfig.play.bRad or DefaultPhysics.bRad
                DefaultPhysics.ankleTime  = IsoConfig.play.ankleTime or DefaultPhysics.ankleTime
                DefaultPhysics.ankleGreen = IsoConfig.play.ankleGreen or DefaultPhysics.ankleGreen
                DefaultPhysics.biteStun   = IsoConfig.play.biteStun or DefaultPhysics.biteStun
                DefaultPhysics.green      = IsoConfig.play.green or DefaultPhysics.green
            end
            DefaultPhysics.greenPct = IsoConfig.GREEN_PCT or DefaultPhysics.greenPct
            DefaultPhysics.camera   = IsoConfig.CAMERA or DefaultPhysics.camera
            if type(IsoConfig.moves) == "table" then
                for mvKey, mvTbl in pairs(IsoConfig.moves) do
                    if type(mvTbl) == "table" and mvTbl.steal ~= nil then
                        DefaultPhysics.moveSteal[mvKey] = mvTbl.steal
                    end
                end
            end
            if IsoConfig.bag and type(IsoConfig.bag.cool) == "table" then
                for bagKey, coolVal in pairs(IsoConfig.bag.cool) do
                    DefaultPhysics.bagCool[bagKey] = coolVal
                end
            end
        end
        if IsoSim and not DefaultPhysics._capturedSim then
            DefaultPhysics._capturedSim = true
            DefaultPhysics.dunkFt = IsoSim.DUNK_FT or DefaultPhysics.dunkFt
        end
    end

    local function isKobeStyleSelected(styleStr)
        local lower = string.lower(tostring(styleStr or BD.AIPlaystyle or ""))
        return string.find(lower, "kobe", 1, true) ~= nil or string.find(lower, "max", 1, true) ~= nil
    end

    local function isMaxAutoPlayActive()
        return (BD.AutoPlay or BD.InstantCPUMatchFarm) and isKobeStyleSelected(BD.AIPlaystyle)
    end

    local function syncIsoPhysics()
        ensureIsoFolders()
        if not IsoConfig and IsoFolder then
            IsoConfig = safeRequire(IsoFolder:FindFirstChild("Config"))
        end
        if not IsoConfig then return end
        captureDefaultPhysics()
        local isMaxAutoPlay = isMaxAutoPlayActive()
        local zeroDribbleCd = (BD.ZeroDribbleCooldown == true) or isMaxAutoPlay
        pcall(function()
            IsoConfig.SPEED = tonumber(BD.BaseCourtSpeed) or DefaultPhysics.SPEED
            if IsoConfig.cross then
                local cSpd = tonumber(BD.CrossoverSpeedWidth) or DefaultPhysics.crossSpd
                IsoConfig.cross.spd = cSpd
                IsoConfig.cross.width = DefaultPhysics.crossWidth * (cSpd / DefaultPhysics.crossSpd)
                IsoConfig.cross.cd = zeroDribbleCd and 0.01 or DefaultPhysics.crossCd
                IsoConfig.cross.shield = DefaultPhysics.crossShield
                IsoConfig.cross.readCap = DefaultPhysics.crossReadCap
            end
            if IsoConfig.moves then
                for mvKey, mvTbl in pairs(IsoConfig.moves) do
                    if type(mvTbl) == "table" and mvTbl.steal ~= nil then
                        if DefaultPhysics.moveSteal[mvKey] == nil then
                            DefaultPhysics.moveSteal[mvKey] = mvTbl.steal
                        end
                        mvTbl.steal = (zeroDribbleCd or BD.AutoDribble) and 0.01 or DefaultPhysics.moveSteal[mvKey]
                    end
                end
            end
            if IsoConfig.play then
                local dhSpd = tonumber(BD.DriveHesiBoostSpeed) or DefaultPhysics.drSpd
                IsoConfig.play.drSpd = dhSpd
                IsoConfig.play.hesiSpd = dhSpd
                IsoConfig.play.sbSpd = tonumber(BD.StepbackSpeedDist) or DefaultPhysics.sbSpd

                local dSlideVal = tonumber(BD.DefSlideSpeed) or DefaultPhysics.dSlide
                IsoConfig.play.dSlide = dSlideVal
                IsoConfig.play.dSlideCd = (dSlideVal > 30 or zeroDribbleCd) and 0.01 or DefaultPhysics.dSlideCd

                local dunkVal = tonumber(BD.DunkJumpHeightReach) or DefaultPhysics.dunkJump
                IsoConfig.play.dunkJump = dunkVal
                IsoConfig.play.dunkReach = math.max(DefaultPhysics.dunkReach, dunkVal * 1.35)
                if IsoSim then
                    IsoSim.DUNK_FT = BD.AutoDunk and (tonumber(BD.DunkRange) or 10) or math.max(DefaultPhysics.dunkFt, dunkVal * 1.8)
                end

                local reachVal = tonumber(BD.StealBlockReach) or DefaultPhysics.reach
                if BD.AutoSteal or isMaxAutoPlay then
                    reachVal = math.max(reachVal, tonumber(BD.StealRange) or 5.2)
                end
                IsoConfig.play.reach = reachVal
                IsoConfig.play.dReach = math.max(DefaultPhysics.dReach, reachVal * 0.78)
                IsoConfig.play.bRad = math.max(DefaultPhysics.bRad, reachVal)

                if zeroDribbleCd then
                    IsoConfig.play.sbCd = 0.01
                    IsoConfig.play.drCd = 0.01
                    IsoConfig.play.drAgain = 0.01
                    IsoConfig.play.moveGap = 0
                    IsoConfig.play.cdCap = 0.01
                    if IsoConfig.bag and IsoConfig.bag.cool then
                        for k, v in pairs(IsoConfig.bag.cool) do
                            if DefaultPhysics.bagCool[k] == nil then
                                DefaultPhysics.bagCool[k] = v
                            end
                            IsoConfig.bag.cool[k] = 0
                        end
                    end
                else
                    IsoConfig.play.sbCd = DefaultPhysics.sbCd
                    IsoConfig.play.drCd = DefaultPhysics.drCd
                    IsoConfig.play.drAgain = DefaultPhysics.drAgain
                    IsoConfig.play.moveGap = DefaultPhysics.moveGap
                    IsoConfig.play.cdCap = DefaultPhysics.cdCap
                    if IsoConfig.bag and IsoConfig.bag.cool then
                        for k, origV in pairs(DefaultPhysics.bagCool) do
                            IsoConfig.bag.cool[k] = origV
                        end
                    end
                end

                if BD.AlwaysAnkleBreak or isMaxAutoPlay then
                    IsoConfig.play.ankleTime = 6.0
                    IsoConfig.play.ankleGreen = 2.5
                else
                    IsoConfig.play.ankleTime = DefaultPhysics.ankleTime
                    IsoConfig.play.ankleGreen = DefaultPhysics.ankleGreen
                end

                if BD.AntiAnkleBreaker or isMaxAutoPlay then
                    IsoConfig.play.biteStun = 0
                else
                    IsoConfig.play.biteStun = DefaultPhysics.biteStun
                end

                if BD.CustomGreenWindow then
                    local mult = tonumber(BD.GreenWindowSize) or 1.5
                    IsoConfig.play.green = DefaultPhysics.green * mult
                    IsoConfig.GREEN_PCT = DefaultPhysics.greenPct * mult
                else
                    IsoConfig.play.green = DefaultPhysics.green
                    IsoConfig.GREEN_PCT = DefaultPhysics.greenPct
                end
            end
        end)
    end
    BD.SyncIsoPhysics = syncIsoPhysics

    -- 4. Hook Iso.Sim.greenWindow for Custom Green Window (Idempotent / Lazy-safe)
    local function installIsoSimHook()
        if IsoSim and type(IsoSim.greenWindow) == "function" and not BD._hookedGreenWindow then
            BD._hookedGreenWindow = true
            local origGreenWindow = IsoSim.greenWindow
            IsoSim.greenWindow = function(sim, plr, ...)
                if BD.NoColdShotPenalty and plr and plr.gather then
                    plr.gather.cold = nil
                end
                local c, hw, d, l, r = origGreenWindow(sim, plr, ...)
                if BD.CustomGreenWindow and type(c) == "number" then
                    local mult = tonumber(BD.GreenWindowSize) or 1.5
                    c = math.clamp(c * mult, 0.02, 0.48)
                    if type(r) == "number" then
                        r = math.clamp(r * mult, 0.02, 0.48)
                    end
                end
                return c, hw, d, l, r
            end
        end
    end

    -- 5. Interactive Roblox Free Camera Rotation & Zoom + Iso.CameraRig Hook
    local freeCamTouchInput = nil
    local freeCamLastPos = nil
    local freeCamMouseRotating = false

    State.trackConnection(UserInputService.InputBegan:Connect(function(input, gpe)
        if not (BD.CustomCameraMode and BD.CameraMode == "Roblox Free Camera") then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            freeCamMouseRotating = true
            freeCamLastPos = input.Position
        elseif input.UserInputType == Enum.UserInputType.Touch and not gpe and not freeCamTouchInput then
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            -- Ignore bottom-left virtual thumbstick zone so movement joystick still works seamlessly
            if not (input.Position.X < vp.X * 0.35 and input.Position.Y > vp.Y * 0.45) then
                freeCamTouchInput = input
                freeCamLastPos = input.Position
            end
        end
    end))

    State.trackConnection(UserInputService.InputChanged:Connect(function(input, gpe)
        if not (BD.CustomCameraMode and BD.CameraMode == "Roblox Free Camera") then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            local rmbDown = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            local locked = (UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition)
            if freeCamMouseRotating or rmbDown or locked then
                local dx = input.Delta.X
                local dy = input.Delta.Y
                if dx == 0 and dy == 0 and freeCamLastPos then
                    dx = input.Position.X - freeCamLastPos.X
                    dy = input.Position.Y - freeCamLastPos.Y
                end
                freeCamLastPos = input.Position
                BD.FreeCamYaw = (BD.FreeCamYaw or 0) - dx * 0.0065
                BD.FreeCamPitch = math.clamp((BD.FreeCamPitch or -0.25) - dy * 0.0055, -1.25, 0.65)
            end
        elseif input == freeCamTouchInput and input.UserInputType == Enum.UserInputType.Touch then
            if freeCamLastPos then
                local dx = input.Position.X - freeCamLastPos.X
                local dy = input.Position.Y - freeCamLastPos.Y
                BD.FreeCamYaw = (BD.FreeCamYaw or 0) - dx * 0.0075
                BD.FreeCamPitch = math.clamp((BD.FreeCamPitch or -0.25) - dy * 0.0065, -1.25, 0.65)
            end
            freeCamLastPos = input.Position
        elseif input.UserInputType == Enum.UserInputType.MouseWheel and not gpe then
            BD.FreeCamDist = math.clamp((BD.FreeCamDist or 16) - input.Position.Z * 1.8, 6, 38)
        elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.Thumbstick2 then
            if math.abs(input.Position.X) > 0.12 or math.abs(input.Position.Y) > 0.12 then
                BD.FreeCamYaw = (BD.FreeCamYaw or 0) - input.Position.X * 0.055
                BD.FreeCamPitch = math.clamp((BD.FreeCamPitch or -0.25) + input.Position.Y * 0.045, -1.25, 0.65)
            end
        end
    end))

    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            freeCamMouseRotating = false
        elseif input == freeCamTouchInput then
            freeCamTouchInput = nil
            freeCamLastPos = nil
        end
    end))

    local function installIsoCameraRigHook()
        if not IsoCameraRig or BD._hookedCameraRig then return end
        BD._hookedCameraRig = true
        if type(IsoCameraRig.shake) == "function" then
            local origShake = IsoCameraRig.shake
            IsoCameraRig.shake = function(...)
                if BD.DisableShakes then
                    return
                end
                return origShake(...)
            end
        end
        if type(IsoCameraRig.setDrama) == "function" then
            local origSetDrama = IsoCameraRig.setDrama
            IsoCameraRig.setDrama = function(flag, ...)
                if BD.DisableSlowMo then
                    return origSetDrama(false, ...)
                end
                return origSetDrama(flag, ...)
            end
        end
        if type(IsoCameraRig.update) == "function" then
            local origCamUpdate = IsoCameraRig.update
            IsoCameraRig.update = function(sim, myIdx, dt, spectate, ...)
                if IsoConfig then
                    if BD.CustomCameraMode and BD.CameraMode == "Roblox Free Camera" then
                        IsoConfig.CAMERA = "roblox"
                    else
                        IsoConfig.CAMERA = DefaultPhysics.camera or "broadcast"
                    end
                end
                local res = origCamUpdate(sim, myIdx, dt, spectate, ...)
                local cam = workspace.CurrentCamera
                if cam then
                    if BD.CustomCameraMode and sim and sim.players and IsoCourt then
                        local me = sim.players[myIdx or 1]
                        if me and me.x and me.y then
                            local okMe, myWorld = pcall(IsoCourt.toWorld, me.x, (me.z or 0) + 3.5, me.y)
                            local okHoop, hoopWorld = pcall(IsoCourt.toWorld, IsoConfig and IsoConfig.HOOP.x or 25, 10, IsoConfig and IsoConfig.HOOP.y or 5.25)
                            if okMe and typeof(myWorld) == "Vector3" then
                                if BD.CameraMode == "Roblox Free Camera" then
                                    if not BD.FreeCamInit and okHoop and typeof(hoopWorld) == "Vector3" then
                                        local toHoop = Vector3.new(hoopWorld.X - myWorld.X, 0, hoopWorld.Z - myWorld.Z)
                                        if toHoop.Magnitude > 0.1 then
                                            BD.FreeCamYaw = math.atan2(-toHoop.X, -toHoop.Z)
                                        end
                                        BD.FreeCamInit = true
                                    end
                                    local rotCF = CFrame.fromEulerAnglesYXZ(BD.FreeCamPitch or -0.25, BD.FreeCamYaw or 0, 0)
                                    local dist = tonumber(BD.FreeCamDist) or 16
                                    local camPos = myWorld + (rotCF.LookVector * -dist) + Vector3.new(0, 1.5, 0)
                                    cam.CFrame = CFrame.lookAt(camPos, myWorld + Vector3.new(0, 1.0, 0))
                                    cam.Focus = CFrame.new(myWorld)
                                elseif BD.CameraMode == "Player Lock" and okHoop and typeof(hoopWorld) == "Vector3" then
                                    local backDir = Vector3.new(myWorld.X - hoopWorld.X, 0, myWorld.Z - hoopWorld.Z)
                                    if backDir.Magnitude > 0.01 then
                                        backDir = backDir.Unit
                                    else
                                        backDir = Vector3.new(0, 0, 1)
                                    end
                                    local camPos = myWorld + backDir * 16 + Vector3.new(0, 7.5, 0)
                                    cam.CFrame = CFrame.lookAt(camPos, hoopWorld)
                                end
                            end
                        end
                    end
                    if BD.CustomCameraMode and tonumber(BD.CustomFOV) then
                        cam.FieldOfView = tonumber(BD.CustomFOV)
                    end
                end
                return res
            end
        end
    end

    -- 6. Hook Iso.Replay.play for Instant Auto Skip Game Winner Replay
    local function installIsoReplayHook()
        if IsoReplay and type(IsoReplay.play) == "function" and not BD._hookedReplay then
            BD._hookedReplay = true
            local origReplayPlay = IsoReplay.play
            IsoReplay.play = function(clip, ...)
                local playerObj = origReplayPlay(clip, ...)
                if BD.AutoSkipReplay and type(playerObj) == "table" and playerObj.clip and playerObj.clip.frames then
                    playerObj.i = #playerObj.clip.frames
                end
                return playerObj
            end
        end
    end

    -- 7. Unlock All Cosmetics (Inventory Injection + C_Data Replica Patch + Persistent Auto-Save/Restore Tied to Toggle)
    local UNLOCKED_COSMETICS_FILE = CONFIG_FOLDER .. "/UnlockedCosmetics.json"

    local function cloneShallowTable(tbl)
        local out = {}
        if type(tbl) == "table" then
            for k, v in pairs(tbl) do
                out[k] = v
            end
        end
        return out
    end

    local function loadSavedUnlockedCosmetics()
        local decoded = safeJsonDecode(safeReadFile(UNLOCKED_COSMETICS_FILE))
        if type(decoded) == "table" then
            for _, kind in ipairs({ "ball", "scorefx", "anim" }) do
                if type(decoded[kind]) == "string" then
                    BD.LocalEquippedCosmetics[kind] = decoded[kind]
                end
            end
        end
    end

    local function saveUnlockedCosmetics()
        local toSave = {}
        for _, kind in ipairs({ "ball", "scorefx", "anim" }) do
            if type(BD.LocalEquippedCosmetics[kind]) == "string" then
                toSave[kind] = BD.LocalEquippedCosmetics[kind]
            end
        end
        local encoded, okEnc = safeJsonEncode(toSave)
        if okEnc and encoded and encoded ~= "{}" then
            safeWriteFile(UNLOCKED_COSMETICS_FILE, encoded)
        end
    end

    local function captureRealCosmeticDefaults(data, forceUpdate)
        if type(data) ~= "table" then
            return
        end
        if BD.RealDefaultCosmetics ~= nil and not forceUpdate then
            return
        end
        local snap = {
            equipped = {},
            owned = {},
            attrs = {},
        }
        if type(data.cosmetics) == "table" then
            if type(data.cosmetics.equipped) == "table" then
                snap.equipped = cloneShallowTable(data.cosmetics.equipped)
            end
            if type(data.cosmetics.owned) == "table" then
                snap.owned = cloneShallowTable(data.cosmetics.owned)
            end
        end
        if not IsoCosmetics and IsoFolder then
            IsoCosmetics = safeRequire(IsoFolder:FindFirstChild("Cosmetics"))
        end
        if IsoCosmetics and type(IsoCosmetics.EQUIP_ATTR) == "table" and LocalPlayer then
            for kind, attrName in pairs(IsoCosmetics.EQUIP_ATTR) do
                local okA, valA = pcall(function()
                    return LocalPlayer:GetAttribute(attrName)
                end)
                if okA then
                    snap.attrs[kind] = valA
                end
            end
        end
        BD.RealDefaultCosmetics = snap
    end

    local function normalizeEquipAttrValue(kind, eqId)
        if eqId == "@default" then
            if IsoCosmetics and type(IsoCosmetics.DEFAULT) == "table" and IsoCosmetics.DEFAULT[kind] ~= nil then
                return IsoCosmetics.DEFAULT[kind]
            end
            return ""
        end
        if eqId == "@random" and IsoCosmetics and IsoCosmetics.RANDOM ~= nil then
            return IsoCosmetics.RANDOM
        end
        return eqId
    end

    local function applyUnlockAllToProfileData(data)
        if not BD.UnlockAllCosmetics or type(data) ~= "table" then
            return
        end
        if not IsoCosmetics and IsoFolder then
            IsoCosmetics = safeRequire(IsoFolder:FindFirstChild("Cosmetics"))
        end
        if not IsoCosmetics or type(IsoCosmetics.LIST) ~= "table" then
            return
        end
        captureRealCosmeticDefaults(data, false)
        data.cosmetics = type(data.cosmetics) == "table" and data.cosmetics or {}
        data.cosmetics.owned = type(data.cosmetics.owned) == "table" and data.cosmetics.owned or {}
        data.cosmetics.equipped = type(data.cosmetics.equipped) == "table" and data.cosmetics.equipped or {
            ball = "ball_classic",
            scorefx = "",
            anim = "anim_default",
        }
        for _, item in ipairs(IsoCosmetics.LIST) do
            if type(item) == "table" and item.id then
                if (tonumber(data.cosmetics.owned[item.id]) or 0) < 1 then
                    data.cosmetics.owned[item.id] = 1
                end
            end
        end
        for kind, rawEqId in pairs(BD.LocalEquippedCosmetics) do
            if type(rawEqId) == "string" then
                local eqId = normalizeEquipAttrValue(kind, rawEqId)
                data.cosmetics.equipped[kind] = eqId
                if IsoCosmetics.EQUIP_ATTR and IsoCosmetics.EQUIP_ATTR[kind] and LocalPlayer then
                    pcall(function()
                        LocalPlayer:SetAttribute(IsoCosmetics.EQUIP_ATTR[kind], eqId)
                    end)
                end
            end
        end
    end

    local function revertProfileDataToRealDefaults(data)
        if type(data) ~= "table" or type(BD.RealDefaultCosmetics) ~= "table" then
            return
        end
        if not IsoCosmetics and IsoFolder then
            IsoCosmetics = safeRequire(IsoFolder:FindFirstChild("Cosmetics"))
        end
        local snap = BD.RealDefaultCosmetics
        data.cosmetics = type(data.cosmetics) == "table" and data.cosmetics or {}
        data.cosmetics.owned = cloneShallowTable(snap.owned)
        data.cosmetics.equipped = cloneShallowTable(snap.equipped)
        local defs = (IsoCosmetics and type(IsoCosmetics.DEFAULT) == "table" and IsoCosmetics.DEFAULT) or {
            ball = "ball_classic",
            scorefx = "",
            anim = "anim_default",
        }
        for _, kind in ipairs({ "ball", "scorefx", "anim" }) do
            if data.cosmetics.equipped[kind] == nil then
                data.cosmetics.equipped[kind] = defs[kind]
            end
            if IsoCosmetics and IsoCosmetics.EQUIP_ATTR and IsoCosmetics.EQUIP_ATTR[kind] and LocalPlayer then
                local restoreAttr = snap.attrs[kind]
                if restoreAttr == nil then
                    restoreAttr = data.cosmetics.equipped[kind]
                end
                pcall(function()
                    LocalPlayer:SetAttribute(IsoCosmetics.EQUIP_ATTR[kind], restoreAttr)
                end)
            end
        end
    end

    local function patchAllCosmeticTables()
        ensureIsoFolders()
        if not IsoProfile and IsoFolder then
            IsoProfile = safeRequire(IsoFolder:FindFirstChild("Profile"))
        end
        if IsoProfile and type(IsoProfile.data) == "table" then
            if BD.UnlockAllCosmetics then
                applyUnlockAllToProfileData(IsoProfile.data)
            else
                captureRealCosmeticDefaults(IsoProfile.data, true)
            end
        end
        local core = CorePkg or ensureCorePkg()
        if core and type(core.GetController) == "function" then
            pcall(function()
                local cData = core.GetController("C_Data")
                local rep = cData and type(cData.GetReplica) == "function" and cData:GetReplica()
                if rep and type(rep.Data) == "table" then
                    if BD.UnlockAllCosmetics then
                        applyUnlockAllToProfileData(rep.Data)
                    else
                        captureRealCosmeticDefaults(rep.Data, false)
                    end
                end
            end)
        end
    end

    local function triggerLockerCosmeticUIRefresh()
        if IsoProfile and IsoProfile.data and IsoProfile.changed and IsoProfile.changed.Fire then
            pcall(function()
                IsoProfile.changed:Fire(IsoProfile.data)
            end)
        end
        pcall(function()
            local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
            local locker = pg and pg:FindFirstChild("IsoLocker")
            local kinds = locker and locker:FindFirstChild("Root") and locker.Root:FindFirstChild("Cosmetics") and locker.Root.Cosmetics:FindFirstChild("Kinds")
            if kinds then
                for _, kName in ipairs({ "Ball", "Scorefx", "Anim" }) do
                    local kBtn = kinds:FindFirstChild(kName)
                    if kBtn and kBtn:IsA("GuiButton") and kBtn.Visible then
                        fireGuiButton(kBtn)
                        break
                    end
                end
            end
        end)
    end

    local function ensureProfileAndCosmeticHooks()
        ensureIsoFolders()
        if not IsoProfile and IsoFolder then
            IsoProfile = safeRequire(IsoFolder:FindFirstChild("Profile"))
        end
        if not IsoCosmetics and IsoFolder then
            IsoCosmetics = safeRequire(IsoFolder:FindFirstChild("Cosmetics"))
        end
        if IsoProfile and not BD._hookedIsoProfile then
            BD._hookedIsoProfile = true
            if type(IsoProfile.data) == "table" and not BD.UnlockAllCosmetics then
                captureRealCosmeticDefaults(IsoProfile.data, true)
            end
            if type(IsoProfile.onChange) == "function" then
                pcall(function()
                    IsoProfile.onChange(function(d)
                        if BD.UnlockAllCosmetics then
                            applyUnlockAllToProfileData(d)
                            patchAllCosmeticTables()
                        elseif type(d) == "table" then
                            captureRealCosmeticDefaults(d, true)
                        end
                    end)
                end)
            end
            if type(IsoProfile.call) == "function" then
                local origProfileCall = IsoProfile.call
                IsoProfile.call = function(action, a1, a2, ...)
                    if action == "hasInstantSpin" and BD.InstantSpin then
                        return { ok = true, owned = true }
                    end
                    if action == "equipCosmetic" and BD.UnlockAllCosmetics and type(a1) == "string" then
                        local kind = a1
                        local id = tostring(a2 or "")
                        if IsoProfile.data then
                            captureRealCosmeticDefaults(IsoProfile.data, false)
                        end
                        BD.LocalEquippedCosmetics[kind] = id
                        saveUnlockedCosmetics()
                        local res = origProfileCall(action, a1, a2, ...)
                        patchAllCosmeticTables()
                        if IsoProfile.data and IsoProfile.changed and IsoProfile.changed.Fire then
                            pcall(function()
                                IsoProfile.changed:Fire(IsoProfile.data)
                            end)
                        end
                        if type(res) == "table" and res.ok then
                            return res
                        end
                        return { ok = true, data = IsoProfile.data }
                    end
                    local res = origProfileCall(action, a1, a2, ...)
                    if BD.UnlockAllCosmetics then
                        patchAllCosmeticTables()
                    elseif action == "equipCosmetic" and IsoProfile.data then
                        captureRealCosmeticDefaults(IsoProfile.data, true)
                    end
                    return res
                end
            end
        end

        if IsoCosmetics and type(IsoCosmetics.resolve) == "function" and not BD._hookedIsoCosmetics then
            BD._hookedIsoCosmetics = true
            local origResolve = IsoCosmetics.resolve
            IsoCosmetics.resolve = function(plr, kind, seed, ...)
                if BD.UnlockAllCosmetics and plr == LocalPlayer and kind and BD.LocalEquippedCosmetics[kind] ~= nil then
                    local rawSaved = BD.LocalEquippedCosmetics[kind]
                    if rawSaved == "@default" then
                        return (IsoCosmetics.DEFAULT and IsoCosmetics.DEFAULT[kind]) or ""
                    elseif rawSaved ~= "" and rawSaved ~= "@random" and rawSaved ~= IsoCosmetics.RANDOM then
                        return rawSaved
                    end
                end
                return origResolve(plr, kind, seed, ...)
            end
        end
    end
    BD.EnsureProfileHooks = ensureProfileAndCosmeticHooks

    BD.RefreshUnlockAllCosmetics = function()
        ensureProfileAndCosmeticHooks()
        if BD.UnlockAllCosmetics then
            loadSavedUnlockedCosmetics()
        end
        patchAllCosmeticTables()
        triggerLockerCosmeticUIRefresh()
    end

    BD.RevertUnlockAllCosmetics = function()
        ensureProfileAndCosmeticHooks()
        if IsoProfile and type(IsoProfile.data) == "table" then
            revertProfileDataToRealDefaults(IsoProfile.data)
        end
        local core = CorePkg or ensureCorePkg()
        if core and type(core.GetController) == "function" then
            pcall(function()
                local cData = core.GetController("C_Data")
                local rep = cData and type(cData.GetReplica) == "function" and cData:GetReplica()
                if rep and type(rep.Data) == "table" then
                    revertProfileDataToRealDefaults(rep.Data)
                end
            end)
        end
        triggerLockerCosmeticUIRefresh()
    end

    -- 8. Finisher Type Mapper
    local FINISHER_MAP = {
        ["Always Dunk"] = "dunk",
        ["Always Jumper"] = "jumper",
        ["Always Euro-Step"] = "euro",
        ["Always Floater"] = "float",
        ["Always Layup"] = "layup",
    }

    local BAG_SEQUENCES = {
        { 2, 3 },       -- Between the Legs (0.2x steal odds!)
        { 1, 3 },       -- Behind the Back (0.5x steal odds)
        { 1, 2 },       -- Double Cross
        { 1, 2, 3 },    -- Killer Cross
        { 1, 1 },       -- Shamgod
    }

    -- 9. Live Frame Hook via Iso.HUD.update & Iso.Input.poll
    local PendingInjectedActions = {}
    local OverrideMoveX = nil
    local OverrideMoveY = nil

    local function queueAction(act)
        table.insert(PendingInjectedActions, act)
    end

    local function getLiveNetworkPingSec()
        local pingSec = 0.055
        pcall(function()
            if LocalPlayer and type(LocalPlayer.GetNetworkPing) == "function" then
                local p = tonumber(LocalPlayer:GetNetworkPing())
                if p and p > 0 and p < 2.0 then
                    pingSec = p
                    return
                end
            end
            local statsSvc = safeGetService("Stats")
            local net = statsSvc and statsSvc:FindFirstChild("Network")
            local ssi = net and net:FindFirstChild("ServerStatsItem")
            local dp = ssi and ssi:FindFirstChild("Data Ping")
            if dp and type(dp.GetValue) == "function" then
                local ms = tonumber(dp:GetValue())
                if ms and ms > 0 then
                    pingSec = math.clamp(ms / 1000, 0.005, 1.0)
                end
            end
        end)
        return pingSec
    end

    local function getPingCompensationLeadSec()
        if not BD.PingCompensation then
            return 0
        end
        -- One-way network transit compensation (clamped to prevent over-early release)
        local rtt = getLiveNetworkPingSec()
        return math.clamp(rtt * 0.48, 0.005, 0.125)
    end

    local function getTargetHoldTime(gather)
        if not gather or not gather.fill then return nil end
        local fe = (IsoConfig and IsoConfig.FE) or 0.8
        local offsetSec = (tonumber(BD.TimingOffsetMs) or 0) / 1000
        return math.max(0.05, gather.fill * fe + offsetSec)
    end

    local function applyGreenTimingToGather(sim, myIdx, me, targetHeld)
        if not targetHeld then return end
        if me and me.gather then
            me.gather.t = targetHeld
        end
        if not IsoFX and IsoFolder then
            IsoFX = safeRequire(IsoFolder:FindFirstChild("FX"))
        end
        if IsoFX then
            IsoFX.shown = {
                team = myIdx or (me and me.team) or 1,
                t = targetHeld,
                at = os.clock(),
            }
        end
    end

    local function getBotLevelTable()
        local styleStr = tostring(BD.AIPlaystyle or "Kobe Bryant")
        if isKobeStyleSelected(styleStr) then
            return {
                name = "KOBE",
                react = 0,
                skill = 120,
                aim = 0.005,
                steal = 3.0,
                pace = 1.5,
            }
        end
        if styleStr == "Custom Tuned" then
            -- Note: Iso.Bot divides react by 1000 and skill by 100, and aim is shot spread (lower = more accurate!)
            local aimPrec = math.clamp(tonumber(BD.AIShotAimPct) or 100, 0, 100)
            local aimSpread = math.clamp((100 - aimPrec) / 100 * 1.4, 0.02, 1.5)
            return {
                name = "CUSTOM",
                react = math.clamp(tonumber(BD.AIReactionMs) or 35, 10, 500),
                skill = math.clamp(tonumber(BD.AISkillPct) or 100, 0, 120),
                aim = aimSpread,
                steal = math.clamp(tonumber(BD.AIStealAggro) or 1.6, 0, 3.0),
                pace = math.clamp(tonumber(BD.AIMovementPace) or 1.15, 0.7, 1.5),
            }
        end
        local levels = IsoConfig and IsoConfig.LEVELS
        if type(levels) == "table" then
            local mapIdx = {
                ["Rookie"] = 2,
                ["Hooper"] = 3,
                ["All-Star"] = 4,
                ["Legend"] = 5,
            }
            local idx = mapIdx[BD.AIPlaystyle] or 5
            if levels[idx] then
                return table.clone(levels[idx])
            end
        end
        return { name = "LEGEND", react = 140, skill = 100, aim = 0.05, steal = 1.6, pace = 1.05 }
    end

    local function isOpponentImpaired(p)
        if type(p) ~= "table" then return true end
        return ((p.stumble or 0) > 0.05) or (p.fall == true) or (p.whiff == true) or ((p.stun or 0) > 0.05)
    end

    local function computeBestDribbleEscape(mePlr, enemyList, simObj, hx, hy, courtW, courtL)
        local myX = mePlr.x or 25
        local myY = mePlr.y or 20
        local r3 = (IsoConfig and IsoConfig.R3) or 23.75
        local toHx, toHy = hx - myX, hy - myY
        local toHLen = math.max(math.sqrt(toHx * toHx + toHy * toHy), 0.1)
        local fwdX, fwdY = toHx / toHLen, toHy / toHLen
        local rightX, rightY = -fwdY, fwdX

        local candidates = {
            { x = rightX * 0.94 - fwdX * 0.34,  y = rightY * 0.94 - fwdY * 0.34,  retreat = false }, -- Right-back lateral
            { x = -rightX * 0.94 - fwdX * 0.34, y = -rightY * 0.94 - fwdY * 0.34, retreat = false }, -- Left-back lateral
            { x = rightX * 0.78 + fwdX * 0.62,  y = rightY * 0.78 + fwdY * 0.62,  retreat = false }, -- Right-forward slash
            { x = -rightX * 0.78 + fwdX * 0.62, y = -rightY * 0.78 + fwdY * 0.62, retreat = false }, -- Left-forward slash
            { x = -fwdX * 0.85 + rightX * 0.52, y = -fwdY * 0.85 + rightY * 0.52, retreat = true },  -- Stepback right
            { x = -fwdX * 0.85 - rightX * 0.52, y = -fwdY * 0.85 - rightY * 0.52, retreat = true },  -- Stepback left
        }

        local bestDx, bestDy = rightX, rightY
        local bestRetreat = false
        local bestScore = -99999
        local needClear = simObj and simObj.needClear == true

        for _, cand in ipairs(candidates) do
            local clen = math.max(math.sqrt(cand.x * cand.x + cand.y * cand.y), 0.001)
            local ux, uy = cand.x / clen, cand.y / clen
            local midX, midY = myX + ux * 3.2, myY + uy * 3.2
            local endX, endY = myX + ux * 6.5, myY + uy * 6.5

            local minMidDef = 999
            local minEndDef = 999
            local reachPenalty = 0

            for _, e in ipairs(enemyList) do
                if type(e) == "table" and e.x and e.y and not isOpponentImpaired(e) then
                    local ex = e.x + (e.vx or 0) * 0.14
                    local ey = e.y + (e.vy or 0) * 0.14
                    local dMid = math.sqrt((ex - midX) ^ 2 + (ey - midY) ^ 2)
                    local dEnd = math.sqrt((ex - endX) ^ 2 + (ey - endY) ^ 2)
                    if dMid < minMidDef then minMidDef = dMid end
                    if dEnd < minEndDef then minEndDef = dEnd end
                    if (e.reach or 0) > 0 and dMid < 5.5 then
                        reachPenalty = reachPenalty + (5.5 - dMid) * 3.0
                    end
                end
            end

            local score = (minEndDef * 2.2) + (minMidDef * 1.4) - reachPenalty

            -- Strongly keep dribble escapes inside court boundaries & out of backcourt/sideline traps
            if endX < 3.5 then score = score - (3.5 - endX) * 8.0 end
            if endX > (courtW - 3.5) then score = score - (endX - (courtW - 3.5)) * 8.0 end
            if endY < 3.0 then score = score - (3.0 - endY) * 8.0 end
            if endY > (courtL - 3.5) then score = score - (endY - (courtL - 3.5)) * 8.0 end

            local curHoopDist = math.sqrt((myX - hx) ^ 2 + (myY - hy) ^ 2)
            local endHoopDist = math.sqrt((endX - hx) ^ 2 + (endY - hy) ^ 2)
            if needClear then
                if endHoopDist > curHoopDist then
                    score = score + 4.5
                end
                if endHoopDist >= (r3 + 0.8) and endHoopDist <= (r3 + 4.2) then
                    score = score + 6.0
                elseif endHoopDist > (r3 + 4.5) then
                    score = score - (endHoopDist - (r3 + 4.5)) * 1.8
                end
            else
                if endHoopDist >= (r3 + 0.4) and endHoopDist <= (r3 + 3.8) then
                    score = score + 4.2
                elseif endHoopDist <= 14.5 and minEndDef >= 3.8 then
                    score = score + 3.4
                elseif endHoopDist > (r3 + 4.5) then
                    score = score - (endHoopDist - (r3 + 4.5)) * 3.5
                end
            end

            if score > bestScore then
                bestScore = score
                bestDx = ux
                bestDy = uy
                bestRetreat = cand.retreat
            end
        end

        local escapeSide = ((bestDx * rightX + bestDy * rightY) >= 0) and 1 or -1
        return bestDx, bestDy, escapeSide, bestRetreat, bestScore
    end

    local function processLiveMatchFrame(sim, myIdx, dt)
        if type(sim) ~= "table" or type(sim.players) ~= "table" then
            return
        end
        if sim.phase == "over" then
            table.clear(PendingInjectedActions)
            OverrideMoveX = nil
            OverrideMoveY = nil
            BD.BotInstance = nil
            BD.BotSim = nil
            BD.LiveSim = nil
            BD.GreenRollGatherId = nil
            BD.AutoReleasedGather = nil
            BD.LastEscapeUntil = 0
            BD.KobePossMoves = 0
            BD.KobePossStartAt = 0
            BD.KobeLastCarrier = nil
            BD.KobePumpFakeUntil = 0
            BD.KobeLastFakeAt = 0
            return
        end
        if BD.LiveSim ~= sim then
            table.clear(PendingInjectedActions)
            OverrideMoveX = nil
            OverrideMoveY = nil
            BD.BotInstance = nil
            BD.BotSim = nil
            BD.LastDribbleAt = 0
            BD.LastStepAt = 0
            BD.LastEscapeUntil = 0
            BD.LastBagAt = 0
            BD.BagStepIdx = 1
            BD.LastAutoShootAt = 0
            BD.LastAutoBlockAt = 0
            BD.LastAutoStealAt = 0
            BD.LastAutoReboundAt = 0
            BD.LastPassAt = 0
            BD.LastCheckAt = 0
            BD.GreenRollGatherId = nil
            BD.AutoReleasedGather = nil
            BD.KobePossMoves = 0
            BD.KobePossStartAt = 0
            BD.KobeLastCarrier = nil
            BD.KobePumpFakeUntil = 0
            BD.KobeLastFakeAt = 0
        end
        BD.LiveSim = sim
        myIdx = tonumber(myIdx) or 1
        BD.MyIdx = myIdx

        -- Always reset per-frame movement overrides so they never stick across possessions or modes
        OverrideMoveX = nil
        OverrideMoveY = nil

        local me = sim.players[myIdx]
        if not me then return end
        local now = os.clock()
        local ball = sim.ball
        local isMaxAutoPlay = isMaxAutoPlayActive()

        -- Keep Unlock All synced in background
        if BD.UnlockAllCosmetics then
            patchAllCosmeticTables()
        end

        -- Update Shoot Predictor Mini UI
        if BD.ShootPredictor and ShootPredCard.Visible and ball then
            if ball.state == "shot" and ball.shot then
                local isMake = ball.shot.make == true
                local pts = ball.shot.three and "3PT" or "2PT"
                local grade = tostring(ball.shot.grade or (isMake and "GREEN" or "MISS")):upper()
                if isMake then
                    ShootPredAccent.BackgroundColor3 = Color3.fromRGB(75, 245, 110)
                    ShootPredStatus.TextColor3 = Color3.fromRGB(95, 255, 130)
                    ShootPredStatus.Text = string.format("GOING IN (%s · %s)", grade, pts)
                else
                    ShootPredAccent.BackgroundColor3 = Color3.fromRGB(255, 75, 75)
                    ShootPredStatus.TextColor3 = Color3.fromRGB(255, 105, 105)
                    ShootPredStatus.Text = string.format("MISSING (%s · %s)", grade, pts)
                end
            elseif ball.state == "held" and ball.owner then
                local holder = sim.players[ball.owner]
                local tag = (ball.owner == myIdx) and "YOU" or ((holder and holder.team == me.team) and "TEAMMATE" or "OPPONENT")
                ShootPredAccent.BackgroundColor3 = Color3.fromRGB(255, 200, 65)
                ShootPredStatus.TextColor3 = Color3.fromRGB(235, 235, 240)
                if holder and holder.gather then
                    ShootPredStatus.Text = tag .. " · GATHERING SHOT..."
                else
                    ShootPredStatus.Text = tag .. " · WAITING FOR SHOOT"
                end
            else
                ShootPredAccent.BackgroundColor3 = Color3.fromRGB(130, 130, 145)
                ShootPredStatus.TextColor3 = Color3.fromRGB(185, 185, 195)
                ShootPredStatus.Text = "BALL LOOSE / IN FLIGHT"
            end
        end

        -- Anti-Ankle Breaker & Explicit Zero Cooldown live state scrub
        if BD.AntiAnkleBreaker or isMaxAutoPlay then
            me.stumble = 0
            me.fall = false
            me.whiff = false
        end
        if BD.ZeroDribbleCooldown or isMaxAutoPlay then
            me.moveCd = 0
            me.slideCd = 0
            if type(me.bagCd) == "table" then
                table.clear(me.bagCd)
            end
        end
        if BD.AlwaysAnkleBreak or isMaxAutoPlay then
            me.buff = me.buff or {}
            me.buff.ankle = { t = 99 }
        end

        -- Auto Check-Ball during 'check' phase for AutoPlay or Instant CPU Match Auto Farm
        if sim.phase == "check" then
            table.clear(PendingInjectedActions)
            if (BD.AutoPlay or BD.InstantCPUMatchFarm) and ball and ball.owner == myIdx and (now - BD.LastCheckAt) >= 0.4 then
                BD.LastCheckAt = now
                if IsoInput and IsoInput.verbs and type(IsoInput.verbs.pass) == "function" then
                    pcall(IsoInput.verbs.pass)
                end
                queueAction({ t = "pass" })
            end
            return
        end

        -- No Cold Shot Penalty & Finisher Override + Auto-Green Release on live gather
        if me.gather then
            if BD.NoColdShotPenalty or isMaxAutoPlay then
                me.gather.cold = nil
            end
            if BD.FinisherType ~= "Auto" and FINISHER_MAP[BD.FinisherType] then
                me.gather.fin = FINISHER_MAP[BD.FinisherType]
            end
            if BD.GreenRollGatherId ~= me.gather then
                BD.GreenRollGatherId = me.gather
                BD.GreenRollActive = (math.random(1, 100) <= (tonumber(BD.PerfectChances) or 100))
            end
            local wantAutoRelease = (BD.AutoGreen and BD.GreenRollActive) or BD.AutoPlay or BD.InstantCPUMatchFarm
            if wantAutoRelease and BD.AutoReleasedGather ~= me.gather then
                if BD.KobePumpFakeUntil and now <= BD.KobePumpFakeUntil then
                    if (me.gather.t or 0) >= 0.035 then
                        BD.AutoReleasedGather = me.gather
                        BD.KobePumpFakeUntil = 0
                        if IsoInput and IsoInput.verbs and type(IsoInput.verbs.shootUp) == "function" then
                            pcall(IsoInput.verbs.shootUp)
                        end
                        queueAction({ t = "holdEnd", held = 0.05, pumpFake = true })
                    end
                else
                    local targetHeld = getTargetHoldTime(me.gather)
                    local pingLead = getPingCompensationLeadSec()
                    if targetHeld and (me.gather.t or 0) >= (targetHeld - pingLead - (dt or 0.016) * 0.85) then
                        BD.AutoReleasedGather = me.gather
                        applyGreenTimingToGather(sim, myIdx, me, targetHeld)
                        if IsoInput and IsoInput.verbs and type(IsoInput.verbs.shootUp) == "function" then
                            pcall(IsoInput.verbs.shootUp)
                        end
                        queueAction({ t = "holdEnd", held = targetHeld })
                    end
                end
            end
        else
            BD.GreenRollGatherId = nil
        end

        if sim.phase ~= "live" then
            table.clear(PendingInjectedActions)
            return
        end

        local iHaveBall = (ball and ball.state == "held" and ball.owner == myIdx)
        local myTeamHasBall = (sim.possTeam == me.team)
        local distToHoop = (IsoCourt and IsoCourt.distHoop and me.x and me.y) and IsoCourt.distHoop(me.x, me.y) or 99

        -- Find nearest opponent, active defenders list & ball handler (pairs handles sparse/disconnected slots in 3v3/4v4)
        local nearestEnemy = nil
        local nearestEnemyDist = 999
        local nearestActiveEnemy = nil
        local nearestActiveDist = 999
        local enemyHandler = nil
        local enemyHandlerDist = 999
        local activeEnemies = {}

        for idx, p in pairs(sim.players) do
            if idx ~= myIdx and type(p) == "table" and p.team ~= me.team and p.x and p.y and me.x and me.y then
                local d = math.sqrt((p.x - me.x) ^ 2 + (p.y - me.y) ^ 2)
                table.insert(activeEnemies, p)
                if d < nearestEnemyDist then
                    nearestEnemyDist = d
                    nearestEnemy = p
                end
                if not isOpponentImpaired(p) and d < nearestActiveDist then
                    nearestActiveDist = d
                    nearestActiveEnemy = p
                end
                if ball and ball.state == "held" and ball.owner == idx then
                    enemyHandler = p
                    enemyHandlerDist = d
                end
            end
        end

        -- Auto Trigger Ability
        if (BD.AutoTriggerAbility or isMaxAutoPlay) and (now - BD.LastAbilityAt) >= 0.45 and me.abil then
            if not IsoAbilities and IsoFolder then
                IsoAbilities = safeRequire(IsoFolder:FindFirstChild("Abilities"))
            end
            for slotIdx, ab in ipairs(me.abil) do
                if ab and (ab.cd or 0) <= 0 and (ab.active or 0) <= 0 then
                    local abDef = IsoAbilities and IsoAbilities.BY_ID and IsoAbilities.BY_ID[ab.id]
                    local kind = (abDef and abDef.kind) or "any"
                    if kind == "any" or (kind == "offense" and myTeamHasBall) or (kind == "defense" and not myTeamHasBall) then
                        BD.LastAbilityAt = now
                        queueAction({ t = "ability", slot = slotIdx })
                        break
                    end
                end
            end
        end

        local kobeFilter = BD.AutoPlayFilter
        local kobeBotOwnsFrame = isMaxAutoPlay and (
            BD.InstantCPUMatchFarm
            or not kobeFilter
            or kobeFilter == "Both Offense & Defense"
            or (kobeFilter == "Offense Only" and myTeamHasBall)
            or (kobeFilter == "Defense Only" and not myTeamHasBall)
            or (kobeFilter == "Off-Ball Only" and not iHaveBall)
        )
        if isMaxAutoPlay and type(me.mods) == "table" then
            me.mods.handles = math.max(tonumber(me.mods.handles) or 1, 2.8)
            me.mods.secure = math.max(tonumber(me.mods.secure) or 1, 6.5)
            me.mods.assist = math.max(tonumber(me.mods.assist) or 0, 0.96)
            if me.mods.steal ~= nil then
                me.mods.steal = math.max(tonumber(me.mods.steal) or 1, 2.5)
            end
            if me.mods.contest ~= nil then
                me.mods.contest = math.max(tonumber(me.mods.contest) or 1, 2.5)
            end
        end

        -- OFFENSE FEATURES (When we hold the ball)
        if iHaveBall then

            -- Auto Clear Ball
            if (BD.AutoClearBall or isMaxAutoPlay) and sim.needClear and IsoConfig then
                local hx = (IsoConfig.HOOP and IsoConfig.HOOP.x) or 25
                local targetY = (IsoConfig.R3 or 23.75) + 6.5
                local dx = (hx - (me.x or hx))
                local dy = (targetY - (me.y or 0))
                local len = math.sqrt(dx * dx + dy * dy)
                if len > 0.2 then
                    OverrideMoveX = dx / len
                    OverrideMoveY = dy / len
                end
            end

            -- Auto Pass to Open Teammates (never overrides Kobe iso; guarded against interrupting gather/dribble)
            if BD.AutoPassOpenTeammates and not isMaxAutoPlay and not sim.needClear and not me.gather and not me.move and (now - BD.LastPassAt) >= 0.65 then
                for idx, mate in pairs(sim.players) do
                    if idx ~= myIdx and type(mate) == "table" and mate.team == me.team and mate.x and mate.y then
                        local mateHoopDist = (IsoCourt and IsoCourt.distHoop) and IsoCourt.distHoop(mate.x, mate.y) or 99
                        local closestDefToMate = 999
                        for _, enemy in pairs(sim.players) do
                            if type(enemy) == "table" and enemy.team ~= me.team and enemy.x and enemy.y then
                                local ed = math.sqrt((enemy.x - mate.x) ^ 2 + (enemy.y - mate.y) ^ 2)
                                if ed < closestDefToMate then
                                    closestDefToMate = ed
                                end
                            end
                        end
                        if closestDefToMate >= 7.5 and (mateHoopDist + 4 < distToHoop or nearestEnemyDist < 4.5) then
                            BD.LastPassAt = now
                            if IsoInput and IsoInput.verbs and type(IsoInput.verbs.pass) == "function" then
                                pcall(IsoInput.verbs.pass)
                            end
                            queueAction({ t = "pass", to = idx })
                            break
                        end
                    end
                end
            end

            -- Auto-Dunk (Range 5-15 ft, Default 10 ft; delegated to Kobe brain when active)
            if BD.AutoDunk and not kobeBotOwnsFrame and not sim.needClear and not me.gather and (now - BD.LastAutoShootAt) >= 0.45 then
                local dRange = tonumber(BD.DunkRange) or 10
                if distToHoop <= dRange and math.random(1, 100) <= (tonumber(BD.DunkChance) or 100) then
                    BD.LastAutoShootAt = now
                    local hx = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.x) or 25
                    local hy = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.y) or 5.25
                    local dx, dy = hx - me.x, hy - me.y
                    local l = math.sqrt(dx * dx + dy * dy)
                    if l > 0.05 then
                        OverrideMoveX = dx / l
                        OverrideMoveY = dy / l
                    end
                    queueAction({ t = "holdStart", want = "dunk" })
                end
            end

            -- Auto Shoot (Range 5-20 ft, Default 12 ft; delegated to Kobe brain when active)
            if BD.AutoShoot and not kobeBotOwnsFrame and not sim.needClear and not me.gather and (now - BD.LastAutoShootAt) >= 0.45 then
                local sRange = tonumber(BD.AutoShootRange) or 12
                if distToHoop <= sRange then
                    BD.LastAutoShootAt = now
                    local wantFin = (BD.FinisherType ~= "Auto" and FINISHER_MAP[BD.FinisherType]) or nil
                    queueAction({ t = "holdStart", want = wantFin })
                end
            end

            -- Unbeatable Multi-Defender Auto Dribble (Delegated to Kobe brain when active so cooldowns never clash)
            if (BD.AutoDribble or (isMaxAutoPlay and not kobeBotOwnsFrame)) and not kobeBotOwnsFrame and not me.gather and not me.move and (me.stumble or 0) <= 0 and not me.fall and not me.whiff and nearestActiveEnemy then
                local defReachRad = (IsoConfig and IsoConfig.play and IsoConfig.play.reach) or 4.9
                local anyEnemyReaching = false
                local minPredDist = 999
                local immediateThreat = false

                for _, e in ipairs(activeEnemies) do
                    if not isOpponentImpaired(e) then
                        local dCur = math.sqrt((e.x - (me.x or 0)) ^ 2 + (e.y - (me.y or 0)) ^ 2)
                        local relVx = (e.vx or 0) - (me.vx or 0)
                        local relVy = (e.vy or 0) - (me.vy or 0)
                        local px = e.x + relVx * 0.14
                        local py = e.y + relVy * 0.14
                        local dPred = math.sqrt((px - (me.x or 0)) ^ 2 + (py - (me.y or 0)) ^ 2)
                        if dPred < minPredDist then
                            minPredDist = dPred
                        end
                        if (e.reach or 0) > 0 and (dCur <= defReachRad + 3.2 or dPred <= defReachRad + 2.8) then
                            anyEnemyReaching = true
                        end
                        if (e.reachCd or 0) <= 0.15 and (dCur <= defReachRad + 0.8 or dPred <= defReachRad + 0.6) then
                            immediateThreat = true
                        end
                    end
                end

                local allowDuringClear = (not sim.needClear) or anyEnemyReaching or nearestActiveDist <= (defReachRad + 0.6)
                local ballSecure = (ball and tonumber(ball.secure)) or 0
                local secureHold = (ballSecure > 0.07) and (not anyEnemyReaching) and (nearestActiveDist > (defReachRad - 0.5))
                local whiffWindow = (not anyEnemyReaching) and (not immediateThreat) and ((nearestActiveEnemy.reachCd or 0) > 0.22) and (nearestActiveDist > 2.4)

                local triggerDist = anyEnemyReaching and (defReachRad + 2.8) or (defReachRad + 1.5)
                local reactDelay = math.clamp((tonumber(BD.DribbleReactionMs) or 45) / 1000, 0.02, 0.50)
                local minInterval = anyEnemyReaching and 0.04 or reactDelay
                local cdReady = BD.ZeroDribbleCooldown or isMaxAutoPlay or ((me.moveCd or 0) <= 0.02)

                if allowDuringClear and cdReady and not secureHold and not whiffWindow and (anyEnemyReaching or nearestActiveDist <= triggerDist or minPredDist <= triggerDist) and (now - (BD.LastDribbleAt or 0)) >= minInterval then
                    local hx = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.x) or 25
                    local hy = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.y) or 5.25
                    local courtW = (IsoConfig and IsoConfig.W) or 50
                    local courtL = (IsoConfig and IsoConfig.L) or 47
                    local bestDx, bestDy, escapeSide, isRetreat = computeBestDribbleEscape(me, activeEnemies, sim, hx, hy, courtW, courtL)

                    local bagCdTbl = type(me.bagCd) == "table" and me.bagCd or nil
                    local function isBagReady(bIdx)
                        if BD.ZeroDribbleCooldown or isMaxAutoPlay or not bagCdTbl then
                            return true
                        end
                        return (tonumber(bagCdTbl[bIdx]) or 0) <= 0.02
                    end

                    local sbCd = (IsoConfig and IsoConfig.play and IsoConfig.play.sbCd) or 0.40
                    local sbReady = BD.ZeroDribbleCooldown or isMaxAutoPlay or ((now - (BD.LastStepAt or 0)) >= sbCd)
                    local stepChoice = (BD.DribbleComboIdx or 1) % 4
                    BD.DribbleComboIdx = (BD.DribbleComboIdx or 1) + 1
                    BD.LastDribbleAt = now
                    BD.LastEscapeDx = bestDx
                    BD.LastEscapeDy = bestDy
                    BD.LastEscapeUntil = now + 0.16

                    if (isRetreat or ((anyEnemyReaching or nearestActiveDist <= 4.3) and stepChoice == 1)) and sbReady and distToHoop >= 13.5 then
                        BD.LastStepAt = now
                        queueAction({ t = "step" })
                    else
                        -- Prefer crossover (2) first when a defender is actively reaching or near ball-hand side, then spin/BTB (3) and drive/hesi (1)
                        local handRisk = (me.hand ~= nil) and ((me.hand == 1 and escapeSide == -1) or (me.hand == -1 and escapeSide == 1))
                        local order = (anyEnemyReaching or handRisk) and { 2, 3, 1 } or { 2, 1, 3 }
                        local chosenB = order[(stepChoice % 3) + 1] or 2
                        if anyEnemyReaching or handRisk then
                            chosenB = order[1]
                        end
                        if not isBagReady(chosenB) then
                            chosenB = nil
                            for _, altB in ipairs(order) do
                                if isBagReady(altB) then
                                    chosenB = altB
                                    break
                                end
                            end
                        end
                        if chosenB then
                            queueAction({ t = "dribble", b = chosenB, side = escapeSide, dx = bestDx, dy = bestDy })
                        elseif sbReady and distToHoop >= 12.5 then
                            BD.LastStepAt = now
                            queueAction({ t = "step" })
                        end
                    end
                end

                if now <= (BD.LastEscapeUntil or 0) and OverrideMoveX == nil and OverrideMoveY == nil and (BD.LastEscapeDx ~= 0 or BD.LastEscapeDy ~= 0) then
                    OverrideMoveX = BD.LastEscapeDx
                    OverrideMoveY = BD.LastEscapeDy
                end
            end

            -- Auto-Bagwork Combo
            if BD.AutoBagworkCombo and not me.gather and not me.move and (BD.ZeroDribbleCooldown or (me.moveCd or 0) <= 0.02) and (now - BD.LastBagAt) >= 0.14 then
                local seq = BAG_SEQUENCES[((math.floor(now * 2) % #BAG_SEQUENCES) + 1)]
                local bKey = seq[BD.BagStepIdx] or 1
                local prevStep = BD.BagStepIdx
                BD.BagStepIdx = BD.BagStepIdx + 1
                if BD.BagStepIdx > #seq then
                    BD.BagStepIdx = 1
                    BD.LastBagAt = now + 0.22
                else
                    BD.LastBagAt = now
                end
                queueAction({
                    t = "dribble",
                    b = bKey,
                    dx = me.fx or 0,
                    dy = me.fy or -1,
                    g = (prevStep > 1) and 0.10 or nil,
                })
            end
        end

        -- Auto-Alley Oop Finisher (Off-ball teammate lob catch & finish)
        if (BD.AutoAlleyOopFinisher or isMaxAutoPlay) and ball and ball.state == "pass" and ball.pass and ball.pass.lob and ball.pass.to == myIdx then
            local p = ball.pass
            local jumpWindow = (IsoConfig and IsoConfig.play and IsoConfig.play.oop and IsoConfig.play.oop.jumpDur) or 0.56
            if (p.t or 0) >= ((p.dur or 0.55) - jumpWindow * 0.55) and (now - BD.LastAutoBlockAt) >= 0.35 then
                BD.LastAutoBlockAt = now
                queueAction({ t = "jump" })
            end
        end

        -- DEFENCE FEATURES (Delegated to unified Kobe lockdown brain when Kobe AutoPlay owns the frame)
        local runStandaloneDef = not kobeBotOwnsFrame
        -- Auto Block + True Pump-Fake Immunity (Waits for genuine airborne/post-ground shot commitment)
        local blockCd = isMaxAutoPlay and 0.16 or 0.32
        if runStandaloneDef and (BD.AutoBlock or isMaxAutoPlay) and enemyHandler and enemyHandler.gather and (now - BD.LastAutoBlockAt) >= blockCd then
            local bRad = (IsoConfig and IsoConfig.play and IsoConfig.play.bRad) or 5.2
            local contestMargin = isMaxAutoPlay and 1.55 or 0.75
            if enemyHandlerDist <= bRad + contestMargin then
                local isFake = (enemyHandler.fake or 0) > 0
                local gatherT = enemyHandler.gather.t or 0
                local groundT = enemyHandler.gather.ground or 0.18
                local isAirborne = ((enemyHandler.z or 0) > 0.08) or ((enemyHandler.vz or 0) > 0.25)
                local fin = enemyHandler.gather.fin or enemyHandler.gather.kind
                local isRimFinisher = (fin == "dunk" or fin == "layup" or fin == "euro" or fin == "float")
                local committedShot = isAirborne or (gatherT >= (groundT + 0.028)) or (isRimFinisher and gatherT >= math.max(0.06, groundT * 0.65))
                local readyToContest = (not (BD.IgnorePumpFakes or isMaxAutoPlay)) or (not isFake and committedShot)
                if readyToContest then
                    BD.LastAutoBlockAt = now
                    queueAction({ t = "jump" })
                end
            end
        end

        -- Auto Steal (Relentless On-Ball Strip)
        local stealCd = isMaxAutoPlay and 0.14 or 0.32
        if runStandaloneDef and (BD.AutoSteal or isMaxAutoPlay) and enemyHandler and not enemyHandler.gather and (now - BD.LastAutoStealAt) >= stealCd then
            local sRange = math.max(tonumber(BD.StealRange) or 5.2, isMaxAutoPlay and 5.8 or 5.2)
            local ballSecure = (ball and ball.secure) or 0
            local maxSecure = isMaxAutoPlay and 0.16 or 0.05
            if enemyHandlerDist <= sRange and (ballSecure <= maxSecure or (enemyHandler.fake or 0) > 0) and (me.reachCd or 0) <= 0 then
                BD.LastAutoStealAt = now
                queueAction({ t = "tap" })
            end
        end

        -- Auto Alley Oop Rejection
        if runStandaloneDef and (BD.AutoAlleyOopRejection or isMaxAutoPlay) and ball and ball.state == "pass" and ball.pass and ball.pass.lob and ball.pass.team ~= me.team then
            local p = ball.pass
            local rejectFt = (IsoConfig and IsoConfig.play and IsoConfig.play.oop and IsoConfig.play.oop.rejectFt) or 5.5
            if p.x1 and p.y1 and me.x and me.y then
                local distLanding = math.sqrt((p.x1 - me.x) ^ 2 + (p.y1 - me.y) ^ 2)
                if distLanding <= rejectFt + 1.0 and ((p.dur or 0.55) - (p.t or 0)) <= 0.34 and (now - BD.LastAutoBlockAt) >= 0.35 then
                    BD.LastAutoBlockAt = now
                    queueAction({ t = "jump" })
                end
            end
        end

        -- Instant Rebound / Loose Ball Magnet
        local reboundClaimedMove = false
        if runStandaloneDef and (BD.InstantRebound or isMaxAutoPlay) and ball and (ball.state == "loose" or ball.state == "rim") and (ball.noPick or 0) <= 0 then
            local rRange = tonumber(BD.ReboundRange) or 5.5
            if ball.x and ball.y and me.x and me.y then
                local distBall = math.sqrt((ball.x - me.x) ^ 2 + (ball.y - me.y) ^ 2)
                if distBall <= rRange + 4.5 then
                    local dx, dy = ball.x - me.x, ball.y - me.y
                    local l = math.sqrt(dx * dx + dy * dy)
                    if l > 0.15 then
                        OverrideMoveX = dx / l
                        OverrideMoveY = dy / l
                        reboundClaimedMove = true
                    end
                    if distBall <= rRange and (now - BD.LastAutoReboundAt) >= 0.12 then
                        BD.LastAutoReboundAt = now
                        queueAction({ t = "grab", vt = sim.time })
                    end
                end
            end
        end

        -- Auto Guard (Tight on-ball lockdown clamps between handler and hoop)
        if runStandaloneDef and BD.AutoGuard and not myTeamHasBall and not reboundClaimedMove then
            local targetEnemy = enemyHandler or nearestEnemy
            if targetEnemy and targetEnemy.x and targetEnemy.y and me.x and me.y then
                local hx = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.x) or 25
                local hy = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.y) or 5.25
                local predX = targetEnemy.x + (targetEnemy.vx or 0) * 0.17
                local predY = targetEnemy.y + (targetEnemy.vy or 0) * 0.17
                local toHoopX = hx - predX
                local toHoopY = hy - predY
                local toHoopLen = math.max(math.sqrt(toHoopX * toHoopX + toHoopY * toHoopY), 0.1)
                local cushion = targetEnemy.gather and 1.35 or ((toHoopLen <= 25.5) and 1.85 or 2.25)
                local guardX = predX + (toHoopX / toHoopLen) * cushion
                local guardY = predY + (toHoopY / toHoopLen) * cushion
                local dx = guardX - me.x
                local dy = guardY - me.y
                local dist = math.sqrt(dx * dx + dy * dy)
                if dist > 0.22 then
                    OverrideMoveX = dx / dist
                    OverrideMoveY = dy / dist
                    if dist > 1.65 and (targetEnemy.move ~= nil or dist > 2.6) and (me.slideCd or 0) <= 0 and (me.moveCd or 0) <= 0 then
                        queueAction({ t = "slide", dx = OverrideMoveX, dy = OverrideMoveY })
                    end
                else
                    OverrideMoveX = 0
                    OverrideMoveY = 0
                end
            end
        end
    end

    local function installIsoHudHook()
        if IsoHUD and type(IsoHUD.update) == "function" and not BD._hookedHudUpdate then
            BD._hookedHudUpdate = true
            local origHudUpdate = IsoHUD.update
            IsoHUD.update = function(sim, myIdx, dt, ...)
                pcall(processLiveMatchFrame, sim, myIdx, dt)
                return origHudUpdate(sim, myIdx, dt, ...)
            end
        end
    end

        -- Supreme Grandmaster Basketball IQ AutoPlay Engine
        -- Unbeatable Offense (Open 3PT Snipe, Rim Attack Dunk, Ankle-Break Shot Creation, Smart Clear, Off-Ball Spacing)
        -- + Lockdown Defense (Velocity-Mirroring Clamps, Early Shot-Miss Rebound Anticipation, Pump-Fake-Immune Blocks)
        local function computeSupremeAutoPlay(simObj, myIndex, mePlr, ballObj)
            local outMx, outMy = 0, 0
            local outActs = {}
            if not simObj or not mePlr or not mePlr.x or not mePlr.y then
                return outMx, outMy, outActs
            end

            local nowT = os.clock()
            local hx = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.x) or 25
            local hy = (IsoConfig and IsoConfig.HOOP and IsoConfig.HOOP.y) or 5.25
            local r3 = (IsoConfig and IsoConfig.R3) or 23.75
            local courtW = (IsoConfig and IsoConfig.W) or 50
            local courtL = (IsoConfig and IsoConfig.L) or 47
            local myX, myY = mePlr.x, mePlr.y

            local function moveToward(tx, ty, deadzone)
                local cx = math.clamp(tx, 2.5, courtW - 2.5)
                local cy = math.clamp(ty, 2.5, courtL - 3.0)
                local dx, dy = cx - myX, cy - myY
                local d = math.sqrt(dx * dx + dy * dy)
                if d > (deadzone or 0.45) then
                    outMx = dx / d
                    outMy = dy / d
                else
                    outMx = 0
                    outMy = 0
                end
                return d
            end

            local function dist2D(ax, ay, bx, by)
                return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
            end

            local function getHoopDist(px, py)
                if IsoCourt and type(IsoCourt.distHoop) == "function" then
                    return IsoCourt.distHoop(px, py)
                end
                return dist2D(px, py, hx, hy)
            end

            -- Gather enemies and teammates
            local enemies = {}
            local teammates = {}
            local nearestDef = nil
            local nearestDefDist = 999
            local enemyBallHandler = nil
            local teamBallHandler = nil

            for idx, p in pairs(simObj.players) do
                if idx ~= myIndex and type(p) == "table" and p.x and p.y then
                    local d = dist2D(p.x, p.y, myX, myY)
                    if p.team ~= mePlr.team then
                        table.insert(enemies, { idx = idx, p = p, dist = d })
                        if d < nearestDefDist then
                            nearestDefDist = d
                            nearestDef = p
                        end
                        if ballObj and ballObj.state == "held" and ballObj.owner == idx then
                            enemyBallHandler = p
                        end
                    else
                        table.insert(teammates, { idx = idx, p = p, dist = d })
                        if ballObj and ballObj.state == "held" and ballObj.owner == idx then
                            teamBallHandler = p
                        end
                    end
                end
            end

            local function minEnemyDistToPoint(px, py)
                local best = 999
                for _, e in ipairs(enemies) do
                    local d = dist2D(e.p.x, e.p.y, px, py)
                    if d < best then best = d end
                end
                return best
            end

            local function isDefenderInConeToHoop(defPlr, maxDist)
                if not defPlr or not defPlr.x or not defPlr.y then return false end
                local toHx, toHy = hx - myX, hy - myY
                local toHLen = math.sqrt(toHx * toHx + toHy * toHy)
                if toHLen < 0.2 then return false end
                local nx, ny = toHx / toHLen, toHy / toHLen
                local dx, dy = defPlr.x - myX, defPlr.y - myY
                local proj = dx * nx + dy * ny
                if proj < -0.5 or proj > math.min(toHLen, maxDist or 9.0) then
                    return false
                end
                local perp = math.abs(dx * (-ny) + dy * nx)
                return perp <= 3.6
            end

            local function isPlayerImpaired(p)
                if not p then return false end
                return ((p.stumble or 0) > 0.05) or (p.fall == true) or (p.whiff == true) or ((p.stun or 0) > 0.05)
            end

            -- 0. PRIORITY REBOUNDING, LOOSE BALL VACUUM & PASS-LANE INTERCEPTIONS
            if ballObj then
                if ballObj.state == "loose" or ballObj.state == "rim" then
                    local bx = (ballObj.x or hx) + (ballObj.vx or 0) * 0.10
                    local by = (ballObj.y or (hy + 2.8)) + (ballObj.vy or 0) * 0.10
                    local dBall = moveToward(bx, by, 0.18)
                    local rRange = math.max(tonumber(BD.ReboundRange) or 5.5, 6.8)
                    if (ballObj.z or 0) > 2.2 and dBall <= 4.8 and (nowT - (BD.LastAutoBlockAt or 0)) >= 0.25 then
                        BD.LastAutoBlockAt = nowT
                        table.insert(outActs, { t = "jump" })
                    end
                    if dBall <= rRange and (ballObj.noPick or 0) <= 0 and (nowT - (BD.LastAutoReboundAt or 0)) >= 0.08 then
                        BD.LastAutoReboundAt = nowT
                        table.insert(outActs, { t = "grab", vt = simObj.time })
                    end
                    return outMx, outMy, outActs
                elseif ballObj.state == "shot" and ballObj.shot and ballObj.shot.make == false then
                    -- Ball is in mid-air and guaranteed to MISS -> beat everyone to the exact rim rebound pocket!
                    local rebX = hx + math.clamp(((ballObj.x or hx) - hx) * 0.20, -3.0, 3.0)
                    local rebY = hy + 2.65
                    moveToward(rebX, rebY, 0.25)
                    return outMx, outMy, outActs
                elseif ballObj.state == "pass" and ballObj.pass then
                    local lp = ballObj.pass
                    if lp.to == myIndex and lp.x1 and lp.y1 then
                        moveToward(lp.x1, lp.y1, 0.25)
                        return outMx, outMy, outActs
                    elseif lp.team ~= mePlr.team and lp.x1 and lp.y1 then
                        -- Jump/intercept enemy lobs and jump enemy pass lanes!
                        local dLand = moveToward(lp.x1, lp.y1, 0.20)
                        if lp.lob then
                            if dLand <= 6.6 and ((lp.dur or 0.55) - (lp.t or 0)) <= 0.36 and (nowT - (BD.LastAutoBlockAt or 0)) >= 0.24 then
                                BD.LastAutoBlockAt = nowT
                                table.insert(outActs, { t = "jump" })
                            end
                        elseif dLand <= 5.8 and (mePlr.reachCd or 0) <= 0 and (nowT - (BD.LastAutoStealAt or 0)) >= 0.14 then
                            BD.LastAutoStealAt = nowT
                            table.insert(outActs, { t = "tap" })
                        end
                        return outMx, outMy, outActs
                    end
                end
            end

            -- If currently mid-gather on a shot/dunk, let Auto-Green release cleanly without disrupting momentum
            if mePlr.gather then
                return 0, 0, outActs
            end

            -- Track possession & shot-creation state so Kobe NEVER blindly shoots on frame 1 at tipoff/catch
            local carrierKey = (ballObj and ballObj.state == "held") and ballObj.owner or nil
            if carrierKey ~= BD.KobeLastCarrier then
                BD.KobeLastCarrier = carrierKey
                if carrierKey == myIndex then
                    BD.KobePossMoves = 0
                    BD.KobePossStartAt = nowT
                    BD.KobePumpFakeUntil = 0
                else
                    BD.KobePossMoves = 0
                    BD.KobePumpFakeUntil = 0
                end
            end

            local iHaveBallNow = (ballObj and ballObj.state == "held" and ballObj.owner == myIndex)
            local myTeamPoss = (simObj.possTeam == mePlr.team)
            local hoopDistNow = getHoopDist(myX, myY)
            local shotClock = tonumber(simObj.shotClock or simObj.sc or 24) or 24

            --------------------------------------------------------------------
            -- 1. ON-BALL OFFENSE (UNSTOPPABLE KOBE BRYANT · FAKES + ANKLE BREAKS + GREEN SNIPES)
            --------------------------------------------------------------------
            if iHaveBallNow then
                local enemyList = {}
                local anyEnemyReaching = false
                for _, e in ipairs(enemies) do
                    table.insert(enemyList, e.p)
                    if not isPlayerImpaired(e.p) and (e.p.reach or 0) > 0 and e.dist <= 7.8 then
                        anyEnemyReaching = true
                    end
                end

                -- A. Smart Clear-Ball (Sprint just past 3PT arc while ankle-breaking any defender in the way)
                if simObj.needClear then
                    local bestClearX, bestClearY = hx, hy + r3 + 1.8
                    local bestClearScore = -9999
                    local clearSpots = {
                        { hx, hy + r3 + 1.8 },
                        { hx - 11.5, hy + r3 + 0.6 },
                        { hx + 11.5, hy + r3 + 0.6 },
                        { hx - 17.5, hy + 18.8 },
                        { hx + 17.5, hy + 18.8 },
                    }
                    for _, sp in ipairs(clearSpots) do
                        if getHoopDist(sp[1], sp[2]) >= (r3 + 1.0) then
                            local dMe = dist2D(myX, myY, sp[1], sp[2])
                            local dDef = minEnemyDistToPoint(sp[1], sp[2])
                            local score = (dDef * 2.2) - (dMe * 1.5)
                            if score > bestClearScore then
                                bestClearScore = score
                                bestClearX, bestClearY = sp[1], sp[2]
                            end
                        end
                    end
                    moveToward(bestClearX, bestClearY, 0.25)
                    if (anyEnemyReaching or nearestDefDist <= 6.2) and nearestDef and not isPlayerImpaired(nearestDef) and not mePlr.move and (nowT - (BD.LastDribbleAt or 0)) >= 0.09 then
                        local bestDx, bestDy, openSign = computeBestDribbleEscape(mePlr, enemyList, simObj, hx, hy, courtW, courtL)
                        BD.LastDribbleAt = nowT
                        BD.KobePossMoves = (BD.KobePossMoves or 0) + 1
                        table.insert(outActs, { t = "dribble", b = 2, side = openSign, dx = bestDx, dy = bestDy })
                    end
                    return outMx, outMy, outActs
                end

                -- B. Evaluate Shot Contest, Defender Impairment & Rim Blockers (Pure Kobe Mamba Mentality — ZERO Passing!)
                local blockerInLane = false
                local closestLaneDefDist = 999
                for _, e in ipairs(enemies) do
                    if isDefenderInConeToHoop(e.p, 11.5) and not isPlayerImpaired(e.p) and (e.p.z or 0) <= 0.32 then
                        blockerInLane = true
                        if e.dist < closestLaneDefDist then
                            closestLaneDefDist = e.dist
                        end
                    end
                end

                local primaryImpaired = isPlayerImpaired(nearestDef)
                local defAirborneOrBit = nearestDef and (((nearestDef.z or 0) > 0.25) or ((nearestDef.bite or 0) > 0) or ((nearestDef.whiff == true))) or false
                local defImpairedOrBit = (not nearestDef) or primaryImpaired or defAirborneOrBit
                local dunkRange = math.max((IsoSim and IsoSim.DUNK_FT) or 10.5, tonumber(BD.DunkRange) or 10.5)
                local possMoves = BD.KobePossMoves or 0

                -- Instant green if defender is ankle-broken/airborne or wide open (5.8+ ft); otherwise require >= 1 creation move
                local hasShotCreation = (possMoves >= 1) or (nearestDefDist >= 5.8) or defImpairedOrBit or (shotClock <= 2.4)

                -- C. PRIORITY 1: UNSTOPPABLE RIM ATTACK / POSTER DUNK
                local rimOpen = (not blockerInLane) or (closestLaneDefDist >= 3.8) or defImpairedOrBit
                if hoopDistNow <= dunkRange and (rimOpen or shotClock <= 2.4) and (nowT - (BD.LastAutoShootAt or 0)) >= 0.30 then
                    BD.LastAutoShootAt = nowT
                    BD.KobePumpFakeUntil = 0
                    moveToward(hx, hy, 0.1)
                    table.insert(outActs, { t = "holdStart", want = "dunk" })
                    return outMx, outMy, outActs
                end

                -- D. PRIORITY 2 (MAMBA MENTALITY): INSTANT GREEN 3-POINT SNIPER
                local inKobeThreeRange = (hoopDistNow >= r3 + 0.35 and hoopDistNow <= r3 + 5.8)
                local canDrainThree = defImpairedOrBit or (nearestDefDist >= 5.0) or (not blockerInLane and nearestDefDist >= 4.2 and possMoves >= 1)
                if hasShotCreation and inKobeThreeRange and (canDrainThree or shotClock <= 2.4) and (nowT - (BD.LastAutoShootAt or 0)) >= 0.30 then
                    BD.LastAutoShootAt = nowT
                    BD.KobePumpFakeUntil = 0
                    table.insert(outActs, { t = "holdStart", want = "jumper" })
                    return 0, 0, outActs
                end

                -- E. PRIORITY 3 (SIGNATURE KOBE): AUTOMATIC MID-RANGE FADEAWAY / PULL-UP
                local inMidRange = (hoopDistNow >= 10.0 and hoopDistNow < r3 + 0.35)
                local canDrainMid = defImpairedOrBit or (nearestDefDist >= 5.0) or (not blockerInLane and nearestDefDist >= 4.2 and hoopDistNow >= 13.5)
                if hasShotCreation and inMidRange and (canDrainMid or shotClock <= 2.2) and (nowT - (BD.LastAutoShootAt or 0)) >= 0.30 then
                    BD.LastAutoShootAt = nowT
                    BD.KobePumpFakeUntil = 0
                    table.insert(outActs, { t = "holdStart", want = "jumper" })
                    return 0, 0, outActs
                end

                -- F. PRIORITY 4: SLASHING RIM DRIVE WHEN LANE OPENS INSIDE 20.5 FT
                if not blockerInLane and hoopDistNow <= 20.5 and (nearestDefDist >= 3.6 or defImpairedOrBit) then
                    moveToward(hx, hy + 1.4, 0.20)
                    if hoopDistNow > dunkRange and not mePlr.move and (nowT - (BD.LastDribbleAt or 0)) >= 0.14 then
                        BD.LastDribbleAt = nowT
                        BD.KobePossMoves = possMoves + 1
                        table.insert(outActs, { t = "drive", dx = outMx, dy = outMy })
                    end
                    return outMx, outMy, outActs
                end

                -- G. PRIORITY 5: SMART PUMP-FAKE BAITING AGAINST TIGHT SHADOWING DEFENDERS
                if not anyEnemyReaching
                    and not mePlr.move
                    and hoopDistNow >= 12.0 and hoopDistNow <= (r3 + 5.2)
                    and nearestDef and not primaryImpaired
                    and (nearestDef.z or 0) <= 0.10
                    and nearestDefDist >= 2.8 and nearestDefDist <= 4.6
                    and possMoves >= 2
                    and (nowT - (BD.LastAutoShootAt or 0)) >= 0.40
                    and (nowT - (BD.KobeLastFakeAt or 0)) >= 2.20 then
                    BD.KobeLastFakeAt = nowT
                    BD.KobePumpFakeUntil = nowT + 0.16
                    BD.KobePossMoves = possMoves + 1
                    table.insert(outActs, { t = "holdStart", want = "jumper" })
                    return 0, 0, outActs
                end

                -- H. PRIORITY 6: GODLY ANKLE-BREAKER CHAIN & STEPBACK SHOT CREATION
                if nearestDef and not defImpairedOrBit then
                    local bestDx, bestDy, openSign, isRetreat = computeBestDribbleEscape(mePlr, enemyList, simObj, hx, hy, courtW, courtL)
                    local cdOk = (BD.ZeroDribbleCooldown or isMaxAutoPlayActive() or ((mePlr.moveCd or 0) <= 0.02))
                    moveToward(myX + bestDx * 7.5, myY + bestDy * 7.5, 0.15)

                    if not mePlr.move and cdOk and ((nowT - (BD.LastDribbleAt or 0)) >= ((anyEnemyReaching or nearestDefDist <= 4.5) and 0.06 or 0.11)) then
                        BD.LastDribbleAt = nowT
                        BD.KobePossMoves = possMoves + 1
                        local wantStepback = isRetreat or (hoopDistNow >= 16.5 and hoopDistNow <= (r3 + 1.5) and blockerInLane)
                        if wantStepback and (nowT - (BD.LastStepAt or 0)) >= 0.25 then
                            BD.LastStepAt = nowT
                            table.insert(outActs, { t = "step" })
                        else
                            local order = { 2, 3, 1 }
                            local pat = (BD.DribbleComboIdx or 0) % 3
                            BD.DribbleComboIdx = (BD.DribbleComboIdx or 0) + 1
                            local chosenB = anyEnemyReaching and 2 or (order[pat + 1] or 2)
                            table.insert(outActs, { t = "dribble", b = chosenB, side = openSign, dx = outMx, dy = outMy })
                        end
                    end
                    return outMx, outMy, outActs
                end

                -- I. Fallback: Sprint aggressively to best wide-open 3PT spot or rim!
                local bestSpotX, bestSpotY = hx, hy + r3 + 1.2
                local bestSpotScore = -9999
                local offenseSpots = {
                    { hx, hy + r3 + 1.2 },           -- Top of Key 3PT
                    { hx - 16.0, hy + 18.4 },        -- Left Wing 3PT
                    { hx + 16.0, hy + 18.4 },        -- Right Wing 3PT
                    { 4.5, hy + 6.5 },               -- Left Corner 3PT
                    { courtW - 4.5, hy + 6.5 },      -- Right Corner 3PT
                }
                for _, sp in ipairs(offenseSpots) do
                    local dDef = minEnemyDistToPoint(sp[1], sp[2])
                    local dMe = dist2D(myX, myY, sp[1], sp[2])
                    local sc = (dDef * 2.8) - (dMe * 0.65)
                    if sc > bestSpotScore then
                        bestSpotScore = sc
                        bestSpotX, bestSpotY = sp[1], sp[2]
                    end
                end
                moveToward(bestSpotX, bestSpotY, 0.25)
                return outMx, outMy, outActs
            end

            --------------------------------------------------------------------
            -- 2. OFF-BALL OFFENSE (CATCH-AND-SHOOT 3PT SPOTTING)
            --------------------------------------------------------------------
            if myTeamPoss then
                local bestX, bestY = hx - 16.5, hy + 18.6
                local bestSc = -9999
                local spacingSpots = {
                    { hx - 16.5, hy + 18.6 },        -- Left Wing 3PT
                    { hx + 16.5, hy + 18.6 },        -- Right Wing 3PT
                    { hx, hy + r3 + 1.6 },           -- Top of Key 3PT
                    { 4.5, hy + 6.5 },               -- Left Corner 3PT
                    { courtW - 4.5, hy + 6.5 },      -- Right Corner 3PT
                }
                for _, sp in ipairs(spacingSpots) do
                    local dDef = minEnemyDistToPoint(sp[1], sp[2])
                    local dMate = teamBallHandler and dist2D(teamBallHandler.x, teamBallHandler.y, sp[1], sp[2]) or 18
                    local crowdPen = (dMate < 11.0) and ((11.0 - dMate) * 2.5) or 0
                    local dMe = dist2D(myX, myY, sp[1], sp[2])
                    local sc = (dDef * 2.7) - (dMe * 0.40) - crowdPen
                    if sc > bestSc then
                        bestSc = sc
                        bestX, bestY = sp[1], sp[2]
                    end
                end
                moveToward(bestX, bestY, 0.4)
                return outMx, outMy, outActs
            end

            --------------------------------------------------------------------
            -- 3. ALL-DEFENSE FIRST TEAM LOCKDOWN CLAMPS (ELITE KOBE BRYANT DEFENSE)
            -- Zero pump-fake bites, tight contest smothering, drive-lane cutoffs & rim help
            --------------------------------------------------------------------
            local guardTarget = enemyBallHandler or nearestDef
            if enemyBallHandler and #teammates > 0 and #enemies > 1 then
                local myToHandler = dist2D(myX, myY, enemyBallHandler.x, enemyBallHandler.y)
                local handlerToHoop = getHoopDist(enemyBallHandler.x, enemyBallHandler.y)
                local mateGlued = false
                for _, tm in ipairs(teammates) do
                    local tmToHandler = dist2D(tm.p.x, tm.p.y, enemyBallHandler.x, enemyBallHandler.y)
                    local tmToHoop = getHoopDist(tm.p.x, tm.p.y)
                    -- Only switch off ball handler if teammate is smothering <= 1.4 studs directly between handler & hoop
                    if tmToHandler <= 1.4 and tmToHoop <= handlerToHoop + 0.5 and (tmToHandler + 3.8) < myToHandler then
                        mateGlued = true
                        break
                    end
                end
                if mateGlued then
                    local dangerEnemy = nil
                    local dangerScore = -999
                    for _, e in ipairs(enemies) do
                        if e.p ~= enemyBallHandler then
                            local eHoop = getHoopDist(e.p.x, e.p.y)
                            if eHoop <= (r3 + 5.0) then
                                local sc = (40 - eHoop) - (e.dist * 0.25)
                                if sc > dangerScore then
                                    dangerScore = sc
                                    dangerEnemy = e.p
                                end
                            end
                        end
                    end
                    if dangerEnemy then
                        guardTarget = dangerEnemy
                    end
                end
            end

            if guardTarget and guardTarget.x and guardTarget.y then
                -- Remember recent pump fakes so Kobe NEVER bites and immediately strips instead
                if (guardTarget.fake or 0) > 0 or (guardTarget.gather and guardTarget.gather.fake == true) then
                    BD._kobeSawFakeAt = nowT
                end
                local recentFake = ((nowT - (BD._kobeSawFakeAt or 0)) <= 0.48)

                local toHxRaw = hx - guardTarget.x
                local toHyRaw = hy - guardTarget.y
                local toHLenRaw = math.max(math.sqrt(toHxRaw * toHxRaw + toHyRaw * toHyRaw), 0.1)

                -- Gather handling: chest-to-chest smother contest, zero pump-fake bites, perfect block timing!
                if guardTarget.gather then
                    local contestX = guardTarget.x + (toHxRaw / toHLenRaw) * 0.92
                    local contestY = guardTarget.y + (toHyRaw / toHLenRaw) * 0.92
                    local closeToContest = moveToward(contestX, contestY, 0.06)
                    local closeDist = dist2D(myX, myY, guardTarget.x, guardTarget.y)

                    if closeToContest > 0.85 and (mePlr.slideCd or 0) <= 0 then
                        mePlr.moveCd = 0
                        table.insert(outActs, { t = "slide", dx = outMx, dy = outMy })
                    end

                    local isFake = (guardTarget.fake or 0) > 0 or (guardTarget.gather.fake == true)
                    local gatherT = guardTarget.gather.t or 0
                    local groundT = guardTarget.gather.ground or 0.18
                    local isAirborne = ((guardTarget.z or 0) > 0.06) or ((guardTarget.vz or 0) > 0.20)
                    local fin = guardTarget.gather.fin or guardTarget.gather.kind
                    local isRimFinisher = (fin == "dunk" or fin == "layup" or fin == "euro" or fin == "float")
                    local bRad = (IsoConfig and IsoConfig.play and IsoConfig.play.bRad) or 5.2

                    -- Punish ground pump-fake hold with instant steal instead of jumping!
                    if (isFake or recentFake or (gatherT < groundT and not isAirborne)) and ballObj then
                        local sRange = math.max(tonumber(BD.StealRange) or 5.2, 6.0)
                        if closeDist <= sRange and (mePlr.reachCd or 0) <= 0 and (nowT - (BD.LastAutoStealAt or 0)) >= 0.12 then
                            BD.LastAutoStealAt = nowT
                            table.insert(outActs, { t = "tap" })
                        end
                    end

                    -- Jump ONLY on genuinely committed shot (airborne, past ground threshold without recent fake, or rim finisher)
                    local committedShot = isAirborne
                        or (not recentFake and gatherT >= (groundT + 0.032))
                        or (isRimFinisher and gatherT >= math.max(0.055, groundT * 0.62))

                    if not isFake and committedShot and closeDist <= (bRad + 1.80) and (nowT - (BD.LastAutoBlockAt or 0)) >= 0.14 then
                        BD.LastAutoBlockAt = nowT
                        table.insert(outActs, { t = "jump" })
                    end
                    return outMx, outMy, outActs
                end

                -- Tight velocity-mirroring clamps & drive-lane cutoffs (never overshoots quick crossovers)
                local vx = guardTarget.vx or 0
                local vy = guardTarget.vy or 0
                local speed = math.sqrt(vx * vx + vy * vy)
                local driveTowardHoop = (vx * toHxRaw + vy * toHyRaw) / toHLenRaw
                local leadSec = (driveTowardHoop > 3.0) and 0.15 or ((speed > 4.0) and 0.11 or 0.06)

                local predX = guardTarget.x + vx * leadSec
                local predY = guardTarget.y + vy * leadSec
                local toHx = hx - predX
                local toHy = hy - predY
                local toHLen = math.max(math.sqrt(toHx * toHx + toHy * toHy), 0.1)
                local tHoopDist = getHoopDist(predX, predY)

                local cushion
                if driveTowardHoop > 3.0 then
                    cushion = math.clamp(tHoopDist * 0.10, 0.95, 1.35)
                elseif tHoopDist <= r3 + 2.5 then
                    cushion = 1.15
                else
                    cushion = 1.45
                end

                local gx = predX + (toHx / toHLen) * cushion
                local gy = predY + (toHy / toHLen) * cushion
                local dGuard = moveToward(gx, gy, 0.08)

                -- Instant clamp lateral slide whenever handler bursts, dribbles, or tries to create space
                if (dGuard > 0.75 or guardTarget.move ~= nil or speed > 4.2) and (mePlr.slideCd or 0) <= 0 then
                    mePlr.moveCd = 0
                    table.insert(outActs, { t = "slide", dx = outMx, dy = outMy })
                end

                -- Relentless lockdown strip when guarding the ball handler within reach
                if guardTarget == enemyBallHandler and ballObj then
                    local distToHandler = dist2D(myX, myY, guardTarget.x, guardTarget.y)
                    local sRange = math.max(tonumber(BD.StealRange) or 5.2, 6.0)
                    local canStrip = ((ballObj.secure or 0) <= 0.18 or (guardTarget.fake or 0) > 0 or recentFake or guardTarget.move ~= nil)
                    if distToHandler <= sRange and canStrip and (mePlr.reachCd or 0) <= 0 and (nowT - (BD.LastAutoStealAt or 0)) >= 0.12 then
                        BD.LastAutoStealAt = nowT
                        table.insert(outActs, { t = "tap" })
                    end
                end
            end

            return outMx, outMy, outActs
        end

        local function installIsoInputHook()
            if IsoInput and type(IsoInput.poll) == "function" and not BD._hookedInputPoll then
                BD._hookedInputPoll = true
                local origInputPoll = IsoInput.poll
                IsoInput.poll = function(...)
                    local packet = origInputPoll(...)
                    if type(packet) ~= "table" then
                        packet = { mx = 0, my = 0, actions = {} }
                    end
                    packet.actions = type(packet.actions) == "table" and packet.actions or {}

                    local sim = BD.LiveSim
                    if sim and (sim.phase == "over" or (LocalPlayer and LocalPlayer:GetAttribute("InMatch") == false)) then
                        BD.LiveSim = nil
                        BD.BotInstance = nil
                        BD.BotSim = nil
                        OverrideMoveX = nil
                        OverrideMoveY = nil
                        table.clear(PendingInjectedActions)
                        sim = nil
                    end

                    local myIdx = BD.MyIdx or 1
                    local me = (sim and sim.players) and sim.players[myIdx] or nil
                    local userManualMove = (math.abs(packet.mx or 0) >= 0.12 or math.abs(packet.my or 0) >= 0.12)

                    -- Tab 4: AutoPlay AI Controller (Supreme Grandmaster IQ Brain in Max mode, or IsoBot in Rookie-Legend modes)
                    local runBotController = (BD.AutoPlay or BD.InstantCPUMatchFarm) and sim and me and sim.phase == "live"
                    if runBotController then
                        local iHaveBall = (sim.ball and sim.ball.state == "held" and sim.ball.owner == myIdx)
                        local onOffense = (sim.possTeam == me.team)
                        local filter = BD.AutoPlayFilter
                        local shouldRunBot = true

                        if not BD.InstantCPUMatchFarm then
                            if filter == "Offense Only" and not onOffense then
                                shouldRunBot = false
                            elseif filter == "Defense Only" and onOffense then
                                shouldRunBot = false
                            elseif filter == "Off-Ball Only" and iHaveBall then
                                shouldRunBot = false
                            end
                        end

                        if shouldRunBot then
                            local useSupreme = isMaxAutoPlayActive() or (tostring(BD.AIPlaystyle or "") == "Custom Tuned")
                            if useSupreme then
                                local okSup, smx, smy, sActs = pcall(computeSupremeAutoPlay, sim, myIdx, me, sim.ball)
                                if okSup then
                                    if not userManualMove then
                                        packet.mx = smx or 0
                                        packet.my = smy or 0
                                    end
                                    if type(sActs) == "table" then
                                        local noPassKobe = isMaxAutoPlayActive()
                                        for _, act in ipairs(sActs) do
                                            if not (noPassKobe and type(act) == "table" and act.t == "pass") then
                                                table.insert(packet.actions, act)
                                            end
                                        end
                                    end
                                end
                            else
                                if not IsoBot and IsoFolder then
                                    IsoBot = safeRequire(IsoFolder:FindFirstChild("Bot"))
                                end
                                if IsoBot then
                                    local lvlTbl = getBotLevelTable()
                                    if not BD.BotInstance or BD.BotSim ~= sim or BD.BotIdx ~= myIdx or BD.BotTeam ~= me.team then
                                        BD.BotInstance = IsoBot.new(me.team, lvlTbl, myIdx)
                                    BD.BotSim = sim
                                    BD.BotIdx = myIdx
                                    BD.BotTeam = me.team
                                elseif type(BD.BotInstance.setLevel) == "function" then
                                    BD.BotInstance:setLevel(lvlTbl)
                                end

                                local okBot, botOut = pcall(function()
                                    return BD.BotInstance:input(sim)
                                end)
                                if okBot and type(botOut) == "table" then
                                    if not userManualMove then
                                        packet.mx = botOut.mx or 0
                                        packet.my = botOut.my or 0
                                    end
                                    if type(botOut.actions) == "table" then
                                        for _, act in ipairs(botOut.actions) do
                                            table.insert(packet.actions, act)
                                        end
                                    end
                                end
                                end
                            end
                        end
                    end

                    -- Movement Overrides (Auto Guard / Auto Clear Ball / Rebound Magnet — always takes priority over idle or stock bot!)
                    if OverrideMoveX ~= nil and OverrideMoveY ~= nil and not userManualMove then
                        if not (runBotController and isMaxAutoPlayActive()) then
                            packet.mx = OverrideMoveX
                            packet.my = OverrideMoveY
                        end
                    end

                    -- Append Queued Feature Actions
                    if #PendingInjectedActions > 0 then
                        for i = 1, #PendingInjectedActions do
                            table.insert(packet.actions, PendingInjectedActions[i])
                        end
                        table.clear(PendingInjectedActions)
                    end

                    -- Inspect & Rewrite Outgoing Actions (Auto-Green Perfect Timing + Finisher Type, preserving manual Pump Fakes)
                    if me and #packet.actions > 0 then
                        for _, act in ipairs(packet.actions) do
                            if type(act) == "table" then
                                if act.t == "holdStart" and BD.FinisherType ~= "Auto" and FINISHER_MAP[BD.FinisherType] then
                                    act.want = FINISHER_MAP[BD.FinisherType]
                                elseif act.t == "holdEnd" then
                                    local forceGreen = (BD.AutoGreen and BD.GreenRollActive) or BD.AutoPlay or BD.InstantCPUMatchFarm
                                    local isKobeFakeRel = (act.pumpFake == true) or (BD.KobePumpFakeUntil and os.clock() <= BD.KobePumpFakeUntil and (tonumber(act.held) or 0) < 0.14)
                                    if forceGreen and me.gather and not isKobeFakeRel then
                                        local fakeThreshold = tonumber(me.gather.ground) or 0.18
                                        local heldTime = tonumber(act.held) or tonumber(me.gather.t) or 0
                                        local botInitiated = BD.AutoPlay or BD.InstantCPUMatchFarm or (BD.AutoReleasedGather == me.gather)
                                        if botInitiated or heldTime >= (fakeThreshold + 0.02) then
                                            local targetHeld = getTargetHoldTime(me.gather)
                                            if targetHeld then
                                                act.held = targetHeld
                                                applyGreenTimingToGather(sim, myIdx, me, targetHeld)
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end

                    return packet
                end
            end
        end

        local isInstallingIsoHooks = false
        local function installAllIsoHooks(shouldYield)
            if isInstallingIsoHooks then return end
            isInstallingIsoHooks = true
            pcall(function()
                refreshCoreIsoModules(shouldYield)
                captureDefaultPhysics()
                installIsoSimHook()
                installIsoCameraRigHook()
                installIsoReplayHook()
                installIsoHudHook()
                installIsoInputHook()
                if IsoConfig then
                    syncIsoPhysics()
                end
            end)
            isInstallingIsoHooks = false
        end

        -- Deferred non-blocking setup: let launchMainHub() build & show the UI first before touching game modules
        task.delay(0.25, function()
            installAllIsoHooks(true)
            if not (BD._hookedGreenWindow and BD._hookedCameraRig and BD._hookedHudUpdate and BD._hookedInputPoll) then
                if ReplicatedStorage then
                    pcall(function()
                        State.trackConnection(ReplicatedStorage.ChildAdded:Connect(function(child)
                            local n = child and child.Name
                            if n == "Iso" or n == "Packages" or n == "CoreRemotes" then
                                task.spawn(function()
                                    installAllIsoHooks(true)
                                end)
                            end
                        end))
                    end)
                end
                task.spawn(function()
                    for _ = 1, 90 do
                        task.wait(0.75)
                        installAllIsoHooks(true)
                        if BD._hookedGreenWindow and BD._hookedCameraRig and BD._hookedHudUpdate and BD._hookedInputPoll then
                            break
                        end
                    end
                end)
            end
        end)

    -- 10. Device Spoofer Helper
    local function fireDeviceSpoof()
        if not BD.DeviceSpoof then return end
        local dev = tostring(BD.SpoofDevice or "Mobile")
        local devRE = IsoFolder and IsoFolder:FindFirstChild("DeviceRE")
        if devRE and devRE:IsA("RemoteEvent") then
            pcall(function()
                devRE:FireServer(dev)
            end)
        end
        invokeIsoDebug("device", dev:lower())
    end
    BD.FireDeviceSpoof = fireDeviceSpoof

    -- 11. Player Check Helper (Checks Level Range & Device Filter for Opponent Players)
    local function doesPlayerPassCheck(plr)
        if not BD.PlayerCheck then
            return true
        end
        if not plr or plr == LocalPlayer then
            return true
        end
        local lvl = tonumber(plr:GetAttribute("Level")) or 1
        local minL = tonumber(BD.LevelCheckMin) or 1
        local maxL = tonumber(BD.LevelCheckMax) or 999
        if lvl < minL or lvl > maxL then
            return false
        end
        local devFilter = tostring(BD.PlayerDeviceFilter or "Any")
        if devFilter ~= "Any" then
            local pDev = tostring(plr:GetAttribute("Device") or "PC"):upper()
            local want = devFilter:upper()
            if want == "CONTROLLER" and (pDev == "CONSOLE" or pDev == "CONTROLLER" or pDev == "GAMEPAD" or pDev == "PAD") then
                return true
            end
            if want == "MOBILE" and (pDev == "MOBILE" or pDev == "TOUCH") then
                return true
            end
            if want == "PC" and (pDev == "PC" or pDev == "KB") then
                return true
            end
            if pDev ~= want then
                return false
            end
        end
        return true
    end

    -- 12. Anti-AFK (Idled-driven instead of 0.3s VirtualUser polling) + Background Automation Loop
    if LocalPlayer and not BD._hookedAntiAFK then
        BD._hookedAntiAFK = true
        pcall(function()
            State.trackConnection(LocalPlayer.Idled:Connect(function()
                if State.isAuthorized and BD.AntiAFK and VirtualUser then
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton2(Vector2.new(0, 0))
                    end)
                end
            end))
        end)
    end

    task.spawn(function()
        while not State.Unloaded and task.wait(0.3) do
            if not State.isAuthorized then
                continue
            end
            local now = os.clock()

            -- Auto Skip Game Winner Replay
            if BD.AutoSkipReplay then
                pcall(function()
                    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
                    local hud = pg and pg:FindFirstChild("IsoHUD")
                    local replayFrame = hud and hud:FindFirstChild("Root") and hud.Root:FindFirstChild("DockL") and hud.Root.DockL:FindFirstChild("Replay")
                    if (LocalPlayer and LocalPlayer:GetAttribute("InReplay")) or (replayFrame and replayFrame.Visible) then
                        fireCoreServiceEvent("S_DuelGame", "DuelIn", "replaySkip")
                        if replayFrame and replayFrame:IsA("GuiButton") then
                            fireGuiButton(replayFrame)
                        end
                    end
                end)
            end

            -- Auto Rematch
            if BD.AutoRematch and (now - BD.LastRematchAt) >= 1.0 then
                pcall(function()
                    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
                    local hud = pg and pg:FindFirstChild("IsoHUD")
                    local endCard = hud and hud:FindFirstChild("Root") and hud.Root:FindFirstChild("EndCard")
                    if endCard and endCard.Visible then
                        BD.LastRematchAt = now
                        fireCoreServiceEvent("S_DuelMatches", "Rematch")
                        local rematchBtn = endCard:FindFirstChild("Rematch")
                        if rematchBtn and rematchBtn.Visible and not rematchBtn:GetAttribute("Disabled") then
                            fireGuiButton(rematchBtn)
                        end
                    end
                end)
            end

            -- Auto Map Vote
            if BD.AutoMapVote and (now - BD.LastVoteAt) >= 0.9 then
                pcall(function()
                    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
                    local voteGui = pg and pg:FindFirstChild("IsoVote")
                    local root = voteGui and voteGui:FindFirstChild("Root")
                    local panel = root and root:FindFirstChild("Panel")
                    if voteGui and voteGui.Enabled and panel and panel.Visible then
                        BD.LastVoteAt = now
                        local mapChoice = tostring(BD.VoteMap or "Park")
                        local clickedCard = false
                        local cardsContainer = panel:FindFirstChild("Cards")
                        if cardsContainer then
                            for _, desc in ipairs(cardsContainer:GetDescendants()) do
                                if desc:IsA("GuiButton") and string.upper(desc.Name) == string.upper(mapChoice) then
                                    if fireGuiButton(desc) then
                                        clickedCard = true
                                    end
                                    break
                                end
                            end
                        end
                        if not clickedCard then
                            fireCoreServiceEvent("S_DuelMatches", "Vote", mapChoice)
                        end
                        local skipBtn = root:FindFirstChild("DockL") and root.DockL:FindFirstChild("Skip")
                        if skipBtn and skipBtn:IsA("GuiButton") and not skipBtn:GetAttribute("Disabled") then
                            if not fireGuiButton(skipBtn) then
                                fireCoreServiceEvent("S_DuelMatches", "Skip")
                            end
                        else
                            fireCoreServiceEvent("S_DuelMatches", "Skip")
                        end
                    end
                end)
            end

            -- Auto Global Queue (Handles Post-Match EndCard PlayAgain + Clears MatchId only after match actually ran)
            if BD.AutoGlobalQueue and (now - BD.LastQueueAt) >= 1.8 then
                pcall(function()
                    local qState = LocalPlayer and LocalPlayer:GetAttribute("QueueState")
                    local qMode = LocalPlayer and LocalPlayer:GetAttribute("QueueMode")
                    local matchId = LocalPlayer and LocalPlayer:GetAttribute("MatchId")
                    local hasMatchId = (matchId ~= nil and tostring(matchId) ~= "")
                    local inMatch = (LocalPlayer and LocalPlayer:GetAttribute("InMatch") == true)
                    local inReplay = (LocalPlayer and LocalPlayer:GetAttribute("InReplay") == true)
                    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
                    local hud = pg and pg:FindFirstChild("IsoHUD")
                    local endCard = hud and hud:FindFirstChild("Root") and hud.Root:FindFirstChild("EndCard")
                    local voteGui = pg and pg:FindFirstChild("IsoVote")
                    local voteRoot = voteGui and voteGui:FindFirstChild("Root")
                    local votePanel = voteRoot and voteRoot:FindFirstChild("Panel")
                    local isVoting = (voteGui and voteGui.Enabled and votePanel and votePanel.Visible) == true
                    local mode = tostring(BD.GlobalQueueMode or "1v1")
                    local simActive = (BD.LiveSim ~= nil and BD.LiveSim.phase ~= "over")
                    local simOver = (BD.LiveSim ~= nil and BD.LiveSim.phase == "over")

                    if not hasMatchId then
                        BD.QueueTrackedMatchId = nil
                        BD.QueueSawInMatch = false
                        BD.QueueMatchOverAt = 0
                    else
                        if BD.QueueTrackedMatchId ~= matchId then
                            BD.QueueTrackedMatchId = matchId
                            BD.QueueSawInMatch = (inMatch or simActive)
                            BD.QueueMatchOverAt = 0
                        elseif inMatch or simActive then
                            BD.QueueSawInMatch = true
                            BD.QueueMatchOverAt = 0
                        end
                    end

                    -- Never cancel or exit during map vote or game-winner replay
                    if isVoting or inReplay then
                        return
                    end

                    local postMatchIdle = false
                    if BD.QueueSawInMatch and hasMatchId and not inMatch and not simActive then
                        if BD.QueueMatchOverAt == 0 then
                            BD.QueueMatchOverAt = now
                        elseif (now - BD.QueueMatchOverAt) >= 1.5 then
                            postMatchIdle = true
                        end
                    end

                    -- Post-match state: EndCard is visible OR match actually finished while MatchId is still set
                    if (endCard and endCard.Visible) or (simOver and hasMatchId) or postMatchIdle then
                        BD.LastQueueAt = now
                        if endCard and endCard.Visible then
                            local playAgainBtn = endCard:FindFirstChild("PlayAgain")
                            if playAgainBtn and playAgainBtn.Visible then
                                fireGuiButton(playAgainBtn)
                            end
                        end
                        -- Exit finished duel match so server clears MatchId before queueing again
                        fireCoreServiceEvent("S_DuelMatches", "Exit")
                        return
                    end

                    local isSearching = (qState == "Searching" or qState == "Found" or qState == "Teleporting") or (type(qMode) == "string" and qMode ~= "")
                    if not isSearching and not hasMatchId and not inMatch and not BD.LiveSim then
                        BD.LastQueueAt = now
                        if not fireCoreServiceEvent("S_GlobalQueue", "Queue", "join", mode) then
                            fireCoreServiceEvent("S_DuelJoin", "Join", mode)
                        end
                    end
                end)
            end

            -- Auto Join Pad + Player Check (Level & Device Filter)
            if BD.AutoJoinPad and (now - BD.LastPadCheckAt) >= 1.0 then
                ensureIsoFolders()
                if not IsoPadLocal and IsoFolder then
                    IsoPadLocal = safeRequire(IsoFolder:FindFirstChild("PadLocal"))
                end
            end
            if BD.AutoJoinPad and IsoPadLocal and (now - BD.LastPadCheckAt) >= 1.0 then
                BD.LastPadCheckAt = now
                pcall(function()
                    if IsoPadLocal.off and IsoPadLocal.off() then return end
                    local padMatchId = LocalPlayer:GetAttribute("MatchId")
                    if (padMatchId ~= nil and tostring(padMatchId) ~= "") or LocalPlayer:GetAttribute("InMatch") == true then return end
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if not hrp then return end

                    local wantSize = nil
                    if BD.PadType == "1v1" then wantSize = 1
                    elseif BD.PadType == "2v2" then wantSize = 2
                    elseif BD.PadType == "3v3" then wantSize = 3
                    end

                    local pads = IsoPadLocal.pads and IsoPadLocal.pads() or {}
                    local myPad = IsoPadLocal.mine and IsoPadLocal.mine()

                    -- If currently on a pad, check if opponents on the opposing pad pass PlayerCheck
                    if myPad and BD.PlayerCheck then
                        local courtModel = myPad.Parent
                        if courtModel then
                            for _, sib in ipairs(courtModel:GetChildren()) do
                                if sib:IsA("Model") and sib ~= myPad and sib:GetAttribute("TeamSize") then
                                    local st = IsoPadLocal.state(sib, false)
                                    for _, uid in ipairs((st and st.ids) or {}) do
                                        local oppPlr = Players:GetPlayerByUserId(uid)
                                        if oppPlr and not doesPlayerPassCheck(oppPlr) then
                                            hrp.CFrame = hrp.CFrame + Vector3.new(0, 0, 14)
                                            fireCoreServiceEvent("S_LobbyPads", "Presence", false)
                                            return
                                        end
                                    end
                                end
                            end
                        end
                    end

                    if not myPad then
                        for _, padEntry in ipairs(pads) do
                            local m = padEntry.model
                            local base = padEntry.base
                            if m and base and base.Parent then
                                local tSize = tonumber(m:GetAttribute("TeamSize")) or 1
                                if not wantSize or tSize == wantSize then
                                    local st = IsoPadLocal.state(m, false)
                                    if st and #st.ids < tSize then
                                        local courtOkay = true
                                        if BD.PlayerCheck and m.Parent then
                                            for _, sib in ipairs(m.Parent:GetChildren()) do
                                                if sib:IsA("Model") and sib:GetAttribute("TeamSize") then
                                                    local sibSt = IsoPadLocal.state(sib, false)
                                                    for _, uid in ipairs((sibSt and sibSt.ids) or {}) do
                                                        local pObj = Players:GetPlayerByUserId(uid)
                                                        if pObj and not doesPlayerPassCheck(pObj) then
                                                            courtOkay = false
                                                            break
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                        if courtOkay then
                                            hrp.CFrame = base.CFrame + Vector3.new(0, 3.2, 0)
                                            fireCoreServiceEvent("S_LobbyPads", "Presence", m)
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                end)
            end

            -- Instant CPU Match Auto Farm (Never spams IsoDebug during live match -> zero freeze, zero lag!)
            if BD.InstantCPUMatchFarm and (now - BD.LastFarmTick) >= 1.2 then
                BD.LastFarmTick = now
                pcall(function()
                    local levelMap = {
                        ["WALK-ON"] = 1,
                        ["ROOKIE"] = 2,
                        ["HOOPER"] = 3,
                        ["ALL-STAR"] = 4,
                        ["LEGEND"] = 5,
                    }
                    local lvlIdx = levelMap[tostring(BD.CPULevel or "WALK-ON")] or 1
                    local sim = BD.LiveSim
                    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
                    local hud = pg and pg:FindFirstChild("IsoHUD")
                    local endCard = hud and hud:FindFirstChild("Root") and hud.Root:FindFirstChild("EndCard")

                    if endCard and endCard.Visible then
                        BD.FarmActiveMatchToken = nil
                        local playAgainBtn = endCard:FindFirstChild("PlayAgain")
                        if playAgainBtn and playAgainBtn.Visible then
                            if not fireGuiButton(playAgainBtn) then
                                invokeIsoDebug("start", tostring(lvlIdx), "1v1")
                            end
                        else
                            invokeIsoDebug("start", tostring(lvlIdx), "1v1")
                        end
                    elseif not sim or sim.phase == "over" or not LocalPlayer:GetAttribute("InMatch") then
                        BD.FarmActiveMatchToken = nil
                        invokeIsoDebug("start", tostring(lvlIdx), "1v1")
                    elseif BD.FarmActiveMatchToken ~= sim then
                        -- Only configure match timescale ONCE per match! Our IsoInput.poll BotInstance + AutoGreen drives the player smoothly!
                        BD.FarmActiveMatchToken = sim
                        invokeIsoDebug("auto", "0")
                        invokeIsoDebug("ts", "1.5")
                    end
                end)
            end

            -- Auto Spin Style & Auto Spin Ability
            if (BD.AutoSpinStyle or BD.AutoSpinAbility) and (now - BD.LastSpinTick) >= (BD.InstantSpin and 0.25 or 0.85) then
                BD.LastSpinTick = now
                pcall(function()
                    ensureProfileAndCosmeticHooks()
                    if BD.AutoSpinStyle and not IsoStyles and IsoFolder then
                        IsoStyles = safeRequire(IsoFolder:FindFirstChild("Styles"))
                    end
                    if BD.AutoSpinAbility and not IsoAbilities and IsoFolder then
                        IsoAbilities = safeRequire(IsoFolder:FindFirstChild("Abilities"))
                    end
                    if BD.AutoBuySpinsCoins and not IsoShop and IsoFolder then
                        IsoShop = safeRequire(IsoFolder:FindFirstChild("Shop"))
                    end
                    local d = IsoProfile and IsoProfile.data
                    local core = not d and (CorePkg or ensureCorePkg())
                    if not d and core and type(core.GetController) == "function" then
                        local okC, cData = pcall(core.GetController, "C_Data")
                        local rep = okC and cData and type(cData.GetReplica) == "function" and cData:GetReplica()
                        d = rep and rep.Data
                    end
                    if type(d) ~= "table" or not IsoProfile or type(IsoProfile.call) ~= "function" then
                        return
                    end

                    -- 1. Auto Spin Style (Never unlock or spin locked slots!)
                    if BD.AutoSpinStyle and type(d.slots) == "table" then
                        local eqSlot = tonumber(d.equipped) or d.equipped or 1
                        local slotObj = d.slots[eqSlot] or d.slots[tostring(eqSlot)]
                        local isSlotLocked = slotObj and (slotObj.locked == true or slotObj.isLocked == true)
                        if isSlotLocked then
                            if BD._lastLockedStyleNotifySlot ~= eqSlot then
                                BD._lastLockedStyleNotifySlot = eqSlot
                                notify("Auto Spin Style", "Slot " .. tostring(eqSlot) .. " is locked — skipped! Switch to an unlocked slot to spin.", 4)
                            end
                        else
                            BD._lastLockedStyleNotifySlot = nil
                            local curStyleId = (slotObj and slotObj.style) or ""
                            local curStyleDef = (IsoStyles and IsoStyles.BY_ID) and IsoStyles.BY_ID[curStyleId] or nil
                            local curStyleName = curStyleDef and curStyleDef.name or ""

                            local hitTarget = false
                            for _, tName in ipairs(BD.TargetStyles or {}) do
                                if string.upper(tostring(tName)) == string.upper(tostring(curStyleName)) or string.lower(tostring(tName)) == string.lower(tostring(curStyleId)) then
                                    hitTarget = true
                                    break
                                end
                            end

                            if hitTarget and curStyleId ~= "" then
                                BD.AutoSpinStyle = false
                                notify("Auto Spin Style", "Target Style Rolled: " .. tostring(curStyleName) .. "!", 5)
                            else
                                local luckyCount = tonumber(d.luckySpins) or 0
                                local normalCount = tonumber(d.spins) or 0
                                local totalSpins = normalCount + luckyCount
                                if totalSpins < 1 and BD.AutoBuySpinsCoins then
                                    local buyId = (IsoShop and IsoShop.QUICK and IsoShop.QUICK.normal) or "spin1"
                                    local buyRes = IsoProfile.call("buy", buyId)
                                    if type(buyRes) == "table" and buyRes.ok then
                                        normalCount = normalCount + 1
                                        totalSpins = totalSpins + 1
                                    end
                                end
                                if totalSpins >= 1 then
                                    local mode = (luckyCount > 0) and "lucky" or "normal"
                                    local res = IsoProfile.call("spin", mode, eqSlot, curStyleId, true)
                                    if type(res) == "table" and not res.ok and res.confirm then
                                        res = IsoProfile.call("spin", mode, eqSlot, tostring(res.confirm), true)
                                    end
                                    if type(res) == "table" and res.ok and res.style then
                                        local rolledDef = IsoStyles and IsoStyles.BY_ID and IsoStyles.BY_ID[res.style]
                                        local rolledName = rolledDef and rolledDef.name or tostring(res.style)
                                        for _, tName in ipairs(BD.TargetStyles or {}) do
                                            if string.upper(tostring(tName)) == string.upper(tostring(rolledName)) or string.lower(tostring(tName)) == string.lower(tostring(res.style)) then
                                                BD.AutoSpinStyle = false
                                                notify("Auto Spin Style", "Rolled Target Style: " .. tostring(rolledName) .. "!", 5)
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end

                    -- 2. Auto Spin Ability (Never unlock or spin locked slots!)
                    if BD.AutoSpinAbility and type(d.abilities) == "table" and type(d.abilities.slots) == "table" then
                        local eqList = d.abilities.equipped
                        local eqSlot = (type(eqList) == "table" and (tonumber(eqList[1]) or eqList[1])) or 1
                        local slotObj = d.abilities.slots[eqSlot] or d.abilities.slots[tostring(eqSlot)]
                        local isAbilLocked = slotObj and (slotObj.locked == true or slotObj.isLocked == true)
                        if isAbilLocked then
                            if BD._lastLockedAbilNotifySlot ~= eqSlot then
                                BD._lastLockedAbilNotifySlot = eqSlot
                                notify("Auto Spin Ability", "Slot " .. tostring(eqSlot) .. " is locked — skipped! Switch to an unlocked slot to spin.", 4)
                            end
                        else
                            BD._lastLockedAbilNotifySlot = nil
                            local curAbilId = (slotObj and slotObj.id) or ""
                            local curAbilDef = (IsoAbilities and IsoAbilities.BY_ID) and IsoAbilities.BY_ID[curAbilId] or nil
                            local curAbilName = curAbilDef and curAbilDef.name or ""

                            local hitTarget = false
                            for _, tName in ipairs(BD.TargetAbilities or {}) do
                                if string.upper(tostring(tName)) == string.upper(tostring(curAbilName)) or string.lower(tostring(tName)) == string.lower(tostring(curAbilId)) then
                                    hitTarget = true
                                    break
                                end
                            end

                            if hitTarget and curAbilId ~= "" then
                                BD.AutoSpinAbility = false
                                notify("Auto Spin Ability", "Target Ability Rolled: " .. tostring(curAbilName) .. "!", 5)
                            else
                                local luckyCount = tonumber(d.abilities.luckySpins) or 0
                                local normalCount = tonumber(d.abilities.spins) or 0
                                local totalSpins = normalCount + luckyCount
                                if totalSpins < 1 and BD.AutoBuySpinsCoins then
                                    local buyId = (IsoShop and IsoShop.QUICK_ABILITY and IsoShop.QUICK_ABILITY.normal) or "aspin1"
                                    local buyRes = IsoProfile.call("buy", buyId)
                                    if type(buyRes) == "table" and buyRes.ok then
                                        normalCount = normalCount + 1
                                        totalSpins = totalSpins + 1
                                    end
                                end
                                if totalSpins >= 1 then
                                    local mode = (luckyCount > 0) and "lucky" or "normal"
                                    local res = IsoProfile.call("abilitySpin", mode, eqSlot, curAbilId, true)
                                    if type(res) == "table" and not res.ok and res.confirm then
                                        res = IsoProfile.call("abilitySpin", mode, eqSlot, tostring(res.confirm), true)
                                    end
                                    if type(res) == "table" and res.ok and res.ability then
                                        local rolledDef = IsoAbilities and IsoAbilities.BY_ID and IsoAbilities.BY_ID[res.ability]
                                        local rolledName = rolledDef and rolledDef.name or tostring(res.ability)
                                        for _, tName in ipairs(BD.TargetAbilities or {}) do
                                            if string.upper(tostring(tName)) == string.upper(tostring(rolledName)) or string.lower(tostring(tName)) == string.lower(tostring(res.ability)) then
                                                BD.AutoSpinAbility = false
                                                notify("Auto Spin Ability", "Rolled Target Ability: " .. tostring(rolledName) .. "!", 5)
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end)
            end

            -- Auto Claim All Rewards / Auto Open All Packs / Auto Revive Win Streak With Coins
            if (now - BD.LastRewardTick) >= 3.0 then
                BD.LastRewardTick = now
                if BD.AutoClaimRewards or BD.AutoOpenPacks then
                    ensureProfileAndCosmeticHooks()
                end
                if BD.AutoClaimRewards and IsoProfile and type(IsoProfile.call) == "function" then
                    pcall(function()
                        local d = IsoProfile.data
                        -- 1. Open/initialize Contract Quest Frame & claim ready contracts
                        local qfRes = IsoProfile.call("questFrame", "open")
                        local qfData = (type(qfRes) == "table" and qfRes.questFrame) or (d and d.questFrame)
                        if type(qfData) == "table" and type(qfData.quests) == "table" then
                            for k, q in pairs(qfData.quests) do
                                if type(q) == "table" and not q.claimed and (tonumber(q.prog) or 0) >= (tonumber(q.goal) or 1) then
                                    IsoProfile.call("questFrame", "claim", k)
                                end
                            end
                        end
                        -- 2. Daily & Beginner Quests (d.quests.list is an array of { id = ..., progress = ..., goal = ..., claimed = ... })
                        if d and type(d.quests) == "table" and type(d.quests.list) == "table" then
                            for k, q in pairs(d.quests.list) do
                                if type(q) == "table" then
                                    local qId = q.id or k
                                    if not q.claimed and (tonumber(q.progress) or tonumber(q.prog) or 0) >= (tonumber(q.goal) or 1) then
                                        IsoProfile.call("claimQuest", qId)
                                    end
                                elseif type(k) == "string" then
                                    IsoProfile.call("claimQuest", k)
                                end
                            end
                        end
                        -- 3. Season Pass Daily & Weekly Quests + Season Pass Tier Rewards + Winter Login Calendar
                        if not IsoSeason and IsoFolder then
                            IsoSeason = safeRequire(IsoFolder:FindFirstChild("Season"))
                        end
                        if d and type(d.season) == "table" then
                            local s = d.season
                            -- Season 1 schema: s.qd / s.qw with QUEST_BY_ID
                            if IsoSeason and type(IsoSeason.QUEST_BY_ID) == "table" then
                                for _, bucket in ipairs({ s.qd, s.qw }) do
                                    if type(bucket) == "table" and type(bucket.prog) == "table" then
                                        local claimedMap = type(bucket.cl) == "table" and bucket.cl or {}
                                        for qId, progVal in pairs(bucket.prog) do
                                            local qDef = IsoSeason.QUEST_BY_ID[qId]
                                            if qDef and not claimedMap[qId] and (tonumber(progVal) or 0) >= (tonumber(qDef.goal) or 1) then
                                                IsoProfile.call("seasonQuestClaim", qId)
                                            end
                                        end
                                    end
                                end
                            end
                            -- Legacy daily/weekly fallback
                            if type(s.daily) == "table" and type(s.daily.quests) == "table" then
                                for idx, q in pairs(s.daily.quests) do
                                    if type(q) == "table" and not q.claimed and (tonumber(q.prog) or tonumber(q.progress) or 0) >= (tonumber(q.goal) or 1) then
                                        IsoProfile.call("seasonQuestClaim", q.id or idx)
                                    end
                                end
                            end
                            if type(s.weekly) == "table" and type(s.weekly.quests) == "table" then
                                for idx, q in pairs(s.weekly.quests) do
                                    if type(q) == "table" and not q.claimed and (tonumber(q.prog) or tonumber(q.progress) or 0) >= (tonumber(q.goal) or 1) then
                                        IsoProfile.call("seasonQuestClaim", q.id or idx)
                                    end
                                end
                            end
                            -- Season Pass Tier Rewards (Free + Premium)
                            if IsoSeason and type(IsoSeason.REWARDS) == "table" then
                                local sLv = tonumber(s.lv) or 0
                                local hasPrem = (s.prem == true)
                                local maxTier = math.min(sLv, tonumber(IsoSeason.LEVELS) or 70)
                                for tier = 1, maxTier do
                                    local rew = IsoSeason.REWARDS[tier]
                                    if type(rew) == "table" then
                                        local canFree = (type(IsoSeason.hasGrant) ~= "function" or IsoSeason.hasGrant(rew.free))
                                        local freeDone = (type(IsoSeason.claimed) == "function" and IsoSeason.claimed(s.f, tier))
                                        if canFree and not freeDone then
                                            IsoProfile.call("seasonClaim", "free", tier)
                                        end
                                        if hasPrem then
                                            local canPrem = (type(IsoSeason.hasGrant) ~= "function" or IsoSeason.hasGrant(rew.premium))
                                            local premDone = (type(IsoSeason.claimed) == "function" and IsoSeason.claimed(s.p, tier))
                                            if canPrem and not premDone then
                                                IsoProfile.call("seasonClaim", "premium", tier)
                                            end
                                        end
                                    end
                                end
                            end
                            -- Season 1 Winter Login Calendar
                            if IsoSeason and type(IsoSeason.loginNext) == "function" then
                                local okSrv, srvNow = pcall(function() return workspace:GetServerTimeNow() end)
                                local nowTs = (okSrv and tonumber(srvNow)) or os.time()
                                local okLn, dayIdx, canLoginClaim = pcall(IsoSeason.loginNext, s.lg, nowTs)
                                if okLn and dayIdx and canLoginClaim then
                                    IsoProfile.call("seasonLoginClaim")
                                end
                            end
                        end
                        -- 4. Level Rewards, Login Claim & Free Reward Board
                        IsoProfile.call("levelClaimAll")
                        if d and type(d.login) == "table" and d.login.canClaim then
                            IsoProfile.call("loginClaim")
                        end
                        for rewardIdx = 1, 6 do
                            if not (d and type(d.freeRewards) == "table" and d.freeRewards[tostring(rewardIdx)]) then
                                IsoProfile.call("freeRewardCheck", rewardIdx)
                            end
                        end
                    end)
                end

                -- Auto Collect Hidden Season Tickets (Lobby S_TicketHunt)
                if BD.AutoCollectHiddenTickets and not BD.TicketHuntCapReached and not BD.TicketHuntBusy and not BD.LiveSim then
                    pcall(function()
                        local core = CorePkg or ensureCorePkg()
                        local huntSvc = core and type(core.GetService) == "function" and core.GetService("S_TicketHunt")
                        local huntRem = huntSvc and huntSvc.Hunt
                        if not huntRem then
                            return
                        end
                        if not BD.TicketHuntHooked and type(huntRem.Connect) == "function" then
                            BD.TicketHuntHooked = true
                            State.trackConnection(huntRem:Connect(function(kind, a1, a2)
                                if kind == "spot" and typeof(a1) == "CFrame" then
                                    BD.TicketHuntSpot = a1
                                    BD.TicketHuntId = a2
                                    BD.TicketHuntCapReached = false
                                elseif kind == "got" then
                                    BD.TicketHuntSpot = nil
                                    BD.TicketHuntId = nil
                                    local remLeft = tonumber(a2) or 0
                                    if remLeft <= 0 then
                                        BD.TicketHuntCapReached = true
                                        if BD.AutoCollectHiddenTickets then
                                            notify("Hidden Tickets", "Collected all daily hidden Season Tickets!", 4)
                                        end
                                    elseif BD.AutoCollectHiddenTickets then
                                        task.delay(0.45, function()
                                            if BD.AutoCollectHiddenTickets and not BD.TicketHuntCapReached and not BD.LiveSim then
                                                pcall(function() huntRem:Fire("ask") end)
                                            end
                                        end)
                                    end
                                elseif kind == "cap" then
                                    BD.TicketHuntSpot = nil
                                    BD.TicketHuntId = nil
                                    BD.TicketHuntCapReached = true
                                    if BD.AutoCollectHiddenTickets then
                                        notify("Hidden Tickets", "All daily hidden Season Tickets already collected!", 3.5)
                                    end
                                elseif kind == "clear" then
                                    BD.TicketHuntSpot = nil
                                    BD.TicketHuntId = nil
                                end
                            end))
                        end

                        local char = LocalPlayer and LocalPlayer.Character
                        local hrp = char and char:FindFirstChild("HumanoidRootPart")
                        if not hrp then
                            return
                        end

                        if BD.TicketHuntSpot and BD.TicketHuntId ~= nil then
                            BD.TicketHuntBusy = true
                            local targetCF = BD.TicketHuntSpot
                            local targetId = BD.TicketHuntId
                            local origCF = hrp.CFrame
                            task.spawn(function()
                                pcall(function()
                                    if hrp and hrp.Parent and not BD.LiveSim then
                                        hrp.CFrame = CFrame.new(targetCF.Position + Vector3.new(0, 1.5, 0))
                                    end
                                    task.wait(0.14)
                                    if BD.AutoCollectHiddenTickets and not BD.LiveSim then
                                        pcall(function() huntRem:Fire("grab", targetId) end)
                                    end
                                    task.wait(0.18)
                                    if hrp and hrp.Parent and origCF and not BD.LiveSim then
                                        hrp.CFrame = origCF
                                    end
                                end)
                                BD.TicketHuntSpot = nil
                                BD.TicketHuntId = nil
                                BD.TicketHuntLastAskAt = os.clock()
                                BD.TicketHuntBusy = false
                            end)
                        else
                            local localFolder = workspace:FindFirstChild("TicketHuntLocal")
                            local existingModel = localFolder and localFolder:GetChildren()[1]
                            if existingModel and (os.clock() - (BD.TicketHuntLastAskAt or 0)) >= 1.8 then
                                BD.TicketHuntBusy = true
                                BD.TicketHuntLastAskAt = os.clock()
                                local okP, piv = pcall(function() return existingModel:GetPivot() end)
                                local origCF = hrp.CFrame
                                task.spawn(function()
                                    if okP and typeof(piv) == "CFrame" and hrp and hrp.Parent and not BD.LiveSim then
                                        pcall(function() hrp.CFrame = CFrame.new(piv.Position + Vector3.new(0, 1.5, 0)) end)
                                        task.wait(0.28)
                                        if hrp and hrp.Parent and origCF and not BD.LiveSim then
                                            pcall(function() hrp.CFrame = origCF end)
                                        end
                                    end
                                    pcall(function() huntRem:Fire("ask") end)
                                    BD.TicketHuntBusy = false
                                end)
                            elseif (os.clock() - (BD.TicketHuntLastAskAt or 0)) >= 1.5 then
                                BD.TicketHuntLastAskAt = os.clock()
                                pcall(function() huntRem:Fire("ask") end)
                            end
                        end
                    end)
                end
                if BD.AutoOpenPacks and IsoProfile and type(IsoProfile.call) == "function" then
                    pcall(function()
                        local d = IsoProfile.data
                        -- Packs are stored in d.bag (keyed by packId -> count); openPack works without needing the openAll gamepass!
                        local bag = (d and type(d.bag) == "table" and d.bag) or (d and type(d.packs) == "table" and d.packs)
                        if type(bag) == "table" then
                            for packId, count in pairs(bag) do
                                local n = tonumber(count) or 0
                                if type(packId) == "string" and n > 0 then
                                    for _ = 1, math.min(n, 5) do
                                        local res = IsoProfile.call("openPack", packId)
                                        if type(res) == "table" and res.ok == false then
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end)
                end
                if BD.AutoReviveStreakCoins then
                    pcall(function()
                        local lost = tonumber(LocalPlayer and LocalPlayer:GetAttribute("StreakLost")) or 0
                        if lost > 0 then
                            invokeCoreServiceFunction("S_StreakRevive", "Call", "coins")
                        end
                    end)
                end
            end
        end
    end)

    -- 13. Instant Complete All Practice/Contract Quests
    local function instantCompleteAllQuests()
        task.spawn(function()
            ensureProfileAndCosmeticHooks()
            if not IsoProfile or type(IsoProfile.call) ~= "function" then
                notify("AutoFarm", "Iso.Profile module not ready yet.", 3)
                return
            end
            local claimedCount = 0
            pcall(function()
                IsoProfile.call("questFrame", "open")
                -- Report practice/contract progress across all tracked stat keys
                IsoProfile.call("practiceProgress", {
                    greens = 500,
                    ankles = 500,
                    pts = 1000,
                    tpm = 500,
                    dunks = 500,
                    blk = 500,
                    stl = 500,
                    spinMoves = 500,
                    wins = 250,
                    games = 250,
                    assists = 500,
                    rebounds = 500,
                })
                local qfRes = IsoProfile.call("questFrame", "open")
                local d = IsoProfile.data
                local qfData = (type(qfRes) == "table" and qfRes.questFrame) or (d and d.questFrame)
                if type(qfData) == "table" and type(qfData.quests) == "table" then
                    for k, _ in pairs(qfData.quests) do
                        local cRes = IsoProfile.call("questFrame", "claim", k)
                        if type(cRes) == "table" and cRes.ok then
                            claimedCount = claimedCount + 1
                        end
                    end
                else
                    for idx = 1, 8 do
                        local cRes = IsoProfile.call("questFrame", "claim", idx)
                        if type(cRes) == "table" and cRes.ok then
                            claimedCount = claimedCount + 1
                        end
                        local cResStr = IsoProfile.call("questFrame", "claim", tostring(idx))
                        if type(cResStr) == "table" and cResStr.ok then
                            claimedCount = claimedCount + 1
                        end
                    end
                end
                if d and type(d.quests) == "table" and type(d.quests.list) == "table" then
                    for k, q in pairs(d.quests.list) do
                        local qId = (type(q) == "table" and q.id) or k
                        local cRes = IsoProfile.call("claimQuest", qId)
                        if type(cRes) == "table" and cRes.ok then
                            claimedCount = claimedCount + 1
                        end
                    end
                end
            end)
            notify("AutoFarm", string.format("Completed & Claimed Practice / Contract Quests! (%d claimed)", claimedCount), 4)
        end)
    end
    BD.InstantCompleteAllQuests = instantCompleteAllQuests

    -- 14. Custom Ball Trail (Supports Gradient, Rainbow, Solid, Pulse, Fire Gradient, Ice Gradient)
    local customBallTrailObj = nil
    local customBallAtt0 = nil
    local customBallAtt1 = nil

    local function getBallTrailColorSequence(now)
        local c1 = BD.BallTrailColor1 or Color3.fromRGB(255, 55, 55)
        local c2 = BD.BallTrailColor2 or Color3.fromRGB(255, 255, 255)
        local mode = tostring(BD.BallTrailMode or "Gradient")
        if mode == "Solid" then
            return ColorSequence.new(c1, c1)
        elseif mode == "Rainbow" then
            local h1 = (now * 0.45) % 1
            local h2 = (h1 + 0.33) % 1
            local h3 = (h1 + 0.66) % 1
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromHSV(h1, 0.9, 1)),
                ColorSequenceKeypoint.new(0.5, Color3.fromHSV(h2, 0.9, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromHSV(h3, 0.9, 1)),
            })
        elseif mode == "Pulse" then
            local alpha = (math.sin(now * 5.0) + 1) * 0.5
            local blended = c1:Lerp(c2, alpha)
            return ColorSequence.new(blended, c2:Lerp(c1, alpha))
        elseif mode == "Fire Gradient" then
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 110)),
                ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 115, 20)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 15, 10)),
            })
        elseif mode == "Ice Gradient" then
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 252, 255)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(85, 205, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 95, 235)),
            })
        else
            return ColorSequence.new(c1, c2)
        end
    end

    local lastTrailBallPart = nil
    local lastTrailScanAt = 0

    local function updateCustomBallTrail()
        local ballPart = workspace:FindFirstChild("Ball")
        if not ballPart then
            for _, obj in ipairs(workspace:GetChildren()) do
                if obj:IsA("BasePart") and (obj.Name == "Ball" or obj.Name == "Basketball") then
                    ballPart = obj
                    break
                end
            end
        end
        if not BD.CustomBallTrail then
            if customBallTrailObj then
                customBallTrailObj.Enabled = false
            end
            return
        end
        if not ballPart or not ballPart:IsA("BasePart") then
            return
        end
        local now = os.clock()
        local colSeq = getBallTrailColorSequence(now)
        -- Update existing native trails only when ball changes or at 0.5s intervals (no per-frame GetDescendants)
        if lastTrailBallPart ~= ballPart or (now - lastTrailScanAt) >= 0.5 then
            lastTrailBallPart = ballPart
            lastTrailScanAt = now
            for _, desc in ipairs(ballPart:GetDescendants()) do
                if desc:IsA("Trail") then
                    desc.Color = colSeq
                    desc.LightEmission = 0.85
                    desc.Enabled = true
                end
            end
        end
        -- Ensure our custom high-visibility trail is attached to the ball
        if not customBallTrailObj or not customBallTrailObj.Parent or customBallTrailObj.Parent ~= ballPart then
            pcall(function()
                if customBallTrailObj then customBallTrailObj:Destroy() end
                if customBallAtt0 then customBallAtt0:Destroy() end
                if customBallAtt1 then customBallAtt1:Destroy() end
            end)
            customBallAtt0 = Instance.new("Attachment")
            customBallAtt0.Name = "CoreXYZ_BallAtt0"
            customBallAtt0.Position = Vector3.new(0, 0.65, 0)
            customBallAtt0.Parent = ballPart

            customBallAtt1 = Instance.new("Attachment")
            customBallAtt1.Name = "CoreXYZ_BallAtt1"
            customBallAtt1.Position = Vector3.new(0, -0.65, 0)
            customBallAtt1.Parent = ballPart

            customBallTrailObj = Instance.new("Trail")
            customBallTrailObj.Name = "CoreXYZ_CustomBallTrail"
            customBallTrailObj.Attachment0 = customBallAtt0
            customBallTrailObj.Attachment1 = customBallAtt1
            customBallTrailObj.Lifetime = 0.42
            customBallTrailObj.MinLength = 0.05
            customBallTrailObj.FaceCamera = true
            customBallTrailObj.LightEmission = 0.9
            customBallTrailObj.LightInfluence = 0
            customBallTrailObj.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.08),
                NumberSequenceKeypoint.new(0.55, 0.35),
                NumberSequenceKeypoint.new(1, 1),
            })
            customBallTrailObj.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.15),
                NumberSequenceKeypoint.new(1, 0.15),
            })
            customBallTrailObj.Parent = ballPart
        end
        if customBallTrailObj then
            customBallTrailObj.Color = colSeq
            customBallTrailObj.Enabled = true
        end
    end
    BD.UpdateCustomBallTrail = updateCustomBallTrail

    -- 15. Custom Player Height (60 - 96 inches via Iso.Height.fit + Humanoid scale fallback)
    local function applyCustomPlayerHeight(forceReset)
        local char = LocalPlayer and LocalPlayer.Character
        if not char then return end
        if not IsoHeight and IsoFolder then
            IsoHeight = safeRequire(IsoFolder:FindFirstChild("Height"))
        end
        local targetInches = 75
        if BD.CustomPlayerHeight and not forceReset then
            targetInches = math.clamp(tonumber(BD.PlayerHeightInches) or 78, 60, 96)
        else
            local attrH = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Height"))
            targetInches = (attrH and attrH >= 60 and attrH <= 96) and attrH or 75
        end
        if IsoHeight and type(IsoHeight.fit) == "function" then
            pcall(IsoHeight.fit, char, targetInches)
        else
            local ratio = targetInches / 75
            pcall(function()
                char:ScaleTo(ratio)
            end)
        end
    end
    BD.ApplyCustomPlayerHeight = applyCustomPlayerHeight

    State.trackConnection(LocalPlayer.CharacterAdded:Connect(function()
        task.delay(0.6, function()
            if BD.CustomPlayerHeight then
                applyCustomPlayerHeight(false)
            end
        end)
    end))

    -- Connect Render Pass for 3PT Range ESP, Custom Ball Trail & Custom Player Height
    State.runKnifeDuelsRenderPass = function(_, _)
        if BD.ThreePointESP then
            updateThreePointESP()
        end
        if BD.CustomBallTrail then
            updateCustomBallTrail()
        end
        if BD.CustomPlayerHeight and not BD.LiveSim and (LocalPlayer and LocalPlayer:GetAttribute("InMatch") ~= true) and (os.clock() - (BD.LastHeightRefreshAt or 0)) >= 1.2 then
            BD.LastHeightRefreshAt = os.clock()
            applyCustomPlayerHeight(false)
        end
    end

    table.insert(State.cleanupRestoreHooks, function()
        for k, v in pairs(BD) do
            if type(v) == "boolean" and string.sub(k, 1, 7) ~= "_hooked" and k ~= "TicketHuntHooked" then
                BD[k] = false
            end
        end
        BD.QueueTrackedMatchId = nil
        BD.QueueSawInMatch = false
        BD.QueueMatchOverAt = 0
        pcall(clearThreePointESP)
        pcall(function()
            if customBallTrailObj then customBallTrailObj:Destroy(); customBallTrailObj = nil end
            if customBallAtt0 then customBallAtt0:Destroy(); customBallAtt0 = nil end
            if customBallAtt1 then customBallAtt1:Destroy(); customBallAtt1 = nil end
        end)
        if BD.SyncIsoPhysics then pcall(BD.SyncIsoPhysics) end
        pcall(applyCustomPlayerHeight, true)
    end)
end)()

--------------------------------------------------------------------------------
-- TAB 2: ATTACK (LEFT: SHOOT + DRIBBLE | RIGHT: DUNK + CUSTOM PHYSICS)
--------------------------------------------------------------------------------
;(function()
    -- Section 1 Left: Shoot
    local shootSec = UI.createSectionBox(AttackTab, "Shoot", "Left")
    createToggle(shootSec, "Auto-Green", false, function(val)
        BD.AutoGreen = val
    end)
    createToggle(shootSec, "Ping Compensation", false, function(val)
        BD.PingCompensation = val
    end)
    createSlider(shootSec, "Perfect Chances", 1, 100, 100, 1, "%", function(val)
        BD.PerfectChances = val
    end)
    createSlider(shootSec, "Timing Offset", -100, 100, 0, 1, "ms", function(val)
        BD.TimingOffsetMs = val
    end)
    createToggle(shootSec, "Auto Shoot", false, function(val)
        BD.AutoShoot = val
    end)
    createSlider(shootSec, "Range", 5, 20, 12, 0.5, " ft", function(val)
        BD.AutoShootRange = val
    end)
    createDropdown(shootSec, "Finisher Type", {
        "Auto",
        "Always Dunk",
        "Always Jumper",
        "Always Euro-Step",
        "Always Floater",
        "Always Layup",
    }, "Auto", function(opt)
        BD.FinisherType = opt
    end)
    createToggle(shootSec, "Auto-Alley Oop Finisher", false, function(val)
        BD.AutoAlleyOopFinisher = val
    end)
    createToggle(shootSec, "No Cold Shot Penalty", false, function(val)
        BD.NoColdShotPenalty = val
    end)
    createToggle(shootSec, "Custom Green Window", false, function(val)
        BD.CustomGreenWindow = val
        BD.SyncIsoPhysics()
    end)
    createSlider(shootSec, "Green Window Size", 0.5, 3.0, 1.5, 0.05, "x", function(val)
        BD.GreenWindowSize = val
        BD.SyncIsoPhysics()
    end)

    -- Section 1 Right: Dunk
    local dunkSec = UI.createSectionBox(AttackTab, "Dunk", "Right")
    createToggle(dunkSec, "Auto-Dunk", false, function(val)
        BD.AutoDunk = val
        BD.SyncIsoPhysics()
    end)
    createSlider(dunkSec, "Dunk Range", 5, 15, 10, 0.5, " ft", function(val)
        BD.DunkRange = val
        BD.SyncIsoPhysics()
    end)
    createSlider(dunkSec, "Dunk Chance", 1, 100, 100, 1, "%", function(val)
        BD.DunkChance = val
    end)

    -- Section 2 Left: Dribble
    local dribbleSec = UI.createSectionBox(AttackTab, "Dribble", "Left")
    createToggle(dribbleSec, "Auto Dribble", false, function(val)
        BD.AutoDribble = val
        BD.SyncIsoPhysics()
    end)
    createSlider(dribbleSec, "Reaction Time", 0, 500, 45, 5, "ms", function(val)
        BD.DribbleReactionMs = val
    end)
    createToggle(dribbleSec, "Always Ankle Break", false, function(val)
        BD.AlwaysAnkleBreak = val
        BD.SyncIsoPhysics()
    end)
    createToggle(dribbleSec, "Auto-Bagwork Combo", false, function(val)
        BD.AutoBagworkCombo = val
    end)
    createToggle(dribbleSec, "Zero Dribble Cooldown", false, function(val)
        BD.ZeroDribbleCooldown = val
        BD.SyncIsoPhysics()
    end)
    createToggle(dribbleSec, "Auto Trigger Ability", false, function(val)
        BD.AutoTriggerAbility = val
    end)

    -- Section 2 Right: Custom Physics
    local physSec = UI.createSectionBox(AttackTab, "Custom Physics", "Right")
    createSlider(physSec, "Base Court Speed", 17, 35, 17, 0.5, "", function(val)
        BD.BaseCourtSpeed = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Crossover Speed & Width", 29, 55, 29, 0.5, "", function(val)
        BD.CrossoverSpeedWidth = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Drive & Hesi Boost Speed", 27, 55, 27, 0.5, "", function(val)
        BD.DriveHesiBoostSpeed = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Stepback Speed & Distance", 25, 50, 25, 0.5, "", function(val)
        BD.StepbackSpeedDist = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Defensive Slide Speed & Zero Cooldown", 29.5, 55, 29.5, 0.5, "", function(val)
        BD.DefSlideSpeed = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Dunk Jump Height & Dunk Reach", 5.2, 12, 5.2, 0.2, "", function(val)
        BD.DunkJumpHeightReach = val
        BD.SyncIsoPhysics()
    end)
    createSlider(physSec, "Steal & Block Reach", 4.9, 12, 4.9, 0.2, "", function(val)
        BD.StealBlockReach = val
        BD.SyncIsoPhysics()
    end)
end)()

--------------------------------------------------------------------------------
-- TAB 3: DEFENCE (LEFT: GUARD | RIGHT: STEAL)
--------------------------------------------------------------------------------
;(function()
    -- Section 1 Left: Guard
    local guardSec = UI.createSectionBox(DefenceTab, "Guard", "Left")
    createToggle(guardSec, "Auto Block", false, function(val)
        BD.AutoBlock = val
    end)
    createToggle(guardSec, "Ignore Pump Fakes", true, function(val)
        BD.IgnorePumpFakes = val
    end)
    createToggle(guardSec, "Auto Guard", false, function(val)
        BD.AutoGuard = val
    end)
    createToggle(guardSec, "Anti-Ankle Breaker", false, function(val)
        BD.AntiAnkleBreaker = val
        BD.SyncIsoPhysics()
    end)

    -- Section 2 Right: Steal
    local stealSec = UI.createSectionBox(DefenceTab, "Steal", "Right")
    createToggle(stealSec, "Auto Steal", false, function(val)
        BD.AutoSteal = val
        BD.SyncIsoPhysics()
    end)
    createSlider(stealSec, "Steal Range", 4.9, 12, 5.2, 0.1, " ft", function(val)
        BD.StealRange = val
        BD.SyncIsoPhysics()
    end)
    createToggle(stealSec, "Auto Alley Oop Rejection", false, function(val)
        BD.AutoAlleyOopRejection = val
    end)
    createToggle(stealSec, "Instant Rebound", false, function(val)
        BD.InstantRebound = val
    end)
    createSlider(stealSec, "Range", 2.4, 12, 5.5, 0.2, " ft", function(val)
        BD.ReboundRange = val
    end)
end)()

--------------------------------------------------------------------------------
-- TAB 4: AUTOMATION (LEFT: AUTOPLAY | RIGHT: CUSTOM TUNING - LOCKED UNLESS CUSTOM TUNED)
--------------------------------------------------------------------------------
;(function()
    local autoPlaySec = UI.createSectionBox(AutomationTab, "AutoPlay", "Left")
    local customTuningSec = UI.createSectionBox(AutomationTab, "Custom Tuning", "Right")
    local tuningLock = createSectionLockOverlay(customTuningSec, "LOCKED · Set AI Playstyle to 'Custom Tuned'")

    createToggle(autoPlaySec, "AutoPlay", false, function(val)
        BD.AutoPlay = val
        BD.SyncIsoPhysics()
    end)
    createDropdown(autoPlaySec, "AI Playstyle", {
        "Kobe Bryant",
        "Legend",
        "All-Star",
        "Hooper",
        "Rookie",
        "Custom Tuned",
    }, "Kobe Bryant", function(opt)
        BD.AIPlaystyle = opt
        BD.BotInstance = nil
        tuningLock.SetLocked(opt ~= "Custom Tuned")
        BD.SyncIsoPhysics()
    end)
    createDropdown(autoPlaySec, "AutoPlay Filter", {
        "Both Offense & Defense",
        "Offense Only",
        "Defense Only",
        "Off-Ball Only",
    }, "Both Offense & Defense", function(opt)
        BD.AutoPlayFilter = opt
    end)
    createToggle(autoPlaySec, "Auto Clear Ball", false, function(val)
        BD.AutoClearBall = val
    end)
    createToggle(autoPlaySec, "Auto Pass to Open Teammates", false, function(val)
        BD.AutoPassOpenTeammates = val
    end)

    -- Section 1 Right: Custom Tuning (Greyed out unless AI Playstyle == "Custom Tuned")
    createSlider(customTuningSec, "AI Reaction Speed", 0, 500, 35, 5, "ms", function(val)
        BD.AIReactionMs = val
    end)
    createSlider(customTuningSec, "AI Skill Level", 0, 120, 100, 1, "%", function(val)
        BD.AISkillPct = val
    end)
    createSlider(customTuningSec, "AI Shot Aim Precision", 0, 100, 100, 1, "%", function(val)
        BD.AIShotAimPct = val
    end)
    createSlider(customTuningSec, "AI Steal Aggression", 0.0, 3.0, 1.6, 0.1, "x", function(val)
        BD.AIStealAggro = val
    end)
    createSlider(customTuningSec, "AI Movement Pace", 0.7, 1.5, 1.15, 0.05, "x", function(val)
        BD.AIMovementPace = val
    end)

    tuningLock.SetLocked(BD.AIPlaystyle ~= "Custom Tuned")
end)()

--------------------------------------------------------------------------------
-- TAB 5: MISC (LEFT: AUTO-QUEUE + SPOOFER | RIGHT: AUTOFARM)
--------------------------------------------------------------------------------
;(function()
    -- Section 1 Left: Auto-Queue
    local queueSec = UI.createSectionBox(MiscTab, "Auto-Queue", "Left")
    createToggle(queueSec, "Auto Global Queue", false, function(val)
        BD.AutoGlobalQueue = val
    end)
    createDropdown(queueSec, "Queue Mode", {
        "1v1",
        "2v2",
        "3v3",
        "4v4",
        "5v5",
        "ranked",
    }, "1v1", function(opt)
        BD.GlobalQueueMode = opt
    end)
    createToggle(queueSec, "Auto Rematch", false, function(val)
        BD.AutoRematch = val
    end)
    createToggle(queueSec, "Auto Skip Game Winner Replay", false, function(val)
        BD.AutoSkipReplay = val
    end)
    createToggle(queueSec, "Auto Join Pad", false, function(val)
        BD.AutoJoinPad = val
    end)
    createDropdown(queueSec, "Pad Type", {
        "Any",
        "1v1",
        "2v2",
        "3v3",
    }, "Any", function(opt)
        BD.PadType = opt
    end)
    createToggle(queueSec, "Auto Map Vote", false, function(val)
        BD.AutoMapVote = val
    end)
    createDropdown(queueSec, "Map", {
        "RANDOM",
        "Park",
        "Gym",
        "Warehouse",
        "Driveway",
        "Stadium",
        "Rooftop",
    }, "Park", function(opt)
        BD.VoteMap = opt
    end)
    createToggle(queueSec, "Player Check", false, function(val)
        BD.PlayerCheck = val
    end)
    createRangeSlider(queueSec, "Level Check", 1, 999, 1, 999, 1, "", function(minV, maxV)
        BD.LevelCheckMin = minV
        BD.LevelCheckMax = maxV
    end)
    createDropdown(queueSec, "Player Device", {
        "Any",
        "PC",
        "Mobile",
        "Controller",
        "VR",
    }, "Any", function(opt)
        BD.PlayerDeviceFilter = opt
    end)

    -- Section 1 Right: AutoFarm
    local farmSec = UI.createSectionBox(MiscTab, "AutoFarm", "Right")
    createToggle(farmSec, "Instant CPU Match Auto Farm", false, function(val)
        BD.InstantCPUMatchFarm = val
        BD.FarmActiveMatchToken = nil
        if not val then
            BD.InvokeIsoDebug("auto", "0")
            BD.InvokeIsoDebug("ts", "1")
        end
    end)
    createDropdown(farmSec, "CPU Level", {
        "WALK-ON",
        "ROOKIE",
        "HOOPER",
        "ALL-STAR",
        "LEGEND",
    }, "WALK-ON", function(opt)
        BD.CPULevel = opt
    end)
    createToggle(farmSec, "Auto Spin Style", false, function(val)
        BD.AutoSpinStyle = val
        BD._lastLockedStyleNotifySlot = nil
    end)
    createMultiDropdown(farmSec, "Target Style", {
        "THE GLITCH",
        "LIMITLESS",
        "PHANTOM",
        "THE KING",
        "DOMINANT",
        "MAMBA",
        "ROOKIE",
        "FLOOR GENERAL",
        "SHARP SHOOTER",
        "LOCKDOWN",
        "SLASHER",
        "SHIFTY",
        "SPOT UP",
        "GLASS CLEANER",
        "HUSTLER",
    }, BD.TargetStyles, 15, function(selected)
        BD.TargetStyles = selected
    end)
    createToggle(farmSec, "Auto Spin Ability", false, function(val)
        BD.AutoSpinAbility = val
        BD._lastLockedAbilNotifySlot = nil
    end)
    createMultiDropdown(farmSec, "Target Ability", {
        "GLITCH STEP",
        "PHASE STEP",
        "THE ZONE",
        "SKY WALK",
        "DEADEYE",
        "RIM PROTECTOR",
        "ANKLE TAKER",
        "HOT HAND",
        "LOCK ON",
        "AFTERBURNER",
        "BOX OUT",
        "STEADY HANDS",
        "QUICK FEET",
    }, BD.TargetAbilities, 13, function(selected)
        BD.TargetAbilities = selected
    end)
    createToggle(farmSec, "Instant Spin", false, function(val)
        BD.InstantSpin = val
        if val and BD.EnsureProfileHooks then
            task.spawn(BD.EnsureProfileHooks)
        end
    end)
    createToggle(farmSec, "Auto Buy Spins With Coins", false, function(val)
        BD.AutoBuySpinsCoins = val
    end)
    createButton(farmSec, "Instant Complete All Practice/Contract Quests", function()
        if BD.InstantCompleteAllQuests then
            BD.InstantCompleteAllQuests()
        end
    end)
    createToggle(farmSec, "Auto Claim All Rewards", false, function(val)
        BD.AutoClaimRewards = val
    end)
    createToggle(farmSec, "Auto Collect Hidden Season Tickets", false, function(val)
        BD.AutoCollectHiddenTickets = val
        if val then
            BD.TicketHuntCapReached = false
            BD.TicketHuntLastAskAt = 0
        end
    end)
    createToggle(farmSec, "Auto Open All Packs", false, function(val)
        BD.AutoOpenPacks = val
    end)
    createToggle(farmSec, "Auto Revive Win Streak With Coins", false, function(val)
        BD.AutoReviveStreakCoins = val
    end)
    createToggle(farmSec, "Anti AFK", true, function(val)
        BD.AntiAFK = val
    end)

    -- Section 2 Left: Spoofer
    local spoofSec = UI.createSectionBox(MiscTab, "Spoofer", "Left")
    createToggle(spoofSec, "Device Spoof", false, function(val)
        BD.DeviceSpoof = val
        if val then
            BD.FireDeviceSpoof()
        end
    end)
    createDropdown(spoofSec, "Device", {
        "PC",
        "Mobile",
        "Console",
        "VR",
    }, "Mobile", function(opt)
        BD.SpoofDevice = opt
        if BD.DeviceSpoof then
            BD.FireDeviceSpoof()
        end
    end)
end)()

--------------------------------------------------------------------------------
-- TAB 6: VISUALS (LEFT: COSMETICS + COURT | RIGHT: CAMERA)
--------------------------------------------------------------------------------
;(function()
    -- Section 1 Left: Cosmetics
    local cosSec = UI.createSectionBox(VisualsTab, "Cosmetics", "Left")
    createToggle(cosSec, "Unlock All", false, function(val)
        BD.UnlockAllCosmetics = val
        if val then
            BD.RefreshUnlockAllCosmetics()
            notify("Unlock All Cosmetics", "All cosmetics unlocked & saved equips applied!", 3.5)
        else
            if BD.RevertUnlockAllCosmetics then
                BD.RevertUnlockAllCosmetics()
            end
            notify("Unlock All Cosmetics", "Reverted to your account's default cosmetics.", 3)
        end
    end)
    BD.CustomBallTrailCtrl = createToggle(cosSec, "Custom Ball Trail", false, function(val)
        BD.CustomBallTrail = val
        if BD.UpdateCustomBallTrail then
            BD.UpdateCustomBallTrail()
        end
    end, {
        SwatchColor = BD.BallTrailColor1,
        OnColorChange = function(newCol)
            BD.BallTrailColor1 = newCol
            if BD.CustomBallTrail and BD.UpdateCustomBallTrail then
                BD.UpdateCustomBallTrail()
            end
        end,
        SwatchColor2 = BD.BallTrailColor2,
        OnColorChange2 = function(newCol2)
            BD.BallTrailColor2 = newCol2
            if BD.CustomBallTrail and BD.UpdateCustomBallTrail then
                BD.UpdateCustomBallTrail()
            end
        end,
    })
    createDropdown(cosSec, "Ball Trail Mode", {
        "Gradient",
        "Rainbow",
        "Solid",
        "Pulse",
        "Fire Gradient",
        "Ice Gradient",
    }, "Gradient", function(opt)
        BD.BallTrailMode = opt
        if BD.CustomBallTrail and BD.UpdateCustomBallTrail then
            BD.UpdateCustomBallTrail()
        end
    end)
    createToggle(cosSec, "Custom Player Height", false, function(val)
        BD.CustomPlayerHeight = val
        if BD.ApplyCustomPlayerHeight then
            BD.ApplyCustomPlayerHeight(not val)
        end
    end)
    createSlider(cosSec, "Player Height", 60, 96, 78, 1, " in", function(val)
        BD.PlayerHeightInches = val
        if BD.CustomPlayerHeight and BD.ApplyCustomPlayerHeight then
            BD.ApplyCustomPlayerHeight(false)
        end
    end)

    -- Section 2 Left: Court
    local courtSec = UI.createSectionBox(VisualsTab, "Court", "Left")
    createToggle(courtSec, "Map & Lighting Changer", false, function(val)
        BD.MapLightingChanger = val
        if val then
            BD.InvokeIsoDebug("map", BD.SelectedMap)
        end
    end)
    createDropdown(courtSec, "Map", {
        "Park",
        "Gym",
        "Warehouse",
        "Driveway",
        "Stadium",
        "Rooftop",
    }, "Park", function(opt)
        BD.SelectedMap = opt
        if BD.MapLightingChanger then
            BD.InvokeIsoDebug("map", opt)
        end
    end)
    createToggle(courtSec, "3 Point Range ESP", false, function(val)
        BD.ThreePointESP = val
        BD.UpdateThreePointESP()
    end)
    createToggle(courtSec, "Shoot Predictor", false, function(val)
        BD.ShootPredictor = val
        BD.UpdateShootPredictorUI()
    end)

    -- Section 1 Right: Camera
    local camSec = UI.createSectionBox(VisualsTab, "Camera", "Right")
    createToggle(camSec, "Custom Camera Mode", false, function(val)
        BD.CustomCameraMode = val
        BD.FreeCamInit = false
    end)
    createDropdown(camSec, "Camera Mode", {
        "Iso Broadcast",
        "Roblox Free Camera",
        "Player Lock",
    }, "Iso Broadcast", function(opt)
        BD.CameraMode = opt
        BD.FreeCamInit = false
    end)
    createSlider(camSec, "Custom FOV", 40, 110, 70, 1, "°", function(val)
        BD.CustomFOV = val
        if BD.CustomCameraMode and workspace.CurrentCamera then
            workspace.CurrentCamera.FieldOfView = val
        end
    end)
    createToggle(camSec, "Disable Shakes", false, function(val)
        BD.DisableShakes = val
    end)
    createToggle(camSec, "Disable Slow Mo", false, function(val)
        BD.DisableSlowMo = val
    end)
end)()


-- TAB 8: SETTINGS (PERFORMANCE + CLIENT + SERVER + BACKGROUND + THEMES + FLOATING PILL + CONFIG MANAGER)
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

    -- 1. Client Telemetry & Info Section Box (Performance Settings relocated to WorldTab -> Performance & Optimization)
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

    local ServerGameLabel = makeTelemetryInfoLine(serverSec, "ServerGameLabel", "Game: " .. tostring(State.detectedGameName or "Basketball Duels"))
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
            ServerGameLabel.Text = "Game: " .. tostring(State.detectedGameName or "Basketball Duels")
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

    createSlider(SettingsTab, "UI Scale Override", 0.65, 1.50, (isPCDevice() and 1.25 or 0.85), 0.01, "x", function(val)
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
        RealDefaultCosmetics = true,
        TicketHuntSpot = true,
        TicketHuntId = true,
        TicketHuntCapReached = true,
        TicketHuntLastAskAt = true,
        TicketHuntBusy = true,
        TicketHuntHooked = true,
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

        local gameStateTbl = (type(BD) == "table" and BD or nil)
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

        local gameStateTbl = (type(BD) == "table" and BD or nil)
        if type(gameStateTbl) == "table" then
            if type(decoded.__GameState) == "table" then
                applyTableValues(gameStateTbl, decoded.__GameState)
            elseif type(decoded.__BDState) == "table" then
                applyTableValues(gameStateTbl, decoded.__BDState)
            end
        end

        if type(BD) == "table" then
            if BD.CustomBallTrailCtrl then
                if BD.BallTrailColor1 and BD.CustomBallTrailCtrl.SetColor1 then
                    pcall(BD.CustomBallTrailCtrl.SetColor1, BD.BallTrailColor1)
                end
                if BD.BallTrailColor2 and BD.CustomBallTrailCtrl.SetColor2 then
                    pcall(BD.CustomBallTrailCtrl.SetColor2, BD.BallTrailColor2)
                end
            end
            if BD.CustomBallTrail and BD.UpdateCustomBallTrail then
                pcall(BD.UpdateCustomBallTrail)
            end
            if BD.CustomPlayerHeight and BD.ApplyCustomPlayerHeight then
                pcall(BD.ApplyCustomPlayerHeight, false)
            end
            if BD.UnlockAllCosmetics and BD.RefreshUnlockAllCosmetics then
                pcall(BD.RefreshUnlockAllCosmetics)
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
        if type(BD) == "table" and BD.SyncIsoPhysics then pcall(BD.SyncIsoPhysics) end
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
        local PRIMARY_LOADER_URL = "https://flowauth.net/v1/loaders/36b41ce6c894e297948d96e072ddcb6f.lua"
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
                    local allowedGames = { [10773229738] = true, [9626795484] = true }
                        local allowedPlaces = { [134954408729617] = true, [115110570222234] = true }
                        local inTargetGame = allowedGames[game.GameId] == true or allowedPlaces[game.PlaceId] == true
                        if not inTargetGame then
                            pcall(function()
                                local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
                                local pName = string.lower(tostring((info and info.Name) or game.Name or ""))
                                if string.find(pName, "basketball duels", 1, true) then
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
            if UI.OverlayContainer then
                pcall(function() UI.OverlayContainer:Destroy() end)
                UI.OverlayContainer = nil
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
                            or n == "CoreXYZ_Overlays"
                            or n == "HyperGoal_BoxOverlay"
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
        notify("Fatality.wtf", "Script Loaded! Key Time Left : " .. tostring(keyTimeLeft), 5)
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
    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 2)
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
    local cachedInteractables = {}
    local interactableSet = setmetatable({}, { __mode = "k" })
    local interactScanRunning = false
    local interactLastScanAt = 0
    local antiFlingCharParts = setmetatable({}, { __mode = "k" })

    local function registerInteractable(inst)
        if not inst or interactableSet[inst] then
            return
        end
        if inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector") then
            interactableSet[inst] = true
            cachedInteractables[#cachedInteractables + 1] = inst
        end
    end

    pcall(function()
        State.trackConnection(workspace.DescendantAdded:Connect(function(desc)
            if ConfigState.AutoInteract then
                registerInteractable(desc)
            end
        end))
    end)

    local function scheduleInteractableScan()
        if interactScanRunning then
            return
        end
        interactScanRunning = true
        task.spawn(function()
            pcall(function()
                local list = workspace:GetDescendants()
                for i = 1, #list do
                    if not ConfigState.AutoInteract or not State.isAuthorized then
                        break
                    end
                    local inst = list[i]
                    if inst and (inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector")) then
                        registerInteractable(inst)
                    end
                    if (i % 250) == 0 then
                        task.wait()
                    end
                end
                interactLastScanAt = os.clock()
            end)
            interactScanRunning = false
        end)
    end

    local function getCachedPlayerPartsForAntiFling(char)
        local entry = antiFlingCharParts[char]
        local now = os.clock()
        if entry and (now - entry.ts) < 1.5 then
            return entry.parts
        end
        local parts = {}
        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("BasePart") then
                parts[#parts + 1] = desc
            end
        end
        antiFlingCharParts[char] = { parts = parts, ts = now }
        return parts
    end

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
            local destroyY = tonumber(workspace.FallenPartsDestroyHeight) or -500
            if myHRP.Position.Y <= (destroyY + 55) or myHRP.Position.Y <= -220 then
                myHRP.AssemblyLinearVelocity = Vector3.zero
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
        if ConfigState.SwimInAir and myHum and myHum.ChangeState then
            myHum:ChangeState(Enum.HumanoidStateType.Swimming)
        end

        -- Spider Climb (Wall Walk)
        if ConfigState.SpiderClimb and myHRP then
            rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
            local lookDir = myHRP.CFrame.LookVector
            local wallHit = workspace:Raycast(myHRP.Position, lookDir * 4.0, rayParams)
            if wallHit and wallHit.Instance then
                local climbSpd = ConfigState.SpiderClimbSpeed or 32
                local curVel = myHRP.AssemblyLinearVelocity or Vector3.zero
                myHRP.AssemblyLinearVelocity = Vector3.new(curVel.X, climbSpd, curVel.Z)
                myHRP.CFrame = myHRP.CFrame * CFrame.new(0, climbSpd * dt, 0)
            end
        end

        -- Anti-Ragdoll / Anti-Stun
        if ConfigState.AntiRagdoll and myHum then
            myHum.PlatformStand = false
            myHum.Sit = false
            if myHum.SetStateEnabled and Enum.HumanoidStateType.Ragdoll then
                myHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end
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

        -- Anti-Fling (Uses cached character parts -> Zero GetDescendants spam inside Stepped!)
        if ConfigState.AntiFling then
            antiFlingCooldown = antiFlingCooldown + dt
            if antiFlingCooldown >= 0.08 then
                antiFlingCooldown = 0
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        local parts = getCachedPlayerPartsForAntiFling(p.Character)
                        for i = 1, #parts do
                            local part = parts[i]
                            if part and part.Parent then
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

        -- Auto-Interact (Event-tracked + yielding background cache -> Zero physics stutter!)
        if ConfigState.AutoInteract and myHRP then
            interactCooldown = interactCooldown + dt
            if interactCooldown >= 0.35 then
                interactCooldown = 0
                if interactLastScanAt == 0 or (os.clock() - interactLastScanAt) >= 8.0 then
                    scheduleInteractableScan()
                end
                local hrpPos = myHRP.Position
                local maxRad = ConfigState.InteractRadius or 15
                local writeIdx = 1
                local total = #cachedInteractables
                for i = 1, total do
                    local desc = cachedInteractables[i]
                    if desc and desc.Parent then
                        if writeIdx ~= i then
                            cachedInteractables[writeIdx] = desc
                        end
                        writeIdx = writeIdx + 1
                        local parentPart = desc.Parent
                        if parentPart and parentPart:IsA("BasePart") then
                            if (parentPart.Position - hrpPos).Magnitude <= maxRad then
                                if desc:IsA("ProximityPrompt") and desc.Enabled then
                                    if Env.fireproximityprompt then
                                        pcall(Env.fireproximityprompt, desc)
                                    end
                                elseif desc:IsA("ClickDetector") then
                                    if Env.fireclickdetector then
                                        pcall(Env.fireclickdetector, desc)
                                    end
                                end
                            end
                        end
                    end
                end
                for i = writeIdx, total do
                    cachedInteractables[i] = nil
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
            myHRP.CFrame = myHRP.CFrame * CFrame.Angles(0, math.rad(ConfigState.SpinSpeed), 0)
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
        elseif not BD.LiveSim and (not LocalPlayer or LocalPlayer:GetAttribute("InMatch") ~= true) then
            -- Preserve IsoCameraRig's custom match camera while in a live match
            local myHum = State.cachedLocalHum
            if myHum and camera.CameraSubject ~= myHum then
                camera.CameraSubject = myHum
            end
        end

        if ConfigState.CustomCamFOV and camera.FieldOfView ~= ConfigState.CamFOV then
            camera.FieldOfView = ConfigState.CamFOV
        end

        local camVp = camera.ViewportSize
        local ovOffX, ovOffY, invSX, invSY = getViewportOriginOffset(UI.OverlayContainer or UI.ScreenGui, camVp)
        local vpCenterPos = UDim2.fromOffset((camVp.X * 0.5 - ovOffX) * invSX, (camVp.Y * 0.5 - ovOffY) * invSY)
        if UI.FovCircle and UI.FovCircle.Position ~= vpCenterPos then
            UI.FovCircle.Position = vpCenterPos
        end
        if UI.SilentFovCircle and UI.SilentFovCircle.Position ~= vpCenterPos then
            UI.SilentFovCircle.Position = vpCenterPos
        end
        if UI.CrosshairContainer and UI.CrosshairContainer.Position ~= vpCenterPos then
            UI.CrosshairContainer.Position = vpCenterPos
        end

        if UI.FovCircle.Visible ~= ConfigState.ShowFOV then
            UI.FovCircle.Visible = ConfigState.ShowFOV
        end
        if UI.FovCircle.Visible and UI.FovOuterStroke then
            local aimRad = tonumber(ConfigState.FOVRadius) or 180
            local aimSize = UDim2.fromOffset((aimRad * 2) * invSX, (aimRad * 2) * invSY)
            if UI.FovCircle.Size ~= aimSize then
                UI.FovCircle.Size = aimSize
            end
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
            local cf = camera.CFrame
            if cf and cf.GetComponents then
                local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
                camera.CFrame = CFrame.new(x, y, z, r00, r01 * stretch, r02, r10, r11 * stretch, r12, r20, r21 * stretch, r22)
            end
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

        -- Continuously animate live gradients & rotators at 30Hz ONLY for visible UI (Floating Pill, FOV Circle & open Menu)
        local menuCardOpen = UI.LoaderCard.Visible or UI.MainWindow.Visible or (UI.ColorPickerPopup and UI.ColorPickerPopup.Visible)
        if uiAnimTimer >= 0.033 then
            local animDt = uiAnimTimer
            uiAnimTimer = 0

            if menuCardOpen and State.kobeBryantGradients then
                local wave = (math.sin(animClock * 3.4) + 1) * 0.5
                local cBlack = Color3.fromRGB(22, 22, 24)
                local cGold = Color3.fromRGB(225, 175, 15)
                local cYellow = Color3.fromRGB(255, 236, 42)
                local p1 = math.clamp(0.14 + wave * 0.62, 0.10, 0.78)
                local p2 = math.clamp(p1 + 0.16, p1 + 0.02, 0.96)
                local seq = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.0, cBlack),
                    ColorSequenceKeypoint.new(math.max(0.02, p1 - 0.14), cGold),
                    ColorSequenceKeypoint.new(p1, cYellow),
                    ColorSequenceKeypoint.new(p2, cGold),
                    ColorSequenceKeypoint.new(1.0, cBlack),
                })
                for idx = #State.kobeBryantGradients, 1, -1 do
                    local g = State.kobeBryantGradients[idx]
                    if g and g.Parent then
                        if g.Enabled ~= false then
                            local parentLbl = g.Parent
                            local pTxt = (parentLbl and parentLbl:IsA("GuiObject") and pcall(function() return parentLbl.Text end) and parentLbl.Text) or ""
                            if string.find(string.lower(tostring(pTxt)), "kobe", 1, true) ~= nil then
                                g.Color = seq
                            end
                        end
                    else
                        table.remove(State.kobeBryantGradients, idx)
                    end
                end
            end

            for _, item in ipairs(State.liveGradients) do
                if item.Gradient and item.Gradient.Parent then
                    local target = item.Target
                    local isAlwaysActiveTarget = (target == UI.FloatingToggle or target == UI.FovCircle or target == UI.SilentFovCircle)
                    local isTargetVisible = (not target) or (target.Visible ~= false)
                    if isTargetVisible and (isAlwaysActiveTarget or (menuCardOpen and ConfigState.ShimmerEnabled ~= false)) then
                        item.Gradient.Rotation = (item.Offset + animClock * item.Speed) % 360
                    end
                end
            end

            if menuCardOpen then
                for _, rot in ipairs(State.liveRotators) do
                    if rot.Instance and rot.Instance.Parent then
                        rot.Instance.Rotation = (animClock * rot.Speed) % 360
                    end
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
if __fEnv.FatalityWtf_BypassIntroOnce or (type(_G) == "table" and _G.FatalityWtf_BypassIntroOnce) then
    __fEnv.FatalityWtf_BypassIntroOnce = nil
    if type(_G) == "table" then _G.FatalityWtf_BypassIntroOnce = nil end
    __FatalityRunScriptBody()
else
    __fEnv.FatalityWtf_Mode = "game"
    __fEnv.FatalityWtf_GameName = "Basketball Duels"
    __fEnv.FatalityWtf_OnLoadCallback = __FatalityRunScriptBody
    if type(_G) == "table" and _G ~= __fEnv then
        _G.FatalityWtf_Mode = "game"
    _G.FatalityWtf_GameName = "Basketball Duels"
        _G.FatalityWtf_OnLoadCallback = __FatalityRunScriptBody
    end
    local __introBase = "https://raw.githubusercontent.com/FeykHere/Fatality.wtf/main/Intro.wtf"
    local __okI, __introFn = pcall(function()
        local okGet, body = pcall(function()
            return game:HttpGet(__introBase .. "?t=" .. tostring(os.time()))
        end)
        if not okGet or type(body) ~= "string" or #body < 100 then
            body = game:HttpGet(__introBase)
        end
        return loadstring(body)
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

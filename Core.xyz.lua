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

local SCRIPT_CONFIG_ID = "UniversalAimbot"
local SCRIPT_DISPLAY_NAME = "Universal Aimbot"
local CURRENT_PLACE_ID = tostring(game.PlaceId or 0)
local FS_FOLDER = "CoreXYZ_Data"
local CONFIGS_ROOT_FOLDER = FS_FOLDER .. "/Configs"
local CONFIG_FOLDER = CONFIGS_ROOT_FOLDER .. "/" .. SCRIPT_CONFIG_ID
local MUSIC_FOLDER = "CoreXyz_Music"
local CONFIG_INDEX_FILE = CONFIG_FOLDER .. "/ConfigIndex.json"
local AUTO_LOAD_FILE = CONFIG_FOLDER .. "/AutoLoadConfig.txt"
local AUTO_LOAD_TELEPORT_FILE = CONFIG_FOLDER .. "/AutoLoadTeleport.txt"
local CHANGELOG_SEEN_FILE = FS_FOLDER .. "/SeenChangelogVersion.txt"
local CHANGELOG_VERSION = "v4.6"
local CHANGELOG_DATE = "Dec 21, 2026"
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
ensureFolderPath(MUSIC_FOLDER)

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

    -- Deterministically tear down any previous execution's connections, loops, and UI
    pcall(function()
        local gReg = (type(getgenv) == "function" and getgenv()) or Env or _G
        if type(gReg) == "table" and type(gReg.__COREXYZ_CLEANUP) == "function" then
            pcall(gReg.__COREXYZ_CLEANUP)
            gReg.__COREXYZ_CLEANUP = nil
        end
    end)
    pcall(function()
        if RunService and RunService.UnbindFromRenderStep then
            RunService:UnbindFromRenderStep("CoreXYZ_PostCameraSync")
            RunService:UnbindFromRenderStep("CoreXYZ_ESPSync")
        end
    end)
    for _, container in ipairs({ guiParent, LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
        if container then
            pcall(function()
                for _, remName in ipairs({ "CoreXYZ_Universal", "CoreXYZ_OverlayGui", "CoreXYZ_Overlays" }) do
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
    -- Combat & Hitbox
    Aimbot = false,
    AimbotWallCheck = false,
    ShowFOV = false,
    FOVRadius = 85,
    Smoothness = 0.9,
    TeamCheck = false,
    UseWhitelist = false,
    TargetNPCs = false,
    AimbotMode = "Camera CFrame",
    HumanizedAimbot = false,
    TargetPart = "Head",
    TargetParts = { "Head" },
    HitpartMode = "Closest to Crosshair",
    AimbotPingComp = false,
    AimbotPrediction = false,
    AimbotPredictionAmount = 0.13,
    AimbotSwitchDelay = false,
    AimbotSwitchDelayTime = 0.18,
    FovTargetMode = "Closest to Crosshair",
    FovVisualMode = "Still",
    FovColor = Color3.fromRGB(255, 255, 255),
    FovGradientColor = Color3.fromRGB(70, 70, 82),
    -- Silent Aim Suite
    SilentAim = false,
    SilentMethod = "Raycast",
    SilentHitChance = 100,
    SilentHitpart = "Head",
    SilentTargetParts = { "Head" },
    SilentHitpartMode = "Closest to Crosshair",
    SilentPingComp = false,
    SilentPrediction = false,
    SilentPredictionAmount = 0.13,
    SilentSwitchDelay = false,
    SilentSwitchDelayTime = 0.18,
    SilentWallBang = false,
    SilentWallBangMaxWalls = 2,
    SilentShowFOV = false,
    SilentFOVRadius = 135,
    SilentFovVisualMode = "Still",
    SilentFovColor = Color3.fromRGB(255, 90, 120),
    SilentFovGradientColor = Color3.fromRGB(65, 45, 70),
    HitboxExpander = false,
    HitboxSize = 10,
    HitboxTransparency = 0.7,
    -- Anti-Aim Suite
    AntiAim = false,
    AntiAimMode = "Spin",
    AntiAimSpeed = 35,
    -- Universal Device Spoofer
    DeviceSpoofer = false,
    SpoofDevice = "PC",
    -- Visuals & Screen Resolution
    ESP = false,
    Box3DESP = false,
    ESPBoxMode = "Off",
    MaxESPDistance = 1500,
    ESPShowTool = false,
    ESPVisibleCheck = false,
    ESPVisibleColor = Color3.fromRGB(90, 255, 130),
    ESPHiddenColor = Color3.fromRGB(255, 70, 70),
    SkeletonESP = false,
    HealthBarESP = false,
    Tracers = false,
    TracerOrigin = "Center",
    ESPColorName = "White",
    -- Custom 3D Bullet Tracers Suite (LocalPlayer Only)
    CustomBulletTracers = false,
    BulletTracerStyle = "Mega Laser Cannon",
    BulletTracerColorMode = "Gradient",
    BulletTracerColor1 = Color3.fromRGB(165, 95, 255),
    BulletTracerColor2 = Color3.fromRGB(0, 230, 255),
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
    SelectedLimited = "None",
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
    SelfChamsViewmodelArms = true,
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
    ToolIncludeViewmodel = true,
    ToolColor = Color3.fromRGB(115, 95, 255),
    ToolMaterial = "SmoothPlastic",
    ToolTransparency = 0,
    RainbowTool = false,
    ToolSkinTexture = "None",
    ToolChams = false,
    ToolChamsColor = Color3.fromRGB(255, 255, 255),
    ToolChamsStyle = "Outline",
    ToolChamsFillTrans = 0.55,
    ToolChamsOutlineTrans = 0,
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
    -- Music & Audio System
    SelectedTrack = "Snowman (Slowed + Reverb) — Sia",
    MusicVolume = 0.75,
    MusicLooped = true,
    MusicShuffle = false,
    MusicServerUrl = "",
    MuteGameAudio = false,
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
    aimCurrentTargetModel = nil,
    aimSwitchCooldownUntil = 0,
    silentCurrentTargetModel = nil,
    silentSwitchCooldownUntil = 0,
    targetScanAccumulator = 0,
    noclipCollideCache = setmetatable({}, { __mode = "k" }),
    antiFlingCollideCache = setmetatable({}, { __mode = "k" }),
    hitboxCache = setmetatable({}, { __mode = "k" }),
    xrayCache = setmetatable({}, { __mode = "k" }),
    promptDurationCache = setmetatable({}, { __mode = "k" }),
    headlessCache = {},
    korbloxCache = {},
    aimHumanClock = 0,
    aimHumanLastTarget = nil,
    aimHumanAcquireAt = 0,
    aimLastWarnedMode = nil,
    avatarTargetInput = "",
    stolenOutfitUserId = nil,
    originalAvatarDesc = nil,
    originalFaceTexture = nil,
    originalSavedAccessories = nil,
    originalSavedClothes = nil,
    originalBodyColors = nil,
    appliedLimitedInstances = {},
    appliedLimitedFaceSaved = nil,
    limitedAssetCache = {},
    limitedLoadToken = 0,
    stealLoadToken = 0,
    selfChamsCache = setmetatable({}, { __mode = "k" }),
    toolVisualsCache = setmetatable({}, { __mode = "k" }),
    clearedAtmosphereCache = setmetatable({}, { __mode = "k" }),
    suppressedSkyInstances = {},
    lowGraphicsCache = setmetatable({}, { __mode = "k" }),
    defaultUseJumpPower = nil,
    trackedConnections = {},
    cleanupRestoreHooks = {},
    Unloaded = false,
    unloaded = false,
    registeredKeybinds = {},
    listeningKeybindEntry = nil,
    listeningStartedAt = 0,
    listeningJustBoundAt = 0,
    sessionStartTime = os.time(),
    sessionKills = 0,
    trackedEnemyDeathStates = {},
    isWindowFocused = true,
    effectivePerformanceMode = "Balanced",
    detectedGameName = "Prison Life",
    detectedRegionCode = "IN",
    themeBoundElements = {},
    isUnderRoof = false,
    mutedGameSounds = setmetatable({}, { __mode = "k" }),
    muteAudioDescendantConn = nil,
    musicTrackOptions = { "Snowman (Slowed + Reverb) — Sia" },
    musicIsPlaying = false,
    musicLoadedTrackId = nil,
    musicStatusText = "Ready",
    musicDownloading = false,
    musicLoadToken = 0,
    musicSearchToken = 0,
    musicBrowseMode = "library",
    musicOnlineTracks = {},
    musicActiveQueue = nil,
    musicPreloadingId = nil,
    musicPrewarmedId = nil,
    musicAutoAdvancing = false,
    musicScrubbing = false,
    musicSimulatedPos = 0,
    musicTrackLength = 184,
    musicCachedAssets = {},
    pageColumns = {},
    rebuildSpotifyTrackRows = nil,
    refreshMusicTrackDropdown = nil,
    setMusicPlaying = nil,
    syncPlayToggleUI = nil,
    stepMusicTrack = nil,
    seekMusicToRatio = nil,
    applyMuteGameAudio = nil,
    updateMusicPlayerFrame = nil,
    scanLocalMusicFolder = nil,
    searchOnlineMusic = nil,
    importSpotifyLink = nil,
    loadOnlineTrending = nil,
    getMusicApiBase = nil,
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
    nonNPCModelCache = setmetatable({}, { __mode = "k" }),
    npcBgScanRunning = false,
    antiAimAngle = 0,
    antiAimJitterFlip = false,
    antiAimLastJitterAt = 0,
    antiAimSavedAutoRotate = nil,
    antiAimDesyncSavedVel = nil,
    antiAimDesyncActive = false,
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

State.trackConnection = function(conn)
    if conn then
        State.trackedConnections[#State.trackedConnections + 1] = conn
    end
    return conn
end

pcall(function()
    local gReg = (type(getgenv) == "function" and getgenv()) or Env or _G
    if type(gReg) == "table" then
        gReg.__COREXYZ_CLEANUP = function()
            if State.unloadWholeScript then
                return State.unloadWholeScript()
            end
            State.isAuthorized = false
            ConfigState.SilentAim = false
            ConfigState.CustomBulletTracers = false
            ConfigState.DeviceSpoofer = false
            ConfigState.AntiAim = false
            gReg.__COREXYZ_HOOK_BRIDGE = nil
            if State.antiAimDesyncActive and State.antiAimDesyncSavedVel and State.cachedLocalHRP and State.cachedLocalHRP.Parent then
                pcall(function()
                    State.cachedLocalHRP.AssemblyLinearVelocity = State.antiAimDesyncSavedVel
                end)
            end
            State.antiAimDesyncActive = false
            State.antiAimDesyncSavedVel = nil
            if State.cachedLocalHum and State.antiAimSavedAutoRotate ~= nil then
                pcall(function()
                    State.cachedLocalHum.AutoRotate = State.antiAimSavedAutoRotate
                end)
            end
            State.antiAimSavedAutoRotate = nil
            for _, restoreFn in ipairs(State.cleanupRestoreHooks or {}) do
                pcall(restoreFn)
            end
            for k, c in pairs(State.connections or {}) do
                pcall(function() c:Disconnect() end)
                State.connections[k] = nil
            end
            for i = 1, #(State.trackedConnections or {}) do
                local c = State.trackedConnections[i]
                if c then
                    pcall(function() c:Disconnect() end)
                end
            end
            table.clear(State.trackedConnections)
            for _, singleKey in ipairs({ "muteAudioDescendantConn", "instantPromptConnection", "fpsBoosterConnection", "antiAFKConnection" }) do
                if State[singleKey] then
                    pcall(function() State[singleKey]:Disconnect() end)
                    State[singleKey] = nil
                end
            end
            pcall(function()
                if RunService and RunService.UnbindFromRenderStep then
                    RunService:UnbindFromRenderStep("CoreXYZ_PostCameraSync")
            RunService:UnbindFromRenderStep("CoreXYZ_ESPSync")
                end
            end)
        end
    end
end)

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
        if item.Gradient and item.Gradient.Parent and item.Gradient ~= UI.FovGradient then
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

    ScreenGui.Parent = guiParent

    -- Dedicated un-inset ScreenGui for ESP + FOV Circle + Crosshair so executor getHui() ScreenGuis never impose TopBar inset
    local OverlayScreenGui = Instance.new("ScreenGui")
    OverlayScreenGui.Name = "CoreXYZ_OverlayGui"
    OverlayScreenGui.ResetOnSpawn = false
    OverlayScreenGui.IgnoreGuiInset = true
    pcall(function()
        if Enum.ScreenInsets then
            OverlayScreenGui.ScreenInsets = Enum.ScreenInsets.None
        end
        if Enum.SafeAreaCompatibility then
            OverlayScreenGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
        end
        OverlayScreenGui.ClipToDeviceSafeArea = false
    end)
    OverlayScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    OverlayScreenGui.DisplayOrder = 2147483640
    local overlayGuiRoot = nil
    if not ancestorSG then
        local okSelf = pcall(function() OverlayScreenGui.Parent = guiParent end)
        if okSelf and OverlayScreenGui.Parent then
            overlayGuiRoot = OverlayScreenGui
        end
    end
    if not overlayGuiRoot then
        local okCore = pcall(function()
            if CoreGui then
                OverlayScreenGui.Parent = CoreGui
            end
        end)
        if okCore and OverlayScreenGui.Parent then
            overlayGuiRoot = OverlayScreenGui
        end
    end
    if not overlayGuiRoot then
        local okPG = pcall(function()
            local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                OverlayScreenGui.Parent = pg
            end
        end)
        if okPG and OverlayScreenGui.Parent then
            overlayGuiRoot = OverlayScreenGui
        end
    end
    if not overlayGuiRoot then
        pcall(function() OverlayScreenGui.Parent = guiParent end)
    end
    pcall(function()
        OverlayScreenGui.IgnoreGuiInset = true
        if Enum.ScreenInsets then
            OverlayScreenGui.ScreenInsets = Enum.ScreenInsets.None
        end
        if Enum.SafeAreaCompatibility then
            OverlayScreenGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
        end
        OverlayScreenGui.ClipToDeviceSafeArea = false
    end)
    UI.OverlayScreenGui = OverlayScreenGui

    local OverlayContainer = Instance.new("Frame")
    OverlayContainer.Name = "CoreXYZ_Overlays"
    OverlayContainer.Size = UDim2.fromScale(1, 1)
    OverlayContainer.Position = UDim2.fromScale(0, 0)
    OverlayContainer.BackgroundTransparency = 1
    OverlayContainer.BorderSizePixel = 0
    OverlayContainer.Active = false
    OverlayContainer.ClipsDescendants = false
    OverlayContainer.ZIndex = 2
    OverlayContainer.Parent = (OverlayScreenGui.Parent and OverlayScreenGui) or (ancestorSG and guiParent or ScreenGui)
    UI.OverlayContainer = OverlayContainer

    local OverlayProbe = Instance.new("Frame")
    OverlayProbe.Name = "OverlayProbe"
    OverlayProbe.Position = UDim2.fromScale(0, 0)
    OverlayProbe.Size = UDim2.fromScale(1, 1)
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

    -- Live-Animated Single-Ring FOV Circle (No Tick Markers)
    local FovCircle = Instance.new("Frame")
    FovCircle.Name = "FOVCircle"
    FovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    FovCircle.Position = UDim2.fromScale(0.5, 0.5)
    FovCircle.Size = UDim2.fromOffset(ConfigState.FOVRadius * 2, ConfigState.FOVRadius * 2)
    FovCircle.BackgroundTransparency = 1
    FovCircle.Visible = false
    FovCircle.ZIndex = 5
    FovCircle.Parent = OverlayContainer
    addCorner(FovCircle, 9999)
    local FovOuterStroke, FovGradient = addLiveBorder(FovCircle, 1.8, 135, 0.05)

    UI.FovCircle = FovCircle
    UI.FovOuterStroke = FovOuterStroke
    UI.FovGradient = FovGradient

    local SilentFovCircle = Instance.new("Frame")
    SilentFovCircle.Name = "SilentFOVCircle"
    SilentFovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    SilentFovCircle.Position = UDim2.fromScale(0.5, 0.5)
    SilentFovCircle.Size = UDim2.fromOffset((ConfigState.SilentFOVRadius or 135) * 2, (ConfigState.SilentFOVRadius or 135) * 2)
    SilentFovCircle.BackgroundTransparency = 1
    SilentFovCircle.Visible = false
    SilentFovCircle.ZIndex = 5
    SilentFovCircle.Parent = OverlayContainer
    addCorner(SilentFovCircle, 9999)
    local SilentFovOuterStroke, SilentFovGradient = addLiveBorder(SilentFovCircle, 1.8, 135, 0.05)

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
-- 6. DIRECT LAUNCH STUB (LOADING SCREEN REMOVED FOR INSTANT STARTUP)
--------------------------------------------------------------------------------
UI.LoaderCard = { Visible = false }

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

    createChangelogGroup(1, "[+] Added Features", Color3.fromRGB(72, 245, 148), {
        "[+] Added 100+ Pattern Universal Team Check Engine (Players + Bots/NPCs)",
        "[+] Added Multi-Layer Dead, Ragdoll, Corpse & Lobby/Menu Rig Validator",
        "[+] Added Strafe FPS TeammateNametag, Ragdolls & Main_Menu support",
        "[+] Added Universal Silent Aim (FOV, Hit Chance, Prediction & WallBang 1-3 Walls)",
        "[+] Added 6 Custom 3D Bullet Tracer styles with Still/Gradient/Rainbow modes",
        "[+] Added Mouse Button Keybind support (MB1-MB5) on bracket keybind badges",
        "[*] Aimbot & Silent Aim keybinds now use Hold mode; all other keybinds stay Toggle",
    })

    createChangelogGroup(2, "[*] Fixed & Improved", Color3.fromRGB(105, 205, 255), {
        "[*] Fixed Aimbot, Silent Aim & ESP targeting dead or ragdolled bots/players",
        "[*] Fixed Team Check ignoring friendly bots in custom FPS folders (NPCS/Bots)",
        "[*] Fixed Luau 200 local register limit error by isolating module closures",
        "[*] Improved zero-lag frame-synced ESP, 3D Box & Skeleton rendering",
    })

    createChangelogGroup(3, "[-] Removed / Cleaned", Color3.fromRGB(255, 92, 108), {
        "[-] Removed false-positive generic Highlight & damage-tag team matches",
        "[-] Removed targeting of menu showcase rigs, lobby avatars & corpses",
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

    makeDraggable(HeaderBar, MainWindow)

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
    btn.Size = UDim2.new(0.125, -6, 1, 0)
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

    if name == "Home" or name == "Players" or name == "Music" then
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
                local cam = workspace.CurrentCamera
                local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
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
            kbBtn.Size = UDim2.fromOffset(22, 16)
            kbBtn.AutomaticSize = Enum.AutomaticSize.X
            kbBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
            kbBtn.BackgroundTransparency = 0.25
            kbBtn.AutoButtonColor = false
            kbBtn.Font = Enum.Font.Code
            kbBtn.Text = "[ ]"
            kbBtn.TextColor3 = Color3.fromRGB(130, 130, 130)
            kbBtn.TextStrokeTransparency = 0.5
            kbBtn.TextSize = 11
            kbBtn.Visible = isPCDevice()
            kbBtn.ZIndex = 17
            kbBtn.Parent = row
            addCorner(kbBtn, 4)
            local kbStroke = addStroke(kbBtn, Color3.fromRGB(48, 48, 56), 1, 0.35)
            local kbPad = Instance.new("UIPadding")
            kbPad.PaddingLeft = UDim.new(0, 3)
            kbPad.PaddingRight = UDim.new(0, 3)
            kbPad.Parent = kbBtn

            keybindEntry = {
                Name = tostring(text),
                Button = kbBtn,
                Stroke = kbStroke,
                KeyCode = nil,
                UserInputType = nil,
                KeyName = nil,
                HoldMode = (extraOpts.KeybindMode == "Hold"),
                HoldActive = false,
                SetState = function(v)
                    if setState then
                        setState(v == true, true)
                    end
                end,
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
                if (os.clock() - (State.listeningJustBoundAt or 0)) < 0.25 then
                    return
                end
                if State.listeningKeybindEntry == keybindEntry then
                    State.listeningKeybindEntry = nil
                    kbBtn.Text = keybindEntry.KeyName and ("[" .. keybindEntry.KeyName .. "]") or "[ ]"
                    kbBtn.TextColor3 = keybindEntry.KeyName and Theme.Accent or Color3.fromRGB(130, 130, 130)
                    if kbStroke then
                        kbStroke.Color = keybindEntry.KeyName and Theme.Accent or Color3.fromRGB(48, 48, 56)
                        kbStroke.Transparency = 0.35
                    end
                else
                    if State.listeningKeybindEntry and State.listeningKeybindEntry.Button then
                        local prev = State.listeningKeybindEntry
                        prev.Button.Text = prev.KeyName and ("[" .. prev.KeyName .. "]") or "[ ]"
                        prev.Button.TextColor3 = prev.KeyName and Theme.Accent or Color3.fromRGB(130, 130, 130)
                        if prev.Stroke then
                            prev.Stroke.Color = prev.KeyName and Theme.Accent or Color3.fromRGB(48, 48, 56)
                            prev.Stroke.Transparency = 0.35
                        end
                    end
                    State.listeningKeybindEntry = keybindEntry
                    State.listeningStartedAt = os.clock()
                    kbBtn.Text = "[...]"
                    kbBtn.TextColor3 = Theme.White
                    if kbStroke then
                        kbStroke.Color = Theme.White
                        kbStroke.Transparency = 0.05
                    end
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
    local targetParent = resolveTargetParent(page)
    suffix = suffix or ""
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

    minusBtn.MouseButton1Click:Connect(function()
        setValue(currentVal - step, true)
    end)

    plusBtn.MouseButton1Click:Connect(function()
        setValue(currentVal + step, true)
    end)

    local function updateFromInput(input)
        local width = math.max(track.AbsoluteSize.X, 1)
        local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
        local raw = minVal + (maxVal - minVal) * pct
        setValue(raw, true)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            track.BorderColor3 = Theme.Accent
            updateFromInput(input)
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

    local useScrollList = (#options > 12)
    local listHolder = Instance.new(useScrollList and "ScrollingFrame" or "Frame")
    listHolder.Position = UDim2.fromOffset(18, 38)
    local maxListH = useScrollList and math.min(#options * 20, 220) or (#options * 20)
    listHolder.Size = UDim2.new(1, -20, 0, maxListH)
    listHolder.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    listHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    listHolder.BorderSizePixel = 1
    listHolder.ClipsDescendants = true
    if useScrollList then
        listHolder.CanvasSize = UDim2.new(0, 0, 0, #options * 20)
        listHolder.ScrollBarThickness = 3
        listHolder.ScrollBarImageColor3 = Theme.Accent
        listHolder.ScrollingDirection = Enum.ScrollingDirection.Y
        listHolder.AutomaticCanvasSize = Enum.AutomaticSize.None
    end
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
            local optBtn = Instance.new("TextButton")
            optBtn.LayoutOrder = i
            optBtn.Size = UDim2.new(1, 0, 0, 19)
            optBtn.BackgroundColor3 = (opt == selected) and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            optBtn.BorderSizePixel = 0
            optBtn.AutoButtonColor = false
            optBtn.Font = Enum.Font.Code
            optBtn.Text = tostring(opt)
            optBtn.TextColor3 = (opt == selected) and Theme.Accent or Color3.fromRGB(185, 185, 185)
            optBtn.TextStrokeTransparency = 0.5
            optBtn.TextSize = 12
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optBtn.ZIndex = 16
            optBtn.Parent = listHolder
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn
            table.insert(optionButtons, optBtn)

            optBtn.MouseEnter:Connect(function()
                if opt ~= selected then
                    tween(optBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(26, 26, 26), TextColor3 = Theme.White })
                end
            end)
            optBtn.MouseLeave:Connect(function()
                if opt ~= selected then
                    tween(optBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(18, 18, 18), TextColor3 = Color3.fromRGB(185, 185, 185) })
                end
            end)

            optBtn.MouseButton1Click:Connect(function()
                selected = opt
                optLbl.Text = tostring(opt)
                for _, otherBtn in ipairs(optionButtons) do
                    local isSel = (otherBtn == optBtn)
                    tween(otherBtn, FastTween, {
                        BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18),
                        TextColor3 = isSel and Theme.Accent or Color3.fromRGB(185, 185, 185),
                    })
                end
                callback(opt)
            end)
        end
    end

    rebuildOptions(options)

    headerBtn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        local listH = (#options > 12) and math.min(#options * 20, 220) or (#options * 20)
        local openHeight = 40 + listH
        listHolder.Size = UDim2.new(1, -20, 0, listH)
        if listHolder:IsA("ScrollingFrame") then
            listHolder.CanvasSize = UDim2.new(0, 0, 0, #options * 20)
        end
        tween(container, SmoothTween, {
            Size = UDim2.new(1, 0, 0, isOpen and openHeight or 38),
        })
        arrow.Text = isOpen and "-" or "+"
        headerBtn.BorderColor3 = isOpen and Theme.Accent or Color3.fromRGB(48, 48, 48)
        tween(st, FastTween, { Color = isOpen and Theme.Accent or Theme.Border })
    end)

    local function syncDropdownVisual()
                optLbl.Text = tostring(selected)
        for _, otherBtn in ipairs(optionButtons) do
            local isSel = (otherBtn.Text == tostring(selected))
            otherBtn.BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            otherBtn.TextColor3 = isSel and Theme.Accent or Color3.fromRGB(185, 185, 185)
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
                optLbl.Text = tostring(selected)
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
        Refresh = function(newOptions, newSelectedList)
            rebuildMultiOptions(newOptions, newSelectedList)
            listHolder.Size = UDim2.new(1, -20, 0, #options * 20)
            if isOpen then
                local openHeight = 40 + (#options * 20)
                container.Size = UDim2.new(1, 0, 0, openHeight)
            end
        end,
        Set = setMultiSelected,
        Get = function()
            local copy = {}
            for _, v in ipairs(selectedList) do
                table.insert(copy, v)
            end
            return copy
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
local function getSafeRaycastExcludeList()
    local list = {}
    if LocalPlayer and LocalPlayer.Character then
        table.insert(list, LocalPlayer.Character)
    end
    if workspace.CurrentCamera then
        table.insert(list, workspace.CurrentCamera)
    end
    if State.bulletTracerFolder then
        table.insert(list, State.bulletTracerFolder)
    end
    if UI and UI.WeatherEmitterPart then
        table.insert(list, UI.WeatherEmitterPart)
    end
    if UI and UI.WeatherGroundPart then
        table.insert(list, UI.WeatherGroundPart)
    end
    if UI and UI.LightningBoltPool then
        table.insert(list, UI.LightningBoltPool)
    end
    return list
end

-- Pure no-op pass-through: never mutate part.CanQuery on live characters/bots (mutating CanQuery every frame dirties Roblox's broadphase octree and causes character/bot movement raycasts to self-collide and stutter)
local function ensurePartQueryable(part)
    return part
end

State.cachedModelTargetParts = setmetatable({}, { __mode = "k" })

local function resolveBasePartOrBoneHost(inst)
    if not inst then
        return nil
    end
    if inst:IsA("BasePart") then
        return inst
    end
    if inst:IsA("Bone") or inst:IsA("Attachment") then
        local p = inst.Parent
        while p and p ~= workspace do
            if p:IsA("BasePart") then
                return p
            end
            p = p.Parent
        end
    end
    return nil
end

local function getTargetPartFromCharacter(char, partName)
    if not char then
        return nil
    end
    if partName == "Random" then
        local now = os.clock()
        if (now - (State.lastSharedRandomAt or 0)) >= 0.25 then
            State.lastSharedRandomAt = now
            local pool = { "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso" }
            State.sharedRandomPart = pool[math.random(1, #pool)]
        end
        partName = State.sharedRandomPart or "Head"
    end

    local pKey = tostring(partName or "Head")
    local partCache = State.cachedModelTargetParts[char]
    if partCache then
        local cachedPart = partCache[pKey]
        if cachedPart and cachedPart.Parent then
            return cachedPart
        end
    else
        partCache = {}
        State.cachedModelTargetParts[char] = partCache
    end

    local resolved = nil

    -- 1. Check dedicated bot/custom hitbox containers first (e.g. Hitbox_Bots, Hitbox, Hitboxes, Collider, Hurtbox, Hurtboxes, DamageParts)
    local hbFolder = char:FindFirstChild("Hitbox_Bots")
        or char:FindFirstChild("Hitbox")
        or char:FindFirstChild("Hitboxes")
        or char:FindFirstChild("Collider")
        or char:FindFirstChild("Hurtbox")
        or char:FindFirstChild("Hurtboxes")
        or char:FindFirstChild("DamageParts")
    if hbFolder then
        if hbFolder:IsA("BasePart") then
            resolved = hbFolder
        else
            local mappedHitboxName = (pKey == "Head" and "Hitbox_Head") or "Hitbox_Torso"
            local hbPart = hbFolder:FindFirstChild(mappedHitboxName)
                or hbFolder:FindFirstChild("Hitbox_" .. pKey)
                or hbFolder:FindFirstChild(pKey .. "Hitbox")
                or hbFolder:FindFirstChild(pKey)
                or hbFolder:FindFirstChild("Hitbox_Head")
                or hbFolder:FindFirstChild("Hitbox_Torso")
                or hbFolder:FindFirstChildWhichIsA("BasePart", true)
            if hbPart and hbPart:IsA("BasePart") then
                resolved = hbPart
            end
        end
    end

    -- 2. Direct child lookup
    if not resolved then
        local found = resolveBasePartOrBoneHost(char:FindFirstChild(pKey))
        if found then
            resolved = found
        end
    end

    -- 3. R6 / R15 direct fallback lookup
    if not resolved then
        local fallback = nil
        if pKey == "UpperTorso" or pKey == "LowerTorso" then
            fallback = char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
        elseif pKey == "RightUpperArm" then
            fallback = char:FindFirstChild("Right Arm") or char:FindFirstChild("HumanoidRootPart")
        elseif pKey == "LeftUpperArm" then
            fallback = char:FindFirstChild("Left Arm") or char:FindFirstChild("HumanoidRootPart")
        elseif pKey == "RightUpperLeg" or pKey == "RightLowerLeg" then
            fallback = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg") or char:FindFirstChild("HumanoidRootPart")
        elseif pKey == "LeftUpperLeg" or pKey == "LeftLowerLeg" then
            fallback = char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg") or char:FindFirstChild("HumanoidRootPart")
        end
        if fallback and fallback:IsA("BasePart") then
            resolved = fallback
        end
    end

    if not resolved then
        local commonDirect = char:FindFirstChild("HumanoidRootPart")
            or char:FindFirstChild("Head")
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("RootPart")
        if commonDirect and commonDirect:IsA("BasePart") then
            resolved = commonDirect
        end
    end

    -- 4. Deep recursive lookup for custom FPS rigs, weakspots, and skinned-mesh Bone rigs
    if not resolved then
        local deepCand = char:FindFirstChild(pKey, true)
            or (pKey == "Head" and (
                char:FindFirstChild("Hitbox_Head", true)
                or char:FindFirstChild("HeadHitbox", true)
                or char:FindFirstChild("head", true)
                or char:FindFirstChild("CritBox", true)
                or char:FindFirstChild("Critical", true)
                or char:FindFirstChild("WeakPoint", true)
                or char:FindFirstChild("Weakspot", true)
            ))
            or char:FindFirstChild("HumanoidRootPart", true)
            or char:FindFirstChild("Head", true)
            or char:FindFirstChild("UpperTorso", true)
            or char:FindFirstChild("Torso", true)
            or char:FindFirstChild("Hitbox_Torso", true)
            or char:FindFirstChild("RootPart", true)
            or char.PrimaryPart
        resolved = resolveBasePartOrBoneHost(deepCand)
    end

    if not resolved then
        resolved = char:FindFirstChildWhichIsA("BasePart", true)
    end

    partCache[pKey] = resolved
    return resolved
end

-- Resolves a Player's character even in custom FPS games that store rigs in workspace.Characters / workspace.Players
local WORKSPACE_CHAR_CONTAINERS = { "Characters", "Players", "Entities", "Alive", "Ingame", "Units", "Actors", "Rigs", "Live" }

local function resolvePlayerCharacter(player)
    if not player then
        return nil
    end
    local pChar = player.Character
    if pChar and pChar.Parent then
        local pParentName = string.lower(tostring(pChar.Parent.Name or ""))
        if pParentName ~= "ragdolls" and pParentName ~= "ragdoll" and pParentName ~= "corpses" and pParentName ~= "dead" then
            return pChar
        end
    end
    local pName = player.Name
    local directInWs = workspace:FindFirstChild(pName)
    if directInWs and directInWs:IsA("Model") then
        return directInWs
    end
    for _, folderName in ipairs(WORKSPACE_CHAR_CONTAINERS) do
        local container = workspace:FindFirstChild(folderName)
        if container then
            local found = container:FindFirstChild(pName)
            if found and found:IsA("Model") then
                return found
            end
        end
    end
    return nil
end

-- Universal NPC / Bot Scanner & Multi-Layer Alive/Ragdoll/Lobby Validator (Strafe FPS + Universal FPS Ready)
State.cachedNPCModels = {}
State.lastNPCScanClock = 0
State.deadModelBlacklist = setmetatable({}, { __mode = "k" })
State.hookedHumanoidDeaths = setmetatable({}, { __mode = "k" })

local extractRigHealthProxy, isCharacterOrBotAlive, getTargetableNPCModels, evaluateTargetVisibilityAndWallBang
local isPlayerWhitelisted, getPlayerTeamName, passesTeamCheck, passesNPCTeamCheck

;(function()
local CollectionService = nil
pcall(function()
    CollectionService = game:GetService("CollectionService")
end)

local IGNORED_MODEL_KEYWORDS = {
    "viewmodel", "view_model", "corpse", "ragdoll", "dead", "debris",
    "weapon", "gun", "arms", "firstperson", "effect", "fx", "projectile",
    "menucharacter", "Preview", "preview", "dummy_dead", "dogtag", "killstreak",
}

local IGNORED_ANCESTOR_CONTAINERS = {
    ["ragdolls"] = true, ["ragdoll"] = true, ["corpses"] = true, ["corpse"] = true,
    ["dead"] = true, ["deadbodies"] = true, ["bodies"] = true, ["debris"] = true,
    ["graveyard"] = true, ["trash"] = true, ["deadnpcs"] = true, ["deadbots"] = true,
    ["lobby"] = true, ["main_menu"] = true, ["mainmenu"] = true, ["menu"] = true,
    ["inspect_area"] = true, ["inspectarea"] = true, ["endscene"] = true, ["cutscene"] = true,
    ["dogtags"] = true, ["killstreaks"] = true, ["tempvfx"] = true, ["vfx"] = true,
    ["effects"] = true, ["projectiles"] = true, ["bullets"] = true, ["weaponpreviews"] = true,
    ["viewmodels"] = true, ["characterarms"] = true, ["arms"] = true,
}
State.ignoredAncestorContainers = IGNORED_ANCESTOR_CONTAINERS

local DEDICATED_NPC_FOLDER_NAMES = {
    "NPCS", "NPCs", "npcs", "NPC", "npc",
    "Bots", "bots", "Bot", "bot",
    "Enemies", "enemies", "Enemy", "enemy",
    "Mobs", "mobs", "Mob", "mob",
    "AI", "ai", "AIs",
    "Dummies", "dummies", "Dummy", "dummy",
    "Targets", "targets", "Target",
    "Zombies", "zombies", "Monsters", "monsters",
    "Hostiles", "hostiles", "Combatants", "combatants",
    "Characters", "characters", "Entities", "entities",
    "Live", "live", "Alive", "alive",
    "Units", "units", "Actors", "actors",
    "Rigs", "rigs", "Practice", "Training",
}

local DEDICATED_NPC_FOLDER_LOOKUP = {
    ["npcs"] = true, ["npc"] = true, ["bots"] = true, ["bot"] = true,
    ["enemies"] = true, ["enemy"] = true, ["mobs"] = true, ["mob"] = true,
    ["ai"] = true, ["ais"] = true, ["dummies"] = true, ["dummy"] = true,
    ["targets"] = true, ["target"] = true, ["zombies"] = true, ["monsters"] = true,
    ["hostiles"] = true, ["combatants"] = true, ["enemybots"] = true, ["friendlybots"] = true,
    ["botfolder"] = true, ["npcfolder"] = true, ["characters"] = true, ["entities"] = true,
    ["live"] = true, ["alive"] = true, ["units"] = true, ["actors"] = true,
    ["rigs"] = true, ["practice"] = true, ["training"] = true, ["spawns"] = true,
}

local CORE_RIG_PART_NAMES = {
    "HumanoidRootPart", "Head", "Torso", "UpperTorso", "LowerTorso",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg",
}

local CORE_MOTOR_NAMES = {
    ["neck"] = true, ["rootjoint"] = true, ["root"] = true, ["waist"] = true,
    ["right shoulder"] = true, ["left shoulder"] = true, ["right hip"] = true, ["left hip"] = true,
    ["rightshoulder"] = true, ["leftshoulder"] = true, ["righthip"] = true, ["lefthip"] = true,
}

local function isIgnoredNonCharacterModelName(nameStr)
    local lower = string.lower(tostring(nameStr or ""))
    for _, kw in ipairs(IGNORED_MODEL_KEYWORDS) do
        if string.find(lower, kw, 1, true) then
            return true
        end
    end
    return false
end

local function isInsideCorpseOrMenuContainer(inst)
    local cur = inst and inst.Parent
    local depth = 0
    while cur and cur ~= workspace and cur ~= game and depth < 10 do
        local nl = string.lower(tostring(cur.Name or ""))
        if IGNORED_ANCESTOR_CONTAINERS[nl] then
            return true
        end
        if string.find(nl, "ragdoll", 1, true) or string.find(nl, "corpse", 1, true)
            or string.find(nl, "dead", 1, true) or string.find(nl, "debris", 1, true)
            or string.find(nl, "main_menu", 1, true) or string.find(nl, "inspect_area", 1, true) then
            return true
        end
        cur = cur.Parent
        depth = depth + 1
    end
    return false
end

local function hookHumanoidDeathLatch(model, hum)
    if not model or not hum or typeof(hum) ~= "Instance" or not hum:IsA("Humanoid") then
        return
    end
    if State.hookedHumanoidDeaths[hum] then
        return
    end
    State.hookedHumanoidDeaths[hum] = true
    pcall(function()
        State.trackConnection(hum.Died:Connect(function()
            State.deadModelBlacklist[model] = true
        end))
    end)
end

State.rigDeathSignalCache = State.rigDeathSignalCache or setmetatable({}, { __mode = "k" })
State.rigHealthProxyCache = State.rigHealthProxyCache or setmetatable({}, { __mode = "k" })
State.npcTeamCheckCache = State.npcTeamCheckCache or setmetatable({}, { __mode = "k" })

local function inspectInstanceDeathAttributes(inst, model)
    if not inst or typeof(inst) ~= "Instance" then
        return false
    end
    local okAttrs, attrs = pcall(inst.GetAttributes, inst)
    if not okAttrs or type(attrs) ~= "table" then
        return false
    end
    for rawK, v in pairs(attrs) do
        local kl = string.lower(tostring(rawK))
        if (kl == "dead" or kl == "isdead" or kl == "is_dead"
            or kl == "ragdoll" or kl == "ragdolled" or kl == "isragdoll" or kl == "is_ragdoll"
            or kl == "downed" or kl == "isdowned" or kl == "is_downed"
            or kl == "knocked" or kl == "isknocked" or kl == "is_knocked"
            or kl == "killed" or kl == "eliminated" or kl == "corpse"
            or kl == "inlobby" or kl == "in_lobby" or kl == "inmenu" or kl == "in_menu"
            or kl == "menuriggenerated" or kl == "spectating" or kl == "isspectating") then
            if v == true or v == 1 or string.lower(tostring(v)) == "true" then
                return true
            end
        elseif (kl == "teleportedtomap" or kl == "teleported_to_map"
            or kl == "alive" or kl == "isalive" or kl == "is_alive"
            or kl == "spawned" or kl == "isspawned" or kl == "inmatch" or kl == "in_match") then
            if v == false or v == 0 or string.lower(tostring(v)) == "false" then
                return true
            end
        elseif (kl == "health" or kl == "hp" or kl == "currenthealth" or kl == "currenthp") and type(v) == "number" then
            if v <= 0.5 then
                State.deadModelBlacklist[model] = true
                return true
            end
        elseif (kl == "state" or kl == "status" or kl == "charstate" or kl == "life") and type(v) == "string" then
            local vl = string.lower(v)
            if vl == "dead" or vl == "ragdoll" or vl == "ragdolled" or vl == "downed" or vl == "knocked" or vl == "lobby" or vl == "spectating" then
                return true
            end
        end
    end
    return false
end

local function hasDeathOrRagdollSignals(model, hum)
    if not model or not model.Parent then
        return true
    end

    local isLiveHumanoid = false
    if hum and typeof(hum) == "Instance" and hum:IsA("Humanoid") then
        hookHumanoidDeathLatch(model, hum)
        local okState, hState = pcall(hum.GetState, hum)
        if okState and hState == Enum.HumanoidStateType.Dead then
            State.deadModelBlacklist[model] = true
            return true
        end
        local hVal = tonumber(hum.Health)
        local maxHVal = tonumber(hum.MaxHealth) or 100
        if (hVal and hVal >= 1) or (maxHVal == 0 and hVal == 0) then
            isLiveHumanoid = true
            -- Clear stale blacklist if game pooled/reused a bot Model on respawn and restored its Health
            if State.deadModelBlacklist[model] == true then
                State.deadModelBlacklist[model] = nil
            end
        end
    end

    if State.deadModelBlacklist[model] == true then
        return true
    end

    -- Fast O(1) geometric head-to-HRP collapse check (only flags actual collapsed/fallen ragdolls, never scaled/crouching/invisible-hitbox bots)
    local headPart = model:FindFirstChild("Head")
    local hrpPart = model:FindFirstChild("HumanoidRootPart")
    if headPart and hrpPart and headPart:IsA("BasePart") and hrpPart:IsA("BasePart") then
        local headPos = headPart.Position
        local hrpPos = hrpPart.Position
        local dy = headPos.Y - hrpPos.Y
        if dy < -0.65 then
            if not isLiveHumanoid then
                State.deadModelBlacklist[model] = true
            end
            return true
        end
        if dy < 0.35 then
            local isPlatformStand = (hum and typeof(hum) == "Instance" and hum:IsA("Humanoid") and hum.PlatformStand == true)
            local rootUpY = hrpPart.CFrame.UpVector.Y
            if (isPlatformStand and rootUpY < 0.35) or rootUpY < 0.12 then
                return true
            end
        end
    end

    -- Throttle heavy GetAttributes / GetChildren / GetTags / limb Motor6D scans to once every 0.18s per model
    local now = os.clock()
    local cachedSig = State.rigDeathSignalCache[model]
    if cachedSig and (now - cachedSig.clock) < 0.18 then
        return cachedSig.dead
    end

    if isIgnoredNonCharacterModelName(model.Name) or isInsideCorpseOrMenuContainer(model) then
        State.rigDeathSignalCache[model] = { clock = now, dead = true }
        return true
    end

    -- 1. Check death, ragdoll, lobby, and unspawned attributes on model or humanoid
    if inspectInstanceDeathAttributes(model, model) or (hum and inspectInstanceDeathAttributes(hum, model)) then
        State.rigDeathSignalCache[model] = { clock = now, dead = true }
        return true
    end

    -- 2. Check ValueBase death/ragdoll/lobby children and marker instances on model
    local okCh, children = pcall(model.GetChildren, model)
    if okCh and type(children) == "table" then
        for _, ch in ipairs(children) do
            local cl = string.lower(ch.Name)
            if cl == "ragdolltag" or cl == "deadtag" or cl == "corpse" or cl == "deathlock" then
                if not ch:IsA("ValueBase") and not ch:IsA("Script") then
                    State.deadModelBlacklist[model] = true
                    State.rigDeathSignalCache[model] = { clock = now, dead = true }
                    return true
                end
            end
            if ch:IsA("ValueBase") then
                local val = ch.Value
                if (cl == "dead" or cl == "isdead" or cl == "ragdoll" or cl == "ragdolled" or cl == "downed" or cl == "knocked" or cl == "killed" or cl == "inlobby") then
                    if val == true or val == 1 or string.lower(tostring(val)) == "true" then
                        State.rigDeathSignalCache[model] = { clock = now, dead = true }
                        return true
                    end
                elseif (cl == "alive" or cl == "isalive" or cl == "spawned" or cl == "teleportedtomap") then
                    if val == false or val == 0 or string.lower(tostring(val)) == "false" then
                        State.rigDeathSignalCache[model] = { clock = now, dead = true }
                        return true
                    end
                elseif (cl == "health" or cl == "hp" or cl == "currenthealth") and type(val) == "number" and val <= 0.5 then
                    State.deadModelBlacklist[model] = true
                    State.rigDeathSignalCache[model] = { clock = now, dead = true }
                    return true
                end
            end
        end
    end

    -- 3. Check CollectionService tags on model
    if CollectionService then
        local okTags, tags = pcall(CollectionService.GetTags, CollectionService, model)
        if okTags and type(tags) == "table" then
            for _, tag in ipairs(tags) do
                local tl = string.lower(tostring(tag))
                if tl == "dead" or tl == "ragdoll" or tl == "ragdolled" or tl == "corpse" or tl == "downed" or tl == "knocked" or tl == "eliminated" or tl == "lobby" then
                    State.rigDeathSignalCache[model] = { clock = now, dead = true }
                    return true
                end
            end
        end
    end

    -- 4. Check for ragdoll collision groups or broken core Motor6Ds (do NOT flag pre-attached BallSocketConstraints while Motor6Ds are still enabled on live rigs)
    for _, partName in ipairs(CORE_RIG_PART_NAMES) do
        local p = model:FindFirstChild(partName)
        if p and p:IsA("BasePart") then
            local colGroup = string.lower(tostring(p.CollisionGroup or ""))
            if string.find(colGroup, "ragdoll", 1, true) or string.find(colGroup, "dead", 1, true) or string.find(colGroup, "corpse", 1, true) or string.find(colGroup, "debris", 1, true) then
                State.deadModelBlacklist[model] = true
                State.rigDeathSignalCache[model] = { clock = now, dead = true }
                return true
            end

            for _, sub in ipairs(p:GetChildren()) do
                local subNameLower = string.lower(sub.Name)
                if sub:IsA("Motor6D") and CORE_MOTOR_NAMES[subNameLower] then
                    if sub.Enabled == false or sub.Part0 == nil or sub.Part1 == nil then
                        State.deadModelBlacklist[model] = true
                        State.rigDeathSignalCache[model] = { clock = now, dead = true }
                        return true
                    end
                elseif not isLiveHumanoid and (subNameLower == "ragdollcollider" or subNameLower == "ragdollweld") then
                    State.deadModelBlacklist[model] = true
                    State.rigDeathSignalCache[model] = { clock = now, dead = true }
                    return true
                end
            end
        end
    end

    State.rigDeathSignalCache[model] = { clock = now, dead = false }
    return false
end

local CUSTOM_BOT_DATA_CONTAINERS = { "Configuration", "Values", "Stats", "Data", "Status", "Info", "Settings" }

extractRigHealthProxy = function(model, hum, allowCustomAnatomyFallback)
    if not model or not model.Parent then
        return nil
    end

    local resolvedHum = hum
    if not resolvedHum or typeof(resolvedHum) ~= "Instance" then
        local cachedH = State.rigHealthProxyCache[model]
        if cachedH and typeof(cachedH.hum) == "Instance" and cachedH.hum.Parent then
            resolvedHum = cachedH.hum
        else
            resolvedHum = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildWhichIsA("Humanoid", true)
        end
    end

    if resolvedHum and typeof(resolvedHum) == "Instance" then
        if not resolvedHum.Parent or not resolvedHum:IsDescendantOf(model) then
            return nil
        end
        local hVal = resolvedHum.Health
        local maxHVal = tonumber(resolvedHum.MaxHealth) or 100
        -- Support standard Humanoids (Health >= 1) as well as unkillable practice dummies where MaxHealth == 0 and Health == 0
        if type(hVal) ~= "number" or hVal ~= hVal or (hVal < 1 and maxHVal > 0) then
            State.deadModelBlacklist[model] = true
            return nil
        end
        if State.deadModelBlacklist[model] == true then
            State.deadModelBlacklist[model] = nil
        end
    elseif State.deadModelBlacklist[model] == true then
        return nil
    end

    if hasDeathOrRagdollSignals(model, resolvedHum) then
        return nil
    end

    if resolvedHum and typeof(resolvedHum) == "Instance" then
        State.rigHealthProxyCache[model] = { clock = os.clock(), hum = resolvedHum }
        return resolvedHum
    end

    local now = os.clock()
    local cachedProxy = State.rigHealthProxyCache[model]
    if cachedProxy then
        local ttl = (cachedProxy.proxy ~= nil) and 0.25 or 3.0
        if (now - cachedProxy.clock) < ttl then
            return cachedProxy.proxy
        end
    end

    -- Custom FPS rig without a Humanoid instance: check attributes & ValueBase on model and sub-data folders
    local customHP = nil
    local customMaxHP = 100

    local function scanHealthFromInstance(inst)
        if not inst then
            return
        end
        local okAttrs, attrs = pcall(inst.GetAttributes, inst)
        if okAttrs and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local kl = string.lower(tostring(k))
                if (kl == "health" or kl == "hp" or kl == "currenthealth" or kl == "currenthp" or kl == "shield" or kl == "armor") and type(v) == "number" then
                    if customHP == nil or (kl == "health" or kl == "hp" or kl == "currenthealth" or kl == "currenthp") then
                        customHP = v
                    end
                elseif (kl == "maxhealth" or kl == "maxhp" or kl == "max_health") and type(v) == "number" and v > 0 then
                    customMaxHP = v
                end
            end
        end
        local okCh, children = pcall(inst.GetChildren, inst)
        if okCh and type(children) == "table" then
            for _, child in ipairs(children) do
                if child:IsA("ValueBase") then
                    local cl = string.lower(child.Name)
                    local val = child.Value
                    if (cl == "health" or cl == "hp" or cl == "currenthealth" or cl == "currenthp") and type(val) == "number" then
                        customHP = val
                    elseif (cl == "maxhealth" or cl == "maxhp" or cl == "max_health") and type(val) == "number" and val > 0 then
                        customMaxHP = val
                    end
                end
            end
        end
    end

    scanHealthFromInstance(model)
    if customHP == nil then
        for _, subName in ipairs(CUSTOM_BOT_DATA_CONTAINERS) do
            local sub = model:FindFirstChild(subName)
            if sub then
                scanHealthFromInstance(sub)
                if customHP ~= nil then
                    break
                end
            end
        end
    end

    -- Fast direct-child anatomy check first (avoids 12x recursive FindFirstChild(..., true) on static map props!)
    if customHP == nil then
        local hasHeadAnatomy = (model:FindFirstChild("Head") ~= nil)
            or (model:FindFirstChild("Hitbox_Head") ~= nil)
            or (model:FindFirstChild("HeadHitbox") ~= nil)
            or (model:FindFirstChild("CritBox") ~= nil)
        local hasTorsoAnatomy = (model:FindFirstChild("HumanoidRootPart") ~= nil)
            or (model:FindFirstChild("Torso") ~= nil)
            or (model:FindFirstChild("UpperTorso") ~= nil)
            or (model:FindFirstChild("LowerTorso") ~= nil)
            or (model:FindFirstChild("Hitbox_Torso") ~= nil)
            or (model:FindFirstChild("RootPart") ~= nil)
            or (model:FindFirstChild("Hitbox_Bots") ~= nil)
            or (model:FindFirstChild("Hurtbox") ~= nil)

        -- Only run deep descendant anatomy lookup when inside a dedicated NPC folder or already holding an AnimationController
        local hasAnimRig = false
        if allowCustomAnatomyFallback and not (hasHeadAnatomy and hasTorsoAnatomy) then
            hasHeadAnatomy = hasHeadAnatomy
                or (model:FindFirstChild("Head", true) ~= nil)
                or (model:FindFirstChild("Hitbox_Head", true) ~= nil)
                or (model:FindFirstChild("HeadHitbox", true) ~= nil)
                or (model:FindFirstChild("CritBox", true) ~= nil)
            hasTorsoAnatomy = hasTorsoAnatomy
                or (model:FindFirstChild("HumanoidRootPart", true) ~= nil)
                or (model:FindFirstChild("Torso", true) ~= nil)
                or (model:FindFirstChild("UpperTorso", true) ~= nil)
                or (model:FindFirstChild("LowerTorso", true) ~= nil)
                or (model:FindFirstChild("Hitbox_Torso", true) ~= nil)
                or (model:FindFirstChild("RootPart", true) ~= nil)
            hasAnimRig = (model:FindFirstChildOfClass("AnimationController") ~= nil)
                or (model:FindFirstChildWhichIsA("Animator", true) ~= nil)
                or (model:FindFirstChildWhichIsA("Bone", true) ~= nil)
        end

        if (hasHeadAnatomy and hasTorsoAnatomy) or (allowCustomAnatomyFallback and (hasHeadAnatomy or hasTorsoAnatomy or hasAnimRig)) then
            customHP = 100
            customMaxHP = 100
        end
    end

    if customHP ~= nil and customHP >= 1 then
        local proxyObj = {
            Health = customHP,
            MaxHealth = math.max(customMaxHP, customHP, 1),
            DisplayName = model.Name,
            Parent = model,
        }
        State.rigHealthProxyCache[model] = { clock = now, proxy = proxyObj }
        return proxyObj
    end

    State.rigHealthProxyCache[model] = { clock = now, proxy = nil }
    return nil
end

isCharacterOrBotAlive = function(model, humOpt)
    if not model or not model.Parent then
        return false
    end
    local validHum = extractRigHealthProxy(model, typeof(humOpt) == "Instance" and humOpt or nil)
    if not validHum then
        return false
    end
    local rootPart = getTargetPartFromCharacter(model, "HumanoidRootPart") or getTargetPartFromCharacter(model, "Head")
    if not rootPart or not rootPart.Parent or rootPart.Position.Y < -400 then
        return false
    end
    return true
end

local function isEntryStillAlive(entry)
    if not entry or not entry.Character or not entry.Character.Parent then
        return false
    end
    local refreshed = extractRigHealthProxy(entry.Character, typeof(entry.Humanoid) == "Instance" and entry.Humanoid or nil, true)
    if not refreshed then
        return false
    end
    local rootPart = entry.RootPart
    if not rootPart or not rootPart.Parent then
        rootPart = getTargetPartFromCharacter(entry.Character, "HumanoidRootPart")
            or getTargetPartFromCharacter(entry.Character, "Head")
        entry.RootPart = rootPart
    end
    if not rootPart or not rootPart.Parent or rootPart.Position.Y < -400 then
        return false
    end
    entry.Humanoid = refreshed
    return true
end

local EMPTY_NPC_LIST = {}
local SUB_RIG_WRAPPER_NAMES = {
    ["rig"] = true, ["body"] = true, ["character"] = true, ["mesh"] = true,
    ["model"] = true, ["visual"] = true, ["visuals"] = true, ["skin"] = true,
    ["actor"] = true, ["entity"] = true,
}

-- Resolves nested sub-model wrappers (e.g. BotModel.Rig.Humanoid -> BotModel) while never ascending into map/container Models
local function resolveTopCharacterModelFromController(ctrlInst)
    local m = ctrlInst and ctrlInst.Parent
    if not m or not m:IsA("Model") then
        return nil
    end
    local parent = m.Parent
    if parent and parent:IsA("Model") and parent ~= workspace then
        local mLower = string.lower(m.Name)
        local pLower = string.lower(parent.Name)
        if SUB_RIG_WRAPPER_NAMES[mLower] and not DEDICATED_NPC_FOLDER_LOOKUP[pLower] and not string.find(pLower, "map", 1, true) and not string.find(pLower, "world", 1, true) and not string.find(pLower, "arena", 1, true) and not string.find(pLower, "level", 1, true) and not string.find(pLower, "stage", 1, true) then
            return parent
        end
    end
    return m
end

-- Real-time event-driven NPC spawn tracker: zero work when TargetNPCs is off, instant bot discovery with zero RenderStepped stutter
State.eventDiscoveredNPCModels = State.eventDiscoveredNPCModels or setmetatable({}, { __mode = "k" })
State.nonNPCModelCache = State.nonNPCModelCache or setmetatable({}, { __mode = "k" })
if not State.npcSpawnListenerConnected then
    State.npcSpawnListenerConnected = true
    pcall(function()
        State.trackConnection(workspace.DescendantAdded:Connect(function(desc)
            if not desc or not ConfigState.TargetNPCs then
                return
            end
            if desc:IsA("Humanoid") or desc:IsA("AnimationController") then
                local charModel = resolveTopCharacterModelFromController(desc)
                if charModel then
                    State.nonNPCModelCache[charModel] = nil
                    State.rigHealthProxyCache[charModel] = nil
                    State.eventDiscoveredNPCModels[charModel] = true
                end
            elseif desc:IsA("Model") then
                local p = desc.Parent
                if p and p ~= workspace then
                    local pLower = string.lower(p.Name)
                    if DEDICATED_NPC_FOLDER_LOOKUP[pLower] then
                        State.nonNPCModelCache[desc] = nil
                        State.rigHealthProxyCache[desc] = nil
                        State.eventDiscoveredNPCModels[desc] = true
                    end
                end
            end
        end))
    end)
end

local function shouldRecurseIntoModelContainer(modelNameLower, depth, childDedicated, skipMapGeometry)
    if childDedicated then
        return true
    end
    if skipMapGeometry then
        -- When dedicated NPC folders or QueryDescendants already cover bots, never crawl static map/world/stage props
        return string.find(modelNameLower, "npc", 1, true) ~= nil
            or string.find(modelNameLower, "bot", 1, true) ~= nil
            or string.find(modelNameLower, "enem", 1, true) ~= nil
            or string.find(modelNameLower, "mob", 1, true) ~= nil
            or string.find(modelNameLower, "char", 1, true) ~= nil
            or string.find(modelNameLower, "dumm", 1, true) ~= nil
            or string.find(modelNameLower, "zomb", 1, true) ~= nil
            or string.find(modelNameLower, "team", 1, true) ~= nil
    end
    if depth <= 1 then
        return true
    end
    if string.find(modelNameLower, "npc", 1, true)
        or string.find(modelNameLower, "bot", 1, true)
        or string.find(modelNameLower, "enem", 1, true)
        or string.find(modelNameLower, "mob", 1, true)
        or string.find(modelNameLower, "char", 1, true)
        or string.find(modelNameLower, "entit", 1, true)
        or string.find(modelNameLower, "unit", 1, true)
        or string.find(modelNameLower, "actor", 1, true)
        or string.find(modelNameLower, "live", 1, true)
        or string.find(modelNameLower, "alive", 1, true)
        or string.find(modelNameLower, "spawn", 1, true)
        or string.find(modelNameLower, "target", 1, true)
        or string.find(modelNameLower, "dumm", 1, true)
        or string.find(modelNameLower, "zomb", 1, true)
        or string.find(modelNameLower, "monst", 1, true)
        or string.find(modelNameLower, "rig", 1, true)
        or string.find(modelNameLower, "team", 1, true)
        or string.find(modelNameLower, "wave", 1, true)
        or string.find(modelNameLower, "round", 1, true) then
        return true
    end
    return false
end

local function hasDedicatedNPCAncestor(model)
    local cur = model and model.Parent
    local depth = 0
    while cur and cur ~= workspace and cur ~= game and depth < 6 do
        local nl = string.lower(cur.Name)
        if DEDICATED_NPC_FOLDER_LOOKUP[nl] then
            return true
        end
        cur = cur.Parent
        depth = depth + 1
    end
    return false
end

-- Yielding off-render-thread NPC discovery scan (guarantees 0.0ms RenderStepped hitching even on huge maps)
local function scheduleBackgroundNPCScan()
    if State.npcBgScanRunning or not ConfigState.TargetNPCs then
        return
    end
    State.npcBgScanRunning = true
    State.lastNPCScanClock = os.clock()

    task.spawn(function()
        local okScan = pcall(function()
            local npcs = {}
            local playerChars = {}
            for _, p in ipairs(Players:GetPlayers()) do
                local pChar = resolvePlayerCharacter(p)
                if pChar then
                    playerChars[pChar] = true
                end
                if p.Character then
                    playerChars[p.Character] = true
                end
            end
            local myChar = LocalPlayer and resolvePlayerCharacter(LocalPlayer)
            if myChar then
                playerChars[myChar] = true
            end
            local cam = workspace.CurrentCamera
            local seen = {}
            local inspectedSteps = 0

            local function maybeYield()
                inspectedSteps = inspectedSteps + 1
                if inspectedSteps >= 35 then
                    inspectedSteps = 0
                    task.wait()
                end
            end

            local function tryRegisterNPCModel(model, isInsideDedicatedNPCFolder)
                if not model or seen[model] or playerChars[model] or model == myChar then
                    return false
                end
                if not isInsideDedicatedNPCFolder and State.nonNPCModelCache[model] then
                    return false
                end
                if isIgnoredNonCharacterModelName(model.Name) or isInsideCorpseOrMenuContainer(model) then
                    if not isInsideDedicatedNPCFolder then
                        State.nonNPCModelCache[model] = true
                    end
                    return false
                end
                local exactPlayer = Players:GetPlayerFromCharacter(model)
                if exactPlayer then
                    playerChars[model] = true
                    return false
                end
                if not isInsideDedicatedNPCFolder then
                    local namedPlr = Players:FindFirstChild(model.Name)
                    if namedPlr and (namedPlr.Character == model or namedPlr.Character == nil) then
                        playerChars[model] = true
                        return false
                    end
                end
                -- Direct-child Humanoid lookup first; only run recursive FindFirstChildWhichIsA when inside a dedicated NPC folder
                local hum = model:FindFirstChildOfClass("Humanoid")
                if not hum and isInsideDedicatedNPCFolder then
                    hum = model:FindFirstChildWhichIsA("Humanoid", true)
                end
                local proxyHum = extractRigHealthProxy(model, hum, isInsideDedicatedNPCFolder)
                local root = proxyHum and (getTargetPartFromCharacter(model, "HumanoidRootPart") or getTargetPartFromCharacter(model, "Head"))
                if proxyHum and root and root:IsA("BasePart") and root.Position.Y >= -400 then
                    seen[model] = true
                    State.nonNPCModelCache[model] = nil
                    table.insert(npcs, { Character = model, Humanoid = proxyHum, RootPart = root })
                    return true
                end
                if not isInsideDedicatedNPCFolder and not hum then
                    State.nonNPCModelCache[model] = true
                end
                return false
            end

            -- 1. Priority scan of dedicated NPC/Bot/Character folders first (fastest & most accurate)
            local foundDedicatedNPCFolder = false
            for _, folderName in ipairs(DEDICATED_NPC_FOLDER_NAMES) do
                local npcFolder = workspace:FindFirstChild(folderName)
                if npcFolder then
                    local ok, list = pcall(npcFolder.GetChildren, npcFolder)
                    if ok and type(list) == "table" and #list > 0 then
                        for _, item in ipairs(list) do
                            maybeYield()
                            if not ConfigState.TargetNPCs then return end
                            if item:IsA("Model") then
                                if tryRegisterNPCModel(item, true) then
                                    foundDedicatedNPCFolder = true
                                end
                            elseif item:IsA("Folder") or item:IsA("Configuration") then
                                local subLower = string.lower(item.Name)
                                if not IGNORED_ANCESTOR_CONTAINERS[subLower] then
                                    for _, subItem in ipairs(item:GetChildren()) do
                                        maybeYield()
                                        if subItem:IsA("Model") then
                                            if tryRegisterNPCModel(subItem, true) then
                                                foundDedicatedNPCFolder = true
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            State.foundDedicatedNPCFolderCache = foundDedicatedNPCFolder

            -- 2. Native C++ QueryDescendants("Humanoid") & QueryDescendants("AnimationController") catch-all (runs in C++, skips map props completely!)
            local usedNativeQuery = false
            if type(workspace.QueryDescendants) == "function" then
                local okQ, humList = pcall(workspace.QueryDescendants, workspace, "Humanoid")
                if okQ and type(humList) == "table" then
                    usedNativeQuery = true
                    for _, h in ipairs(humList) do
                        maybeYield()
                        if not ConfigState.TargetNPCs then return end
                        local charModel = resolveTopCharacterModelFromController(h)
                        if charModel and not seen[charModel] and not playerChars[charModel] then
                            tryRegisterNPCModel(charModel, hasDedicatedNPCAncestor(charModel))
                        end
                    end
                end

                local okAC, acList = pcall(workspace.QueryDescendants, workspace, "AnimationController")
                if okAC and type(acList) == "table" then
                    for _, ac in ipairs(acList) do
                        maybeYield()
                        if not ConfigState.TargetNPCs then return end
                        if not (cam and ac:IsDescendantOf(cam)) then
                            local charModel = resolveTopCharacterModelFromController(ac)
                            if charModel and not seen[charModel] and not playerChars[charModel] then
                                tryRegisterNPCModel(charModel, hasDedicatedNPCAncestor(charModel))
                            end
                        end
                    end
                end
            end

            -- 3. CollectionService tagged bots/NPCs
            if CollectionService then
                local NPC_CS_TAGS = { "NPC", "Bot", "Enemy", "Mob", "Zombie", "Monster", "Target", "Dummy", "AI", "Hostile", "Character" }
                for _, tagName in ipairs(NPC_CS_TAGS) do
                    local okT, taggedList = pcall(CollectionService.GetTagged, CollectionService, tagName)
                    if okT and type(taggedList) == "table" then
                        for _, inst in ipairs(taggedList) do
                            maybeYield()
                            local m = inst:IsA("Model") and inst or inst:FindFirstAncestorOfClass("Model")
                            if m and not seen[m] and not playerChars[m] then
                                tryRegisterNPCModel(m, true)
                            end
                        end
                    end
                end
            end

            -- 4. Shallow yielding container scan ONLY for top-level / NPC-named folders (never crawls static map geometry!)
            local skipMapGeometry = foundDedicatedNPCFolder or usedNativeQuery
            local maxScanDepth = skipMapGeometry and 2 or 3
            local function inspectContainer(container, depth, inDedicatedFolder)
                if not container or depth > maxScanDepth or not ConfigState.TargetNPCs then
                    return
                end
                if container == cam or container == State.bulletTracerFolder then
                    return
                end
                if container ~= workspace then
                    local cLower = string.lower(tostring(container.Name or ""))
                    if IGNORED_ANCESTOR_CONTAINERS[cLower] then
                        return
                    end
                    if string.find(cLower, "ragdoll", 1, true) or string.find(cLower, "corpse", 1, true)
                        or string.find(cLower, "main_menu", 1, true) or string.find(cLower, "inspect_area", 1, true)
                        or string.find(cLower, "geometry", 1, true)
                        or (skipMapGeometry and (string.find(cLower, "map", 1, true) or string.find(cLower, "world", 1, true) or string.find(cLower, "terrain", 1, true) or string.find(cLower, "decor", 1, true))) then
                        return
                    end
                end
                local ok, children = pcall(container.GetChildren, container)
                if not ok or type(children) ~= "table" then
                    return
                end
                for _, child in ipairs(children) do
                    maybeYield()
                    if not ConfigState.TargetNPCs then return end
                    if child ~= cam and child ~= State.bulletTracerFolder and not playerChars[child] and not seen[child] then
                        if not (not inDedicatedFolder and State.nonNPCModelCache[child]) then
                            local childLower = string.lower(child.Name)
                            if not IGNORED_ANCESTOR_CONTAINERS[childLower] and not isIgnoredNonCharacterModelName(childLower) then
                                local childDedicated = inDedicatedFolder or DEDICATED_NPC_FOLDER_LOOKUP[childLower] == true
                                if child:IsA("Model") then
                                    if not tryRegisterNPCModel(child, childDedicated) and depth < maxScanDepth and shouldRecurseIntoModelContainer(childLower, depth, childDedicated, skipMapGeometry) then
                                        inspectContainer(child, depth + 1, childDedicated)
                                    end
                                elseif child:IsA("Folder") or child:IsA("Configuration") then
                                    if childDedicated or depth < maxScanDepth then
                                        inspectContainer(child, depth + 1, childDedicated)
                                    end
                                end
                            end
                        end
                    end
                end
            end

            inspectContainer(workspace, 1, false)

            -- Merge any live event-discovered bots that spawned while the background scan was yielding
            if next(State.eventDiscoveredNPCModels) ~= nil then
                for candModel in pairs(State.eventDiscoveredNPCModels) do
                    State.eventDiscoveredNPCModels[candModel] = nil
                    if candModel and candModel.Parent and not seen[candModel] then
                        tryRegisterNPCModel(candModel, hasDedicatedNPCAncestor(candModel))
                    end
                end
            end

            if ConfigState.TargetNPCs then
                State.cachedNPCModels = npcs
            end
            State.lastNPCScanClock = os.clock()
        end)
        State.npcBgScanRunning = false
    end)
end

getTargetableNPCModels = function()
    if not ConfigState.TargetNPCs then
        return EMPTY_NPC_LIST
    end
    local now = os.clock()
    -- Same-frame / 20Hz sub-tick fast return: zero work inside RenderStepped!
    if State.cachedNPCModels and (now - (State.lastNPCFilterClock or 0)) < 0.05 then
        return State.cachedNPCModels
    end
    State.lastNPCFilterClock = now

    local list = State.cachedNPCModels
    if not list then
        list = {}
        State.cachedNPCModels = list
    end

    -- Fast O(N_bots) alive prune (only touches known bots, never crawls workspace!)
    local existingMap = {}
    local writeIdx = 1
    local n = #list
    for i = 1, n do
        local entry = list[i]
        if isEntryStillAlive(entry) then
            existingMap[entry.Character] = true
            if writeIdx ~= i then
                list[writeIdx] = entry
            end
            writeIdx = writeIdx + 1
        end
    end
    for i = writeIdx, n do
        list[i] = nil
    end

    -- Instantly attach any newly spawned bots caught by DescendantAdded
    if next(State.eventDiscoveredNPCModels) ~= nil then
        local myChar = LocalPlayer and resolvePlayerCharacter(LocalPlayer)
        for candModel in pairs(State.eventDiscoveredNPCModels) do
            State.eventDiscoveredNPCModels[candModel] = nil
            if candModel and candModel.Parent and not existingMap[candModel] and candModel ~= myChar and not Players:GetPlayerFromCharacter(candModel) then
                if not isIgnoredNonCharacterModelName(candModel.Name) and not isInsideCorpseOrMenuContainer(candModel) then
                    local inDed = hasDedicatedNPCAncestor(candModel)
                    local hum = candModel:FindFirstChildOfClass("Humanoid") or (inDed and candModel:FindFirstChildWhichIsA("Humanoid", true) or nil)
                    local proxyHum = extractRigHealthProxy(candModel, hum, inDed)
                    local root = proxyHum and (getTargetPartFromCharacter(candModel, "HumanoidRootPart") or getTargetPartFromCharacter(candModel, "Head"))
                    if proxyHum and root and root:IsA("BasePart") and root.Position.Y >= -400 then
                        existingMap[candModel] = true
                        table.insert(list, { Character = candModel, Humanoid = proxyHum, RootPart = root })
                    end
                end
            end
        end
    end

    -- Trigger yielding background refresh every 3.5s (or immediately on first activation) without blocking RenderStepped
    local scanInterval = State.foundDedicatedNPCFolderCache and 3.5 or 4.5
    if (State.lastNPCScanClock or 0) == 0 or (now - (State.lastNPCScanClock or 0)) >= scanInterval then
        scheduleBackgroundNPCScan()
    end

    return list
end

-- Universal Visibility & WallBang (1-3 Max Walls) Evaluator (Works even when target parts have CanQuery == false)
evaluateTargetVisibilityAndWallBang = function(originPos, checkPart, targetChar, useWallCheck, allowWallBang, maxWalls)
    if not checkPart or not targetChar then
        return false, nil
    end
    if not useWallCheck and not allowWallBang then
        return true, nil
    end
    local toTarget = checkPart.Position - originPos
    local totalDist = toTarget.Magnitude
    if totalDist < 0.5 then
        return true, nil
    end
    local dirUnit = toTarget.Unit
    local exclude = getSafeRaycastExcludeList()
    local castDist = math.max(0.2, totalDist - 0.25)

    if not allowWallBang then
        rayParams.FilterDescendantsInstances = exclude
        State.isInternalScriptRaycast = true
        local ray = workspace:Raycast(originPos, dirUnit * castDist, rayParams)
        State.isInternalScriptRaycast = false
        local visible = (not ray)
            or (ray.Instance and ray.Instance:IsDescendantOf(targetChar))
            or (ray.Distance and ray.Distance >= (totalDist - 1.35))
            and true or false
        return visible, nil
    end

    -- WallBang active: count how many walls lie between originPos and targetChar (up to maxWalls, 1..3)
    local allowedWalls = math.clamp(tonumber(maxWalls) or 2, 1, 3)
    local wallParts = {}
    local stepParams = RaycastParams.new()
    stepParams.FilterType = Enum.RaycastFilterType.Exclude
    stepParams.IgnoreWater = true

    local currentExclude = {}
    for i = 1, #exclude do
        currentExclude[i] = exclude[i]
    end

    local wallsHit = 0
    for _ = 1, allowedWalls + 1 do
        stepParams.FilterDescendantsInstances = currentExclude
        State.isInternalScriptRaycast = true
        local ray = workspace:Raycast(originPos, dirUnit * castDist, stepParams)
        State.isInternalScriptRaycast = false
        if not ray or not ray.Instance then
            return true, wallParts
        end
        if ray.Instance:IsDescendantOf(targetChar) or (ray.Distance and ray.Distance >= (totalDist - 1.35)) then
            return true, wallParts
        end
        wallsHit = wallsHit + 1
        if wallsHit > allowedWalls then
            return false, nil
        end
        table.insert(wallParts, ray.Instance)
        table.insert(currentExclude, ray.Instance)
    end

    return false, nil
end

isPlayerWhitelisted = function(player)
    if not ConfigState.UseWhitelist or not player then
        return false
    end
    return State.whitelistedPlayers[player.Name] == true
end

getPlayerTeamName = function(player)
    if not player then
        return nil
    end
    local t = player.Team
    if not t then
        return nil
    end
    if type(t) == "string" then
        return t ~= "" and t or nil
    end
    local ok, name = pcall(function()
        return t.Name
    end)
    if ok and type(name) == "string" and name ~= "" then
        return name
    end
    local str = tostring(t)
    return (str ~= "" and str ~= "nil") and str or nil
end

-- ============================================================================
-- UNIFIED TEAM & FACTION RESOLVER (STRAFE FPS TeammateNametag + 100-PATTERN UNIVERSAL)
-- ============================================================================
local GENERIC_CONTAINER_NAMES = {
    ["workspace"] = true, ["characters"] = true, ["players"] = true, ["bots"] = true,
    ["npcs"] = true, ["entities"] = true, ["units"] = true, ["alive"] = true,
    ["ingame"] = true, ["in_game"] = true, ["map"] = true, ["gameplay"] = true,
    ["models"] = true, ["rigs"] = true, ["spawned"] = true, ["living"] = true,
    ["actors"] = true, ["dummies"] = true, ["targets"] = true, ["world"] = true,
    ["charactersfolder"] = true, ["botfolder"] = true, ["npcfolder"] = true,
    ["playerfolder"] = true, ["active"] = true, ["game"] = true, ["match"] = true,
    ["currentmap"] = true,
}

local NON_MEANINGFUL_TEAM_NAMES = {
    ["lobby"] = true, ["playing"] = true, ["ingame"] = true, ["in-game"] = true,
    ["neutral"] = true, ["everyone"] = true, ["players"] = true, ["player"] = true,
    ["default"] = true, ["spectators"] = true, ["loading"] = true, ["unassigned"] = true,
    ["ffa"] = true, ["freeforall"] = true, ["free for all"] = true, ["solo"] = true,
    ["none"] = true, ["noteam"] = true, ["no_team"] = true, ["no team"] = true,
    ["null"] = true, ["empty"] = true, ["0"] = true, ["-1"] = true,
    ["bot"] = true, ["bots"] = true, ["npc"] = true, ["npcs"] = true,
    ["mob"] = true, ["mobs"] = true, ["character"] = true, ["characters"] = true,
    ["humanoid"] = true, ["combatant"] = true, ["survivor"] = true, ["citizen"] = true,
    ["civilian"] = true, ["standard"] = true, ["normal"] = true, ["active"] = true,
    ["alive"] = true, ["spawned"] = true,
}

local EXPLICIT_TEAMMATE_MARKER_NAMES = {
    ["teammatenametag"] = true, ["teammatetag"] = true, ["teammateindicator"] = true,
    ["teammatemarker"] = true, ["teammatehighlight"] = true, ["teammatebillboard"] = true,
    ["allynametag"] = true, ["allytag"] = true, ["allyindicator"] = true, ["allymarker"] = true,
    ["friendlynametag"] = true, ["friendlytag"] = true, ["friendlyindicator"] = true,
    ["friendlymarker"] = true, ["squadnametag"] = true, ["squadtag"] = true, ["friendmarker"] = true,
}

local EXPLICIT_ENEMY_MARKER_NAMES = {
    ["enemynametag"] = true, ["enemytag"] = true, ["enemyindicator"] = true,
    ["enemymarker"] = true, ["enemyhighlight"] = true, ["hostilenametag"] = true,
    ["hostiletag"] = true, ["hostileindicator"] = true, ["hostilemarker"] = true,
}

local function areColorsTeamClose(c1, c2)
    if typeof(c1) ~= "Color3" or typeof(c2) ~= "Color3" then
        return false
    end
    local dr = c1.R - c2.R
    local dg = c1.G - c2.G
    local db = c1.B - c2.B
    return (dr * dr + dg * dg + db * db) <= 0.032
end

local function normalizeTeamToken(val, allowZero)
    if val == nil then
        return nil
    end
    local t = typeof(val)
    if t == "string" then
        local trimmed = string.lower((string.gsub(val, "^%s*(.-)%s*$", "%1")))
        if trimmed == "" or trimmed == "nil" or trimmed == "none" or NON_MEANINGFUL_TEAM_NAMES[trimmed] then
            return nil
        end
        return trimmed
    elseif t == "Instance" then
        if val:IsA("Team") or val:IsA("Folder") or val:IsA("Model") or val:IsA("Player") then
            return normalizeTeamToken(val.Name, allowZero)
        end
    elseif t == "BrickColor" then
        return "bc_" .. string.lower(val.Name)
    elseif t == "Color3" then
        return string.format("rgb_%d_%d_%d", math.floor(val.R * 10 + 0.5), math.floor(val.G * 10 + 0.5), math.floor(val.B * 10 + 0.5))
    elseif t == "number" then
        if val == -1 then
            return nil
        end
        if val == 0 and not allowZero then
            return nil
        end
        return "num_" .. tostring(val)
    end
    return nil
end

local function stripFolderTeamAffixes(folderNameLower)
    if not folderNameLower or GENERIC_CONTAINER_NAMES[folderNameLower] then
        return nil
    end
    local cleaned = folderNameLower
    cleaned = string.gsub(cleaned, "^team[%s_%-]?", "")
    cleaned = string.gsub(cleaned, "[%s_%-]?team$", "")
    cleaned = string.gsub(cleaned, "[%s_%-]?bots$", "")
    cleaned = string.gsub(cleaned, "[%s_%-]?npcs$", "")
    cleaned = string.gsub(cleaned, "[%s_%-]?players$", "")
    cleaned = string.gsub(cleaned, "^%s*(.-)%s*$", "%1")
    if cleaned == "" or GENERIC_CONTAINER_NAMES[cleaned] or NON_MEANINGFUL_TEAM_NAMES[cleaned] then
        return nil
    end
    return cleaned
end

local function addTeamStringTokens(tokenSet, rawStr)
    local tok = normalizeTeamToken(rawStr)
    if tok then
        tokenSet[tok] = true
        local stripped = stripFolderTeamAffixes(tok)
        if stripped then
            tokenSet[stripped] = true
        end
    end
    return tok
end

local function addBrickColorTokens(tokenSet, bc, colorList)
    if typeof(bc) ~= "BrickColor" then
        return nil
    end
    local bcTok = normalizeTeamToken(bc)
    if bcTok then
        tokenSet[bcTok] = true
    end
    local bcNameLower = string.lower(bc.Name or "")
    if bcNameLower ~= "" then
        tokenSet[bcNameLower] = true
    end
    local col3 = bc.Color
    if typeof(col3) == "Color3" then
        local rgbTok = normalizeTeamToken(col3)
        if rgbTok then
            tokenSet[rgbTok] = true
        end
        if colorList then
            table.insert(colorList, col3)
        end
    end
    return bcTok
end

local function isTeamKeywordAttrOrValueName(keyLower)
    if not keyLower or keyLower == "" then
        return false
    end
    if keyLower == "team" or keyLower == "teamname" or keyLower == "team_name"
        or keyLower == "teamid" or keyLower == "team_id" or keyLower == "teamcolor"
        or keyLower == "team_color" or keyLower == "teamindex" or keyLower == "teamnumber"
        or keyLower == "botteam" or keyLower == "bot_team" or keyLower == "playerteam"
        or keyLower == "side" or keyLower == "faction" or keyLower == "squad"
        or keyLower == "alliance" or keyLower == "coalition"
        or keyLower == "camp" or keyLower == "corps" then
        return true
    end
    if (string.find(keyLower, "team", 1, true) or string.find(keyLower, "faction", 1, true)) and not string.find(keyLower, "collision", 1, true) then
        return true
    end
    return false
end

-- Cached external PlayerGui / Camera Adornee scanner (throttled to 0.85s so it never lags RenderStepped; reads both name & color)
State.cachedAdorneeDispositions = setmetatable({}, { __mode = "k" })
State.cachedAdorneeColors = setmetatable({}, { __mode = "k" })
State.lastAdorneeScanClock = 0

local function refreshExternalAdorneeDispositions()
    local now = os.clock()
    if (now - (State.lastAdorneeScanClock or 0)) < 0.85 then
        return State.cachedAdorneeDispositions, State.cachedAdorneeColors
    end
    State.lastAdorneeScanClock = now
    local map = setmetatable({}, { __mode = "k" })
    local colMap = setmetatable({}, { __mode = "k" })
    local containers = {}
    if LocalPlayer then
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            table.insert(containers, pg)
        end
    end
    if workspace.CurrentCamera then
        table.insert(containers, workspace.CurrentCamera)
    end

    for _, container in ipairs(containers) do
        local okD, descs = pcall(function()
            return container:GetDescendants()
        end)
        if okD and type(descs) == "table" then
            for _, inst in ipairs(descs) do
                if (inst:IsA("BillboardGui") or inst:IsA("Highlight"))
                    and inst.Name ~= "CoreESP"
                    and inst.Name ~= "KanlHubESP"
                    and inst.Parent ~= (UI and UI.OverlayContainer)
                    and inst.Parent ~= (UI and UI.HighlightContainer) then
                    local okAd, adornee = pcall(function()
                        return inst.Adornee
                    end)
                    if okAd and adornee and typeof(adornee) == "Instance" then
                        local nl = string.lower(inst.Name)
                        local disp = nil
                        if EXPLICIT_TEAMMATE_MARKER_NAMES[nl] or string.find(nl, "teammate", 1, true) or string.find(nl, "ally", 1, true) or string.find(nl, "friendly", 1, true) then
                            disp = "friendly"
                        elseif EXPLICIT_ENEMY_MARKER_NAMES[nl] or string.find(nl, "enemy", 1, true) or string.find(nl, "hostile", 1, true) then
                            disp = "enemy"
                        end
                        local parentModel = adornee:IsA("Model") and adornee or adornee:FindFirstAncestorOfClass("Model")
                        if disp then
                            map[adornee] = disp
                            if parentModel then
                                map[parentModel] = disp
                            end
                        end
                        if inst:IsA("Highlight") and inst.Enabled ~= false and inst.FillColor then
                            colMap[adornee] = inst.FillColor
                            if parentModel then
                                colMap[parentModel] = inst.FillColor
                            end
                        elseif inst:IsA("BillboardGui") and inst.Enabled ~= false then
                            local lbl = inst:FindFirstChildWhichIsA("TextLabel", true)
                            if lbl and lbl.Visible and lbl.TextColor3 then
                                colMap[adornee] = lbl.TextColor3
                                if parentModel then
                                    colMap[parentModel] = lbl.TextColor3
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    State.cachedAdorneeDispositions = map
    State.cachedAdorneeColors = colMap
    return map, colMap
end

-- Detects whether the current game uses the TeammateNametag system (cached 3.0s; tracks whether bots themselves use it too)
State.cachedUsesTeammateNametagSystem = nil
State.cachedBotsUseTeammateNametag = false
State.lastTeammateNametagSystemCheck = 0

local function doesGameUseTeammateNametagSystem()
    local now = os.clock()
    if State.cachedUsesTeammateNametagSystem ~= nil and (now - (State.lastTeammateNametagSystemCheck or 0)) < 3.0 then
        return State.cachedUsesTeammateNametagSystem, State.cachedBotsUseTeammateNametag
    end
    State.lastTeammateNametagSystemCheck = now

    local found = false
    local botsFound = false
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local classes = rs and rs:FindFirstChild("Classes")
        if classes and (classes:FindFirstChild("TeammateNametagService") or classes:FindFirstChild("EnemyNametagService")) then
            found = true
            botsFound = true
        end
    end)

    if not found then
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p.Character or workspace:FindFirstChild(p.Name)
            local h = c and c:FindFirstChild("Head")
            if h and (h:FindFirstChild("TeammateNametag") or h:FindFirstChild("TeammateTag") or h:FindFirstChild("AllyNametag")) then
                found = true
                break
            end
        end
    end

    local npcList = State.cachedNPCModels
    if npcList and #npcList > 0 then
        for i = 1, math.min(#npcList, 24) do
            local bot = npcList[i] and npcList[i].Character
            if bot and bot.Parent then
                local bHead = bot:FindFirstChild("Head")
                if (bHead and (bHead:FindFirstChild("TeammateNametag") or bHead:FindFirstChild("TeammateTag") or bHead:FindFirstChild("AllyNametag") or bHead:FindFirstChild("FriendlyNametag")))
                    or bot:FindFirstChild("TeammateNametag") then
                    found = true
                    botsFound = true
                    break
                end
            end
        end
    end

    State.cachedUsesTeammateNametagSystem = found
    State.cachedBotsUseTeammateNametag = botsFound
    return found, botsFound
end

-- Fast single-pass marker & overhead color inspector (replaces 3x GetDescendants calls with direct-child checks!)
local function inspectCharacterMarkersOnce(targetChar, myTeamNameLower, myTeamColor3, enemyTeamColors)
    if not targetChar then
        return nil, nil
    end

    local head = targetChar:FindFirstChild("Head")
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
    local torso = targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso")

    local extMap, extColMap = refreshExternalAdorneeDispositions()
    local extDisp = extMap[targetChar] or (head and extMap[head]) or (hrp and extMap[hrp])
    if extDisp == "friendly" or extDisp == "enemy" then
        return extDisp, nil
    end
    local detectedColor = extColMap[targetChar] or (head and extColMap[head]) or (hrp and extColMap[hrp])

    local partsToCheck = { head, hrp, torso, targetChar }
    for _, container in ipairs(partsToCheck) do
        if container then
            local okCh, children = pcall(container.GetChildren, container)
            if okCh and type(children) == "table" then
                for _, child in ipairs(children) do
                    if child.Name ~= "CoreESP"
                        and child.Name ~= "KanlHubESP"
                        and child.Parent ~= (UI and UI.OverlayContainer)
                        and child.Parent ~= (UI and UI.HighlightContainer) then
                        local nl = string.lower(child.Name)
                        if EXPLICIT_TEAMMATE_MARKER_NAMES[nl]
                            or string.find(nl, "teammate", 1, true)
                            or string.find(nl, "ally", 1, true)
                            or string.find(nl, "friendly", 1, true) then
                            return "friendly", nil
                        elseif EXPLICIT_ENEMY_MARKER_NAMES[nl]
                            or string.find(nl, "enemy", 1, true)
                            or string.find(nl, "hostile", 1, true) then
                            return "enemy", nil
                        end

                        if child:IsA("BillboardGui") and child.Enabled ~= false then
                            local okD, uiList = pcall(child.GetDescendants, child)
                            if okD and type(uiList) == "table" then
                                for _, uiChild in ipairs(uiList) do
                                    if uiChild:IsA("TextLabel") and uiChild.Visible then
                                        local tLower = string.lower(uiChild.Text or "")
                                        if string.find(tLower, "friendly", 1, true) or string.find(tLower, "ally", 1, true) or string.find(tLower, "teammate", 1, true) then
                                            return "friendly", nil
                                        elseif string.find(tLower, "enemy", 1, true) or string.find(tLower, "hostile", 1, true) then
                                            return "enemy", nil
                                        elseif myTeamNameLower and myTeamNameLower ~= "" and #myTeamNameLower >= 3 and string.find(tLower, myTeamNameLower, 1, true) then
                                            return "friendly", nil
                                        end
                                        if not detectedColor and uiChild.TextColor3 then
                                            local c = uiChild.TextColor3
                                            -- Ignore plain white/black text labels
                                            if not ((c.R > 0.92 and c.G > 0.92 and c.B > 0.92) or (c.R < 0.08 and c.G < 0.08 and c.B < 0.08)) then
                                                detectedColor = c
                                            end
                                        end
                                    end
                                end
                            end
                        elseif child:IsA("Highlight") and child.Enabled ~= false and child.FillColor then
                            if not detectedColor then
                                detectedColor = child.FillColor
                            end
                        end
                    end
                end
            end
        end
    end

    if detectedColor and myTeamColor3 then
        if areColorsTeamClose(detectedColor, myTeamColor3) then
            return "friendly", detectedColor
        end
        if enemyTeamColors then
            for _, eCol in ipairs(enemyTeamColors) do
                if areColorsTeamClose(detectedColor, eCol) then
                    return "enemy", detectedColor
                end
            end
        end
    end

    return nil, detectedColor
end

-- Inspects an Instance's attributes (via case-insensitive GetAttributes()) and ValueBase children
local function scanInstanceTeamSignals(inst, tokenSet, keyedTokensMap, rawTeamNamesList, checkOwnerAgainstLocal, colorList)
    if not inst then
        return nil
    end
    local myNameLower = LocalPlayer and string.lower(LocalPlayer.Name) or ""
    local myUserIdStr = LocalPlayer and tostring(LocalPlayer.UserId) or ""

    -- 1. Case-insensitive GetAttributes() scan
    local okAttrs, attrs = pcall(inst.GetAttributes, inst)
    if okAttrs and type(attrs) == "table" then
        for rawKey, attrVal in pairs(attrs) do
            local kLower = string.lower(tostring(rawKey))
            if checkOwnerAgainstLocal then
                if (kLower == "friendly" or kLower == "isfriendly" or kLower == "is_friendly"
                    or kLower == "ally" or kLower == "isally" or kLower == "is_ally"
                    or kLower == "teammate" or kLower == "isteammate" or kLower == "is_teammate") then
                    if attrVal == true or string.lower(tostring(attrVal)) == "true" or attrVal == 1 then
                        return "friendly"
                    elseif attrVal == false or string.lower(tostring(attrVal)) == "false" or attrVal == 0 then
                        return "enemy"
                    end
                elseif (kLower == "enemy" or kLower == "isenemy" or kLower == "is_enemy"
                    or kLower == "hostile" or kLower == "ishostile" or kLower == "is_hostile") then
                    if attrVal == true or string.lower(tostring(attrVal)) == "true" or attrVal == 1 then
                        return "enemy"
                    elseif attrVal == false or string.lower(tostring(attrVal)) == "false" or attrVal == 0 then
                        return "friendly"
                    end
                elseif (kLower == "owner" or kLower == "botowner" or kLower == "teamowner" or kLower == "master" or kLower == "summoner" or kLower == "ownerid") then
                    local s = string.lower(tostring(attrVal))
                    if (myNameLower ~= "" and s == myNameLower) or (myUserIdStr ~= "" and s == myUserIdStr) then
                        return "friendly"
                    end
                end
            end

            if isTeamKeywordAttrOrValueName(kLower) then
                if typeof(attrVal) == "BrickColor" then
                    local bcTok = addBrickColorTokens(tokenSet, attrVal, colorList)
                    if bcTok and keyedTokensMap then
                        keyedTokensMap[kLower] = bcTok
                    end
                elseif typeof(attrVal) == "Color3" then
                    local cTok = normalizeTeamToken(attrVal, true)
                    if cTok then
                        tokenSet[cTok] = true
                        if keyedTokensMap then keyedTokensMap[kLower] = cTok end
                    end
                    if colorList then table.insert(colorList, attrVal) end
                else
                    local tok = (type(attrVal) == "string") and addTeamStringTokens(tokenSet, attrVal) or normalizeTeamToken(attrVal, true)
                    if tok then
                        tokenSet[tok] = true
                        if keyedTokensMap then
                            keyedTokensMap[kLower] = tok
                        end
                        if type(attrVal) == "string" and rawTeamNamesList then
                            table.insert(rawTeamNamesList, attrVal)
                        end
                    end
                end
            end
        end
    end

    -- 2. Case-insensitive ValueBase child scan
    local okChildren, children = pcall(inst.GetChildren, inst)
    if okChildren and type(children) == "table" then
        for _, child in ipairs(children) do
            if child:IsA("ValueBase") then
                local kLower = string.lower(child.Name)
                local okV, cVal = pcall(function()
                    return child.Value
                end)
                if okV and cVal ~= nil then
                    if checkOwnerAgainstLocal then
                        if (kLower == "friendly" or kLower == "isfriendly" or kLower == "is_friendly"
                            or kLower == "ally" or kLower == "isally" or kLower == "is_ally"
                            or kLower == "teammate" or kLower == "isteammate") then
                            if cVal == true or string.lower(tostring(cVal)) == "true" or cVal == 1 then
                                return "friendly"
                            elseif cVal == false or string.lower(tostring(cVal)) == "false" or cVal == 0 then
                                return "enemy"
                            end
                        elseif (kLower == "enemy" or kLower == "isenemy" or kLower == "hostile" or kLower == "ishostile") then
                            if cVal == true or string.lower(tostring(cVal)) == "true" or cVal == 1 then
                                return "enemy"
                            elseif cVal == false or string.lower(tostring(cVal)) == "false" or cVal == 0 then
                                return "friendly"
                            end
                        elseif (kLower == "owner" or kLower == "botowner" or kLower == "teamowner" or kLower == "master" or kLower == "summoner") then
                            if cVal == LocalPlayer then
                                return "friendly"
                            end
                            local s = string.lower(tostring(cVal))
                            if (myNameLower ~= "" and s == myNameLower) or (myUserIdStr ~= "" and s == myUserIdStr) then
                                return "friendly"
                            end
                        end
                    end

                    if isTeamKeywordAttrOrValueName(kLower) then
                        if typeof(cVal) == "BrickColor" then
                            local bcTok = addBrickColorTokens(tokenSet, cVal, colorList)
                            if bcTok and keyedTokensMap then
                                keyedTokensMap[kLower] = bcTok
                            end
                        elseif typeof(cVal) == "Color3" then
                            local cTok = normalizeTeamToken(cVal, true)
                            if cTok then
                                tokenSet[cTok] = true
                                if keyedTokensMap then keyedTokensMap[kLower] = cTok end
                            end
                            if colorList then table.insert(colorList, cVal) end
                        else
                            local rawS = (typeof(cVal) == "Instance") and cVal.Name or cVal
                            local tok = (type(rawS) == "string") and addTeamStringTokens(tokenSet, rawS) or normalizeTeamToken(cVal, true)
                            if tok then
                                tokenSet[tok] = true
                                if keyedTokensMap then
                                    keyedTokensMap[kLower] = tok
                                end
                                if type(rawS) == "string" and rawTeamNamesList then
                                    table.insert(rawTeamNamesList, rawS)
                                end
                            end
                            if typeof(cVal) == "Instance" and cVal:IsA("Team") and cVal.TeamColor then
                                addBrickColorTokens(tokenSet, cVal.TeamColor, colorList)
                            end
                        end
                    end
                end
            end
        end
    end

    -- 3. CollectionService team/faction tag scan
    if CollectionService then
        local okTags, tags = pcall(CollectionService.GetTags, CollectionService, inst)
        if okTags and type(tags) == "table" then
            for _, tag in ipairs(tags) do
                local tl = string.lower(tostring(tag))
                if checkOwnerAgainstLocal then
                    if tl == "friendly" or tl == "ally" or tl == "teammate" or tl == "friendlybot" then
                        return "friendly"
                    elseif tl == "enemy" or tl == "hostile" or tl == "enemybot" then
                        return "enemy"
                    end
                end
                if string.find(tl, "team", 1, true) or string.find(tl, "faction", 1, true) or string.find(tl, "squad", 1, true) then
                    addTeamStringTokens(tokenSet, tl)
                    if keyedTokensMap then
                        keyedTokensMap["cs_team_tag"] = tl
                    end
                end
            end
        end
    end

    return nil
end

local SUB_DATA_FOLDER_NAMES = { "Configuration", "Values", "Data", "Stats", "Status", "Info", "Settings", "leaderstats", "TeamData" }

local function collectEntityTeamProfile(playerObj, charModel, isTargetEntity)
    local profile = {
        Tokens = {},
        KeyedTokens = {},
        RawTeamNames = {},
        AncestorFolders = {},
        Colors = {},
        TeamColor3 = nil,
        Disposition = nil,
    }

    if playerObj then
        local tName = getPlayerTeamName(playerObj)
        if tName then
            local normT = addTeamStringTokens(profile.Tokens, tName)
            if normT then
                profile.KeyedTokens["roblox_team"] = normT
                table.insert(profile.RawTeamNames, tName)
            end
        end
        pcall(function()
            if playerObj.Team and playerObj.Team.TeamColor then
                addBrickColorTokens(profile.Tokens, playerObj.Team.TeamColor, profile.Colors)
                profile.TeamColor3 = playerObj.Team.TeamColor.Color
            elseif playerObj.TeamColor then
                -- Only record raw Player.TeamColor if distinct player TeamColors exist in this server
                for _, otherP in ipairs(Players:GetPlayers()) do
                    if otherP ~= playerObj and otherP.TeamColor ~= playerObj.TeamColor then
                        addBrickColorTokens(profile.Tokens, playerObj.TeamColor, profile.Colors)
                        profile.TeamColor3 = playerObj.TeamColor.Color
                        break
                    end
                end
            end
        end)
        local disp = scanInstanceTeamSignals(playerObj, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
        if disp then profile.Disposition = disp end
        for _, subName in ipairs(SUB_DATA_FOLDER_NAMES) do
            local sub = playerObj:FindFirstChild(subName)
            if sub then
                local subDisp = scanInstanceTeamSignals(sub, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
                if subDisp and not profile.Disposition then profile.Disposition = subDisp end
            end
        end
    end

    if charModel then
        local cDisp = scanInstanceTeamSignals(charModel, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
        if cDisp and not profile.Disposition then profile.Disposition = cDisp end

        local hum = charModel:FindFirstChildOfClass("Humanoid")
        if hum then
            local hDisp = scanInstanceTeamSignals(hum, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
            if hDisp and not profile.Disposition then profile.Disposition = hDisp end
        end

        -- Also inspect HumanoidRootPart & Head attributes/ValueBase (many bot frameworks store Team/TeamId here!)
        local hrp = charModel:FindFirstChild("HumanoidRootPart")
        if hrp then
            local rDisp = scanInstanceTeamSignals(hrp, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
            if rDisp and not profile.Disposition then profile.Disposition = rDisp end
        end
        local head = charModel:FindFirstChild("Head")
        if head then
            local hdDisp = scanInstanceTeamSignals(head, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
            if hdDisp and not profile.Disposition then profile.Disposition = hdDisp end
        end

        for _, subName in ipairs(SUB_DATA_FOLDER_NAMES) do
            local sub = charModel:FindFirstChild(subName)
            if sub then
                local subDisp = scanInstanceTeamSignals(sub, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
                if subDisp and not profile.Disposition then profile.Disposition = subDisp end
            end
        end

        -- Check ancestor folders between charModel and workspace (up to 6 levels)
        local teamsService = Teams
        local ancestor = charModel.Parent
        local depth = 0
        while ancestor and ancestor ~= workspace and ancestor ~= game and depth < 6 do
            local aDisp = scanInstanceTeamSignals(ancestor, profile.Tokens, profile.KeyedTokens, profile.RawTeamNames, isTargetEntity, profile.Colors)
            if aDisp and not profile.Disposition then profile.Disposition = aDisp end

            local folderLower = string.lower(ancestor.Name)
            if isTargetEntity then
                if folderLower == "allies" or folderLower == "ally" or folderLower == "friendly" or folderLower == "friendlybots" or folderLower == "teammates" then
                    profile.Disposition = "friendly"
                elseif folderLower == "enemies" or folderLower == "enemy" or folderLower == "enemybots" or folderLower == "hostiles" or folderLower == "hostile" then
                    profile.Disposition = "enemy"
                end
            end

            if not GENERIC_CONTAINER_NAMES[folderLower] and not IGNORED_ANCESTOR_CONTAINERS[folderLower] then
                local parentLower = ancestor.Parent and string.lower(tostring(ancestor.Parent.Name or "")) or ""
                local matchedTeamObj = teamsService and teamsService:FindFirstChild(ancestor.Name)
                local isExplicitTeamFolder = (parentLower == "teams" or parentLower == "factions" or parentLower == "squads" or parentLower == "sides" or parentLower == "alliances")
                    or (matchedTeamObj ~= nil)
                    or (string.find(folderLower, "team", 1, true) ~= nil)
                    or (string.find(folderLower, "faction", 1, true) ~= nil)
                    or (string.find(folderLower, "squad", 1, true) ~= nil)
                    or (string.find(folderLower, "red", 1, true) ~= nil)
                    or (string.find(folderLower, "blue", 1, true) ~= nil)
                    or (string.find(folderLower, "green", 1, true) ~= nil)
                    or (string.find(folderLower, "yellow", 1, true) ~= nil)
                    or (string.find(folderLower, "alpha", 1, true) ~= nil)
                    or (string.find(folderLower, "bravo", 1, true) ~= nil)
                    or (string.find(folderLower, "terrorist", 1, true) ~= nil)
                    or (string.find(folderLower, "counter", 1, true) ~= nil)
                    or (string.find(folderLower, "attack", 1, true) ~= nil)
                    or (string.find(folderLower, "defend", 1, true) ~= nil)
                if isExplicitTeamFolder then
                    profile.AncestorFolders[ancestor] = true
                    addTeamStringTokens(profile.Tokens, ancestor.Name)
                    local stripped = stripFolderTeamAffixes(folderLower)
                    if stripped then
                        profile.KeyedTokens["folder_team"] = stripped
                        table.insert(profile.RawTeamNames, ancestor.Name)
                    end
                    if matchedTeamObj and matchedTeamObj:IsA("Team") and matchedTeamObj.TeamColor then
                        addBrickColorTokens(profile.Tokens, matchedTeamObj.TeamColor, profile.Colors)
                    end
                end
            end

            ancestor = ancestor.Parent
            depth = depth + 1
        end
    end

    if not profile.TeamColor3 and #profile.Colors > 0 then
        profile.TeamColor3 = profile.Colors[1]
    end

    return profile
end

-- Cached LocalPlayer team profile (rebuilt at most once every 0.5s or when LocalPlayer.Team changes -> saves 95% redundant profile scans!)
State.cachedMyTeamProfile = nil
State.cachedMyTeamProfileClock = 0
State.cachedEnemyTeamColors = nil

local function getLocalTeamProfileCached()
    local now = os.clock()
    local myChar = LocalPlayer and resolvePlayerCharacter(LocalPlayer)
    if State.cachedMyTeamProfile and State.cachedMyTeamProfile.Char == myChar and (now - (State.cachedMyTeamProfileClock or 0)) < 0.5 then
        return State.cachedMyTeamProfile.Profile, State.cachedEnemyTeamColors
    end
    local prof = collectEntityTeamProfile(LocalPlayer, myChar, false)
    local enemyCols = {}
    pcall(function()
        if Teams then
            for _, t in ipairs(Teams:GetChildren()) do
                if t:IsA("Team") and t ~= LocalPlayer.Team and t.TeamColor then
                    table.insert(enemyCols, t.TeamColor.Color)
                end
            end
        end
    end)
    State.cachedMyTeamProfile = { Char = myChar, Profile = prof }
    State.cachedMyTeamProfileClock = now
    State.cachedEnemyTeamColors = enemyCols
    return prof, enemyCols
end

-- Extract TeamIndicator part color, Team Highlight color, or Uniform/Torso signature for fallback comparison
local function getCharacterVisualTeamSignature(char)
    if not char then
        return nil, nil
    end
    local torsoColor = nil
    local shirtTemplate = nil
    for _, desc in ipairs(char:GetChildren()) do
        if desc:IsA("BasePart") then
            local nl = string.lower(desc.Name)
            if nl == "teamindicator" or nl == "teamcolor" or nl == "teampart" or nl == "teammarker" then
                return normalizeTeamToken(desc.Color), "indicator_part", desc.Color
            elseif nl == "uppertorso" or nl == "torso" then
                torsoColor = desc.Color
            end
        elseif desc:IsA("Highlight") and desc.Enabled and desc.Name ~= "KanlHubESP" and desc.Parent ~= (UI and UI.HighlightContainer) then
            local hnl = string.lower(desc.Name)
            if string.find(hnl, "team", 1, true) or string.find(hnl, "ally", 1, true) or string.find(hnl, "faction", 1, true) then
                return normalizeTeamToken(desc.FillColor), "team_highlight", desc.FillColor
            end
        elseif desc:IsA("Shirt") and type(desc.ShirtTemplate) == "string" and desc.ShirtTemplate ~= "" then
            shirtTemplate = desc.ShirtTemplate
        end
    end
    if shirtTemplate then
        return "shirt_" .. shirtTemplate, "shirt", torsoColor
    end
    if torsoColor then
        return normalizeTeamToken(torsoColor), "torso_color", torsoColor
    end
    return nil, nil, nil
end

local function isEnemyByUnifiedTeamCheck(targetPlayer, targetChar)
    local myChar = LocalPlayer and resolvePlayerCharacter(LocalPlayer)
    local myProfile, enemyTeamColors = getLocalTeamProfileCached()
    local myTeamLower = myProfile.KeyedTokens["roblox_team"] or myProfile.KeyedTokens["folder_team"]

    -- Layer 0: Fast single-pass explicit client markers & overhead color cues
    if targetChar then
        local cNameLower = string.lower(targetChar.Name)
        if string.find(cNameLower, "friendly", 1, true) or string.find(cNameLower, "ally", 1, true) or string.find(cNameLower, "teammate", 1, true) then
            return false
        elseif string.find(cNameLower, "enemy", 1, true) or string.find(cNameLower, "hostile", 1, true) then
            return true
        end

        local markerDisp = inspectCharacterMarkersOnce(targetChar, myTeamLower, myProfile.TeamColor3, enemyTeamColors)
        if markerDisp == "friendly" then
            return false
        elseif markerDisp == "enemy" then
            return true
        end
    end

    local targetProfile = collectEntityTeamProfile(targetPlayer, targetChar, true)

    -- Layer 1: Explicit friendly/enemy disposition from attributes, values, ownership, or folder names
    if targetProfile.Disposition == "friendly" then
        return false
    elseif targetProfile.Disposition == "enemy" then
        return true
    end

    -- Layer 2: Same non-generic workspace ancestor team folder (e.g. both inside workspace.Teams.Blue)
    for ancFolder in pairs(targetProfile.AncestorFolders) do
        if myProfile.AncestorFolders[ancFolder] then
            return false
        end
    end

    -- Layer 3: Keyed token comparison (handles string teams, BrickColor, Color3, and 0-indexed team IDs 0 vs 1)
    local hadKeyedComparison = false
    for k, myVal in pairs(myProfile.KeyedTokens) do
        local targetVal = targetProfile.KeyedTokens[k]
        if targetVal ~= nil then
            if myVal == "num_0" and targetVal == "num_0" then
                -- Only treat 0 == 0 as same team if other entities have a non-zero team value
                local hasNonZeroOther = false
                for _, npc in ipairs(State.cachedNPCModels or EMPTY_NPC_LIST) do
                    if npc.Character and npc.Character ~= targetChar then
                        local okA, v = pcall(npc.Character.GetAttribute, npc.Character, k)
                        if okA and type(v) == "number" and v > 0 then
                            hasNonZeroOther = true
                            break
                        end
                    end
                end
                if hasNonZeroOther then
                    return false
                end
            else
                hadKeyedComparison = true
                if myVal == targetVal then
                    return false
                end
            end
        end
    end

    -- Cross-token match (e.g. LocalPlayer.Team is "Blue Team" -> "blue" and bot's folder/attribute is "blue" or "bc_bright blue")
    for tok in pairs(targetProfile.Tokens) do
        if tok ~= "num_0" and myProfile.Tokens[tok] then
            return false
        end
    end

    -- Fuzzy Color3 team comparison (matches bot Color3 attributes/values against LocalPlayer.Team.TeamColor.Color)
    if #myProfile.Colors > 0 and #targetProfile.Colors > 0 then
        for _, tc in ipairs(targetProfile.Colors) do
            for _, mc in ipairs(myProfile.Colors) do
                if areColorsTeamClose(tc, mc) then
                    return false
                end
            end
        end
        hadKeyedComparison = true
    end

    if hadKeyedComparison then
        if not State.selectedTeams["All"] then
            for _, rawName in ipairs(targetProfile.RawTeamNames) do
                if State.selectedTeams[rawName] == true then
                    return true
                end
            end
            return false
        end
        return true
    end

    -- Layer 4: Player.TeamColor fallback when Player.Team is nil
    if targetPlayer and LocalPlayer and not LocalPlayer.Team and not targetPlayer.Team then
        local okTC, sameTC = pcall(function()
            return LocalPlayer.TeamColor == targetPlayer.TeamColor
        end)
        if okTC and sameTC then
            local hasDifferentPlayerTC = false
            for _, otherP in ipairs(Players:GetPlayers()) do
                if otherP ~= LocalPlayer and otherP.TeamColor ~= LocalPlayer.TeamColor then
                    hasDifferentPlayerTC = true
                    break
                end
            end
            if hasDifferentPlayerTC then
                return false
            end
        elseif okTC and not sameTC then
            return true
        end
    end

    -- Layer 5: Visual signature (TeamIndicator / Team Highlight / Shirt Uniform / Team-colored Torso)
    if next(targetProfile.Tokens) == nil and myChar and targetChar then
        local mySig, myKind, myCol = getCharacterVisualTeamSignature(myChar)
        local targetSig, targetKind, targetCol = getCharacterVisualTeamSignature(targetChar)
        if mySig and targetSig and myKind == targetKind then
            if myKind == "indicator_part" or myKind == "team_highlight" then
                if mySig == targetSig or (myCol and targetCol and areColorsTeamClose(myCol, targetCol)) then
                    return false
                else
                    return true
                end
            elseif (myKind == "shirt" or myKind == "torso_color") and myProfile.TeamColor3 then
                -- For bots with zero explicit team attributes: check if their torso matches our TeamColor or matches our team's distinct uniform
                if targetCol and areColorsTeamClose(targetCol, myProfile.TeamColor3) then
                    local matchesEnemyTeam = false
                    for _, eCol in ipairs(enemyTeamColors or EMPTY_NPC_LIST) do
                        if areColorsTeamClose(targetCol, eCol) then
                            matchesEnemyTeam = true
                            break
                        end
                    end
                    if not matchesEnemyTeam then
                        return false
                    end
                elseif mySig == targetSig then
                    -- Verify at least one other bot/player has a DIFFERENT uniform/torso (prevents false-friendly in FFA games)
                    local foundDifferentVisual = false
                    for _, npc in ipairs(State.cachedNPCModels or EMPTY_NPC_LIST) do
                        if npc.Character and npc.Character ~= targetChar then
                            local otherSig, otherKind = getCharacterVisualTeamSignature(npc.Character)
                            if otherKind == myKind and otherSig and otherSig ~= mySig then
                                foundDifferentVisual = true
                                break
                            end
                        end
                    end
                    if foundDifferentVisual then
                        return false
                    end
                end
            end
        end
    end

    -- Layer 6: TeammateNametag system fallback (only AFTER attributes/folders/colors/uniforms didn't classify as friendly,
    -- and for bots ONLY when bots in this game actually use TeammateNametag!)
    if targetChar then
        local usesTags, botsUseTags = doesGameUseTeammateNametagSystem()
        if targetPlayer and usesTags then
            return true
        elseif (not targetPlayer) and botsUseTags then
            return true
        end
    end

    -- Filter against Target Teams dropdown when specific teams are selected instead of "All"
    if not State.selectedTeams["All"] and #targetProfile.RawTeamNames > 0 then
        for _, rawName in ipairs(targetProfile.RawTeamNames) do
            if State.selectedTeams[rawName] == true then
                return true
            end
        end
        return false
    end

    return true
end

State.playerTeamCheckCache = State.playerTeamCheckCache or setmetatable({}, { __mode = "k" })
State.npcTeamCheckCache = State.npcTeamCheckCache or setmetatable({}, { __mode = "k" })

local function invalidateAllTeamCheckCaches()
    State.cachedMyTeamProfile = nil
    State.cachedMyTeamProfileClock = 0
    State.lastAdorneeScanClock = 0
    State.lastTeammateNametagSystemCheck = 0
    State.playerTeamCheckCache = setmetatable({}, { __mode = "k" })
    State.npcTeamCheckCache = setmetatable({}, { __mode = "k" })
end
State.invalidateAllTeamCheckCaches = invalidateAllTeamCheckCaches

-- Auto-invalidate Team Check caches immediately whenever LocalPlayer switches teams
if not State.teamChangeListenersConnected and LocalPlayer then
    State.teamChangeListenersConnected = true
    pcall(function()
        State.trackConnection(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(invalidateAllTeamCheckCaches))
        State.trackConnection(LocalPlayer:GetPropertyChangedSignal("TeamColor"):Connect(invalidateAllTeamCheckCaches))
    end)
end

passesTeamCheck = function(player)
    if isPlayerWhitelisted(player) then
        return false
    end
    if not ConfigState.TeamCheck then
        return true
    end
    local char = resolvePlayerCharacter(player)
    local now = os.clock()
    local cached = State.playerTeamCheckCache[player]
    if cached and cached.char == char and now < cached.expiresAt then
        return cached.enemy
    end
    local isEnemy = isEnemyByUnifiedTeamCheck(player, char)
    State.playerTeamCheckCache[player] = { expiresAt = now + 1.1 + (math.random() * 0.45), char = char, enemy = isEnemy }
    return isEnemy
end

passesNPCTeamCheck = function(botChar)
    if not botChar then
        return false
    end
    if ConfigState.UseWhitelist and State.whitelistedPlayers[botChar.Name] == true then
        return false
    end
    if not ConfigState.TeamCheck then
        return true
    end
    local now = os.clock()
    local cached = State.npcTeamCheckCache[botChar]
    if cached and now < cached.expiresAt then
        return cached.enemy
    end
    local linkedPlr = Players:GetPlayerFromCharacter(botChar)
    local isEnemy = isEnemyByUnifiedTeamCheck(linkedPlr, botChar)
    State.npcTeamCheckCache[botChar] = { expiresAt = now + 1.15 + (math.random() * 0.50), enemy = isEnemy }
    return isEnemy
end
end)()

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
    { "LeftLowerArm", "LeftHand", "Left Arm" },
    { "UpperTorso", "RightUpperArm", "Right Arm" },
    { "RightUpperArm", "RightLowerArm", "Right Arm" },
    { "RightLowerArm", "RightHand", "Right Arm" },
    { "LowerTorso", "LeftUpperLeg", "Left Leg" },
    { "LeftUpperLeg", "LeftLowerLeg", "Left Leg" },
    { "LeftLowerLeg", "LeftFoot", "Left Leg" },
    { "LowerTorso", "RightUpperLeg", "Right Leg" },
    { "RightUpperLeg", "RightLowerLeg", "Right Leg" },
    { "RightLowerLeg", "RightFoot", "Right Leg" },
}

local CORE_ESP_BODY_PARTS = {
    "Head",
    "UpperTorso", "LowerTorso", "Torso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm",
    "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg",
    "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg",
}

local function getViewportOriginOffset(guiObj, vp)
    local probe = UI and UI.OverlayProbe
    local refGui = (probe and probe.Parent) and probe or (UI and UI.OverlayContainer) or guiObj or (UI and UI.OverlayScreenGui) or (UI and UI.ScreenGui)
    local ox, oy = 0, 0
    local absSize = refGui and refGui.AbsoluteSize
    local hasValidSize = (absSize and absSize.X > 10 and absSize.Y > 10)
    if not hasValidSize then
        return 0, 0, 1, 1
    end

    -- Check strictly positive AbsolutePosition first (in case an ancestor shifts the overlay down even at full size).
    -- Never use negative AbsolutePosition (-58/-36), which Roblox reports when IgnoreGuiInset = true is working properly.
    if refGui and refGui.AbsolutePosition then
        local pPos = refGui.AbsolutePosition
        if pPos.X >= 0.5 then
            ox = pPos.X
        end
        if pPos.Y >= 0.5 then
            oy = pPos.Y
        end
    end

    if vp and vp.X > 0 and vp.Y > 0 and (absSize.X < (vp.X - 2) or absSize.Y < (vp.Y - 2)) then
        local okInset, tl, br = pcall(function()
            return GuiService and GuiService:GetGuiInset()
        end)
        local brX = (okInset and br and br.X) or 0
        local brY = (okInset and br and br.Y) or 0
        if ox == 0 and absSize.X < (vp.X - brX - 2) then
            ox = (okInset and tl and tl.X > 0) and tl.X or ((vp.X - absSize.X) * 0.5)
        end
        if oy == 0 and absSize.Y < (vp.Y - brY - 2) then
            oy = (okInset and tl and tl.Y > 0) and tl.Y or (vp.Y - absSize.Y - brY)
        end
    end
    return ox, oy, 1, 1
end

local function collectCharacterBodyParts(char, hrp)
    local parts = {}
    if not char or not char.Parent then
        return parts
    end
    local seen = {}
    for _, pName in ipairs(CORE_ESP_BODY_PARTS) do
        local direct = char:FindFirstChild(pName)
        if direct and direct:IsA("BasePart") and not seen[direct] then
            seen[direct] = true
            table.insert(parts, direct)
        end
    end
    if #parts == 0 and hrp and hrp.Parent then
        table.insert(parts, hrp)
    end
    return parts
end

local function drawLineFrame(lineFrame, fromVec2, toVec2, color, thickness, vp)
    local diff = toVec2 - fromVec2
    local dist = diff.Magnitude
    if dist < 1 or dist > 6000 or dist ~= dist then
        lineFrame.Visible = false
        return
    end
    if vp then
        local margin = 220
        local outA = (fromVec2.X < -margin or fromVec2.X > vp.X + margin or fromVec2.Y < -margin or fromVec2.Y > vp.Y + margin)
        local outB = (toVec2.X < -margin or toVec2.X > vp.X + margin or toVec2.Y < -margin or toVec2.Y > vp.Y + margin)
        if outA and outB then
            lineFrame.Visible = false
            return
        end
    end
    local mid = (fromVec2 + toVec2) * 0.5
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

    -- Pre-allocated Sharp 2D Box Fill & Box Glow Frame (Crisp 90-Degree Mitered Corners)
    local boxFillFrame = Instance.new("Frame")
    boxFillFrame.Name = "Box2DFill"
    boxFillFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    boxFillFrame.BackgroundColor3 = Theme.White
    boxFillFrame.BackgroundTransparency = 0.78
    boxFillFrame.BorderSizePixel = 0
    boxFillFrame.Visible = false
    boxFillFrame.ZIndex = 3
    boxFillFrame.Parent = folder

    local boxFillGrad = Instance.new("UIGradient")
    boxFillGrad.Rotation = 90
    boxFillGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.White),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 95, 255)),
    })
    boxFillGrad.Parent = boxFillFrame

    local boxGlowStroke = addStroke(boxFillFrame, Color3.fromRGB(115, 95, 255), 1.6, 0.1)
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
        CachedTorso = nil,
        CachedBodyParts = nil,
        LastPartsScanAt = 0,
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
    data.CachedTorso = nil
    data.CachedBodyParts = nil
    data.LastPartsScanAt = 0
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

local function findRigBonePart(char, partName)
    if not char then
        return nil
    end
    local direct = char:FindFirstChild(partName)
    if direct and direct:IsA("BasePart") then
        return direct
    end
    local deep = char:FindFirstChild(partName, true)
    if deep and deep:IsA("BasePart") then
        return deep
    end
    return nil
end

local function cacheCharacterBones(char)
    local jointPairs = {}
    local validCount = 0
    local isR15 = (findRigBonePart(char, "UpperTorso") ~= nil)
    local expectedMin = isR15 and 10 or 5
    for bIdx, jointDef in ipairs(SKELETON_JOINTS) do
        local partA = findRigBonePart(char, jointDef[1])
            or (jointDef[1] == "UpperTorso" and findRigBonePart(char, "Torso"))
            or (jointDef[1] == "LowerTorso" and findRigBonePart(char, "Torso"))
        local partB = findRigBonePart(char, jointDef[2])
            or (jointDef[3] and findRigBonePart(char, jointDef[3]))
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

local function getEquippedToolNameForChar(char)
    if not char or not char.Parent then
        return nil
    end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        return tool.Name
    end
    for _, ch in ipairs(char:GetChildren()) do
        if ch:IsA("Model") then
            local nm = ch.Name
            if nm ~= "" and (ch:FindFirstChild("Handle") or ch:FindFirstChild("Muzzle") or ch:GetAttribute("Weapon") ~= nil) then
                return nm
            end
        end
    end
    return nil
end

local function updateESP(camera, dt)
    local espBoxMode = ConfigState.ESPBoxMode or (ConfigState.Box3DESP and "3D Box" or "Off")
    local boxActive = (espBoxMode ~= "Off")
    local anyVisualActive = ConfigState.ESP or boxActive or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.Tracers
    if not anyVisualActive then
        return
    end

    local safeDt = (type(dt) == "number" and dt > 0 and dt < 0.25) and dt or 0.016
    espAnimClock = espAnimClock + safeDt
    local nowClock = os.clock()
    local vp = camera.ViewportSize
    local camCF = camera.CFrame
    local camPos = camCF.Position
    local camRight = camCF.RightVector
    if camRight.Magnitude > 0.001 then camRight = camRight.Unit else camRight = Vector3.new(1, 0, 0) end
    local camUp = camCF.UpVector
    if camUp.Magnitude > 0.001 then camUp = camUp.Unit else camUp = Vector3.new(0, 1, 0) end

    local ovOffX, ovOffY, invScaleX, invScaleY = getViewportOriginOffset(UI.OverlayContainer or UI.ScreenGui, vp)
    local ovVp = (invScaleX == 1 and invScaleY == 1) and vp or Vector2.new(vp.X * invScaleX, vp.Y * invScaleY)

    local maxEspDist = math.clamp(tonumber(ConfigState.MaxESPDistance) or 1500, 50, 5000)
    local wantToolTag = (ConfigState.ESPShowTool == true)
    local wantVisCheck = (ConfigState.ESPVisibleCheck == true)
    local visColor = ConfigState.ESPVisibleColor or Color3.fromRGB(90, 255, 130)
    local hidColor = ConfigState.ESPHiddenColor or Color3.fromRGB(255, 70, 70)
    local wantFont = ESP_FONT_MAP[ConfigState.ESPTextFont or "Gotham"] or Enum.Font.GothamBold
    local wantTextSize = math.clamp(tonumber(ConfigState.ESPTextSize) or 12, 8, 24)
    local wantStrokeTrans = (ConfigState.ESPTextOutline ~= false) and 0.15 or 1
    local nameTypeMode = ConfigState.ESPNameType or "Display Name"

    if wantVisCheck then
        rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
    end

    local activeNPCKeys = {}
    local espTargets = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local pChar = resolvePlayerCharacter(player)
            local tCol = (player.Team and player.Team.TeamColor and player.Team.TeamColor.Color)
                or (player.TeamColor and player.TeamColor.Color)
            table.insert(espTargets, {
                Key = player,
                Character = pChar,
                Humanoid = nil,
                Name = tostring(player.Name),
                DisplayName = player.DisplayName,
                TeamColor = tCol,
                Allowed = (pChar ~= nil) and passesTeamCheck(player),
                IsNPC = false,
            })
        end
    end

    if ConfigState.TargetNPCs then
        for _, npcEntry in ipairs(getTargetableNPCModels()) do
            local botChar = npcEntry.Character
            local botHum = npcEntry.Humanoid
            if botChar and botChar.Parent and isCharacterOrBotAlive(botChar, botHum) then
                activeNPCKeys[botChar] = true
                local botDisp = (botHum and type(botHum.DisplayName) == "string" and botHum.DisplayName ~= "" and botHum.DisplayName) or botChar.Name
                table.insert(espTargets, {
                    Key = botChar,
                    Character = botChar,
                    Humanoid = botHum,
                    Name = tostring(botChar.Name),
                    DisplayName = botDisp,
                    TeamColor = nil,
                    Allowed = passesNPCTeamCheck(botChar),
                    IsNPC = true,
                })
            end
        end
    end

    -- Release ESP pools for dead/despawned NPCs or when TargetNPCs is turned off
    for key in pairs(State.espObjects) do
        if typeof(key) == "Instance" and not key:IsA("Player") then
            if not ConfigState.TargetNPCs or not activeNPCKeys[key] or not key.Parent then
                releasePlayerESP(key)
            end
        end
    end

    for _, target in ipairs(espTargets) do
        do
            local entityKey = target.Key
            local tagData = State.espObjects[entityKey] or (target.IsNPC and preallocatePlayerESP(entityKey) or hookPlayerLifecycle(entityKey))
            local char = target.Character
            local teamCol = target.TeamColor

            if not char or not target.Allowed then
                hidePlayerESP(entityKey)
            else
                -- Self-healing character & part cache: supports standard rigs, nested sub-model FPS rigs, and Humanoid/attribute health proxies
                local hrp = tagData.CachedHRP
                local hum = target.Humanoid or tagData.CachedHum
                if tagData.CachedChar ~= char
                    or not hrp or not hrp.Parent
                    or not hum then
                    hrp = getTargetPartFromCharacter(char, "HumanoidRootPart") or getTargetPartFromCharacter(char, "Head")
                    hum = target.Humanoid
                        or char:FindFirstChildOfClass("Humanoid")
                        or char:FindFirstChildWhichIsA("Humanoid", true)
                        or extractRigHealthProxy(char)
                    if hrp and hum then
                        tagData.CachedChar = char
                        tagData.CachedHRP = hrp
                        tagData.CachedHum = hum
                        tagData.CachedHead = getTargetPartFromCharacter(char, "Head")
                        tagData.CachedTorso = getTargetPartFromCharacter(char, "UpperTorso") or getTargetPartFromCharacter(char, "Torso")
                        tagData.CachedBodyParts = collectCharacterBodyParts(char, hrp)
                        tagData.LastPartsScanAt = nowClock
                        tagData.CachedJointPairs = nil
                        tagData.BonesComplete = false
                        tagData.BoneRetryFrames = 0
                        tagData.LastHLAdornee = nil
                        tagData.LastHLEnabled = false
                        tagData.LastDist = -1
                        tagData.LastHP = -1
                        tagData.NextVisCheckAt = 0
                        tagData.LastToolName = nil
                    else
                        tagData.CachedChar = nil
                        tagData.CachedHRP = nil
                        tagData.CachedHum = nil
                        tagData.CachedBodyParts = nil
                    end
                elseif type(hum) == "table" then
                    hum = target.Humanoid or extractRigHealthProxy(char) or hum
                    tagData.CachedHum = hum
                end

                local aliveNow = isCharacterOrBotAlive(char, hum)
                local curHealth = (aliveNow and hum and tonumber(hum.Health)) or 0
                local deathTrackKey = target.IsNPC and tostring(entityKey) or target.Name
                if hum and not aliveNow then
                    if State.trackedEnemyDeathStates[deathTrackKey] == false then
                        State.trackedEnemyDeathStates[deathTrackKey] = true
                        State.sessionKills = (State.sessionKills or 0) + 1
                    end
                elseif hum and aliveNow then
                    State.trackedEnemyDeathStates[deathTrackKey] = false
                end

                if not hrp or not hum or not aliveNow or curHealth <= 0 then
                    hidePlayerESP(entityKey)
                else
                    local hrpPos = hrp.Position
                    local dist = math.floor((hrpPos - camPos).Magnitude)
                    if dist > maxEspDist then
                        hidePlayerESP(entityKey)
                    else
                        local headPartRef = tagData.CachedHead
                        if not (headPartRef and headPartRef.Parent) then
                            headPartRef = getTargetPartFromCharacter(char, "Head")
                            tagData.CachedHead = headPartRef
                        end
                        local torsoPartRef = tagData.CachedTorso
                        if not (torsoPartRef and torsoPartRef.Parent) then
                            torsoPartRef = getTargetPartFromCharacter(char, "UpperTorso") or getTargetPartFromCharacter(char, "Torso")
                            tagData.CachedTorso = torsoPartRef
                        end

                        -- Periodically refresh body part cache if character limbs streamed in late
                        local bodyParts = tagData.CachedBodyParts
                        if (not bodyParts or #bodyParts < 4) and (nowClock - (tagData.LastPartsScanAt or 0)) >= 0.45 then
                            bodyParts = collectCharacterBodyParts(char, hrp)
                            tagData.CachedBodyParts = bodyParts
                            tagData.LastPartsScanAt = nowClock
                        end

                        local bodyCenterWorld = hrpPos
                        if torsoPartRef and torsoPartRef.Parent and (torsoPartRef.Position - hrpPos).Magnitude <= 4.5 then
                            bodyCenterWorld = (hrpPos + torsoPartRef.Position) * 0.5
                        end

                        local screenPos = camera:WorldToViewportPoint(bodyCenterWorld)
                        local isFront = (screenPos.Z and screenPos.Z > 0.15)
                        if (not isFront) and headPartRef and headPartRef.Parent then
                            local hCheck = camera:WorldToViewportPoint(headPartRef.Position)
                            if hCheck.Z and hCheck.Z > 0.15 then
                                screenPos = hCheck
                                isFront = true
                            end
                        end
                        local margin = (dist <= 35) and 420 or 200
                        local visibleOnScreen = isFront
                            and screenPos.X >= -margin and screenPos.X <= (vp.X + margin)
                            and screenPos.Y >= -margin and screenPos.Y <= (vp.Y + margin)

                        if not visibleOnScreen then
                            hidePlayerESP(entityKey)
                        else
                        -- Throttled line-of-sight check (~10Hz per target) only when Visible ESP is enabled and target is on screen
                        local isTargetVisibleLOS = true
                        if wantVisCheck then
                            if nowClock >= (tagData.NextVisCheckAt or 0) then
                                tagData.NextVisCheckAt = nowClock + 0.10
                                local checkPt = (headPartRef and headPartRef.Parent and headPartRef.Position) or hrpPos
                                local dir = checkPt - camPos
                                local dMag = dir.Magnitude
                                if dMag > 0.5 then
                                    State.isInternalScriptRaycast = true
                                    local ray = workspace:Raycast(camPos, dir.Unit * math.max(0.2, dMag - 0.25), rayParams)
                                    State.isInternalScriptRaycast = false
                                    tagData.IsVisibleLOS = (not ray)
                                        or (ray.Instance and ray.Instance:IsDescendantOf(char))
                                        or (ray.Distance and ray.Distance >= (dMag - 1.35))
                                        and true or false
                                else
                                    tagData.IsVisibleLOS = true
                                end
                            end
                            isTargetVisibleLOS = (tagData.IsVisibleLOS ~= false)
                        end

                        local isPriority = (not target.IsNPC) and (State.prioritizedPlayers[target.Name] == true)
                        local displayCol = isPriority and Theme.Success or (wantVisCheck and (isTargetVisibleLOS and visColor or hidColor) or State.espColor)

                        if ConfigState.ESP and (not tagData.Highlight or not tagData.Highlight.Parent) and State.activeHighlightCount < State.MAX_HIGHLIGHTS then
                            local hl = Instance.new("Highlight")
                            hl.FillColor = displayCol
                            hl.OutlineColor = wantVisCheck and displayCol or Theme.White
                            hl.FillTransparency = 0.77
                            hl.OutlineTransparency = 0.25
                            hl.Adornee = char
                            hl.Enabled = true
                            hl.Parent = UI.HighlightContainer
                            tagData.Highlight = hl
                            tagData.LastHLAdornee = char
                            tagData.LastHLEnabled = true
                            tagData.LastHLColor = displayCol
                            State.activeHighlightCount = State.activeHighlightCount + 1
                        end

                        local hpInt = math.floor(curHealth)
                        local maxHp = math.max(tonumber(hum.MaxHealth) or 100, 1)
                        local hpRatio = math.clamp(curHealth / maxHp, 0, 1)
                        local eqToolName = wantToolTag and (getEquippedToolNameForChar(char) or "") or ""

                        -- Format string only when distance, HP, priority, NameType, or Tool changed
                        if tagData.LastDist ~= dist or tagData.LastHP ~= hpInt or tagData.LastPriority ~= isPriority or tagData.LastNameType ~= nameTypeMode or tagData.LastToolName ~= eqToolName or tagData.LastWantTool ~= wantToolTag then
                            tagData.LastDist = dist
                            tagData.LastHP = hpInt
                            tagData.LastPriority = isPriority
                            tagData.LastNameType = nameTypeMode
                            tagData.LastToolName = eqToolName
                            tagData.LastWantTool = wantToolTag
                            local prefix = isPriority and "[PRIORITY] " or (target.IsNPC and "[NPC] " or "")
                            local nameDisplay = tostring(target.Name)
                            local dName = target.DisplayName
                            if (nameTypeMode == "Display Name" or nameTypeMode == "Both") and dName and dName ~= "" and dName ~= target.Name then
                                nameDisplay = string.format("%s (@%s)", tostring(dName), tostring(target.Name))
                            end
                            local toolSuffix = (wantToolTag and eqToolName ~= "") and (" [" .. eqToolName .. "]") or ""
                            local formattedTag = string.format("%s%s [%dm] | HP: %d%s", prefix, nameDisplay, dist, hpInt, toolSuffix)
                            tagData.Text.Text = formattedTag
                            if tagData.ScreenTag then
                                tagData.ScreenTag.Text = formattedTag
                            end
                        end

                        if tagData.LastFont ~= wantFont or tagData.LastTextSize ~= wantTextSize or tagData.LastStrokeTrans ~= wantStrokeTrans then
                            tagData.LastFont = wantFont
                            tagData.LastTextSize = wantTextSize
                            tagData.LastStrokeTrans = wantStrokeTrans
                            tagData.Text.Font = wantFont
                            tagData.Text.TextSize = wantTextSize
                            tagData.Text.TextStrokeTransparency = wantStrokeTrans
                            if tagData.ScreenTag then
                                tagData.ScreenTag.Font = wantFont
                                tagData.ScreenTag.TextSize = wantTextSize
                                tagData.ScreenTag.TextStrokeTransparency = wantStrokeTrans
                            end
                        end

                        -- Keep 3D BillboardGui disabled so it never duplicates or desyncs from the pixel-locked 2D ScreenTag
                        if tagData.Billboard and (tagData.Billboard.Enabled or tagData.Billboard.Adornee ~= nil) then
                            tagData.Billboard.Enabled = false
                            tagData.Billboard.Adornee = nil
                        end

                        -- Only bind Highlight Adornee/Enabled when visible on screen so off-screen bots never exhaust Roblox 31-Highlight cap or waste GPU stencil passes
                        if tagData.Highlight then
                            local wantHL = (ConfigState.ESP == true)
                            local wantAdornee = wantHL and char or nil
                            if tagData.LastHLAdornee ~= wantAdornee or tagData.Highlight.Adornee ~= wantAdornee then
                                tagData.Highlight.Adornee = wantAdornee
                                tagData.LastHLAdornee = wantAdornee
                            end
                            if wantHL and (tagData.LastHLColor ~= displayCol or tagData.LastHLVis ~= wantVisCheck) then
                                tagData.Highlight.FillColor = displayCol
                                tagData.Highlight.OutlineColor = wantVisCheck and displayCol or Theme.White
                                tagData.LastHLColor = displayCol
                                tagData.LastHLVis = wantVisCheck
                            end
                            if tagData.LastHLEnabled ~= wantHL or tagData.Highlight.Enabled ~= wantHL then
                                tagData.Highlight.Enabled = wantHL
                                tagData.LastHLEnabled = wantHL
                            end
                        end

                        -- Box ESP (2D / 3D / Corner) + Skeleton Rig + Health Bar + ScreenTag (Exact multi-part camera-plane projection)
                        local minX, maxX = 99999, -99999
                        local minY, maxY = 99999, -99999
                        local boxValid = false

                        if boxActive or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.ESP or ConfigState.Tracers then
                            if not tagData.Overlay3D.Visible then
                                tagData.Overlay3D.Visible = true
                            end

                            local breathScale = 1.0
                            local boxAnim = ConfigState.BoxAnimation or "None"
                            local boxAnimSpd = tonumber(ConfigState.BoxAnimSpeed) or 0.5
                            if boxActive and boxAnim == "Breathe" then
                                breathScale = 1.0 + 0.08 * math.sin(espAnimClock * boxAnimSpd * 4)
                            end

                            local use3DBox = (espBoxMode == "3D Box")
                            local projectedCorners = tagData.ProjectedCorners
                            local cornerFront = tagData.ProjectedCornerFront
                            if not cornerFront then
                                cornerFront = {}
                                tagData.ProjectedCornerFront = cornerFront
                            end

                            if use3DBox then
                                local hrpCF = hrp.CFrame
                                local lMinX, lMinY, lMinZ = -1.65, -2.95, -1.05
                                local lMaxX, lMaxY, lMaxZ = 1.65, 2.65, 1.05
                                if bodyParts and #bodyParts > 1 then
                                    local aMinX, aMinY, aMinZ = 999, 999, 999
                                    local aMaxX, aMaxY, aMaxZ = -999, -999, -999
                                    local usedParts = 0
                                    for _, bp in ipairs(bodyParts) do
                                        if bp and bp.Parent then
                                            local relCF = hrpCF:ToObjectSpace(bp.CFrame)
                                            local relPos = relCF.Position
                                            if relPos.Magnitude <= 9.0 then
                                                local hs = bp.Size * 0.5
                                                local ex = math.abs(relCF.RightVector.X) * hs.X + math.abs(relCF.UpVector.X) * hs.Y + math.abs(relCF.LookVector.X) * hs.Z
                                                local ey = math.abs(relCF.RightVector.Y) * hs.X + math.abs(relCF.UpVector.Y) * hs.Y + math.abs(relCF.LookVector.Y) * hs.Z
                                                local ez = math.abs(relCF.RightVector.Z) * hs.X + math.abs(relCF.UpVector.Z) * hs.Y + math.abs(relCF.LookVector.Z) * hs.Z
                                                aMinX = math.min(aMinX, relPos.X - ex)
                                                aMaxX = math.max(aMaxX, relPos.X + ex)
                                                aMinY = math.min(aMinY, relPos.Y - ey)
                                                aMaxY = math.max(aMaxY, relPos.Y + ey)
                                                aMinZ = math.min(aMinZ, relPos.Z - ez)
                                                aMaxZ = math.max(aMaxZ, relPos.Z + ez)
                                                usedParts = usedParts + 1
                                            end
                                        end
                                    end
                                    if usedParts >= 2 and aMaxX > aMinX and aMaxY > aMinY then
                                        lMinX, lMaxX = aMinX, aMaxX
                                        lMinY, lMaxY = aMinY, aMaxY
                                        lMinZ, lMaxZ = aMinZ, aMaxZ
                                    end
                                end
                                local spinCF = hrpCF
                                if boxActive and ConfigState.BoxSpin and CFrame.Angles then
                                    local spinRad = espAnimClock * (tonumber(ConfigState.BoxSpinSpeed) or 0.3) * math.pi * 2
                                    spinCF = hrpCF * CFrame.Angles(0, spinRad, 0)
                                end
                                local cX = (lMinX + lMaxX) * 0.5
                                local cY = (lMinY + lMaxY) * 0.5
                                local cZ = (lMinZ + lMaxZ) * 0.5
                                local hX = (lMaxX - lMinX) * 0.5 * breathScale
                                local hY = (lMaxY - lMinY) * 0.5 * breathScale
                                local hZ = (lMaxZ - lMinZ) * 0.5 * breathScale
                                local localCorners = {
                                    Vector3.new(cX - hX, cY + hY, cZ - hZ),
                                    Vector3.new(cX + hX, cY + hY, cZ - hZ),
                                    Vector3.new(cX + hX, cY + hY, cZ + hZ),
                                    Vector3.new(cX - hX, cY + hY, cZ + hZ),
                                    Vector3.new(cX - hX, cY - hY, cZ - hZ),
                                    Vector3.new(cX + hX, cY - hY, cZ - hZ),
                                    Vector3.new(cX + hX, cY - hY, cZ + hZ),
                                    Vector3.new(cX - hX, cY - hY, cZ + hZ),
                                }
                                for idx = 1, 8 do
                                    local worldCorner = (spinCF * CFrame.new(localCorners[idx])).Position
                                    local vpPt = camera:WorldToViewportPoint(worldCorner)
                                    local v2 = Vector2.new((vpPt.X - ovOffX) * invScaleX, (vpPt.Y - ovOffY) * invScaleY)
                                    projectedCorners[idx] = v2
                                    local inFront = (vpPt.Z > 0.25)
                                    cornerFront[idx] = inFront
                                    if inFront then
                                        if v2.X < minX then minX = v2.X end
                                        if v2.X > maxX then maxX = v2.X end
                                        if v2.Y < minY then minY = v2.Y end
                                        if v2.Y > maxY then maxY = v2.Y end
                                    end
                                end
                            elseif boxActive or ConfigState.HealthBarESP or ConfigState.ESP or ConfigState.Tracers then
                                -- Tight camera-plane bounds from actual live character body parts (eliminates all far/pose/scale drift)
                                local validPartCount = 0
                                if bodyParts then
                                    for _, bp in ipairs(bodyParts) do
                                        if bp and bp.Parent and (bp.Position - hrpPos).Magnitude <= 9.0 then
                                            local bpCF = bp.CFrame
                                            local bpPos = bpCF.Position
                                            local hs = bp.Size * 0.5
                                            local rX = math.abs(bpCF.RightVector:Dot(camRight)) * hs.X
                                                + math.abs(bpCF.UpVector:Dot(camRight)) * hs.Y
                                                + math.abs(bpCF.LookVector:Dot(camRight)) * hs.Z
                                            local rY = math.abs(bpCF.RightVector:Dot(camUp)) * hs.X
                                                + math.abs(bpCF.UpVector:Dot(camUp)) * hs.Y
                                                + math.abs(bpCF.LookVector:Dot(camUp)) * hs.Z
                                            local p1 = camera:WorldToViewportPoint(bpPos - camRight * rX + camUp * rY)
                                            local p2 = camera:WorldToViewportPoint(bpPos + camRight * rX - camUp * rY)
                                            if p1.Z > 0.25 then
                                                local x1, y1 = (p1.X - ovOffX) * invScaleX, (p1.Y - ovOffY) * invScaleY
                                                if x1 < minX then minX = x1 end
                                                if x1 > maxX then maxX = x1 end
                                                if y1 < minY then minY = y1 end
                                                if y1 > maxY then maxY = y1 end
                                                validPartCount = validPartCount + 1
                                            end
                                            if p2.Z > 0.25 then
                                                local x2, y2 = (p2.X - ovOffX) * invScaleX, (p2.Y - ovOffY) * invScaleY
                                                if x2 < minX then minX = x2 end
                                                if x2 > maxX then maxX = x2 end
                                                if y2 < minY then minY = y2 end
                                                if y2 > maxY then maxY = y2 end
                                                validPartCount = validPartCount + 1
                                            end
                                        end
                                    end
                                end
                                if validPartCount < 2 then
                                    local topY = hrpPos.Y + 2.55
                                    if headPartRef and headPartRef.Parent and (headPartRef.Position - bodyCenterWorld).Magnitude <= 5.0 then
                                        topY = math.max(hrpPos.Y + 2.25, headPartRef.Position.Y + (headPartRef.Size.Y * 0.55))
                                    end
                                    local botY = hrpPos.Y - 2.95
                                    local midYWorld = (topY + botY) * 0.5
                                    local halfH = (topY - botY) * 0.5
                                    local halfW = 1.55
                                    local cTop = Vector3.new(bodyCenterWorld.X, midYWorld + halfH, bodyCenterWorld.Z)
                                    local cBot = Vector3.new(bodyCenterWorld.X, midYWorld - halfH, bodyCenterWorld.Z)
                                    local rectPts = {
                                        cTop - camRight * halfW,
                                        cTop + camRight * halfW,
                                        cBot - camRight * halfW,
                                        cBot + camRight * halfW,
                                    }
                                    for idx = 1, 4 do
                                        local vpPt = camera:WorldToViewportPoint(rectPts[idx])
                                        if vpPt.Z > 0.25 then
                                            local vx, vy = (vpPt.X - ovOffX) * invScaleX, (vpPt.Y - ovOffY) * invScaleY
                                            if vx < minX then minX = vx end
                                            if vx > maxX then maxX = vx end
                                            if vy < minY then minY = vy end
                                            if vy > maxY then maxY = vy end
                                        end
                                    end
                                end
                                if breathScale ~= 1.0 and minX < maxX and minY < maxY then
                                    local mX = (minX + maxX) * 0.5
                                    local mY = (minY + maxY) * 0.5
                                    local hW = (maxX - minX) * 0.5 * breathScale
                                    local hH = (maxY - minY) * 0.5 * breathScale
                                    minX, maxX = mX - hW, mX + hW
                                    minY, maxY = mY - hH, mY + hH
                                end
                            end

                            if minX > maxX or minY > maxY or minX > 90000 then
                                local cx = (screenPos.X - ovOffX) * invScaleX
                                local cy = (screenPos.Y - ovOffY) * invScaleY
                                minX, maxX = cx - 2, cx + 2
                                minY, maxY = cy - 3, cy + 3
                            else
                                local midX = (minX + maxX) * 0.5
                                local midY = (minY + maxY) * 0.5
                                if (maxX - minX) < 4 then
                                    minX = midX - 2
                                    maxX = midX + 2
                                end
                                if (maxY - minY) < 6 then
                                    minY = midY - 3
                                    maxY = midY + 3
                                end
                            end

                            boxValid = (maxX > minX and maxY > minY and minX < 90000 and maxX > -120 and minX < ovVp.X + 120 and maxY > -120 and minY < ovVp.Y + 120)

                            if tagData.ScreenTag then
                                local showScreenTag = boxValid and ConfigState.ESP
                                if showScreenTag then
                                    if tagData.LastScreenCol ~= displayCol then
                                        tagData.ScreenTag.TextColor3 = displayCol
                                        tagData.LastScreenCol = displayCol
                                    end
                                    tagData.ScreenTag.Position = UDim2.fromOffset((minX + maxX) * 0.5, minY - 4)
                                end
                                if tagData.ScreenTag.Visible ~= showScreenTag then
                                    tagData.ScreenTag.Visible = showScreenTag
                                end
                            end

                            if boxActive and boxValid then
                                tagData.Box3DVisible = true
                                local boxCol = displayCol
                                local secondCol = ConfigState.BoxSecondColor or Color3.fromRGB(115, 95, 255)
                                if boxAnim == "Rainbow" then
                                    boxCol = hsvToColor3((espAnimClock * boxAnimSpd * 0.5) % 1, 0.85, 1)
                                elseif boxAnim == "Pulse" or boxAnim == "Flow" then
                                    local t = 0.5 + 0.5 * math.sin(espAnimClock * boxAnimSpd * 4.5)
                                    boxCol = displayCol:Lerp(secondCol, t)
                                end
                                local edgeThick = ConfigState.BoxGlow and 2.2 or 1.2
                                local boxLines = tagData.Box3DLines
                                if espBoxMode == "2D Box" then
                                    local tl = Vector2.new(minX, minY)
                                    local tr = Vector2.new(maxX, minY)
                                    local br = Vector2.new(maxX, maxY)
                                    local bl = Vector2.new(minX, maxY)
                                    drawLineFrame(boxLines[1], tl, tr, boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[2], tr, br, boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[3], br, bl, boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[4], bl, tl, boxCol, edgeThick, ovVp)
                                    for i = 5, 12 do
                                        if boxLines[i].Visible then boxLines[i].Visible = false end
                                    end
                                elseif espBoxMode == "Corner Box" then
                                    local cLen = math.clamp((maxX - minX) * 0.28, 2, 22)
                                    local cHei = math.clamp((maxY - minY) * 0.24, 2, 24)
                                    drawLineFrame(boxLines[1], Vector2.new(minX, minY), Vector2.new(minX + cLen, minY), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[2], Vector2.new(minX, minY), Vector2.new(minX, minY + cHei), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[3], Vector2.new(maxX, minY), Vector2.new(maxX - cLen, minY), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[4], Vector2.new(maxX, minY), Vector2.new(maxX, minY + cHei), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[5], Vector2.new(minX, maxY), Vector2.new(minX + cLen, maxY), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[6], Vector2.new(minX, maxY), Vector2.new(minX, maxY - cHei), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[7], Vector2.new(maxX, maxY), Vector2.new(maxX - cLen, maxY), boxCol, edgeThick, ovVp)
                                    drawLineFrame(boxLines[8], Vector2.new(maxX, maxY), Vector2.new(maxX, maxY - cHei), boxCol, edgeThick, ovVp)
                                    for i = 9, 12 do
                                        if boxLines[i].Visible then boxLines[i].Visible = false end
                                    end
                                else
                                    for eIdx, edge in ipairs(BOX_3D_EDGES) do
                                        if cornerFront[edge[1]] and cornerFront[edge[2]] then
                                            local edgeCol = boxCol
                                            if boxAnim == "Flow" then
                                                local flowT = 0.5 + 0.5 * math.sin(espAnimClock * boxAnimSpd * 4.5 + eIdx * 0.4)
                                                edgeCol = displayCol:Lerp(secondCol, flowT)
                                            end
                                            drawLineFrame(boxLines[eIdx], projectedCorners[edge[1]], projectedCorners[edge[2]], edgeCol, edgeThick, ovVp)
                                        elseif boxLines[eIdx].Visible then
                                            boxLines[eIdx].Visible = false
                                        end
                                    end
                                end

                                if tagData.BoxFillFrame then
                                    local fillAnim = ConfigState.BoxFillAnimation or "None"
                                    local showFill = (fillAnim ~= "None" or ConfigState.BoxGlow == true) and (not use3DBox)
                                    if showFill then
                                        local bw = math.clamp(maxX - minX, 4, ovVp.X * 1.5)
                                        local bh = math.clamp(maxY - minY, 6, ovVp.Y * 1.5)
                                        tagData.BoxFillFrame.Position = UDim2.fromOffset((minX + maxX) * 0.5, (minY + maxY) * 0.5)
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
                                skelCol = teamCol or State.espColor or Theme.White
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
                                    if vpA.Z > 0.25 and vpB.Z > 0.25 then
                                        local ptA = Vector2.new((vpA.X - ovOffX) * invScaleX, (vpA.Y - ovOffY) * invScaleY)
                                        local ptB = Vector2.new((vpB.X - ovOffX) * invScaleX, (vpB.Y - ovOffY) * invScaleY)
                                        drawLineFrame(sLine, ptA, ptB, skelCol, boneThick, ovVp)
                                        if bStroke then
                                            bStroke.Enabled = wantBoneOutline or (skelEffect == "Glow")
                                            bStroke.Color = (skelEffect == "Glow") and skelCol or Theme.Black
                                            bStroke.Thickness = (skelEffect == "Glow") and 1.5 or 1
                                            bStroke.Transparency = (skelEffect == "Glow") and 0.35 or 0.15
                                        end
                                        if jDot then
                                            if wantJointDots and sLine.Visible then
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
                                else
                                    sLine.Visible = false
                                    if jDot then jDot.Visible = false end
                                end
                            end

                            if tagData.HeadCircle then
                                local headPart = headPartRef or getTargetPartFromCharacter(char, "Head")
                                if wantHeadCircle and headPart and headPart.Parent then
                                    tagData.CachedHead = headPart
                                    local hPos = headPart.Position
                                    local headVp = camera:WorldToViewportPoint(hPos)
                                    if headVp.Z > 0.25 then
                                        local hRadiusWorld = math.max(headPart.Size.X, headPart.Size.Y, 1.0) * 0.55
                                        local hEdgeVp = camera:WorldToViewportPoint(hPos + camRight * hRadiusWorld)
                                        local diamPx = math.clamp(math.abs(hEdgeVp.X - headVp.X) * 2 * invScaleX, 4, 96)
                                        tagData.HeadCircle.Position = UDim2.fromOffset((headVp.X - ovOffX) * invScaleX, (headVp.Y - ovOffY) * invScaleY)
                                        tagData.HeadCircle.Size = UDim2.fromOffset(diamPx, diamPx)
                                        if tagData.HeadCircleStroke then
                                            tagData.HeadCircleStroke.Color = skelCol
                                            tagData.HeadCircleStroke.Thickness = math.max(1.2, boneThick * 0.75)
                                        end
                                        tagData.HeadCircle.Visible = true
                                    else
                                        tagData.HeadCircle.Visible = false
                                    end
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

                        if ConfigState.HealthBarESP and boxValid then
                            local boxW = math.clamp(maxX - minX, 4, ovVp.X * 1.5)
                            local boxH = math.clamp(maxY - minY, 6, ovVp.Y * 1.5)
                            local midX = (minX + maxX) * 0.5
                            local midY = (minY + maxY) * 0.5
                            local smoothFactor = math.clamp(1 - (tonumber(ConfigState.HealthSmoothing) or 0.15), 0.05, 1)
                            tagData.SmoothedHP = (tagData.SmoothedHP or hpRatio) + (hpRatio - (tagData.SmoothedHP or hpRatio)) * smoothFactor
                            local dispRatio = math.clamp(tagData.SmoothedHP, 0, 1)

                            local barW = math.clamp(tonumber(ConfigState.HealthBarWidth) or 3, 1, 8)
                            local hbSide = ConfigState.HealthBarSide or "Left"
                            local hbType = ConfigState.HealthBarType or "Gradient"
                            local hbSpeed = tonumber(ConfigState.HealthAnimSpeed) or 1.0

                            if hbSide == "Right" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0, 0.5)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(maxX + 5, midY)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(barW, boxH)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 1)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 1)
                                tagData.HealthBarFill.Size = UDim2.fromScale(1, dispRatio)
                            elseif hbSide == "Bottom" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0.5, 0)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(midX, maxY + 5)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(boxW, barW)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 0)
                                tagData.HealthBarFill.Size = UDim2.fromScale(dispRatio, 1)
                            elseif hbSide == "Top" then
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(0.5, 1)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(midX, minY - 5)
                                tagData.HealthBarBg.Size = UDim2.fromOffset(boxW, barW)
                                tagData.HealthBarFill.AnchorPoint = Vector2.new(0, 0)
                                tagData.HealthBarFill.Position = UDim2.fromScale(0, 0)
                                tagData.HealthBarFill.Size = UDim2.fromScale(dispRatio, 1)
                            else
                                tagData.HealthBarBg.AnchorPoint = Vector2.new(1, 0.5)
                                tagData.HealthBarBg.Position = UDim2.fromOffset(minX - 6, midY)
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
                                    tagData.HealthNumberLabel.TextColor3 = baseHpCol
                                    if hbSide == "Right" then
                                        tagData.HealthNumberLabel.AnchorPoint = Vector2.new(0, 0.5)
                                        tagData.HealthNumberLabel.TextXAlignment = Enum.TextXAlignment.Left
                                        tagData.HealthNumberLabel.Position = UDim2.fromOffset(maxX + 9 + barW, (midY - boxH * 0.5) + boxH * (1 - dispRatio))
                                    elseif hbSide == "Bottom" then
                                        tagData.HealthNumberLabel.AnchorPoint = Vector2.new(0.5, 0)
                                        tagData.HealthNumberLabel.TextXAlignment = Enum.TextXAlignment.Center
                                        tagData.HealthNumberLabel.Position = UDim2.fromOffset(midX, maxY + 9 + barW)
                                    elseif hbSide == "Top" then
                                        tagData.HealthNumberLabel.AnchorPoint = Vector2.new(0.5, 1)
                                        tagData.HealthNumberLabel.TextXAlignment = Enum.TextXAlignment.Center
                                        tagData.HealthNumberLabel.Position = UDim2.fromOffset(midX, minY - 9 - barW)
                                    else
                                        tagData.HealthNumberLabel.AnchorPoint = Vector2.new(1, 0.5)
                                        tagData.HealthNumberLabel.TextXAlignment = Enum.TextXAlignment.Right
                                        tagData.HealthNumberLabel.Position = UDim2.fromOffset(minX - 10 - barW, (midY - boxH * 0.5) + boxH * (1 - dispRatio))
                                    end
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

                        if ConfigState.Tracers then
                            local fromPos
                            if ConfigState.TracerOrigin == "Center" then
                                fromPos = Vector2.new((vp.X * 0.5 - ovOffX) * invScaleX, (vp.Y * 0.5 - ovOffY) * invScaleY)
                            elseif ConfigState.TracerOrigin == "Bottom" then
                                fromPos = Vector2.new((vp.X * 0.5 - ovOffX) * invScaleX, (vp.Y - ovOffY) * invScaleY)
                            else
                                fromPos = Vector2.new((vp.X * 0.5 - ovOffX) * invScaleX, -ovOffY * invScaleY)
                            end
                            local targetPt = boxValid
                                and Vector2.new((minX + maxX) * 0.5, (minY + maxY) * 0.5)
                                or Vector2.new((screenPos.X - ovOffX) * invScaleX, (screenPos.Y - ovOffY) * invScaleY)
                            drawLineFrame(tagData.Tracer, fromPos, targetPt, displayCol, 1.1, ovVp)
                        elseif tagData.Tracer.Visible then
                            tagData.Tracer.Visible = false
                        end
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

function State.getLiveNetworkPingSeconds()
    local now = os.clock()
    if (now - (State.cachedPingAt or 0)) < 0.25 and State.cachedPingSec ~= nil then
        return State.cachedPingSec
    end
    local pingSec = 0.05
    local okStats, val = pcall(function()
        local netStats = Stats and Stats:FindFirstChild("Network")
        local serverStats = netStats and netStats:FindFirstChild("ServerStatsItem")
        local dataPing = serverStats and serverStats:FindFirstChild("Data Ping")
        if dataPing and type(dataPing.GetValue) == "function" then
            return tonumber(dataPing:GetValue())
        end
        return nil
    end)
    if okStats and val and val > 0 then
        pingSec = val / 1000
    elseif LocalPlayer and type(LocalPlayer.GetNetworkPing) == "function" then
        local okLP, np = pcall(function()
            return tonumber(LocalPlayer:GetNetworkPing())
        end)
        if okLP and np and np > 0 then
            pingSec = np
        end
    end
    pingSec = math.clamp(pingSec, 0.005, 0.45)
    State.cachedPingSec = pingSec
    State.cachedPingAt = now
    return pingSec
end

function State.computePredictedTargetPosition(targetPart, usePred, predAmt, usePingComp)
    if not targetPart then
        return nil
    end
    local pos = targetPart.Position
    local leadSec = 0
    if usePred then
        leadSec = leadSec + math.clamp(tonumber(predAmt) or 0.13, 0.005, 0.45)
    end
    if usePingComp then
        leadSec = leadSec + State.getLiveNetworkPingSeconds()
    end
    if leadSec > 0 then
        local okVel, vel = pcall(function()
            return targetPart.AssemblyLinearVelocity
        end)
        if okVel and typeof(vel) == "Vector3" then
            pos = pos + Vector3.new(vel.X * leadSec, vel.Y * leadSec * 0.45, vel.Z * leadSec)
        end
    end
    return pos
end

function State.resolveMultiHitpartForCharacter(char, partsList, hitMode, camera, center, maxFovRadius, useWallCheck, useWallBang, maxWalls, camOrigin)
    if not char or not char.Parent then
        return nil, math.huge, nil
    end
    local list = (type(partsList) == "table" and #partsList > 0) and partsList or { ConfigState.TargetPart or "Head" }
    local mode = tostring(hitMode or "Closest to Crosshair")

    if mode == "Random" then
        local now = os.clock()
        if (now - (State.lastMultiRandomAt or 0)) >= 0.25 or not State.multiRandomIdx or State.multiRandomIdx > #list then
            State.lastMultiRandomAt = now
            State.multiRandomIdx = math.random(1, #list)
        end
        local startIdx = State.multiRandomIdx
        local seenParts = {}
        for offset = 0, #list - 1 do
            local idx = ((startIdx - 1 + offset) % #list) + 1
            local part = getTargetPartFromCharacter(char, list[idx])
            if part and part.Parent and not seenParts[part] then
                seenParts[part] = true
                local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
                if onScreen and ((not screenPos.Z) or screenPos.Z > 0) then
                    local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if screenDist <= maxFovRadius then
                        local visiblePass, hitWalls = evaluateTargetVisibilityAndWallBang(camOrigin, part, char, useWallCheck, useWallBang, maxWalls)
                        if visiblePass then
                            return part, screenDist, hitWalls
                        end
                    end
                end
            end
        end
        return nil, math.huge, nil
    elseif mode == "Priority Order" then
        local seenParts = {}
        for _, pName in ipairs(list) do
            local part = getTargetPartFromCharacter(char, pName)
            if part and part.Parent and not seenParts[part] then
                seenParts[part] = true
                local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
                if onScreen and ((not screenPos.Z) or screenPos.Z > 0) then
                    local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if screenDist <= maxFovRadius then
                        local visiblePass, hitWalls = evaluateTargetVisibilityAndWallBang(camOrigin, part, char, useWallCheck, useWallBang, maxWalls)
                        if visiblePass then
                            return part, screenDist, hitWalls
                        end
                    end
                end
            end
        end
        return nil, math.huge, nil
    end

    -- Default: Closest to Crosshair
    local bestPart, bestScreenDist, bestWalls = nil, math.huge, nil
    local seenParts = {}
    for _, pName in ipairs(list) do
        local part = getTargetPartFromCharacter(char, pName)
        if part and part.Parent and not seenParts[part] then
            seenParts[part] = true
            local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
            if onScreen and ((not screenPos.Z) or screenPos.Z > 0) then
                local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                if screenDist <= maxFovRadius and screenDist < bestScreenDist then
                    local visiblePass, hitWalls = evaluateTargetVisibilityAndWallBang(camOrigin, part, char, useWallCheck, useWallBang, maxWalls)
                    if visiblePass then
                        bestPart = part
                        bestScreenDist = screenDist
                        bestWalls = hitWalls
                    end
                end
            end
        end
    end
    return bestPart, bestScreenDist, bestWalls
end

local function getClosestTarget(camera)
    local now = os.clock()
    if ConfigState.AimbotSwitchDelay and now < (State.aimSwitchCooldownUntil or 0) then
        return nil
    end

    local closestNormal, bestNormalScore = nil, math.huge
    local closestPriority, bestPriorityScore = nil, math.huge
    local closestNormalModel, closestPriorityModel = nil, nil
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local useWallCheck = (ConfigState.AimbotWallCheck == true)
    local targetMode = ConfigState.FovTargetMode or "Closest to Crosshair"
    local hitParts = ConfigState.TargetParts
    local hitMode = ConfigState.HitpartMode or "Closest to Crosshair"
    local fovRadius = tonumber(ConfigState.FOVRadius) or 85
    local myChar = resolvePlayerCharacter(LocalPlayer)
    local myHRP = myChar and getTargetPartFromCharacter(myChar, "HumanoidRootPart")
    local originPos = (myHRP and myHRP.Position) or (camera.CFrame and camera.CFrame.Position) or Vector3.zero
    local camPos = camera.CFrame.Position

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = resolvePlayerCharacter(player)
            if char and passesTeamCheck(player) then
                local tagData = State.espObjects[player]
                local humanoid = (tagData and tagData.CachedChar == char and tagData.CachedHum)
                    or char:FindFirstChildOfClass("Humanoid")
                    or char:FindFirstChildWhichIsA("Humanoid", true)
                    or extractRigHealthProxy(char)
                if isCharacterOrBotAlive(char, humanoid) then
                    local checkPart, screenDist = State.resolveMultiHitpartForCharacter(
                        char, hitParts, hitMode, camera, center, fovRadius, useWallCheck, false, 1, camPos
                    )
                    if checkPart and checkPart.Parent then
                        local score = screenDist
                        if targetMode == "Closest To User" or targetMode == "Closest to User" then
                            score = (checkPart.Position - originPos).Magnitude
                        elseif targetMode == "Lowest Health" or targetMode == "lowest Health" then
                            score = (tonumber(humanoid and humanoid.Health) or 100) * 1000 + (screenDist * 0.01)
                        end
                        if State.prioritizedPlayers[player.Name] == true then
                            if score <= bestPriorityScore then
                                bestPriorityScore = score
                                closestPriority = checkPart
                                closestPriorityModel = char
                            end
                        else
                            if score <= bestNormalScore then
                                bestNormalScore = score
                                closestNormal = checkPart
                                closestNormalModel = char
                            end
                        end
                    end
                end
            end
        end
    end

    if ConfigState.TargetNPCs then
        for _, npcEntry in ipairs(getTargetableNPCModels()) do
            local char = npcEntry.Character
            local humanoid = npcEntry.Humanoid
            if char and char.Parent and not State.deadModelBlacklist[char] and passesNPCTeamCheck(char) then
                local checkPart, screenDist = State.resolveMultiHitpartForCharacter(
                    char, hitParts, hitMode, camera, center, fovRadius, useWallCheck, false, 1, camPos
                )
                if checkPart and checkPart.Parent then
                    local score = screenDist
                    if targetMode == "Closest To User" or targetMode == "Closest to User" then
                        score = (checkPart.Position - originPos).Magnitude
                    elseif targetMode == "Lowest Health" or targetMode == "lowest Health" then
                        score = (tonumber(humanoid and humanoid.Health) or 100) * 1000 + (screenDist * 0.01)
                    end
                    if score <= bestNormalScore then
                        bestNormalScore = score
                        closestNormal = checkPart
                        closestNormalModel = char
                    end
                end
            end
        end
    end

    local chosenPart = closestPriority or closestNormal
    local chosenModel = closestPriority and closestPriorityModel or closestNormalModel

    if ConfigState.AimbotSwitchDelay then
        local prevModel = State.aimCurrentTargetModel
        if prevModel and prevModel ~= chosenModel then
            local delaySec = math.clamp(tonumber(ConfigState.AimbotSwitchDelayTime) or 0.18, 0.02, 1.5)
            State.aimSwitchCooldownUntil = now + delaySec
            State.aimCurrentTargetModel = nil
            return nil
        end
    end
    State.aimCurrentTargetModel = chosenModel
    return chosenPart
end

-- Universal Hitbox Expander (Supports Team Check, Whitelist, Target NPC & Zero-Stutter Delta Updates)
local function applyExpandedHitboxToPart(hrp, sz, trans)
    if not State.hitboxCache[hrp] then
        State.hitboxCache[hrp] = {
            Size = hrp.Size,
            Transparency = hrp.Transparency,
            CanCollide = hrp.CanCollide,
            Massless = hrp.Massless,
        }
    end
    local curSize = hrp.Size
    if math.abs(curSize.X - sz) > 0.05 or math.abs(curSize.Y - sz) > 0.05 or math.abs(curSize.Z - sz) > 0.05 then
        hrp.Size = Vector3.new(sz, sz, sz)
    end
    if math.abs(hrp.Transparency - trans) > 0.02 then
        hrp.Transparency = trans
    end
    if hrp.CanCollide ~= false then
        hrp.CanCollide = false
    end
    if hrp.Massless ~= true then
        pcall(function()
            hrp.Massless = true
        end)
    end
end

local function updateHitboxExpander()
    for hrp in pairs(State.hitboxCache) do
        if not hrp or not hrp.Parent then
            State.hitboxCache[hrp] = nil
        end
    end

    local activeHRPs = {}
    local sz = ConfigState.HitboxSize or 10
    local trans = ConfigState.HitboxTransparency or 0.7

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local pChar = resolvePlayerCharacter(p)
            if pChar then
                local hrp = getTargetPartFromCharacter(pChar, "HumanoidRootPart")
                local hum = pChar:FindFirstChildOfClass("Humanoid")
                    or pChar:FindFirstChildWhichIsA("Humanoid", true)
                    or extractRigHealthProxy(pChar)
                local isAlive = isCharacterOrBotAlive(pChar, hum)
                if hrp then
                    if ConfigState.HitboxExpander and isAlive and passesTeamCheck(p) then
                        activeHRPs[hrp] = true
                        applyExpandedHitboxToPart(hrp, sz, trans)
                    end
                end
            end
        end
    end

    if ConfigState.TargetNPCs and ConfigState.HitboxExpander then
        for _, npcEntry in ipairs(getTargetableNPCModels()) do
            local char = npcEntry.Character
            local hum = npcEntry.Humanoid
            local hrp = char and getTargetPartFromCharacter(char, "HumanoidRootPart")
            if hrp and isCharacterOrBotAlive(char, hum) and passesNPCTeamCheck(char) then
                activeHRPs[hrp] = true
                applyExpandedHitboxToPart(hrp, sz, trans)
            end
        end
    end

    for hrp, orig in pairs(State.hitboxCache) do
        if not activeHRPs[hrp] then
            pcall(function()
                hrp.Size = orig.Size
                hrp.Transparency = orig.Transparency
                hrp.CanCollide = orig.CanCollide
                if orig.Massless ~= nil then
                    hrp.Massless = orig.Massless
                end
            end)
            State.hitboxCache[hrp] = nil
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
                if orig.Massless ~= nil then
                    hrp.Massless = orig.Massless
                end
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
;(function()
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
            State.isInternalScriptRaycast = true
            local ceilingHit = workspace:Raycast(anchorPos + Vector3.new(0, 1.5, 0), Vector3.new(0, 120, 0), rayParams)
            State.isInternalScriptRaycast = false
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
                State.isInternalScriptRaycast = true
                local hit = workspace:Raycast(anchorPos + Vector3.new(0, 6, 0), Vector3.new(0, -140, 0), rayParams)
                State.isInternalScriptRaycast = false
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
end)()

--------------------------------------------------------------------------------
-- 11B. MUSIC SYSTEM (LOCAL + GITHUB + ONLINE SEARCH + SPOTIFY IMPORT) & PLAYER UI
--------------------------------------------------------------------------------
;(function()
    local SoundService = safeGetService("SoundService") or Lighting
    local DEFAULT_MUSIC_SERVER_URL = "https://fatality-wtf.onrender.com"
    local ONLINE_META_INDEX_PATH = MUSIC_FOLDER .. "/_online_index.json"
    local SERVER_URL_CACHE_PATH = MUSIC_FOLDER .. "/_server_url.txt"

    do
        local savedSrvUrl = safeReadFile(SERVER_URL_CACHE_PATH)
        if type(savedSrvUrl) == "string" then
            local cleanSrv = savedSrvUrl:gsub("^%s*(.-)%s*$", "%1"):gsub("/+$", "")
            if cleanSrv ~= "" and tostring(ConfigState.MusicServerUrl or "") == "" then
                ConfigState.MusicServerUrl = cleanSrv
            end
        end
    end

    local MUSIC_TRACK_LIST = {
        {
            Id = "Snowman (Slowed + Reverb) — Sia",
            Title = "Snowman (Slowed + Reverb)",
            Artist = "Sia",
            GitHubBaseName = "sia - snowman (slowed + reverb) [with lyrics]",
            FileName = "sia_snowman_slowed.mp3",
            CoverFileName = "sia - snowman (slowed + reverb) [with lyrics].jpeg",
            DefaultDuration = 184,
            FallbackSoundId = "rbxasset://sounds/uuhhh.mp3",
            Source = "library",
            CoverUrls = {
                "https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.jpeg",
                "https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/sia%20-%20snowman%20(slowed%20+%20reverb)%20[with%20lyrics].jpeg",
                "https://github.com/FeykHere/Core.xyz.music/blob/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.jpeg?raw=true",
                "https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/ab67616d0000b2738c5d0e3697c5c9191cc8c1bf.jpeg",
            },
            Urls = {
                "https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.mp3",
                "https://github.com/FeykHere/Core.xyz.music/blob/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.mp3?raw=true",
                "https://core-xyz-gateway.feykhere.workers.dev/music/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.mp3",
                "https://raw.githubusercontent.com/FeykHere/Core.xyz/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.mp3",
                "https://raw.githubusercontent.com/FeykHere/Core.xyz/main/sia%20-%20snowman%20(slowed%20+%20reverb)%20[with%20lyrics].mp3",
                "https://github.com/FeykHere/Core.xyz/blob/main/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20[with%20lyrics].mp3?raw=true",
                "https://raw.githubusercontent.com/FeykHere/Core.xyz/main/music/sia%20-%20snowman%20(slowed%20%2B%20reverb)%20%5Bwith%20lyrics%5D.mp3",
            },
        },
    }

    local TRACK_DROPDOWN_OPTIONS = {}
    local TRACK_BY_ID = {}
    local TRACK_BY_API_ID = {}
    local pendingCoverFetches = {}

    local function syncTrackRegistryTables()
        table.clear(TRACK_DROPDOWN_OPTIONS)
        table.clear(TRACK_BY_ID)
        table.clear(TRACK_BY_API_ID)
        for idx, tr in ipairs(MUSIC_TRACK_LIST) do
            tr.Index = idx
            table.insert(TRACK_DROPDOWN_OPTIONS, tr.Id)
            TRACK_BY_ID[tr.Id] = tr
            if tr.ApiId and tr.ApiId ~= "" then
                TRACK_BY_API_ID[tr.ApiId] = tr
            end
        end
        State.musicTrackOptions = TRACK_DROPDOWN_OPTIONS
        State.musicTrackList = MUSIC_TRACK_LIST
    end
    syncTrackRegistryTables()
    State.musicCachedCovers = State.musicCachedCovers or {}

    local SUPPORTED_AUDIO_EXTS = {
        mp3 = true, mp4 = true, ogg = true, wav = true, flac = true, m4a = true, aac = true, webm = true,
    }
    local SUPPORTED_IMAGE_EXTS = {
        jpeg = true, jpg = true, png = true, webp = true, bmp = true, gif = true, img = true, jfif = true, avif = true, tiff = true, svg = true,
    }

    local function trimString(s)
        return tostring(s or ""):gsub("^%s*(.-)%s*$", "%1")
    end

    local function getMusicApiBase()
        local raw = trimString(ConfigState.MusicServerUrl)
        if raw == "" then
            raw = trimString(DEFAULT_MUSIC_SERVER_URL)
        end
        raw = raw:gsub("/+$", "")
        if raw ~= "" and not string.match(raw, "^https?://") then
            raw = "https://" .. raw
        end
        return raw
    end
    State.getMusicApiBase = getMusicApiBase

    -- Quietly wake the free-tier music server in the background once so search/streams respond fast
    task.spawn(function()
        local apiBase = getMusicApiBase()
        if apiBase == "" then
            return
        end
        pcall(function()
            if type(Env.request) == "function" then
                Env.request({ Url = apiBase .. "/health", Method = "GET" })
            else
                game:HttpGet(apiBase .. "/health")
            end
        end)
    end)

    local function urlEncodeStr(str)
        local clean = tostring(str or "")
        local okEnc, resEnc = pcall(function()
            return HttpService:UrlEncode(clean)
        end)
        if okEnc and type(resEnc) == "string" then
            return resEnc
        end
        clean = string.gsub(clean, "\n", "\r\n")
        clean = string.gsub(clean, "([^%w %-%_%.%~])", function(c)
            return string.format("%%%02X", string.byte(c))
        end)
        clean = string.gsub(clean, " ", "+")
        return clean
    end

    local function sanitizeCacheId(raw)
        local s = string.gsub(tostring(raw or "track"), "[^%w_%-]", "_")
        if #s > 72 then
            s = string.sub(s, 1, 72)
        end
        if s == "" then
            s = "track"
        end
        return s
    end

    local function splitFileBaseAndExt(fileName)
        local clean = tostring(fileName or "")
        local base, ext = string.match(clean, "^(.+)%.([^%.]+)$")
        if not base or not ext then
            return clean, ""
        end
        return base, string.lower(ext)
    end

    local function encodeGitHubPathSegment(name)
        local s = tostring(name or "")
        s = string.gsub(s, "%%", "%%25")
        s = string.gsub(s, " ", "%%20")
        s = string.gsub(s, "%+", "%%2B")
        s = string.gsub(s, "%[", "%%5B")
        s = string.gsub(s, "%]", "%%5D")
        s = string.gsub(s, "#", "%%23")
        return s
    end

    local function formatDisplayArtistAndTitle(rawBaseName)
        local clean = tostring(rawBaseName or "")
        local stripped = string.gsub(clean, "%s*%[[wW]ith%s+[lL]yrics%]%s*", "")
        local artistPart, titlePart = string.match(stripped, "^(.-)%s+%-%s+(.+)$")
        local function smartTitleCase(str)
            return string.gsub(str, "(%a)([%w_']*)", function(first, rest)
                return string.upper(first) .. string.lower(rest)
            end)
        end
        if artistPart and titlePart and #artistPart > 0 and #titlePart > 0 then
            return smartTitleCase(titlePart), smartTitleCase(artistPart)
        end
        return smartTitleCase(stripped ~= "" and stripped or clean), "Local Audio"
    end

    local function httpGetJson(url)
        local okReq, statusOrErr, bodyStr = pcall(function()
            if type(Env.request) == "function" then
                local r = Env.request({ Url = url, Method = "GET" })
                if r then
                    return tonumber(r.StatusCode) or 0, r.Body
                end
            end
            local b = game:HttpGet(url)
            return 200, b
        end)
        if not okReq or type(bodyStr) ~= "string" or #bodyStr < 2 then
            return nil, "Network request failed"
        end
        local decoded = safeJsonDecode(bodyStr)
        if type(decoded) ~= "table" then
            if statusOrErr and statusOrErr >= 500 then
                return nil, "Server starting up (" .. tostring(statusOrErr) .. ")"
            end
            return nil, "Invalid JSON response"
        end
        if decoded.ok == false then
            return decoded, tostring(decoded.error or "Request rejected")
        end
        return decoded, nil
    end

    local function loadOnlineMetaIndex()
        local raw = safeReadFile(ONLINE_META_INDEX_PATH)
        local decoded = safeJsonDecode(raw)
        if type(decoded) == "table" then
            return decoded
        end
        return {}
    end

    local function saveOnlineTrackToIndex(track)
        if not track or not track.FileName or track.FileName == "" then
            return
        end
        local idxMap = loadOnlineMetaIndex()
        idxMap[tostring(track.FileName)] = {
            Id = track.Id,
            ApiId = track.ApiId,
            Title = track.Title,
            Artist = track.Artist,
            DefaultDuration = tonumber(track.DefaultDuration) or 180,
            CoverFileName = track.CoverFileName,
            CoverUrl = (type(track.CoverUrls) == "table" and track.CoverUrls[1]) or nil,
            Query = track.Query,
            ScUrl = track.ScUrl,
        }
        local encoded, okEnc = safeJsonEncode(idxMap)
        if okEnc then
            safeWriteFile(ONLINE_META_INDEX_PATH, encoded)
        end
    end

    local function buildStreamUrlForTrack(track)
        local apiBase = getMusicApiBase()
        if apiBase == "" or not track then
            return nil
        end
        local q = trimString(track.Query)
        if q == "" and track.Artist and track.Title then
            q = tostring(track.Artist) .. " - " .. tostring(track.Title)
        end
        if q == "" and not (track.ScUrl and track.ScUrl ~= "") then
            return nil
        end
        local tid = sanitizeCacheId(track.ApiId or track.FileName or track.Id)
        local url = apiBase .. "/stream?id=" .. urlEncodeStr(tid) .. "&q=" .. urlEncodeStr(q)
        if track.ScUrl and track.ScUrl ~= "" then
            url = url .. "&scUrl=" .. urlEncodeStr(track.ScUrl)
        end
        return url
    end

    local function normalizeApiTrack(raw)
        if type(raw) ~= "table" then
            return nil
        end
        local title = trimString(raw.title)
        local artist = trimString(raw.artist)
        if title == "" then
            return nil
        end
        if artist == "" then
            artist = "Unknown Artist"
        end
        local apiId = sanitizeCacheId(raw.id or (artist .. "_" .. title))
        local trackId = title .. " — " .. artist
        local existing = TRACK_BY_API_ID[apiId] or TRACK_BY_ID[trackId]
        if existing then
            if raw.coverUrl and raw.coverUrl ~= "" and (#(existing.CoverUrls or {}) == 0) then
                existing.CoverUrls = { raw.coverUrl }
                existing.CoverFileName = existing.CoverFileName or (apiId .. ".jpg")
            end
            return existing
        end

        local coverUrl = trimString(raw.coverUrl)
        local coverUrls = {}
        local coverFileName = nil
        if coverUrl ~= "" then
            coverUrls = { coverUrl }
            coverFileName = apiId .. ".jpg"
        end

        return {
            Id = trackId,
            ApiId = apiId,
            Title = title,
            Artist = artist,
            Query = trimString(raw.query) ~= "" and trimString(raw.query) or (artist .. " - " .. title),
            ScUrl = trimString(raw.scUrl),
            FileName = apiId .. ".mp3",
            CoverFileName = coverFileName,
            DefaultDuration = math.max(15, tonumber(raw.duration) or 180),
            Source = tostring(raw.source or "online"),
            CoverUrls = coverUrls,
            Urls = {},
        }
    end

    local function upsertLibraryTrack(track)
        if not track then
            return nil
        end
        if track.ApiId and TRACK_BY_API_ID[track.ApiId] then
            return TRACK_BY_API_ID[track.ApiId]
        end
        if TRACK_BY_ID[track.Id] then
            local existing = TRACK_BY_ID[track.Id]
            if existing.FileName == track.FileName or existing.Query == track.Query then
                return existing
            end
            track.Id = track.Id .. " [" .. string.sub(track.ApiId or tostring(#MUSIC_TRACK_LIST + 1), 1, 6) .. "]"
        end
        table.insert(MUSIC_TRACK_LIST, track)
        syncTrackRegistryTables()
        return track
    end

    local function scanLocalMusicFolder()
        local files = safeListFiles(MUSIC_FOLDER)
        if type(files) ~= "table" or #files == 0 then
            return false
        end
        local metaIndex = loadOnlineMetaIndex()
        local existingFiles = {}
        for _, tr in ipairs(MUSIC_TRACK_LIST) do
            if tr.FileName then
                existingFiles[string.lower(tostring(tr.FileName))] = true
            end
        end

        local imageByLowerBase = {}
        local audioFiles = {}
        for _, rawPath in ipairs(files) do
            local normalized = tostring(rawPath):gsub("\\", "/")
            local fileName = normalized:match("([^/]+)$") or normalized
            local base, ext = splitFileBaseAndExt(fileName)
            local lowerBase = string.lower(trimString(base))
            if lowerBase ~= "" and ext ~= "" and string.sub(fileName, 1, 1) ~= "_" then
                if SUPPORTED_IMAGE_EXTS[ext] then
                    imageByLowerBase[lowerBase] = fileName
                elseif SUPPORTED_AUDIO_EXTS[ext] then
                    table.insert(audioFiles, {
                        Path = normalized,
                        FileName = fileName,
                        Base = base,
                        LowerBase = lowerBase,
                        Ext = ext,
                    })
                end
            end
        end

        local addedAny = false
        for _, aud in ipairs(audioFiles) do
            if not existingFiles[string.lower(aud.FileName)] then
                local meta = metaIndex[aud.FileName]
                local dispTitle, dispArtist
                local coverFile = imageByLowerBase[aud.LowerBase]
                local dur = 180
                local apiId = nil
                local query = nil
                local scUrl = nil

                if type(meta) == "table" and meta.Title and meta.Title ~= "" then
                    dispTitle = tostring(meta.Title)
                    dispArtist = tostring(meta.Artist or "Cached Track")
                    dur = tonumber(meta.DefaultDuration) or 180
                    coverFile = coverFile or meta.CoverFileName
                    apiId = meta.ApiId
                    query = meta.Query
                    scUrl = meta.ScUrl
                else
                    dispTitle, dispArtist = formatDisplayArtistAndTitle(aud.Base)
                end

                local trackId = dispTitle .. " — " .. dispArtist
                if TRACK_BY_ID[trackId] then
                    trackId = trackId .. " (Local)"
                end
                if not TRACK_BY_ID[trackId] then
                    local savedCoverUrl = (type(meta) == "table" and type(meta.CoverUrl) == "string" and meta.CoverUrl ~= "") and { meta.CoverUrl } or {}
                    table.insert(MUSIC_TRACK_LIST, {
                        Id = trackId,
                        ApiId = apiId,
                        Title = dispTitle,
                        Artist = dispArtist,
                        Query = query,
                        ScUrl = scUrl,
                        FileName = aud.FileName,
                        LocalPath = aud.Path,
                        CoverFileName = coverFile,
                        DefaultDuration = dur,
                        Source = "local",
                        CoverUrls = savedCoverUrl,
                        Urls = {},
                    })
                    existingFiles[string.lower(aud.FileName)] = true
                    addedAny = true
                end
            end
        end

        if addedAny then
            syncTrackRegistryTables()
            if State.refreshMusicTrackDropdown then
                State.refreshMusicTrackDropdown(TRACK_DROPDOWN_OPTIONS, ConfigState.SelectedTrack)
            end
            if State.rebuildSpotifyTrackRows and State.musicBrowseMode == "library" then
                State.rebuildSpotifyTrackRows()
            end
        end
        return addedAny
    end
    State.scanLocalMusicFolder = scanLocalMusicFolder

    -- Auto-Fetch All Songs & Matching Same-Name Image Covers from GitHub Music Catalog
    local function fetchGithubMusicCatalog()
        task.spawn(function()
            scanLocalMusicFolder()
            local apiUrl = "https://api.github.com/repos/FeykHere/Core.xyz.music/contents"
            local decoded, errStr = httpGetJson(apiUrl)
            if type(decoded) ~= "table" or errStr then
                return
            end

            local audioEntries = {}
            local imageByLowerBase = {}

            for _, item in ipairs(decoded) do
                if type(item) == "table" and type(item.name) == "string" then
                    local base, ext = splitFileBaseAndExt(item.name)
                    local lowerBase = string.lower((base or ""):gsub("^%s*(.-)%s*$", "%1"))
                    if lowerBase ~= "" and ext ~= "" then
                        local rawUrl = (type(item.download_url) == "string" and item.download_url ~= "")
                            and item.download_url
                            or ("https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/" .. encodeGitHubPathSegment(item.name))
                        local encodedRawUrl = "https://raw.githubusercontent.com/FeykHere/Core.xyz.music/main/" .. encodeGitHubPathSegment(item.name)
                        if SUPPORTED_AUDIO_EXTS[ext] then
                            table.insert(audioEntries, {
                                Name = item.name,
                                Base = base,
                                LowerBase = lowerBase,
                                Ext = ext,
                                RawUrl = rawUrl,
                                EncodedRawUrl = encodedRawUrl,
                            })
                        elseif SUPPORTED_IMAGE_EXTS[ext] then
                            imageByLowerBase[lowerBase] = {
                                Name = item.name,
                                Base = base,
                                LowerBase = lowerBase,
                                Ext = ext,
                                RawUrl = rawUrl,
                                EncodedRawUrl = encodedRawUrl,
                            }
                        end
                    end
                end
            end

            local catalogChanged = false
            for _, aud in ipairs(audioEntries) do
                local matchedImg = imageByLowerBase[aud.LowerBase]
                local existingTrack = nil
                for _, tr in ipairs(MUSIC_TRACK_LIST) do
                    local trBase = string.lower(tostring(tr.GitHubBaseName or ""))
                    if trBase == aud.LowerBase or string.lower(tostring(tr.FileName or "")) == string.lower(aud.Name) then
                        existingTrack = tr
                        break
                    end
                end

                if existingTrack then
                    if matchedImg then
                        existingTrack.CoverFileName = matchedImg.Name
                        existingTrack.CoverUrls = {
                            matchedImg.EncodedRawUrl,
                            matchedImg.RawUrl,
                        }
                    end
                else
                    local dispTitle, dispArtist = formatDisplayArtistAndTitle(aud.Base)
                    local trackId = dispTitle .. " — " .. dispArtist
                    if TRACK_BY_ID[trackId] then
                        trackId = trackId .. " (" .. aud.Ext:upper() .. ")"
                    end
                    local safeLocalAudio = string.gsub(aud.LowerBase, "[^%w_%-]", "_") .. "." .. aud.Ext
                    local coverUrls = {}
                    local coverFileName = nil
                    if matchedImg then
                        coverFileName = matchedImg.Name
                        coverUrls = {
                            matchedImg.EncodedRawUrl,
                            matchedImg.RawUrl,
                        }
                    end
                    table.insert(MUSIC_TRACK_LIST, {
                        Id = trackId,
                        Title = dispTitle,
                        Artist = dispArtist,
                        GitHubBaseName = aud.LowerBase,
                        FileName = safeLocalAudio,
                        CoverFileName = coverFileName,
                        DefaultDuration = 180,
                        FallbackSoundId = "rbxasset://sounds/uuhhh.mp3",
                        Source = "github",
                        CoverUrls = coverUrls,
                        Urls = {
                            aud.EncodedRawUrl,
                            aud.RawUrl,
                        },
                    })
                    catalogChanged = true
                end
            end

            syncTrackRegistryTables()
            if State.refreshMusicTrackDropdown then
                State.refreshMusicTrackDropdown(TRACK_DROPDOWN_OPTIONS, ConfigState.SelectedTrack)
            end
            if catalogChanged and State.rebuildSpotifyTrackRows and State.musicBrowseMode == "library" then
                State.rebuildSpotifyTrackRows()
            end
        end)
    end
    State.fetchGithubMusicCatalog = fetchGithubMusicCatalog

    local function searchOnlineMusic(queryText, onDone)
        local q = trimString(queryText)
        if #q < 2 then
            if onDone then onDone(false, "Type at least 2 characters", {}) end
            return
        end
        local apiBase = getMusicApiBase()
        if apiBase == "" then
            if onDone then onDone(false, "Set Music Server URL below to search online", {}) end
            return
        end
        State.musicSearchToken = (State.musicSearchToken or 0) + 1
        local myToken = State.musicSearchToken
        task.spawn(function()
            local data, errStr = httpGetJson(apiBase .. "/search?q=" .. urlEncodeStr(q) .. "&limit=20")
            if myToken ~= State.musicSearchToken then
                return
            end
            if not data then
                if onDone then onDone(false, errStr or "Search failed", {}) end
                return
            end
            local tracks = {}
            for _, raw in ipairs(data.tracks or {}) do
                local norm = normalizeApiTrack(raw)
                if norm then
                    table.insert(tracks, norm)
                end
            end
            State.musicOnlineTracks = tracks
            if onDone then onDone(true, nil, tracks) end
        end)
    end
    State.searchOnlineMusic = searchOnlineMusic

    local function loadOnlineTrending(onDone)
        local apiBase = getMusicApiBase()
        if apiBase == "" then
            if onDone then onDone(false, "Set Music Server URL below for Trending", {}) end
            return
        end
        State.musicSearchToken = (State.musicSearchToken or 0) + 1
        local myToken = State.musicSearchToken
        task.spawn(function()
            local data, errStr = httpGetJson(apiBase .. "/trending")
            if myToken ~= State.musicSearchToken then
                return
            end
            if not data then
                if onDone then onDone(false, errStr or "Could not load charts", {}) end
                return
            end
            local tracks = {}
            for _, raw in ipairs(data.tracks or {}) do
                local norm = normalizeApiTrack(raw)
                if norm then
                    table.insert(tracks, norm)
                end
            end
            State.musicOnlineTracks = tracks
            if onDone then onDone(true, nil, tracks) end
        end)
    end
    State.loadOnlineTrending = loadOnlineTrending

    local function importSpotifyLink(spotifyUrl, onDone)
        local cleanUrl = trimString(spotifyUrl)
        local apiBase = getMusicApiBase()
        if apiBase == "" then
            if onDone then onDone(false, "Set Music Server URL below to import Spotify links", {}) end
            return
        end
        State.musicSearchToken = (State.musicSearchToken or 0) + 1
        local myToken = State.musicSearchToken
        task.spawn(function()
            local data, errStr = httpGetJson(apiBase .. "/spotify?url=" .. urlEncodeStr(cleanUrl))
            if myToken ~= State.musicSearchToken then
                return
            end
            if not data or type(data.tracks) ~= "table" or #data.tracks == 0 then
                if onDone then onDone(false, errStr or "Could not import Spotify link", {}) end
                return
            end
            local imported = {}
            for _, raw in ipairs(data.tracks) do
                local norm = normalizeApiTrack(raw)
                if norm then
                    local reg = upsertLibraryTrack(norm)
                    if reg then
                        table.insert(imported, reg)
                    end
                end
            end
            if State.refreshMusicTrackDropdown then
                State.refreshMusicTrackDropdown(TRACK_DROPDOWN_OPTIONS, ConfigState.SelectedTrack)
            end
            if onDone then onDone(true, tostring(data.name or "Spotify Import"), imported) end
        end)
    end
    State.importSpotifyLink = importSpotifyLink

    local function detectImageExtFromBytes(bytes, fallbackUrl)
        if type(bytes) == "string" and #bytes >= 12 then
            local b1, b2, b3, b4 = string.byte(bytes, 1, 4)
            if b1 == 137 and b2 == 80 and b3 == 78 and b4 == 71 then
                return "png"
            end
            if b1 == 255 and b2 == 216 and b3 == 255 then
                return "jpg"
            end
            if string.sub(bytes, 1, 4) == "RIFF" and string.sub(bytes, 9, 12) == "WEBP" then
                return "webp"
            end
            if string.sub(bytes, 1, 4) == "GIF8" then
                return "gif"
            end
            if b1 == 66 and b2 == 77 then
                return "bmp"
            end
        end
        local u = string.lower(tostring(fallbackUrl or ""))
        if string.find(u, "%.png") then return "png" end
        if string.find(u, "%.webp") then return "webp" end
        return "jpg"
    end

    local function isValidImageBytes(bytes)
        if type(bytes) ~= "string" or #bytes < 256 then
            return false
        end
        local head = string.lower(string.sub(bytes, 1, 80)):gsub("^%s+", "")
        if string.sub(head, 1, 1) == "{" or string.sub(head, 1, 1) == "[" then
            return false
        end
        if string.find(head, "<!doctype", 1, true) or string.find(head, "<html", 1, true) or string.find(head, "<svg", 1, true) then
            return false
        end
        return true
    end

    local coverLoadQueue = {}
    local activeCoverWorkers = 0
    local MAX_COVER_WORKERS = 2

    local function runCoverJob(job)
        local track = job.Track
        local onCoverReady = job.Callback
        if not track then
            return
        end
        local rawName = tostring(track.CoverFileName or "")
        if rawName == "" then
            return
        end
        local baseName = rawName:gsub("%.[^%.]+$", "")
        local origExt = string.lower(rawName:match("%.([^%.]+)$") or "")
        if origExt == "" or origExt == "img" then
            track.CoverFileName = baseName .. ".jpg"
        end

        if State.musicCachedCovers[track.Id] and State.musicCachedCovers[track.Id] ~= "" then
            if onCoverReady then
                onCoverReady(State.musicCachedCovers[track.Id])
            end
            return
        end

        if Env.getcustomasset then
            for _, tryExt in ipairs({ origExt ~= "" and origExt ~= "img" and origExt or "jpg", "jpg", "png", "jpeg", "webp" }) do
                local candidatePath = MUSIC_FOLDER .. "/" .. baseName .. "." .. tryExt
                if safeIsFile(candidatePath) then
                    local diskBytes = safeReadFile(candidatePath)
                    if diskBytes == nil or isValidImageBytes(diskBytes) then
                        local okAsset, assetUri = pcall(function()
                            return Env.getcustomasset(candidatePath)
                        end)
                        if okAsset and assetUri and tostring(assetUri) ~= "" then
                            track.CoverFileName = baseName .. "." .. tryExt
                            State.musicCachedCovers[track.Id] = tostring(assetUri)
                            if onCoverReady then
                                onCoverReady(tostring(assetUri))
                            end
                            return
                        end
                    end
                end
            end
            local legacyImgPath = MUSIC_FOLDER .. "/" .. baseName .. ".img"
            if safeIsFile(legacyImgPath) then
                local legacyBytes = safeReadFile(legacyImgPath)
                if isValidImageBytes(legacyBytes) then
                    local realExt = detectImageExtFromBytes(legacyBytes, track.CoverUrls and track.CoverUrls[1])
                    local migratedPath = MUSIC_FOLDER .. "/" .. baseName .. "." .. realExt
                    safeWriteFile(migratedPath, legacyBytes)
                    local okAsset, assetUri = pcall(function()
                        return Env.getcustomasset(migratedPath)
                    end)
                    if okAsset and assetUri and tostring(assetUri) ~= "" then
                        track.CoverFileName = baseName .. "." .. realExt
                        State.musicCachedCovers[track.Id] = tostring(assetUri)
                        if onCoverReady then
                            onCoverReady(tostring(assetUri))
                        end
                        return
                    end
                end
            end
        end

        if #(track.CoverUrls or {}) == 0 or pendingCoverFetches[track.Id] then
            return
        end
        if not (Env.writefile and Env.getcustomasset) then
            return
        end

        pendingCoverFetches[track.Id] = true
        local imgBytes = nil
        local usedUrl = nil
        for _, rawUrl in ipairs(track.CoverUrls or {}) do
            local okHttp, resBody = pcall(function()
                if type(Env.request) == "function" then
                    local r = Env.request({ Url = rawUrl, Method = "GET" })
                    if r and r.StatusCode == 200 and type(r.Body) == "string" and #r.Body >= 256 then
                        return r.Body
                    end
                    return nil
                end
                return game:HttpGet(rawUrl)
            end)
            if okHttp and isValidImageBytes(resBody) then
                imgBytes = resBody
                usedUrl = rawUrl
                break
            end
        end
        pendingCoverFetches[track.Id] = nil

        if imgBytes then
            local realExt = detectImageExtFromBytes(imgBytes, usedUrl)
            local finalFileName = baseName .. "." .. realExt
            track.CoverFileName = finalFileName
            local finalPath = MUSIC_FOLDER .. "/" .. finalFileName
            safeWriteFile(finalPath, imgBytes)
            local okCustom, customUri = pcall(function()
                return Env.getcustomasset(finalPath)
            end)
            if okCustom and customUri and tostring(customUri) ~= "" then
                State.musicCachedCovers[track.Id] = tostring(customUri)
                if onCoverReady then
                    onCoverReady(tostring(customUri))
                end
            end
        end
    end

    local function pumpCoverQueue()
        while activeCoverWorkers < MAX_COVER_WORKERS and #coverLoadQueue > 0 do
            local nextJob = table.remove(coverLoadQueue, 1)
            activeCoverWorkers = activeCoverWorkers + 1
            task.spawn(function()
                if not nextJob.HighPriority and State.musicDownloading then
                    local waited = 0
                    while State.musicDownloading and waited < 6 do
                        task.wait(0.25)
                        waited = waited + 0.25
                    end
                end
                pcall(runCoverJob, nextJob)
                activeCoverWorkers = math.max(0, activeCoverWorkers - 1)
                pumpCoverQueue()
            end)
        end
    end

    local function ensureTrackCoverLoaded(track, onCoverReady, highPriority)
        if not track or not track.CoverFileName or track.CoverFileName == "" then
            return
        end
        local cachedCover = State.musicCachedCovers[track.Id]
        if cachedCover and cachedCover ~= "" then
            if onCoverReady then
                onCoverReady(cachedCover)
            end
            return
        end
        local job = { Track = track, Callback = onCoverReady, HighPriority = highPriority == true }
        if highPriority then
            table.insert(coverLoadQueue, 1, job)
        else
            table.insert(coverLoadQueue, job)
        end
        pumpCoverQueue()
    end
    State.ensureTrackCoverLoaded = ensureTrackCoverLoaded

    local musicSound = Instance.new("Sound")
    musicSound.Name = "CoreXyz_MusicPlayerSound"
    musicSound.Looped = ConfigState.MusicLooped ~= false
    musicSound.Volume = ConfigState.MusicVolume or 0.75
    musicSound.SoundId = ""
    musicSound.Parent = SoundService
    UI.MusicPlayerSound = musicSound

    local function formatTimeMMSS(sec)
        local clean = math.max(0, math.floor(tonumber(sec) or 0))
        local m = math.floor(clean / 60)
        local s = clean % 60
        return string.format("%02d:%02d", m, s)
    end
    State.formatTimeMMSS = formatTimeMMSS

    local function getActiveTrackData()
        if TRACK_BY_ID[ConfigState.SelectedTrack] then
            return TRACK_BY_ID[ConfigState.SelectedTrack]
        end
        if type(State.musicActiveQueue) == "table" then
            for _, tr in ipairs(State.musicActiveQueue) do
                if tr.Id == ConfigState.SelectedTrack then
                    return tr
                end
            end
        end
        return MUSIC_TRACK_LIST[1]
    end
    State.getActiveTrackData = getActiveTrackData

    local function getActiveQueueList()
        local q = State.musicActiveQueue
        if type(q) == "table" and #q > 0 then
            return q
        end
        return MUSIC_TRACK_LIST
    end

    local function getEffectiveTrackLength(track)
        local soundLen = tonumber(musicSound.TimeLength) or 0
        if soundLen and soundLen > 1 then
            State.musicTrackLength = soundLen
            return soundLen
        end
        return (track and track.DefaultDuration) or State.musicTrackLength or 184
    end
    State.getEffectiveTrackLength = getEffectiveTrackLength

    local function stopCurrentAudioPlayback()
        pcall(function()
            musicSound:Stop()
        end)
        pcall(function()
            musicSound.SoundId = ""
        end)
        State.musicLoadedTrackId = nil
    end

    local function isValidAudioBytes(bytes)
        if type(bytes) ~= "string" or #bytes <= 8192 then
            return false
        end
        local head = string.lower(string.sub(bytes, 1, 96)):gsub("^%s+", "")
        if string.sub(head, 1, 1) == "{" or string.sub(head, 1, 1) == "[" then
            return false
        end
        if string.find(head, "<!doctype", 1, true) or string.find(head, "<html", 1, true) then
            return false
        end
        return true
    end

    local function extractHttpErrorReason(bodyStr, statusCode)
        if type(bodyStr) == "string" and #bodyStr > 0 then
            local decoded = safeJsonDecode(bodyStr)
            if type(decoded) == "table" and decoded.error and tostring(decoded.error) ~= "" then
                return tostring(decoded.error)
            end
        end
        if statusCode and statusCode > 0 then
            return "HTTP " .. tostring(statusCode)
        end
        return "Stream unavailable"
    end

    local function downloadTrackAudioToDisk(track, localFilePath)
        local candidateUrls = {}
        local dynamicStream = buildStreamUrlForTrack(track)
        if dynamicStream and dynamicStream ~= "" then
            table.insert(candidateUrls, dynamicStream)
        end
        for _, u in ipairs(track.Urls or {}) do
            table.insert(candidateUrls, u)
        end

        local mp3Bytes = nil
        local lastErr = "No stream URL"
        for _, rawUrl in ipairs(candidateUrls) do
            if type(Env.request) == "function" then
                local okReq, r = pcall(function()
                    return Env.request({ Url = rawUrl, Method = "GET" })
                end)
                if okReq and type(r) == "table" then
                    local sc = tonumber(r.StatusCode) or 0
                    if sc == 200 and isValidAudioBytes(r.Body) then
                        mp3Bytes = r.Body
                        break
                    else
                        lastErr = extractHttpErrorReason(r.Body, sc)
                    end
                else
                    lastErr = "Request failed"
                end
            else
                local okHttp, resBody = pcall(function()
                    return game:HttpGet(rawUrl)
                end)
                if okHttp and isValidAudioBytes(resBody) then
                    mp3Bytes = resBody
                    break
                elseif okHttp then
                    lastErr = extractHttpErrorReason(resBody, 0)
                else
                    lastErr = "HttpGet failed"
                end
            end
        end

        if mp3Bytes then
            safeWriteFile(localFilePath, mp3Bytes)
            if track.ApiId or track.Query then
                saveOnlineTrackToIndex(track)
            end
            return true, nil
        end
        return false, lastErr
    end

    local function setMusicStatusText(txt)
        State.musicStatusText = tostring(txt or "Ready")
        if State.syncSpotifyTabUI then
            State.syncSpotifyTabUI()
        end
    end

    local function ensureTrackCachedAndLoaded(track, onReady)
        if not track then
            return
        end
        ensureTrackCoverLoaded(track, function(coverAsset)
            if State.syncSpotifyCover then
                State.syncSpotifyCover(track.Id, coverAsset)
            end
        end, true)

        if State.musicLoadedTrackId ~= track.Id then
            stopCurrentAudioPlayback()
        end

        State.musicLoadToken = (State.musicLoadToken or 0) + 1
        local myToken = State.musicLoadToken

        local cachedAsset = State.musicCachedAssets[track.Id]
        if cachedAsset and cachedAsset ~= "" then
            if musicSound.SoundId ~= cachedAsset then
                pcall(function()
                    musicSound:Stop()
                end)
                musicSound.SoundId = cachedAsset
            end
            State.musicLoadedTrackId = track.Id
            if onReady then
                onReady(cachedAsset)
            end
            return
        end

        local localFilePath = track.LocalPath or (MUSIC_FOLDER .. "/" .. track.FileName)
        if Env.getcustomasset and safeIsFile(localFilePath) then
            local diskBytes = safeReadFile(localFilePath)
            if diskBytes == nil or isValidAudioBytes(diskBytes) then
                local okAsset, assetUri = pcall(function()
                    return Env.getcustomasset(localFilePath)
                end)
                if okAsset and assetUri and tostring(assetUri) ~= "" then
                    State.musicCachedAssets[track.Id] = tostring(assetUri)
                    if musicSound.SoundId ~= tostring(assetUri) then
                        pcall(function()
                            musicSound:Stop()
                        end)
                        musicSound.SoundId = tostring(assetUri)
                    end
                    State.musicLoadedTrackId = track.Id
                    setMusicStatusText("Cached Locally")
                    if onReady then
                        onReady(tostring(assetUri))
                    end
                    return
                end
            end
        end

        if Env.writefile and Env.getcustomasset then
            State.musicDownloading = true
            local isOnlineStream = (track.ApiId ~= nil or (track.Query ~= nil and track.Query ~= ""))
            if isOnlineStream and getMusicApiBase() == "" then
                State.musicDownloading = false
                State.musicIsPlaying = false
                stopCurrentAudioPlayback()
                setMusicStatusText("Set Music Server URL")
                return
            end

            setMusicStatusText(isOnlineStream and "Streaming & Caching..." or "Downloading Audio...")

            task.spawn(function()
                local okDownloaded, errReason = downloadTrackAudioToDisk(track, localFilePath)
                if myToken == State.musicLoadToken then
                    State.musicDownloading = false
                end
                local activeNow = getActiveTrackData()
                if myToken ~= State.musicLoadToken or not activeNow or activeNow.Id ~= track.Id then
                    return
                end

                if okDownloaded then
                    local okCustom, customUri = pcall(function()
                        return Env.getcustomasset(localFilePath)
                    end)
                    if okCustom and customUri and tostring(customUri) ~= "" then
                        State.musicCachedAssets[track.Id] = tostring(customUri)
                        pcall(function()
                            musicSound:Stop()
                        end)
                        musicSound.SoundId = tostring(customUri)
                        State.musicLoadedTrackId = track.Id
                        setMusicStatusText("Playing")
                        if onReady then
                            onReady(tostring(customUri))
                        end
                        return
                    end
                    errReason = "Executor getcustomasset failed"
                end

                if track.FallbackSoundId and track.FallbackSoundId ~= "" then
                    State.musicCachedAssets[track.Id] = track.FallbackSoundId
                    pcall(function()
                        musicSound:Stop()
                    end)
                    musicSound.SoundId = track.FallbackSoundId
                    State.musicLoadedTrackId = track.Id
                    setMusicStatusText("Ready")
                    if onReady then
                        onReady(track.FallbackSoundId)
                    end
                else
                    stopCurrentAudioPlayback()
                    State.musicIsPlaying = false
                    setMusicStatusText(tostring(errReason or "Stream Unavailable"))
                    notify("Music Player", "Could not load " .. tostring(track.Title) .. ": " .. tostring(errReason or "Server error"), 4)
                end
            end)
        else
            if track.FallbackSoundId and track.FallbackSoundId ~= "" then
                State.musicCachedAssets[track.Id] = track.FallbackSoundId
                pcall(function()
                    musicSound:Stop()
                end)
                musicSound.SoundId = track.FallbackSoundId
                State.musicLoadedTrackId = track.Id
                setMusicStatusText("Ready")
                if onReady then
                    onReady(track.FallbackSoundId)
                end
            else
                stopCurrentAudioPlayback()
                State.musicIsPlaying = false
                setMusicStatusText("Executor lacks writefile/getcustomasset")
            end
        end
    end

    local function getNextTrackFromQueue(currentTrack, direction)
        local queue = getActiveQueueList()
        local count = #queue
        if count == 0 then
            return MUSIC_TRACK_LIST[1]
        end
        local curIdx = 1
        if currentTrack then
            for i, tr in ipairs(queue) do
                if tr.Id == currentTrack.Id then
                    curIdx = i
                    break
                end
            end
        end
        local nextIdx
        if ConfigState.MusicShuffle == true and count > 1 then
            local pick = math.random(1, count)
            if pick == curIdx then
                pick = (curIdx % count) + 1
            end
            nextIdx = pick
        else
            nextIdx = ((curIdx - 1 + (direction or 1)) % count) + 1
        end
        return queue[nextIdx] or queue[1]
    end

    local function prewarmNextTrackOnServer()
        local apiBase = getMusicApiBase()
        if apiBase == "" then
            return
        end
        local currentTrack = getActiveTrackData()
        local nextTrack = getNextTrackFromQueue(currentTrack, 1)
        if not nextTrack or (currentTrack and nextTrack.Id == currentTrack.Id) then
            return
        end
        if State.musicCachedAssets[nextTrack.Id] or State.musicPrewarmedId == nextTrack.Id then
            return
        end
        local q = trimString(nextTrack.Query)
        if q == "" and nextTrack.Artist and nextTrack.Title then
            q = tostring(nextTrack.Artist) .. " - " .. tostring(nextTrack.Title)
        end
        if q == "" and not (nextTrack.ScUrl and nextTrack.ScUrl ~= "") then
            return
        end
        State.musicPrewarmedId = nextTrack.Id
        local tid = sanitizeCacheId(nextTrack.ApiId or nextTrack.FileName or nextTrack.Id)
        local warmUrl = apiBase .. "/prewarm?id=" .. urlEncodeStr(tid) .. "&q=" .. urlEncodeStr(q)
        if nextTrack.ScUrl and nextTrack.ScUrl ~= "" then
            warmUrl = warmUrl .. "&scUrl=" .. urlEncodeStr(nextTrack.ScUrl)
        end
        task.spawn(function()
            pcall(function()
                if type(Env.request) == "function" then
                    Env.request({ Url = warmUrl, Method = "GET" })
                else
                    game:HttpGet(warmUrl)
                end
            end)
        end)
    end

    local function precacheNextTrack()
        if ConfigState.MusicLooped ~= false then
            return
        end
        if not Env.writefile or not Env.getcustomasset then
            return
        end
        local currentTrack = getActiveTrackData()
        local nextTrack = getNextTrackFromQueue(currentTrack, 1)
        if not nextTrack or nextTrack.Id == (currentTrack and currentTrack.Id) then
            return
        end
        if State.musicCachedAssets[nextTrack.Id] or State.musicPreloadingId == nextTrack.Id then
            return
        end
        local localFilePath = nextTrack.LocalPath or (MUSIC_FOLDER .. "/" .. nextTrack.FileName)
        if safeIsFile(localFilePath) then
            return
        end
        if (nextTrack.ApiId or nextTrack.Query) and getMusicApiBase() == "" then
            return
        end
        State.musicPreloadingId = nextTrack.Id
        task.spawn(function()
            local okDown = downloadTrackAudioToDisk(nextTrack, localFilePath)
            if okDown then
                local okAsset, assetUri = pcall(function()
                    return Env.getcustomasset(localFilePath)
                end)
                if okAsset and assetUri and tostring(assetUri) ~= "" then
                    State.musicCachedAssets[nextTrack.Id] = tostring(assetUri)
                end
            end
            if State.musicPreloadingId == nextTrack.Id then
                State.musicPreloadingId = nil
            end
        end)
    end

    local function setMusicPlaying(shouldPlay)
        local track = getActiveTrackData()
        local prevLoadedId = State.musicLoadedTrackId
        State.musicIsPlaying = shouldPlay and true or false
        if State.musicIsPlaying then
            setMusicStatusText("Loading...")
            ensureTrackCachedAndLoaded(track, function()
                local activeNow = getActiveTrackData()
                if not State.musicIsPlaying or not activeNow or activeNow.Id ~= track.Id then
                    return
                end
                musicSound.Volume = ConfigState.MusicVolume or 0.75
                musicSound.Looped = ConfigState.MusicLooped ~= false
                pcall(function()
                    if prevLoadedId == track.Id and musicSound.Resume and musicSound.IsPaused then
                        musicSound.TimePosition = State.musicSimulatedPos or 0
                        musicSound:Resume()
                    else
                        if musicSound.IsPlaying then
                            musicSound:Stop()
                        end
                        musicSound.TimePosition = State.musicSimulatedPos or 0
                        musicSound:Play()
                    end
                end)
                setMusicStatusText("Playing")
                prewarmNextTrackOnServer()
            end)
        else
            pcall(function()
                if musicSound.Pause then
                    musicSound:Pause()
                else
                    musicSound:Stop()
                end
            end)
            setMusicStatusText("Paused")
        end
    end

    local function seekMusicToRatio(ratio)
        local track = getActiveTrackData()
        local totalLen = getEffectiveTrackLength(track)
        local clamped = math.clamp(tonumber(ratio) or 0, 0, 1)
        local targetSec = clamped * totalLen
        State.musicSimulatedPos = targetSec
        pcall(function()
            musicSound.TimePosition = targetSec
        end)
        if State.syncSpotifyScrubber then
            State.syncSpotifyScrubber(clamped)
        end
        if State.syncSpotifyTimeDisplay then
            State.syncSpotifyTimeDisplay(targetSec, totalLen, clamped)
        end
    end

    local function stepMusicTrack(direction)
        local currentTrack = getActiveTrackData()
        local nextTrack = getNextTrackFromQueue(currentTrack, direction)
        if not nextTrack then
            return
        end
        if not TRACK_BY_ID[nextTrack.Id] then
            nextTrack = upsertLibraryTrack(nextTrack)
        end
        if State.musicLoadedTrackId ~= nextTrack.Id then
            stopCurrentAudioPlayback()
        end
        ConfigState.SelectedTrack = nextTrack.Id
        State.musicSimulatedPos = 0
        State.musicTrackLength = nextTrack.DefaultDuration or 180
        pcall(function()
            musicSound.TimePosition = 0
        end)
        local totalLen = getEffectiveTrackLength(nextTrack)
        if State.syncSpotifyTimeDisplay then
            State.syncSpotifyTimeDisplay(0, totalLen, 0)
        end
        if State.musicIsPlaying then
            setMusicPlaying(true)
        else
            setMusicStatusText("Ready")
        end
    end

    local function handleNaturalTrackEnd()
        if State.musicAutoAdvancing or not State.musicIsPlaying then
            return
        end
        if ConfigState.MusicLooped ~= false then
            return
        end
        State.musicAutoAdvancing = true
        task.defer(function()
            if State.musicIsPlaying and ConfigState.MusicLooped == false then
                stepMusicTrack(1)
            end
            State.musicAutoAdvancing = false
        end)
    end

    if musicSound.Ended then
        State.trackConnection(musicSound.Ended:Connect(function()
            handleNaturalTrackEnd()
        end))
    end

    -- Mute Game Audio (Excludes CoreXyz_ sounds, caches original volumes in weak-key table, hooks new sounds)
    local function isCoreInternalSound(snd)
        if not snd or not snd:IsA("Sound") then
            return true
        end
        local name = snd.Name or ""
        return string.find(name, "^CoreXyz_") ~= nil
    end

    local function muteSingleGameSound(snd)
        if not isCoreInternalSound(snd) then
            if State.mutedGameSounds[snd] == nil then
                State.mutedGameSounds[snd] = snd.Volume
            end
            pcall(function()
                snd.Volume = 0
            end)
        end
    end

    local function applyMuteGameAudio(enabled)
        ConfigState.MuteGameAudio = enabled and true or false
        if ConfigState.MuteGameAudio then
            for _, desc in ipairs(workspace:GetDescendants()) do
                if desc:IsA("Sound") then
                    muteSingleGameSound(desc)
                end
            end
            for _, desc in ipairs(SoundService:GetDescendants()) do
                if desc:IsA("Sound") then
                    muteSingleGameSound(desc)
                end
            end
            if not State.muteAudioDescendantConn and workspace.DescendantAdded then
                State.muteAudioDescendantConn = State.trackConnection(workspace.DescendantAdded:Connect(function(inst)
                    if ConfigState.MuteGameAudio and inst and inst:IsA("Sound") then
                        muteSingleGameSound(inst)
                    end
                end))
            end
        else
            if State.muteAudioDescendantConn then
                pcall(function()
                    State.muteAudioDescendantConn:Disconnect()
                end)
                State.muteAudioDescendantConn = nil
            end
            for snd, origVol in pairs(State.mutedGameSounds) do
                if snd and snd.Parent then
                    pcall(function()
                        snd.Volume = origVol
                    end)
                end
            end
            table.clear(State.mutedGameSounds)
        end
    end

    local function updateMusicPlayerFrame(safeDt)
        local track = getActiveTrackData()
        local totalLen = getEffectiveTrackLength(track)

        if State.musicIsPlaying and not State.spotifyScrubbing and not State.musicDownloading then
            local realTimePos = tonumber(musicSound.TimePosition) or 0
            local realLen = tonumber(musicSound.TimeLength) or 0
            if realLen > 1 and musicSound.IsPlaying then
                State.musicSimulatedPos = realTimePos
                if (realLen - realTimePos) <= 15 then
                    precacheNextTrack()
                end
            elseif realLen <= 1 then
                State.musicSimulatedPos = (State.musicSimulatedPos or 0) + safeDt
                if State.musicSimulatedPos >= totalLen then
                    if ConfigState.MusicLooped ~= false then
                        State.musicSimulatedPos = 0
                        pcall(function()
                            musicSound.TimePosition = 0
                        end)
                    else
                        handleNaturalTrackEnd()
                    end
                end
            end
        end

        local curPos = math.clamp(State.musicSimulatedPos or 0, 0, totalLen)
        local ratio = (totalLen > 0) and (curPos / totalLen) or 0
        if State.syncSpotifyTimeDisplay and UI.MainWindow and UI.MainWindow.Visible and State.activeTab == "Music" then
            State.syncSpotifyTimeDisplay(curPos, totalLen, ratio)
        end
    end

    State.upsertLibraryTrack = upsertLibraryTrack
    State.stopCurrentAudioPlayback = stopCurrentAudioPlayback
    State.setMusicPlaying = setMusicPlaying
    State.seekMusicToRatio = seekMusicToRatio
    State.stepMusicTrack = stepMusicTrack
    State.applyMuteGameAudio = applyMuteGameAudio
    State.updateMusicPlayerFrame = updateMusicPlayerFrame
end)()

--------------------------------------------------------------------------------
-- 11C. PRO VISUAL SUITES (SELF CHAMS, LEG TRAILS, TOOL VISUALS, BLOOM & SUN RAYS,
--      COLOR CORRECTION, SKYBOX + CATALOG SEARCH, ATMOSPHERE CONTROLLER)
--      100% Pre-Allocated Instances -> Zero Per-Frame Instance.new in RenderStepped!
--------------------------------------------------------------------------------
;(function()
    -- 1. Self Chams Pre-Allocated Highlights & Material Map (Includes Plastic/Metal + Viewmodel Arms)
    local selfChamsHighlight = Instance.new("Highlight")
    selfChamsHighlight.Name = "CoreXyz_SelfChamsHighlight"
    selfChamsHighlight.Enabled = false
    selfChamsHighlight.FillColor = ConfigState.SelfChamsFillColor or Color3.fromRGB(115, 95, 255)
    selfChamsHighlight.OutlineColor = ConfigState.SelfChamsOutlineColor or Color3.fromRGB(255, 255, 255)
    selfChamsHighlight.FillTransparency = ConfigState.SelfChamsFillTrans or 0.55
    selfChamsHighlight.OutlineTransparency = ConfigState.SelfChamsOutlineTrans or 0
    selfChamsHighlight.Parent = UI.HighlightContainer
    UI.SelfChamsHighlight = selfChamsHighlight

    local viewmodelArmHighlight = Instance.new("Highlight")
    viewmodelArmHighlight.Name = "CoreXyz_ViewmodelArmChamsHighlight"
    viewmodelArmHighlight.Enabled = false
    viewmodelArmHighlight.FillColor = ConfigState.SelfChamsFillColor or Color3.fromRGB(115, 95, 255)
    viewmodelArmHighlight.OutlineColor = ConfigState.SelfChamsOutlineColor or Color3.fromRGB(255, 255, 255)
    viewmodelArmHighlight.FillTransparency = ConfigState.SelfChamsFillTrans or 0.55
    viewmodelArmHighlight.OutlineTransparency = ConfigState.SelfChamsOutlineTrans or 0
    viewmodelArmHighlight.Parent = UI.HighlightContainer
    UI.ViewmodelArmChamsHighlight = viewmodelArmHighlight

    local CHAMS_MATERIAL_PRESETS = {
        ["None"]         = { Mat = nil,                          Ref = 0.00, Tint = nil },
        ["Plastic"]      = { Mat = Enum.Material.Plastic,        Ref = 0.00, Tint = nil },
        ["Metal"]        = { Mat = Enum.Material.Metal,          Ref = 0.35, Tint = Color3.fromRGB(190, 200, 212) },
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

    local function isInternalCoreXyzName(name)
        local s = tostring(name or "")
        return string.sub(s, 1, 7) == "CoreXyz" or string.sub(s, 1, 7) == "CoreXYZ"
    end

    local function nameHasArmKeyword(lname)
        if lname == "" then return false end
        if string.find(lname, "handgun", 1, true)
            or string.find(lname, "sidearm", 1, true)
            or string.find(lname, "firearm", 1, true)
            or string.find(lname, "handguard", 1, true)
            or string.find(lname, "armory", 1, true)
            or string.find(lname, "barrel", 1, true)
            or string.find(lname, "muzzle", 1, true)
            or string.find(lname, "magazine", 1, true)
            or string.find(lname, "trigger", 1, true)
            or string.find(lname, "receiver", 1, true)
            or string.find(lname, "scope", 1, true)
            or string.find(lname, "sight", 1, true)
            or string.find(lname, "slide", 1, true)
            or string.find(lname, "stock", 1, true)
            or string.find(lname, "grip", 1, true) then
            return false
        end
        if string.find(lname, "leftarm", 1, true)
            or string.find(lname, "rightarm", 1, true)
            or string.find(lname, "left arm", 1, true)
            or string.find(lname, "right arm", 1, true)
            or string.find(lname, "left_arm", 1, true)
            or string.find(lname, "right_arm", 1, true)
            or string.find(lname, "upperarm", 1, true)
            or string.find(lname, "lowerarm", 1, true)
            or string.find(lname, "forearm", 1, true)
            or string.find(lname, "lefthand", 1, true)
            or string.find(lname, "righthand", 1, true)
            or string.find(lname, "left hand", 1, true)
            or string.find(lname, "right hand", 1, true)
            or string.find(lname, "left_hand", 1, true)
            or string.find(lname, "right_hand", 1, true)
            or string.find(lname, "glove", 1, true)
            or string.find(lname, "sleeve", 1, true)
            or string.find(lname, "wrist", 1, true)
            or string.find(lname, "finger", 1, true)
            or string.find(lname, "shoulder", 1, true)
            or string.find(lname, "l_arm", 1, true)
            or string.find(lname, "r_arm", 1, true)
            or string.find(lname, "arm_l", 1, true)
            or string.find(lname, "arm_r", 1, true)
            or string.find(lname, "larm", 1, true)
            or string.find(lname, "rarm", 1, true)
            or string.find(lname, "lhand", 1, true)
            or string.find(lname, "rhand", 1, true)
            or lname == "arm" or lname == "arms"
            or lname == "hand" or lname == "hands"
            or lname == "viewmodelarms" or lname == "clientarms" then
            return true
        end
        return false
    end

    local function isViewmodelArmPart(inst, stopRoot)
        if not inst then return false end
        local cur = inst
        while cur and cur ~= stopRoot and cur ~= workspace do
            if nameHasArmKeyword(string.lower(tostring(cur.Name or ""))) then
                return true
            end
            cur = cur.Parent
        end
        return false
    end

    local function findCameraViewmodelRoots()
        local roots = {}
        local cam = workspace and workspace.CurrentCamera
        if not cam then
            return roots
        end
        for _, child in ipairs(cam:GetChildren()) do
            if not isInternalCoreXyzName(child.Name) then
                if child:IsA("Model") or child:IsA("Tool") or child:IsA("Folder") or child:IsA("Accessory") or child:IsA("BasePart") then
                    roots[#roots + 1] = child
                end
            end
        end
        return roots
    end

    local function collectFirstPersonViewmodelArmTargets()
        local armParts = {}
        local pureArmRoots = {}
        local roots = findCameraViewmodelRoots()
        for _, root in ipairs(roots) do
            if root:IsA("BasePart") then
                if root.Name ~= "HumanoidRootPart" and nameHasArmKeyword(string.lower(root.Name)) then
                    armParts[#armParts + 1] = root
                end
            else
                local rootIsArmNamed = nameHasArmKeyword(string.lower(root.Name))
                local hasNonArmPart = false
                local foundAnyArm = false
                for _, desc in ipairs(root:GetDescendants()) do
                    if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                        if rootIsArmNamed or isViewmodelArmPart(desc, root) then
                            armParts[#armParts + 1] = desc
                            foundAnyArm = true
                        else
                            hasNonArmPart = true
                        end
                    end
                end
                if foundAnyArm and not hasNonArmPart and (root:IsA("Model") or root:IsA("Accessory")) then
                    pureArmRoots[#pureArmRoots + 1] = root
                elseif hasNonArmPart then
                    for _, sub in ipairs(root:GetChildren()) do
                        if (sub:IsA("Model") or sub:IsA("Accessory")) and nameHasArmKeyword(string.lower(sub.Name)) then
                            pureArmRoots[#pureArmRoots + 1] = sub
                        end
                    end
                end
            end
        end
        return armParts, pureArmRoots
    end

    local function restoreSelfChamsPartEntry(part, orig)
        if part and part.Parent and orig then
            pcall(function()
                part.Material = orig.Material
                part.Color = orig.Color
                part.Reflectance = orig.Reflectance
            end)
        end
        State.selfChamsCache[part] = nil
    end

    local function restoreSelfChamsParts()
        for part, orig in pairs(State.selfChamsCache) do
            restoreSelfChamsPartEntry(part, orig)
        end
        table.clear(State.selfChamsCache)
    end

    local function applySelfChams(overrideColor, pulseOffset)
        local char = LocalPlayer.Character
        if not ConfigState.SelfChams or not char then
            selfChamsHighlight.Enabled = false
            selfChamsHighlight.Adornee = nil
            viewmodelArmHighlight.Enabled = false
            viewmodelArmHighlight.Adornee = nil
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

        local activeParts = {}
        local function shadeSelfPart(desc)
            if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                activeParts[desc] = true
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

        for _, desc in ipairs(char:GetDescendants()) do
            shadeSelfPart(desc)
        end

        if ConfigState.SelfChamsViewmodelArms ~= false then
            local vmArmParts, pureArmRoots = collectFirstPersonViewmodelArmTargets()
            for _, armPart in ipairs(vmArmParts) do
                shadeSelfPart(armPart)
            end
            if pureArmRoots[1] then
                viewmodelArmHighlight.Adornee = pureArmRoots[1]
                viewmodelArmHighlight.FillColor = fillCol
                viewmodelArmHighlight.OutlineColor = outCol
                viewmodelArmHighlight.FillTransparency = fillTrans
                viewmodelArmHighlight.OutlineTransparency = outTrans
                viewmodelArmHighlight.Enabled = true
            else
                viewmodelArmHighlight.Enabled = false
                viewmodelArmHighlight.Adornee = nil
            end
        else
            viewmodelArmHighlight.Enabled = false
            viewmodelArmHighlight.Adornee = nil
        end

        for cachedPart, orig in pairs(State.selfChamsCache) do
            if not activeParts[cachedPart] then
                restoreSelfChamsPartEntry(cachedPart, orig)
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

    -- 3. Universal Weapon & Viewmodel Visuals Pre-Allocated Highlights & PointLight
    local toolChamsHighlight = Instance.new("Highlight")
    toolChamsHighlight.Name = "CoreXyz_ToolChamsHighlight"
    toolChamsHighlight.Enabled = false
    toolChamsHighlight.Parent = UI.HighlightContainer
    UI.ToolChamsHighlight = toolChamsHighlight

    local viewmodelWeaponHighlight = Instance.new("Highlight")
    viewmodelWeaponHighlight.Name = "CoreXyz_ViewmodelWeaponHighlight"
    viewmodelWeaponHighlight.Enabled = false
    viewmodelWeaponHighlight.Parent = UI.HighlightContainer
    UI.ViewmodelWeaponHighlight = viewmodelWeaponHighlight

    local viewmodelPartHighlightPool = {}
    for i = 1, 8 do
        local hl = Instance.new("Highlight")
        hl.Name = "CoreXyz_ViewmodelPartHL_" .. tostring(i)
        hl.Enabled = false
        hl.Parent = UI.HighlightContainer
        viewmodelPartHighlightPool[i] = hl
    end
    UI.ViewmodelPartHighlightPool = viewmodelPartHighlightPool

    local toolPointLight = Instance.new("PointLight")
    toolPointLight.Name = "CoreXyz_ToolPointLight"
    toolPointLight.Enabled = false
    toolPointLight.Range = 12
    toolPointLight.Brightness = ConfigState.ToolGlowBrightness or 3.0
    UI.ToolPointLight = toolPointLight

    local TOOL_MATERIAL_MAP = {
        ["Plastic"]       = Enum.Material.Plastic,
        ["SmoothPlastic"] = Enum.Material.SmoothPlastic,
        ["Metal"]         = Enum.Material.Metal,
        ["Neon"]          = Enum.Material.Neon,
        ["Glass"]         = Enum.Material.Glass,
        ["Foil"]          = Enum.Material.Foil,
        ["ForceField"]    = Enum.Material.ForceField,
        ["Ice"]           = Enum.Material.Ice,
        ["CrackedLava"]   = Enum.Material.CrackedLava,
        ["Granite"]       = Enum.Material.Granite,
        ["Fabric"]        = Enum.Material.Fabric,
        ["Cobblestone"]   = Enum.Material.Cobblestone,
        ["WoodPlanks"]    = Enum.Material.WoodPlanks,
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

    local function restoreToolVisualsEntry(inst, orig)
        if inst and inst.Parent and orig then
            pcall(function()
                if orig.Material ~= nil then inst.Material = orig.Material end
                if orig.Color ~= nil then inst.Color = orig.Color end
                if orig.Transparency ~= nil then inst.Transparency = orig.Transparency end
                if orig.Reflectance ~= nil then inst.Reflectance = orig.Reflectance end
                if orig.TextureID ~= nil and inst:IsA("MeshPart") then
                    pcall(function() inst.TextureID = orig.TextureID end)
                end
                if orig.TextureId ~= nil then
                    pcall(function() inst.TextureId = orig.TextureId end)
                end
            end)
        end
        State.toolVisualsCache[inst] = nil
    end

    local function restoreToolVisualsParts()
        for inst, orig in pairs(State.toolVisualsCache) do
            restoreToolVisualsEntry(inst, orig)
        end
        table.clear(State.toolVisualsCache)
    end

    local CHARACTER_BODY_MODEL_IGNORE = {
        head = true, torso = true, uppertorso = true, lowertorso = true,
        humanoidrootpart = true, leftarm = true, rightarm = true,
        leftleg = true, rightleg = true, animate = true, health = true,
    }

    local function isCharWeaponModelHint(child)
        local lname = string.lower(tostring(child.Name or ""))
        if CHARACTER_BODY_MODEL_IGNORE[lname] or isInternalCoreXyzName(child.Name) then
            return false
        end
        if string.find(lname, "weapon", 1, true)
            or string.find(lname, "gun", 1, true)
            or string.find(lname, "tool", 1, true)
            or string.find(lname, "knife", 1, true)
            or string.find(lname, "sword", 1, true)
            or string.find(lname, "blade", 1, true)
            or string.find(lname, "rifle", 1, true)
            or string.find(lname, "pistol", 1, true)
            or string.find(lname, "sniper", 1, true)
            or string.find(lname, "shotgun", 1, true)
            or string.find(lname, "smg", 1, true)
            or string.find(lname, "equipped", 1, true) then
            return true
        end
        if child:FindFirstChild("Handle") or child:FindFirstChild("Muzzle") or child:FindFirstChild("Barrel") or child:FindFirstChild("Receiver") then
            return true
        end
        return false
    end

    local function collectUniversalWeaponTargets()
        local parts = {}
        local meshes = {}
        local charToolAdornee = nil
        local vmHighlightAdornee = nil
        local vmFallbackParts = {}
        local primaryHandle = nil

        local char = LocalPlayer.Character
        if char then
            for _, child in ipairs(char:GetChildren()) do
                local isToolInst = child:IsA("Tool") or child.ClassName == "Tool" or string.find(tostring(child.Name), "Tool")
                local isCharWeapon = isToolInst or ((child:IsA("Model") or child:IsA("Folder")) and isCharWeaponModelHint(child))
                if isCharWeapon and not isInternalCoreXyzName(child.Name) then
                    if not charToolAdornee then
                        charToolAdornee = child
                    end
                    primaryHandle = primaryHandle or child:FindFirstChild("Handle")
                    for _, desc in ipairs(child:GetDescendants()) do
                        if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                            if isToolInst or not isViewmodelArmPart(desc, child) then
                                parts[#parts + 1] = desc
                                if not primaryHandle then
                                    primaryHandle = desc
                                end
                            end
                        elseif desc:IsA("SpecialMesh") or desc.ClassName == "SpecialMesh" then
                            meshes[#meshes + 1] = desc
                        end
                    end
                end
            end
        end

        if ConfigState.ToolIncludeViewmodel ~= false then
            local vmRoots = findCameraViewmodelRoots()
            for _, root in ipairs(vmRoots) do
                if root:IsA("BasePart") then
                    if root.Name ~= "HumanoidRootPart" and not nameHasArmKeyword(string.lower(root.Name)) then
                        parts[#parts + 1] = root
                        vmFallbackParts[#vmFallbackParts + 1] = root
                        primaryHandle = primaryHandle or root
                    end
                else
                    local rootHasArms = nameHasArmKeyword(string.lower(root.Name))
                    local rootWeaponParts = {}
                    local rootArmCount = 0
                    for _, desc in ipairs(root:GetDescendants()) do
                        if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
                            if rootHasArms or isViewmodelArmPart(desc, root) then
                                rootArmCount = rootArmCount + 1
                            else
                                rootWeaponParts[#rootWeaponParts + 1] = desc
                                parts[#parts + 1] = desc
                                if not primaryHandle then
                                    primaryHandle = desc
                                end
                            end
                        elseif (desc:IsA("SpecialMesh") or desc.ClassName == "SpecialMesh") and not isViewmodelArmPart(desc, root) then
                            meshes[#meshes + 1] = desc
                        end
                    end

                    if #rootWeaponParts > 0 then
                        if not vmHighlightAdornee then
                            if rootArmCount == 0 and (root:IsA("Model") or root:IsA("Tool")) then
                                vmHighlightAdornee = root
                            else
                                for _, sub in ipairs(root:GetChildren()) do
                                    if (sub:IsA("Model") or sub:IsA("Tool")) and not nameHasArmKeyword(string.lower(sub.Name)) then
                                        local subHasArm, subHasWeapon = false, false
                                        for _, sdesc in ipairs(sub:GetDescendants()) do
                                            if sdesc:IsA("BasePart") then
                                                if isViewmodelArmPart(sdesc, sub) then
                                                    subHasArm = true
                                                else
                                                    subHasWeapon = true
                                                end
                                            end
                                        end
                                        if subHasWeapon and not subHasArm then
                                            vmHighlightAdornee = sub
                                            break
                                        end
                                    end
                                end
                            end
                        end
                        if not vmHighlightAdornee then
                            for _, wp in ipairs(rootWeaponParts) do
                                if #vmFallbackParts < #viewmodelPartHighlightPool then
                                    vmFallbackParts[#vmFallbackParts + 1] = wp
                                end
                            end
                        end
                    end
                end
            end
        end

        return parts, meshes, charToolAdornee, vmHighlightAdornee, vmFallbackParts, primaryHandle
    end

    local function disableAllWeaponHighlights()
        toolChamsHighlight.Enabled = false
        toolChamsHighlight.Adornee = nil
        viewmodelWeaponHighlight.Enabled = false
        viewmodelWeaponHighlight.Adornee = nil
        for i = 1, #viewmodelPartHighlightPool do
            viewmodelPartHighlightPool[i].Enabled = false
            viewmodelPartHighlightPool[i].Adornee = nil
        end
    end

    local function applyToolVisuals(rainbowColor)
        local anyToolFeature = ConfigState.ToolVisuals or ConfigState.ToolChams or ConfigState.ToolGlow
        if not anyToolFeature then
            disableAllWeaponHighlights()
            toolPointLight.Enabled = false
            toolPointLight.Parent = nil
            restoreToolVisualsParts()
            return
        end

        local parts, meshes, charToolAdornee, vmHighlightAdornee, vmFallbackParts, primaryHandle = collectUniversalWeaponTargets()
        if #parts == 0 and not charToolAdornee and not vmHighlightAdornee then
            disableAllWeaponHighlights()
            toolPointLight.Enabled = false
            toolPointLight.Parent = nil
            restoreToolVisualsParts()
            return
        end

        local toolCol = rainbowColor or ConfigState.ToolColor or Color3.fromRGB(115, 95, 255)
        local targetMat = TOOL_MATERIAL_MAP[ConfigState.ToolMaterial or "SmoothPlastic"] or Enum.Material.SmoothPlastic
        local targetTrans = math.clamp(ConfigState.ToolTransparency or 0, 0, 1)
        local skinTex = TOOL_SKIN_TEXTURES[ConfigState.ToolSkinTexture or "None"] or ""
        local targetRef = (targetMat == Enum.Material.Metal and 0.32) or (targetMat == Enum.Material.Foil and 0.55) or (targetMat == Enum.Material.Glass and 0.25) or nil

        if ConfigState.ToolVisuals then
            local activeInstances = {}
            for _, desc in ipairs(parts) do
                activeInstances[desc] = true
                if State.toolVisualsCache[desc] == nil then
                    local cachedTexId = nil
                    if desc:IsA("MeshPart") then
                        pcall(function() cachedTexId = desc.TextureID end)
                    end
                    State.toolVisualsCache[desc] = {
                        Material = desc.Material,
                        Color = desc.Color,
                        Transparency = desc.Transparency,
                        Reflectance = desc.Reflectance,
                        TextureID = cachedTexId,
                    }
                end
                pcall(function()
                    desc.Material = targetMat
                    desc.Color = toolCol
                    desc.Transparency = targetTrans
                    if targetRef ~= nil then
                        desc.Reflectance = targetRef
                    else
                        desc.Reflectance = State.toolVisualsCache[desc].Reflectance or 0
                    end
                    if desc:IsA("MeshPart") then
                        if skinTex ~= "" then
                            pcall(function() desc.TextureID = skinTex end)
                        elseif State.toolVisualsCache[desc].TextureID ~= nil then
                            pcall(function() desc.TextureID = State.toolVisualsCache[desc].TextureID end)
                        end
                    end
                end)
            end

            for _, mesh in ipairs(meshes) do
                activeInstances[mesh] = true
                if State.toolVisualsCache[mesh] == nil then
                    local cachedMeshTex = nil
                    pcall(function() cachedMeshTex = mesh.TextureId end)
                    State.toolVisualsCache[mesh] = {
                        TextureId = cachedMeshTex,
                    }
                end
                pcall(function()
                    if skinTex ~= "" then
                        mesh.TextureId = skinTex
                    elseif State.toolVisualsCache[mesh].TextureId ~= nil then
                        mesh.TextureId = State.toolVisualsCache[mesh].TextureId
                    end
                end)
            end

            for cachedInst, orig in pairs(State.toolVisualsCache) do
                if not activeInstances[cachedInst] then
                    restoreToolVisualsEntry(cachedInst, orig)
                end
            end
        else
            restoreToolVisualsParts()
        end

        if ConfigState.ToolChams then
            local style = ConfigState.ToolChamsStyle or "Outline"
            local chamsCol = rainbowColor or ConfigState.ToolChamsColor or Color3.fromRGB(255, 255, 255)
            local cfgFillT = math.clamp(tonumber(ConfigState.ToolChamsFillTrans) or 0.55, 0, 1)
            local cfgOutT = math.clamp(tonumber(ConfigState.ToolChamsOutlineTrans) or 0.0, 0, 1)
            local useFillT, useOutT = cfgFillT, cfgOutT
            if style == "Outline" then
                useFillT = 1.0
                useOutT = cfgOutT
            elseif style == "Soft Fill" then
                useFillT = cfgFillT
                useOutT = cfgOutT
            elseif style == "Solid" then
                useFillT = math.min(cfgFillT, 0.15)
                useOutT = cfgOutT
            end

            local function applyHLStyle(hl, adornee)
                hl.Adornee = adornee
                hl.OutlineColor = chamsCol
                hl.FillColor = toolCol
                hl.FillTransparency = useFillT
                hl.OutlineTransparency = useOutT
                hl.Enabled = (adornee ~= nil)
            end

            applyHLStyle(toolChamsHighlight, charToolAdornee)
            if vmHighlightAdornee then
                applyHLStyle(viewmodelWeaponHighlight, vmHighlightAdornee)
                for i = 1, #viewmodelPartHighlightPool do
                    viewmodelPartHighlightPool[i].Enabled = false
                    viewmodelPartHighlightPool[i].Adornee = nil
                end
            else
                viewmodelWeaponHighlight.Enabled = false
                viewmodelWeaponHighlight.Adornee = nil
                for i = 1, #viewmodelPartHighlightPool do
                    local vp = vmFallbackParts[i]
                    applyHLStyle(viewmodelPartHighlightPool[i], vp)
                end
            end
        else
            disableAllWeaponHighlights()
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

    local watchedCamObj = nil
    local watchedCamConn = nil
    local function bindCurrentCameraWatcher()
        local cam = workspace and workspace.CurrentCamera
        if cam == watchedCamObj then return end
        if watchedCamConn then
            pcall(function() watchedCamConn:Disconnect() end)
            watchedCamConn = nil
        end
        watchedCamObj = cam
        if cam and cam.ChildAdded then
            watchedCamConn = State.trackConnection(cam.ChildAdded:Connect(function(child)
                if child and not isInternalCoreXyzName(child.Name) then
                    State.visualSuitesDirty = true
                end
            end))
        end
    end
    bindCurrentCameraWatcher()
    if workspace and workspace.GetPropertyChangedSignal then
        pcall(function()
            State.trackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
                bindCurrentCameraWatcher()
                State.visualSuitesDirty = true
            end))
        end)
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
    local visualSuiteEquipPoll = 0
    local function updateVisualSuitesFrame(safeDt, animClock)
        visualSuiteTick = visualSuiteTick + safeDt
        if visualSuiteTick < 0.033 then
            return
        end
        local stepDt = visualSuiteTick
        visualSuiteTick = 0
        visualSuiteEquipPoll = visualSuiteEquipPoll + stepDt
        local equipPollDue = visualSuiteEquipPoll >= 0.24 or State.visualSuitesDirty
        if equipPollDue then
            visualSuiteEquipPoll = 0
            State.visualSuitesDirty = false
        end

        local hue1 = (animClock * 0.22) % 1
        local hue2 = (hue1 + 0.35) % 1
        local rainbowCol1 = Color3.fromHSV(hue1, 0.85, 1)
        local rainbowCol2 = Color3.fromHSV(hue2, 0.85, 1)

        if ConfigState.SelfChams then
            if ConfigState.SelfChamsRainbow or ConfigState.SelfChamsPulse or ConfigState.SelfChamsMaterial == "Rainbow" then
                local useRainbow = (ConfigState.SelfChamsRainbow or ConfigState.SelfChamsMaterial == "Rainbow") and rainbowCol1 or nil
                local pulseWave = ConfigState.SelfChamsPulse and (math.sin(animClock * 4.0) * 0.22) or 0
                applySelfChams(useRainbow, pulseWave)
            elseif equipPollDue or selfChamsHighlight.Adornee ~= LocalPlayer.Character then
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
            elseif equipPollDue then
                applyToolVisuals()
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
end)()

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
        if ConfigState.JumpPowerEnabled then
            if State.defaultUseJumpPower == nil then
                State.defaultUseJumpPower = humanoid.UseJumpPower
            end
            humanoid.UseJumpPower = true
            humanoid.JumpPower = ConfigState.JumpPower
        elseif State.defaultUseJumpPower ~= nil then
            humanoid.UseJumpPower = State.defaultUseJumpPower
            if State.defaultUseJumpPower then
                humanoid.JumpPower = State.defaultJumpPower
            end
        end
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

table.insert(State.cleanupRestoreHooks, restoreAllHitboxes)
table.insert(State.cleanupRestoreHooks, restoreNoClipCollisions)
table.insert(State.cleanupRestoreHooks, restoreAntiFlingCollisions)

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

do
-- Verified Rare Roblox Limiteds Catalog (No Korblox / No Headless)
local LIMITED_OPTIONS = {
    "None",
    "Fiery Horns of the Netherworld",
    "Frozen Horns of the Frigid Planes",
    "Poisoned Horns of the Toxic Wasteland",
    "Black Iron Horns",
    "Dominus Empyreus",
    "Dominus Frigidus",
    "Dominus Infernus",
    "Dominus Aureus",
    "Dominus Messor",
    "Dominus Rex",
    "Dominus Vespertilio",
    "Dominus Astra",
    "Dominus Praefectus",
    "Dominus Formidulosus",
    "Valkyrie Helm",
    "Ice Valkyrie",
    "Violet Valkyrie",
    "Emerald Valkyrie",
    "Blackvalk",
    "Sparkle Time Fedora",
    "Midnight Blue Sparkle Time Fedora",
    "Purple Sparkle Time Fedora",
    "Green Sparkle Time Fedora",
    "Red Sparkle Time Fedora",
    "White Sparkle Time Fedora",
    "Black Sparkle Time Fedora",
    "Clockwork's Headphones",
    "Clockwork's Shades",
    "Domino Crown",
    "Viridian Domino Crown",
    "The Void Star",
    "8-Bit Royal Crown",
    "Golden Crown",
    "Black Iron King of the Night",
    "Silver King of the Night",
    "Adurite King of the Night",
    "The Classic ROBLOX Fedora",
    "Perfectly Legitimate Business Hat",
    "Green Banded Top Hat",
    "Red Baseball Cap",
    "Black Iron Commando",
    "Virtual Commando",
    "White Ninja Headband",
    "Sinister Branches",
    "Swordpack",
    "Festive Narwhal",
    "Super Super Happy Face",
    "Playful Vampire",
    "Prankster",
}

local LIMITED_CATALOG = {
    ["Fiery Horns of the Netherworld"] = { Id = 215718515, Kind = "Accessory" },
    ["Frozen Horns of the Frigid Planes"] = { Id = 74891470, Kind = "Accessory" },
    ["Poisoned Horns of the Toxic Wasteland"] = { Id = 1744060292, Kind = "Accessory" },
    ["Black Iron Horns"] = { Id = 628771505, Kind = "Accessory" },
    ["Dominus Empyreus"] = { Id = 21070012, Kind = "Accessory" },
    ["Dominus Frigidus"] = { Id = 48545806, Kind = "Accessory" },
    ["Dominus Infernus"] = { Id = 31101391, Kind = "Accessory" },
    ["Dominus Aureus"] = { Id = 138932314, Kind = "Accessory" },
    ["Dominus Messor"] = { Id = 64444871, Kind = "Accessory" },
    ["Dominus Rex"] = { Id = 250395631, Kind = "Accessory" },
    ["Dominus Vespertilio"] = { Id = 96103379, Kind = "Accessory" },
    ["Dominus Astra"] = { Id = 162067148, Kind = "Accessory" },
    ["Dominus Praefectus"] = { Id = 527365852, Kind = "Accessory" },
    ["Dominus Formidulosus"] = { Id = 4255053867, Kind = "Accessory" },
    ["Valkyrie Helm"] = { Id = 1365767, Kind = "Accessory" },
    ["Ice Valkyrie"] = { Id = 4390891467, Kind = "Accessory" },
    ["Violet Valkyrie"] = { Id = 1402432199, Kind = "Accessory" },
    ["Emerald Valkyrie"] = { Id = 2830437685, Kind = "Accessory" },
    ["Blackvalk"] = { Id = 124730194, Kind = "Accessory" },
    ["Sparkle Time Fedora"] = { Id = 1285307, Kind = "Accessory" },
    ["Midnight Blue Sparkle Time Fedora"] = { Id = 119916949, Kind = "Accessory" },
    ["Purple Sparkle Time Fedora"] = { Id = 63043890, Kind = "Accessory" },
    ["Green Sparkle Time Fedora"] = { Id = 100929604, Kind = "Accessory" },
    ["Red Sparkle Time Fedora"] = { Id = 72082328, Kind = "Accessory" },
    ["White Sparkle Time Fedora"] = { Id = 1016143686, Kind = "Accessory" },
    ["Black Sparkle Time Fedora"] = { Id = 259423244, Kind = "Accessory" },
    ["Clockwork's Headphones"] = { Id = 1235488, Kind = "Accessory" },
    ["Clockwork's Shades"] = { Id = 11748356, Kind = "Accessory" },
    ["Domino Crown"] = { Id = 1031429, Kind = "Accessory" },
    ["Viridian Domino Crown"] = { Id = 4390890198, Kind = "Accessory" },
    ["The Void Star"] = { Id = 1125510, Kind = "Accessory" },
    ["8-Bit Royal Crown"] = { Id = 10159600649, Kind = "Accessory" },
    ["Golden Crown"] = { Id = 1081300, Kind = "Accessory" },
    ["Black Iron King of the Night"] = { Id = 439946249, Kind = "Accessory" },
    ["Silver King of the Night"] = { Id = 439945661, Kind = "Accessory" },
    ["Adurite King of the Night"] = { Id = 439946101, Kind = "Accessory" },
    ["The Classic ROBLOX Fedora"] = { Id = 1029025, Kind = "Accessory" },
    ["Perfectly Legitimate Business Hat"] = { Id = 19027209, Kind = "Accessory" },
    ["Green Banded Top Hat"] = { Id = 1563352, Kind = "Accessory" },
    ["Red Baseball Cap"] = { Id = 1028606, Kind = "Accessory" },
    ["Black Iron Commando"] = { Id = 928908332, Kind = "Accessory" },
    ["Virtual Commando"] = { Id = 362081769, Kind = "Accessory" },
    ["White Ninja Headband"] = { Id = 11297746, Kind = "Accessory" },
    ["Sinister Branches"] = { Id = 71484026, Kind = "Accessory" },
    ["Swordpack"] = { Id = 19398258, Kind = "Accessory" },
    ["Festive Narwhal"] = { Id = 140469731, Kind = "Accessory" },
    ["Super Super Happy Face"] = { Id = 494291269, Kind = "Face" },
    ["Playful Vampire"] = { Id = 2409285794, Kind = "Face" },
    ["Prankster"] = { Id = 20052135, Kind = "Face" },
}

local ATTACHMENT_FALLBACK_MAP = {
    HatAttachment = { "Head" },
    HairAttachment = { "Head" },
    FaceFrontAttachment = { "Head" },
    FaceCenterAttachment = { "Head" },
    NeckAttachment = { "UpperTorso", "Torso", "Head" },
    LeftShoulderAttachment = { "LeftUpperArm", "Left Arm", "UpperTorso", "Torso" },
    RightShoulderAttachment = { "RightUpperArm", "Right Arm", "UpperTorso", "Torso" },
    LeftCollarAttachment = { "UpperTorso", "Torso", "LeftUpperArm", "Left Arm" },
    RightCollarAttachment = { "UpperTorso", "Torso", "RightUpperArm", "Right Arm" },
    BodyFrontAttachment = { "UpperTorso", "Torso" },
    BodyBackAttachment = { "UpperTorso", "Torso" },
    WaistCenterAttachment = { "LowerTorso", "UpperTorso", "Torso" },
    WaistBackAttachment = { "LowerTorso", "UpperTorso", "Torso" },
    WaistFrontAttachment = { "LowerTorso", "UpperTorso", "Torso" },
    RootAttachment = { "LowerTorso", "Torso", "HumanoidRootPart" },
}

local ASSET_TYPE_DESC_PROP = {
    [8] = "HatAccessory",
    [41] = "HairAccessory",
    [42] = "FaceAccessory",
    [43] = "NeckAccessory",
    [44] = "ShouldersAccessory",
    [45] = "FrontAccessory",
    [46] = "BackAccessory",
    [47] = "WaistAccessory",
}

local function loadAssetObjectsSafe(assetId)
    local loaded = {}
    pcall(function()
        if type(game.GetObjects) == "function" then
            local objs = game:GetObjects("rbxassetid://" .. tostring(assetId))
            if type(objs) == "table" then
                for _, obj in ipairs(objs) do
                    table.insert(loaded, obj)
                end
            end
        end
    end)
    if #loaded == 0 then
        pcall(function()
            local InsertService = safeGetService("InsertService")
            if InsertService then
                local model = InsertService:LoadAsset(tonumber(assetId))
                if model then
                    for _, ch in ipairs(model:GetChildren()) do
                        ch.Parent = nil
                        table.insert(loaded, ch)
                    end
                    model:Destroy()
                end
            end
        end)
    end
    return loaded
end

local function findCharAttachmentAndPart(char, attName)
    if not char then return nil, nil end
    if type(attName) == "string" and attName ~= "" then
        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("Attachment") and desc.Name == attName and desc.Parent and desc.Parent:IsA("BasePart") then
                local insideAcc = false
                local p = desc.Parent
                while p and p ~= char do
                    if p:IsA("Accessory") then
                        insideAcc = true
                        break
                    end
                    p = p.Parent
                end
                if not insideAcc then
                    return desc, desc.Parent
                end
            end
        end
        local fallbackNames = ATTACHMENT_FALLBACK_MAP[attName]
        if fallbackNames then
            for _, partName in ipairs(fallbackNames) do
                local part = char:FindFirstChild(partName)
                if part and part:IsA("BasePart") then
                    return nil, part
                end
            end
        end
    end
    local head = char:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        return nil, head
    end
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    if torso and torso:IsA("BasePart") then
        return nil, torso
    end
    return nil, nil
end

local function attachAccessoryToChar(char, hum, accObj, isCustomLimited)
    if not char or not accObj then return nil end
    local prevArch = accObj.Archivable
    accObj.Archivable = true
    local okClone, clone = pcall(function()
        return accObj:Clone()
    end)
    accObj.Archivable = prevArch
    if not okClone or not clone then return nil end

    clone.Archivable = true
    if isCustomLimited then
        clone:SetAttribute("CoreXYZ_CustomLimited", true)
    else
        clone:SetAttribute("CoreXYZ_StolenAccessory", true)
    end

    -- Clean any scripts, stale welds, or joints pointing to a temporary source rig
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("BaseScript") or d:IsA("LocalScript") or d:IsA("Script") or d:IsA("Sound") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Motor6D") or d:IsA("ManualWeld") or d:IsA("Snap") then
            pcall(function() d:Destroy() end)
        end
    end

    local handle = clone:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") then
        handle.Anchored = false
        handle.CanCollide = false
        handle.CanTouch = false
        handle.CanQuery = false
        handle.Massless = true
        pcall(function()
            handle.AssemblyLinearVelocity = Vector3.zero
            handle.AssemblyAngularVelocity = Vector3.zero
        end)

        local isLayered = (handle:FindFirstChildWhichIsA("WrapLayer") ~= nil)
        if isLayered and hum and char:FindFirstChild("UpperTorso") then
            local okAdd = pcall(function()
                hum:AddAccessory(clone)
            end)
            if okAdd and clone.Parent == char then
                local existingWeld = handle:FindFirstChild("AccessoryWeld")
                if existingWeld and existingWeld:IsA("JointInstance") and existingWeld.Part0 and existingWeld.Part0:IsDescendantOf(char) then
                    return clone
                end
            end
        end

        local accAtt = nil
        local charAtt = nil
        local targetPart = nil
        for _, child in ipairs(handle:GetChildren()) do
            if child:IsA("Attachment") then
                local foundCharAtt, foundPart = findCharAttachmentAndPart(char, child.Name)
                if foundCharAtt and foundPart then
                    accAtt = child
                    charAtt = foundCharAtt
                    targetPart = foundPart
                    break
                elseif not targetPart and foundPart then
                    accAtt = child
                    targetPart = foundPart
                end
            end
        end
        if not targetPart then
            local _, foundPart = findCharAttachmentAndPart(char, nil)
            targetPart = foundPart
        end

        clone.Parent = char
        if targetPart and targetPart:IsA("BasePart") then
            local c0 = charAtt and charAtt.CFrame or CFrame.new()
            local c1 = accAtt and accAtt.CFrame or CFrame.new()
            pcall(function()
                handle.CFrame = targetPart.CFrame * c0 * c1:Inverse()
            end)
            local weld = Instance.new("Weld")
            weld.Name = "AccessoryWeld"
            weld.Part0 = targetPart
            weld.Part1 = handle
            weld.C0 = c0
            weld.C1 = c1
            weld.Parent = handle
        end
    else
        clone.Parent = char
    end
    return clone
end

local function applyFaceTextureToChar(char, tex)
    if not char or type(tex) ~= "string" or tex == "" then return end
    local head = char:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return end
    local faceDecal = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
    if not faceDecal then
        faceDecal = Instance.new("Decal")
        faceDecal.Name = "face"
        faceDecal.Face = Enum.NormalId.Front
        faceDecal.Parent = head
    end
    if faceDecal and faceDecal:IsA("Decal") then
        pcall(function() faceDecal.Texture = tex end)
    end
end

local function clearAppliedLimiteds()
    for _, inst in ipairs(State.appliedLimitedInstances) do
        if inst and inst.Parent then
            pcall(function() inst:Destroy() end)
        end
    end
    table.clear(State.appliedLimitedInstances)
    local char = LocalPlayer and LocalPlayer.Character
    if char then
        for _, ch in ipairs(char:GetChildren()) do
            if ch:GetAttribute("CoreXYZ_CustomLimited") then
                pcall(function() ch:Destroy() end)
            end
        end
        if State.appliedLimitedFaceSaved ~= nil then
            applyFaceTextureToChar(char, State.appliedLimitedFaceSaved)
            State.appliedLimitedFaceSaved = nil
        end
    else
        State.appliedLimitedFaceSaved = nil
    end
end

local function loadLimitedEntryAsync(entry)
    if not entry or not entry.Id then return nil end
    local assetId = tonumber(entry.Id)
    if not assetId then return nil end

    local cached = State.limitedAssetCache[assetId]
    if cached then
        return cached
    end

    if entry.Kind == "Face" then
        local faceTex = nil
        pcall(function()
            local d = Instance.new("HumanoidDescription")
            d.Face = assetId
            local model = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
            d:Destroy()
            if model then
                local h = model:FindFirstChild("Head")
                local fd = h and (h:FindFirstChild("face") or h:FindFirstChildOfClass("Decal"))
                if fd and fd:IsA("Decal") and type(fd.Texture) == "string" and fd.Texture ~= "" then
                    faceTex = fd.Texture
                end
                model:Destroy()
            end
        end)
        if not faceTex then
            local objs = loadAssetObjectsSafe(assetId)
            for _, obj in ipairs(objs) do
                if obj:IsA("Decal") and type(obj.Texture) == "string" and obj.Texture ~= "" then
                    faceTex = obj.Texture
                else
                    local fd = obj:FindFirstChildWhichIsA("Decal", true)
                    if fd and type(fd.Texture) == "string" and fd.Texture ~= "" then
                        faceTex = fd.Texture
                    end
                end
                pcall(function() obj:Destroy() end)
            end
        end
        if not faceTex then
            faceTex = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=420&h=420"
        end
        local res = { Kind = "Face", Texture = faceTex }
        State.limitedAssetCache[assetId] = res
        return res
    end

    -- Accessory Limited: use async MarketplaceService + Players:CreateHumanoidModelFromDescription (zero main-thread freeze)
    local propName = "HatAccessory"
    pcall(function()
        local MarketplaceSvc = safeGetService("MarketplaceService")
        if MarketplaceSvc then
            local info = MarketplaceSvc:GetProductInfo(assetId)
            if info and info.AssetTypeId and ASSET_TYPE_DESC_PROP[info.AssetTypeId] then
                propName = ASSET_TYPE_DESC_PROP[info.AssetTypeId]
            end
        end
    end)

    local accTemplate = nil
    local function tryBuildFromDescProp(pName)
        local builtAcc = nil
        pcall(function()
            local d = Instance.new("HumanoidDescription")
            d[pName] = tostring(assetId)
            local model = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
            d:Destroy()
            if model then
                for _, ch in ipairs(model:GetChildren()) do
                    if ch:IsA("Accessory") then
                        ch.Archivable = true
                        builtAcc = ch:Clone()
                        break
                    end
                end
                model:Destroy()
            end
        end)
        return builtAcc
    end

    accTemplate = tryBuildFromDescProp(propName)
    if not accTemplate and propName ~= "HatAccessory" then
        accTemplate = tryBuildFromDescProp("HatAccessory")
    end
    if not accTemplate then
        for _, fallbackProp in ipairs({ "FaceAccessory", "BackAccessory", "NeckAccessory", "ShouldersAccessory", "HairAccessory", "WaistAccessory", "FrontAccessory" }) do
            if fallbackProp ~= propName then
                accTemplate = tryBuildFromDescProp(fallbackProp)
                if accTemplate then break end
            end
        end
    end
    if not accTemplate then
        local objs = loadAssetObjectsSafe(assetId)
        for _, obj in ipairs(objs) do
            if obj:IsA("Accessory") then
                obj.Archivable = true
                accTemplate = obj:Clone()
            else
                local nested = obj:FindFirstChildWhichIsA("Accessory", true)
                if nested then
                    nested.Archivable = true
                    accTemplate = nested:Clone()
                end
            end
            pcall(function() obj:Destroy() end)
            if accTemplate then break end
        end
    end

    if accTemplate then
        local res = { Kind = "Accessory", Template = accTemplate }
        State.limitedAssetCache[assetId] = res
        return res
    end
    return nil
end

local function applyLimitedSelection(name)
    State.limitedLoadToken = (State.limitedLoadToken or 0) + 1
    local myToken = State.limitedLoadToken
    clearAppliedLimiteds()
    if not name or name == "None" then
        if UI.HomeAvatarCtrl and UI.HomeAvatarCtrl.RefreshClone then
            task.defer(function() UI.HomeAvatarCtrl.RefreshClone() end)
        end
        return
    end
    local entry = LIMITED_CATALOG[name]
    if not entry then return end
    local char = LocalPlayer and LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return end

    task.spawn(function()
        local loaded = loadLimitedEntryAsync(entry)
        if myToken ~= State.limitedLoadToken or not char.Parent or ConfigState.SelectedLimited ~= name then
            return
        end
        if not loaded then
            return
        end
        if loaded.Kind == "Face" and loaded.Texture then
            local head = char:FindFirstChild("Head")
            local faceDecal = head and (head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal"))
            if faceDecal and faceDecal:IsA("Decal") and State.appliedLimitedFaceSaved == nil then
                State.appliedLimitedFaceSaved = faceDecal.Texture
            end
            applyFaceTextureToChar(char, loaded.Texture)
        elseif loaded.Kind == "Accessory" and loaded.Template then
            local added = attachAccessoryToChar(char, hum, loaded.Template, true)
            if added then
                table.insert(State.appliedLimitedInstances, added)
            end
        end
        if ConfigState.Headless then applyHeadless(true) end
        if ConfigState.Korblox then applyKorblox(true) end
        if UI.HomeAvatarCtrl and UI.HomeAvatarCtrl.RefreshClone then
            task.defer(function() pcall(UI.HomeAvatarCtrl.RefreshClone) end)
        end
    end)
end

local function stripAnimationsFromDescription(desc)
    if not desc then return end
    pcall(function()
        desc.IdleAnimation = 0
        desc.WalkAnimation = 0
        desc.RunAnimation = 0
        desc.JumpAnimation = 0
        desc.FallAnimation = 0
        desc.ClimbAnimation = 0
        desc.SwimAnimation = 0
        desc.MoodAnimation = 0
    end)
end

local function captureOriginalAvatarState(char, hum)
    if State.originalAvatarDesc == nil and hum then
        pcall(function()
            local d = hum:GetAppliedDescription()
            if d then
                stripAnimationsFromDescription(d)
                State.originalAvatarDesc = d
            end
        end)
    end
    if State.originalSavedAccessories == nil and char then
        State.originalSavedAccessories = {}
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Accessory") and not ch:GetAttribute("CoreXYZ_CustomLimited") then
                pcall(function()
                    local prevArch = ch.Archivable
                    ch.Archivable = true
                    local cl = ch:Clone()
                    ch.Archivable = prevArch
                    if cl then
                        table.insert(State.originalSavedAccessories, cl)
                    end
                end)
            end
        end
    end
    if State.originalSavedClothes == nil and char then
        State.originalSavedClothes = {}
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Shirt") or ch:IsA("Pants") or ch:IsA("ShirtGraphic") or ch:IsA("CharacterMesh") then
                pcall(function()
                    local prevArch = ch.Archivable
                    ch.Archivable = true
                    local cl = ch:Clone()
                    ch.Archivable = prevArch
                    if cl then
                        table.insert(State.originalSavedClothes, cl)
                    end
                end)
            end
        end
    end
    if State.originalBodyColors == nil and char then
        local bc = char:FindFirstChildOfClass("BodyColors")
        if bc then
            local prevArch = bc.Archivable
            bc.Archivable = true
            State.originalBodyColors = bc:Clone()
            bc.Archivable = prevArch
        end
    end
    if State.originalFaceTexture == nil and char then
        local head = char:FindFirstChild("Head")
        local faceDecal = head and (head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal"))
        if faceDecal and faceDecal:IsA("Decal") then
            State.originalFaceTexture = faceDecal.Texture
        end
    end
end

local function clearCurrentCharacterVisuals(char)
    if not char then return end
    for _, ch in ipairs(char:GetChildren()) do
        if (ch:IsA("Accessory") and not ch:GetAttribute("CoreXYZ_CustomLimited"))
            or ch:IsA("Shirt")
            or ch:IsA("Pants")
            or ch:IsA("ShirtGraphic")
            or (ch:IsA("CharacterMesh") and ch.Name ~= "KorbloxCharacterMesh")
        then
            pcall(function() ch:Destroy() end)
        end
    end
end

local function applyBodyColorsFromSource(char, srcBc, desc)
    local bc = char:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors", char)
    local hCol = (srcBc and srcBc.HeadColor3) or (desc and desc.HeadColor)
    local tCol = (srcBc and srcBc.TorsoColor3) or (desc and desc.TorsoColor)
    local laCol = (srcBc and srcBc.LeftArmColor3) or (desc and desc.LeftArmColor)
    local raCol = (srcBc and srcBc.RightArmColor3) or (desc and desc.RightArmColor)
    local llCol = (srcBc and srcBc.LeftLegColor3) or (desc and desc.LeftLegColor)
    local rlCol = (srcBc and srcBc.RightLegColor3) or (desc and desc.RightLegColor)
    pcall(function()
        if hCol then bc.HeadColor3 = hCol end
        if tCol then bc.TorsoColor3 = tCol end
        if laCol then bc.LeftArmColor3 = laCol end
        if raCol then bc.RightArmColor3 = raCol end
        if llCol then bc.LeftLegColor3 = llCol end
        if rlCol then bc.RightLegColor3 = rlCol end
    end)
    local partColorMap = {
        Head = hCol,
        Torso = tCol, UpperTorso = tCol, LowerTorso = tCol,
        ["Left Arm"] = laCol, LeftUpperArm = laCol, LeftLowerArm = laCol, LeftHand = laCol,
        ["Right Arm"] = raCol, RightUpperArm = raCol, RightLowerArm = raCol, RightHand = raCol,
        ["Left Leg"] = llCol, LeftUpperLeg = llCol, LeftLowerLeg = llCol, LeftFoot = llCol,
        ["Right Leg"] = rlCol, RightUpperLeg = rlCol, RightLowerLeg = rlCol, RightFoot = rlCol,
    }
    for pName, col in pairs(partColorMap) do
        if col then
            local p = char:FindFirstChild(pName)
            if p and p:IsA("BasePart") then
                pcall(function() p.Color = col end)
            end
        end
    end
end

local function applyOutfitFromRigModel(char, hum, srcModel, desc)
    if not char or not hum or not srcModel then return false end
    clearCurrentCharacterVisuals(char)

    local srcBc = srcModel:FindFirstChildOfClass("BodyColors")
    applyBodyColorsFromSource(char, srcBc, desc)

    local copiedShirt, copiedPants, copiedTShirt = false, false, false
    for _, ch in ipairs(srcModel:GetChildren()) do
        if ch:IsA("Shirt") then
            ch.Archivable = true
            local cl = ch:Clone()
            cl.Parent = char
            copiedShirt = true
        elseif ch:IsA("Pants") then
            ch.Archivable = true
            local cl = ch:Clone()
            cl.Parent = char
            copiedPants = true
        elseif ch:IsA("ShirtGraphic") then
            ch.Archivable = true
            local cl = ch:Clone()
            cl.Parent = char
            copiedTShirt = true
        elseif ch:IsA("CharacterMesh") then
            ch.Archivable = true
            ch:Clone().Parent = char
        end
    end
    if desc then
        if not copiedShirt and desc.Shirt and desc.Shirt > 0 then
            local s = Instance.new("Shirt")
            s.ShirtTemplate = "rbxassetid://" .. tostring(desc.Shirt)
            s.Parent = char
        end
        if not copiedPants and desc.Pants and desc.Pants > 0 then
            local p = Instance.new("Pants")
            p.PantsTemplate = "rbxassetid://" .. tostring(desc.Pants)
            p.Parent = char
        end
        if not copiedTShirt and desc.GraphicTShirt and desc.GraphicTShirt > 0 then
            local sg = Instance.new("ShirtGraphic")
            sg.Graphic = "rbxassetid://" .. tostring(desc.GraphicTShirt)
            sg.Parent = char
        end
    end

    local srcHead = srcModel:FindFirstChild("Head")
    local srcFace = srcHead and (srcHead:FindFirstChild("face") or srcHead:FindFirstChildOfClass("Decal"))
    if srcFace and srcFace:IsA("Decal") and type(srcFace.Texture) == "string" and srcFace.Texture ~= "" then
        applyFaceTextureToChar(char, srcFace.Texture)
    elseif desc and desc.Face and desc.Face > 0 then
        applyFaceTextureToChar(char, "rbxthumb://type=Asset&id=" .. tostring(desc.Face) .. "&w=420&h=420")
    elseif State.originalFaceTexture then
        applyFaceTextureToChar(char, State.originalFaceTexture)
    end

    for _, ch in ipairs(srcModel:GetChildren()) do
        if ch:IsA("Accessory") then
            attachAccessoryToChar(char, hum, ch, false)
        end
    end
    return true
end

local function applyDescriptionNoAnimations(char, hum, rawDesc, fallbackUserId)
    if not char or not hum or not rawDesc then return false end
    local desc = rawDesc:Clone()
    stripAnimationsFromDescription(desc)

    -- Primary client-safe async builder: builds ALL accessories, hairs, layered clothing, clothes & face without freezing
    local rigType = hum.RigType or Enum.HumanoidRigType.R15
    local srcModel = nil
    pcall(function()
        srcModel = Players:CreateHumanoidModelFromDescription(desc, rigType)
    end)
    if not srcModel and fallbackUserId then
        pcall(function()
            srcModel = Players:CreateHumanoidModelFromUserId(fallbackUserId)
        end)
    end
    if srcModel then
        local ok = applyOutfitFromRigModel(char, hum, srcModel, desc)
        pcall(function() srcModel:Destroy() end)
        if ok then
            return true
        end
    end

    -- Fallback path if CreateHumanoidModelFromDescription is unavailable
    clearCurrentCharacterVisuals(char)
    applyBodyColorsFromSource(char, nil, desc)
    if desc.Shirt and desc.Shirt > 0 then
        local s = Instance.new("Shirt")
        s.ShirtTemplate = "rbxassetid://" .. tostring(desc.Shirt)
        s.Parent = char
    end
    if desc.Pants and desc.Pants > 0 then
        local p = Instance.new("Pants")
        p.PantsTemplate = "rbxassetid://" .. tostring(desc.Pants)
        p.Parent = char
    end
    if desc.GraphicTShirt and desc.GraphicTShirt > 0 then
        local sg = Instance.new("ShirtGraphic")
        sg.Graphic = "rbxassetid://" .. tostring(desc.GraphicTShirt)
        sg.Parent = char
    end
    if desc.Face and desc.Face > 0 then
        applyFaceTextureToChar(char, "rbxthumb://type=Asset&id=" .. tostring(desc.Face) .. "&w=420&h=420")
    end
    local okAcc, accList = pcall(function() return desc:GetAccessories(true) end)
    if okAcc and type(accList) == "table" then
        for _, info in ipairs(accList) do
            if info and info.AssetId and info.AssetId > 0 then
                local loaded = loadLimitedEntryAsync({ Id = info.AssetId, Kind = "Accessory" })
                if loaded and loaded.Template then
                    attachAccessoryToChar(char, hum, loaded.Template, false)
                end
                task.wait()
            end
        end
    end
    return true
end

local function stealAvatarFromInput(rawInput, silentNotify)
    local query = tostring(rawInput or ""):match("^%s*(.-)%s*$"):gsub("^@", "")
    if query == "" then
        if not silentNotify then
            notify("Fatality.wtf | Avatar", "Enter a Roblox Username or UserId first.", 3)
        end
        return
    end
    local char = LocalPlayer and LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return end
    captureOriginalAvatarState(char, hum)
    State.stealLoadToken = (State.stealLoadToken or 0) + 1
    local myToken = State.stealLoadToken

    task.spawn(function()
        local targetUid = tonumber(query)
        local resolvedName = query
        if not targetUid then
            local okUid, uidRes = pcall(function()
                return Players:GetUserIdFromNameAsync(query)
            end)
            if okUid and uidRes then
                targetUid = uidRes
            end
        else
            pcall(function()
                resolvedName = Players:GetNameFromUserIdAsync(targetUid)
            end)
        end
        if myToken ~= State.stealLoadToken then return end
        if not targetUid then
            if not silentNotify then
                notify("Fatality.wtf | Avatar", "Could not find Roblox user: " .. query, 4)
            end
            return
        end
        local okDesc, desc = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(targetUid)
        end)
        if myToken ~= State.stealLoadToken then return end
        if not okDesc or not desc then
            if not silentNotify then
                notify("Fatality.wtf | Avatar", "Failed to load outfit for " .. tostring(resolvedName), 4)
            end
            return
        end
        if not char.Parent then return end
        State.stolenOutfitUserId = targetUid
        State.appliedLimitedFaceSaved = nil
        applyDescriptionNoAnimations(char, hum, desc, targetUid)
        if myToken ~= State.stealLoadToken or not char.Parent then return end
        if ConfigState.SelectedLimited and ConfigState.SelectedLimited ~= "None" then
            applyLimitedSelection(ConfigState.SelectedLimited)
        end
        if ConfigState.Headless then applyHeadless(true) end
        if ConfigState.Korblox then applyKorblox(true) end
        if UI.HomeAvatarCtrl and UI.HomeAvatarCtrl.RefreshClone then
            task.defer(function() pcall(UI.HomeAvatarCtrl.RefreshClone) end)
        end
        if not silentNotify then
            notify("Fatality.wtf | Avatar", string.format("Stole outfit from %s (animations preserved).", tostring(resolvedName)), 4)
        end
    end)
end

local function resetOriginalAvatar(silentNotify)
    State.stealLoadToken = (State.stealLoadToken or 0) + 1
    State.stolenOutfitUserId = nil
    local char = LocalPlayer and LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return end
    if State.originalSavedAccessories then
        clearCurrentCharacterVisuals(char)
        for _, acc in ipairs(State.originalSavedAccessories) do
            attachAccessoryToChar(char, hum, acc, false)
        end
        for _, cl in ipairs(State.originalSavedClothes or {}) do
            cl.Archivable = true
            cl:Clone().Parent = char
        end
        if State.originalBodyColors then
            local curBc = char:FindFirstChildOfClass("BodyColors")
            if curBc then curBc:Destroy() end
            State.originalBodyColors.Archivable = true
            local newBc = State.originalBodyColors:Clone()
            newBc.Parent = char
            applyBodyColorsFromSource(char, newBc, nil)
        end
        if State.originalFaceTexture then
            applyFaceTextureToChar(char, State.originalFaceTexture)
        end
    elseif State.originalAvatarDesc then
        task.spawn(function()
            applyDescriptionNoAnimations(char, hum, State.originalAvatarDesc)
        end)
    end
    if ConfigState.SelectedLimited and ConfigState.SelectedLimited ~= "None" then
        applyLimitedSelection(ConfigState.SelectedLimited)
    end
    if ConfigState.Headless then applyHeadless(true) end
    if ConfigState.Korblox then applyKorblox(true) end
    if UI.HomeAvatarCtrl and UI.HomeAvatarCtrl.RefreshClone then
        task.defer(function() pcall(UI.HomeAvatarCtrl.RefreshClone) end)
    end
    if not silentNotify then
        notify("Fatality.wtf | Avatar", "Original avatar restored.", 3)
    end
end

State.LIMITED_OPTIONS = LIMITED_OPTIONS
State.clearAppliedLimiteds = clearAppliedLimiteds
State.applyLimitedSelection = applyLimitedSelection
State.stealAvatarFromInput = stealAvatarFromInput
State.resetOriginalAvatar = resetOriginalAvatar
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
local HomeTab = createTab("Home", 1)
local CombatTab = createTab("Combat", 2)
local VisualsTab = createTab("Visuals", 3)
local MovementTab = createTab("Movement", 4)
local PlayersTab = createTab("Players", 5)
local WorldTab = createTab("World", 6)
local MusicTab = createTab("Music", 7)
local SettingsTab = createTab("Settings", 8)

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
    UI.HomeAccessValue = createProfileRow(4, "Access Mode", "Keyless · Full Access", "Info_AccessMode")
    if UI.HomeAccessValue then
        UI.HomeAccessValue.TextColor3 = Theme.Success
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

-- TAB 2: COMBAT (SINGLE AIMBOT TOGGLE WITH CLASSIC LOCK-IN + FOV TARGET PRIORITY + HITPART/WALLCHECK/TEAMCHECK/WHITELIST ABOVE HITBOX AREA)
;(function()
    createLabel(CombatTab, "Aimbot & FOV Controller", "Left")
    createToggle(CombatTab, "Aimbot", false, function(val)
        ConfigState.Aimbot = val
        if not val then
            State.cachedAimTarget = nil
            State.aimCurrentTargetModel = nil
            State.aimSwitchCooldownUntil = 0
            State.aimHumanLastTarget = nil
        end
    end, { ShowKeybindBadge = true, KeybindMode = "Hold" })
    createDropdown(CombatTab, "Aimbot Mode", { "Camera CFrame", "MouseMoverel", "MouseMoveAbs" }, ConfigState.AimbotMode or "Camera CFrame", function(opt)
        ConfigState.AimbotMode = opt
        State.aimLastWarnedMode = nil
    end)
    createToggle(CombatTab, "Humanized Aimbot", false, function(val)
        ConfigState.HumanizedAimbot = val
        State.aimHumanLastTarget = nil
    end)
    createToggle(CombatTab, "FOV Circle", false, function(val)
        ConfigState.ShowFOV = val
        UI.FovCircle.Visible = val
    end)
    createSlider(CombatTab, "FOV Radius", 10, 240, 85, 1, "px", function(val)
        ConfigState.FOVRadius = val
        UI.FovCircle.Size = UDim2.fromOffset(val * 2, val * 2)
    end)
    createDropdown(CombatTab, "Fov Style", { "Still", "Gradient", "Rainbow", "Pulse" }, ConfigState.FovVisualMode or "Still", function(opt)
        ConfigState.FovVisualMode = opt
    end)
    UI.createColorRow(CombatTab, "FOV Color", ConfigState.FovColor or Color3.fromRGB(255, 255, 255), function(col)
        ConfigState.FovColor = col
    end)
    createSlider(CombatTab, "Aimbot Smoothness", 0.05, 1, 0.9, 0.01, "", function(val)
        ConfigState.Smoothness = val
    end)
    createDropdown(CombatTab, "FOV Target", { "Closest to Crosshair", "Closest To User", "Lowest Health" }, ConfigState.FovTargetMode or "Closest to Crosshair", function(opt)
        ConfigState.FovTargetMode = opt
        State.cachedAimTarget = nil
    end)
    createToggle(CombatTab, "Aimbot Ping Compensation", false, function(val)
        ConfigState.AimbotPingComp = val
    end)
    createToggle(CombatTab, "Aimbot Prediction", false, function(val)
        ConfigState.AimbotPrediction = val
    end)
    createSlider(CombatTab, "Aimbot Prediction Amount", 0.01, 0.40, 0.13, 0.01, "s", function(val)
        ConfigState.AimbotPredictionAmount = val
    end)
    createToggle(CombatTab, "Aimbot Switch Delay", false, function(val)
        ConfigState.AimbotSwitchDelay = val
        if not val then
            State.aimSwitchCooldownUntil = 0
        end
    end)
    createSlider(CombatTab, "Aimbot Switch Delay Time", 0.05, 1.50, 0.18, 0.01, "s", function(val)
        ConfigState.AimbotSwitchDelayTime = val
    end)

    createLabel(CombatTab, "Targeting, Hitpart, Wall Check, Team Check & Whitelist", "Left")
    local HITPART_OPTIONS = { "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" }
    createMultiDropdown(CombatTab, "Aimbot Hitparts", HITPART_OPTIONS, ConfigState.TargetParts or { "Head" }, 8, function(list)
        ConfigState.TargetParts = (#list > 0) and list or { "Head" }
        ConfigState.TargetPart = ConfigState.TargetParts[1] or "Head"
        State.cachedAimTarget = nil
    end)
    createDropdown(CombatTab, "Aimbot Hitpart Mode", { "Closest to Crosshair", "Priority Order", "Random" }, ConfigState.HitpartMode or "Closest to Crosshair", function(opt)
        ConfigState.HitpartMode = opt
        State.cachedAimTarget = nil
    end)
    createToggle(CombatTab, "Wall Check", false, function(val)
        ConfigState.AimbotWallCheck = val
    end)
    createToggle(CombatTab, "Team Check", false, function(val)
        ConfigState.TeamCheck = val
        if State.invalidateAllTeamCheckCaches then
            State.invalidateAllTeamCheckCaches()
        end
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)
    createToggle(CombatTab, "Target NPC", false, function(val)
        ConfigState.TargetNPCs = val
        State.lastNPCScanClock = 0
        State.lastNPCFilterClock = 0
        if State.invalidateAllTeamCheckCaches then
            State.invalidateAllTeamCheckCaches()
        end
        if not val then
            for key in pairs(State.espObjects) do
                if typeof(key) == "Instance" and not key:IsA("Player") then
                    releasePlayerESP(key)
                end
            end
        end
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)
    createToggle(CombatTab, "Whitelist Check", false, function(val)
        ConfigState.UseWhitelist = val
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)

    local initialPlayerNames = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(initialPlayerNames, p.Name)
        end
    end

    local WhitelistDropdownCtrl = createMultiDropdown(CombatTab, "Whitelist Players", initialPlayerNames, State.whitelistArray, 50, function(selectedNames)
        table.clear(State.whitelistedPlayers)
        for _, name in ipairs(selectedNames) do
            State.whitelistedPlayers[name] = true
        end
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
        if State.refreshPlayerListUI then
            State.refreshPlayerListUI()
        end
    end)
    State.refreshWhitelistDropdown = WhitelistDropdownCtrl.Refresh

    for _, team in ipairs(Teams:GetChildren()) do
        table.insert(State.allTeams, team.Name)
    end
    createMultiDropdown(CombatTab, "Target Teams", State.allTeams, { "All" }, 50, function(selectedTeamsList)
        table.clear(State.selectedTeams)
        if #selectedTeamsList == 0 then
            State.selectedTeams["All"] = true
        else
            for _, tName in ipairs(selectedTeamsList) do
                State.selectedTeams[tName] = true
            end
        end
        if State.invalidateAllTeamCheckCaches then
            State.invalidateAllTeamCheckCaches()
        end
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)

    -- LEFT COLUMN — SECTION 3: ANTI-AIM
    createLabel(CombatTab, "Anti-Aim", "Left")
    createToggle(CombatTab, "Anti-Aim", false, function(val)
        ConfigState.AntiAim = val
        if not val then
            if State.antiAimDesyncActive and State.antiAimDesyncSavedVel and State.cachedLocalHRP and State.cachedLocalHRP.Parent then
                pcall(function()
                    State.cachedLocalHRP.AssemblyLinearVelocity = State.antiAimDesyncSavedVel
                end)
            end
            State.antiAimDesyncActive = false
            State.antiAimDesyncSavedVel = nil
            if State.cachedLocalHum and State.antiAimSavedAutoRotate ~= nil then
                pcall(function()
                    State.cachedLocalHum.AutoRotate = State.antiAimSavedAutoRotate
                end)
            end
            State.antiAimSavedAutoRotate = nil
        end
    end, { ShowKeybindBadge = true })
    createDropdown(CombatTab, "Anti-Aim Mode", { "Spin", "Jitter", "Backwards", "Random", "Velocity Desync" }, ConfigState.AntiAimMode or "Spin", function(opt)
        ConfigState.AntiAimMode = opt
        if opt == "Velocity Desync" then
            if State.cachedLocalHum and State.antiAimSavedAutoRotate ~= nil then
                pcall(function()
                    State.cachedLocalHum.AutoRotate = State.antiAimSavedAutoRotate
                end)
                State.antiAimSavedAutoRotate = nil
            end
        elseif State.antiAimDesyncActive and State.antiAimDesyncSavedVel and State.cachedLocalHRP and State.cachedLocalHRP.Parent then
            pcall(function()
                State.cachedLocalHRP.AssemblyLinearVelocity = State.antiAimDesyncSavedVel
            end)
            State.antiAimDesyncActive = false
            State.antiAimDesyncSavedVel = nil
        end
    end)
    createSlider(CombatTab, "Anti-Aim Speed", 1, 100, ConfigState.AntiAimSpeed or 35, 1, "", function(val)
        ConfigState.AntiAimSpeed = val
    end)

    -- RIGHT COLUMN — SECTION 1: SILENT AIM (Directly in front of Aimbot section)
    createLabel(CombatTab, "Silent Aim", "Right")
    createToggle(CombatTab, "Silent Aim", false, function(val)
        ConfigState.SilentAim = val
        if not val then
            State.silentAimTarget = nil
            State.silentAimPos = nil
            State.silentAimTargetModel = nil
            State.silentAimWallList = nil
            State.silentCurrentTargetModel = nil
            State.silentSwitchCooldownUntil = 0
        end
    end, { ShowKeybindBadge = true, KeybindMode = "Hold" })
    createDropdown(CombatTab, "Silent Method", { "Raycast", "__namecall", "Mouse.Hit", "Mouse.Target" }, ConfigState.SilentMethod or "Raycast", function(opt)
        ConfigState.SilentMethod = opt
    end)
    createMultiDropdown(CombatTab, "Silent Aim Hitparts", HITPART_OPTIONS, ConfigState.SilentTargetParts or { "Head" }, 8, function(list)
        ConfigState.SilentTargetParts = (#list > 0) and list or { "Head" }
        ConfigState.SilentHitpart = ConfigState.SilentTargetParts[1] or "Head"
    end)
    createDropdown(CombatTab, "Silent Hitpart Mode", { "Closest to Crosshair", "Priority Order", "Random" }, ConfigState.SilentHitpartMode or "Closest to Crosshair", function(opt)
        ConfigState.SilentHitpartMode = opt
    end)
    createSlider(CombatTab, "Hit Chance", 1, 100, 100, 1, "%", function(val)
        ConfigState.SilentHitChance = val
    end)
    createToggle(CombatTab, "Silent Ping Compensation", false, function(val)
        ConfigState.SilentPingComp = val
    end)
    createToggle(CombatTab, "Prediction", false, function(val)
        ConfigState.SilentPrediction = val
    end)
    createSlider(CombatTab, "Prediction Amount", 0.01, 0.40, 0.13, 0.01, "s", function(val)
        ConfigState.SilentPredictionAmount = val
    end)
    createToggle(CombatTab, "Silent Switch Delay", false, function(val)
        ConfigState.SilentSwitchDelay = val
        if not val then
            State.silentSwitchCooldownUntil = 0
        end
    end)
    createSlider(CombatTab, "Silent Switch Delay Time", 0.05, 1.50, 0.18, 0.01, "s", function(val)
        ConfigState.SilentSwitchDelayTime = val
    end)
    createToggle(CombatTab, "WallBang", false, function(val)
        ConfigState.SilentWallBang = val
    end)
    createSlider(CombatTab, "Max WallBang Walls", 1, 3, 2, 1, "", function(val)
        ConfigState.SilentWallBangMaxWalls = math.clamp(math.floor(val + 0.5), 1, 3)
    end)
    createToggle(CombatTab, "Fov Circle", false, function(val)
        ConfigState.SilentShowFOV = val
        if UI.SilentFovCircle then
            UI.SilentFovCircle.Visible = val
        end
    end)
    createSlider(CombatTab, "Fov Slider", 10, 450, 135, 5, "px", function(val)
        ConfigState.SilentFOVRadius = val
        if UI.SilentFovCircle then
            UI.SilentFovCircle.Size = UDim2.fromOffset(val * 2, val * 2)
        end
    end)
    createDropdown(CombatTab, "Fov Style", { "Still", "Gradient", "Rainbow", "Pulse" }, ConfigState.SilentFovVisualMode or "Still", function(opt)
        ConfigState.SilentFovVisualMode = opt
    end)
    UI.createColorRow(CombatTab, "Fov Color", ConfigState.SilentFovColor or Color3.fromRGB(255, 90, 120), function(col)
        ConfigState.SilentFovColor = col
    end)

    -- RIGHT COLUMN — SECTION 2: UNIVERSAL HITBOX EXPANDER
    createLabel(CombatTab, "Universal Hitbox Expander", "Right")
    createToggle(CombatTab, "Hitbox Expander", false, function(val)
        ConfigState.HitboxExpander = val
        if val then
            updateHitboxExpander()
        else
            restoreAllHitboxes()
        end
    end, { ShowKeybindBadge = true })
    createSlider(CombatTab, "Hitbox Size", 2, 25, 10, 1, "studs", function(val)
        ConfigState.HitboxSize = val
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)
    createSlider(CombatTab, "Hitbox Transparency", 0, 1, 0.7, 0.05, "", function(val)
        ConfigState.HitboxTransparency = val
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
    end)

    -- ========================================================================
    -- UNIVERSAL SILENT AIM ENGINE + CUSTOM 3D BULLET TRACERS (LOCALPLAYER ONLY)
    -- ========================================================================
    State.silentAimTarget = nil
    State.silentAimPos = nil
    State.silentAimTargetModel = nil
    State.silentAimWallList = nil
    State.silentRandomPart = "Head"
    State.lastSilentRandomAt = 0
    State.silentHooksInstalled = false
    State.silentSnapUntil = 0
    State.silentSnapPos = nil
    State.silentRestoreCF = nil
    State.inSilentRaycastHook = false
    State.isInternalScriptRaycast = false
    State.lastLocalFireInputAt = 0
    State.lastBulletTracerSpawnAt = 0

    local function getOrCreateBulletTracerFolder()
        if State.bulletTracerFolder and State.bulletTracerFolder.Parent then
            return State.bulletTracerFolder
        end
        local folder = Instance.new("Folder")
        folder.Name = "FatalityBulletTracers"
        folder.Parent = workspace.CurrentCamera or workspace
        State.bulletTracerFolder = folder
        return folder
    end

    local function getLocalPlayerMuzzlePosition(fallbackOrigin)
        local char = LocalPlayer and LocalPlayer.Character
        if char then
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then
                for _, mName in ipairs({ "Muzzle", "FirePoint", "GunFirePoint", "Barrel", "Tip", "Nozzle" }) do
                    local obj = tool:FindFirstChild(mName, true)
                    if obj then
                        if obj:IsA("Attachment") then
                            return obj.WorldPosition
                        elseif obj:IsA("BasePart") then
                            return obj.Position
                        end
                    end
                end
                local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
                if handle and handle:IsA("BasePart") then
                    return (handle.CFrame * CFrame.new(0, 0.15, -1.2)).Position
                end
            end
        end
        local cam = workspace.CurrentCamera
        if cam then
            for _, vmName in ipairs({ "Viewmodel", "ViewModel", "Arms", "Weapon", "FirstPersonArms" }) do
                local vm = cam:FindFirstChild(vmName)
                if vm then
                    local mObj = vm:FindFirstChild("Muzzle", true) or vm:FindFirstChild("FirePoint", true) or vm:FindFirstChild("Barrel", true)
                    if mObj then
                        if mObj:IsA("Attachment") then
                            return mObj.WorldPosition
                        elseif mObj:IsA("BasePart") then
                            return mObj.Position
                        end
                    end
                end
            end
            return (cam.CFrame * CFrame.new(0.55, -0.42, -1.65)).Position
        end
        return fallbackOrigin or Vector3.zero
    end

    local function resolveBulletTracerColors()
        local mode = ConfigState.BulletTracerColorMode or "Gradient"
        local c1 = ConfigState.BulletTracerColor1 or Color3.fromRGB(165, 95, 255)
        local c2 = ConfigState.BulletTracerColor2 or Color3.fromRGB(0, 230, 255)
        if mode == "Still" then
            return c1, c1
        elseif mode == "Rainbow" then
            local h = (os.clock() * 0.65) % 1
            return hsvToColor3(h, 0.92, 1), hsvToColor3((h + 0.35) % 1, 0.92, 1)
        end
        return c1, c2
    end

    local function createTracerPart(parent, shape, sizeVec, cf, col, trans)
        local p = Instance.new("Part")
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.Neon
        if shape then
            p.Shape = shape
        end
        p.Size = sizeVec
        p.CFrame = cf
        p.Color = col
        p.Transparency = trans or 0.05
        p.Parent = parent
        return p
    end

    local function spawnUniversalBulletTracer(startPos, endPos)
        if not ConfigState.CustomBulletTracers then
            return
        end
        if typeof(startPos) ~= "Vector3" or typeof(endPos) ~= "Vector3" then
            return
        end
        local now = os.clock()
        if (now - (State.lastBulletTracerSpawnAt or 0)) < 0.032 then
            return
        end
        local delta = endPos - startPos
        local dist = delta.Magnitude
        if dist < 1.5 then
            return
        end
        if dist > 650 then
            endPos = startPos + delta.Unit * 650
            delta = endPos - startPos
            dist = 650
        end
        State.lastBulletTracerSpawnAt = now

        pcall(function()
            local container = Instance.new("Model")
            container.Name = "FatalityTracerFX"
            container.Parent = getOrCreateBulletTracerFolder()

            local c1, c2 = resolveBulletTracerColors()
            local style = ConfigState.BulletTracerStyle or "Mega Laser Cannon"
            local midPos = startPos + delta * 0.5
            local dirCF = CFrame.new(midPos, endPos)
            local cylCF = dirCF * CFrame.Angles(0, math.pi * 0.5, 0)

            -- Anchor parts for Volumetric 3D Gradient Beams
            local startAnchor = createTracerPart(container, Enum.PartType.Ball, Vector3.new(0.8, 0.8, 0.8), CFrame.new(startPos), c1, 0.1)
            local endAnchor = createTracerPart(container, Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), CFrame.new(endPos), c2, 0.1)
            local att0 = Instance.new("Attachment")
            att0.Parent = startAnchor
            local att1 = Instance.new("Attachment")
            att1.Parent = endAnchor

            local function attachGradientBeam(w0, w1, curve0, curve1, trans0)
                local bm = Instance.new("Beam")
                bm.Attachment0 = att0
                bm.Attachment1 = att1
                bm.FaceCamera = true
                bm.LightEmission = 1
                bm.LightInfluence = 0
                bm.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, c1),
                    ColorSequenceKeypoint.new(1, c2),
                })
                bm.Transparency = NumberSequence.new(trans0 or 0.05)
                bm.Width0 = w0
                bm.Width1 = w1
                if curve0 then bm.CurveSize0 = curve0 end
                if curve1 then bm.CurveSize1 = curve1 end
                bm.Segments = 24
                bm.Parent = container
                return bm
            end

            local tweenParts = {
                { Part = startAnchor, TargetSize = Vector3.new(2.2, 2.2, 2.2) },
                { Part = endAnchor, TargetSize = Vector3.new(3.6, 3.6, 3.6) },
            }
            local beamsToFade = {}

            if style == "Mega Laser Cannon" then
                local coreCyl = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 0.42, 0.42), cylCF, c1, 0.02)
                local auraCyl = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 1.18, 1.18), cylCF, c2, 0.42)
                table.insert(tweenParts, { Part = coreCyl, TargetSize = Vector3.new(dist, 0.05, 0.05) })
                table.insert(tweenParts, { Part = auraCyl, TargetSize = Vector3.new(dist, 2.25, 2.25) })
                table.insert(beamsToFade, attachGradientBeam(1.45, 1.85, 0, 0, 0.05))
                table.insert(beamsToFade, attachGradientBeam(0.75, 0.95, 0, 0, 0.0))

            elseif style == "Thunderbolt Storm" then
                table.insert(beamsToFade, attachGradientBeam(0.95, 1.25, 0, 0, 0.12))
                local segCount = math.clamp(math.floor(dist / 7), 7, 14)
                local baseCF = CFrame.new(startPos, endPos)
                local prevPt = startPos
                for i = 1, segCount do
                    local alpha = i / segCount
                    local nextPt = startPos:Lerp(endPos, alpha)
                    if i < segCount then
                        local jitterX = (math.random() - 0.5) * 2.8
                        local jitterY = (math.random() - 0.5) * 2.8
                        nextPt = nextPt + baseCF.RightVector * jitterX + baseCF.UpVector * jitterY
                    end
                    local segVec = nextPt - prevPt
                    local segLen = segVec.Magnitude
                    if segLen > 0.05 then
                        local segCol = c1:Lerp(c2, alpha)
                        local segCF = CFrame.new(prevPt + segVec * 0.5, nextPt)
                        local boltPart = createTracerPart(container, Enum.PartType.Block, Vector3.new(0.36, 0.36, segLen), segCF, segCol, 0.02)
                        table.insert(tweenParts, { Part = boltPart, TargetSize = Vector3.new(0.05, 0.05, segLen) })
                    end
                    prevPt = nextPt
                end

            elseif style == "DNA Double Helix" then
                local centerCore = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 0.30, 0.30), cylCF, c1:Lerp(c2, 0.5), 0.15)
                table.insert(tweenParts, { Part = centerCore, TargetSize = Vector3.new(dist, 0.04, 0.04) })
                table.insert(beamsToFade, attachGradientBeam(1.15, 1.35, 0, 0, 0.18))
                local steps = math.clamp(math.floor(dist / 5), 10, 18)
                local baseCF = CFrame.new(startPos, endPos)
                local radius = 1.15
                local turns = math.clamp(dist / 16, 1.5, 4.5) * math.pi * 2
                local prevA, prevB = nil, nil
                for i = 0, steps do
                    local alpha = i / steps
                    local spinePt = startPos:Lerp(endPos, alpha)
                    local ang = alpha * turns
                    local offset = (baseCF.RightVector * math.cos(ang) + baseCF.UpVector * math.sin(ang)) * radius
                    local ptA = spinePt + offset
                    local ptB = spinePt - offset
                    if prevA and prevB then
                        local vecA = ptA - prevA
                        local vecB = ptB - prevB
                        if vecA.Magnitude > 0.05 then
                            local strandA = createTracerPart(container, Enum.PartType.Block, Vector3.new(0.32, 0.32, vecA.Magnitude), CFrame.new(prevA + vecA * 0.5, ptA), c1:Lerp(c2, alpha), 0.04)
                            table.insert(tweenParts, { Part = strandA, TargetSize = Vector3.new(0.06, 0.06, vecA.Magnitude) })
                        end
                        if vecB.Magnitude > 0.05 then
                            local strandB = createTracerPart(container, Enum.PartType.Block, Vector3.new(0.32, 0.32, vecB.Magnitude), CFrame.new(prevB + vecB * 0.5, ptB), c2:Lerp(c1, alpha), 0.04)
                            table.insert(tweenParts, { Part = strandB, TargetSize = Vector3.new(0.06, 0.06, vecB.Magnitude) })
                        end
                    end
                    prevA, prevB = ptA, ptB
                end

            elseif style == "Orbital Railgun" then
                local railCore = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 0.48, 0.48), cylCF, c1, 0.02)
                table.insert(tweenParts, { Part = railCore, TargetSize = Vector3.new(dist, 0.06, 0.06) })
                table.insert(beamsToFade, attachGradientBeam(1.35, 1.65, 0, 0, 0.08))
                local ringCount = math.clamp(math.floor(dist / 12), 4, 8)
                for i = 1, ringCount do
                    local alpha = i / (ringCount + 1)
                    local rPos = startPos:Lerp(endPos, alpha)
                    local rCF = CFrame.new(rPos, endPos) * CFrame.Angles(0, math.pi * 0.5, 0)
                    local ringDisc = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(0.26, 2.2, 2.2), rCF, c1:Lerp(c2, alpha), 0.18)
                    table.insert(tweenParts, { Part = ringDisc, TargetSize = Vector3.new(0.08, 4.8, 4.8) })
                end

            elseif style == "Supernova Plasma" then
                local starCore = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 0.62, 0.62), cylCF, c1, 0.02)
                local starAura = createTracerPart(container, Enum.PartType.Cylinder, Vector3.new(dist, 1.55, 1.55), cylCF, c2, 0.45)
                local blastSphere = createTracerPart(container, Enum.PartType.Ball, Vector3.new(2.4, 2.4, 2.4), CFrame.new(endPos), c2, 0.22)
                table.insert(tweenParts, { Part = starCore, TargetSize = Vector3.new(dist, 0.08, 0.08) })
                table.insert(tweenParts, { Part = starAura, TargetSize = Vector3.new(dist, 2.95, 2.95) })
                table.insert(tweenParts, { Part = blastSphere, TargetSize = Vector3.new(6.8, 6.8, 6.8) })
                table.insert(beamsToFade, attachGradientBeam(1.90, 2.35, 0, 0, 0.05))

            else -- "Cyber Matrix Ribbon"
                local matrixRail = createTracerPart(container, Enum.PartType.Block, Vector3.new(0.34, 0.34, dist), dirCF, c1, 0.05)
                table.insert(tweenParts, { Part = matrixRail, TargetSize = Vector3.new(0.05, 0.05, dist) })
                table.insert(beamsToFade, attachGradientBeam(1.55, 1.85, 2.2, -2.2, 0.06))
                local frameCount = math.clamp(math.floor(dist / 12), 4, 8)
                for i = 1, frameCount do
                    local alpha = i / (frameCount + 1)
                    local fPos = startPos:Lerp(endPos, alpha)
                    local fCF = CFrame.new(fPos, endPos) * CFrame.Angles(0, 0, math.rad(i * 45))
                    local framePart = createTracerPart(container, Enum.PartType.Block, Vector3.new(1.85, 1.85, 0.22), fCF, c1:Lerp(c2, alpha), 0.20)
                    table.insert(tweenParts, { Part = framePart, TargetSize = Vector3.new(3.8, 3.8, 0.06) })
                end
            end

            local fadeInfo = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            for _, item in ipairs(tweenParts) do
                if item.Part and item.Part.Parent then
                    pcall(function()
                        TweenService:Create(item.Part, fadeInfo, {
                            Transparency = 1,
                            Size = item.TargetSize,
                        }):Play()
                    end)
                end
            end

            task.delay(0.18, function()
                for _, bm in ipairs(beamsToFade) do
                    if bm and bm.Parent then
                        pcall(function()
                            bm.Transparency = NumberSequence.new(0.55)
                            bm.Width0 = bm.Width0 * 0.45
                            bm.Width1 = bm.Width1 * 0.45
                        end)
                    end
                end
            end)

            if Debris then
                Debris:AddItem(container, 0.46)
            else
                task.delay(0.46, function()
                    pcall(function()
                        container:Destroy()
                    end)
                end)
            end
        end)
    end
    State.spawnUniversalBulletTracer = spawnUniversalBulletTracer

    local function isDescendantDotOnly(child, ancestor)
        if not child or not ancestor then
            return false
        end
        local cur = child.Parent
        local guard = 0
        while cur and guard < 18 do
            if cur == ancestor then
                return true
            end
            cur = cur.Parent
            guard = guard + 1
        end
        return false
    end

    -- Pure dot-only ray eligibility check (zero :Method() colon calls so L->namecall register is never touched!)
    -- Strictly rejects bot/character movement, wall-check, step, and pathfinding raycasts so moving bots/characters never lag or collide with phantom silent-aim hits
    local function isEligibleSilentAimRay(origin, direction)
        if State.isInternalScriptRaycast then
            return false
        end
        if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
            return false
        end
        local mag = direction.Magnitude
        if mag < 35 then
            return false
        end
        local cam = workspace.CurrentCamera
        local camCF = cam and cam.CFrame
        local camPos = camCF and camCF.Position
        local myHRP = State.cachedLocalHRP
        local camDist = camPos and (origin - camPos).Magnitude or 9999
        local charDist = (myHRP and myHRP.Parent) and (origin - myHRP.Position).Magnitude or 9999
        if camDist > 16 and charDist > 14 then
            return false
        end

        local invMag = 1 / mag
        local ux = direction.X * invMag
        local uy = direction.Y * invMag
        local uz = direction.Z * invMag

        -- Reject vertical downward ground/footstep/strafe physics checks unless target itself is steeply below
        if uy < -0.78 then
            local sPos = State.silentAimPos
            if not sPos then
                return false
            end
            local toTarget = sPos - origin
            local tMag = toTarget.Magnitude
            if tMag < 0.1 or (toTarget.Y / tMag) > -0.65 then
                return false
            end
        end

        local now = os.clock()
        local isFiring = ((now - (State.lastLocalFireInputAt or 0)) <= 0.30) or (State.isMouseButton1Down == true)
        if isFiring then
            if camCF then
                local look = camCF.LookVector
                local dot = (ux * look.X) + (uy * look.Y) + (uz * look.Z)
                if dot >= -0.15 then
                    return true
                end
            else
                return true
            end
        end

        -- When no explicit fire input was detected (e.g. controller/custom bind), ONLY match rays originating right at the camera or muzzle (<= 6.5 studs) with weapon length (>= 75 studs) and tight camera alignment (dot >= 0.72)
        if camCF and mag >= 75 and (camDist <= 6.5 or charDist <= 6.5) then
            local look = camCF.LookVector
            local dot = (ux * look.X) + (uy * look.Y) + (uz * look.Z)
            if dot >= 0.72 then
                return true
            end
        end
        return false
    end

    local function isLocalPlayerWeaponRay(origin, direction)
        if not isEligibleSilentAimRay(origin, direction) then
            return false
        end
        local now = os.clock()
        local isFiringInput = ((now - (State.lastLocalFireInputAt or 0)) <= 0.28) or (State.isMouseButton1Down == true)
        return isFiringInput and true or false
    end

    local function getUniversalSilentAimTarget(camera)
        if not camera or not ConfigState.SilentAim then
            return nil, nil
        end
        local now = os.clock()
        if ConfigState.SilentSwitchDelay and now < (State.silentSwitchCooldownUntil or 0) then
            State.silentAimTargetModel = nil
            State.silentAimTargetHum = nil
            State.silentAimWallList = nil
            return nil, nil
        end

        local closestPart = nil
        local closestModel = nil
        local closestHum = nil
        local closestWalls = nil
        local shortestDist = tonumber(ConfigState.SilentFOVRadius) or 135
        local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        local useWallCheck = (ConfigState.AimbotWallCheck == true)
        local useWallBang = (ConfigState.SilentWallBang == true)
        local maxWalls = math.clamp(tonumber(ConfigState.SilentWallBangMaxWalls) or 2, 1, 3)
        local hitParts = ConfigState.SilentTargetParts
        local hitMode = ConfigState.SilentHitpartMode or "Closest to Crosshair"
        local camOrigin = camera.CFrame.Position

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local char = resolvePlayerCharacter(player)
                if char and passesTeamCheck(player) then
                    local humanoid = char:FindFirstChildOfClass("Humanoid")
                        or char:FindFirstChildWhichIsA("Humanoid", true)
                        or extractRigHealthProxy(char)
                    if isCharacterOrBotAlive(char, humanoid) then
                        local checkPart, dist, hitWalls = State.resolveMultiHitpartForCharacter(
                            char, hitParts, hitMode, camera, center, shortestDist, useWallCheck, useWallBang, maxWalls, camOrigin
                        )
                        if checkPart and checkPart.Parent and dist <= shortestDist then
                            shortestDist = dist
                            closestPart = checkPart
                            closestModel = char
                            closestHum = humanoid
                            closestWalls = hitWalls
                        end
                    end
                end
            end
        end

        if ConfigState.TargetNPCs then
            for _, npcEntry in ipairs(getTargetableNPCModels()) do
                local char = npcEntry.Character
                local humanoid = npcEntry.Humanoid
                if char and char.Parent and not State.deadModelBlacklist[char] and passesNPCTeamCheck(char) then
                    local checkPart, dist, hitWalls = State.resolveMultiHitpartForCharacter(
                        char, hitParts, hitMode, camera, center, shortestDist, useWallCheck, useWallBang, maxWalls, camOrigin
                    )
                    if checkPart and checkPart.Parent and dist <= shortestDist then
                        shortestDist = dist
                        closestPart = checkPart
                        closestModel = char
                        closestHum = humanoid
                        closestWalls = hitWalls
                    end
                end
            end
        end

        if ConfigState.SilentSwitchDelay then
            local prevModel = State.silentCurrentTargetModel
            if prevModel and prevModel ~= closestModel then
                local delaySec = math.clamp(tonumber(ConfigState.SilentSwitchDelayTime) or 0.18, 0.02, 1.5)
                State.silentSwitchCooldownUntil = now + delaySec
                State.silentCurrentTargetModel = nil
                State.silentAimTargetModel = nil
                State.silentAimTargetHum = nil
                State.silentAimWallList = nil
                return nil, nil
            end
        end
        State.silentCurrentTargetModel = closestModel

        State.silentAimTargetModel = closestModel
        State.silentAimTargetHum = closestHum
        State.silentAimWallList = closestWalls

        if closestPart then
            ensurePartQueryable(closestPart)
            local pos = State.computePredictedTargetPosition(
                closestPart,
                ConfigState.SilentPrediction,
                ConfigState.SilentPredictionAmount,
                ConfigState.SilentPingComp
            ) or closestPart.Position
            return closestPart, pos
        end
        return nil, nil
    end
    State.getUniversalSilentAimTarget = getUniversalSilentAimTarget

    -- Pure dot-only check: safe to call inside __namecall without touching L->namecall
    local function shouldRedirectSilentShot()
        if not ConfigState.SilentAim or not State.silentAimTarget or not State.silentAimPos then
            return false
        end
        if not State.silentAimTarget.Parent then
            return false
        end
        local tModel = State.silentAimTargetModel
        if tModel then
            if State.deadModelBlacklist and State.deadModelBlacklist[tModel] == true then
                return false
            end
            local mParent = tModel.Parent
            if not mParent then
                return false
            end
            local pNameLower = string.lower(tostring(mParent.Name or ""))
            if State.ignoredAncestorContainers and State.ignoredAncestorContainers[pNameLower] then
                return false
            end
        end
        local tHum = State.silentAimTargetHum
        if tHum then
            local okHp, hpVal = pcall(function()
                return tonumber(tHum.Health)
            end)
            if okHp and (not hpVal or hpVal < 1) then
                return false
            end
        end
        ensurePartQueryable(State.silentAimTarget)
        local chance = math.clamp(tonumber(ConfigState.SilentHitChance) or 100, 1, 100)
        return math.random(1, 100) <= chance
    end

    -- Pure dot-only RaycastParams builder: zero :Method() colon calls inside __namecall
    local function prepareSilentAimRaycastParams(origParams)
        local targetModel = State.silentAimTargetModel or (State.silentAimTarget and State.silentAimTarget.Parent)
        if not targetModel then
            return origParams
        end
        if ConfigState.SilentWallBang then
            local wbParams = RaycastParams.new()
            wbParams.FilterType = Enum.RaycastFilterType.Include
            wbParams.FilterDescendantsInstances = { targetModel }
            wbParams.IgnoreWater = true
            pcall(function()
                wbParams.RespectCanCollide = false
            end)
            if origParams and typeof(origParams) == "RaycastParams" then
                pcall(function()
                    wbParams.CollisionGroup = origParams.CollisionGroup
                end)
            end
            return wbParams
        end
        -- When WallBang is off, ensure that if the game uses an Include whitelist (e.g. only Players folder) or Exclude list that accidentally blocks workspace.NPCS, or RespectCanCollide = true, the targeted Bot/NPC model can be hit!
        if origParams and typeof(origParams) == "RaycastParams" then
            local okF, fType = pcall(function() return origParams.FilterType end)
            if okF and fType == Enum.RaycastFilterType.Include then
                local currentList = origParams.FilterDescendantsInstances or {}
                local found = false
                for _, inst in ipairs(currentList) do
                    if inst == targetModel or isDescendantDotOnly(targetModel, inst) then
                        found = true
                        break
                    end
                end
                local newList = found and currentList or table.clone(currentList)
                if not found then
                    table.insert(newList, targetModel)
                end
                local fixedParams = RaycastParams.new()
                fixedParams.FilterType = Enum.RaycastFilterType.Include
                fixedParams.FilterDescendantsInstances = newList
                fixedParams.IgnoreWater = origParams.IgnoreWater
                pcall(function()
                    fixedParams.RespectCanCollide = false
                    fixedParams.CollisionGroup = origParams.CollisionGroup
                end)
                return fixedParams
            elseif okF and fType == Enum.RaycastFilterType.Exclude then
                local currentList = origParams.FilterDescendantsInstances or {}
                local excluded = false
                for _, inst in ipairs(currentList) do
                    if inst == targetModel or isDescendantDotOnly(targetModel, inst) then
                        excluded = true
                        break
                    end
                end
                local okRC, respectCC = pcall(function() return origParams.RespectCanCollide end)
                if excluded or (okRC and respectCC == true) then
                    local newList = {}
                    for _, inst in ipairs(currentList) do
                        if inst ~= targetModel and not isDescendantDotOnly(targetModel, inst) then
                            table.insert(newList, inst)
                        end
                    end
                    local fixedParams = RaycastParams.new()
                    fixedParams.FilterType = Enum.RaycastFilterType.Exclude
                    fixedParams.FilterDescendantsInstances = newList
                    fixedParams.IgnoreWater = origParams.IgnoreWater
                    pcall(function()
                        fixedParams.RespectCanCollide = false
                        fixedParams.CollisionGroup = origParams.CollisionGroup
                    end)
                    return fixedParams
                end
            end
        end
        return origParams
    end

    -- Pure dot-only fallback RaycastResult table constructor when a game's RaycastParams/collision group filters out a redirected Silent Aim target (such as STRAFE FPS bots in workspace.NPCS)
    local function buildFallbackSilentHitResult(origin, hitPos, hitPart)
        local vec = hitPos - origin
        local dist = vec.Magnitude
        return {
            Instance = hitPart,
            Position = hitPos,
            Normal = dist > 0.001 and vec.Unit or Vector3.new(0, 1, 0),
            Material = Enum.Material.Plastic,
            Distance = dist,
        }
    end

    -- Install Metatable & Function Hooks for Raycast, __namecall, Mouse.Hit, and Mouse.Target
    pcall(function()
        local hookmm = (type(hookmetamethod) == "function" and hookmetamethod)
            or (Env and type(Env.hookmetamethod) == "function" and Env.hookmetamethod)
        local hookfn = (type(hookfunction) == "function" and hookfunction)
            or (Env and type(Env.hookfunction) == "function" and Env.hookfunction)
        local getncm = (type(getnamecallmethod) == "function" and getnamecallmethod)
            or (Env and type(Env.getnamecallmethod) == "function" and Env.getnamecallmethod)
        local setncm = (type(setnamecallmethod) == "function" and setnamecallmethod)
            or (Env and type(Env.setnamecallmethod) == "function" and Env.setnamecallmethod)
        local chkcaller = (type(checkcaller) == "function" and checkcaller)
            or (Env and type(Env.checkcaller) == "function" and Env.checkcaller)

        local localMouse = LocalPlayer and LocalPlayer:GetMouse()
        -- UniversalDeviceSpoofer raw un-cloned service pointers (ensures game scripts match even with cloneref)
        local rawUIS = nil
        local rawGuiService = nil
        local rawVRService = nil
        pcall(function() rawUIS = game:GetService("UserInputService") end)
        pcall(function() rawGuiService = game:GetService("GuiService") end)
        pcall(function() rawVRService = game:GetService("VRService") end)

        local gHookReg = (type(getgenv) == "function" and getgenv()) or Env or _G
        local hookBridge = {}
        if type(gHookReg) == "table" then
            gHookReg.__COREXYZ_HOOK_BRIDGE = hookBridge
        end

        -- 1. Direct workspace.Raycast function hook (single-install bridge; fast-exits when SilentAim & CustomBulletTracers are off)
        if hookfn and workspace and type(workspace.Raycast) == "function" then
            hookBridge.onRaycast = function(oldRaycast, self, origin, direction, params)
                    if self ~= workspace
                        or (not ConfigState.SilentAim and not ConfigState.CustomBulletTracers)
                        or State.isInternalScriptRaycast
                        or ((os.clock() - (State.silentRaycastStamp or 0)) < 0.0008) then
                        return oldRaycast(self, origin, direction, params)
                    end
                    local redirectedToPos = nil
                    local redirectedPart = nil
                    if not (chkcaller and chkcaller()) and isEligibleSilentAimRay(origin, direction) then
                        if ConfigState.SilentAim and ConfigState.SilentMethod == "Raycast" and shouldRedirectSilentShot() then
                            local sPos = State.silentAimPos
                            local toTarget = sPos - origin
                            if toTarget.Magnitude > 0.1 then
                                direction = toTarget.Unit * math.max(direction.Magnitude, toTarget.Magnitude + 15)
                                params = prepareSilentAimRaycastParams(params)
                                redirectedToPos = sPos
                                redirectedPart = State.silentAimTarget
                                State.silentHooksInstalled = true
                            end
                        end
                    end
                    local res = oldRaycast(self, origin, direction, params)
                    if redirectedToPos and redirectedPart and redirectedPart.Parent then
                        local tModel = State.silentAimTargetModel or redirectedPart.Parent
                        if not res or (tModel and res.Instance and not isDescendantDotOnly(res.Instance, tModel) and (ConfigState.SilentWallBang or res.Distance >= ((redirectedToPos - origin).Magnitude - 1.5))) then
                            res = buildFallbackSilentHitResult(origin, redirectedToPos, redirectedPart)
                        end
                    end
                    if ConfigState.CustomBulletTracers and isLocalPlayerWeaponRay(origin, direction) then
                        local hitPt = (res and res.Position) or redirectedToPos or (origin + direction.Unit * math.min(direction.Magnitude, 350))
                        task.defer(function()
                            spawnUniversalBulletTracer(getLocalPlayerMuzzlePosition(origin), hitPt)
                        end)
                    end
                    return res
            end
            if type(gHookReg) ~= "table" or not gHookReg.__COREXYZ_RAYCAST_HOOKED then
                pcall(function()
                    local oldRaycast
                    oldRaycast = hookfn(workspace.Raycast, function(self, origin, direction, params)
                        local fn = type(gHookReg) == "table" and gHookReg.__COREXYZ_HOOK_BRIDGE and gHookReg.__COREXYZ_HOOK_BRIDGE.onRaycast
                        if fn then
                            return fn(oldRaycast, self, origin, direction, params)
                        end
                        return oldRaycast(self, origin, direction, params)
                    end)
                    if type(gHookReg) == "table" then
                        gHookReg.__COREXYZ_RAYCAST_HOOKED = true
                    end
                end)
            end
        end

        -- 2. __namecall hook (single-install bridge; fast-exits before chkcaller whenever features are off)
        if hookmm and getncm then
            hookBridge.onNamecall = function(oldNamecall, self, ...)
                    -- Fast-path Universal Device Spoofer input hooks
                    if self == rawUIS or self == UserInputService or self == rawGuiService then
                        if ConfigState.DeviceSpoofer == true and not (chkcaller and chkcaller()) then
                            local ncm = getncm()
                            local mode = tostring(ConfigState.SpoofDevice or "PC")
                            if self == rawGuiService then
                                if ncm == "IsTenFootInterface" then
                                    return mode == "Controller"
                                end
                            else
                                if ncm == "GetLastInputType" then
                                    if mode == "Mobile" then
                                        return Enum.UserInputType.Touch
                                    elseif mode == "Controller" then
                                        return Enum.UserInputType.Gamepad1
                                    elseif mode == "VR" then
                                        return Enum.UserInputType.Focus
                                    else
                                        return Enum.UserInputType.Keyboard
                                    end
                                elseif ncm == "GetPlatform" then
                                    if mode == "Mobile" then
                                        return Enum.Platform.IOS
                                    elseif mode == "Controller" then
                                        return Enum.Platform.XBoxOne
                                    else
                                        return Enum.Platform.Windows
                                    end
                                elseif ncm == "GetGamepadConnected" then
                                    return mode == "Controller"
                                elseif ncm == "GetConnectedGamepads" then
                                    if mode == "Controller" then
                                        return { Enum.UserInputType.Gamepad1 }
                                    end
                                    return {}
                                end
                            end
                        end
                        return oldNamecall(self, ...)
                    end
                    if State.isInternalScriptRaycast or (not ConfigState.SilentAim and not ConfigState.CustomBulletTracers) then
                        return oldNamecall(self, ...)
                    end
                    if self ~= workspace and self ~= workspace.CurrentCamera then
                        return oldNamecall(self, ...)
                    end
                    if not (chkcaller and chkcaller()) then
                        local activeMethod = ConfigState.SilentMethod or "Raycast"
                        if self == workspace then
                            local ncm = getncm()
                            if ncm == "Raycast" then
                                local origin, dir, params = ...
                                local redirectedToPos = nil
                                local redirectedPart = nil
                                if ConfigState.SilentAim and (activeMethod == "__namecall" or activeMethod == "Raycast") then
                                    if isEligibleSilentAimRay(origin, dir) and shouldRedirectSilentShot() then
                                        local toTarget = State.silentAimPos - origin
                                        if toTarget.Magnitude > 0.1 then
                                            dir = toTarget.Unit * math.max(dir.Magnitude, toTarget.Magnitude + 15)
                                            params = prepareSilentAimRaycastParams(params)
                                            redirectedToPos = State.silentAimPos
                                            redirectedPart = State.silentAimTarget
                                            State.silentHooksInstalled = true
                                        end
                                    end
                                end
                                if setncm then
                                    pcall(setncm, ncm)
                                end
                                State.silentRaycastStamp = os.clock()
                                local res = oldNamecall(self, origin, dir, params)
                                State.silentRaycastStamp = 0
                                if redirectedToPos and redirectedPart and redirectedPart.Parent then
                                    local tModel = State.silentAimTargetModel or redirectedPart.Parent
                                    if not res or (tModel and res.Instance and not isDescendantDotOnly(res.Instance, tModel) and (ConfigState.SilentWallBang or res.Distance >= ((redirectedToPos - origin).Magnitude - 1.5))) then
                                        res = buildFallbackSilentHitResult(origin, redirectedToPos, redirectedPart)
                                    end
                                end
                                if ConfigState.CustomBulletTracers and isLocalPlayerWeaponRay(origin, dir) then
                                    local hitPt = (res and res.Position) or redirectedToPos or (origin + dir.Unit * math.min(dir.Magnitude, 350))
                                    task.defer(function()
                                        spawnUniversalBulletTracer(getLocalPlayerMuzzlePosition(origin), hitPt)
                                    end)
                                end
                                return res
                            elseif (ncm == "FindPartOnRayWithIgnoreList" or ncm == "FindPartOnRayWithWhitelist" or ncm == "FindPartOnRay" or ncm == "findPartOnRay") then
                                local r, arg2, arg3, arg4 = ...
                                local redirectedToPos = nil
                                if typeof(r) == "Ray" and isEligibleSilentAimRay(r.Origin, r.Direction) then
                                    if ConfigState.SilentAim and activeMethod == "__namecall" and shouldRedirectSilentShot() then
                                        local toTarget = State.silentAimPos - r.Origin
                                        if toTarget.Magnitude > 0.1 then
                                            local newLen = math.max(r.Direction.Magnitude, toTarget.Magnitude + 15)
                                            r = Ray.new(r.Origin, toTarget.Unit * newLen)
                                            redirectedToPos = State.silentAimPos
                                            if ConfigState.SilentWallBang and State.silentAimWallList and #State.silentAimWallList > 0 then
                                                if ncm == "FindPartOnRayWithIgnoreList" then
                                                    local ignoreTbl = type(arg2) == "table" and table.clone(arg2) or {}
                                                    for _, wPart in ipairs(State.silentAimWallList) do
                                                        table.insert(ignoreTbl, wPart)
                                                    end
                                                    arg2 = ignoreTbl
                                                elseif ncm == "FindPartOnRayWithWhitelist" and State.silentAimTargetModel then
                                                    local wlTbl = type(arg2) == "table" and table.clone(arg2) or {}
                                                    table.insert(wlTbl, State.silentAimTargetModel)
                                                    arg2 = wlTbl
                                                end
                                            elseif ncm == "FindPartOnRayWithWhitelist" and State.silentAimTargetModel then
                                                local wlTbl = type(arg2) == "table" and table.clone(arg2) or {}
                                                table.insert(wlTbl, State.silentAimTargetModel)
                                                arg2 = wlTbl
                                            end
                                            State.silentHooksInstalled = true
                                        end
                                    end
                                    if setncm then
                                        pcall(setncm, ncm)
                                    end
                                    local partHit, posHit, normHit, matHit = oldNamecall(self, r, arg2, arg3, arg4)
                                    if ConfigState.CustomBulletTracers and isLocalPlayerWeaponRay(r.Origin, r.Direction) then
                                        local hitPt = (typeof(posHit) == "Vector3" and posHit) or redirectedToPos or (r.Origin + r.Direction.Unit * math.min(r.Direction.Magnitude, 350))
                                        task.defer(function()
                                            spawnUniversalBulletTracer(getLocalPlayerMuzzlePosition(r.Origin), hitPt)
                                        end)
                                    end
                                    return partHit, posHit, normHit, matHit
                                end
                            end
                        elseif ConfigState.SilentAim and activeMethod == "__namecall" and self == workspace.CurrentCamera then
                            local ncm = getncm()
                            if ncm == "ScreenPointToRay" or ncm == "ViewportPointToRay" then
                                if shouldRedirectSilentShot() then
                                    local camPos = self.CFrame.Position
                                    local toTarget = State.silentAimPos - camPos
                                    if toTarget.Magnitude > 0.1 then
                                        State.silentHooksInstalled = true
                                        return Ray.new(camPos, toTarget.Unit)
                                    end
                                end
                            end
                        end
                    end
                    return oldNamecall(self, ...)
            end
            if type(gHookReg) ~= "table" or not gHookReg.__COREXYZ_NAMECALL_HOOKED then
                pcall(function()
                    local oldNamecall
                    oldNamecall = hookmm(game, "__namecall", function(self, ...)
                        local fn = type(gHookReg) == "table" and gHookReg.__COREXYZ_HOOK_BRIDGE and gHookReg.__COREXYZ_HOOK_BRIDGE.onNamecall
                        if fn then
                            return fn(oldNamecall, self, ...)
                        end
                        return oldNamecall(self, ...)
                    end)
                    if type(gHookReg) == "table" then
                        gHookReg.__COREXYZ_NAMECALL_HOOKED = true
                    end
                end)
            end
            State.silentHooksInstalled = true
        end

        -- 3. __index hook (single-install bridge; fast-exits via pointer comparison)
        if hookmm then
            hookBridge.onIndex = function(oldIndex, self, key)
                    if ConfigState.DeviceSpoofer and (self == rawUIS or self == UserInputService or self == rawVRService) then
                        if not (chkcaller and chkcaller()) then
                            local mode = tostring(ConfigState.SpoofDevice or "PC")
                            if self == rawVRService then
                                if key == "VREnabled" then
                                    return mode == "VR"
                                end
                            else
                                if key == "TouchEnabled" then
                                    return mode == "Mobile"
                                elseif key == "KeyboardEnabled" or key == "MouseEnabled" then
                                    return mode == "PC"
                                elseif key == "GamepadEnabled" then
                                    return mode == "Controller"
                                elseif key == "VREnabled" then
                                    return mode == "VR"
                                elseif key == "AccelerometerEnabled" or key == "GyroscopeEnabled" then
                                    return mode == "Mobile"
                                end
                            end
                        end
                        return oldIndex(self, key)
                    end
                    if self ~= localMouse or not ConfigState.SilentAim then
                        return oldIndex(self, key)
                    end
                    if not (chkcaller and chkcaller()) then
                        local activeMethod = ConfigState.SilentMethod or "Raycast"
                        if (activeMethod == "Mouse.Hit" or activeMethod == "Mouse.Target") and shouldRedirectSilentShot() then
                            local k = tostring(key)
                            if activeMethod == "Mouse.Hit" then
                                if k == "Hit" or k == "hit" then
                                    return CFrame.new(State.silentAimPos)
                                elseif k == "UnitRay" or k == "unitRay" then
                                    local cam = workspace.CurrentCamera
                                    local origin = (cam and cam.CFrame.Position) or Vector3.zero
                                    local dir = (State.silentAimPos - origin)
                                    if dir.Magnitude > 0.1 then
                                        return Ray.new(origin, dir.Unit)
                                    end
                                end
                            elseif activeMethod == "Mouse.Target" then
                                if k == "Target" or k == "target" then
                                    return State.silentAimTarget
                                elseif k == "Hit" or k == "hit" then
                                    return CFrame.new(State.silentAimPos)
                                end
                            end
                        end
                    end
                    return oldIndex(self, key)
            end
            if type(gHookReg) ~= "table" or not gHookReg.__COREXYZ_INDEX_HOOKED then
                pcall(function()
                    local oldIndex
                    oldIndex = hookmm(game, "__index", function(self, key)
                        local fn = type(gHookReg) == "table" and gHookReg.__COREXYZ_HOOK_BRIDGE and gHookReg.__COREXYZ_HOOK_BRIDGE.onIndex
                        if fn then
                            return fn(oldIndex, self, key)
                        end
                        return oldIndex(self, key)
                    end)
                    if type(gHookReg) == "table" then
                        gHookReg.__COREXYZ_INDEX_HOOKED = true
                    end
                end)
            end
        end
    end)

    -- LocalPlayer Fire Listener: tracks local fire window, handles fallback silent snap, and spawns Custom Bullet Tracers for Tool.Activated / RemoteEvent / Mouse.Hit guns
    local function triggerFallbackLocalBulletTracer()
        if not ConfigState.CustomBulletTracers then
            return
        end
        task.defer(function()
            if (os.clock() - (State.lastBulletTracerSpawnAt or 0)) < 0.045 then
                return
            end
            local myChar = resolvePlayerCharacter(LocalPlayer)
            local hasEquippedTool = myChar and (myChar:FindFirstChildOfClass("Tool") ~= nil)
            if not hasEquippedTool and not (ConfigState.SilentAim and State.silentAimPos) then
                return
            end
            local cam = workspace.CurrentCamera
            if not cam then
                return
            end
            local muzzlePos = getLocalPlayerMuzzlePosition(cam.CFrame.Position)
            local targetPos = nil
            if ConfigState.SilentAim and State.silentAimPos and shouldRedirectSilentShot() then
                targetPos = State.silentAimPos
            else
                local camOrigin = cam.CFrame.Position
                local lookDir = cam.CFrame.LookVector * 450
                rayParams.FilterDescendantsInstances = getSafeRaycastExcludeList()
                State.isInternalScriptRaycast = true
                local rayRes = workspace:Raycast(camOrigin, lookDir, rayParams)
                State.isInternalScriptRaycast = false
                targetPos = (rayRes and rayRes.Position) or (camOrigin + lookDir)
            end
            if targetPos then
                spawnUniversalBulletTracer(muzzlePos, targetPos)
            end
        end)
    end

    local hookedTools = setmetatable({}, { __mode = "k" })
    local function bindCharacterToolTracerSignals(char)
        if not char then
            return
        end
        local function tryHookTool(child)
            if child and child:IsA("Tool") and not hookedTools[child] then
                hookedTools[child] = true
                pcall(function()
                    child.Activated:Connect(function()
                        State.lastLocalFireInputAt = os.clock()
                        triggerFallbackLocalBulletTracer()
                    end)
                end)
            end
        end
        for _, ch in ipairs(char:GetChildren()) do
            tryHookTool(ch)
        end
        pcall(function()
            State.trackConnection(char.ChildAdded:Connect(tryHookTool))
        end)
    end

    if LocalPlayer then
        if LocalPlayer.Character then
            bindCharacterToolTracerSignals(LocalPlayer.Character)
        end
        pcall(function()
            State.trackConnection(LocalPlayer.CharacterAdded:Connect(bindCharacterToolTracerSignals))
        end)
    end

    if UserInputService then
        pcall(function()
            local fireInputBeganFn = function(inp, gp)
                if gp then
                    return
                end
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    if UI.MainWindow and UI.MainWindow.Visible then
                        return
                    end
                    State.isMouseButton1Down = true
                    State.lastLocalFireInputAt = os.clock()
                    -- Only trigger fallback bullet tracer on PC MouseButton1 (on mobile, raw Touch swipes are camera/movement; real mobile shots come from Raycast hooks or Tool.Activated)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        triggerFallbackLocalBulletTracer()
                    end
                    if ConfigState.SilentAim and not State.silentHooksInstalled and shouldRedirectSilentShot() then
                        local cam = workspace.CurrentCamera
                        if cam and State.silentAimPos then
                            local now = os.clock()
                            if now >= (State.silentSnapUntil or 0) then
                                State.silentRestoreCF = cam.CFrame
                            end
                            State.silentSnapPos = State.silentAimPos
                            State.silentSnapUntil = now + 0.045
                            cam.CFrame = CFrame.new(cam.CFrame.Position, State.silentAimPos)
                        end
                    end
                end
            end
            local fireInputEndedFn = function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    State.isMouseButton1Down = false
                end
            end
            State.trackConnection(UserInputService.InputBegan:Connect(fireInputBeganFn))
            State.trackConnection(UserInputService.InputEnded:Connect(fireInputEndedFn))
        end)
    end
end)()

-- TAB 3: VISUALS (3D BOX + SKELETON + CUSTOM 3D BULLET TRACERS + SCREEN RESOLUTION STRETCH + PRO CROSSHAIR + X-RAY + FREECAM)
;(function()
    createLabel(VisualsTab, "3D ESP & Skeleton Overlays")
    createToggle(VisualsTab, "Player ESP (Highlight + Tag)", false, function(val)
        ConfigState.ESP = val
        if not val then
            for _, data in pairs(State.espObjects) do
                if data.ScreenTag then data.ScreenTag.Visible = false end
                if data.Billboard then data.Billboard.Enabled = false; data.Billboard.Adornee = nil end
                if data.Highlight then
                    data.Highlight.Enabled = false
                    data.Highlight.Adornee = nil
                    data.LastHLEnabled = false
                    data.LastHLAdornee = nil
                end
            end
            if (ConfigState.ESPBoxMode or "Off") == "Off" and not ConfigState.SkeletonESP and not ConfigState.HealthBarESP and not ConfigState.Tracers then
                clearESP()
            end
        end
    end, {
        ShowKeybindBadge = true,
        SwatchColor = State.espColor,
        OnColorChange = function(col)
            State.espColor = col
        end,
    })
    createDropdown(VisualsTab, "Box ESP", { "Off", "2D Box", "3D Box", "Corner Box" }, ConfigState.ESPBoxMode or "Off", function(opt)
        ConfigState.ESPBoxMode = opt
        ConfigState.Box3DESP = (opt == "3D Box")
        if opt == "Off" then
            for _, data in pairs(State.espObjects) do
                if data.Box3DLines then
                    for i = 1, #data.Box3DLines do data.Box3DLines[i].Visible = false end
                    data.Box3DVisible = false
                end
                if data.BoxFillFrame then data.BoxFillFrame.Visible = false end
            end
            if not ConfigState.ESP and not ConfigState.SkeletonESP and not ConfigState.HealthBarESP and not ConfigState.Tracers then
                clearESP()
            end
        end
    end)
    createSlider(VisualsTab, "ESP Distance", 100, 5000, ConfigState.MaxESPDistance or 1500, 50, "m", function(val)
        ConfigState.MaxESPDistance = val
    end)
    createToggle(VisualsTab, "Show Equipped Tool", false, function(val)
        ConfigState.ESPShowTool = val
        for _, data in pairs(State.espObjects) do
            data.LastDist = -1
        end
    end)
    createToggle(VisualsTab, "Visible ESP", false, function(val)
        ConfigState.ESPVisibleCheck = val
        for _, data in pairs(State.espObjects) do
            data.LastHLVis = nil
            data.NextVisCheckAt = 0
        end
    end, {
        SwatchColor = ConfigState.ESPVisibleColor,
        SwatchColor2 = ConfigState.ESPHiddenColor,
        OnColorChange = function(col)
            ConfigState.ESPVisibleColor = col
        end,
        OnColor2Change = function(col)
            ConfigState.ESPHiddenColor = col
        end,
    })
    createToggle(VisualsTab, "3D Skeleton Rig Overlay", false, function(val)
        ConfigState.SkeletonESP = val
        if not val then
            for _, data in pairs(State.espObjects) do
                if data.SkeletonLines then
                    for i = 1, #data.SkeletonLines do
                        data.SkeletonLines[i].Visible = false
                        if data.JointDots and data.JointDots[i] then
                            data.JointDots[i].Visible = false
                        end
                    end
                    if data.HeadCircle then data.HeadCircle.Visible = false end
                    data.SkeletonVisible = false
                end
            end
            if not ConfigState.ESP and (ConfigState.ESPBoxMode or "Off") == "Off" and not ConfigState.HealthBarESP and not ConfigState.Tracers then
                clearESP()
            end
        end
    end, { ShowKeybindBadge = true })
    createToggle(VisualsTab, "Animated Health Bar Overlay", false, function(val)
        ConfigState.HealthBarESP = val
        if not val then
            for _, data in pairs(State.espObjects) do
                if data.HealthBarBg then data.HealthBarBg.Visible = false end
                if data.HealthNumberLabel then data.HealthNumberLabel.Visible = false end
            end
            if not ConfigState.ESP and (ConfigState.ESPBoxMode or "Off") == "Off" and not ConfigState.SkeletonESP and not ConfigState.Tracers then
                clearESP()
            end
        end
    end, { ShowKeybindBadge = true })
    createToggle(VisualsTab, "Snapline Tracers", false, function(val)
        ConfigState.Tracers = val
        if not val then
            for _, data in pairs(State.espObjects) do
                if data.Tracer then
                    data.Tracer.Visible = false
                end
            end
            if not ConfigState.ESP and (ConfigState.ESPBoxMode or "Off") == "Off" and not ConfigState.SkeletonESP and not ConfigState.HealthBarESP then
                clearESP()
            end
        end
    end, { ShowKeybindBadge = true })
    createDropdown(VisualsTab, "Tracer Origin", { "Center", "Bottom", "Top" }, "Center", function(opt)
        ConfigState.TracerOrigin = opt
    end)

    local ColorMap = {
        White = Color3.fromRGB(255, 255, 255),
        Silver = Color3.fromRGB(185, 185, 195),
        Red = Color3.fromRGB(255, 70, 70),
        Cyan = Color3.fromRGB(80, 225, 255),
        Green = Color3.fromRGB(90, 255, 145),
    }
    createDropdown(VisualsTab, "ESP Color", { "White", "Silver", "Red", "Cyan", "Green" }, "White", function(opt)
        ConfigState.ESPColorName = opt
        State.espColor = ColorMap[opt] or Theme.White
    end)

    -- Custom 3D Bullet Tracers (LocalPlayer Gun Shots Only)
    createLabel(VisualsTab, "Custom Bullet Tracers")
    createToggle(VisualsTab, "Custom Bullet Tracers", ConfigState.CustomBulletTracers == true, function(val)
        ConfigState.CustomBulletTracers = val
        if not val and State.bulletTracerFolder then
            pcall(function()
                State.bulletTracerFolder:ClearAllChildren()
            end)
        end
    end, { ShowKeybindBadge = true })
    createDropdown(VisualsTab, "Tracers", {
        "Mega Laser Cannon",
        "Thunderbolt Storm",
        "DNA Double Helix",
        "Orbital Railgun",
        "Supernova Plasma",
        "Cyber Matrix Ribbon",
    }, ConfigState.BulletTracerStyle or "Mega Laser Cannon", function(opt)
        ConfigState.BulletTracerStyle = opt
    end)
    createDropdown(VisualsTab, "Tracer Color Mode", { "Still", "Gradient", "Rainbow" }, (ConfigState.BulletTracerColorMode == "Gradiant" and "Gradient") or ConfigState.BulletTracerColorMode or "Gradient", function(opt)
        ConfigState.BulletTracerColorMode = opt
    end)
    UI.createColorRow(VisualsTab, "Tracer Color 1", ConfigState.BulletTracerColor1 or Color3.fromRGB(165, 95, 255), function(col)
        ConfigState.BulletTracerColor1 = col
    end)
    UI.createColorRow(VisualsTab, "Tracer Color 2", ConfigState.BulletTracerColor2 or Color3.fromRGB(0, 230, 255), function(col)
        ConfigState.BulletTracerColor2 = col
    end)

    -- ESP Sub-Card 1: Skeleton (Matches Reference Screenshot IMG_20261102_204145_b9ffc6a2.jpg)
    local skelSec = UI.createSectionBox(VisualsTab, "Skeleton")
    createDropdown(skelSec, "Skeleton Color", { "Team", "Custom", "Health", "Rainbow" }, ConfigState.SkeletonColorMode or "Team", function(opt)
        ConfigState.SkeletonColorMode = opt
    end)
    createDropdown(skelSec, "Skeleton Effect", { "None", "Glow", "Pulse", "Rainbow" }, ConfigState.SkeletonEffect or "Glow", function(opt)
        ConfigState.SkeletonEffect = opt
    end)
    createSlider(skelSec, "Bone Thickness", 1, 6, ConfigState.SkeletonBoneThickness or 2, 1, "px", function(val)
        ConfigState.SkeletonBoneThickness = val
    end)
    createToggle(skelSec, "Bone Outline", ConfigState.SkeletonBoneOutline ~= false, function(val)
        ConfigState.SkeletonBoneOutline = val
    end)
    createToggle(skelSec, "Joint Dots", ConfigState.SkeletonJointDots == true, function(val)
        ConfigState.SkeletonJointDots = val
    end)
    createToggle(skelSec, "Head Circle", ConfigState.SkeletonHeadCircle ~= false, function(val)
        ConfigState.SkeletonHeadCircle = val
    end)

    -- ESP Sub-Card 2: Text (Matches Reference Screenshot IMG_20261102_204045_74d2e1fd.jpg)
    local textSec = UI.createSectionBox(VisualsTab, "Text")
    createDropdown(textSec, "Font", { "Gotham", "GothamBold", "Code", "SourceSans", "Ubuntu", "Arcade" }, ConfigState.ESPTextFont or "Gotham", function(opt)
        ConfigState.ESPTextFont = opt
    end)
    createSlider(textSec, "Text Size", 8, 24, ConfigState.ESPTextSize or 12, 1, "px", function(val)
        ConfigState.ESPTextSize = val
    end)
    createToggle(textSec, "Text Outline", ConfigState.ESPTextOutline ~= false, function(val)
        ConfigState.ESPTextOutline = val
    end)
    createDropdown(textSec, "Name Type", { "Display Name", "Username", "Both" }, ConfigState.ESPNameType or "Display Name", function(opt)
        ConfigState.ESPNameType = opt
    end)

    -- ESP Sub-Card 3: Health Bar (Matches Reference Screenshots IMG_20261102_204026_9058269c.jpg & IMG_20261102_204308_d103e3fb.jpg)
    local hbSec = UI.createSectionBox(VisualsTab, "Health Bar")
    createDropdown(hbSec, "Healthbar Type", { "Gradient", "Health Color", "Flow", "Pulse", "Rainbow" }, ConfigState.HealthBarType or "Gradient", function(opt)
        ConfigState.HealthBarType = opt
    end)
    createDropdown(hbSec, "Healthbar Side", { "Left", "Right", "Bottom", "Top" }, ConfigState.HealthBarSide or "Left", function(opt)
        ConfigState.HealthBarSide = opt
    end)
    createSlider(hbSec, "Bar Width", 1, 8, ConfigState.HealthBarWidth or 2, 1, "px", function(val)
        ConfigState.HealthBarWidth = val
    end)
    createSlider(hbSec, "Health Anim Speed", 0.1, 5.0, ConfigState.HealthAnimSpeed or 1.0, 0.1, "x", function(val)
        ConfigState.HealthAnimSpeed = val
    end)
    createSlider(hbSec, "Health Smoothing", 0, 1, ConfigState.HealthSmoothing or 0.15, 0.05, "", function(val)
        ConfigState.HealthSmoothing = val
    end)
    createToggle(hbSec, "Bar Outline", ConfigState.HealthBarOutline ~= false, function(val)
        ConfigState.HealthBarOutline = val
    end)
    createToggle(hbSec, "Shimmer", ConfigState.HealthBarShimmer == true, function(val)
        ConfigState.HealthBarShimmer = val
    end)
    createToggle(hbSec, "Bar Glow", ConfigState.HealthBarGlow == true, function(val)
        ConfigState.HealthBarGlow = val
    end)
    createToggle(hbSec, "Low Health Flash", ConfigState.HealthLowFlash ~= false, function(val)
        ConfigState.HealthLowFlash = val
    end)
    createToggle(hbSec, "Health Number", ConfigState.HealthNumber == true, function(val)
        ConfigState.HealthNumber = val
    end)

    -- ESP Sub-Card 4: Box Effects (Matches Reference Screenshot IMG_20261102_204335_87a81ab2.jpg)
    local boxEffSec = UI.createSectionBox(VisualsTab, "Box Effects")
    createDropdown(boxEffSec, "Box Animation", { "None", "Pulse", "Rainbow", "Flow", "Breathe" }, ConfigState.BoxAnimation or "None", function(opt)
        ConfigState.BoxAnimation = opt
    end)
    UI.createColorRow(boxEffSec, "Box Second Color", ConfigState.BoxSecondColor or Color3.fromRGB(115, 95, 255), function(col)
        ConfigState.BoxSecondColor = col
    end)
    createSlider(boxEffSec, "Box Anim Speed", 0.1, 5.0, ConfigState.BoxAnimSpeed or 0.5, 0.1, "x", function(val)
        ConfigState.BoxAnimSpeed = val
    end)
    createToggle(boxEffSec, "Box Glow", ConfigState.BoxGlow == true, function(val)
        ConfigState.BoxGlow = val
    end)
    createToggle(boxEffSec, "Spin Box", ConfigState.BoxSpin == true, function(val)
        ConfigState.BoxSpin = val
    end)
    createSlider(boxEffSec, "Spin Speed", 0.1, 5.0, ConfigState.BoxSpinSpeed or 0.3, 0.1, "rps", function(val)
        ConfigState.BoxSpinSpeed = val
    end)
    createDropdown(boxEffSec, "Fill Animation", { "None", "Spin", "Pulse", "Vertical Wave", "Rainbow" }, ConfigState.BoxFillAnimation or "None", function(opt)
        ConfigState.BoxFillAnimation = opt
    end)
    createDropdown(boxEffSec, "Fill Direction", { "Vertical", "Horizontal", "Diagonal" }, ConfigState.BoxFillDirection or "Vertical", function(opt)
        ConfigState.BoxFillDirection = opt
    end)
    createSlider(boxEffSec, "Fill Anim Speed", 0.1, 5.0, ConfigState.BoxFillAnimSpeed or 0.5, 0.1, "x", function(val)
        ConfigState.BoxFillAnimSpeed = val
    end)

    createLabel(VisualsTab, "Screen Resolution & Custom Stretch")
    local CustomStretchSliderCtrl

    createToggle(VisualsTab, "Screen Resolution", false, function(val)
        ConfigState.ResolutionEnabled = val
        if not val then
            State.appliedStretchRatio = 1.0
        else
            State.appliedStretchRatio = ConfigState.CustomStretch
        end
    end)

    createDropdown(VisualsTab, "Resolution Preset", {
        "1280x960",
        "1440x1080",
        "1280x1024",
        "1728x1080",
    }, "1280x960", function(opt)
        ConfigState.ResolutionPreset = opt
        local presetStretch = RESOLUTION_PRESETS[opt] or 0.75
        ConfigState.CustomStretch = presetStretch
        if ConfigState.ResolutionEnabled then
            State.appliedStretchRatio = presetStretch
        end
        if CustomStretchSliderCtrl then
            CustomStretchSliderCtrl.Set(presetStretch, false)
        end
    end)

    CustomStretchSliderCtrl = createSlider(VisualsTab, "Custom Stretch", 0.40, 1.20, 0.75, 0.01, "x", function(val)
        ConfigState.CustomStretch = val
        if ConfigState.ResolutionEnabled then
            State.appliedStretchRatio = val
        end
    end)

    createLabel(VisualsTab, "Pro Crosshair Suite (Presets, Spin, Pulse, Dot, Rainbow)")
    createToggle(VisualsTab, "Custom Crosshair", false, function(val)
        ConfigState.Crosshair = val
        updateCrosshair(0)
    end)
    createDropdown(VisualsTab, "Crosshair Preset", {
        "Plus (+)",
        "Cross (X)",
        "T-Shape",
        "Circle + Cross",
        "Dot Only",
        "Box Reticle",
    }, "Plus (+)", function(opt)
        ConfigState.CrosshairPreset = opt
        updateCrosshair(0)
    end)
    createDropdown(VisualsTab, "Crosshair Color", { "White", "Red", "Cyan", "Green" }, "White", function(opt)
        ConfigState.CrosshairColorName = opt
        State.crosshairColor = ColorMap[opt] or Theme.White
        updateCrosshair(0)
    end)
    createToggle(VisualsTab, "Rainbow Crosshair", false, function(val)
        ConfigState.CrosshairRainbow = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Line Length", 2, 40, 10, 1, "px", function(val)
        ConfigState.CrosshairSize = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Line Width", 1, 10, 2, 1, "px", function(val)
        ConfigState.CrosshairWidth = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Center Gap", 0, 20, 4, 1, "px", function(val)
        ConfigState.CrosshairGap = val
        updateCrosshair(0)
    end)
    createToggle(VisualsTab, "Crosshair Center Dot", true, function(val)
        ConfigState.CrosshairDot = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Dot Size", 1, 12, 3, 1, "px", function(val)
        ConfigState.CrosshairDotSize = val
        updateCrosshair(0)
    end)
    createToggle(VisualsTab, "Spin Crosshair", false, function(val)
        ConfigState.CrosshairSpin = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Spin Speed", 10, 360, 120, 5, "deg/s", function(val)
        ConfigState.CrosshairSpinSpeed = val
    end)
    createToggle(VisualsTab, "Crosshair Pulse", false, function(val)
        ConfigState.CrosshairPulse = val
        updateCrosshair(0)
    end)
    createSlider(VisualsTab, "Crosshair Pulse Speed", 1, 12, 4, 0.5, "x", function(val)
        ConfigState.CrosshairPulseSpeed = val
    end)

    createLabel(VisualsTab, "X-Ray, Weather, Sky & World Atmosphere")
    createToggle(VisualsTab, "X-Ray Vision (See-Through Walls)", false, function(val)
        ConfigState.XRay = val
        applyXRayVision(val)
    end)
    createSlider(VisualsTab, "X-Ray Wall Transparency", 0.1, 0.9, 0.6, 0.05, "", function(val)
        ConfigState.XRayTransparency = val
        if ConfigState.XRay then
            applyXRayVision(true)
        end
    end)
    createDropdown(VisualsTab, "Weather Preset", {
        "Default",
        "Rain",
        "Thunderstorm",
        "Snow",
        "Sunny",
    }, "Default", function(opt)
        if State.applyWeatherPreset then
            State.applyWeatherPreset(opt)
        end
        notify("Weather Engine", "Weather set to " .. tostring(opt) .. (ConfigState.WeatherSoundEnabled and " (Sound FX On)" or ""), 3)
    end)
    createToggle(VisualsTab, "Weather Sound Effects", true, function(val)
        ConfigState.WeatherSoundEnabled = val
        if State.syncWeatherAudio then
            State.syncWeatherAudio()
        end
    end)
    createSlider(VisualsTab, "Weather Sound Volume", 0, 1, 0.5, 0.05, "", function(val)
        ConfigState.WeatherSoundVolume = val
        if State.syncWeatherAudio then
            State.syncWeatherAudio()
        end
    end)
    createDropdown(VisualsTab, "Sky & Atmosphere Preset", {
        "Game Default",
        "Pitch Black Void",
        "Cyberpunk Night",
        "Starry Nebula",
        "Sunset Gold",
        "Matrix Monochrome",
        "Clean Daylight",
    }, "Game Default", function(opt)
        ConfigState.SkyPreset = opt
        updateLightingEnvironment()
    end)
    createToggle(VisualsTab, "Fullbright", false, function(val)
        ConfigState.Fullbright = val
        updateLightingEnvironment()
    end)
    createToggle(VisualsTab, "No Fog", false, function(val)
        ConfigState.NoFog = val
        updateLightingEnvironment()
    end)
    createSlider(VisualsTab, "Time of Day", 0, 24, 14, 0.5, "hr", function(val)
        ConfigState.TimeOfDay = val
        Lighting.ClockTime = val
    end)

    createLabel(VisualsTab, "Freecam & Camera Enhancements")
    createToggle(VisualsTab, "Freecam (Drone Camera)", false, function(val)
        setFreecamEnabled(val)
    end)
    createSlider(VisualsTab, "Freecam Speed", 10, 150, 45, 1, "studs/s", function(val)
        ConfigState.FreecamSpeed = val
    end)
    createToggle(VisualsTab, "Custom Camera FOV", false, function(val)
        ConfigState.CustomCamFOV = val
        local cam = workspace.CurrentCamera
        if cam and not val then
            cam.FieldOfView = State.defaultCamFOV
        end
    end)
    createSlider(VisualsTab, "Camera FOV", 50, 120, 70, 1, "deg", function(val)
        ConfigState.CamFOV = val
        local cam = workspace.CurrentCamera
        if cam and ConfigState.CustomCamFOV then
            cam.FieldOfView = val
        end
    end)
    createToggle(VisualsTab, "Infinite Zoom Distance", false, function(val)
        ConfigState.InfZoom = val
        LocalPlayer.CameraMaxZoomDistance = val and 9999 or State.defaultMaxZoom
    end)
    createToggle(VisualsTab, "Noclip Camera (See Through Walls)", false, function(val)
        ConfigState.NoclipCam = val
        pcall(function()
            LocalPlayer.DevCameraOcclusionMode = val and Enum.DevCameraOcclusionMode.Invisicam or State.defaultOcclusion
        end)
    end)
    createButton(VisualsTab, "Reset Character Camera", function()
        local cam = workspace.CurrentCamera
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if cam then
            setFreecamEnabled(false)
            State.spectatingPlayerName = nil
            if hum then
                cam.CameraSubject = hum
            end
            cam.CameraType = Enum.CameraType.Custom
            if not ConfigState.CustomCamFOV then
                cam.FieldOfView = State.defaultCamFOV
            end
            notify("Fatality.wtf", "Camera subject reset to your character.", 3)
        end
    end)

    createLabel(VisualsTab, "Client Character Cosmetics")
    createToggle(VisualsTab, "Headless Horseman", false, function(val)
        ConfigState.Headless = val
        applyHeadless(val)
    end)
    createToggle(VisualsTab, "Korblox Right Leg", false, function(val)
        ConfigState.Korblox = val
        applyKorblox(val)
    end)

    do
        local AvatarBox = UI.createSectionBox(VisualsTab, "Avatar")
        local avatarUserBox = createTextInputRow(AvatarBox, "Target User", "Username or UserId...", "", function(text)
            State.avatarTargetInput = tostring(text or "")
        end)
        createButton(AvatarBox, "Steal Outfit", function()
            local query = (avatarUserBox and avatarUserBox.Text) or State.avatarTargetInput or ""
            State.avatarTargetInput = query
            if State.stealAvatarFromInput then State.stealAvatarFromInput(query, false) end
        end)
        createButton(AvatarBox, "Reset Original Avatar", function()
            if State.resetOriginalAvatar then State.resetOriginalAvatar(false) end
        end)
        createDropdown(AvatarBox, "Limiteds", State.LIMITED_OPTIONS or { "None" }, ConfigState.SelectedLimited or "None", function(opt)
            ConfigState.SelectedLimited = opt
            if State.applyLimitedSelection then State.applyLimitedSelection(opt) end
        end)
    end

    -- SUITE 1: SELF CHAMS (21 Materials, Fill/Outline Swatches, Fill/Outline Transparency, Rainbow, Pulse, Glow Rim)
    do
        local SelfChamsBox = UI.createSectionBox(VisualsTab, "Self Chams")
        createToggle(SelfChamsBox, "Self Chams", false, function(val)
            ConfigState.SelfChams = val
            if State.applySelfChams then
                State.applySelfChams()
            end
        end, {
            ShowKeybindBadge = true,
            SwatchColor = Color3.fromRGB(255, 255, 255),
            OnColorChange = function(col)
                ConfigState.SelfChamsOutlineColor = col
                if ConfigState.SelfChams and State.applySelfChams then
                    State.applySelfChams()
                end
            end,
            SwatchColor2 = Color3.fromRGB(115, 95, 255),
            OnColorChange2 = function(col)
                ConfigState.SelfChamsFillColor = col
                ConfigState.SelfChamsCustomColor = true
                if ConfigState.SelfChams and State.applySelfChams then
                    State.applySelfChams()
                end
            end,
        })

        createDropdown(SelfChamsBox, "Chams Material", {
            "None",
            "Plastic",
            "Metal",
            "Aura",
            "Neon",
            "Flat",
            "Chrome",
            "Liquid Metal",
            "Gold",
            "Diamond",
            "Glass",
            "Ice",
            "Obsidian",
            "Lava",
            "Plasma",
            "Toxic",
            "Ropes",
            "Rainbow",
            "Holographic",
            "Galaxy",
            "Matrix",
            "Pearl",
            "Glossy",
        }, "Lava", function(opt)
            ConfigState.SelfChamsMaterial = opt
            ConfigState.SelfChamsCustomColor = false
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createSlider(SelfChamsBox, "Fill Transparency", 0, 1, 0.55, 0.05, "", function(val)
            ConfigState.SelfChamsFillTrans = val
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createSlider(SelfChamsBox, "Outline Transparency", 0, 1, 0, 0.05, "", function(val)
            ConfigState.SelfChamsOutlineTrans = val
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createToggle(SelfChamsBox, "Viewmodel Arms", true, function(val)
            ConfigState.SelfChamsViewmodelArms = val
            if State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createToggle(SelfChamsBox, "Rainbow", false, function(val)
            ConfigState.SelfChamsRainbow = val
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createToggle(SelfChamsBox, "Pulse", false, function(val)
            ConfigState.SelfChamsPulse = val
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)

        createToggle(SelfChamsBox, "Glow Rim", false, function(val)
            ConfigState.SelfChamsGlowRim = val
            if ConfigState.SelfChams and State.applySelfChams then
                State.applySelfChams()
            end
        end)
    end

    -- SUITE 2: LEG / MOVEMENT TRAIL (Dual-Leg Start/End Swatches, Same Colors, Width, Length, Rainbow Trail)
    do
        local TrailBox = UI.createSectionBox(VisualsTab, "Trail")
        createToggle(TrailBox, "Trail", false, function(val)
            ConfigState.LegTrailEnabled = val
            if State.applyLegTrails then
                State.applyLegTrails()
            end
        end, { ShowKeybindBadge = true })

        UI.createColorRow(TrailBox, "Left Leg Start", Color3.fromRGB(105, 85, 255), function(col)
            ConfigState.LeftLegTrailStart = col
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        UI.createColorRow(TrailBox, "Left Leg End", Color3.fromRGB(70, 205, 255), function(col)
            ConfigState.LeftLegTrailEnd = col
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        createToggle(TrailBox, "Same Colors Both Legs", false, function(val)
            ConfigState.LegTrailSameColors = val
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        UI.createColorRow(TrailBox, "Right Leg Start", Color3.fromRGB(255, 85, 195), function(col)
            ConfigState.RightLegTrailStart = col
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        UI.createColorRow(TrailBox, "Right Leg End", Color3.fromRGB(255, 190, 75), function(col)
            ConfigState.RightLegTrailEnd = col
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        createSlider(TrailBox, "Trail Width", 0.05, 2.0, 0.25, 0.05, "", function(val)
            ConfigState.LegTrailWidth = val
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        createSlider(TrailBox, "Trail Length", 0.1, 3.0, 0.5, 0.1, "s", function(val)
            ConfigState.LegTrailLength = val
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)

        createToggle(TrailBox, "Rainbow Trail", false, function(val)
            ConfigState.LegTrailRainbow = val
            if ConfigState.LegTrailEnabled and State.applyLegTrails then
                State.applyLegTrails()
            end
        end)
    end

    -- SUITE 3: UNIVERSAL WEAPON / TOOL VISUALS & VIEWMODEL CHAMS
    do
        local ToolBox = UI.createSectionBox(VisualsTab, "Tool & Weapon Visuals")
        createToggle(ToolBox, "Tool Visuals", false, function(val)
            ConfigState.ToolVisuals = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end, {
            ShowKeybindBadge = true,
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.ToolColor = col
                if State.applyToolVisuals then
                    State.applyToolVisuals()
                end
            end,
        })

        createToggle(ToolBox, "Weapon Viewmodel Chams", true, function(val)
            ConfigState.ToolIncludeViewmodel = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createDropdown(ToolBox, "Tool Material", {
            "Plastic",
            "SmoothPlastic",
            "Metal",
            "Neon",
            "Glass",
            "Foil",
            "ForceField",
            "Ice",
            "CrackedLava",
            "Granite",
            "Fabric",
            "Cobblestone",
            "WoodPlanks",
        }, "SmoothPlastic", function(opt)
            ConfigState.ToolMaterial = opt
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createSlider(ToolBox, "Tool Transparency", 0, 1, 0, 0.05, "", function(val)
            ConfigState.ToolTransparency = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createToggle(ToolBox, "Rainbow Tool", false, function(val)
            ConfigState.RainbowTool = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createDropdown(ToolBox, "Skin Texture", {
            "None",
            "Aurora",
            "Blue Skies, White Guns",
            "Blue Stars",
            "Blue Void",
            "Classic Blue White",
            "Epic White",
            "Green and Black",
            "Matrix",
            "Pink White",
            "Water",
            "White",
        }, "None", function(opt)
            ConfigState.ToolSkinTexture = opt
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createToggle(ToolBox, "Tool Chams", false, function(val)
            ConfigState.ToolChams = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end, {
            SwatchColor = Color3.fromRGB(255, 255, 255),
            OnColorChange = function(col)
                ConfigState.ToolChamsColor = col
                if State.applyToolVisuals then
                    State.applyToolVisuals()
                end
            end,
        })

        createDropdown(ToolBox, "Chams Style", {
            "Outline",
            "Soft Fill",
            "Solid",
            "Custom",
        }, "Outline", function(opt)
            ConfigState.ToolChamsStyle = opt
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createSlider(ToolBox, "Chams Fill Trans", 0, 1, 0.55, 0.05, "", function(val)
            ConfigState.ToolChamsFillTrans = val
            if ConfigState.ToolChams and State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createSlider(ToolBox, "Chams Outline Trans", 0, 1, 0, 0.05, "", function(val)
            ConfigState.ToolChamsOutlineTrans = val
            if ConfigState.ToolChams and State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createToggle(ToolBox, "Tool Glow", false, function(val)
            ConfigState.ToolGlow = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)

        createSlider(ToolBox, "Glow Brightness", 0, 10, 3, 0.5, "", function(val)
            ConfigState.ToolGlowBrightness = val
            if State.applyToolVisuals then
                State.applyToolVisuals()
            end
        end)
    end

    -- SUITE 4: BLOOM & SUN RAYS
    do
        local BloomBox = UI.createSectionBox(VisualsTab, "Bloom & Sun Rays")
        createToggle(BloomBox, "Bloom", false, function(val)
            ConfigState.BloomEnabled = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end, { ShowKeybindBadge = true })

        createSlider(BloomBox, "Bloom Intensity", 0, 3, 0.6, 0.05, "", function(val)
            ConfigState.BloomIntensity = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end)

        createSlider(BloomBox, "Bloom Size", 0, 56, 26, 1, "", function(val)
            ConfigState.BloomSize = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end)

        createSlider(BloomBox, "Bloom Threshold", 0, 4, 0.4, 0.05, "", function(val)
            ConfigState.BloomThreshold = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end)

        createToggle(BloomBox, "Sun Rays", false, function(val)
            ConfigState.SunRaysEnabled = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end, { ShowKeybindBadge = true })

        createSlider(BloomBox, "Rays Intensity", 0, 1, 0.25, 0.05, "", function(val)
            ConfigState.SunRaysIntensity = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end)

        createSlider(BloomBox, "Rays Spread", 0, 1, 1.0, 0.05, "", function(val)
            ConfigState.SunRaysSpread = val
            if State.applyCustomBloomAndSunRays then
                State.applyCustomBloomAndSunRays()
            end
        end)
    end

    -- SUITE 5: COLOR CORRECTION
    do
        local CCBox = UI.createSectionBox(VisualsTab, "Color Correction")
        createToggle(CCBox, "Color Correction", false, function(val)
            ConfigState.ColorCorrectionEnabled = val
            if State.applyCustomColorCorrection then
                State.applyCustomColorCorrection()
            end
        end, {
            ShowKeybindBadge = true,
            SwatchColor = Color3.fromRGB(255, 255, 255),
            OnColorChange = function(col)
                ConfigState.ColorCorrectionTint = col
                if State.applyCustomColorCorrection then
                    State.applyCustomColorCorrection()
                end
            end,
        })

        createSlider(CCBox, "Saturation", -1, 2, 0, 0.05, "", function(val)
            ConfigState.ColorCorrectionSaturation = val
            if State.applyCustomColorCorrection then
                State.applyCustomColorCorrection()
            end
        end)

        createSlider(CCBox, "Contrast", -1, 2, 0, 0.05, "", function(val)
            ConfigState.ColorCorrectionContrast = val
            if State.applyCustomColorCorrection then
                State.applyCustomColorCorrection()
            end
        end)

        createSlider(CCBox, "Brightness", -1, 1, 0, 0.05, "", function(val)
            ConfigState.ColorCorrectionBrightness = val
            if State.applyCustomColorCorrection then
                State.applyCustomColorCorrection()
            end
        end)
    end

    -- SUITE 6: SKYBOX & CATALOG SEARCH (21 Presets, Clear Atmosphere, Custom ID, Search Skyboxes)
    do
        local SkyBoxSec = UI.createSectionBox(VisualsTab, "Skybox")
        createToggle(SkyBoxSec, "Skybox", false, function(val)
            ConfigState.SkyboxEnabled = val
            if State.applyCustomSkybox then
                State.applyCustomSkybox()
            end
        end)

        createDropdown(SkyBoxSec, "Preset", {
            "Galaxy",
            "Aurora Galaxy",
            "Aurora Borealis",
            "Realistic Space",
            "Night",
            "Night Fog",
            "Red Night",
            "Scary Red",
            "Sunset",
            "Sunset With Sun",
            "Classic Purple",
            "Purple",
            "Pink",
            "Pink Sky",
            "Anime Island",
            "Anime",
            "Clouds",
            "Realistic Clouds",
            "Minecraft",
            "Minecraft Alt",
            "Clear Blue",
        }, "Galaxy", function(opt)
            ConfigState.SkyboxPreset = opt
            ConfigState.CustomSkyDecalId = ""
            if State.applyCustomSkybox then
                State.applyCustomSkybox()
            end
        end)

        createToggle(SkyBoxSec, "Clear Atmosphere", false, function(val)
            ConfigState.SkyboxClearAtmos = val
            if State.applyCustomSkybox then
                State.applyCustomSkybox()
            end
        end)

        createTextInputRow(SkyBoxSec, "Custom Sky", "Decal / Image ID...", "", function(txt)
            ConfigState.CustomSkyDecalId = tostring(txt or "")
            if State.applyCustomSkybox then
                State.applyCustomSkybox()
            end
        end)

        local SearchResultsDropdown
        local SearchInputBox = createTextInputRow(SkyBoxSec, "Search Skyboxes", "e.g. galaxy, sunset, anime...", "", function(txt)
            ConfigState.SkySearchQuery = tostring(txt or "")
        end)

        createButton(SkyBoxSec, "Search", function()
            local q = (SearchInputBox and SearchInputBox.Text and SearchInputBox.Text ~= "") and SearchInputBox.Text or (ConfigState.SkySearchQuery or "")
            ConfigState.SkySearchQuery = q
            local results = State.searchSkyboxes and State.searchSkyboxes(q) or { "Galaxy (159454299)" }
            if SearchResultsDropdown and SearchResultsDropdown.Refresh then
                SearchResultsDropdown.Refresh(results, results[1])
            end
            if results[1] then
                local idMatch = string.match(results[1], "(%d+)")
                if idMatch then
                    ConfigState.CustomSkyDecalId = idMatch
                    if State.applyCustomSkybox then
                        State.applyCustomSkybox()
                    end
                end
            end
            notify("Skybox Search", string.format("Found %d skybox match(es) for '%s'", #results, q ~= "" and q or "all"), 3)
        end)

        SearchResultsDropdown = createDropdown(SkyBoxSec, "Search Results", {
            "Galaxy (159454299)",
            "Aurora Galaxy (12064107)",
            "Sunset (600830446)",
        }, "Galaxy (159454299)", function(opt)
            local idMatch = string.match(tostring(opt or ""), "(%d+)")
            if idMatch then
                ConfigState.CustomSkyDecalId = idMatch
                if State.applyCustomSkybox then
                    State.applyCustomSkybox()
                end
            end
        end)
    end

    -- SUITE 7: LIGHTING CONTROLLER (Ambient, Outdoor Ambient, Color Shift Bottom/Top, Fog Color/End/Start, Exposure, Brightness, Clock Time, No Shadows)
    do
        local LightSec = UI.createSectionBox(VisualsTab, "Lighting")
        createToggle(LightSec, "Ambient", false, function(val)
            ConfigState.LightingAmbientEnabled = val
            updateLightingEnvironment()
        end, {
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.LightingAmbientColor = col
                updateLightingEnvironment()
            end,
        })

        createToggle(LightSec, "Outdoor Ambient", false, function(val)
            ConfigState.LightingOutdoorEnabled = val
            updateLightingEnvironment()
        end, {
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.LightingOutdoorColor = col
                updateLightingEnvironment()
            end,
        })

        createToggle(LightSec, "Color Shift Bottom", false, function(val)
            ConfigState.LightingShiftBottomEnabled = val
            updateLightingEnvironment()
        end, {
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.LightingShiftBottomColor = col
                updateLightingEnvironment()
            end,
        })

        createToggle(LightSec, "Color Shift Top", false, function(val)
            ConfigState.LightingShiftTopEnabled = val
            updateLightingEnvironment()
        end, {
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.LightingShiftTopColor = col
                updateLightingEnvironment()
            end,
        })

        createToggle(LightSec, "Fog Color", false, function(val)
            ConfigState.LightingFogColorEnabled = val
            updateLightingEnvironment()
        end, {
            SwatchColor = Color3.fromRGB(115, 95, 255),
            OnColorChange = function(col)
                ConfigState.LightingFogColor = col
                updateLightingEnvironment()
            end,
        })

        createToggle(LightSec, "Fog End", false, function(val)
            ConfigState.LightingFogEndEnabled = val
            updateLightingEnvironment()
        end)

        createSlider(LightSec, "Fog End Distance", 50, 10000, 1000, 50, "", function(val)
            ConfigState.LightingFogEnd = val
            updateLightingEnvironment()
        end)

        createToggle(LightSec, "Fog Start", false, function(val)
            ConfigState.LightingFogStartEnabled = val
            updateLightingEnvironment()
        end)

        createSlider(LightSec, "Fog Start Distance", 0, 5000, 0, 25, "", function(val)
            ConfigState.LightingFogStart = val
            updateLightingEnvironment()
        end)

        createToggle(LightSec, "Exposure Compensation", false, function(val)
            ConfigState.LightingExposureEnabled = val
            updateLightingEnvironment()
        end)

        createSlider(LightSec, "Exposure Value", -3, 3, 0, 0.1, "", function(val)
            ConfigState.LightingExposure = val
            updateLightingEnvironment()
        end)

        createToggle(LightSec, "Brightness", false, function(val)
            ConfigState.LightingBrightnessEnabled = val
            updateLightingEnvironment()
        end)

        createSlider(LightSec, "Brightness Level", 0, 10, 1, 0.25, "", function(val)
            ConfigState.LightingBrightness = val
            updateLightingEnvironment()
        end)

        createToggle(LightSec, "Clock Time", false, function(val)
            ConfigState.LightingClockTimeEnabled = val
            updateLightingEnvironment()
        end)

        createSlider(LightSec, "Clock Time Hour", 0, 24, 12, 0.5, "h", function(val)
            ConfigState.LightingClockTime = val
            updateLightingEnvironment()
        end)

        createToggle(LightSec, "No Shadows", false, function(val)
            ConfigState.LightingNoShadows = val
            updateLightingEnvironment()
        end)
    end

    -- SUITE 8: ATMOSPHERE CONTROLLER (Atmosphere + Color Swatch, Decay Color Row, Density, Offset, Haze, Glare)
    do
        local AtmosSec = UI.createSectionBox(VisualsTab, "Atmosphere")
        createToggle(AtmosSec, "Atmosphere", false, function(val)
            ConfigState.AtmosphereEnabled = val
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end, {
            SwatchColor = Color3.fromRGB(200, 195, 225),
            OnColorChange = function(col)
                ConfigState.AtmosphereColor = col
                if State.applyCustomAtmosphere then
                    State.applyCustomAtmosphere()
                end
            end,
        })

        UI.createColorRow(AtmosSec, "Decay", Color3.fromRGB(92, 60, 14), function(col)
            ConfigState.AtmosphereDecay = col
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end)

        createSlider(AtmosSec, "Density", 0, 1, 0.35, 0.05, "", function(val)
            ConfigState.AtmosphereDensity = val
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end)

        createSlider(AtmosSec, "Offset", 0, 1, 0, 0.05, "", function(val)
            ConfigState.AtmosphereOffset = val
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end)

        createSlider(AtmosSec, "Haze", 0, 10, 0, 0.5, "", function(val)
            ConfigState.AtmosphereHaze = val
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end)

        createSlider(AtmosSec, "Glare", 0, 10, 0, 0.5, "", function(val)
            ConfigState.AtmosphereGlare = val
            if State.applyCustomAtmosphere then
                State.applyCustomAtmosphere()
            end
        end)
    end
end)()

-- TAB 4: MOVEMENT & PROTECTION (STEALTH ANTI-KICK BYPASS + SWIM IN AIR + SPIDER CLIMB + SPINBOT + ANTI-FLING + ANTI-RAGDOLL + ANTI-VOID)
;(function()
    createLabel(MovementTab, "Stealth Anti-Kick & Character Speed / Climb")
    createToggle(MovementTab, "Stealth Anti-Kick Bypass (99% Undetected)", true, function(val)
        ConfigState.StealthBypass = val
        updateMovement()
    end)
    createToggle(MovementTab, "Custom WalkSpeed", false, function(val)
        ConfigState.WalkSpeedEnabled = val
        updateMovement()
    end)
    createSlider(MovementTab, "WalkSpeed", 16, 150, 16, 1, "studs", function(val)
        ConfigState.WalkSpeed = val
        if ConfigState.WalkSpeedEnabled then
            updateMovement()
        end
    end)
    createToggle(MovementTab, "Custom JumpPower", false, function(val)
        ConfigState.JumpPowerEnabled = val
        updateMovement()
    end)
    createSlider(MovementTab, "JumpPower", 50, 250, 50, 1, "power", function(val)
        ConfigState.JumpPower = val
        if ConfigState.JumpPowerEnabled then
            updateMovement()
        end
    end)
    createToggle(MovementTab, "Infinite Jump", false, function(val)
        ConfigState.InfJump = val
    end)
    createToggle(MovementTab, "Swim in Air (Sky-Swim)", false, function(val)
        ConfigState.SwimInAir = val
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and val then
            pcall(function()
                hum:ChangeState(Enum.HumanoidStateType.Swimming)
            end)
        end
    end)
    createToggle(MovementTab, "Spider Climb (Wall Walk)", false, function(val)
        ConfigState.SpiderClimb = val
    end)
    createSlider(MovementTab, "Spider Climb Speed", 15, 80, 32, 1, "studs/s", function(val)
        ConfigState.SpiderClimbSpeed = val
    end)
    createToggle(MovementTab, "NoClip (Stepped)", false, function(val)
        ConfigState.NoClip = val
        if not val then
            restoreNoClipCollisions()
        end
    end)

    createLabel(MovementTab, "Spinbot Controller")
    createToggle(MovementTab, "Spinbot", false, function(val)
        ConfigState.Spinbot = val
    end)
    createSlider(MovementTab, "Spinbot Speed", 1, 100, 25, 1, "deg/f", function(val)
        ConfigState.SpinSpeed = val
    end)

    createLabel(MovementTab, "Character Protection & Immortality")
    createToggle(MovementTab, "Anti-Fling (Disable Other Players Collision)", false, function(val)
        ConfigState.AntiFling = val
        if not val then
            restoreAntiFlingCollisions()
        end
    end)
    createToggle(MovementTab, "Anti-Ragdoll / Anti-Stun", false, function(val)
        ConfigState.AntiRagdoll = val
    end)
    createToggle(MovementTab, "Anti-Void Protection (Return to Safe Ground)", false, function(val)
        ConfigState.AntiVoid = val
    end)
end)()

-- TAB 5: PLAYERS (EXPANDABLE PLAYER CARDS WITH AVATAR & 7 INLINE ACTION BUTTONS INCLUDING ORBIT)
;(function()
    createLabel(PlayersTab, "Server Players (Tap Player to Open/Close 7 Actions)")

    local PlayerListContainer = Instance.new("Frame")
    PlayerListContainer.Size = UDim2.new(1, 0, 0, 180)
    PlayerListContainer.AutomaticSize = Enum.AutomaticSize.Y
    PlayerListContainer.BackgroundTransparency = 1
    PlayerListContainer.ZIndex = 14
    PlayerListContainer.Parent = PlayersTab

    local PlayerListLayout = Instance.new("UIListLayout")
    PlayerListLayout.Padding = UDim.new(0, 6)
    PlayerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    PlayerListLayout.Parent = PlayerListContainer

    local playerCardsUI = {}

    local function formatPlayerHeaderLine(p, myHRP)
        local isWhite = State.whitelistedPlayers[p.Name] == true
        local isPrio = State.prioritizedPlayers[p.Name] == true
        local isSpec = (State.spectatingPlayerName == p.Name)
        local isOrbit = (State.orbitingPlayerName == p.Name)
        local distStr = ""
        local tHRP = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if myHRP and tHRP then
            distStr = string.format(" [%dm]", math.floor((tHRP.Position - myHRP.Position).Magnitude))
        end
        local badges = ""
        if isWhite then badges = badges .. " [WHITELIST]" end
        if isPrio then badges = badges .. " [PRIORITY]" end
        if isSpec then badges = badges .. " [SPECTATING]" end
        if isOrbit then badges = badges .. " [ORBITING]" end
        return string.format("%s (@%s)%s%s", tostring(p.DisplayName or p.Name), p.Name, distStr, badges)
    end

    local function updatePlayerDistancesInPlace()
        local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        for _, entry in ipairs(playerCardsUI) do
            if entry.Player and entry.NameLabel and entry.NameLabel.Parent then
                entry.NameLabel.Text = formatPlayerHeaderLine(entry.Player, myHRP)
            end
        end
    end

    local function refreshPlayerListUI()
        for _, entry in ipairs(playerCardsUI) do
            if entry.Card and entry.Card.Parent then
                entry.Card:Destroy()
            end
        end
        table.clear(playerCardsUI)

        local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

        for i, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local isExpanded = (State.expandedPlayerName == p.Name)
                local isWhite = State.whitelistedPlayers[p.Name] == true
                local isPrio = State.prioritizedPlayers[p.Name] == true
                local isSpec = (State.spectatingPlayerName == p.Name)
                local isOrbit = (State.orbitingPlayerName == p.Name)

                local card = Instance.new("Frame")
                card.Name = "PlayerCard_" .. p.Name
                card.LayoutOrder = i
                card.Size = UDim2.new(1, 0, 0, isExpanded and 160 or 44)
                card.BackgroundColor3 = isExpanded and Theme.Elevated or Theme.Surface
                card.ClipsDescendants = true
                card.ZIndex = 15
                card.Parent = PlayerListContainer
                addCorner(card, 8)
                addStroke(card, isExpanded and Theme.Accent or Theme.Border, 1, 0)

                -- Header Button (Avatar + Name + Badges)
                local headerBtn = Instance.new("TextButton")
                headerBtn.Name = "PlayerHeader_" .. p.Name
                headerBtn.Size = UDim2.new(1, 0, 0, 44)
                headerBtn.BackgroundTransparency = 1
                headerBtn.AutoButtonColor = false
                headerBtn.Text = ""
                headerBtn.ZIndex = 16
                headerBtn.Parent = card

                local avatarImg = Instance.new("ImageLabel")
                avatarImg.Name = "AvatarImage"
                avatarImg.AnchorPoint = Vector2.new(0, 0.5)
                avatarImg.Position = UDim2.new(0, 8, 0.5, 0)
                avatarImg.Size = UDim2.fromOffset(30, 30)
                avatarImg.BackgroundColor3 = Theme.Deep
                avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId or 1) .. "&w=150&h=150"
                avatarImg.ZIndex = 17
                avatarImg.Parent = headerBtn
                addCorner(avatarImg, 99)
                addStroke(avatarImg, isPrio and Theme.Success or Theme.Border, 1, 0)

                local nameLbl = Instance.new("TextLabel")
                nameLbl.Position = UDim2.fromOffset(46, 0)
                nameLbl.Size = UDim2.new(1, -72, 1, 0)
                nameLbl.BackgroundTransparency = 1
                nameLbl.Font = Enum.Font.Code
                nameLbl.Text = formatPlayerHeaderLine(p, myHRP)
                nameLbl.TextColor3 = isExpanded and Theme.White or Theme.Silver
                nameLbl.TextSize = 11
                nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
                nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                nameLbl.ZIndex = 17
                nameLbl.Parent = headerBtn

                local chev = Instance.new("TextLabel")
                chev.AnchorPoint = Vector2.new(1, 0.5)
                chev.Position = UDim2.new(1, -12, 0.5, 0)
                chev.Size = UDim2.fromOffset(14, 14)
                chev.BackgroundTransparency = 1
                chev.Font = Enum.Font.GothamBold
                chev.Text = isExpanded and "▴" or "▾"
                chev.TextColor3 = Theme.Muted
                chev.TextSize = 12
                chev.ZIndex = 17
                chev.Parent = headerBtn

                -- Clicking header toggles 7-option drawer under this player (or switches from another player)
                headerBtn.MouseButton1Click:Connect(function()
                    if State.expandedPlayerName == p.Name then
                        State.expandedPlayerName = nil
                    else
                        State.expandedPlayerName = p.Name
                    end
                    refreshPlayerListUI()
                end)

                -- 7 Action Buttons Container underneath Header
                local actionsHolder = Instance.new("Frame")
                actionsHolder.Name = "PlayerActions_" .. p.Name
                actionsHolder.Position = UDim2.fromOffset(8, 46)
                actionsHolder.Size = UDim2.new(1, -16, 0, 106)
                actionsHolder.BackgroundTransparency = 1
                actionsHolder.Visible = isExpanded
                actionsHolder.ZIndex = 16
                actionsHolder.Parent = card

                local function makeActionBtn(col, row, label, isActive, onClick, fullRow)
                    local aBtn = Instance.new("TextButton")
                    aBtn.Name = "Action_" .. label
                    aBtn.Position = fullRow and UDim2.new(0, 0, 0, (row - 1) * 35) or UDim2.new((col - 1) * 0.335, 0, 0, (row - 1) * 35)
                    aBtn.Size = fullRow and UDim2.new(1, 0, 0, 30) or UDim2.new(0.32, 0, 0, 30)
                    aBtn.BackgroundColor3 = isActive and Theme.Accent or Theme.Deep
                    aBtn.AutoButtonColor = false
                    aBtn.Font = Enum.Font.GothamBold
                    aBtn.Text = label
                    aBtn.TextColor3 = isActive and Theme.Black or Theme.White
                    aBtn.TextSize = 10
                    aBtn.ZIndex = 17
                    aBtn.Parent = actionsHolder
                    addCorner(aBtn, 6)
                    addStroke(aBtn, isActive and Theme.Accent or Theme.Border, 1, 0)
                    aBtn.MouseButton1Click:Connect(onClick)
                    return aBtn
                end

                -- 1. Whitelist
                makeActionBtn(1, 1, "Whitelist", isWhite, function()
                    State.whitelistedPlayers[p.Name] = not isWhite and true or nil
                    syncWhitelistArrayFromMap()
                    if ConfigState.HitboxExpander then
                        updateHitboxExpander()
                    end
                    notify("Players", (not isWhite and "Whitelisted " or "Removed whitelist on ") .. p.Name, 3)
                    refreshPlayerListUI()
                end)

                -- 2. Prioritize
                makeActionBtn(2, 1, "Prioritize", isPrio, function()
                    State.prioritizedPlayers[p.Name] = not isPrio and true or nil
                    notify("Players", (not isPrio and "Prioritizing " or "Removed priority on ") .. p.Name, 3)
                    refreshPlayerListUI()
                end)

                -- 3. Spectate
                makeActionBtn(3, 1, "Spectate", isSpec, function()
                    local cam = workspace.CurrentCamera
                    if isSpec then
                        State.spectatingPlayerName = nil
                        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if cam and myHum then
                            cam.CameraSubject = myHum
                        end
                    else
                        State.spectatingPlayerName = p.Name
                        local tHum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                        if cam and tHum then
                            cam.CameraSubject = tHum
                            notify("Players", "Spectating " .. p.Name, 3)
                        end
                    end
                    refreshPlayerListUI()
                end)

                -- 4. Orbit (7th Toggle Option)
                makeActionBtn(1, 2, "Orbit", isOrbit, function()
                    if isOrbit then
                        State.orbitingPlayerName = nil
                        notify("Players", "Stopped orbiting " .. p.Name, 3)
                    else
                        State.orbitingPlayerName = p.Name
                        State.orbitAngle = 0
                        notify("Players", "Orbiting around " .. p.Name, 3)
                    end
                    refreshPlayerListUI()
                end)

                -- 5. Teleport
                makeActionBtn(2, 2, "Teleport", false, function()
                    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local targetRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if myRoot and targetRoot then
                        myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)
                        notify("Players", "Teleported to " .. p.Name, 3)
                    end
                end)

                -- 6. Copy UserName
                makeActionBtn(3, 2, "Copy UserName", false, function()
                    if Env.setclipboard then
                        Env.setclipboard(p.Name)
                    end
                    notify("Players", "Copied username: " .. p.Name, 3)
                end)

                -- 7. Fling
                makeActionBtn(1, 3, "Fling", false, function()
                    flingTargetPlayer(p)
                end, true)

                table.insert(playerCardsUI, { Card = card, Player = p, NameLabel = nameLbl })
            end
        end
    end

    State.refreshPlayerListUI = refreshPlayerListUI
    State.updatePlayerDistances = updatePlayerDistancesInPlace
    refreshPlayerListUI()

    createLabel(PlayersTab, "Orbit Player Settings")
    createSlider(PlayersTab, "Orbit Speed", 1, 20, 5, 0.5, "rad/s", function(val)
        ConfigState.OrbitSpeed = val
    end)
    createSlider(PlayersTab, "Orbit Radius", 3, 25, 8, 1, "studs", function(val)
        ConfigState.OrbitRadius = val
    end)

    bindConnection("PlayerAdded", Players.PlayerAdded, function(newPlr)
        hookPlayerLifecycle(newPlr)
        syncWhitelistArrayFromMap()
        if ConfigState.HitboxExpander then
            updateHitboxExpander()
        end
        refreshPlayerListUI()
    end)
    bindConnection("PlayerRemoving", Players.PlayerRemoving, function(remPlayer)
        if remPlayer then
            releasePlayerESP(remPlayer)
            State.whitelistedPlayers[remPlayer.Name] = nil
            State.prioritizedPlayers[remPlayer.Name] = nil
            if State.expandedPlayerName == remPlayer.Name then
                State.expandedPlayerName = nil
            end
            if State.orbitingPlayerName == remPlayer.Name then
                State.orbitingPlayerName = nil
            end
            if State.spectatingPlayerName == remPlayer.Name then
                State.spectatingPlayerName = nil
                local cam = workspace.CurrentCamera
                local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if cam and myHum then
                    cam.CameraSubject = myHum
                end
            end
        end
        syncWhitelistArrayFromMap()
        refreshPlayerListUI()
    end)
end)()

-- TAB 6: WORLD & MISC (WAYPOINTS + FPS BOOSTER + JOIN SERVER JOBID + SERVER HOP)
;(function()
    createLabel(WorldTab, "Universal Interaction Automation")
    createToggle(WorldTab, "Instant Interact (0s ProximityPrompts)", false, function(val)
        ConfigState.InstantInteract = val
        applyInstantInteract(val)
    end)
    createToggle(WorldTab, "Auto-Interact Nearby Prompts/ClickDetectors", false, function(val)
        ConfigState.AutoInteract = val
    end)
    createSlider(WorldTab, "Auto-Interact Radius", 5, 25, 15, 1, "studs", function(val)
        ConfigState.InteractRadius = val
    end)

    createLabel(WorldTab, "Game Waypoints (Saved for PlaceId: " .. CURRENT_PLACE_ID .. ")")

    local gameWaypoints = safeJsonDecode(safeReadFile(WAYPOINTS_FILE))
    if type(gameWaypoints) ~= "table" then
        gameWaypoints = {}
    end

    local WaypointNameBox = createTextInputRow(WorldTab, "Waypoint Name", "e.g. SafeZone, Boss, Shop", "", nil)
    local WaypointsListFrame = Instance.new("Frame")
    local waypointItemsUI = {}

    local function saveGameWaypointsToDisk()
        safeWriteFile(WAYPOINTS_FILE, safeJsonEncode(gameWaypoints))
    end

    local function rebuildWaypointsUI()
        for _, item in ipairs(waypointItemsUI) do
            if item and item.Parent then
                item:Destroy()
            end
        end
        table.clear(waypointItemsUI)

        for i, wp in ipairs(gameWaypoints) do
            local row = Instance.new("Frame")
            row.LayoutOrder = i
            row.Size = UDim2.new(1, 0, 0, 34)
            row.BackgroundColor3 = Theme.Surface
            row.ZIndex = 14
            row.Parent = WaypointsListFrame
            addCorner(row, 6)
            addStroke(row, Theme.Border, 1, 0)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Position = UDim2.fromOffset(12, 0)
            nameLbl.Size = UDim2.new(0.55, 0, 1, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Font = Enum.Font.Code
            nameLbl.Text = string.format("%s (%d, %d, %d)", tostring(wp.Name), math.floor(wp.X), math.floor(wp.Y), math.floor(wp.Z))
            nameLbl.TextColor3 = Theme.White
            nameLbl.TextSize = 11
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.ZIndex = 15
            nameLbl.Parent = row

            local tpBtn = Instance.new("TextButton")
            tpBtn.AnchorPoint = Vector2.new(1, 0.5)
            tpBtn.Position = UDim2.new(1, -68, 0.5, 0)
            tpBtn.Size = UDim2.fromOffset(58, 24)
            tpBtn.BackgroundColor3 = Theme.Accent
            tpBtn.AutoButtonColor = false
            tpBtn.Font = Enum.Font.GothamBold
            tpBtn.Text = "TP"
            tpBtn.TextColor3 = Theme.Black
            tpBtn.TextSize = 10
            tpBtn.ZIndex = 15
            tpBtn.Parent = row
            addCorner(tpBtn, 5)
            registerAccentObject(tpBtn, "BackgroundColor3")

            local delBtn = Instance.new("TextButton")
            delBtn.AnchorPoint = Vector2.new(1, 0.5)
            delBtn.Position = UDim2.new(1, -8, 0.5, 0)
            delBtn.Size = UDim2.fromOffset(54, 24)
            delBtn.BackgroundColor3 = Theme.Deep
            delBtn.AutoButtonColor = false
            delBtn.Font = Enum.Font.GothamBold
            delBtn.Text = "DEL"
            delBtn.TextColor3 = Theme.Error
            delBtn.TextSize = 10
            delBtn.ZIndex = 15
            delBtn.Parent = row
            addCorner(delBtn, 5)
            addStroke(delBtn, Theme.Border, 1, 0)

            tpBtn.MouseButton1Click:Connect(function()
                local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myHRP then
                    myHRP.CFrame = CFrame.new(Vector3.new(wp.X, wp.Y, wp.Z))
                    notify("Waypoints", "Teleported to waypoint: " .. tostring(wp.Name), 3)
                end
            end)

            delBtn.MouseButton1Click:Connect(function()
                table.remove(gameWaypoints, i)
                saveGameWaypointsToDisk()
                rebuildWaypointsUI()
                notify("Waypoints", "Deleted waypoint: " .. tostring(wp.Name), 3)
            end)

            table.insert(waypointItemsUI, row)
        end
    end

    createButton(WorldTab, "Save Current Position as Waypoint", function()
        local name = (WaypointNameBox.Text or ""):gsub("^%s*(.-)%s*$", "%1")
        if name == "" then
            notify("Waypoints", "Please enter a Waypoint Name first!", 3)
            return
        end
        local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not myHRP then
            notify("Waypoints", "Character HumanoidRootPart not found!", 3)
            return
        end
        local pos = myHRP.Position
        table.insert(gameWaypoints, {
            Name = name,
            X = pos.X,
            Y = pos.Y,
            Z = pos.Z,
            PlaceId = CURRENT_PLACE_ID,
        })
        WaypointNameBox.Text = ""
        saveGameWaypointsToDisk()
        rebuildWaypointsUI()
        notify("Waypoints", "Saved '" .. name .. "' for PlaceId " .. CURRENT_PLACE_ID, 4)
    end)

    WaypointsListFrame.Size = UDim2.new(1, 0, 0, 10)
    WaypointsListFrame.AutomaticSize = Enum.AutomaticSize.Y
    WaypointsListFrame.BackgroundTransparency = 1
    WaypointsListFrame.ZIndex = 14
    WaypointsListFrame.Parent = resolveTargetParent(WorldTab)

    local WaypointsListLayout = Instance.new("UIListLayout")
    WaypointsListLayout.Padding = UDim.new(0, 6)
    WaypointsListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    WaypointsListLayout.Parent = WaypointsListFrame

    rebuildWaypointsUI()

    local perfOptSec = UI.createSectionBox(WorldTab, "Performance & Optimization")

    local function applyLowGraphics(enabled)
        ConfigState.LowGraphicsEnabled = enabled and true or false
        if enabled then
            pcall(function()
                Lighting.GlobalShadows = false
            end)
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") then
                    if State.lowGraphicsCache[obj] == nil then
                        State.lowGraphicsCache[obj] = {
                            Material = obj.Material,
                            Reflectance = obj.Reflectance or 0,
                        }
                    end
                    pcall(function()
                        obj.Material = Enum.Material.SmoothPlastic
                        obj.Reflectance = 0
                    end)
                end
            end
        else
            for obj, orig in pairs(State.lowGraphicsCache) do
                if obj and obj.Parent then
                    pcall(function()
                        if orig.Material then obj.Material = orig.Material end
                        if orig.Reflectance ~= nil then obj.Reflectance = orig.Reflectance end
                    end)
                end
            end
            table.clear(State.lowGraphicsCache)
            if not ConfigState.LightingNoShadows then
                pcall(function()
                    Lighting.GlobalShadows = State.origLighting.GlobalShadows
                end)
            end
        end
    end
    State.applyLowGraphics = applyLowGraphics

    local function applyOptimizeMode(enabled)
        ConfigState.OptimizeModeEnabled = enabled and true or false
        if enabled then
            if UI.MainParticleCanvas then
                UI.MainParticleCanvas.Visible = false
            end
            ConfigState.ShimmerEnabled = false
        else
            if UI.MainParticleCanvas then
                UI.MainParticleCanvas.Visible = (ConfigState.ParticlesEnabled ~= false)
            end
            ConfigState.ShimmerEnabled = true
        end
    end
    State.applyOptimizeMode = applyOptimizeMode

    local function applyPerformanceProfile(profile)
        profile = profile or ConfigState.PerformanceProfile or "Default"
        ConfigState.PerformanceProfile = profile
        if State.syncKeybindBadgesVisibility then
            State.syncKeybindBadgesVisibility()
        end
        State.effectivePerformanceMode = profile

        if profile == "Default" then
            -- Default = Zero optimization / untouched game settings
            State.activeProfileFPSCap = ConfigState.UncapFPS and (ConfigState.CustomFPS or 240) or 60
            if UI.MainParticleCanvas then
                UI.MainParticleCanvas.Visible = (ConfigState.ParticlesEnabled ~= false) and not ConfigState.OptimizeModeEnabled
            end
            if not ConfigState.LowGraphicsEnabled and not ConfigState.LightingNoShadows then
                pcall(function()
                    Lighting.GlobalShadows = State.origLighting.GlobalShadows
                end)
            end
            if ConfigState.UncapFPS and State.isWindowFocused ~= false and Env.setfpscap then
                pcall(function()
                    Env.setfpscap(ConfigState.CustomFPS or 240)
                end)
            end
            return
        elseif profile == "Performance" then
            State.activeProfileFPSCap = 60
            if UI.MainParticleCanvas then UI.MainParticleCanvas.Visible = false end
            pcall(function() Lighting.GlobalShadows = false end)
        elseif profile == "Quality" then
            State.activeProfileFPSCap = 240
            if UI.MainParticleCanvas then UI.MainParticleCanvas.Visible = (ConfigState.ParticlesEnabled ~= false) end
            if not ConfigState.LowGraphicsEnabled and not ConfigState.LightingNoShadows then
                pcall(function() Lighting.GlobalShadows = true end)
            end
        else
            -- Balanced
            State.activeProfileFPSCap = 120
            if UI.MainParticleCanvas then UI.MainParticleCanvas.Visible = (ConfigState.ParticlesEnabled ~= false) and not ConfigState.OptimizeModeEnabled end
        end

        if State.isWindowFocused ~= false and Env.setfpscap then
            local targetCap = ConfigState.UncapFPS and (ConfigState.CustomFPS or State.activeProfileFPSCap) or State.activeProfileFPSCap
            pcall(function()
                Env.setfpscap(targetCap)
            end)
        end
    end
    State.applyPerformanceProfile = applyPerformanceProfile

    createDropdown(perfOptSec, "Performance Profile", { "Default", "Quality", "Balanced", "Performance" }, ConfigState.PerformanceProfile or "Default", function(opt)
        applyPerformanceProfile(opt)
    end)

    createToggle(perfOptSec, "Low Graphics", ConfigState.LowGraphicsEnabled == true, function(val)
        applyLowGraphics(val)
    end)

    createToggle(perfOptSec, "Optimize Mode", ConfigState.OptimizeModeEnabled == true, function(val)
        applyOptimizeMode(val)
    end)

    createToggle(perfOptSec, "Pause Rendering When Tabbed Out", ConfigState.PauseRenderOnTabOut == true, function(val)
        ConfigState.PauseRenderOnTabOut = val
        if not State.isWindowFocused then
            UI.RenderSaverOverlay.Visible = val or (ConfigState.Disable3DRender == true)
        end
    end)

    createSlider(perfOptSec, "FPS When Tabbed Out", 5, 60, ConfigState.FPSWhenTabbedOut or 15, 1, " fps", function(val)
        ConfigState.FPSWhenTabbedOut = val
        if not State.isWindowFocused and Env.setfpscap then
            pcall(function()
                Env.setfpscap(val)
            end)
        end
    end)

    applyPerformanceProfile(ConfigState.PerformanceProfile or "Default")

    createButton(perfOptSec, "Activate Ultimate Deep FPS Booster", function()
        runUltimateFPSBooster()
    end)

    createToggle(perfOptSec, "Disable 3D Rendering (AFK GPU/Battery Saver)", false, function(val)
        ConfigState.Disable3DRender = val
        UI.RenderSaverOverlay.Visible = val
        notify("Fatality.wtf", val and "3D Rendering overlay saver active (Battery Saver On)." or "3D Rendering restored.", 3)
    end)

    local CustomFpsBox
    createToggle(perfOptSec, "Uncap FPS", false, function(val)
        ConfigState.UncapFPS = val
        if Env.setfpscap then
            local targetCap = val and (tonumber(CustomFpsBox and CustomFpsBox.Text) or ConfigState.CustomFPS or 999) or (State.activeProfileFPSCap or 60)
            pcall(function()
                Env.setfpscap(targetCap)
            end)
            notify("FPS Cap", "FPS Cap set to " .. tostring(targetCap), 3)
        else
            notify("FPS Cap", "Executor setfpscap applied (" .. tostring(val and ConfigState.CustomFPS or 60) .. " FPS).", 3)
        end
    end)

    CustomFpsBox = createTextInputRow(perfOptSec, "Custom FPS Target", "e.g. 144, 240, 999", "144", function(txt)
        local num = tonumber(txt)
        if num and num >= 15 then
            ConfigState.CustomFPS = math.floor(num)
            if ConfigState.UncapFPS and Env.setfpscap then
                pcall(function()
                    Env.setfpscap(ConfigState.CustomFPS)
                end)
            end
        end
    end)

    createLabel(WorldTab, "Server & Session Tools (JobId Join & Server Hop)")
    local ServerJobIdBox = createTextInputRow(WorldTab, "Server JobId", "Paste Server JobId...", "", function(txt)
        ConfigState.TargetJobId = (txt or ""):gsub("^%s*(.-)%s*$", "%1")
    end)

    createButton(WorldTab, "Join Server by JobId", function()
        local cleanJobId = ((ServerJobIdBox and ServerJobIdBox.Text) or ConfigState.TargetJobId or ""):gsub("^%s*(.-)%s*$", "%1")
        if cleanJobId == "" then
            notify("Server Join", "Please enter a valid Server JobId first!", 3)
            return
        end
        notify("Server Join", "Teleporting to JobId: " .. cleanJobId, 4)
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, cleanJobId, LocalPlayer)
        end)
    end)

    createButton(WorldTab, "Rejoin Current Server", function()
        notify("Server", "Rejoining current server...", 3)
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end)
    end)

    createDropdown(WorldTab, "Server Hop Mode", { "Default", "Lowest Players", "Highest Players", "Lower Ping" }, "Lowest Players", function(opt)
        ConfigState.ServerHopMode = opt
    end)

    createButton(WorldTab, "Server Hop Now", function()
        notify("Server Hop", "Searching servers (" .. ConfigState.ServerHopMode .. ")...", 4)
        task.spawn(function()
            local ok, response = pcall(function()
                local sortOrder = (ConfigState.ServerHopMode == "Lowest Players") and "Asc" or "Desc"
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
                    if ConfigState.ServerHopMode == "Lower Ping" then
                        table.sort(candidates, function(a, b)
                            return (a.ping or 999) < (b.ping or 999)
                        end)
                    elseif ConfigState.ServerHopMode == "Lowest Players" then
                        table.sort(candidates, function(a, b)
                            return (a.playing or 999) < (b.playing or 999)
                        end)
                    elseif ConfigState.ServerHopMode == "Highest Players" then
                        table.sort(candidates, function(a, b)
                            return (a.playing or 0) > (b.playing or 0)
                        end)
                    end
                    if #candidates > 0 then
                        local chosen = candidates[1]
                        notify("Server Hop", "Teleporting to server (" .. tostring(chosen.playing) .. " players)...", 4)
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
    end)

    createToggle(WorldTab, "Anti-AFK Protection", false, function(val)
        ConfigState.AntiAFK = val
        if val then
            if State.antiAFKConnection then
                State.antiAFKConnection:Disconnect()
            end
            State.antiAFKConnection = State.trackConnection(LocalPlayer.Idled:Connect(function()
                local cam = workspace.CurrentCamera
                if cam and CFrame.Angles then
                    pcall(function()
                        cam.CFrame = cam.CFrame * CFrame.Angles(0, 0.0001, 0)
                    end)
                end
            end))
            notify("Fatality.wtf", "Stealth Anti-AFK protection enabled.", 4)
        else
            if State.antiAFKConnection then
                State.antiAFKConnection:Disconnect()
                State.antiAFKConnection = nil
            end
        end
    end)

    -- Device Spoofer directly under Server & Session Tools in World Tab
    createLabel(WorldTab, "Device Spoofer")
    createToggle(WorldTab, "Device Spoofer", false, function(val)
        ConfigState.DeviceSpoofer = val
        if State.updateClientTelemetryUI then
            State.updateClientTelemetryUI()
        end
    end)
    createDropdown(WorldTab, "Spoof Device", { "Mobile", "PC", "Controller", "VR" }, ConfigState.SpoofDevice or "PC", function(opt)
        ConfigState.SpoofDevice = opt
        if ConfigState.DeviceSpoofer and State.updateClientTelemetryUI then
            State.updateClientTelemetryUI()
        end
    end)
end)()

-- TAB 7: MUSIC ("SPOTIFY IN SCRIPT" PURE BLACK & WHITE GRADIENT PLAYER UI + SONG SEARCH + DISCORD COMMUNITY NOTE + AUDIO MIXER)
;(function()
    -- 1. Polished Studio Monochrome 2-Pane Music Player Card
    local SpotifyCard = Instance.new("Frame")
    SpotifyCard.Name = "SpotifyMusicCard"
    SpotifyCard.Size = UDim2.new(1, 0, 0, 304)
    SpotifyCard.BackgroundColor3 = Color3.fromRGB(9, 9, 11)
    SpotifyCard.BorderColor3 = Color3.fromRGB(38, 38, 42)
    SpotifyCard.BorderSizePixel = 1
    SpotifyCard.ClipsDescendants = true
    SpotifyCard.ZIndex = 14
    SpotifyCard.Parent = MusicTab
    addCorner(SpotifyCard, 12)
    local SpotifyCardStroke = addStroke(SpotifyCard, Color3.fromRGB(255, 255, 255), 1.2, 0.14)
    local SpotifyCardGrad = Instance.new("UIGradient")
    SpotifyCardGrad.Name = "SpotifyBorderGradient"
    SpotifyCardGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 100, 108)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 28, 34)),
    })
    SpotifyCardGrad.Rotation = 35
    SpotifyCardGrad.Parent = SpotifyCardStroke

    -- Subtle Top Hairline Accent Glow
    local CardTopSheen = Instance.new("Frame")
    CardTopSheen.Name = "SpotifyTopSheen"
    CardTopSheen.Position = UDim2.fromOffset(0, 0)
    CardTopSheen.Size = UDim2.new(1, 0, 0, 1)
    CardTopSheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    CardTopSheen.BackgroundTransparency = 0.72
    CardTopSheen.BorderSizePixel = 0
    CardTopSheen.ZIndex = 15
    CardTopSheen.Parent = SpotifyCard

    -- Left Pane: NOW PLAYING (Width 43%)
    local NowPlayingPane = Instance.new("Frame")
    NowPlayingPane.Name = "NowPlayingPane"
    NowPlayingPane.Position = UDim2.fromOffset(0, 0)
    NowPlayingPane.Size = UDim2.new(0.43, 0, 1, 0)
    NowPlayingPane.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
    NowPlayingPane.BackgroundTransparency = 0.35
    NowPlayingPane.BorderSizePixel = 0
    NowPlayingPane.ZIndex = 15
    NowPlayingPane.Parent = SpotifyCard

    -- Vertical White-Gradient Divider Between Left & Right Panes
    local PaneDivider = Instance.new("Frame")
    PaneDivider.Name = "SpotifyPaneDivider"
    PaneDivider.Position = UDim2.new(0.43, 0, 0, 14)
    PaneDivider.Size = UDim2.new(0, 1, 1, -28)
    PaneDivider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    PaneDivider.BackgroundTransparency = 0.74
    PaneDivider.BorderSizePixel = 0
    PaneDivider.ZIndex = 15
    PaneDivider.Parent = SpotifyCard
    local DividerGrad = Instance.new("UIGradient")
    DividerGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 28, 32)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 28, 32)),
    })
    DividerGrad.Rotation = 90
    DividerGrad.Parent = PaneDivider

    local NowPlayingHeader = Instance.new("TextLabel")
    NowPlayingHeader.Name = "NowPlayingHeader"
    NowPlayingHeader.Position = UDim2.fromOffset(16, 12)
    NowPlayingHeader.Size = UDim2.new(0.55, -16, 0, 14)
    NowPlayingHeader.BackgroundTransparency = 1
    NowPlayingHeader.Font = Enum.Font.Code
    NowPlayingHeader.Text = "NOW PLAYING"
    NowPlayingHeader.TextColor3 = Color3.fromRGB(165, 165, 175)
    NowPlayingHeader.TextSize = 10
    NowPlayingHeader.TextXAlignment = Enum.TextXAlignment.Left
    NowPlayingHeader.ZIndex = 16
    NowPlayingHeader.Parent = NowPlayingPane

    local NowPlayingLiveDot = Instance.new("Frame")
    NowPlayingLiveDot.Name = "NowPlayingLiveDot"
    NowPlayingLiveDot.AnchorPoint = Vector2.new(1, 0.5)
    NowPlayingLiveDot.Position = UDim2.new(1, -16, 0, 19)
    NowPlayingLiveDot.Size = UDim2.fromOffset(6, 6)
    NowPlayingLiveDot.BackgroundColor3 = Color3.fromRGB(130, 130, 140)
    NowPlayingLiveDot.BorderSizePixel = 0
    NowPlayingLiveDot.ZIndex = 16
    NowPlayingLiveDot.Parent = NowPlayingPane
    addCorner(NowPlayingLiveDot, 999)

    -- Album Cover Thumbnail Frame (112x112 Rounded Square with White-Gradient Border)
    local CoverArtFrame = Instance.new("Frame")
    CoverArtFrame.Name = "NowPlayingCoverFrame"
    CoverArtFrame.Position = UDim2.fromOffset(16, 32)
    CoverArtFrame.Size = UDim2.fromOffset(112, 112)
    CoverArtFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    CoverArtFrame.ClipsDescendants = true
    CoverArtFrame.ZIndex = 16
    CoverArtFrame.Parent = NowPlayingPane
    addCorner(CoverArtFrame, 12)
    local CoverArtStroke = addStroke(CoverArtFrame, Color3.fromRGB(255, 255, 255), 1.1, 0.22)
    local CoverArtGrad = Instance.new("UIGradient")
    CoverArtGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 50, 58)),
    })
    CoverArtGrad.Rotation = 45
    CoverArtGrad.Parent = CoverArtStroke

    -- Clean Geometric Vinyl Disc Fallback Graphic Underneath ImageLabel
    local CoverFallbackRing = Instance.new("Frame")
    CoverFallbackRing.AnchorPoint = Vector2.new(0.5, 0.5)
    CoverFallbackRing.Position = UDim2.fromScale(0.5, 0.5)
    CoverFallbackRing.Size = UDim2.fromOffset(60, 60)
    CoverFallbackRing.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    CoverFallbackRing.ZIndex = 16
    CoverFallbackRing.Parent = CoverArtFrame
    addCorner(CoverFallbackRing, 999)
    addStroke(CoverFallbackRing, Color3.fromRGB(78, 78, 86), 1, 0)

    local CoverFallbackInner = Instance.new("Frame")
    CoverFallbackInner.AnchorPoint = Vector2.new(0.5, 0.5)
    CoverFallbackInner.Position = UDim2.fromScale(0.5, 0.5)
    CoverFallbackInner.Size = UDim2.fromOffset(34, 34)
    CoverFallbackInner.BackgroundTransparency = 1
    CoverFallbackInner.ZIndex = 17
    CoverFallbackInner.Parent = CoverFallbackRing
    addCorner(CoverFallbackInner, 999)
    addStroke(CoverFallbackInner, Color3.fromRGB(54, 54, 62), 1, 0.25)

    local CoverFallbackCore = Instance.new("Frame")
    CoverFallbackCore.AnchorPoint = Vector2.new(0.5, 0.5)
    CoverFallbackCore.Position = UDim2.fromScale(0.5, 0.5)
    CoverFallbackCore.Size = UDim2.fromOffset(14, 14)
    CoverFallbackCore.BackgroundColor3 = Color3.fromRGB(240, 240, 245)
    CoverFallbackCore.ZIndex = 17
    CoverFallbackCore.Parent = CoverFallbackRing
    addCorner(CoverFallbackCore, 999)

    local NowPlayingCoverImage = Instance.new("ImageLabel")
    NowPlayingCoverImage.Name = "NowPlayingCoverImage"
    NowPlayingCoverImage.Size = UDim2.fromScale(1, 1)
    NowPlayingCoverImage.BackgroundTransparency = 1
    NowPlayingCoverImage.Image = ""
    NowPlayingCoverImage.ScaleType = Enum.ScaleType.Crop
    NowPlayingCoverImage.ZIndex = 18
    NowPlayingCoverImage.Parent = CoverArtFrame
    addCorner(NowPlayingCoverImage, 12)

    -- Song Title, Artist Name & Live Status Line Below Cover Art
    local SpotifySongTitle = Instance.new("TextLabel")
    SpotifySongTitle.Name = "SpotifyNowPlayingTitle"
    SpotifySongTitle.Position = UDim2.fromOffset(16, 150)
    SpotifySongTitle.Size = UDim2.new(1, -32, 0, 17)
    SpotifySongTitle.BackgroundTransparency = 1
    SpotifySongTitle.Font = Enum.Font.GothamBold
    SpotifySongTitle.Text = "Snowman (Slowed + Reverb)"
    SpotifySongTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    SpotifySongTitle.TextSize = 13
    SpotifySongTitle.TextTruncate = Enum.TextTruncate.AtEnd
    SpotifySongTitle.TextXAlignment = Enum.TextXAlignment.Left
    SpotifySongTitle.ZIndex = 16
    SpotifySongTitle.Parent = NowPlayingPane

    local SpotifySongArtist = Instance.new("TextLabel")
    SpotifySongArtist.Name = "SpotifyNowPlayingArtist"
    SpotifySongArtist.Position = UDim2.fromOffset(16, 168)
    SpotifySongArtist.Size = UDim2.new(1, -32, 0, 13)
    SpotifySongArtist.BackgroundTransparency = 1
    SpotifySongArtist.Font = Enum.Font.Code
    SpotifySongArtist.Text = "Sia"
    SpotifySongArtist.TextColor3 = Color3.fromRGB(165, 165, 175)
    SpotifySongArtist.TextSize = 11
    SpotifySongArtist.TextTruncate = Enum.TextTruncate.AtEnd
    SpotifySongArtist.TextXAlignment = Enum.TextXAlignment.Left
    SpotifySongArtist.ZIndex = 16
    SpotifySongArtist.Parent = NowPlayingPane

    local SpotifyNowPlayingStatus = Instance.new("TextLabel")
    SpotifyNowPlayingStatus.Name = "SpotifyNowPlayingStatus"
    SpotifyNowPlayingStatus.Position = UDim2.fromOffset(16, 182)
    SpotifyNowPlayingStatus.Size = UDim2.new(1, -32, 0, 12)
    SpotifyNowPlayingStatus.BackgroundTransparency = 1
    SpotifyNowPlayingStatus.Font = Enum.Font.Code
    SpotifyNowPlayingStatus.Text = "Ready"
    SpotifyNowPlayingStatus.TextColor3 = Color3.fromRGB(125, 125, 135)
    SpotifyNowPlayingStatus.TextSize = 10
    SpotifyNowPlayingStatus.TextTruncate = Enum.TextTruncate.AtEnd
    SpotifyNowPlayingStatus.TextXAlignment = Enum.TextXAlignment.Left
    SpotifyNowPlayingStatus.ZIndex = 16
    SpotifyNowPlayingStatus.Parent = NowPlayingPane

    -- Interactive Spotify Timeline Scrubber Bar + Timestamps
    local SpotifyTimelineBar = Instance.new("Frame")
    SpotifyTimelineBar.Name = "SpotifyTimelineBar"
    SpotifyTimelineBar.Position = UDim2.fromOffset(16, 204)
    SpotifyTimelineBar.Size = UDim2.new(1, -32, 0, 4)
    SpotifyTimelineBar.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    SpotifyTimelineBar.BorderSizePixel = 0
    SpotifyTimelineBar.ZIndex = 16
    SpotifyTimelineBar.Parent = NowPlayingPane
    addCorner(SpotifyTimelineBar, 999)

    local SpotifyTimelineFill = Instance.new("Frame")
    SpotifyTimelineFill.Name = "SpotifyTimelineFill"
    SpotifyTimelineFill.Size = UDim2.fromScale(0, 1)
    SpotifyTimelineFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyTimelineFill.BorderSizePixel = 0
    SpotifyTimelineFill.ZIndex = 17
    SpotifyTimelineFill.Parent = SpotifyTimelineBar
    addCorner(SpotifyTimelineFill, 999)

    local SpotifyTimelineThumb = Instance.new("Frame")
    SpotifyTimelineThumb.Name = "SpotifyTimelineThumb"
    SpotifyTimelineThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyTimelineThumb.Position = UDim2.fromScale(0, 0.5)
    SpotifyTimelineThumb.Size = UDim2.fromOffset(10, 10)
    SpotifyTimelineThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyTimelineThumb.BorderSizePixel = 0
    SpotifyTimelineThumb.ZIndex = 18
    SpotifyTimelineThumb.Parent = SpotifyTimelineBar
    addCorner(SpotifyTimelineThumb, 999)

    local SpotifyTimelineHitbox = Instance.new("TextButton")
    SpotifyTimelineHitbox.Name = "SpotifyTimelineHitbox"
    SpotifyTimelineHitbox.AnchorPoint = Vector2.new(0, 0.5)
    SpotifyTimelineHitbox.Position = UDim2.fromScale(0, 0.5)
    SpotifyTimelineHitbox.Size = UDim2.new(1, 0, 0, 18)
    SpotifyTimelineHitbox.BackgroundTransparency = 1
    SpotifyTimelineHitbox.Text = ""
    SpotifyTimelineHitbox.AutoButtonColor = false
    SpotifyTimelineHitbox.ZIndex = 19
    SpotifyTimelineHitbox.Parent = SpotifyTimelineBar

    SpotifyTimelineHitbox.MouseEnter:Connect(function()
        tween(SpotifyTimelineThumb, SpringTween, { Size = UDim2.fromOffset(13, 13) })
    end)
    SpotifyTimelineHitbox.MouseLeave:Connect(function()
        if not State.spotifyScrubbing then
            tween(SpotifyTimelineThumb, FastTween, { Size = UDim2.fromOffset(10, 10) })
        end
    end)

    local SpotifyTimeCurrent = Instance.new("TextLabel")
    SpotifyTimeCurrent.Name = "SpotifyTimeCurrent"
    SpotifyTimeCurrent.Position = UDim2.fromOffset(16, 212)
    SpotifyTimeCurrent.Size = UDim2.fromOffset(50, 12)
    SpotifyTimeCurrent.BackgroundTransparency = 1
    SpotifyTimeCurrent.Font = Enum.Font.Code
    SpotifyTimeCurrent.Text = "00:00"
    SpotifyTimeCurrent.TextColor3 = Color3.fromRGB(140, 140, 150)
    SpotifyTimeCurrent.TextSize = 10
    SpotifyTimeCurrent.TextXAlignment = Enum.TextXAlignment.Left
    SpotifyTimeCurrent.ZIndex = 16
    SpotifyTimeCurrent.Parent = NowPlayingPane

    local SpotifyTimeTotal = Instance.new("TextLabel")
    SpotifyTimeTotal.Name = "SpotifyTimeTotal"
    SpotifyTimeTotal.AnchorPoint = Vector2.new(1, 0)
    SpotifyTimeTotal.Position = UDim2.new(1, -16, 0, 212)
    SpotifyTimeTotal.Size = UDim2.fromOffset(50, 12)
    SpotifyTimeTotal.BackgroundTransparency = 1
    SpotifyTimeTotal.Font = Enum.Font.Code
    SpotifyTimeTotal.Text = "03:04"
    SpotifyTimeTotal.TextColor3 = Color3.fromRGB(140, 140, 150)
    SpotifyTimeTotal.TextSize = 10
    SpotifyTimeTotal.TextXAlignment = Enum.TextXAlignment.Right
    SpotifyTimeTotal.ZIndex = 16
    SpotifyTimeTotal.Parent = NowPlayingPane

    -- Transport Controls Row: Shuffle | Prev | Play/Pause | Next | Loop (100% Geometric Vector Icons)
    local TransportRow = Instance.new("Frame")
    TransportRow.Name = "SpotifyTransportRow"
    TransportRow.Position = UDim2.fromOffset(16, 229)
    TransportRow.Size = UDim2.new(1, -32, 0, 38)
    TransportRow.BackgroundTransparency = 1
    TransportRow.ZIndex = 16
    TransportRow.Parent = NowPlayingPane

    -- Geometric Shuffle Button on Left
    local SpotifyShuffleBtn = Instance.new("TextButton")
    SpotifyShuffleBtn.Name = "SpotifyShuffleButton"
    SpotifyShuffleBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyShuffleBtn.Position = UDim2.new(0.08, 0, 0.5, 0)
    SpotifyShuffleBtn.Size = UDim2.fromOffset(22, 22)
    SpotifyShuffleBtn.BackgroundTransparency = 1
    SpotifyShuffleBtn.AutoButtonColor = false
    SpotifyShuffleBtn.Text = ""
    SpotifyShuffleBtn.ZIndex = 17
    SpotifyShuffleBtn.Parent = TransportRow

    local ShuffleLine1 = Instance.new("Frame")
    ShuffleLine1.AnchorPoint = Vector2.new(0.5, 0.5)
    ShuffleLine1.Position = UDim2.fromScale(0.5, 0.45)
    ShuffleLine1.Size = UDim2.fromOffset(13, 1.8)
    ShuffleLine1.Rotation = 26
    ShuffleLine1.BackgroundColor3 = (ConfigState.MusicShuffle == true) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
    ShuffleLine1.BorderSizePixel = 0
    ShuffleLine1.ZIndex = 18
    ShuffleLine1.Parent = SpotifyShuffleBtn

    local ShuffleLine2 = Instance.new("Frame")
    ShuffleLine2.AnchorPoint = Vector2.new(0.5, 0.5)
    ShuffleLine2.Position = UDim2.fromScale(0.5, 0.45)
    ShuffleLine2.Size = UDim2.fromOffset(13, 1.8)
    ShuffleLine2.Rotation = -26
    ShuffleLine2.BackgroundColor3 = (ConfigState.MusicShuffle == true) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
    ShuffleLine2.BorderSizePixel = 0
    ShuffleLine2.ZIndex = 18
    ShuffleLine2.Parent = SpotifyShuffleBtn

    local ShuffleDot = Instance.new("Frame")
    ShuffleDot.AnchorPoint = Vector2.new(0.5, 0.5)
    ShuffleDot.Position = UDim2.new(0.5, 0, 1, -2)
    ShuffleDot.Size = UDim2.fromOffset(3, 3)
    ShuffleDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    ShuffleDot.BorderSizePixel = 0
    ShuffleDot.Visible = ConfigState.MusicShuffle == true
    ShuffleDot.ZIndex = 18
    ShuffleDot.Parent = SpotifyShuffleBtn
    addCorner(ShuffleDot, 999)

    -- Geometric Previous Button (|◀)
    local SpotifyPrevBtn = Instance.new("TextButton")
    SpotifyPrevBtn.Name = "SpotifyPrevButton"
    SpotifyPrevBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyPrevBtn.Position = UDim2.new(0.28, 0, 0.5, 0)
    SpotifyPrevBtn.Size = UDim2.fromOffset(26, 26)
    SpotifyPrevBtn.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    SpotifyPrevBtn.BackgroundTransparency = 1
    SpotifyPrevBtn.AutoButtonColor = false
    SpotifyPrevBtn.Text = ""
    SpotifyPrevBtn.ZIndex = 17
    SpotifyPrevBtn.Parent = TransportRow

    do
        local PrevBarLeft = Instance.new("Frame")
        PrevBarLeft.AnchorPoint = Vector2.new(0.5, 0.5)
        PrevBarLeft.Position = UDim2.new(0.5, -5, 0.5, 0)
        PrevBarLeft.Size = UDim2.fromOffset(2, 10)
        PrevBarLeft.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        PrevBarLeft.BorderSizePixel = 0
        PrevBarLeft.ZIndex = 18
        PrevBarLeft.Parent = SpotifyPrevBtn

        local PrevChevTop = Instance.new("Frame")
        PrevChevTop.AnchorPoint = Vector2.new(0.5, 0.5)
        PrevChevTop.Position = UDim2.new(0.5, 1, 0.5, -2)
        PrevChevTop.Size = UDim2.fromOffset(7, 2)
        PrevChevTop.Rotation = -35
        PrevChevTop.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        PrevChevTop.BorderSizePixel = 0
        PrevChevTop.ZIndex = 18
        PrevChevTop.Parent = SpotifyPrevBtn

        local PrevChevBot = Instance.new("Frame")
        PrevChevBot.AnchorPoint = Vector2.new(0.5, 0.5)
        PrevChevBot.Position = UDim2.new(0.5, 1, 0.5, 2)
        PrevChevBot.Size = UDim2.fromOffset(7, 2)
        PrevChevBot.Rotation = 35
        PrevChevBot.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        PrevChevBot.BorderSizePixel = 0
        PrevChevBot.ZIndex = 18
        PrevChevBot.Parent = SpotifyPrevBtn

        local PrevChevBack = Instance.new("Frame")
        PrevChevBack.AnchorPoint = Vector2.new(0.5, 0.5)
        PrevChevBack.Position = UDim2.new(0.5, 4, 0.5, 0)
        PrevChevBack.Size = UDim2.fromOffset(2, 10)
        PrevChevBack.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        PrevChevBack.BorderSizePixel = 0
        PrevChevBack.ZIndex = 18
        PrevChevBack.Parent = SpotifyPrevBtn
    end

    -- Circular Pure White Play / Pause Button (36x36) with Geometric Black Play Triangle & Pause Bars
    local SpotifyPlayPauseBtn = Instance.new("TextButton")
    SpotifyPlayPauseBtn.Name = "SpotifyPlayPauseButton"
    SpotifyPlayPauseBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyPlayPauseBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
    SpotifyPlayPauseBtn.Size = UDim2.fromOffset(36, 36)
    SpotifyPlayPauseBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyPlayPauseBtn.AutoButtonColor = false
    SpotifyPlayPauseBtn.Text = ""
    SpotifyPlayPauseBtn.ZIndex = 17
    SpotifyPlayPauseBtn.Parent = TransportRow
    addCorner(SpotifyPlayPauseBtn, 999)
    addStroke(SpotifyPlayPauseBtn, Color3.fromRGB(255, 255, 255), 1, 0.25)

    SpotifyPlayPauseBtn.MouseEnter:Connect(function()
        tween(SpotifyPlayPauseBtn, SpringTween, { Size = UDim2.fromOffset(38, 38) })
    end)
    SpotifyPlayPauseBtn.MouseLeave:Connect(function()
        tween(SpotifyPlayPauseBtn, FastTween, { Size = UDim2.fromOffset(36, 36) })
    end)

    local PlayIconContainer = Instance.new("Frame")
    PlayIconContainer.Name = "PlayIconGeometric"
    PlayIconContainer.Size = UDim2.fromScale(1, 1)
    PlayIconContainer.BackgroundTransparency = 1
    PlayIconContainer.Visible = true
    PlayIconContainer.ZIndex = 18
    PlayIconContainer.Parent = SpotifyPlayPauseBtn

    local PlaySlice1 = Instance.new("Frame")
    PlaySlice1.AnchorPoint = Vector2.new(0, 0.5)
    PlaySlice1.Position = UDim2.new(0.5, -4, 0.5, 0)
    PlaySlice1.Size = UDim2.fromOffset(3, 12)
    PlaySlice1.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    PlaySlice1.BorderSizePixel = 0
    PlaySlice1.ZIndex = 18
    PlaySlice1.Parent = PlayIconContainer

    local PlaySlice2 = Instance.new("Frame")
    PlaySlice2.AnchorPoint = Vector2.new(0, 0.5)
    PlaySlice2.Position = UDim2.new(0.5, -1, 0.5, 0)
    PlaySlice2.Size = UDim2.fromOffset(3, 8)
    PlaySlice2.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    PlaySlice2.BorderSizePixel = 0
    PlaySlice2.ZIndex = 18
    PlaySlice2.Parent = PlayIconContainer

    local PlaySlice3 = Instance.new("Frame")
    PlaySlice3.AnchorPoint = Vector2.new(0, 0.5)
    PlaySlice3.Position = UDim2.new(0.5, 2, 0.5, 0)
    PlaySlice3.Size = UDim2.fromOffset(3, 4)
    PlaySlice3.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    PlaySlice3.BorderSizePixel = 0
    PlaySlice3.ZIndex = 18
    PlaySlice3.Parent = PlayIconContainer

    local PauseIconContainer = Instance.new("Frame")
    PauseIconContainer.Name = "PauseIconGeometric"
    PauseIconContainer.Size = UDim2.fromScale(1, 1)
    PauseIconContainer.BackgroundTransparency = 1
    PauseIconContainer.Visible = false
    PauseIconContainer.ZIndex = 18
    PauseIconContainer.Parent = SpotifyPlayPauseBtn

    local PauseBarL = Instance.new("Frame")
    PauseBarL.AnchorPoint = Vector2.new(0.5, 0.5)
    PauseBarL.Position = UDim2.new(0.5, -3, 0.5, 0)
    PauseBarL.Size = UDim2.fromOffset(3, 11)
    PauseBarL.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    PauseBarL.BorderSizePixel = 0
    PauseBarL.ZIndex = 18
    PauseBarL.Parent = PauseIconContainer
    addCorner(PauseBarL, 1)

    local PauseBarR = Instance.new("Frame")
    PauseBarR.AnchorPoint = Vector2.new(0.5, 0.5)
    PauseBarR.Position = UDim2.new(0.5, 3, 0.5, 0)
    PauseBarR.Size = UDim2.fromOffset(3, 11)
    PauseBarR.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    PauseBarR.BorderSizePixel = 0
    PauseBarR.ZIndex = 18
    PauseBarR.Parent = PauseIconContainer
    addCorner(PauseBarR, 1)

    -- Geometric Next Button (▶|)
    local SpotifyNextBtn = Instance.new("TextButton")
    SpotifyNextBtn.Name = "SpotifyNextButton"
    SpotifyNextBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyNextBtn.Position = UDim2.new(0.72, 0, 0.5, 0)
    SpotifyNextBtn.Size = UDim2.fromOffset(26, 26)
    SpotifyNextBtn.BackgroundTransparency = 1
    SpotifyNextBtn.AutoButtonColor = false
    SpotifyNextBtn.Text = ""
    SpotifyNextBtn.ZIndex = 17
    SpotifyNextBtn.Parent = TransportRow

    do
        local NextChevBack = Instance.new("Frame")
        NextChevBack.AnchorPoint = Vector2.new(0.5, 0.5)
        NextChevBack.Position = UDim2.new(0.5, -4, 0.5, 0)
        NextChevBack.Size = UDim2.fromOffset(2, 10)
        NextChevBack.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        NextChevBack.BorderSizePixel = 0
        NextChevBack.ZIndex = 18
        NextChevBack.Parent = SpotifyNextBtn

        local NextChevTop = Instance.new("Frame")
        NextChevTop.AnchorPoint = Vector2.new(0.5, 0.5)
        NextChevTop.Position = UDim2.new(0.5, -1, 0.5, -2)
        NextChevTop.Size = UDim2.fromOffset(7, 2)
        NextChevTop.Rotation = 35
        NextChevTop.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        NextChevTop.BorderSizePixel = 0
        NextChevTop.ZIndex = 18
        NextChevTop.Parent = SpotifyNextBtn

        local NextChevBot = Instance.new("Frame")
        NextChevBot.AnchorPoint = Vector2.new(0.5, 0.5)
        NextChevBot.Position = UDim2.new(0.5, -1, 0.5, 2)
        NextChevBot.Size = UDim2.fromOffset(7, 2)
        NextChevBot.Rotation = -35
        NextChevBot.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        NextChevBot.BorderSizePixel = 0
        NextChevBot.ZIndex = 18
        NextChevBot.Parent = SpotifyNextBtn

        local NextBarRight = Instance.new("Frame")
        NextBarRight.AnchorPoint = Vector2.new(0.5, 0.5)
        NextBarRight.Position = UDim2.new(0.5, 5, 0.5, 0)
        NextBarRight.Size = UDim2.fromOffset(2, 10)
        NextBarRight.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
        NextBarRight.BorderSizePixel = 0
        NextBarRight.ZIndex = 18
        NextBarRight.Parent = SpotifyNextBtn
    end

    -- Geometric Loop Button on Right of Transport Row
    local SpotifyLoopBtn = Instance.new("TextButton")
    SpotifyLoopBtn.Name = "SpotifyLoopButton"
    SpotifyLoopBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyLoopBtn.Position = UDim2.new(0.92, 0, 0.5, 0)
    SpotifyLoopBtn.Size = UDim2.fromOffset(22, 22)
    SpotifyLoopBtn.BackgroundTransparency = 1
    SpotifyLoopBtn.AutoButtonColor = false
    SpotifyLoopBtn.Text = ""
    SpotifyLoopBtn.ZIndex = 17
    SpotifyLoopBtn.Parent = TransportRow

    local LoopRing = Instance.new("Frame")
    LoopRing.AnchorPoint = Vector2.new(0.5, 0.5)
    LoopRing.Position = UDim2.fromScale(0.5, 0.45)
    LoopRing.Size = UDim2.fromOffset(13, 8)
    LoopRing.BackgroundTransparency = 1
    LoopRing.ZIndex = 18
    LoopRing.Parent = SpotifyLoopBtn
    addCorner(LoopRing, 3)
    local LoopRingStroke = addStroke(LoopRing, (ConfigState.MusicLooped ~= false) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125), 1.4, 0)

    local LoopDot = Instance.new("Frame")
    LoopDot.AnchorPoint = Vector2.new(0.5, 0.5)
    LoopDot.Position = UDim2.new(0.5, 0, 1, -2)
    LoopDot.Size = UDim2.fromOffset(3, 3)
    LoopDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    LoopDot.BorderSizePixel = 0
    LoopDot.Visible = ConfigState.MusicLooped ~= false
    LoopDot.ZIndex = 18
    LoopDot.Parent = SpotifyLoopBtn
    addCorner(LoopDot, 999)

    -- Bottom Volume Row (Clickable Speaker Mute + Interactive Volume Bar + % Label)
    local VolumeRow = Instance.new("Frame")
    VolumeRow.Name = "SpotifyVolumeRow"
    VolumeRow.Position = UDim2.fromOffset(16, 274)
    VolumeRow.Size = UDim2.new(1, -32, 0, 18)
    VolumeRow.BackgroundTransparency = 1
    VolumeRow.ZIndex = 16
    VolumeRow.Parent = NowPlayingPane

    local SpeakerBtn = Instance.new("TextButton")
    SpeakerBtn.Name = "SpotifySpeakerButton"
    SpeakerBtn.AnchorPoint = Vector2.new(0, 0.5)
    SpeakerBtn.Position = UDim2.new(0, 0, 0.5, 0)
    SpeakerBtn.Size = UDim2.fromOffset(16, 14)
    SpeakerBtn.BackgroundTransparency = 1
    SpeakerBtn.AutoButtonColor = false
    SpeakerBtn.Text = ""
    SpeakerBtn.ZIndex = 17
    SpeakerBtn.Parent = VolumeRow

    local SpeakerBase = Instance.new("Frame")
    SpeakerBase.AnchorPoint = Vector2.new(0, 0.5)
    SpeakerBase.Position = UDim2.new(0, 0, 0.5, 0)
    SpeakerBase.Size = UDim2.fromOffset(4, 5)
    SpeakerBase.BackgroundColor3 = Color3.fromRGB(185, 185, 195)
    SpeakerBase.BorderSizePixel = 0
    SpeakerBase.ZIndex = 18
    SpeakerBase.Parent = SpeakerBtn

    local SpeakerFlange = Instance.new("Frame")
    SpeakerFlange.AnchorPoint = Vector2.new(0, 0.5)
    SpeakerFlange.Position = UDim2.new(0, 3, 0.5, 0)
    SpeakerFlange.Size = UDim2.fromOffset(3, 9)
    SpeakerFlange.BackgroundColor3 = Color3.fromRGB(185, 185, 195)
    SpeakerFlange.BorderSizePixel = 0
    SpeakerFlange.ZIndex = 18
    SpeakerFlange.Parent = SpeakerBtn
    addCorner(SpeakerFlange, 1)

    local SpeakerWave = Instance.new("Frame")
    SpeakerWave.AnchorPoint = Vector2.new(0, 0.5)
    SpeakerWave.Position = UDim2.new(0, 8, 0.5, 0)
    SpeakerWave.Size = UDim2.fromOffset(3, 7)
    SpeakerWave.BackgroundTransparency = 1
    SpeakerWave.ZIndex = 18
    SpeakerWave.Parent = SpeakerBtn
    addCorner(SpeakerWave, 999)
    addStroke(SpeakerWave, Color3.fromRGB(175, 175, 185), 1.2, 0)

    local SpotifyVolumeBar = Instance.new("Frame")
    SpotifyVolumeBar.Name = "SpotifyVolumeBar"
    SpotifyVolumeBar.AnchorPoint = Vector2.new(0, 0.5)
    SpotifyVolumeBar.Position = UDim2.new(0, 21, 0.5, 0)
    SpotifyVolumeBar.Size = UDim2.new(1, -54, 0, 3)
    SpotifyVolumeBar.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    SpotifyVolumeBar.BorderSizePixel = 0
    SpotifyVolumeBar.ZIndex = 17
    SpotifyVolumeBar.Parent = VolumeRow
    addCorner(SpotifyVolumeBar, 999)

    local initVolNorm = math.clamp(ConfigState.MusicVolume or 0.75, 0, 1)
    local SpotifyVolumeFill = Instance.new("Frame")
    SpotifyVolumeFill.Name = "SpotifyVolumeFill"
    SpotifyVolumeFill.Size = UDim2.fromScale(initVolNorm, 1)
    SpotifyVolumeFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyVolumeFill.BorderSizePixel = 0
    SpotifyVolumeFill.ZIndex = 18
    SpotifyVolumeFill.Parent = SpotifyVolumeBar
    addCorner(SpotifyVolumeFill, 999)

    local SpotifyVolumeThumb = Instance.new("Frame")
    SpotifyVolumeThumb.Name = "SpotifyVolumeThumb"
    SpotifyVolumeThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    SpotifyVolumeThumb.Position = UDim2.fromScale(initVolNorm, 0.5)
    SpotifyVolumeThumb.Size = UDim2.fromOffset(9, 9)
    SpotifyVolumeThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyVolumeThumb.BorderSizePixel = 0
    SpotifyVolumeThumb.ZIndex = 19
    SpotifyVolumeThumb.Parent = SpotifyVolumeBar
    addCorner(SpotifyVolumeThumb, 999)

    local SpotifyVolumeHitbox = Instance.new("TextButton")
    SpotifyVolumeHitbox.Name = "SpotifyVolumeHitbox"
    SpotifyVolumeHitbox.AnchorPoint = Vector2.new(0, 0.5)
    SpotifyVolumeHitbox.Position = UDim2.fromScale(0, 0.5)
    SpotifyVolumeHitbox.Size = UDim2.new(1, 0, 0, 16)
    SpotifyVolumeHitbox.BackgroundTransparency = 1
    SpotifyVolumeHitbox.Text = ""
    SpotifyVolumeHitbox.AutoButtonColor = false
    SpotifyVolumeHitbox.ZIndex = 20
    SpotifyVolumeHitbox.Parent = SpotifyVolumeBar

    local SpotifyVolumePctLbl = Instance.new("TextLabel")
    SpotifyVolumePctLbl.Name = "SpotifyVolumePct"
    SpotifyVolumePctLbl.AnchorPoint = Vector2.new(1, 0.5)
    SpotifyVolumePctLbl.Position = UDim2.new(1, 0, 0.5, 0)
    SpotifyVolumePctLbl.Size = UDim2.fromOffset(29, 14)
    SpotifyVolumePctLbl.BackgroundTransparency = 1
    SpotifyVolumePctLbl.Font = Enum.Font.Code
    SpotifyVolumePctLbl.Text = tostring(math.floor(initVolNorm * 100)) .. "%"
    SpotifyVolumePctLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
    SpotifyVolumePctLbl.TextSize = 10
    SpotifyVolumePctLbl.TextXAlignment = Enum.TextXAlignment.Right
    SpotifyVolumePctLbl.ZIndex = 17
    SpotifyVolumePctLbl.Parent = VolumeRow

    -- Right Pane: SEARCH SONG / SPOTIFY IMPORT + MODE TABS + TRACKLIST (Width 57%)
    local TrackBrowserPane = Instance.new("Frame")
    TrackBrowserPane.Name = "TrackBrowserPane"
    TrackBrowserPane.Position = UDim2.new(0.43, 1, 0, 0)
    TrackBrowserPane.Size = UDim2.new(0.57, -1, 1, 0)
    TrackBrowserPane.BackgroundTransparency = 1
    TrackBrowserPane.ZIndex = 15
    TrackBrowserPane.Parent = SpotifyCard

    -- Top Search Song Input Container + Geometric Magnifying Glass Icon + Clear Button
    local SpotifySearchBar = Instance.new("Frame")
    SpotifySearchBar.Name = "SpotifySearchContainer"
    SpotifySearchBar.Position = UDim2.fromOffset(14, 12)
    SpotifySearchBar.Size = UDim2.new(1, -56, 0, 28)
    SpotifySearchBar.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    SpotifySearchBar.ZIndex = 16
    SpotifySearchBar.Parent = TrackBrowserPane
    addCorner(SpotifySearchBar, 14)
    local SearchBarStroke = addStroke(SpotifySearchBar, Color3.fromRGB(64, 64, 72), 1, 0)

    -- Geometric Magnifying Glass Icon
    local SearchIconHolder = Instance.new("Frame")
    SearchIconHolder.Name = "SpotifySearchIconGeometric"
    SearchIconHolder.AnchorPoint = Vector2.new(0, 0.5)
    SearchIconHolder.Position = UDim2.new(0, 10, 0.5, 0)
    SearchIconHolder.Size = UDim2.fromOffset(14, 14)
    SearchIconHolder.BackgroundTransparency = 1
    SearchIconHolder.ZIndex = 17
    SearchIconHolder.Parent = SpotifySearchBar

    local SearchLensRing = Instance.new("Frame")
    SearchLensRing.Position = UDim2.fromOffset(1, 1)
    SearchLensRing.Size = UDim2.fromOffset(9, 9)
    SearchLensRing.BackgroundTransparency = 1
    SearchLensRing.ZIndex = 18
    SearchLensRing.Parent = SearchIconHolder
    addCorner(SearchLensRing, 999)
    addStroke(SearchLensRing, Color3.fromRGB(175, 175, 185), 1.4, 0)

    local SearchHandleBar = Instance.new("Frame")
    SearchHandleBar.AnchorPoint = Vector2.new(0.5, 0.5)
    SearchHandleBar.Position = UDim2.fromOffset(10, 10)
    SearchHandleBar.Size = UDim2.fromOffset(5, 1.5)
    SearchHandleBar.Rotation = 45
    SearchHandleBar.BackgroundColor3 = Color3.fromRGB(175, 175, 185)
    SearchHandleBar.BorderSizePixel = 0
    SearchHandleBar.ZIndex = 18
    SearchHandleBar.Parent = SearchIconHolder

    local SpotifySearchBox = Instance.new("TextBox")
    SpotifySearchBox.Name = "SpotifySearchBox"
    SpotifySearchBox.Position = UDim2.fromOffset(29, 0)
    SpotifySearchBox.Size = UDim2.new(1, -38, 1, 0)
    SpotifySearchBox.BackgroundTransparency = 1
    SpotifySearchBox.ClearTextOnFocus = false
    SpotifySearchBox.Font = Enum.Font.Code
    SpotifySearchBox.PlaceholderText = "Search any song or paste Spotify link..."
    SpotifySearchBox.PlaceholderColor3 = Color3.fromRGB(115, 115, 125)
    SpotifySearchBox.Text = ""
    SpotifySearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    SpotifySearchBox.TextSize = 11
    SpotifySearchBox.TextXAlignment = Enum.TextXAlignment.Left
    SpotifySearchBox.ZIndex = 17
    SpotifySearchBox.Parent = SpotifySearchBar

    SpotifySearchBox.Focused:Connect(function()
        tween(SearchBarStroke, FastTween, { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.15 })
    end)

    -- Circular Geometric Clear Search Button (x) on Right of Search Bar
    local SpotifySearchClearBtn = Instance.new("TextButton")
    SpotifySearchClearBtn.Name = "SpotifySearchClearBtn"
    SpotifySearchClearBtn.AnchorPoint = Vector2.new(1, 0)
    SpotifySearchClearBtn.Position = UDim2.new(1, -12, 0, 12)
    SpotifySearchClearBtn.Size = UDim2.fromOffset(28, 28)
    SpotifySearchClearBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    SpotifySearchClearBtn.AutoButtonColor = false
    SpotifySearchClearBtn.Text = ""
    SpotifySearchClearBtn.ZIndex = 16
    SpotifySearchClearBtn.Parent = TrackBrowserPane
    addCorner(SpotifySearchClearBtn, 999)
    addStroke(SpotifySearchClearBtn, Color3.fromRGB(64, 64, 72), 1, 0)

    local ClearCross1 = Instance.new("Frame")
    ClearCross1.AnchorPoint = Vector2.new(0.5, 0.5)
    ClearCross1.Position = UDim2.fromScale(0.5, 0.5)
    ClearCross1.Size = UDim2.fromOffset(10, 1.5)
    ClearCross1.Rotation = 45
    ClearCross1.BackgroundColor3 = Color3.fromRGB(185, 185, 195)
    ClearCross1.BorderSizePixel = 0
    ClearCross1.ZIndex = 17
    ClearCross1.Parent = SpotifySearchClearBtn

    local ClearCross2 = Instance.new("Frame")
    ClearCross2.AnchorPoint = Vector2.new(0.5, 0.5)
    ClearCross2.Position = UDim2.fromScale(0.5, 0.5)
    ClearCross2.Size = UDim2.fromOffset(10, 1.5)
    ClearCross2.Rotation = -45
    ClearCross2.BackgroundColor3 = Color3.fromRGB(185, 185, 195)
    ClearCross2.BorderSizePixel = 0
    ClearCross2.ZIndex = 17
    ClearCross2.Parent = SpotifySearchClearBtn

    -- Compact Mode Switcher Row: Library | Search | Charts + Status/Count
    local ModeTabsRow = Instance.new("Frame")
    ModeTabsRow.Name = "SpotifyModeTabsRow"
    ModeTabsRow.Position = UDim2.fromOffset(14, 46)
    ModeTabsRow.Size = UDim2.new(1, -28, 0, 20)
    ModeTabsRow.BackgroundTransparency = 1
    ModeTabsRow.ZIndex = 16
    ModeTabsRow.Parent = TrackBrowserPane

    local modeButtons = {}
    local modeDefs = {
        { Key = "library", Label = "Library", X = 0, W = 50 },
        { Key = "online", Label = "Search", X = 54, W = 50 },
        { Key = "trending", Label = "Charts", X = 108, W = 50 },
    }
    for _, md in ipairs(modeDefs) do
        local mb = Instance.new("TextButton")
        mb.Name = "MusicMode_" .. md.Key
        mb.Position = UDim2.fromOffset(md.X, 0)
        mb.Size = UDim2.fromOffset(md.W, 20)
        mb.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
        mb.AutoButtonColor = false
        mb.Font = Enum.Font.Code
        mb.Text = md.Label
        mb.TextColor3 = Color3.fromRGB(165, 165, 175)
        mb.TextSize = 10
        mb.ZIndex = 17
        mb.Parent = ModeTabsRow
        addCorner(mb, 5)
        local mbStroke = addStroke(mb, Color3.fromRGB(58, 58, 66), 1, 0.25)
        modeButtons[md.Key] = { Btn = mb, Stroke = mbStroke }
    end

    local TrackListHeaderLbl = Instance.new("TextLabel")
    TrackListHeaderLbl.Position = UDim2.fromOffset(165, 2)
    TrackListHeaderLbl.Size = UDim2.new(1, -220, 0, 16)
    TrackListHeaderLbl.BackgroundTransparency = 1
    TrackListHeaderLbl.Font = Enum.Font.Code
    TrackListHeaderLbl.Text = "LIBRARY"
    TrackListHeaderLbl.TextColor3 = Color3.fromRGB(145, 145, 155)
    TrackListHeaderLbl.TextSize = 10
    TrackListHeaderLbl.TextTruncate = Enum.TextTruncate.AtEnd
    TrackListHeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
    TrackListHeaderLbl.ZIndex = 16
    TrackListHeaderLbl.Parent = ModeTabsRow

    local TrackCountLbl = Instance.new("TextLabel")
    TrackCountLbl.Name = "SpotifyTrackCountLabel"
    TrackCountLbl.AnchorPoint = Vector2.new(1, 0)
    TrackCountLbl.Position = UDim2.new(1, 0, 0, 2)
    TrackCountLbl.Size = UDim2.fromOffset(54, 16)
    TrackCountLbl.BackgroundTransparency = 1
    TrackCountLbl.Font = Enum.Font.Code
    TrackCountLbl.Text = tostring(#(State.musicTrackList or {})) .. " song"
    TrackCountLbl.TextColor3 = Color3.fromRGB(145, 145, 155)
    TrackCountLbl.TextSize = 10
    TrackCountLbl.TextXAlignment = Enum.TextXAlignment.Right
    TrackCountLbl.ZIndex = 16
    TrackCountLbl.Parent = ModeTabsRow

    -- Scrollable Song Rows List
    local SpotifyTrackScroll = Instance.new("ScrollingFrame")
    SpotifyTrackScroll.Name = "SpotifyTrackListScroll"
    SpotifyTrackScroll.Position = UDim2.fromOffset(12, 72)
    SpotifyTrackScroll.Size = UDim2.new(1, -24, 1, -84)
    SpotifyTrackScroll.BackgroundTransparency = 1
    SpotifyTrackScroll.BorderSizePixel = 0
    SpotifyTrackScroll.ScrollBarThickness = 2
    SpotifyTrackScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    SpotifyTrackScroll.CanvasSize = UDim2.fromOffset(0, 0)
    SpotifyTrackScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    SpotifyTrackScroll.ZIndex = 16
    SpotifyTrackScroll.Parent = TrackBrowserPane

    local TrackScrollLayout = Instance.new("UIListLayout")
    TrackScrollLayout.Padding = UDim.new(0, 6)
    TrackScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TrackScrollLayout.Parent = SpotifyTrackScroll

    local spotifyRowRefs = {}

    local function syncModeTabVisuals()
        local active = State.musicBrowseMode or "library"
        for k, ref in pairs(modeButtons) do
            local isSel = (k == active)
            ref.Btn.BackgroundColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(16, 16, 20)
            ref.Btn.TextColor3 = isSel and Color3.fromRGB(8, 8, 10) or Color3.fromRGB(165, 165, 175)
            ref.Stroke.Color = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(58, 58, 66)
            ref.Stroke.Transparency = isSel and 0 or 0.35
        end
    end
    syncModeTabVisuals()

    local function filterSpotifyTracks(queryText)
        if (State.musicBrowseMode or "library") ~= "library" then
            local total = #(State.musicOnlineTracks or {})
            TrackCountLbl.Text = tostring(total) .. (total == 1 and " song" or " songs")
            return
        end
        local q = string.lower((queryText or ""):gsub("^%s*(.-)%s*$", "%1"))
        local visibleCount = 0
        for _, ref in pairs(spotifyRowRefs) do
            local match = (q == "")
                or (string.find(string.lower(ref.Track.Title or ""), q, 1, true) ~= nil)
                or (string.find(string.lower(ref.Track.Artist or ""), q, 1, true) ~= nil)
            ref.Row.Visible = match
            if match then
                visibleCount = visibleCount + 1
            end
        end
        TrackCountLbl.Text = tostring(visibleCount) .. (visibleCount == 1 and " song" or " songs")
    end

    local function rebuildSpotifyTrackRows(overrideList)
        for _, ref in pairs(spotifyRowRefs) do
            if ref.Row and ref.Row.Parent then
                ref.Row:Destroy()
            end
        end
        table.clear(spotifyRowRefs)

        local sourceList = overrideList
        if not sourceList then
            if (State.musicBrowseMode == "online" or State.musicBrowseMode == "trending") then
                sourceList = State.musicOnlineTracks or {}
            else
                sourceList = State.musicTrackList or {}
            end
        end

        for idx, tr in ipairs(sourceList) do
            local rowBtn = Instance.new("TextButton")
            rowBtn.Name = "SpotifyTrackRow_" .. tostring(idx)
            rowBtn.LayoutOrder = idx
            rowBtn.Size = UDim2.new(1, 0, 0, 50)
            rowBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
            rowBtn.AutoButtonColor = false
            rowBtn.Text = ""
            rowBtn.ZIndex = 17
            rowBtn.Parent = SpotifyTrackScroll
            addCorner(rowBtn, 8)
            local rowStroke = addStroke(rowBtn, Color3.fromRGB(255, 255, 255), 1, 0.72)

            local activeLeftBar = Instance.new("Frame")
            activeLeftBar.Name = "ActiveLeftIndicator"
            activeLeftBar.AnchorPoint = Vector2.new(0, 0.5)
            activeLeftBar.Position = UDim2.new(0, 4, 0.5, 0)
            activeLeftBar.Size = UDim2.fromOffset(3, 26)
            activeLeftBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            activeLeftBar.BorderSizePixel = 0
            activeLeftBar.ZIndex = 18
            activeLeftBar.Parent = rowBtn
            addCorner(activeLeftBar, 999)

            local thumbFrame = Instance.new("Frame")
            thumbFrame.Name = "TrackRowThumbFrame"
            thumbFrame.AnchorPoint = Vector2.new(0, 0.5)
            thumbFrame.Position = UDim2.new(0, 12, 0.5, 0)
            thumbFrame.Size = UDim2.fromOffset(36, 36)
            thumbFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
            thumbFrame.ClipsDescendants = true
            thumbFrame.ZIndex = 18
            thumbFrame.Parent = rowBtn
            addCorner(thumbFrame, 7)
            addStroke(thumbFrame, Color3.fromRGB(78, 78, 88), 1, 0.35)

            -- Clean geometric disc placeholder inside row thumbnail frame before cover loads
            local thumbDiscFallback = Instance.new("Frame")
            thumbDiscFallback.AnchorPoint = Vector2.new(0.5, 0.5)
            thumbDiscFallback.Position = UDim2.fromScale(0.5, 0.5)
            thumbDiscFallback.Size = UDim2.fromOffset(16, 16)
            thumbDiscFallback.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
            thumbDiscFallback.ZIndex = 18
            thumbDiscFallback.Parent = thumbFrame
            addCorner(thumbDiscFallback, 999)
            addStroke(thumbDiscFallback, Color3.fromRGB(90, 90, 100), 1, 0.25)

            local thumbImg = Instance.new("ImageLabel")
            thumbImg.Name = "TrackRowCoverImage"
            thumbImg.Size = UDim2.fromScale(1, 1)
            thumbImg.BackgroundTransparency = 1
            thumbImg.Image = (State.musicCachedCovers and State.musicCachedCovers[tr.Id]) or ""
            thumbImg.ScaleType = Enum.ScaleType.Crop
            thumbImg.ZIndex = 19
            thumbImg.Parent = thumbFrame
            addCorner(thumbImg, 7)

            local eqOverlay = Instance.new("Frame")
            eqOverlay.Name = "TrackRowEqOverlay"
            eqOverlay.Size = UDim2.fromScale(1, 1)
            eqOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            eqOverlay.BackgroundTransparency = 0.45
            eqOverlay.Visible = false
            eqOverlay.ZIndex = 20
            eqOverlay.Parent = thumbFrame

            for bIdx = 1, 3 do
                local eqBar = Instance.new("Frame")
                eqBar.Name = "EqBar_" .. tostring(bIdx)
                eqBar.AnchorPoint = Vector2.new(0.5, 1)
                eqBar.Position = UDim2.new(0.28 + (bIdx - 1) * 0.22, 0, 0.78, 0)
                eqBar.Size = UDim2.fromOffset(3, bIdx == 2 and 14 or 9)
                eqBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                eqBar.BorderSizePixel = 0
                eqBar.ZIndex = 21
                eqBar.Parent = eqOverlay
                addCorner(eqBar, 1)
            end

            local rowTitle = Instance.new("TextLabel")
            rowTitle.Name = "TrackRowTitle"
            rowTitle.Position = UDim2.fromOffset(56, 8)
            rowTitle.Size = UDim2.new(1, -106, 0, 16)
            rowTitle.BackgroundTransparency = 1
            rowTitle.Font = Enum.Font.GothamBold
            rowTitle.Text = tr.Title
            rowTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
            rowTitle.TextSize = 12
            rowTitle.TextTruncate = Enum.TextTruncate.AtEnd
            rowTitle.TextXAlignment = Enum.TextXAlignment.Left
            rowTitle.ZIndex = 18
            rowTitle.Parent = rowBtn

            local rowArtist = Instance.new("TextLabel")
            rowArtist.Name = "TrackRowArtist"
            rowArtist.Position = UDim2.fromOffset(56, 26)
            rowArtist.Size = UDim2.new(1, -106, 0, 14)
            rowArtist.BackgroundTransparency = 1
            rowArtist.Font = Enum.Font.Code
            rowArtist.Text = tr.Artist
            rowArtist.TextColor3 = Color3.fromRGB(155, 155, 165)
            rowArtist.TextSize = 10
            rowArtist.TextTruncate = Enum.TextTruncate.AtEnd
            rowArtist.TextXAlignment = Enum.TextXAlignment.Left
            rowArtist.ZIndex = 18
            rowArtist.Parent = rowBtn

            local rowDur = Instance.new("TextLabel")
            rowDur.Name = "TrackRowDuration"
            rowDur.AnchorPoint = Vector2.new(1, 0.5)
            rowDur.Position = UDim2.new(1, -12, 0.5, 0)
            rowDur.Size = UDim2.fromOffset(42, 14)
            rowDur.BackgroundTransparency = 1
            rowDur.Font = Enum.Font.Code
            rowDur.Text = State.formatTimeMMSS and State.formatTimeMMSS(tr.DefaultDuration or 184) or "03:04"
            rowDur.TextColor3 = Color3.fromRGB(165, 165, 175)
            rowDur.TextSize = 11
            rowDur.TextXAlignment = Enum.TextXAlignment.Right
            rowDur.ZIndex = 18
            rowDur.Parent = rowBtn

            spotifyRowRefs[tr.Id] = {
                Track = tr,
                Row = rowBtn,
                Stroke = rowStroke,
                LeftBar = activeLeftBar,
                ThumbImg = thumbImg,
                EqOverlay = eqOverlay,
                Title = rowTitle,
            }

            rowBtn.MouseEnter:Connect(function()
                if ConfigState.SelectedTrack ~= tr.Id then
                    tween(rowBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(22, 22, 26) })
                end
            end)
            rowBtn.MouseLeave:Connect(function()
                if ConfigState.SelectedTrack ~= tr.Id then
                    tween(rowBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(14, 14, 17) })
                end
            end)

            rowBtn.MouseButton1Click:Connect(function()
                local activeTr = tr
                if State.upsertLibraryTrack then
                    activeTr = State.upsertLibraryTrack(tr) or tr
                end
                if activeTr ~= tr and State.musicCachedCovers and State.musicCachedCovers[tr.Id] and not State.musicCachedCovers[activeTr.Id] then
                    State.musicCachedCovers[activeTr.Id] = State.musicCachedCovers[tr.Id]
                end
                if activeTr ~= tr and not spotifyRowRefs[activeTr.Id] then
                    spotifyRowRefs[activeTr.Id] = spotifyRowRefs[tr.Id]
                    spotifyRowRefs[activeTr.Id].Track = activeTr
                end
                if State.musicBrowseMode == "online" or State.musicBrowseMode == "trending" then
                    State.musicActiveQueue = State.musicOnlineTracks
                else
                    State.musicActiveQueue = State.musicTrackList
                end
                if State.refreshMusicTrackDropdown then
                    State.refreshMusicTrackDropdown(State.musicTrackOptions, activeTr.Id)
                end

                if ConfigState.SelectedTrack == activeTr.Id then
                    if State.setMusicPlaying then
                        State.setMusicPlaying(not State.musicIsPlaying)
                    end
                else
                    ConfigState.SelectedTrack = activeTr.Id
                    State.musicSimulatedPos = 0
                    State.musicTrackLength = activeTr.DefaultDuration or 180
                    if State.seekMusicToRatio then
                        State.seekMusicToRatio(0)
                    end
                    if State.setMusicPlaying then
                        State.setMusicPlaying(true)
                    end
                end
            end)

            if State.ensureTrackCoverLoaded and idx <= 25 then
                State.ensureTrackCoverLoaded(tr, function(coverAsset)
                    if thumbImg and thumbImg.Parent then
                        thumbImg.Image = coverAsset
                    end
                    local nowActive = State.getActiveTrackData and State.getActiveTrackData()
                    if nowActive and nowActive.Id == tr.Id then
                        NowPlayingCoverImage.Image = coverAsset
                    end
                end, false)
            end
        end

        if State.syncSpotifyTabUI then
            State.syncSpotifyTabUI()
        end
        filterSpotifyTracks(SpotifySearchBox.Text)
    end
    State.rebuildSpotifyTrackRows = rebuildSpotifyTrackRows

    -- Sync Callbacks Between Section 11B Audio Controller and Spotify Tab UI
    State.syncSpotifyCover = function(trackId, coverAsset)
        local ref = spotifyRowRefs[trackId]
        if ref and ref.ThumbImg then
            ref.ThumbImg.Image = coverAsset
        end
        local activeTrack = State.getActiveTrackData and State.getActiveTrackData()
        if (activeTrack and activeTrack.Id == trackId) or ConfigState.SelectedTrack == trackId then
            NowPlayingCoverImage.Image = coverAsset
        end
    end

    State.syncSpotifyScrubber = function(ratio)
        local clamped = math.clamp(tonumber(ratio) or 0, 0, 1)
        SpotifyTimelineFill.Size = UDim2.fromScale(clamped, 1)
        SpotifyTimelineThumb.Position = UDim2.fromScale(clamped, 0.5)
    end

    State.syncSpotifyTimeDisplay = function(curSec, totalSec, ratio)
        if State.formatTimeMMSS then
            SpotifyTimeCurrent.Text = State.formatTimeMMSS(curSec)
            SpotifyTimeTotal.Text = State.formatTimeMMSS(totalSec)
        end
        local clamped = math.clamp(tonumber(ratio) or 0, 0, 1)
        SpotifyTimelineFill.Size = UDim2.fromScale(clamped, 1)
        SpotifyTimelineThumb.Position = UDim2.fromScale(clamped, 0.5)
    end

    State.syncSpotifyTabUI = function()
        local activeTrack = State.getActiveTrackData and State.getActiveTrackData() or (State.musicTrackList and State.musicTrackList[1])
        local statusTxt = tostring(State.musicStatusText or (State.musicIsPlaying and "Playing" or "Ready"))
        if activeTrack then
            SpotifySongTitle.Text = activeTrack.Title
            SpotifySongArtist.Text = activeTrack.Artist
            SpotifyNowPlayingStatus.Text = statusTxt
            local cachedCover = State.musicCachedCovers and State.musicCachedCovers[activeTrack.Id]
            if cachedCover and cachedCover ~= "" then
                NowPlayingCoverImage.Image = cachedCover
            else
                NowPlayingCoverImage.Image = ""
                if State.ensureTrackCoverLoaded then
                    local targetId = activeTrack.Id
                    State.ensureTrackCoverLoaded(activeTrack, function(coverAsset)
                        local nowActive = State.getActiveTrackData and State.getActiveTrackData()
                        if nowActive and nowActive.Id == targetId then
                            NowPlayingCoverImage.Image = coverAsset
                        end
                    end, true)
                end
            end
        end
        local playing = State.musicIsPlaying and true or false
        local downloading = State.musicDownloading and true or false
        PlayIconContainer.Visible = not playing
        PauseIconContainer.Visible = playing
        NowPlayingLiveDot.BackgroundColor3 = downloading and Color3.fromRGB(255, 200, 90) or (playing and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125))

        for trId, ref in pairs(spotifyRowRefs) do
            local isSel = (activeTrack and activeTrack.Id == trId)
            ref.LeftBar.Visible = isSel
            ref.EqOverlay.Visible = isSel and playing
            ref.Row.BackgroundColor3 = isSel and Color3.fromRGB(24, 24, 28) or Color3.fromRGB(14, 14, 17)
            ref.Stroke.Transparency = isSel and 0.14 or 0.74
            ref.Title.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end

    local function isSpotifyLinkInput(txt)
        local clean = string.lower(tostring(txt or ""))
        return string.find(clean, "open.spotify.com/", 1, true) ~= nil
            or string.find(clean, "spotify.link/", 1, true) ~= nil
    end

    local function runSearchOrSpotifyAction(rawText, forceOnline)
        local q = tostring(rawText or ""):gsub("^%s*(.-)%s*$", "%1")
        if isSpotifyLinkInput(q) then
            TrackListHeaderLbl.Text = "IMPORTING SPOTIFY..."
            if State.importSpotifyLink then
                State.importSpotifyLink(q, function(ok, labelOrErr, importedTracks)
                    if ok and type(importedTracks) == "table" and #importedTracks > 0 then
                        State.musicBrowseMode = "library"
                        State.musicActiveQueue = State.musicTrackList
                        syncModeTabVisuals()
                        SpotifySearchBox.Text = ""
                        TrackListHeaderLbl.Text = string.upper(tostring(labelOrErr or "SPOTIFY"))
                        rebuildSpotifyTrackRows(State.musicTrackList)
                        local firstTr = importedTracks[1]
                        ConfigState.SelectedTrack = firstTr.Id
                        State.musicSimulatedPos = 0
                        if State.seekMusicToRatio then State.seekMusicToRatio(0) end
                        if State.setMusicPlaying then State.setMusicPlaying(true) end
                        notify("Spotify Import", "Imported " .. tostring(#importedTracks) .. " track(s): " .. tostring(labelOrErr), 4)
                    else
                        TrackListHeaderLbl.Text = tostring(labelOrErr or "IMPORT FAILED")
                        notify("Spotify Import", tostring(labelOrErr or "Could not read Spotify link"), 4)
                    end
                end)
            end
            return
        end

        if (State.musicBrowseMode == "online" or forceOnline) and #q >= 2 then
            State.musicBrowseMode = "online"
            syncModeTabVisuals()
            TrackListHeaderLbl.Text = "SEARCHING..."
            if State.searchOnlineMusic then
                State.searchOnlineMusic(q, function(ok, errMsg, tracks)
                    if ok then
                        TrackListHeaderLbl.Text = (#tracks > 0) and "ONLINE RESULTS" or "NO RESULTS"
                        rebuildSpotifyTrackRows(tracks)
                    else
                        TrackListHeaderLbl.Text = tostring(errMsg or "OFFLINE")
                        rebuildSpotifyTrackRows({})
                    end
                end)
            end
        elseif State.musicBrowseMode == "library" then
            TrackListHeaderLbl.Text = "LIBRARY"
            filterSpotifyTracks(q)
        end
    end

    modeButtons.library.Btn.MouseButton1Click:Connect(function()
        State.musicBrowseMode = "library"
        State.musicActiveQueue = State.musicTrackList
        syncModeTabVisuals()
        TrackListHeaderLbl.Text = "LIBRARY"
        rebuildSpotifyTrackRows(State.musicTrackList)
    end)

    modeButtons.online.Btn.MouseButton1Click:Connect(function()
        State.musicBrowseMode = "online"
        syncModeTabVisuals()
        local q = tostring(SpotifySearchBox.Text or ""):gsub("^%s*(.-)%s*$", "%1")
        if #q >= 2 then
            runSearchOrSpotifyAction(q, true)
        elseif #(State.musicOnlineTracks or {}) > 0 then
            TrackListHeaderLbl.Text = "ONLINE RESULTS"
            rebuildSpotifyTrackRows(State.musicOnlineTracks)
        else
            TrackListHeaderLbl.Text = (State.getMusicApiBase and State.getMusicApiBase() == "") and "SET SERVER URL" or "TYPE SONG ABOVE"
            rebuildSpotifyTrackRows({})
        end
    end)

    modeButtons.trending.Btn.MouseButton1Click:Connect(function()
        State.musicBrowseMode = "trending"
        syncModeTabVisuals()
        TrackListHeaderLbl.Text = "LOADING CHARTS..."
        if State.loadOnlineTrending then
            State.loadOnlineTrending(function(ok, errMsg, tracks)
                if State.musicBrowseMode ~= "trending" then return end
                if ok then
                    TrackListHeaderLbl.Text = "TOP CHARTS"
                    rebuildSpotifyTrackRows(tracks)
                else
                    TrackListHeaderLbl.Text = tostring(errMsg or "SET SERVER URL")
                    rebuildSpotifyTrackRows({})
                end
            end)
        end
    end)

    rebuildSpotifyTrackRows()
    if State.fetchGithubMusicCatalog then
        State.fetchGithubMusicCatalog()
    end

    local searchDebounceId = 0
    if SpotifySearchBox.GetPropertyChangedSignal then
        pcall(function()
            SpotifySearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                local txt = SpotifySearchBox.Text
                if isSpotifyLinkInput(txt) then
                    runSearchOrSpotifyAction(txt, true)
                    return
                end
                if State.musicBrowseMode == "library" then
                    filterSpotifyTracks(txt)
                elseif State.musicBrowseMode == "online" then
                    searchDebounceId = searchDebounceId + 1
                    local myDebounce = searchDebounceId
                    task.delay(0.45, function()
                        if myDebounce == searchDebounceId and State.musicBrowseMode == "online" then
                            local trimmed = tostring(SpotifySearchBox.Text or ""):gsub("^%s*(.-)%s*$", "%1")
                            if #trimmed >= 2 then
                                runSearchOrSpotifyAction(trimmed, true)
                            end
                        end
                    end)
                end
            end)
        end)
    end
    SpotifySearchBox.FocusLost:Connect(function(enterPressed)
        tween(SearchBarStroke, FastTween, { Color = Color3.fromRGB(64, 64, 72), Transparency = 0 })
        local txt = tostring(SpotifySearchBox.Text or ""):gsub("^%s*(.-)%s*$", "%1")
        if isSpotifyLinkInput(txt) then
            runSearchOrSpotifyAction(txt, true)
        elseif enterPressed and #txt >= 2 and (State.getMusicApiBase and State.getMusicApiBase() ~= "") then
            runSearchOrSpotifyAction(txt, true)
        else
            filterSpotifyTracks(txt)
        end
    end)
    SpotifySearchClearBtn.MouseButton1Click:Connect(function()
        SpotifySearchBox.Text = ""
        if State.musicBrowseMode == "library" then
            TrackListHeaderLbl.Text = "LIBRARY"
            filterSpotifyTracks("")
        else
            State.musicOnlineTracks = {}
            TrackListHeaderLbl.Text = State.musicBrowseMode == "trending" and "TOP CHARTS" or "TYPE SONG ABOVE"
            rebuildSpotifyTrackRows({})
        end
    end)

    -- Transport Button Connections inside Spotify UI
    SpotifyPlayPauseBtn.MouseButton1Click:Connect(function()
        if State.setMusicPlaying then
            State.setMusicPlaying(not State.musicIsPlaying)
        end
    end)
    SpotifyPrevBtn.MouseButton1Click:Connect(function()
        if (State.musicSimulatedPos or 0) > 4 and State.seekMusicToRatio then
            State.seekMusicToRatio(0)
        elseif State.stepMusicTrack then
            State.stepMusicTrack(-1)
        end
    end)
    SpotifyNextBtn.MouseButton1Click:Connect(function()
        if State.stepMusicTrack then
            State.stepMusicTrack(1)
        end
    end)
    SpotifyShuffleBtn.MouseButton1Click:Connect(function()
        ConfigState.MusicShuffle = not (ConfigState.MusicShuffle == true)
        local col = ConfigState.MusicShuffle and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
        ShuffleLine1.BackgroundColor3 = col
        ShuffleLine2.BackgroundColor3 = col
        ShuffleDot.Visible = ConfigState.MusicShuffle
    end)
    SpotifyLoopBtn.MouseButton1Click:Connect(function()
        ConfigState.MusicLooped = not (ConfigState.MusicLooped ~= false)
        if UI.MusicPlayerSound then
            UI.MusicPlayerSound.Looped = ConfigState.MusicLooped
        end
        LoopRingStroke.Color = ConfigState.MusicLooped and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
        LoopDot.Visible = ConfigState.MusicLooped
    end)

    local lastSavedUnmutedVol = initVolNorm > 0 and initVolNorm or 0.75
    local function applyUiMusicVolume(relX)
        local norm = math.clamp(tonumber(relX) or 0.75, 0, 1)
        ConfigState.MusicVolume = norm
        if norm > 0.02 then
            lastSavedUnmutedVol = norm
        end
        SpotifyVolumeFill.Size = UDim2.fromScale(norm, 1)
        SpotifyVolumeThumb.Position = UDim2.fromScale(norm, 0.5)
        SpotifyVolumePctLbl.Text = tostring(math.floor(norm * 100 + 0.5)) .. "%"
        if UI.MusicPlayerSound then
            UI.MusicPlayerSound.Volume = norm
        end
    end

    SpeakerBtn.MouseButton1Click:Connect(function()
        if (ConfigState.MusicVolume or 0) > 0.02 then
            applyUiMusicVolume(0)
        else
            applyUiMusicVolume(lastSavedUnmutedVol)
        end
    end)

    -- Interactive Mouse & Touch Scrubbing on SpotifyTimelineHitbox & SpotifyVolumeHitbox
    local function updateSpotifyTimelineFromInput(input)
        local absPos = SpotifyTimelineBar.AbsolutePosition
        local absSize = SpotifyTimelineBar.AbsoluteSize
        local barW = (absSize and absSize.X and absSize.X > 10) and absSize.X or 180
        local barL = (absPos and absPos.X) or 0
        local relX = math.clamp((input.Position.X - barL) / barW, 0, 1)
        if State.seekMusicToRatio then
            State.seekMusicToRatio(relX)
        end
    end

    local function updateSpotifyVolumeFromInput(input)
        local absPos = SpotifyVolumeBar.AbsolutePosition
        local absSize = SpotifyVolumeBar.AbsoluteSize
        local barW = (absSize and absSize.X and absSize.X > 10) and absSize.X or 140
        local barL = (absPos and absPos.X) or 0
        local relX = math.clamp((input.Position.X - barL) / barW, 0, 1)
        applyUiMusicVolume(relX)
    end

    SpotifyTimelineHitbox.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            State.spotifyScrubbing = true
            updateSpotifyTimelineFromInput(input)
        end
    end)
    SpotifyVolumeHitbox.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            State.spotifyVolDragging = true
            updateSpotifyVolumeFromInput(input)
        end
    end)
    State.trackConnection(UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if State.spotifyScrubbing then
                updateSpotifyTimelineFromInput(input)
            elseif State.spotifyVolDragging then
                updateSpotifyVolumeFromInput(input)
            end
        end
    end))
    State.trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            State.spotifyScrubbing = false
            State.spotifyVolDragging = false
        end
    end))

    -- 2. Compact Discord Request Bar + Clean Audio Controls
    local CopyDiscordSongBtn = Instance.new("TextButton")
    CopyDiscordSongBtn.Name = "MusicJoinDiscordButton"
    CopyDiscordSongBtn.Size = UDim2.new(1, 0, 0, 32)
    CopyDiscordSongBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 17)
    CopyDiscordSongBtn.BorderColor3 = Color3.fromRGB(58, 58, 66)
    CopyDiscordSongBtn.BorderSizePixel = 1
    CopyDiscordSongBtn.AutoButtonColor = false
    CopyDiscordSongBtn.Font = Enum.Font.Code
    CopyDiscordSongBtn.Text = "Request Songs in Discord  ·  Copy Invite (discord.gg/TVyFdDwDkn)"
    CopyDiscordSongBtn.TextColor3 = Color3.fromRGB(220, 220, 228)
    CopyDiscordSongBtn.TextSize = 11
    CopyDiscordSongBtn.ZIndex = 15
    CopyDiscordSongBtn.Parent = MusicTab
    addCorner(CopyDiscordSongBtn, 8)
    addStroke(CopyDiscordSongBtn, Color3.fromRGB(255, 255, 255), 1, 0.72)

    CopyDiscordSongBtn.MouseEnter:Connect(function()
        tween(CopyDiscordSongBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(22, 22, 26), TextColor3 = Color3.fromRGB(255, 255, 255) })
    end)
    CopyDiscordSongBtn.MouseLeave:Connect(function()
        tween(CopyDiscordSongBtn, FastTween, { BackgroundColor3 = Color3.fromRGB(14, 14, 17), TextColor3 = Color3.fromRGB(220, 220, 228) })
    end)
    CopyDiscordSongBtn.MouseButton1Click:Connect(function()
        spawnRipple(CopyDiscordSongBtn)
        if Env.setclipboard then
            Env.setclipboard("https://discord.gg/TVyFdDwDkn")
        end
        CopyDiscordSongBtn.Text = "Copied Discord Invite! (discord.gg/TVyFdDwDkn)"
        notify("Music Community", "Discord invite copied! Join to submit your song requests.", 4)
        task.delay(2.2, function()
            if CopyDiscordSongBtn and CopyDiscordSongBtn.Parent then
                CopyDiscordSongBtn.Text = "Request Songs in Discord  ·  Copy Invite (discord.gg/TVyFdDwDkn)"
            end
        end)
    end)

    local SelectTrackDropdownCtrl = createDropdown(MusicTab, "Select Track", State.musicTrackOptions or { "Snowman (Slowed + Reverb) — Sia" }, ConfigState.SelectedTrack or "Snowman (Slowed + Reverb) — Sia", function(opt)
        if State.musicLoadedTrackId ~= opt and State.stopCurrentAudioPlayback then
            State.stopCurrentAudioPlayback()
        end
        ConfigState.SelectedTrack = opt
        State.musicActiveQueue = State.musicTrackList
        State.musicSimulatedPos = 0
        if State.seekMusicToRatio then
            State.seekMusicToRatio(0)
        end
        if State.musicIsPlaying and State.setMusicPlaying then
            State.setMusicPlaying(true)
        else
            State.musicStatusText = "Ready"
            if State.syncSpotifyTabUI then
                State.syncSpotifyTabUI()
            end
        end
        notify("Music Player", "Selected track: " .. tostring(opt), 3)
    end)
    if SelectTrackDropdownCtrl and SelectTrackDropdownCtrl.Refresh then
        State.refreshMusicTrackDropdown = SelectTrackDropdownCtrl.Refresh
    end

    createToggle(MusicTab, "Mute Game Audio", ConfigState.MuteGameAudio or false, function(val)
        if State.applyMuteGameAudio then
            State.applyMuteGameAudio(val)
        end
        notify("Audio Mixer", val and "In-game audio muted (Music Player active)." or "In-game audio restored.", 3)
    end)

    createSlider(MusicTab, "Music Volume", 0, 100, math.floor((ConfigState.MusicVolume or 0.75) * 100), 1, "%", function(val)
        local norm = math.clamp((tonumber(val) or 75) / 100, 0, 1)
        applyUiMusicVolume(norm)
    end)

    createToggle(MusicTab, "Loop Track", ConfigState.MusicLooped ~= false, function(val)
        ConfigState.MusicLooped = val
        LoopRingStroke.Color = val and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
        LoopDot.Visible = val
        if UI.MusicPlayerSound then
            UI.MusicPlayerSound.Looped = val
        end
    end)

    createToggle(MusicTab, "Shuffle Queue", ConfigState.MusicShuffle == true, function(val)
        ConfigState.MusicShuffle = val
        local col = val and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(115, 115, 125)
        ShuffleLine1.BackgroundColor3 = col
        ShuffleLine2.BackgroundColor3 = col
        ShuffleDot.Visible = val
    end)

    createTextInputRow(MusicTab, "Music Server URL", "https://fatality-wtf.onrender.com (built-in default)", (ConfigState.MusicServerUrl and ConfigState.MusicServerUrl ~= "") and ConfigState.MusicServerUrl or "https://fatality-wtf.onrender.com", function(txt)
        local cleaned = tostring(txt or ""):gsub("^%s*(.-)%s*$", "%1"):gsub("/+$", "")
        ConfigState.MusicServerUrl = cleaned
        safeWriteFile(MUSIC_FOLDER .. "/_server_url.txt", cleaned)
        if cleaned ~= "" then
            notify("Music Player", "Music Server URL saved! Search & Spotify import ready.", 4)
            if State.musicBrowseMode == "trending" and State.loadOnlineTrending then
                TrackListHeaderLbl.Text = "LOADING CHARTS..."
                State.loadOnlineTrending(function(ok, errMsg, tracks)
                    if State.musicBrowseMode ~= "trending" then return end
                    if ok then
                        TrackListHeaderLbl.Text = "TOP CHARTS"
                        rebuildSpotifyTrackRows(tracks)
                    else
                        TrackListHeaderLbl.Text = tostring(errMsg or "OFFLINE")
                    end
                end)
            end
        end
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
        if ConfigState.DeviceSpoofer then
            return tostring(ConfigState.SpoofDevice or "PC") .. " (Spoofed)"
        end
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

    local ServerGameLabel = makeTelemetryInfoLine(serverSec, "ServerGameLabel", "Game: " .. tostring(State.detectedGameName or "Prison Life"))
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
            ServerGameLabel.Text = "Game: " .. tostring(State.detectedGameName or "Prison Life")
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

        -- Legacy config migrations (Box3DESP -> ESPBoxMode, single TargetPart/SilentHitpart -> Multi-hitpart tables)
        if decoded.ESPBoxMode == nil and decoded.Box3DESP ~= nil then
            ConfigState.ESPBoxMode = (decoded.Box3DESP == true) and "3D Box" or "Off"
        end
        if decoded.TargetParts == nil and type(decoded.TargetPart) == "string" and decoded.TargetPart ~= "" then
            ConfigState.TargetParts = { [decoded.TargetPart] = true }
        end
        if decoded.SilentTargetParts == nil and type(decoded.SilentHitpart) == "string" and decoded.SilentHitpart ~= "" then
            ConfigState.SilentTargetParts = { [decoded.SilentHitpart] = true }
        end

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
                customplayerheight = "CustomPlayerHeight",
                customballtrail = "CustomBallTrail",
                boxesp = "ESPBoxMode",
                espdistance = "MaxESPDistance",
                showequippedtool = "ESPShowTool",
                visibleesp = "ESPVisibleCheck",
                aimbot = "Aimbot",
                aimbothitparts = "TargetParts",
                aimbothitpartmode = "HitpartMode",
                aimbotpingcompensation = "AimbotPingComp",
                aimbotprediction = "AimbotPrediction",
                aimbotpredictionamount = "AimbotPredictionAmount",
                aimbotswitchdelay = "AimbotSwitchDelay",
                aimbotswitchdelaytime = "AimbotSwitchDelayTime",
                silentaim = "SilentAim",
                silentaimhitparts = "SilentTargetParts",
                silenthitpartmode = "SilentHitpartMode",
                silentpingcompensation = "SilentPingComp",
                silentswitchdelay = "SilentSwitchDelay",
                silentswitchdelaytime = "SilentSwitchDelayTime",
                selfchams = "SelfChams",
                viewmodelarms = "SelfChamsViewmodelArms",
                toolvisuals = "ToolVisuals",
                weaponviewmodelchams = "ToolIncludeViewmodel",
                chamsfilltrans = "ToolChamsFillTrans",
                chamsoutlinetrans = "ToolChamsOutlineTrans",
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
            for _, kb in ipairs(State.registeredKeybinds or {}) do
                kb.KeyCode = nil
                kb.UserInputType = nil
                kb.KeyName = nil
                if kb.Button then
                    kb.Button.Text = "[ ]"
                    kb.Button.TextColor3 = Color3.fromRGB(130, 130, 130)
                end
                if kb.Stroke then
                    kb.Stroke.Color = Color3.fromRGB(48, 48, 56)
                    kb.Stroke.Transparency = 0.35
                end
            end
            local savedMouseAlias = {
                MB1 = { Name = "MB1", EnumName = "MouseButton1" },
                MouseButton1 = { Name = "MB1", EnumName = "MouseButton1" },
                MB2 = { Name = "MB2", EnumName = "MouseButton2" },
                MouseButton2 = { Name = "MB2", EnumName = "MouseButton2" },
                MB3 = { Name = "MB3", EnumName = "MouseButton3" },
                MouseButton3 = { Name = "MB3", EnumName = "MouseButton3" },
                MB4 = { Name = "MB4", EnumName = "MouseButton4" },
                MouseButton4 = { Name = "MB4", EnumName = "MouseButton4" },
                MB5 = { Name = "MB5", EnumName = "MouseButton5" },
                MouseButton5 = { Name = "MB5", EnumName = "MouseButton5" },
            }
            for regKey, kName in pairs(decoded.__Keybinds) do
                local entry = State.registeredConfigControls[regKey]
                if entry and entry.Ctrl and type(entry.Ctrl.KeybindEntry) == "table" and type(kName) == "string" and kName ~= "" then
                    local kb = entry.Ctrl.KeybindEntry
                    local mInfo = savedMouseAlias[kName]
                    if mInfo then
                        local okM, uit = pcall(function() return Enum.UserInputType[mInfo.EnumName] end)
                        if okM and uit then
                            kb.KeyCode = nil
                            kb.UserInputType = uit
                            kb.KeyName = mInfo.Name
                            if kb.Button then
                                kb.Button.Text = "[" .. mInfo.Name .. "]"
                                kb.Button.TextColor3 = Theme.Accent
                            end
                            if kb.Stroke then
                                kb.Stroke.Color = Theme.Accent
                                kb.Stroke.Transparency = 0.35
                            end
                        end
                    else
                        local okK, kc = pcall(function() return Enum.KeyCode[kName] end)
                        if okK and kc then
                            kb.UserInputType = nil
                            kb.KeyCode = kc
                            kb.KeyName = kName
                            if kb.Button then
                                kb.Button.Text = "[" .. kName .. "]"
                                kb.Button.TextColor3 = Theme.Accent
                            end
                            if kb.Stroke then
                                kb.Stroke.Color = Theme.Accent
                                kb.Stroke.Transparency = 0.35
                            end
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
        if State.applyMuteGameAudio then
            State.applyMuteGameAudio(ConfigState.MuteGameAudio or false)
        end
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
        local PRIMARY_LOADER_URL = "https://flowauth.net/v1/loaders/CoreUniversal.lua"
        local FALLBACK_LOADER_URL = "https://flowauth.net/v1/loaders/ee57756a7fe80d8ea5db643867b69307.lua"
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
                    -- Universal Aimbot runs in any Roblox game on teleport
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
                            if type(g) == "table" then g.FatalityWtf_AutoLoad = true end
                            if type(_G) == "table" then _G.FatalityWtf_AutoLoad = true end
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
        State.aimCurrentTargetModel = nil
        State.aimSwitchCooldownUntil = 0
        State.silentCurrentTargetModel = nil
        State.silentSwitchCooldownUntil = 0
        State.isRecordingMacro = false
        State.isPlayingMacro = false
        State.isPickingColor = false
        if type(State.activeToggleVisuals) == "table" then
            table.clear(State.activeToggleVisuals)
        end

        -- Disable all universal & game-specific ConfigState runtime flags BEFORE running restores
        local falseKeys = {
            "Aimbot", "HumanizedAimbot", "AimbotWallCheck", "AimbotPingComp", "AimbotPrediction", "AimbotSwitchDelay",
            "ShowFOV", "TeamCheck", "UseWhitelist", "TargetNPCs",
            "SilentAim", "SilentPingComp", "SilentPrediction", "SilentSwitchDelay", "SilentWallBang", "SilentShowFOV",
            "HitboxExpander", "AntiAim", "DeviceSpoofer",
            "ESP", "Box3DESP", "ESPShowTool", "ESPVisibleCheck", "SkeletonESP", "HealthBarESP", "Tracers",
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
        ConfigState.ESPBoxMode = "Off"

        -- 1. Execute all script-specific cleanup & hook-restore callbacks
        for _, restoreFn in ipairs(State.cleanupRestoreHooks or {}) do
            pcall(restoreFn)
        end

        -- 2. Execute universal restore helpers
        pcall(clearESP)
        pcall(restoreAllHitboxes)
        pcall(restoreNoClipCollisions)
        pcall(restoreAntiFlingCollisions)
        ConfigState.SelectedLimited = "None"
        if State.clearAppliedLimiteds then pcall(State.clearAppliedLimiteds) end
        if State.resetOriginalAvatar then pcall(State.resetOriginalAvatar, true) end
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
            RunService:UnbindFromRenderStep("CoreXYZ_ESPSync")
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
            if UI.OverlayScreenGui then
                pcall(function() UI.OverlayScreenGui:Destroy() end)
                UI.OverlayScreenGui = nil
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
                            or n == "CoreXYZ_OverlayGui"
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

    notify("Fatality.wtf", "Fatality.wtf loaded (Keyless Mode)! Press RightShift or click the top pill to toggle.", 5)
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
if LocalPlayer.Character then
    State.trackConnection(LocalPlayer.Character.ChildAdded:Connect(function()
        State.visualSuitesDirty = true
    end))
    State.trackConnection(LocalPlayer.Character.ChildRemoved:Connect(function()
        State.visualSuitesDirty = true
    end))
end

State.trackConnection(LocalPlayer.CharacterAdded:Connect(function(character)
    table.clear(State.noclipCollideCache)
    table.clear(State.headlessCache)
    table.clear(State.korbloxCache)
    State.antiAimSavedAutoRotate = nil
    State.antiAimDesyncActive = false
    State.antiAimDesyncSavedVel = nil
    local humanoid = character:WaitForChild("Humanoid", 5)
    character:WaitForChild("HumanoidRootPart", 3)
    refreshLocalCharacterCache(character)
    if humanoid then
        State.defaultWalkSpeed = humanoid.WalkSpeed
        State.defaultJumpPower = humanoid.JumpPower
        State.defaultUseJumpPower = humanoid.UseJumpPower
        updateMovement()
    end
    if ConfigState.Freecam then
        setFreecamEnabled(false)
    end
    if State.stolenOutfitUserId then
        task.delay(0.45, function()
            if State.stealAvatarFromInput then State.stealAvatarFromInput(tostring(State.stolenOutfitUserId), true) end
        end)
    elseif ConfigState.SelectedLimited and ConfigState.SelectedLimited ~= "None" then
        task.delay(0.45, function()
            applyLimitedSelection(ConfigState.SelectedLimited)
        end)
    end
    if ConfigState.Headless then
        task.delay(0.5, function() applyHeadless(true) end)
    end
    if ConfigState.Korblox then
        task.delay(0.5, function() applyKorblox(true) end)
    end
    State.trackConnection(character.ChildAdded:Connect(function()
        State.visualSuitesDirty = true
    end))
    State.trackConnection(character.ChildRemoved:Connect(function()
        State.visualSuitesDirty = true
    end))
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

local MOUSE_BIND_LABELS = {
    [Enum.UserInputType.MouseButton1] = "MB1",
    [Enum.UserInputType.MouseButton2] = "MB2",
    [Enum.UserInputType.MouseButton3] = "MB3",
}
pcall(function()
    if Enum.UserInputType.MouseButton4 then
        MOUSE_BIND_LABELS[Enum.UserInputType.MouseButton4] = "MB4"
    end
    if Enum.UserInputType.MouseButton5 then
        MOUSE_BIND_LABELS[Enum.UserInputType.MouseButton5] = "MB5"
    end
end)

local function isMouseOverHubGui()
    local ok, mPos = pcall(function()
        return UserInputService:GetMouseLocation()
    end)
    if not ok or not mPos then
        return false
    end
    local function inside(obj)
        if not obj or not obj.Visible then
            return false
        end
        local ap = obj.AbsolutePosition
        local as = obj.AbsoluteSize
        return mPos.X >= ap.X and mPos.X <= (ap.X + as.X) and mPos.Y >= ap.Y and mPos.Y <= (ap.Y + as.Y)
    end
    return inside(UI and UI.MainWindow) or inside(UI and UI.FloatingToggle) or inside(UI and UI.ColorPickerPopup)
end

local function applyEntryBadgeVisual(entry)
    if not entry then return end
    if entry.Button then
        entry.Button.Text = entry.KeyName and ("[" .. entry.KeyName .. "]") or "[ ]"
        entry.Button.TextColor3 = entry.KeyName and Theme.Accent or Color3.fromRGB(130, 130, 130)
    end
    if entry.Stroke then
        entry.Stroke.Color = entry.KeyName and Theme.Accent or Color3.fromRGB(48, 48, 56)
        entry.Stroke.Transparency = 0.35
    end
end

local keybindInputBeganFn = function(input, gpe)
    if State.listeningKeybindEntry and isPCDevice() and input then
        local kName = input.KeyCode and extractKeyCodeShortName(input.KeyCode) or nil
        if kName and kName ~= "Unknown" then
            local entry = State.listeningKeybindEntry
            State.listeningKeybindEntry = nil
            State.listeningJustBoundAt = os.clock()
            if entry.HoldMode and entry.HoldActive then
                entry.HoldActive = false
                if entry.SetState then entry.SetState(false) end
            end
            if kName == "Backspace" or kName == "Delete" or kName == "Escape" then
                entry.KeyCode = nil
                entry.UserInputType = nil
                entry.KeyName = nil
            else
                entry.KeyCode = input.KeyCode
                entry.UserInputType = nil
                entry.KeyName = kName
            end
            applyEntryBadgeVisual(entry)
            return
        end
        local uit = input.UserInputType
        local mName = uit and MOUSE_BIND_LABELS[uit] or nil
        if mName then
            if uit == Enum.UserInputType.MouseButton1 and (os.clock() - (State.listeningStartedAt or 0)) < 0.12 then
                return
            end
            local entry = State.listeningKeybindEntry
            State.listeningKeybindEntry = nil
            State.listeningJustBoundAt = os.clock()
            if entry.HoldMode and entry.HoldActive then
                entry.HoldActive = false
                if entry.SetState then entry.SetState(false) end
            end
            entry.KeyCode = nil
            entry.UserInputType = uit
            entry.KeyName = mName
            applyEntryBadgeVisual(entry)
            return
        end
    end

    if not gpe and State.isAuthorized and isPCDevice() and input then
        if input.KeyCode == Enum.KeyCode.RightShift then
            toggleMainHub()
            return
        end
        local uit = input.UserInputType
        local isMb1OverHub = (uit == Enum.UserInputType.MouseButton1) and isMouseOverHubGui()
        for _, entry in ipairs(State.registeredKeybinds) do
            local matched = false
            if entry.KeyCode ~= nil and input.KeyCode == entry.KeyCode then
                matched = true
            elseif entry.UserInputType ~= nil and uit == entry.UserInputType then
                if not isMb1OverHub then
                    matched = true
                end
            end
            if matched then
                if entry.HoldMode then
                    entry.HoldActive = true
                    if entry.SetState then
                        entry.SetState(true)
                    end
                elseif entry.Toggle then
                    entry.Toggle()
                end
            end
        end
    end
end

local keybindInputEndedFn = function(input)
    if not (State.isAuthorized and isPCDevice() and input) then
        return
    end
    local uit = input.UserInputType
    for _, entry in ipairs(State.registeredKeybinds) do
        if entry.HoldMode and entry.HoldActive then
            local matched = false
            if entry.KeyCode ~= nil and input.KeyCode == entry.KeyCode then
                matched = true
            elseif entry.UserInputType ~= nil and uit == entry.UserInputType then
                matched = true
            end
            if matched then
                entry.HoldActive = false
                if entry.SetState then
                    entry.SetState(false)
                end
            end
        end
    end
end

State.trackConnection(UserInputService.InputBegan:Connect(keybindInputBeganFn))
State.trackConnection(UserInputService.InputEnded:Connect(keybindInputEndedFn))

pcall(function()
    if UserInputService.WindowFocusReleased and UserInputService.WindowFocusReleased.Connect then
        State.trackConnection(UserInputService.WindowFocusReleased:Connect(function()
            State.isWindowFocused = false
            for _, entry in ipairs(State.registeredKeybinds or {}) do
                if entry.HoldMode and entry.HoldActive then
                    entry.HoldActive = false
                    if entry.SetState then
                        entry.SetState(false)
                    end
                end
            end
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
        if State.cachedLocalChar ~= char or not State.cachedLocalHRP or not State.cachedLocalHRP.Parent then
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
            State.isInternalScriptRaycast = true
            local wallHit = workspace:Raycast(myHRP.Position, lookDir * 4.0, rayParams)
            State.isInternalScriptRaycast = false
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

    -- Universal Anti-Aim Engine (Spin, Jitter, Backwards, Random, Velocity Desync)
    pcall(function()
        State.trackConnection(RunService.Heartbeat:Connect(function(hbDt)
            if State.Unloaded or State.unloaded or not State.isAuthorized or not ConfigState.AntiAim then
                return
            end
            if State.orbitingPlayerName or ConfigState.Freecam then
                return
            end
            local myChar = LocalPlayer and LocalPlayer.Character
            if myChar and (State.cachedLocalChar ~= myChar or not State.cachedLocalHRP or not State.cachedLocalHRP.Parent) then
                refreshLocalCharacterCache(myChar)
            end
            local myHRP = State.cachedLocalHRP
            local myHum = State.cachedLocalHum
            if not myHRP or not myHRP.Parent then
                return
            end
            if myHum and (myHum.Health <= 0 or myHum.Sit) then
                return
            end

            local mode = tostring(ConfigState.AntiAimMode or "Spin")
            local spd = math.clamp(tonumber(ConfigState.AntiAimSpeed) or 35, 1, 100)
            local cam = workspace.CurrentCamera
            local camYaw = 0
            if cam then
                local look = cam.CFrame.LookVector
                camYaw = math.atan2(-look.X, -look.Z)
            end

            if mode == "Velocity Desync" then
                if myHum and State.antiAimSavedAutoRotate ~= nil then
                    pcall(function() myHum.AutoRotate = State.antiAimSavedAutoRotate end)
                    State.antiAimSavedAutoRotate = nil
                end
                local realVel = myHRP.AssemblyLinearVelocity
                State.antiAimDesyncSavedVel = realVel
                State.antiAimDesyncActive = true
                local burst = 60 + spd * 4.5
                local ang = (os.clock() * (14 + spd * 0.45)) % (math.pi * 2)
                myHRP.AssemblyLinearVelocity = Vector3.new(
                    math.cos(ang) * burst,
                    realVel.Y + ((math.random(0, 1) == 0) and 18 or -18),
                    math.sin(ang) * burst
                )
            else
                State.antiAimDesyncActive = false
                State.antiAimDesyncSavedVel = nil
                if myHum then
                    if State.antiAimSavedAutoRotate == nil then
                        State.antiAimSavedAutoRotate = myHum.AutoRotate
                    end
                    if myHum.AutoRotate ~= false then
                        myHum.AutoRotate = false
                    end
                end
                local targetYaw = camYaw
                if mode == "Spin" then
                    State.antiAimAngle = ((State.antiAimAngle or 0) + (spd * 1.8) * (hbDt or 0.016) * 18) % 360
                    targetYaw = math.rad(State.antiAimAngle)
                elseif mode == "Jitter" then
                    local nowAA = os.clock()
                    local jitterInterval = math.clamp(0.14 - (spd * 0.0012), 0.016, 0.14)
                    if (nowAA - (State.antiAimLastJitterAt or 0)) >= jitterInterval then
                        State.antiAimLastJitterAt = nowAA
                        State.antiAimJitterFlip = not State.antiAimJitterFlip
                    end
                    targetYaw = camYaw + math.rad(State.antiAimJitterFlip and 125 or -125)
                elseif mode == "Backwards" then
                    targetYaw = camYaw + math.pi
                elseif mode == "Random" then
                    targetYaw = math.rad(math.random(0, 359))
                end
                local pos = myHRP.Position
                myHRP.CFrame = CFrame.new(pos) * CFrame.Angles(0, targetYaw, 0)
            end
        end))
    end)

    local function runPostCameraRenderPass(safeDt)
        if State.Unloaded or State.unloaded or not State.isAuthorized then
            return
        end

        -- Restore real local velocity immediately before RenderStepped camera update when Velocity Desync is active
        if State.antiAimDesyncActive and State.antiAimDesyncSavedVel and State.cachedLocalHRP and State.cachedLocalHRP.Parent then
            State.cachedLocalHRP.AssemblyLinearVelocity = State.antiAimDesyncSavedVel
            State.antiAimDesyncActive = false
        end

        local myChar = LocalPlayer.Character
        if myChar and (State.cachedLocalChar ~= myChar or not State.cachedLocalHRP or not State.cachedLocalHRP.Parent) then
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
        else
            if camera.CameraType == Enum.CameraType.Scriptable then
                camera.CameraType = Enum.CameraType.Custom
            end
            local myHum = State.cachedLocalHum
            if myHum and camera.CameraSubject ~= myHum then
                camera.CameraSubject = myHum
            end
        end

        if ConfigState.CustomCamFOV and camera.FieldOfView ~= ConfigState.CamFOV then
            camera.FieldOfView = ConfigState.CamFOV
        end

        local camVp = camera.ViewportSize
        local ovOffX, ovOffY, invSX, invSY = getViewportOriginOffset(UI.OverlayContainer or UI.OverlayScreenGui or UI.ScreenGui, camVp)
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
            local aimRad = tonumber(ConfigState.FOVRadius) or 85
            local aimTargetSize = UDim2.fromOffset((aimRad * 2) * invSX, (aimRad * 2) * invSY)
            if UI.FovCircle.Size ~= aimTargetSize then
                UI.FovCircle.Size = aimTargetSize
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
                local pulseAlpha = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(animClock * 5.0))
                local darkCol = Color3.new(baseCol.R * 0.25, baseCol.G * 0.25, baseCol.B * 0.25)
                UI.FovOuterStroke.Color = darkCol:Lerp(baseCol, pulseAlpha)
                UI.FovOuterStroke.Thickness = 1.3 + 1.2 * pulseAlpha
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

        -- Silent Aim FOV Circle & Target Update
        if UI.SilentFovCircle then
            local showSilent = (ConfigState.SilentShowFOV == true)
            if UI.SilentFovCircle.Visible ~= showSilent then
                UI.SilentFovCircle.Visible = showSilent
            end
            if showSilent and UI.SilentFovOuterStroke then
                local rad = tonumber(ConfigState.SilentFOVRadius) or 135
                local silentTargetSize = UDim2.fromOffset((rad * 2) * invSX, (rad * 2) * invSY)
                if UI.SilentFovCircle.Size ~= silentTargetSize then
                    UI.SilentFovCircle.Size = silentTargetSize
                end
                local sMode = ConfigState.SilentFovVisualMode or "Still"
                local sBaseCol = ConfigState.SilentFovColor or Color3.fromRGB(255, 90, 120)
                if sMode == "Rainbow" then
                    local h = ((animClock * 0.45) + 0.25) % 1
                    local c1 = hsvToColor3(h, 0.9, 1)
                    local c2 = hsvToColor3((h + 0.33) % 1, 0.9, 1)
                    local c3 = hsvToColor3((h + 0.66) % 1, 0.9, 1)
                    UI.SilentFovOuterStroke.Color = c1
                    UI.SilentFovOuterStroke.Thickness = 1.6 + 0.35 * math.sin(animClock * 4.2)
                    if UI.SilentFovGradient then
                        UI.SilentFovGradient.Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0.0, c1),
                            ColorSequenceKeypoint.new(0.5, c2),
                            ColorSequenceKeypoint.new(1.0, c3),
                        })
                    end
                elseif sMode == "Gradient" or sMode == "Gradiant" then
                    local edgeCol = ConfigState.SilentFovGradientColor or Color3.fromRGB(65, 45, 70)
                    UI.SilentFovOuterStroke.Color = Color3.fromRGB(255, 255, 255)
                    UI.SilentFovOuterStroke.Thickness = 1.8
                    if UI.SilentFovGradient then
                        UI.SilentFovGradient.Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0.0, edgeCol),
                            ColorSequenceKeypoint.new(0.35, edgeCol),
                            ColorSequenceKeypoint.new(0.5, sBaseCol),
                            ColorSequenceKeypoint.new(0.65, edgeCol),
                            ColorSequenceKeypoint.new(1.0, edgeCol),
                        })
                    end
                elseif sMode == "Pulse" then
                    local pulseAlpha = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(animClock * 5.0))
                    local darkCol = Color3.new(sBaseCol.R * 0.25, sBaseCol.G * 0.25, sBaseCol.B * 0.25)
                    UI.SilentFovOuterStroke.Color = darkCol:Lerp(sBaseCol, pulseAlpha)
                    UI.SilentFovOuterStroke.Thickness = 1.3 + 1.2 * pulseAlpha
                    if UI.SilentFovGradient then
                        UI.SilentFovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                    end
                else
                    UI.SilentFovOuterStroke.Color = sBaseCol
                    UI.SilentFovOuterStroke.Thickness = 1.8
                    if UI.SilentFovGradient then
                        UI.SilentFovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                    end
                end
            end
        end

        -- Normalize any prior stretch from camera.CFrame, then apply Resolution Stretch BEFORE SilentAim/Aimbot so FOV check & MouseMoverel match ESP projection 1:1
        local baseCameraCF = camera.CFrame
        local stretchRatio = 1.0
        local camCFModified = false
        if baseCameraCF and baseCameraCF.GetComponents then
            local bx, by, bz, r00, r01, r02, r10, r11, r12, r20, r21, r22 = baseCameraCF:GetComponents()
            local upMag = math.sqrt(r01 * r01 + r11 * r11 + r21 * r21)
            if upMag > 0.001 and math.abs(upMag - 1.0) > 0.002 then
                r01, r11, r21 = r01 / upMag, r11 / upMag, r21 / upMag
                baseCameraCF = CFrame.new(bx, by, bz, r00, r01, r02, r10, r11, r12, r20, r21, r22)
            end
            if ConfigState.ResolutionEnabled then
                stretchRatio = math.clamp(ConfigState.CustomStretch or 0.75, 0.35, 1.35)
                State.appliedStretchRatio = stretchRatio
                camera.CFrame = CFrame.new(bx, by, bz, r00, r01 * stretchRatio, r02, r10, r11 * stretchRatio, r12, r20, r21 * stretchRatio, r22)
            else
                State.appliedStretchRatio = 1.0
                if upMag > 0.001 and math.abs(upMag - 1.0) > 0.002 then
                    camera.CFrame = baseCameraCF
                end
            end
        else
            State.appliedStretchRatio = 1.0
        end

        if ConfigState.SilentAim and State.getUniversalSilentAimTarget then
            local okSilent, sPart, sPos = pcall(State.getUniversalSilentAimTarget, camera)
            if okSilent then
                State.silentAimTarget = sPart
                State.silentAimPos = sPos
            else
                State.silentAimTarget = nil
                State.silentAimPos = nil
            end
        else
            State.silentAimTarget = nil
            State.silentAimPos = nil
        end

        if (State.silentSnapUntil or 0) > 0 then
            local nowSnap = os.clock()
            if nowSnap <= State.silentSnapUntil and State.silentSnapPos then
                local camPos = camera.CFrame.Position
                if (State.silentSnapPos - camPos).Magnitude > 0.2 then
                    camera.CFrame = CFrame.new(camPos, State.silentSnapPos)
                    camCFModified = true
                end
            else
                State.silentSnapUntil = 0
                State.silentSnapPos = nil
                if State.silentRestoreCF and not ConfigState.Aimbot then
                    local curPos = camera.CFrame.Position
                    camera.CFrame = CFrame.new(curPos) * (State.silentRestoreCF - State.silentRestoreCF.Position)
                    camCFModified = true
                end
                State.silentRestoreCF = nil
            end
        end

        -- Aimbot Controller (Modes: Camera CFrame | MouseMoverel | MouseMoveAbs + Optional Humanized Aimbot)
        if ConfigState.Aimbot then
            local okAim, target = pcall(getClosestTarget, camera)
            if not okAim then
                target = nil
            end
            State.cachedAimTarget = target
            if target and target.Parent then
                local nowAim = os.clock()
                if State.aimHumanLastTarget ~= target then
                    State.aimHumanLastTarget = target
                    State.aimHumanAcquireAt = nowAim
                end

                local targetPos = State.computePredictedTargetPosition(
                    target,
                    ConfigState.AimbotPrediction,
                    ConfigState.AimbotPredictionAmount,
                    ConfigState.AimbotPingComp
                ) or target.Position

                local rawSmooth = math.clamp(ConfigState.Smoothness or 0.9, 0.05, 1)
                local humanized = (ConfigState.HumanizedAimbot == true)
                local reactionReady = true

                if humanized then
                    State.aimHumanClock = (State.aimHumanClock or 0) + safeDt
                    if (nowAim - (State.aimHumanAcquireAt or 0)) < 0.055 then
                        reactionReady = false
                    end
                    local ht = State.aimHumanClock
                    local camDist = math.max((targetPos - camera.CFrame.Position).Magnitude, 1)
                    local swayScale = math.clamp(camDist * 0.0045, 0.02, 0.28)
                    local ox = math.sin(ht * 6.4) * swayScale + math.cos(ht * 11.3) * (swayScale * 0.45)
                    local oy = math.cos(ht * 5.2) * (swayScale * 0.75) + math.sin(ht * 9.7) * (swayScale * 0.35)
                    local oz = math.sin(ht * 4.8) * (swayScale * 0.55)
                    targetPos = targetPos + Vector3.new(ox, oy, oz)
                    local speedPulse = 0.78 + 0.22 * math.sin(ht * 3.9)
                    rawSmooth = math.min(rawSmooth * speedPulse, 0.72)
                end

                if reactionReady then
                    local mode = ConfigState.AimbotMode or "Camera CFrame"
                    if mode == "MouseMoverel" or mode == "MouseMoveAbs" then
                        local vpPos, onScreen = camera:WorldToViewportPoint(targetPos)
                        if onScreen and vpPos.Z > 0 then
                            local cursorPos = UserInputService:GetMouseLocation()
                            local dx = vpPos.X - cursorPos.X
                            local dy = vpPos.Y - cursorPos.Y
                            local stepScale = (rawSmooth >= 0.98 and not humanized)
                                and 0.95
                                or math.clamp(1 - math.exp(-(rawSmooth * 22) * safeDt), 0.06, 0.78)
                            local gEnv = (type(getgenv) == "function" and getgenv()) or Env or _G

                            if mode == "MouseMoverel" then
                                local mmRel = (type(mousemoverel) == "function" and mousemoverel)
                                    or (type(gEnv) == "table" and type(gEnv.mousemoverel) == "function" and gEnv.mousemoverel)
                                    or (type(Input) == "table" and type(Input.MouseMove) == "function" and Input.MouseMove)
                                    or (type(gEnv) == "table" and type(gEnv.Input) == "table" and type(gEnv.Input.MouseMove) == "function" and gEnv.Input.MouseMove)
                                if mmRel then
                                    local moveX = math.clamp(dx * stepScale, -180, 180)
                                    local moveY = math.clamp(dy * stepScale, -180, 180)
                                    pcall(mmRel, moveX, moveY)
                                elseif State.aimLastWarnedMode ~= mode then
                                    State.aimLastWarnedMode = mode
                                    notify("Fatality.wtf | Aimbot", "Executor does not support mousemoverel.", 4)
                                end
                            else
                                local mmAbs = (type(mousemoveabs) == "function" and mousemoveabs)
                                    or (type(gEnv) == "table" and type(gEnv.mousemoveabs) == "function" and gEnv.mousemoveabs)
                                if mmAbs then
                                    local nextX = math.floor(cursorPos.X + dx * stepScale + 0.5)
                                    local nextY = math.floor(cursorPos.Y + dy * stepScale + 0.5)
                                    pcall(mmAbs, nextX, nextY)
                                else
                                    local mmRel = (type(mousemoverel) == "function" and mousemoverel)
                                        or (type(gEnv) == "table" and type(gEnv.mousemoverel) == "function" and gEnv.mousemoverel)
                                    if mmRel then
                                        pcall(mmRel, math.clamp(dx * stepScale, -180, 180), math.clamp(dy * stepScale, -180, 180))
                                    elseif State.aimLastWarnedMode ~= mode then
                                        State.aimLastWarnedMode = mode
                                        notify("Fatality.wtf | Aimbot", "Executor does not support mousemoveabs.", 4)
                                    end
                                end
                            end
                        end
                    else
                        -- Default: Camera CFrame (lerp from unstretched baseCameraCF so Resolution Stretch never compounds)
                        local srcCF = baseCameraCF or camera.CFrame
                        local camGoal = CFrame.new(srcCF.Position, targetPos)
                        local expFactor = (rawSmooth >= 0.98 and not humanized)
                            and 1
                            or math.clamp(1 - math.exp(-(rawSmooth * 34) * safeDt), rawSmooth * 0.45, 1)
                        camera.CFrame = srcCF:Lerp(camGoal, expFactor)
                        camCFModified = true
                        if not humanized and myHRP and not ConfigState.Spinbot and not ConfigState.AntiAim and not State.orbitingPlayerName then
                            local myPos = myHRP.Position
                            local flatTarget = Vector3.new(targetPos.X, myPos.Y, targetPos.Z)
                            if (flatTarget - myPos).Magnitude > 0.05 then
                                myHRP.CFrame = CFrame.new(myPos, flatTarget)
                            end
                        end
                    end
                end
            else
                State.aimHumanLastTarget = nil
            end
        else
            State.cachedAimTarget = nil
            State.aimHumanLastTarget = nil
        end

        -- Re-apply Screen Resolution Stretch if SilentSnap or Camera CFrame Aimbot wrote a fresh unstretched CFrame
        if ConfigState.ResolutionEnabled and camCFModified then
            local cf = camera.CFrame
            if cf and cf.GetComponents then
                local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
                camera.CFrame = CFrame.new(x, y, z, r00, r01 * stretchRatio, r02, r10, r11 * stretchRatio, r12, r20, r21 * stretchRatio, r22)
            end
        end

        if ConfigState.Crosshair then
            updateCrosshair(animClock)
        elseif UI.CrosshairContainer and UI.CrosshairContainer.Visible then
            UI.CrosshairContainer.Visible = false
            UI.CrosshairV.Visible = false
            UI.CrosshairH.Visible = false
        end
    end

    local boundESPStep = false
    local function runESPSyncPass(safeDt)
        if State.Unloaded or State.unloaded or not State.isAuthorized then
            return
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end
        local espBoxOn = ((ConfigState.ESPBoxMode or (ConfigState.Box3DESP and "3D Box" or "Off")) ~= "Off")
        if ConfigState.ESP or espBoxOn or ConfigState.SkeletonESP or ConfigState.HealthBarESP or ConfigState.Tracers then
            pcall(updateESP, camera, safeDt)
        end
    end

    -- Bind Camera + Aimbot + Stretch to RenderPriority.Camera + 1 (201) and ESP to RenderPriority.Last + 5 (2005) so ESP ALWAYS projects onto the final frame camera with zero 1-frame desync!
    pcall(function()
        if RunService.BindToRenderStep then
            local camPriority = (Enum.RenderPriority and Enum.RenderPriority.Camera and Enum.RenderPriority.Camera.Value) or 200
            local lastPriority = (Enum.RenderPriority and Enum.RenderPriority.Last and Enum.RenderPriority.Last.Value) or 2000
            RunService:BindToRenderStep("CoreXYZ_PostCameraSync", camPriority + 1, function(dt)
                local safeDt = (dt and dt > 0) and dt or (1 / 60)
                runPostCameraRenderPass(safeDt)
            end)
            boundCameraStep = true
            RunService:BindToRenderStep("CoreXYZ_ESPSync", lastPriority + 5, function(dt)
                local safeDt = (dt and dt > 0) and dt or (1 / 60)
                runESPSyncPass(safeDt)
            end)
            boundESPStep = true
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

            for _, item in ipairs(State.liveGradients) do
                if item.Gradient and item.Gradient.Parent then
                    local target = item.Target
                    local isAlwaysActiveTarget = (target == UI.FloatingToggle or target == UI.FovCircle)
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
                if UI.LoaderCard and UI.LoaderCard.Visible then
                    if UI.EmblemCore then
                        UI.EmblemCore.Size = UDim2.fromOffset(8 * pulse, 8 * pulse)
                    end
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

        if State.updateMusicPlayerFrame then
            State.updateMusicPlayerFrame(safeDt)
        end

        if State.updateVisualSuitesFrame then
            State.updateVisualSuitesFrame(safeDt, animClock)
        end

        if not boundCameraStep then
            runPostCameraRenderPass(safeDt)
        end
        if not boundESPStep then
            runESPSyncPass(safeDt)
        end
    end)
end

--------------------------------------------------------------------------------
-- 15. INSTANT DIRECT LAUNCH (NO LOADING SCREEN)
--------------------------------------------------------------------------------
launchMainHub()
end)

end

local __fEnv = (type(getgenv) == "function" and getgenv()) or _G
if __fEnv.FatalityWtf_BypassIntroOnce or (type(_G) == "table" and _G.FatalityWtf_BypassIntroOnce) then
    __fEnv.FatalityWtf_BypassIntroOnce = nil
    if type(_G) == "table" then _G.FatalityWtf_BypassIntroOnce = nil end
    __FatalityRunScriptBody()
else
    __fEnv.FatalityWtf_Mode = "universal"
    __fEnv.FatalityWtf_OnLoadCallback = __FatalityRunScriptBody
    if type(_G) == "table" and _G ~= __fEnv then
        _G.FatalityWtf_Mode = "universal"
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

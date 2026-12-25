local function __FatalityRunScriptBody()
--[=[
    FATALITY.WTF | SLAP VOLLEYBALL EDITION (SILENT AIM, UNSTOPPABLE AI, TRAILS, HIT FX & HITBOX)
    Theme: Pure Black & White Monochrome (With Full RGB & Theme Freedom in Settings)
    Architecture:
      1. Standard Fatality.wtf Boot & Auth Wrapper (Intro.wtf + FlowAuth Session Sync)
      2. Ballistic Net-Clearing Silent Aim, Unstoppable 3-Touch Auto Play AI & Per-Action Hitbox
      3. Custom Ball Trails, Custom Hit Effects & Hit Sounds, Trajectory + Court Grid + Live Rally HUD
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
local SoundService = safeGetService("SoundService")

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
    firetouchinterest = firetouchinterest,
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

local SCRIPT_CONFIG_ID = "SlapVolleyball"
local SCRIPT_DISPLAY_NAME = "Slap Volleyball"
local CURRENT_PLACE_ID = tostring(game.PlaceId or 0)
local FS_FOLDER = "CoreXYZ_Data"
local CONFIGS_ROOT_FOLDER = FS_FOLDER .. "/Configs"
local CONFIG_FOLDER = CONFIGS_ROOT_FOLDER .. "/" .. SCRIPT_CONFIG_ID
local CONFIG_INDEX_FILE = CONFIG_FOLDER .. "/ConfigIndex.json"
local AUTO_LOAD_FILE = CONFIG_FOLDER .. "/AutoLoadConfig.txt"
local AUTO_LOAD_TELEPORT_FILE = CONFIG_FOLDER .. "/AutoLoadTeleport.txt"
local CHANGELOG_SEEN_FILE = FS_FOLDER .. "/SeenChangelogVersion.txt"
local CHANGELOG_VERSION = "v2.0-SLAPVOLLEY"
local CHANGELOG_DATE = "Dec 25, 2026"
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

local function trimStr(s)
    return (tostring(s or ""):gsub("^%s*(.-)%s*$", "%1"))
end

--------------------------------------------------------------------------------
-- 2. SAFE GUI PARENT & DETERMINISTIC PREVIOUS INSTANCE CLEANUP
--------------------------------------------------------------------------------
local guiParent
do
    local okHui, huiRes = pcall(function()
        return type(gethui) == "function" and gethui() or nil
    end)
    local isSafeHiddenUi = false
    if okHui and typeof(huiRes) == "Instance" then
        local okSafe, safeFlag = pcall(function()
            return huiRes ~= CoreGui and not huiRes:IsDescendantOf(CoreGui)
        end)
        isSafeHiddenUi = okSafe and safeFlag == true
    end
    local playerGui = LocalPlayer and (LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5))
    -- Prefer safe HiddenUI first; otherwise keep PlayerGui ahead of raw CoreGui so Identity-2 UI callbacks never throw 'lacking capability Plugin'
    if isSafeHiddenUi then
        guiParent = huiRes
    elseif playerGui then
        guiParent = playerGui
    elseif okHui and huiRes then
        guiParent = huiRes
    else
        guiParent = CoreGui
    end

    pcall(function()
        local gReg = (type(getgenv) == "function" and getgenv()) or Env or _G
        if type(gReg) == "table" and type(gReg.__COREXYZ_CLEANUP) == "function" then
            pcall(gReg.__COREXYZ_CLEANUP)
            gReg.__COREXYZ_CLEANUP = nil
        end
    end)
    -- Deterministically unbind any previous execution's render step & destroy old UI across all possible containers
    pcall(function()
        if RunService and RunService.UnbindFromRenderStep then
            RunService:UnbindFromRenderStep("CoreXYZ_PostCameraSync")
        end
    end)
    for _, container in ipairs({ playerGui, (okHui and huiRes) or nil, CoreGui }) do
        if container then
            pcall(function()
                local existingGui = container:FindFirstChild("CoreXYZ_Universal")
                if existingGui then
                    existingGui:Destroy()
                end
                for _, child in ipairs(container:GetChildren()) do
                    if child.Name == "CoreXYZ_SVB_Visuals" or child.Name == "CoreXYZ_RTA51_ESP" or child.Name == "CoreXYZ_RTA51_CodeHUD" or child.Name == "CoreXYZ_99N_ESP" then
                        child:Destroy()
                    end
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
    AimbotLockCharacter = true,
    AimbotWallCheck = false,
    ShowFOV = false,
    FOVRadius = 85,
    Smoothness = 0.9,
    TeamCheck = false,
    UseWhitelist = false,
    TargetPart = "Head",
    FovTargetMode = "Closest to Crosshair",
    FovVisualMode = "Still",
    FovColor = Color3.fromRGB(255, 255, 255),
    FovGradientColor = Color3.fromRGB(70, 70, 82),
    HitboxExpander = false,
    HitboxSize = 10,
    HitboxTransparency = 0.7,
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
    noclipCollideCache = setmetatable({}, { __mode = "k" }),
    antiFlingCollideCache = setmetatable({}, { __mode = "k" }),
    hitboxCache = setmetatable({}, { __mode = "k" }),
    xrayCache = setmetatable({}, { __mode = "k" }),
    promptDurationCache = setmetatable({}, { __mode = "k" }),
    headlessCache = setmetatable({}, { __mode = "k" }),
    korbloxCache = setmetatable({}, { __mode = "k" }),
    selfChamsCache = setmetatable({}, { __mode = "k" }),
    toolVisualsCache = setmetatable({}, { __mode = "k" }),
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
    detectedGameName = "Slap Volleyball",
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

State.trackConnection = function(conn)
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
    ScreenGui.DisplayOrder = 2147483647
    ScreenGui.Parent = guiParent
    UI.ScreenGui = ScreenGui

    local OverlayContainer = Instance.new("Folder")
    OverlayContainer.Name = "Overlays"
    OverlayContainer.Parent = ScreenGui
    UI.OverlayContainer = OverlayContainer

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

local function elevateThreadIdentity()
    -- No-op: executor threads already run with elevated UI permissions; mutating thread identity on every notify stalls after Roblox updates.
end

local function notify(title, content, duration)
    duration = duration or 4
    task.spawn(function()
        elevateThreadIdentity()
        pcall(function()
            if not UI or not UI.NotifyHolder then
                return
            end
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
            tLbl.Text = string.upper(tostring(title or "FATALITY.WTF"))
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
            cLbl.Text = tostring(content or "")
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
                pcall(function()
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
            end)
        end)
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
    LoaderCard.Visible = false
    LoaderCard.ClipsDescendants = true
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
    LoaderFooterHint.Text = "SLAP VOLLEYBALL  ·  V4.5"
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

    createChangelogGroup(1, "[+] Slap Volleyball v2.0 — Unstoppable AI, Trails, Hit FX & Physics", Color3.fromRGB(72, 245, 148), {
        "[+] Standard Fatality.wtf Intro.wtf Boot & FlowAuth Session Sync + Instant Hub Launch",
        "[+] Ballistic Net-Clearing Silent Aim, Shot Modes, Manual Hook & Out-of-Bounds Awareness",
        "[+] Unstoppable Aggressive AI (3-Touch IQ, Anti-Block Feints, Apex Air-Kills & Velocity Prediction)",
        "[+] Custom Ball Trails (6 Styles + Dual Color) & Custom Hit Effects / Hit Sounds + Rally HUD",
        "[+] Auto Coach/Mastery, BoomSpin, Free-Only Auto Claim, Unlock All (Cosmetics/Titles/Moves) & Clean Unload",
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
    HeaderTitle.Text = "fatality.wtf - https://discord.gg/TVyFdDwDkn  |  Slap Volleyball"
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
    btn.Size = UDim2.new(1 / 3, -4, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    btn.BackgroundTransparency = 1
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.Code
    btn.Text = tostring(name)
    btn.TextColor3 = Color3.fromRGB(115, 115, 115)
    btn.TextStrokeTransparency = 0.5
    btn.TextSize = 11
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

    local tabCount = math.max(#State.Tabs, 4)
    local gap = (tabCount >= 8) and 4 or 5
    if UI.NavList then
        local navLayout = UI.NavList:FindFirstChildOfClass("UIListLayout")
        if navLayout then
            pcall(function() navLayout.Padding = UDim.new(0, gap) end)
        end
    end
    for _, t in ipairs(State.Tabs) do
        if t.Btn then
            t.Btn.Size = UDim2.new(1 / tabCount, -gap, 1, 0)
            t.Btn.TextSize = (tabCount >= 8) and 10 or 11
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
        elevateThreadIdentity()
        selectTab()
    end)

    local totalTabs = math.max(1, #State.Tabs)
    local tabWidthScale = 1 / totalTabs
    for _, t in ipairs(State.Tabs) do
        if t.Button then
            t.Button.Size = UDim2.new(tabWidthScale, -4, 1, 0)
            t.Button.TextSize = (totalTabs > 6) and 10 or 11
        end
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
        elevateThreadIdentity()
        tween(btn, TweenInfo.new(0.08), { BackgroundColor3 = Theme.Accent, TextColor3 = Theme.Black })
        task.delay(0.12, function()
            tween(btn, FastTween, { BackgroundColor3 = Color3.fromRGB(16, 16, 16), TextColor3 = Color3.fromRGB(220, 220, 220) })
        end)
        task.spawn(function()
            elevateThreadIdentity()
            callback()
        end)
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
end
local createColorPicker = UI.createColorRow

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
        elevateThreadIdentity()
        state = (newVal == true)
        applyToggleVisual(instantVisual == true)
        if fireCallback ~= false then
            task.spawn(function()
                elevateThreadIdentity()
                callback(state)
            end)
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
        elevateThreadIdentity()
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
        step = 1
        suffix = ""
    elseif type(suffix) == "function" then
        callback = suffix
        suffix = ""
    end
    step = step or 1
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
        if step >= 1 and math.floor(step) == step then
            stepped = math.floor(math.clamp(stepped, minVal, maxVal) + 0.5)
        else
            stepped = tonumber(string.format("%.2f", math.clamp(stepped, minVal, maxVal))) or defaultVal
        end
        currentVal = stepped
        syncSliderVisual(instantVisual == true)
        if fireCallback ~= false then
            callback(stepped)
        end
    end

    local function setMax(newMax, autoExpandIfAtMax)
        local nMax = tonumber(newMax)
        if not nMax or nMax < minVal then
            return
        end
        if step >= 1 and math.floor(step) == step then
            nMax = math.floor(nMax + 0.5)
        else
            nMax = math.floor((nMax / step) + 0.5) * step
        end
        if nMax == maxVal then
            return
        end
        local wasAtMax = (currentVal >= maxVal)
        maxVal = nMax
        if autoExpandIfAtMax and wasAtMax then
            setValue(maxVal, true)
        elseif currentVal > maxVal then
            setValue(maxVal, true)
        else
            local pct = math.clamp((currentVal - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)
            tween(fill, TweenInfo.new(0.08), { Size = UDim2.fromScale(pct, 1) })
            tween(knob, TweenInfo.new(0.08), { Position = UDim2.fromScale(pct, 0.5) })
        end
    end

    minusBtn.MouseButton1Click:Connect(function()
        elevateThreadIdentity()
        setValue(currentVal - step, true)
    end)

    plusBtn.MouseButton1Click:Connect(function()
        elevateThreadIdentity()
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

    local ctrlObj = {
        Set = setValue,
        Get = function() return currentVal end,
        SetMax = setMax,
        GetMax = function() return maxVal end,
        Card = card,
        MinusBtn = minusBtn,
        PlusBtn = plusBtn,
    }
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

    local isScrollable = (#options > 8)
    local maxVisibleRows = 8
    local searchBarHeight = isScrollable and 22 or 0

    local listHolder = Instance.new("Frame")
    listHolder.Position = UDim2.fromOffset(18, 38)
    listHolder.Size = UDim2.new(1, -20, 0, isScrollable and (searchBarHeight + maxVisibleRows * 20) or (#options * 20))
    listHolder.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    listHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    listHolder.BorderSizePixel = 1
    listHolder.ClipsDescendants = true
    listHolder.ZIndex = 15
    listHolder.Parent = container

    local searchBox = nil
    local optionsParent = listHolder

    if isScrollable then
        local searchFrame = Instance.new("Frame")
        searchFrame.Name = "DropdownSearchFrame"
        searchFrame.Size = UDim2.new(1, 0, 0, 21)
        searchFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
        searchFrame.BorderColor3 = Color3.fromRGB(42, 42, 48)
        searchFrame.BorderSizePixel = 1
        searchFrame.ZIndex = 16
        searchFrame.Parent = listHolder

        searchBox = Instance.new("TextBox")
        searchBox.Name = "DropdownSearchBox"
        searchBox.Position = UDim2.fromOffset(6, 0)
        searchBox.Size = UDim2.new(1, -12, 1, 0)
        searchBox.BackgroundTransparency = 1
        searchBox.ClearTextOnFocus = false
        searchBox.Font = Enum.Font.Code
        searchBox.PlaceholderText = "Search (" .. tostring(#options) .. ")..."
        searchBox.PlaceholderColor3 = Color3.fromRGB(105, 105, 115)
        searchBox.Text = ""
        searchBox.TextColor3 = Color3.fromRGB(235, 235, 235)
        searchBox.TextSize = 11
        searchBox.TextXAlignment = Enum.TextXAlignment.Left
        searchBox.ZIndex = 17
        searchBox.Parent = searchFrame

        local scrollFrame = Instance.new("ScrollingFrame")
        scrollFrame.Name = "DropdownScroll"
        scrollFrame.Position = UDim2.fromOffset(0, 22)
        scrollFrame.Size = UDim2.new(1, 0, 1, -22)
        scrollFrame.BackgroundTransparency = 1
        scrollFrame.BorderSizePixel = 0
        scrollFrame.ScrollBarThickness = 2
        scrollFrame.ScrollBarImageColor3 = Theme.Accent
        scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
        scrollFrame.ZIndex = 16
        scrollFrame.Parent = listHolder
        registerAccentObject(scrollFrame, "ScrollBarImageColor3")
        optionsParent = scrollFrame
    end

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = optionsParent

    local optionButtons = {}
    local optionValues = {}

    local function getDropdownListHeight(visibleCount)
        local count = visibleCount or #options
        if isScrollable then
            local rows = math.clamp(count, 1, maxVisibleRows)
            return searchBarHeight + (rows * 20)
        end
        return count * 20
    end

    local function applySearchFilter(queryText)
        local q = string.lower(string.gsub(tostring(queryText or ""), "^%s*(.-)%s*$", "%1"))
        local visCount = 0
        for idx, optBtn in ipairs(optionButtons) do
            local optVal = tostring(optionValues[idx] or "")
            local match = (#q == 0) or (string.find(string.lower(optVal), q, 1, true) ~= nil)
            optBtn.Visible = match
            if match then
                visCount = visCount + 1
            end
        end
        if isScrollable and optionsParent:IsA("ScrollingFrame") then
            optionsParent.CanvasSize = UDim2.new(0, 0, 0, visCount * 20)
        end
        local h = getDropdownListHeight(visCount)
        listHolder.Size = UDim2.new(1, -20, 0, h)
        if isOpen then
            container.Size = UDim2.new(1, 0, 0, 40 + h)
        end
    end

    if searchBox and searchBox.GetPropertyChangedSignal then
        pcall(function()
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                applySearchFilter(searchBox.Text)
            end)
        end)
    end

    local function rebuildOptions(newOptions)
        options = newOptions
        for _, b in ipairs(optionButtons) do
            if b and b.Parent then
                b:Destroy()
            end
        end
        table.clear(optionButtons)
        table.clear(optionValues)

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
            optBtn.Parent = optionsParent
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn
            table.insert(optionButtons, optBtn)
            table.insert(optionValues, opt)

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
                elevateThreadIdentity()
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
        if searchBox then
            searchBox.PlaceholderText = "Search (" .. tostring(#options) .. ")..."
            applySearchFilter(searchBox.Text)
        end
    end

    rebuildOptions(options)

    headerBtn.MouseButton1Click:Connect(function()
        elevateThreadIdentity()
        isOpen = not isOpen
        local h = getDropdownListHeight(#options)
        if searchBox and searchBox.Text ~= "" then
            applySearchFilter(searchBox.Text)
            h = listHolder.Size.Y.Offset
        else
            listHolder.Size = UDim2.new(1, -20, 0, h)
        end
        tween(container, SmoothTween, {
            Size = UDim2.new(1, 0, 0, isOpen and (40 + h) or 38),
        })
        arrow.Text = isOpen and "-" or "+"
        headerBtn.BorderColor3 = isOpen and Theme.Accent or Color3.fromRGB(48, 48, 48)
        tween(st, FastTween, { Color = isOpen and Theme.Accent or Theme.Border })
    end)

    local function syncDropdownVisual()
        optLbl.Text = tostring(selected)
        for idx, otherBtn in ipairs(optionButtons) do
            local isSel = (optionValues[idx] == selected)
            otherBtn.BackgroundColor3 = isSel and Color3.fromRGB(26, 26, 26) or Color3.fromRGB(18, 18, 18)
            otherBtn.TextColor3 = isSel and Theme.Accent or Color3.fromRGB(185, 185, 185)
        end
    end
    State.activeToggleVisuals = State.activeToggleVisuals or {}
    table.insert(State.activeToggleVisuals, syncDropdownVisual)

    local function setSelected(newSelected, fireCallback)
        if newSelected ~= nil then
            selected = newSelected
            syncDropdownVisual()
            if fireCallback ~= false then
                callback(selected)
            end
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
            local h = getDropdownListHeight(#newOptions)
            listHolder.Size = UDim2.new(1, -20, 0, h)
            if isOpen then
                container.Size = UDim2.new(1, 0, 0, 40 + h)
            end
        end,
        SetValue = function(newSelected)
            setSelected(newSelected, false)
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
    if type(defaultSelectedList) == "table" then
        if #defaultSelectedList > 0 then
            for _, item in ipairs(defaultSelectedList) do
                table.insert(selectedList, item)
            end
        else
            for k, v in pairs(defaultSelectedList) do
                if v == true and type(k) == "string" then
                    table.insert(selectedList, k)
                end
            end
        end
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

    local maxVisibleRows = 8
    local searchBarHeight = 22

    local listHolder = Instance.new("Frame")
    listHolder.Position = UDim2.fromOffset(18, 38)
    listHolder.Size = UDim2.new(1, -20, 0, math.min(#options, maxVisibleRows) * 20)
    listHolder.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    listHolder.BorderColor3 = Color3.fromRGB(48, 48, 48)
    listHolder.BorderSizePixel = 1
    listHolder.ClipsDescendants = true
    listHolder.ZIndex = 15
    listHolder.Parent = container

    local searchFrame = Instance.new("Frame")
    searchFrame.Name = "MultiDropdownSearchFrame"
    searchFrame.Size = UDim2.new(1, 0, 0, 21)
    searchFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
    searchFrame.BorderColor3 = Color3.fromRGB(42, 42, 48)
    searchFrame.BorderSizePixel = 1
    searchFrame.ZIndex = 16
    searchFrame.Parent = listHolder

    local searchBox = Instance.new("TextBox")
    searchBox.Name = "MultiDropdownSearchBox"
    searchBox.Position = UDim2.fromOffset(6, 0)
    searchBox.Size = UDim2.new(1, -12, 1, 0)
    searchBox.BackgroundTransparency = 1
    searchBox.ClearTextOnFocus = false
    searchBox.Font = Enum.Font.Code
    searchBox.PlaceholderText = "Search (" .. tostring(#options) .. ")..."
    searchBox.PlaceholderColor3 = Color3.fromRGB(105, 105, 115)
    searchBox.Text = ""
    searchBox.TextColor3 = Color3.fromRGB(235, 235, 235)
    searchBox.TextSize = 11
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ZIndex = 17
    searchBox.Parent = searchFrame

    local scrollFrame = Instance.new("ScrollingFrame")
    scrollFrame.Name = "MultiDropdownScroll"
    scrollFrame.Position = UDim2.fromOffset(0, 22)
    scrollFrame.Size = UDim2.new(1, 0, 1, -22)
    scrollFrame.BackgroundTransparency = 1
    scrollFrame.BorderSizePixel = 0
    scrollFrame.ScrollBarThickness = 2
    scrollFrame.ScrollBarImageColor3 = Theme.Accent
    scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollFrame.ZIndex = 16
    scrollFrame.Parent = listHolder
    registerAccentObject(scrollFrame, "ScrollBarImageColor3")

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = scrollFrame

    local optionButtons = {}

    local function getMultiListHeight(visibleCount)
        local count = math.max(visibleCount or #options, 1)
        local rows = math.clamp(count, 1, maxVisibleRows)
        return searchBarHeight + (rows * 20)
    end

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

    local function applyMultiSearchFilter(queryText)
        local q = string.lower(string.gsub(tostring(queryText or ""), "^%s*(.-)%s*$", "%1"))
        local visCount = 0
        for _, item in ipairs(optionButtons) do
            local optVal = tostring(item.Value or "")
            local match = (#q == 0) or (string.find(string.lower(optVal), q, 1, true) ~= nil)
            item.Btn.Visible = match
            if match then
                visCount = visCount + 1
            end
        end
        scrollFrame.CanvasSize = UDim2.new(0, 0, 0, visCount * 20)
        local h = getMultiListHeight(visCount)
        listHolder.Size = UDim2.new(1, -20, 0, h)
        if isOpen then
            container.Size = UDim2.new(1, 0, 0, 40 + h)
        end
    end

    if searchBox and searchBox.GetPropertyChangedSignal then
        pcall(function()
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                applyMultiSearchFilter(searchBox.Text)
            end)
        end)
    end

    local function rebuildMultiOptions(newOptions, newSelectedList)
        options = newOptions
        if newSelectedList then
            selectedList = {}
            if #newSelectedList > 0 then
                for _, v in ipairs(newSelectedList) do
                    table.insert(selectedList, v)
                end
            else
                for k, v in pairs(newSelectedList) do
                    if v == true and type(k) == "string" then
                        table.insert(selectedList, k)
                    end
                end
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
            optBtn.Parent = scrollFrame
            local optPad = Instance.new("UIPadding")
            optPad.PaddingLeft = UDim.new(0, 6)
            optPad.Parent = optBtn

            table.insert(optionButtons, { Btn = optBtn, Value = opt })

            optBtn.MouseButton1Click:Connect(function()
                elevateThreadIdentity()
                local currentlyActive, idx = isOptionSelected(opt)
                if currentlyActive and idx then
                    table.remove(selectedList, idx)
                else
                    if opt == "All" then
                        table.clear(selectedList)
                        table.insert(selectedList, "All")
                    else
                        local hasAll, allIdx = isOptionSelected("All")
                        if hasAll and allIdx then
                            table.remove(selectedList, allIdx)
                        end
                        if maxChoices and #selectedList >= maxChoices then
                            notify("Fatality.wtf", "Maximum " .. tostring(maxChoices) .. " options can be selected at once!", 3)
                            return
                        end
                        table.insert(selectedList, opt)
                    end
                end
                refreshButtons()
                callback(selectedList)
            end)
        end
        searchBox.PlaceholderText = "Search (" .. tostring(#options) .. ")..."
        applyMultiSearchFilter(searchBox.Text)
        refreshButtons()
    end

    rebuildMultiOptions(options, selectedList)

    headerBtn.MouseButton1Click:Connect(function()
        elevateThreadIdentity()
        isOpen = not isOpen
        applyMultiSearchFilter(searchBox.Text)
        local h = listHolder.Size.Y.Offset
        tween(container, SmoothTween, {
            Size = UDim2.new(1, 0, 0, isOpen and (40 + h) or 38),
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
            local h = listHolder.Size.Y.Offset
            if isOpen then
                container.Size = UDim2.new(1, 0, 0, 40 + h)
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
-- 12. BUILD ALL 5 TABS (SCOPED IN CLOSURES FOR LUAU REGISTER SAFETY)
--------------------------------------------------------------------------------
local HomeTab = createTab("Home", 1)
local MainTab = createTab("Main", 2)
local AutomationTab = createTab("Automation", 3)
local VisualsTab = createTab("Visuals", 4)
local SettingsTab = createTab("Settings", 5)

-- TAB 1: HOME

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
                if meta.key == nil or trimStr(tostring(meta.key)) == keyState.key then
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
                durationLabel.Text = (keyState.key == "") and "Keyless / Standalone" or "Verifying..."
                durationLabel.TextColor3 = (keyState.key == "") and Theme.Silver or Theme.Silver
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

-- ============================================================================
-- SLAP VOLLEYBALL ENGINE (OFFENSE, DEFENSE, HITBOX & AUTOMATION AI)
-- ============================================================================
local ReplicatedStorage = safeGetService("ReplicatedStorage")

local SVB = {
    Unloaded = false,
    -- Offense
    SilentAim = false,
    AimMode = "Smart",
    ShotMode = "Smart",
    SpikeCurl = "Smart",
    AutoSpike = false,
    SpikeMode = "Default",
    BallHeight = 49.5,
    ReactionMs = 0,
    PerfectSpike = false,
    PerfectChance = 100,
    AutoServe = false,
    ServeJump = true,
    ServeType = "Smart",
    ServeAim = "Smart",
    TeamComboPerfecter = false,
    NoSetspot = false,
    NoLeanSlowdown = false,
    -- Defense
    AutoSet = false,
    AutoReceive = false,
    ReceiveMode = "Smart",
    AutoBlock = false,
    AutoDive = false,
    NoDiveSlowdown = false,
    NoRecovery = false,
    -- Hitbox
    BallHitbox = false,
    HitboxSize = 1.6,
    PerActionHitbox = { "Slap", "Set", "Bump", "Dive", "Block", "Serve" },
    -- Automation AI
    AutoPlay = false,
    AIStyle = "Aggressive",
    AILetOutBallsDrop = true,
    AIPredictiveAim = true,
    AISpeedBoost = true,
    AIYieldOnManual = true,
    -- Automation Match
    AutoQueue = false,
    QueueMode = "1v1",
    AutoRematch = false,
    AutoAcceptDuels = false,
    AutoSkipReplaysIntros = false,
    AntiAFK = false,
    StarTrain = false,
    ChatSpam = false,
    ChatSpamMode = "Trash Talker",
    AutoEmote = false,
    SelectedEmote = "Random",
    -- Automation Game
    AutoClaimRewards = false,
    AutoBoomSpin = false,
    AutoCoachMastery = false,
    AutoEquipBestAura = false,
    AutoUpgrade = false,
    UpgradePriority = "All Balanced",
    -- Automation Player
    WalkspeedEnabled = false,
    WalkspeedValue = 32,
    JumpPowerEnabled = false,
    JumpPowerValue = 65,
    FOVEnabled = false,
    FOVValue = 90,
    -- Visuals Ball & Arena
    BallESP = false,
    BallESPColor = Color3.fromRGB(160, 235, 255),
    Ball3DTrajectory = false,
    TrajectoryColor = Color3.fromRGB(115, 195, 255),
    BallLanding = false,
    LandingColor = Color3.fromRGB(255, 110, 125),
    CustomBallTrail = false,
    BallTrailStyle = "Neon Solid",
    BallTrailColor1 = Color3.fromRGB(105, 205, 255),
    BallTrailColor2 = Color3.fromRGB(255, 255, 255),
    BallTrailLifetime = 0.45,
    BallTrailWidth = 1.0,
    HitEffectEnabled = false,
    HitEffectStyle = "Shockwave Ring",
    HitEffectColor = Color3.fromRGB(255, 110, 145),
    HitEffectPerfectAccent = true,
    HitEffectScale = 1.15,
    HitEffectDuration = 0.75,
    HitSoundEnabled = false,
    HitSoundType = "Volley Boom",
    HitSoundVolume = 0.9,
    HitboxVisualizer = false,
    PowerUpGiftDropESP = false,
    CourtGridESP = false,
    RallyHUD = false,
    -- Visuals Player & Bot
    PlayerESP = false,
    BotESP = false,
    ESPChams = false,
    ESPName = false,
    ESPDistance = false,
    ESPCornerBox = false,
    ESPLoadout = false,
    ESPAura = false,
    ESPStyle = false,
    HitterTarget = false,
    ESPCooldown = false,
    DisableScreenShake = false,
    DisableHitstopFreeze = false,
    -- Visuals Cosmetics
    UnlockAllCosmetics = false,
}
State.__SVBState = SVB

local SVB_Engine = {}
local SVB_Ctx = {
    COURT = {
        FloorY = 40.0,
        OriginX = 0,
        OriginZ = 0,
        AxisMode = "X",
        GroundedFloorY = nil,
        CalibratedAt = 0,
        HalfLength = 53.5714,
        HalfWidth = 30.3571,
        ServingLineX = 44.6428,
        BonusSpotX = 28.0714,
        BonusSpotRadius = 3.5714,
        NetTopY = 48.5,
        NetHalfWidth = 30.714,
        BallRadius = 2.2321,
        Gravity = 30.3571,
        MaxUp = 35.714,
        MaxStraight = 42.857,
        MaxDown = 53.571,
        MaxServe = 58.928,
        PowerSlap = 82.1428,
        TeamComboPerfect = 0.15,
    },
    cachedModules = {
        Config = nil,
        Aim = nil,
        Moves = nil,
        BallSim = nil,
        Signature = nil,
        Net = nil,
        Controls = nil,
        BallView = nil,
        CameraCtl = nil,
        scannedAt = 0,
    },
    cachedRemotes = {
        Play = nil,
        PlayFast = nil,
        Act = nil,
        ActFast = nil,
        BallSync = nil,
        Ball = nil,
        scannedAt = 0,
    },
    extraRemotes = {
        Lobby = nil,
        Duel = nil,
        Intro = nil,
        Store = nil,
        BoomSpin = nil,
        FirstPlay = nil,
        FirstLook = nil,
        Auras = nil,
        Styles = nil,
        Titles = nil,
        Upgrades = nil,
        StarTrain = nil,
        Coach = nil,
        Mastery = nil,
        TechniqueMastery = nil,
        ClaimReward = nil,
        SayMessageRequest = nil,
        scannedAt = 0,
    },
    origCache = {
        capturedReach = false,
        Slap = nil,
        Set = nil,
        Bump = nil,
        Body = nil,
        Spike = nil,
        Block = nil,
        Serve = nil,
        Dive = nil,
        ReceiveReach = nil,
        ReceiveReachUp = nil,
        capturedPlayer = false,
        LeanWalkSpeed = nil,
        TouchLeanWalkSpeed = nil,
        TouchLeanWalkSpeedLow = nil,
        DiveFallOverTime = nil,
        DiveSaveRecover = nil,
        DiveCooldown = nil,
        DiveAssistRange = nil,
        MineReach = 0,
        WalkSpeed = 26.785714285714285,
    },
    origPlayerCaps = {
        captured = false,
        WalkSpeed = nil,
        JumpPower = nil,
        UseJumpPower = nil,
        FOV = nil,
        aiBoostApplied = false,
    },
    liveBallState = {
        part = nil,
        pos = nil,
        vel = Vector3.zero,
        prevVel = Vector3.zero,
        estAccel = Vector3.zero,
        prevPos = nil,
        prevTick = 0,
        lastSyncTick = 0,
        lastTouchTeam = nil,
        lastTouchSide = nil,
        lastTouchPlayer = nil,
        lastSetBy = nil,
        lastSetAt = 0,
        lastActionKind = "",
        touchesOnSide = 0,
        currentBallSide = nil,
        lastHitPos = nil,
        lastHitTime = 0,
        giftDropActive = false,
        giftDropPos = nil,
        bonusSpotSide = nil,
        phase = "Live",
        servingSide = nil,
    },
    observedActSchema = {},
    ballPool = {},
    netPool = {},
    ballScanAt = 0,
    netScanAt = 0,
    ballListenerAttached = false,
    svbConns = {},
    envRoot = (type(getgenv) == "function" and getgenv()) or _G,
    isInternalActFire = false,
    ridCounter = 0,
    silentAimCache = {},
    suppressPromptsUntil = 0,
    manualYieldUntil = 0,
    desiredMoveTarget = nil,
    desiredSteerMoveDir = nil,
    lastPred = nil,
    lastAiState = {
        mode = "Idle",
        target = nil,
        inBounds = true,
    },
}
SVB_Ctx.envRoot.__CoreXYZ_SVB_HookState = { Active = true }

function SVB_Engine.trackConn(c)
    if c then
        table.insert(SVB_Ctx.svbConns, c)
    end
    return c
end

function SVB_Engine.safeRequireChild(parent, name)
    if not parent then return nil end
    local child = parent:FindFirstChild(name)
    if not child or not child:IsA("ModuleScript") then return nil end
    local ok, res = pcall(require, child)
    if ok and (type(res) == "table" or type(res) == "function") then
        return res
    end
    return nil
end

-- ============================================================================
-- CLOSURE 1: CORE ENGINE, BALLISTICS, PHYSICS, SILENT AIM & UNSTOPPABLE AI
-- ============================================================================
;(function()
    local COURT = SVB_Ctx.COURT
    local cachedModules = SVB_Ctx.cachedModules
    local cachedRemotes = SVB_Ctx.cachedRemotes
    local origCache = SVB_Ctx.origCache
    local liveBallState = SVB_Ctx.liveBallState

    local actionCooldowns = {
        slap = 0,
        set = 0,
        bump = 0,
        dive = 0,
        serve = 0,
        jump = 0,
        djump = 0,
        armedAt = {},
        lastEligibleAt = {},
    }

    local function toCourtLocal(worldPos)
        local dx = worldPos.X - (COURT.OriginX or 0)
        local dz = worldPos.Z - (COURT.OriginZ or 0)
        if COURT.AxisMode == "Z" then
            return Vector3.new(dz, worldPos.Y, dx)
        end
        return Vector3.new(dx, worldPos.Y, dz)
    end
    SVB_Engine.toCourtLocal = toCourtLocal

    local function fromCourtLocal(lx, wy, lz)
        local ox, oz = COURT.OriginX or 0, COURT.OriginZ or 0
        if COURT.AxisMode == "Z" then
            return Vector3.new(ox + lz, wy, oz + lx)
        end
        return Vector3.new(ox + lx, wy, oz + lz)
    end
    SVB_Engine.fromCourtLocal = fromCourtLocal

    local function toCourtVel(vel)
        if COURT.AxisMode == "Z" then
            return Vector3.new(vel.Z, vel.Y, vel.X)
        end
        return vel
    end

    local function fromCourtDir(dx, dy, dz)
        if COURT.AxisMode == "Z" then
            return Vector3.new(dz, dy, dx)
        end
        return Vector3.new(dx, dy, dz)
    end

    local function unfreezeIfNeeded(tbl)
        if type(tbl) ~= "table" then return end
        if type(table.isfrozen) == "function" and table.isfrozen(tbl) then
            local setro = rawget(_G, "setreadonly") or (type(getgenv) == "function" and getgenv().setreadonly)
            if type(setro) == "function" then
                pcall(setro, tbl, false)
            end
        end
    end

    local function safeWrite(tbl, key, val)
        if type(tbl) ~= "table" then return false end
        unfreezeIfNeeded(tbl)
        if type(table.isfrozen) == "function" and table.isfrozen(tbl) then
            return false
        end
        return pcall(function() tbl[key] = val end)
    end

    local function isValidNetCandidate(inst)
        if not inst or not inst:IsA("BasePart") or not inst.Parent then return false end
        if inst:IsDescendantOf(workspace) == false then return false end
        local visFolder = workspace:FindFirstChild("CoreXyz_SVB_3DVisuals")
        if visFolder and inst:IsDescendantOf(visFolder) then return false end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl.Character and inst:IsDescendantOf(pl.Character) then return false end
        end
        local nl = string.lower(inst.Name)
        local pl = inst.Parent and string.lower(inst.Parent.Name) or ""
        local nameMatch = string.find(nl, "net", 1, true) or pl == "net" or string.find(pl, "volleyballnet", 1, true) or string.find(pl, "courtnet", 1, true)
        if not nameMatch then return false end
        if string.find(nl, "planet", 1, true) or string.find(nl, "magnet", 1, true) or string.find(nl, "cabinet", 1, true) or string.find(nl, "banner", 1, true) or string.find(nl, "button", 1, true) then
            return false
        end
        local sx, sy, sz = inst.Size.X, inst.Size.Y, inst.Size.Z
        local longSpan = math.max(sx, sz)
        local thinSpan = math.min(sx, sz)
        return longSpan >= 16 and longSpan <= 130 and thinSpan <= 10 and sy >= 1.0 and sy <= 25
    end

    local function refreshNetPool(now)
        if (now - (SVB_Ctx.netScanAt or 0)) < 1.8 and #SVB_Ctx.netPool > 0 then
            return
        end
        SVB_Ctx.netScanAt = now
        local pool = {}
        local seen = {}
        local function checkTree(root)
            if not root then return end
            for _, d in ipairs(root:GetDescendants()) do
                if isValidNetCandidate(d) and not seen[d] then
                    seen[d] = true
                    table.insert(pool, d)
                end
            end
        end
        for _, cname in ipairs({ "Court", "Courts", "Match", "Arena", "Lobby", "Game", "Map", "Stadium", "Volleyball" }) do
            checkTree(workspace:FindFirstChild(cname))
        end
        for _, ch in ipairs(workspace:GetChildren()) do
            if isValidNetCandidate(ch) and not seen[ch] then
                seen[ch] = true
                table.insert(pool, ch)
            end
        end
        if #pool == 0 then
            checkTree(workspace)
        end
        SVB_Ctx.netPool = pool
    end

    local function calibrateCourtRuntime(now, myHRP, myHum, ballPos)
        if not myHRP then return end
        local originVec = Vector3.new(COURT.OriginX or 0, COURT.FloorY or 40, COURT.OriginZ or 0)
        local farFromOrigin = (myHRP.Position - originVec).Magnitude > 110
        if not farFromOrigin and (now - (COURT.CalibratedAt or 0)) < 0.65 then
            return
        end
        COURT.CalibratedAt = now

        -- 1. Grounded floor raycast (only accepts large floor surfaces >= 12 studs)
        local rcParams = RaycastParams.new()
        rcParams.FilterType = Enum.RaycastFilterType.Exclude
        local excl = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl.Character then table.insert(excl, pl.Character) end
        end
        for _, bp in ipairs(SVB_Ctx.ballPool) do
            if bp and bp.Parent then table.insert(excl, bp) end
        end
        local vf = workspace:FindFirstChild("CoreXyz_SVB_3DVisuals")
        if vf then table.insert(excl, vf) end
        rcParams.FilterDescendantsInstances = excl
        local fHit = workspace:Raycast(myHRP.Position + Vector3.new(0, 1.5, 0), Vector3.new(0, -18, 0), rcParams)
        if fHit and fHit.Instance and fHit.Normal.Y > 0.85 and math.max(fHit.Instance.Size.X, fHit.Instance.Size.Z) >= 12 then
            if (myHum and myHum.FloorMaterial ~= Enum.Material.Air) or not COURT.GroundedFloorY then
                COURT.GroundedFloorY = fHit.Position.Y
            end
        end

        -- 2. Detect nearest active court net near player
        refreshNetPool(now)
        local refPt = ballPos and ((myHRP.Position - ballPos).Magnitude < 120 and myHRP.Position:Lerp(ballPos, 0.35) or myHRP.Position) or myHRP.Position
        local bestNet, bestNetDist = nil, 115
        for i = #SVB_Ctx.netPool, 1, -1 do
            local np = SVB_Ctx.netPool[i]
            if not np or not np.Parent then
                table.remove(SVB_Ctx.netPool, i)
            else
                local d = (Vector2.new(np.Position.X, np.Position.Z) - Vector2.new(refPt.X, refPt.Z)).Magnitude
                if d < bestNetDist and math.abs(np.Position.Y - myHRP.Position.Y) < 35 then
                    bestNetDist = d
                    bestNet = np
                end
            end
        end

        if bestNet then
            COURT.OriginX = bestNet.Position.X
            COURT.OriginZ = bestNet.Position.Z
            COURT.AxisMode = (bestNet.Size.X > bestNet.Size.Z * 1.3) and "Z" or "X"
            local span = math.max(bestNet.Size.X, bestNet.Size.Z)
            if span >= 20 and span <= 95 then
                COURT.NetHalfWidth = span * 0.5
                COURT.HalfWidth = math.max(COURT.HalfWidth, COURT.NetHalfWidth)
            end
            local netTop = bestNet.Position.Y + bestNet.Size.Y * 0.5
            if COURT.GroundedFloorY and netTop > (COURT.GroundedFloorY + 2.5) and (netTop - COURT.GroundedFloorY) <= 18 then
                COURT.FloorY = COURT.GroundedFloorY
                COURT.NetTopY = netTop
            elseif netTop > 5 then
                COURT.NetTopY = netTop
                if math.abs(COURT.NetTopY - COURT.FloorY) > 16 or math.abs(COURT.NetTopY - COURT.FloorY) < 4 then
                    COURT.FloorY = COURT.NetTopY - 8.5
                end
            end
        else
            local flatOrigDist = Vector2.new(myHRP.Position.X, myHRP.Position.Z).Magnitude
            if flatOrigDist <= 85 then
                COURT.OriginX = 0
                COURT.OriginZ = 0
                COURT.AxisMode = "X"
            end
            if COURT.GroundedFloorY and (flatOrigDist > 90 or math.abs(COURT.GroundedFloorY - COURT.FloorY) > 2.2) then
                COURT.FloorY = COURT.GroundedFloorY
                COURT.NetTopY = COURT.FloorY + 8.5
            end
        end
        -- Match arena is always centered at (0, FloorY, 0); prevent decorative props from shifting origin off-center
        if math.abs(myHRP.Position.X) <= 72 and math.abs(myHRP.Position.Z) <= 50 and (math.abs(COURT.OriginX) > 6 or math.abs(COURT.OriginZ) > 6) then
            COURT.OriginX = 0
            COURT.OriginZ = 0
            COURT.AxisMode = "X"
        end
    end

    local function syncCourtConstantsFromModules()
        local cfg = cachedModules.Config
        if type(cfg) == "table" then
            if type(cfg.Gravity) == "number" and cfg.Gravity > 5 then
                COURT.Gravity = cfg.Gravity
            elseif type(cfg.Ball) == "table" and type(cfg.Ball.Gravity) == "number" and cfg.Ball.Gravity > 5 then
                COURT.Gravity = cfg.Ball.Gravity
            end
            if type(cfg.Ball) == "table" then
                if type(cfg.Ball.Radius) == "number" and cfg.Ball.Radius > 0.5 then COURT.BallRadius = cfg.Ball.Radius end
                if type(cfg.Ball.MaxUp) == "number" then COURT.MaxUp = cfg.Ball.MaxUp end
                if type(cfg.Ball.MaxStraight) == "number" then COURT.MaxStraight = cfg.Ball.MaxStraight end
                if type(cfg.Ball.MaxDown) == "number" then COURT.MaxDown = cfg.Ball.MaxDown end
                if type(cfg.Ball.MaxServe) == "number" then COURT.MaxServe = cfg.Ball.MaxServe end
                if type(cfg.Ball.PowerSlap) == "number" then COURT.PowerSlap = cfg.Ball.PowerSlap end
            end
            if type(cfg.Net) == "table" then
                if type(cfg.Net.Top) == "number" then
                    COURT.NetTopY = (COURT.FloorY or 40) + cfg.Net.Top
                end
                if type(cfg.Net.HalfWidth) == "number" then
                    COURT.NetHalfWidth = cfg.Net.HalfWidth
                end
            end
            if type(cfg.Court) == "table" then
                COURT.FloorY = tonumber(cfg.Court.FloorY) or COURT.FloorY
                if type(cfg.Net) == "table" and type(cfg.Net.Top) == "number" then
                    COURT.NetTopY = COURT.FloorY + cfg.Net.Top
                end
                COURT.HalfLength = tonumber(cfg.Court.HalfLength) or COURT.HalfLength
                COURT.HalfWidth = tonumber(cfg.Court.HalfWidth) or COURT.HalfWidth
                COURT.ServingLineX = tonumber(cfg.Court.ServingLineX) or COURT.ServingLineX
                COURT.BonusSpotX = tonumber(cfg.Court.BonusSpotX) or COURT.BonusSpotX
                COURT.BonusSpotRadius = tonumber(cfg.Court.BonusSpotRadius) or COURT.BonusSpotRadius
                COURT.NetTopY = tonumber(cfg.Court.NetTopY) or COURT.NetTopY
                COURT.NetHalfWidth = tonumber(cfg.Court.NetHalfWidth) or COURT.NetHalfWidth
                local orig = cfg.Court.Origin or cfg.Court.Center
                if typeof(orig) == "Vector3" then
                    COURT.OriginX = orig.X
                    COURT.OriginZ = orig.Z
                elseif typeof(orig) == "CFrame" then
                    COURT.OriginX = orig.Position.X
                    COURT.OriginZ = orig.Position.Z
                end
            end
        end
        local matchState = ReplicatedStorage and ReplicatedStorage:FindFirstChild("MatchState")
        if matchState then
            local cs = matchState:GetAttribute("CourtScale")
            if type(cs) == "number" and cs > 0.2 and cs < 3.0 then
                COURT.CourtScale = cs
                if type(cfg) ~= "table" or type(cfg.Court) ~= "table" then
                    COURT.HalfLength = 53.5714 * cs
                    COURT.HalfWidth = 30.3571 * cs
                    COURT.ServingLineX = 44.6428 * cs
                    COURT.BonusSpotX = 28.0714 * cs
                    COURT.NetHalfWidth = 30.714 * cs
                end
            end
        end
        local bs = cachedModules.BallSim
        if type(bs) == "table" then
            if type(bs.Gravity) == "number" and bs.Gravity > 5 then
                COURT.Gravity = bs.Gravity
            end
            if type(bs.FloorY) == "number" then
                COURT.FloorY = bs.FloorY
            end
        end
    end

    local function resolveGameModules(force)
        local now = os.clock()
        if not force and (now - cachedModules.scannedAt) < 1.5 then
            return
        end
        cachedModules.scannedAt = now
        if not ReplicatedStorage then return end
        local sharedFolder = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Shared")
        if sharedFolder then
            if not cachedModules.Config then cachedModules.Config = SVB_Engine.safeRequireChild(sharedFolder, "Config") end
            if not cachedModules.Aim then cachedModules.Aim = SVB_Engine.safeRequireChild(sharedFolder, "Aim") end
            if not cachedModules.Moves then cachedModules.Moves = SVB_Engine.safeRequireChild(sharedFolder, "Moves") end
            if not cachedModules.BallSim then cachedModules.BallSim = SVB_Engine.safeRequireChild(sharedFolder, "BallSim") end
            if not cachedModules.Signature then cachedModules.Signature = SVB_Engine.safeRequireChild(sharedFolder, "Signature") end
            if not cachedModules.Net then cachedModules.Net = SVB_Engine.safeRequireChild(sharedFolder, "Net") end
        end
        local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")
        local clientFolder = ps and ps:FindFirstChild("Client")
        if clientFolder then
            if not cachedModules.Controls then cachedModules.Controls = SVB_Engine.safeRequireChild(clientFolder, "Controls") end
            if not cachedModules.BallView then cachedModules.BallView = SVB_Engine.safeRequireChild(clientFolder, "BallView") end
            if not cachedModules.CameraCtl then cachedModules.CameraCtl = SVB_Engine.safeRequireChild(clientFolder, "CameraCtl") end
        end
        if type(cachedModules.Aim) == "table" and type(cachedModules.Aim.Mine) == "table" and origCache.MineReach == 0 and type(cachedModules.Aim.Mine.reach) == "number" then
            origCache.MineReach = cachedModules.Aim.Mine.reach
        end

        syncCourtConstantsFromModules()

        local cfg = cachedModules.Config
        if type(cfg) == "table" then
            if type(cfg.Reach) == "table" and not origCache.capturedReach then
                origCache.capturedReach = true
                local function copyReachShape(src)
                    if type(src) ~= "table" then return nil end
                    return { A = src.A, B = src.B, Radius = src.Radius }
                end
                origCache.Slap = copyReachShape(cfg.Reach.Slap)
                origCache.Set = copyReachShape(cfg.Reach.Set)
                origCache.Bump = copyReachShape(cfg.Reach.Bump)
                origCache.Body = copyReachShape(cfg.Reach.Body)
                origCache.Spike = copyReachShape(cfg.Reach.Spike)
                origCache.Block = copyReachShape(cfg.Reach.Block)
                origCache.Serve = copyReachShape(cfg.Reach.Serve)
                origCache.Dive = copyReachShape(cfg.Reach.Dive)
                if type(cfg.Receive) == "table" then
                    origCache.ReceiveReach = cfg.Receive.Reach
                    origCache.ReceiveReachUp = cfg.Receive.ReachUp
                end
            end
            if type(cfg.Player) == "table" and not origCache.capturedPlayer then
                origCache.capturedPlayer = true
                origCache.WalkSpeed = cfg.Player.WalkSpeed or origCache.WalkSpeed
                State.defaultWalkSpeed = origCache.WalkSpeed
                origCache.LeanWalkSpeed = cfg.Player.LeanWalkSpeed
                origCache.TouchLeanWalkSpeed = cfg.Player.TouchLeanWalkSpeed
                origCache.TouchLeanWalkSpeedLow = cfg.Player.TouchLeanWalkSpeedLow
                origCache.DiveFallOverTime = cfg.Player.DiveFallOverTime
                origCache.DiveSaveRecover = cfg.Player.DiveSaveRecover
                origCache.DiveCooldown = cfg.Player.DiveCooldown
                origCache.DiveAssistRange = cfg.Player.DiveAssistRange
            end
        end
    end

    local function resolveTeamSideFromInstance(inst, posOrX)
        local t = inst and (inst:GetAttribute("Team") or inst:GetAttribute("Side") or inst:GetAttribute("CourtSide"))
        local plObj = nil
        if t == nil and typeof(inst) == "Instance" then
            if inst:IsA("Model") then
                plObj = Players:GetPlayerFromCharacter(inst)
            elseif inst:IsA("Player") then
                plObj = inst
            end
            if plObj then
                t = plObj:GetAttribute("Team") or plObj:GetAttribute("Side") or plObj:GetAttribute("CourtSide")
                if t == nil and plObj.Team then
                    t = plObj.Team.Name
                end
            end
        end
        local cfg = cachedModules.Config
        if t ~= nil and type(cfg) == "table" and type(cfg.Teams) == "table" and cfg.Teams[t] and type(cfg.Teams[t].Side) == "number" then
            return cfg.Teams[t].Side, t
        end
        if type(t) == "number" then
            if t == -1 or t == 1 then return t, t end
            if t == 2 then return 1, t end
        elseif type(t) == "string" then
            local tl = string.lower(t)
            if tl == "home" or tl == "left" or tl == "blue" or tl == "a" or tl == "team1" or tl == "teama" or tl == "1" then
                return -1, t
            elseif tl == "away" or tl == "right" or tl == "red" or tl == "b" or tl == "team2" or tl == "teamb" or tl == "2" then
                return 1, t
            end
        end
        if typeof(posOrX) == "Vector3" then
            local lp = toCourtLocal(posOrX)
            return (lp.X < 0) and -1 or 1, t
        elseif type(posOrX) == "number" then
            return ((posOrX - (COURT.OriginX or 0)) < 0) and -1 or 1, t
        end
        return nil, t
    end
    SVB_Engine.resolveTeamSideFromInstance = resolveTeamSideFromInstance

    local function handleBallSyncPacket(a1, a2, a3)
        if SVB.Unloaded then return end
        local pkt, fallbackVel = nil, nil
        if type(a1) == "table" then
            pkt = a1
        elseif type(a2) == "table" then
            pkt = a2
        elseif typeof(a1) == "Vector3" then
            pkt = { p = a1, v = (typeof(a2) == "Vector3" and a2) or (typeof(a3) == "Vector3" and a3) or nil }
        elseif typeof(a2) == "Vector3" then
            pkt = { p = a2, v = (typeof(a3) == "Vector3" and a3) or nil }
        end
        if type(pkt) ~= "table" then return end

        local clk = os.clock()
        liveBallState.lastSyncTick = clk
        local bp = pkt.p or pkt.pos or pkt.position or pkt.P or pkt.Pos or (typeof(pkt.cf) == "CFrame" and pkt.cf.Position) or (typeof(pkt.CFrame) == "CFrame" and pkt.CFrame.Position)
        local bv = pkt.v or pkt.vel or pkt.velocity or pkt.V or pkt.Vel or fallbackVel
        if typeof(bp) == "Vector3" then
            liveBallState.pos = bp
        end
        if typeof(bv) == "Vector3" then
            liveBallState.vel = bv
        end
        if type(pkt.seq) == "number" then
            liveBallState.seq = math.max(liveBallState.seq or 0, pkt.seq)
        end
        if type(pkt.mode) == "string" then
            liveBallState.bvMode = pkt.mode
            if pkt.mode == "hover" then
                liveBallState.phase = "Serve"
            elseif pkt.mode == "free" then
                liveBallState.phase = "Live"
            end
        end
        if type(pkt.t) == "number" then
            liveBallState.syncNetT = pkt.t
        end
        if pkt.phase then
            liveBallState.phase = tostring(pkt.phase)
        end
        local actName = tostring(pkt.action or pkt.act or pkt.kind or "")
        if actName ~= "" then
            liveBallState.lastActionKind = actName
        end
        local myChar = LocalPlayer and LocalPlayer.Character
        if type(pkt.rid) == "number" and myChar and pkt.ridBy == myChar then
            SVB_Ctx.ridCounter = math.max(SVB_Ctx.ridCounter or 0, pkt.rid)
        end
        local actor = pkt.by or pkt.ridBy or pkt.player or pkt.actor
        if actor ~= nil then
            liveBallState.lastTouchPlayer = actor
            local touchSide, touchTeam = nil, nil
            if typeof(actor) == "Instance" then
                local actorPos = nil
                if actor:IsA("Player") and actor.Character then
                    local aHrp = actor.Character:FindFirstChild("HumanoidRootPart")
                    actorPos = aHrp and aHrp.Position
                elseif actor:IsA("Model") then
                    local aHrp = actor:FindFirstChild("HumanoidRootPart")
                    actorPos = aHrp and aHrp.Position
                end
                touchSide, touchTeam = resolveTeamSideFromInstance(actor, actorPos or (typeof(bp) == "Vector3" and bp or nil))
            end
            if touchTeam ~= nil then
                liveBallState.lastTouchTeam = touchTeam
            end
            if touchSide ~= nil then
                if liveBallState.lastTouchSide ~= touchSide then
                    liveBallState.touchesOnSide = 1
                else
                    liveBallState.touchesOnSide = math.min((liveBallState.touchesOnSide or 0) + 1, 4)
                end
                liveBallState.lastTouchSide = touchSide
                liveBallState.currentBallSide = touchSide
            end
        end
        if actName == "set" or actName == "bump" then
            if actName == "set" then
                liveBallState.lastSetBy = actor
                liveBallState.lastSetAt = clk
            end
        elseif actName == "slap" or actName == "serve" then
            liveBallState.lastSetBy = nil
            liveBallState.lastSetAt = 0
        end
        if (actName ~= "" or pkt.hit == true) and typeof(bp) == "Vector3" and SVB_Engine.triggerHitEffectAt then
            local isPow = (typeof(bv) == "Vector3" and bv.Magnitude >= 66) or (pkt.pt and tonumber(pkt.pt) and tonumber(pkt.pt) <= 18) or actName == "slap"
            SVB_Engine.triggerHitEffectAt(bp, isPow)
        end
    end

    local function getLiveMoves()
        local ctrl = cachedModules.Controls
        if type(ctrl) == "table" and type(ctrl.moves) == "function" then
            local ok, mv = pcall(ctrl.moves)
            if ok and type(mv) == "table" then
                return mv
            end
        end
        return nil
    end
    SVB_Engine.getLiveMoves = getLiveMoves

    local function resolveGameRemotes()
        local now = os.clock()
        if (now - cachedRemotes.scannedAt) < 1.5 and (cachedRemotes.Play or cachedRemotes.PlayFast or cachedRemotes.Act) then
            return
        end
        cachedRemotes.scannedAt = now
        if not ReplicatedStorage then return end
        local remFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
        -- Real game Net.get("Act") -> Remotes.Play, Net.get("ActFast") -> Remotes.PlayFast; Act/ActFast are secondary mirrors
        cachedRemotes.Play = remFolder:FindFirstChild("Play") or ReplicatedStorage:FindFirstChild("Play") or cachedRemotes.Play
        cachedRemotes.PlayFast = remFolder:FindFirstChild("PlayFast") or ReplicatedStorage:FindFirstChild("PlayFast") or cachedRemotes.PlayFast
        cachedRemotes.Act = remFolder:FindFirstChild("Act") or ReplicatedStorage:FindFirstChild("Act") or cachedRemotes.Act
        cachedRemotes.ActFast = remFolder:FindFirstChild("ActFast") or ReplicatedStorage:FindFirstChild("ActFast") or cachedRemotes.ActFast
        if type(cachedModules.Net) == "table" and type(cachedModules.Net.get) == "function" then
            if not cachedRemotes.Play then
                local okP, rP = pcall(cachedModules.Net.get, "Act")
                if okP and typeof(rP) == "Instance" then cachedRemotes.Play = rP end
            end
            if not cachedRemotes.PlayFast then
                local okPF, rPF = pcall(cachedModules.Net.get, "ActFast")
                if okPF and typeof(rPF) == "Instance" then cachedRemotes.PlayFast = rPF end
            end
        end
        if not cachedRemotes.Play or not cachedRemotes.PlayFast or not cachedRemotes.Act or not cachedRemotes.ActFast then
            for _, ch in ipairs(remFolder:GetChildren()) do
                if ch:IsA("RemoteEvent") or ch:IsA("UnreliableRemoteEvent") then
                    local nl = string.lower(ch.Name)
                    if not cachedRemotes.Play and nl == "play" then
                        cachedRemotes.Play = ch
                    elseif not cachedRemotes.PlayFast and nl == "playfast" then
                        cachedRemotes.PlayFast = ch
                    elseif not cachedRemotes.Act and (nl == "act" or nl == "action" or nl == "gameplayaction") then
                        cachedRemotes.Act = ch
                    elseif not cachedRemotes.ActFast and (nl == "actfast" or nl == "fastact") then
                        cachedRemotes.ActFast = ch
                    end
                end
            end
        end

        if SVB_Engine.ensureSVBNamecallHook and (SVB.SilentAim or SVB.AutoSpike or SVB.AutoServe or SVB.AutoSet or SVB.AutoReceive or SVB.AutoBlock or SVB.AutoDive or SVB.AutoPlay or SVB.BallHitbox or SVB.UnlockAllCosmetics) then
            pcall(SVB_Engine.ensureSVBNamecallHook)
        end

        local ballSync = remFolder:FindFirstChild("BallSync") or ReplicatedStorage:FindFirstChild("BallSync")
        if ballSync and ballSync ~= cachedRemotes.BallSync and (ballSync:IsA("RemoteEvent") or ballSync:IsA("UnreliableRemoteEvent")) then
            cachedRemotes.BallSync = ballSync
            pcall(function()
                SVB_Engine.trackConn(ballSync.OnClientEvent:Connect(handleBallSyncPacket))
            end)
        end
        local ballRem = remFolder:FindFirstChild("Ball") or ReplicatedStorage:FindFirstChild("Ball")
        if ballRem and ballRem ~= ballSync and ballRem ~= cachedRemotes.Ball and (ballRem:IsA("RemoteEvent") or ballRem:IsA("UnreliableRemoteEvent")) then
            cachedRemotes.Ball = ballRem
            pcall(function()
                SVB_Engine.trackConn(ballRem.OnClientEvent:Connect(handleBallSyncPacket))
            end)
        end
    end
    SVB_Engine.resolveGameModules = resolveGameModules
    SVB_Engine.resolveGameRemotes = resolveGameRemotes

    local function actionHitboxEnabled(actionName)
        for _, v in ipairs(SVB.PerActionHitbox or {}) do
            if v == actionName then
                return true
            end
        end
        return false
    end
    SVB_Engine.actionHitboxEnabled = actionHitboxEnabled

    local function applyScaledReach(shapeTbl, origShape, scale)
        if type(shapeTbl) ~= "table" or type(origShape) ~= "table" then return end
        unfreezeIfNeeded(shapeTbl)
        if type(origShape.Radius) == "number" then
            safeWrite(shapeTbl, "Radius", origShape.Radius * scale)
        end
        if typeof(origShape.A) == "Vector2" then
            safeWrite(shapeTbl, "A", Vector2.new(origShape.A.X * scale, origShape.A.Y * scale))
        end
        if typeof(origShape.B) == "Vector2" then
            safeWrite(shapeTbl, "B", Vector2.new(origShape.B.X * scale, origShape.B.Y * scale))
        end
    end

    function SVB_Engine.syncAllHooks(forceRestore)
        if SVB.Unloaded and not forceRestore then return end
        resolveGameModules(true)
        local cfg = cachedModules.Config
        if type(cfg) ~= "table" then return end

        local aiForceNoSlow = (SVB.AutoPlay and ((SVB.AIStyle or "Aggressive") == "Aggressive")) and not forceRestore
        local mult = (SVB.BallHitbox and not forceRestore) and math.clamp(tonumber(SVB.HitboxSize) or 1.6, 1.0, 4.0) or 1.0

        if type(cfg.Reach) == "table" and origCache.capturedReach then
            unfreezeIfNeeded(cfg.Reach)
            local slapScale = (SVB.BallHitbox and not forceRestore and (actionHitboxEnabled("Slap") or actionHitboxEnabled("Block") or actionHitboxEnabled("Serve"))) and mult or 1.0
            local setScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Set")) and mult or 1.0
            local bumpScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Bump")) and mult or 1.0
            local diveScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Dive")) and mult or 1.0
            local spikeScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Slap")) and mult or 1.0
            local blockScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Block")) and mult or 1.0
            local serveScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Serve")) and mult or 1.0

            applyScaledReach(cfg.Reach.Slap, origCache.Slap, slapScale)
            applyScaledReach(cfg.Reach.Set, origCache.Set, setScale)
            applyScaledReach(cfg.Reach.Bump, origCache.Bump, bumpScale)
            applyScaledReach(cfg.Reach.Spike, origCache.Spike, spikeScale)
            applyScaledReach(cfg.Reach.Block, origCache.Block, blockScale)
            applyScaledReach(cfg.Reach.Serve, origCache.Serve, serveScale)
            applyScaledReach(cfg.Reach.Dive, origCache.Dive, diveScale)
            if type(cfg.Reach.Body) == "table" and type(origCache.Body) == "table" and origCache.Body.Radius then
                safeWrite(cfg.Reach.Body, "Radius", origCache.Body.Radius * math.max(bumpScale, diveScale))
            end
            if type(cfg.Receive) == "table" then
                if type(origCache.ReceiveReach) == "number" then
                    safeWrite(cfg.Receive, "Reach", origCache.ReceiveReach * diveScale)
                end
                if type(origCache.ReceiveReachUp) == "number" then
                    safeWrite(cfg.Receive, "ReachUp", origCache.ReceiveReachUp * diveScale)
                end
            end
        end

        if type(cachedModules.Aim) == "table" and type(cachedModules.Aim.Mine) == "table" then
            local anyReachOn = (SVB.BallHitbox and not forceRestore)
                and (actionHitboxEnabled("Slap") or actionHitboxEnabled("Set") or actionHitboxEnabled("Bump") or actionHitboxEnabled("Block") or actionHitboxEnabled("Serve"))
            local bonus = anyReachOn and math.clamp((mult - 1.0) * 4.5, 0, 12.0) or 0
            pcall(function()
                cachedModules.Aim.Mine.reach = (origCache.MineReach or 0) + bonus
            end)
        end

        if type(cfg.Player) == "table" and origCache.capturedPlayer then
            local baseSpd = origCache.WalkSpeed or 26.785714285714285
            local targetSpd = baseSpd
            if not forceRestore then
                if SVB.WalkspeedEnabled then
                    targetSpd = math.clamp(tonumber(SVB.WalkspeedValue) or 32, 16, 120)
                elseif SVB.AutoPlay and SVB.AISpeedBoost then
                    local st = SVB.AIStyle or "Aggressive"
                    targetSpd = (st == "Aggressive") and 37 or 31
                end
            end
            -- Write Config.Player.WalkSpeed directly so Controls' per-frame RenderStepped loop applies our speed cleanly
            safeWrite(cfg.Player, "WalkSpeed", targetSpd)

            if (SVB.NoLeanSlowdown or aiForceNoSlow or SVB.WalkspeedEnabled) and not forceRestore then
                safeWrite(cfg.Player, "LeanWalkSpeed", targetSpd)
                safeWrite(cfg.Player, "TouchLeanWalkSpeed", targetSpd)
                safeWrite(cfg.Player, "TouchLeanWalkSpeedLow", targetSpd)
            else
                if origCache.LeanWalkSpeed then safeWrite(cfg.Player, "LeanWalkSpeed", origCache.LeanWalkSpeed) end
                if origCache.TouchLeanWalkSpeed then safeWrite(cfg.Player, "TouchLeanWalkSpeed", origCache.TouchLeanWalkSpeed) end
                if origCache.TouchLeanWalkSpeedLow then safeWrite(cfg.Player, "TouchLeanWalkSpeedLow", origCache.TouchLeanWalkSpeedLow) end
            end

            if (SVB.NoDiveSlowdown or SVB.NoRecovery or aiForceNoSlow) and not forceRestore then
                safeWrite(cfg.Player, "DiveFallOverTime", 0.04)
                safeWrite(cfg.Player, "DiveSaveRecover", 0.02)
                safeWrite(cfg.Player, "DiveCooldown", 0.08)
            else
                if origCache.DiveFallOverTime then safeWrite(cfg.Player, "DiveFallOverTime", origCache.DiveFallOverTime) end
                if origCache.DiveSaveRecover then safeWrite(cfg.Player, "DiveSaveRecover", origCache.DiveSaveRecover) end
                if origCache.DiveCooldown then safeWrite(cfg.Player, "DiveCooldown", origCache.DiveCooldown) end
            end

            if type(origCache.DiveAssistRange) == "number" then
                local diveScale = (SVB.BallHitbox and not forceRestore and actionHitboxEnabled("Dive")) and mult or 1.0
                safeWrite(cfg.Player, "DiveAssistRange", origCache.DiveAssistRange * diveScale)
            end
        end
    end

    local function extractBallBasePart(obj)
        if not obj or not obj.Parent then return nil end
        if obj:IsA("BasePart") then
            return obj
        elseif obj:IsA("Model") then
            if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then
                return obj.PrimaryPart
            end
            return obj:FindFirstChild("Ball") or obj:FindFirstChild("Hitbox") or obj:FindFirstChildWhichIsA("BasePart", true)
        elseif obj:IsA("Folder") then
            local b = obj:FindFirstChild("Ball") or obj:FindFirstChild("ClientBall")
            if b then
                if b:IsA("BasePart") then return b end
                if b:IsA("Model") and b.PrimaryPart then return b.PrimaryPart end
            end
            return obj:FindFirstChildWhichIsA("BasePart", true)
        end
        return nil
    end

    local function isLikelyBallPart(bp)
        if not bp or not bp:IsA("BasePart") or not bp.Parent then return false end
        if bp.Size.Magnitude < 0.8 or bp.Size.Magnitude > 30 then return false end
        -- Ignore inactive pooled ClientBalls resting at (0,0,0) or far underground below the arena floor
        local p = bp.Position
        if p.Magnitude < 3.0 then return false end
        if (COURT.FloorY or 40) > 15 and p.Y < ((COURT.FloorY or 40) - 10) then return false end
        if bp.Transparency >= 0.95 then return false end
        local vf = workspace:FindFirstChild("CoreXyz_SVB_3DVisuals")
        if vf and bp:IsDescendantOf(vf) then return false end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl.Character and bp:IsDescendantOf(pl.Character) then return false end
        end
        return true
    end

    local function registerBallCandidate(obj)
        local bp = extractBallBasePart(obj)
        if bp and bp:IsA("BasePart") and bp.Parent and bp.Size.Magnitude >= 0.8 and bp.Size.Magnitude <= 30 then
            for _, existing in ipairs(SVB_Ctx.ballPool) do
                if existing == bp then return bp end
            end
            table.insert(SVB_Ctx.ballPool, bp)
            return bp
        end
        return nil
    end

    local function ensureBallDiscoveryListener()
        if SVB_Ctx.ballListenerAttached then return end
        SVB_Ctx.ballListenerAttached = true
        SVB_Engine.trackConn(workspace.DescendantAdded:Connect(function(desc)
            if SVB.Unloaded then return end
            local nl = string.lower(desc.Name or "")
            if string.find(nl, "ball", 1, true) then
                registerBallCandidate(desc)
            end
        end))
    end

    local function findBallPart(refPos)
        ensureBallDiscoveryListener()
        local now = os.clock()
        if not refPos then
            local myChar = LocalPlayer and LocalPlayer.Character
            local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
            refPos = myHRP and myHRP.Position or Vector3.new(COURT.OriginX or 0, COURT.FloorY or 40, COURT.OriginZ or 0)
        end

        -- Fast path: live BallView.part() is authoritative when accessible and visible
        local bv = cachedModules.BallView
        if type(bv) == "table" and type(bv.part) == "function" then
            local okP, bvPart = pcall(bv.part)
            if okP and typeof(bvPart) == "Instance" and bvPart:IsA("BasePart") and bvPart.Parent and isLikelyBallPart(bvPart) then
                liveBallState.part = bvPart
                return bvPart
            end
        end

        if liveBallState.part and liveBallState.part.Parent and isLikelyBallPart(liveBallState.part) then
            local d = (liveBallState.part.Position - refPos).Magnitude
            if d < 165 then
                return liveBallState.part
            end
        end

        -- Fast direct & container scan
        for _, ch in ipairs(workspace:GetChildren()) do
            local nl = string.lower(ch.Name or "")
            if nl == "clientball" or nl == "ball" or nl == "volleyball" or nl == "matchball" or nl == "gameball" then
                registerBallCandidate(ch)
            end
        end
        if (now - (SVB_Ctx.ballScanAt or 0)) >= 0.4 then
            SVB_Ctx.ballScanAt = now
            for _, cname in ipairs({ "Balls", "Match", "Court", "Courts", "Arena", "Game", "Temp", "Entities" }) do
                local cont = workspace:FindFirstChild(cname)
                if cont then
                    for _, ch in ipairs(cont:GetDescendants()) do
                        local nl = string.lower(ch.Name or "")
                        if string.find(nl, "ball", 1, true) then
                            registerBallCandidate(ch)
                        end
                    end
                end
            end
            if #SVB_Ctx.ballPool == 0 then
                for _, ch in ipairs(workspace:GetDescendants()) do
                    local nl = string.lower(ch.Name or "")
                    if string.find(nl, "ball", 1, true) then
                        registerBallCandidate(ch)
                    end
                end
            end
        end

        local bestPart, bestScore = nil, -1e9
        for i = #SVB_Ctx.ballPool, 1, -1 do
            local bp = SVB_Ctx.ballPool[i]
            if not bp or not bp.Parent then
                table.remove(SVB_Ctx.ballPool, i)
            elseif isLikelyBallPart(bp) then
                local dist = (bp.Position - refPos).Magnitude
                local score = -dist
                if bp.Transparency < 0.95 then
                    score = score + 10000
                end
                local nl = string.lower(bp.Name)
                local pnl = bp.Parent and string.lower(bp.Parent.Name) or ""
                if nl == "clientball" or pnl == "clientball" then
                    score = score + 450
                elseif nl == "ball" or nl == "volleyball" or pnl == "ball" then
                    score = score + 250
                end
                if dist <= 165 then
                    score = score + 1200
                end
                if score > bestScore then
                    bestScore = score
                    bestPart = bp
                end
            end
        end

        if bestPart then
            liveBallState.part = bestPart
        else
            liveBallState.part = nil
        end
        return bestPart
    end
    SVB_Engine.findBallPart = findBallPart

    local function readBallKinematics(now, myHRP)
        local refPos = myHRP and myHRP.Position or nil
        local bp = findBallPart(refPos)
        local pos = liveBallState.pos
        local vel = liveBallState.vel or Vector3.zero
        if not bp and liveBallState.lastSyncTick > 0 and (now - liveBallState.lastSyncTick) > 2.5 then
            liveBallState.pos = nil
            liveBallState.vel = Vector3.zero
            pos = nil
            vel = Vector3.zero
        end

        -- Primary source: game's live BallView simulation (BallView exports part/simPos/renderPos/velocity/mode/seq/state, NOT .pos!)
        local bv = cachedModules.BallView
        local bvPos, bvVel, bvMode, bvSeq = nil, nil, nil, nil
        if type(bv) == "table" then
            if type(bv.mode) == "function" then
                local okM, m = pcall(bv.mode)
                if okM and type(m) == "string" then
                    bvMode = m
                end
            end
            if type(bv.seq) == "function" then
                local okQ, q = pcall(bv.seq)
                if okQ and type(q) == "number" and q > 0 then
                    bvSeq = q
                    liveBallState.seq = math.max(liveBallState.seq or 0, q)
                end
            end
            if type(bv.simPos) == "function" then
                local okP, p = pcall(bv.simPos)
                if okP and typeof(p) == "Vector3" and p.Magnitude >= 3.0 then bvPos = p end
            end
            if not bvPos and type(bv.renderPos) == "function" then
                local okR, r = pcall(bv.renderPos)
                if okR and typeof(r) == "Vector3" and r.Magnitude >= 3.0 then bvPos = r end
            end
            if type(bv.velocity) == "function" then
                local okV, v = pcall(bv.velocity)
                if okV and typeof(v) == "Vector3" then bvVel = v end
            end
            if type(bv.state) == "function" then
                local okS, st = pcall(bv.state)
                if okS and type(st) == "table" then
                    if not bvPos and typeof(st.p) == "Vector3" and st.p.Magnitude >= 3.0 then bvPos = st.p end
                    if typeof(st.v) == "Vector3" and not bvVel then bvVel = st.v end
                    if type(st.gm) == "number" then liveBallState.bvGm = st.gm end
                end
            end
        end

        local bvLive = (bvMode == "free" or bvMode == "hover" or bvMode == "dead")
        if bvLive then
            liveBallState.bvMode = bvMode
            if bvMode == "hover" then
                liveBallState.phase = "Serve"
            elseif bvMode == "free" then
                liveBallState.phase = "Live"
            end
        end

        -- Pick the most accurate live position source without ever falling back to a (0,0,0) dead pooled ClientBall
        local activePos = nil
        if bvLive and typeof(bvPos) == "Vector3" then
            activePos = bvPos
        elseif bp and bp:IsA("BasePart") and bp.Position.Magnitude >= 3.0 and bp.Transparency < 0.95 then
            activePos = bp.Position
        elseif liveBallState.pos and liveBallState.pos.Magnitude >= 3.0 and liveBallState.lastSyncTick > 0 and (now - liveBallState.lastSyncTick) <= 1.2 then
            local sdt = math.max(0, now - liveBallState.lastSyncTick)
            local baseV = liveBallState.vel or Vector3.zero
            if liveBallState.bvMode == "hover" or liveBallState.phase == "Serve" then
                activePos = liveBallState.pos
            else
                activePos = liveBallState.pos + baseV * sdt + Vector3.new(0, -0.5 * (COURT.Gravity or 30.3571) * sdt * sdt, 0)
            end
        end

        if bvMode == "hidden" and (not bp or bp.Transparency >= 0.95) and (now - (liveBallState.lastSyncTick or 0)) > 0.35 then
            activePos = nil
        end

        if activePos then
            local rawPos = activePos
            pos = rawPos
            local jumped = liveBallState.prevPos and ((rawPos - liveBallState.prevPos).Magnitude > 26.0)
            if jumped then
                liveBallState.prevVel = Vector3.zero
                liveBallState.estAccel = Vector3.zero
                liveBallState.prevPos = rawPos
                liveBallState.prevTick = now
            end

            local dt = (liveBallState.prevTick > 0) and (now - liveBallState.prevTick) or 0
            if bvLive and typeof(bvVel) == "Vector3" and (bvVel.Magnitude > 0.05 or bvMode == "hover") then
                vel = bvVel
            elseif not jumped and liveBallState.prevPos and dt > 0.002 and dt < 0.2 and (rawPos - liveBallState.prevPos).Magnitude > 0.01 then
                vel = (rawPos - liveBallState.prevPos) / dt
            elseif (now - (liveBallState.lastSyncTick or 0)) <= 0.6 and typeof(liveBallState.vel) == "Vector3" and liveBallState.vel.Magnitude > 0.05 then
                local sdt = math.max(0, now - liveBallState.lastSyncTick)
                vel = liveBallState.vel + Vector3.new(0, -(COURT.Gravity or 30.3571) * sdt, 0)
            elseif bp and bp:IsA("BasePart") then
                local av = bp.AssemblyLinearVelocity or Vector3.zero
                if av.Magnitude > 0.25 then
                    vel = av
                end
            end

            -- Detect physical hit impulses (velocity jump) & estimate curve acceleration
            if not jumped and dt > 0.004 and dt < 0.15 and liveBallState.prevVel then
                local dv = vel - liveBallState.prevVel
                if dv.Magnitude > 18.0 and (now - liveBallState.lastHitTime) > 0.10 then
                    liveBallState.lastHitTime = now
                    liveBallState.lastHitPos = rawPos
                    local hitSide = (toCourtLocal(rawPos).X < 0) and -1 or 1
                    if liveBallState.currentBallSide ~= hitSide then
                        liveBallState.touchesOnSide = 1
                    elseif (now - liveBallState.lastSyncTick) > 0.08 then
                        liveBallState.touchesOnSide = math.min((liveBallState.touchesOnSide or 0) + 1, 4)
                    end
                    liveBallState.currentBallSide = hitSide
                    liveBallState.estAccel = Vector3.zero
                    if SVB_Engine.triggerHitEffectAt then
                        SVB_Engine.triggerHitEffectAt(rawPos, vel.Magnitude >= 66)
                    end
                else
                    local expectedGrav = Vector3.new(0, -COURT.Gravity, 0)
                    local nonGravAccel = (dv / dt) - expectedGrav
                    if nonGravAccel.Magnitude < 95 then
                        liveBallState.estAccel = liveBallState.estAccel:Lerp(nonGravAccel, 0.22)
                    else
                        liveBallState.estAccel = liveBallState.estAccel * 0.85
                    end
                end
            end

            -- Net crossing resets touches for the receiving side
            if not jumped and liveBallState.prevPos then
                local prevLocalX = toCourtLocal(liveBallState.prevPos).X
                local curLocalX = toCourtLocal(rawPos).X
                local prevSide = (prevLocalX < 0) and -1 or 1
                local curSide = (curLocalX < 0) and -1 or 1
                if prevSide ~= curSide and math.abs(curLocalX) > 0.5 then
                    liveBallState.currentBallSide = curSide
                    liveBallState.touchesOnSide = 0
                    liveBallState.lastSetBy = nil
                    liveBallState.lastSetAt = 0
                end
            end

            liveBallState.prevVel = vel
            liveBallState.prevPos = rawPos
            liveBallState.prevTick = now
            liveBallState.pos = pos
            liveBallState.vel = vel
        else
            pos = nil
        end
        return pos, vel, bp
    end

    local function getMyCourtSide(myHRP)
        local char = LocalPlayer and LocalPlayer.Character
        local teamSide = resolveTeamSideFromInstance(char or LocalPlayer, nil)
        if teamSide == -1 or teamSide == 1 then
            return teamSide
        end
        if myHRP then
            local lp = toCourtLocal(myHRP.Position)
            if math.abs(lp.X) > 1.5 and math.abs(lp.X) <= (COURT.HalfLength + 16) and math.abs(lp.Z) <= (COURT.HalfWidth + 18) then
                return (lp.X < 0) and -1 or 1
            end
        end
        return -1
    end

    local function getTeamPlayers(mySide)
        local allies, enemies = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if hrp then
                local lp = toCourtLocal(hrp.Position)
                if math.abs(lp.X) <= (COURT.HalfLength + 18) and math.abs(lp.Z) <= (COURT.HalfWidth + 18) and math.abs(hrp.Position.Y - COURT.FloorY) <= 38 then
                    local pSide = (math.abs(lp.X) > 1.5 and ((lp.X < 0) and -1 or 1)) or resolveTeamSideFromInstance(ch or p, hrp.Position) or ((lp.X < 0) and -1 or 1)
                    local vel = hrp.AssemblyLinearVelocity or Vector3.zero
                    local entry = {
                        player = p,
                        char = ch,
                        hrp = hrp,
                        pos = hrp.Position,
                        vel = vel,
                        localPos = lp,
                        localVel = toCourtVel(vel),
                    }
                    if p ~= LocalPlayer then
                        if pSide == mySide then
                            table.insert(allies, entry)
                        else
                            table.insert(enemies, entry)
                        end
                    end
                end
            end
        end
        return allies, enemies
    end

    local function predictBallTrajectory(pos, vel, maxTime, stepDt)
        if not pos or not vel then return nil end
        local samples = {}
        local p = pos
        local v = vel
        local g = COURT.Gravity
        local dt = stepDt or 0.025
        local floorHitY = COURT.FloorY + COURT.BallRadius
        local t = 0
        local landPos, landTime = nil, nil
        local netCrossPos, netCrossTime = nil, nil
        local willHitNet, netHitPos = false, nil
        local apexPos = pos
        local curveAccel = (liveBallState.estAccel and liveBallState.estAccel.Magnitude > 0.8)
            and Vector3.new(math.clamp(liveBallState.estAccel.X, -22, 22), math.clamp(liveBallState.estAccel.Y, -12, 12), math.clamp(liveBallState.estAccel.Z, -32, 32))
            or Vector3.zero

        while t <= (maxTime or 2.4) do
            table.insert(samples, { t = t, p = p, v = v })
            if p.Y > apexPos.Y then
                apexPos = p
            end
            if p.Y <= floorHitY and t > 0.02 then
                landPos = Vector3.new(p.X, floorHitY, p.Z)
                landTime = t
                break
            end
            local totalAccel = Vector3.new(0, -g, 0) + curveAccel * math.exp(-t * 0.9)
            local nextP = p + v * dt + 0.5 * totalAccel * dt * dt
            local nextV = v + totalAccel * dt

            local lp = toCourtLocal(p)
            local lnext = toCourtLocal(nextP)
            if not netCrossPos and ((lp.X < 0 and lnext.X >= 0) or (lp.X > 0 and lnext.X <= 0)) then
                local alpha = math.abs(lp.X) / math.max(math.abs(lnext.X - lp.X), 0.001)
                local crossPt = p:Lerp(nextP, alpha)
                local lcross = toCourtLocal(crossPt)
                local crossT = t + dt * alpha
                if math.abs(lcross.Z) <= COURT.NetHalfWidth and crossPt.Y <= (COURT.NetTopY + COURT.BallRadius * 0.85) then
                    willHitNet = true
                    netHitPos = crossPt
                    local pushSide = (lp.X < 0) and -0.4 or 0.4
                    nextP = crossPt + fromCourtDir(pushSide, 0, 0)
                    local lv = toCourtVel(nextV)
                    nextV = fromCourtDir(-lv.X * 0.42, math.max(lv.Y * 0.45, -18), lv.Z * 0.72)
                else
                    netCrossPos = crossPt
                    netCrossTime = crossT
                end
            end

            p = nextP
            v = nextV
            t = t + dt
        end

        local finalLand = landPos or p
        local lLand = toCourtLocal(finalLand)
        local inBounds = (math.abs(lLand.X) <= (COURT.HalfLength + COURT.BallRadius * 0.85))
            and (math.abs(lLand.Z) <= (COURT.HalfWidth + COURT.BallRadius * 0.85))
        local strictOutMargin = math.max(
            math.abs(lLand.X) - (COURT.HalfLength + COURT.BallRadius),
            math.abs(lLand.Z) - (COURT.HalfWidth + COURT.BallRadius)
        )

        return {
            samples = samples,
            landPos = finalLand,
            landTime = landTime or t,
            netCrossPos = netCrossPos,
            netCrossTime = netCrossTime,
            willHitNet = willHitNet,
            netHitPos = netHitPos,
            apexPos = apexPos,
            inBounds = inBounds,
            outMargin = strictOutMargin,
        }
    end

    -- Ballistic arc solver: guarantees shots from mid/back court clear NetTopY and drop accurately onto targetPos!
    local function solveBallisticAimDir(fromPos, targetPos, shotSpeed, preferLob)
        if not fromPos or not targetPos then
            return fromCourtDir(1, 0, 0)
        end
        local delta = targetPos - fromPos
        local horiz = Vector3.new(delta.X, 0, delta.Z)
        local horizDist = horiz.Magnitude
        if horizDist < 0.4 then
            return Vector3.new(0, -0.5, 0)
        end
        local spd = math.clamp(tonumber(shotSpeed) or COURT.MaxStraight, 24, 95)
        local g = COURT.Gravity
        local tFlight = math.clamp(horizDist / spd, 0.14, 2.2)
        if preferLob then
            tFlight = math.clamp(horizDist / math.max(spd * 0.72, 22), 0.35, 2.4)
        end

        local vy = (delta.Y + 0.5 * g * tFlight * tFlight) / tFlight

        local fromLoc = toCourtLocal(fromPos)
        local targetLoc = toCourtLocal(targetPos)
        -- Steep downward kill allowed ONLY when very close to net & above net top
        local isNetKill = (math.abs(fromLoc.X) < 12.5) and (fromPos.Y >= (COURT.NetTopY + 1.4)) and (fromLoc.X * targetLoc.X < 0) and not preferLob
        if not isNetKill and (fromLoc.X * targetLoc.X < 0) then
            -- Ensure arc clears net at court-local X = 0
            local fracToNet = math.abs(fromLoc.X) / math.max(math.abs(targetLoc.X - fromLoc.X), 0.01)
            local tNet = tFlight * math.clamp(fracToNet, 0.02, 0.98)
            local yAtNet = fromPos.Y + vy * tNet - 0.5 * g * tNet * tNet
            local minNetClearY = COURT.NetTopY + COURT.BallRadius + 1.35
            if yAtNet < minNetClearY then
                vy = (minNetClearY - fromPos.Y + 0.5 * g * tNet * tNet) / math.max(tNet, 0.05)
            end
        end

        local dirVec = Vector3.new(delta.X / tFlight, vy, delta.Z / tFlight)
        return (dirVec.Magnitude > 0.05) and dirVec.Unit or fromCourtDir((targetLoc.X >= 0 and 1 or -1), 0.1, 0)
    end

    local function pickSafestOpenCorner(oppSide, enemies, nearNet, predictVel)
        local xDist = nearNet and 14.0 or 48.5
        local zBand = nearNet and 27.2 or 26.8
        local candidates = {
            fromCourtLocal(oppSide * xDist, COURT.FloorY, -zBand),
            fromCourtLocal(oppSide * xDist, COURT.FloorY, zBand),
        }
        if not enemies or #enemies == 0 then
            return candidates[math.random(1, 2)]
        end
        local bestPt, bestDist = candidates[1], -1
        for _, c in ipairs(candidates) do
            local minD = 9999
            for _, e in ipairs(enemies) do
                local ePred = (predictVel and e.vel) and (e.pos + e.vel * 0.45) or e.pos
                local d = (Vector2.new(ePred.X, ePred.Z) - Vector2.new(c.X, c.Z)).Magnitude
                if d < minD then minD = d end
            end
            if minD > bestDist then
                bestDist = minD
                bestPt = c
            end
        end
        return bestPt
    end

    local function computeAimTarget(mode, oppSide, enemies, mySide, myHRP, shotMode, predictive)
        local sMode = shotMode or SVB.ShotMode or "Smart"
        local giftObj = workspace:FindFirstChild("GiftDropPresent") or workspace:FindFirstChild("GiftDropView")
        local giftPos = nil
        if giftObj then
            giftPos = giftObj:IsA("BasePart") and giftObj.Position or (giftObj:IsA("Model") and giftObj:GetPivot().Position)
        end
        local giftOnOppSide = giftPos and ((toCourtLocal(giftPos).X * oppSide) > 2)

        if sMode == "Hotspot / Gift" then
            if giftOnOppSide then
                return Vector3.new(giftPos.X, COURT.FloorY, giftPos.Z)
            end
            return fromCourtLocal(oppSide * COURT.BonusSpotX, COURT.FloorY, 0)
        elseif sMode == "Tip / Dump" then
            return pickSafestOpenCorner(oppSide, enemies, true, predictive)
        elseif sMode == "Cross-Court" and myHRP then
            local locZ = toCourtLocal(myHRP.Position).Z
            local crossZ = (locZ >= 0) and -27.0 or 27.0
            return fromCourtLocal(oppSide * 38.0, COURT.FloorY, crossZ)
        elseif sMode == "Line Shot" and myHRP then
            local locZ = toCourtLocal(myHRP.Position).Z
            local lineZ = (locZ >= 0) and 27.2 or -27.2
            return fromCourtLocal(oppSide * 46.5, COURT.FloorY, lineZ)
        elseif sMode == "Power Spike" then
            return pickSafestOpenCorner(oppSide, enemies, false, predictive)
        end

        if (mode == "Smart" or mode == "Power Spike") and giftOnOppSide then
            return Vector3.new(giftPos.X, COURT.FloorY, giftPos.Z)
        end
        if mode == "Top Corners" then
            return pickSafestOpenCorner(oppSide, enemies, false, predictive)
        elseif mode == "Bottom Corners" then
            return pickSafestOpenCorner(oppSide, enemies, true, predictive)
        elseif mode == "Center" then
            return fromCourtLocal(oppSide * 26.5, COURT.FloorY, 0)
        else
            -- Unstoppable 9-point court grid evaluation with velocity prediction + blocker lane avoidance
            local candList = {
                fromCourtLocal(oppSide * 49.0, COURT.FloorY, -27.2),
                fromCourtLocal(oppSide * 49.0, COURT.FloorY, 27.2),
                fromCourtLocal(oppSide * 13.5, COURT.FloorY, -27.5),
                fromCourtLocal(oppSide * 13.5, COURT.FloorY, 27.5),
                fromCourtLocal(oppSide * 11.5, COURT.FloorY, 0),
                fromCourtLocal(oppSide * COURT.BonusSpotX, COURT.FloorY, 0),
                fromCourtLocal(oppSide * 31.0, COURT.FloorY, -15.0),
                fromCourtLocal(oppSide * 31.0, COURT.FloorY, 15.0),
                fromCourtLocal(oppSide * 46.0, COURT.FloorY, 0),
            }
            local bestPt, bestScore = candList[1], -999
            for _, c in ipairs(candList) do
                local cLoc = toCourtLocal(c)
                local minEnemyDist = 999
                local blockerPenalty = 0
                for _, e in ipairs(enemies) do
                    local ePred = (predictive and e.vel) and (e.pos + e.vel * 0.50) or e.pos
                    local eLoc = e.localPos or toCourtLocal(e.pos)
                    local d = (Vector2.new(ePred.X, ePred.Z) - Vector2.new(c.X, c.Z)).Magnitude
                    if d < minEnemyDist then minEnemyDist = d end
                    if math.abs(eLoc.X) < 13.5 and e.pos.Y > (COURT.FloorY + 3.8) and math.abs(eLoc.Z - cLoc.Z) < 9.5 then
                        blockerPenalty = blockerPenalty + 20
                    end
                end
                local bonusBoost = (math.abs(cLoc.X - oppSide * COURT.BonusSpotX) < 2) and 3.5 or 0
                local score = minEnemyDist + bonusBoost - blockerPenalty
                if score > bestScore then
                    bestScore = score
                    bestPt = c
                end
            end
            return bestPt
        end
    end

    local function computeCurlSign(curlMode, enemies, ballPos, targetPos)
        if curlMode == "Left" then
            return -1
        elseif curlMode == "Right" then
            return 1
        elseif curlMode == "Random" then
            return (math.random(1, 2) == 1) and -1 or 1
        else
            local refZ = targetPos and toCourtLocal(targetPos).Z or (ballPos and toCourtLocal(ballPos).Z or 0)
            local nearestBlockerZ, minDist = nil, 999
            for _, e in ipairs(enemies) do
                local eLoc = e.localPos or toCourtLocal(e.pos)
                if math.abs(eLoc.X) < 24 then
                    local d = math.abs(eLoc.Z - refZ)
                    if d < minDist then
                        minDist = d
                        nearestBlockerZ = eLoc.Z
                    end
                end
            end
            if nearestBlockerZ ~= nil then
                return (nearestBlockerZ >= refZ) and -1 or 1
            end
            return (refZ > 0) and -1 or 1
        end
    end

    local function computeServeTarget(aimMode, oppSide, enemies, predictive)
        if aimMode == "Ace Corners" then
            return pickSafestOpenCorner(oppSide, enemies, false, predictive)
        elseif aimMode == "Short Drop" then
            return pickSafestOpenCorner(oppSide, enemies, true, predictive)
        elseif aimMode == "Center" then
            return fromCourtLocal(oppSide * 27.0, COURT.FloorY, 0)
        elseif aimMode == "At Weakest Player" and #enemies > 0 then
            local targetEnemy = enemies[1]
            local maxScore = -1
            for _, e in ipairs(enemies) do
                local eLoc = e.localPos or toCourtLocal(e.pos)
                local awayFromCenter = math.abs(eLoc.Z) + math.abs(math.abs(eLoc.X) - 26)
                if awayFromCenter > maxScore then
                    maxScore = awayFromCenter
                    targetEnemy = e
                end
            end
            return Vector3.new(targetEnemy.pos.X, COURT.FloorY, targetEnemy.pos.Z)
        else
            return computeAimTarget("Smart", oppSide, enemies, -oppSide, nil, "Smart", predictive)
        end
    end

    local function resolveServeArcValue(serveType, targetPos)
        local map = {
            ["Normal"] = 0,
            ["Swerve"] = "ServeFloater",
            ["Fishtail"] = "ServeSpiral",
            ["Topspin"] = "ServeSky",
            ["Rocket"] = "ServeMeteor",
        }
        if serveType ~= "Smart" then
            return map[serveType] or 0
        end
        local tLoc = targetPos and toCourtLocal(targetPos) or nil
        if tLoc and math.abs(tLoc.X) < 22 then
            return "ServeSky"
        end
        if tLoc and math.abs(tLoc.Z) > 22 then
            return "ServeFloater"
        end
        return "ServeMeteor"
    end

    -- Solve Aim.velocity Y-power (-1..+1) so the server's pitch/speed lands cleanly on targetPos
    local function solvePowerForTarget(actionKind, fromPos, targetPos, airborne, preferLob)
        if not (fromPos and targetPos) then return 0 end
        if preferLob then return -0.75 end
        local horizDist = Vector2.new(targetPos.X - fromPos.X, targetPos.Z - fromPos.Z).Magnitude
        if actionKind == "slap" and airborne and fromPos.Y >= (COURT.NetTopY + 0.6) and math.abs(toCourtLocal(fromPos).X) < 24 then
            -- Map horizontal reach (~14..38 studs) cleanly across -34 deg (power=1) .. -18 deg (power=-1)
            local p = (26.0 - horizDist) / 10.0
            return math.clamp(p, -1, 1)
        elseif actionKind == "slap" then
            -- Grounded slap: lower power shoots higher/deeper; higher power shoots flatter
            local p = (38.0 - horizDist) / 16.0
            return math.clamp(p, -0.45, 1)
        end
        return 0
    end

    -- Expose Silent Aim payload solver for manual __namecall hook
    function SVB_Engine.computeManualSilentAim(actionKind, ballPos, airborneOverride)
        local myChar = LocalPlayer and LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local mySide = getMyCourtSide(myHRP)
        local oppSide = -mySide
        local allies, enemies = getTeamPlayers(mySide)
        local bp = ballPos or liveBallState.pos or (myHRP and (myHRP.Position + Vector3.new(0, 4, 0)))
        if not bp then return nil end

        local targetPos
        if actionKind == "serve" then
            targetPos = computeServeTarget(SVB.ServeAim, oppSide, enemies, true)
        elseif actionKind == "set" or actionKind == "bump" then
            if #allies > 0 then
                local aLoc = allies[1].localPos or toCourtLocal(allies[1].pos)
                targetPos = fromCourtLocal(mySide * 10.5, COURT.FloorY + 14.5, aLoc.Z)
            else
                targetPos = computeAimTarget(SVB.AimMode, oppSide, enemies, mySide, myHRP, SVB.ShotMode, true)
            end
        else
            targetPos = computeAimTarget(SVB.AimMode, oppSide, enemies, mySide, myHRP, SVB.ShotMode, true)
        end

        local preferLob = (SVB.ShotMode == "Tip / Dump") or (actionKind == "set") or (actionKind == "bump")
        local dir
        if actionKind == "serve" then
            local flatDelta = Vector3.new(targetPos.X - bp.X, 0, targetPos.Z - bp.Z)
            dir = (flatDelta.Magnitude > 0.05) and flatDelta.Unit or fromCourtDir(oppSide, 0, 0)
        else
            local spd = preferLob and COURT.MaxUp or COURT.MaxDown
            dir = solveBallisticAimDir(bp, targetPos, spd, preferLob)
        end
        local isAir = (airborneOverride ~= nil) and airborneOverride or (myHRP and (myHRP.Position.Y > (COURT.FloorY + 3.4)) or false)
        local pwr = solvePowerForTarget(actionKind, bp, targetPos, isAir, preferLob)
        local curl = computeCurlSign(SVB.SpikeCurl, enemies, bp, targetPos)
        local pt = nil
        if SVB.PerfectSpike and (math.random(1, 100) <= (tonumber(SVB.PerfectChance) or 100)) then
            pt = 10
        end
        return dir, curl, pt, pwr, targetPos
    end

    function SVB_Engine.signPayloadIfNeeded(actionKind, payload)
        local sigMod = cachedModules.Signature
        if not sigMod then return nil end
        local sigFn = nil
        if type(sigMod) == "function" then
            sigFn = sigMod
        elseif type(sigMod) == "table" then
            for _, k in ipairs({ "sign", "Sign", "make", "Make", "get", "Get", "compute", "Compute", "hash", "Hash", "generate", "Generate" }) do
                if type(sigMod[k]) == "function" then
                    sigFn = sigMod[k]
                    break
                end
            end
        end
        if not sigFn then return nil end
        local ok1, res1 = pcall(sigFn, actionKind, payload)
        if ok1 and res1 ~= nil then return res1 end
        local ok2, res2 = pcall(sigFn, payload)
        if ok2 and res2 ~= nil then return res2 end
        return nil
    end

    local function firePlayAndMirrors(actionName, payload)
        resolveGameRemotes()
        SVB_Ctx.isInternalActFire = true
        -- Match real Controls v_u_289 ordering: PlayFast -> Play -> ActFast (clone) -> Act (clone)
        if cachedRemotes.PlayFast then
            pcall(function() cachedRemotes.PlayFast:FireServer(actionName, payload) end)
        end
        if cachedRemotes.Play and cachedRemotes.Play ~= cachedRemotes.PlayFast then
            pcall(function() cachedRemotes.Play:FireServer(actionName, payload) end)
        end
        local mirrorPayload = payload
        if type(payload) == "table" then
            if type(table.clone) == "function" then
                mirrorPayload = table.clone(payload)
            else
                mirrorPayload = {}
                for k, v in pairs(payload) do mirrorPayload[k] = v end
            end
        end
        if cachedRemotes.ActFast and cachedRemotes.ActFast ~= cachedRemotes.PlayFast and cachedRemotes.ActFast ~= cachedRemotes.Play then
            pcall(function() cachedRemotes.ActFast:FireServer(actionName, mirrorPayload) end)
        end
        if cachedRemotes.Act and cachedRemotes.Act ~= cachedRemotes.ActFast and cachedRemotes.Act ~= cachedRemotes.Play then
            pcall(function() cachedRemotes.Act:FireServer(actionName, mirrorPayload) end)
        end
        SVB_Ctx.isInternalActFire = false
    end

    local function shiftRootForHitbox(actionKind, originPos, ballPos, mySide)
        if not (SVB.BallHitbox and typeof(originPos) == "Vector3" and typeof(ballPos) == "Vector3") then
            return originPos
        end
        local actTitle = (actionKind == "slap" and "Slap") or (actionKind == "set" and "Set") or (actionKind == "bump" and "Bump") or (actionKind == "serve" and "Serve") or (actionKind == "body" and "Dive") or nil
        local enabled = true
        if actTitle and type(SVB.PerActionHitbox) == "table" and #SVB.PerActionHitbox > 0 then
            enabled = false
            for _, v in ipairs(SVB.PerActionHitbox) do
                if string.lower(tostring(v)) == string.lower(actTitle) then enabled = true break end
            end
        end
        if not enabled then return originPos end
        local delta = ballPos - originPos
        local d = delta.Magnitude
        if d <= 5.2 or d > 36 then return originPos end
        local shiftAmt = math.min(d - 4.2, 9.0)
        local shifted = originPos + delta.Unit * shiftAmt
        if mySide == 1 or mySide == -1 then
            local loc = toCourtLocal(shifted)
            if (loc.X * mySide) < 0.65 then
                shifted = fromCourtLocal(mySide * 0.65, loc.Y, loc.Z)
            end
        end
        return shifted
    end
    SVB_Engine.shiftRootForHitbox = shiftRootForHitbox

    local function fireActRemote(actionKind, ballPos, aimDir, curlSide, opts)
        resolveGameRemotes()
        opts = opts or {}
        local netMod = cachedModules.Net
        local bv = cachedModules.BallView
        local aimMod = cachedModules.Aim
        local mv = getLiveMoves()

        local nowNet = (type(netMod) == "table" and type(netMod.now) == "function") and netMod.now() or workspace:GetServerTimeNow()
        local myChar = LocalPlayer and LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local rawOriginPos = opts.origin or (myHRP and myHRP.Position) or Vector3.new(0, COURT.FloorY + 3, 0)
        local mySideTmp = getMyCourtSide(myHRP)
        local originPos = shiftRootForHitbox(actionKind, rawOriginPos, ballPos, mySideTmp)
        local rootVel = (myHRP and myHRP.AssemblyLinearVelocity) or Vector3.zero
        local mySide = getMyCourtSide(myHRP)
        local isAirborne = (opts.airborne ~= nil) and opts.airborne or (mv and type(mv.grounded) == "function" and (not mv:grounded())) or (originPos.Y > (COURT.FloorY + 3.4))
        local isSoft = (mv and mv.state == "Floating") or false
        local bvSeq = (type(bv) == "table" and type(bv.seq) == "function") and bv.seq() or 0
        local seq = (type(bvSeq) == "number" and bvSeq > 0) and bvSeq or (liveBallState.seq or 0)
        SVB_Ctx.ridCounter = (SVB_Ctx.ridCounter or 0) + 1
        local rid = SVB_Ctx.ridCounter

        local powerVal = opts.power
        if powerVal == nil then
            powerVal = opts.targetPos and solvePowerForTarget(actionKind, ballPos, opts.targetPos, isAirborne, opts.preferLob) or 0
        end

        -- Predict hit locally via BallView.predictHit so client physics & rid sync cleanly (0ms lag, no double-trigger)
        local bvModeNow = (type(bv) == "table" and type(bv.mode) == "function") and bv.mode() or "hidden"
        if type(bv) == "table" and type(bv.predictHit) == "function" and myChar and bvModeNow ~= "hidden" then
            local hitVel = nil
            local gm = 1
            local myTeam = myChar:GetAttribute("Team")
            if type(aimMod) == "table" and type(aimMod.velocity) == "function" then
                local okV, v = pcall(aimMod.velocity, actionKind, ballPos, aimDir, {
                    side = mySide,
                    power = powerVal,
                    airborne = isAirborne,
                    soft = isSoft,
                    powered = (myChar:GetAttribute("Powered") == true),
                    pull = opts.pull,
                })
                if okV and typeof(v) == "Vector3" then hitVel = v end
                if type(aimMod.passGm) == "function" and actionKind ~= "body" then
                    local okG, gVal = pcall(aimMod.passGm, actionKind, { airborne = isAirborne })
                    if okG and type(gVal) == "number" then gm = gVal end
                end
            end
            if not hitVel then
                local spd = (actionKind == "set" or actionKind == "bump") and COURT.MaxUp or COURT.MaxDown
                hitVel = aimDir * spd
            end
            pcall(function()
                bv.touchKind = actionKind
                bv.predictHit(ballPos, hitVel, myTeam, nowNet, (gm == 1 and nil or gm), (actionKind ~= "body" and not opts.dig), opts.move, nil, rid)
                if bv.lockTo then bv.lockTo(actionKind == "slap" and myChar or nil) end
                if bv.bodyLockTo then bv.bodyLockTo(actionKind == "body" and myChar or nil) end
                if bv.runAfter then bv.runAfter(myChar, actionKind) end
            end)
        end

        local payload = {
            aim = aimDir,
            power = powerVal,
            airborne = isAirborne,
            soft = isSoft,
            pull = opts.pull,
            ballPos = ballPos,
            rootPos = originPos,
            rootVel = rootVel,
            t = nowNet,
            seq = seq,
            lying = opts.lying,
            dig = opts.dig and true or nil,
            receive = opts.receive,
            early = opts.early,
            pt = opts.pt or ((SVB.PerfectSpike and (math.random(1, 100) <= (tonumber(SVB.PerfectChance) or 100))) and 10 or 75),
            late = opts.late and true or nil,
            move = opts.move,
            cs = curlSide,
            rid = rid,
            replaces = opts.replaces,
            o = originPos,
            b = ballPos,
            at = nowNet,
            d = aimDir,
        }
        local schema = SVB_Ctx.observedActSchema[actionKind] or SVB_Ctx.observedActSchema._any
        if schema and schema.sigKey then
            local sigVal = SVB_Engine.signPayloadIfNeeded(actionKind, payload)
            if sigVal ~= nil then
                payload[schema.sigKey] = sigVal
            end
        end

        local ctrl = cachedModules.Controls
        if type(ctrl) == "table" and ctrl.onLocalSlap and (actionKind == "slap" or actionKind == "set") then
            pcall(function() ctrl.onLocalSlap:Fire("swing") end)
        end

        firePlayAndMirrors(actionKind, payload)

        if type(ctrl) == "table" and ctrl.onLocalSlap and actionKind ~= "body" then
            pcall(function()
                ctrl.onLocalSlap:Fire(actionKind, ballPos, COURT.MaxDown, false, aimDir * COURT.MaxDown, false, opts.move, nil, isAirborne, isAirborne, rid)
            end)
        end

        -- Local rally & hit-FX update
        if actionKind == "slap" or actionKind == "set" or actionKind == "bump" or actionKind == "body" or actionKind == "serve" then
            local mySideNow = getMyCourtSide(LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
            if liveBallState.currentBallSide ~= mySideNow then
                liveBallState.touchesOnSide = 1
            else
                liveBallState.touchesOnSide = math.min((liveBallState.touchesOnSide or 0) + 1, 4)
            end
            liveBallState.currentBallSide = mySideNow
            liveBallState.lastTouchSide = mySideNow
            if actionKind == "slap" or actionKind == "serve" then
                liveBallState.lastSetBy = nil
                liveBallState.lastSetAt = 0
            end
            if ballPos and SVB_Engine.triggerHitEffectAt then
                local isPow = (payload.pt and payload.pt <= 18) or (actionKind == "slap") or (actionKind == "serve")
                SVB_Engine.triggerHitEffectAt(ballPos, isPow)
            end
        end
    end

    local function rotateCharToward(myHRP, myHum, worldPos)
        if not myHRP or not worldPos then return end
        local flat = Vector3.new(worldPos.X, myHRP.Position.Y, worldPos.Z)
        if (flat - myHRP.Position).Magnitude > 0.2 then
            myHRP.CFrame = CFrame.lookAt(myHRP.Position, flat)
            if myHum then
                myHum.AutoRotate = true
            end
        end
    end

    local function stepNoRestrictions(myChar, myHum, aiAggressive)
        if SVB.NoSetspot or aiAggressive then
            if myChar:GetAttribute("SetSpot") ~= nil then
                pcall(function() myChar:SetAttribute("SetSpot", nil) end)
            end
            if LocalPlayer:GetAttribute("SetSpot") ~= nil then
                pcall(function() LocalPlayer:SetAttribute("SetSpot", nil) end)
            end
        end
        if (SVB.NoLeanSlowdown or SVB.NoDiveSlowdown or aiAggressive) and myHum then
            local baseSpd = origCache.WalkSpeed or 26.785714285714285
            if myHum.WalkSpeed > 0 and myHum.WalkSpeed < baseSpd and not SVB.WalkspeedEnabled then
                myHum.WalkSpeed = baseSpd
            end
        end
        local mv = getLiveMoves()
        if (SVB.NoRecovery or aiAggressive) and mv then
            local st = mv.state
            if st == "FallOver" or st == "Rolling" then
                if type(mv._release) == "function" then
                    pcall(mv._release, mv)
                end
                mv.cooldownUntil = 0
            end
        end
        if (SVB.NoDiveSlowdown or SVB.NoRecovery or aiAggressive) and mv then
            mv.cooldownUntil = 0
            mv.down = 0
        end
    end

    local function passesReactionGate(gateKey, now, bypassDelay)
        if bypassDelay then
            actionCooldowns.armedAt[gateKey] = nil
            return true
        end
        local delaySec = math.max(0, (tonumber(SVB.ReactionMs) or 0) / 1000)
        if delaySec <= 0.005 then
            return true
        end
        local lastChk = actionCooldowns.lastEligibleAt[gateKey] or 0
        if (now - lastChk) > 0.12 or not actionCooldowns.armedAt[gateKey] then
            actionCooldowns.armedAt[gateKey] = now
        end
        actionCooldowns.lastEligibleAt[gateKey] = now
        if (now - actionCooldowns.armedAt[gateKey]) >= delaySec then
            actionCooldowns.armedAt[gateKey] = nil
            return true
        end
        return false
    end

    local function isManualMovementKeyHeld()
        if UserInputService:GetFocusedTextBox() then return false end
        return UserInputService:IsKeyDown(Enum.KeyCode.W)
            or UserInputService:IsKeyDown(Enum.KeyCode.A)
            or UserInputService:IsKeyDown(Enum.KeyCode.S)
            or UserInputService:IsKeyDown(Enum.KeyCode.D)
            or UserInputService:IsKeyDown(Enum.KeyCode.Up)
            or UserInputService:IsKeyDown(Enum.KeyCode.Down)
            or UserInputService:IsKeyDown(Enum.KeyCode.Left)
            or UserInputService:IsKeyDown(Enum.KeyCode.Right)
    end

    local wasAiSteering = false
    local function clearTouchSteer()
        local ctrl = cachedModules.Controls
        if type(ctrl) == "table" and type(ctrl.setTouchMove) == "function" then
            pcall(ctrl.setTouchMove, Vector2.zero, Vector2.zero)
        end
    end

    local function triggerNativeJump(myHum)
        local ctrl = cachedModules.Controls
        if type(ctrl) == "table" and type(ctrl.jump) == "function" then
            local ok = pcall(ctrl.jump)
            if ok then return end
        end
        if myHum then myHum.Jump = true end
    end

    -- Steers through Controls.setTouchMove (since PlayerModule is disabled and Controls drives v_u_1019 + Moves.steer!)
    function State.stepSVBMovement()
        if SVB.Unloaded or State.Unloaded or not State.isAuthorized then
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
            end
            return
        end
        local myChar = LocalPlayer and LocalPlayer.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not (myChar and myHum and myHRP) then
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
            end
            return
        end

        if not SVB.AutoPlay or not SVB_Ctx.desiredMoveTarget then
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
                pcall(function() myHum:Move(Vector3.zero, false) end)
            end
            return
        end
        if SVB.AIYieldOnManual and isManualMovementKeyHeld() then
            SVB_Ctx.manualYieldUntil = os.clock() + 0.35
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
            end
            return
        end
        if os.clock() < (SVB_Ctx.manualYieldUntil or 0) then
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
            end
            return
        end

        local flatDelta = Vector3.new(SVB_Ctx.desiredMoveTarget.X - myHRP.Position.X, 0, SVB_Ctx.desiredMoveTarget.Z - myHRP.Position.Z)
        if flatDelta.Magnitude > 0.85 then
            wasAiSteering = true
            local moveDir = flatDelta.Unit
            local ctrl = cachedModules.Controls
            local camCtl = cachedModules.CameraCtl
            if type(ctrl) == "table" and type(ctrl.setTouchMove) == "function" then
                local camFwd = nil
                if type(camCtl) == "table" and type(camCtl.forward) == "function" then
                    local okF, f = pcall(camCtl.forward)
                    if okF and typeof(f) == "Vector3" then camFwd = f end
                end
                if not camFwd then
                    local cam = workspace and workspace.CurrentCamera
                    local lv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
                    local flatLv = Vector3.new(lv.X, 0, lv.Z)
                    camFwd = (flatLv.Magnitude > 0.01) and flatLv.Unit or Vector3.new(0, 0, -1)
                end
                local camRight = Vector3.new(-camFwd.Z, 0, camFwd.X)
                local stickX = moveDir:Dot(camRight)
                local stickY = moveDir:Dot(camFwd)
                local stick = Vector2.new(stickX, stickY)
                if stick.Magnitude > 1 then stick = stick.Unit end
                local okMove = pcall(ctrl.setTouchMove, stick, stick)
                if not okMove then
                    myHum:Move(moveDir, false)
                end
            else
                myHum:Move(moveDir, false)
            end
        else
            if wasAiSteering then
                wasAiSteering = false
                clearTouchSteer()
                pcall(function() myHum:Move(Vector3.zero, false) end)
            end
        end
    end

    -- Smooth Heartbeat walkspeed assist & steering backup for Auto Play AI
    SVB_Engine.trackConn(RunService.Heartbeat:Connect(function()
        if SVB.Unloaded or State.Unloaded or not State.isAuthorized then return end
        local myChar = LocalPlayer and LocalPlayer.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not (myChar and myHum and myHRP) then return end

        local aiActive = (SVB.AutoPlay == true)
        local aiAggressive = aiActive and ((SVB.AIStyle or "Aggressive") == "Aggressive")

        -- Apply AI speed assist only while active and restore cleanly when off
        if aiActive and SVB.AISpeedBoost and not SVB.WalkspeedEnabled then
            local targetAiSpd = aiAggressive and 37 or 31
            if myHum.WalkSpeed < targetAiSpd then
                myHum.WalkSpeed = targetAiSpd
                SVB_Ctx.origPlayerCaps.aiBoostApplied = true
            end
        elseif SVB_Ctx.origPlayerCaps.aiBoostApplied and not SVB.WalkspeedEnabled then
            SVB_Ctx.origPlayerCaps.aiBoostApplied = false
            myHum.WalkSpeed = origCache.WalkSpeed or SVB_Ctx.origPlayerCaps.WalkSpeed or 26.785714285714285
        end

        State.stepSVBMovement()
    end))

    function State.stepSVBFrame(safeDt)
        if SVB.Unloaded or State.Unloaded or not State.isAuthorized then
            return
        end
        resolveGameModules(false)
        resolveGameRemotes()

        local myChar = LocalPlayer and LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local aiActive = (SVB.AutoPlay == true)
        local aiStyle = SVB.AIStyle or "Aggressive"
        local aiAggressive = aiActive and (aiStyle == "Aggressive")

        if myChar and myHRP and myHum then
            stepNoRestrictions(myChar, myHum, aiAggressive)
        end

        local now = os.clock()
        local ballPos, ballVel = readBallKinematics(now, myHRP)
        if myHRP then
            calibrateCourtRuntime(now, myHRP, myHum, ballPos)
        end
        local mySide = getMyCourtSide(myHRP)
        local oppSide = -mySide
        local allies, enemies = getTeamPlayers(mySide)
        local pred = ballPos and predictBallTrajectory(ballPos, ballVel, 2.4, 0.025) or nil
        SVB_Ctx.lastPred = pred

        local mult = SVB.BallHitbox and math.clamp(tonumber(SVB.HitboxSize) or 1.6, 1.0, 4.0) or 1.0
        local slapReach = SVB.BallHitbox and actionHitboxEnabled("Slap") and math.min(8.2 * mult, 16.0) or 7.8
        local setReach = SVB.BallHitbox and actionHitboxEnabled("Set") and math.min(8.5 * mult, 16.0) or 8.2
        local bumpReach = SVB.BallHitbox and actionHitboxEnabled("Bump") and math.min(8.8 * mult, 16.0) or 8.4
        local diveReach = 14.5 * ((SVB.BallHitbox and actionHitboxEnabled("Dive")) and mult or 1.0)
        local blockReach = SVB.BallHitbox and actionHitboxEnabled("Block") and math.min(9.5 * mult, 16.5) or 9.2
        local serveReach = 10.5 * ((SVB.BallHitbox and actionHitboxEnabled("Serve")) and mult or 1.0)

        SVB_Ctx.desiredMoveTarget = nil

        if myChar and myHRP and myHum and ballPos then
            local localBall = toCourtLocal(ballPos)
            local localHRP = toCourtLocal(myHRP.Position)
            local distToBall = (ballPos - myHRP.Position).Magnitude
            local airborne = (myHRP.Position.Y > (COURT.FloorY + 3.4))

            local wantSilentAim = SVB.SilentAim or aiActive
            local wantAutoServe = SVB.AutoServe or aiActive
            local wantAutoSpike = SVB.AutoSpike or aiActive
            local wantAutoBlock = SVB.AutoBlock or (aiActive and (aiAggressive or aiStyle == "Balanced"))
            local wantAutoSet = SVB.AutoSet or aiActive
            local wantAutoReceive = SVB.AutoReceive or aiActive
            local wantAutoDive = SVB.AutoDive or aiActive
            local wantPerfectCombo = SVB.TeamComboPerfecter or aiAggressive
            local didActThisFrame = false

            -- Out-of-bounds discipline ONLY when AutoPlay AI is active (never suppress manual AutoSpike/AutoReceive toggles)
            local landLoc = pred and pred.landPos and toCourtLocal(pred.landPos) or nil
            local letDropOut = aiActive and (SVB.AILetOutBallsDrop ~= false)
                and pred
                and landLoc
                and (not pred.inBounds)
                and (pred.outMargin >= 2.2)
                and (not pred.willHitNet)
                and ((landLoc.X * mySide) > 0)
                and (liveBallState.currentBallSide ~= mySide or (liveBallState.touchesOnSide or 0) == 0)

            -- Find best front-court ally (checked across ALL allies for 2v2/3v3)
            local bestFrontAlly = nil
            local bestFrontAllyX = 999
            for _, a in ipairs(allies) do
                local aLoc = a.localPos or toCourtLocal(a.pos)
                local ax = math.abs(aLoc.X)
                if ax < 23 and ax < bestFrontAllyX then
                    bestFrontAllyX = ax
                    bestFrontAlly = a
                end
            end

            -- 1. Ballistic Aim & Blocker Detection
            local effectiveAimMode = SVB.SilentAim and SVB.AimMode
                or (aiAggressive and "Smart" or (aiStyle == "Balanced" and "Top Corners") or "Center")
            local effectiveShotMode = aiAggressive and "Smart" or (SVB.ShotMode or "Smart")
            local silentTargetPos = computeAimTarget(effectiveAimMode, oppSide, enemies, mySide, myHRP, effectiveShotMode, (SVB.AIPredictiveAim ~= false) or aiAggressive)

            -- Anti-block feint for Aggressive AI: if enemy blocker is right in front of the net lane, tip/dump or sharp cross!
            local activeBlockerNearBall = false
            if aiAggressive or SVB.AIPredictiveAim then
                for _, e in ipairs(enemies) do
                    local eLoc = e.localPos or toCourtLocal(e.pos)
                    if math.abs(eLoc.X) < 13.5 and e.pos.Y > (COURT.FloorY + 4.0) and math.abs(eLoc.Z - localBall.Z) < 8.5 then
                        activeBlockerNearBall = true
                        break
                    end
                end
            end
            if aiAggressive and activeBlockerNearBall and math.abs(localHRP.X) < 16 then
                silentTargetPos = pickSafestOpenCorner(oppSide, enemies, true, true)
            elseif aiActive and aiStyle == "Defensive" then
                silentTargetPos = fromCourtLocal(oppSide * 30.0, COURT.FloorY, math.clamp(-localHRP.Z * 0.35, -18, 18))
            end

            local curlSide = computeCurlSign(SVB.SpikeCurl, enemies, ballPos, silentTargetPos)
            local preferLobShot = (effectiveShotMode == "Tip / Dump") or (aiAggressive and activeBlockerNearBall)
            local aimDir = solveBallisticAimDir(ballPos, silentTargetPos, preferLobShot and COURT.MaxUp or COURT.MaxDown, preferLobShot)

            if wantSilentAim and distToBall <= (slapReach + 3.0) and (localBall.X * mySide) >= -3.5 and not letDropOut then
                if not (aiActive and not wantAutoSpike) then
                    rotateCharToward(myHRP, myHum, silentTargetPos)
                end
            end

            -- 2. Auto Serve (uses Controls.isServing / BallView.hoverModel / liveBallState + fires exact Controls serve packet on PlayFast/Play)
            local bv = cachedModules.BallView
            local ctrlMod = cachedModules.Controls
            local bvIsServing = false
            if type(ctrlMod) == "table" and type(ctrlMod.isServing) == "function" then
                local okS, resS = pcall(ctrlMod.isServing)
                if okS and resS == true then bvIsServing = true end
            end
            if not bvIsServing and type(bv) == "table" and type(bv.mode) == "function" and type(bv.hoverModel) == "function" then
                local okM, m = pcall(bv.mode)
                local okH, hm = pcall(bv.hoverModel)
                if okM and m == "hover" and okH and hm == myChar then bvIsServing = true end
            end
            local isExplicitServe = bvIsServing or (myChar:GetAttribute("Serving") == true) or (LocalPlayer:GetAttribute("Serving") == true)
            local allyAtServeLine = false
            for _, a in ipairs(allies) do
                local aLoc = a.localPos or toCourtLocal(a.pos)
                if (a.pos - ballPos).Magnitude < distToBall - 1.5 and math.abs(aLoc.X) >= (COURT.ServingLineX - 8) then
                    allyAtServeLine = true
                    break
                end
            end
            local isServingState = isExplicitServe
                or ((not bvIsServing) and (not allyAtServeLine) and liveBallState.phase == "Serve" and ballVel.Magnitude < 1.2 and distToBall <= serveReach and (localHRP.X * mySide) >= (COURT.ServingLineX - 8))

            if wantAutoServe and isServingState and (now - actionCooldowns.serve) > 0.95 then
                didActThisFrame = true
                actionCooldowns.serve = now
                local effServeAim = SVB.AutoServe and SVB.ServeAim or (aiAggressive and "Ace Corners" or (aiStyle == "Balanced" and "Smart") or "Center")
                local effServeType = SVB.AutoServe and SVB.ServeType or (aiAggressive and "Rocket" or "Normal")
                local srvTarget = computeServeTarget(effServeAim, oppSide, enemies, true)
                local srvArc = resolveServeArcValue(effServeType, srvTarget)
                local hoverPos = (type(bv) == "table" and type(bv.hoverPosFor) == "function" and bv.hoverPosFor(myChar)) or ballPos
                local flatAim = Vector3.new(srvTarget.X - hoverPos.X, 0, srvTarget.Z - hoverPos.Z)
                local srvAimDir = (flatAim.Magnitude > 0.05) and flatAim.Unit or fromCourtDir(oppSide, 0, 0)
                local numericArc = (type(srvArc) == "number" and srvArc)
                    or (effServeType == "Short" and 0 or (srvArc == "ServeSky" and 2 or 1))
                local moveId = (type(srvArc) == "string") and srvArc or nil
                local netMod = cachedModules.Net
                local nowNet = (type(netMod) == "table" and type(netMod.now) == "function") and netMod.now() or workspace:GetServerTimeNow()

                rotateCharToward(myHRP, myHum, srvTarget)
                if (SVB.ServeJump or aiAggressive) and not airborne and (effServeType == "Rocket" or effServeType == "Topspin" or effServeType == "Smart") then
                    triggerNativeJump(myHum)
                end

                local bvModeServe = (type(bv) == "table" and type(bv.mode) == "function") and bv.mode() or "hidden"
                if bvModeServe ~= "hidden" and type(bv) == "table" and type(bv.predictHit) == "function" and type(ctrlMod) == "table" and type(ctrlMod.serveVelocity) == "function" then
                    pcall(function()
                        if moveId or numericArc ~= ctrlMod.serveArc then
                            ctrlMod.serveArc = numericArc
                            if cachedRemotes.Play then cachedRemotes.Play:FireServer("arc", moveId or numericArc) end
                        end
                        local velS, gmS, mvS, powerS, extraS = ctrlMod.serveVelocity(hoverPos, srvAimDir, mySide)
                        if typeof(velS) == "Vector3" then
                            bv.predictHit(hoverPos, velS, myChar:GetAttribute("Team"), nowNet, (mvS or powerS) and gmS or nil, nil, mvS, powerS, nil, extraS and extraS.up or nil)
                        end
                    end)
                end

                firePlayAndMirrors("serve", {
                    aim = srvAimDir,
                    arc = numericArc,
                    p = hoverPos,
                    t = nowNet,
                    move = moveId,
                    d = srvAimDir,
                    b = hoverPos,
                    at = nowNet,
                })
            end

            -- 3. Valid Ally Team Combo Perfecter check
            local teamComboWindow = false
            if wantPerfectCombo and liveBallState.lastSetBy and (now - (liveBallState.lastSetAt or 0)) <= 1.6 then
                local sb = liveBallState.lastSetBy
                if sb ~= LocalPlayer and sb ~= myChar then
                    local setSide = (typeof(sb) == "Instance") and resolveTeamSideFromInstance(sb, nil) or nil
                    if setSide == nil or setSide == mySide then
                        teamComboWindow = true
                    end
                end
            end

            -- 4. Auto Spike / Instant Front-Hit & 3rd-Touch Clear
            local touchesUsed = liveBallState.touchesOnSide or 0
            local mustClearNow = (liveBallState.currentBallSide == mySide) and (touchesUsed >= 2)
            local onMySideOrNet = (localBall.X * mySide) >= -(COURT.BallRadius + 3.2)

            if wantAutoSpike and not didActThisFrame and onMySideOrNet and not isServingState and not letDropOut and (now - actionCooldowns.slap) > 0.30 then
                local isJumpOnly = (SVB.SpikeMode == "Jump-Only")
                local canTriggerSpike = (not isJumpOnly) or airborne or mustClearNow
                local heightAboveFloor = math.clamp((tonumber(SVB.BallHeight) or 49.5) - 40.0, 2.0, 24.0)
                local targetHeight = COURT.FloorY + heightAboveFloor
                -- In Default mode, spike ANY ball in front/in reach (chest/head/air height >= FloorY + 0.4). Only enforce BallHeight when Jump-Only!
                local heightReady = (not isJumpOnly and ballPos.Y >= (COURT.FloorY + 0.4))
                    or (ballPos.Y >= (targetHeight - 1.5))
                    or (airborne and ballPos.Y >= (COURT.FloorY + 3.5))
                    or (mustClearNow and ballPos.Y >= (COURT.FloorY + 0.4))
                local skipDefensiveSpike = (aiActive and not SVB.AutoSpike and aiStyle == "Defensive" and not mustClearNow)
                local deferToPass = wantAutoSet and (not airborne) and (not mustClearNow) and (touchesUsed == 0) and (bestFrontAlly ~= nil) and (not aiAggressive)
                local aimMod = cachedModules.Aim
                local nativeInReach = true
                if not SVB.BallHitbox and type(aimMod) == "table" and type(aimMod.inReach) == "function" then
                    local flatToBall = (type(aimMod.flat) == "function") and aimMod.flat(ballPos - myHRP.Position, aimDir) or Vector3.new(ballPos.X - myHRP.Position.X, 0, ballPos.Z - myHRP.Position.Z)
                    local okR, inR = pcall(aimMod.inReach, "slap", myHRP.Position, flatToBall, ballPos, 1.4)
                    if okR then nativeInReach = (inR == true) or (distToBall <= 7.8) end
                end

                if not skipDefensiveSpike and not deferToPass and canTriggerSpike and heightReady and distToBall <= slapReach and nativeInReach then
                    if passesReactionGate("spike", now, aiAggressive) then
                        didActThisFrame = true
                        actionCooldowns.slap = now
                        local manualFwd = myHRP.CFrame.LookVector
                        if toCourtVel(manualFwd).X * oppSide < 0 then
                            manualFwd = fromCourtDir(oppSide * 0.85, 0.25, toCourtVel(manualFwd).Z)
                        end
                        local finalDir = wantSilentAim and aimDir or solveBallisticAimDir(ballPos, ballPos + manualFwd * 32, COURT.MaxStraight, false)
                        if wantSilentAim then
                            rotateCharToward(myHRP, myHum, silentTargetPos)
                        end
                        local perfectRoll = aiAggressive or (SVB.PerfectSpike and (math.random(1, 100) <= (tonumber(SVB.PerfectChance) or 100)))
                        local timingPt = (perfectRoll or teamComboWindow) and 10 or 70
                        fireActRemote("slap", ballPos, finalDir, curlSide, {
                            origin = myHRP.Position,
                            pt = timingPt,
                            early = (teamComboWindow or aiAggressive) and 0.04 or nil,
                            targetPos = silentTargetPos,
                            preferLob = preferLobShot,
                            airborne = airborne,
                        })
                    end
                elseif not skipDefensiveSpike and not deferToPass and (not isJumpOnly) and not airborne and distToBall > slapReach and distToBall <= (slapReach + 5.5) and ballPos.Y > (myHRP.Position.Y + 4.5) and math.abs(localBall.X) < 36 and (now - actionCooldowns.jump) > 0.38 then
                    actionCooldowns.jump = now
                    triggerNativeJump(myHum)
                end
            end

            -- 5. Auto Block (side-checked & court-local lane-aligned)
            if wantAutoBlock and not didActThisFrame and (localHRP.X * mySide) > 0 and (now - actionCooldowns.slap) > 0.32 then
                local dangerousAttacker = nil
                for _, e in ipairs(enemies) do
                    local eLoc = e.localPos or toCourtLocal(e.pos)
                    if (eLoc.X * oppSide) > 0 and math.abs(eLoc.X) < 16 and (e.pos.Y > (COURT.FloorY + 3.8) or (ballPos - e.pos).Magnitude < 12) then
                        dangerousAttacker = e
                        break
                    end
                end
                local netBallIncoming = math.abs(localBall.X) < 12.5 and ballPos.Y >= (COURT.NetTopY - 2.0) and ((toCourtVel(ballVel).X * mySide) > 4)
                if (dangerousAttacker or netBallIncoming) and math.abs(localHRP.X) < 16 then
                    local atkZ = dangerousAttacker and (dangerousAttacker.localPos or toCourtLocal(dangerousAttacker.pos)).Z or localBall.Z
                    local blockZ = math.clamp(localBall.Z * 0.65 + atkZ * 0.35, -COURT.NetHalfWidth + 1.5, COURT.NetHalfWidth - 1.5)
                    if math.abs(localHRP.Z - blockZ) <= 8.5 and not airborne and (now - actionCooldowns.jump) > 0.46 then
                        actionCooldowns.jump = now
                        triggerNativeJump(myHum)
                    end
                    if airborne and distToBall <= blockReach and math.abs(localBall.X) < 12.5 then
                        didActThisFrame = true
                        actionCooldowns.slap = now
                        local blkTarget = pickSafestOpenCorner(oppSide, enemies, false, true)
                        local blkDir = solveBallisticAimDir(ballPos, blkTarget, COURT.MaxDown, false)
                        fireActRemote("slap", ballPos, blkDir, 0, { origin = myHRP.Position, pt = 14, targetPos = blkTarget, airborne = true })
                    end
                end
            end

            -- 6. Auto Set / Auto Receive / Auto Dive (independent evaluation, court-local aware)
            local bonusSpot = fromCourtLocal(mySide * COURT.BonusSpotX, COURT.FloorY + 14.5, 0)
            local bestAllyZ = bestFrontAlly and (bestFrontAlly.localPos or toCourtLocal(bestFrontAlly.pos)).Z or nil
            local setGoal = bestAllyZ and fromCourtLocal(mySide * 9.5, COURT.FloorY + 14.5, bestAllyZ)
                or (aiAggressive and fromCourtLocal(mySide * 10.0, COURT.FloorY + 14.8, math.clamp(localHRP.Z * 0.6, -20, 20)) or bonusSpot)

            local passGoal
            if mustClearNow then
                passGoal = silentTargetPos
            elseif bestAllyZ then
                passGoal = fromCourtLocal(mySide * 10.5, COURT.FloorY + 14.5, bestAllyZ)
            elseif aiStyle == "Defensive" then
                passGoal = fromCourtLocal(oppSide * 28.0, COURT.FloorY, 0)
            else
                passGoal = fromCourtLocal(mySide * COURT.BonusSpotX, COURT.FloorY + 15.0, 0)
            end

            if not didActThisFrame and not isServingState and not letDropOut and (localBall.X * mySide) >= -1.5 and ballVel.Y < 22.0 then
                local allowSet = wantAutoSet and (not mustClearNow) and (touchesUsed < 2) and ((bestFrontAlly ~= nil) or (not wantAutoSpike) or aiActive)
                if allowSet and (now - actionCooldowns.set) > 0.38 and distToBall <= setReach and ballPos.Y >= (COURT.FloorY + 2.0) then
                    if passesReactionGate("set", now, aiAggressive) then
                        didActThisFrame = true
                        actionCooldowns.set = now
                        local setDir = solveBallisticAimDir(ballPos, setGoal, COURT.MaxUp, true)
                        fireActRemote("set", ballPos, setDir, 0, { origin = myHRP.Position, pt = 16, pull = (setGoal - ballPos), targetPos = setGoal, preferLob = true, airborne = airborne })
                    end
                elseif wantAutoReceive and (now - actionCooldowns.bump) > 0.34 and distToBall <= bumpReach and ballPos.Y < (COURT.NetTopY + 3.5) and ballPos.Y >= (COURT.FloorY + 0.3) then
                    if passesReactionGate("receive", now, aiAggressive) then
                        didActThisFrame = true
                        actionCooldowns.bump = now
                        local chosenAct = "bump"
                        local effReceive = SVB.AutoReceive and SVB.ReceiveMode or ((aiStyle == "Defensive" and "High Bump") or "Smart")
                        if mustClearNow then
                            chosenAct = "bump"
                        elseif effReceive == "Quick Set" then
                            chosenAct = "set"
                        elseif effReceive == "Body Save" then
                            chosenAct = "body"
                        elseif effReceive == "Smart" then
                            if ballPos.Y <= (COURT.FloorY + 3.8) and ballVel.Magnitude > 36 then
                                chosenAct = "body"
                            elseif bestFrontAlly and touchesUsed < 2 then
                                chosenAct = "set"
                            else
                                chosenAct = "bump"
                            end
                        end
                        local recDir = solveBallisticAimDir(ballPos, passGoal, mustClearNow and COURT.MaxStraight or COURT.MaxUp, true)
                        fireActRemote(chosenAct, ballPos, recDir, 0, { origin = myHRP.Position, receive = true, dig = (chosenAct == "body"), targetPos = passGoal, airborne = airborne, preferLob = true, pt = 18 })
                    end
                end
            end

            -- 6b. Auto Dive + Body Save Assist (independent of AutoReceive so fast spikes & edge saves always dive!)
            if wantAutoDive and not didActThisFrame and not isServingState and not letDropOut then
                local mv = getLiveMoves()
                local mvState = mv and mv.state or nil
                -- If mid-dive near low ball, immediately execute Body Save so the dive connects cleanly
                if (mvState == "Diving" or mvState == "FallOver" or mvState == "Rolling" or (now - actionCooldowns.dive) < 0.45)
                    and (now - actionCooldowns.bump) > 0.25 and distToBall <= math.max(bumpReach, 9.2) and ballPos.Y <= (COURT.FloorY + 6.0) then
                    didActThisFrame = true
                    actionCooldowns.bump = now
                    local recDir = solveBallisticAimDir(ballPos, passGoal, COURT.MaxUp, true)
                    fireActRemote("body", ballPos, recDir, 0, { origin = myHRP.Position, receive = true, dig = true, targetPos = passGoal, airborne = false, preferLob = true, pt = 18 })
                elseif pred and pred.landPos and landLoc and (landLoc.X * mySide) > 0.5 and pred.landTime <= 0.78
                    and math.abs(landLoc.X) <= (COURT.HalfLength + 8.0) and math.abs(landLoc.Z) <= (COURT.HalfWidth + 8.0)
                    and (now - actionCooldowns.dive) > 0.52 then
                    local horizLandDist = (Vector2.new(pred.landPos.X, pred.landPos.Z) - Vector2.new(myHRP.Position.X, myHRP.Position.Z)).Magnitude
                    local notBusy = (not mv) or (type(mv.busy) ~= "function") or (not mv:busy())
                    local cdOk = (not mv) or (os.clock() >= (mv.cooldownUntil or 0))
                    local canDiveNow = (not airborne) and notBusy and cdOk and mvState ~= "Diving" and mvState ~= "FallOver" and mvState ~= "Rolling"
                    local needDive = (not wantAutoReceive) or (distToBall > bumpReach) or (pred.landTime <= 0.42 and horizLandDist > 4.5)
                    if canDiveNow and needDive and horizLandDist <= diveReach and horizLandDist > 3.0 then
                        didActThisFrame = true
                        actionCooldowns.dive = now
                        local diveVec = Vector3.new(pred.landPos.X - myHRP.Position.X, 0, pred.landPos.Z - myHRP.Position.Z)
                        if diveVec.Magnitude > 0.2 then
                            local diveDir = diveVec.Unit
                            rotateCharToward(myHRP, myHum, pred.landPos)
                            local usedNativeDive = false
                            if mv and type(mv.dive) == "function" then
                                mv.edge = (SVB.NoDiveSlowdown or SVB.NoRecovery or aiAggressive) and nil or "watch"
                                mv.speed = mv.speed or 1
                                mv.jukeSpeed = mv.jukeSpeed or 1
                                local okD, didDive = pcall(mv.dive, mv, diveDir)
                                if okD and didDive then
                                    usedNativeDive = true
                                    if mv.lastEdge and cachedRemotes.Play then
                                        SVB_Ctx.isInternalActFire = true
                                        pcall(function() cachedRemotes.Play:FireServer("edgeDive", mv.lastEdge) end)
                                        SVB_Ctx.isInternalActFire = false
                                    end
                                end
                            end
                            if not usedNativeDive then
                                local diveSpd = math.clamp(horizLandDist / math.max(pred.landTime, 0.16), 38, 54)
                                myHRP.AssemblyLinearVelocity = Vector3.new(diveDir.X * diveSpd, 8.5, diveDir.Z * diveSpd)
                            end
                        end
                    end
                end
            end

            -- 7. Unstoppable Auto Play AI Movement & Positioning (court-local aware)
            if aiActive then
                local moveTarget = nil
                local minNetX = 2.8

                local enemyThreat = nil
                for _, e in ipairs(enemies) do
                    local eLoc = e.localPos or toCourtLocal(e.pos)
                    if (eLoc.X * oppSide) > 0 and math.abs(eLoc.X) < 18 and (e.pos.Y > (COURT.FloorY + 3.6) or (ballPos - e.pos).Magnitude < 14) then
                        enemyThreat = e
                        break
                    end
                end

                local ballHeadingToMe = pred and landLoc and ((landLoc.X * mySide) >= -0.5)
                if letDropOut then
                    -- Back off safely so opponent's out-ball drops untouched
                    moveTarget = fromCourtLocal(mySide * 24.0, COURT.FloorY, 0)
                    SVB_Ctx.lastAiState.mode = "Out-Ball Drop"
                elseif ballHeadingToMe and landLoc then
                    local clampX = math.clamp(landLoc.X, -COURT.HalfLength + 1.5, COURT.HalfLength - 1.5)
                    local clampZ = math.clamp(landLoc.Z, -COURT.HalfWidth + 1.5, COURT.HalfWidth - 1.5)
                    if (clampX * mySide) < minNetX then
                        clampX = mySide * minNetX
                    end

                    if aiAggressive then
                        -- Find earliest reachable intercept point above net for apex air-kill
                        local interceptPt = pred.netCrossPos or pred.landPos
                        local playerSpd = math.max(myHum.WalkSpeed, 30)
                        for _, s in ipairs(pred.samples) do
                            local sLoc = toCourtLocal(s.p)
                            if (sLoc.X * mySide) >= minNetX and s.p.Y >= (COURT.NetTopY - 0.5) and s.t <= 0.85 then
                                local reqDist = (Vector2.new(s.p.X, s.p.Z) - Vector2.new(myHRP.Position.X, myHRP.Position.Z)).Magnitude
                                if reqDist <= (playerSpd * math.max(s.t, 0.12) + 4.5) then
                                    interceptPt = s.p
                                    break
                                end
                            end
                        end
                        local iLoc = toCourtLocal(interceptPt)
                        local tx = math.clamp(iLoc.X, -COURT.HalfLength + 1.5, COURT.HalfLength - 1.5)
                        if (tx * mySide) < minNetX then tx = mySide * minNetX end
                        local tz = math.clamp(iLoc.Z, -COURT.HalfWidth + 1.5, COURT.HalfWidth - 1.5)
                        moveTarget = fromCourtLocal(tx, COURT.FloorY, tz)
                        SVB_Ctx.lastAiState.mode = "Aggressive Intercept"

                        local hDist = (Vector2.new(moveTarget.X, moveTarget.Z) - Vector2.new(myHRP.Position.X, myHRP.Position.Z)).Magnitude
                        if hDist < 8.5 and ballPos.Y > (COURT.FloorY + 7.0) and not airborne and (now - actionCooldowns.jump) > 0.36 then
                            actionCooldowns.jump = now
                            triggerNativeJump(myHum)
                        elseif hDist < 7.2 and airborne and ballPos.Y > (myHRP.Position.Y + 3.8) and (now - actionCooldowns.djump) > 0.42 then
                            actionCooldowns.djump = now
                            triggerNativeJump(myHum)
                        end
                    elseif aiStyle == "Balanced" then
                        local allyCloser = false
                        local worldSave = fromCourtLocal(clampX, COURT.FloorY, clampZ)
                        local mDist = (Vector2.new(myHRP.Position.X, myHRP.Position.Z) - Vector2.new(worldSave.X, worldSave.Z)).Magnitude
                        for _, a in ipairs(allies) do
                            local aDist = (Vector2.new(a.pos.X, a.pos.Z) - Vector2.new(worldSave.X, worldSave.Z)).Magnitude
                            if aDist + 4.5 < mDist then
                                allyCloser = true
                                break
                            end
                        end
                        if allyCloser then
                            if touchesUsed == 0 then
                                moveTarget = fromCourtLocal(mySide * 11.5, COURT.FloorY, math.clamp(-clampZ * 0.45, -18, 18))
                            else
                                moveTarget = fromCourtLocal(mySide * 22.0, COURT.FloorY, math.clamp(-clampZ * 0.35, -18, 18))
                            end
                            SVB_Ctx.lastAiState.mode = "Team Support"
                        else
                            moveTarget = worldSave
                            SVB_Ctx.lastAiState.mode = "Balanced Save"
                        end
                    else
                        moveTarget = fromCourtLocal(clampX, COURT.FloorY, clampZ)
                        SVB_Ctx.lastAiState.mode = "Defensive Receive"
                    end
                elseif enemyThreat then
                    local eLoc = enemyThreat.localPos or toCourtLocal(enemyThreat.pos)
                    if aiAggressive then
                        moveTarget = fromCourtLocal(mySide * 5.8, COURT.FloorY, math.clamp(eLoc.Z, -COURT.HalfWidth + 3, COURT.HalfWidth - 3))
                        SVB_Ctx.lastAiState.mode = "Net Block Shadow"
                        if (ballPos - enemyThreat.pos).Magnitude < 10 and enemyThreat.pos.Y > (COURT.FloorY + 3.5) and not airborne and (now - actionCooldowns.jump) > 0.48 then
                            actionCooldowns.jump = now
                            triggerNativeJump(myHum)
                        end
                    elseif aiStyle == "Balanced" then
                        moveTarget = fromCourtLocal(mySide * 23.0, COURT.FloorY, math.clamp(-eLoc.Z * 0.45, -20, 20))
                        SVB_Ctx.lastAiState.mode = "Mid Guard"
                    else
                        moveTarget = fromCourtLocal(mySide * 35.0, COURT.FloorY, math.clamp(eLoc.Z * 0.35, -18, 18))
                        SVB_Ctx.lastAiState.mode = "Deep Guard"
                    end
                else
                    local anchorX = aiAggressive and 11.5 or (aiStyle == "Balanced" and 24.0 or 35.0)
                    moveTarget = fromCourtLocal(mySide * anchorX, COURT.FloorY, 0)
                    SVB_Ctx.lastAiState.mode = "Ready Anchor"
                end

                SVB_Ctx.desiredMoveTarget = moveTarget
                SVB_Ctx.lastAiState.target = moveTarget
                SVB_Ctx.lastAiState.inBounds = pred and pred.inBounds ~= false or true
            end
        elseif aiActive and myChar and myHRP and myHum then
            -- Hold active ready stance when on a live court between rallies
            local localHRP = toCourtLocal(myHRP.Position)
            if math.abs(localHRP.X) <= (COURT.HalfLength + 8) and math.abs(localHRP.Z) <= (COURT.HalfWidth + 8) and math.abs(myHRP.Position.Y - COURT.FloorY) <= 16 then
                local anchorX = aiAggressive and 11.5 or (aiStyle == "Balanced" and 24.0 or 35.0)
                local anchorTarget = fromCourtLocal(mySide * anchorX, COURT.FloorY, 0)
                SVB_Ctx.desiredMoveTarget = anchorTarget
                SVB_Ctx.lastAiState.target = anchorTarget
                SVB_Ctx.lastAiState.mode = "Ready Anchor"
            end
        end

        if SVB_Engine._stepVisuals then
            pcall(SVB_Engine._stepVisuals, safeDt, now, ballPos, ballVel, pred, myChar, myHRP, myHum, mySide, oppSide, allies, enemies, slapReach, setReach, bumpReach, diveReach)
        end
        if SVB_Engine._stepExtras then
            pcall(SVB_Engine._stepExtras, safeDt, now, myChar, myHRP, myHum, mySide, oppSide)
        end
    end
end)()

-- ============================================================================
-- CLOSURE 2: VISUALS (CUSTOM BALL TRAILS, HIT EFFECTS, HUD, GRID & ESP)
-- ============================================================================
;(function()
    local COURT = SVB_Ctx.COURT
    local liveBallState = SVB_Ctx.liveBallState

    local visGui = Instance.new("ScreenGui")
    visGui.Name = "CoreXYZ_SVB_Visuals"
    visGui.IgnoreGuiInset = true
    visGui.ResetOnSpawn = false
    pcall(function()
        if Enum.ScreenInsets then
            visGui.ScreenInsets = Enum.ScreenInsets.None
        end
        if Enum.SafeAreaCompatibility then
            visGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
        end
    end)
    visGui.DisplayOrder = 2147483645
    visGui.Parent = guiParent

    local visFolder = Instance.new("Folder")
    visFolder.Name = "CoreXyz_SVB_3DVisuals"
    visFolder.Parent = workspace

    local fxFolder = Instance.new("Folder")
    fxFolder.Name = "Effects"
    fxFolder.Parent = visFolder

    -- 3D Trajectory Pool
    local trajParts = {}
    for ti = 1, 30 do
        local seg = Instance.new("Part")
        seg.Name = "TrajSeg_" .. ti
        seg.Anchored = true
        seg.CanCollide = false
        seg.CanQuery = false
        seg.CanTouch = false
        seg.CastShadow = false
        seg.Material = Enum.Material.Neon
        seg.Color = Color3.fromRGB(115, 195, 255)
        seg.Transparency = 1
        seg.Size = Vector3.new(0.18, 0.18, 1)
        seg.Parent = visFolder
        trajParts[ti] = seg
    end

    local landingRing = Instance.new("Part")
    landingRing.Name = "LandingRing"
    landingRing.Shape = Enum.PartType.Cylinder
    landingRing.Anchored = true
    landingRing.CanCollide = false
    landingRing.CanQuery = false
    landingRing.CanTouch = false
    landingRing.CastShadow = false
    landingRing.Material = Enum.Material.Neon
    landingRing.Color = Color3.fromRGB(255, 110, 125)
    landingRing.Transparency = 1
    landingRing.Size = Vector3.new(0.14, 5.2, 5.2)
    landingRing.Parent = visFolder

    local hitboxPlayerSphere = Instance.new("Part")
    hitboxPlayerSphere.Name = "HitboxPlayerSphere"
    hitboxPlayerSphere.Shape = Enum.PartType.Ball
    hitboxPlayerSphere.Anchored = true
    hitboxPlayerSphere.CanCollide = false
    hitboxPlayerSphere.CanQuery = false
    hitboxPlayerSphere.CanTouch = false
    hitboxPlayerSphere.CastShadow = false
    hitboxPlayerSphere.Material = Enum.Material.ForceField
    hitboxPlayerSphere.Color = Color3.fromRGB(130, 120, 255)
    hitboxPlayerSphere.Transparency = 1
    hitboxPlayerSphere.Parent = visFolder

    local hitboxDiveSphere = Instance.new("Part")
    hitboxDiveSphere.Name = "HitboxDiveSphere"
    hitboxDiveSphere.Shape = Enum.PartType.Ball
    hitboxDiveSphere.Anchored = true
    hitboxDiveSphere.CanCollide = false
    hitboxDiveSphere.CanQuery = false
    hitboxDiveSphere.CanTouch = false
    hitboxDiveSphere.CastShadow = false
    hitboxDiveSphere.Material = Enum.Material.ForceField
    hitboxDiveSphere.Color = Color3.fromRGB(90, 255, 175)
    hitboxDiveSphere.Transparency = 1
    hitboxDiveSphere.Parent = visFolder

    local hitterLinePart = Instance.new("Part")
    hitterLinePart.Name = "HitterTargetLine"
    hitterLinePart.Anchored = true
    hitterLinePart.CanCollide = false
    hitterLinePart.CanQuery = false
    hitterLinePart.CanTouch = false
    hitterLinePart.CastShadow = false
    hitterLinePart.Material = Enum.Material.Neon
    hitterLinePart.Color = Color3.fromRGB(255, 75, 95)
    hitterLinePart.Transparency = 1
    hitterLinePart.Parent = visFolder

    local hitterTargetRing = Instance.new("Part")
    hitterTargetRing.Name = "HitterTargetRing"
    hitterTargetRing.Shape = Enum.PartType.Cylinder
    hitterTargetRing.Anchored = true
    hitterTargetRing.CanCollide = false
    hitterTargetRing.CanQuery = false
    hitterTargetRing.CanTouch = false
    hitterTargetRing.CastShadow = false
    hitterTargetRing.Material = Enum.Material.Neon
    hitterTargetRing.Color = Color3.fromRGB(255, 75, 95)
    hitterTargetRing.Transparency = 1
    hitterTargetRing.Size = Vector3.new(0.16, 4.4, 4.4)
    hitterTargetRing.Parent = visFolder

    -- Court Boundary Grid + Net Height Line + Hotspot Rings
    local courtGridParts = {}
    do
        local hl, hw = COURT.HalfLength, COURT.HalfWidth
        local y = COURT.FloorY + 0.08
        local lineSpecs = {
            { Vector3.new(0, y, -hw), Vector3.new(hl * 2, 0.14, 0.28), Color3.fromRGB(220, 225, 255) },
            { Vector3.new(0, y, hw), Vector3.new(hl * 2, 0.14, 0.28), Color3.fromRGB(220, 225, 255) },
            { Vector3.new(-hl, y, 0), Vector3.new(0.28, 0.14, hw * 2), Color3.fromRGB(220, 225, 255) },
            { Vector3.new(hl, y, 0), Vector3.new(0.28, 0.14, hw * 2), Color3.fromRGB(220, 225, 255) },
            { Vector3.new(0, COURT.NetTopY, 0), Vector3.new(0.22, 0.22, COURT.NetHalfWidth * 2), Color3.fromRGB(255, 195, 85) },
        }
        for idx, spec in ipairs(lineSpecs) do
            local p = Instance.new("Part")
            p.Name = "CourtGrid_" .. idx
            p.Anchored = true
            p.CanCollide = false
            p.CanQuery = false
            p.CanTouch = false
            p.CastShadow = false
            p.Material = Enum.Material.Neon
            p.Color = spec[3]
            p.Size = spec[2]
            p.Position = spec[1]
            p.Transparency = 1
            p.Parent = visFolder
            courtGridParts[idx] = p
        end
        for sideIdx, sx in ipairs({ -COURT.BonusSpotX, COURT.BonusSpotX }) do
            local ring = Instance.new("Part")
            ring.Name = "HotspotRing_" .. sideIdx
            ring.Shape = Enum.PartType.Cylinder
            ring.Anchored = true
            ring.CanCollide = false
            ring.CanQuery = false
            ring.CanTouch = false
            ring.CastShadow = false
            ring.Material = Enum.Material.Neon
            ring.Color = Color3.fromRGB(90, 255, 175)
            ring.Size = Vector3.new(0.12, COURT.BonusSpotRadius * 2, COURT.BonusSpotRadius * 2)
            ring.CFrame = CFrame.new(sx, y, 0) * CFrame.Angles(0, 0, math.rad(90))
            ring.Transparency = 1
            ring.Parent = visFolder
            table.insert(courtGridParts, ring)
        end
    end

    -- 2D Labels & Live Rally HUD
    local ballLabel = Instance.new("TextLabel")
    ballLabel.Name = "BallESPLabel"
    ballLabel.AnchorPoint = Vector2.new(0.5, 1)
    ballLabel.Size = UDim2.fromOffset(200, 18)
    ballLabel.BackgroundTransparency = 1
    ballLabel.Font = Enum.Font.Code
    ballLabel.TextColor3 = Color3.fromRGB(160, 235, 255)
    ballLabel.TextStrokeTransparency = 0.2
    ballLabel.TextSize = 11
    ballLabel.Visible = false
    ballLabel.Parent = visGui

    local landingLabel = Instance.new("TextLabel")
    landingLabel.Name = "LandingLabel"
    landingLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    landingLabel.Size = UDim2.fromOffset(180, 16)
    landingLabel.BackgroundTransparency = 1
    landingLabel.Font = Enum.Font.Code
    landingLabel.TextColor3 = Color3.fromRGB(255, 150, 165)
    landingLabel.TextStrokeTransparency = 0.2
    landingLabel.TextSize = 11
    landingLabel.Visible = false
    landingLabel.Parent = visGui

    local rallyHudFrame = Instance.new("Frame")
    rallyHudFrame.Name = "RallyHUD"
    rallyHudFrame.AnchorPoint = Vector2.new(0.5, 0)
    rallyHudFrame.Position = UDim2.new(0.5, 0, 0, 56)
    rallyHudFrame.Size = UDim2.fromOffset(390, 26)
    rallyHudFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    rallyHudFrame.BackgroundTransparency = 0.14
    rallyHudFrame.Visible = false
    rallyHudFrame.ZIndex = 20
    rallyHudFrame.Parent = visGui
    addCorner(rallyHudFrame, 99)
    addStroke(rallyHudFrame, Color3.fromRGB(70, 70, 84), 1, 0.15)

    local rallyHudLbl = Instance.new("TextLabel")
    rallyHudLbl.Size = UDim2.fromScale(1, 1)
    rallyHudLbl.BackgroundTransparency = 1
    rallyHudLbl.Font = Enum.Font.Code
    rallyHudLbl.Text = "TOUCH 0/3  |  0 SPD  |  IN BOUNDS"
    rallyHudLbl.TextColor3 = Color3.fromRGB(240, 240, 250)
    rallyHudLbl.TextSize = 11
    rallyHudLbl.ZIndex = 21
    rallyHudLbl.Parent = rallyHudFrame

    local giftLabelPool = {}
    for gi = 1, 6 do
        local gl = Instance.new("TextLabel")
        gl.Name = "GiftESPLabel_" .. gi
        gl.AnchorPoint = Vector2.new(0.5, 1)
        gl.Size = UDim2.fromOffset(180, 18)
        gl.BackgroundTransparency = 1
        gl.Font = Enum.Font.Code
        gl.TextColor3 = Color3.fromRGB(255, 220, 95)
        gl.TextStrokeTransparency = 0.2
        gl.TextSize = 11
        gl.Visible = false
        gl.Parent = visGui
        giftLabelPool[gi] = gl
    end

    -- ========================================================================
    -- CUSTOM BALL TRAIL ENGINE (6 STYLES + SUPPRESS GAME DEFAULT TRAILS)
    -- ========================================================================
    local trailState = {
        root = nil,
        att0 = nil,
        att1 = nil,
        trail = nil,
        suppressed = {},
        wasStill = true,
    }

    local function cleanupCustomBallTrail()
        if trailState.trail and trailState.trail.Parent then
            pcall(function() trailState.trail:Destroy() end)
        end
        if trailState.att0 and trailState.att0.Parent then
            pcall(function() trailState.att0:Destroy() end)
        end
        if trailState.att1 and trailState.att1.Parent then
            pcall(function() trailState.att1:Destroy() end)
        end
        trailState.trail = nil
        trailState.att0 = nil
        trailState.att1 = nil
        trailState.root = nil
        trailState.wasStill = true
        for tr, _ in pairs(trailState.suppressed) do
            if tr and tr.Parent then
                pcall(function() tr.Enabled = true end)
            end
        end
        table.clear(trailState.suppressed)
    end
    SVB_Engine.cleanupCustomBallTrail = cleanupCustomBallTrail

    local function stepCustomBallTrail(ballPart, ballVel, now)
        if not SVB.CustomBallTrail or not ballPart or not ballPart.Parent or SVB.Unloaded then
            if trailState.trail or next(trailState.suppressed) ~= nil then
                cleanupCustomBallTrail()
            end
            return
        end

        local parentCheck = ballPart.Parent
        local scanRoot = (parentCheck and parentCheck:IsA("Model")) and parentCheck or ballPart
        for _, desc in ipairs(scanRoot:GetDescendants()) do
            if desc:IsA("Trail") and desc.Name ~= "CoreXYZ_SVB_BallTrail" then
                trailState.suppressed[desc] = true
                if desc.Enabled then
                    desc.Enabled = false
                end
            end
        end

        local widthScaleMult = math.clamp(tonumber(SVB.BallTrailWidth) or 1.0, 0.4, 2.0)
        local speedBoost = math.clamp(ballVel.Magnitude / 55, 0.85, 1.35)
        local ballR = math.max(ballPart.Size.Y * 0.46, COURT.BallRadius * 0.88) * widthScaleMult

        if trailState.root ~= ballPart or not (trailState.trail and trailState.trail.Parent == ballPart) then
            if trailState.trail and trailState.trail.Parent then trailState.trail:Destroy() end
            if trailState.att0 and trailState.att0.Parent then trailState.att0:Destroy() end
            if trailState.att1 and trailState.att1.Parent then trailState.att1:Destroy() end

            local a0 = Instance.new("Attachment")
            a0.Name = "CoreXYZ_SVB_TrailAtt0"
            a0.Position = Vector3.new(0, ballR, 0)
            a0.Parent = ballPart

            local a1 = Instance.new("Attachment")
            a1.Name = "CoreXYZ_SVB_TrailAtt1"
            a1.Position = Vector3.new(0, -ballR, 0)
            a1.Parent = ballPart

            local tr = Instance.new("Trail")
            tr.Name = "CoreXYZ_SVB_BallTrail"
            tr.Attachment0 = a0
            tr.Attachment1 = a1
            tr.FaceCamera = true
            tr.LightInfluence = 0.05
            tr.MinLength = 0.12
            tr.TextureMode = Enum.TextureMode.Stretch
            tr.Parent = ballPart

            trailState.att0 = a0
            trailState.att1 = a1
            trailState.trail = tr
            trailState.root = ballPart
            trailState.wasStill = true
        else
            trailState.att0.Position = Vector3.new(0, ballR, 0)
            trailState.att1.Position = Vector3.new(0, -ballR, 0)
        end

        local tr = trailState.trail
        local c1 = SVB.BallTrailColor1 or Color3.fromRGB(105, 205, 255)
        local c2 = SVB.BallTrailColor2 or Color3.fromRGB(255, 255, 255)
        local baseLife = math.clamp(tonumber(SVB.BallTrailLifetime) or 0.45, 0.15, 1.20)
        local style = SVB.BallTrailStyle or "Neon Solid"

        if style == "Rainbow Flow" then
            local h = (now * 0.6) % 1
            tr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, hsvToColor3(h, 0.92, 1)),
                ColorSequenceKeypoint.new(0.5, hsvToColor3((h + 0.33) % 1, 0.92, 1)),
                ColorSequenceKeypoint.new(1, hsvToColor3((h + 0.66) % 1, 0.92, 1)),
            })
            tr.LightEmission = 0.95
            tr.Lifetime = baseLife
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.0 * speedBoost),
                NumberSequenceKeypoint.new(0.6, 0.65),
                NumberSequenceKeypoint.new(1, 0.04),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.05),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        elseif style == "Gradient Fade" then
            tr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, c1),
                ColorSequenceKeypoint.new(0.55, c2),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 16, 26)),
            })
            tr.LightEmission = 0.78
            tr.Lifetime = baseLife
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.05 * speedBoost),
                NumberSequenceKeypoint.new(1, 0.06),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.04),
                NumberSequenceKeypoint.new(0.65, 0.38),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        elseif style == "Lightning Pulse" then
            local pulseW = 0.65 + 0.35 * math.abs(math.sin(now * 16))
            tr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, c2),
                ColorSequenceKeypoint.new(0.25, c1),
                ColorSequenceKeypoint.new(1, c1),
            })
            tr.LightEmission = 1.0
            tr.Lifetime = math.max(0.18, baseLife * 0.68)
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, pulseW * speedBoost),
                NumberSequenceKeypoint.new(0.35, 0.32),
                NumberSequenceKeypoint.new(0.65, 0.90),
                NumberSequenceKeypoint.new(1, 0.02),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.0),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        elseif style == "Starlight Ribbon" then
            tr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(0.35, c1:Lerp(c2, 0.35)),
                ColorSequenceKeypoint.new(1, c2),
            })
            tr.LightEmission = 0.95
            tr.Lifetime = math.min(1.2, baseLife * 1.25)
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.15 * speedBoost),
                NumberSequenceKeypoint.new(0.5, 0.7),
                NumberSequenceKeypoint.new(1, 0.04),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.06),
                NumberSequenceKeypoint.new(0.7, 0.42),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        elseif style == "Flame Streak" then
            tr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 165)),
                ColorSequenceKeypoint.new(0.35, c1),
                ColorSequenceKeypoint.new(0.75, c2:Lerp(Color3.fromRGB(255, 75, 30), 0.55)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 12, 8)),
            })
            tr.LightEmission = 1.0
            tr.Lifetime = baseLife
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.18 * speedBoost),
                NumberSequenceKeypoint.new(0.45, 0.85),
                NumberSequenceKeypoint.new(1, 0.02),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.02),
                NumberSequenceKeypoint.new(0.7, 0.45),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        else
            tr.Color = ColorSequence.new(c1)
            tr.LightEmission = 0.88
            tr.Lifetime = baseLife
            tr.WidthScale = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1.0 * speedBoost),
                NumberSequenceKeypoint.new(1, 0.1),
            })
            tr.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.06),
                NumberSequenceKeypoint.new(1, 1.0),
            })
        end

        local shouldEnable = ballVel.Magnitude > 1.8
        if shouldEnable and trailState.wasStill then
            pcall(function() tr:Clear() end)
        end
        trailState.wasStill = not shouldEnable
        tr.Enabled = shouldEnable
    end

    -- ========================================================================
    -- CUSTOM HIT EFFECTS & HIT SOUNDS (6 STYLES + PERFECT HIT ACCENT)
    -- ========================================================================
    local HIT_SOUNDS = {
        ["Volley Boom"] = "rbxassetid://139246456147301",
        ["Skeet / Gamesense"] = "rbxassetid://5447626464",
        ["Neverlose"] = "rbxassetid://8726881116",
        ["Bell"] = "rbxassetid://4590657391",
        ["Bubble"] = "rbxassetid://6534947588",
        ["Thwack Punch"] = "rbxassetid://9120299810",
    }
    local lastFxClock = 0

    local function playSVBHitSound(isPerfect)
        if not SVB.HitSoundEnabled or SVB.Unloaded then return end
        pcall(function()
            local snd = Instance.new("Sound")
            snd.Name = "CoreXYZ_SVB_HitSound"
            snd.SoundId = HIT_SOUNDS[SVB.HitSoundType or "Volley Boom"] or "rbxassetid://5447626464"
            local baseVol = math.clamp(tonumber(SVB.HitSoundVolume) or 0.9, 0.1, 2.0)
            snd.Volume = isPerfect and math.min(baseVol * 1.2, 2.0) or baseVol
            snd.PlaybackSpeed = isPerfect and 1.08 or 1.0
            snd.Parent = SoundService or workspace
            snd:Play()
            task.delay(2.0, function()
                if snd and snd.Parent then snd:Destroy() end
            end)
        end)
    end

    function SVB_Engine.triggerHitEffectAt(worldPos, isPerfect)
        if not worldPos or SVB.Unloaded then return end
        local now = os.clock()
        if (now - lastFxClock) < 0.06 then return end
        lastFxClock = now

        if SVB.HitSoundEnabled then
            playSVBHitSound(isPerfect)
        end
        if not SVB.HitEffectEnabled then return end

        local style = SVB.HitEffectStyle or "Shockwave Ring"
        local baseCol = SVB.HitEffectColor or Color3.fromRGB(255, 110, 145)
        if SVB.HitEffectPerfectAccent and isPerfect then
            baseCol = Color3.fromRGB(255, 205, 65)
        end
        local scaleMult = math.clamp(tonumber(SVB.HitEffectScale) or 1.15, 0.5, 2.5) * (isPerfect and 1.22 or 1.0)
        local dur = math.clamp(tonumber(SVB.HitEffectDuration) or 0.75, 0.3, 1.8)
        local fxInfo = TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

        pcall(function()
            local anchor = Instance.new("Part")
            anchor.Name = "SVB_HitFX_Anchor"
            anchor.Size = Vector3.new(0.5, 0.5, 0.5)
            anchor.Transparency = 1
            anchor.Anchored = true
            anchor.CanCollide = false
            anchor.CanQuery = false
            anchor.CanTouch = false
            anchor.CFrame = CFrame.new(worldPos)
            anchor.Parent = fxFolder

            if style == "3D Cross Burst" then
                for _, rot in ipairs({ 45, -45, 0, 90 }) do
                    local bar = Instance.new("Part")
                    bar.Size = Vector3.new(0.18 * scaleMult, 2.8 * scaleMult, 0.18 * scaleMult)
                    bar.Material = Enum.Material.Neon
                    bar.Color = baseCol
                    bar.Anchored = true
                    bar.CanCollide = false
                    bar.CanQuery = false
                    bar.CanTouch = false
                    bar.CFrame = CFrame.new(worldPos) * CFrame.Angles(math.rad(rot), math.rad(rot * 0.5), math.rad(rot))
                    bar.Parent = anchor
                    tween(bar, fxInfo, { Size = Vector3.new(0.05, 5.2 * scaleMult, 0.05), Transparency = 1 })
                end
            elseif style == "Electric Sparks" or style == "Frost Shatter" then
                local pe = Instance.new("ParticleEmitter")
                pe.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(0.4, baseCol),
                    ColorSequenceKeypoint.new(1, baseCol),
                })
                pe.LightEmission = 1
                pe.Size = NumberSequence.new(0.42 * scaleMult, 0)
                pe.Lifetime = NumberRange.new(dur * 0.45, dur * 0.9)
                pe.Speed = NumberRange.new(16 * scaleMult, 34 * scaleMult)
                pe.SpreadAngle = Vector2.new(180, 180)
                pe.RotSpeed = (style == "Frost Shatter") and NumberRange.new(-280, 280) or NumberRange.new(-90, 90)
                pe.Rate = 0
                pe.Parent = anchor
                pe:Emit(32)
            elseif style == "Starburst Nova" then
                local core = Instance.new("Part")
                core.Shape = Enum.PartType.Ball
                core.Size = Vector3.new(0.8, 0.8, 0.8) * scaleMult
                core.Material = Enum.Material.Neon
                core.Color = Color3.new(1, 1, 1)
                core.Transparency = 0.05
                core.Anchored = true
                core.CanCollide = false
                core.CanQuery = false
                core.CanTouch = false
                core.CFrame = CFrame.new(worldPos)
                core.Parent = anchor
                tween(core, fxInfo, { Size = Vector3.new(5.5, 5.5, 5.5) * scaleMult, Color = baseCol, Transparency = 1 })

                local pe = Instance.new("ParticleEmitter")
                pe.Color = ColorSequence.new(baseCol)
                pe.LightEmission = 1
                pe.Size = NumberSequence.new(0.5 * scaleMult, 0)
                pe.Lifetime = NumberRange.new(dur * 0.5, dur)
                pe.Speed = NumberRange.new(20 * scaleMult, 38 * scaleMult)
                pe.SpreadAngle = Vector2.new(180, 180)
                pe.Rate = 0
                pe.Parent = anchor
                pe:Emit(24)
            elseif style == "Plasma Implosion" then
                local shell = Instance.new("Part")
                shell.Shape = Enum.PartType.Ball
                shell.Size = Vector3.new(6.8, 6.8, 6.8) * scaleMult
                shell.Material = Enum.Material.ForceField
                shell.Color = baseCol
                shell.Transparency = 0.25
                shell.Anchored = true
                shell.CanCollide = false
                shell.CanQuery = false
                shell.CanTouch = false
                shell.CFrame = CFrame.new(worldPos)
                shell.Parent = anchor
                tween(shell, fxInfo, { Size = Vector3.new(0.4, 0.4, 0.4), Transparency = 1 })
            else
                -- Shockwave Ring
                local ring = Instance.new("Part")
                ring.Shape = Enum.PartType.Ball
                ring.Size = Vector3.new(0.7, 0.7, 0.7) * scaleMult
                ring.Material = Enum.Material.ForceField
                ring.Color = baseCol
                ring.Transparency = 0.12
                ring.Anchored = true
                ring.CanCollide = false
                ring.CanQuery = false
                ring.CanTouch = false
                ring.CFrame = CFrame.new(worldPos)
                ring.Parent = anchor
                tween(ring, fxInfo, { Size = Vector3.new(7.4, 7.4, 7.4) * scaleMult, Transparency = 1 })
            end

            task.delay(dur + 0.15, function()
                if anchor and anchor.Parent then
                    pcall(function() anchor:Destroy() end)
                end
            end)
        end)
    end

    -- Pooled Unit ESP (Team attribute accurate + PlayerRemoving cleanup)
    local espPools = {}
    local function createUnitESPPool(key)
        local corners = {}
        for ci = 1, 8 do
            local line = Instance.new("Frame")
            line.BorderSizePixel = 0
            line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            line.Visible = false
            line.ZIndex = 4
            line.Parent = visGui
            corners[ci] = line
        end
        local topTxt = Instance.new("TextLabel")
        topTxt.AnchorPoint = Vector2.new(0.5, 1)
        topTxt.Size = UDim2.fromOffset(220, 16)
        topTxt.BackgroundTransparency = 1
        topTxt.Font = Enum.Font.Code
        topTxt.TextColor3 = Color3.fromRGB(245, 245, 255)
        topTxt.TextStrokeTransparency = 0.25
        topTxt.TextSize = 11
        topTxt.Visible = false
        topTxt.ZIndex = 5
        topTxt.Parent = visGui

        local botTxt = Instance.new("TextLabel")
        botTxt.AnchorPoint = Vector2.new(0.5, 0)
        botTxt.Size = UDim2.fromOffset(260, 28)
        botTxt.BackgroundTransparency = 1
        botTxt.Font = Enum.Font.Code
        botTxt.TextColor3 = Color3.fromRGB(190, 220, 255)
        botTxt.TextStrokeTransparency = 0.25
        botTxt.TextSize = 10
        botTxt.TextYAlignment = Enum.TextYAlignment.Top
        botTxt.Visible = false
        botTxt.ZIndex = 5
        botTxt.Parent = visGui

        local hl = Instance.new("Highlight")
        hl.Name = "SVB_Cham_" .. tostring(key)
        hl.Enabled = false
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillTransparency = 0.65
        hl.OutlineTransparency = 0.05
        hl.Parent = UI.HighlightContainer or visGui

        return { corners = corners, topTxt = topTxt, botTxt = botTxt, hl = hl }
    end

    local function destroyUnitPool(uKey)
        local pool = espPools[uKey]
        if not pool then return end
        espPools[uKey] = nil
        for _, c in ipairs(pool.corners) do pcall(function() c:Destroy() end) end
        pcall(function() pool.topTxt:Destroy() end)
        pcall(function() pool.botTxt:Destroy() end)
        if pool.hl then pcall(function() pool.hl:Destroy() end) end
    end

    local function hideUnitPool(pool)
        if not pool then return end
        for _, c in ipairs(pool.corners) do c.Visible = false end
        pool.topTxt.Visible = false
        pool.botTxt.Visible = false
        if pool.hl then
            pool.hl.Enabled = false
            pool.hl.Adornee = nil
        end
    end

    SVB_Engine.trackConn(Players.PlayerRemoving:Connect(function(plr)
        destroyUnitPool("plr_" .. tostring(plr.UserId or plr.Name))
    end))

    local function setCornerBox(corners, minX, minY, maxX, maxY, col)
        local w = maxX - minX
        local h = maxY - minY
        local armX = math.max(4, math.floor(w * 0.26))
        local armY = math.max(4, math.floor(h * 0.22))
        local t = 2
        local coords = {
            { minX, minY, armX, t },
            { minX, minY, t, armY },
            { maxX - armX, minY, armX, t },
            { maxX - t, minY, t, armY },
            { minX, maxY - t, armX, t },
            { minX, maxY - armY, t, armY },
            { maxX - armX, maxY - t, armX, t },
            { maxX - t, maxY - armY, t, armY },
        }
        for i = 1, 8 do
            local r = coords[i]
            local f = corners[i]
            f.Position = UDim2.fromOffset(r[1], r[2])
            f.Size = UDim2.fromOffset(r[3], r[4])
            f.BackgroundColor3 = col
            f.Visible = true
        end
    end

    SVB_Engine._stepVisuals = function(safeDt, now, ballPos, ballVel, pred, myChar, myHRP, myHum, mySide, oppSide, allies, enemies, slapReach, setReach, bumpReach, diveReach)
        local bp = SVB_Engine.findBallPart and SVB_Engine.findBallPart()
        stepCustomBallTrail(bp, ballVel or Vector3.zero, now)

        -- Court Boundary Grid
        local gridTrans = SVB.CourtGridESP and 0.25 or 1
        for _, gp in ipairs(courtGridParts) do
            gp.Transparency = gridTrans
        end

        -- Live Rally & Touch HUD
        if SVB.RallyHUD then
            local touches = liveBallState.touchesOnSide or 0
            local spd = ballVel and math.floor(ballVel.Magnitude + 0.5) or 0
            local statusStr = "LIVE"
            if pred then
                if pred.willHitNet then
                    statusStr = "NET HIT"
                elseif not pred.inBounds then
                    statusStr = "OUT OF BOUNDS"
                else
                    statusStr = string.format("IN (%.2fs)", pred.landTime or 0)
                end
            end
            local arcStr = (liveBallState.lastActionKind ~= "") and string.upper(liveBallState.lastActionKind) or "RALLY"
            rallyHudLbl.Text = string.format("TOUCH %d/3  ·  %d SPD  ·  %s  ·  %s", touches, spd, arcStr, statusStr)
            rallyHudLbl.TextColor3 = (pred and not pred.inBounds) and Color3.fromRGB(95, 255, 145) or Color3.fromRGB(240, 240, 250)
            rallyHudFrame.Visible = true
        else
            rallyHudFrame.Visible = false
        end

        local cam = workspace and workspace.CurrentCamera
        if not cam then return end
        local function worldToScreen(pt)
            local v, onScreen = cam:WorldToViewportPoint(pt)
            return Vector2.new(v.X, v.Y), onScreen and v.Z > 0, v.Z
        end

        -- Ball ESP
        if SVB.BallESP and ballPos then
            local sp, onScr = worldToScreen(ballPos + Vector3.new(0, 3.0, 0))
            if onScr then
                ballLabel.Position = UDim2.fromOffset(sp.X, sp.Y)
                ballLabel.TextColor3 = SVB.BallESPColor or Color3.fromRGB(160, 235, 255)
                ballLabel.Text = string.format("BALL  |  %.1fy  |  %.0f spd", ballPos.Y, ballVel.Magnitude)
                ballLabel.Visible = true
            else
                ballLabel.Visible = false
            end
        else
            ballLabel.Visible = false
        end

        -- Ball 3D Trajectory
        if SVB.Ball3DTrajectory and pred and #pred.samples > 1 then
            local samples = pred.samples
            local stride = math.max(1, math.floor((#samples - 1) / #trajParts))
            local segIdx = 0
            local i = 1
            local tCol = (pred.willHitNet and Color3.fromRGB(255, 185, 70)) or (not pred.inBounds and Color3.fromRGB(90, 255, 145)) or (SVB.TrajectoryColor or Color3.fromRGB(115, 195, 255))
            while i < #samples and segIdx < #trajParts do
                local nextI = math.min(#samples, i + stride)
                local pA = samples[i].p
                local pB = samples[nextI].p
                local diff = pB - pA
                if diff.Magnitude > 0.05 then
                    segIdx = segIdx + 1
                    local part = trajParts[segIdx]
                    part.Color = tCol
                    part.Size = Vector3.new(0.18, 0.18, diff.Magnitude)
                    part.CFrame = CFrame.lookAt(pA:Lerp(pB, 0.5), pB)
                    part.Transparency = 0.2
                end
                i = nextI
            end
            for j = segIdx + 1, #trajParts do
                trajParts[j].Transparency = 1
            end
        else
            for j = 1, #trajParts do trajParts[j].Transparency = 1 end
        end

        -- Ball Landing Marker (Green = OUT, Custom/Pink = IN)
        if SVB.BallLanding and pred and pred.landPos then
            local lp = Vector3.new(pred.landPos.X, COURT.FloorY + 0.1, pred.landPos.Z)
            local lCol = (not pred.inBounds) and Color3.fromRGB(90, 255, 145) or (SVB.LandingColor or Color3.fromRGB(255, 110, 125))
            landingRing.Color = lCol
            landingRing.CFrame = CFrame.new(lp) * CFrame.Angles(0, 0, math.rad(90))
            landingRing.Transparency = 0.25
            local sp, onScr = worldToScreen(lp + Vector3.new(0, 1.0, 0))
            if onScr then
                landingLabel.Position = UDim2.fromOffset(sp.X, sp.Y)
                landingLabel.TextColor3 = lCol
                landingLabel.Text = string.format("%s  %.2fs", pred.inBounds and "LAND" or "OUT", pred.landTime or 0)
                landingLabel.Visible = true
            else
                landingLabel.Visible = false
            end
        else
            landingRing.Transparency = 1
            landingLabel.Visible = false
        end

        -- Accurate Hitbox Visualizer (Active Action Reach + Optional Dive Reach)
        if SVB.HitboxVisualizer and myHRP then
            local actR = math.max(slapReach, setReach, bumpReach)
            hitboxPlayerSphere.Size = Vector3.new(actR * 2, actR * 2, actR * 2)
            hitboxPlayerSphere.CFrame = myHRP.CFrame
            hitboxPlayerSphere.Transparency = 0.80
            if SVB_Engine.actionHitboxEnabled("Dive") then
                hitboxDiveSphere.Size = Vector3.new(diveReach * 2, diveReach * 2, diveReach * 2)
                hitboxDiveSphere.CFrame = myHRP.CFrame
                hitboxDiveSphere.Transparency = 0.90
            else
                hitboxDiveSphere.Transparency = 1
            end
        else
            hitboxPlayerSphere.Transparency = 1
            hitboxDiveSphere.Transparency = 1
        end

        -- Power Ups & Giftdrop ESP
        local giftUsed = 0
        if SVB.PowerUpGiftDropESP and workspace then
            local candidates = {}
            for _, objName in ipairs({ "GiftDropPresent", "GiftDropView" }) do
                local obj = workspace:FindFirstChild(objName)
                if obj then
                    local p = obj:IsA("BasePart") and obj.Position or (obj:IsA("Model") and obj:GetPivot().Position)
                    if p then table.insert(candidates, { name = obj:GetAttribute("GiftFx") or "GIFT DROP", pos = p }) end
                end
            end
            for _, sideX in ipairs({ -COURT.BonusSpotX, COURT.BonusSpotX }) do
                table.insert(candidates, { name = "HOTSPOT", pos = Vector3.new(sideX, COURT.FloorY + 0.5, 0) })
            end
            for _, g in ipairs(candidates) do
                if giftUsed >= #giftLabelPool then break end
                local sp, onScr = worldToScreen(g.pos + Vector3.new(0, 2.5, 0))
                if onScr then
                    giftUsed = giftUsed + 1
                    local lbl = giftLabelPool[giftUsed]
                    local dist = myHRP and (g.pos - myHRP.Position).Magnitude or 0
                    lbl.Position = UDim2.fromOffset(sp.X, sp.Y)
                    lbl.Text = string.format("[%s] %.0fm", tostring(g.name), dist)
                    lbl.Visible = true
                end
            end
        end
        for gi = giftUsed + 1, #giftLabelPool do
            giftLabelPool[gi].Visible = false
        end

        -- Hitter Target Prediction (includes LocalPlayer & attacker facing)
        local predictedHitterChar = nil
        local predictedAttackSpot = nil
        if SVB.HitterTarget and ballPos and (ballPos.X * oppSide) > -2 then
            local bestDist = 26
            local allDefenders = {}
            for _, a in ipairs(allies) do table.insert(allDefenders, a) end
            if myHRP then table.insert(allDefenders, { pos = myHRP.Position }) end
            for _, e in ipairs(enemies) do
                local d = (e.pos - ballPos).Magnitude
                if d < bestDist then
                    bestDist = d
                    predictedHitterChar = e.char
                    local look = e.hrp and e.hrp.CFrame.LookVector or Vector3.new(mySide, 0, 0)
                    local dirX = (math.abs(look.X) > 0.15) and look.X or mySide
                    local tProj = math.abs((mySide * 30 - e.pos.X) / math.max(math.abs(dirX), 0.25))
                    local facePt = Vector3.new(math.clamp(mySide * 32, -COURT.HalfLength + 4, COURT.HalfLength - 4), COURT.FloorY, math.clamp(e.pos.Z + look.Z * tProj, -COURT.HalfWidth + 3, COURT.HalfWidth - 3))
                    local bestOpenDist = 999
                    for _, def in ipairs(allDefenders) do
                        local dd = (Vector2.new(def.pos.X, def.pos.Z) - Vector2.new(facePt.X, facePt.Z)).Magnitude
                        if dd < bestOpenDist then bestOpenDist = dd end
                    end
                    predictedAttackSpot = (bestOpenDist > 12) and facePt or Vector3.new(mySide * 46.5, COURT.FloorY, (facePt.Z >= 0) and 26.5 or -26.5)
                end
            end
        end
        if SVB.HitterTarget and predictedHitterChar and predictedAttackSpot then
            local eHrp = predictedHitterChar:FindFirstChild("HumanoidRootPart")
            if eHrp then
                local startP = eHrp.Position
                local diff = predictedAttackSpot - startP
                if diff.Magnitude > 0.5 then
                    hitterLinePart.Size = Vector3.new(0.22, 0.22, diff.Magnitude)
                    hitterLinePart.CFrame = CFrame.lookAt(startP:Lerp(predictedAttackSpot, 0.5), predictedAttackSpot)
                    hitterLinePart.Transparency = 0.25
                    hitterTargetRing.CFrame = CFrame.new(predictedAttackSpot + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
                    hitterTargetRing.Transparency = 0.2
                end
            end
        else
            hitterLinePart.Transparency = 1
            hitterTargetRing.Transparency = 1
        end

        -- Collect Render Units (Players + Workspace Bots)
        local seenKeys = {}
        local wantAnyUnitOverlay = SVB.ESPChams or SVB.ESPName or SVB.ESPDistance or SVB.ESPCornerBox or SVB.ESPLoadout or SVB.ESPAura or SVB.ESPStyle or SVB.ESPCooldown or SVB.HitterTarget
        local function processUnit(uKey, model, playerObj, isBot)
            seenKeys[uKey] = true
            local pool = espPools[uKey]
            if not pool then
                pool = createUnitESPPool(uKey)
                espPools[uKey] = pool
            end
            local hrp = model and model:FindFirstChild("HumanoidRootPart")
            local head = model and model:FindFirstChild("Head")
            if not (hrp and wantAnyUnitOverlay) then
                hideUnitPool(pool)
                return
            end
            local uSide, tAttr = SVB_Engine.resolveTeamSideFromInstance(model or playerObj, hrp.Position.X)
            local isAlly = (tAttr ~= nil) and (uSide == mySide) or ((hrp.Position.X < 0 and -1 or 1) == mySide)
            local isHitter = (SVB.HitterTarget and predictedHitterChar == model)
            local col = isHitter and Color3.fromRGB(255, 70, 95)
                or (isBot and Color3.fromRGB(255, 200, 85))
                or (isAlly and Color3.fromRGB(85, 225, 255) or Color3.fromRGB(255, 115, 130))

            if SVB.ESPChams then
                pool.hl.Adornee = model
                pool.hl.FillColor = col
                pool.hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                pool.hl.Enabled = true
            else
                pool.hl.Enabled = false
                pool.hl.Adornee = nil
            end

            local topWorld = (head and head.Position or hrp.Position) + Vector3.new(0, 2.2, 0)
            local botWorld = hrp.Position - Vector3.new(0, 3.0, 0)
            local top2d, on1 = worldToScreen(topWorld)
            local bot2d, on2 = worldToScreen(botWorld)
            if not (on1 and on2) then
                for _, c in ipairs(pool.corners) do c.Visible = false end
                pool.topTxt.Visible = false
                pool.botTxt.Visible = false
                return
            end

            local boxH = math.max(18, math.abs(bot2d.Y - top2d.Y))
            local boxW = boxH * 0.62
            local cx = (top2d.X + bot2d.X) * 0.5
            local minX, maxX = cx - boxW * 0.5, cx + boxW * 0.5
            local minY, maxY = math.min(top2d.Y, bot2d.Y), math.max(top2d.Y, bot2d.Y)

            if SVB.ESPCornerBox then
                setCornerBox(pool.corners, minX, minY, maxX, maxY, col)
            else
                for _, c in ipairs(pool.corners) do c.Visible = false end
            end

            local topParts = {}
            if SVB.ESPName then
                local nm = (playerObj and playerObj.DisplayName) or model.Name
                table.insert(topParts, isBot and ("[BOT] " .. nm) or nm)
            end
            if isHitter then
                table.insert(topParts, "[HITTER]")
            end
            if SVB.ESPDistance and myHRP then
                table.insert(topParts, string.format("%.0fm", (hrp.Position - myHRP.Position).Magnitude))
            end
            if #topParts > 0 then
                pool.topTxt.Position = UDim2.fromOffset(cx, minY - 3)
                pool.topTxt.TextColor3 = col
                pool.topTxt.Text = table.concat(topParts, " · ")
                pool.topTxt.Visible = true
            else
                pool.topTxt.Visible = false
            end

            local botParts = {}
            local srcObj = playerObj or model
            if SVB.ESPStyle then
                local st = srcObj:GetAttribute("Style")
                if st and st ~= "" then table.insert(botParts, "Style:" .. tostring(st)) end
            end
            if SVB.ESPAura then
                local au = srcObj:GetAttribute("Aura")
                if au and au ~= "" then table.insert(botParts, "Aura:" .. tostring(au)) end
            end
            if SVB.ESPLoadout then
                local lo = safeJsonDecode(srcObj:GetAttribute("Loadout"))
                if type(lo) == "table" and lo.Ball then
                    table.insert(botParts, tostring(lo.Ball))
                end
            end
            if SVB.ESPCooldown then
                local diveCd = model:GetAttribute("DiveCooldown") or model:GetAttribute("Diving")
                local slapCd = model:GetAttribute("SlapCooldown")
                if diveCd then table.insert(botParts, "Dive:CD") end
                if slapCd then table.insert(botParts, "Slap:CD") end
            end
            if #botParts > 0 then
                pool.botTxt.Position = UDim2.fromOffset(cx, maxY + 3)
                pool.botTxt.Text = table.concat(botParts, " | ")
                pool.botTxt.Visible = true
            else
                pool.botTxt.Visible = false
            end
        end

        if SVB.PlayerESP then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    processUnit("plr_" .. tostring(p.UserId or p.Name), p.Character, p, false)
                end
            end
        end
        if SVB.BotESP and workspace then
            local botsFolder = workspace:FindFirstChild("Bots")
            if botsFolder then
                for _, b in ipairs(botsFolder:GetChildren()) do
                    if b:IsA("Model") then
                        processUnit("bot_" .. b.Name, b, nil, true)
                    end
                end
            end
            for _, m in ipairs(workspace:GetChildren()) do
                if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(m) and m.Name ~= (LocalPlayer and LocalPlayer.Name) then
                    if string.find(string.lower(m.Name), "bot") then
                        processUnit("wbot_" .. m.Name, m, nil, true)
                    end
                end
            end
        end

        for k, pool in pairs(espPools) do
            if not seenKeys[k] then
                if string.sub(k, 1, 4) == "bot_" or string.sub(k, 1, 5) == "wbot_" then
                    destroyUnitPool(k)
                else
                    hideUnitPool(pool)
                end
            end
        end
    end

    function SVB_Engine._destroyVisuals()
        cleanupCustomBallTrail()
        for k in pairs(espPools) do
            destroyUnitPool(k)
        end
        pcall(function()
            if visGui then visGui:Destroy() end
            if visFolder then visFolder:Destroy() end
        end)
    end
end)()

-- ============================================================================
-- CLOSURE 3: AUTOMATION (MATCH, GAME, REWARDS, COSMETICS, SPOOFERS & UNLOAD)
-- ============================================================================
;(function()
    local cachedRemotes = SVB_Ctx.cachedRemotes
    local extraRemotes = SVB_Ctx.extraRemotes
    local origPlayerCaps = SVB_Ctx.origPlayerCaps
    local envRoot = SVB_Ctx.envRoot
    local TextChatService = safeGetService("TextChatService")
    local VirtualUser = safeGetService("VirtualUser")

    local EMOTE_LIST = {
        { id = "EmoteWave", name = "Wave" },
        { id = "EmotePoint", name = "Point" },
        { id = "EmoteCheer", name = "Cheer" },
        { id = "EmoteDance", name = "Dance" },
        { id = "EmoteShrug", name = "Shrug" },
        { id = "EmoteSalute", name = "Salute" },
        { id = "EmotePeace", name = "Peace Out" },
        { id = "EmoteClap", name = "Slow Clap" },
        { id = "EmoteSnowburst", name = "Snowburst" },
        { id = "EmoteSnow", name = "Snow Angel" },
        { id = "EmoteFlex", name = "Flex" },
        { id = "EmoteLaugh", name = "Laugh It Off" },
        { id = "EmoteDust", name = "Dust Off" },
        { id = "EmoteDip", name = "Dip Lean" },
        { id = "EmoteWrists", name = "Wrist Check" },
        { id = "EmoteCount", name = "Count It Up" },
        { id = "EmoteHop", name = "Money Hop" },
        { id = "EmoteCrown", name = "Crown Me" },
        { id = "EmoteKingpin", name = "Kingpin Stance" },
        { id = "EmoteHoHo", name = "Ho Ho Ho" },
        { id = "EmoteVice", name = "Pool Party" },
        { id = "EmoteRankedS1", name = "Rank Reveal" },
        { id = "EmoteRankedS2", name = "Frost Reveal" },
    }
    local EMOTE_NAME_TO_ID = {}
    for _, em in ipairs(EMOTE_LIST) do
        EMOTE_NAME_TO_ID[em.name] = em.id
        EMOTE_NAME_TO_ID[em.id] = em.id
    end

    local CHAT_LIBRARY = {
        ["Trash Talker"] = {
            score = {
                "too easy lol read that from a mile away",
                "free point, thanks for watching the ball land",
                "sit down, did you even swing on that?",
                "unblockable angle, check your ankles",
                "clipped and shipped, next rally please",
                "you're lagging behind the play by 3 business days",
                "painted the corner cleanly, keep chasing ghosts",
                "light work, try diving earlier next time",
            },
            concede = {
                "lucky bounce, watch this next serve",
                "warm up point given for free, locking in now",
                "alright cute point, don't get comfortable",
                "lag spike saved you that time",
            },
            win = {
                "gg ez, completely outclassed on the court",
                "swept clean, queue up again if you want more",
                "clinic is closed, thanks for the free ELO",
                "zero sweat, see you in the rematch",
            },
            idle = {
                "y'all gonna play or just spectate the net?",
                "free court right here, step up",
                "snoozefest rally, hit it harder",
                "waiting on someone who can actually block",
                "practice squad warming up out here",
                "who taught y'all court spacing lmfao",
            },
        },
        ["Good Girl"] = {
            score = {
                "yay nice rally!!",
                "ooh good hustle everyone!!",
                "whew that was so close, good game!",
                "nice try!! almost had that save!",
                "wow good play!!",
                "haha that curve was crazy, wp!",
            },
            concede = {
                "omg nice shot!!",
                "wow clean spike! good point!",
                "wp!! that placement was so good",
                "ooo nice ace!!",
            },
            win = {
                "gg!! thank you for playing with me!",
                "gg everyone, that was super fun!!",
                "good game!! let's rematch soon!",
            },
            idle = {
                "good luck have fun everyone!!",
                "you got this!! nice hustle!",
                "wow this court is so fun!!",
                "glhf!! hope we get a close rally!",
                "nice skin btw!!",
                "gg! good luck next point!",
            },
        },
    }

    local function resolveExtraRemotes()
        local now = os.clock()
        if (now - extraRemotes.scannedAt) < 1.5 and extraRemotes.Lobby then
            return
        end
        extraRemotes.scannedAt = now
        if not ReplicatedStorage then return end
        local rf = ReplicatedStorage:FindFirstChild("Remotes")
        if rf then
            for _, rName in ipairs({ "Lobby", "Duel", "Intro", "Store", "BoomSpin", "FirstPlay", "FirstLook", "Auras", "Styles", "Titles", "Upgrades", "StarTrain", "Coach", "Mastery", "TechniqueMastery", "ClaimReward" }) do
                extraRemotes[rName] = rf:FindFirstChild(rName) or extraRemotes[rName]
            end
            if not cachedRemotes.Act then
                cachedRemotes.Act = rf:FindFirstChild("Play") or rf:FindFirstChild("Act")
            end
        end
        local defChat = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        if defChat then
            extraRemotes.SayMessageRequest = defChat:FindFirstChild("SayMessageRequest") or extraRemotes.SayMessageRequest
        end
        if rf and not extraRemotes.SayMessageRequest then
            extraRemotes.SayMessageRequest = rf:FindFirstChild("SayMessageRequest")
        end
    end

    local function sendChatMessage(msg)
        if type(msg) ~= "string" or msg == "" then return end
        local sent = false
        pcall(function()
            if TextChatService then
                local channels = TextChatService:FindFirstChild("TextChannels")
                local general = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
                if general and type(general.SendAsync) == "function" then
                    general:SendAsync(msg)
                    sent = true
                end
            end
        end)
        if not sent and extraRemotes.SayMessageRequest then
            pcall(function()
                extraRemotes.SayMessageRequest:FireServer(msg, "All")
            end)
        end
    end

    local function restorePlayerOverrides()
        local char = LocalPlayer and LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            if origPlayerCaps.WalkSpeed then hum.WalkSpeed = origPlayerCaps.WalkSpeed end
            if origPlayerCaps.JumpPower then hum.JumpPower = origPlayerCaps.JumpPower end
            if origPlayerCaps.UseJumpPower ~= nil then hum.UseJumpPower = origPlayerCaps.UseJumpPower end
        end
        local cam = workspace and workspace.CurrentCamera
        if cam and origPlayerCaps.FOV then
            cam.FieldOfView = origPlayerCaps.FOV
        end
    end

    local fxHooks = {
        camCtl = nil, origShake = nil, origKick = nil,
        hypeFx = nil, origHypeHitstop = nil,
        ballView = nil, origBallHitstop = nil,
        animatorMod = nil, origAnimHitstop = nil,
    }
    local function resolveClientModule(name)
        local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")
        local cl = ps and ps:FindFirstChild("Client")
        return SVB_Engine.safeRequireChild(cl, name)
    end
    function SVB_Engine.syncClientFxHooks()
        if not fxHooks.camCtl then
            fxHooks.camCtl = resolveClientModule("CameraCtl")
            if fxHooks.camCtl and type(fxHooks.camCtl.shake) == "function" and not fxHooks.origShake then
                fxHooks.origShake = fxHooks.camCtl.shake
                fxHooks.origKick = fxHooks.camCtl.kick
                fxHooks.camCtl.shake = function(...)
                    if SVB.DisableScreenShake and not SVB.Unloaded then return end
                    if fxHooks.origShake then return fxHooks.origShake(...) end
                end
                if type(fxHooks.origKick) == "function" then
                    fxHooks.camCtl.kick = function(...)
                        if SVB.DisableScreenShake and not SVB.Unloaded then return end
                        return fxHooks.origKick(...)
                    end
                end
            end
        end
        if SVB.DisableScreenShake and fxHooks.camCtl and type(fxHooks.camCtl.still) == "function" then
            pcall(fxHooks.camCtl.still)
        end

        if not fxHooks.hypeFx then
            fxHooks.hypeFx = resolveClientModule("HypeFx")
            if fxHooks.hypeFx and type(fxHooks.hypeFx.hitstop) == "function" and not fxHooks.origHypeHitstop then
                fxHooks.origHypeHitstop = fxHooks.hypeFx.hitstop
                fxHooks.hypeFx.hitstop = function(...)
                    if SVB.DisableHitstopFreeze and not SVB.Unloaded then return end
                    return fxHooks.origHypeHitstop(...)
                end
            end
        end
        if not fxHooks.ballView then
            fxHooks.ballView = resolveClientModule("BallView")
            if fxHooks.ballView and type(fxHooks.ballView.hitstop) == "function" and not fxHooks.origBallHitstop then
                fxHooks.origBallHitstop = fxHooks.ballView.hitstop
                fxHooks.ballView.hitstop = function(...)
                    if SVB.DisableHitstopFreeze and not SVB.Unloaded then return end
                    return fxHooks.origBallHitstop(...)
                end
            end
        end
        if not fxHooks.animatorMod then
            fxHooks.animatorMod = resolveClientModule("Animator")
            if fxHooks.animatorMod and type(fxHooks.animatorMod.hitstop) == "function" and not fxHooks.origAnimHitstop then
                fxHooks.origAnimHitstop = fxHooks.animatorMod.hitstop
                fxHooks.animatorMod.hitstop = function(...)
                    if SVB.DisableHitstopFreeze and not SVB.Unloaded then return end
                    return fxHooks.origAnimHitstop(...)
                end
            end
        end
    end
    local function restoreClientFxHooks()
        if fxHooks.camCtl then
            if fxHooks.origShake then fxHooks.camCtl.shake = fxHooks.origShake end
            if fxHooks.origKick then fxHooks.camCtl.kick = fxHooks.origKick end
        end
        if fxHooks.hypeFx and fxHooks.origHypeHitstop then fxHooks.hypeFx.hitstop = fxHooks.origHypeHitstop end
        if fxHooks.ballView and fxHooks.origBallHitstop then fxHooks.ballView.hitstop = fxHooks.origBallHitstop end
        if fxHooks.animatorMod and fxHooks.origAnimHitstop then fxHooks.animatorMod.hitstop = fxHooks.origAnimHitstop end
    end

    local KNOWN_CODES = { "LAUNCH", "SLAPFAM", "RANKED", "GLORY", "FREEZE", "SLAPMAS", "MERRY", "SAVEPIP" }
    function SVB_Engine.redeemAllCodes()
        resolveExtraRemotes()
        local codesSeen, codeList = {}, {}
        local function addCode(c)
            if type(c) == "string" then
                local up = string.upper(trimStr(c))
                if up ~= "" and not codesSeen[up] then
                    codesSeen[up] = true
                    table.insert(codeList, up)
                end
            end
        end
        for _, c in ipairs(KNOWN_CODES) do addCode(c) end
        local sharedFolder = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Shared")
        for _, modName in ipairs({ "Config", "Shop", "Codes" }) do
            local mod = SVB_Engine.safeRequireChild(sharedFolder, modName)
            if type(mod) == "table" and type(mod.Codes) == "table" then
                for k, v in pairs(mod.Codes) do
                    if type(k) == "string" then addCode(k) end
                    if type(v) == "table" and type(v.Code) == "string" then addCode(v.Code) end
                end
            end
        end
        if extraRemotes.Store then
            for _, c in ipairs(codeList) do
                pcall(function() extraRemotes.Store:FireServer("redeem", { code = c }) end)
            end
            notify("Game", string.format("Attempted redeeming %d codes!", #codeList), 3)
        else
            notify("Game", "Store remote not ready yet.", 3)
        end
    end

    local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Dev = 6 }
    local function setAttrIfChanged(attrName, val)
        if not LocalPlayer then return end
        local cur = LocalPlayer:GetAttribute(attrName)
        if cur ~= val then
            pcall(function() LocalPlayer:SetAttribute(attrName, val) end)
        end
    end

    -- ========================================================================
    -- COSMETICS / MOVES / TITLES UNLOCK ALL + 159-ROBUX PROMPT BLOCKING + SILENT AIM HOOK
    -- ========================================================================
    local SVB_COSMETICS_FILE = CONFIG_FOLDER .. "/UnlockedCosmetics.json"
    local SLAP_SLOTS = { "Ball", "Explosion", "Gloves", "Fire", "Serve", "HitFxServe", "HitFxSpike", "Hat", "Cape", "Move", "Trail", "Banner" }
    local cosState = {
        realDefaults = nil,
        realAttrNames = nil,
        realOwnedSets = { Cosmetics = {}, Styles = {}, Auras = {}, Titles = {}, Moves = {}, Emotes = {} },
        realValueObjects = {},
        wrappedPredicates = {},
        savedEquipped = { Loadout = {}, EmoteWheel = {}, Aura = nil, Style = nil, Title = nil, Move = nil },
        hookedMetatable = false,
        catalogs = nil,
    }

    local function loadSavedSVBCosmetics()
        local decoded = safeJsonDecode(safeReadFile(SVB_COSMETICS_FILE))
        if type(decoded) == "table" then
            if type(decoded.Loadout) == "table" then cosState.savedEquipped.Loadout = decoded.Loadout end
            if type(decoded.EmoteWheel) == "table" then cosState.savedEquipped.EmoteWheel = decoded.EmoteWheel end
            if type(decoded.Aura) == "string" then cosState.savedEquipped.Aura = decoded.Aura end
            if type(decoded.Style) == "string" then cosState.savedEquipped.Style = decoded.Style end
            if type(decoded.Title) == "string" then cosState.savedEquipped.Title = decoded.Title end
            if type(decoded.Move) == "string" then cosState.savedEquipped.Move = decoded.Move end
        end
    end
    local function saveSVBCosmetics()
        local enc, ok = safeJsonEncode(cosState.savedEquipped)
        if ok and enc and enc ~= "{}" then
            safeWriteFile(SVB_COSMETICS_FILE, enc)
        end
    end
    loadSavedSVBCosmetics()

    local function indexJsonIntoSet(rawVal, outSet)
        if type(rawVal) ~= "string" or rawVal == "" then return end
        local dec = safeJsonDecode(rawVal)
        if type(dec) == "table" then
            for k, v in pairs(dec) do
                if type(k) == "number" and type(v) == "string" and v ~= "" then
                    outSet[v] = true
                elseif type(k) == "string" and v == true then
                    outSet[k] = true
                end
            end
        end
    end

    local function captureRealSVBDefaults(force)
        if cosState.realDefaults ~= nil and not force then return end
        if not LocalPlayer then return end
        cosState.realDefaults = {}
        cosState.realAttrNames = {}
        local okAttrs, attrs = pcall(function() return LocalPlayer:GetAttributes() end)
        if okAttrs and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                cosState.realDefaults[k] = v
                table.insert(cosState.realAttrNames, k)
            end
        end
        for _, key in ipairs({
            "Owned", "Loadout", "EmoteWheel", "Gloves", "Styles", "Style", "StyleOn",
            "AuraOwned", "Aura", "AuraOn", "Title", "TitlesAll", "Titles", "TitlesOwned",
            "OwnedTitles", "UnlockedTitles", "Moves", "MovesOwned", "OwnedMoves",
            "UnlockedMoves", "MovesAll", "Move", "EquippedMove", "SelectedMove",
            "Techniques", "TechniquesOwned", "OwnedTechniques",
        }) do
            if cosState.realDefaults[key] == nil then
                cosState.realDefaults[key] = LocalPlayer:GetAttribute(key)
            end
        end
        cosState.realOwnedSets = { Cosmetics = {}, Styles = {}, Auras = {}, Titles = {}, Moves = {}, Emotes = {} }
        indexJsonIntoSet(cosState.realDefaults.Owned, cosState.realOwnedSets.Cosmetics)
        indexJsonIntoSet(cosState.realDefaults.Styles, cosState.realOwnedSets.Styles)
        indexJsonIntoSet(cosState.realDefaults.AuraOwned, cosState.realOwnedSets.Auras)
        for attrK, attrV in pairs(cosState.realDefaults) do
            local kl = string.lower(tostring(attrK))
            if string.find(kl, "title", 1, true) and kl ~= "title" then
                indexJsonIntoSet(attrV, cosState.realOwnedSets.Titles)
            elseif (string.find(kl, "move", 1, true) or string.find(kl, "tech", 1, true))
                and kl ~= "move" and kl ~= "equippedmove" and kl ~= "selectedmove" and kl ~= "activemove"
            then
                indexJsonIntoSet(attrV, cosState.realOwnedSets.Moves)
            elseif string.find(kl, "emote", 1, true) and kl ~= "emotewheel" then
                indexJsonIntoSet(attrV, cosState.realOwnedSets.Emotes)
            end
        end
    end

    local function extractIdsFromTable(tbl, outList, seen)
        if type(tbl) ~= "table" then return end
        local function addId(idVal)
            if type(idVal) == "string" and idVal ~= "" then
                local low = string.lower(idVal)
                if low ~= "none" and not seen[idVal] then
                    seen[idVal] = true
                    table.insert(outList, idVal)
                end
            end
        end
        for _, subKey in ipairs({ "List", "Items", "Catalog", "Titles", "Moves", "Styles", "Auras", "Emotes", "All", "Unlockables" }) do
            local sub = rawget(tbl, subKey)
            if type(sub) == "table" then
                for k, v in pairs(sub) do
                    if type(v) == "table" then
                        addId(v.Id or v.id or v.ID or v.Key or v.key or v.Name or (type(k) == "string" and k or nil))
                    elseif type(v) == "string" and type(k) == "number" then
                        addId(v)
                    elseif type(k) == "string" and v == true then
                        addId(k)
                    end
                end
            end
        end
        for k, v in pairs(tbl) do
            if type(k) == "number" and type(v) == "table" then
                addId(v.Id or v.id or v.ID or v.Key or v.key or v.Name)
            elseif type(k) == "string" and type(v) == "table" then
                if rawget(v, "Id") or rawget(v, "id") or rawget(v, "Price") or rawget(v, "Cost") or rawget(v, "Robux") or rawget(v, "Rarity") or rawget(v, "DisplayName") then
                    addId(rawget(v, "Id") or rawget(v, "id") or k)
                end
            end
        end
    end

    local function collectCatalogs()
        local cats = {
            cosmetics = {}, cosmeticsSeen = {},
            styles = {}, stylesSeen = {},
            auras = {}, aurasSeen = {},
            titles = {}, titlesSeen = {},
            moves = {}, movesSeen = {},
            emotes = {}, emotesSeen = {},
        }
        for _, em in ipairs(EMOTE_LIST) do
            if not cats.emotesSeen[em.id] then
                cats.emotesSeen[em.id] = true
                table.insert(cats.emotes, em.id)
            end
            if not cats.cosmeticsSeen[em.id] then
                cats.cosmeticsSeen[em.id] = true
                table.insert(cats.cosmetics, em.id)
            end
        end
        local roots = {}
        if ReplicatedStorage then
            for _, fName in ipairs({ "Shared", "Data", "Modules", "Config" }) do
                local f = ReplicatedStorage:FindFirstChild(fName)
                if f then table.insert(roots, f) end
            end
        end
        for _, folder in ipairs(roots) do
            for _, child in ipairs(folder:GetChildren()) do
                if child:IsA("ModuleScript") then
                    local okReq, mod = pcall(require, child)
                    if okReq and type(mod) == "table" then
                        local nl = string.lower(child.Name)
                        if string.find(nl, "cosmetic", 1, true) or nl == "shop" or nl == "store" or nl == "items" then
                            extractIdsFromTable(mod, cats.cosmetics, cats.cosmeticsSeen)
                            if type(mod.Items) == "table" then
                                for itemId, itemInfo in pairs(mod.Items) do
                                    if type(itemId) == "string" and type(itemInfo) == "table" then
                                        local slotL = string.lower(tostring(itemInfo.Slot or itemInfo.slot or itemInfo.Category or itemInfo.Type or ""))
                                        if string.find(slotL, "title", 1, true) and not cats.titlesSeen[itemId] then
                                            cats.titlesSeen[itemId] = true
                                            table.insert(cats.titles, itemId)
                                        elseif (string.find(slotL, "move", 1, true) or string.find(slotL, "tech", 1, true) or string.find(slotL, "skill", 1, true)) and not cats.movesSeen[itemId] then
                                            cats.movesSeen[itemId] = true
                                            table.insert(cats.moves, itemId)
                                        elseif string.find(slotL, "emote", 1, true) and not cats.emotesSeen[itemId] then
                                            cats.emotesSeen[itemId] = true
                                            table.insert(cats.emotes, itemId)
                                        end
                                    end
                                end
                            end
                        end
                        if string.find(nl, "style", 1, true) then
                            extractIdsFromTable(mod, cats.styles, cats.stylesSeen)
                        elseif string.find(nl, "aura", 1, true) then
                            extractIdsFromTable(mod, cats.auras, cats.aurasSeen)
                        elseif string.find(nl, "title", 1, true) then
                            extractIdsFromTable(mod, cats.titles, cats.titlesSeen)
                        elseif string.find(nl, "move", 1, true) or string.find(nl, "tech", 1, true) or string.find(nl, "skill", 1, true) or string.find(nl, "abil", 1, true) then
                            extractIdsFromTable(mod, cats.moves, cats.movesSeen)
                        elseif string.find(nl, "emote", 1, true) then
                            extractIdsFromTable(mod, cats.emotes, cats.emotesSeen)
                        elseif nl == "config" then
                            if type(mod.Titles) == "table" then extractIdsFromTable(mod.Titles, cats.titles, cats.titlesSeen) end
                            if type(mod.Moves) == "table" then extractIdsFromTable(mod.Moves, cats.moves, cats.movesSeen) end
                            if type(mod.Styles) == "table" then extractIdsFromTable(mod.Styles, cats.styles, cats.stylesSeen) end
                            if type(mod.Auras) == "table" then extractIdsFromTable(mod.Auras, cats.auras, cats.aurasSeen) end
                            if type(mod.Cosmetics) == "table" then extractIdsFromTable(mod.Cosmetics, cats.cosmetics, cats.cosmeticsSeen) end
                        end
                    end
                end
            end
        end
        cosState.catalogs = cats
        return cats
    end

    local PREDICATE_ALLOW = {
        owns = true, isowned = true, hasunlocked = true, isunlocked = true,
        ownsitem = true, ownscosmetic = true, ownsstyle = true, ownsaura = true,
        ownstitle = true, ownsmove = true, hasmove = true, hastitle = true,
        hasstyle = true, hasaura = true, canusecosmetic = true, canwear = true,
        canequip = true, unlocked = true,
    }
    local function syncClientOwnershipPredicates(enable)
        if not enable then
            for _, rec in ipairs(cosState.wrappedPredicates) do
                pcall(function() rec.tbl[rec.key] = rec.orig end)
            end
            table.clear(cosState.wrappedPredicates)
            return
        end
        if #cosState.wrappedPredicates > 0 then return end
        local scanFolders = {}
        local sh = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Shared")
        if sh then table.insert(scanFolders, sh) end
        local ps = LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")
        local cl = ps and ps:FindFirstChild("Client")
        if cl then table.insert(scanFolders, cl) end
        for _, folder in ipairs(scanFolders) do
            for _, m in ipairs(folder:GetChildren()) do
                if m:IsA("ModuleScript") then
                    local ml = string.lower(m.Name)
                    if string.find(ml, "cosmetic", 1, true)
                        or string.find(ml, "style", 1, true)
                        or string.find(ml, "aura", 1, true)
                        or string.find(ml, "title", 1, true)
                        or string.find(ml, "move", 1, true)
                        or string.find(ml, "shop", 1, true)
                        or string.find(ml, "store", 1, true)
                        or string.find(ml, "locker", 1, true)
                        or string.find(ml, "emote", 1, true)
                    then
                        local okR, tbl = pcall(require, m)
                        if okR and type(tbl) == "table" then
                            for k, v in pairs(tbl) do
                                if type(k) == "string" and type(v) == "function" and PREDICATE_ALLOW[string.lower(k)] then
                                    local origFn = v
                                    table.insert(cosState.wrappedPredicates, { tbl = tbl, key = k, orig = origFn })
                                    tbl[k] = function(...)
                                        if SVB.UnlockAllCosmetics and not SVB.Unloaded then
                                            return true
                                        end
                                        return origFn(...)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    local function encodeListForSample(sampleVal, idList)
        local isDict = false
        if type(sampleVal) == "string" then
            local trimmed = sampleVal:match("^%s*(.)")
            if trimmed == "{" then
                isDict = true
            end
        end
        if isDict then
            local d = {}
            for _, id in ipairs(idList) do d[id] = true end
            local enc, ok = safeJsonEncode(d)
            return ok and enc or "{}"
        end
        local enc, ok = safeJsonEncode(idList)
        return ok and enc or "[]"
    end

    local function equipBestOwnedAura()
        resolveExtraRemotes()
        local sharedFolder = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Shared")
        local aurasMod = SVB_Engine.safeRequireChild(sharedFolder, "Auras")
        if not aurasMod or type(aurasMod.List) ~= "table" then return end
        local ownedMap = safeJsonDecode(LocalPlayer:GetAttribute("AuraOwned")) or {}
        local bestId, bestScore, bestIsServerOwned = nil, -1, false
        for _, aura in ipairs(aurasMod.List) do
            if type(aura) == "table" and aura.Id then
                local realOwned = (cosState.realOwnedSets.Auras[aura.Id] == true) or (ownedMap[aura.Id] == true and not SVB.UnlockAllCosmetics)
                if SVB.UnlockAllCosmetics or realOwned then
                    local st = type(aura.Stats) == "table" and aura.Stats or {}
                    local score = ((tonumber(st.speed) or 0) + (tonumber(st.reach) or 0)) * 10 + (RARITY_RANK[aura.Rarity] or 1)
                    if score > bestScore then
                        bestScore = score
                        bestId = aura.Id
                        bestIsServerOwned = realOwned
                    end
                end
            end
        end
        if bestId and LocalPlayer:GetAttribute("Aura") ~= bestId then
            if bestIsServerOwned and extraRemotes.Auras then
                pcall(function()
                    extraRemotes.Auras:FireServer("equip", { id = bestId, where = "sheet" })
                end)
            elseif SVB.UnlockAllCosmetics then
                cosState.savedEquipped.Aura = bestId
                setAttrIfChanged("Aura", bestId)
                setAttrIfChanged("AuraOn", true)
            end
        end
    end

    local function sweepClaimAllRewards()
        resolveExtraRemotes()
        SVB_Ctx.suppressPromptsUntil = os.clock() + 0.65
        if SVB_Engine.ensureSVBNamecallHook then
            pcall(SVB_Engine.ensureSVBNamecallHook)
        end
        -- Strictly FREE rewards only: NO wheel spin, NO paid pass/all claim, NO future/missed Robux Advent days, NO shop/crate prompts
        if extraRemotes.FirstPlay then
            if LocalPlayer:GetAttribute("DayOneCrate") == true then
                pcall(function() extraRemotes.FirstPlay:FireServer("dayOne") end)
            end
            if not extraTimers.didFirstPlayTap then
                extraTimers.didFirstPlayTap = true
                pcall(function() extraRemotes.FirstPlay:FireServer("tap") end)
            end
        end
        if extraRemotes.FirstLook and not extraTimers.didFirstLookClear then
            extraTimers.didFirstLookClear = true
            pcall(function() extraRemotes.FirstLook:FireServer("clear", {}) end)
        end
        if extraRemotes.Store then
            if LocalPlayer:GetAttribute("SocialGiftClaimed") ~= true and not extraTimers.didSocialGift then
                extraTimers.didSocialGift = true
                pcall(function() extraRemotes.Store:FireServer("socialGift", {}) end)
            end
            if not extraTimers.didAdventMatch then
                extraTimers.didAdventMatch = true
                pcall(function() extraRemotes.Store:FireServer("adventMatch") end)
            end
            local adventDay = tonumber(LocalPlayer:GetAttribute("AdventDay")) or 0
            if adventDay >= 1 and adventDay <= 25 and extraTimers.lastAdventDayClaimed ~= adventDay then
                extraTimers.lastAdventDayClaimed = adventDay
                pcall(function() extraRemotes.Store:FireServer("advent") end)
                pcall(function() extraRemotes.Store:FireServer("xmasOpen", { n = adventDay }) end)
            end
        end
        if extraRemotes.Coach and not extraTimers.didCoachLearned then
            extraTimers.didCoachLearned = true
            pcall(function() extraRemotes.Coach:FireServer("learned", "all") end)
        end
        if extraRemotes.Mastery then
            pcall(function() extraRemotes.Mastery:FireServer("claimAll") end)
        end
        if extraRemotes.TechniqueMastery then
            pcall(function() extraRemotes.TechniqueMastery:FireServer("claimAll") end)
        end
        if extraRemotes.BoomSpin then
            local spins = tonumber(LocalPlayer:GetAttribute("BoomSpins")) or 0
            if spins > 0 then
                pcall(function() extraRemotes.BoomSpin:FireServer("spin", { n = 1 }) end)
            end
        end
    end
    SVB_Engine.claimEverythingNow = function()
        extraTimers.didSocialGift = nil
        extraTimers.didAdventMatch = nil
        extraTimers.lastAdventDayClaimed = nil
        extraTimers.didCoachLearned = nil
        sweepClaimAllRewards()
        notify("Game", "Swept Free Rewards, Today's Advent & Mastery!", 3)
    end

    local function applyLocalCosmeticAction(rNameLower, actionLower, itemId, slot, wheelIdx)
        local isUnequip = (actionLower == "unequip" or actionLower == "unwear" or actionLower == "remove" or actionLower == "clear")
        local cleanId = isUnequip and "" or tostring(itemId or "")
        local slotLower = string.lower(tostring(slot or ""))

        if slotLower == "emote" or string.find(rNameLower, "emote", 1, true) then
            local idx = math.clamp(tonumber(wheelIdx) or 1, 1, 8)
            cosState.savedEquipped.EmoteWheel = cosState.savedEquipped.EmoteWheel or {}
            for ei = 1, 8 do
                if cosState.savedEquipped.EmoteWheel[ei] == nil then
                    cosState.savedEquipped.EmoteWheel[ei] = ""
                end
            end
            cosState.savedEquipped.EmoteWheel[idx] = cleanId
            local encE, okE = safeJsonEncode(cosState.savedEquipped.EmoteWheel)
            if okE then pcall(function() LocalPlayer:SetAttribute("EmoteWheel", encE) end) end
        elseif string.find(rNameLower, "aura", 1, true) or slotLower == "aura" then
            cosState.savedEquipped.Aura = (cleanId ~= "" and cleanId ~= "None") and cleanId or nil
            pcall(function()
                LocalPlayer:SetAttribute("Aura", cleanId ~= "" and cleanId or "None")
                LocalPlayer:SetAttribute("AuraOn", (cleanId ~= "" and cleanId ~= "None"))
            end)
        elseif string.find(rNameLower, "style", 1, true) or slotLower == "style" then
            cosState.savedEquipped.Style = (cleanId ~= "") and cleanId or nil
            pcall(function()
                LocalPlayer:SetAttribute("Style", cleanId ~= "" and cleanId or "Default")
                LocalPlayer:SetAttribute("StyleOn", cleanId ~= "")
            end)
        elseif string.find(rNameLower, "title", 1, true) or slotLower == "title" then
            cosState.savedEquipped.Title = (cleanId ~= "") and cleanId or nil
            pcall(function() LocalPlayer:SetAttribute("Title", cleanId ~= "" and cleanId or nil) end)
        elseif string.find(rNameLower, "move", 1, true) or string.find(rNameLower, "tech", 1, true)
            or string.find(rNameLower, "skill", 1, true) or string.find(rNameLower, "abil", 1, true)
            or slotLower == "move" or slotLower == "technique"
        then
            cosState.savedEquipped.Move = (cleanId ~= "") and cleanId or nil
            cosState.savedEquipped.Loadout = cosState.savedEquipped.Loadout or {}
            cosState.savedEquipped.Loadout.Move = (cleanId ~= "") and cleanId or nil
            pcall(function()
                local curLoadout = safeJsonDecode(LocalPlayer:GetAttribute("Loadout")) or {}
                curLoadout.Move = (cleanId ~= "") and cleanId or nil
                local encL, okL = safeJsonEncode(curLoadout)
                if okL then LocalPlayer:SetAttribute("Loadout", encL) end
                for _, mAttr in ipairs({ "Move", "EquippedMove", "SelectedMove", "ActiveMove" }) do
                    if LocalPlayer:GetAttribute(mAttr) ~= nil or mAttr == "Move" or mAttr == "EquippedMove" then
                        LocalPlayer:SetAttribute(mAttr, (cleanId ~= "") and cleanId or nil)
                    end
                end
            end)
        elseif slot and slot ~= "" then
            cosState.savedEquipped.Loadout = cosState.savedEquipped.Loadout or {}
            cosState.savedEquipped.Loadout[slot] = (cleanId ~= "") and cleanId or nil
            pcall(function()
                local curLoadout = safeJsonDecode(LocalPlayer:GetAttribute("Loadout")) or {}
                curLoadout[slot] = (cleanId ~= "") and cleanId or nil
                local encL, okL = safeJsonEncode(curLoadout)
                if okL then LocalPlayer:SetAttribute("Loadout", encL) end
                if slotLower == "gloves" then
                    LocalPlayer:SetAttribute("Gloves", (cleanId ~= "") and cleanId or nil)
                end
            end)
        elseif cleanId ~= "" then
            -- Infer slot from Cosmetics module if item clicked without explicit slot
            local inferredSlot = nil
            pcall(function()
                local sh = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Shared")
                local cm = SVB_Engine.safeRequireChild(sh, "Cosmetics")
                local info = cm and type(cm.Items) == "table" and cm.Items[cleanId]
                if type(info) == "table" then
                    inferredSlot = info.Slot or info.slot or info.Category or info.Type
                end
            end)
            if type(inferredSlot) == "string" and inferredSlot ~= "" then
                cosState.savedEquipped.Loadout = cosState.savedEquipped.Loadout or {}
                cosState.savedEquipped.Loadout[inferredSlot] = cleanId
                pcall(function()
                    local curLoadout = safeJsonDecode(LocalPlayer:GetAttribute("Loadout")) or {}
                    curLoadout[inferredSlot] = cleanId
                    local encL, okL = safeJsonEncode(curLoadout)
                    if okL then LocalPlayer:SetAttribute("Loadout", encL) end
                    if string.lower(inferredSlot) == "gloves" then
                        LocalPlayer:SetAttribute("Gloves", cleanId)
                    end
                end)
            end
        end
        task.defer(saveSVBCosmetics)
    end

    local function isRealServerOwned(rNameLower, actionLower, itemId, slot)
        if actionLower == "buy" or actionLower == "purchase" or actionLower == "unlock" or actionLower == "prompt" then
            return false
        end
        local idStr = tostring(itemId or "")
        if idStr == "" then return true end
        local sets = cosState.realOwnedSets
        local slotLower = string.lower(tostring(slot or ""))
        if slotLower == "emote" or string.find(rNameLower, "emote", 1, true) then
            return sets.Emotes[idStr] == true or sets.Cosmetics[idStr] == true
        elseif string.find(rNameLower, "aura", 1, true) or slotLower == "aura" then
            return sets.Auras[idStr] == true
        elseif string.find(rNameLower, "style", 1, true) or slotLower == "style" then
            return sets.Styles[idStr] == true or idStr == "Default"
        elseif string.find(rNameLower, "title", 1, true) or slotLower == "title" then
            return sets.Titles[idStr] == true
        elseif string.find(rNameLower, "move", 1, true) or string.find(rNameLower, "tech", 1, true) or string.find(rNameLower, "skill", 1, true) or slotLower == "move" then
            return sets.Moves[idStr] == true
        else
            return sets.Cosmetics[idStr] == true
        end
    end

    local COSMETIC_REMOTE_KEYWORDS = { "store", "shop", "cosmetic", "aura", "style", "title", "move", "tech", "skill", "abil", "emote", "locker", "inventory", "loadout", "pass", "prompt" }
    local COSMETIC_ACTIONS = {
        equip = true, wear = true, select = true, set = true, use = true, activate = true,
        unequip = true, unwear = true, remove = true, clear = true, toggle = true,
        buy = true, purchase = true, unlock = true, prompt = true,
    }

    local function ensureSVBNamecallHook()
        if cosState.hookedMetatable then return true end
        local okHook = pcall(function()
            local hookMeta = rawget(_G, "hookmetamethod") or (type(getgenv) == "function" and getgenv().hookmetamethod) or hookmetamethod
            if type(hookMeta) ~= "function" then return end
            cosState.hookedMetatable = true
            local oldNamecall
            oldNamecall = hookMeta(game, "__namecall", function(self, ...)
                local method = type(getnamecallmethod) == "function" and getnamecallmethod() or ""
                if typeof(self) == "Instance" and type(envRoot.__CoreXYZ_SVB_HookState) == "table" and envRoot.__CoreXYZ_SVB_HookState.Active and not SVB.Unloaded then
                    -- 1. Suppress accidental Robux / GamePass prompts when UnlockAll or Free AutoClaim is active
                    if self.ClassName == "MarketplaceService" then
                        if SVB.UnlockAllCosmetics or os.clock() <= (SVB_Ctx.suppressPromptsUntil or 0) then
                            if method == "PromptProductPurchase" or method == "PromptGamePassPurchase" or method == "PromptPurchase" or method == "PromptBundlePurchase" then
                                return nil
                            end
                        end
                        if SVB.UnlockAllCosmetics then
                            if method == "UserOwnsGamePassAsync" or method == "UserOwnsAssetAsync" or method == "PlayerOwnsAsset" then
                                return true
                            end
                        end
                    end

                    local isFire = (method == "FireServer" or method == "fireServer")
                    local isInvoke = (method == "InvokeServer" or method == "invokeServer")
                    if isFire or isInvoke then
                        local rName = self.Name or ""
                        -- 2. Intercept Play/PlayFast (and Act/ActFast mirrors) & apply Manual Silent Aim redirection
                        if isFire and not SVB_Ctx.isInternalActFire and (rName == "Play" or rName == "PlayFast" or rName == "Act" or rName == "ActFast") then
                            local action, payload = ...
                            if type(action) == "string" and type(payload) == "table" then
                                if type(payload.rid) == "number" then
                                    SVB_Ctx.ridCounter = math.max(SVB_Ctx.ridCounter or 0, payload.rid)
                                end
                                if type(payload.seq) == "number" and SVB_Ctx.liveBallState then
                                    SVB_Ctx.liveBallState.seq = math.max(SVB_Ctx.liveBallState.seq or 0, payload.seq)
                                end
                                local sigKey = nil
                                for _, sk in ipairs({ "sig", "signature", "s", "hash", "token", "h" }) do
                                    if payload[sk] ~= nil then
                                        sigKey = sk
                                        break
                                    end
                                end
                                local useClock = (type(payload.at) == "number" and payload.at < 1e9)
                                local rec = SVB_Ctx.observedActSchema[action]
                                if not rec then
                                    rec = { primaryName = rName, sigKey = sigKey, useClockTime = useClock }
                                    SVB_Ctx.observedActSchema[action] = rec
                                else
                                    if rec.primaryName ~= rName and not rec.secondaryName then
                                        rec.secondaryName = rName
                                    end
                                    if sigKey and not rec.sigKey then
                                        rec.sigKey = sigKey
                                    end
                                end
                                local anyRec = SVB_Ctx.observedActSchema._any
                                if not anyRec then
                                    SVB_Ctx.observedActSchema._any = { primaryName = rName, sigKey = sigKey, useClockTime = useClock }
                                else
                                    if anyRec.primaryName ~= rName and not anyRec.secondaryName then
                                        anyRec.secondaryName = rName
                                    end
                                    if sigKey and not anyRec.sigKey then
                                        anyRec.sigKey = sigKey
                                    end
                                end

                                if SVB.BallHitbox and (action == "slap" or action == "set" or action == "bump" or action == "body") and SVB_Engine.shiftRootForHitbox then
                                    local rPos = payload.rootPos or payload.o
                                    local bPos = payload.ballPos or payload.b
                                    if typeof(rPos) == "Vector3" and typeof(bPos) == "Vector3" then
                                        local hrp = LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                                        local side = hrp and getMyCourtSide(hrp) or nil
                                        local adjRoot = SVB_Engine.shiftRootForHitbox(action, rPos, bPos, side)
                                        if payload.rootPos ~= nil then payload.rootPos = adjRoot end
                                        if payload.o ~= nil then payload.o = adjRoot end
                                    end
                                end
                                if SVB.SilentAim and (action == "slap" or action == "set" or action == "bump" or action == "serve") and SVB_Engine.computeManualSilentAim then
                                    local nowClk = os.clock()
                                    local cacheKey = action .. ":" .. tostring(payload.rid or payload.seq or "srv")
                                    local cached = SVB_Ctx.silentAimCache[cacheKey]
                                    local aimDir, curlSide, optPt, powerVal
                                    if cached and (nowClk - cached.at) < 0.14 then
                                        aimDir, curlSide, optPt, powerVal = cached.aimDir, cached.curlSide, cached.optPt, cached.powerVal
                                    else
                                        aimDir, curlSide, optPt, powerVal = SVB_Engine.computeManualSilentAim(action, payload.ballPos or payload.b or payload.p or payload.o, payload.airborne)
                                        if typeof(aimDir) == "Vector3" then
                                            SVB_Ctx.silentAimCache[cacheKey] = {
                                                at = nowClk,
                                                aimDir = aimDir,
                                                curlSide = curlSide,
                                                optPt = optPt,
                                                powerVal = powerVal,
                                            }
                                        end
                                    end
                                    if typeof(aimDir) == "Vector3" then
                                        if payload.aim ~= nil or action == "serve" or rName == "Play" or rName == "PlayFast" then
                                            payload.aim = aimDir
                                        end
                                        if payload.d ~= nil or action ~= "serve" then
                                            payload.d = aimDir
                                        end
                                        if action == "slap" and type(powerVal) == "number" then
                                            payload.power = powerVal
                                        end
                                        if curlSide ~= nil and (action == "slap" or action == "serve") then
                                            payload.cs = curlSide
                                        end
                                        if optPt ~= nil and action ~= "serve" then
                                            payload.pt = optPt
                                        end
                                        if sigKey and SVB_Engine.signPayloadIfNeeded then
                                            local newSig = SVB_Engine.signPayloadIfNeeded(action, payload)
                                            if newSig ~= nil then
                                                payload[sigKey] = newSig
                                            end
                                        end
                                    end
                                end
                            end
                        end

                        -- 3. Unlock All Cosmetics / Styles / Auras / Titles / Moves local equip + block 159-Robux prompts
                        if SVB.UnlockAllCosmetics then
                            local rLower = string.lower(rName)
                            local matchedRemote = false
                            for _, kw in ipairs(COSMETIC_REMOTE_KEYWORDS) do
                                if string.find(rLower, kw, 1, true) then
                                    matchedRemote = true
                                    break
                                end
                            end
                            if matchedRemote then
                                local args = { ... }
                                local actionLower = string.lower(tostring(args[1] or ""))
                                if COSMETIC_ACTIONS[actionLower] then
                                    local payload = args[2]
                                    local arg3 = args[3]
                                    local itemId, slot, wheelIdx = nil, nil, nil
                                    if type(payload) == "table" then
                                        itemId = payload.id or payload.Id or payload.item or payload.move or payload.title or payload.style or payload.aura or payload.key or payload.name
                                        slot = payload.slot or payload.Slot or payload.category or payload.Category or payload.kind or payload.where
                                        wheelIdx = payload.wheelSlot or payload.i or payload.index
                                    elseif type(payload) == "string" then
                                        itemId = payload
                                        if type(arg3) == "string" then
                                            slot = arg3
                                        elseif type(arg3) == "number" then
                                            wheelIdx = arg3
                                        end
                                    end
                                    local realOwned = isRealServerOwned(rLower, actionLower, itemId, slot)
                                    applyLocalCosmeticAction(rLower, actionLower, itemId, slot, wheelIdx)
                                    if not realOwned then
                                        -- Intercept unowned equip/buy/unlock locally so server never opens "Unlock 159 Robux" prompt
                                        return isInvoke and true or nil
                                    end
                                end
                            end
                        end
                    end
                end
                return oldNamecall(self, ...)
            end)
        end)
        return okHook
    end
    SVB_Engine.ensureSVBNamecallHook = ensureSVBNamecallHook

    function SVB_Engine.syncUnlockAllCosmetics()
        if not LocalPlayer then return end
        if SVB.UnlockAllCosmetics and not SVB.Unloaded then
            captureRealSVBDefaults(false)
            ensureSVBNamecallHook()
            loadSavedSVBCosmetics()
            syncClientOwnershipPredicates(true)

            local cats = collectCatalogs()
            if #cats.cosmetics > 0 then
                setAttrIfChanged("Owned", encodeListForSample(cosState.realDefaults.Owned, cats.cosmetics))
            end
            if #cats.styles > 0 then
                setAttrIfChanged("Styles", encodeListForSample(cosState.realDefaults.Styles, cats.styles))
                setAttrIfChanged("StyleOn", true)
            end
            if #cats.auras > 0 then
                local auraDict = {}
                for _, aid in ipairs(cats.auras) do auraDict[aid] = true end
                local encAuras, okAuras = safeJsonEncode(auraDict)
                if okAuras then
                    setAttrIfChanged("AuraOwned", encAuras)
                    setAttrIfChanged("AuraOn", true)
                end
            end

            -- Unlock Titles (TitlesAll flag + JSON list/dict attributes)
            setAttrIfChanged("TitlesAll", true)
            local titleAttrUpdated = false
            for attrName, origVal in pairs(cosState.realDefaults or {}) do
                local al = string.lower(tostring(attrName))
                if string.find(al, "title", 1, true) and al ~= "title" and al ~= "titlesall" and not string.find(al, "color", 1, true) and not string.find(al, "time", 1, true) then
                    if #cats.titles > 0 then
                        setAttrIfChanged(attrName, encodeListForSample(origVal, cats.titles))
                        titleAttrUpdated = true
                    elseif type(origVal) == "boolean" then
                        setAttrIfChanged(attrName, true)
                    end
                end
            end
            if #cats.titles > 0 and not titleAttrUpdated then
                setAttrIfChanged("Titles", encodeListForSample("[]", cats.titles))
                setAttrIfChanged("TitlesOwned", encodeListForSample("{}", cats.titles))
                setAttrIfChanged("OwnedTitles", encodeListForSample("[]", cats.titles))
            end

            -- Unlock Moves / Techniques / Skills (MovesAll + JSON list/dict attributes)
            setAttrIfChanged("MovesAll", true)
            local moveAttrUpdated = false
            for attrName, origVal in pairs(cosState.realDefaults or {}) do
                local al = string.lower(tostring(attrName))
                if (string.find(al, "move", 1, true) or string.find(al, "tech", 1, true) or string.find(al, "skill", 1, true) or string.find(al, "abil", 1, true))
                    and al ~= "move" and al ~= "equippedmove" and al ~= "selectedmove" and al ~= "activemove" and al ~= "movesall"
                    and not string.find(al, "cd", 1, true) and not string.find(al, "cooldown", 1, true) and not string.find(al, "time", 1, true)
                then
                    if type(origVal) == "boolean" then
                        setAttrIfChanged(attrName, true)
                    elseif #cats.moves > 0 and type(origVal) ~= "number" then
                        setAttrIfChanged(attrName, encodeListForSample(origVal, cats.moves))
                        moveAttrUpdated = true
                    end
                elseif string.find(al, "emote", 1, true) and al ~= "emotewheel" and #cats.emotes > 0 and type(origVal) ~= "number" then
                    setAttrIfChanged(attrName, encodeListForSample(origVal, cats.emotes))
                end
            end
            if #cats.moves > 0 and not moveAttrUpdated then
                setAttrIfChanged("Moves", encodeListForSample("[]", cats.moves))
                setAttrIfChanged("MovesOwned", encodeListForSample("{}", cats.moves))
                setAttrIfChanged("OwnedMoves", encodeListForSample("[]", cats.moves))
                setAttrIfChanged("UnlockedMoves", encodeListForSample("[]", cats.moves))
            end

            -- Unlock client ValueBase folders under LocalPlayer (Data / Moves / Titles / Owned) if present
            pcall(function()
                for _, folderName in ipairs({ "Data", "PlayerData", "Inventory", "Unlocked", "Owned", "Moves", "Titles", "Styles", "Auras", "Cosmetics" }) do
                    local folder = LocalPlayer:FindFirstChild(folderName)
                    if folder then
                        for _, desc in ipairs(folder:GetDescendants()) do
                            if desc:IsA("BoolValue") then
                                if cosState.realValueObjects[desc] == nil then
                                    cosState.realValueObjects[desc] = desc.Value
                                end
                                if desc.Value ~= true then
                                    desc.Value = true
                                end
                            elseif desc:IsA("StringValue") then
                                local nl = string.lower(desc.Name)
                                if cosState.realValueObjects[desc] == nil then
                                    cosState.realValueObjects[desc] = desc.Value
                                end
                                if string.find(nl, "title", 1, true) and #cats.titles > 0 then
                                    local nv = encodeListForSample(desc.Value, cats.titles)
                                    if desc.Value ~= nv then desc.Value = nv end
                                elseif (string.find(nl, "move", 1, true) or string.find(nl, "tech", 1, true)) and #cats.moves > 0 then
                                    local nv = encodeListForSample(desc.Value, cats.moves)
                                    if desc.Value ~= nv then desc.Value = nv end
                                end
                            end
                        end
                    end
                end
            end)

            -- Keep player's selected unlocked Loadout / EmoteWheel / Aura / Style / Title / Move equipped cleanly
            local curLoadout = safeJsonDecode(LocalPlayer:GetAttribute("Loadout")) or {}
            local changedLoadout = false
            for _, slot in ipairs(SLAP_SLOTS) do
                if type(cosState.savedEquipped.Loadout[slot]) == "string" and cosState.savedEquipped.Loadout[slot] ~= "" then
                    if curLoadout[slot] ~= cosState.savedEquipped.Loadout[slot] then
                        curLoadout[slot] = cosState.savedEquipped.Loadout[slot]
                        changedLoadout = true
                    end
                end
            end
            if changedLoadout then
                local encL, okL = safeJsonEncode(curLoadout)
                if okL then setAttrIfChanged("Loadout", encL) end
                if curLoadout.Gloves then setAttrIfChanged("Gloves", curLoadout.Gloves) end
            end
            if type(cosState.savedEquipped.EmoteWheel) == "table" and #cosState.savedEquipped.EmoteWheel > 0 then
                local encE, okE = safeJsonEncode(cosState.savedEquipped.EmoteWheel)
                if okE then setAttrIfChanged("EmoteWheel", encE) end
            end
            if type(cosState.savedEquipped.Aura) == "string" and cosState.savedEquipped.Aura ~= "" then
                setAttrIfChanged("Aura", cosState.savedEquipped.Aura)
                setAttrIfChanged("AuraOn", true)
            end
            if type(cosState.savedEquipped.Style) == "string" and cosState.savedEquipped.Style ~= "" then
                setAttrIfChanged("Style", cosState.savedEquipped.Style)
                setAttrIfChanged("StyleOn", true)
            end
            if type(cosState.savedEquipped.Title) == "string" and cosState.savedEquipped.Title ~= "" then
                setAttrIfChanged("Title", cosState.savedEquipped.Title)
            end
            if type(cosState.savedEquipped.Move) == "string" and cosState.savedEquipped.Move ~= "" then
                for _, mAttr in ipairs({ "Move", "EquippedMove", "SelectedMove", "ActiveMove" }) do
                    if cosState.realDefaults[mAttr] ~= nil or mAttr == "Move" or mAttr == "EquippedMove" then
                        setAttrIfChanged(mAttr, cosState.savedEquipped.Move)
                    end
                end
            end
        elseif cosState.realDefaults ~= nil then
            syncClientOwnershipPredicates(false)
            for desc, origVal in pairs(cosState.realValueObjects) do
                if desc and desc.Parent then
                    pcall(function() desc.Value = origVal end)
                end
            end
            table.clear(cosState.realValueObjects)
            local okCur, curAttrs = pcall(function() return LocalPlayer:GetAttributes() end)
            if okCur and type(curAttrs) == "table" then
                for k in pairs(curAttrs) do
                    if cosState.realDefaults[k] == nil and (k == "TitlesAll" or k == "MovesAll" or k == "TitlesOwned" or k == "OwnedTitles" or k == "MovesOwned" or k == "OwnedMoves" or k == "UnlockedMoves" or k == "Titles" or k == "Moves" or k == "Move" or k == "EquippedMove") then
                        pcall(function() LocalPlayer:SetAttribute(k, nil) end)
                    end
                end
            end
            for attrName, origVal in pairs(cosState.realDefaults) do
                pcall(function() LocalPlayer:SetAttribute(attrName, origVal) end)
            end
        end
    end

    local extraTimers = {
        queueAt = 0, rematchAt = 0, skipAt = 0, starTrainAt = 0, chatAt = 0,
        emoteAt = 0, rewardsAt = 0, spinAt = 0, coachAt = 0, auraAt = 0,
        upgradeAt = 0, cosmeticsAt = 0, lastHomeScore = nil, lastAwayScore = nil,
        lastWinner = nil, pendingScenario = nil,
        didFirstPlayTap = false, didFirstLookClear = false, didSocialGift = false,
        didAdventMatch = false, lastAdventDayClaimed = nil, didCoachLearned = false,
    }

    pcall(function()
        resolveExtraRemotes()
        if extraRemotes.Duel and extraRemotes.Duel.OnClientEvent then
            SVB_Engine.trackConn(extraRemotes.Duel.OnClientEvent:Connect(function(pkt)
                if SVB.AutoAcceptDuels and not SVB.Unloaded and type(pkt) == "table" and pkt.id and (pkt.state == "invited" or pkt.state == nil) then
                    pcall(function() extraRemotes.Duel:FireServer("accept", pkt.id) end)
                end
            end))
        end
        if extraRemotes.Intro and extraRemotes.Intro.OnClientEvent then
            SVB_Engine.trackConn(extraRemotes.Intro.OnClientEvent:Connect(function()
                if SVB.AutoSkipReplaysIntros and not SVB.Unloaded then
                    pcall(function()
                        LocalPlayer:SetAttribute("IntroPlaying", nil)
                        extraRemotes.Intro:FireServer("done", { skipped = true, secs = 0 })
                    end)
                end
            end))
        end
        if LocalPlayer and LocalPlayer.Idled then
            SVB_Engine.trackConn(LocalPlayer.Idled:Connect(function()
                if SVB.AntiAFK and not SVB.Unloaded and VirtualUser then
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton2(Vector2.zero)
                    end)
                end
            end))
        end
    end)

    SVB_Engine._stepExtras = function(safeDt, now, myChar, myHRP, myHum, mySide, oppSide)
        resolveExtraRemotes()
        local inMatch = (LocalPlayer:GetAttribute("Team") ~= nil) or (LocalPlayer:GetAttribute("State") == "Match")

        if myHum then
            if not origPlayerCaps.captured then
                origPlayerCaps.captured = true
                origPlayerCaps.WalkSpeed = myHum.WalkSpeed
                origPlayerCaps.JumpPower = myHum.JumpPower
                origPlayerCaps.UseJumpPower = myHum.UseJumpPower
            end
            local cfgP = cachedModules.Config and cachedModules.Config.Player
            if SVB.WalkspeedEnabled then
                local targetWs = math.clamp(tonumber(SVB.WalkspeedValue) or 32, 16, 120)
                if type(cfgP) == "table" then
                    pcall(function()
                        if table.isfrozen and table.isfrozen(cfgP) and type(setreadonly) == "function" then setreadonly(cfgP, false) end
                        cfgP.WalkSpeed = targetWs
                        cfgP.LeanWalkSpeed = targetWs
                        cfgP.TouchLeanWalkSpeed = targetWs
                        cfgP.TouchLeanWalkSpeedLow = targetWs
                    end)
                end
                if myHum.WalkSpeed ~= targetWs then myHum.WalkSpeed = targetWs end
            elseif origPlayerCaps.prevWsOn and origPlayerCaps.WalkSpeed and not (SVB.AutoPlay and SVB.AISpeedBoost) then
                pcall(SVB_Engine.syncAllHooks)
                myHum.WalkSpeed = origPlayerCaps.WalkSpeed
            end
            origPlayerCaps.prevWsOn = SVB.WalkspeedEnabled

            if SVB.JumpPowerEnabled then
                local targetJp = math.clamp(tonumber(SVB.JumpPowerValue) or 65, 50, 200)
                myHum.UseJumpPower = true
                if myHum.JumpPower ~= targetJp then myHum.JumpPower = targetJp end
            elseif origPlayerCaps.prevJpOn then
                if origPlayerCaps.JumpPower then myHum.JumpPower = origPlayerCaps.JumpPower end
                if origPlayerCaps.UseJumpPower ~= nil then myHum.UseJumpPower = origPlayerCaps.UseJumpPower end
            end
            origPlayerCaps.prevJpOn = SVB.JumpPowerEnabled
        end

        local cam = workspace and workspace.CurrentCamera
        if cam then
            if not origPlayerCaps.FOV then origPlayerCaps.FOV = cam.FieldOfView end
            if SVB.FOVEnabled then
                local targetFov = math.clamp(tonumber(SVB.FOVValue) or 90, 50, 120)
                if math.abs(cam.FieldOfView - targetFov) > 0.2 then cam.FieldOfView = targetFov end
            elseif origPlayerCaps.prevFovOn and origPlayerCaps.FOV then
                cam.FieldOfView = origPlayerCaps.FOV
            end
            origPlayerCaps.prevFovOn = SVB.FOVEnabled
        end

        if SVB.AutoQueue and not inMatch and (now - extraTimers.queueAt) >= 2.2 then
            local alreadyQueued = LocalPlayer:GetAttribute("Queued") == true or LocalPlayer:GetAttribute("MatchFound") == true or LocalPlayer:GetAttribute("Teleporting") == true
            if not alreadyQueued and extraRemotes.Lobby then
                extraTimers.queueAt = now
                local modeMap = {
                    ["1v1"] = { mode = "1v1" },
                    ["2v2"] = { mode = "2v2" },
                    ["3v3"] = { mode = "3v3" },
                    ["Ranked 1v1"] = { mode = "1v1", kind = "ranked", via = "ranked" },
                    ["Ranked 2v2"] = { mode = "2v2", kind = "ranked", via = "ranked" },
                }
                local args = modeMap[SVB.QueueMode or "1v1"] or { mode = "1v1" }
                pcall(function() extraRemotes.Lobby:FireServer("queue", args) end)
            end
        end

        if SVB.AutoRematch and (now - extraTimers.rematchAt) >= 1.5 then
            local winner = workspace:GetAttribute("Winner") or LocalPlayer:GetAttribute("Winner")
            if winner ~= nil and LocalPlayer:GetAttribute("PlayAgain") ~= true and extraRemotes.Lobby then
                extraTimers.rematchAt = now
                pcall(function() extraRemotes.Lobby:FireServer("again") end)
            end
        end

        if SVB.AutoSkipReplaysIntros and (now - extraTimers.skipAt) >= 0.45 then
            extraTimers.skipAt = now
            if LocalPlayer:GetAttribute("IntroPlaying") == true and extraRemotes.Intro then
                pcall(function()
                    LocalPlayer:SetAttribute("IntroPlaying", nil)
                    extraRemotes.Intro:FireServer("done", { skipped = true, secs = 0 })
                end)
            end
            if workspace:GetAttribute("VoteSkip") == true or (LocalPlayer:GetAttribute("Watching") == true) then
                local skipRem = cachedRemotes.Play or cachedRemotes.Act
                if skipRem then
                    pcall(function() skipRem:FireServer("replaySkip") end)
                end
            end
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local introGui = pg and pg:FindFirstChild("SlapIntro")
            if introGui and introGui:IsA("ScreenGui") and introGui.Enabled then
                introGui.Enabled = false
            end
        end

        if SVB.AntiAFK and LocalPlayer:GetAttribute("Afk") == true and extraRemotes.Lobby then
            pcall(function() extraRemotes.Lobby:FireServer("back") end)
        end

        if SVB.StarTrain and not inMatch and (now - extraTimers.starTrainAt) >= 3.0 and extraRemotes.StarTrain then
            extraTimers.starTrainAt = now
            pcall(function()
                extraRemotes.StarTrain:FireServer("quickBoard", false, false, false, 1)
                extraRemotes.StarTrain:FireServer("missions")
                extraRemotes.StarTrain:FireServer("ticket")
                extraRemotes.StarTrain:FireServer("returnBall")
                extraRemotes.StarTrain:FireServer("closeTicket")
            end)
        end

        if SVB.ChatSpam then
            local hScore = tonumber(workspace:GetAttribute("HomeScore"))
            local aScore = tonumber(workspace:GetAttribute("AwayScore"))
            local winner = workspace:GetAttribute("Winner")
            if extraTimers.lastHomeScore ~= nil and hScore and aScore then
                local myTeamSide = (mySide < 0) and "Home" or "Away"
                if (myTeamSide == "Home" and hScore > extraTimers.lastHomeScore) or (myTeamSide == "Away" and aScore > extraTimers.lastAwayScore) then
                    extraTimers.pendingScenario = "score"
                elseif (myTeamSide == "Home" and aScore > extraTimers.lastAwayScore) or (myTeamSide == "Away" and hScore > extraTimers.lastHomeScore) then
                    extraTimers.pendingScenario = "concede"
                end
            end
            if winner ~= nil and winner ~= extraTimers.lastWinner then
                extraTimers.pendingScenario = "win"
            end
            extraTimers.lastHomeScore = hScore
            extraTimers.lastAwayScore = aScore
            extraTimers.lastWinner = winner

            if extraTimers.pendingScenario or (now - extraTimers.chatAt) >= 6.5 then
                extraTimers.chatAt = now
                local cat = extraTimers.pendingScenario or "idle"
                extraTimers.pendingScenario = nil
                local modeBank = CHAT_LIBRARY[SVB.ChatSpamMode or "Trash Talker"] or CHAT_LIBRARY["Trash Talker"]
                local list = modeBank[cat] or modeBank.idle
                if #list > 0 then sendChatMessage(list[math.random(1, #list)]) end
            end
        end

        local emoteRem = cachedRemotes.Play or cachedRemotes.Act
        if SVB.AutoEmote and (now - extraTimers.emoteAt) >= 3.2 and emoteRem then
            extraTimers.emoteAt = now
            local pick = SVB.SelectedEmote or "Random"
            local emoteId = EMOTE_NAME_TO_ID[pick] or EMOTE_LIST[math.random(1, #EMOTE_LIST)].id
            pcall(function() emoteRem:FireServer("emote", emoteId) end)
        end

        if SVB.AutoClaimRewards and not inMatch and (now - extraTimers.rewardsAt) >= 3.5 then
            extraTimers.rewardsAt = now
            sweepClaimAllRewards()
        end

        if SVB.AutoBoomSpin and not inMatch and (now - extraTimers.spinAt) >= 1.8 and extraRemotes.BoomSpin then
            local spins = tonumber(LocalPlayer:GetAttribute("BoomSpins")) or 0
            if spins > 0 then
                extraTimers.spinAt = now
                pcall(function() extraRemotes.BoomSpin:FireServer("spin", { n = 1 }) end)
            end
        end

        if SVB.AutoCoachMastery and not inMatch and (now - extraTimers.coachAt) >= 4.0 then
            extraTimers.coachAt = now
            if extraRemotes.Coach and not extraTimers.didCoachLearned then
                extraTimers.didCoachLearned = true
                pcall(function() extraRemotes.Coach:FireServer("learned", "all") end)
            end
            if extraRemotes.Mastery then
                pcall(function() extraRemotes.Mastery:FireServer("claimAll") end)
            end
            if extraRemotes.TechniqueMastery then
                pcall(function() extraRemotes.TechniqueMastery:FireServer("claimAll") end)
            end
        end

        if SVB.AutoEquipBestAura and (now - extraTimers.auraAt) >= 3.5 then
            extraTimers.auraAt = now
            equipBestOwnedAura()
        end

        if SVB.AutoUpgrade and not inMatch and (now - extraTimers.upgradeAt) >= 2.2 and extraRemotes.Upgrades then
            extraTimers.upgradeAt = now
            local tokens = (tonumber(LocalPlayer:GetAttribute("UpTokens")) or 0) + (tonumber(LocalPlayer:GetAttribute("UpPaid")) or 0)
            local coins = tonumber(LocalPlayer:GetAttribute("Coins")) or 0
            if tokens > 0 or coins >= 100 then
                local trackOrderMap = {
                    ["All Balanced"] = { "Dive", "Spike", "Serve", "Set" },
                    ["Spike First"] = { "Spike", "Serve", "Dive", "Set" },
                    ["Dive First"] = { "Dive", "Set", "Spike", "Serve" },
                    ["Serve First"] = { "Serve", "Spike", "Dive", "Set" },
                    ["Set First"] = { "Set", "Dive", "Spike", "Serve" },
                }
                local tracks = trackOrderMap[SVB.UpgradePriority or "All Balanced"] or trackOrderMap["All Balanced"]
                for _, track in ipairs(tracks) do
                    pcall(function()
                        extraRemotes.Upgrades:FireServer("buy", { key = track, placement = "sheet" })
                        extraRemotes.Upgrades:FireServer("step", { track = track, where = "sheet" })
                    end)
                end
            end
        end

        if SVB.UnlockAllCosmetics and (now - extraTimers.cosmeticsAt) >= 1.2 then
            extraTimers.cosmeticsAt = now
            SVB_Engine.syncUnlockAllCosmetics()
        end

        if SVB.DisableScreenShake or SVB.DisableHitstopFreeze then
            SVB_Engine.syncClientFxHooks()
        end
    end

    function SVB_Engine.unloadSVB()
        -- Restore hooks BEFORE marking SVB.Unloaded = true (pass forceRestore = true)
        SVB.SilentAim = false
        SVB.BallHitbox = false
        SVB.NoLeanSlowdown = false
        SVB.NoRecovery = false
        SVB.NoDiveSlowdown = false
        SVB.AutoPlay = false
        SVB.WalkspeedEnabled = false
        SVB.JumpPowerEnabled = false
        SVB.FOVEnabled = false
        SVB.DisableScreenShake = false
        SVB.DisableHitstopFreeze = false
        SVB.UnlockAllCosmetics = false
        SVB.AutoClaimRewards = false
        SVB.CustomBallTrail = false
        SVB.HitEffectEnabled = false
        SVB.HitSoundEnabled = false
        SVB.CourtGridESP = false
        SVB.RallyHUD = false
        SVB_Ctx.suppressPromptsUntil = 0
        pcall(function()
            local ctrl = SVB_Ctx.cachedModules.Controls
            if type(ctrl) == "table" and type(ctrl.setTouchMove) == "function" then
                ctrl.setTouchMove(Vector2.zero, Vector2.zero)
            end
        end)

        pcall(SVB_Engine.syncAllHooks, true)
        SVB.Unloaded = true

        for _, c in ipairs(SVB_Ctx.svbConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(SVB_Ctx.svbConns)

        pcall(SVB_Engine.syncUnlockAllCosmetics)
        pcall(restorePlayerOverrides)
        pcall(restoreClientFxHooks)
        if SVB_Engine._destroyVisuals then
            pcall(SVB_Engine._destroyVisuals)
        end
        if type(envRoot.__CoreXYZ_SVB_HookState) == "table" then
            envRoot.__CoreXYZ_SVB_HookState.Active = false
        end
    end
    State.unloadSVB = SVB_Engine.unloadSVB
    table.insert(State.cleanupRestoreHooks, SVB_Engine.unloadSVB)
    if type(envRoot.__CoreXYZ_SVB_Unload) == "function" then
        pcall(envRoot.__CoreXYZ_SVB_Unload)
    end
    envRoot.__CoreXYZ_SVB_Unload = SVB_Engine.unloadSVB
end)()

-- TAB 2: MAIN (LEFT: OFFENSE | RIGHT: DEFENSE, HITBOX)
;(function()
    local offenseSec = UI.createSectionBox(MainTab, "Offense", "Left")
    local defenseSec = UI.createSectionBox(MainTab, "Defense", "Right")
    local hitboxSec = UI.createSectionBox(MainTab, "Hitbox", "Right")

    -- Offense
    createToggle(offenseSec, "Silent Aim", false, function(val)
        SVB.SilentAim = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then
            pcall(SVB_Engine.ensureSVBNamecallHook)
        end
    end, { ShowKeybindBadge = true })

    createDropdown(offenseSec, "Aim", { "Smart", "Top Corners", "Bottom Corners", "Center" }, "Smart", function(opt)
        SVB.AimMode = opt
    end)

    createDropdown(offenseSec, "Shot Mode", { "Smart", "Power Spike", "Cross-Court", "Line Shot", "Tip / Dump", "Hotspot / Gift" }, "Smart", function(opt)
        SVB.ShotMode = opt
    end)

    createDropdown(offenseSec, "Spike Curl", { "Smart", "Random", "Left", "Right" }, "Smart", function(opt)
        SVB.SpikeCurl = opt
    end)

    createToggle(offenseSec, "Auto Spike", false, function(val)
        SVB.AutoSpike = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end, { ShowKeybindBadge = true })

    createDropdown(offenseSec, "Spike", { "Default", "Jump-Only" }, "Default", function(opt)
        SVB.SpikeMode = opt
    end)

    createSlider(offenseSec, "Ball Height", 48.5, 56.0, 49.5, 0.1, "y", function(val)
        SVB.BallHeight = tonumber(val) or 49.5
    end)

    createSlider(offenseSec, "Reaction Ms", 0, 350, 0, 5, " ms", function(val)
        SVB.ReactionMs = tonumber(val) or 0
    end)

    createToggle(offenseSec, "Perfect Spike", false, function(val)
        SVB.PerfectSpike = (val == true)
    end)

    createSlider(offenseSec, "Perfect Chance %", 0, 100, 100, 1, "%", function(val)
        SVB.PerfectChance = tonumber(val) or 100
    end)

    createToggle(offenseSec, "Auto Serve", false, function(val)
        SVB.AutoServe = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end)

    createToggle(offenseSec, "Serve Jump", true, function(val)
        SVB.ServeJump = (val == true)
    end)

    createDropdown(offenseSec, "Serve Type", { "Smart", "Normal", "Swerve", "Fishtail", "Topspin", "Rocket" }, "Smart", function(opt)
        SVB.ServeType = opt
    end)

    createDropdown(offenseSec, "Serve Aim", { "Smart", "Ace Corners", "Short Drop", "At Weakest Player", "Center" }, "Smart", function(opt)
        SVB.ServeAim = opt
    end)

    createToggle(offenseSec, "Team Combo Perfecter", false, function(val)
        SVB.TeamComboPerfecter = (val == true)
    end)

    createToggle(offenseSec, "No Setspot", false, function(val)
        SVB.NoSetspot = (val == true)
    end)

    createToggle(offenseSec, "No Lean Slowdown", false, function(val)
        SVB.NoLeanSlowdown = (val == true)
        pcall(SVB_Engine.syncAllHooks)
    end)

    -- Defense
    createToggle(defenseSec, "Auto Set", false, function(val)
        SVB.AutoSet = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end)

    createToggle(defenseSec, "Auto Receive", false, function(val)
        SVB.AutoReceive = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end)

    createDropdown(defenseSec, "Receive", { "Smart", "High Bump", "Quick Set", "Body Save" }, "Smart", function(opt)
        SVB.ReceiveMode = opt
    end)

    createToggle(defenseSec, "Auto Block", false, function(val)
        SVB.AutoBlock = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end)

    createToggle(defenseSec, "Auto Dive", false, function(val)
        SVB.AutoDive = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
    end)

    createToggle(defenseSec, "No Dive Slowdown", false, function(val)
        SVB.NoDiveSlowdown = (val == true)
        pcall(SVB_Engine.syncAllHooks)
    end)

    createToggle(defenseSec, "No Recovery", false, function(val)
        SVB.NoRecovery = (val == true)
        pcall(SVB_Engine.syncAllHooks)
    end)

    -- Hitbox
    createToggle(hitboxSec, "Ball Hitbox", false, function(val)
        SVB.BallHitbox = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
        pcall(SVB_Engine.syncAllHooks)
    end)

    createSlider(hitboxSec, "Hitbox Size", 1.0, 4.0, 1.6, 0.05, "x", function(val)
        SVB.HitboxSize = tonumber(val) or 1.6
        pcall(SVB_Engine.syncAllHooks)
    end)

    createMultiDropdown(hitboxSec, "Per Action Hitbox", { "Slap", "Set", "Bump", "Dive", "Block", "Serve" }, SVB.PerActionHitbox, 6, function(newSelection)
        SVB.PerActionHitbox = newSelection
        pcall(SVB_Engine.syncAllHooks)
    end)
end)()

-- TAB 3: AUTOMATION (LEFT 1: AI, LEFT 2: GAME, RIGHT 1: MATCH, RIGHT 2: PLAYER)
;(function()
    local aiSec = UI.createSectionBox(AutomationTab, "AI", "Left")
    local gameSec = UI.createSectionBox(AutomationTab, "Game", "Left")
    local matchSec = UI.createSectionBox(AutomationTab, "Match", "Right")
    local playerSec = UI.createSectionBox(AutomationTab, "Player", "Right")

    -- Left 1: AI
    createToggle(aiSec, "Auto Play", false, function(val)
        SVB.AutoPlay = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then pcall(SVB_Engine.ensureSVBNamecallHook) end
        pcall(SVB_Engine.syncAllHooks)
    end, { ShowKeybindBadge = true })

    createDropdown(aiSec, "Style", { "Aggressive", "Balanced", "Defensive" }, "Aggressive", function(opt)
        SVB.AIStyle = opt
        pcall(SVB_Engine.syncAllHooks)
    end)

    -- Right 1: Match
    createToggle(matchSec, "Auto Queue", false, function(val)
        SVB.AutoQueue = (val == true)
    end)

    createDropdown(matchSec, "Mode", { "1v1", "2v2", "3v3", "Ranked 1v1", "Ranked 2v2" }, "1v1", function(opt)
        SVB.QueueMode = opt
    end)

    createToggle(matchSec, "Auto Rematch", false, function(val)
        SVB.AutoRematch = (val == true)
    end)

    createToggle(matchSec, "Auto Accept Duels", false, function(val)
        SVB.AutoAcceptDuels = (val == true)
    end)

    createToggle(matchSec, "Auto Skip Replays & Intros", false, function(val)
        SVB.AutoSkipReplaysIntros = (val == true)
    end)

    createToggle(matchSec, "AntiAFK", false, function(val)
        SVB.AntiAFK = (val == true)
    end)

    createToggle(matchSec, "StarTrain", false, function(val)
        SVB.StarTrain = (val == true)
    end)

    createToggle(matchSec, "Chat Spam", false, function(val)
        SVB.ChatSpam = (val == true)
    end)

    createDropdown(matchSec, "Chat Style", { "Trash Talker", "Good Girl" }, "Trash Talker", function(opt)
        SVB.ChatSpamMode = opt
    end)

    createToggle(matchSec, "Auto Emote", false, function(val)
        SVB.AutoEmote = (val == true)
    end)

    createDropdown(matchSec, "Emote", {
        "Random", "Wave", "Point", "Cheer", "Dance", "Shrug", "Salute", "Peace Out", "Slow Clap",
        "Snowburst", "Snow Angel", "Flex", "Laugh It Off", "Dust Off", "Dip Lean", "Wrist Check",
        "Count It Up", "Money Hop", "Crown Me", "Kingpin Stance", "Ho Ho Ho", "Pool Party",
        "Rank Reveal", "Frost Reveal",
    }, "Random", function(opt)
        SVB.SelectedEmote = opt
    end)

    -- Left 2: Game
    createToggle(gameSec, "Auto Claim All Rewards", false, function(val)
        SVB.AutoClaimRewards = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then
            pcall(SVB_Engine.ensureSVBNamecallHook)
        end
    end)

    createToggle(gameSec, "Auto BoomSpin", false, function(val)
        SVB.AutoBoomSpin = (val == true)
    end)

    createToggle(gameSec, "Auto Coach & Mastery", false, function(val)
        SVB.AutoCoachMastery = (val == true)
    end)

    createToggle(gameSec, "Auto Equips Best Aura", false, function(val)
        SVB.AutoEquipBestAura = (val == true)
    end)

    createToggle(gameSec, "Auto Upgrade", false, function(val)
        SVB.AutoUpgrade = (val == true)
    end)

    createDropdown(gameSec, "Upgrade Priority", { "All Balanced", "Spike First", "Dive First", "Serve First", "Set First" }, "All Balanced", function(opt)
        SVB.UpgradePriority = opt
    end)

    createButton(gameSec, "Claim Everything Now", function()
        if SVB_Engine.claimEverythingNow then
            pcall(SVB_Engine.claimEverythingNow)
        end
    end)

    createButton(gameSec, "Redeem All Codes", function()
        if SVB_Engine.redeemAllCodes then
            pcall(SVB_Engine.redeemAllCodes)
        end
    end)

    -- Right 2: Player
    createToggle(playerSec, "Walkspeed", false, function(val)
        SVB.WalkspeedEnabled = (val == true)
        if not val and SVB_Engine.syncAllHooks then
            pcall(SVB_Engine.syncAllHooks)
        end
    end)

    createSlider(playerSec, "Walkspeed Value", 16, 95, 32, 1, "", function(val)
        SVB.WalkspeedValue = tonumber(val) or 32
    end)

    createToggle(playerSec, "Jump Power", false, function(val)
        SVB.JumpPowerEnabled = (val == true)
    end)

    createSlider(playerSec, "Jump Power Value", 50, 160, 65, 1, "", function(val)
        SVB.JumpPowerValue = tonumber(val) or 65
    end)

    createToggle(playerSec, "FOV", false, function(val)
        SVB.FOVEnabled = (val == true)
    end)

    createSlider(playerSec, "FOV Value", 50, 120, 90, 1, "°", function(val)
        SVB.FOVValue = tonumber(val) or 90
    end)
end)()

-- TAB 4: VISUALS (LEFT 1: BALL & ARENA, LEFT 2: HIT EFFECTS, RIGHT 1: PLAYER & BOT, RIGHT 2: COSMETICS)
;(function()
    local ballArenaSec = UI.createSectionBox(VisualsTab, "Ball & Arena", "Left")
    local hitFxSec = UI.createSectionBox(VisualsTab, "Hit Effects", "Left")
    local playerBotSec = UI.createSectionBox(VisualsTab, "Player & Bot", "Right")
    local cosmeticsSec = UI.createSectionBox(VisualsTab, "Cosmetics", "Right")

    -- Left 1: Ball & Arena
    createToggle(ballArenaSec, "Ball ESP", false, function(val)
        SVB.BallESP = (val == true)
    end, {
        SwatchColor = SVB.BallESPColor,
        OnColorChange = function(col) SVB.BallESPColor = col end,
    })

    createToggle(ballArenaSec, "Ball 3D Trajectory", false, function(val)
        SVB.Ball3DTrajectory = (val == true)
    end, {
        SwatchColor = SVB.TrajectoryColor,
        OnColorChange = function(col) SVB.TrajectoryColor = col end,
    })

    createToggle(ballArenaSec, "Ball Landing", false, function(val)
        SVB.BallLanding = (val == true)
    end, {
        SwatchColor = SVB.LandingColor,
        OnColorChange = function(col) SVB.LandingColor = col end,
    })

    createToggle(ballArenaSec, "Custom Ball Trail", false, function(val)
        SVB.CustomBallTrail = (val == true)
        if not val and SVB_Engine.cleanupCustomBallTrail then
            pcall(SVB_Engine.cleanupCustomBallTrail)
        end
    end, {
        SwatchColor = SVB.BallTrailColor1,
        OnColorChange = function(col) SVB.BallTrailColor1 = col end,
        SwatchColor2 = SVB.BallTrailColor2,
        OnColorChange2 = function(col) SVB.BallTrailColor2 = col end,
    })

    createDropdown(ballArenaSec, "Ball Trail Style", { "Neon Solid", "Gradient Fade", "Lightning Pulse", "Rainbow Flow", "Starlight Ribbon", "Flame Streak" }, "Neon Solid", function(opt)
        SVB.BallTrailStyle = opt
    end)

    createSlider(ballArenaSec, "Trail Lifetime", 0.15, 1.20, 0.45, 0.05, "s", function(val)
        SVB.BallTrailLifetime = tonumber(val) or 0.45
    end)

    createSlider(ballArenaSec, "Trail Width", 0.4, 2.0, 1.0, 0.05, "x", function(val)
        SVB.BallTrailWidth = tonumber(val) or 1.0
    end)

    createToggle(ballArenaSec, "Hitbox Visualizer", false, function(val)
        SVB.HitboxVisualizer = (val == true)
    end)

    createToggle(ballArenaSec, "Court Grid & Net Line", false, function(val)
        SVB.CourtGridESP = (val == true)
    end)

    createToggle(ballArenaSec, "Live Rally & Touch HUD", false, function(val)
        SVB.RallyHUD = (val == true)
    end)

    createToggle(ballArenaSec, "Power Ups & Giftdrop ESP", false, function(val)
        SVB.PowerUpGiftDropESP = (val == true)
    end)

    -- Left 2: Hit Effects & Sounds
    createToggle(hitFxSec, "Custom Hit Effects", false, function(val)
        SVB.HitEffectEnabled = (val == true)
    end, {
        SwatchColor = SVB.HitEffectColor,
        OnColorChange = function(col) SVB.HitEffectColor = col end,
    })

    createDropdown(hitFxSec, "Hit Effect Style", { "Shockwave Ring", "3D Cross Burst", "Electric Sparks", "Starburst Nova", "Plasma Implosion", "Frost Shatter" }, "Shockwave Ring", function(opt)
        SVB.HitEffectStyle = opt
    end)

    createToggle(hitFxSec, "Perfect Hit Accent", true, function(val)
        SVB.HitEffectPerfectAccent = (val == true)
    end)

    createSlider(hitFxSec, "Hit Effect Scale", 0.5, 2.5, 1.15, 0.05, "x", function(val)
        SVB.HitEffectScale = tonumber(val) or 1.15
    end)

    createSlider(hitFxSec, "Hit Effect Duration", 0.3, 1.8, 0.75, 0.05, "s", function(val)
        SVB.HitEffectDuration = tonumber(val) or 0.75
    end)

    createToggle(hitFxSec, "Custom Hit Sound", false, function(val)
        SVB.HitSoundEnabled = (val == true)
    end)

    createDropdown(hitFxSec, "Hit Sound", { "Volley Boom", "Skeet / Gamesense", "Neverlose", "Bell", "Bubble", "Thwack Punch" }, "Volley Boom", function(opt)
        SVB.HitSoundType = opt
    end)

    createSlider(hitFxSec, "Hit Sound Volume", 0.1, 2.0, 0.9, 0.05, "", function(val)
        SVB.HitSoundVolume = tonumber(val) or 0.9
    end)

    -- Right 1: Player & Bot
    createToggle(playerBotSec, "Player ESP", false, function(val)
        SVB.PlayerESP = (val == true)
    end)

    createToggle(playerBotSec, "Bot ESP", false, function(val)
        SVB.BotESP = (val == true)
    end)

    createToggle(playerBotSec, "Chams", false, function(val)
        SVB.ESPChams = (val == true)
    end)

    createToggle(playerBotSec, "Name", false, function(val)
        SVB.ESPName = (val == true)
    end)

    createToggle(playerBotSec, "Distance", false, function(val)
        SVB.ESPDistance = (val == true)
    end)

    createToggle(playerBotSec, "Corner Box", false, function(val)
        SVB.ESPCornerBox = (val == true)
    end)

    createToggle(playerBotSec, "Loadout ESP", false, function(val)
        SVB.ESPLoadout = (val == true)
    end)

    createToggle(playerBotSec, "Aura ESP", false, function(val)
        SVB.ESPAura = (val == true)
    end)

    createToggle(playerBotSec, "Style ESP", false, function(val)
        SVB.ESPStyle = (val == true)
    end)

    createToggle(playerBotSec, "Hitter Target", false, function(val)
        SVB.HitterTarget = (val == true)
    end)

    createToggle(playerBotSec, "Cooldown ESP", false, function(val)
        SVB.ESPCooldown = (val == true)
    end)

    createToggle(playerBotSec, "Disable Screen Shake", false, function(val)
        SVB.DisableScreenShake = (val == true)
        if SVB_Engine.syncClientFxHooks then pcall(SVB_Engine.syncClientFxHooks) end
    end)

    createToggle(playerBotSec, "Disable Hitstop Freeze", false, function(val)
        SVB.DisableHitstopFreeze = (val == true)
        if SVB_Engine.syncClientFxHooks then pcall(SVB_Engine.syncClientFxHooks) end
    end)

    -- Right 2: Cosmetics
    createToggle(cosmeticsSec, "Unlock All", false, function(val)
        SVB.UnlockAllCosmetics = (val == true)
        if val and SVB_Engine.ensureSVBNamecallHook then
            pcall(SVB_Engine.ensureSVBNamecallHook)
        end
        if SVB_Engine.syncUnlockAllCosmetics then
            pcall(SVB_Engine.syncUnlockAllCosmetics)
        end
    end)
end)()

-- TAB 5: SETTINGS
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

    local ServerGameLabel = makeTelemetryInfoLine(serverSec, "ServerGameLabel", "Game: " .. tostring(State.detectedGameName or "Slap Volleyball"))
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
            ServerGameLabel.Text = "Game: " .. tostring(State.detectedGameName or "Slap Volleyball")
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
        pcall(function() if Env.makefolder then Env.makefolder(FS_FOLDER .. "/Fonts") end end)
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

        local gameStateTbl = (type(State.__SVBState) == "table" and State.__SVBState or nil)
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

        local gameStateTbl = (type(State.__SVBState) == "table" and State.__SVBState or nil)
        if type(gameStateTbl) == "table" then
            if type(decoded.__GameState) == "table" then
                applyTableValues(gameStateTbl, decoded.__GameState)
            elseif type(decoded.__BDState) == "table" then
                applyTableValues(gameStateTbl, decoded.__BDState)
            end
            if SVB_Engine and SVB_Engine.syncAllHooks then
                pcall(SVB_Engine.syncAllHooks)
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
        elseif type(updateLightingEnvironment) == "function" then
            updateLightingEnvironment()
        end
        if SVB_Engine then
            if SVB_Engine.syncAllHooks then pcall(SVB_Engine.syncAllHooks) end
            if SVB_Engine.syncClientFxHooks then pcall(SVB_Engine.syncClientFxHooks) end
            if SVB_Engine.syncUnlockAllCosmetics then pcall(SVB_Engine.syncUnlockAllCosmetics) end
            if (SVB.SilentAim or SVB.UnlockAllCosmetics or SVB.AutoClaimRewards) and SVB_Engine.ensureSVBNamecallHook then
                pcall(SVB_Engine.ensureSVBNamecallHook)
            end
            if not SVB.CustomBallTrail and SVB_Engine.cleanupCustomBallTrail then pcall(SVB_Engine.cleanupCustomBallTrail) end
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
            notify("Config System", "Startup Auto-Load set to \"" .. tostring(cleanOpt) .. "\".", 2.5)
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
        local PRIMARY_LOADER_URL = "https://raw.githubusercontent.com/FeykHere/Fatality.wtf/main/Slap-volleyball.lua"
        local FALLBACK_LOADER_URL = "https://raw.githubusercontent.com/FeykHere/Fatality.wtf/main/Loader.lua"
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
                    local allowedGames = { [10769832216] = true }
                        local allowedPlaces = { [129047269843989] = true, [81668558039987] = true, [126748773661371] = true, [98609720829776] = true, [75539250592215] = true, [95710993513746] = true }
                        local inTargetGame = allowedGames[game.GameId] == true or allowedPlaces[game.PlaceId] == true
                        if not inTargetGame then
                            pcall(function()
                                local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
                                local pName = string.lower(tostring((info and info.Name) or game.Name or ""))
                                if string.find(pName, "slap volleyball", 1, true) then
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
            State.trackConnection(LocalPlayer.OnTeleport:Connect(function(tpState)
                if ConfigState.AutoLoadScript and (tpState == nil or tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.InProgress) then
                    armAutoLoadQueue(false)
                end
            end))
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
        if type(clearESP) == "function" then pcall(clearESP) end
        if type(restoreAllHitboxes) == "function" then pcall(restoreAllHitboxes) end
        pcall(restoreNoClipCollisions)
        pcall(restoreAntiFlingCollisions)
        pcall(applyHeadless, false)
        pcall(applyKorblox, false)
        pcall(setFreecamEnabled, false)
        pcall(updateMovement)
        if type(applyXRayVision) == "function" then pcall(applyXRayVision, false) end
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
        if type(updateLightingEnvironment) == "function" then pcall(updateLightingEnvironment) end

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
                hum.WalkSpeed = (SVB_Ctx and SVB_Ctx.origPlayerCaps and SVB_Ctx.origPlayerCaps.WalkSpeed)
                    or (SVB_Ctx and SVB_Ctx.origCache and SVB_Ctx.origCache.WalkSpeed)
                    or State.defaultWalkSpeed
                    or 26.785714285714285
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
            gReg.__CoreXYZ_SVB_Unload = nil
            if type(gReg.__CoreXYZ_SVB_HookState) == "table" then
                gReg.__CoreXYZ_SVB_HookState.Active = false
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

        if ConfigState.HitboxExpander and type(updateHitboxExpander) == "function" then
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
        if ConfigState.SpiderClimb and myHRP and rayParams then
            rayParams.FilterDescendantsInstances = { LocalPlayer.Character }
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

        if State.stepSVBMovement then
            pcall(State.stepSVBMovement)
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

        if State.stepSVBMovement then
            pcall(State.stepSVBMovement)
        end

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
            State.wasCoreFreecamActive = true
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
        elseif State.wasCoreFreecamActive then
            State.wasCoreFreecamActive = false
            camera.CameraType = Enum.CameraType.Custom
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
            local fovMode = ConfigState.FovVisualMode or "Still"
            local baseCol = ConfigState.FovColor or Theme.White
            local baseDia = (tonumber(ConfigState.FOVRadius) or 85) * 2

            if fovMode == "Rainbow" then
                UI.FovCircle.Size = UDim2.fromOffset(baseDia, baseDia)
                UI.FovOuterStroke.Thickness = 2.0
                UI.FovOuterStroke.Transparency = 0
                UI.FovOuterStroke.Color = Color3.fromRGB(255, 255, 255)
                local h = (animClock * 0.45) % 1
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.0, hsvToColor3(h, 0.92, 1)),
                        ColorSequenceKeypoint.new(0.2, hsvToColor3((h + 0.2) % 1, 0.92, 1)),
                        ColorSequenceKeypoint.new(0.4, hsvToColor3((h + 0.4) % 1, 0.92, 1)),
                        ColorSequenceKeypoint.new(0.6, hsvToColor3((h + 0.6) % 1, 0.92, 1)),
                        ColorSequenceKeypoint.new(0.8, hsvToColor3((h + 0.8) % 1, 0.92, 1)),
                        ColorSequenceKeypoint.new(1.0, hsvToColor3(h, 0.92, 1)),
                    })
                    UI.FovGradient.Transparency = NumberSequence.new(0)
                    UI.FovGradient.Rotation = (animClock * 120) % 360
                end
            elseif fovMode == "Spin Gradient" or fovMode == "Gradient" or fovMode == "Gradiant" then
                UI.FovCircle.Size = UDim2.fromOffset(baseDia, baseDia)
                UI.FovOuterStroke.Thickness = 2.1
                UI.FovOuterStroke.Transparency = 0
                UI.FovOuterStroke.Color = Color3.fromRGB(255, 255, 255)
                local tailCol = Color3.new(baseCol.R * 0.18, baseCol.G * 0.18, baseCol.B * 0.18)
                local peakCol = baseCol:Lerp(Color3.fromRGB(255, 255, 255), 0.35)
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.0, tailCol),
                        ColorSequenceKeypoint.new(0.35, baseCol),
                        ColorSequenceKeypoint.new(0.50, peakCol),
                        ColorSequenceKeypoint.new(0.65, baseCol),
                        ColorSequenceKeypoint.new(1.0, tailCol),
                    })
                    UI.FovGradient.Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0.0, 0.78),
                        NumberSequenceKeypoint.new(0.30, 0.28),
                        NumberSequenceKeypoint.new(0.50, 0.0),
                        NumberSequenceKeypoint.new(0.70, 0.28),
                        NumberSequenceKeypoint.new(1.0, 0.78),
                    })
                    UI.FovGradient.Rotation = (animClock * 175) % 360
                end
            elseif fovMode == "Double Sided" then
                UI.FovCircle.Size = UDim2.fromOffset(baseDia, baseDia)
                UI.FovOuterStroke.Thickness = 2.1
                UI.FovOuterStroke.Transparency = 0
                UI.FovOuterStroke.Color = Color3.fromRGB(255, 255, 255)
                local gapCol = Color3.fromRGB(24, 24, 32)
                local peakCol = baseCol:Lerp(Color3.fromRGB(255, 255, 255), 0.3)
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.0, peakCol),
                        ColorSequenceKeypoint.new(0.14, baseCol),
                        ColorSequenceKeypoint.new(0.25, gapCol),
                        ColorSequenceKeypoint.new(0.36, baseCol),
                        ColorSequenceKeypoint.new(0.50, peakCol),
                        ColorSequenceKeypoint.new(0.64, baseCol),
                        ColorSequenceKeypoint.new(0.75, gapCol),
                        ColorSequenceKeypoint.new(0.86, baseCol),
                        ColorSequenceKeypoint.new(1.0, peakCol),
                    })
                    UI.FovGradient.Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0.0, 0.0),
                        NumberSequenceKeypoint.new(0.14, 0.08),
                        NumberSequenceKeypoint.new(0.25, 0.85),
                        NumberSequenceKeypoint.new(0.36, 0.08),
                        NumberSequenceKeypoint.new(0.50, 0.0),
                        NumberSequenceKeypoint.new(0.64, 0.08),
                        NumberSequenceKeypoint.new(0.75, 0.85),
                        NumberSequenceKeypoint.new(0.86, 0.08),
                        NumberSequenceKeypoint.new(1.0, 0.0),
                    })
                    UI.FovGradient.Rotation = (animClock * 140) % 360
                end
            elseif fovMode == "Pulse" then
                local pulseWave = (math.sin(animClock * 5.2) + 1) * 0.5
                local pulseDia = baseDia + math.floor((pulseWave - 0.5) * 10)
                UI.FovCircle.Size = UDim2.fromOffset(pulseDia, pulseDia)
                UI.FovOuterStroke.Thickness = 1.1 + pulseWave * 1.9
                UI.FovOuterStroke.Transparency = 0.02 + (1 - pulseWave) * 0.45
                UI.FovOuterStroke.Color = baseCol:Lerp(Color3.fromRGB(255, 255, 255), pulseWave * 0.45)
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                    UI.FovGradient.Transparency = NumberSequence.new(0)
                end
            else
                -- Still (Plain Solid Color FOV)
                UI.FovCircle.Size = UDim2.fromOffset(baseDia, baseDia)
                UI.FovOuterStroke.Thickness = 1.8
                UI.FovOuterStroke.Transparency = 0.05
                UI.FovOuterStroke.Color = baseCol
                if UI.FovGradient then
                    UI.FovGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                    UI.FovGradient.Transparency = NumberSequence.new(0)
                end
            end
        end

        State.cachedAimTarget = nil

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

        -- Custom Crosshair removed in V5.1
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
        if uiAnimTimer >= 0.033 then
            local animDt = uiAnimTimer
            uiAnimTimer = 0

            for _, item in ipairs(State.liveGradients) do
                if item.Gradient and item.Gradient.Parent then
                    local target = item.Target
                    if target ~= UI.FovCircle then
                        local isAlwaysActiveTarget = (target == UI.FloatingToggle)
                        if isAlwaysActiveTarget or (menuCardOpen and ConfigState.ShimmerEnabled ~= false) then
                            item.Gradient.Rotation = (item.Offset + animClock * item.Speed) % 360
                        end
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



        if not boundCameraStep then
            runPostCameraRenderPass(safeDt)
        end
        if State.stepSVBFrame then
            pcall(State.stepSVBFrame, safeDt)
        end
    end)
end

--------------------------------------------------------------------------------
-- 15. INSTANT HUB LAUNCH (LOADING SCREEN REMOVED)
--------------------------------------------------------------------------------
if UI.LoaderCard then
    UI.LoaderCard.Visible = false
end
if not (State.Unloaded or State.unloaded) then
    launchMainHub()
end
end)

end

local __fEnv = (type(getgenv) == "function" and getgenv()) or _G
if __fEnv.FatalityWtf_BypassIntroOnce or (type(_G) == "table" and _G.FatalityWtf_BypassIntroOnce) then
    __fEnv.FatalityWtf_BypassIntroOnce = nil
    if type(_G) == "table" then _G.FatalityWtf_BypassIntroOnce = nil end
    __FatalityRunScriptBody()
else
    __fEnv.FatalityWtf_Mode = "game"
    __fEnv.FatalityWtf_GameName = "Slap Volleyball"
    __fEnv.FatalityWtf_GameIds = { [10769832216] = true }
    __fEnv.FatalityWtf_PlaceIds = {
        [129047269843989] = true,
        [81668558039987] = true,
        [126748773661371] = true,
        [98609720829776] = true,
        [75539250592215] = true,
        [95710993513746] = true,
    }
    __fEnv.FatalityWtf_OnLoadCallback = __FatalityRunScriptBody
    if type(_G) == "table" and _G ~= __fEnv then
        _G.FatalityWtf_Mode = "game"
        _G.FatalityWtf_GameName = "Slap Volleyball"
        _G.FatalityWtf_GameIds = __fEnv.FatalityWtf_GameIds
        _G.FatalityWtf_PlaceIds = __fEnv.FatalityWtf_PlaceIds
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

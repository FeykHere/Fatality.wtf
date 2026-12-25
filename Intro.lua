-- fatality.wtf | Intro & Loader
-- Single-action glitch intro sequence with seamless loader morph

if type(getgenv) ~= "function" or type(loadstring) ~= "function" then
    warn("[fatality.wtf] Executor is missing getgenv/loadstring.")
    return
end

local env = getgenv()
if env.FatalityWtf_IntroLoaded then
    return
end
env.FatalityWtf_IntroLoaded = true

local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")

local CONFIG = {
    Title = "fatality.wtf",
    Subtitle = "Authorized script launcher",
    ButtonTitle = "> Load Fatality.wtf",
    ButtonDescription = "Initialize loader and verify session",
    TargetUrl = env.FatalityWtf_LoadUrl
        or "https://raw.githubusercontent.com/FeykHere/Fatality.wtf/main/Loader.lua",

    -- Visual & audio assets (swap NormalImage/GlitchImages with custom fatality.wtf decals if desired)
    NormalImage = "rbxassetid://107415934558527",
    GlitchImages = {
        "rbxassetid://126903901230171",
        "rbxassetid://108334175828481",
        "rbxassetid://76083829320576",
        "rbxassetid://77937445438901",
    },
    HoverSound = "rbxassetid://9120299810",
    ClickSound = "rbxassetid://139246456147301",
    GlitchSounds = {
        "rbxassetid://131507757356742",
        "rbxassetid://140043289814504",
        "rbxassetid://129687541350237",
    },

    CardSize = UDim2.new(0, 370, 0, 320),
    LoaderSize = UDim2.new(0, 557, 0, 254),
    BlurTarget = 20,

    Colors = {
        White = Color3.fromRGB(255, 255, 255),
        Black = Color3.fromRGB(0, 0, 0),
        Muted = Color3.fromRGB(165, 165, 165),
        Subtle = Color3.fromRGB(130, 130, 130),
        Accent = Color3.fromRGB(255, 70, 70),
        AccentSoft = Color3.fromRGB(255, 175, 175),
    },
}

local random = math.random
local originalPos = UDim2.new(0.5, 0, 0.5, 0)
local guiParent = (type(gethui) == "function" and gethui()) or CoreGui

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FatalityIntro"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 2147483646
screenGui.Parent = guiParent

local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

local bg = Instance.new("Frame")
bg.Name = "Backdrop"
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = CONFIG.Colors.Black
bg.BackgroundTransparency = 0
bg.BorderSizePixel = 0
bg.ZIndex = 0
bg.Parent = screenGui

local glitchFrame = Instance.new("Frame")
glitchFrame.Name = "FlashOverlay"
glitchFrame.Size = UDim2.fromScale(1, 1)
glitchFrame.BackgroundColor3 = CONFIG.Colors.Black
glitchFrame.BackgroundTransparency = 1
glitchFrame.BorderSizePixel = 0
glitchFrame.ZIndex = 100
glitchFrame.Parent = screenGui

local mainImg = Instance.new("ImageLabel")
mainImg.Name = "MainCard"
mainImg.ImageColor3 = CONFIG.Colors.White
mainImg.AnchorPoint = Vector2.new(0.5, 0.5)
mainImg.Image = CONFIG.NormalImage
mainImg.ZIndex = 1
mainImg.BorderSizePixel = 0
mainImg.Size = CONFIG.CardSize
mainImg.Position = originalPos
mainImg.ScaleType = Enum.ScaleType.Fit
mainImg.BackgroundTransparency = 1
mainImg.ImageTransparency = 1
mainImg.Parent = screenGui

local morphing = false
local busy = false
local alive = true

local function glitch(offset)
    if not alive or morphing then return end
    if offset and offset > 0 then
        local dx = (random(0, 1) == 0 and -offset or offset)
        local dy = (random(0, 1) == 0 and -offset or offset)
        mainImg.Position = UDim2.new(0.5, dx, 0.5, dy)
        mainImg.Image = CONFIG.GlitchImages[random(1, #CONFIG.GlitchImages)]
    else
        mainImg.Position = originalPos
        mainImg.Image = CONFIG.NormalImage
    end
end

-- Audio pools
local soundPool = {}
local hoverSoundPool = {}
for i, id in ipairs(CONFIG.GlitchSounds) do
    local s = Instance.new("Sound")
    s.SoundId = id
    s.Volume = 0.12
    s.Parent = screenGui
    soundPool[i] = s

    local hs = Instance.new("Sound")
    hs.SoundId = id
    hs.Volume = 0.04
    hs.Parent = screenGui
    hoverSoundPool[i] = hs
end

local function playGlitch()
    if not alive then return end
    local s = soundPool[random(1, #soundPool)]
    if s then s:Play() end
end

local hoverIndex = 0
local function playHoverGlitch()
    if not alive then return end
    hoverIndex = (hoverIndex % #hoverSoundPool) + 1
    local s = hoverSoundPool[hoverIndex]
    if s then
        s:Stop()
        s:Play()
    end
end

local function playSound(id, vol)
    if not alive then return end
    local s = Instance.new("Sound")
    s.SoundId = id
    s.Volume = vol or 0.2
    s.Parent = screenGui
    s:Play()
    task.delay(2.5, function()
        if s and s.Parent then s:Destroy() end
    end)
end

-- UI builders
local function makeLabel(name, pos, size, text, textSize, color, align)
    local l = Instance.new("TextLabel")
    l.Name = name
    l.BackgroundTransparency = 1
    l.TextColor3 = color or CONFIG.Colors.White
    l.TextSize = textSize or 12
    l.Font = Enum.Font.Code
    l.TextXAlignment = align or Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.Text = text
    l.TextTransparency = 1
    l.Size = UDim2.new(0, size.X, 0, size.Y)
    l.Position = UDim2.new(0, pos.X, 0, pos.Y)
    l.ZIndex = 2
    l.Parent = mainImg
    return l
end

local titleLabel = makeLabel(
    "Title",
    Vector2.new(120, 26),
    Vector2.new(200, 18),
    CONFIG.Title,
    14,
    CONFIG.Colors.White,
    Enum.TextXAlignment.Right
)

local subtitleLabel = makeLabel(
    "Subtitle",
    Vector2.new(60, 46),
    Vector2.new(260, 14),
    CONFIG.Subtitle,
    10,
    CONFIG.Colors.Muted,
    Enum.TextXAlignment.Right
)

local divider = Instance.new("Frame")
divider.Name = "Divider"
divider.BackgroundColor3 = CONFIG.Colors.White
divider.BackgroundTransparency = 1
divider.BorderSizePixel = 0
divider.Size = UDim2.new(0, 326, 0, 1)
divider.Position = UDim2.new(0, 22, 0, 72)
divider.ZIndex = 2
divider.Parent = mainImg

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Active = true
closeBtn.AutoButtonColor = false
closeBtn.Selectable = false
closeBtn.BackgroundColor3 = CONFIG.Colors.White
closeBtn.BackgroundTransparency = 1
closeBtn.BorderSizePixel = 0
closeBtn.Size = UDim2.new(0, 40, 0, 24)
closeBtn.Position = UDim2.new(0, 316, 0, 15)
closeBtn.Font = Enum.Font.Code
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.TextColor3 = CONFIG.Colors.White
closeBtn.TextTransparency = 1
closeBtn.ZIndex = 5
closeBtn.Parent = mainImg

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

local closeGradient = Instance.new("UIGradient")
closeGradient.Color = ColorSequence.new(CONFIG.Colors.White, CONFIG.Colors.Black)
closeGradient.Rotation = 180
closeGradient.Parent = closeBtn

-- Single primary action button
local loadBtn = Instance.new("TextButton")
loadBtn.Name = "LoadFatality"
loadBtn.BackgroundColor3 = CONFIG.Colors.Black
loadBtn.BackgroundTransparency = 1
loadBtn.BorderSizePixel = 0
loadBtn.AutoButtonColor = false
loadBtn.Text = ""
loadBtn.Size = UDim2.new(0, 326, 0, 56)
loadBtn.Position = UDim2.new(0, 22, 0, 132)
loadBtn.ZIndex = 3
loadBtn.Parent = mainImg

local loadStroke = Instance.new("UIStroke")
loadStroke.Color = CONFIG.Colors.White
loadStroke.Thickness = 1
loadStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
loadStroke.LineJoinMode = Enum.LineJoinMode.Miter
loadStroke.Transparency = 1
loadStroke.Parent = loadBtn

local loadLine1 = Instance.new("TextLabel")
loadLine1.Name = "Label"
loadLine1.BackgroundTransparency = 1
loadLine1.Text = CONFIG.ButtonTitle
loadLine1.TextColor3 = CONFIG.Colors.White
loadLine1.TextSize = 14
loadLine1.Font = Enum.Font.Code
loadLine1.TextXAlignment = Enum.TextXAlignment.Left
loadLine1.TextYAlignment = Enum.TextYAlignment.Top
loadLine1.Size = UDim2.new(1, -24, 0, 18)
loadLine1.Position = UDim2.new(0, 12, 0, 11)
loadLine1.TextTransparency = 1
loadLine1.ZIndex = 4
loadLine1.Parent = loadBtn

local loadLine2 = Instance.new("TextLabel")
loadLine2.Name = "Description"
loadLine2.BackgroundTransparency = 1
loadLine2.Text = "  " .. CONFIG.ButtonDescription
loadLine2.TextColor3 = CONFIG.Colors.Subtle
loadLine2.TextSize = 10
loadLine2.Font = Enum.Font.Code
loadLine2.TextXAlignment = Enum.TextXAlignment.Left
loadLine2.TextYAlignment = Enum.TextYAlignment.Top
loadLine2.Size = UDim2.new(1, -24, 0, 16)
loadLine2.Position = UDim2.new(0, 12, 0, 32)
loadLine2.TextTransparency = 1
loadLine2.ZIndex = 4
loadLine2.Parent = loadBtn

-- Cleanup helper
local function destroyIntro()
    alive = false
    env.FatalityWtf_IntroLoaded = nil
    if screenGui and screenGui.Parent then
        screenGui:Destroy()
    end
    if blur and blur.Parent then
        blur:Destroy()
    end
end

-- Hover interactions
local hoverInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

loadBtn.MouseEnter:Connect(function()
    if busy or morphing then return end
    playSound(CONFIG.HoverSound, 0.15)
    playHoverGlitch()
    glitch(random(2, 5))
    task.delay(0.08, function() glitch(0) end)

    TweenService:Create(loadLine1, hoverInfo, { TextColor3 = CONFIG.Colors.Accent }):Play()
    TweenService:Create(loadLine2, hoverInfo, { TextColor3 = CONFIG.Colors.AccentSoft }):Play()
    TweenService:Create(loadStroke, hoverInfo, { Color = CONFIG.Colors.Accent, Transparency = 0 }):Play()
    TweenService:Create(loadBtn, hoverInfo, { BackgroundTransparency = 0.65 }):Play()
end)

loadBtn.MouseLeave:Connect(function()
    if busy or morphing then return end
    TweenService:Create(loadLine1, hoverInfo, { TextColor3 = CONFIG.Colors.White }):Play()
    TweenService:Create(loadLine2, hoverInfo, { TextColor3 = CONFIG.Colors.Subtle }):Play()
    TweenService:Create(loadStroke, hoverInfo, { Color = CONFIG.Colors.White, Transparency = 0.35 }):Play()
    TweenService:Create(loadBtn, hoverInfo, { BackgroundTransparency = 1 }):Play()
end)

closeBtn.MouseEnter:Connect(function()
    if busy or morphing then return end
    playSound(CONFIG.HoverSound, 0.15)
    playHoverGlitch()
    glitch(random(2, 5))
    task.delay(0.08, function() glitch(0) end)
    TweenService:Create(closeBtn, hoverInfo, { BackgroundTransparency = 0.7 }):Play()
end)

closeBtn.MouseLeave:Connect(function()
    if busy or morphing then return end
    TweenService:Create(closeBtn, hoverInfo, { BackgroundTransparency = 1 }):Play()
end)

-- Ambient glitch loop
task.spawn(function()
    task.wait(1.0)
    while alive and not morphing and screenGui and screenGui.Parent do
        if random() < 0.45 then
            glitch(random(2, 7))
            playGlitch()
            task.wait(random(8, 22) / 100)
            glitch(0)
        end
        task.wait(1.8)
    end
end)

-- Opening intro (~0.85s total)
local function playIntro()
    blur.Size = CONFIG.BlurTarget
    glitchFrame.BackgroundTransparency = 0
    task.wait(0.03)

    for _ = 1, 4 do
        glitch(random(4, 10))
        playGlitch()
        task.wait(0.04)
        glitch(0)
        task.wait(0.03)
    end

    local quickFade = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(glitchFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1,
    }):Play()
    TweenService:Create(mainImg, quickFade, { ImageTransparency = 0 }):Play()

    task.wait(0.12)
    TweenService:Create(titleLabel, quickFade, { TextTransparency = 0 }):Play()
    TweenService:Create(subtitleLabel, quickFade, { TextTransparency = 0 }):Play()
    TweenService:Create(closeBtn, quickFade, { TextTransparency = 0, BackgroundTransparency = 1 }):Play()
    TweenService:Create(divider, quickFade, { BackgroundTransparency = 0.8 }):Play()

    task.wait(0.14)
    TweenService:Create(loadStroke, quickFade, { Transparency = 0.35 }):Play()
    TweenService:Create(loadLine1, quickFade, { TextTransparency = 0 }):Play()
    TweenService:Create(loadLine2, quickFade, { TextTransparency = 0 }):Play()
end

-- Morph card into loader frame
local function morphToLoader()
    morphing = true
    mainImg.Position = originalPos

    local fade = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    for _, v in ipairs(mainImg:GetDescendants()) do
        if v:IsA("TextLabel") or v:IsA("TextButton") then
            TweenService:Create(v, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
        elseif v:IsA("ImageLabel") then
            TweenService:Create(v, fade, { ImageTransparency = 1 }):Play()
        elseif v:IsA("Frame") then
            TweenService:Create(v, fade, { BackgroundTransparency = 1 }):Play()
        elseif v:IsA("UIStroke") then
            TweenService:Create(v, fade, { Transparency = 1 }):Play()
        end
    end

    mainImg.BackgroundColor3 = CONFIG.Colors.Black
    local stroke = Instance.new("UIStroke")
    stroke.Color = CONFIG.Colors.White
    stroke.Thickness = 2
    stroke.LineJoinMode = Enum.LineJoinMode.Miter
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Transparency = 1
    stroke.Parent = mainImg

    TweenService:Create(mainImg, fade, { ImageTransparency = 1, BackgroundTransparency = 0 }):Play()
    TweenService:Create(stroke, fade, { Transparency = 0 }):Play()
    TweenService:Create(blur, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = 0 }):Play()

    task.wait(0.22)
    for _, v in ipairs(mainImg:GetDescendants()) do
        if v:IsA("GuiObject") then
            v.Visible = false
        end
    end

    local grow = TweenService:Create(
        mainImg,
        TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut),
        { Size = CONFIG.LoaderSize, Position = originalPos }
    )
    grow:Play()
    grow.Completed:Wait()
end

local function loadTarget()
    if busy then return end
    busy = true

    local src, srcErr
    task.spawn(function()
        local fetchUrl = CONFIG.TargetUrl
        if type(fetchUrl) == "string" and string.find(fetchUrl, "raw.githubusercontent.com", 1, true) and not string.find(fetchUrl, "?", 1, true) then
            fetchUrl = fetchUrl .. "?t=" .. tostring(os.time())
        end
        local ok, res = pcall(function()
            return game:HttpGet(fetchUrl)
        end)
        if (not ok or type(res) ~= "string" or #res == 0) and fetchUrl ~= CONFIG.TargetUrl then
            ok, res = pcall(function()
                return game:HttpGet(CONFIG.TargetUrl)
            end)
        end
        if ok then
            src = res
        else
            srcErr = res
        end
    end)

    morphToLoader()

    while not src and not srcErr do
        task.wait()
    end

    if srcErr or type(src) ~= "string" then
        warn("[fatality.wtf] Failed to load target script: " .. tostring(srcErr))
        destroyIntro()
        return
    end

    local handed = false
    local conns = {}
    local function watchParent(parent)
        if not parent then return end
        table.insert(conns, parent.ChildAdded:Connect(function(c)
            if c:IsA("ScreenGui") and c ~= screenGui and c.DisplayOrder >= 999999 then
                handed = true
            end
        end))
    end
    watchParent(CoreGui)
    if guiParent ~= CoreGui then
        watchParent(guiParent)
    end

    task.spawn(function()
        local t0 = tick()
        while not handed and tick() - t0 < 12 do
            task.wait()
        end
        task.wait(0.2)
        for _, conn in ipairs(conns) do
            conn:Disconnect()
        end
        destroyIntro()
    end)

    local chunk, compileErr = loadstring(src)
    if not chunk then
        warn("[fatality.wtf] Compile error: " .. tostring(compileErr))
        for _, conn in ipairs(conns) do
            conn:Disconnect()
        end
        destroyIntro()
        return
    end

    local ok, runErr = pcall(chunk)
    if not ok then
        warn("[fatality.wtf] Runtime error: " .. tostring(runErr))
    end
end

local function closeGui()
    if busy then return end
    busy = true
    morphing = true

    local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    TweenService:Create(blur, info, { Size = 0 }):Play()
    TweenService:Create(mainImg, info, { ImageTransparency = 1 }):Play()
    TweenService:Create(bg, info, { BackgroundTransparency = 1 }):Play()

    for _, v in ipairs(mainImg:GetDescendants()) do
        if v:IsA("TextLabel") or v:IsA("TextButton") then
            TweenService:Create(v, info, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
        elseif v:IsA("ImageLabel") then
            TweenService:Create(v, info, { ImageTransparency = 1 }):Play()
        elseif v:IsA("Frame") then
            TweenService:Create(v, info, { BackgroundTransparency = 1 }):Play()
        elseif v:IsA("UIStroke") then
            TweenService:Create(v, info, { Transparency = 1 }):Play()
        end
    end

    task.wait(0.3)
    destroyIntro()
end

loadBtn.MouseButton1Click:Connect(function()
    playSound(CONFIG.ClickSound, 0.3)
    loadTarget()
end)

closeBtn.MouseButton1Click:Connect(function()
    playSound(CONFIG.ClickSound, 0.3)
    closeGui()
end)

playIntro()

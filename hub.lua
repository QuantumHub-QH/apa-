-- // WLEO x NEKO | Delta Fling Player
-- // UI: Toggle kiri layar, player list, power setting, fling part toggle

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ============================================================
-- CONFIG DEFAULT
-- ============================================================
local Config = {
    Power         = 150,       -- kekuatan fling
    FlingPart     = false,     -- fling part juga
    FlingEnabled  = false,     -- master toggle fling
    TargetPlayer  = nil,       -- player target (string name)
    AutoRefresh   = true,
}

-- ============================================================
-- DELTA / VELOCITY ENGINE
-- ============================================================
local FlingConnection = nil
local LastCF = nil

local function GetCharacter(player)
    return player and player.Character
end

local function GetRoot(player)
    local char = GetCharacter(player)
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetLocalRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function FlingTarget()
    if not Config.FlingEnabled then return end
    if not Config.TargetPlayer or Config.TargetPlayer == "" then return end

    local target = Players:FindFirstChild(Config.TargetPlayer)
    if not target then return end

    local targetRoot = GetRoot(target)
    local localRoot  = GetLocalRoot()
    if not targetRoot or not localRoot then return end

    -- Delta fling: teleport ke target lalu apply velocity ekstrem
    local savedCF = localRoot.CFrame

    -- snap ke target
    localRoot.CFrame = targetRoot.CFrame

    -- apply velocity
    local vel = targetRoot.AssemblyLinearVelocity
    local direction = (targetRoot.CFrame.LookVector + Vector3.new(
        math.random(-10, 10) * 0.1,
        math.random(5, 10) * 0.1,
        math.random(-10, 10) * 0.1
    )).Unit

    targetRoot.AssemblyLinearVelocity = direction * Config.Power
    targetRoot.AssemblyAngularVelocity = Vector3.new(
        math.random(-Config.Power, Config.Power),
        math.random(-Config.Power, Config.Power),
        math.random(-Config.Power, Config.Power)
    )

    -- fling part juga kalau aktif
    if Config.FlingPart then
        local char = target.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part ~= targetRoot then
                    part.AssemblyLinearVelocity = direction * Config.Power
                    part.AssemblyAngularVelocity = Vector3.new(
                        math.random(-Config.Power, Config.Power),
                        math.random(-Config.Power, Config.Power),
                        math.random(-Config.Power, Config.Power)
                    )
                end
            end
        end
    end

    -- balik ke posisi sendiri
    task.delay(0.08, function()
        if localRoot then
            localRoot.CFrame = savedCF
        end
    end)
end

local function StartFling()
    if FlingConnection then FlingConnection:Disconnect() end
    FlingConnection = RunService.Heartbeat:Connect(function()
        FlingTarget()
    end)
end

local function StopFling()
    if FlingConnection then
        FlingConnection:Disconnect()
        FlingConnection = nil
    end
end

-- ============================================================
-- UI BUILDER
-- ============================================================

-- Warna tema
local C = {
    BG          = Color3.fromRGB(13, 13, 20),
    Panel       = Color3.fromRGB(20, 20, 32),
    Accent      = Color3.fromRGB(120, 80, 255),
    AccentDim   = Color3.fromRGB(70, 45, 160),
    AccentGlow  = Color3.fromRGB(160, 120, 255),
    Text        = Color3.fromRGB(230, 230, 255),
    TextDim     = Color3.fromRGB(130, 130, 170),
    Green       = Color3.fromRGB(80, 220, 120),
    Red         = Color3.fromRGB(220, 70, 70),
    Border      = Color3.fromRGB(50, 50, 80),
    RowHover    = Color3.fromRGB(30, 30, 50),
    ToggleBG    = Color3.fromRGB(35, 35, 55),
    White       = Color3.fromRGB(255, 255, 255),
    Shadow      = Color3.fromRGB(5, 5, 10),
}

local function new(class, props, children)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    for _, child in ipairs(children or {}) do
        child.Parent = obj
    end
    return obj
end

local function Label(props)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = Enum.Font.GothamBold,
        TextColor3             = C.Text,
        TextXAlignment         = Enum.TextXAlignment.Left,
        TextSize               = 13,
        Text                   = "",
        Size                   = UDim2.new(1, 0, 0, 20),
    }, {}):__index and nil or (function()
        local l = Instance.new("TextLabel")
        for k, v in pairs(props) do l[k] = v end
        l.BackgroundTransparency = l.BackgroundTransparency ~= nil and l.BackgroundTransparency or 1
        return l
    end)()
end

-- helper label beneran
local function MakeLabel(parent, text, size, color, font, xalign)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text            = text
    l.TextSize        = size or 13
    l.TextColor3      = color or C.Text
    l.Font            = font or Enum.Font.GothamBold
    l.TextXAlignment  = xalign or Enum.TextXAlignment.Left
    l.Size            = UDim2.new(1, 0, 0, 20)
    l.Parent          = parent
    return l
end

local function MakeCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function MakePadding(parent, top, right, bottom, left)
    local p = Instance.new("UIPadding")
    p.PaddingTop    = UDim.new(0, top    or 8)
    p.PaddingRight  = UDim.new(0, right  or 8)
    p.PaddingBottom = UDim.new(0, bottom or 8)
    p.PaddingLeft   = UDim.new(0, left   or 8)
    p.Parent        = parent
    return p
end

local function MakeStroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color     = color or C.Border
    s.Thickness = thickness or 1
    s.Parent    = parent
    return s
end

-- ============================================================
-- SCREEN GUI
-- ============================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name                  = "NekoFlingUI"
ScreenGui.ResetOnSpawn          = false
ScreenGui.ZIndexBehavior        = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset        = true
ScreenGui.DisplayOrder          = 999
ScreenGui.Parent                = (function()
    local ok, svc = pcall(function() return game:GetService("CoreGui") end)
    return ok and svc or LocalPlayer.PlayerGui
end)()

-- ============================================================
-- TOGGLE BUTTON (kiri layar)
-- ============================================================
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name              = "ToggleBtn"
ToggleBtn.Size              = UDim2.new(0, 36, 0, 100)
ToggleBtn.Position          = UDim2.new(0, 0, 0.5, -50)
ToggleBtn.BackgroundColor3  = C.Accent
ToggleBtn.BorderSizePixel   = 0
ToggleBtn.Text              = ""
ToggleBtn.AutoButtonColor   = false
ToggleBtn.ZIndex            = 10
ToggleBtn.Parent            = ScreenGui

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius   = UDim.new(0, 8)
ToggleCorner.Parent         = ToggleBtn

-- icon label di toggle
local ToggleIcon = Instance.new("TextLabel")
ToggleIcon.Size                 = UDim2.new(1, 0, 1, 0)
ToggleIcon.BackgroundTransparency = 1
ToggleIcon.Text                 = "⚡\nFLING"
ToggleIcon.TextColor3           = C.White
ToggleIcon.Font                 = Enum.Font.GothamBold
ToggleIcon.TextSize             = 11
ToggleIcon.TextWrapped          = true
ToggleIcon.Parent               = ToggleBtn

-- ============================================================
-- MAIN WINDOW
-- ============================================================
local MainFrame = Instance.new("Frame")
MainFrame.Name              = "MainFrame"
MainFrame.Size              = UDim2.new(0, 310, 0, 420)
MainFrame.Position          = UDim2.new(0, 44, 0.5, -210)
MainFrame.BackgroundColor3  = C.BG
MainFrame.BorderSizePixel   = 0
MainFrame.ClipsDescendants  = true
MainFrame.Visible           = false
MainFrame.ZIndex            = 5
MainFrame.Parent            = ScreenGui

MakeCorner(MainFrame, 12)
MakeStroke(MainFrame, C.Border, 1)

-- shadow
local Shadow = Instance.new("Frame")
Shadow.Name             = "Shadow"
Shadow.Size             = UDim2.new(1, 10, 1, 10)
Shadow.Position         = UDim2.new(0, -5, 0, 5)
Shadow.BackgroundColor3 = C.Shadow
Shadow.BorderSizePixel  = 0
Shadow.ZIndex           = 4
Shadow.Parent           = ScreenGui
MakeCorner(Shadow, 14)

-- ============================================================
-- HEADER
-- ============================================================
local Header = Instance.new("Frame")
Header.Name             = "Header"
Header.Size             = UDim2.new(1, 0, 0, 44)
Header.BackgroundColor3 = C.Panel
Header.BorderSizePixel  = 0
Header.ZIndex           = 6
Header.Parent           = MainFrame
MakeCorner(Header, 12)

-- fix top corners header
local HeaderFix = Instance.new("Frame")
HeaderFix.Size              = UDim2.new(1, 0, 0, 10)
HeaderFix.Position          = UDim2.new(0, 0, 1, -10)
HeaderFix.BackgroundColor3  = C.Panel
HeaderFix.BorderSizePixel   = 0
HeaderFix.ZIndex            = 6
HeaderFix.Parent            = Header

local HeaderTitle = Instance.new("TextLabel")
HeaderTitle.Size                    = UDim2.new(1, -50, 1, 0)
HeaderTitle.Position                = UDim2.new(0, 14, 0, 0)
HeaderTitle.BackgroundTransparency  = 1
HeaderTitle.Text                    = "⚡ DELTA FLING"
HeaderTitle.TextColor3              = C.AccentGlow
HeaderTitle.Font                    = Enum.Font.GothamBold
HeaderTitle.TextSize                = 15
HeaderTitle.TextXAlignment          = Enum.TextXAlignment.Left
HeaderTitle.ZIndex                  = 7
HeaderTitle.Parent                  = Header

local SubTitle = Instance.new("TextLabel")
SubTitle.Size                   = UDim2.new(1, -50, 0, 14)
SubTitle.Position               = UDim2.new(0, 14, 0, 26)
SubTitle.BackgroundTransparency = 1
SubTitle.Text                   = "WLEO x NEKO"
SubTitle.TextColor3             = C.TextDim
SubTitle.Font                   = Enum.Font.Gotham
SubTitle.TextSize               = 10
SubTitle.TextXAlignment         = Enum.TextXAlignment.Left
SubTitle.ZIndex                 = 7
SubTitle.Parent                 = Header

-- Close button
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size               = UDim2.new(0, 28, 0, 28)
CloseBtn.Position           = UDim2.new(1, -36, 0, 8)
CloseBtn.BackgroundColor3   = Color3.fromRGB(50, 25, 60)
CloseBtn.Text               = "✕"
CloseBtn.TextColor3         = C.Text
CloseBtn.Font               = Enum.Font.GothamBold
CloseBtn.TextSize           = 13
CloseBtn.AutoButtonColor    = false
CloseBtn.ZIndex             = 8
CloseBtn.Parent             = Header
MakeCorner(CloseBtn, 6)

-- ============================================================
-- CONTENT SCROLL
-- ============================================================
local Content = Instance.new("ScrollingFrame")
Content.Name                        = "Content"
Content.Size                        = UDim2.new(1, 0, 1, -44)
Content.Position                    = UDim2.new(0, 0, 0, 44)
Content.BackgroundTransparency      = 1
Content.BorderSizePixel             = 0
Content.ScrollBarThickness          = 3
Content.ScrollBarImageColor3        = C.Accent
Content.CanvasSize                  = UDim2.new(0, 0, 0, 0)
Content.AutomaticCanvasSize         = Enum.AutomaticSize.Y
Content.ZIndex                      = 6
Content.Parent                      = MainFrame

local ContentLayout = Instance.new("UIListLayout")
ContentLayout.SortOrder     = Enum.SortOrder.LayoutOrder
ContentLayout.Padding       = UDim.new(0, 0)
ContentLayout.Parent        = Content

MakePadding(Content, 10, 10, 10, 10)

-- ============================================================
-- SECTION: MASTER TOGGLE FLING
-- ============================================================
local function MakeSection(parent, title, order)
    local sec = Instance.new("Frame")
    sec.Name                = title
    sec.Size                = UDim2.new(1, 0, 0, 0)
    sec.AutomaticSize       = Enum.AutomaticSize.Y
    sec.BackgroundColor3    = C.Panel
    sec.BorderSizePixel     = 0
    sec.LayoutOrder         = order
    sec.Parent              = parent
    MakeCorner(sec, 8)
    MakePadding(sec, 10, 10, 10, 10)
    MakeStroke(sec, C.Border, 1)

    local gap = Instance.new("Frame")
    gap.Size                = UDim2.new(1, 0, 0, 8)
    gap.BackgroundTransparency = 1
    gap.LayoutOrder         = order - 1
    gap.Parent              = parent

    local layout = Instance.new("UIListLayout")
    layout.SortOrder        = Enum.SortOrder.LayoutOrder
    layout.Padding          = UDim.new(0, 6)
    layout.Parent           = sec

    return sec
end

-- ============================================================
-- TOGGLE PILL BUILDER
-- ============================================================
local function MakeTogglePill(parent, labelText, defaultOn, order, onChange)
    local row = Instance.new("Frame")
    row.Size                = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3    = C.ToggleBG
    row.BorderSizePixel     = 0
    row.LayoutOrder         = order
    row.Parent              = parent
    MakeCorner(row, 7)

    local lbl = Instance.new("TextLabel")
    lbl.Size                    = UDim2.new(1, -60, 1, 0)
    lbl.Position                = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency  = 1
    lbl.Text                    = labelText
    lbl.TextColor3              = C.Text
    lbl.Font                    = Enum.Font.Gotham
    lbl.TextSize                = 13
    lbl.TextXAlignment          = Enum.TextXAlignment.Left
    lbl.Parent                  = row

    -- pill container
    local pillBG = Instance.new("Frame")
    pillBG.Size             = UDim2.new(0, 44, 0, 22)
    pillBG.Position         = UDim2.new(1, -54, 0.5, -11)
    pillBG.BackgroundColor3 = defaultOn and C.Accent or Color3.fromRGB(50, 50, 70)
    pillBG.BorderSizePixel  = 0
    pillBG.Parent           = row
    MakeCorner(pillBG, 11)

    local knob = Instance.new("Frame")
    knob.Size               = UDim2.new(0, 16, 0, 16)
    knob.Position           = defaultOn and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3   = C.White
    knob.BorderSizePixel    = 0
    knob.Parent             = pillBG
    MakeCorner(knob, 8)

    local state = defaultOn

    local btn = Instance.new("TextButton")
    btn.Size                = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text                = ""
    btn.Parent              = row

    btn.MouseButton1Click:Connect(function()
        state = not state
        local goal = state
            and {BackgroundColor3 = C.Accent}
            or  {BackgroundColor3 = Color3.fromRGB(50, 50, 70)}
        TweenService:Create(pillBG, TweenInfo.new(0.2), goal):Play()
        TweenService:Create(knob, TweenInfo.new(0.2), {
            Position = goal and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
        }):Play()
        if onChange then onChange(state) end
    end)

    return row, function() return state end
end

-- ============================================================
-- SECTION 1: MASTER FLING
-- ============================================================
local Sec1 = MakeSection(Content, "Master", 1)

local masterRow = Instance.new("Frame")
masterRow.Size              = UDim2.new(1, 0, 0, 36)
masterRow.BackgroundColor3  = Color3.fromRGB(30, 20, 50)
masterRow.BorderSizePixel   = 0
masterRow.LayoutOrder       = 1
masterRow.Parent            = Sec1
MakeCorner(masterRow, 8)
MakeStroke(masterRow, C.Accent, 1)

local masterLbl = Instance.new("TextLabel")
masterLbl.Size                  = UDim2.new(1, -60, 1, 0)
masterLbl.Position              = UDim2.new(0, 10, 0, 0)
masterLbl.BackgroundTransparency = 1
masterLbl.Text                  = "⚡  FLING AKTIF"
masterLbl.TextColor3            = C.AccentGlow
masterLbl.Font                  = Enum.Font.GothamBold
masterLbl.TextSize              = 14
masterLbl.TextXAlignment        = Enum.TextXAlignment.Left
masterLbl.Parent                = masterRow

local masterPillBG = Instance.new("Frame")
masterPillBG.Size               = UDim2.new(0, 44, 0, 22)
masterPillBG.Position           = UDim2.new(1, -54, 0.5, -11)
masterPillBG.BackgroundColor3   = Color3.fromRGB(50, 50, 70)
masterPillBG.BorderSizePixel    = 0
masterPillBG.Parent             = masterRow
MakeCorner(masterPillBG, 11)

local masterKnob = Instance.new("Frame")
masterKnob.Size             = UDim2.new(0, 16, 0, 16)
masterKnob.Position         = UDim2.new(0, 3, 0.5, -8)
masterKnob.BackgroundColor3 = C.White
masterKnob.BorderSizePixel  = 0
masterKnob.Parent           = masterPillBG
MakeCorner(masterKnob, 8)

local masterBtn = Instance.new("TextButton")
masterBtn.Size              = UDim2.new(1, 0, 1, 0)
masterBtn.BackgroundTransparency = 1
masterBtn.Text              = ""
masterBtn.Parent            = masterRow

masterBtn.MouseButton1Click:Connect(function()
    Config.FlingEnabled = not Config.FlingEnabled
    local on = Config.FlingEnabled
    TweenService:Create(masterPillBG, TweenInfo.new(0.2), {
        BackgroundColor3 = on and C.Accent or Color3.fromRGB(50, 50, 70)
    }):Play()
    TweenService:Create(masterKnob, TweenInfo.new(0.2), {
        Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    }):Play()
    if on then
        StartFling()
    else
        StopFling()
    end
end)

-- ============================================================
-- SECTION 2: POWER SETTING
-- ============================================================
local Sec2 = MakeSection(Content, "Power", 3)

local powerTitle = Instance.new("TextLabel")
powerTitle.Size                     = UDim2.new(1, 0, 0, 18)
powerTitle.BackgroundTransparency   = 1
powerTitle.Text                     = "POWER"
powerTitle.TextColor3               = C.TextDim
powerTitle.Font                     = Enum.Font.GothamBold
powerTitle.TextSize                 = 10
powerTitle.TextXAlignment           = Enum.TextXAlignment.Left
powerTitle.LayoutOrder              = 1
powerTitle.Parent                   = Sec2

-- Power display
local powerDisplay = Instance.new("TextLabel")
powerDisplay.Size                   = UDim2.new(1, 0, 0, 36)
powerDisplay.BackgroundColor3       = C.ToggleBG
powerDisplay.Text                   = tostring(Config.Power)
powerDisplay.TextColor3             = C.AccentGlow
powerDisplay.Font                   = Enum.Font.GothamBold
powerDisplay.TextSize               = 22
powerDisplay.LayoutOrder            = 2
powerDisplay.Parent                 = Sec2
MakeCorner(powerDisplay, 7)
MakeStroke(powerDisplay, C.Border, 1)

-- Slider
local sliderFrame = Instance.new("Frame")
sliderFrame.Size            = UDim2.new(1, 0, 0, 20)
sliderFrame.BackgroundColor3 = C.ToggleBG
sliderFrame.BorderSizePixel = 0
sliderFrame.LayoutOrder     = 3
sliderFrame.Parent          = Sec2
MakeCorner(sliderFrame, 6)

local sliderTrack = Instance.new("Frame")
sliderTrack.Size                = UDim2.new(1, -20, 0, 4)
sliderTrack.Position            = UDim2.new(0, 10, 0.5, -2)
sliderTrack.BackgroundColor3    = Color3.fromRGB(50, 50, 70)
sliderTrack.BorderSizePixel     = 0
sliderTrack.Parent              = sliderFrame
MakeCorner(sliderTrack, 2)

local sliderFill = Instance.new("Frame")
sliderFill.Size             = UDim2.new(Config.Power / 1000, 0, 1, 0)
sliderFill.BackgroundColor3 = C.Accent
sliderFill.BorderSizePixel  = 0
sliderFill.Parent           = sliderTrack
MakeCorner(sliderFill, 2)

local sliderKnob = Instance.new("Frame")
sliderKnob.Size             = UDim2.new(0, 14, 0, 14)
sliderKnob.Position         = UDim2.new(Config.Power / 1000, -7, 0.5, -7)
sliderKnob.BackgroundColor3 = C.White
sliderKnob.BorderSizePixel  = 0
sliderKnob.Parent           = sliderTrack
MakeCorner(sliderKnob, 7)

-- slider min/max label
local sliderLabels = Instance.new("Frame")
sliderLabels.Size               = UDim2.new(1, 0, 0, 14)
sliderLabels.BackgroundTransparency = 1
sliderLabels.LayoutOrder        = 4
sliderLabels.Parent             = Sec2

local minLbl = Instance.new("TextLabel")
minLbl.Size                     = UDim2.new(0.5, 0, 1, 0)
minLbl.BackgroundTransparency   = 1
minLbl.Text                     = "0"
minLbl.TextColor3               = C.TextDim
minLbl.Font                     = Enum.Font.Gotham
minLbl.TextSize                 = 10
minLbl.TextXAlignment           = Enum.TextXAlignment.Left
minLbl.Parent                   = sliderLabels

local maxLbl = Instance.new("TextLabel")
maxLbl.Size                     = UDim2.new(0.5, 0, 1, 0)
maxLbl.Position                 = UDim2.new(0.5, 0, 0, 0)
maxLbl.BackgroundTransparency   = 1
maxLbl.Text                     = "1000"
maxLbl.TextColor3               = C.TextDim
maxLbl.Font                     = Enum.Font.Gotham
maxLbl.TextSize                 = 10
maxLbl.TextXAlignment           = Enum.TextXAlignment.Right
maxLbl.Parent                   = sliderLabels

-- Slider drag logic
local dragging = false
sliderFrame.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = true
    end
end)
sliderFrame.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
        local trackAbs   = sliderTrack.AbsolutePosition
        local trackSize  = sliderTrack.AbsoluteSize
        local mouseX     = inp.Position.X
        local ratio      = math.clamp((mouseX - trackAbs.X) / trackSize.X, 0, 1)
        Config.Power     = math.floor(ratio * 1000)
        powerDisplay.Text = tostring(Config.Power)
        sliderFill.Size  = UDim2.new(ratio, 0, 1, 0)
        sliderKnob.Position = UDim2.new(ratio, -7, 0.5, -7)
    end
end)

-- manual input row
local inputRow = Instance.new("Frame")
inputRow.Size               = UDim2.new(1, 0, 0, 30)
inputRow.BackgroundTransparency = 1
inputRow.LayoutOrder        = 5
inputRow.Parent             = Sec2

local inputBox = Instance.new("TextBox")
inputBox.Size               = UDim2.new(1, -70, 1, 0)
inputBox.BackgroundColor3   = C.ToggleBG
inputBox.Text               = tostring(Config.Power)
inputBox.TextColor3         = C.Text
inputBox.Font               = Enum.Font.Gotham
inputBox.TextSize           = 13
inputBox.PlaceholderText    = "ketik power..."
inputBox.PlaceholderColor3  = C.TextDim
inputBox.ClearTextOnFocus   = false
inputBox.Parent             = inputRow
MakeCorner(inputBox, 6)
MakeStroke(inputBox, C.Border, 1)

local applyBtn = Instance.new("TextButton")
applyBtn.Size               = UDim2.new(0, 60, 1, 0)
applyBtn.Position           = UDim2.new(1, -60, 0, 0)
applyBtn.BackgroundColor3   = C.Accent
applyBtn.Text               = "SET"
applyBtn.TextColor3         = C.White
applyBtn.Font               = Enum.Font.GothamBold
applyBtn.TextSize           = 12
applyBtn.AutoButtonColor    = false
applyBtn.Parent             = inputRow
MakeCorner(applyBtn, 6)

applyBtn.MouseButton1Click:Connect(function()
    local v = tonumber(inputBox.Text)
    if v then
        Config.Power = math.clamp(v, 0, 9999)
        powerDisplay.Text = tostring(Config.Power)
        local ratio = Config.Power / 1000
        sliderFill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
        sliderKnob.Position = UDim2.new(math.clamp(ratio, 0, 1), -7, 0.5, -7)
    end
end)

-- ============================================================
-- SECTION 3: OPTIONS (Fling Part toggle)
-- ============================================================
local Sec3 = MakeSection(Content, "Options", 5)

local optTitle = Instance.new("TextLabel")
optTitle.Size                   = UDim2.new(1, 0, 0, 18)
optTitle.BackgroundTransparency = 1
optTitle.Text                   = "OPTIONS"
optTitle.TextColor3             = C.TextDim
optTitle.Font                   = Enum.Font.GothamBold
optTitle.TextSize               = 10
optTitle.TextXAlignment         = Enum.TextXAlignment.Left
optTitle.LayoutOrder            = 1
optTitle.Parent                 = Sec3

MakeTogglePill(Sec3, "Fling Part Juga", false, 2, function(v)
    Config.FlingPart = v
end)

-- ============================================================
-- SECTION 4: PLAYER LIST
-- ============================================================
local Sec4 = MakeSection(Content, "PlayerList", 7)

local plTitle = Instance.new("TextLabel")
plTitle.Size                    = UDim2.new(1, 0, 0, 18)
plTitle.BackgroundTransparency  = 1
plTitle.Text                    = "PLAYER LIST"
plTitle.TextColor3              = C.TextDim
plTitle.Font                    = Enum.Font.GothamBold
plTitle.TextSize                = 10
plTitle.TextXAlignment          = Enum.TextXAlignment.Left
plTitle.LayoutOrder             = 1
plTitle.Parent                  = Sec4

-- refresh button
local refreshBtn = Instance.new("TextButton")
refreshBtn.Size             = UDim2.new(1, 0, 0, 26)
refreshBtn.BackgroundColor3 = C.ToggleBG
refreshBtn.Text             = "⟳  REFRESH LIST"
refreshBtn.TextColor3       = C.TextDim
refreshBtn.Font             = Enum.Font.GothamBold
refreshBtn.TextSize         = 11
refreshBtn.AutoButtonColor  = false
refreshBtn.LayoutOrder      = 2
refreshBtn.Parent           = Sec4
MakeCorner(refreshBtn, 6)

-- player list scroll
local PlayerListFrame = Instance.new("ScrollingFrame")
PlayerListFrame.Name                        = "PlayerList"
PlayerListFrame.Size                        = UDim2.new(1, 0, 0, 0)
PlayerListFrame.AutomaticSize               = Enum.AutomaticSize.Y
PlayerListFrame.BackgroundColor3            = C.ToggleBG
PlayerListFrame.BorderSizePixel             = 0
PlayerListFrame.ScrollBarThickness          = 2
PlayerListFrame.ScrollBarImageColor3        = C.Accent
PlayerListFrame.CanvasSize                  = UDim2.new(0, 0, 0, 0)
PlayerListFrame.AutomaticCanvasSize         = Enum.AutomaticSize.Y
PlayerListFrame.LayoutOrder                 = 3
PlayerListFrame.ClipsDescendants            = true
PlayerListFrame.Parent                      = Sec4
MakeCorner(PlayerListFrame, 6)
MakePadding(PlayerListFrame, 4, 4, 4, 4)

local PlayerListLayout = Instance.new("UIListLayout")
PlayerListLayout.SortOrder  = Enum.SortOrder.LayoutOrder
PlayerListLayout.Padding    = UDim.new(0, 2)
PlayerListLayout.Parent     = PlayerListFrame

-- selected indicator label
local selectedLbl = Instance.new("TextLabel")
selectedLbl.Size                    = UDim2.new(1, 0, 0, 20)
selectedLbl.BackgroundTransparency  = 1
selectedLbl.Text                    = "Target: Belum dipilih"
selectedLbl.TextColor3              = C.TextDim
selectedLbl.Font                    = Enum.Font.Gotham
selectedLbl.TextSize                = 11
selectedLbl.TextXAlignment          = Enum.TextXAlignment.Left
selectedLbl.LayoutOrder             = 4
selectedLbl.Parent                  = Sec4

-- populate player list
local function PopulatePlayers()
    for _, c in ipairs(PlayerListFrame:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end
    end

    local idx = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            idx = idx + 1
            local row = Instance.new("Frame")
            row.Name                = player.Name
            row.Size                = UDim2.new(1, 0, 0, 30)
            row.BackgroundColor3    = C.RowHover
            row.BorderSizePixel     = 0
            row.LayoutOrder         = idx
            row.Parent              = PlayerListFrame
            MakeCorner(row, 5)

            -- avatar dot
            local dot = Instance.new("Frame")
            dot.Size                = UDim2.new(0, 8, 0, 8)
            dot.Position            = UDim2.new(0, 8, 0.5, -4)
            dot.BackgroundColor3    = C.Accent
            dot.BorderSizePixel     = 0
            dot.Parent              = row
            MakeCorner(dot, 4)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size                    = UDim2.new(1, -50, 1, 0)
            nameLbl.Position                = UDim2.new(0, 24, 0, 0)
            nameLbl.BackgroundTransparency  = 1
            nameLbl.Text                    = player.Name
            nameLbl.TextColor3              = C.Text
            nameLbl.Font                    = Enum.Font.Gotham
            nameLbl.TextSize                = 12
            nameLbl.TextXAlignment          = Enum.TextXAlignment.Left
            nameLbl.Parent                  = row

            local selectBtn = Instance.new("TextButton")
            selectBtn.Size              = UDim2.new(0, 40, 0, 20)
            selectBtn.Position          = UDim2.new(1, -44, 0.5, -10)
            selectBtn.BackgroundColor3  = C.AccentDim
            selectBtn.Text              = "FLING"
            selectBtn.TextColor3        = C.White
            selectBtn.Font              = Enum.Font.GothamBold
            selectBtn.TextSize          = 10
            selectBtn.AutoButtonColor   = false
            selectBtn.Parent            = row
            MakeCorner(selectBtn, 4)

            selectBtn.MouseButton1Click:Connect(function()
                -- clear all
                for _, r in ipairs(PlayerListFrame:GetChildren()) do
                    if r:IsA("Frame") then
                        r.BackgroundColor3 = C.RowHover
                        local d = r:FindFirstChild("SelDot")
                        if d then d:Destroy() end
                        local sb = r:FindFirstChildWhichIsA("TextButton")
                        if sb then sb.BackgroundColor3 = C.AccentDim end
                    end
                end

                Config.TargetPlayer = player.Name
                selectedLbl.Text = "Target: " .. player.Name
                row.BackgroundColor3 = Color3.fromRGB(40, 25, 70)
                selectBtn.BackgroundColor3 = C.Accent

                -- sel dot
                local selDot = Instance.new("Frame")
                selDot.Name             = "SelDot"
                selDot.Size             = UDim2.new(0, 8, 0, 8)
                selDot.Position         = UDim2.new(0, 8, 0.5, -4)
                selDot.BackgroundColor3 = C.Green
                selDot.BorderSizePixel  = 0
                selDot.Parent           = row
                MakeCorner(selDot, 4)
            end)
        end
    end

    if idx == 0 then
        local emptyLbl = Instance.new("TextLabel")
        emptyLbl.Size                   = UDim2.new(1, 0, 0, 30)
        emptyLbl.BackgroundTransparency = 1
        emptyLbl.Text                   = "Tidak ada player lain"
        emptyLbl.TextColor3             = C.TextDim
        emptyLbl.Font                   = Enum.Font.Gotham
        emptyLbl.TextSize               = 12
        emptyLbl.LayoutOrder            = 1
        emptyLbl.Parent                 = PlayerListFrame
    end
end

refreshBtn.MouseButton1Click:Connect(PopulatePlayers)
Players.PlayerAdded:Connect(function() if Config.AutoRefresh then PopulatePlayers() end end)
Players.PlayerRemoving:Connect(function(p)
    if Config.AutoRefresh then
        PopulatePlayers()
        if Config.TargetPlayer == p.Name then
            Config.TargetPlayer = nil
            selectedLbl.Text = "Target: Belum dipilih"
            StopFling()
            Config.FlingEnabled = false
            masterPillBG.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
            masterKnob.Position = UDim2.new(0, 3, 0.5, -8)
        end
    end
end)

PopulatePlayers()

-- ============================================================
-- TOGGLE OPEN/CLOSE
-- ============================================================
local UIOpen = false

local function SetUIVisible(v)
    UIOpen = v
    if v then
        MainFrame.Visible = true
        Shadow.Visible = true
        MainFrame.Size = UDim2.new(0, 0, 0, 420)
        Shadow.Size = UDim2.new(0, 0, 0, 430)
        TweenService:Create(MainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 310, 0, 420)
        }):Play()
        TweenService:Create(Shadow, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 320, 0, 430)
        }):Play()
    else
        TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 0, 420)
        }):Play()
        TweenService:Create(Shadow, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 0, 430)
        }):Play()
        task.delay(0.22, function()
            MainFrame.Visible = false
            Shadow.Visible = false
        end)
    end
end

ToggleBtn.MouseButton1Click:Connect(function()
    SetUIVisible(not UIOpen)
end)
CloseBtn.MouseButton1Click:Connect(function()
    SetUIVisible(false)
end)

-- hover toggle btn
ToggleBtn.MouseEnter:Connect(function()
    TweenService:Create(ToggleBtn, TweenInfo.new(0.15), {BackgroundColor3 = C.AccentGlow}):Play()
end)
ToggleBtn.MouseLeave:Connect(function()
    TweenService:Create(ToggleBtn, TweenInfo.new(0.15), {BackgroundColor3 = C.Accent}):Play()
end)

-- hover close btn
CloseBtn.MouseEnter:Connect(function()
    TweenService:Create(CloseBtn, TweenInfo.new(0.1), {BackgroundColor3 = C.Red}):Play()
end)
CloseBtn.MouseLeave:Connect(function()
    TweenService:Create(CloseBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(50, 25, 60)}):Play()
end)

-- hover apply
applyBtn.MouseEnter:Connect(function()
    TweenService:Create(applyBtn, TweenInfo.new(0.1), {BackgroundColor3 = C.AccentGlow}):Play()
end)
applyBtn.MouseLeave:Connect(function()
    TweenService:Create(applyBtn, TweenInfo.new(0.1), {BackgroundColor3 = C.Accent}):Play()
end)

Shadow.Visible = false

-- ============================================================
-- DRAG MAIN FRAME
-- ============================================================
local dragToggle, dragStart, startPos

ToggleBtn.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragToggle = true
        dragStart  = inp.Position
        startPos   = ToggleBtn.Position
    end
end)
ToggleBtn.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragToggle = false
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if dragToggle and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
        local delta = inp.Position - dragStart
        local newY = startPos.Y.Scale
        local newYOffset = startPos.Y.Offset + delta.Y
        ToggleBtn.Position = UDim2.new(0, 0, newY, newYOffset)
        MainFrame.Position = UDim2.new(0, 44, newY, newYOffset - 210 + (startPos.Y.Offset - newYOffset) * 0 )
        -- sync posisi main frame ke toggle
        local toggleAbsY = ToggleBtn.AbsolutePosition.Y
        local toggleAbsH = ToggleBtn.AbsoluteSize.Y
        local centerY = toggleAbsY + toggleAbsH / 2
        local vpH = ScreenGui.AbsoluteSize.Y
        MainFrame.Position = UDim2.new(0, 44, 0, centerY - 210)
        Shadow.Position    = UDim2.new(0, 39, 0, centerY - 215)
    end
end)

print("[WLEO x NEKO] Delta Fling loaded. Toggle di kiri layar.")

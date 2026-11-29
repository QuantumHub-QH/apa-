-- // WLEO x NEKO | Delta Fling Player v2
-- // Execute langsung, toggle kiri layar

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local UserInputService= game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")

local LP  = Players.LocalPlayer
repeat task.wait() until LP.Character
local Char= LP.Character

-- ============================================================
-- STATE
-- ============================================================
local Cfg = {
    Power       = 150,
    FlingPart   = false,
    FlingOn     = false,
    Target      = nil,
}

local FlingConn = nil

-- ============================================================
-- FLING ENGINE
-- ============================================================
local function getRoot(p)
    local c = p and p.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function doFling()
    if not Cfg.FlingOn or not Cfg.Target then return end
    local tgt = Players:FindFirstChild(Cfg.Target)
    if not tgt then return end

    local tRoot = getRoot(tgt)
    local lRoot = getRoot(LP)
    if not tRoot or not lRoot then return end

    local saved = lRoot.CFrame
    lRoot.CFrame = tRoot.CFrame

    local dir = (tRoot.CFrame.LookVector + Vector3.new(
        math.random(-10,10)*0.05,
        math.random(3,8)*0.1,
        math.random(-10,10)*0.05
    )).Unit * Cfg.Power

    tRoot.AssemblyLinearVelocity = dir
    tRoot.AssemblyAngularVelocity = Vector3.new(
        math.random(-Cfg.Power, Cfg.Power),
        math.random(-Cfg.Power, Cfg.Power),
        math.random(-Cfg.Power, Cfg.Power)
    )

    task.delay(0.07, function()
        if lRoot and lRoot.Parent then
            lRoot.CFrame = saved
        end
    end)
end

local function startFling()
    if FlingConn then FlingConn:Disconnect() end
    FlingConn = RunService.Heartbeat:Connect(doFling)
end

local function stopFling()
    if FlingConn then FlingConn:Disconnect(); FlingConn = nil end
end

-- ============================================================
-- TORNADO ENGINE (Fling Part)
-- semua part unanchored muter nempel di sekitar karakter kita
-- ============================================================
local TornadoConn  = nil
local TornadoAdded = nil
local TornadoParts = {}   -- [part] = {a, r, h, cc}
local lastScan     = 0

local function isCharacterPart(p)
    for _, pl in ipairs(Players:GetPlayers()) do
        local c = pl.Character
        if c and p:IsDescendantOf(c) then return true end
    end
    return false
end

local function addTornadoPart(p)
    if TornadoParts[p] then return end
    if not p:IsA("BasePart") or p.Anchored then return end
    if p.Name == "Terrain" or isCharacterPart(p) then return end
    TornadoParts[p] = {
        a  = math.random() * math.pi * 2,
        r  = math.random(4, 14),
        h  = math.random(-3, 30),
        cc = p.CanCollide,
    }
    p.CanCollide = false
end

local function scanParts()
    for _, p in ipairs(workspace:GetDescendants()) do
        addTornadoPart(p)
    end
end

local function boostSimRadius()
    pcall(function() sethiddenproperty(LP, "SimulationRadius", math.huge) end)
    pcall(function() sethiddenproperty(LP, "MaximumSimulationRadius", math.huge) end)
    pcall(function() LP.SimulationRadius = math.huge end)
    pcall(function() LP.MaximumSimulationRadius = math.huge end)
end

local function startTornado()
    if TornadoConn then return end
    scanParts()
    boostSimRadius()

    TornadoAdded = workspace.DescendantAdded:Connect(function(p)
        task.defer(addTornadoPart, p)
    end)

    TornadoConn = RunService.Heartbeat:Connect(function()
        local root = getRoot(LP)
        if not root then return end

        -- rescan tiap 3 detik + refresh sim radius
        if tick() - lastScan > 3 then
            lastScan = tick()
            scanParts()
            boostSimRadius()
        end

        local center = root.Position
        local speed  = 2 + (Cfg.Power / 100)      -- power = kecepatan putar
        local now    = tick() * speed

        for p, d in pairs(TornadoParts) do
            if p.Parent and not p.Anchored then
                local ang    = d.a + now
                local radius = d.r + (d.h * 0.35)   -- makin tinggi makin lebar (bentuk corong)
                local goal   = center + Vector3.new(
                    math.cos(ang) * radius,
                    d.h,
                    math.sin(ang) * radius
                )
                local vel = (goal - p.Position) * 12
                if vel.Magnitude > 300 then vel = vel.Unit * 300 end
                p.AssemblyLinearVelocity  = vel
                p.AssemblyAngularVelocity = Vector3.new(0, speed * 4, 0)
            else
                TornadoParts[p] = nil
            end
        end
    end)
end

local function stopTornado()
    if TornadoConn  then TornadoConn:Disconnect();  TornadoConn  = nil end
    if TornadoAdded then TornadoAdded:Disconnect(); TornadoAdded = nil end
    for p, d in pairs(TornadoParts) do
        if p and p.Parent then
            p.CanCollide = d.cc
            p.AssemblyLinearVelocity = Vector3.zero
            p.AssemblyAngularVelocity = Vector3.zero
        end
    end
    TornadoParts = {}
end

-- ============================================================
-- TORNADO PLAYER (semua player muter ngelilingin kita)
-- NOTE: karakter player lain dikontrol client mereka sendiri,
-- jadi efek ini kelihatan di layar KAMU aja (lokal).
-- ============================================================
local PTornadoConn = nil
local PTornadoData = {}   -- [player] = {a, r, h}

local function startPlayerTornado()
    if PTornadoConn then return end
    PTornadoConn = RunService.RenderStepped:Connect(function()
        local root = getRoot(LP)
        if not root then return end

        local center = root.Position
        local speed  = 2 + (Cfg.Power / 100)
        local now    = tick() * speed

        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP then
                local r2 = getRoot(pl)
                if r2 then
                    local d = PTornadoData[pl]
                    if not d then
                        d = {
                            a = math.random() * math.pi * 2,
                            r = math.random(6, 12),
                            h = math.random(2, 18),
                        }
                        PTornadoData[pl] = d
                    end

                    local ang    = d.a + now
                    local radius = d.r + (d.h * 0.3)
                    local pos    = center + Vector3.new(
                        math.cos(ang) * radius,
                        d.h,
                        math.sin(ang) * radius
                    )

                    r2.CFrame = CFrame.new(pos) * CFrame.Angles(now * 2, now, 0)
                    r2.AssemblyLinearVelocity  = Vector3.zero
                    r2.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
    end)
end

local function stopPlayerTornado()
    if PTornadoConn then PTornadoConn:Disconnect(); PTornadoConn = nil end
    PTornadoData = {}
end

-- ============================================================
-- GUI PARENT
-- ============================================================
local gui
do
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then
        local old = cg:FindFirstChild("NekoFlingV2")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoFlingV2"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.Parent = cg
    else
        local old = LP.PlayerGui:FindFirstChild("NekoFlingV2")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoFlingV2"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.Parent = LP.PlayerGui
    end
end

-- ============================================================
-- HELPERS
-- ============================================================
local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
end

local function stroke(obj, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(60,60,90)
    s.Thickness = th or 1
    s.Parent = obj
end

local function pad(obj, t,r,b,l)
    local p = Instance.new("UIPadding")
    p.PaddingTop    = UDim.new(0, t or 8)
    p.PaddingRight  = UDim.new(0, r or 8)
    p.PaddingBottom = UDim.new(0, b or 8)
    p.PaddingLeft   = UDim.new(0, l or 8)
    p.Parent = obj
end

local function listLayout(obj, padding)
    local l = Instance.new("UIListLayout")
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Padding = UDim.new(0, padding or 0)
    l.Parent = obj
    return l
end

local function lbl(parent, txt, sz, col, font, xa, lo)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = txt or ""
    l.TextSize = sz or 13
    l.TextColor3 = col or Color3.fromRGB(230,230,255)
    l.Font = font or Enum.Font.Gotham
    l.TextXAlignment = xa or Enum.TextXAlignment.Left
    l.Size = UDim2.new(1,0,0,18)
    l.LayoutOrder = lo or 0
    l.Parent = parent
    return l
end

-- WARNA
local BG       = Color3.fromRGB(12,12,20)
local PANEL    = Color3.fromRGB(20,20,32)
local ACC      = Color3.fromRGB(110,75,240)
local ACCGLOW  = Color3.fromRGB(160,120,255)
local ACCDIM   = Color3.fromRGB(55,38,130)
local TXT      = Color3.fromRGB(225,225,255)
local TXTDIM   = Color3.fromRGB(120,120,160)
local GREEN    = Color3.fromRGB(70,210,110)
local RED      = Color3.fromRGB(215,65,65)
local BORDER   = Color3.fromRGB(45,45,75)
local ROWBG    = Color3.fromRGB(28,28,46)
local PILLOFF  = Color3.fromRGB(45,45,68)
local WHITE    = Color3.fromRGB(255,255,255)

-- ============================================================
-- TOGGLE BUTTON (kiri layar)
-- ============================================================
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name              = "ToggleBtn"
toggleBtn.Size              = UDim2.new(0,38,0,96)
toggleBtn.Position          = UDim2.new(0,0,0.5,-48)
toggleBtn.BackgroundColor3  = ACC
toggleBtn.BorderSizePixel   = 0
toggleBtn.Text              = ""
toggleBtn.AutoButtonColor   = false
toggleBtn.ZIndex            = 20
toggleBtn.Parent            = gui
corner(toggleBtn, 0)

-- right-side round corners only via corner hack
local toggleCornerRight = Instance.new("UICorner")
toggleCornerRight.CornerRadius = UDim.new(0,10)
toggleCornerRight.Parent = toggleBtn

local toggleIco = Instance.new("TextLabel")
toggleIco.Size = UDim2.new(1,0,1,0)
toggleIco.BackgroundTransparency = 1
toggleIco.Text = "⚡\nFLING"
toggleIco.TextColor3 = WHITE
toggleIco.Font = Enum.Font.GothamBold
toggleIco.TextSize = 11
toggleIco.TextWrapped = true
toggleIco.ZIndex = 21
toggleIco.Parent = toggleBtn

-- ============================================================
-- MAIN WINDOW
-- ============================================================
local win = Instance.new("Frame")
win.Name            = "Win"
win.Size            = UDim2.new(0,308,0,430)
win.Position        = UDim2.new(0,42,0.5,-215)
win.BackgroundColor3= BG
win.BorderSizePixel = 0
win.ClipsDescendants= true
win.Visible         = false
win.ZIndex          = 10
win.Parent          = gui
corner(win, 12)
stroke(win, BORDER, 1)

-- ============================================================
-- HEADER
-- ============================================================
local hdr = Instance.new("Frame")
hdr.Size            = UDim2.new(1,0,0,46)
hdr.BackgroundColor3= PANEL
hdr.BorderSizePixel = 0
hdr.ZIndex          = 11
hdr.Parent          = win
corner(hdr, 12)

-- patch bottom of header (rounded top only)
local hdrFix = Instance.new("Frame")
hdrFix.Size             = UDim2.new(1,0,0,12)
hdrFix.Position         = UDim2.new(0,0,1,-12)
hdrFix.BackgroundColor3 = PANEL
hdrFix.BorderSizePixel  = 0
hdrFix.ZIndex           = 11
hdrFix.Parent           = hdr

local hdrTitle = Instance.new("TextLabel")
hdrTitle.Size               = UDim2.new(1,-50,0,26)
hdrTitle.Position           = UDim2.new(0,14,0,8)
hdrTitle.BackgroundTransparency = 1
hdrTitle.Text               = "⚡  DELTA FLING"
hdrTitle.TextColor3         = ACCGLOW
hdrTitle.Font               = Enum.Font.GothamBold
hdrTitle.TextSize           = 15
hdrTitle.TextXAlignment     = Enum.TextXAlignment.Left
hdrTitle.ZIndex             = 12
hdrTitle.Parent             = hdr

local hdrSub = Instance.new("TextLabel")
hdrSub.Size                 = UDim2.new(1,-50,0,14)
hdrSub.Position             = UDim2.new(0,14,0,28)
hdrSub.BackgroundTransparency = 1
hdrSub.Text                 = "WLEO x NEKO"
hdrSub.TextColor3           = TXTDIM
hdrSub.Font                 = Enum.Font.Gotham
hdrSub.TextSize             = 10
hdrSub.TextXAlignment       = Enum.TextXAlignment.Left
hdrSub.ZIndex               = 12
hdrSub.Parent               = hdr

local closeBtn = Instance.new("TextButton")
closeBtn.Size               = UDim2.new(0,26,0,26)
closeBtn.Position           = UDim2.new(1,-34,0,10)
closeBtn.BackgroundColor3   = Color3.fromRGB(50,25,65)
closeBtn.Text               = "✕"
closeBtn.TextColor3         = TXT
closeBtn.Font               = Enum.Font.GothamBold
closeBtn.TextSize           = 12
closeBtn.AutoButtonColor    = false
closeBtn.ZIndex             = 13
closeBtn.Parent             = hdr
corner(closeBtn, 6)

-- ============================================================
-- SCROLL CONTENT
-- ============================================================
local scroll = Instance.new("ScrollingFrame")
scroll.Size                     = UDim2.new(1,0,1,-46)
scroll.Position                 = UDim2.new(0,0,0,46)
scroll.BackgroundTransparency   = 1
scroll.BorderSizePixel          = 0
scroll.ScrollBarThickness       = 3
scroll.ScrollBarImageColor3     = ACC
scroll.CanvasSize               = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize      = Enum.AutomaticSize.Y
scroll.ZIndex                   = 11
scroll.Parent                   = win
listLayout(scroll, 6)
pad(scroll, 10,10,16,10)

-- ============================================================
-- SECTION BUILDER
-- ============================================================
local function section(title, order)
    local f = Instance.new("Frame")
    f.Name              = title
    f.Size              = UDim2.new(1,0,0,0)
    f.AutomaticSize     = Enum.AutomaticSize.Y
    f.BackgroundColor3  = PANEL
    f.BorderSizePixel   = 0
    f.LayoutOrder       = order
    f.Parent            = scroll
    corner(f, 8)
    stroke(f, BORDER, 1)
    pad(f, 10,10,10,10)
    listLayout(f, 6)
    return f
end

-- ============================================================
-- PILL TOGGLE BUILDER
-- ============================================================
local function pillToggle(parent, text, default, order, cb)
    local row = Instance.new("Frame")
    row.Size            = UDim2.new(1,0,0,30)
    row.BackgroundColor3= ROWBG
    row.BorderSizePixel = 0
    row.LayoutOrder     = order
    row.Parent          = parent
    corner(row, 7)

    local tx = Instance.new("TextLabel")
    tx.Size             = UDim2.new(1,-58,1,0)
    tx.Position         = UDim2.new(0,10,0,0)
    tx.BackgroundTransparency = 1
    tx.Text             = text
    tx.TextColor3       = TXT
    tx.Font             = Enum.Font.Gotham
    tx.TextSize         = 13
    tx.TextXAlignment   = Enum.TextXAlignment.Left
    tx.Parent           = row

    local pillBG = Instance.new("Frame")
    pillBG.Size         = UDim2.new(0,42,0,20)
    pillBG.Position     = UDim2.new(1,-52,0.5,-10)
    pillBG.BackgroundColor3 = default and ACC or PILLOFF
    pillBG.BorderSizePixel = 0
    pillBG.Parent       = row
    corner(pillBG, 10)

    local knob = Instance.new("Frame")
    knob.Size           = UDim2.new(0,14,0,14)
    knob.Position       = default and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)
    knob.BackgroundColor3 = WHITE
    knob.BorderSizePixel = 0
    knob.Parent         = pillBG
    corner(knob, 7)

    local state = default
    local hitbox = Instance.new("TextButton")
    hitbox.Size         = UDim2.new(1,0,1,0)
    hitbox.BackgroundTransparency = 1
    hitbox.Text         = ""
    hitbox.Parent       = row

    hitbox.MouseButton1Click:Connect(function()
        state = not state
        TweenService:Create(pillBG, TweenInfo.new(0.18), {
            BackgroundColor3 = state and ACC or PILLOFF
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18), {
            Position = state and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)
        }):Play()
        if cb then cb(state) end
    end)

    return row
end

-- ============================================================
-- SECTION 1 — MASTER FLING TOGGLE
-- ============================================================
local s1 = section("FlingMaster", 1)

local masterRow = Instance.new("Frame")
masterRow.Size          = UDim2.new(1,0,0,36)
masterRow.BackgroundColor3 = Color3.fromRGB(28,18,52)
masterRow.BorderSizePixel = 0
masterRow.LayoutOrder   = 1
masterRow.Parent        = s1
corner(masterRow, 8)
stroke(masterRow, ACC, 1)

local masterLbl = Instance.new("TextLabel")
masterLbl.Size          = UDim2.new(1,-58,1,0)
masterLbl.Position      = UDim2.new(0,12,0,0)
masterLbl.BackgroundTransparency = 1
masterLbl.Text          = "⚡  FLING AKTIF"
masterLbl.TextColor3    = ACCGLOW
masterLbl.Font          = Enum.Font.GothamBold
masterLbl.TextSize      = 14
masterLbl.TextXAlignment= Enum.TextXAlignment.Left
masterLbl.Parent        = masterRow

local mPillBG = Instance.new("Frame")
mPillBG.Size            = UDim2.new(0,42,0,20)
mPillBG.Position        = UDim2.new(1,-52,0.5,-10)
mPillBG.BackgroundColor3= PILLOFF
mPillBG.BorderSizePixel = 0
mPillBG.Parent          = masterRow
corner(mPillBG, 10)

local mKnob = Instance.new("Frame")
mKnob.Size              = UDim2.new(0,14,0,14)
mKnob.Position          = UDim2.new(0,3,0.5,-7)
mKnob.BackgroundColor3  = WHITE
mKnob.BorderSizePixel   = 0
mKnob.Parent            = mPillBG
corner(mKnob, 7)

local mHit = Instance.new("TextButton")
mHit.Size               = UDim2.new(1,0,1,0)
mHit.BackgroundTransparency = 1
mHit.Text               = ""
mHit.Parent             = masterRow

mHit.MouseButton1Click:Connect(function()
    Cfg.FlingOn = not Cfg.FlingOn
    TweenService:Create(mPillBG, TweenInfo.new(0.18), {
        BackgroundColor3 = Cfg.FlingOn and ACC or PILLOFF
    }):Play()
    TweenService:Create(mKnob, TweenInfo.new(0.18), {
        Position = Cfg.FlingOn and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)
    }):Play()
    if Cfg.FlingOn then startFling() else stopFling() end
end)

-- ============================================================
-- SECTION 2 — POWER
-- ============================================================
local s2 = section("Power", 2)

lbl(s2, "POWER", 10, TXTDIM, Enum.Font.GothamBold, Enum.TextXAlignment.Left, 1)

local powerNum = Instance.new("TextLabel")
powerNum.Size           = UDim2.new(1,0,0,38)
powerNum.BackgroundColor3 = ROWBG
powerNum.Text           = tostring(Cfg.Power)
powerNum.TextColor3     = ACCGLOW
powerNum.Font           = Enum.Font.GothamBold
powerNum.TextSize       = 24
powerNum.LayoutOrder    = 2
powerNum.Parent         = s2
corner(powerNum, 7)
stroke(powerNum, BORDER, 1)

-- slider
local sliderWrap = Instance.new("Frame")
sliderWrap.Size         = UDim2.new(1,0,0,22)
sliderWrap.BackgroundColor3 = ROWBG
sliderWrap.BorderSizePixel = 0
sliderWrap.LayoutOrder  = 3
sliderWrap.Parent       = s2
corner(sliderWrap, 6)

local track = Instance.new("Frame")
track.Size              = UDim2.new(1,-20,0,4)
track.Position          = UDim2.new(0,10,0.5,-2)
track.BackgroundColor3  = PILLOFF
track.BorderSizePixel   = 0
track.Parent            = sliderWrap
corner(track, 2)

local fill = Instance.new("Frame")
fill.Size               = UDim2.new(Cfg.Power/1000,0,1,0)
fill.BackgroundColor3   = ACC
fill.BorderSizePixel    = 0
fill.Parent             = track
corner(fill, 2)

local sKnob = Instance.new("Frame")
sKnob.Size              = UDim2.new(0,14,0,14)
sKnob.Position          = UDim2.new(Cfg.Power/1000,-7,0.5,-7)
sKnob.BackgroundColor3  = WHITE
sKnob.BorderSizePixel   = 0
sKnob.Parent            = track
corner(sKnob, 7)

local rangeRow = Instance.new("Frame")
rangeRow.Size           = UDim2.new(1,0,0,14)
rangeRow.BackgroundTransparency = 1
rangeRow.LayoutOrder    = 4
rangeRow.Parent         = s2

local rMin = Instance.new("TextLabel")
rMin.Size               = UDim2.new(0.5,0,1,0)
rMin.BackgroundTransparency = 1
rMin.Text               = "0"
rMin.TextColor3         = TXTDIM
rMin.Font               = Enum.Font.Gotham
rMin.TextSize           = 10
rMin.TextXAlignment     = Enum.TextXAlignment.Left
rMin.Parent             = rangeRow

local rMax = Instance.new("TextLabel")
rMax.Size               = UDim2.new(0.5,0,1,0)
rMax.Position           = UDim2.new(0.5,0,0,0)
rMax.BackgroundTransparency = 1
rMax.Text               = "1000"
rMax.TextColor3         = TXTDIM
rMax.Font               = Enum.Font.Gotham
rMax.TextSize           = 10
rMax.TextXAlignment     = Enum.TextXAlignment.Right
rMax.Parent             = rangeRow

-- manual input
local inputRow = Instance.new("Frame")
inputRow.Size           = UDim2.new(1,0,0,30)
inputRow.BackgroundTransparency = 1
inputRow.LayoutOrder    = 5
inputRow.Parent         = s2

local inputBox = Instance.new("TextBox")
inputBox.Size           = UDim2.new(1,-68,1,0)
inputBox.BackgroundColor3 = ROWBG
inputBox.Text           = tostring(Cfg.Power)
inputBox.TextColor3     = TXT
inputBox.Font           = Enum.Font.Gotham
inputBox.TextSize       = 13
inputBox.PlaceholderText= "ketik power..."
inputBox.PlaceholderColor3 = TXTDIM
inputBox.ClearTextOnFocus = false
inputBox.Parent         = inputRow
corner(inputBox, 6)
stroke(inputBox, BORDER, 1)

local setBtn = Instance.new("TextButton")
setBtn.Size             = UDim2.new(0,60,1,0)
setBtn.Position         = UDim2.new(1,-60,0,0)
setBtn.BackgroundColor3 = ACC
setBtn.Text             = "SET"
setBtn.TextColor3       = WHITE
setBtn.Font             = Enum.Font.GothamBold
setBtn.TextSize         = 12
setBtn.AutoButtonColor  = false
setBtn.Parent           = inputRow
corner(setBtn, 6)

local function applyPower(v)
    v = math.clamp(tonumber(v) or Cfg.Power, 0, 9999)
    Cfg.Power = v
    powerNum.Text = tostring(v)
    inputBox.Text = tostring(v)
    local r = math.clamp(v/1000, 0, 1)
    fill.Size = UDim2.new(r, 0, 1, 0)
    sKnob.Position = UDim2.new(r, -7, 0.5, -7)
end

setBtn.MouseButton1Click:Connect(function()
    applyPower(inputBox.Text)
end)
inputBox.FocusLost:Connect(function(enter)
    if enter then applyPower(inputBox.Text) end
end)

-- slider drag
local sDrag = false
sliderWrap.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        sDrag = true
    end
end)
sliderWrap.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        sDrag = false
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if sDrag and (
        i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
    ) then
        local abs = track.AbsolutePosition
        local sz  = track.AbsoluteSize
        local ratio = math.clamp((i.Position.X - abs.X) / sz.X, 0, 1)
        applyPower(math.floor(ratio * 1000))
    end
end)

-- ============================================================
-- SECTION 3 — OPTIONS
-- ============================================================
local s3 = section("Options", 3)

lbl(s3, "OPTIONS", 10, TXTDIM, Enum.Font.GothamBold, Enum.TextXAlignment.Left, 1)

pillToggle(s3, "Fling Part (Tornado)", false, 2, function(v)
    Cfg.FlingPart = v
    if v then startTornado() else stopTornado() end
end)

pillToggle(s3, "Tornado Player (lokal)", false, 3, function(v)
    if v then startPlayerTornado() else stopPlayerTornado() end
end)

-- ============================================================
-- SECTION 4 — PLAYER LIST
-- ============================================================
local s4 = section("Players", 4)

lbl(s4, "PLAYER LIST", 10, TXTDIM, Enum.Font.GothamBold, Enum.TextXAlignment.Left, 1)

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size         = UDim2.new(1,0,0,26)
refreshBtn.BackgroundColor3 = ROWBG
refreshBtn.Text         = "⟳  REFRESH"
refreshBtn.TextColor3   = TXTDIM
refreshBtn.Font         = Enum.Font.GothamBold
refreshBtn.TextSize     = 11
refreshBtn.AutoButtonColor = false
refreshBtn.LayoutOrder  = 2
refreshBtn.Parent       = s4
corner(refreshBtn, 6)

local pListScroll = Instance.new("ScrollingFrame")
pListScroll.Size                    = UDim2.new(1,0,0,120)
pListScroll.BackgroundColor3        = ROWBG
pListScroll.BorderSizePixel         = 0
pListScroll.ScrollBarThickness      = 2
pListScroll.ScrollBarImageColor3    = ACC
pListScroll.CanvasSize              = UDim2.new(0,0,0,0)
pListScroll.AutomaticCanvasSize     = Enum.AutomaticSize.Y
pListScroll.LayoutOrder             = 3
pListScroll.Parent                  = s4
corner(pListScroll, 6)
pad(pListScroll, 4,4,4,4)
listLayout(pListScroll, 2)

local selLbl = Instance.new("TextLabel")
selLbl.Size             = UDim2.new(1,0,0,18)
selLbl.BackgroundTransparency = 1
selLbl.Text             = "Target: belum dipilih"
selLbl.TextColor3       = TXTDIM
selLbl.Font             = Enum.Font.Gotham
selLbl.TextSize         = 11
selLbl.TextXAlignment   = Enum.TextXAlignment.Left
selLbl.LayoutOrder      = 4
selLbl.Parent           = s4

-- ============================================================
-- SPECTATE (nonton dari pandangan player lain)
-- ============================================================
local spectating = nil      -- Player yang lagi ditonton
local specConns  = {}

local specLbl = Instance.new("TextLabel")
specLbl.Size            = UDim2.new(1,0,0,18)
specLbl.BackgroundTransparency = 1
specLbl.Text            = "Nonton: tidak ada"
specLbl.TextColor3      = TXTDIM
specLbl.Font            = Enum.Font.Gotham
specLbl.TextSize        = 11
specLbl.TextXAlignment  = Enum.TextXAlignment.Left
specLbl.LayoutOrder     = 5
specLbl.Parent          = s4

local stopSpecBtn = Instance.new("TextButton")
stopSpecBtn.Size            = UDim2.new(1,0,0,26)
stopSpecBtn.BackgroundColor3= Color3.fromRGB(60,28,40)
stopSpecBtn.Text            = "STOP NONTON"
stopSpecBtn.TextColor3      = WHITE
stopSpecBtn.Font            = Enum.Font.GothamBold
stopSpecBtn.TextSize        = 11
stopSpecBtn.AutoButtonColor = false
stopSpecBtn.LayoutOrder     = 6
stopSpecBtn.Parent          = s4
corner(stopSpecBtn, 6)

local function clearSpecConns()
    for _, c in ipairs(specConns) do c:Disconnect() end
    specConns = {}
end

local function stopSpectate()
    spectating = nil
    clearSpecConns()
    local cam = workspace.CurrentCamera
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if cam and hum then cam.CameraSubject = hum end
    specLbl.Text = "Nonton: tidak ada"
    specLbl.TextColor3 = TXTDIM
end

local function applySpectateSubject(p)
    local cam = workspace.CurrentCamera
    local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    if cam and hum then cam.CameraSubject = hum end
end

local function startSpectate(p)
    clearSpecConns()
    spectating = p
    specLbl.Text = "Nonton: " .. p.Name
    specLbl.TextColor3 = GREEN
    applySpectateSubject(p)

    -- kalau target respawn, kamera ikut lagi
    table.insert(specConns, p.CharacterAdded:Connect(function()
        task.wait(0.4)
        if spectating == p then applySpectateSubject(p) end
    end))

    -- kalau kamera dibalikin sendiri oleh game, paksa lagi
    table.insert(specConns, RunService.RenderStepped:Connect(function()
        if spectating ~= p then return end
        local cam = workspace.CurrentCamera
        local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if cam and hum and cam.CameraSubject ~= hum then
            cam.CameraSubject = hum
        end
    end))
end

stopSpecBtn.MouseButton1Click:Connect(stopSpectate)
stopSpecBtn.MouseEnter:Connect(function()
    TweenService:Create(stopSpecBtn, TweenInfo.new(0.1), {BackgroundColor3 = RED}):Play()
end)
stopSpecBtn.MouseLeave:Connect(function()
    TweenService:Create(stopSpecBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(60,28,40)}):Play()
end)

-- balik ke kamera sendiri kalau karakter kita respawn
LP.CharacterAdded:Connect(function()
    if spectating then
        task.wait(0.4)
        applySpectateSubject(spectating)
    end
end)

-- populate
local function populate()
    for _, c in ipairs(pListScroll:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
            c:Destroy()
        end
    end

    local idx = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            idx = idx + 1
            local row = Instance.new("Frame")
            row.Name            = p.Name
            row.Size            = UDim2.new(1,0,0,30)
            row.BackgroundColor3= Color3.fromRGB(28,28,46)
            row.BorderSizePixel = 0
            row.LayoutOrder     = idx
            row.Parent          = pListScroll
            corner(row, 5)

            local dot = Instance.new("Frame")
            dot.Size            = UDim2.new(0,7,0,7)
            dot.Position        = UDim2.new(0,8,0.5,-3.5)
            dot.BackgroundColor3= ACC
            dot.BorderSizePixel = 0
            dot.Parent          = row
            corner(dot, 4)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size        = UDim2.new(1,-96,1,0)
            nameLbl.Position    = UDim2.new(0,22,0,0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text        = p.Name
            nameLbl.TextColor3  = TXT
            nameLbl.Font        = Enum.Font.Gotham
            nameLbl.TextSize    = 12
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.Parent      = row

            local selBtn = Instance.new("TextButton")
            selBtn.Name         = "FlingBtn"
            selBtn.Size         = UDim2.new(0,38,0,20)
            selBtn.Position     = UDim2.new(1,-42,0.5,-10)
            selBtn.BackgroundColor3 = ACCDIM
            selBtn.Text         = "FLING"
            selBtn.TextColor3   = WHITE
            selBtn.Font         = Enum.Font.GothamBold
            selBtn.TextSize     = 10
            selBtn.AutoButtonColor = false
            selBtn.Parent       = row
            corner(selBtn, 4)

            local viewBtn = Instance.new("TextButton")
            viewBtn.Name        = "ViewBtn"
            viewBtn.Size        = UDim2.new(0,38,0,20)
            viewBtn.Position    = UDim2.new(1,-84,0.5,-10)
            viewBtn.BackgroundColor3 = Color3.fromRGB(30,70,70)
            viewBtn.Text        = "VIEW"
            viewBtn.TextColor3  = WHITE
            viewBtn.Font        = Enum.Font.GothamBold
            viewBtn.TextSize    = 10
            viewBtn.AutoButtonColor = false
            viewBtn.Parent      = row
            corner(viewBtn, 4)

            viewBtn.MouseButton1Click:Connect(function()
                if spectating == p then
                    stopSpectate()
                else
                    startSpectate(p)
                end
            end)

            selBtn.MouseButton1Click:Connect(function()
                -- reset semua row
                for _, r in ipairs(pListScroll:GetChildren()) do
                    if r:IsA("Frame") then
                        r.BackgroundColor3 = Color3.fromRGB(28,28,46)
                        local sb = r:FindFirstChild("FlingBtn")
                        if sb then sb.BackgroundColor3 = ACCDIM end
                        local dd = r:FindFirstChild("SelDot")
                        if dd then dd:Destroy() end
                    end
                end

                Cfg.Target = p.Name
                selLbl.Text = "Target: " .. p.Name
                row.BackgroundColor3 = Color3.fromRGB(38,22,68)
                selBtn.BackgroundColor3 = ACC

                local sd = Instance.new("Frame")
                sd.Name             = "SelDot"
                sd.Size             = UDim2.new(0,7,0,7)
                sd.Position         = UDim2.new(0,8,0.5,-3.5)
                sd.BackgroundColor3 = GREEN
                sd.BorderSizePixel  = 0
                sd.Parent           = row
                corner(sd, 4)
            end)
        end
    end

    if idx == 0 then
        local e = Instance.new("TextLabel")
        e.Size              = UDim2.new(1,0,0,30)
        e.BackgroundTransparency = 1
        e.Text              = "Tidak ada player lain"
        e.TextColor3        = TXTDIM
        e.Font              = Enum.Font.Gotham
        e.TextSize          = 12
        e.LayoutOrder       = 1
        e.Parent            = pListScroll
    end
end

refreshBtn.MouseButton1Click:Connect(populate)
Players.PlayerAdded:Connect(populate)
Players.PlayerRemoving:Connect(function(p)
    task.wait(0.1)
    populate()
    if spectating == p then stopSpectate() end
    if Cfg.Target == p.Name then
        Cfg.Target = nil
        selLbl.Text = "Target: belum dipilih"
        stopFling()
        Cfg.FlingOn = false
        mPillBG.BackgroundColor3 = PILLOFF
        mKnob.Position = UDim2.new(0,3,0.5,-7)
    end
end)

populate()

-- ============================================================
-- OPEN / CLOSE LOGIC
-- ============================================================
local uiOpen = false

local function setOpen(v)
    uiOpen = v
    win.Visible = true
    if v then
        win.Size = UDim2.new(0,0,0,430)
        TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(0,308,0,430)
        }):Play()
    else
        TweenService:Create(win, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(0,0,0,430)
        }):Play()
        task.delay(0.2, function() win.Visible = false end)
    end
end

toggleBtn.MouseButton1Click:Connect(function() setOpen(not uiOpen) end)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)

-- hover effects
toggleBtn.MouseEnter:Connect(function()
    TweenService:Create(toggleBtn, TweenInfo.new(0.12), {BackgroundColor3 = ACCGLOW}):Play()
end)
toggleBtn.MouseLeave:Connect(function()
    TweenService:Create(toggleBtn, TweenInfo.new(0.12), {BackgroundColor3 = ACC}):Play()
end)
closeBtn.MouseEnter:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.1), {BackgroundColor3 = RED}):Play()
end)
closeBtn.MouseLeave:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(50,25,65)}):Play()
end)
setBtn.MouseEnter:Connect(function()
    TweenService:Create(setBtn, TweenInfo.new(0.1), {BackgroundColor3 = ACCGLOW}):Play()
end)
setBtn.MouseLeave:Connect(function()
    TweenService:Create(setBtn, TweenInfo.new(0.1), {BackgroundColor3 = ACC}):Play()
end)

-- ============================================================
-- DRAG TOGGLE BUTTON
-- ============================================================
local dragActive, dragStart, dragStartPos = false, nil, nil

toggleBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        dragActive   = true
        dragStart    = i.Position
        dragStartPos = toggleBtn.AbsolutePosition.Y
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        dragActive = false
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragActive and (
        i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
    ) then
        local vpH   = gui.AbsoluteSize.Y
        local delta = i.Position.Y - dragStart.Y
        local newY  = math.clamp(dragStartPos + delta, 0, vpH - 96)
        toggleBtn.Position = UDim2.new(0, 0, 0, newY)
        win.Position       = UDim2.new(0, 42, 0, newY + 48 - 215)
    end
end)

print("[WLEO x NEKO] Fling v2 loaded ✓")

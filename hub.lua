-- ============================================================
--  WLEO x NEKO  |  Laser Glitch v2
--  CFrame stretch manipulation — 5 mode
--  Fix: toggle btn, drag, window open, UI redesign
-- ============================================================

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")

local LP = Players.LocalPlayer
repeat task.wait() until LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")

-- ============================================================
-- CONFIG
-- ============================================================
local Cfg = {
    Active = false,
    Mode   = "Normal",
    Scale  = 15,
    Speed  = 1,
}

local LaserConn = nil
local tick0     = tick()

local LIMBS = {
    "LeftUpperArm","LeftLowerArm","LeftHand",
    "RightUpperArm","RightLowerArm","RightHand",
    "LeftUpperLeg","LeftLowerLeg","LeftFoot",
    "RightUpperLeg","RightLowerLeg","RightFoot",
    "UpperTorso","LowerTorso","Head",
}

local origCF = {}

local function saveOriginals()
    origCF = {}
    local char = LP.Character
    if not char then return end
    for _, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then origCF[name] = part.CFrame end
    end
end

local function restoreOriginals()
    local char = LP.Character
    if not char then return end
    for _, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part and origCF[name] then
            part.CFrame = origCF[name]
        end
    end
end

-- ============================================================
-- MODE ENGINES
-- ============================================================
local function modeNormal(char, t)
    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local phase  = (i / #LIMBS) * math.pi * 2
            local offset = Vector3.new(0, math.sin(t * 3 * Cfg.Speed + phase) * Cfg.Scale, 0)
            part.CFrame  = part.CFrame + offset
        end
    end
end

local function modeBrutal(char, _t)
    for _, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local offset = Vector3.new(
                (math.random()-0.5)*Cfg.Scale*2,
                (math.random()-0.5)*Cfg.Scale*2,
                (math.random()-0.5)*Cfg.Scale*2
            )
            part.CFrame = part.CFrame + offset
            part.CFrame = part.CFrame * CFrame.Angles(
                math.random()*math.pi,
                math.random()*math.pi,
                math.random()*math.pi
            )
        end
    end
end

local function modeSpin(char, t)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local center    = root.Position
    local spinSpeed = t * Cfg.Speed * 4
    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local phase  = (i / #LIMBS) * math.pi * 2
            local radius = Cfg.Scale * 0.8
            local offset = Vector3.new(
                math.cos(spinSpeed+phase)*radius,
                math.sin(spinSpeed*0.5+phase)*(Cfg.Scale*0.3),
                math.sin(spinSpeed+phase)*radius
            )
            part.CFrame = CFrame.new(center+offset)
                        * CFrame.Angles(spinSpeed+phase, spinSpeed*0.7, 0)
        end
    end
end

local SPREAD_DIRS = {
    Vector3.new(1,0,0),  Vector3.new(-1,0,0),
    Vector3.new(0,1,0),  Vector3.new(0,-1,0),
    Vector3.new(0,0,1),  Vector3.new(0,0,-1),
    Vector3.new(1,1,0),  Vector3.new(-1,1,0),
    Vector3.new(1,-1,0), Vector3.new(-1,-1,0),
    Vector3.new(1,0,1),  Vector3.new(-1,0,1),
    Vector3.new(1,0,-1), Vector3.new(-1,0,-1),
    Vector3.new(0,1,1),
}

local function modeSpread(char, t)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local center = root.Position
    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local d     = SPREAD_DIRS[i] or Vector3.new(1,0,0)
            local pulse = math.abs(math.sin(t*Cfg.Speed*2+i))*Cfg.Scale
            part.CFrame = CFrame.new(center + d*pulse)
        end
    end
end

local function modeChaos(char, t)
    local phase = math.floor(t*0.5) % 3
    if     phase == 0 then modeBrutal(char, t)
    elseif phase == 1 then modeSpin(char, t)
    else                   modeSpread(char, t)
    end
end

-- ============================================================
-- START / STOP
-- ============================================================
local function startLaser()
    if LaserConn then LaserConn:Disconnect() end
    saveOriginals()
    pcall(function() sethiddenproperty(LP,"SimulationRadius",math.huge) end)
    pcall(function() LP.SimulationRadius = math.huge end)

    LaserConn = RunService.RenderStepped:Connect(function()
        if not Cfg.Active then return end
        local char = LP.Character
        if not char then return end
        local t = tick() - tick0
        if     Cfg.Mode == "Normal" then modeNormal(char,t)
        elseif Cfg.Mode == "Brutal" then modeBrutal(char,t)
        elseif Cfg.Mode == "Spin"   then modeSpin(char,t)
        elseif Cfg.Mode == "Spread" then modeSpread(char,t)
        elseif Cfg.Mode == "Chaos"  then modeChaos(char,t)
        end
    end)
end

local function stopLaser()
    Cfg.Active = false
    if LaserConn then LaserConn:Disconnect(); LaserConn = nil end
    restoreOriginals()
end

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    origCF = {}
    if Cfg.Active then startLaser() end
end)

-- ============================================================
-- GUI HELPERS
-- ============================================================
local gui
do
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    local old
    if ok and cg then
        old = cg:FindFirstChild("NekoLaser_v2")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoLaser_v2"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.Parent = cg
    else
        old = LP.PlayerGui:FindFirstChild("NekoLaser_v2")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoLaser_v2"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.Parent = LP.PlayerGui
    end
end

local function mkCorner(parent, rad)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, rad or 8)
    c.Parent = parent
end

local function mkStroke(parent, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(55,55,85)
    s.Thickness = th or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
end

local function mkPad(parent, t2, r, b, l)
    local p = Instance.new("UIPadding")
    p.PaddingTop    = UDim.new(0, t2 or 8)
    p.PaddingRight  = UDim.new(0, r  or 8)
    p.PaddingBottom = UDim.new(0, b  or 8)
    p.PaddingLeft   = UDim.new(0, l  or 8)
    p.Parent = parent
end

local function mkList(parent, px, dir)
    local l = Instance.new("UIListLayout")
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.FillDirection = dir or Enum.FillDirection.Vertical
    l.Padding = UDim.new(0, px or 0)
    l.Parent = parent
    return l
end

local function mkLabel(parent, props)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    for k,v in pairs(props) do lbl[k] = v end
    lbl.Parent = parent
    return lbl
end

-- ============================================================
-- PALETTE
-- ============================================================
local C = {
    bg      = Color3.fromRGB(10, 10, 18),
    panel   = Color3.fromRGB(18, 18, 30),
    row     = Color3.fromRGB(26, 26, 42),
    border  = Color3.fromRGB(48, 48, 78),
    acc     = Color3.fromRGB(108, 72, 245),
    accHi   = Color3.fromRGB(150, 110, 255),
    white   = Color3.fromRGB(255, 255, 255),
    txt     = Color3.fromRGB(220, 220, 255),
    dim     = Color3.fromRGB(110, 110, 150),
    green   = Color3.fromRGB(68, 210, 110),
    red     = Color3.fromRGB(220, 65,  65),
    orange  = Color3.fromRGB(240, 145, 50),
    yellow  = Color3.fromRGB(240, 215, 55),
    pink    = Color3.fromRGB(220, 80, 185),
    pillOff = Color3.fromRGB(42, 42, 65),
}

local MODE_COLOR = {
    Normal = C.acc,
    Brutal = C.red,
    Spin   = C.orange,
    Spread = C.green,
    Chaos  = C.pink,
}

local MODE_DESC = {
    Normal = "naik turun bergantian per limb",
    Brutal = "random total setiap frame",
    Spin   = "muter ngelilingin body",
    Spread = "menyebar ke segala arah",
    Chaos  = "ganti mode otomatis",
}

-- ============================================================
-- WINDOW STATE
-- ============================================================
local WIN_W = 310
local WIN_H = 500
local uiOpen = false

-- anchor point untuk drag (pojok kiri atas window)
local anchorX = 60
local anchorY = 80

-- ============================================================
-- DRAG LAYER (transparan, full screen, tangkap mouse saat drag)
-- ============================================================
local dragLayer = Instance.new("Frame")
dragLayer.Name = "DragLayer"
dragLayer.Size = UDim2.new(1,0,1,0)
dragLayer.BackgroundTransparency = 1
dragLayer.ZIndex = 100
dragLayer.Visible = false
dragLayer.Parent = gui

-- ============================================================
-- WINDOW
-- ============================================================
local win = Instance.new("Frame")
win.Name = "Win"
win.Size = UDim2.new(0, WIN_W, 0, WIN_H)
win.Position = UDim2.new(0, anchorX, 0, anchorY)
win.BackgroundColor3 = C.bg
win.BorderSizePixel  = 0
win.ClipsDescendants = true
win.Visible = false
win.ZIndex  = 20
win.Parent  = gui
mkCorner(win, 14)
mkStroke(win, C.border, 1)

-- ============================================================
-- HEADER (draggable)
-- ============================================================
local hdr = Instance.new("Frame")
hdr.Size = UDim2.new(1,0,0,52)
hdr.BackgroundColor3 = C.panel
hdr.BorderSizePixel  = 0
hdr.ZIndex = 21
hdr.Parent = win
mkCorner(hdr, 14)

-- patch bawah header biar ga ada gap
local hdrPatch = Instance.new("Frame")
hdrPatch.Size = UDim2.new(1,0,0,14)
hdrPatch.Position = UDim2.new(0,0,1,-14)
hdrPatch.BackgroundColor3 = C.panel
hdrPatch.BorderSizePixel  = 0
hdrPatch.ZIndex = 21
hdrPatch.Parent = hdr

-- dot decoration
local function mkDot(parent, x, col)
    local d = Instance.new("Frame")
    d.Size = UDim2.new(0,10,0,10)
    d.Position = UDim2.new(0,x,0.5,-5)
    d.BackgroundColor3 = col
    d.BorderSizePixel  = 0
    d.ZIndex = 22
    d.Parent = parent
    mkCorner(d, 5)
end
mkDot(hdr, 14, C.red)
mkDot(hdr, 28, C.yellow)
mkDot(hdr, 42, C.green)

local hdrTitle = Instance.new("TextLabel")
hdrTitle.Size = UDim2.new(1,-90,0,28)
hdrTitle.Position = UDim2.new(0,60,0,8)
hdrTitle.BackgroundTransparency = 1
hdrTitle.Text = "LASER GLITCH"
hdrTitle.TextColor3 = C.accHi
hdrTitle.Font = Enum.Font.GothamBold
hdrTitle.TextSize = 15
hdrTitle.TextXAlignment = Enum.TextXAlignment.Left
hdrTitle.ZIndex = 22
hdrTitle.Parent = hdr

local hdrSub = Instance.new("TextLabel")
hdrSub.Size = UDim2.new(1,-90,0,14)
hdrSub.Position = UDim2.new(0,60,0,32)
hdrSub.BackgroundTransparency = 1
hdrSub.Text = "WLEO x NEKO  v2"
hdrSub.TextColor3 = C.dim
hdrSub.Font = Enum.Font.Gotham
hdrSub.TextSize = 10
hdrSub.TextXAlignment = Enum.TextXAlignment.Left
hdrSub.ZIndex = 22
hdrSub.Parent = hdr

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,28,0,28)
closeBtn.Position = UDim2.new(1,-38,0,12)
closeBtn.BackgroundColor3 = Color3.fromRGB(55,25,70)
closeBtn.Text = "✕"
closeBtn.TextColor3 = C.txt
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 23
closeBtn.Parent = hdr
mkCorner(closeBtn, 7)

-- ============================================================
-- HEADER DRAG LOGIC
-- ============================================================
local hdDragging   = false
local hdDragStartM = Vector2.new()
local hdDragStartW = Vector2.new()

hdr.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        hdDragging   = true
        hdDragStartM = Vector2.new(inp.Position.X, inp.Position.Y)
        hdDragStartW = Vector2.new(win.Position.X.Offset, win.Position.Y.Offset)
        dragLayer.Visible = true
    end
end)

dragLayer.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        hdDragging = false
        dragLayer.Visible = false
    end
end)

dragLayer.InputChanged:Connect(function(inp)
    if hdDragging and (
        inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch
    ) then
        local vp  = gui.AbsoluteSize
        local dx  = inp.Position.X - hdDragStartM.X
        local dy  = inp.Position.Y - hdDragStartM.Y
        local nx  = math.clamp(hdDragStartW.X + dx, 0, vp.X - WIN_W)
        local ny  = math.clamp(hdDragStartW.Y + dy, 0, vp.Y - WIN_H)
        win.Position = UDim2.new(0, nx, 0, ny)
    end
end)

-- ============================================================
-- SCROLL CONTENT
-- ============================================================
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1,0,1,-52)
scroll.Position = UDim2.new(0,0,0,52)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3
scroll.ScrollBarImageColor3 = C.acc
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ZIndex = 21
scroll.Parent = win
mkList(scroll, 8)
mkPad(scroll, 12, 12, 16, 12)

local function mkSection(title, layoutOrder)
    local f = Instance.new("Frame")
    f.Name = title
    f.Size = UDim2.new(1,0,0,0)
    f.AutomaticSize = Enum.AutomaticSize.Y
    f.BackgroundColor3 = C.panel
    f.BorderSizePixel  = 0
    f.LayoutOrder = layoutOrder
    f.Parent = scroll
    mkCorner(f, 10)
    mkStroke(f, C.border, 1)
    mkPad(f, 12, 12, 12, 12)
    mkList(f, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,0,0,14)
    lbl.BackgroundTransparency = 1
    lbl.Text = title:upper()
    lbl.TextColor3 = C.dim
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.LayoutOrder = 0
    lbl.Parent = f
    return f
end

-- ============================================================
-- SECTION 1 — MASTER TOGGLE
-- ============================================================
local s1 = mkSection("Status", 1)

local masterRow = Instance.new("Frame")
masterRow.Size = UDim2.new(1,0,0,42)
masterRow.BackgroundColor3 = C.row
masterRow.BorderSizePixel  = 0
masterRow.LayoutOrder = 1
masterRow.Parent = s1
mkCorner(masterRow, 9)
mkStroke(masterRow, C.acc, 1)

local masterLbl = Instance.new("TextLabel")
masterLbl.Size = UDim2.new(1,-60,1,0)
masterLbl.Position = UDim2.new(0,14,0,0)
masterLbl.BackgroundTransparency = 1
masterLbl.Text = "LASER AKTIF"
masterLbl.TextColor3 = C.accHi
masterLbl.Font = Enum.Font.GothamBold
masterLbl.TextSize = 14
masterLbl.TextXAlignment = Enum.TextXAlignment.Left
masterLbl.Parent = masterRow

-- pill toggle
local pillBG = Instance.new("Frame")
pillBG.Size = UDim2.new(0,44,0,22)
pillBG.Position = UDim2.new(1,-54,0.5,-11)
pillBG.BackgroundColor3 = C.pillOff
pillBG.BorderSizePixel  = 0
pillBG.Parent = masterRow
mkCorner(pillBG, 11)

local pillKnob = Instance.new("Frame")
pillKnob.Size = UDim2.new(0,16,0,16)
pillKnob.Position = UDim2.new(0,3,0.5,-8)
pillKnob.BackgroundColor3 = C.white
pillKnob.BorderSizePixel  = 0
pillKnob.Parent = pillBG
mkCorner(pillKnob, 8)

local pillHit = Instance.new("TextButton")
pillHit.Size = UDim2.new(1,0,1,0)
pillHit.BackgroundTransparency = 1
pillHit.Text = ""
pillHit.Parent = masterRow

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1,0,0,16)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "⬤  OFF"
statusLbl.TextColor3 = C.dim
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.LayoutOrder = 2
statusLbl.Parent = s1

local function updateMasterUI()
    TweenService:Create(pillBG, TweenInfo.new(0.18), {
        BackgroundColor3 = Cfg.Active and C.acc or C.pillOff
    }):Play()
    TweenService:Create(pillKnob, TweenInfo.new(0.18), {
        Position = Cfg.Active
            and UDim2.new(1,-19,0.5,-8)
            or  UDim2.new(0,3,0.5,-8)
    }):Play()
    if Cfg.Active then
        statusLbl.Text      = "⬤  ON  —  " .. Cfg.Mode
        statusLbl.TextColor3 = C.green
        mkStroke(masterRow, C.green, 1)
    else
        statusLbl.Text      = "⬤  OFF"
        statusLbl.TextColor3 = C.dim
        mkStroke(masterRow, C.acc, 1)
    end
end

pillHit.MouseButton1Click:Connect(function()
    Cfg.Active = not Cfg.Active
    if Cfg.Active then startLaser() else stopLaser() end
    updateMasterUI()
end)

-- ============================================================
-- SECTION 2 — MODE
-- ============================================================
local s2 = mkSection("Mode", 2)

local modeDescLbl = Instance.new("TextLabel")
modeDescLbl.Size = UDim2.new(1,0,0,14)
modeDescLbl.BackgroundTransparency = 1
modeDescLbl.Text = MODE_DESC[Cfg.Mode]
modeDescLbl.TextColor3 = C.accHi
modeDescLbl.Font = Enum.Font.Gotham
modeDescLbl.TextSize = 11
modeDescLbl.TextXAlignment = Enum.TextXAlignment.Left
modeDescLbl.LayoutOrder = 1
modeDescLbl.Parent = s2

-- mode grid: 2 baris manual, tiap baris pake HorizontalList
-- row1: Normal, Brutal, Spin  |  row2: Spread, Chaos
local MODES = {"Normal","Brutal","Spin","Spread","Chaos"}
local modeBtns = {}

local function selectMode(name)
    Cfg.Mode = name
    modeDescLbl.Text = MODE_DESC[name]
    modeDescLbl.TextColor3 = MODE_COLOR[name]
    if Cfg.Active then
        statusLbl.Text = "⬤  ON  —  " .. name
    end
    for mname, mb in pairs(modeBtns) do
        local sel = mname == name
        TweenService:Create(mb, TweenInfo.new(0.14), {
            BackgroundColor3 = sel and MODE_COLOR[name] or C.row
        }):Play()
        mb.TextColor3 = sel and C.white or C.dim
    end
end

local modeGrid = Instance.new("Frame")
modeGrid.Size = UDim2.new(1,0,0,84)
modeGrid.BackgroundTransparency = 1
modeGrid.LayoutOrder = 2
modeGrid.Parent = s2
mkList(modeGrid, 4)

-- baris 1: 3 tombol (Normal, Brutal, Spin)
local mRow1 = Instance.new("Frame")
mRow1.Size = UDim2.new(1,0,0,38)
mRow1.BackgroundTransparency = 1
mRow1.LayoutOrder = 1
mRow1.Parent = modeGrid
local mR1L = Instance.new("UIListLayout")
mR1L.FillDirection = Enum.FillDirection.Horizontal
mR1L.SortOrder = Enum.SortOrder.LayoutOrder
mR1L.Padding = UDim.new(0,4)
mR1L.Parent = mRow1

-- baris 2: 2 tombol (Spread, Chaos)
local mRow2 = Instance.new("Frame")
mRow2.Size = UDim2.new(1,0,0,38)
mRow2.BackgroundTransparency = 1
mRow2.LayoutOrder = 2
mRow2.Parent = modeGrid
local mR2L = Instance.new("UIListLayout")
mR2L.FillDirection = Enum.FillDirection.Horizontal
mR2L.SortOrder = Enum.SortOrder.LayoutOrder
mR2L.Padding = UDim.new(0,4)
mR2L.Parent = mRow2

local modeRows = {mRow1, mRow1, mRow1, mRow2, mRow2}
-- lebar: row1 tiap btn 1/3, row2 tiap btn 1/2
local modeBtnW = {
    UDim2.new(1/3,-3,1,0), UDim2.new(1/3,-3,1,0), UDim2.new(1/3,-3,1,0),
    UDim2.new(0.5,-2,1,0), UDim2.new(0.5,-2,1,0),
}

for i, modeName in ipairs(MODES) do
    local mb = Instance.new("TextButton")
    mb.Name = modeName
    mb.Size = modeBtnW[i]
    mb.BackgroundColor3 = modeName == Cfg.Mode and MODE_COLOR[modeName] or C.row
    mb.Text = modeName
    mb.TextColor3 = modeName == Cfg.Mode and C.white or C.dim
    mb.Font = Enum.Font.GothamBold
    mb.TextSize = 13
    mb.AutoButtonColor = false
    mb.LayoutOrder = i
    mb.Parent = modeRows[i]
    mkCorner(mb, 8)
    modeBtns[modeName] = mb
    mb.MouseButton1Click:Connect(function() selectMode(modeName) end)
end

-- ============================================================
-- SLIDER FACTORY
-- ============================================================
local function mkSlider(parent, cfg)
    -- cfg: { min, max, value, color, layoutOrder, onChange }

    local numLbl = Instance.new("TextLabel")
    numLbl.Size = UDim2.new(1,0,0,34)
    numLbl.BackgroundColor3 = C.row
    numLbl.Text = tostring(cfg.value)
    numLbl.TextColor3 = cfg.color
    numLbl.Font = Enum.Font.GothamBold
    numLbl.TextSize = 20
    numLbl.LayoutOrder = cfg.layoutOrder or 1
    numLbl.Parent = parent
    mkCorner(numLbl, 8)
    mkStroke(numLbl, C.border, 1)

    local trackBG = Instance.new("Frame")
    trackBG.Size = UDim2.new(1,0,0,24)
    trackBG.BackgroundColor3 = C.row
    trackBG.BorderSizePixel  = 0
    trackBG.LayoutOrder = (cfg.layoutOrder or 1) + 1
    trackBG.Parent = parent
    mkCorner(trackBG, 6)

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1,-20,0,4)
    track.Position = UDim2.new(0,10,0.5,-2)
    track.BackgroundColor3 = C.pillOff
    track.BorderSizePixel  = 0
    track.Parent = trackBG
    mkCorner(track, 2)

    local fill = Instance.new("Frame")
    local ratio0 = (cfg.value - cfg.min) / (cfg.max - cfg.min)
    fill.Size = UDim2.new(ratio0,0,1,0)
    fill.BackgroundColor3 = cfg.color
    fill.BorderSizePixel  = 0
    fill.Parent = track
    mkCorner(fill, 2)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0,14,0,14)
    knob.Position = UDim2.new(ratio0,-7,0.5,-7)
    knob.BackgroundColor3 = C.white
    knob.BorderSizePixel  = 0
    knob.Parent = track
    mkCorner(knob, 7)

    local function applyVal(raw)
        local v = math.clamp(math.floor(raw), cfg.min, cfg.max)
        local r = (v - cfg.min) / (cfg.max - cfg.min)
        numLbl.Text = tostring(v)
        fill.Size = UDim2.new(r,0,1,0)
        knob.Position = UDim2.new(r,-7,0.5,-7)
        if cfg.onChange then cfg.onChange(v) end
    end

    local sliderDrag = false

    local function onInput(inp)
        local abs = track.AbsolutePosition
        local sz  = track.AbsoluteSize
        local r   = math.clamp((inp.Position.X - abs.X) / sz.X, 0, 1)
        local v   = cfg.min + r * (cfg.max - cfg.min)
        applyVal(v)
    end

    trackBG.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            sliderDrag = true
            onInput(inp)
        end
    end)

    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            sliderDrag = false
        end
    end)

    UserInputService.InputChanged:Connect(function(inp)
        if sliderDrag and (
            inp.UserInputType == Enum.UserInputType.MouseMovement
            or inp.UserInputType == Enum.UserInputType.Touch
        ) then
            onInput(inp)
        end
    end)

    return applyVal
end

-- ============================================================
-- SECTION 3 — SCALE
-- ============================================================
local s3 = mkSection("Scale", 3)

local scaleSublbl = Instance.new("TextLabel")
scaleSublbl.Size = UDim2.new(1,0,0,13)
scaleSublbl.BackgroundTransparency = 1
scaleSublbl.Text = "seberapa panjang stretch (1–100)"
scaleSublbl.TextColor3 = C.dim
scaleSublbl.Font = Enum.Font.Gotham
scaleSublbl.TextSize = 10
scaleSublbl.TextXAlignment = Enum.TextXAlignment.Left
scaleSublbl.LayoutOrder = 1
scaleSublbl.Parent = s3

local applyScale = mkSlider(s3, {
    min = 1, max = 100, value = Cfg.Scale,
    color = C.accHi, layoutOrder = 2,
    onChange = function(v)
        Cfg.Scale = v
    end,
})

-- preset buttons
local scalePresetRow = Instance.new("Frame")
scalePresetRow.Size = UDim2.new(1,0,0,26)
scalePresetRow.BackgroundTransparency = 1
scalePresetRow.LayoutOrder = 4
scalePresetRow.Parent = s3
mkList(scalePresetRow, 4, Enum.FillDirection.Horizontal)

for _, pdata in ipairs({{"S",10},{"M",25},{"L",50},{"XL",100}}) do
    local pb = Instance.new("TextButton")
    pb.Size = UDim2.new(0.25,-4,1,0)
    pb.BackgroundColor3 = C.row
    pb.Text = pdata[1]
    pb.TextColor3 = C.dim
    pb.Font = Enum.Font.GothamBold
    pb.TextSize = 11
    pb.AutoButtonColor = false
    pb.Parent = scalePresetRow
    mkCorner(pb, 6)
    pb.MouseButton1Click:Connect(function()
        applyScale(pdata[2])
        for _, sib in ipairs(scalePresetRow:GetChildren()) do
            if sib:IsA("TextButton") then
                sib.BackgroundColor3 = C.row
                sib.TextColor3 = C.dim
            end
        end
        pb.BackgroundColor3 = C.acc
        pb.TextColor3 = C.white
    end)
end

-- ============================================================
-- SECTION 4 — SPEED
-- ============================================================
local s4 = mkSection("Speed", 4)

local speedSublbl = Instance.new("TextLabel")
speedSublbl.Size = UDim2.new(1,0,0,13)
speedSublbl.BackgroundTransparency = 1
speedSublbl.Text = "kecepatan animasi (1–10)"
speedSublbl.TextColor3 = C.dim
speedSublbl.Font = Enum.Font.Gotham
speedSublbl.TextSize = 10
speedSublbl.TextXAlignment = Enum.TextXAlignment.Left
speedSublbl.LayoutOrder = 1
speedSublbl.Parent = s4

mkSlider(s4, {
    min = 1, max = 10, value = Cfg.Speed,
    color = C.yellow, layoutOrder = 2,
    onChange = function(v)
        Cfg.Speed = v
    end,
})

-- ============================================================
-- SIDE TOGGLE BUTTON
-- ============================================================
local sideBtn = Instance.new("TextButton")
sideBtn.Name = "SideBtn"
sideBtn.Size = UDim2.new(0, 36, 0, 80)
sideBtn.Position = UDim2.new(0, anchorX - 36, 0, anchorY + 10)
sideBtn.BackgroundColor3 = C.acc
sideBtn.Text = ""
sideBtn.AutoButtonColor = false
sideBtn.ZIndex = 19
sideBtn.Parent = gui
mkCorner(sideBtn, 10)

local sideBtnIco = Instance.new("TextLabel")
sideBtnIco.Size = UDim2.new(1,0,0.6,0)
sideBtnIco.Position = UDim2.new(0,0,0,4)
sideBtnIco.BackgroundTransparency = 1
sideBtnIco.Text = "⚡"
sideBtnIco.TextColor3 = C.white
sideBtnIco.Font = Enum.Font.GothamBold
sideBtnIco.TextSize = 18
sideBtnIco.ZIndex = 20
sideBtnIco.Parent = sideBtn

local sideBtnLbl = Instance.new("TextLabel")
sideBtnLbl.Size = UDim2.new(1,0,0.4,0)
sideBtnLbl.Position = UDim2.new(0,0,0.6,0)
sideBtnLbl.BackgroundTransparency = 1
sideBtnLbl.Text = "LSR"
sideBtnLbl.TextColor3 = C.white
sideBtnLbl.Font = Enum.Font.GothamBold
sideBtnLbl.TextSize = 10
sideBtnLbl.ZIndex = 20
sideBtnLbl.Parent = sideBtn

-- ============================================================
-- OPEN / CLOSE WINDOW
-- ============================================================
local function syncSideBtnPos()
    local wp = win.Position
    sideBtn.Position = UDim2.new(0, wp.X.Offset - 40, 0, wp.Y.Offset + 10)
end

local function setOpen(v)
    uiOpen = v
    if v then
        win.Size = UDim2.new(0, 0, 0, WIN_H)
        win.Visible = true
        TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, WIN_W, 0, WIN_H)
        }):Play()
        sideBtn.BackgroundColor3 = C.accHi
    else
        TweenService:Create(win, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 0, WIN_H)
        }):Play()
        task.delay(0.2, function() win.Visible = false end)
        sideBtn.BackgroundColor3 = C.acc
    end
end

sideBtn.MouseButton1Click:Connect(function()
    setOpen(not uiOpen)
end)

closeBtn.MouseButton1Click:Connect(function()
    setOpen(false)
end)

-- update posisi side btn saat window di-drag
local _origDragChanged = dragLayer.InputChanged
dragLayer:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncSideBtnPos)

-- hook ke drag movement supaya sideBtn ikut
local _origChanged = UserInputService.InputChanged
UserInputService.InputChanged:Connect(function(inp)
    if hdDragging and (
        inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch
    ) then
        syncSideBtnPos()
    end
end)

-- hover effect side btn
sideBtn.MouseEnter:Connect(function()
    TweenService:Create(sideBtn, TweenInfo.new(0.12), {BackgroundColor3 = C.accHi}):Play()
end)
sideBtn.MouseLeave:Connect(function()
    if not uiOpen then
        TweenService:Create(sideBtn, TweenInfo.new(0.12), {BackgroundColor3 = C.acc}):Play()
    end
end)

closeBtn.MouseEnter:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.1), {BackgroundColor3 = C.red}):Play()
end)
closeBtn.MouseLeave:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(55,25,70)}):Play()
end)

-- init posisi
syncSideBtnPos()

print("[WLEO x NEKO] Laser Glitch v2 loaded ✓  |  5 mode siap")

-- // WLEO x NEKO | Laser Glitch v1
-- // CFrame stretch manipulation — keliatan aneh + lag di orang lain
-- // Mode: Normal, Brutal, Spin, Spread, Chaos
-- // Execute langsung

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")

local LP = Players.LocalPlayer
repeat task.wait() until LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")

-- ============================================================
-- STATE
-- ============================================================
local Cfg = {
    Active  = false,
    Mode    = "Normal",   -- Normal | Brutal | Spin | Spread | Chaos
    Scale   = 15,         -- seberapa panjang stretch
    Speed   = 1,          -- kecepatan animasi
}

local LaserConn = nil
local tick0     = tick()

-- bagian tubuh yang di-stretch
local LIMBS = {
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
    "UpperTorso", "LowerTorso", "Head",
}

-- simpan CFrame asli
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

-- helper: stretch satu part ke arah tertentu sebesar scale
local function stretchPart(part, dir, scale, rot)
    if not part then return end
    local base = part.CFrame
    local offset = dir * scale * math.abs(math.sin(tick() * Cfg.Speed * 2 + math.random()))
    part.CFrame = CFrame.new(base.Position + offset) * (rot or CFrame.Angles(0,0,0))
end

local function modeNormal(char, t)
    -- semua limb memanjang ke atas bawah bergantian
    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local phase = (i / #LIMBS) * math.pi * 2
            local offset = Vector3.new(0, math.sin(t * 3 + phase) * Cfg.Scale, 0)
            part.CFrame = part.CFrame + offset
        end
    end
end

local function modeBrutal(char, t)
    -- stretch maksimal ke segala arah random tiap frame
    for _, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local offset = Vector3.new(
                (math.random() - 0.5) * Cfg.Scale * 2,
                (math.random() - 0.5) * Cfg.Scale * 2,
                (math.random() - 0.5) * Cfg.Scale * 2
            )
            part.CFrame = part.CFrame + offset
            part.CFrame = part.CFrame * CFrame.Angles(
                math.random() * math.pi,
                math.random() * math.pi,
                math.random() * math.pi
            )
        end
    end
end

local function modeSpin(char, t)
    -- semua limb muter ngelilingin center karakter kayak baling-baling
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local center = root.Position
    local spinSpeed = t * Cfg.Speed * 4

    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local phase = (i / #LIMBS) * math.pi * 2
            local radius = Cfg.Scale * 0.8
            local offset = Vector3.new(
                math.cos(spinSpeed + phase) * radius,
                math.sin(spinSpeed * 0.5 + phase) * (Cfg.Scale * 0.3),
                math.sin(spinSpeed + phase) * radius
            )
            part.CFrame = CFrame.new(center + offset) * CFrame.Angles(
                spinSpeed + phase, spinSpeed * 0.7, 0
            )
        end
    end
end

local function modeSpread(char, t)
    -- tiap limb memanjang ke arah yang berbeda-beda (kayak bintang laut)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local center = root.Position

    local directions = {
        Vector3.new(1,0,0), Vector3.new(-1,0,0),
        Vector3.new(0,1,0), Vector3.new(0,-1,0),
        Vector3.new(0,0,1), Vector3.new(0,0,-1),
        Vector3.new(1,1,0), Vector3.new(-1,1,0),
        Vector3.new(1,-1,0),Vector3.new(-1,-1,0),
        Vector3.new(1,0,1), Vector3.new(-1,0,1),
        Vector3.new(1,0,-1),Vector3.new(-1,0,-1),
        Vector3.new(0,1,1),
    }

    for i, name in ipairs(LIMBS) do
        local part = char:FindFirstChild(name)
        if part then
            local d = directions[i] or Vector3.new(1,0,0)
            local pulse = math.abs(math.sin(t * Cfg.Speed * 2 + i)) * Cfg.Scale
            part.CFrame = CFrame.new(center + d * pulse)
        end
    end
end

local function modeChaos(char, t)
    -- gabungan semua mode, berganti tiap beberapa detik
    local phase = math.floor(t * 0.5) % 3
    if phase == 0 then
        modeBrutal(char, t)
    elseif phase == 1 then
        modeSpin(char, t)
    else
        modeSpread(char, t)
    end
end

-- ============================================================
-- START / STOP
-- ============================================================
local function startLaser()
    if LaserConn then LaserConn:Disconnect() end
    saveOriginals()

    -- bypass physics sim agar CFrame bisa diset tiap frame
    pcall(function() sethiddenproperty(LP, "SimulationRadius", math.huge) end)
    pcall(function() LP.SimulationRadius = math.huge end)

    LaserConn = RunService.RenderStepped:Connect(function()
        local char = LP.Character
        if not char then return end
        if not Cfg.Active then return end

        local t = tick() - tick0

        if Cfg.Mode == "Normal"  then modeNormal(char, t)
        elseif Cfg.Mode == "Brutal"  then modeBrutal(char, t)
        elseif Cfg.Mode == "Spin"    then modeSpin(char, t)
        elseif Cfg.Mode == "Spread"  then modeSpread(char, t)
        elseif Cfg.Mode == "Chaos"   then modeChaos(char, t)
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
-- GUI
-- ============================================================
local gui
do
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then
        local old = cg:FindFirstChild("NekoLaser")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoLaser"; gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true; gui.Parent = cg
    else
        local old = LP.PlayerGui:FindFirstChild("NekoLaser")
        if old then old:Destroy() end
        gui = Instance.new("ScreenGui")
        gui.Name = "NekoLaser"; gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true; gui.Parent = LP.PlayerGui
    end
end

local function corner(o,r) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 8);c.Parent=o end
local function stroke(o,col,th) local s=Instance.new("UIStroke");s.Color=col or Color3.fromRGB(60,60,90);s.Thickness=th or 1;s.Parent=o end
local function pad(o,t,r,b,l)
    local p=Instance.new("UIPadding")
    p.PaddingTop=UDim.new(0,t or 8);p.PaddingRight=UDim.new(0,r or 8)
    p.PaddingBottom=UDim.new(0,b or 8);p.PaddingLeft=UDim.new(0,l or 8);p.Parent=o
end
local function ll(o,px)
    local l=Instance.new("UIListLayout");l.SortOrder=Enum.SortOrder.LayoutOrder
    l.Padding=UDim.new(0,px or 0);l.Parent=o;return l
end

local BG      = Color3.fromRGB(12,12,20)
local PANEL   = Color3.fromRGB(20,20,32)
local ACC     = Color3.fromRGB(110,75,240)
local ACCGLOW = Color3.fromRGB(160,120,255)
local TXT     = Color3.fromRGB(225,225,255)
local TXTDIM  = Color3.fromRGB(120,120,160)
local GREEN   = Color3.fromRGB(70,210,110)
local RED     = Color3.fromRGB(215,65,65)
local ORANGE  = Color3.fromRGB(240,140,50)
local YELLOW  = Color3.fromRGB(240,210,50)
local PINK    = Color3.fromRGB(220,80,180)
local BORDER  = Color3.fromRGB(45,45,75)
local ROWBG   = Color3.fromRGB(28,28,46)
local PILLOFF = Color3.fromRGB(45,45,68)
local WHITE   = Color3.fromRGB(255,255,255)

local MODE_COLOR = {
    Normal = ACC,
    Brutal = RED,
    Spin   = ORANGE,
    Spread = GREEN,
    Chaos  = PINK,
}
local MODE_DESC = {
    Normal = "naik turun bergantian",
    Brutal = "random total tiap frame",
    Spin   = "muter ngelilingin body",
    Spread = "menyebar ke segala arah",
    Chaos  = "ganti mode otomatis",
}

-- TOGGLE BTN
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleBtn"
toggleBtn.Size = UDim2.new(0,38,0,96)
toggleBtn.Position = UDim2.new(0,0,0.5,-48)
toggleBtn.BackgroundColor3 = ACC
toggleBtn.BorderSizePixel = 0; toggleBtn.Text = ""
toggleBtn.AutoButtonColor = false; toggleBtn.ZIndex = 20; toggleBtn.Parent = gui
corner(toggleBtn, 10)

local toggleIco = Instance.new("TextLabel")
toggleIco.Size = UDim2.new(1,0,1,0); toggleIco.BackgroundTransparency = 1
toggleIco.Text = "⚡\nLSR"; toggleIco.TextColor3 = WHITE
toggleIco.Font = Enum.Font.GothamBold; toggleIco.TextSize = 11
toggleIco.TextWrapped = true; toggleIco.ZIndex = 21; toggleIco.Parent = toggleBtn

-- WINDOW
local win = Instance.new("Frame")
win.Name = "Win"; win.Size = UDim2.new(0,300,0,460)
win.Position = UDim2.new(0,42,0.5,-230)
win.BackgroundColor3 = BG; win.BorderSizePixel = 0
win.ClipsDescendants = true; win.Visible = false
win.ZIndex = 10; win.Parent = gui
corner(win, 12); stroke(win, BORDER, 1)

-- HEADER
local hdr = Instance.new("Frame")
hdr.Size = UDim2.new(1,0,0,46); hdr.BackgroundColor3 = PANEL
hdr.BorderSizePixel = 0; hdr.ZIndex = 11; hdr.Parent = win
corner(hdr, 12)

local hdrFix = Instance.new("Frame")
hdrFix.Size = UDim2.new(1,0,0,12); hdrFix.Position = UDim2.new(0,0,1,-12)
hdrFix.BackgroundColor3 = PANEL; hdrFix.BorderSizePixel = 0; hdrFix.ZIndex = 11; hdrFix.Parent = hdr

local hdrTitle = Instance.new("TextLabel")
hdrTitle.Size = UDim2.new(1,-50,0,26); hdrTitle.Position = UDim2.new(0,14,0,8)
hdrTitle.BackgroundTransparency = 1; hdrTitle.Text = "⚡  LASER GLITCH"
hdrTitle.TextColor3 = ACCGLOW; hdrTitle.Font = Enum.Font.GothamBold
hdrTitle.TextSize = 15; hdrTitle.TextXAlignment = Enum.TextXAlignment.Left
hdrTitle.ZIndex = 12; hdrTitle.Parent = hdr

local hdrSub = Instance.new("TextLabel")
hdrSub.Size = UDim2.new(1,-50,0,14); hdrSub.Position = UDim2.new(0,14,0,28)
hdrSub.BackgroundTransparency = 1; hdrSub.Text = "WLEO x NEKO  |  CFrame Stretch"
hdrSub.TextColor3 = TXTDIM; hdrSub.Font = Enum.Font.Gotham; hdrSub.TextSize = 10
hdrSub.TextXAlignment = Enum.TextXAlignment.Left; hdrSub.ZIndex = 12; hdrSub.Parent = hdr

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,26,0,26); closeBtn.Position = UDim2.new(1,-34,0,10)
closeBtn.BackgroundColor3 = Color3.fromRGB(50,25,65)
closeBtn.Text = "✕"; closeBtn.TextColor3 = TXT
closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 12
closeBtn.AutoButtonColor = false; closeBtn.ZIndex = 13; closeBtn.Parent = hdr
corner(closeBtn, 6)

-- SCROLL
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1,0,1,-46); scroll.Position = UDim2.new(0,0,0,46)
scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3; scroll.ScrollBarImageColor3 = ACC
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ZIndex = 11; scroll.Parent = win
ll(scroll, 6); pad(scroll, 10,10,16,10)

local function section(title, order)
    local f = Instance.new("Frame")
    f.Name = title; f.Size = UDim2.new(1,0,0,0)
    f.AutomaticSize = Enum.AutomaticSize.Y
    f.BackgroundColor3 = PANEL; f.BorderSizePixel = 0
    f.LayoutOrder = order; f.Parent = scroll
    corner(f,8); stroke(f, BORDER, 1); pad(f,10,10,10,10); ll(f,6)
    return f
end

-- ============================================================
-- SECTION 1 — MASTER TOGGLE
-- ============================================================
local s1 = section("Master", 1)

local masterRow = Instance.new("Frame")
masterRow.Size = UDim2.new(1,0,0,38)
masterRow.BackgroundColor3 = Color3.fromRGB(28,18,52)
masterRow.BorderSizePixel = 0; masterRow.LayoutOrder = 1; masterRow.Parent = s1
corner(masterRow, 8); stroke(masterRow, ACC, 1)

local masterLbl = Instance.new("TextLabel")
masterLbl.Size = UDim2.new(1,-58,1,0); masterLbl.Position = UDim2.new(0,12,0,0)
masterLbl.BackgroundTransparency = 1; masterLbl.Text = "⚡  LASER AKTIF"
masterLbl.TextColor3 = ACCGLOW; masterLbl.Font = Enum.Font.GothamBold
masterLbl.TextSize = 14; masterLbl.TextXAlignment = Enum.TextXAlignment.Left
masterLbl.Parent = masterRow

local mPillBG = Instance.new("Frame")
mPillBG.Size = UDim2.new(0,42,0,20); mPillBG.Position = UDim2.new(1,-52,0.5,-10)
mPillBG.BackgroundColor3 = PILLOFF; mPillBG.BorderSizePixel = 0; mPillBG.Parent = masterRow
corner(mPillBG, 10)

local mKnob = Instance.new("Frame")
mKnob.Size = UDim2.new(0,14,0,14); mKnob.Position = UDim2.new(0,3,0.5,-7)
mKnob.BackgroundColor3 = WHITE; mKnob.BorderSizePixel = 0; mKnob.Parent = mPillBG
corner(mKnob, 7)

local mHit = Instance.new("TextButton")
mHit.Size = UDim2.new(1,0,1,0); mHit.BackgroundTransparency = 1; mHit.Text = ""; mHit.Parent = masterRow

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1,0,0,16); statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Status: OFF"; statusLbl.TextColor3 = TXTDIM
statusLbl.Font = Enum.Font.Gotham; statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.LayoutOrder = 2; statusLbl.Parent = s1

mHit.MouseButton1Click:Connect(function()
    Cfg.Active = not Cfg.Active
    TweenService:Create(mPillBG, TweenInfo.new(0.18), {
        BackgroundColor3 = Cfg.Active and ACC or PILLOFF
    }):Play()
    TweenService:Create(mKnob, TweenInfo.new(0.18), {
        Position = Cfg.Active and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)
    }):Play()
    if Cfg.Active then
        startLaser()
        statusLbl.Text = "Status: ON — mode " .. Cfg.Mode
        statusLbl.TextColor3 = GREEN
    else
        stopLaser()
        statusLbl.Text = "Status: OFF"
        statusLbl.TextColor3 = TXTDIM
    end
end)

-- ============================================================
-- SECTION 2 — MODE SELECTOR
-- ============================================================
local s2 = section("Mode", 2)

local modeTitleLbl = Instance.new("TextLabel")
modeTitleLbl.Size = UDim2.new(1,0,0,16); modeTitleLbl.BackgroundTransparency = 1
modeTitleLbl.Text = "MODE"; modeTitleLbl.TextColor3 = TXTDIM
modeTitleLbl.Font = Enum.Font.GothamBold; modeTitleLbl.TextSize = 10
modeTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
modeTitleLbl.LayoutOrder = 1; modeTitleLbl.Parent = s2

local modeDescLbl = Instance.new("TextLabel")
modeDescLbl.Size = UDim2.new(1,0,0,14); modeDescLbl.BackgroundTransparency = 1
modeDescLbl.Text = MODE_DESC[Cfg.Mode]; modeDescLbl.TextColor3 = ACCGLOW
modeDescLbl.Font = Enum.Font.Gotham; modeDescLbl.TextSize = 11
modeDescLbl.TextXAlignment = Enum.TextXAlignment.Left
modeDescLbl.LayoutOrder = 2; modeDescLbl.Parent = s2

local modeGrid = Instance.new("Frame")
modeGrid.Size = UDim2.new(1,0,0,0); modeGrid.AutomaticSize = Enum.AutomaticSize.Y
modeGrid.BackgroundTransparency = 1; modeGrid.LayoutOrder = 3; modeGrid.Parent = s2

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0.5,-4,0,38)
gridLayout.CellPaddingSize = UDim2.new(0,4,0,4)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = modeGrid

local MODES = {"Normal", "Brutal", "Spin", "Spread", "Chaos"}
local modeBtns = {}

local function selectMode(name)
    Cfg.Mode = name
    modeDescLbl.Text = MODE_DESC[name]
    modeDescLbl.TextColor3 = MODE_COLOR[name]
    if Cfg.Active then
        statusLbl.Text = "Status: ON — mode " .. name
    end
    for _, mb in pairs(modeBtns) do
        local isSelected = mb.Name == name
        mb.BackgroundColor3 = isSelected and MODE_COLOR[name] or ROWBG
        mb.TextColor3 = isSelected and WHITE or TXTDIM
    end
end

for i, modeName in ipairs(MODES) do
    local mb = Instance.new("TextButton")
    mb.Name = modeName
    mb.Size = UDim2.new(0,0,0,0)   -- diatur UIGridLayout
    mb.BackgroundColor3 = modeName == Cfg.Mode and MODE_COLOR[modeName] or ROWBG
    mb.Text = modeName
    mb.TextColor3 = modeName == Cfg.Mode and WHITE or TXTDIM
    mb.Font = Enum.Font.GothamBold; mb.TextSize = 13
    mb.AutoButtonColor = false; mb.LayoutOrder = i; mb.Parent = modeGrid
    corner(mb, 7)
    modeBtns[modeName] = mb
    mb.MouseButton1Click:Connect(function() selectMode(modeName) end)
end

-- fix grid height
local function updateGridHeight()
    local rows = math.ceil(#MODES / 2)
    modeGrid.Size = UDim2.new(1,0,0, rows * 38 + (rows-1) * 4)
end
updateGridHeight()

-- ============================================================
-- SECTION 3 — SCALE (seberapa panjang stretch)
-- ============================================================
local s3 = section("Scale", 3)

local scaleTitleLbl = Instance.new("TextLabel")
scaleTitleLbl.Size = UDim2.new(1,0,0,16); scaleTitleLbl.BackgroundTransparency = 1
scaleTitleLbl.Text = "SCALE (panjang stretch)"; scaleTitleLbl.TextColor3 = TXTDIM
scaleTitleLbl.Font = Enum.Font.GothamBold; scaleTitleLbl.TextSize = 10
scaleTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
scaleTitleLbl.LayoutOrder = 1; scaleTitleLbl.Parent = s3

local scaleNum = Instance.new("TextLabel")
scaleNum.Size = UDim2.new(1,0,0,36); scaleNum.BackgroundColor3 = ROWBG
scaleNum.Text = tostring(Cfg.Scale); scaleNum.TextColor3 = ACCGLOW
scaleNum.Font = Enum.Font.GothamBold; scaleNum.TextSize = 22
scaleNum.LayoutOrder = 2; scaleNum.Parent = s3
corner(scaleNum, 7); stroke(scaleNum, BORDER, 1)

local scaleWrap = Instance.new("Frame")
scaleWrap.Size = UDim2.new(1,0,0,22); scaleWrap.BackgroundColor3 = ROWBG
scaleWrap.BorderSizePixel = 0; scaleWrap.LayoutOrder = 3; scaleWrap.Parent = s3
corner(scaleWrap, 6)

local scaleTrack = Instance.new("Frame")
scaleTrack.Size = UDim2.new(1,-20,0,4); scaleTrack.Position = UDim2.new(0,10,0.5,-2)
scaleTrack.BackgroundColor3 = PILLOFF; scaleTrack.BorderSizePixel = 0; scaleTrack.Parent = scaleWrap
corner(scaleTrack, 2)

local scaleFill = Instance.new("Frame")
scaleFill.Size = UDim2.new(Cfg.Scale/100,0,1,0)
scaleFill.BackgroundColor3 = ACC; scaleFill.BorderSizePixel = 0; scaleFill.Parent = scaleTrack
corner(scaleFill, 2)

local scaleKnob = Instance.new("Frame")
scaleKnob.Size = UDim2.new(0,14,0,14)
scaleKnob.Position = UDim2.new(Cfg.Scale/100,-7,0.5,-7)
scaleKnob.BackgroundColor3 = WHITE; scaleKnob.BorderSizePixel = 0; scaleKnob.Parent = scaleTrack
corner(scaleKnob, 7)

local scaleRow2 = Instance.new("Frame")
scaleRow2.Size = UDim2.new(1,0,0,14); scaleRow2.BackgroundTransparency = 1
scaleRow2.LayoutOrder = 4; scaleRow2.Parent = s3

local sMin = Instance.new("TextLabel"); sMin.Size=UDim2.new(0.5,0,1,0); sMin.BackgroundTransparency=1
sMin.Text="1"; sMin.TextColor3=TXTDIM; sMin.Font=Enum.Font.Gotham; sMin.TextSize=10
sMin.TextXAlignment=Enum.TextXAlignment.Left; sMin.Parent=scaleRow2

local sMax = Instance.new("TextLabel"); sMax.Size=UDim2.new(0.5,0,1,0); sMax.Position=UDim2.new(0.5,0,0,0)
sMax.BackgroundTransparency=1; sMax.Text="100"; sMax.TextColor3=TXTDIM; sMax.Font=Enum.Font.Gotham
sMax.TextSize=10; sMax.TextXAlignment=Enum.TextXAlignment.Right; sMax.Parent=scaleRow2

local function applyScale(v)
    v = math.clamp(tonumber(v) or Cfg.Scale, 1, 100)
    Cfg.Scale = v
    scaleNum.Text = tostring(v)
    local r = v / 100
    scaleFill.Size = UDim2.new(r,0,1,0)
    scaleKnob.Position = UDim2.new(r,-7,0.5,-7)
    local c = r < 0.33 and GREEN or (r < 0.66 and ORANGE or RED)
    scaleFill.BackgroundColor3 = c
end

-- scale preset row
local scalePRow = Instance.new("Frame")
scalePRow.Size = UDim2.new(1,0,0,26); scalePRow.BackgroundTransparency = 1
scalePRow.LayoutOrder = 5; scalePRow.Parent = s3
local scalePLayout = Instance.new("UIListLayout")
scalePLayout.FillDirection = Enum.FillDirection.Horizontal
scalePLayout.SortOrder = Enum.SortOrder.LayoutOrder
scalePLayout.Padding = UDim.new(0,4); scalePLayout.Parent = scalePRow

local scalePresets = {{"S", 10}, {"M", 25}, {"L", 50}, {"XL", 100}}
for i, pData in ipairs(scalePresets) do
    local pb = Instance.new("TextButton")
    pb.Size = UDim2.new(0.25,-4,1,0)
    pb.BackgroundColor3 = ROWBG; pb.Text = pData[1]
    pb.TextColor3 = TXTDIM; pb.Font = Enum.Font.GothamBold
    pb.TextSize = 11; pb.AutoButtonColor = false
    pb.LayoutOrder = i; pb.Parent = scalePRow
    corner(pb, 5)
    pb.MouseButton1Click:Connect(function()
        applyScale(pData[2])
        for _, c2 in ipairs(scalePRow:GetChildren()) do
            if c2:IsA("TextButton") then
                c2.BackgroundColor3 = ROWBG; c2.TextColor3 = TXTDIM
            end
        end
        pb.BackgroundColor3 = ACC; pb.TextColor3 = WHITE
    end)
end

-- slider drag scale
local sDrag = false
scaleWrap.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then sDrag = true end
end)
scaleWrap.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then sDrag = false end
end)
UserInputService.InputChanged:Connect(function(i)
    if sDrag and (
        i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
    ) then
        local abs = scaleTrack.AbsolutePosition
        local sz  = scaleTrack.AbsoluteSize
        local ratio = math.clamp((i.Position.X - abs.X) / sz.X, 0, 1)
        applyScale(math.max(1, math.floor(ratio * 100)))
    end
end)

-- ============================================================
-- SECTION 4 — SPEED
-- ============================================================
local s4 = section("Speed", 4)

local speedTitleLbl = Instance.new("TextLabel")
speedTitleLbl.Size = UDim2.new(1,0,0,16); speedTitleLbl.BackgroundTransparency = 1
speedTitleLbl.Text = "SPEED (kecepatan animasi)"; speedTitleLbl.TextColor3 = TXTDIM
speedTitleLbl.Font = Enum.Font.GothamBold; speedTitleLbl.TextSize = 10
speedTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
speedTitleLbl.LayoutOrder = 1; speedTitleLbl.Parent = s4

local speedNum = Instance.new("TextLabel")
speedNum.Size = UDim2.new(1,0,0,36); speedNum.BackgroundColor3 = ROWBG
speedNum.Text = tostring(Cfg.Speed); speedNum.TextColor3 = YELLOW
speedNum.Font = Enum.Font.GothamBold; speedNum.TextSize = 22
speedNum.LayoutOrder = 2; speedNum.Parent = s4
corner(speedNum, 7); stroke(speedNum, BORDER, 1)

local speedWrap = Instance.new("Frame")
speedWrap.Size = UDim2.new(1,0,0,22); speedWrap.BackgroundColor3 = ROWBG
speedWrap.BorderSizePixel = 0; speedWrap.LayoutOrder = 3; speedWrap.Parent = s4
corner(speedWrap, 6)

local speedTrack = Instance.new("Frame")
speedTrack.Size = UDim2.new(1,-20,0,4); speedTrack.Position = UDim2.new(0,10,0.5,-2)
speedTrack.BackgroundColor3 = PILLOFF; speedTrack.BorderSizePixel = 0; speedTrack.Parent = speedWrap
corner(speedTrack, 2)

local speedFill = Instance.new("Frame")
speedFill.Size = UDim2.new(Cfg.Speed/10,0,1,0)
speedFill.BackgroundColor3 = YELLOW; speedFill.BorderSizePixel = 0; speedFill.Parent = speedTrack
corner(speedFill, 2)

local speedKnob = Instance.new("Frame")
speedKnob.Size = UDim2.new(0,14,0,14)
speedKnob.Position = UDim2.new(Cfg.Speed/10,-7,0.5,-7)
speedKnob.BackgroundColor3 = WHITE; speedKnob.BorderSizePixel = 0; speedKnob.Parent = speedTrack
corner(speedKnob, 7)

local speedRow2 = Instance.new("Frame")
speedRow2.Size = UDim2.new(1,0,0,14); speedRow2.BackgroundTransparency = 1
speedRow2.LayoutOrder = 4; speedRow2.Parent = s4

local spMin = Instance.new("TextLabel"); spMin.Size=UDim2.new(0.5,0,1,0); spMin.BackgroundTransparency=1
spMin.Text="1"; spMin.TextColor3=TXTDIM; spMin.Font=Enum.Font.Gotham; spMin.TextSize=10
spMin.TextXAlignment=Enum.TextXAlignment.Left; spMin.Parent=speedRow2

local spMax = Instance.new("TextLabel"); spMax.Size=UDim2.new(0.5,0,1,0); spMax.Position=UDim2.new(0.5,0,0,0)
spMax.BackgroundTransparency=1; spMax.Text="10"; spMax.TextColor3=TXTDIM; spMax.Font=Enum.Font.Gotham
spMax.TextSize=10; spMax.TextXAlignment=Enum.TextXAlignment.Right; spMax.Parent=speedRow2

local function applySpeed(v)
    v = math.clamp(tonumber(v) or Cfg.Speed, 1, 10)
    Cfg.Speed = v
    speedNum.Text = tostring(v)
    speedFill.Size = UDim2.new(v/10,0,1,0)
    speedKnob.Position = UDim2.new(v/10,-7,0.5,-7)
end

local spDrag = false
speedWrap.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then spDrag = true end
end)
speedWrap.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then spDrag = false end
end)
UserInputService.InputChanged:Connect(function(i)
    if spDrag and (
        i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
    ) then
        local abs = speedTrack.AbsolutePosition
        local sz  = speedTrack.AbsoluteSize
        local ratio = math.clamp((i.Position.X - abs.X) / sz.X, 0, 1)
        applySpeed(math.max(1, math.floor(ratio * 10)))
    end
end)

-- ============================================================
-- OPEN / CLOSE
-- ============================================================
local uiOpen = false
local function setOpen(v)
    uiOpen = v; win.Visible = true
    if v then
        win.Size = UDim2.new(0,0,0,460)
        TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(0,300,0,460)
        }):Play()
    else
        TweenService:Create(win, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(0,0,0,460)
        }):Play()
        task.delay(0.2, function() win.Visible = false end)
    end
end

toggleBtn.MouseButton1Click:Connect(function() setOpen(not uiOpen) end)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)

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

-- DRAG TOGGLE BTN
local dragActive, dragStart, dragStartPos = false, nil, nil
toggleBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then
        dragActive = true; dragStart = i.Position
        dragStartPos = toggleBtn.AbsolutePosition.Y
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1
    or i.UserInputType == Enum.UserInputType.Touch then dragActive = false end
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
        win.Position       = UDim2.new(0, 42, 0, newY + 48 - 230)
    end
end)

print("[WLEO x NEKO] Laser Glitch loaded ✓ | 5 mode siap")

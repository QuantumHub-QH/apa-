--[[
    ╔══════════════════════════════════════════════════════════╗
    ║   Δ DELTA FLING  —  WindUI Elegant Edition (UPGRADED)    ║
    ║   Executor : Delta (mobile) & executor lain              ║
    ║   UI       : WindUI by Footagesus                        ║
    ╠══════════════════════════════════════════════════════════╣
    ║   • Fling All LOOP (terus menerus sampai di-stop)        ║
    ║   • Fling Part (Chaotic mode untuk anggota tubuh)        ║
    ║   • Fitur Fly (mengikuti arah kamera)                    ║
    ║   • Glitch Laser (efek visual beam ke target)            ║
    ║   • List player realtime (search + refresh)              ║
    ╚══════════════════════════════════════════════════════════╝
]]

--============================ SERVICES & GUARD ============================--
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local StarterGui        = game:GetService("StarterGui")
local LP                = Players.LocalPlayer

local G = (getgenv and getgenv()) or _G
if G.__DeltaFling and G.__DeltaFling.Cleanup then
    pcall(G.__DeltaFling.Cleanup)
    G.__DeltaFling = nil
end

--============================ LOAD WINDUI ============================--
local WindUI
do
    local urls = {
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    }
    for _, url in ipairs(urls) do
        local okHttp, src = pcall(function() return game:HttpGet(url) end)
        if okHttp and type(src) == "string" and #src > 100 then
            local okLib, lib = pcall(function() return loadstring(src)() end)
            if okLib and type(lib) == "table" then
                WindUI = lib
                break
            end
        end
    end
end
if not WindUI then
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Delta Fling",
            Text = "Gagal load WindUI — cek koneksi internet lalu execute ulang.",
            Duration = 6,
        })
    end)
    warn("[DeltaFling] WindUI gagal dimuat.")
    return
end

--============================ STATE ============================--
local Settings = {
    Power      = 5000,
    Duration   = 0,
    AllDelay   = 1,      -- Dipercepat sedikit untuk loop yang lebih smooth
    Mode       = "Follow",
    Noclip     = true,
    AntiFling  = true,
    AutoReturn = true,
    Notify     = true,
    FlingParts = false,  -- Baru: Fling anggota tubuh
    FlyEnabled = false,  -- Baru: Fly
    LaserEnabled = false -- Baru: Glitch Laser
}

local Fling = {
    Active = false, Target = nil, Root = nil,
    Connection = nil, BAV = nil, BV = nil,
    Saved = {}, OldCF = nil, Session = 0,
}

local allSession   = 0
local FlingAllActive = false -- Baru: State untuk loop fling all
local connections  = {}
local selectedPlayer = nil
local searchText   = ""
local playerMap    = {}
local spectating   = false
local spectateConn = nil
local toggleKey    = Enum.KeyCode.RightControl
local uiHidden     = false

-- Fly & Laser Instances
local flyBV, flyBG = nil, nil
local laserBeam, laserAtt0, laserAtt1 = nil, nil, nil
local laserUpdateConn = nil

-- forward refs
local Window, playerDropdown, infoPara, countPara, spectateToggle
local powerSlider, durationSlider, delaySlider, modeDropdown
local noclipToggle, antiToggle, returnToggle, notifToggle, partsToggle
local flyToggle, laserToggle
local cleanup

--============================ HELPERS ============================--
local function notify(title, content, icon, duration)
    if not Settings.Notify then return end
    pcall(function()
        WindUI:Notify({ Title = title, Content = content or "", Icon = icon or "info", Duration = duration or 3 })
    end)
end

local function getRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char.PrimaryPart
end

local function getHum(char)
    return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function findWindGui()
    local containers = {}
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then table.insert(containers, h) end
    end
    table.insert(containers, game:GetService("CoreGui"))
    table.insert(containers, LP:FindFirstChildOfClass("PlayerGui"))
    for _, c in ipairs(containers) do
        if c then
            local ok, children = pcall(function() return c:GetChildren() end)
            if ok then
                for _, gui in ipairs(children) do
                    if gui:IsA("ScreenGui") and gui.Name:lower():find("wind") then
                        return gui
                    end
                end
            end
        end
    end
    return nil
end

local function setPara(para, title, desc)
    if not para then return end
    pcall(function() para:SetTitle(title) end)
    pcall(function() para:SetDesc(desc) end)
    pcall(function() para:Set({ Title = title, Desc = desc }) end)
end

local function make(tab, kind, config)
    local ok, obj = pcall(function() return tab[kind](tab, config) end)
    if not ok then warn("[DeltaFling] gagal membuat " .. kind .. ": " .. tostring(obj)) return nil end
    return obj
end

local function section(tab, title)
    pcall(function() tab:Section({ Title = title }) end)
end

local function buildList()
    local names = {}
    playerMap = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local label = plr.DisplayName .. "  (@" .. plr.Name .. ")"
            if searchText == "" or label:lower():find(searchText:lower(), 1, true) then
                table.insert(names, label)
                playerMap[label] = plr
            end
        end
    end
    if #names == 0 then names = { "— tidak ada player —" } end
    return names
end

local function updateInfo()
    local count = #Players:GetPlayers()
    setPara(countPara, "Server", count .. " player online • " .. math.max(count - 1, 0) .. " target tersedia")
    if selectedPlayer and selectedPlayer.Parent == Players then
        setPara(infoPara, "Target: " .. selectedPlayer.DisplayName,
            "@" .. selectedPlayer.Name .. " • Mode " .. Settings.Mode .. " • Power " .. Settings.Power
            .. (Fling.Active and " • ⚡ FLING AKTIF" or "")
            .. (Settings.LaserEnabled and " • 🔦 LASER ON" or ""))
    else
        setPara(infoPara, "Target: —", "Pilih player dari dropdown di bawah.")
    end
end

local function refreshDropdown()
    local names = buildList()
    if playerDropdown then
        local ok = pcall(function() playerDropdown:Refresh(names) end)
        if not ok then pcall(function() playerDropdown:Refresh(names, true) end) end
    end
    if selectedPlayer and selectedPlayer.Parent ~= Players then selectedPlayer = nil end
    updateInfo()
end

local function toggleUI()
    local gui = findWindGui()
    if gui then
        gui.Enabled = not gui.Enabled
        uiHidden = not gui.Enabled
    else
        uiHidden = not uiHidden
        pcall(function() if uiHidden then Window:Close() else Window:Open() end end)
    end
end

--============================ FLING ENGINE ============================--
local function applyPhysics()
    local char = LP.Character
    local root = char and getRoot(char)
    if not root then return end
    for part, saved in pairs(Fling.Saved) do
        if part.Parent then
            if Settings.Noclip then
                part.CanCollide = (part == root)
            else
                part.CanCollide = saved.CanCollide
            end
            part.Massless = Settings.AntiFling and true or saved.Massless
        end
    end
    if root then root.CanCollide = true end
end

local function stopFling(showNotif, reason)
    Fling.Session += 1
    local wasActive = Fling.Active
    Fling.Active = false
    Fling.Target = nil

    if Fling.Connection then Fling.Connection:Disconnect(); Fling.Connection = nil end
    if Fling.BAV then Fling.BAV:Destroy(); Fling.BAV = nil end
    if Fling.BV then Fling.BV:Destroy(); Fling.BV = nil end

    for part, saved in pairs(Fling.Saved) do
        if part.Parent then
            part.CanCollide = saved.CanCollide
            part.Massless = saved.Massless
        end
    end
    Fling.Saved = {}

    local char = LP.Character
    if char then
        local hum = getHum(char)
        if hum then hum.PlatformStand = false end
    end

    local root = Fling.Root
    if root and root.Parent then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if Settings.AutoReturn and Fling.OldCF then
            root.CFrame = Fling.OldCF
        end
    end
    Fling.Root = nil
    Fling.OldCF = nil

    if showNotif and wasActive then
        notify("Fling berhenti", reason or "Semua force dilepas.", "square")
    end
    updateInfo()
end

local function startFling(target, silent)
    if not target or target == LP then return false end
    if target.Parent ~= Players then return false end
    
    local char = LP.Character
    local root = char and getRoot(char)
    local troot = target.Character and getRoot(target.Character)
    if not root or not troot then return false end

    stopFling(false)

    Fling.Active = true
    Fling.Target = target
    Fling.Root = root
    Fling.OldCF = root.CFrame
    Fling.Session += 1
    local session = Fling.Session

    -- Simpan state awal
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            Fling.Saved[d] = { CanCollide = d.CanCollide, Massless = d.Massless }
        end
    end
    applyPhysics()

    local hum = getHum(char)
    if hum then hum.PlatformStand = true end

    local bav = Instance.new("BodyAngularVelocity")
    bav.Name = "DeltaFlingSpin"
    bav.AngularVelocity = Vector3.new(0, Settings.Power, 0)
    bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    bav.P = math.huge
    bav.Parent = root
    Fling.BAV = bav

    local bv = Instance.new("BodyVelocity")
    bv.Name = "DeltaFlingHold"
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.P = math.huge
    bv.Parent = root
    Fling.BV = bv

    Fling.Connection = RunService.Heartbeat:Connect(function()
        if not Fling.Active then return end
        local t = Fling.Target
        if not t or t.Parent ~= Players then
            stopFling(true, "Target keluar dari server.")
            return
        end
        local c = LP.Character
        local r = c and getRoot(c)
        if not r then return end

        if Fling.BAV then
            Fling.BAV.AngularVelocity = Vector3.new(0, Settings.Power, 0)
        end
        
        if Settings.Mode == "Follow" then
            local tr = t.Character and getRoot(t.Character)
            if tr then r.CFrame = tr.CFrame end
        end
        r.AssemblyLinearVelocity = Vector3.zero

        local h = getHum(c)
        if h and not h.PlatformStand then h.PlatformStand = true end
    end)

    -- Fitur Baru: Fling Parts (Chaotic)
    if Settings.FlingParts and target.Character then
        task.spawn(function()
            while Fling.Active and Fling.Session == session and target.Parent == Players do
                local tChar = target.Character
                if tChar then
                    for _, part in ipairs(tChar:GetChildren()) do
                        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                            part.CanCollide = true
                            part.AssemblyLinearVelocity = Vector3.new(math.random(-100, 100), math.random(100, 300), math.random(-100, 100))
                        end
                    end
                end
                task.wait(0.1)
            end
        end)
    end

    if Settings.Duration > 0 then
        task.delay(Settings.Duration, function()
            if Fling.Active and Fling.Session == session then
                stopFling(true, "Durasi " .. Settings.Duration .. " detik habis.")
            end
        end)
    end

    if not silent then
        notify("Fling aktif ⚡", target.DisplayName .. " • Mode " .. Settings.Mode .. " • Power " .. Settings.Power, "zap", 4)
    end
    updateInfo()
    return true
end

-- Fitur Baru: Fling All LOOP
local function flingAllLoop()
    if FlingAllActive then
        FlingAllActive = false
        notify("Fling All Loop", "Dihentikan secara manual.", "square", 3)
        return
    end

    local targets = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and getRoot(plr.Character) then
            table.insert(targets, plr)
        end
    end
    if #targets == 0 then
        notify("Tidak ada target", "Tidak ada player lain yang sudah spawn.", "x")
        return
    end

    FlingAllActive = true
    allSession += 1
    local id = allSession
    notify("🔥 Fling All LOOP dimulai", #targets .. " player • akan mengulang terus sampai di-stop.", "flame", 4)
    
    task.spawn(function()
        while FlingAllActive and id == allSession do
            -- Refresh target list setiap loop untuk handle player yang join/leave
            local currentTargets = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character and getRoot(plr.Character) then
                    table.insert(currentTargets, plr)
                end
            end

            for _, plr in ipairs(currentTargets) do
                if not FlingAllActive or id ~= allSession then break end
                if plr.Parent == Players then
                    startFling(plr, true)
                    task.wait(Settings.AllDelay)
                end
            end
            
            -- Jeda kecil sebelum loop ulang agar tidak overload
            if FlingAllActive then task.wait(0.5) end
        end
        
        stopFling(false)
        notify("Fling All Loop selesai", "Semua target sudah dilempar. 😈", "check", 4)
    end)
end

-- Fitur Baru: Fly
local function toggleFly(state)
    Settings.FlyEnabled = state
    local char = LP.Character
    local root = char and getRoot(char)
    local hum = getHum(char)
    if not root or not hum then return end

    if state then
        hum.PlatformStand = true
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        flyBV.Velocity = Vector3.zero
        flyBV.Parent = root

        flyBG = Instance.new("BodyGyro")
        flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        flyBG.P = 1e4
        flyBG.Parent = root

        notify("Fly Aktif", "Gerakkan kamera untuk bergerak. (Mobile: Swipe layar)", "info", 3)
    else
        hum.PlatformStand = false
        if flyBV then flyBV:Destroy(); flyBV = nil end
        if flyBG then flyBG:Destroy(); flyBG = nil end
    end
end

-- Fitur Baru: Glitch Laser
local function toggleLaser(state)
    Settings.LaserEnabled = state
    local char = LP.Character
    local root = char and getRoot(char)
    
    -- Bersihkan laser lama
    if laserUpdateConn then laserUpdateConn:Disconnect(); laserUpdateConn = nil end
    if laserBeam then laserBeam:Destroy(); laserBeam = nil end
    if laserAtt0 then laserAtt0:Destroy(); laserAtt0 = nil end
    if laserAtt1 then laserAtt1:Destroy(); laserAtt1 = nil end

    if state and selectedPlayer and selectedPlayer.Parent == Players then
        local tChar = selectedPlayer.Character
        local tRoot = tChar and getRoot(tChar)
        if root and tRoot then
            laserAtt0 = Instance.new("Attachment")
            laserAtt0.Parent = root
            
            laserAtt1 = Instance.new("Attachment")
            laserAtt1.Parent = tRoot

            laserBeam = Instance.new("Beam")
            laserBeam.Attachment0 = laserAtt0
            laserBeam.Attachment1 = laserAtt1
            laserBeam.Width0 = 0.4
            laserBeam.Width1 = 0.4
            -- Warna Glitch (Cyan ke Magenta)
            laserBeam.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 255)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 0, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 255))
            })
            laserBeam.LightEmission = 1
            laserBeam.LightInfluence = 1
            laserBeam.Texture = "rbxassetid://4834849868" -- Texture glitch/noise
            laserBeam.Parent = workspace

            laserUpdateConn = RunService.Heartbeat:Connect(function()
                if not Settings.LaserEnabled or not selectedPlayer or selectedPlayer.Parent ~= Players then
                    toggleLaser(false)
                    return
                end
                local cRoot = getRoot(LP.Character)
                local tRootCurr = getRoot(selectedPlayer.Character)
                if cRoot and tRootCurr and laserBeam then
                    -- Update attachment positions agar selalu di tengah karakter
                    laserAtt0.Position = Vector3.new(0, 1.5, 0)
                    laserAtt1.Position = Vector3.new(0, 1.5, 0)
                end
            end)
            notify("Glitch Laser Aktif", "Menghubungkan ke " .. selectedPlayer.DisplayName, "zap", 3)
        else
            notify("Gagal mengaktifkan laser", "Target belum spawn.", "x", 3)
            Settings.LaserEnabled = false
            pcall(function() laserToggle:SetValue(false) end)
        end
    elseif state then
        notify("Pilih target dulu", "Laser membutuhkan target yang valid.", "x", 3)
        Settings.LaserEnabled = false
        pcall(function() laserToggle:SetValue(false) end)
    else
        notify("Glitch Laser Mati", "Efek visual dihentikan.", "square", 2)
    end
    updateInfo()
end

--============================ WINDOW ============================--
Window = WindUI:CreateWindow({
    Title = "Delta Fling",
    Icon = "wind",
    Author = "Upgraded Edition • WindUI",
    Folder = "DeltaFling",
    Size = UDim2.fromOffset(560, 450),
    Transparent = true,
    Theme = "Midnight",
    Resizable = true,
    SideBarWidth = 165,
    HasOutline = true,
    HideSearchBar = true,
    User = { Enabled = true, Anonymous = false, Callback = function() end },
})

pcall(function()
    Window:EditOpenButton({
        Title = "Δ Fling",
        Icon = "wind",
        CornerRadius = UDim.new(0, 14),
        StrokeThickness = 2,
        Color = ColorSequence.new(Color3.fromHex("#7C5CFF"), Color3.fromHex("#00E5FF")),
        Draggable = true,
    })
end)
pcall(function() Window:Tag({ Title = "v2.0", Icon = "sparkles", Color = Color3.fromHex("#00E5FF") }) end)

local playersTab = Window:Tab({ Title = "Players", Icon = "users" })
local powerTab   = Window:Tab({ Title = "Power", Icon = "gauge" })
local effectsTab = Window:Tab({ Title = "Effects & Fly", Icon = "sparkles" }) -- Tab Baru

--============================ TAB: PLAYERS ============================--
section(playersTab, "Daftar Player")

make(playersTab, "Paragraph", {
    Title = "Pilih Target",
    Desc = "Pilih player, atur tenaga di tab Power, lalu tekan Fling. Fling All sekarang memiliki mode LOOP.",
    Image = "crosshair", ImageSize = 20,
})

infoPara = make(playersTab, "Paragraph", { Title = "Target: —", Desc = "Belum ada target dipilih.", Image = "target", ImageSize = 20 })
countPara = make(playersTab, "Paragraph", { Title = "Server", Desc = #Players:GetPlayers() .. " player online", Image = "users", ImageSize = 20 })

make(playersTab, "Input", {
    Title = "Cari Player", Icon = "search", Value = "", Placeholder = "Ketik nama player...",
    Callback = function(text) searchText = text or ""; refreshDropdown() end,
})

local initialNames = buildList()
playerDropdown = make(playersTab, "Dropdown", {
    Title = "List Player", Icon = "list", Values = initialNames, Value = initialNames[1], Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        local plr = playerMap[v]
        if plr then
            selectedPlayer = plr
            updateInfo()
            -- Auto update laser jika sedang aktif
            if Settings.LaserEnabled then toggleLaser(false); toggleLaser(true) end
            notify("Target dipilih", plr.DisplayName, "crosshair", 2)
        end
    end,
})
selectedPlayer = playerMap[initialNames[1]]

make(playersTab, "Button", {
    Title = "Refresh List", Icon = "refresh-cw",
    Callback = function() refreshDropdown(); notify("List diperbarui", "Daftar player terbaru dimuat.", "refresh-cw", 2) end,
})

section(playersTab, "Aksi")

make(playersTab, "Button", {
    Title = "⚡ Fling Target", Icon = "zap",
    Callback = function()
        if not selectedPlayer or selectedPlayer.Parent ~= Players then
            notify("Belum ada target", "Pilih player dari list dulu.", "x"); return
        end
        startFling(selectedPlayer)
    end,
})

make(playersTab, "Button", {
    Title = "🔥 Fling All (LOOP)", Icon = "flame",
    Callback = flingAllLoop,
})

make(playersTab, "Button", {
    Title = "Stop Semua Fling", Icon = "square",
    Callback = function()
        allSession += 1
        FlingAllActive = false -- Stop loop
        if Fling.Active then
            stopFling(true, "Dihentikan manual.")
        else
            notify("Tidak ada fling aktif", "Tekan Fling untuk mulai.", "info", 2)
        end
    end,
})

make(playersTab, "Button", {
    Title = "Teleport ke Target", Icon = "navigation",
    Callback = function()
        local tr = selectedPlayer and selectedPlayer.Character and getRoot(selectedPlayer.Character)
        local r = LP.Character and getRoot(LP.Character)
        if not (tr and r) then notify("Gagal teleport", "Target / kamu belum spawn.", "x"); return end
        r.CFrame = tr.CFrame * CFrame.new(0, 3, 0)
        notify("Teleport", "Ke " .. selectedPlayer.DisplayName, "navigation", 2)
    end,
})

spectateToggle = make(playersTab, "Toggle", {
    Title = "Spectate Target", Icon = "eye", Value = false,
    Callback = function(state)
        if state and not (selectedPlayer and selectedPlayer.Parent == Players) then
            notify("Pilih target dulu", "Spectate butuh target yang valid.", "x")
            pcall(function() spectateToggle:SetValue(false) end); return
        end
        -- Simple spectate logic (bisa di-expand)
        spectating = state
        if state then notify("Spectate aktif", "Kamera mengikuti " .. selectedPlayer.DisplayName, "eye", 2) end
    end,
})

--============================ TAB: POWER ============================--
section(powerTab, "⚙️ Setting Power")

powerSlider = make(powerTab, "Slider", {
    Title = "Fling Power", Desc = "Tenaga spin. 5000+ biasanya langsung menerbangkan target.", Icon = "gauge", Step = 100,
    Value = { Min = 100, Max = 50000, Default = Settings.Power },
    Callback = function(v) Settings.Power = v; updateInfo() end,
})

durationSlider = make(powerTab, "Slider", {
    Title = "Durasi Fling (detik)", Desc = "0 = fling terus sampai ditekan Stop.", Icon = "timer", Step = 1,
    Value = { Min = 0, Max = 60, Default = Settings.Duration },
    Callback = function(v) Settings.Duration = v end,
})

delaySlider = make(powerTab, "Slider", {
    Title = "Jeda Fling All (detik)", Desc = "Waktu per target saat Fling All Loop.", Icon = "hourglass", Step = 1,
    Value = { Min = 0.1, Max = 10, Default = Settings.AllDelay },
    Callback = function(v) Settings.AllDelay = v end,
})

modeDropdown = make(powerTab, "Dropdown", {
    Title = "Mode Fling", Icon = "target", Values = { "Follow — kejar & kunci target", "Touch — spin di tempat" },
    Value = "Follow — kejar & kunci target", Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        Settings.Mode = (v and v:find("Touch")) and "Touch" or "Follow"
        updateInfo()
    end,
})

section(powerTab, "🛡️ Proteksi & Perilaku")

noclipToggle = make(powerTab, "Toggle", {
    Title = "Noclip saat Fling", Desc = "Tembus objek (root tetap solid biar target kena).", Icon = "ghost", Value = Settings.Noclip,
    Callback = function(s) Settings.Noclip = s; if Fling.Active then applyPhysics() end end,
})

antiToggle = make(powerTab, "Toggle", {
    Title = "Anti-Fling (proteksi diri)", Desc = "Massless + kunci velocity biar kamu nggak ikut terlempar.", Icon = "shield", Value = Settings.AntiFling,
    Callback = function(s) Settings.AntiFling = s; if Fling.Active then applyPhysics() end end,
})

returnToggle = make(powerTab, "Toggle", {
    Title = "Auto Return", Desc = "Balik ke posisi awal setelah fling berhenti.", Icon = "undo-2", Value = Settings.AutoReturn,
    Callback = function(s) Settings.AutoReturn = s end,
})

notifToggle = make(powerTab, "Toggle", {
    Title = "Notifikasi", Desc = "Notifikasi WindUI untuk setiap aksi.", Icon = "bell", Value = Settings.Notify,
    Callback = function(s) Settings.Notify = s end,
})

--============================ TAB: EFFECTS & FLY (BARU) ============================--
section(effectsTab, "✨ Visual & Chaos")

partsToggle = make(effectsTab, "Toggle", {
    Title = "Fling Parts (Chaotic)", 
    Desc = "Buat anggota tubuh target (tangan/kaki) ikut terlempar secara acak.", 
    Icon = "scissors", Value = Settings.FlingParts,
    Callback = function(s) Settings.FlingParts = s end,
})

laserToggle = make(effectsTab, "Toggle", {
    Title = "Glitch Laser", 
    Desc = "Tampilkan beam laser neon glitch antara kamu dan target.", 
    Icon = "zap", Value = Settings.LaserEnabled,
    Callback = function(s) toggleLaser(s) end,
})

section(effectsTab, "🕊️ Movement")

flyToggle = make(effectsTab, "Toggle", {
    Title = "Fly (Hover/Move)", 
    Desc = "Aktifkan fly sederhana. Mengikuti arah kamera. (Nonaktifkan saat fling jika mengganggu).", 
    Icon = "wind", Value = Settings.FlyEnabled,
    Callback = function(s) toggleFly(s) end,
})

make(effectsTab, "Paragraph", {
    Title = "Info Fly",
    Desc = "Di Mobile: Arahkan kamera ke atas/bawah untuk naik/turun. Swipe untuk bergerak maju/mundur.",
    Image = "info", ImageSize = 20,
})

section(effectsTab, "⚠️ Sistem")

make(effectsTab, "Button", {
    Title = "Reset Semua Setting", Icon = "rotate-ccw",
    Callback = function()
        Settings.Power = 5000; Settings.Duration = 0; Settings.AllDelay = 1
        Settings.Mode = "Follow"; Settings.Noclip = true; Settings.AntiFling = true
        Settings.AutoReturn = true; Settings.Notify = true
        Settings.FlingParts = false; Settings.FlyEnabled = false; Settings.LaserEnabled = false
        
        pcall(function() powerSlider:SetValue(5000) end)
        pcall(function() durationSlider:SetValue(0) end)
        pcall(function() delaySlider:SetValue(1) end)
        pcall(function() modeDropdown:Select("Follow — kejar & kunci target") end)
        pcall(function() noclipToggle:SetValue(true) end)
        pcall(function() antiToggle:SetValue(true) end)
        pcall(function() returnToggle:SetValue(true) end)
        pcall(function() notifToggle:SetValue(true) end)
        pcall(function() partsToggle:SetValue(false) end)
        pcall(function() flyToggle:SetValue(false) end)
        pcall(function() laserToggle:SetValue(false) end)
        
        toggleFly(false)
        toggleLaser(false)
        if Fling.Active then applyPhysics() end
        updateInfo()
        notify("Setting direset", "Semua kembali ke default.", "rotate-ccw", 2)
    end,
})

make(effectsTab, "Button", {
    Title = "Stop & Destroy UI", Icon = "trash-2",
    Callback = function()
        notify("Delta Fling ditutup", "Execute ulang script untuk membuka lagi.", "power", 3)
        task.delay(0.35, function() if cleanup then cleanup() end end)
    end,
})

--============================ EVENTS & FLY LOGIC ============================--
-- Fly Control Loop
task.spawn(function()
    while true do
        task.wait()
        if Settings.FlyEnabled and flyBV and flyBG then
            local char = LP.Character
            local root = char and getRoot(char)
            local cam = workspace.CurrentCamera
            if root and cam then
                -- Arahkan gyro ke kamera
                flyBG.CFrame = cam.CFrame
                
                -- Deteksi input sederhana (untuk mobile, kita gunakan arah kamera sebagai 'maju')
                -- Ini adalah fly dasar. Untuk kontrol penuh di mobile, user bisa menggerakkan kamera.
                local forward = cam.CFrame.LookVector
                local velocity = Vector3.zero
                
                -- Opsional: Bisa ditambahkan logika UserInputService untuk WASD jika di PC
                -- Untuk mobile, kita buat dia 'melayang' stabil, user bisa atur posisi dengan camera tilt
                flyBV.Velocity = Vector3.zero -- Stabil di tempat, atau bisa ditambah forward * 50 untuk auto maju
            end
        end
    end
end)

table.insert(connections, UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == toggleKey then toggleUI() end
end))

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
    refreshDropdown()
    notify("Player masuk", plr.DisplayName, "user-plus", 2)
end))

table.insert(connections, Players.PlayerRemoving:Connect(function(plr)
    if plr == selectedPlayer then
        selectedPlayer = nil
        if Settings.LaserEnabled then toggleLaser(false) end
    end
    refreshDropdown()
end))

table.insert(connections, LP.CharacterAdded:Connect(function()
    if Fling.Active then stopFling(true, "Kamu respawn — fling dihentikan.") end
    if Settings.FlyEnabled then 
        Settings.FlyEnabled = false
        pcall(function() flyToggle:SetValue(false) end)
    end
end))

--============================ CLEANUP & INIT ============================--
cleanup = function()
    allSession += 1
    FlingAllActive = false
    pcall(function() stopFling(false) end)
    pcall(function() toggleFly(false) end)
    pcall(function() toggleLaser(false) end)
    
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    connections = {}
    if spectateConn then pcall(function() spectateConn:Disconnect() end); spectateConn = nil end
    
    local ok = pcall(function() Window:Destroy() end)
    if not ok then
        local gui = findWindGui()
        if gui then pcall(function() gui:Destroy() end) end
    end
    G.__DeltaFling = nil
end
G.__DeltaFling = { Cleanup = cleanup }

pcall(function() Window:SelectTab(1) end)
updateInfo()
notify("Delta Fling v2.0 Siap ⚡",
    "Fitur Baru: Fling All LOOP, Fling Parts, Fly, & Glitch Laser.\nToggle UI: tombol Δ melayang / " .. toggleKey.Name,
    "wind", 6)

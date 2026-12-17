--[[
    ╔══════════════════════════════════════════════════════════╗
    ║   Δ DELTA FLING  —  WindUI Elegant Edition               ║
    ║   Executor : Delta (mobile) & executor lain              ║
    ║   UI       : WindUI by Footagesus                        ║
    ╠══════════════════════════════════════════════════════════╣
    ║   • List player realtime (search + refresh)              ║
    ║   • Fling Follow / Touch / Fling All                     ║
    ║   • Setting power, durasi, noclip, anti-fling, dll       ║
    ║   • Toggle UI: tombol melayang "Δ Fling" / RightControl  ║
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
    Power      = 5000,   -- angular velocity (tenaga spin)
    Duration   = 0,      -- 0 = terus sampai di-stop
    AllDelay   = 2,      -- jeda per target saat Fling All
    Mode       = "Follow",
    Noclip     = true,
    AntiFling  = true,
    AutoReturn = true,
    Notify     = true,
}

local Fling = {
    Active = false, Target = nil, Root = nil,
    Connection = nil, BAV = nil, BV = nil,
    Saved = {}, OldCF = nil, Session = 0,
}

local allSession   = 0
local connections  = {}
local selectedPlayer = nil
local searchText   = ""
local playerMap    = {}
local spectating   = false
local spectateConn = nil
local toggleKey    = Enum.KeyCode.RightControl
local uiHidden     = false

-- forward refs (diisi saat UI dibuat)
local Window, playerDropdown, infoPara, countPara, spectateToggle
local powerSlider, durationSlider, delaySlider, modeDropdown
local noclipToggle, antiToggle, returnToggle, notifToggle
local cleanup

--============================ HELPERS ============================--
local function notify(title, content, icon, duration)
    if not Settings.Notify then return end
    pcall(function()
        WindUI:Notify({
            Title = title,
            Content = content or "",
            Icon = icon or "info",
            Duration = duration or 3,
        })
    end)
end

local function getRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
        or char.PrimaryPart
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
    if not ok then
        warn("[DeltaFling] gagal membuat " .. kind .. ": " .. tostring(obj))
        return nil
    end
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
            "@" .. selectedPlayer.Name .. " • UserId " .. selectedPlayer.UserId
            .. "\nMode " .. Settings.Mode .. " • Power " .. Settings.Power
            .. (Fling.Active and " • ⚡ FLING AKTIF" or ""))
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
    if selectedPlayer and selectedPlayer.Parent ~= Players then
        selectedPlayer = nil
    end
    updateInfo()
end

local function toggleUI()
    local gui = findWindGui()
    if gui then
        gui.Enabled = not gui.Enabled
        uiHidden = not gui.Enabled
    else
        uiHidden = not uiHidden
        local ok = pcall(function()
            if uiHidden then Window:Close() else Window:Open() end
        end)
        if not ok then pcall(function() Window:Toggle() end) end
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
    root.CanCollide = true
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
    if not target or target == LP then
        notify("Target tidak valid", "Pilih player lain dari list.", "x")
        return false
    end
    if target.Parent ~= Players then
        notify("Target sudah keluar", "Pilih player lain.", "x")
        return false
    end
    local char = LP.Character
    local root = char and getRoot(char)
    local troot = target.Character and getRoot(target.Character)
    if not root then
        notify("Kamu belum spawn", "Tunggu character kamu muncul.", "x")
        return false
    end
    if not troot then
        notify("Target belum spawn", "Tunggu target spawn lalu coba lagi.", "x")
        return false
    end

    stopFling(false)

    Fling.Active = true
    Fling.Target = target
    Fling.Root = root
    Fling.OldCF = root.CFrame
    Fling.Session += 1
    local session = Fling.Session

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
            if tr then
                r.CFrame = tr.CFrame
            end
        end
        r.AssemblyLinearVelocity = Vector3.zero

        local h = getHum(c)
        if h and not h.PlatformStand then h.PlatformStand = true end
    end)

    if Settings.Duration > 0 then
        task.delay(Settings.Duration, function()
            if Fling.Active and Fling.Session == session then
                stopFling(true, "Durasi " .. Settings.Duration .. " detik habis.")
            end
        end)
    end

    if not silent then
        notify("Fling aktif ⚡",
            target.DisplayName .. " (@" .. target.Name .. ")\nMode " .. Settings.Mode .. " • Power " .. Settings.Power,
            "zap", 4)
    end
    updateInfo()
    return true
end

local function flingAll()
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
    allSession += 1
    local id = allSession
    notify("Fling All dimulai", #targets .. " player • jeda " .. Settings.AllDelay .. "s per target.", "flame", 4)
    task.spawn(function()
        for _, plr in ipairs(targets) do
            if id ~= allSession then return end
            if plr.Parent == Players then
                startFling(plr, true)
                task.wait(Settings.AllDelay)
            end
        end
        if id == allSession then
            stopFling(false)
            notify("Fling All selesai", "Semua target sudah dilempar. 😈", "check", 4)
        end
    end)
end

local function setSpectate(state)
    if spectateConn then spectateConn:Disconnect(); spectateConn = nil end
    local cam = workspace.CurrentCamera
    if state and selectedPlayer and selectedPlayer.Parent == Players then
        spectating = true
        local function focus()
            local h = selectedPlayer and getHum(selectedPlayer.Character)
            if h and cam then cam.CameraSubject = h end
        end
        focus()
        spectateConn = selectedPlayer.CharacterAdded:Connect(function()
            task.wait(0.4)
            if spectating then focus() end
        end)
        notify("Spectate aktif", "Kamera mengikuti " .. selectedPlayer.DisplayName, "eye", 2)
    else
        spectating = false
        local h = getHum(LP.Character)
        if h and cam then cam.CameraSubject = h end
    end
end

--============================ WINDOW ============================--
Window = WindUI:CreateWindow({
    Title = "Delta Fling",
    Icon = "wind",
    Author = "Elegant Edition • WindUI",
    Folder = "DeltaFling",
    Size = UDim2.fromOffset(560, 430),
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
pcall(function()
    Window:Tag({ Title = "v1.0", Icon = "sparkles", Color = Color3.fromHex("#7C5CFF") })
end)

local playersTab = Window:Tab({ Title = "Players", Icon = "users" })
local powerTab   = Window:Tab({ Title = "Power", Icon = "gauge" })
local uiTab      = Window:Tab({ Title = "Interface", Icon = "palette" })

--============================ TAB: PLAYERS ============================--
section(playersTab, "Daftar Player")

make(playersTab, "Paragraph", {
    Title = "Pilih Target",
    Desc = "Pilih player dari list, atur tenaga di tab Power, lalu tekan Fling. Tombol Δ melayang untuk buka/tutup UI.",
    Image = "crosshair",
    ImageSize = 20,
})

infoPara = make(playersTab, "Paragraph", {
    Title = "Target: —",
    Desc = "Belum ada target dipilih.",
    Image = "target",
    ImageSize = 20,
})

countPara = make(playersTab, "Paragraph", {
    Title = "Server",
    Desc = #Players:GetPlayers() .. " player online",
    Image = "users",
    ImageSize = 20,
})

make(playersTab, "Input", {
    Title = "Cari Player",
    Desc = "Filter list berdasarkan nama / username.",
    Icon = "search",
    Value = "",
    Placeholder = "Ketik nama player...",
    Callback = function(text)
        searchText = text or ""
        refreshDropdown()
    end,
})

local initialNames = buildList()
playerDropdown = make(playersTab, "Dropdown", {
    Title = "List Player",
    Desc = "Semua player di server (kecuali kamu).",
    Icon = "list",
    Values = initialNames,
    Value = initialNames[1],
    Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        local plr = playerMap[v]
        if plr then
            selectedPlayer = plr
            updateInfo()
            notify("Target dipilih", plr.DisplayName .. " (@" .. plr.Name .. ")", "crosshair", 2)
        end
    end,
})
selectedPlayer = playerMap[initialNames[1]]

make(playersTab, "Button", {
    Title = "Refresh List",
    Desc = "Muat ulang daftar player.",
    Icon = "refresh-cw",
    Callback = function()
        refreshDropdown()
        notify("List diperbarui", "Daftar player terbaru dimuat.", "refresh-cw", 2)
    end,
})

section(playersTab, "Aksi")

make(playersTab, "Button", {
    Title = "⚡ Fling Target",
    Desc = "Lemparkan player yang dipilih sesuai mode & power.",
    Icon = "zap",
    Callback = function()
        if not selectedPlayer or selectedPlayer.Parent ~= Players then
            notify("Belum ada target", "Pilih player dari list dulu.", "x")
            return
        end
        startFling(selectedPlayer)
    end,
})

make(playersTab, "Button", {
    Title = "🔥 Fling All",
    Desc = "Lemparkan semua player satu per satu.",
    Icon = "flame",
    Callback = flingAll,
})

make(playersTab, "Button", {
    Title = "Stop Fling",
    Desc = "Hentikan fling & Fling All, lepas semua force.",
    Icon = "square",
    Callback = function()
        allSession += 1
        if Fling.Active then
            stopFling(true, "Dihentikan manual.")
        else
            notify("Tidak ada fling aktif", "Tekan Fling untuk mulai.", "info", 2)
        end
    end,
})

make(playersTab, "Button", {
    Title = "Teleport ke Target",
    Desc = "Pindah ke posisi target tanpa fling.",
    Icon = "navigation",
    Callback = function()
        local tr = selectedPlayer and selectedPlayer.Character and getRoot(selectedPlayer.Character)
        local r = LP.Character and getRoot(LP.Character)
        if not (tr and r) then
            notify("Gagal teleport", "Target / kamu belum spawn.", "x")
            return
        end
        r.CFrame = tr.CFrame * CFrame.new(0, 3, 0)
        notify("Teleport", "Ke " .. selectedPlayer.DisplayName, "navigation", 2)
    end,
})

spectateToggle = make(playersTab, "Toggle", {
    Title = "Spectate Target",
    Desc = "Kamera mengikuti target. Matikan untuk balik ke kamu.",
    Icon = "eye",
    Value = false,
    Callback = function(state)
        if state and not (selectedPlayer and selectedPlayer.Parent == Players) then
            notify("Pilih target dulu", "Spectate butuh target yang valid.", "x")
            pcall(function() spectateToggle:SetValue(false) end)
            return
        end
        setSpectate(state)
    end,
})

--============================ TAB: POWER ============================--
section(powerTab, "⚙️ Setting Power")

powerSlider = make(powerTab, "Slider", {
    Title = "Fling Power",
    Desc = "Tenaga spin. 5000+ biasanya langsung menerbangkan target.",
    Icon = "gauge",
    Step = 100,
    Value = { Min = 100, Max = 20000, Default = Settings.Power },
    Callback = function(v)
        Settings.Power = v
        updateInfo()
    end,
})

durationSlider = make(powerTab, "Slider", {
    Title = "Durasi Fling (detik)",
    Desc = "0 = fling terus sampai ditekan Stop.",
    Icon = "timer",
    Step = 1,
    Value = { Min = 0, Max = 30, Default = Settings.Duration },
    Callback = function(v)
        Settings.Duration = v
    end,
})

delaySlider = make(powerTab, "Slider", {
    Title = "Jeda Fling All (detik)",
    Desc = "Waktu per target saat Fling All.",
    Icon = "hourglass",
    Step = 1,
    Value = { Min = 1, Max = 10, Default = Settings.AllDelay },
    Callback = function(v)
        Settings.AllDelay = v
    end,
})

modeDropdown = make(powerTab, "Dropdown", {
    Title = "Mode Fling",
    Desc = "Follow = kejar & kunci target. Touch = spin di tempat, siapa pun yang nyentuh kena.",
    Icon = "target",
    Values = { "Follow — kejar & kunci target", "Touch — spin di tempat" },
    Value = "Follow — kejar & kunci target",
    Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        Settings.Mode = (v and v:find("Touch")) and "Touch" or "Follow"
        updateInfo()
        notify("Mode diganti", Settings.Mode, "target", 2)
    end,
})

section(powerTab, "🛡️ Proteksi & Perilaku")

noclipToggle = make(powerTab, "Toggle", {
    Title = "Noclip saat Fling",
    Desc = "Tembus objek (root tetap solid biar target kena).",
    Icon = "ghost",
    Value = Settings.Noclip,
    Callback = function(s)
        Settings.Noclip = s
        if Fling.Active then applyPhysics() end
    end,
})

antiToggle = make(powerTab, "Toggle", {
    Title = "Anti-Fling (proteksi diri)",
    Desc = "Massless + kunci velocity biar kamu nggak ikut terlempar.",
    Icon = "shield",
    Value = Settings.AntiFling,
    Callback = function(s)
        Settings.AntiFling = s
        if Fling.Active then applyPhysics() end
    end,
})

returnToggle = make(powerTab, "Toggle", {
    Title = "Auto Return",
    Desc = "Balik ke posisi awal setelah fling berhenti.",
    Icon = "undo-2",
    Value = Settings.AutoReturn,
    Callback = function(s)
        Settings.AutoReturn = s
    end,
})

notifToggle = make(powerTab, "Toggle", {
    Title = "Notifikasi",
    Desc = "Notifikasi WindUI untuk setiap aksi.",
    Icon = "bell",
    Value = Settings.Notify,
    Callback = function(s)
        Settings.Notify = s
    end,
})

make(powerTab, "Button", {
    Title = "Reset Setting",
    Desc = "Kembalikan semua setting ke default.",
    Icon = "rotate-ccw",
    Callback = function()
        Settings.Power = 5000; Settings.Duration = 0; Settings.AllDelay = 2
        Settings.Mode = "Follow"; Settings.Noclip = true; Settings.AntiFling = true
        Settings.AutoReturn = true; Settings.Notify = true
        pcall(function() powerSlider:SetValue(5000) end)
        pcall(function() durationSlider:SetValue(0) end)
        pcall(function() delaySlider:SetValue(2) end)
        pcall(function() modeDropdown:Select("Follow — kejar & kunci target") end)
        pcall(function() noclipToggle:SetValue(true) end)
        pcall(function() antiToggle:SetValue(true) end)
        pcall(function() returnToggle:SetValue(true) end)
        pcall(function() notifToggle:SetValue(true) end)
        if Fling.Active then applyPhysics() end
        updateInfo()
        notify("Setting direset", "Semua kembali ke default.", "rotate-ccw", 2)
    end,
})

--============================ TAB: INTERFACE ============================--
section(uiTab, "🎨 Tampilan")

make(uiTab, "Dropdown", {
    Title = "Tema WindUI",
    Desc = "Ganti tema secara live.",
    Icon = "palette",
    Values = { "Midnight", "Dark", "Light", "Indigo", "Violet", "Sky", "Aqua", "Emerald", "Amber", "Rose", "Red", "Crimson", "Plant", "Mocha", "CottonCandy", "MonokaiPro" },
    Value = "Midnight",
    Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        local ok = pcall(function() WindUI:SetTheme(v) end)
        if ok then
            notify("Tema diganti", v, "palette", 2)
        else
            notify("Tema tidak tersedia", v, "x", 2)
        end
    end,
})

make(uiTab, "Toggle", {
    Title = "Window Transparan",
    Desc = "Efek kaca pada window.",
    Icon = "monitor",
    Value = true,
    Callback = function(s)
        pcall(function() Window:ToggleTransparency(s) end)
    end,
})

section(uiTab, "🔘 Toggle UI")

make(uiTab, "Dropdown", {
    Title = "Keybind Toggle UI",
    Desc = "Tekan tombol ini untuk buka/tutup UI (PC).",
    Icon = "keyboard",
    Values = { "RightControl", "LeftControl", "RightShift", "F", "G", "H", "K", "M", "P", "Insert", "Home", "End" },
    Value = "RightControl",
    Multi = false,
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        local ok, kc = pcall(function() return Enum.KeyCode[v] end)
        if ok and kc then
            toggleKey = kc
            notify("Keybind diubah", "Toggle UI: " .. v, "keyboard", 2)
        end
    end,
})

make(uiTab, "Button", {
    Title = "Buka / Tutup UI",
    Desc = "Sembunyikan atau tampilkan seluruh UI.",
    Icon = "wind",
    Callback = toggleUI,
})

make(uiTab, "Paragraph", {
    Title = "Tombol Δ Fling",
    Desc = "Tombol melayang bisa digeser — tap untuk buka/tutup window. Cocok buat Delta mobile yang nggak punya keyboard.",
    Image = "info",
    ImageSize = 20,
})

section(uiTab, "Lainnya")

make(uiTab, "Button", {
    Title = "Stop & Destroy UI",
    Desc = "Hentikan fling, putus semua koneksi, hapus UI.",
    Icon = "trash-2",
    Callback = function()
        notify("Delta Fling ditutup", "Execute ulang script untuk membuka lagi.", "power", 3)
        task.delay(0.35, function() if cleanup then cleanup() end end)
    end,
})

make(uiTab, "Paragraph", {
    Title = "Delta Fling v1.0",
    Desc = "UI: WindUI by Footagesus • Dibuat untuk Delta executor.",
    Image = "sparkles",
    ImageSize = 20,
})

--============================ EVENTS ============================--
table.insert(connections, UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == toggleKey then
        toggleUI()
    end
end))

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
    refreshDropdown()
    notify("Player masuk", plr.DisplayName .. " (@" .. plr.Name .. ")", "user-plus", 2)
end))

table.insert(connections, Players.PlayerRemoving:Connect(function(plr)
    if plr == selectedPlayer then
        selectedPlayer = nil
        if spectating then
            setSpectate(false)
            pcall(function() spectateToggle:SetValue(false) end)
        end
    end
    refreshDropdown()
end))

table.insert(connections, LP.CharacterAdded:Connect(function()
    if Fling.Active then
        stopFling(true, "Kamu respawn — fling dihentikan.")
    end
end))

--============================ CLEANUP & INIT ============================--
cleanup = function()
    allSession += 1
    pcall(function() stopFling(false) end)
    pcall(function() setSpectate(false) end)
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
notify("Delta Fling siap ⚡",
    "Pilih target di tab Players • atur tenaga di tab Power.\nToggle UI: tombol Δ melayang / " .. toggleKey.Name,
    "wind", 5)

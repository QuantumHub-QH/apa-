-- ==================== LOAD WINDUI ====================
local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/WindUI/WindUI/main/Loader"))()
local library = WindUI

-- ==================== INISIALISASI UI ====================
local window = library:CreateWindow({
    Title = "Delta Map Saver Pro",
    SubTitle = "Real-time Copy to rbxl/rbxlx",
    Icon = "save",
    Size = UDim2.fromOffset(520, 420),
    Theme = "Default",
    Scale = true
})

local mainTab = window:CreateTab({ Title = "Map Copier", Icon = "map" })
local settingsTab = window:CreateTab({ Title = "Settings", Icon = "settings" })

-- ==================== VARIABLES ====================
local isUIVisible = true
local toggleKey = Enum.KeyCode.RightShift
local mapNameInput = ""
local statusLabel = nil
local progressLabel = nil

-- ==================== LOGIC & ENGINE ====================
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

-- Fungsi buat update progress di UI
local function updateProgress(percent, statusText)
    if progressLabel then
        -- Bikin visual progress bar pakai teks
        local filled = math.floor(percent / 5)
        local empty = 20 - filled
        local bar = string.rep("█", filled) .. string.rep("░", empty)
        progressLabel:SetText(string.format("[%s] %d%% - %s", bar, percent, statusText))
    end
end

local function saveMapToRbxlx()
    -- 1. Cek dan bikin folder
    if not isfolder("Delta Workspace") then
        makefolder("Delta Workspace")
    end

    local finalName = (mapNameInput ~= "" and mapNameInput or "Map_" .. game.PlaceId)
    local filePath = "Delta Workspace/" .. finalName .. ".rbxlx"

    -- 2. Scanning Phase (Real-time)
    updateProgress(0, "Scanning Workspace...")
    task.wait(0.5)
    
    local totalParts = 0
    for _, obj in ipairs(game.Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("MeshPart") or obj:IsA("UnionOperation") then
            totalParts = totalParts + 1
        end
    end
    
    updateProgress(15, "Found " .. totalParts .. " parts. Initializing Engine...")
    task.wait(1)

    -- 3. Saving Phase
    updateProgress(25, "Starting SaveInstance (Don't close game!)...")
    
    local success, err = pcall(function()
        -- Coba pakai native saveinstance dulu (kalau executor support)
        if saveinstance then
            saveinstance({
                path = filePath,
                mode = "game" -- Mode game lebih ringan dan fokus ke Workspace
            })
        else
            -- Fallback ke External Loadstring (Workaround Byfron)
            local SaveInstance = loadstring(game:HttpGet("https://raw.githubusercontent.com/RobloxExploit/SaveInstance/main/main.lua"))()
            SaveInstance(filePath, "game")
        end
    end)

    -- 4. Finalize
    if success then
        updateProgress(100, "SUCCESS! Saved to: " .. filePath)
        library:Notify({
            Title = "Copy Selesai!",
            Content = "Map berhasil disave!\nLokasi: " .. filePath .. "\n\nBuka file .rbxlx ini pakai Roblox Studio, lalu Save As .rbxl",
            Duration = 10,
            Icon = "check"
        })
    else
        updateProgress(0, "FAILED! Error: " .. tostring(err))
        library:Notify({
            Title = "Save Failed!",
            Content = "Gagal save map. Error: " .. tostring(err) .. "\nKemungkinan RAM penuh atau executor gak support.",
            Duration = 8,
            Icon = "error"
        })
    end
end

-- ==================== UI ELEMENTS ====================

-- Main Tab
local copySection = mainTab:CreateSection({Title = "Copy & Save Map", Icon = "download"})

copySection:CreateInput({
    Title = "Nama File Map (Kosongkan = Pakai PlaceID)",
    Placeholder = "Contoh: Lobby, Base, dll",
    Default = "",
    Callback = function(value)
        mapNameInput = value
    end
})

-- Label buat Status & Progress Bar Visual
statusLabel = copySection:CreateLabel({
    Title = "Status: Idle. Klik tombol di bawah untuk mulai."
})

progressLabel = copySection:CreateLabel({
    Title = "[░░░░░░░░░░░░░░░░░░░░] 0% - Waiting..."
})

copySection:CreateButton({
    Title = "START COPY MAP (rbxlx)",
    Icon = "play",
    Callback = function()
        -- Jalanin di Coroutine biar UI gak langsung nge-freeze total
        task.spawn(function()
            saveMapToRbxlx()
        end)
    end
})

-- Settings Tab
local uiSection = settingsTab:CreateSection({Title = "UI & Keybind Settings", Icon = "settings"})

uiSection:CreateKeybind({
    Title = "Toggle UI Keybind",
    Default = toggleKey,
    Callback = function(key)
        toggleKey = key
    end
})

uiSection:CreateToggle({
    Title = "Show / Hide UI",
    Default = true,
    Callback = function(value)
        isUIVisible = value
        window:Toggle(value)
    end
})

-- ==================== KEYBIND LISTENER ====================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == toggleKey then
        isUIVisible = not isUIVisible
        window:Toggle(isUIVisible)
    end
end)

-- Notifikasi Awal
library:Notify({
    Title = "Delta Map Saver Loaded",
    Content = "Tekan RightShift untuk buka/tutup UI.\nHasil save berformat .rbxlx (Buka di Studio -> Save As .rbxl).",
    Duration = 6,
    Icon = "info"
})

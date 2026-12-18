-- ==================== HAPUS UI LAMA (KALAU ADA) ====================
local oldUI = game.CoreGui:FindFirstChild("DeltaMapSaver")
if oldUI then oldUI:Destroy() end

-- ==================== BUAT UI MANUAL (TANPA WINDUI) ====================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DeltaMapSaver"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game.CoreGui

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 400, 0, 300)
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -150)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = ScreenGui

-- Title Bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -60, 1, 0)
titleLabel.Position = UDim2.new(0, 10, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Delta Map Saver"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 16
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Close Button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -35, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

closeBtn.MouseButton1Click:Connect(function()
    ScreenGui.Enabled = not ScreenGui.Enabled
end)

-- Input Field
local inputFrame = Instance.new("Frame")
inputFrame.Size = UDim2.new(1, -40, 0, 40)
inputFrame.Position = UDim2.new(0, 20, 0, 60)
inputFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
inputFrame.BorderSizePixel = 0
inputFrame.Parent = mainFrame

local inputBox = Instance.new("TextBox")
inputBox.Size = UDim2.new(1, -20, 1, -10)
inputBox.Position = UDim2.new(0, 10, 0, 5)
inputBox.BackgroundTransparency = 1
inputBox.PlaceholderText = "Nama map (kosongkan = PlaceID)"
inputBox.Text = ""
inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
inputBox.TextSize = 14
inputBox.Font = Enum.Font.Gotham
inputBox.Parent = inputFrame

-- Status Label
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -40, 0, 30)
statusLabel.Position = UDim2.new(0, 20, 0, 120)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
statusLabel.TextSize = 13
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = mainFrame

-- Progress Bar Background
local progressBg = Instance.new("Frame")
progressBg.Size = UDim2.new(1, -40, 0, 20)
progressBg.Position = UDim2.new(0, 20, 0, 160)
progressBg.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
progressBg.BorderSizePixel = 0
progressBg.Parent = mainFrame

-- Progress Bar Fill
local progressFill = Instance.new("Frame")
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
progressFill.BorderSizePixel = 0
progressFill.Parent = progressBg

-- Progress Text
local progressText = Instance.new("TextLabel")
progressText.Size = UDim2.new(1, 0, 1, 0)
progressText.BackgroundTransparency = 1
progressText.Text = "0%"
progressText.TextColor3 = Color3.fromRGB(255, 255, 255)
progressText.TextSize = 12
progressText.Font = Enum.Font.GothamBold
progressText.Parent = progressBg

-- Start Button
local startBtn = Instance.new("TextButton")
startBtn.Size = UDim2.new(1, -40, 0, 45)
startBtn.Position = UDim2.new(0, 20, 0, 200)
startBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
startBtn.Text = "START COPY MAP"
startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
startBtn.TextSize = 16
startBtn.Font = Enum.Font.GothamBold
startBtn.Parent = mainFrame

-- Toggle Keybind Label
local toggleLabel = Instance.new("TextLabel")
toggleLabel.Size = UDim2.new(1, -40, 0, 25)
toggleLabel.Position = UDim2.new(0, 20, 0, 260)
toggleLabel.BackgroundTransparency = 1
toggleLabel.Text = "Press RightShift to toggle UI"
toggleLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
toggleLabel.TextSize = 11
toggleLabel.Font = Enum.Font.Gotham
toggleLabel.Parent = mainFrame

-- ==================== LOGIC SAVE MAP ====================
local UserInputService = game:GetService("UserInputService")

local function updateProgress(percent, text)
    progressFill.Size = UDim2.new(percent / 100, 0, 1, 0)
    progressText.Text = math.floor(percent) .. "%"
    statusLabel.Text = "Status: " .. text
end

local function saveMap()
    local mapName = inputBox.Text
    local fileName = (mapName ~= "" and mapName or "Map_" .. game.PlaceId) .. ".rbxlx"
    
    -- Create folder
    if not isfolder("Delta Workspace") then
        makefolder("Delta Workspace")
    end
    
    local filePath = "Delta Workspace/" .. fileName
    
    updateProgress(10, "Scanning workspace...")
    task.wait(0.5)
    
    updateProgress(25, "Starting saveinstance...")
    task.wait(0.5)
    
    local success, err = pcall(function()
        saveinstance({
            path = filePath,
            mode = "game"
        })
    end)
    
    if success then
        updateProgress(100, "SUCCESS! Saved to: " .. filePath)
        task.wait(2)
        
        -- Reset
        updateProgress(0, "Ready")
        
        -- Show notification
        local notif = Instance.new("Message")
        notif.Text = "Map saved to: " .. filePath
        notif.Parent = workspace
        game.Debris:AddItem(notif, 5)
    else
        updateProgress(0, "FAILED: " .. tostring(err))
    end
end

startBtn.MouseButton1Click:Connect(function()
    startBtn.Text = "SAVING..."
    startBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    
    task.spawn(function()
        saveMap()
        startBtn.Text = "START COPY MAP"
        startBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
    end)
end)

-- Toggle UI with RightShift
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        ScreenGui.Enabled = not ScreenGui.Enabled
    end
end)

print("[Delta Map Saver] UI Loaded! Press RightShift to toggle.")

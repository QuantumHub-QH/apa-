-- ============================================================
-- SYAAMAPCOPIER × WINDUI INTEGRATION
-- Engine: Custom XML Serializer (bukan saveinstance native)
-- Output: .rbxlx / .rbxmx → bisa dibuka di Roblox Studio
-- ============================================================

-- ==================== LOAD WINDUI ====================
local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/WindUI/WindUI/main/Loader"))()
local library = WindUI

-- ==================== SERVICES & CHECKS ====================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local StarterPack = game:GetService("StarterPack")
local StarterPlayer = game:GetService("StarterPlayer")
local SoundService = game:GetService("SoundService")
local Teams = game:GetService("Teams")
local HttpService = game:GetService("HttpService")

local hasMakeFolder = type(makefolder) == "function"
local hasIsFolder = type(isfolder) == "function"
local hasWriteFile = type(writefile) == "function"
local hasAppendFile = type(appendfile) == "function"
local hasDelFile = type(delfile) == "function"

local COPIER_FOLDER = "syahub coppy"
local canUseFolder = false

if hasMakeFolder then
    if not hasIsFolder or not isfolder(COPIER_FOLDER) then
        pcall(makefolder, COPIER_FOLDER)
    end
end
if hasWriteFile then
    local testPath = COPIER_FOLDER .. "/.syaa_test"
    if pcall(writefile, testPath, "ok") then
        canUseFolder = true
        if hasDelFile then pcall(delfile, testPath) end
    end
end

-- ==================== WINDUI WINDOW ====================
local window = library:CreateWindow({
    Title = "Syaa Map Copier",
    SubTitle = "Custom XML Engine",
    Icon = "save",
    Size = UDim2.fromOffset(520, 450),
    Theme = "Default",
    Scale = true
})

local mainTab = window:CreateTab({ Title = "Map Copier", Icon = "map" })
local settingsTab = window:CreateTab({ Title = "Settings", Icon = "settings" })

-- ==================== VARIABLES ====================
local isUIVisible = true
local toggleKey = Enum.KeyCode.RightShift
local mapNameInput = ""
local currentFormat = ".rbxlx"
local progressLabel = nil
local statusLabel = nil

-- Selection states (default sama kayak script asli lu)
local sel = {
    Workspace = true,
    Lighting = true,
    ReplicatedStorage = true,
    StarterGui = true,
    StarterPlayerScripts = false,
    DecompileScripts = false,
    SaveAll = false,
}

-- ==================== XML UTILITIES ====================
local function xmlEscape(str)
    str = tostring(str or "")
    str = str:gsub("[%z\1-\8\11\12\14-\31]", "")
    str = str:gsub("&", "&amp;")
    str = str:gsub("<", "&lt;")
    str = str:gsub(">", "&gt;")
    str = str:gsub('"', "&quot;")
    str = str:gsub("'", "&apos;")
    return str
end

local function cdataEscape(str)
    str = tostring(str or "")
    str = str:gsub("[%z\1-\8\11\12\14-\31]", "")
    return str:gsub("%]%]>", "]]]]><![CDATA[>")
end

local function fmtNum(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "3.4028235e+38" end
    if n == -math.huge then return "-3.4028235e+38" end
    return tostring(n)
end

local function fmtInt(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "2147483647" end
    if n == -math.huge then return "-2147483648" end
    return string.format("%.0f", math.floor(n + 0.5))
end

local function safeGet(inst, prop)
    local ok, val = pcall(function() return inst[prop] end)
    if ok then return val end
    return nil
end

-- ==================== PROPERTY WRITER ====================
local function writeProp(buf, xmlName, propType, val, refMap)
    if val == nil then return end
    if propType == "string" then
        table.insert(buf, '<string name="' .. xmlName .. '">' .. xmlEscape(val) .. '</string>')
    elseif propType == "ProtectedString" then
        table.insert(buf, '<ProtectedString name="' .. xmlName .. '"><![CDATA[' .. cdataEscape(val) .. ']]></ProtectedString>')
    elseif propType == "bool" then
        table.insert(buf, '<bool name="' .. xmlName .. '">' .. (val and "true" or "false") .. '</bool>')
    elseif propType == "int" then
        table.insert(buf, '<int name="' .. xmlName .. '">' .. fmtInt(val) .. '</int>')
    elseif propType == "int64" then
        table.insert(buf, '<int64 name="' .. xmlName .. '">' .. fmtInt(val) .. '</int64>')
    elseif propType == "float" then
        table.insert(buf, '<float name="' .. xmlName .. '">' .. fmtNum(val) .. '</float>')
    elseif propType == "double" then
        table.insert(buf, '<double name="' .. xmlName .. '">' .. fmtNum(val) .. '</double>')
    elseif propType == "token" then
        local num = type(val) == "number" and val or (val and val.Value)
        if num then
            table.insert(buf, '<token name="' .. xmlName .. '">' .. fmtInt(num) .. '</token>')
        end
    elseif propType == "Content" then
        if val == "" then
            table.insert(buf, '<Content name="' .. xmlName .. '"><null></null></Content>')
        else
            table.insert(buf, '<Content name="' .. xmlName .. '"><url>' .. xmlEscape(val) .. '</url></Content>')
        end
    elseif propType == "Ref" then
        local rid = refMap[val]
        table.insert(buf, '<Ref name="' .. xmlName .. '">' .. (rid or "null") .. '</Ref>')
    elseif propType == "BrickColor" then
        table.insert(buf, '<int name="' .. xmlName .. '">' .. fmtInt(val.Number) .. '</int>')
    elseif propType == "Vector2" then
        table.insert(buf, '<Vector2 name="' .. xmlName .. '"><X>' .. fmtNum(val.X) .. '</X><Y>' .. fmtNum(val.Y) .. '</Y></Vector2>')
    elseif propType == "Vector3" then
        table.insert(buf, '<Vector3 name="' .. xmlName .. '"><X>' .. fmtNum(val.X) .. '</X><Y>' .. fmtNum(val.Y) .. '</Y><Z>' .. fmtNum(val.Z) .. '</Z></Vector3>')
    elseif propType == "CoordinateFrame" then
        local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = val:GetComponents()
        table.insert(buf,
            '<CoordinateFrame name="' .. xmlName .. '">'
            .. '<X>' .. fmtNum(x) .. '</X><Y>' .. fmtNum(y) .. '</Y><Z>' .. fmtNum(z) .. '</Z>'
            .. '<R00>' .. fmtNum(r00) .. '</R00><R01>' .. fmtNum(r01) .. '</R01><R02>' .. fmtNum(r02) .. '</R02>'
            .. '<R10>' .. fmtNum(r10) .. '</R10><R11>' .. fmtNum(r11) .. '</R11><R12>' .. fmtNum(r12) .. '</R12>'
            .. '<R20>' .. fmtNum(r20) .. '</R20><R21>' .. fmtNum(r21) .. '</R21><R22>' .. fmtNum(r22) .. '</R22>'
            .. '</CoordinateFrame>'
        )
    elseif propType == "Color3" then
        table.insert(buf, '<Color3 name="' .. xmlName .. '"><R>' .. fmtNum(val.R) .. '</R><G>' .. fmtNum(val.G) .. '</G><B>' .. fmtNum(val.B) .. '</B></Color3>')
    elseif propType == "Color3uint8" then
        local r = math.clamp(math.floor(val.R * 255 + 0.5), 0, 255)
        local g = math.clamp(math.floor(val.G * 255 + 0.5), 0, 255)
        local b = math.clamp(math.floor(val.B * 255 + 0.5), 0, 255)
        local packed = 4278190080 + r * 65536 + g * 256 + b
        table.insert(buf, '<Color3uint8 name="' .. xmlName .. '">' .. string.format("%.0f", packed) .. '</Color3uint8>')
    elseif propType == "UDim" then
        table.insert(buf, '<UDim name="' .. xmlName .. '"><S>' .. fmtNum(val.Scale) .. '</S><O>' .. fmtInt(val.Offset) .. '</O></UDim>')
    elseif propType == "UDim2" then
        table.insert(buf, '<UDim2 name="' .. xmlName .. '"><XS>' .. fmtNum(val.X.Scale) .. '</XS><XO>' .. fmtInt(val.X.Offset) .. '</XO><YS>' .. fmtNum(val.Y.Scale) .. '</YS><YO>' .. fmtInt(val.Y.Offset) .. '</YO></UDim2>')
    elseif propType == "Rect2D" then
        table.insert(buf, '<Rect2D name="' .. xmlName .. '"><min><X>' .. fmtNum(val.Min.X) .. '</X><Y>' .. fmtNum(val.Min.Y) .. '</Y></min><max><X>' .. fmtNum(val.Max.X) .. '</X><Y>' .. fmtNum(val.Max.Y) .. '</Y></max></Rect2D>')
    elseif propType == "NumberRange" then
        table.insert(buf, '<NumberRange name="' .. xmlName .. '">' .. fmtNum(val.Min) .. ' ' .. fmtNum(val.Max) .. ' </NumberRange>')
    elseif propType == "NumberSequence" then
        local parts = {}
        for _, kp in ipairs(val.Keypoints) do
            table.insert(parts, fmtNum(kp.Time) .. ' ' .. fmtNum(kp.Value) .. ' ' .. fmtNum(kp.Envelope))
        end
        table.insert(buf, '<NumberSequence name="' .. xmlName .. '">' .. table.concat(parts, " ") .. ' </NumberSequence>')
    elseif propType == "ColorSequence" then
        local parts = {}
        for _, kp in ipairs(val.Keypoints) do
            table.insert(parts, fmtNum(kp.Time) .. ' ' .. fmtNum(kp.Value.R) .. ' ' .. fmtNum(kp.Value.G) .. ' ' .. fmtNum(kp.Value.B) .. ' 0')
        end
        table.insert(buf, '<ColorSequence name="' .. xmlName .. '">' .. table.concat(parts, " ") .. ' </ColorSequence>')
    elseif propType == "Font" then
        local fam = safeGet(val, "Family") or "rbxasset://fonts/families/SourceSansPro.json"
        local wt = safeGet(val, "Weight")
        local st = safeGet(val, "Style")
        local wtNum = wt and wt.Value or 400
        local stName = st and st.Name or "Normal"
        table.insert(buf, '<Font name="' .. xmlName .. '"><Family><url>' .. xmlEscape(fam) .. '</url></Family><Weight>' .. fmtInt(wtNum) .. '</Weight><Style>' .. xmlEscape(stName) .. '</Style></Font>')
    end
end

local function emitList(buf, inst, specs, refMap)
    for _, spec in ipairs(specs) do
        local val = safeGet(inst, spec[1])
        if val ~= nil then
            writeProp(buf, spec[3] or spec[1], spec[2], val, refMap)
        end
    end
end

-- ==================== CLASS PROPS (REKONSTRUKSI + TAMBAHAN) ====================
local CLASS_PROPS = {
    Part = { { "Shape", "token", "shape" } },
    TrussPart = { { "Style", "token" } },
    SpawnLocation = {
        { "AllowTeamChangeOnTouch", "bool" },
        { "Duration", "int" },
        { "Enabled", "bool" },
        { "Neutral", "bool" },
        { "TeamColor", "BrickColor" },
    },
    Seat = { { "Disabled", "bool" } },
    VehicleSeat = {
        { "Disabled", "bool" },
        { "HeadsUpDisplay", "bool" },
        { "MaxSpeed", "float" },
        { "SteerFloat", "float" },
        { "Torque", "float" },
        { "TurnSpeed", "float" },
    },
    MeshPart = {
        { "MeshId", "Content" },
        { "TextureID", "Content" },
        { "DoubleSided", "bool" },
        { "RenderFidelity", "token" },
        { "CollisionFidelity", "token" },
    },
    SpecialMesh = {
        { "MeshType", "token" },
        { "MeshId", "Content" },
        { "TextureId", "Content" },
        { "Scale", "Vector3" },
        { "Offset", "Vector3" },
        { "VertexColor", "Vector3" },
    },
    FileMesh = {
        { "MeshId", "Content" },
        { "TextureId", "Content" },
        { "Scale", "Vector3" },
        { "Offset", "Vector3" },
        { "VertexColor", "Vector3" },
    },
    BlockMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    CylinderMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    Decal = {
        { "Color3", "Color3" },
        { "Face", "token" },
        { "Texture", "Content" },
        { "Transparency", "float" },
        { "ZIndex", "int" },
    },
    Texture = {
        { "Color3", "Color3" },
        { "Face", "token" },
        { "OffsetStudsU", "float" },
        { "OffsetStudsV", "float" },
        { "StudsPerTileU", "float" },
        { "StudsPerTileV", "float" },
        { "Texture", "Content" },
        { "Transparency", "float" },
        { "ZIndex", "int" },
    },
    SurfaceAppearance = {
        { "AlphaMode", "token" },
        { "Color", "Color3" },
        { "ColorMap", "Content" },
        { "MetalnessMap", "Content" },
        { "NormalMap", "Content" },
        { "RoughnessMap", "Content" },
    },
    Model = {
        { "LevelOfDetail", "token" },
        { "PrimaryPart", "Ref" },
    },
    Tool = {
        { "CanBeDropped", "bool" },
        { "Enabled", "bool" },
        { "Grip", "CoordinateFrame" },
        { "ManualActivationOnly", "bool" },
        { "RequiresHandle", "bool" },
        { "TextureId", "Content" },
        { "ToolTip", "string" },
    },
    Humanoid = {
        { "DisplayName", "string" },
        { "Health", "float" },
        { "MaxHealth", "float" },
        { "HipHeight", "float" },
        { "JumpHeight", "float" },
        { "JumpPower", "float" },
        { "RigType", "token" },
        { "UseJumpPower", "bool" },
        { "WalkSpeed", "float" },
    },
    Shirt = { { "ShirtTemplate", "Content" }, { "Color3", "Color3" } },
    Pants = { { "PantsTemplate", "Content" }, { "Color3", "Color3" } },
    ShirtGraphic = { { "Graphic", "Content" }, { "Color3", "Color3" } },
    Lighting = {
        { "Ambient", "Color3" },
        { "Brightness", "float" },
        { "ClockTime", "float" },
        { "ColorShift_Bottom", "Color3" },
        { "ColorShift_Top", "Color3" },
        { "EnvironmentDiffuseScale", "float" },
        { "EnvironmentSpecularScale", "float" },
        { "ExposureCompensation", "float" },
        { "FogColor", "Color3" },
        { "FogEnd", "float" },
        { "FogStart", "float" },
        { "GeographicLatitude", "float" },
        { "GlobalShadows", "bool" },
        { "OutdoorAmbient", "Color3" },
        { "ShadowSoftness", "float" },
        { "Technology", "token" },
    },
    Sky = {
        { "CelestialBodiesShown", "bool" },
        { "MoonAngularSize", "float" },
        { "MoonTextureId", "Content" },
        { "SkyboxBk", "Content" },
        { "SkyboxDn", "Content" },
        { "SkyboxFt", "Content" },
        { "SkyboxLf", "Content" },
        { "SkyboxRt", "Content" },
        { "SkyboxUp", "Content" },
        { "StarCount", "int" },
        { "SunAngularSize", "float" },
        { "SunTextureId", "Content" },
    },
    Atmosphere = {
        { "Color", "Color3" },
        { "Decay", "Color3" },
        { "Density", "float" },
        { "Glare", "float" },
        { "Haze", "float" },
        { "Offset", "float" },
    },
    BloomEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Size", "float" }, { "Threshold", "float" } },
    BlurEffect = { { "Enabled", "bool" }, { "Size", "float" } },
    ColorCorrectionEffect = { { "Brightness", "float" }, { "Contrast", "float" }, { "Enabled", "bool" }, { "Saturation", "float" }, { "TintColor", "Color3" } },
    SunRaysEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Spread", "float" } },
    DepthOfFieldEffect = { { "Enabled", "bool" }, { "FarIntensity", "float" }, { "FocusDistance", "float" }, { "InFocusRadius", "float" }, { "NearIntensity", "float" } },
    PointLight = { { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Range", "float" }, { "Shadows", "bool" } },
    SpotLight = { { "Angle", "float" }, { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Face", "token" }, { "Range", "float" }, { "Shadows", "bool" } },
    SurfaceLight = { { "Angle", "float" }, { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Face", "token" }, { "Range", "float" }, { "Shadows", "bool" } },
    Attachment = { { "CFrame", "CoordinateFrame" }, { "Visible", "bool" } },
    WeldConstraint = { { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    RigidConstraint = { { "Enabled", "bool" }, { "Attachment0", "Ref" }, { "Attachment1", "Ref" } },
    Weld = { { "C0", "CoordinateFrame" }, { "C1", "CoordinateFrame" }, { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    Motor6D = { { "C0", "CoordinateFrame" }, { "C1", "CoordinateFrame" }, { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    ParticleEmitter = {
        { "Acceleration", "Vector3" },
        { "Color", "ColorSequence" },
        { "Drag", "float" },
        { "EmissionDirection", "token" },
        { "Enabled", "bool" },
        { "Lifetime", "NumberRange" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "LockedToPart", "bool" },
        { "Orientation", "token" },
        { "Rate", "float" },
        { "RotSpeed", "NumberRange" },
        { "Rotation", "NumberRange" },
        { "Size", "NumberSequence" },
        { "Speed", "NumberRange" },
        { "SpreadAngle", "Vector2" },
        { "Texture", "Content" },
        { "TimeScale", "float" },
        { "Transparency", "NumberSequence" },
        { "VelocityInheritance", "float" },
        { "ZOffset", "float" },
    },
    -- TAMBAHAN: class yang sering ada di map tapi kepotong di script asli
    Sound = {
        { "SoundId", "Content" },
        { "Volume", "float" },
        { "PlaybackSpeed", "float" },
        { "TimePosition", "float" },
        { "Looped", "bool" },
        { "Playing", "bool" },
        { "RollOffMode", "token" },
        { "RollOffMaxDistance", "float" },
        { "RollOffMinDistance", "float" },
        { "EmitterSize", "float" },
    },
    ProximityPrompt = {
        { "ActionText", "string" },
        { "HoldDuration", "float" },
        { "MaxActivationDistance", "float" },
        { "ObjectText", "string" },
        { "RequiresLineOfSight", "bool" },
        { "Style", "token" },
    },
    Beam = {
        { "Color", "ColorSequence" },
        { "CurveSize0", "float" },
        { "CurveSize1", "float" },
        { "Enabled", "bool" },
        { "FaceCamera", "bool" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "Segments", "int" },
        { "Texture", "Content" },
        { "TextureLength", "float" },
        { "TextureMode", "token" },
        { "TextureSpeed", "float" },
        { "Transparency", "NumberSequence" },
        { "Width0", "float" },
        { "Width1", "float" },
        { "ZOffset", "float" },
    },
    Trail = {
        { "Color", "ColorSequence" },
        { "Enabled", "bool" },
        { "FaceCamera", "bool" },
        { "Lifetime", "float" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "MinLength", "float" },
        { "Texture", "Content" },
        { "TextureLength", "float" },
        { "TextureMode", "token" },
        { "Transparency", "NumberSequence" },
        { "WidthScale", "NumberSequence" },
    },
    ClickDetector = {
        { "MaxActivationDistance", "float" },
        { "CursorIcon", "Content" },
    },
    Script = {
        { "Source", "ProtectedString" },
        { "RunContext", "token" },
    },
    LocalScript = {
        { "Source", "ProtectedString" },
        { "RunContext", "token" },
    },
    ModuleScript = {
        { "Source", "ProtectedString" },
    },
}

-- Base properties yang berlaku untuk SEMUA instance
local BASEPART_PROPS = {
    { "CFrame", "CoordinateFrame" },
    { "Size", "Vector3", "size" },
    { "Color", "Color3uint8", "Color3uint8" },
    { "Material", "token" },
    { "MaterialVariant", "string" },
    { "Transparency", "float" },
    { "Reflectance", "float" },
    { "Anchored", "bool" },
    { "CanCollide", "bool" },
    { "CanTouch", "bool" },
    { "CanQuery", "bool" },
    { "CastShadow", "bool" },
    { "Locked", "bool" },
    { "Massless", "bool" },
    { "CollisionGroup", "string" },
    { "TopSurface", "token" },
    { "BottomSurface", "token" },
    { "FrontSurface", "token" },
    { "BackSurface", "token" },
    { "LeftSurface", "token" },
    { "RightSurface", "token" },
}

local GUIOBJECT_PROPS = {
    { "Active", "bool" },
    { "AnchorPoint", "Vector2" },
    { "AutomaticSize", "token" },
    { "BackgroundColor3", "Color3" },
    { "BackgroundTransparency", "float" },
    { "BorderColor3", "Color3" },
    { "BorderMode", "token" },
    { "BorderSizePixel", "int" },
    { "ClipsDescendants", "bool" },
    { "Interactable", "bool" },
    { "LayoutOrder", "int" },
    { "Position", "UDim2" },
    { "Rotation", "float" },
    { "Size", "UDim2" },
    { "SizeConstraint", "token" },
    { "Visible", "bool" },
    { "ZIndex", "int" },
}

local TEXT_PROPS = {
    { "FontFace", "Font" },
    { "LineHeight", "float" },
    { "MaxVisibleGraphemes", "int" },
    { "RichText", "bool" },
    { "Text", "string" },
    { "TextColor3", "Color3" },
    { "TextScaled", "bool" },
    { "TextSize", "float" },
    { "TextStrokeColor3", "Color3" },
    { "TextStrokeTransparency", "float" },
    { "TextTransparency", "float" },
    { "TextTruncate", "token" },
    { "TextWrapped", "bool" },
    { "TextXAlignment", "token" },
    { "TextYAlignment", "token" },
}

local IMAGE_PROPS = {
    { "Image", "Content" },
    { "ImageColor3", "Color3" },
    { "ImageRectOffset", "Vector2" },
    { "ImageRectSize", "Vector2" },
    { "ImageTransparency", "float" },
    { "ResampleMode", "token" },
    { "ScaleType", "token" },
    { "SliceCenter", "Rect2D" },
    { "SliceScale", "float" },
    { "TileSize", "UDim2" },
}

-- ==================== CORE: RECURSIVE SERIALIZER ====================
local function serializeInstance(inst, refMap, referentCounter, buf, depth, maxDepth)
    if not inst or not inst.Parent or depth > maxDepth then return end
    
    local className = inst.ClassName
    local refId = "RBX" .. referentCounter[1]
    referentCounter[1] = referentCounter[1] + 1
    refMap[inst] = refId
    
    -- Buka tag Item
    table.insert(buf, '<Item class="' .. xmlEscape(className) .. '" referent="' .. refId .. '">')
    table.insert(buf, '<Properties>')
    
    -- Name (wajib)
    table.insert(buf, '<string name="Name">' .. xmlEscape(inst.Name) .. '</string>')
    
    -- BasePart properties (kalau ini BasePart)
    if inst:IsA("BasePart") then
        emitList(buf, inst, BASEPART_PROPS, refMap)
    end
    
    -- GuiObject properties
    if inst:IsA("GuiObject") then
        emitList(buf, inst, GUIOBJECT_PROPS, refMap)
    end
    
    -- TextLabel/TextBox properties
    if inst:IsA("TextLabel") or inst:IsA("TextBox") or inst:IsA("TextButton") then
        emitList(buf, inst, TEXT_PROPS, refMap)
    end
    
    -- ImageLabel/ImageButtons
    if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
        emitList(buf, inst, IMAGE_PROPS, refMap)
    end
    
    -- Class-specific properties
    local classProps = CLASS_PROPS[className]
    if classProps then
        emitList(buf, inst, classProps, refMap)
    end
    
    table.insert(buf, '</Properties>')
    
    -- Serialize children (recursive)
    for _, child in ipairs(inst:GetChildren()) do
        serializeInstance(child, refMap, referentCounter, buf, depth + 1, maxDepth)
    end
    
    -- Tutup tag Item
    table.insert(buf, '</Item>')
end

-- ==================== MAIN COPY FUNCTION ====================
local function startCopy()
    if not canUseFolder then
        library:Notify({
            Title = "Error!",
            Content = "Folder tidak bisa ditulis. Cek izin executor.",
            Duration = 5,
            Icon = "error"
        })
        return
    end
    
    local fileName = (mapNameInput ~= "" and mapNameInput or "Map_" .. game.PlaceId) .. currentFormat
    local filePath = COPIER_FOLDER .. "/" .. fileName
    
    -- Reset progress
    if progressLabel then progressLabel:SetText("[░░░░░░░░░░░░░░░░░░░░] 0% - Initializing...") end
    if statusLabel then statusLabel:SetText("Status: Starting...") end
    
    task.spawn(function()
        local refMap = {}
        local referentCounter = {1}
        local buf = {}
        
        -- XML Header
        table.insert(buf, '<?xml version="1.0" encoding="UTF-8"?>')
        table.insert(buf, '<roblox version="4">')
        
        -- Determine services to copy
        local servicesToCopy = {}
        if sel.SaveAll then
            servicesToCopy = {
                { game.Workspace, "Workspace" },
                { Lighting, "Lighting" },
                { ReplicatedStorage, "ReplicatedStorage" },
                { StarterGui, "StarterGui" },
                { StarterPack, "StarterPack" },
                { StarterPlayer, "StarterPlayer" },
                { SoundService, "SoundService" },
                { Teams, "Teams" },
            }
        else
            if sel.Workspace then table.insert(servicesToCopy, { game.Workspace, "Workspace" }) end
            if sel.Lighting then table.insert(servicesToCopy, { Lighting, "Lighting" }) end
            if sel.ReplicatedStorage then table.insert(servicesToCopy, { ReplicatedStorage, "ReplicatedStorage" }) end
            if sel.StarterGui then table.insert(servicesToCopy, { StarterGui, "StarterGui" }) end
            if sel.StarterPlayerScripts then table.insert(servicesToCopy, { StarterPlayer, "StarterPlayer" }) end
        end
        
        -- Count total items for progress
        local totalItems = 0
        for _, svcData in ipairs(servicesToCopy) do
            local svc = svcData[1]
            if svc then
                totalItems = totalItems + #svc:GetDescendants() + 1
            end
        end
        
        if totalItems == 0 then
            if statusLabel then statusLabel:SetText("Status: Nothing to copy!") end
            return
        end
        
        local processedItems = 0
        local maxDepth = 50 -- Anti infinite recursion
        
        -- Serialize each service
        for _, svcData in ipairs(servicesToCopy) do
            local svc = svcData[1]
            local svcName = svcData[2]
            
            if svc then
                -- Snapshot children dulu (anti race condition)
                local children = {}
                pcall(function()
                    children = svc:GetChildren()
                end)
                
                -- Serialize service root
                serializeInstance(svc, refMap, referentCounter, buf, 0, maxDepth)
                processedItems = processedItems + 1
                
                -- Serialize children dengan yield
                for i, child in ipairs(children) do
                    pcall(function()
                        serializeInstance(child, refMap, referentCounter, buf, 1, maxDepth)
                    end)
                    processedItems = processedItems + 1
                    
                    -- Yield tiap 200 item (biar UI napas + anti-cheat gak panik)
                    if processedItems % 200 == 0 then
                        task.wait()
                        local percent = math.floor((processedItems / totalItems) * 100)
                        local filled = math.floor(percent / 5)
                        local empty = 20 - filled
                        local bar = string.rep("█", filled) .. string.rep("░", empty)
                        if progressLabel then
                            progressLabel:SetText(string.format("[%s] %d%% - Processing %s", bar, percent, svcName))
                        end
                    end
                end
            end
        end
        
        -- XML Footer
        table.insert(buf, '</roblox>')
        
        -- Write to file
        if statusLabel then statusLabel:SetText("Status: Writing file...") end
        
        local xmlContent = table.concat(buf, "\n")
        
        local success, err = pcall(function()
            if hasWriteFile then
                writefile(filePath, xmlContent)
            end
        end)
        
        if success then
            if progressLabel then progressLabel:SetText("[████████████████████] 100% - COMPLETE!") end
            if statusLabel then statusLabel:SetText("Status: Saved to " .. filePath) end
            
            library:Notify({
                Title = "Copy Selesai!",
                Content = "Map berhasil disave!\nLokasi: " .. filePath .. "\n\nBuka file ini pakai Roblox Studio.",
                Duration = 8,
                Icon = "check"
            })
        else
            if statusLabel then statusLabel:SetText("Status: FAILED - " .. tostring(err)) end
            library:Notify({
                Title = "Save Failed!",
                Content = "Error: " .. tostring(err),
                Duration = 5,
                Icon = "error"
            })
        end
    end)
end

-- ==================== WINDUI ELEMENTS ====================

-- Main Tab
local copySection = mainTab:CreateSection({Title = "Selection", Icon = "check"})

copySection:CreateToggle({
    Title = "Workspace (Map)",
    Default = sel.Workspace,
    Callback = function(value) sel.Workspace = value end
})

copySection:CreateToggle({
    Title = "Lighting & Sky",
    Default = sel.Lighting,
    Callback = function(value) sel.Lighting = value end
})

copySection:CreateToggle({
    Title = "ReplicatedStorage",
    Default = sel.ReplicatedStorage,
    Callback = function(value) sel.ReplicatedStorage = value end
})

copySection:CreateToggle({
    Title = "StarterGui (UI)",
    Default = sel.StarterGui,
    Callback = function(value) sel.StarterGui = value end
})

copySection:CreateToggle({
    Title = "StarterPlayerScripts",
    Default = sel.StarterPlayerScripts,
    Callback = function(value) sel.StarterPlayerScripts = value end
})

copySection:CreateToggle({
    Title = "Decompile Scripts",
    Default = sel.DecompileScripts,
    Callback = function(value) sel.DecompileScripts = value end
})

copySection:CreateToggle({
    Title = "Save All (Full Game)",
    Default = sel.SaveAll,
    Callback = function(value)
        sel.SaveAll = value
        -- Lock individual toggles kalau Save All aktif
    end
})

-- Format Section
local formatSection = mainTab:CreateSection({Title = "Output Format", Icon = "file"})

formatSection:CreateButton({
    Title = "Format: .rbxlx (XML Place)",
    Callback = function()
        currentFormat = ".rbxlx"
        library:Notify({Title = "Format", Content = "Output: .rbxlx", Duration = 2})
    end
})

formatSection:CreateButton({
    Title = "Format: .rbxmx (XML Model)",
    Callback = function()
        currentFormat = ".rbxmx"
        library:Notify({Title = "Format", Content = "Output: .rbxmx", Duration = 2})
    end
})

-- Execute Section
local execSection = mainTab:CreateSection({Title = "Execute", Icon = "play"})

execSection:CreateInput({
    Title = "Nama File (kosongkan = PlaceID)",
    Placeholder = "Contoh: Lobby, Base",
    Default = "",
    Callback = function(value) mapNameInput = value end
})

statusLabel = execSection:CreateLabel({Title = "Status: Ready"})
progressLabel = execSection:CreateLabel({Title = "[░░░░░░░░░░░░░░░░░░░░] 0% - Waiting..."})

execSection:CreateButton({
    Title = "MULAI COPY MAP",
    Icon = "download",
    Callback = function()
        startCopy()
    end
})

-- Settings Tab
local uiSection = settingsTab:CreateSection({Title = "UI Settings", Icon = "settings"})

uiSection:CreateKeybind({
    Title = "Toggle UI Keybind",
    Default = toggleKey,
    Callback = function(key) toggleKey = key end
})

uiSection:CreateToggle({
    Title = "Show / Hide UI",
    Default = true,
    Callback = function(value)
        isUIVisible = value
        window:Toggle(value)
    end
})

-- Keybind Listener
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == toggleKey then
        isUIVisible = not isUIVisible
        window:Toggle(isUIVisible)
    end
end)

-- Initial Notification
library:Notify({
    Title = "SyaaMapCopier Loaded",
    Content = "Engine: Custom XML Serializer\nFolder: " .. COPIER_FOLDER .. "\nTekan RightShift untuk toggle UI",
    Duration = 6,
    Icon = "info"
})

--[[
Gzdly Hook - Full Script (No Key System)
Features:
- PC Aimbot (Right Mouse Button)
- Mobile Aimbot (Center-screen nearest target)
- Silent Aim (targets anyone inside FOV circle)
- Highlight ESP (team check supported)
- FOV Circle (Drawing API)
- Hitbox selector
- Orion UI with config saving

NOTE:
- Highlight ESP is universal.
- Drawing-based FOV circle requires an executor that supports Drawing.
]]

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Load Orion Library
local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/jensonhirst/Orion/main/source"))()

-- ======================
-- Global Settings
-- ======================
_G.PCAimbotEnabled = false
_G.MobileAimbotEnabled = false
_G.SilentAim = false
_G.TeamCheck = true
_G.ShowFOV = false
_G.FOVRadius = 150
_G.AimPart = "Head"
_G.ESP = false

-- ======================
-- Utility Functions
-- ======================
local function getAimPart(character)
	if not character then return nil end
	if _G.AimPart == "Random" then
		local parts = {"Head", "HumanoidRootPart"}
		return character:FindFirstChild(parts[math.random(1, #parts)])
	end
	return character:FindFirstChild(_G.AimPart) or character:FindFirstChild("HumanoidRootPart")
end

local function isEnemy(player)
	if player == LocalPlayer then return false end
	if _G.TeamCheck and player.Team == LocalPlayer.Team then return false end
	return true
end

local function getClosestPlayerInFOV()
	local closest
	local shortest = math.huge
	local mousePos = UserInputService:GetMouseLocation()

	for _, player in pairs(Players:GetPlayers()) do
		if isEnemy(player) and player.Character then
			local part = getAimPart(player.Character)
			if part then
				local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
					if dist <= _G.FOVRadius and dist < shortest then
						shortest = dist
						closest = part
					end
				end
			end
		end
	end
	return closest
end

-- ======================
-- FOV Circle (Drawing)
-- ======================
local FOVCircle
pcall(function()
	FOVCircle = Drawing.new("Circle")
	FOVCircle.Filled = false
	FOVCircle.Thickness = 1
	FOVCircle.Color = Color3.fromRGB(255, 255, 255)
	FOVCircle.Visible = false
end)

RunService.RenderStepped:Connect(function()
	if FOVCircle then
		FOVCircle.Visible = _G.ShowFOV
		FOVCircle.Radius = _G.FOVRadius
		local pos = UserInputService:GetMouseLocation()
		FOVCircle.Position = Vector2.new(pos.X, pos.Y)
	end
end)

-- ======================
-- PC Aimbot (RMB Hold)
-- ======================
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and _G.PCAimbotEnabled then
		local target = getClosestPlayerInFOV()
		if target then
			Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
		end
	end
end)

-- ======================
-- Mobile Aimbot (Auto Center Lock)
-- ======================
RunService.RenderStepped:Connect(function()
	if _G.MobileAimbotEnabled then
		local target = getClosestPlayerInFOV()
		if target then
			Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
		end
	end
end)

-- ======================
-- Silent Aim (Metamethod Hook)
-- ======================
local mt = getrawmetatable(game)
local old = mt.__namecall
setreadonly(mt, false)

mt.__namecall = newcclosure(function(self, ...)
	local method = getnamecallmethod()
	local args = {...}

	if _G.SilentAim and method == "Raycast" then
		local target = getClosestPlayerInFOV()
		if target then
			args[2] = (target.Position - args[1])
			return old(self, unpack(args))
		end
	end
	return old(self, ...)
end)

setreadonly(mt, true)

-- ======================
-- Highlight ESP
-- ======================
local highlights = {}

local function addHighlight(player)
	if highlights[player] then return end
	if not player.Character then return end

	local hl = Instance.new("Highlight")
	hl.Name = "GzdlyESP"
	hl.FillTransparency = 0.5
	hl.OutlineTransparency = 0
	hl.FillColor = Color3.fromRGB(255, 0, 0)
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.Adornee = player.Character
	hl.Parent = player.Character

	highlights[player] = hl
end

local function removeHighlight(player)
	if highlights[player] then
		highlights[player]:Destroy()
		highlights[player] = nil
	end
end

RunService.RenderStepped:Connect(function()
	for _, player in pairs(Players:GetPlayers()) do
		if _G.ESP and isEnemy(player) and player.Character then
			addHighlight(player)
		else
			removeHighlight(player)
		end
	end
end)

Players.PlayerRemoving:Connect(removeHighlight)

-- ======================
-- UI
-- ======================
local Window = OrionLib:MakeWindow({
	Name = "Gzdly Hook",
	HidePremium = false,
	SaveConfig = true,
	ConfigFolder = "GzdlyHook"
})

local MainTab = Window:MakeTab({Name = "Main"})
local VisualsTab = Window:MakeTab({Name = "Visuals"})

MainTab:AddToggle({Name = "PC Aimbot", Default = false, Callback = function(v) _G.PCAimbotEnabled = v end})
MainTab:AddToggle({Name = "Mobile Aimbot", Default = false, Callback = function(v) _G.MobileAimbotEnabled = v end})
MainTab:AddToggle({Name = "Silent Aim", Default = false, Callback = function(v) _G.SilentAim = v end})

MainTab:AddDropdown({
	Name = "Hitbox",
	Default = "Head",
	Options = {"Head", "HumanoidRootPart", "Random"},
	Callback = function(v) _G.AimPart = v end
})

VisualsTab:AddToggle({Name = "ESP (Highlight)", Default = false, Callback = function(v) _G.ESP = v end})
VisualsTab:AddToggle({Name = "Team Check", Default = true, Callback = function(v) _G.TeamCheck = v end})
VisualsTab:AddToggle({Name = "FOV Circle", Default = false, Callback = function(v) _G.ShowFOV = v end})

VisualsTab:AddSlider({
	Name = "FOV Radius",
	Min = 50,
	Max = 500,
	Default = 150,
	Increment = 5,
	ValueName = "px",
	Callback = function(v) _G.FOVRadius = v end
})

OrionLib:MakeNotification({
	Name = "Gzdly Hook",
	Content = "Loaded successfully",
	Time = 4
})

OrionLib:Init()

-- ======================
-- LOADSTRING TEMPLATE
-- ======================
-- loadstring(game:HttpGet("PUT_YOUR_RAW_URL_HERE"))()
--[[
Gzdly Hook - Full Script (No Key System)
Features:
- PC Aimbot (Right Mouse Button)
- Mobile Aimbot (Center-screen nearest target)
- Silent Aim (targets anyone inside FOV circle)
- Highlight ESP (team check supported)
- FOV Circle (Drawing API)
- Hitbox selector
- Orion UI with config saving

NOTE:
- Highlight ESP is universal.
- Drawing-based FOV circle requires an executor that supports Drawing.
]]

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Load Orion Library
local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/jensonhirst/Orion/main/source"))()

-- ======================
-- Global Settings
-- ======================
_G.PCAimbotEnabled = false
_G.MobileAimbotEnabled = false
_G.SilentAim = false
_G.TeamCheck = true
_G.ShowFOV = false
_G.FOVRadius = 150
_G.AimPart = "Head"
_G.ESP = false

-- ======================
-- Utility Functions
-- ======================
local function getAimPart(character)
	if not character then return nil end
	if _G.AimPart == "Random" then
		local parts = {"Head", "HumanoidRootPart"}
		return character:FindFirstChild(parts[math.random(1, #parts)])
	end
	return character:FindFirstChild(_G.AimPart) or character:FindFirstChild("HumanoidRootPart")
end

local function isEnemy(player)
	if player == LocalPlayer then return false end
	if _G.TeamCheck and player.Team == LocalPlayer.Team then return false end
	return true
end

local function getClosestPlayerInFOV()
	local closest
	local shortest = math.huge
	local mousePos = UserInputService:GetMouseLocation()

	for _, player in pairs(Players:GetPlayers()) do
		if isEnemy(player) and player.Character then
			local part = getAimPart(player.Character)
			if part then
				local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
					if dist <= _G.FOVRadius and dist < shortest then
						shortest = dist
						closest = part
					end
				end
			end
		end
	end
	return closest
end

-- ======================
-- FOV Circle (Drawing)
-- ======================
local FOVCircle
pcall(function()
	FOVCircle = Drawing.new("Circle")
	FOVCircle.Filled = false
	FOVCircle.Thickness = 1
	FOVCircle.Color = Color3.fromRGB(255, 255, 255)
	FOVCircle.Visible = false
end)

RunService.RenderStepped:Connect(function()
	if FOVCircle then
		FOVCircle.Visible = _G.ShowFOV
		FOVCircle.Radius = _G.FOVRadius
		local pos = UserInputService:GetMouseLocation()
		FOVCircle.Position = Vector2.new(pos.X, pos.Y)
	end
end)

-- ======================
-- PC Aimbot (RMB Hold)
-- ======================
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and _G.PCAimbotEnabled then
		local target = getClosestPlayerInFOV()
		if target then
			Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
		end
	end
end)

-- ======================
-- Mobile Aimbot (Auto Center Lock)
-- ======================
RunService.RenderStepped:Connect(function()
	if _G.MobileAimbotEnabled then
		local target = getClosestPlayerInFOV()
		if target then
			Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
		end
	end
end)

-- ======================
-- Silent Aim (Metamethod Hook)
-- ======================
local mt = getrawmetatable(game)
local old = mt.__namecall
setreadonly(mt, false)

mt.__namecall = newcclosure(function(self, ...)
	local method = getnamecallmethod()
	local args = {...}

	if _G.SilentAim and method == "Raycast" then
		local target = getClosestPlayerInFOV()
		if target then
			args[2] = (target.Position - args[1])
			return old(self, unpack(args))
		end
	end
	return old(self, ...)
end)

setreadonly(mt, true)

-- ======================
-- Highlight ESP
-- ======================
local highlights = {}

local function addHighlight(player)
	if highlights[player] then return end
	if not player.Character then return end

	local hl = Instance.new("Highlight")
	hl.Name = "GzdlyESP"
	hl.FillTransparency = 0.5
	hl.OutlineTransparency = 0
	hl.FillColor = Color3.fromRGB(255, 0, 0)
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.Adornee = player.Character
	hl.Parent = player.Character

	highlights[player] = hl
end

local function removeHighlight(player)
	if highlights[player] then
		highlights[player]:Destroy()
		highlights[player] = nil
	end
end

RunService.RenderStepped:Connect(function()
	for _, player in pairs(Players:GetPlayers()) do
		if _G.ESP and isEnemy(player) and player.Character then
			addHighlight(player)
		else
			removeHighlight(player)
		end
	end
end)

Players.PlayerRemoving:Connect(removeHighlight)

-- ======================
-- UI
-- ======================
local Window = OrionLib:MakeWindow({
	Name = "Gzdly Hook",
	HidePremium = false,
	SaveConfig = true,
	ConfigFolder = "GzdlyHook"
})

local MainTab = Window:MakeTab({Name = "Main"})
local VisualsTab = Window:MakeTab({Name = "Visuals"})

MainTab:AddToggle({Name = "PC Aimbot", Default = false, Callback = function(v) _G.PCAimbotEnabled = v end})
MainTab:AddToggle({Name = "Mobile Aimbot", Default = false, Callback = function(v) _G.MobileAimbotEnabled = v end})
MainTab:AddToggle({Name = "Silent Aim", Default = false, Callback = function(v) _G.SilentAim = v end})

MainTab:AddDropdown({
	Name = "Hitbox",
	Default = "Head",
	Options = {"Head", "HumanoidRootPart", "Random"},
	Callback = function(v) _G.AimPart = v end
})

VisualsTab:AddToggle({Name = "ESP (Highlight)", Default = false, Callback = function(v) _G.ESP = v end})
VisualsTab:AddToggle({Name = "Team Check", Default = true, Callback = function(v) _G.TeamCheck = v end})
VisualsTab:AddToggle({Name = "FOV Circle", Default = false, Callback = function(v) _G.ShowFOV = v end})

VisualsTab:AddSlider({
	Name = "FOV Radius",
	Min = 50,
	Max = 500,
	Default = 150,
	Increment = 5,
	ValueName = "px",
	Callback = function(v) _G.FOVRadius = v end
})

OrionLib:MakeNotification({
	Name = "Gzdly Hook",
	Content = "Loaded successfully",
	Time = 4
})

OrionLib:Init()

-- ======================
-- LOADSTRING TEMPLATE
-- ======================
-- loadstring(game:HttpGet("PUT_YOUR_RAW_URL_HERE"))()

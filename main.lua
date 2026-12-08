local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ตั้งค่าสถานะเริ่มต้น
local states = {
	CritHitbox = false,
	GodMode = false
}

-- สร้าง ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CombatMenuUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- กรอบเมนูหลัก
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 240, 0, 155)
mainFrame.Position = UDim2.new(0.05, 0, 0.35, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

-- หัวข้อเมนู
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
title.Text = "Saimai Combat UI"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = title

-- ฟังก์ชันสร้างปุ่มเปิด/ปิด
local function createToggleButton(text, yPos, key, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.88, 0, 0, 42)
	btn.Position = UDim2.new(0.06, 0, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(55, 55, 68)
	btn.Text = text .. ": OFF"
	btn.TextColor3 = Color3.fromRGB(230, 230, 230)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.Parent = mainFrame

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		states[key] = not states[key]
		local active = states[key]
		btn.Text = text .. (active and ": ON" or ": OFF")
		btn.BackgroundColor3 = active and Color3.fromRGB(45, 155, 95) or Color3.fromRGB(55, 55, 68)
		callback(active)
	end)
end

-- 1) ฟังก์ชันตีไม้คริ 100 / ตีโดนง่าย (ตัวอย่างฝั่ง Client / Hitbox)
createToggleButton("ไม้คริ 100 / ตีโดนง่าย", 48, "CritHitbox", function(enabled)
	-- ตัวอย่าง: ขยายส่วนรับดาเมจของเป้าหมายอื่นฝั่ง Local หรือส่งค่าไปที่ RemoteEvent ของเกม
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer ~= player and otherPlayer.Character then
			local root = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.Size = enabled and Vector3.new(12, 12, 12) or Vector3.new(2, 2, 1)
				root.Transparency = enabled and 0.7 or 1
			end
		end
	end
end)

-- 2) ฟังก์ชันหัวแข็งตีไม่ตาย (ตัวอย่างฝั่ง Client)
local godConn
createToggleButton("หัวแข็ง ตีไม่ตาย", 98, "GodMode", function(enabled)
	if godConn then
		godConn:Disconnect()
		godConn = nil
	end

	if enabled then
		godConn = RunService.Heartbeat:Connect(function()
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if hum.MaxHealth < 100000 then
					hum.MaxHealth = 100000
				end
				if hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
			end
		end)
	end
end)local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ตั้งค่าสถานะเริ่มต้น
local states = {
	CritHitbox = false,
	GodMode = false
}

-- สร้าง ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CombatMenuUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- กรอบเมนูหลัก
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 240, 0, 155)
mainFrame.Position = UDim2.new(0.05, 0, 0.35, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

-- หัวข้อเมนู
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
title.Text = "Saimai Combat UI"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = title

-- ฟังก์ชันสร้างปุ่มเปิด/ปิด
local function createToggleButton(text, yPos, key, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.88, 0, 0, 42)
	btn.Position = UDim2.new(0.06, 0, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(55, 55, 68)
	btn.Text = text .. ": OFF"
	btn.TextColor3 = Color3.fromRGB(230, 230, 230)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.Parent = mainFrame

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		states[key] = not states[key]
		local active = states[key]
		btn.Text = text .. (active and ": ON" or ": OFF")
		btn.BackgroundColor3 = active and Color3.fromRGB(45, 155, 95) or Color3.fromRGB(55, 55, 68)
		callback(active)
	end)
end

-- 1) ฟังก์ชันตีไม้คริ 100 / ตีโดนง่าย (ตัวอย่างฝั่ง Client / Hitbox)
createToggleButton("ไม้คริ 100 / ตีโดนง่าย", 48, "CritHitbox", function(enabled)
	-- ตัวอย่าง: ขยายส่วนรับดาเมจของเป้าหมายอื่นฝั่ง Local หรือส่งค่าไปที่ RemoteEvent ของเกม
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer ~= player and otherPlayer.Character then
			local root = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.Size = enabled and Vector3.new(12, 12, 12) or Vector3.new(2, 2, 1)
				root.Transparency = enabled and 0.7 or 1
			end
		end
	end
end)

-- 2) ฟังก์ชันหัวแข็งตีไม่ตาย (ตัวอย่างฝั่ง Client)
local godConn
createToggleButton("หัวแข็ง ตีไม่ตาย", 98, "GodMode", function(enabled)
	if godConn then
		godConn:Disconnect()
		godConn = nil
	end

	if enabled then
		godConn = RunService.Heartbeat:Connect(function()
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if hum.MaxHealth < 100000 then
					hum.MaxHealth = 100000
				end
				if hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
			end
		end)
	end
end)

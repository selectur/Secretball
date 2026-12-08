local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ล้าง UI เก่าก่อนสร้างใหม่
for _, name in ipairs({"CombatMenuUI", "SaimaiCombatUI", "SaimaiJKL_UI", "SaimaiCustomUI"}) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local states = {
	HeadShield = false,
	FastWalk = false,
	ArmorLock = false,
	Minimized = false
}

local WALK_SPEED_ON = 32
local WALK_SPEED_OFF = 16

local function freeMouse()
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end

freeMouse()

-- สร้าง UI
local gui = Instance.new("ScreenGui")
gui.Name = "SaimaiCustomUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 270, 0, 232)
mainFrame.Position = UDim2.new(0.06, 0, 0.30, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.ZIndex = 100
mainFrame.Parent = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = Color3.fromRGB(36, 36, 48)
topBar.BorderSizePixel = 0
topBar.ZIndex = 101
topBar.Parent = mainFrame

Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -90, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Saimai UI (J = เมาส์)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.ZIndex = 102
title.Parent = topBar

-- ปุ่มปลดเมาส์บนหัวเมนู
local mouseBtn = Instance.new("TextButton")
mouseBtn.Size = UDim2.new(0, 42, 0, 26)
mouseBtn.Position = UDim2.new(1, -86, 0.5, -13)
mouseBtn.BackgroundColor3 = Color3.fromRGB(65, 95, 165)
mouseBtn.Text = "เมาส์"
mouseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
mouseBtn.Font = Enum.Font.GothamBold
mouseBtn.TextSize = 11
mouseBtn.ZIndex = 103
mouseBtn.Parent = topBar

Instance.new("UICorner", mouseBtn).CornerRadius = UDim.new(0, 6)
mouseBtn.Activated:Connect(freeMouse)

-- ปุ่มย่อ/ขยายเมนู
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 34, 0, 26)
minBtn.Position = UDim2.new(1, -40, 0.5, -13)
minBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 74)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 16
minBtn.ZIndex = 103
minBtn.Parent = topBar

Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, 0, 1, -38)
content.Position = UDim2.new(0, 0, 0, 38)
content.BackgroundTransparency = 1
content.ZIndex = 101
content.Parent = mainFrame

minBtn.Activated:Connect(function()
	states.Minimized = not states.Minimized
	content.Visible = not states.Minimized
	minBtn.Text = states.Minimized and "+" or "-"
	mainFrame.Size = states.Minimized and UDim2.new(0, 270, 0, 38) or UDim2.new(0, 270, 0, 232)
end)

local function createToggle(labelText, yPos, key, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.88, 0, 0, 44)
	btn.Position = UDim2.new(0.06, 0, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(52, 52, 68)
	btn.Text = labelText .. " : OFF"
	btn.TextColor3 = Color3.fromRGB(245, 245, 245)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.AutoButtonColor = false
	btn.Active = true
	btn.ZIndex = 105
	btn.Parent = content

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local busy = false
	local function toggle()
		if busy then return end
		busy = true
		states[key] = not states[key]
		local isOn = states[key]
		btn.Text = labelText .. (isOn and " : ON" or " : OFF")
		btn.BackgroundColor3 = isOn and Color3.fromRGB(35, 165, 95) or Color3.fromRGB(52, 52, 68)
		task.spawn(function()
			pcall(callback, isOn)
		end)
		task.wait(0.15)
		busy = false
	end

	btn.MouseButton1Click:Connect(toggle)
	btn.Activated:Connect(toggle)
end

-- 1) หัวแข็ง: กันโดนตีหัว / กันล้ม / ดันเลือดฝั่ง Local
local headShieldConn
createToggle("หัวแข็ง กันตีหัว", 10, "HeadShield", function(on)
	if headShieldConn then
		headShieldConn:Disconnect()
		headShieldConn = nil
	end

	local function applyShield(char)
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not on)
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not on)
			if on then
				hum.MaxHealth = math.max(hum.MaxHealth, 100000)
				if hum.Health > 0 and hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
			end
		end
		local head = char:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			head:SetAttribute("Shielded", on)
		end
	end

	applyShield(player.Character)
	if on then
		headShieldConn = RunService.Heartbeat:Connect(function()
			applyShield(player.Character)
		end)
	end
end)

-- 2) WalkSpeed: ปรับความเร็วเดิน/วิ่ง
local walkConn
createToggle("WalkSpeed (" .. WALK_SPEED_ON .. ")", 62, "FastWalk", function(on)
	if walkConn then
		walkConn:Disconnect()
		walkConn = nil
	end

	local function setSpeed()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = on and WALK_SPEED_ON or WALK_SPEED_OFF
		end
	end

	setSpeed()
	if on then
		walkConn = RunService.Heartbeat:Connect(setSpeed)
	end
end)

-- 3) เกราะไม่ลด: ดันค่า Armor/Shield/เกราะในตัวละครหรือค่าสถานะฝั่ง Local
local armorConn
local savedArmorValues = {}

createToggle("เกราะไม่ลด", 114, "ArmorLock", function(on)
	if armorConn then
		armorConn:Disconnect()
		armorConn = nil
	end

	local function isArmorName(name)
		local n = string.lower(name)
		return string.find(n, "armor") or string.find(n, "shield") or string.find(n, "เกราะ")
	end

	local function scanAndLock()
		local targets = {}
		if player.Character then
			table.insert(targets, player.Character)
		end
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			table.insert(targets, leaderstats)
		end
		for _, child in ipairs(player:GetChildren()) do
			if child:IsA("Folder") or child:IsA("Configuration") then
				table.insert(targets, child)
			end
		end

		for _, root in ipairs(targets) do
			for _, obj in ipairs(root:GetDescendants()) do
				if (obj:IsA("NumberValue") or obj:IsA("IntValue")) and isArmorName(obj.Name) then
					if savedArmorValues[obj] == nil then
						savedArmorValues[obj] = math.max(obj.Value, 100)
					end
					if obj.Value < savedArmorValues[obj] then
						obj.Value = savedArmorValues[obj]
					end
				elseif obj:IsA("Humanoid") and isArmorName(obj.Name) then
					-- เผื่อบางเกมใช้ค่าอื่น
				end
			end
		end

		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			local attrName = "Armor"
			local curAttr = hum:GetAttribute(attrName)
			if type(curAttr) == "number" then
				if savedArmorValues[hum] == nil then
					savedArmorValues[hum] = math.max(curAttr, 100)
				end
				if curAttr < savedArmorValues[hum] then
					hum:SetAttribute(attrName, savedArmorValues[hum])
				end
			end
		end
	end

	if on then
		scanAndLock()
		armorConn = RunService.Heartbeat:Connect(scanAndLock)
	end
end)

-- คีย์ลัด J ปลดล็อกเมาส์
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.J then
		freeMouse()
	end
end)

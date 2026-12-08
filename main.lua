local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("SaimaiCombatUI")
if oldGui then
	oldGui:Destroy()
end

local states = {
	CritHitbox = false,
	GodMode = false,
	FreeMouse = true,
	Minimized = false
}

-- ฟังก์ชันบังคับเปิด/ปลดล็อกเมาส์
local function setFreeMouse(enable)
	states.FreeMouse = enable
	pcall(function()
		UserInputService.MouseBehavior = enable and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = enable
	end)
end

setFreeMouse(true)

-- รักษาเมาส์ไม่ให้โดนเกมล็อกกลับตอนกำลังเปิดเมนู
local mouseGuardConn
mouseGuardConn = RunService.RenderStepped:Connect(function()
	if states.FreeMouse and not states.Minimized then
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
	end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SaimaiCombatUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 265, 0, 215)
mainFrame.Position = UDim2.new(0.08, 0, 0.32, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.ZIndex = 100
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = mainFrame

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
topBar.BorderSizePixel = 0
topBar.ZIndex = 101
topBar.Parent = mainFrame

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 10)
topCorner.Parent = topBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -55, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Saimai UI (F1 = เมาส์)"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.ZIndex = 102
titleLabel.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 36, 0, 26)
minBtn.Position = UDim2.new(1, -44, 0.5, -13)
minBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 80)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 16
minBtn.ZIndex = 103
minBtn.Parent = topBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

local contentFrame = Instance.new("Frame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, 0, 1, -38)
contentFrame.Position = UDim2.new(0, 0, 0, 38)
contentFrame.BackgroundTransparency = 1
contentFrame.ZIndex = 101
contentFrame.Parent = mainFrame

minBtn.Activated:Connect(function()
	states.Minimized = not states.Minimized
	contentFrame.Visible = not states.Minimized
	minBtn.Text = states.Minimized and "+" or "-"
	mainFrame.Size = states.Minimized and UDim2.new(0, 265, 0, 38) or UDim2.new(0, 265, 0, 215)
	if states.Minimized then
		setFreeMouse(false)
	else
		setFreeMouse(true)
	end
end)

local buttonSetters = {}

local function makeButton(labelText, yOffset, stateKey, onToggle)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(0.88, 0, 0, 42)
	button.Position = UDim2.new(0.06, 0, 0, yOffset)
	button.BackgroundColor3 = Color3.fromRGB(52, 52, 66)
	button.Text = labelText .. " : OFF"
	button.TextColor3 = Color3.fromRGB(240, 240, 240)
	button.Font = Enum.Font.GothamSemibold
	button.TextSize = 13
	button.AutoButtonColor = true
	button.Active = true
	button.ZIndex = 105
	button.Parent = contentFrame

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = button

	local function applyState(newVal)
		states[stateKey] = newVal
		button.Text = labelText .. (newVal and " : ON" or " : OFF")
		button.BackgroundColor3 = newVal and Color3.fromRGB(40, 160, 95) or Color3.fromRGB(52, 52, 66)
		pcall(onToggle, newVal)
	end

	button.Activated:Connect(function()
		applyState(not states[stateKey])
	end)

	buttonSetters[stateKey] = function()
		applyState(not states[stateKey])
	end
end

-- ปุ่ม 1: ไม้คริ 100 / ตีโดนง่าย (F2)
makeButton("ไม้คริ 100 [F2]", 10, "CritHitbox", function(enabled)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				hrp.Size = enabled and Vector3.new(12, 12, 12) or Vector3.new(2, 2, 1)
				hrp.Transparency = enabled and 0.75 or 1
				hrp.CanCollide = false
			end
		end
	end
end)

-- ปุ่ม 2: หัวแข็ง ตีไม่ตาย (F3)
local godLoop
makeButton("หัวแข็ง ตีไม่ตาย [F3]", 60, "GodMode", function(enabled)
	if godLoop then
		godLoop:Disconnect()
		godLoop = nil
	end

	if enabled then
		godLoop = RunService.Heartbeat:Connect(function()
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if hum.MaxHealth < 100000 then
					hum.MaxHealth = 100000
				end
				if hum.Health > 0 and hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
			end
		end)
	end
end)

-- ปุ่ม 3: สลับล็อก/ปลดล็อกเมาส์ (F1)
local mouseBtn = Instance.new("TextButton")
mouseBtn.Size = UDim2.new(0.88, 0, 0, 40)
mouseBtn.Position = UDim2.new(0.06, 0, 0, 110)
mouseBtn.BackgroundColor3 = Color3.fromRGB(70, 95, 165)
mouseBtn.Text = "ปลดล็อกเมาส์: ON [F1]"
mouseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
mouseBtn.Font = Enum.Font.GothamSemibold
mouseBtn.TextSize = 13
mouseBtn.ZIndex = 105
mouseBtn.Parent = contentFrame

local mouseCorner = Instance.new("UICorner")
mouseCorner.CornerRadius = UDim.new(0, 8)
mouseCorner.Parent = mouseBtn

local function toggleMouse()
	local nextState = not states.FreeMouse
	setFreeMouse(nextState)
	mouseBtn.Text = nextState and "ปลดล็อกเมาส์: ON [F1]" or "ล็อกเมาส์เล่น: OFF [F1]"
	mouseBtn.BackgroundColor3 = nextState and Color3.fromRGB(70, 95, 165) or Color3.fromRGB(60, 60, 72)
end

mouseBtn.Activated:Connect(toggleMouse)

-- คีย์ลัดคีย์บอร์ด
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F1 then
		toggleMouse()
	elseif input.KeyCode == Enum.KeyCode.F2 and buttonSetters.CritHitbox then
		buttonSetters.CritHitbox()
	elseif input.KeyCode == Enum.KeyCode.F3 and buttonSetters.GodMode then
		buttonSetters.GodMode()
	end
end)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ลบของเก่าทิ้งให้หมดก่อน
for _, name in ipairs({"CombatMenuUI", "SaimaiCombatUI", "SaimaiJKL_UI"}) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local states = {
	Crit = false,
	God = false
}

local function freeMouse()
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end

freeMouse()

local gui = Instance.new("ScreenGui")
gui.Name = "SaimaiJKL_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9999999
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 175)
frame.Position = UDim2.new(0.06, 0, 0.35, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 38)
header.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
header.Text = "Saimai JKL Menu (J = เมาส์)"
header.TextColor3 = Color3.fromRGB(255, 255, 255)
header.Font = Enum.Font.GothamBold
header.TextSize = 13
header.Parent = frame

Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local actions = {}

local function makeBtn(baseText, yPos, key, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.88, 0, 0, 46)
	b.Position = UDim2.new(0.06, 0, 0, yPos)
	b.BackgroundColor3 = Color3.fromRGB(55, 55, 72)
	b.Text = baseText .. " : OFF"
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.AutoButtonColor = false
	b.Active = true
	b.Parent = frame

	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

	local function setVal(val)
		states[key] = val
		b.Text = baseText .. (val and " : ON" or " : OFF")
		b.BackgroundColor3 = val and Color3.fromRGB(35, 165, 95) or Color3.fromRGB(55, 55, 72)
		print("[SaimaiJKL]", key, val)
		task.spawn(function()
			pcall(callback, val)
		end)
	end

	local busy = false
	local function flip()
		if busy then return end
		busy = true
		setVal(not states[key])
		task.wait(0.15)
		busy = false
	end

	b.MouseButton1Click:Connect(flip)
	b.Activated:Connect(flip)
	actions[key] = flip
end

makeBtn("ไม้คริ 100 [K]", 48, "Crit", function(on)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				hrp.Size = on and Vector3.new(12, 12, 12) or Vector3.new(2, 2, 1)
				hrp.Transparency = on and 0.75 or 1
				hrp.CanCollide = false
			end
		end
	end
end)

local godLoop
makeBtn("หัวแข็ง ตีไม่ตาย [L]", 106, "God", function(on)
	if godLoop then
		godLoop:Disconnect()
		godLoop = nil
	end
	if on then
		godLoop = RunService.Heartbeat:Connect(function()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.MaxHealth = 100000
				if hum.Health > 0 and hum.Health < 100000 then
					hum.Health = 100000
				end
			end
		end)
	end
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.J then
		freeMouse()
	elseif input.KeyCode == Enum.KeyCode.K and actions.Crit then
		actions.Crit()
	elseif input.KeyCode == Enum.KeyCode.L and actions.God then
		actions.God()
	end
end)

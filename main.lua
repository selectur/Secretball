local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("SaimaiCombatUI") then
	playerGui.SaimaiCombatUI:Destroy()
end

local states = {
	CritHitbox = false,
	GodMode = false
}

local function unlockMouse()
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end

unlockMouse()

local gui = Instance.new("ScreenGui")
gui.Name = "SaimaiCombatUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000000
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 255, 0, 165)
frame.Position = UDim2.new(0.08, 0, 0.35, 0)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
title.Text = "Saimai Combat UI (J = เมาส์)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = frame

Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)

local setters = {}

local function makeToggle(label, y, key, fn)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.88, 0, 0, 44)
	btn.Position = UDim2.new(0.06, 0, 0, y)
	btn.BackgroundColor3 = Color3.fromRGB(55, 55, 70)
	btn.Text = label .. " : OFF"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.AutoButtonColor = false
	btn.Active = true
	btn.Parent = frame

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local function toggle()
		states[key] = not states[key]
		local on = states[key]
		btn.Text = label .. (on and " : ON" or " : OFF")
		btn.BackgroundColor3 = on and Color3.fromRGB(35, 165, 95) or Color3.fromRGB(55, 55, 70)
		print("[UI] " .. key .. " -> " .. tostring(on))
		task.spawn(function()
			pcall(fn, on)
		end)
	end

	local deb = false
	local function trigger()
		if deb then return end
		deb = true
		toggle()
		task.wait(0.15)
		deb = false
	end

	btn.MouseButton1Click:Connect(trigger)
	btn.Activated:Connect(trigger)
	setters[key] = trigger
end

makeToggle("ไม้คริ 100 [K]", 46, "CritHitbox", function(on)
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

local godConn
makeToggle("หัวแข็ง ตีไม่ตาย [L]", 100, "GodMode", function(on)
	if godConn then
		godConn:Disconnect()
		godConn = nil
	end
	if on then
		godConn = RunService.Heartbeat:Connect(function()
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
		unlockMouse()
	elseif input.KeyCode == Enum.KeyCode.K and setters.CritHitbox then
		setters.CritHitbox()
	elseif input.KeyCode == Enum.KeyCode.L and setters.GodMode then
		setters.GodMode()
	end
end)

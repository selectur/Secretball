local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({"CombatMenuUI", "SaimaiCombatUI", "SaimaiJKL_UI"}) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local states = {
	HeadHitbox = false,
	GodLocal = false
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
frame.Size = UDim2.new(0, 270, 0, 215)
frame.Position = UDim2.new(0.06, 0, 0.32, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 38)
header.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
header.Text = "Saimai Head-Crit UI (J = เมาส์)"
header.TextColor3 = Color3.fromRGB(255, 255, 255)
header.Font = Enum.Font.GothamBold
header.TextSize = 13
header.Parent = frame

Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local actions = {}

local function makeBtn(baseText, yPos, key, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.88, 0, 0, 42)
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
		print("[Saimai]", key, val)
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

-- ขยายส่วน Head ของเป้าหมายให้ตีหัวติดง่ายขึ้น
local headConn
makeBtn("ขยาย Head ตีหัว [K]", 46, "HeadHitbox", function(on)
	if headConn then
		headConn:Disconnect()
		headConn = nil
	end

	local function applyHeads(active)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				local head = plr.Character:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					head.Size = active and Vector3.new(6, 6, 6) or Vector3.new(1.2, 1.2, 1.2)
					head.Transparency = active and 0.65 or 0
					head.CanCollide = false
				end
			end
		end
	end

	applyHeads(on)
	if on then
		headConn = RunService.Heartbeat:Connect(function()
			applyHeads(true)
		end)
	end
end)

-- กันล้ม/ดันเลือดฝั่ง Local (ไม่ได้กันดาเมจจาก Server)
local godConn
makeBtn("กันล้ม/เลือด Local [L]", 96, "GodLocal", function(on)
	if godConn then
		godConn:Disconnect()
		godConn = nil
	end
	if on then
		godConn = RunService.Heartbeat:Connect(function()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
				if hum.Health > 0 and hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
			end
		end)
	end
end)

-- ปุ่มเช็กชื่อ RemoteEvent และ Tool ในตัวลง Console (F9)
local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.new(0.88, 0, 0, 38)
scanBtn.Position = UDim2.new(0.06, 0, 0, 148)
scanBtn.BackgroundColor3 = Color3.fromRGB(65, 85, 145)
scanBtn.Text = "สแกน Remotes / Tool (ดู F9)"
scanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
scanBtn.Font = Enum.Font.GothamBold
scanBtn.TextSize = 12
scanBtn.Parent = frame
Instance.new("UICorner", scanBtn).CornerRadius = UDim.new(0, 8)

scanBtn.Activated:Connect(function()
	print("=== [Tool ในตัว] ===")
	if player.Character then
		for _, item in ipairs(player.Character:GetChildren()) do
			if item:IsA("Tool") then
				print("Equipped Tool:", item.Name)
			end
		end
	end
	for _, item in ipairs(player.Backpack:GetChildren()) do
		if item:IsA("Tool") then
			print("Backpack Tool:", item.Name)
		end
	end

	print("=== [RemoteEvent ใน ReplicatedStorage] ===")
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if obj:IsA("RemoteEvent") then
			print("RemoteEvent:", obj:GetFullName())
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.J then
		freeMouse()
	elseif input.KeyCode == Enum.KeyCode.K and actions.HeadHitbox then
		actions.HeadHitbox()
	elseif input.KeyCode == Enum.KeyCode.L and actions.GodLocal then
		actions.GodLocal()
	end
end)

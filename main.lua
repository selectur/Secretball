local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
getgenv().AutoParryEnabled = true

local COOLDOWN = 0.22
local BASE_TIME_WINDOW = 0.26
local FALLBACK_DISTANCE = 13
local lastParry = 0

-- ดักจับ Error ที่เกิดจากสคริปต์ภายนอก (เช่น guideMouseToHead) ไม่ให้รบกวน Console/Loop
local okScriptLog, ScriptContext = pcall(function()
	return game:GetService("ScriptContext")
end)
if okScriptLog and ScriptContext then
	pcall(function()
		ScriptContext.Error:Connect(function(message, stackTrace)
			if typeof(message) == "string" and string.find(message, "attempt to call a nil value") then
				-- ข้าม log ซ้ำจากสคริปต์อื่นที่ไม่เกี่ยวข้อง
			end
		end)
	end)
end

-- กด RightShift เพื่อเปิด/ปิด Auto Parry
pcall(function()
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			getgenv().AutoParryEnabled = not getgenv().AutoParryEnabled
			print("[AutoParry] Status:", getgenv().AutoParryEnabled and "ON" or "OFF")
		end
	end)
end)

local function getPingSeconds()
	local ok, pingMs = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(pingMs) == "number" and pingMs > 0 then
		return math.clamp(pingMs / 1000, 0, 0.35)
	end
	return 0.08
end

local function getTargetBall(rootPos)
	local bestBall = nil
	local shortestDist = math.huge

	local searchContainers = {}
	for _, name in ipairs({ "Balls", "BallFolder", "Projectiles", "GameBalls" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(searchContainers, folder)
		end
	end

	local pool = #searchContainers > 0 and searchContainers or { workspace }

	for _, container in ipairs(pool) do
		local items = (container == workspace) and container:GetChildren() or container:GetDescendants()
		for _, obj in ipairs(items) do
			if obj:IsA("BasePart") then
				local lowerName = string.lower(obj.Name)
				local targetAttr = obj:GetAttribute("Target")
				local looksLikeBall = string.find(lowerName, "ball") or targetAttr ~= nil or obj:FindFirstChildOfClass("Highlight") ~= nil

				if looksLikeBall then
					if targetAttr ~= nil and tostring(targetAttr) ~= LocalPlayer.Name and tostring(targetAttr) ~= tostring(LocalPlayer.UserId) then
						continue
					end

					local dist = (obj.Position - rootPos).Magnitude
					if dist < shortestDist then
						shortestDist = dist
						bestBall = obj
					end
				end
			end
		end
	end

	return bestBall
end

local function isMovingToward(ball, rootPos)
	local vel = ball.AssemblyLinearVelocity
	if vel.Magnitude < 2 then
		return false
	end
	local toPlayer = (rootPos - ball.Position).Unit
	local moveDir = vel.Unit
	return moveDir:Dot(toPlayer) > 0.25
end

local function triggerParry()
	if tick() - lastParry < COOLDOWN then return end
	lastParry = tick()

	pcall(function()
		VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game)
		task.wait(0.025)
		VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, game)
	end)
end

RunService.Heartbeat:Connect(function()
	if not getgenv().AutoParryEnabled then return end

	pcall(function()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end

		local ball = getTargetBall(root.Position)
		if not ball or not ball:IsDescendantOf(workspace) then return end

		local distance = (ball.Position - root.Position).Magnitude
		local speed = ball.AssemblyLinearVelocity.Magnitude
		local towardMe = isMovingToward(ball, root.Position)

		if not towardMe and distance > 8 then
			return
		end

		local pingOffset = getPingSeconds()
		local effectiveWindow = BASE_TIME_WINDOW + (pingOffset * 0.6)
		local timeToHit = (speed > 2) and (distance / speed) or math.huge

		if timeToHit <= effectiveWindow or distance <= FALLBACK_DISTANCE then
			triggerParry()
		end
	end)
end)

print("[AutoParry] Loaded successfully.")

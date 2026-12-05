local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local AUTO_PARRY = true
local COOLDOWN = 0.25
local lastParry = 0

-- ปรับฟังก์ชันนี้ให้หา "ลูกบอล" ที่กำลังล็อกเป้ามาที่เราให้เจอ
local function getTargetBall()
	-- ตัวอย่าง: ค้นหาใน workspace (อาจต้องแก้เป็นชื่อ Folder ของแมพนั้นๆ)
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and (string.find(string.lower(obj.Name), "ball") or obj:GetAttribute("Target") == LocalPlayer.Name) then
			return obj
		end
	end
	return nil
end

local function triggerParry()
	if tick() - lastParry < COOLDOWN then return end
	lastParry = tick()

	-- วิธีที่ 1: จำลองการกดปุ่ม F (ตรงกับปุ่ม BLOCK [F] ในภาพ)
	VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game)
	task.wait(0.03)
	VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, game)

	-- วิธีที่ 2 (ทางเลือก): ถ้าแมพใช้ RemoteEvent ให้เปลี่ยนมาเรียก Remote แทนเพื่อความแม่นยำกว่า
	-- game:GetService("ReplicatedStorage").Remotes.Parry:FireServer()
end

RunService.Heartbeat:Connect(function()
	if not AUTO_PARRY then return end

	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local ball = getTargetBall()

	if root and ball then
		local distance = (ball.Position - root.Position).Magnitude
		local speed = ball.AssemblyLinearVelocity.Magnitude

		-- คำนวณเวลาคร่าวๆ ที่ลูกบอลจะถึงตัวละคร (วินาที)
		local timeToHit = (speed > 1) and (distance / speed) or math.huge

		-- กด Parry เมื่อเวลาใกล้ถึงตัว (ปรับค่า 0.22 - 0.35 ตาม Ping ของเซิร์ฟเวอร์)
		if timeToHit <= 0.28 or distance <= 12 then
			triggerParry()
		end
	end
end)

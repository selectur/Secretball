-- การตั้งค่าพื้นฐาน (ปรับแก้ให้ตรงกับโครงสร้างของเกม)
local CHEST_FOLDER_NAME = "Chests" -- โฟลเดอร์ที่เก็บ Chest ใน Workspace
local COLLECT_DELAY = 0.25        -- หน่วงเวลา (วินาที) ต่อการเก็บ 1 กล่อง
local MAX_DISTANCE = 15           -- ระยะห่างสูงสุดในการกดเก็บ
local AUTO_ENABLED = true         -- เปิด/ปิด การทำงาน

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local function getCharacterRoot()
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("HumanoidRootPart")
end

local function isValidChest(chest)
	if not chest or not chest.Parent then
		return false
	end
	-- ตัวอย่าง: เช็กว่า Chest ยังเปิดไม่เสร็จหรือยังมี Prompt / ClickDetector
	return true
end

local function interactWithChest(chest)
	local root = getCharacterRoot()
	local targetPart = chest:IsA("BasePart") and chest or chest:FindFirstChildWhichIsA("BasePart", true)
	if not targetPart then
		return
	end

	-- เดิน/วาร์ปไปยังตำแหน่งใกล้กล่อง (ปรับตามกติกาและระบบของเกม)
	local distance = (targetPart.Position - root.Position).Magnitude
	if distance > MAX_DISTANCE then
		root.CFrame = targetPart.CFrame * CFrame.new(0, 0, 3)
		task.wait(0.15)
	end

	-- ตัวอย่างการกด ProximityPrompt หากมี
	local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt and prompt.Enabled then
		fireproximityprompt(prompt)
		return
	end

	-- ตัวอย่างการกด ClickDetector หากมี
	local clickDetector = chest:FindFirstChildWhichIsA("ClickDetector", true)
	if clickDetector then
		fireclickdetector(clickDetector)
		return
	end
end

local function collectAllChests()
	local chestFolder = workspace:FindFirstChild(CHEST_FOLDER_NAME)
	if not chestFolder then
		warn("ไม่พบโฟลเดอร์:", CHEST_FOLDER_NAME)
		return
	end

	for _, chest in ipairs(chestFolder:GetChildren()) do
		if not AUTO_ENABLED then
			break
		end

		if isValidChest(chest) then
			pcall(function()
				interactWithChest(chest)
			end)
			task.wait(COLLECT_DELAY)
		end
	end
end

-- ลูปทำงานหลัก
task.spawn(function()
	while true do
		if AUTO_ENABLED then
			collectAllChests()
		end
		task.wait(1)
	end
end)

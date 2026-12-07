getgenv().AutoChest = true
getgenv().TweenSpeed = 250 -- ความเร็วในการเคลื่อนที่ (ถ้าวาร์ปแล้วไม่เก็บ ลองลดค่านี้ลง เช่น 150-200)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local function getRoot()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart")
end

-- ดึง Part หลักของกล่อง ไม่ว่าจะเป็น BasePart หรือ Model
local function getChestPart(obj)
	if obj:IsA("BasePart") then
		return obj
	elseif obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isChestCandidate(obj)
	local nameLower = string.lower(obj.Name)
	if string.find(nameLower, "chest") then
		local part = getChestPart(obj)
		if part and part.Parent and part.Transparency < 1 then
			return part
		end
	end
	return nil
end

local function findAllChests()
	local found = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		local part = isChestCandidate(obj)
		if part then
			table.insert(found, part)
		end
	end
	return found
end

local function moveToPart(root, targetPart)
	if not root or not root.Parent or not targetPart or not targetPart.Parent then
		return
	end

	-- วิธีที่ 1: วาร์ปตรงๆ + ยิง touch
	root.CFrame = targetPart.CFrame * CFrame.new(0, 1.5, 0)
	if firetouchinterest then
		pcall(function()
			firetouchinterest(root, targetPart, 0)
			task.wait(0.05)
			firetouchinterest(root, targetPart, 1)
		end)
	end
end

task.spawn(function()
	print("[AutoChest] เริ่มทำงาน...")
	while getgenv().AutoChest do
		local ok, err = pcall(function()
			local root = getRoot()
			local chests = findAllChests()
			print("[AutoChest] เจอกล่องทั้งหมด:", #chests)

			for _, chestPart in ipairs(chests) do
				if not getgenv().AutoChest then break end
				if chestPart and chestPart.Parent and chestPart.Transparency < 1 then
					print("[AutoChest] กำลังไปที่:", chestPart:GetFullName())
					moveToPart(root, chestPart)
					task.wait(0.35)
				end
			end
		end)

		if not ok then
			warn("[AutoChest] Error:", err)
		end

		task.wait(0.8)
	end
	print("[AutoChest] หยุดทำงานแล้ว")
end)

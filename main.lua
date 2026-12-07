-- สคริปต์ Auto Collect Chest สำหรับ Blox Fruits
getgenv().AutoChest = true -- เปลี่ยนเป็น false เพื่อหยุดทำงาน

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local function getRoot()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart")
end

-- ค้นหากล่องสมบัติทั้งหมดใน Workspace
local function getChests()
	local chests = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and (obj.Name == "Chest1" or obj.Name == "Chest2" or obj.Name == "Chest3" or string.find(obj.Name, "Chest")) then
			-- เช็กว่ากล่องยังมองเห็นได้อยู่ (ยังไม่ถูกเก็บไป)
			if obj.Transparency < 1 and obj.CanTouch then
				table.insert(chests, obj)
			end
		end
	end
	return chests
end

task.spawn(function()
	while getgenv().AutoChest do
		local chests = getChests()
		
		if #chests > 0 then
			local root = getRoot()
			for _, chest in ipairs(chests) do
				if not getgenv().AutoChest then break end
				if chest and chest.Parent and chest.Transparency < 1 then
					pcall(function()
						-- วาร์ปตัวละครไปแตะกล่อง
						root.CFrame = chest.CFrame
						-- จำลองการชน (Touch) เพื่อให้เก็บได้ไวขึ้น
						if firetouchinterest then
							firetouchinterest(root, chest, 0)
							task.wait()
							firetouchinterest(root, chest, 1)
						end
					end)
					task.wait(0.2) -- หน่วงเวลาเล็กน้อยลดโอกาสหลุด/เด้ง
				end
			end
		end
		
		task.wait(0.5)
	end
end)

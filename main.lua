-- สคริปต์ TP เก็บกล่อง (Blox Fruits)
getgenv().AutoChest = true -- เปลี่ยนเป็น false เพื่อหยุด

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local function getRoot()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart")
end

-- ค้นหากล่องที่ยังไม่ถูกเก็บและเรียงจากใกล้ไปไกล
local function getSortedChests(rootPos)
	local chests = {}
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("BasePart") and (v.Name == "Chest1" or v.Name == "Chest2" or v.Name == "Chest3" or string.find(v.Name, "Chest")) then
			if v.Parent and v.Transparency < 1 then
				local dist = (v.Position - rootPos).Magnitude
				table.insert(chests, {part = v, distance = dist})
			end
		end
	end

	table.sort(chests, function(a, b)
		return a.distance < b.distance
	end)

	return chests
end

task.spawn(function()
	while getgenv().AutoChest do
		local ok, err = pcall(function()
			local root = getRoot()
			local chests = getSortedChests(root.Position)

			if #chests > 0 then
				-- เก็บใบที่ใกล้ที่สุดทีละใบ แล้วสแกนใหม่
				local target = chests[1].part
				if target and target.Parent and target.Transparency < 1 then
					-- ย้ำตำแหน่งสั้นๆ เพื่อให้ตัวละครแตะกล่องชัวร์ๆ
					for _ = 1, 4 do
						if not getgenv().AutoChest or not target.Parent or target.Transparency >= 1 then
							break
						end
						root.CFrame = target.CFrame
						root.AssemblyLinearVelocity = Vector3.zero
						if firetouchinterest then
							firetouchinterest(root, target, 0)
							firetouchinterest(root, target, 1)
						end
						task.wait(0.06)
					end
				end
			end
		end)

		task.wait(0.15)
	end
end)

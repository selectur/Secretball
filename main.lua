local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- แสดงชื่ออาวุธที่ถืออยู่และอาวุธในกระเป๋า
local function listTools()
	print("----- [Tools] -----")
	for _, container in ipairs({player.Character, player:FindFirstChild("Backpack")}) do
		if container then
			for _, v in ipairs(container:GetChildren()) do
				if v:IsA("Tool") then
					print(container.Name .. " -> " .. v.Name)
				end
			end
		end
	end
end

listTools()

-- ฟัง RemoteEvent ทั้งหมดใน ReplicatedStorage (บาง Executor รองรับ hookmetamethod หรือ OnClientEvent)
local hooked = 0
for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
	if rem:IsA("RemoteEvent") then
		hooked += 1
		rem.OnClientEvent:Connect(function(...)
			print("[OnClientEvent] " .. rem.Name, ...)
		end)
	end
end

print(" hooked RemoteEvents:", hooked)

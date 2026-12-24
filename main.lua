if _G.SECRET_HUB_LOADED then
	pcall(function()
		if _G.SECRET_HUB_GUI then
			_G.SECRET_HUB_GUI:Destroy()
		end
	end)
end
_G.SECRET_HUB_LOADED = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- สถานะฟีเจอร์
local aimLock = true
local botLockEnabled = true
local aimTargetMode = "Head" -- "Head", "Neck", "Body"
local noRecoilEnabled = true
local noRecoilStrength = 0.90
local wallCheck = true
local teamCheck = true -- ค่าเริ่มต้น ON: กันเพื่อนในโหมดทีม และล็อคทุกคนอัตโนมัติในโหมด FFA
local smoothness = 0.0
local mouseAssist = false
local aimTolerance = 120

local autoFireInFOV = false
local autoFireBot = true
local holdFireMode = false
local fireRate = 18
local lastShotTime = 0
local lastShotClock = 0
local isHoldingMouse = false
local isClickBusy = false

local keyKTpBehind = true
local keyLTpLoop = true
local tpBackDistance = 3.2
local tpBurstShots = 4
local tpKillAllRunning = false
local tpKillDelay = 0.18
local selectedTpPlayerName = "Nearest"

local fovSize = 240
local showFov = true

local espPlayer = true
local espBot = true
local espName = false
local espTeamCheck = false
local espMinimap = true
local minimapRange = 160

local godModeEnabled = false
local speedEnabled = false
local walkSpeedValue = 28

local flying = false
local noclip = false
local flySpeed = 50
local wasFlying = false
local wasNoclip = false

local boostFpsEnabled = false
local fpsBackup = {
	lighting = nil,
	parts = {},
	effects = {},
	terrainWaterWaveSize = nil,
	terrainWaterReflectance = nil,
	terrainWaterTransparency = nil,
	qualityLevel = nil,
}

local serverHopping = false
local lastHopAttempt = 0

local currentLockedEntity = nil

local refreshAimPartButtons
local refreshTpTargetLabel
local syncShowFovVisuals

-- Drawing FOV Circle & Minimap Radar
local fovCircle
local minimapBg
local minimapRing
local minimapCenterDot
local drawingOk = false
if type(Drawing) == "table" and type(Drawing.new) == "function" then
	drawingOk = pcall(function()
		fovCircle = Drawing.new("Circle")
		fovCircle.Visible = showFov
		fovCircle.Radius = fovSize
		fovCircle.Thickness = 2
		fovCircle.NumSides = 64
		fovCircle.Filled = false
		fovCircle.Color = Color3.fromRGB(0, 255, 170)
		fovCircle.Transparency = 1

		minimapBg = Drawing.new("Circle")
		minimapBg.Visible = espMinimap
		minimapBg.Radius = 64
		minimapBg.Thickness = 2
		minimapBg.NumSides = 48
		minimapBg.Filled = true
		minimapBg.Color = Color3.fromRGB(14, 17, 24)
		minimapBg.Transparency = 0.72

		minimapRing = Drawing.new("Circle")
		minimapRing.Visible = espMinimap
		minimapRing.Radius = 64
		minimapRing.Thickness = 2
		minimapRing.NumSides = 48
		minimapRing.Filled = false
		minimapRing.Color = Color3.fromRGB(255, 65, 65)
		minimapRing.Transparency = 0.9

		minimapCenterDot = Drawing.new("Circle")
		minimapCenterDot.Visible = espMinimap
		minimapCenterDot.Radius = 3.5
		minimapCenterDot.Thickness = 1
		minimapCenterDot.NumSides = 16
		minimapCenterDot.Filled = true
		minimapCenterDot.Color = Color3.fromRGB(0, 235, 160)
		minimapCenterDot.Transparency = 1
	end)
end

local highlights = {}
local nameTags = {}
local minimapDots = {}
local deadHumanoids = setmetatable({}, { __mode = "k" })
local watchedCharacters = setmetatable({}, { __mode = "k" })

local PLAYER_ESP_COLOR = Color3.fromRGB(255, 50, 50)
local BOT_ESP_COLOR = Color3.fromRGB(45, 145, 255)

local function isFreeForAllTeam(teamObj)
	if not teamObj then
		return true
	end
	local lower = string.lower(teamObj.Name)
	return lower == "neutral"
		or lower == "ffa"
		or string.find(lower, "free for all", 1, true) ~= nil
		or string.find(lower, "solo", 1, true) ~= nil
end

local function getMyTeamTag()
	if player.Team then
		return string.lower(player.Team.Name)
	end
	if player.TeamColor then
		return string.lower(tostring(player.TeamColor))
	end
	return ""
end

local function isSameTeam(targetPlayer)
	if not targetPlayer or targetPlayer == player then
		return false
	end
	if isFreeForAllTeam(player.Team) or isFreeForAllTeam(targetPlayer.Team) then
		return false
	end
	if player.Team and targetPlayer.Team then
		return player.Team == targetPlayer.Team
	end
	if player.TeamColor and targetPlayer.TeamColor then
		return player.TeamColor == targetPlayer.TeamColor
	end
	return false
end

local function isSameTeamModel(model)
	if not model or not player.Character then
		return false
	end
	if isFreeForAllTeam(player.Team) then
		return false
	end

	-- 1) เทียบ Attribute / ValueBase ชื่อ Team
	local myAttrTeam = player:GetAttribute("Team") or player.Character:GetAttribute("Team")
	local modelAttrTeam = model:GetAttribute("Team")
	if myAttrTeam ~= nil and modelAttrTeam ~= nil then
		return tostring(myAttrTeam) == tostring(modelAttrTeam)
	end

	local myTeamVal = player:FindFirstChild("Team") or player.Character:FindFirstChild("Team")
	local modelTeamVal = model:FindFirstChild("Team")
	if myTeamVal and modelTeamVal and myTeamVal:IsA("ValueBase") and modelTeamVal:IsA("ValueBase") then
		return tostring(myTeamVal.Value) == tostring(modelTeamVal.Value)
	end

	-- 2) เทียบ TeamColor จาก Attribute
	local myTeamName = getMyTeamTag()
	if myTeamName ~= "" then
		local modelColor = model:GetAttribute("TeamColor")
		if modelColor ~= nil and string.lower(tostring(modelColor)) == myTeamName then
			return true
		end
	end

	-- 3) ตรวจจับสัญลักษณ์ทีมสีฟ้าเหนือหัวเมื่ออยู่ทีมสีน้ำเงิน
	if player.Team and string.find(string.lower(player.Team.Name), "blue", 1, true) then
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("ImageLabel") or desc:IsA("Frame") then
				local c = desc:IsA("ImageLabel") and desc.ImageColor3 or desc.BackgroundColor3
				if c.B > 0.65 and c.R < 0.35 then
					return true
				end
			end
		end
	end

	return false
end

local function isBotEntity(entity)
	return typeof(entity) == "Instance" and entity:IsA("Model")
end

local function clearLockedIfMatches(character)
	if not currentLockedEntity or not character then
		return
	end
	if currentLockedEntity == character then
		currentLockedEntity = nil
	elseif typeof(currentLockedEntity) == "Instance"
		and currentLockedEntity:IsA("Player")
		and currentLockedEntity.Character == character
	then
		currentLockedEntity = nil
	end
end

local function bindDeathWatcher(character, humanoid)
	if humanoid and deadHumanoids[humanoid] == nil then
		deadHumanoids[humanoid] = false
		pcall(function()
			humanoid.Died:Connect(function()
				deadHumanoids[humanoid] = true
				clearLockedIfMatches(character)
			end)
		end)
	end

	if character and not watchedCharacters[character] then
		watchedCharacters[character] = true
		pcall(function()
			character.AncestryChanged:Connect(function(_, parent)
				if not parent or not character:IsDescendantOf(workspace) then
					clearLockedIfMatches(character)
				end
			end)
			character.DescendantRemoving:Connect(function(desc)
				if desc.Name == "HumanoidRootPart" or desc:IsA("Humanoid") then
					clearLockedIfMatches(character)
				end
			end)
		end)
	end
end

local function isCorpseName(name)
	local lower = string.lower(tostring(name or ""))
	return string.find(lower, "corpse", 1, true) ~= nil
		or string.find(lower, "ragdoll", 1, true) ~= nil
		or string.find(lower, "deadbody", 1, true) ~= nil
		or string.find(lower, "grave", 1, true) ~= nil
end

local function isCharacterAlive(character)
	if not character or not character.Parent or not character:IsDescendantOf(workspace) then
		return false
	end
	if isCorpseName(character.Name) or (character.Parent and isCorpseName(character.Parent.Name)) then
		return false
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0.5 then
		return false
	end
	bindDeathWatcher(character, humanoid)
	if deadHumanoids[humanoid] then
		return false
	end

	local okState, state = pcall(function()
		return humanoid:GetState()
	end)
	if okState and (
		state == Enum.HumanoidStateType.Dead
		or state == Enum.HumanoidStateType.Physics
		or state == Enum.HumanoidStateType.FallingDown
	) then
		return false
	end

	local root = character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")
	if not root or not root:IsA("BasePart") or not root.Parent then
		return false
	end

	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local hasNeck = head:FindFirstChild("Neck") ~= nil
		local hasBody = (character:FindFirstChild("UpperTorso") ~= nil) or (character:FindFirstChild("Torso") ~= nil)
		if not hasNeck and not hasBody then
			return false
		end
	end

	local okRig, rigAlive = pcall(function()
		if humanoid.RigType == Enum.HumanoidRigType.R6 then
			return character:FindFirstChild("Torso") ~= nil
		end
		return character:FindFirstChild("UpperTorso") ~= nil or character:FindFirstChild("LowerTorso") ~= nil
	end)
	if okRig and not rigAlive then
		return false
	end

	return true
end

local function clearEntityESP(entityKey)
	if highlights[entityKey] then
		pcall(function()
			highlights[entityKey]:Destroy()
		end)
		highlights[entityKey] = nil
	end

	if nameTags[entityKey] then
		pcall(function()
			nameTags[entityKey]:Remove()
		end)
		nameTags[entityKey] = nil
	end

	if minimapDots[entityKey] then
		pcall(function()
			minimapDots[entityKey]:Remove()
		end)
		minimapDots[entityKey] = nil
	end
end

local function ensureHighlight(entityKey, tagName, character)
	if not character then
		return nil
	end
	local hl = highlights[entityKey]
	if not hl or not hl.Parent then
		local ok, created = pcall(function()
			local h = Instance.new("Highlight")
			h.Name = "SecretHub_ESP_" .. tostring(tagName)
			h.FillTransparency = 0.55
			h.OutlineTransparency = 0
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			pcall(function()
				h.Parent = CoreGui
			end)
			if not h.Parent then
				h.Parent = character
			end
			return h
		end)
		if ok and created then
			hl = created
			highlights[entityKey] = hl
		end
	end
	if hl then
		pcall(function()
			hl.Adornee = character
		end)
	end
	return hl
end

local function ensureNameTag(entityKey)
	if not drawingOk then
		return nil
	end
	if not nameTags[entityKey] then
		local ok, tag = pcall(function()
			local t = Drawing.new("Text")
			t.Size = 15
			t.Center = true
			t.Outline = true
			t.OutlineColor = Color3.fromRGB(0, 0, 0)
			t.Color = Color3.fromRGB(255, 255, 255)
			t.Visible = false
			return t
		end)
		if ok and tag then
			nameTags[entityKey] = tag
		end
	end
	return nameTags[entityKey]
end

local function ensureMinimapDot(entityKey)
	if not drawingOk then
		return nil
	end
	if not minimapDots[entityKey] then
		local ok, dot = pcall(function()
			local c = Drawing.new("Circle")
			c.Radius = 4.2
			c.Thickness = 1
			c.NumSides = 16
			c.Filled = true
			c.Color = PLAYER_ESP_COLOR
			c.Transparency = 1
			c.Visible = false
			return c
		end)
		if ok and dot then
			minimapDots[entityKey] = dot
		end
	end
	return minimapDots[entityKey]
end

local function resetCharacterCollisions(character, state)
	if not character then
		return
	end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = state
		end
	end
end

local function applyWalkSpeed(character)
	local char = character or player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid or flying then
		return
	end
	local desiredSpeed = speedEnabled and walkSpeedValue or 16
	if humanoid.WalkSpeed ~= desiredSpeed then
		pcall(function()
			humanoid.WalkSpeed = desiredSpeed
		end)
	end
end

local function setBoostFps(enabled)
	boostFpsEnabled = enabled

	if enabled then
		if not fpsBackup.lighting then
			fpsBackup.lighting = {
				GlobalShadows = Lighting.GlobalShadows,
				Brightness = Lighting.Brightness,
				EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
				EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
			}
		end

		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.EnvironmentDiffuseScale = 0
			Lighting.EnvironmentSpecularScale = 0
		end)

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			if fpsBackup.terrainWaterWaveSize == nil then
				fpsBackup.terrainWaterWaveSize = terrain.WaterWaveSize
				fpsBackup.terrainWaterReflectance = terrain.WaterReflectance
				fpsBackup.terrainWaterTransparency = terrain.WaterTransparency
			end
			pcall(function()
				terrain.WaterWaveSize = 0
				terrain.WaterReflectance = 0
				terrain.WaterTransparency = 1
			end)
		end

		pcall(function()
			local gs = UserSettings():GetService("UserGameSettings")
			if gs then
				if fpsBackup.qualityLevel == nil then
					fpsBackup.qualityLevel = gs.SavedQualityLevel
				end
				gs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
			end
		end)

		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") then
				if fpsBackup.parts[obj] == nil then
					fpsBackup.parts[obj] = {
						Material = obj.Material,
						CastShadow = obj.CastShadow,
					}
				end
				pcall(function()
					obj.CastShadow = false
					if obj.Material ~= Enum.Material.Neon and obj.Material ~= Enum.Material.ForceField then
						obj.Material = Enum.Material.SmoothPlastic
					end
				end)
			elseif obj:IsA("PostEffect") or obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
				if fpsBackup.effects[obj] == nil then
					fpsBackup.effects[obj] = obj.Enabled
				end
				pcall(function()
					obj.Enabled = false
				end)
			end
		end
	else
		if fpsBackup.lighting then
			pcall(function()
				Lighting.GlobalShadows = fpsBackup.lighting.GlobalShadows
				Lighting.Brightness = fpsBackup.lighting.Brightness
				Lighting.EnvironmentDiffuseScale = fpsBackup.lighting.EnvironmentDiffuseScale
				Lighting.EnvironmentSpecularScale = fpsBackup.lighting.EnvironmentSpecularScale
			end)
		end

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and fpsBackup.terrainWaterWaveSize ~= nil then
			pcall(function()
				terrain.WaterWaveSize = fpsBackup.terrainWaterWaveSize
				terrain.WaterReflectance = fpsBackup.terrainWaterReflectance
				terrain.WaterTransparency = fpsBackup.terrainWaterTransparency
			end)
		end

		pcall(function()
			local gs = UserSettings():GetService("UserGameSettings")
			if gs and fpsBackup.qualityLevel ~= nil then
				gs.SavedQualityLevel = fpsBackup.qualityLevel
			end
		end)

		for obj, data in pairs(fpsBackup.parts) do
			if obj and obj.Parent then
				pcall(function()
					obj.Material = data.Material
					obj.CastShadow = data.CastShadow
				end)
			end
		end
		table.clear(fpsBackup.parts)

		for obj, wasEnabled in pairs(fpsBackup.effects) do
			if obj and obj.Parent then
				pcall(function()
					obj.Enabled = wasEnabled
				end)
			end
		end
		table.clear(fpsBackup.effects)
	end
end

local function hopServerNow()
	if serverHopping then
		return
	end
	if (os.clock() - lastHopAttempt) < 3 then
		return
	end
	lastHopAttempt = os.clock()
	serverHopping = true

	task.spawn(function()
		local placeId = game.PlaceId
		local currentJobId = game.JobId
		local targetServerId = nil

		local okFetch, rawBody = pcall(function()
			local url = string.format(
				"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
				placeId
			)
			return game:HttpGet(url)
		end)

		if okFetch and type(rawBody) == "string" then
			local okDecode, decoded = pcall(function()
				return HttpService:JSONDecode(rawBody)
			end)
			if okDecode and type(decoded) == "table" and type(decoded.data) == "table" then
				for _, srv in ipairs(decoded.data) do
					if type(srv) == "table"
						and type(srv.id) == "string"
						and srv.id ~= currentJobId
						and tonumber(srv.playing)
						and tonumber(srv.maxPlayers)
						and srv.playing < srv.maxPlayers
					then
						targetServerId = srv.id
						break
					end
				end
			end
		end

		local hopped = false
		if targetServerId then
			hopped = pcall(function()
				TeleportService:TeleportToPlaceInstance(placeId, targetServerId, player)
			end)
		end

		if not hopped then
			pcall(function()
				TeleportService:Teleport(placeId, player)
			end)
		end

		task.wait(4)
		serverHopping = false
	end)
end

local function getTargetAimPoint(character, mode)
	if not character then
		return nil, nil
	end

	local head = character:FindFirstChild("Head")
	local root = character:FindFirstChild("HumanoidRootPart")
	local upperTorso = character:FindFirstChild("UpperTorso")
	local torso = character:FindFirstChild("Torso")
	local bodyPart = upperTorso or torso or root
	local refPart = head or bodyPart

	if not refPart then
		return nil, nil
	end

	if mode == "Neck" then
		local neckJoint = head and head:FindFirstChild("Neck")
		if neckJoint and neckJoint:IsA("Motor6D") and neckJoint.Part0 then
			local neckPos = neckJoint.Part0.CFrame:PointToWorldSpace(neckJoint.C0.Position)
			return neckPos, neckJoint.Part0
		end
		if head and bodyPart then
			local neckPos = head.Position:Lerp(bodyPart.Position, 0.45)
			return neckPos, head
		end
		if head then
			return head.Position - Vector3.new(0, head.Size.Y * 0.55, 0), head
		end
		return bodyPart.Position + Vector3.new(0, (bodyPart.Size.Y * 0.45), 0), bodyPart
	elseif mode == "Body" then
		if upperTorso and upperTorso:IsA("BasePart") then
			return upperTorso.Position, upperTorso
		end
		if torso and torso:IsA("BasePart") then
			return torso.Position, torso
		end
		if root and root:IsA("BasePart") then
			return root.Position, root
		end
	end

	if head and head:IsA("BasePart") then
		return head.Position, head
	end
	return bodyPart.Position, bodyPart
end

local function isTargetVisible(targetCharacter, aimPos, refPart)
	if not wallCheck then
		return true
	end

	local camera = workspace.CurrentCamera
	if not camera or not targetCharacter or not aimPos then
		return false
	end

	local origin = camera.CFrame.Position
	local direction = aimPos - origin

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local ignoreList = { camera }
	if player.Character then
		table.insert(ignoreList, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignoreList

	local result = workspace:Raycast(origin, direction, rayParams)
	if not result then
		return true
	end

	if result.Instance:IsDescendantOf(targetCharacter) or (refPart and result.Instance == refPart) then
		return true
	end

	if result.Instance.Transparency >= 0.85 or not result.Instance.CanCollide then
		table.insert(ignoreList, result.Instance)
		rayParams.FilterDescendantsInstances = ignoreList
		local secondResult = workspace:Raycast(origin, direction, rayParams)
		if not secondResult or secondResult.Instance:IsDescendantOf(targetCharacter) then
			return true
		end
	end

	return false
end

local function isValidTargetCharacter(character, isBot, maxRadius, ignoreFovAndWall)
	if not character or character == player.Character then
		return nil, nil, math.huge
	end
	if isBot and not botLockEnabled and not (autoFireInFOV and autoFireBot) then
		return nil, nil, math.huge
	end
	if isBot and teamCheck and isSameTeamModel(character) then
		clearLockedIfMatches(character)
		return nil, nil, math.huge
	end
	if not isCharacterAlive(character) then
		clearLockedIfMatches(character)
		return nil, nil, math.huge
	end

	local root = character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")

	if character:FindFirstChildOfClass("ForceField") then
		return nil, nil, math.huge
	end

	local aimPos, refPart = getTargetAimPoint(character, aimTargetMode)
	if not aimPos then
		return nil, nil, math.huge
	end

	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if ignoreFovAndWall then
		local dist3D = myRoot and (root.Position - myRoot.Position).Magnitude or 0
		return aimPos, refPart, dist3D
	end

	local camera = workspace.CurrentCamera
	if not camera then
		return nil, nil, math.huge
	end

	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local screenPos, onScreen = camera:WorldToViewportPoint(aimPos)
	if not onScreen or screenPos.Z <= 0 then
		return nil, nil, math.huge
	end

	local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
	if distFromCenter > maxRadius then
		return nil, nil, math.huge
	end

	if not isTargetVisible(character, aimPos, refPart) then
		return nil, nil, math.huge
	end

	return aimPos, refPart, distFromCenter
end

local function isValidTargetPlayer(targetPlayer, maxRadius, ignoreFovAndWall)
	if not targetPlayer or targetPlayer == player then
		return nil, nil, math.huge
	end
	if teamCheck and isSameTeam(targetPlayer) then
		return nil, nil, math.huge
	end
	return isValidTargetCharacter(targetPlayer.Character, false, maxRadius, ignoreFovAndWall)
end

local function getActiveBotModels()
	local bots = {}
	local seen = {}

	for _, desc in ipairs(workspace:GetDescendants()) do
		if desc:IsA("Humanoid") and desc.Health > 0.5 then
			local model = desc.Parent
			if model and model:IsA("Model") and model ~= player.Character and not seen[model] then
				local ownerPlr = Players:GetPlayerFromCharacter(model)
				if not ownerPlr and isCharacterAlive(model) then
					local lowerName = string.lower(model.Name)
					local isFriendlyNpc = string.find(lowerName, "friendly", 1, true)
						or string.find(lowerName, "ally", 1, true)
						or string.find(lowerName, "shop", 1, true)
						or string.find(lowerName, "vendor", 1, true)
						or (teamCheck and isSameTeamModel(model))
					if not isFriendlyNpc then
						seen[model] = true
						table.insert(bots, model)
					end
				end
			end
		end
	end

	return bots
end

local function isEntityStillValid(entity, maxRadius, ignoreFovAndWall)
	if not entity then
		return nil, nil, math.huge
	end
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		return isValidTargetPlayer(entity, maxRadius, ignoreFovAndWall)
	elseif typeof(entity) == "Instance" and entity:IsA("Model") then
		return isValidTargetCharacter(entity, true, maxRadius, ignoreFovAndWall)
	end
	return nil, nil, math.huge
end

local function resolveTargetPoint()
	local allowBots = botLockEnabled or (autoFireInFOV and autoFireBot)

	if currentLockedEntity then
		if isBotEntity(currentLockedEntity) and not allowBots then
			currentLockedEntity = nil
		elseif typeof(currentLockedEntity) == "Instance" and currentLockedEntity:IsA("Player") and teamCheck and isSameTeam(currentLockedEntity) then
			currentLockedEntity = nil
		else
			local stickyPos, stickyPart = isEntityStillValid(currentLockedEntity, fovSize * 1.2, false)
			if stickyPos then
				return stickyPos, stickyPart, currentLockedEntity
			else
				currentLockedEntity = nil
			end
		end
	end

	local bestEntity = nil
	local bestPos = nil
	local bestPart = nil
	local shortestDist = fovSize

	for _, targetPlayer in ipairs(Players:GetPlayers()) do
		local aimPos, refPart, dist = isValidTargetPlayer(targetPlayer, shortestDist, false)
		if aimPos and dist < shortestDist then
			shortestDist = dist
			bestPos = aimPos
			bestPart = refPart
			bestEntity = targetPlayer
		end
	end

	if allowBots then
		for _, botModel in ipairs(getActiveBotModels()) do
			local aimPos, refPart, dist = isValidTargetCharacter(botModel, true, shortestDist, false)
			if aimPos and dist < shortestDist then
				shortestDist = dist
				bestPos = aimPos
				bestPart = refPart
				bestEntity = botModel
			end
		end
	end

	currentLockedEntity = bestEntity
	return bestPos, bestPart, bestEntity
end

local function findSelectedOrNearestEnemyForTP()
	if selectedTpPlayerName and selectedTpPlayerName ~= "Nearest" then
		local chosen = Players:FindFirstChild(selectedTpPlayerName)
		if chosen and chosen:IsA("Player") then
			local aimPos, refPart, dist = isValidTargetPlayer(chosen, math.huge, true)
			if aimPos then
				return chosen, aimPos, refPart, dist
			end
		end
	end

	if currentLockedEntity then
		local lockedPos, lockedPart, lockedDist = isEntityStillValid(currentLockedEntity, math.huge, true)
		if lockedPos then
			return currentLockedEntity, lockedPos, lockedPart, lockedDist
		end
	end

	local nearestEntity = nil
	local nearestPos = nil
	local nearestPart = nil
	local nearestDist = math.huge

	for _, targetPlayer in ipairs(Players:GetPlayers()) do
		local aimPos, refPart, dist = isValidTargetPlayer(targetPlayer, math.huge, true)
		if aimPos and dist < nearestDist then
			nearestDist = dist
			nearestPos = aimPos
			nearestPart = refPart
			nearestEntity = targetPlayer
		end
	end

	if botLockEnabled then
		for _, botModel in ipairs(getActiveBotModels()) do
			local aimPos, refPart, dist = isValidTargetCharacter(botModel, true, math.huge, true)
			if aimPos and dist < nearestDist then
				nearestDist = dist
				nearestPos = aimPos
				nearestPart = refPart
				nearestEntity = botModel
			end
		end
	end

	return nearestEntity, nearestPos, nearestPart, nearestDist
end

local function setHoldFireState(active)
	if active == isHoldingMouse then
		return
	end
	isHoldingMouse = active

	if type(mouse1press) == "function" and type(mouse1release) == "function" then
		pcall(function()
			if active then
				mouse1press()
			else
				mouse1release()
			end
		end)
	end
end

local function triggerShotNow()
	lastShotClock = os.clock()

	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function()
			tool:Activate()
		end)
	end

	if holdFireMode then
		setHoldFireState(true)
	elseif type(mouse1press) == "function" and type(mouse1release) == "function" then
		if not isClickBusy then
			isClickBusy = true
			pcall(function()
				mouse1press()
			end)
			task.delay(0.025, function()
				pcall(function()
					mouse1release()
				end)
				isClickBusy = false
			end)
		end
	elseif type(mouse1click) == "function" then
		pcall(function()
			mouse1click()
		end)
	end
end

local function getCharacterFromEntity(entity)
	if not entity then
		return nil
	end
	if typeof(entity) == "Instance" then
		if entity:IsA("Player") then
			return entity.Character
		elseif entity:IsA("Model") then
			return entity
		end
	end
	return nil
end

local function positionBehindAndAim(targetEntity, aimPos)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local targetChar = getCharacterFromEntity(targetEntity)
	local enemyRoot = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Torso") or targetChar:FindFirstChild("UpperTorso"))
	if not myRoot or not enemyRoot or not aimPos then
		return false
	end

	pcall(function()
		local backOffset = -enemyRoot.CFrame.LookVector * tpBackDistance
		local destPos = enemyRoot.Position + backOffset + Vector3.new(0, 0.35, 0)
		myRoot.CFrame = CFrame.lookAt(destPos, aimPos)
		myRoot.AssemblyLinearVelocity = Vector3.zero

		local camera = workspace.CurrentCamera
		if camera then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, aimPos)
		end
	end)
	return true
end

local function teleportBehindAndFire(targetEntity, aimPos)
	local targetChar = getCharacterFromEntity(targetEntity)
	local enemyHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
	if not enemyHum or not aimPos or not isCharacterAlive(targetChar) then
		return
	end

	currentLockedEntity = targetEntity

	task.spawn(function()
		local stepDelay = math.clamp(1 / math.max(fireRate, 1), 0.04, 0.16)
		for _ = 1, tpBurstShots do
			if not isCharacterAlive(targetChar) then
				break
			end
			local curAimPos = select(1, getTargetAimPoint(targetChar, aimTargetMode)) or aimPos
			if not positionBehindAndAim(targetEntity, curAimPos) then
				break
			end
			triggerShotNow()
			task.wait(stepDelay)
		end
		if holdFireMode then
			setHoldFireState(false)
		end
	end)
end

local function triggerTpKillAllOnce()
	if tpKillAllRunning then
		return
	end
	tpKillAllRunning = true

	task.spawn(function()
		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local returnCFrame = myRoot and myRoot.CFrame or nil
		local stepDelay = math.clamp(1 / math.max(fireRate, 1), 0.04, 0.15)

		local queue = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local aimPos = isValidTargetPlayer(p, math.huge, true)
			if aimPos then
				table.insert(queue, p)
			end
		end
		if botLockEnabled then
			for _, botModel in ipairs(getActiveBotModels()) do
				local aimPos = isValidTargetCharacter(botModel, true, math.huge, true)
				if aimPos then
					table.insert(queue, botModel)
				end
			end
		end

		for _, targetEntity in ipairs(queue) do
			currentLockedEntity = targetEntity
			local targetChar = getCharacterFromEntity(targetEntity)

			local startWait = os.clock()
			while true do
				local aimPos = isEntityStillValid(targetEntity, math.huge, true)
				if not aimPos or not isCharacterAlive(targetChar) then
					break
				end
				if (os.clock() - startWait) > 1.8 then
					break
				end

				if not positionBehindAndAim(targetEntity, aimPos) then
					break
				end
				triggerShotNow()
				task.wait(stepDelay)
			end

			task.wait(math.max(tpKillDelay, 0.08))
		end

		if holdFireMode then
			setHoldFireState(false)
		end
		currentLockedEntity = nil

		local curRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if returnCFrame and curRoot then
			pcall(function()
				curRoot.CFrame = returnCFrame
				curRoot.AssemblyLinearVelocity = Vector3.zero
			end)
		end

		tpKillAllRunning = false
	end)
end

-- สีธีม UI
local THEME = {
	bgMain = Color3.fromRGB(16, 18, 24),
	bgPanel = Color3.fromRGB(22, 25, 33),
	bgTop = Color3.fromRGB(20, 23, 31),
	bgControl = Color3.fromRGB(30, 34, 45),
	bgControlHover = Color3.fromRGB(38, 43, 57),
	bgActive = Color3.fromRGB(22, 125, 92),
	bgDanger = Color3.fromRGB(150, 46, 58),
	bgAction = Color3.fromRGB(38, 92, 158),
	accent = Color3.fromRGB(0, 235, 160),
	accentText = Color3.fromRGB(10, 18, 15),
	textPrimary = Color3.fromRGB(240, 244, 250),
	textMuted = Color3.fromRGB(155, 165, 182),
	border = Color3.fromRGB(42, 47, 62),
}

local function addStroke(instance, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or THEME.border
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	return stroke
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SecretHubNativeUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parentOk = pcall(function()
	screenGui.Parent = CoreGui
end)
if not parentOk or not screenGui.Parent then
	screenGui.Parent = player:WaitForChild("PlayerGui")
end
_G.SECRET_HUB_GUI = screenGui

local fallbackFovFrame = Instance.new("Frame")
fallbackFovFrame.Name = "FallbackFovCircle"
fallbackFovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fallbackFovFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
fallbackFovFrame.Size = UDim2.new(0, fovSize * 2, 0, fovSize * 2)
fallbackFovFrame.BackgroundTransparency = 1
fallbackFovFrame.Visible = (not drawingOk) and showFov
fallbackFovFrame.Parent = screenGui
Instance.new("UICorner", fallbackFovFrame).CornerRadius = UDim.new(1, 0)
local fallbackFovStroke = addStroke(fallbackFovFrame, THEME.accent, 2, 0.15)

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenToggleButton"
openBtn.Size = UDim2.new(0, 122, 0, 36)
openBtn.Position = UDim2.new(0, 16, 0, 120)
openBtn.BackgroundColor3 = THEME.bgTop
openBtn.TextColor3 = THEME.accent
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 13
openBtn.Text = "SECRET HUB"
openBtn.BorderSizePixel = 0
openBtn.Parent = screenGui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 9)
openCorner.Parent = openBtn
addStroke(openBtn, THEME.accent, 1, 0.45)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 500, 0, 345)
mainFrame.Position = UDim2.new(0.5, -250, 0.5, -172)
mainFrame.BackgroundColor3 = THEME.bgMain
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame
addStroke(mainFrame, THEME.border, 1.2, 0.2)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = THEME.bgTop
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 12)
topCorner.Parent = topBar

local topDivider = Instance.new("Frame")
topDivider.Size = UDim2.new(1, 0, 0, 1)
topDivider.Position = UDim2.new(0, 0, 1, -1)
topDivider.BackgroundColor3 = THEME.border
topDivider.BackgroundTransparency = 0.45
topDivider.BorderSizePixel = 0
topDivider.Parent = topBar

local titleDot = Instance.new("Frame")
titleDot.Size = UDim2.new(0, 8, 0, 8)
titleDot.Position = UDim2.new(0, 14, 0.5, -4)
titleDot.BackgroundColor3 = THEME.accent
titleDot.BorderSizePixel = 0
titleDot.Parent = topBar
Instance.new("UICorner", titleDot).CornerRadius = UDim.new(1, 0)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0, 140, 1, 0)
titleLabel.Position = UDim2.new(0, 28, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = THEME.textPrimary
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 15
titleLabel.Text = "SECRET HUB"
titleLabel.Parent = topBar

local subTitleLabel = Instance.new("TextLabel")
subTitleLabel.Size = UDim2.new(1, -210, 1, 0)
subTitleLabel.Position = UDim2.new(0, 145, 0, 0)
subTitleLabel.BackgroundTransparency = 1
subTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
subTitleLabel.TextColor3 = THEME.textMuted
subTitleLabel.Font = Enum.Font.GothamMedium
subTitleLabel.TextSize = 11
subTitleLabel.Text = "v3.11  •  [K] TP Behind  |  [L] Kill Loop 1 รอบ"
subTitleLabel.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 26)
closeBtn.Position = UDim2.new(1, -40, 0.5, -13)
closeBtn.BackgroundColor3 = THEME.bgControl
closeBtn.TextColor3 = THEME.textPrimary
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Text = "✕"
closeBtn.BorderSizePixel = 0
closeBtn.Parent = topBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 7)
closeCorner.Parent = closeBtn
addStroke(closeBtn, THEME.border, 1, 0.4)

closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
end)

openBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		mainFrame.Visible = not mainFrame.Visible
	elseif input.KeyCode == Enum.KeyCode.K and keyKTpBehind then
		local targetPlayer, aimPos = findSelectedOrNearestEnemyForTP()
		if targetPlayer and aimPos then
			teleportBehindAndFire(targetPlayer, aimPos)
		end
	elseif input.KeyCode == Enum.KeyCode.L and keyLTpLoop then
		triggerTpKillAllOnce()
	end
end)

local tabList = Instance.new("Frame")
tabList.Size = UDim2.new(0, 124, 1, -54)
tabList.Position = UDim2.new(0, 10, 0, 48)
tabList.BackgroundColor3 = THEME.bgPanel
tabList.BorderSizePixel = 0
tabList.Parent = mainFrame

local tabCorner = Instance.new("UICorner")
tabCorner.CornerRadius = UDim.new(0, 10)
tabCorner.Parent = tabList
addStroke(tabList, THEME.border, 1, 0.45)

local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabList

local tabPad = Instance.new("UIPadding")
tabPad.PaddingTop = UDim.new(0, 10)
tabPad.PaddingLeft = UDim.new(0, 8)
tabPad.PaddingRight = UDim.new(0, 8)
tabPad.Parent = tabList

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -148, 1, -54)
contentHolder.Position = UDim2.new(0, 140, 0, 48)
contentHolder.BackgroundColor3 = THEME.bgPanel
contentHolder.BorderSizePixel = 0
contentHolder.Parent = mainFrame

local contentCorner = Instance.new("UICorner")
contentCorner.CornerRadius = UDim.new(0, 10)
contentCorner.Parent = contentHolder
addStroke(contentHolder, THEME.border, 1, 0.45)

local pages = {}
local tabButtons = {}

local function createPage(name)
	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "Page"
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = THEME.accent
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = contentHolder

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = page

	pages[name] = page

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = THEME.bgControl
	btn.TextColor3 = THEME.textMuted
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.Text = name
	btn.BorderSizePixel = 0
	btn.Parent = tabList

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 7)
	btnCorner.Parent = btn

	tabButtons[name] = btn

	btn.MouseButton1Click:Connect(function()
		for pName, pFrame in pairs(pages) do
			local active = (pName == name)
			pFrame.Visible = active
			tabButtons[pName].BackgroundColor3 = active and THEME.accent or THEME.bgControl
			tabButtons[pName].TextColor3 = active and THEME.accentText or THEME.textMuted
			tabButtons[pName].Font = active and Enum.Font.GothamBold or Enum.Font.GothamSemibold
		end
	end)

	return page
end

local function addSectionHeader(parent, titleText)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = THEME.accent
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.Text = string.upper(titleText)
	lbl.Parent = parent
	return lbl
end

local function addToggle(parent, text, defaultVal, callback)
	local state = defaultVal
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = state and THEME.bgActive or THEME.bgControl
	btn.TextColor3 = THEME.textPrimary
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.Text = text .. ": " .. (state and "ON" or "OFF")
	btn.BorderSizePixel = 0
	btn.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = btn
	addStroke(btn, state and THEME.accent or THEME.border, 1, state and 0.45 or 0.65)

	local function setVisual(newState)
		state = newState
		btn.Text = text .. ": " .. (state and "ON" or "OFF")
		btn.BackgroundColor3 = state and THEME.bgActive or THEME.bgControl
	end

	btn.MouseButton1Click:Connect(function()
		setVisual(not state)
		callback(state)
	end)
	return btn, setVisual
end

local function addActionButton(parent, text, bgColor, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = bgColor or THEME.bgAction
	btn.TextColor3 = THEME.textPrimary
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Text = text
	btn.BorderSizePixel = 0
	btn.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = btn
	addStroke(btn, THEME.border, 1, 0.55)

	btn.MouseButton1Click:Connect(function()
		callback(btn)
	end)
	return btn
end

local function addStepControl(parent, labelText, initialVal, stepVal, minVal, maxVal, callback)
	local currentVal = initialVal
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 34)
	row.BackgroundColor3 = THEME.bgControl
	row.BorderSizePixel = 0
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = row
	addStroke(row, THEME.border, 1, 0.65)

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.new(0, 34, 1, -6)
	minusBtn.Position = UDim2.new(0, 3, 0, 3)
	minusBtn.BackgroundColor3 = THEME.bgControlHover
	minusBtn.TextColor3 = THEME.textPrimary
	minusBtn.Font = Enum.Font.GothamBold
	minusBtn.TextSize = 15
	minusBtn.Text = "-"
	minusBtn.BorderSizePixel = 0
	minusBtn.Parent = row
	Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 6)

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -74, 1, 0)
	infoLabel.Position = UDim2.new(0, 37, 0, 0)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = THEME.textPrimary
	infoLabel.Font = Enum.Font.GothamSemibold
	infoLabel.TextSize = 13
	infoLabel.Text = labelText .. ": " .. tostring(currentVal)
	infoLabel.Parent = row

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.new(0, 34, 1, -6)
	plusBtn.Position = UDim2.new(1, -37, 0, 3)
	plusBtn.BackgroundColor3 = THEME.bgControlHover
	plusBtn.TextColor3 = THEME.textPrimary
	plusBtn.Font = Enum.Font.GothamBold
	plusBtn.TextSize = 15
	plusBtn.Text = "+"
	plusBtn.BorderSizePixel = 0
	plusBtn.Parent = row
	Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 6)

	local function updateVal(newVal)
		currentVal = math.clamp(newVal, minVal, maxVal)
		infoLabel.Text = labelText .. ": " .. tostring(currentVal)
		callback(currentVal)
	end

	minusBtn.MouseButton1Click:Connect(function()
		updateVal(currentVal - stepVal)
	end)
	plusBtn.MouseButton1Click:Connect(function()
		updateVal(currentVal + stepVal)
	end)
end

local mainPage = createPage("Main")
local combatPage = createPage("Combat")
local visualPage = createPage("Visual")
local movePage = createPage("Movement")
local settingsPage = createPage("Settings")

mainPage.Visible = true
tabButtons["Main"].BackgroundColor3 = THEME.accent
tabButtons["Main"].TextColor3 = THEME.accentText
tabButtons["Main"].Font = Enum.Font.GothamBold

addSectionHeader(mainPage, "Overview")
local infoBox = Instance.new("TextLabel")
infoBox.Size = UDim2.new(1, 0, 0, 96)
infoBox.BackgroundColor3 = THEME.bgControl
infoBox.TextColor3 = THEME.textPrimary
infoBox.Font = Enum.Font.Gotham
infoBox.TextSize = 12
infoBox.TextWrapped = true
infoBox.TextXAlignment = Enum.TextXAlignment.Left
infoBox.Text = "  • [K] TP หลังผู้เล่นที่เลือก/ใกล้สุด   |   [L] Kill Loop 1 รอบแล้วกลับจุดเดิม\n  • ESP: คน = สีแดง / บอท = สีน้ำเงิน   |   Team Check เริ่มต้น ON (ข้าม FFA)\n  • กรองศพและบอทเพื่อนร่วมทีม   |   Boost FPS ใน Settings\n  • กด RightShift เพื่อซ่อน/เปิดเมนู"
infoBox.Parent = mainPage

local infoCorner = Instance.new("UICorner")
infoCorner.CornerRadius = UDim.new(0, 8)
infoCorner.Parent = infoBox
addStroke(infoBox, THEME.border, 1, 0.55)

addSectionHeader(combatPage, "Aim & Firing")
addToggle(combatPage, "Aimlock", aimLock, function(v)
	aimLock = v
	if not v then
		currentLockedEntity = nil
	end
	if refreshAimPartButtons then
		refreshAimPartButtons()
	end
end)
addToggle(combatPage, "Bot Lock", botLockEnabled, function(v)
	botLockEnabled = v
	currentLockedEntity = nil
end)

local setShowFovCombatVisual, setShowFovVisualVisual
local function setShowFovState(v)
	showFov = v
	if setShowFovCombatVisual then
		setShowFovCombatVisual(v)
	end
	if setShowFovVisualVisual then
		setShowFovVisualVisual(v)
	end
	if syncShowFovVisuals then
		syncShowFovVisuals()
	end
end

local _, fShowFovCombat = addToggle(combatPage, "Show FOV", showFov, function(v)
	setShowFovState(v)
end)
setShowFovCombatVisual = fShowFovCombat

local setAimHeadVisual, setAimNeckVisual, setAimBodyVisual
local _, fHead = addToggle(combatPage, "Aim Head", aimTargetMode == "Head", function(v)
	if v then
		aimTargetMode = "Head"
		aimLock = true
		currentLockedEntity = nil
	elseif aimTargetMode == "Head" then
		aimLock = false
	end
	if refreshAimPartButtons then
		refreshAimPartButtons()
	end
end)
setAimHeadVisual = fHead

local _, fNeck = addToggle(combatPage, "Aim Neck", aimTargetMode == "Neck", function(v)
	if v then
		aimTargetMode = "Neck"
		aimLock = true
		currentLockedEntity = nil
	elseif aimTargetMode == "Neck" then
		aimLock = false
	end
	if refreshAimPartButtons then
		refreshAimPartButtons()
	end
end)
setAimNeckVisual = fNeck

local _, fBody = addToggle(combatPage, "Aim Body", aimTargetMode == "Body", function(v)
	if v then
		aimTargetMode = "Body"
		aimLock = true
		currentLockedEntity = nil
	elseif aimTargetMode == "Body" then
		aimLock = false
	end
	if refreshAimPartButtons then
		refreshAimPartButtons()
	end
end)
setAimBodyVisual = fBody

refreshAimPartButtons = function()
	if setAimHeadVisual then
		setAimHeadVisual(aimLock and aimTargetMode == "Head")
	end
	if setAimNeckVisual then
		setAimNeckVisual(aimLock and aimTargetMode == "Neck")
	end
	if setAimBodyVisual then
		setAimBodyVisual(aimLock and aimTargetMode == "Body")
	end
end

addToggle(combatPage, "No Recoil", noRecoilEnabled, function(v)
	noRecoilEnabled = v
end)
addStepControl(combatPage, "No Recoil Strength (%)", math.floor(noRecoilStrength * 100), 5, 0, 100, function(v)
	noRecoilStrength = v / 100
end)
addToggle(combatPage, "Wall Check", wallCheck, function(v)
	wallCheck = v
end)
addToggle(combatPage, "Auto Fire", autoFireInFOV, function(v)
	autoFireInFOV = v
	if not v then
		setHoldFireState(false)
	end
end)
addToggle(combatPage, "Auto Fire Bot", autoFireBot, function(v)
	autoFireBot = v
	if not v and isBotEntity(currentLockedEntity) and not botLockEnabled then
		currentLockedEntity = nil
	end
end)
addToggle(combatPage, "Hold Fire Mode", holdFireMode, function(v)
	holdFireMode = v
	if not v then
		setHoldFireState(false)
	end
end)
addToggle(combatPage, "Mouse Assist", mouseAssist, function(v)
	mouseAssist = v
end)
addToggle(combatPage, "Team Check", teamCheck, function(v)
	teamCheck = v
	if v and typeof(currentLockedEntity) == "Instance" and currentLockedEntity:IsA("Player") and isSameTeam(currentLockedEntity) then
		currentLockedEntity = nil
	end
end)
addStepControl(combatPage, "Fire Rate", fireRate, 1, 1, 40, function(v)
	fireRate = v
end)
addStepControl(combatPage, "Smoothness (%)", math.floor(smoothness * 100), 5, 0, 80, function(v)
	smoothness = v / 100
end)
addStepControl(combatPage, "Aim Tolerance (px)", aimTolerance, 5, 10, 250, function(v)
	aimTolerance = v
end)

addSectionHeader(combatPage, "Target Player & Teleport Kill")
local targetSelectorRow = Instance.new("Frame")
targetSelectorRow.Size = UDim2.new(1, 0, 0, 34)
targetSelectorRow.BackgroundColor3 = THEME.bgControl
targetSelectorRow.BorderSizePixel = 0
targetSelectorRow.Parent = combatPage
Instance.new("UICorner", targetSelectorRow).CornerRadius = UDim.new(0, 7)
addStroke(targetSelectorRow, THEME.border, 1, 0.65)

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, -138, 1, 0)
targetLabel.Position = UDim2.new(0, 10, 0, 0)
targetLabel.BackgroundTransparency = 1
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.TextTruncate = Enum.TextTruncate.AtEnd
targetLabel.TextColor3 = THEME.textPrimary
targetLabel.Font = Enum.Font.GothamSemibold
targetLabel.TextSize = 12
targetLabel.Text = "TP Target: Nearest"
targetLabel.Parent = targetSelectorRow

local prevPlayerBtn = Instance.new("TextButton")
prevPlayerBtn.Size = UDim2.new(0, 62, 1, -6)
prevPlayerBtn.Position = UDim2.new(1, -128, 0, 3)
prevPlayerBtn.BackgroundColor3 = THEME.bgControlHover
prevPlayerBtn.TextColor3 = THEME.textPrimary
prevPlayerBtn.Font = Enum.Font.GothamBold
prevPlayerBtn.TextSize = 11
prevPlayerBtn.Text = "Prev"
prevPlayerBtn.BorderSizePixel = 0
prevPlayerBtn.Parent = targetSelectorRow
Instance.new("UICorner", prevPlayerBtn).CornerRadius = UDim.new(0, 6)

local nextPlayerBtn = Instance.new("TextButton")
nextPlayerBtn.Size = UDim2.new(0, 60, 1, -6)
nextPlayerBtn.Position = UDim2.new(1, -63, 0, 3)
nextPlayerBtn.BackgroundColor3 = THEME.bgControlHover
nextPlayerBtn.TextColor3 = THEME.textPrimary
nextPlayerBtn.Font = Enum.Font.GothamBold
nextPlayerBtn.TextSize = 11
nextPlayerBtn.Text = "Next"
nextPlayerBtn.BorderSizePixel = 0
nextPlayerBtn.Parent = targetSelectorRow
Instance.new("UICorner", nextPlayerBtn).CornerRadius = UDim.new(0, 6)

local function getCandidatePlayerNames()
	local list = { "Nearest" }
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			table.insert(list, p.Name)
		end
	end
	return list
end

refreshTpTargetLabel = function()
	local candidates = getCandidatePlayerNames()
	local found = false
	for _, name in ipairs(candidates) do
		if name == selectedTpPlayerName then
			found = true
			break
		end
	end
	if not found then
		selectedTpPlayerName = "Nearest"
	end

	if selectedTpPlayerName == "Nearest" then
		targetLabel.Text = "TP Target: Nearest"
	else
		local pObj = Players:FindFirstChild(selectedTpPlayerName)
		local disp = (pObj and pObj.DisplayName ~= selectedTpPlayerName) and (" (" .. pObj.DisplayName .. ")") or ""
		targetLabel.Text = "TP Target: " .. selectedTpPlayerName .. disp
	end
end

local function cycleTpTarget(step)
	local candidates = getCandidatePlayerNames()
	if #candidates == 0 then
		selectedTpPlayerName = "Nearest"
		refreshTpTargetLabel()
		return
	end
	local idx = 1
	for i, name in ipairs(candidates) do
		if name == selectedTpPlayerName then
			idx = i
			break
		end
	end
	local nextIdx = ((idx - 1 + step) % #candidates) + 1
	selectedTpPlayerName = candidates[nextIdx]
	refreshTpTargetLabel()
end

prevPlayerBtn.MouseButton1Click:Connect(function()
	cycleTpTarget(-1)
end)
nextPlayerBtn.MouseButton1Click:Connect(function()
	cycleTpTarget(1)
end)

Players.PlayerAdded:Connect(refreshTpTargetLabel)
Players.PlayerRemoving:Connect(function(rem)
	if selectedTpPlayerName == rem.Name then
		selectedTpPlayerName = "Nearest"
	end
	refreshTpTargetLabel()
end)
refreshTpTargetLabel()

addToggle(combatPage, "Key [K] TP Behind Enemy", keyKTpBehind, function(v)
	keyKTpBehind = v
end)
addToggle(combatPage, "Key [L] Kill Loop (1x)", keyLTpLoop, function(v)
	keyLTpLoop = v
end)
addActionButton(combatPage, "TP Behind Selected [K]", THEME.bgAction, function()
	local targetPlayer, aimPos = findSelectedOrNearestEnemyForTP()
	if targetPlayer and aimPos then
		teleportBehindAndFire(targetPlayer, aimPos)
	end
end)
addActionButton(combatPage, "Kill Loop 1 Round & Return [L]", THEME.bgAction, function()
	triggerTpKillAllOnce()
end)

addStepControl(combatPage, "TP Back Dist (x0.5)", math.floor(tpBackDistance * 2), 1, 4, 16, function(v)
	tpBackDistance = v * 0.5
end)
addStepControl(combatPage, "TP Burst Shots", tpBurstShots, 1, 1, 10, function(v)
	tpBurstShots = v
end)
addStepControl(combatPage, "TP Loop Delay (x0.05s)", math.floor(tpKillDelay * 20), 1, 2, 20, function(v)
	tpKillDelay = v * 0.05
end)

addSectionHeader(visualPage, "FOV & ESP")
local _, fShowFovVisual = addToggle(visualPage, "Show FOV", showFov, function(v)
	setShowFovState(v)
end)
setShowFovVisualVisual = fShowFovVisual

syncShowFovVisuals = function()
	if drawingOk and fovCircle then
		pcall(function()
			fovCircle.Visible = showFov
			fovCircle.Radius = fovSize
		end)
	end
	fallbackFovFrame.Visible = (not drawingOk) and showFov
	fallbackFovFrame.Size = UDim2.new(0, fovSize * 2, 0, fovSize * 2)
end

addStepControl(visualPage, "FOV Size (1-1000)", fovSize, 15, 1, 1000, function(v)
	fovSize = v
	syncShowFovVisuals()
end)
addToggle(visualPage, "ESP Player (Red)", espPlayer, function(v)
	espPlayer = v
end)
addToggle(visualPage, "ESP Bot (Blue)", espBot, function(v)
	espBot = v
end)
addToggle(visualPage, "ESP Name", espName, function(v)
	espName = v
end)
addToggle(visualPage, "ESP Minimap Dots", espMinimap, function(v)
	espMinimap = v
end)
addStepControl(visualPage, "Minimap Range", minimapRange, 20, 40, 400, function(v)
	minimapRange = v
end)
addToggle(visualPage, "ESP Team Check", espTeamCheck, function(v)
	espTeamCheck = v
end)

addSectionHeader(movePage, "Character Movement")
addToggle(movePage, "God / Anti-Down", godModeEnabled, function(v)
	godModeEnabled = v
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and v then
		pcall(function()
			if humanoid.MaxHealth > 0 then
				humanoid.Health = humanoid.MaxHealth
			end
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		end)
	elseif humanoid and not v then
		pcall(function()
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		end)
	end
end)
addToggle(movePage, "Speed", speedEnabled, function(v)
	speedEnabled = v
	applyWalkSpeed(player.Character)
end)
addStepControl(movePage, "WalkSpeed (1-100)", walkSpeedValue, 2, 1, 100, function(v)
	walkSpeedValue = v
	applyWalkSpeed(player.Character)
end)
addToggle(movePage, "Fly", flying, function(v)
	flying = v
	if not flying and wasFlying then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid then
			humanoid.PlatformStand = false
		end
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
		end
		applyWalkSpeed(character)
	end
	wasFlying = flying
end)
addStepControl(movePage, "Fly Speed", flySpeed, 5, 10, 150, function(v)
	flySpeed = v
end)
addToggle(movePage, "Noclip", noclip, function(v)
	noclip = v
	if not noclip and wasNoclip then
		resetCharacterCollisions(player.Character, true)
	end
	wasNoclip = noclip
end)

addSectionHeader(settingsPage, "Performance & Server")
addToggle(settingsPage, "Boost FPS", boostFpsEnabled, function(v)
	setBoostFps(v)
end)
addActionButton(settingsPage, "Server Hop Now", THEME.bgAction, function()
	hopServerNow()
end)

local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(1, 0, 0, 34)
resetBtn.BackgroundColor3 = THEME.bgDanger
resetBtn.TextColor3 = THEME.textPrimary
resetBtn.Font = Enum.Font.GothamBold
resetBtn.TextSize = 13
resetBtn.Text = "Reset Character"
resetBtn.BorderSizePixel = 0
resetBtn.Parent = settingsPage

local resetCorner = Instance.new("UICorner")
resetCorner.CornerRadius = UDim.new(0, 7)
resetCorner.Parent = resetBtn
addStroke(resetBtn, THEME.border, 1, 0.55)

resetBtn.MouseButton1Click:Connect(function()
	if player.Character then
		player.Character:BreakJoints()
	end
end)

player.CharacterAdded:Connect(function(newChar)
	task.wait(0.15)
	applyWalkSpeed(newChar)
	if godModeEnabled then
		local hum = newChar:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
			end)
		end
	end
end)

Players.PlayerRemoving:Connect(function(removedPlayer)
	if currentLockedEntity == removedPlayer then
		currentLockedEntity = nil
	end
	clearEntityESP(removedPlayer)
end)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)

	if drawingOk and fovCircle then
		pcall(function()
			fovCircle.Position = center
			fovCircle.Radius = fovSize
			fovCircle.Visible = showFov
			fovCircle.Color = currentLockedEntity and Color3.fromRGB(255, 65, 65) or THEME.accent
		end)
	end
	fallbackFovFrame.Visible = (not drawingOk) and showFov
	fallbackFovFrame.Size = UDim2.new(0, fovSize * 2, 0, fovSize * 2)
	fallbackFovStroke.Color = currentLockedEntity and Color3.fromRGB(255, 65, 65) or THEME.accent

	local minimapRadiusPx = 64
	local minimapCenter = Vector2.new(camera.ViewportSize.X - 96, 108)
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local showRadarNow = drawingOk and espMinimap and (myRoot ~= nil)

	if drawingOk and minimapBg and minimapRing and minimapCenterDot then
		pcall(function()
			minimapBg.Position = minimapCenter
			minimapBg.Radius = minimapRadiusPx
			minimapBg.Visible = showRadarNow

			minimapRing.Position = minimapCenter
			minimapRing.Radius = minimapRadiusPx
			minimapRing.Visible = showRadarNow

			minimapCenterDot.Position = minimapCenter
			minimapCenterDot.Visible = showRadarNow
		end)
	end

	local needTarget = aimLock or autoFireInFOV or noRecoilEnabled
	local aimPos, _, resolvedEntity
	if needTarget then
		aimPos, _, resolvedEntity = resolveTargetPoint()
	end

	local targetIsBot = isBotEntity(resolvedEntity)
	local targetScreenPos, onScreen

	if aimPos then
		targetScreenPos, onScreen = camera:WorldToViewportPoint(aimPos)
	end

	local canAimThisTarget = aimLock and (not targetIsBot or botLockEnabled)
	if canAimThisTarget and aimPos and onScreen and targetScreenPos and targetScreenPos.Z > 0 then
		pcall(function()
			camera.CameraType = Enum.CameraType.Custom
		end)
		local targetCFrame = CFrame.lookAt(camera.CFrame.Position, aimPos)
		if smoothness <= 0 then
			camera.CFrame = targetCFrame
		else
			local alpha = math.clamp(1 - smoothness, 0.2, 0.75)
			camera.CFrame = camera.CFrame:Lerp(targetCFrame, alpha)
		end
	elseif noRecoilEnabled and aimPos and onScreen and targetScreenPos and targetScreenPos.Z > 0 then
		local sinceShot = os.clock() - lastShotClock
		if sinceShot <= 0.25 or isHoldingMouse then
			local targetCFrame = CFrame.lookAt(camera.CFrame.Position, aimPos)
			local recoilAlpha = math.clamp(noRecoilStrength * 0.65, 0.05, 0.85)
			camera.CFrame = camera.CFrame:Lerp(targetCFrame, recoilAlpha)
		end
	end

	local shouldFire = false
	if autoFireInFOV and aimPos and onScreen and targetScreenPos and targetScreenPos.Z > 0 then
		if (not targetIsBot) or autoFireBot then
			local aimError = (Vector2.new(targetScreenPos.X, targetScreenPos.Y) - center).Magnitude
			if canAimThisTarget or aimError <= aimTolerance then
				shouldFire = true
			end
		end
	end

	if shouldFire and fireRate > 0 then
		local interval = 1 / fireRate
		local now = os.clock()
		if (now - lastShotTime) >= interval then
			lastShotTime = now
			triggerShotNow()
		end
	elseif isHoldingMouse then
		setHoldFireState(false)
	end

	local flatLook = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	if flatLook.Magnitude < 1e-4 then
		flatLook = Vector3.new(myRoot and myRoot.CFrame.LookVector.X or 0, 0, myRoot and myRoot.CFrame.LookVector.Z or -1)
	end
	flatLook = flatLook.Unit
	local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X).Unit

	local espEntries = {}
	for _, targetPlayer in ipairs(Players:GetPlayers()) do
		if targetPlayer ~= player then
			local sameTeam = espTeamCheck and isSameTeam(targetPlayer)
			local character = targetPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local isValidESP = (not sameTeam) and isCharacterAlive(character)
			table.insert(espEntries, {
				key = targetPlayer,
				isBot = false,
				tagName = targetPlayer.Name,
				displayName = targetPlayer.DisplayName,
				character = character,
				humanoid = humanoid,
				isValidESP = isValidESP,
				baseColor = PLAYER_ESP_COLOR,
			})
		end
	end

	for _, botModel in ipairs(getActiveBotModels()) do
		local humanoid = botModel:FindFirstChildOfClass("Humanoid")
		local isValidESP = isCharacterAlive(botModel)
		table.insert(espEntries, {
			key = botModel,
			isBot = true,
			tagName = botModel.Name,
			displayName = "[BOT] " .. botModel.Name,
			character = botModel,
			humanoid = humanoid,
			isValidESP = isValidESP,
			baseColor = BOT_ESP_COLOR,
		})
	end

	local activeKeys = {}
	for _, entry in ipairs(espEntries) do
		activeKeys[entry.key] = true
		local character = entry.character
		local humanoid = entry.humanoid
		local head = character and character:FindFirstChild("Head")
		local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"))
		local isValidESP = entry.isValidESP
		local allowBodyESP = entry.isBot and espBot or ((not entry.isBot) and espPlayer)

		if allowBodyESP and isValidESP then
			local hl = ensureHighlight(entry.key, entry.tagName, character)
			if hl then
				pcall(function()
					hl.Enabled = true
					hl.FillColor = (entry.key == currentLockedEntity)
						and Color3.fromRGB(255, 210, 0)
						or entry.baseColor
					hl.OutlineColor = entry.baseColor
				end)
			end
		else
			if highlights[entry.key] then
				pcall(function()
					highlights[entry.key].Enabled = false
				end)
			end
		end

		local tag = ensureNameTag(entry.key)
		if tag then
			if espName and allowBodyESP and isValidESP and (head or root) then
				local anchorPart = head or root
				local worldPos = anchorPart.Position + Vector3.new(0, 2.2, 0)
				local screenPos, tagOnScreen = camera:WorldToViewportPoint(worldPos)
				if tagOnScreen and screenPos.Z > 0 then
					pcall(function()
						tag.Position = Vector2.new(screenPos.X, screenPos.Y)
						tag.Color = entry.baseColor
						tag.Text = string.format("%s [%d]", entry.displayName, math.floor(humanoid.Health))
						tag.Visible = true
					end)
				else
					pcall(function()
						tag.Visible = false
					end)
				end
			else
				pcall(function()
					tag.Visible = false
				end)
			end
		end

		local dot = ensureMinimapDot(entry.key)
		if dot then
			if showRadarNow and allowBodyESP and isValidESP and root then
				local delta = root.Position - myRoot.Position
				local flatDelta = Vector3.new(delta.X, 0, delta.Z)
				local forwardDist = flatDelta:Dot(flatLook)
				local rightDist = flatDelta:Dot(flatRight)

				local relVec = Vector2.new(rightDist, -forwardDist) / math.max(minimapRange, 1)
				if relVec.Magnitude > 1 then
					relVec = relVec.Unit
				end

				local dotPos = minimapCenter + (relVec * (minimapRadiusPx - 6))
				local isLockedEnemy = (entry.key == currentLockedEntity)
				pcall(function()
					dot.Position = dotPos
					dot.Radius = isLockedEnemy and 5.2 or 4.0
					dot.Color = isLockedEnemy and Color3.fromRGB(255, 195, 25) or entry.baseColor
					dot.Visible = true
				end)
			else
				pcall(function()
					dot.Visible = false
				end)
			end
		end
	end

	for key in pairs(highlights) do
		if not activeKeys[key] then
			clearEntityESP(key)
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local character = player.Character
	if not character then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end

	if godModeEnabled then
		pcall(function()
			if humanoid.MaxHealth > 0 and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = humanoid.MaxHealth
			end
			if not flying then
				humanoid.PlatformStand = false
			end
		end)
	end

	applyWalkSpeed(character)

	if noclip then
		resetCharacterCollisions(character, false)
	end

	if flying then
		humanoid.PlatformStand = true

		local camera = workspace.CurrentCamera
		local direction = Vector3.zero

		if UIS:IsKeyDown(Enum.KeyCode.W) then
			direction += camera.CFrame.LookVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.S) then
			direction -= camera.CFrame.LookVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.A) then
			direction -= camera.CFrame.RightVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.D) then
			direction += camera.CFrame.RightVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.Space) then
			direction += Vector3.yAxis
		end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
			direction -= Vector3.yAxis
		end

		root.AssemblyLinearVelocity =
			direction.Magnitude > 0
			and direction.Unit * flySpeed
			or Vector3.zero
	elseif not godModeEnabled then
		humanoid.PlatformStand = false
	end
end)

if getgenv().SzenHawaii and getgenv().SzenHawaii.Cleanup then
	pcall(getgenv().SzenHawaii.Cleanup)
end

local S = {
	Config = {
		Enabled = true,
		SkillLock = true,
		Strict = false,
		TargetMode = "Both",
		Sort = "Nearest",
		MaxDistance = 275,
		Prediction = 0.12,
		FaceTime = 0.22,
		TeamCheck = true,
		SafeZone = true,
		Blacklist = {},
		Macro = false,
		MacroLoop = false,
		MacroSmart = true,
		FastMacro = true,
		FastDelay = 0.06,
		BurstM1 = true,
		BurstDelay = 0.04,
		MacroBind = "T",
		GuiBind = "RightShift",
		Steps = {
			{ enabled = true,  tool = "Melee", skill = "Z", delay = 0.30, hold = 0.03 },
			{ enabled = true,  tool = "Melee", skill = "X", delay = 0.30, hold = 0.03 },
			{ enabled = true,  tool = "Melee", skill = "C", delay = 0.30, hold = 0.03 },
			{ enabled = false, tool = "Sword", skill = "Z", delay = 0.30, hold = 0.03 },
			{ enabled = false, tool = "Sword", skill = "X", delay = 0.30, hold = 0.03 },
			{ enabled = false, tool = "Gun",   skill = "Z", delay = 0.30, hold = 0.03 },
			{ enabled = false, tool = "Fruit", skill = "Z", delay = 0.35, hold = 0.03 },
			{ enabled = false, tool = "Fruit", skill = "X", delay = 0.35, hold = 0.03 },
			{ enabled = true,  tool = "Melee", skill = "M1", delay = 0.16, hold = 0.03 },
		},
		Slots = { Melee = 1, Sword = 2, Gun = 3, Fruit = 4 },
		AntiStun = true,
		SmartAntiStun = true,
		AutoV3 = false,
		AutoV4 = false,
		RaceSmart = true,
		V4AutoOff = false,
		V3Delay = 1.5,
		V4Delay = 2.0,
		Theme = "Sakura",
		Font = "PatrickHand",
		Opacity = 0.08,
		UIScale = 1,
		Petals = true,
		MobileBar = true,
	},
	State = { MacroRunning = false, Target = nil, FaceUntil = 0, Page = "Main", Equipped = nil, NoTargetSince = 0 },
	Connections = {},
	FontObjects = {},
}
getgenv().SzenHawaii = S

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local THEMES = {
	Sakura        = { a = Color3.fromRGB(255, 183, 213), b = Color3.fromRGB(255, 240, 247), c = Color3.fromRGB(172, 120, 255), dark = Color3.fromRGB(28, 14, 30) },
	MidnightBloom = { a = Color3.fromRGB(255, 105, 180), b = Color3.fromRGB(92, 44, 120),  c = Color3.fromRGB(24, 18, 48),   dark = Color3.fromRGB(14, 10, 24) },
	PeachPetal    = { a = Color3.fromRGB(255, 196, 170), b = Color3.fromRGB(255, 233, 210), c = Color3.fromRGB(255, 138, 178), dark = Color3.fromRGB(42, 22, 26) },
	Ivory         = { a = Color3.fromRGB(255, 226, 236), b = Color3.fromRGB(255, 255, 255), c = Color3.fromRGB(236, 160, 195), dark = Color3.fromRGB(44, 32, 40) },
}
local FONT_NAMES = { "PatrickHand", "Kalam", "IndieFlower", "AmaticSC" }
local SKILL_KEYS = {
	[Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C",
	[Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F", [Enum.KeyCode.T] = "T",
	[Enum.KeyCode.Y] = "Y",
}
local SLOT_KEYS = {
	Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four,
	Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
}
local VK_KEY_MAP = { Z = 90, X = 88, C = 67, V = 86, F = 70, T = 84, Y = 89, M1 = 1 }

local function track(conn)
	if conn then table.insert(S.Connections, conn) end
	return conn
end

local function safeParent(gui)
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then gui.Parent = h return end
	end
	gui.Parent = PlayerGui
end

local function fontFace(name)
	if S.FontObjects[name] then return S.FontObjects[name] end
	local face
	pcall(function()
		if Enum.Font[name] and Font and Font.fromEnum then face = Font.fromEnum(Enum.Font[name]) end
	end)
	if not face then pcall(function() face = Font.new("rbxasset://fonts/families/" .. name .. ".json") end) end
	S.FontObjects[name] = face
	return face
end

local function rootPart()
	local c = LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function notify(title, text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = text, Duration = 3 })
	end)
end

local function readConfig()
	if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
	local ok, raw = pcall(function()
		if isfile("szenhawaii_config.json") then return readfile("szenhawaii_config.json") end
	end)
	if not ok or not raw then return end
	local ok2, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok2 or type(decoded) ~= "table" then return end
	for key, value in pairs(decoded) do
		if S.Config[key] ~= nil and type(value) == type(S.Config[key]) then
			if key == "Steps" then
				for index, step in ipairs(S.Config.Steps) do
					if type(value[index]) == "table" then
						for field, saved in pairs(value[index]) do
							if step[field] ~= nil and type(saved) == type(step[field]) then step[field] = saved end
						end
					end
				end
			else
				S.Config[key] = value
			end
		end
	end
end

local saveTimer = nil
local function saveConfig()
	if type(writefile) ~= "function" or saveTimer then return end
	saveTimer = task.delay(0.4, function()
		saveTimer = nil
		pcall(function() writefile("szenhawaii_config.json", HttpService:JSONEncode(S.Config)) end)
	end)
end

readConfig()

local function inSafeZone()
	if not S.Config.SafeZone then return false end
	local ok, result = pcall(function()
		local gui = LocalPlayer:FindFirstChild("PlayerGui")
		local main = gui and gui:FindFirstChild("Main")
		local zone = main and main:FindFirstChild("SafeZone")
		return zone and zone.Visible == true
	end)
	return ok and result == true
end

local function isBlacklisted(player)
	return S.Config.Blacklist[tostring(player.UserId)] == true or S.Config.Blacklist[player.Name] == true
end

local function isEnemy(player)
	if player == LocalPlayer or isBlacklisted(player) then return false end
	if not S.Config.TeamCheck then return true end
	local myTeam, theirTeam = LocalPlayer.Team, player.Team
	if not myTeam and not theirTeam then return true end
	if myTeam and theirTeam and (myTeam.Name == theirTeam.Name or myTeam.TeamColor == theirTeam.TeamColor) then return false end
	return true
end

local function gatherTargets()
	local list = {}
	local mode = S.Config.TargetMode
	if mode == "Players" or mode == "Both" then
		for _, player in ipairs(Players:GetPlayers()) do
			if isEnemy(player) then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					table.insert(list, { model = char, part = hrp, humanoid = hum, player = player })
				end
			end
		end
	end
	if mode == "NPCs" or mode == "Both" then
		for _, name in ipairs({ "Enemies", "NPCs", "Characters" }) do
			local folder = workspace:FindFirstChild(name)
			if folder then
				for _, model in ipairs(folder:GetChildren()) do
					local hrp = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
					local hum = model:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 then
						table.insert(list, { model = model, part = hrp, humanoid = hum, player = nil })
					end
				end
			end
		end
	end
	return list
end

local function acquireTarget()
	if not S.Config.Enabled or inSafeZone() then return nil end
	local myRoot = rootPart()
	if not myRoot then return nil end
	local best, bestScore = nil, math.huge
	for _, entry in ipairs(gatherTargets()) do
		local distance = (entry.part.Position - myRoot.Position).Magnitude
		if distance <= S.Config.MaxDistance then
			entry.distance = distance
			local score = S.Config.Sort == "Lowest Health" and (entry.humanoid.Health + distance * 0.05) or distance
			if score < bestScore then best, bestScore = entry, score end
		end
	end
	return best
end

local function predictedPosition(entry)
	local velocity = entry.part.AssemblyLinearVelocity or Vector3.zero
	local lead = math.clamp(S.Config.Prediction + (entry.distance or 0) / 4000, 0.05, 0.24)
	if velocity.Magnitude > 160 then velocity = velocity.Unit * 160 end
	return entry.part.Position + velocity * lead
end

local function faceTarget(entry)
	local myRoot = rootPart()
	if not myRoot or not entry or not entry.part.Parent then return end
	local aim = predictedPosition(entry)
	local delta = Vector3.new(aim.X - myRoot.Position.X, 0, aim.Z - myRoot.Position.Z)
	if delta.Magnitude < 0.1 then return end
	pcall(function()
		myRoot.CFrame = CFrame.lookAt(myRoot.Position, myRoot.Position + delta.Unit, Vector3.new(0, 1, 0))
	end)
end

local function currentTarget()
	local target = S.State.Target
	if target and target.part.Parent and target.humanoid.Health > 0 then return target end
	if os.clock() < (S.State.ScanAt or 0) then return nil end
	S.State.ScanAt = os.clock() + 0.12
	target = acquireTarget()
	if target then
		S.State.Target = target
		S.State.FaceUntil = os.clock() + 0.3
	end
	return target
end

local function lockTarget()
	local target = acquireTarget()
	if target then
		S.State.Target = target
		S.State.FaceUntil = os.clock() + S.Config.FaceTime
		S.State.NoTargetSince = 0
		faceTarget(target)
	elseif S.Config.Strict then
		notify("szenhawaii", "no target - cast blocked")
	end
	return target
end

local function pressKey(name, hold)
	if name == "M1" then return end
	local key = Enum.KeyCode[string.upper(name)]
	if not key then return end
	local sent = false
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, key, false, game)
		sent = true
	end)
	if not sent then
		pcall(function() if keypress and VK_KEY_MAP[name] then keypress(VK_KEY_MAP[name]) end end)
	end
	task.wait(hold or 0.03)
	pcall(function() VirtualInputManager:SendKeyEvent(false, key, false, game) end)
	if not sent then pcall(function() if keyrelease and VK_KEY_MAP[name] then keyrelease(VK_KEY_MAP[name]) end end) end
end

local function clickM1(hold)
	pcall(function()
		if VirtualInputManager.SendMouseButtonEvent then
			VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
		elseif mouseclick then
			mouseclick(1)
		end
	end)
	task.wait(hold or 0.03)
	pcall(function()
		if VirtualInputManager.SendMouseButtonEvent then
			VirtualInputManager.SendMouseButtonEvent(0, 0, 0, false, game, 0)
		elseif mouseclick then
			mouserelease(1)
		end
	end)
end

local attackRemotes
local function resolveAttackRemotes()
	if attackRemotes then return attackRemotes end
	local ok, net = pcall(function()
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		return modules and modules:FindFirstChild("Net")
	end)
	if ok and net then
		attackRemotes = {
			attack = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"),
			hit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"),
		}
	end
	return attackRemotes
end

local burstBudget = 0
local function burstM1(target)
	if os.clock() < burstBudget then return end
	burstBudget = os.clock() + math.max(0.08, S.Config.BurstDelay)
	target = target or currentTarget()
	local root = rootPart()
	local remotes = resolveAttackRemotes()
	local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
	local hits = {}
	if target then table.insert(hits, { target.model or target.part, target.part }) end
	for _, entry in ipairs(gatherTargets()) do
		if #hits >= 3 then break end
		if entry ~= target and root and (entry.part.Position - root.Position).Magnitude <= 120 then
			table.insert(hits, { entry.model or entry.part, entry.part })
		end
	end
	if remotes and remotes.attack and remotes.hit and #hits > 0 then
		local primary = target and target.part or hits[1][2]
		pcall(function() remotes.attack:FireServer(0) end)
		pcall(function() remotes.hit:FireServer(primary, hits) end)
	elseif tool and tool.LeftClickRemote then
		local dir = root and target and (target.part.Position - root.Position).Unit or Vector3.new(0, 0, 1)
		pcall(function() tool.LeftClickRemote:FireServer(dir, 1) end)
	else
		clickM1(0.02)
	end
end

local function equipWeapon(weapon)
	if weapon == "Melee" or weapon == "None" or S.State.Equipped == weapon then return end
	S.State.Equipped = weapon
	local index = S.Config.Slots[weapon]
	local key = index and SLOT_KEYS[index]
	if key then pressKey(key.Name, 0.02) end
end

local function skillReady()
	local char = LocalPlayer.Character
	if not char then return true end
	local busy = char:GetAttribute("Busy") or char:GetAttribute("isUsingSkill") or char:GetAttribute("UsingSkill")
	local cd = tonumber(char:GetAttribute("AllCooldown")) or 0
	return not busy and cd <= 0
end

local function waitReady(maxWait)
	local started = os.clock()
	while not skillReady() and os.clock() - started < (maxWait or 0.4) do
		task.wait(0.02)
	end
end

local lastCast = {}
local function castStep(step)
	if S.Config.Strict and not lockTarget() then return end
	equipWeapon(step.tool)
	if not S.Config.Strict then lockTarget() end
	if S.Config.FastMacro then waitReady(0.35) end
	if step.skill == "M1" then
		if S.Config.BurstM1 then burstM1() else clickM1(step.hold) end
		task.wait(S.Config.BurstDelay)
	else
		pressKey(step.skill, step.hold)
	end
	lastCast[step.skill] = os.clock()
end

local function stepDelay(step)
	if not S.Config.FastMacro then return step.delay end
	return math.min(step.delay, S.Config.FastDelay)
end

local function runMacro()
	while S.State.MacroRunning do
		local any = false
		for _, step in ipairs(S.Config.Steps) do
			if not S.State.MacroRunning then break end
			if step.enabled then
				any = true
				if S.Config.MacroSmart then
					local waitLeft = (lastCast[step.skill] or 0) + stepDelay(step) - os.clock()
					if waitLeft > 0 then task.wait(waitLeft) end
				end
				castStep(step)
				if not S.Config.MacroSmart then task.wait(stepDelay(step)) end
			end
		end
		if not S.Config.MacroLoop or not any then
			S.State.MacroRunning = false
			break
		end
	end
end

local function toggleMacro(force)
	local state = force == nil and not S.State.MacroRunning or force
	S.State.MacroRunning = state
	S.Config.Macro = state
	if S.MacroBtn then S.MacroBtn.Text = state and "macro  [running]" or "macro  [idle]" end
	if state then task.spawn(runMacro) end
end

local toggleNames = {
	SkillLock = true, Strict = true, TeamCheck = true, SafeZone = true,
	FastMacro = true, MacroLoop = true, MacroSmart = true, BurstM1 = true,
	AntiStun = true, SmartAntiStun = true, AutoV3 = true, AutoV4 = true,
	RaceSmart = true, V4AutoOff = true, Petals = true, MobileBar = true,
}
S.Toggle = function(name, force)
	if name == "Macro" then toggleMacro(force) return S.State.MacroRunning end
	if name == "GUI" then S.ToggleGUI() return S.Main.Visible end
	if toggleNames[name] then
		S.Config[name] = force == nil and not S.Config[name] or force
		if name == "Petals" and S.PetalGui then S.PetalGui.Enabled = S.Config.Petals end
		if name == "MobileBar" and S.Mini then S.Mini.Enabled = S.Config.MobileBar end
		saveConfig()
		return S.Config[name]
	end
	return nil
end
S.Set = function(name, value)
	if name == "Macro" then toggleMacro(value) return end
	if toggleNames[name] or S.Config[name] ~= nil then S.Config[name] = value saveConfig() end
end

local function getRemotes()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	return remotes, remotes and remotes:FindFirstChild("CommE"), remotes and remotes:FindFirstChild("CommF_")
end

local function stunState()
	local char = LocalPlayer.Character
	if not char then return false, false, false, nil end
	local energy = char:FindFirstChild("RaceEnergy")
	local transformed = char:FindFirstChild("RaceTransformed")
	local stun = char:FindFirstChild("Stun")
	local busy = char:FindFirstChild("Busy")
	return (energy and (tonumber(energy.Value) or 0) or 0) >= 1,
		not transformed or transformed.Value ~= true,
		not (stun and ((tonumber(stun.Value) or 0) > 0 or stun.Value == true)) and not (busy and busy.Value == true),
		energy
end

local lastV3, lastV4 = 0, 0
local function activateV3()
	local _, _, clear = stunState()
	if not clear or inSafeZone() then return end
	if S.Config.RaceSmart and not currentTarget() then return end
	if os.clock() - lastV3 < S.Config.V3Delay then return end
	lastV3 = os.clock()
	local _, commE, commF = getRemotes()
	pcall(function()
		if commE then commE:FireServer("ActivateAbility")
		elseif commF then commF:InvokeServer("ActivateAbility") end
	end)
end

local function triggerV4(on)
	local _, commE = getRemotes()
	pcall(function() if commE then commE:FireServer("ActivateAwakening", on) end end)
	pcall(function() pressKey("Y", 0.03) end)
	local char = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	local awk = (backpack and backpack:FindFirstChild("Awakening")) or (char and char:FindFirstChild("Awakening"))
	if awk then
		pcall(function()
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and awk.Parent == backpack then hum:EquipTool(awk) end
			awk:Activate()
			local rf = awk:FindFirstChild("RemoteFunction")
			local re = awk:FindFirstChild("RemoteEvent")
			if rf and rf:IsA("RemoteFunction") then rf:InvokeServer(on) end
			if re and re:IsA("RemoteEvent") then re:FireServer(on) end
		end)
	end
end

local function activateV4()
	local ready, notTransformed, clear = stunState()
	if not ready or not clear or inSafeZone() then return end
	local target = currentTarget()
	if S.Config.RaceSmart and not target then return end
	if not S.Config.RaceSmart and not notTransformed then return end
	if os.clock() - lastV4 < S.Config.V4Delay then return end
	lastV4 = os.clock()
	triggerV4(true)
end

local stunBindings = {}
local function bindAntiStun(char)
	for _, conn in ipairs(stunBindings) do if conn.Disconnect then pcall(function() conn:Disconnect() end) end end
	table.clear(stunBindings)
	local function hostileEnough()
		if not S.Config.SmartAntiStun then return true end
		local recent = tonumber(char:GetAttribute("LastDamageTakenAt")) or 0
		return (os.time() - recent) < 1 or (os.clock() - recent) < 0.6 or currentTarget() ~= nil
	end
	local function clearStun(object)
		if not S.Config.AntiStun or not hostileEnough() then return end
		pcall(function() if (tonumber(object.Value) or 0) > 0 then object.Value = 0 end end)
	end
	local stun = char:FindFirstChild("Stun")
	if stun and stun:IsA("NumberValue") then
		table.insert(stunBindings, stun.Changed:Connect(function() clearStun(stun) end))
	end
	table.insert(stunBindings, char.ChildAdded:Connect(function(child)
		if child.Name == "Stun" and child:IsA("NumberValue") then
			table.insert(stunBindings, child.Changed:Connect(function() clearStun(child) end))
		end
	end))
end

local lastAntistun = 0
local function antiStunStep()
	if not S.Config.AntiStun or os.clock() - lastAntistun < 0.05 then return end
	lastAntistun = os.clock()
	local char = LocalPlayer.Character
	if not char then return end
	local stun = char:FindFirstChild("Stun")
	if not (stun and (tonumber(stun.Value) or 0) > 0) then return end
	if S.Config.SmartAntiStun then
		local recent = tonumber(char:GetAttribute("LastDamageTakenAt")) or 0
		local hostile = (os.time() - recent) < 1 or (os.clock() - recent) < 0.6 or currentTarget() ~= nil
		if not hostile then return end
	end
	pcall(function()
		if stun:IsA("NumberValue") then stun.Value = 0 end
		char:SetAttribute("Stun", 0)
		char:SetAttribute("Stunned", false)
		char:SetAttribute("Busy", false)
		for _, child in ipairs(char:GetDescendants()) do
			if child:IsA("BodyVelocity") or child:IsA("BodyPosition") or child:IsA("BodyGyro") then
				if child.Name ~= "RootVelocity" and child.Name ~= "Keep" then pcall(function() child:Destroy() end) end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
	end)
end

track(RunService.Heartbeat:Connect(function()
	if S.Config.SkillLock then
		if os.clock() > S.State.FaceUntil then S.State.Target = nil end
		local target = S.State.Target
		if target and target.part.Parent and target.humanoid.Health > 0 then faceTarget(target) end
	end
	antiStunStep()
	if S.Config.AutoV3 then activateV3() end
	if S.Config.AutoV4 then activateV4() end
	if S.Config.AutoV4 and S.Config.V4AutoOff and S.Config.RaceSmart then
		local _, _, _, energy = stunState()
		if not currentTarget() then
			if S.State.NoTargetSince == 0 then S.State.NoTargetSince = os.clock() end
			if os.clock() - S.State.NoTargetSince > 10 and energy and (tonumber(energy.Value) or 0) < 1 then
				S.State.NoTargetSince = 0
				triggerV4(false)
			end
		else
			S.State.NoTargetSince = 0
		end
	end
	if S.StatusLabel and S.StatusLabel.Parent then
		local target = S.State.Target
		local label = target and (target.player and target.player.Name or target.model.Name) or "no target"
		local state = target and ("locking  " .. label .. "  /  " .. math.floor(target.distance) .. "m") or ("scanning  /  " .. S.Config.TargetMode)
		local char = LocalPlayer.Character
		local energy = char and char:FindFirstChild("RaceEnergy")
		S.StatusLabel.Text = state .. (energy and ("  |  energy " .. math.floor(tonumber(energy.Value) or 0)) or "")
	end
end))

track(LocalPlayer.CharacterAdded:Connect(function(char)
	task.wait(0.4)
	bindAntiStun(char)
	S.State.Target = nil
	S.State.Equipped = nil
end))
if LocalPlayer.Character then bindAntiStun(LocalPlayer.Character) end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if input.KeyCode == Enum.KeyCode[S.Config.GuiBind] then S.ToggleGUI() return end
	if input.KeyCode == Enum.KeyCode[S.Config.MacroBind] then toggleMacro() return end
	local skill = SKILL_KEYS[input.KeyCode]
	if skill and S.Config.Enabled and S.Config.SkillLock then lockTarget() end
end))

local function cleanup()
	for _, conn in ipairs(S.Connections) do if conn and conn.Disconnect then pcall(function() conn:Disconnect() end) end end
	for _, conn in ipairs(stunBindings) do if conn.Disconnect then pcall(function() conn:Disconnect() end) end end
	table.clear(S.Connections)
	table.clear(stunBindings)
	S.State.MacroRunning = false
	if S.PetalGui then pcall(function() S.PetalGui:Destroy() end) end
	if S.Screen then pcall(function() S.Screen:Destroy() end) end
	if S.Mini then pcall(function() S.Mini:Destroy() end) end
	if getgenv().SzenHawaii == S then getgenv().SzenHawaii = nil end
end
S.Cleanup = cleanup

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props or {}) do pcall(function() obj[key] = value end) end
	if parent then obj.Parent = parent end
	return obj
end

local textObjects = {}
local function text(class, props, parent)
	local obj = make(class, props, parent)
	table.insert(textObjects, obj)
	local face = fontFace(S.Config.Font)
	pcall(function() if face then obj.FontFace = face end end)
	return obj
end

local function applyFont(name)
	S.Config.Font = name
	local face = fontFace(name)
	for _, obj in ipairs(textObjects) do
		if obj.Parent then pcall(function() if face then obj.FontFace = face else obj.Font = Enum.Font.PatrickHand end end) end
	end
	saveConfig()
end

local function applyTheme(name)
	S.Config.Theme = name
	local th = THEMES[name] or THEMES.Sakura
	if S.Gradient then
		S.Gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, th.dark),
			ColorSequenceKeypoint.new(0.55, th.a),
			ColorSequenceKeypoint.new(1, th.c),
		})
	end
	if S.Stroke then S.Stroke.Color = th.a end
	if S.Logo then S.Logo.TextColor3 = th.b end
	for _, label in ipairs(S.AccentLabels or {}) do label.TextColor3 = th.a end
	for _, obj in ipairs(textObjects) do
		if obj.Parent and obj:GetAttribute("SzenAccent") then pcall(function() obj.TextColor3 = th.a end) end
	end
	for _, obj in ipairs(S.AccentObjects or {}) do
		if obj.Parent then pcall(function() obj.BackgroundColor3 = th.a end) end
	end
	for _, obj in ipairs(S.MiniAccents or {}) do pcall(function() obj.Color = th.a end) end
	saveConfig()
end

local function setOpacity(value)
	S.Config.Opacity = math.clamp(value, 0, 0.92)
	if S.Main then S.Main.GroupTransparency = S.Config.Opacity end
	if S.OpacityLabel then S.OpacityLabel.Text = "opacity  " .. math.floor(S.Config.Opacity * 100) .. "%" end
	saveConfig()
end

local function applyUIScale(value)
	S.Config.UIScale = math.clamp(value, 0.7, 1.3)
	if S.UIScale then
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		local fit = math.min((vp.X * 0.95) / 660, (vp.Y * 0.92) / 470, 1)
		S.UIScale.Scale = math.clamp(fit * S.Config.UIScale, 0.42, 1.3)
	end
	if S.ScaleLabel then S.ScaleLabel.Text = "ui scale  " .. math.floor(S.Config.UIScale * 100) .. "%" end
	saveConfig()
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local function makeToggle(parent, labelText, y, getter, setter, wide)
	local th = THEMES[S.Config.Theme] or THEMES.Sakura
	local btn = text("TextButton", {
		Name = labelText, Position = UDim2.new(0, 0, 0, y),
		Size = wide and UDim2.new(1, 0, 0, 34) or UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(30, 20, 34), BorderSizePixel = 0,
		Text = labelText .. "   " .. (getter() and "on" or "off"), TextColor3 = Color3.fromRGB(255, 235, 245),
		TextSize = wide and 15 or 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
	local stk = make("UIStroke", { Color = th.a, Thickness = 1, Transparency = 0.45 }, btn)
	stk.Transparency = getter() and 0.05 or 0.45
	btn.MouseButton1Click:Connect(function()
		setter(not getter())
		btn.Text = labelText .. "   " .. (getter() and "on" or "off")
		stk.Transparency = getter() and 0.05 or 0.45
	end)
	return btn
end

local function makeChoice(parent, labelText, y, options, getter, setter)
	local th = THEMES[S.Config.Theme] or THEMES.Sakura
	local row = make("Frame", {
		Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
	}, parent)
	local cap = text("TextLabel", {
		Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 130, 1, 0),
		BackgroundTransparency = 1, Text = labelText, TextColor3 = th.a, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	cap:SetAttribute("SzenAccent", true)
	local cycle = text("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 162, 1, 0),
		BackgroundColor3 = Color3.fromRGB(34, 22, 38), BorderSizePixel = 0,
		Text = getter(), TextColor3 = Color3.fromRGB(255, 240, 248), TextSize = 13,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, cycle)
	cycle.MouseButton1Click:Connect(function()
		local index = table.find(options, getter()) or 1
		setter(options[(index % #options) + 1])
		cycle.Text = getter()
	end)
	return row
end

local function makeSlider(parent, labelText, y, min, max, getter, setter)
	local th = THEMES[S.Config.Theme] or THEMES.Sakura
	local row = make("Frame", {
		Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1,
	}, parent)
	local cap = text("TextLabel", {
		Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
		Text = labelText .. "   " .. tostring(getter()), TextColor3 = th.a, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	cap:SetAttribute("SzenAccent", true)
	local bar = make("Frame", {
		Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(1, -8, 0, 10),
		BackgroundColor3 = Color3.fromRGB(52, 30, 52), BorderSizePixel = 0,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = make("Frame", {
		Size = UDim2.new(math.clamp((getter() - min) / (max - min), 0, 1), 0, 1, 0),
		BackgroundColor3 = th.a, BorderSizePixel = 0,
	}, bar)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	S.AccentObjects = S.AccentObjects or {}
	table.insert(S.AccentObjects, fill)
	local activeInput = nil
	local function update(input)
		local ratio = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local value = min + ratio * (max - min)
		setter(value)
		fill.Size = UDim2.fromScale(ratio, 1)
		cap.Text = labelText .. "   " .. tostring(value)
	end
	bar.InputBegan:Connect(function(input)
		if isPress(input) then activeInput = input update(input) end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and isMove(input) and bar.Parent then update(input) end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then activeInput = nil end
	end))
	return row
end

local function quickButton(parent, labelText, x, getter, setter)
	local btn = text("TextButton", {
		Position = UDim2.new(0, x, 0, 0), Size = UDim2.new(0, 72, 0, 34),
		BackgroundColor3 = getter() and Color3.fromRGB(255, 145, 190) or Color3.fromRGB(48, 30, 52),
		BorderSizePixel = 0, Text = labelText, TextColor3 = getter() and Color3.fromRGB(40, 16, 34) or Color3.fromRGB(255, 235, 245),
		TextSize = 11,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
	btn.MouseButton1Click:Connect(function()
		setter(not getter())
		btn.BackgroundColor3 = getter() and Color3.fromRGB(255, 145, 190) or Color3.fromRGB(48, 30, 52)
		btn.TextColor3 = getter() and Color3.fromRGB(40, 16, 34) or Color3.fromRGB(255, 235, 245)
	end)
	return btn
end

S.AccentLabels = {}
S.AccentObjects = {}
S.Screen = make("ScreenGui", { Name = "SzenHawaii_GUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
safeParent(S.Screen)

S.Main = make("CanvasGroup", {
	Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 630, 0, 404), BackgroundColor3 = Color3.fromRGB(18, 10, 22), BorderSizePixel = 0,
	GroupTransparency = S.Config.Opacity,
}, S.Screen)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, S.Main)
S.Stroke = make("UIStroke", { Color = THEMES[S.Config.Theme].a, Thickness = 1.2, Transparency = 0.25 }, S.Main)
S.UIScale = make("UIScale", { Scale = 1 }, S.Main)

local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, S.Main)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, bg)
S.Gradient = make("UIGradient", { Rotation = 24 }, bg)
local shade = make("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 10, 22),
	BackgroundTransparency = 0.42, BorderSizePixel = 0,
}, S.Main)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, shade)

local side = make("Frame", {
	Size = UDim2.new(0, 148, 1, 0), BackgroundColor3 = Color3.fromRGB(22, 12, 26),
	BackgroundTransparency = 0.25, BorderSizePixel = 0,
}, S.Main)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, side)
S.Logo = text("TextLabel", {
	Position = UDim2.new(0, 14, 0, 18), Size = UDim2.new(1, -28, 0, 28), BackgroundTransparency = 1,
	Text = "szenhawaii", TextSize = 21, TextColor3 = Color3.fromRGB(255, 240, 247), TextXAlignment = Enum.TextXAlignment.Left,
}, side)
text("TextLabel", {
	Position = UDim2.new(0, 14, 0, 48), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1,
	Text = "sakura  /  mobile skilllock", TextSize = 10, TextColor3 = THEMES[S.Config.Theme].a,
	TextXAlignment = Enum.TextXAlignment.Left,
}, side)

local pages, navButtons = {}, {}
local function nav(name, y)
	local btn = text("TextButton", {
		Position = UDim2.new(0, 10, 0, y), Size = UDim2.new(1, -20, 0, 38),
		BackgroundColor3 = Color3.fromRGB(40, 24, 44), BackgroundTransparency = 0.3, BorderSizePixel = 0,
		Text = name, TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 14,
	}, side)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
	btn.MouseButton1Click:Connect(function() S.ShowPage(name) end)
	navButtons[name] = btn
end
nav("Main", 82)
nav("Macros", 128)
nav("Theme", 174)
local hideBtn = text("TextButton", {
	Position = UDim2.new(0, 10, 1, -50), Size = UDim2.new(1, -20, 0, 36),
	BackgroundColor3 = Color3.fromRGB(255, 145, 190), BorderSizePixel = 0,
	Text = "hide", TextColor3 = Color3.fromRGB(40, 16, 34), TextSize = 13,
}, side)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, hideBtn)
hideBtn.MouseButton1Click:Connect(function() S.ToggleGUI() end)

local content = make("Frame", {
	Position = UDim2.new(0, 160, 0, 12), Size = UDim2.new(1, -174, 1, -24), BackgroundTransparency = 1,
}, S.Main)
local function page(name)
	local frame = make("ScrollingFrame", {
		Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 700),
	}, content)
	pages[name] = frame
	return frame
end
S.ShowPage = function(name)
	S.State.Page = name
	for key, frame in pairs(pages) do frame.Visible = key == name end
	for key, btn in pairs(navButtons) do btn.BackgroundTransparency = key == name and 0 or 0.3 end
end
local mainPage = page("Main")
local macroPage = page("Macros")
local themePage = page("Theme")
macroPage.Visible, themePage.Visible = false, false

local quick = make("Frame", { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, mainPage)
quickButton(quick, "lock", 0, function() return S.Config.SkillLock end, function(v) S.Config.SkillLock = v saveConfig() end)
quickButton(quick, "macro", 78, function() return S.State.MacroRunning end, function(v) toggleMacro(v) end)
quickButton(quick, "anti", 156, function() return S.Config.AntiStun end, function(v) S.Config.AntiStun = v saveConfig() end)
quickButton(quick, "v3", 234, function() return S.Config.AutoV3 end, function(v) S.Config.AutoV3 = v saveConfig() end)
quickButton(quick, "v4", 312, function() return S.Config.AutoV4 end, function(v) S.Config.AutoV4 = v saveConfig() end)

makeToggle(mainPage, "strict (no target = no cast)", 48, function() return S.Config.Strict end, function(v) S.Config.Strict = v saveConfig() end)
makeToggle(mainPage, "team check", 84, function() return S.Config.TeamCheck end, function(v) S.Config.TeamCheck = v saveConfig() end)
makeToggle(mainPage, "safe zone check", 120, function() return S.Config.SafeZone end, function(v) S.Config.SafeZone = v saveConfig() end)
makeChoice(mainPage, "targets", 162, { "Players", "NPCs", "Both" }, function() return S.Config.TargetMode end, function(v) S.Config.TargetMode = v saveConfig() end)
makeChoice(mainPage, "priority", 200, { "Nearest", "Lowest Health" }, function() return S.Config.Sort end, function(v) S.Config.Sort = v saveConfig() end)
makeSlider(mainPage, "range", 240, 60, 600, function() return S.Config.MaxDistance end, function(v) S.Config.MaxDistance = math.floor(v) end)
makeSlider(mainPage, "prediction", 294, 0, 0.3, function() return S.Config.Prediction end, function(v) S.Config.Prediction = math.floor(v * 100) / 100 end)
S.StatusLabel = text("TextLabel", {
	Position = UDim2.new(0, 0, 0, 350), Size = UDim2.new(1, 0, 0, 28),
	BackgroundColor3 = Color3.fromRGB(38, 22, 42), BackgroundTransparency = 0.3,
	Text = "scanning  /  " .. S.Config.TargetMode, TextColor3 = Color3.fromRGB(255, 220, 235), TextSize = 12,
}, mainPage)
make("UICorner", { CornerRadius = UDim.new(0, 7) }, S.StatusLabel)
text("TextLabel", {
	Position = UDim2.new(0, 0, 0, 386), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1,
	Text = "Z / X / C / V / F face the locked target. camera is never touched. tap the mini button on mobile.",
	TextColor3 = Color3.fromRGB(255, 205, 225), TextSize = 11, TextWrapped = true,
}, mainPage)

makeToggle(macroPage, "macro  [idle]", 0, function() return S.State.MacroRunning end, function(v) toggleMacro(v) end)
makeToggle(macroPage, "loop", 36, function() return S.Config.MacroLoop end, function(v) S.Config.MacroLoop = v saveConfig() end)
makeToggle(macroPage, "smart delay", 72, function() return S.Config.MacroSmart end, function(v) S.Config.MacroSmart = v saveConfig() end)
makeToggle(macroPage, "super fast", 108, function() return S.Config.FastMacro end, function(v) S.Config.FastMacro = v saveConfig() end)
makeToggle(macroPage, "m1 burst", 144, function() return S.Config.BurstM1 end, function(v) S.Config.BurstM1 = v saveConfig() end)
makeSlider(macroPage, "fast delay", 186, 0.03, 0.3, function() return S.Config.FastDelay end, function(v) S.Config.FastDelay = math.floor(v * 1000) / 1000 end)
makeSlider(macroPage, "burst delay", 240, 0.02, 0.2, function() return S.Config.BurstDelay end, function(v) S.Config.BurstDelay = math.floor(v * 1000) / 1000 end)
local bindBox = text("TextBox", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 90, 0, 30),
	BackgroundColor3 = Color3.fromRGB(38, 22, 42), BorderSizePixel = 0,
	Text = S.Config.MacroBind, TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 13,
}, macroPage)
make("UICorner", { CornerRadius = UDim.new(0, 7) }, bindBox)
bindBox.FocusLost:Connect(function()
	local name = bindBox.Text:gsub("%s", "")
	if name ~= "" and Enum.KeyCode[name] then S.Config.MacroBind = name saveConfig() else bindBox.Text = S.Config.MacroBind end
end)

local stepRows = {}
local function rebuildSteps()
	for _, row in ipairs(stepRows) do row:Destroy() end
	table.clear(stepRows)
	for index, step in ipairs(S.Config.Steps) do
		local y = 300 + (index - 1) * 44
		local row = make("Frame", {
			Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = Color3.fromRGB(36, 22, 40), BackgroundTransparency = 0.25, BorderSizePixel = 0,
		}, macroPage)
		make("UICorner", { CornerRadius = UDim.new(0, 7) }, row)
		table.insert(stepRows, row)
		local on = text("TextButton", {
			Position = UDim2.new(0, 6, 0, 5), Size = UDim2.new(0, 34, 0, 28),
			BackgroundColor3 = step.enabled and Color3.fromRGB(255, 145, 190) or Color3.fromRGB(58, 38, 60), BorderSizePixel = 0,
			Text = step.enabled and "on" or "off", TextColor3 = Color3.fromRGB(40, 16, 34), TextSize = 11,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, on)
		on.MouseButton1Click:Connect(function()
			step.enabled = not step.enabled
			on.Text = step.enabled and "on" or "off"
			on.BackgroundColor3 = step.enabled and Color3.fromRGB(255, 145, 190) or Color3.fromRGB(58, 38, 60)
			saveConfig()
		end)
		local tools = { "Melee", "Sword", "Gun", "Fruit" }
		local toolBtn = text("TextButton", {
			Position = UDim2.new(0, 46, 0, 5), Size = UDim2.new(0, 80, 0, 28),
			BackgroundColor3 = Color3.fromRGB(48, 30, 52), BorderSizePixel = 0,
			Text = step.tool, TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 11,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, toolBtn)
		toolBtn.MouseButton1Click:Connect(function()
			local i = table.find(tools, step.tool) or 1
			step.tool = tools[(i % #tools) + 1]
			toolBtn.Text = step.tool
			saveConfig()
		end)
		local skills = { "Z", "X", "C", "V", "F", "M1" }
		local skillBtn = text("TextButton", {
			Position = UDim2.new(0, 132, 0, 5), Size = UDim2.new(0, 52, 0, 28),
			BackgroundColor3 = Color3.fromRGB(48, 30, 52), BorderSizePixel = 0,
			Text = step.skill, TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 11,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, skillBtn)
		skillBtn.MouseButton1Click:Connect(function()
			local i = table.find(skills, step.skill) or 1
			step.skill = skills[(i % #skills) + 1]
			skillBtn.Text = step.skill
			saveConfig()
		end)
		local delayBox = text("TextBox", {
			Position = UDim2.new(0, 190, 0, 5), Size = UDim2.new(0, 48, 0, 28),
			BackgroundColor3 = Color3.fromRGB(48, 30, 52), BorderSizePixel = 0,
			Text = tostring(step.delay), TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 11,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, delayBox)
		delayBox.FocusLost:Connect(function()
			local value = tonumber(delayBox.Text)
			if value then step.delay = math.clamp(value, 0.03, 2) end
			delayBox.Text = tostring(step.delay)
			saveConfig()
		end)
		text("TextLabel", {
			Position = UDim2.new(0, 244, 0, 5), Size = UDim2.new(1, -250, 0, 28), BackgroundTransparency = 1,
			Text = index .. "  /  slot " .. tostring(S.Config.Slots[step.tool] or 1),
			TextColor3 = Color3.fromRGB(255, 200, 225), TextSize = 10,
		}, row)
	end
	macroPage.CanvasSize = UDim2.new(0, 0, 0, 310 + #S.Config.Steps * 46)
end
rebuildSteps()

makeChoice(themePage, "gradient", 0, { "Sakura", "MidnightBloom", "PeachPetal", "Ivory" }, function() return S.Config.Theme end, function(v) applyTheme(v) end)
makeChoice(themePage, "handdraw font", 42, FONT_NAMES, function() return S.Config.Font end, function(v) applyFont(v) end)
makeToggle(themePage, "falling petals", 84, function() return S.Config.Petals end, function(v) S.Config.Petals = v if S.PetalGui then S.PetalGui.Enabled = v end saveConfig() end)
makeToggle(themePage, "floating toggles", 120, function() return S.Config.MobileBar end, function(v) S.Toggle("MobileBar", v) end)
makeSlider(themePage, "window opacity", 162, 0, 0.92, function() return S.Config.Opacity end, function(v) setOpacity(v) end)
makeSlider(themePage, "ui scale", 216, 0.7, 1.3, function() return S.Config.UIScale end, function(v) applyUIScale(v) end)
S.OpacityLabel = text("TextLabel", {
	Position = UDim2.new(0, 0, 0, 274), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
	Text = "opacity  " .. math.floor(S.Config.Opacity * 100) .. "%", TextColor3 = Color3.fromRGB(255, 205, 225), TextSize = 12,
}, themePage)
S.ScaleLabel = text("TextLabel", {
	Position = UDim2.new(0, 0, 0, 298), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
	Text = "ui scale  " .. math.floor(S.Config.UIScale * 100) .. "%", TextColor3 = Color3.fromRGB(255, 205, 225), TextSize = 12,
}, themePage)
text("TextLabel", {
	Position = UDim2.new(0, 0, 0, 330), Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1,
	Text = "race: V3 fires ActivateAbility, V4 fires ActivateAwakening + Y + Awakening tool. smart mode needs a live target and full race energy.",
	TextColor3 = Color3.fromRGB(255, 205, 225), TextSize = 11, TextWrapped = true,
}, themePage)

makeToggle(themePage, "anti stun", 396, function() return S.Config.AntiStun end, function(v) S.Config.AntiStun = v saveConfig() end)
makeToggle(themePage, "smart anti stun", 432, function() return S.Config.SmartAntiStun end, function(v) S.Config.SmartAntiStun = v saveConfig() end)
makeToggle(themePage, "auto v3", 468, function() return S.Config.AutoV3 end, function(v) S.Config.AutoV3 = v saveConfig() end)
makeToggle(themePage, "auto v4", 504, function() return S.Config.AutoV4 end, function(v) S.Config.AutoV4 = v saveConfig() end)
makeToggle(themePage, "race smart", 540, function() return S.Config.RaceSmart end, function(v) S.Config.RaceSmart = v saveConfig() end)
makeToggle(themePage, "v4 auto off", 576, function() return S.Config.V4AutoOff end, function(v) S.Config.V4AutoOff = v saveConfig() end)
local guiBindBox = text("TextBox", {
	Position = UDim2.new(0, 0, 0, 620), Size = UDim2.new(0, 160, 0, 28),
	BackgroundColor3 = Color3.fromRGB(38, 22, 42), BorderSizePixel = 0,
	Text = S.Config.GuiBind, TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 13,
}, themePage)
make("UICorner", { CornerRadius = UDim.new(0, 7) }, guiBindBox)
guiBindBox.FocusLost:Connect(function()
	local name = guiBindBox.Text:gsub("%s", "")
	if name ~= "" and Enum.KeyCode[name] then S.Config.GuiBind = name saveConfig() else guiBindBox.Text = S.Config.GuiBind end
end)
text("TextLabel", {
	Position = UDim2.new(0, 168, 0, 620), Size = UDim2.new(1, -174, 0, 28), BackgroundTransparency = 1,
	Text = "gui bind", TextColor3 = THEMES[S.Config.Theme].a, TextSize = 11,
}, themePage)
themePage.CanvasSize = UDim2.new(0, 0, 0, 690)

S.Mini = make("ScreenGui", { Name = "SzenHawaii_Mini", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = S.Config.MobileBar })
safeParent(S.Mini)
local miniBtn = text("TextButton", {
	Name = "Toggle", AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 52, 0, math.max(110, workspace.CurrentCamera.ViewportSize.Y * 0.45)),
	Size = UDim2.new(0, 64, 0, 64), BackgroundColor3 = Color3.fromRGB(48, 30, 52), BorderSizePixel = 0,
	Text = "hide", TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 14,
}, S.Mini)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, miniBtn)
local miniStroke = make("UIStroke", { Color = Color3.fromRGB(255, 145, 190), Thickness = 2 }, miniBtn)
local miniMacro = text("TextButton", {
	Name = "Macro", AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 52, 0, math.max(110, workspace.CurrentCamera.ViewportSize.Y * 0.45) + 76),
	Size = UDim2.new(0, 52, 0, 52), BackgroundColor3 = Color3.fromRGB(48, 30, 52), BorderSizePixel = 0,
	Text = "M", TextColor3 = Color3.fromRGB(255, 235, 245), TextSize = 16,
}, S.Mini)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, miniMacro)
local miniMacroStroke = make("UIStroke", { Color = THEMES[S.Config.Theme].a, Thickness = 2 }, miniMacro)
S.MiniAccents = { miniStroke, miniMacroStroke }

local miniDragging, miniStart, miniOrigin, miniMoved = false, nil, nil, false
miniBtn.InputBegan:Connect(function(input)
	if isPress(input) then miniDragging, miniStart, miniOrigin, miniMoved = true, input.Position, miniBtn.Position, false end
end)
miniBtn.InputEnded:Connect(function(input)
	if isPress(input) then miniDragging = false end
end)
track(UserInputService.InputChanged:Connect(function(input)
	if miniDragging and input == miniStart and isMove(input) then
		local delta = input.Position - miniStart
		if delta.Magnitude > 6 then miniMoved = true end
		local vp = workspace.CurrentCamera.ViewportSize
		miniBtn.Position = UDim2.new(0, math.clamp(miniOrigin.X.Offset + delta.X, 32, vp.X - 32), 0, math.clamp(miniOrigin.Y.Offset + delta.Y, 32, vp.Y - 100))
		miniMacro.Position = UDim2.new(0, miniBtn.Position.X.Offset, 0, miniBtn.Position.Y.Offset + 76)
	end
end))
miniBtn.MouseButton1Click:Connect(function()
	if miniMoved then miniMoved = false return end
	S.ToggleGUI()
end)
miniMacro.MouseButton1Click:Connect(function() toggleMacro() end)
track(RunService.Heartbeat:Connect(function()
	if not miniMacro.Parent then return end
	local on = S.State.MacroRunning
	if miniMacro:GetAttribute("On") == on then return end
	miniMacro:SetAttribute("On", on)
	miniMacro.BackgroundColor3 = on and Color3.fromRGB(255, 145, 190) or Color3.fromRGB(48, 30, 52)
	miniMacro.TextColor3 = on and Color3.fromRGB(40, 16, 34) or Color3.fromRGB(255, 235, 245)
	miniMacroStroke.Color = on and Color3.fromRGB(255, 240, 247) or THEMES[S.Config.Theme].a
end))

S.ToggleGUI = function()
	S.Main.Visible = not S.Main.Visible
	local open = S.Main.Visible
	miniBtn.Text = open and "hide" or "open"
	miniBtn.BackgroundColor3 = open and Color3.fromRGB(48, 30, 52) or Color3.fromRGB(255, 145, 190)
	miniBtn.TextColor3 = open and Color3.fromRGB(255, 235, 245) or Color3.fromRGB(46, 18, 38)
	miniStroke.Color = open and THEMES[S.Config.Theme].a or Color3.fromRGB(255, 240, 247)
	miniMacro.Visible = true
end
S.Main.Visible = true

local dragging, dragStart, startPos = false, nil, nil
S.Main.InputBegan:Connect(function(input)
	if isPress(input) and S.Main.Visible then dragging, dragStart, startPos = true, input.Position, S.Main.Position end
end)
S.Main.InputEnded:Connect(function(input)
	if isPress(input) then dragging = false end
end)
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and input == dragStart and isMove(input) then
		local scale = S.UIScale.Scale > 0.1 and S.UIScale.Scale or 1
		local delta = (input.Position - dragStart) / scale
		S.Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))

track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() applyUIScale(S.Config.UIScale) end))

if S.Config.Petals then
	S.PetalGui = make("ScreenGui", { Name = "SzenHawaii_Petals", ResetOnSpawn = false, IgnoreGuiInset = true })
	safeParent(S.PetalGui)
	for _ = 1, 14 do
		local petal = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(math.random(0, 100) / 100, 0, -0.1, 0),
			Size = UDim2.fromOffset(math.random(6, 13), math.random(6, 13)),
			BackgroundColor3 = THEMES[S.Config.Theme].a, BackgroundTransparency = 0.45, BorderSizePixel = 0,
		}, S.PetalGui)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, petal)
		track(task.spawn(function()
			while petal.Parent and S.Config.Petals do
				local duration = math.random(7, 14)
				TweenService:Create(petal, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
					Position = UDim2.new(petal.Position.X.Scale + (math.random(-12, 12) / 100), 0, 1.1, 0),
					Rotation = math.random(-180, 180),
				}):Play()
				task.wait(duration)
				petal.Position = UDim2.new(math.random(0, 100) / 100, 0, -0.1, 0)
			end
		end))
	end
end

applyFont(S.Config.Font)
applyTheme(S.Config.Theme)
setOpacity(S.Config.Opacity)
applyUIScale(S.Config.UIScale)
S.ShowPage("Main")
notify("szenhawaii", S.Config.GuiBind .. " toggles the panel  /  " .. S.Config.MacroBind .. " toggles macro")

-- AOT:R attack — แบบพร้อมรันเลย (ไม่ใช้ module, ไม่ต้องส่งค่าใดๆ)
-- Execute ไฟล์นี้ใน executor ที่อยู่ในเกม AOT:R แล้วเริ่มโจมตีเองทันที
-- ฟังก์ชันโจมตีคัดลอกจาก aotr_stable.lua ตามไฟล์ GOOD_CODE.md
--
-- ปรับค่าตรงนี้ได้เลย (ค่าเริ่มต้น = ค่าที่วัดสดในสคริปต์เดิม) :
--   KA.HitSpeed / SwingPeriod / MultiHitCount / SpearHover / SpearBossBlasts / InfiniteSpear
--
-- ── จุดติดตั้งเดียวด้านบนสคริปต์หลัก ──────────────────────────────────
-- ฟาร์มเอง: เลือกเป้า + เคลื่อนที่ + ยิง ให้จบในตัว ไม่ต้องใช้โค้ดภายนอก

getgenv().KA_ATTACK_CFG = getgenv().KA_ATTACK_CFG or {
	MultiHit = true,
	MultiHitCount = 20,
	TailFix = false,
	SwingSync = true,
	SwingSyncHold = 0.9,
	SwingPeriod = 0.85,
	HitSpeed = 400,
	EarlyAttack = true,
	SpearHover = 165,
	SpearBossBlasts = 9,
	InfiniteSpear = false,
	AttackRange = 300,
	HitRadius = 300,
	AutoReload = true,
	Noclip = true,
	TurningSpeed = 6,
	FocusBoss = true,
}

local CFG = getgenv().KA_ATTACK_CFG
if getgenv().__KA_ATTACK_RUNNING then return end
getgenv().__KA_ATTACK_RUNNING = true

local Module, Cache = {}, {}
do
	Cache.Mark = "KA_ATK_RUN"
end

local _ENV = (getgenv or getrenv or getfenv)()

_ENV.KA_ATTACK = { Running = false, State = nil, Stop = function() end }

local HIDDEN_SETTINGS = {}
do
	HIDDEN_SETTINGS.ZERO_VECTOR = Vector3.new(0, 0, 0)
	HIDDEN_SETTINGS.DEFAULT_ANIMATION_IDS = {}
	do
		HIDDEN_SETTINGS.DEFAULT_ANIMATION_IDS[ 1 ] = 14518648320
		HIDDEN_SETTINGS.DEFAULT_ANIMATION_IDS[ 2 ] = 14518651360
		HIDDEN_SETTINGS.DEFAULT_ANIMATION_IDS[ 3 ] = 14518654101
	end
	HIDDEN_SETTINGS.SPEAR_ARMS = {}
	do
		HIDDEN_SETTINGS.SPEAR_ARMS[ 1 ] = "LeftLowerArm"
		HIDDEN_SETTINGS.SPEAR_ARMS[ 2 ] = "RightLowerArm"
	end
	HIDDEN_SETTINGS.DEFAULT_HIT_SPEED = 400
	HIDDEN_SETTINGS.MAX_HIT_SPEED = 450
	HIDDEN_SETTINGS.SPEAR_MIN_DISTANCE = 150
	HIDDEN_SETTINGS.MAX_SPEAR_BLASTS = 9
	HIDDEN_SETTINGS.DEFAULT_SPEAR_HOVER = 165
	HIDDEN_SETTINGS.MIN_SPEAR_HOVER = 150
	HIDDEN_SETTINGS.MAX_SPEAR_HOVER = 260
	HIDDEN_SETTINGS.BOSS_WEAKPOINT_OFFSET = 80
	HIDDEN_SETTINGS.DEFAULT_SWING_PERIOD = 0.85
	HIDDEN_SETTINGS.MIN_SWING_PERIOD = 0.8
	HIDDEN_SETTINGS.DEFAULT_SWING_SYNC_HOLD = 0.9
	HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS = 7
	HIDDEN_SETTINGS.LOBBY_PLACE_ID = 14916516914
	HIDDEN_SETTINGS.MENU_PLACE_ID = 13379208636
	HIDDEN_SETTINGS.DEFAULT_MOVE_SPEED = 400
	HIDDEN_SETTINGS.DEFAULT_HEIGHT_OFFSET = 170
	HIDDEN_SETTINGS.DEFAULT_ATTACK_RANGE = 300
	HIDDEN_SETTINGS.ROAR_DODGE_SECONDS = 9
	HIDDEN_SETTINGS.ROAR_OFFSET = Vector3.new(900, 400, 0)
	HIDDEN_SETTINGS.LOOP_WAIT = 0.05
	HIDDEN_SETTINGS.RELOAD_WAIT = 0.5
	HIDDEN_SETTINGS.TARGET_CACHE_SECONDS = 0.1
	HIDDEN_SETTINGS.REFILL_CACHE_SECONDS = 3
end

local function IsRoarCode(Code)
	return Code == "202" or Code == "206" or Code == "307" or Code == "404"
end

Module.AttackManager = (function()
	local AttackManager = {}

	local Dependencies = {}
	local Config = {}
	local State = {}
	do
		State.Swinging = false
		State.Ack = 0
		local WeakMode = {}
		do
			WeakMode.__mode = "k"
		end
		State.Hits = setmetatable({}, WeakMode)
		State.VelUntil = 0
		State.VelVec = HIDDEN_SETTINGS.ZERO_VECTOR
		State.Inf = {}
		do
			State.Inf.Rejects = 0
			State.Inf.Dead = false
			State.Inf.Ok = 0
			State.Inf.LastTry = 0
		end
		State.SwapFails = 0
		State.ReloadEnabled = true
		State.RefillEnabled = true
		State.IsReloading = false
		State.LastReloadTime = 0
		State.LastRefillTime = 0
		State.LoopRunning = false
		State.FarmRunning = false
		State.LastAttack = 0
		State.NextCacheAt = 0
	end

	local CachedPart = nil
	local CachedAt = 0

	local function Log(Message)
		if not Dependencies.Log then return end
		pcall(Dependencies.Log, Message)
	end

	local function IsLobbyNow()
		local Value = Dependencies.IsLobby
		if type(Value) == "function" then return Value() == true end
		return game.PlaceId == HIDDEN_SETTINGS.LOBBY_PLACE_ID
	end

	local function RunningNow()
		local Value = Dependencies.Running
		if type(Value) == "function" then return Value() == true end
		if Value == nil then return true end
		return Value == true
	end

	local function GetRunService()
		return Dependencies.RunService or game:GetService("RunService")
	end

	local function GetInterface()
		if Dependencies.Interface then return Dependencies.Interface end
		local LocalPlayer = Dependencies.LocalPlayer
		local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return PlayerGui and PlayerGui:FindFirstChild("Interface") or nil
	end

	function AttackManager.Init(Deps)
		if type(Deps) ~= "table" then return AttackManager end
		for Key, Value in Deps do
			Dependencies[ Key ] = Value
		end
		Config = Dependencies.Ka or Config
		return AttackManager
	end

	function AttackManager.SetConfig(NewConfig)
		if type(NewConfig) ~= "table" then return end
		Config = NewConfig
	end

	function AttackManager.GetState()
		return State
	end

	function AttackManager.SetSlotData(SlotData)
		State.SlotData = SlotData
	end

	function AttackManager.SetReloadEnabled(Enabled)
		State.ReloadEnabled = Enabled ~= false
		State.RefillEnabled = Enabled ~= false
	end

	local function BladeSegmentsLeft(Rig)
		local LeftHand = Rig and Rig:FindFirstChild("LeftHand")
		local RightHand = Rig and Rig:FindFirstChild("RightHand")
		if not LeftHand or not RightHand then return HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS end
		local Count = 0
		for Index = 1, HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS do
			local Left = LeftHand:FindFirstChild(`Blade_{Index}`)
			local Right = RightHand:FindFirstChild(`Blade_{Index}`)
			if Left and Right and Left:GetAttribute("Broken") == nil then Count = Count + 1 end
		end
		return Count
	end

	local function IsBladeBroken(Rig)
		if not (Rig and Rig:FindFirstChild("LeftHand")) then return false end
		return BladeSegmentsLeft(Rig) == 0
	end

	AttackManager.BladeSegmentsLeft = BladeSegmentsLeft
	AttackManager.IsBladeBroken = IsBladeBroken

	function AttackManager.SwingTracks(Character, SlotData)
		local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
		local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
		if not Animator then return nil end
		if State.AnimOwner == Animator and State.Tracks then return State.Tracks end
		local Ids = HIDDEN_SETTINGS.DEFAULT_ANIMATION_IDS
		pcall(function()
			local Pack = type(SlotData) == "table" and SlotData.Animation_Pack
			local Modules = Dependencies.ReplicatedStorage and Dependencies.ReplicatedStorage:FindFirstChild("Modules")
			local Storage = Modules and Modules:FindFirstChild("Storage")
			local Animations = Storage and Storage:FindFirstChild("Animations")
			local AnimationData = Pack and Animations and require(Animations)
			local PackData = AnimationData and AnimationData.Blades and AnimationData.Blades[ Pack ]
			if not (PackData and PackData.Air_Hit_1 and PackData.Air_Hit_2 and PackData.Air_Hit_3) then return end
			Ids = {}
			Ids[ 1 ] = PackData.Air_Hit_1.ID
			Ids[ 2 ] = PackData.Air_Hit_2.ID
			Ids[ 3 ] = PackData.Air_Hit_3.ID
		end)
		local Tracks = {}
		for _, Id in Ids do
			local Animation = Instance.new("Animation")
			Animation.AnimationId = `rbxassetid://{Id}`
			local Ok, Track = pcall(function() return Animator:LoadAnimation(Animation) end)
			if Ok and Track then
				Track.Priority = Enum.AnimationPriority.Action4
				Tracks[ #Tracks + 1 ] = Track
			end
		end
		if #Tracks == 0 then return nil end
		State.AnimOwner = Animator
		State.Tracks = Tracks
		State.Combo = 0
		return Tracks
	end

	function AttackManager.Swing(Root, Targets, AimPart)
		if State.Swinging or not Root or not AimPart then return false end
		if not Dependencies.PostRemote then return false end
		Targets = Targets or {}
		State.Swinging = true
		task.spawn(function()
			local Heartbeat, Track
			pcall(function()
				local Tracks = AttackManager.SwingTracks(Root.Parent, State.SlotData)
				if Tracks then
					State.Combo = (State.Combo or 0) % #Tracks + 1
					Track = Tracks[ State.Combo ]
					Track:Play(0.1, 0.01, 0.65)
				end
				local HitSpeed = math.clamp(tonumber(Config.HitSpeed) or HIDDEN_SETTINGS.DEFAULT_HIT_SPEED, 0, HIDDEN_SETTINGS.MAX_HIT_SPEED)
				local Direction = AimPart.Position - Root.Position
				if Direction.Magnitude > 0 then
					State.VelVec = Direction.Unit * HitSpeed
				else
					State.VelVec = HIDDEN_SETTINGS.ZERO_VECTOR
				end
				State.VelUntil = os.clock() + 0.3
				Heartbeat = GetRunService().Heartbeat:Connect(function()
					if os.clock() < State.VelUntil and Root.Parent then
						Root.AssemblyLinearVelocity = State.VelVec
					end
				end)
				task.wait(0.1)
				Dependencies.PostRemote:FireServer("Attacks", "Slash", true)
				task.wait(0.03)
				local Registered = 0
				for _, Nape in Targets do
					if Nape and Nape.Parent then
						Dependencies.PostRemote:FireServer("Hitboxes", "Register", Nape, 0.08 + math.random() * 0.05)
						Registered = Registered + 1
					end
				end
				State.Slash = (State.Slash or 0) + 1
				State.Registered = (State.Registered or 0) + Registered
				task.wait(0.12)
				State.VelUntil = 0
				task.wait(0.35)
				Dependencies.PostRemote:FireServer("Attacks", "Slash", false)
			end)
			if Heartbeat then Heartbeat:Disconnect() end
			if Track then pcall(function() Track:Stop(0.2) end) end
			State.VelUntil = 0
			State.Swinging = false
		end)
		return true
	end

	function AttackManager.SpearFree(Character)
		local Result = {}
		Result.Best = nil
		Result.Count = 0
		Result.Used = nil
		Result.HasRig = false
		local LocalPlayer = Dependencies.LocalPlayer
		local Rig = Character and LocalPlayer and Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
		if not Rig then return Result end
		Result.HasRig = true
		for _, Side in HIDDEN_SETTINGS.SPEAR_ARMS do
			local Arm = Rig:FindFirstChild(Side)
			local Spears = Arm and Arm:FindFirstChild("Spears")
			if not Spears then continue end
			for _, Part in Spears:GetChildren() do
				local Index = tonumber(Part.Name)
				if not Index then continue end
				if Part:GetAttribute("Used") == nil then
					Result.Count = Result.Count + 1
					if not Result.Best or Index > Result.Best then Result.Best = Index end
				elseif not Result.Used or Index < Result.Used then
					Result.Used = Index
				end
			end
		end
		return Result
	end

	function AttackManager.Spear(Root, Targets, BossPart)
		if State.Swinging or not Root then return false end
		local GetRemote = Dependencies.GetRemote
		local PostRemote = Dependencies.PostRemote
		if not GetRemote or not PostRemote then return false end
		Targets = Targets or {}
		local FreeInfo = AttackManager.SpearFree(Root.Parent)
		local Pick = FreeInfo.Best
		local Infinite = false
		if not Pick then
			local Inf = State.Inf
			if Config.InfiniteSpear ~= true or Inf.Dead or not FreeInfo.HasRig then return false end
			if os.clock() - Inf.LastTry < 1.2 then return false end
			Inf.LastTry = os.clock()
			Pick = FreeInfo.Used or 1
			Infinite = true
		end
		State.Swinging = true
		task.spawn(function()
			pcall(function()
				local Fired = GetRemote:InvokeServer("Spears", "S_Fire", tostring(Pick)) == true
				if Infinite then
					local Inf = State.Inf
					if Fired then
						Inf.Rejects = 0
						Inf.Ok = Inf.Ok + 1
						if Inf.Ok == 1 or Inf.Ok % 50 == 0 then
							Log(`infinite spear: server ACCEPTED used spear #{Pick} ({Inf.Ok} shots)`)
						end
					else
						Inf.Rejects = Inf.Rejects + 1
						if Inf.Rejects >= 3 then
							Inf.Dead = true
							Log("infinite spear: server rejected used spear 3x - off for this place, refilling normally")
						end
						return
					end
				elseif not Fired then
					return
				end
				local Blasts = {}
				local Seen = {}
				local function Add(Part, Times)
					if not (Part and Part.Parent) then return end
					Times = math.max(1, math.min(tonumber(Times) or 1, HIDDEN_SETTINGS.MAX_SPEAR_BLASTS))
					local Delta = Part.Position - Root.Position
					local Position = Part.Position
					if Delta.Magnitude < HIDDEN_SETTINGS.SPEAR_MIN_DISTANCE then
						if Delta.Magnitude < 1 then return end
						Position = Root.Position + Delta.Unit * HIDDEN_SETTINGS.SPEAR_MIN_DISTANCE
					end
					for _ = 1, Times do
						Blasts[ #Blasts + 1 ] = Position
					end
				end
				if BossPart then
					Add(BossPart, Config.SpearBossBlasts)
					local Model = BossPart.Parent and BossPart.Parent.Parent and BossPart.Parent.Parent.Parent
					if Model then Seen[ Model ] = true end
				end
				for _, Target in Targets do
					local Model = Target and Target.Parent and Target.Parent.Parent and Target.Parent.Parent.Parent
					if Model and not Seen[ Model ] then
						Seen[ Model ] = true
						Add(Target, 1)
					end
				end
				local TimeDifference = 0.3 + math.random() * 0.3
				for Index = 1, math.min(#Blasts, HIDDEN_SETTINGS.MAX_SPEAR_BLASTS) do
					PostRemote:FireServer("Spears", "S_Explode", Blasts[ Index ], TimeDifference)
				end
				State.Registered = (State.Registered or 0) + math.min(#Blasts, HIDDEN_SETTINGS.MAX_SPEAR_BLASTS)
			end)
			task.wait(0.2)
			State.Swinging = false
		end)
		return true
	end

	function AttackManager.Attack(Root, Targets, AimPart, BossPart)
		if not Root or not AimPart then return false end
		local LocalPlayer = Dependencies.LocalPlayer
		local Weapon = LocalPlayer and LocalPlayer:GetAttribute("Weapon")
		if not Weapon and type(State.SlotData) == "table" then Weapon = State.SlotData.Weapon end
		if Weapon == "Spears" then return AttackManager.Spear(Root, Targets, BossPart) end
		return AttackManager.Swing(Root, Targets, AimPart)
	end

	function AttackManager.PickHitTargets(TargetPart, ValidNapes, HitCap, TailFix)
		HitCap = math.max(1, tonumber(HitCap) or 1)
		ValidNapes = ValidNapes or {}
		local Output = {}
		Output[ 1 ] = TargetPart
		if TailFix then
			local Pool = {}
			for Index, Nape in ValidNapes do
				if Nape == TargetPart or not Nape.Parent then continue end
				local TitanModel = Nape.Parent.Parent.Parent
				if TitanModel:GetAttribute("Dead") then continue end
				local Entry = {}
				Entry.Nape = Nape
				Entry.Hits = State.Hits[ TitanModel ] or 0
				Entry.Index = Index
				Pool[ #Pool + 1 ] = Entry
			end
			table.sort(Pool, function(Left, Right)
				if Left.Hits ~= Right.Hits then return Left.Hits < Right.Hits end
				return Left.Index < Right.Index
			end)
			for Index = 1, math.min(#Pool, HitCap - 1) do
				Output[ #Output + 1 ] = Pool[ Index ].Nape
			end
			return Output
		end
		local Count = 1
		for _, Nape in ValidNapes do
			if Count >= HitCap then break end
			if Nape == TargetPart or not Nape.Parent then continue end
			local TitanModel = Nape.Parent.Parent.Parent
			if TitanModel:GetAttribute("Dead") then continue end
			Output[ #Output + 1 ] = Nape
			Count = Count + 1
		end
		return Output
	end

	function AttackManager.SyncOk(Now)
		if Config.SwingSync == false then return true end
		return ((Now or os.clock()) - (State.Ack or 0)) >= (tonumber(Config.SwingSyncHold) or HIDDEN_SETTINGS.DEFAULT_SWING_SYNC_HOLD)
	end

	function AttackManager.SwingPeriod()
		return math.max(HIDDEN_SETTINGS.MIN_SWING_PERIOD, tonumber(Config.SwingPeriod) or HIDDEN_SETTINGS.DEFAULT_SWING_PERIOD)
	end

	function AttackManager.SpearHoverPos(PartPosition, IsBossWeakPoint)
		local Hover = math.clamp(tonumber(Config.SpearHover) or HIDDEN_SETTINGS.DEFAULT_SPEAR_HOVER, HIDDEN_SETTINGS.MIN_SPEAR_HOVER, HIDDEN_SETTINGS.MAX_SPEAR_HOVER)
		local Offset = IsBossWeakPoint and HIDDEN_SETTINGS.BOSS_WEAKPOINT_OFFSET or 0
		return PartPosition + Vector3.new(0, Hover + Offset, 0)
	end

	function AttackManager.RefillsLeft()
		local LocalPlayer = Dependencies.LocalPlayer
		return LocalPlayer and tonumber(LocalPlayer:GetAttribute("Refills"))
	end

	local function FindGasTanksRefill(Parent)
		if not Parent then return nil end
		for _, Descendant in Parent:GetDescendants() do
			if Descendant.Name ~= "GasTanks" then continue end
			local Refill = Descendant:FindFirstChild("Refill")
			if Refill then return Refill end
		end
		return nil
	end

	local function GetRefillPart()
		local Unclimbable = workspace:FindFirstChild("Unclimbable")
		if Unclimbable then
			local Reloads = Unclimbable:FindFirstChild("Reloads")
			if Reloads then
				local GasTanks = Reloads:FindFirstChild("GasTanks")
				if GasTanks then
					local Refill = GasTanks:FindFirstChild("Refill")
					if Refill then return Refill end
				end
			end
			local Props = Unclimbable:FindFirstChild("Props")
			if Props then
				local Headquarters = Props:FindFirstChild("HQ")
				if Headquarters then
					local GasTanks = Headquarters:FindFirstChild("GasTanks")
					if GasTanks then
						local Refill = GasTanks:FindFirstChild("Refill")
						if Refill then return Refill end
					end
					for _, Child in Headquarters:GetChildren() do
						local Refill = Child:FindFirstChild("Refill")
						if Refill then return Refill end
					end
				end
			end
			local Camps = Unclimbable:FindFirstChild("Camps")
			if Camps then
				local Refill = FindGasTanksRefill(Camps)
				if Refill then return Refill end
			end
			local Found = Unclimbable:FindFirstChild("Refill", true)
			if Found then return Found end
		end
		local Climbable = workspace:FindFirstChild("Climbable")
		local FromClimbable = FindGasTanksRefill(Climbable)
		if FromClimbable then return FromClimbable end
		local ClimbableRefill = Climbable and Climbable:FindFirstChild("Refill", true)
		if ClimbableRefill then return ClimbableRefill end
		return workspace:FindFirstChild("Refill", true)
	end

	local function GetCachedRefillPart()
		if CachedPart and CachedPart.Parent and (os.clock() - CachedAt) < HIDDEN_SETTINGS.REFILL_CACHE_SECONDS then
			return CachedPart
		end
		CachedPart = GetRefillPart()
		CachedAt = os.clock()
		return CachedPart
	end

	function AttackManager.RefillTrip(RefillPart, Done, What)
		if type(Done) ~= "function" then Done = function() return false end end
		local Start = os.clock()
		while os.clock() < (State.DodgeUntil or 0) and os.clock() - Start < 10 do task.wait(0.2) end
		if State.TripCFrame or os.clock() < (State.DodgeUntil or 0) then return nil end
		local PostRemote = Dependencies.PostRemote
		if not PostRemote then return nil end
		local Before = AttackManager.RefillsLeft()
		local Mine
		pcall(function()
			local Position = (RefillPart.CFrame * CFrame.new(0, 0, -6)).Position
			Mine = CFrame.new(Position.X, RefillPart.Position.Y + 3, Position.Z)
			State.TripCFrame = Mine
			task.wait(1)
			local LocalPlayer = Dependencies.LocalPlayer
			local Character = LocalPlayer and LocalPlayer.Character
			local RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
			if RootPart and firetouchinterest then
				pcall(function()
					firetouchinterest(RootPart, RefillPart, 0)
					task.wait(0.1)
					firetouchinterest(RootPart, RefillPart, 1)
				end)
			end
			PostRemote:FireServer("Attacks", "Reload", RefillPart)
			local Started = os.clock()
			repeat task.wait(0.25) until os.clock() - Started > 5 or Done()
			task.wait(0.3)
		end)
		if Mine and State.TripCFrame == Mine then State.TripCFrame = nil end
		local After = AttackManager.RefillsLeft()
		Log(`{tostring(What)}: refill trip (refills {tostring(Before)} -> {tostring(After)})`)
		return Before ~= nil and After ~= nil and After < Before
	end

	local function GetWeaponHUDFrame()
		local Interface = GetInterface()
		local Hud = Interface and Interface:FindFirstChild("HUD")
		if not Hud then return nil end
		local Top = Hud:FindFirstChild("Main") and Hud.Main:FindFirstChild("Top")
		if not Top then return nil end
		return Top:FindFirstChild("7")
	end

	local function GetBladeCount()
		local Frame = GetWeaponHUDFrame()
		if not Frame then return nil end
		local Blades = Frame:FindFirstChild("Blades")
		if not Blades then return nil end
		local Sets = Blades:FindFirstChild("Sets")
		if not Sets then return nil end
		return tonumber(Sets.Text:match("(%d+)"))
	end

	local function GetWeaponType()
		local Frame = GetWeaponHUDFrame()
		if not Frame then return nil end
		local BladesFrame = Frame:FindFirstChild("Blades")
		local SpearsFrame = Frame:FindFirstChild("Spears")
		if BladesFrame and BladesFrame.Visible then return "Blades" end
		if SpearsFrame and SpearsFrame.Visible then return "Spears" end
		return nil
	end

	local function HandleBladeReload(CanRefill)
		local LocalPlayer = Dependencies.LocalPlayer
		local Character = LocalPlayer and LocalPlayer.Character
		local Rig = Character and LocalPlayer and Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
		local Current = GetBladeCount() or 0
		local Broken = Rig and IsBladeBroken(Rig)
		local SegmentsLeft = Rig and BladeSegmentsLeft(Rig) or HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS
		local SwapStuck = (State.SwapFails or 0) >= 2
		if (Current == 0 or SwapStuck) and SegmentsLeft <= 2 and State.RefillEnabled and CanRefill then
			local RefillPart = GetCachedRefillPart()
			if RefillPart and RunningNow() and not State.TripCFrame then
				State.IsReloading = true
				State.LastReloadTime = os.clock()
				State.LastRefillTime = os.clock()
				task.spawn(function()
					local Ok = AttackManager.RefillTrip(RefillPart, function()
						local LiveRig = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
						return (GetBladeCount() or 0) > Current or (SwapStuck and LiveRig and BladeSegmentsLeft(LiveRig) > 2)
					end, "blade")
					if Ok then State.SwapFails = 0 end
					if Ok == false then
						State.RefillFailAt = os.clock()
						State.LastRefillTime = 0
					end
					State.IsReloading = false
				end)
				return
			end
			if State.TripCFrame then return end
			State.IsReloading = true
			State.LastReloadTime = os.clock()
			State.LastRefillTime = os.clock()
			local Before = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Refills"))
			if Dependencies.PostRemote then pcall(function() Dependencies.PostRemote:FireServer("Attacks", "Reload") end) end
			task.delay(3, function()
				local After = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Refills"))
				if After == Before then
					State.RefillFailAt = os.clock()
					State.LastRefillTime = 0
				end
				Log(`blade: full-reload no station (refills {tostring(Before)} -> {tostring(After)})`)
				State.IsReloading = false
			end)
			return
		end
		if not (Broken and Current > 0 and (os.clock() - State.LastRefillTime) > 6) then return end
		State.IsReloading = true
		State.LastReloadTime = os.clock()
		if os.clock() - (State.SwapLogAt or 0) > 20 then
			State.SwapLogAt = os.clock()
			Log(`blade: swap set ({Current} left)`)
		end
		if Dependencies.GetRemote then pcall(function() Dependencies.GetRemote:InvokeServer("Blades", "Reload") end) end
		task.delay(0.5, function() State.IsReloading = false end)
		task.delay(1.5, function()
			local LivePlayer = Dependencies.LocalPlayer
			local LiveRig = LivePlayer and LivePlayer.Character and LivePlayer.Character:FindFirstChild(`Rig_{LivePlayer.Name}`)
			if LiveRig and IsBladeBroken(LiveRig) then
				State.SwapFails = (State.SwapFails or 0) + 1
				if State.SwapFails == 2 then Log("blade: swap not taking - forcing refill at station") end
			else
				State.SwapFails = 0
			end
		end)
	end

	local function HandleSpearReload(CanRefill)
		local LocalPlayer = Dependencies.LocalPlayer
		local FreeInfo = AttackManager.SpearFree(LocalPlayer and LocalPlayer.Character)
		if not FreeInfo.HasRig then return end
		if Config.InfiniteSpear == true and not State.Inf.Dead then return end
		if not (FreeInfo.Count == 0 and State.RefillEnabled and CanRefill and not State.Swinging) then return end
		local RefillPart = GetCachedRefillPart()
		if not (RefillPart and RunningNow() and not State.TripCFrame) then return end
		State.IsReloading = true
		State.LastReloadTime = os.clock()
		State.LastRefillTime = os.clock()
		task.spawn(function()
			local Ok = AttackManager.RefillTrip(RefillPart, function()
				local LiveCharacter = LocalPlayer and LocalPlayer.Character
				local LiveFree = AttackManager.SpearFree(LiveCharacter)
				return LiveFree.Count >= (tonumber(LiveCharacter and LiveCharacter:GetAttribute("Max_Spears")) or 1)
			end, "spear")
			if Ok == false then State.RefillFailAt = os.clock() end
			State.IsReloading = false
		end)
	end

	function AttackManager.HandleWeaponReload()
		if not State.ReloadEnabled then return end
		if State.IsReloading then return end
		if IsLobbyNow() then return end
		if os.clock() - State.LastReloadTime < 1 then return end
		local Interface = GetInterface()
		if not Interface then return end
		if not Interface:FindFirstChild("HUD") then return end
		local WeaponType = GetWeaponType()
		if not WeaponType then return end
		local CanRefill = (AttackManager.RefillsLeft() or 1) > 0 and (os.clock() - (State.RefillFailAt or 0)) > 20
		if WeaponType == "Blades" then
			HandleBladeReload(CanRefill)
		elseif WeaponType == "Spears" then
			HandleSpearReload(CanRefill)
		end
	end

	function AttackManager.WatchCombatEvents()
		local PostRemote = Dependencies.PostRemote
		if not PostRemote then return State.CombatConnection end
		if State.CombatConnection then return State.CombatConnection end
		State.CombatConnection = PostRemote.OnClientEvent:Connect(function(A1, A2, A3, A4)
			if A1 == "Zones" and A2 == "Damage_Check" then
				State.Ack = os.clock()
				State.Acked = (State.Acked or 0) + 1
				return
			end
			if A1 == "Effects" and A2 == "Hit" and typeof(A3) == "Instance" then
				State.Hits[ A3 ] = (State.Hits[ A3 ] or 0) + 1
				return
			end
			if A2 ~= "Client" or not IsRoarCode(tostring(A1)) then return end
			pcall(function()
				local TitansFolder = workspace:FindFirstChild("Titans")
				local Boss = nil
				if typeof(A4) == "Instance" then
					Boss = A4
				elseif TitansFolder and A4 ~= nil then
					Boss = TitansFolder:FindFirstChild(tostring(A4))
				end
				local RootPart = Boss and Boss:FindFirstChild("HumanoidRootPart")
				if not RootPart then return end
				State.DodgeFrom = RootPart
				State.DodgeUntil = os.clock() + HIDDEN_SETTINGS.ROAR_DODGE_SECONDS
			end)
		end)
		return State.CombatConnection
	end

	function AttackManager.WatchEscape(Enabled)
		State.EscapeEnabled = Enabled ~= false
		local PostRemote = Dependencies.PostRemote
		if not PostRemote then return State.EscapeConnection end
		if State.EscapeConnection then return State.EscapeConnection end
		State.EscapeConnection = PostRemote.OnClientEvent:Connect(function(A1, A2)
			if not State.EscapeEnabled then return end
			if A1 ~= "Titans" or A2 ~= "Grab_Event" then return end
			pcall(function()
				local Interface = GetInterface()
				local Buttons = Interface and Interface:FindFirstChild("Buttons")
				if Buttons then Buttons.Visible = false end
			end)
			PostRemote:FireServer("Attacks", "Slash_Escape")
		end)
		return State.EscapeConnection
	end

	function AttackManager.DodgeCFrame()
		if os.clock() >= (State.DodgeUntil or 0) then return nil end
		local From = State.DodgeFrom
		if not (From and From.Parent) then return nil end
		return CFrame.new(From.Position + HIDDEN_SETTINGS.ROAR_OFFSET)
	end

	function AttackManager.TripCFrame()
		return State.TripCFrame
	end

	-- ─── farm loop (เลือกเป้า + เคลื่อนที่ + ยิง) ───

	local BossNames = {}
	do
		BossNames.Attack_Titan = true
		BossNames.Armored_Titan = true
		BossNames.Female_Titan = true
		BossNames.Colossal_Titan = true
	end

	local function CollectNapes(Player)
		local TitansFolder = workspace:FindFirstChild("Titans")
		local Output = {}
		if not TitansFolder then return Output end
		for _, Titan in TitansFolder:GetChildren() do
			if Titan:GetAttribute("Killed") then continue end
			if Titan:GetAttribute("Dead") then continue end
			local Hitboxes = Titan:FindFirstChild("Hitboxes")
			local Hit = Hitboxes and Hitboxes:FindFirstChild("Hit")
			if not Hit then continue end
			local Fake = Titan:FindFirstChild("Fake")
			local Collision = Fake and Fake:FindFirstChild("Collision")
			if Collision and not Collision.CanCollide then continue end
			local Nape = Hit:FindFirstChild("Nape")
			if Nape then Output[ #Output + 1 ] = Nape end
		end
		return Output
	end

	local function PickTarget(Player, RootPos, ValidNapes)
		local Best = nil
		local BestScore = -1
		local Radius = math.max(1, tonumber(Config.HitRadius) or tonumber(Config.AttackRange) or HIDDEN_SETTINGS.DEFAULT_ATTACK_RANGE)
		local RadiusSq = Radius * Radius
		local BossHitPoint = nil
		local BossDistSq = math.huge
		for _, Nape in ValidNapes do
			local Model = Nape.Parent and Nape.Parent.Parent and Nape.Parent.Parent.Parent
			if not Model then continue end
			local IsBoss = BossNames[ Model.Name ] == true
			local Dx = RootPos.X - Nape.Position.X
			local Dz = RootPos.Z - Nape.Position.Z
			local DistSq = Dx * Dx + Dz * Dz
			if IsBoss and DistSq < BossDistSq and Model:GetAttribute("State") then
				BossDistSq = DistSq
				BossHitPoint = Nape
			end
			local Count = 0
			for _, Other in ValidNapes do
				if not Other or not Other.Parent then continue end
				local Ex = Nape.Position.X - Other.Position.X
				local Ez = Nape.Position.Z - Other.Position.Z
				if Ex * Ex + Ez * Ez <= RadiusSq then Count = Count + 1 end
			end
			if State.CurrentTarget == Nape then Count = Count + 1 end
			if Count > BestScore then
				BestScore = Count
				Best = Nape
			end
		end
		if Config.FocusBoss and BossHitPoint then return BossHitPoint, true end
		return Best, false
	end


	function AttackManager.WaveRefillLoop()
		if State.WaveRefillRunning then return end
		State.WaveRefillRunning = true
		local LocalPlayer = Dependencies.LocalPlayer
		local function WaveFolderNow()
			local Unclimbable = workspace:FindFirstChild("Unclimbable")
			local Objective = Unclimbable and Unclimbable:FindFirstChild("Objective")
			return Objective and Objective:FindFirstChild("Waves") or nil
		end
		local function WaveStations()
			local List = {}
			local Folder = WaveFolderNow()
			if not Folder then return List end
			for _, Descendant in Folder:GetDescendants() do
				if Descendant.Name == "Refill" then List[ #List + 1 ] = Descendant end
			end
			return List
		end
		local function StationPos(Station)
			if Station:IsA("BasePart") then return Station.Position end
			if Station:IsA("Model") then return Station:GetPivot().Position end
			local Part = Station:FindFirstChildWhichIsA("BasePart", true)
			return Part and Part.Position or nil
		end
		local function RigState()
			local Character = LocalPlayer and LocalPlayer.Character
			local Rig = Character and LocalPlayer and Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
			if not Rig then return false, HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS end
			return IsBladeBroken(Rig), BladeSegmentsLeft(Rig)
		end
		local EmptySince = nil
		local LastTry = 0
		task.spawn(function()
			while State.WaveRefillRunning do
				task.wait(0.4)
				pcall(function()
					if not RunningNow() then return end
					if IsLobbyNow() then return end
					if not WaveFolderNow() then
						EmptySince = nil
						return
					end
					if State.TripCFrame or State.Swinging then return end
					local Broken, Segments = RigState()
					if not Broken then
						EmptySince = nil
						return
					end
					local SetsLeft = nil
					pcall(function()
						local PlayerGuiLocal = LocalPlayer:FindFirstChildOfClass("PlayerGui")
						local InterfaceLocal = PlayerGuiLocal and PlayerGuiLocal:FindFirstChild("Interface")
						local HudLocal = InterfaceLocal and InterfaceLocal:FindFirstChild("HUD")
						local TopLocal = HudLocal and HudLocal:FindFirstChild("Main") and HudLocal.Main:FindFirstChild("Top")
						local FrameLocal = TopLocal and TopLocal:FindFirstChild("7")
						local BladesLocal = FrameLocal and FrameLocal:FindFirstChild("Blades")
						local SetsLocal = BladesLocal and BladesLocal:FindFirstChild("Sets")
						if SetsLocal then SetsLeft = tonumber(tostring(SetsLocal.Text):match("(%d+)")) end
					end)
					if SetsLeft ~= nil and SetsLeft > 0 then
						EmptySince = nil
						return
					end
					if not EmptySince then
						EmptySince = os.clock()
						return
					end
					if (os.clock() - EmptySince) < 3 then return end
					if (os.clock() - LastTry) < 10 then return end
					LastTry = os.clock()
					local Character = LocalPlayer.Character
					local Root = Character and Character:FindFirstChild("HumanoidRootPart")
					if not Root then return end
					local Stations = WaveStations()
					if #Stations == 0 then return end
					local Best = nil
					local BestDist = math.huge
					for _, Station in Stations do
						local Pos = StationPos(Station)
						if Pos then
							local Dist = (Pos - Root.Position).Magnitude
							if Dist < BestDist then
								BestDist = Dist
								Best = Station
							end
						end
					end
					if not Best then return end
					local Pos = StationPos(Best)
					if not Pos then return end
					local Dest = CFrame.new(Pos.X, Pos.Y + 3, Pos.Z)
					State.TripCFrame = Dest
					local function StillBroken()
						local BrokenNow, SegNow = RigState()
						return BrokenNow or SegNow <= 2
					end
					local function PressPrompt(Station)
						local Prompt = Station:FindFirstChildWhichIsA("ProximityPrompt", true)
						if not Prompt then return false end
						if fireproximityprompt then
							local Ok = pcall(fireproximityprompt, Prompt)
							if Ok then return true end
						end
						pcall(function()
							Prompt:InputHoldBegin()
							task.wait((Prompt.HoldDuration or 0) + 0.15)
							Prompt:InputHoldEnd()
						end)
						return true
					end
					for Attempt = 1, 3 do
						if Attempt > 1 then task.wait(0.3) end
						local LiveRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						if not LiveRoot then break end
						LiveRoot.CFrame = Dest
						task.wait(0.4)
						if Attempt == 1 then
							if not PressPrompt(Best) then
								pcall(function()
									local VimLocal = game:GetService("VirtualInputManager")
									VimLocal:SendKeyEvent(true, Enum.KeyCode.R, false, game)
									task.wait(0.2)
									VimLocal:SendKeyEvent(false, Enum.KeyCode.R, false, game)
								end)
							end
						elseif Attempt == 2 then
							pcall(function()
								local VimLocal = game:GetService("VirtualInputManager")
								VimLocal:SendKeyEvent(true, Enum.KeyCode.R, false, game)
								task.wait(0.2)
								VimLocal:SendKeyEvent(false, Enum.KeyCode.R, false, game)
							end)
						else
							if Dependencies.PostRemote then pcall(function() Dependencies.PostRemote:FireServer("Attacks", "Reload", Best) end) end
						end
						local Started = os.clock()
						while (os.clock() - Started) < 5 and StillBroken() do task.wait(0.2) end
						if not StillBroken() then break end
					end
					State.TripCFrame = nil
					EmptySince = nil
				end)
			end
		end)
	end

	function AttackManager.FarmLoop()
		if State.FarmRunning then return end
		State.FarmRunning = true
		local LocalPlayer = Dependencies.LocalPlayer
		local ValidNapes = {}
		task.spawn(function()
			while State.FarmRunning do
				pcall(function()
					if not RunningNow() then return end
					if IsLobbyNow() then return end
					local Character = LocalPlayer and LocalPlayer.Character
					local Root = Character and Character:FindFirstChild("HumanoidRootPart")
					if not Root then return end

					local Dodge = AttackManager.DodgeCFrame()
					if Dodge then
						Root.AssemblyLinearVelocity = HIDDEN_SETTINGS.ZERO_VECTOR
						Root.CFrame = Dodge
						task.wait(HIDDEN_SETTINGS.LOOP_WAIT)
						return
					end
					if State.TripCFrame then
						Root.AssemblyLinearVelocity = HIDDEN_SETTINGS.ZERO_VECTOR
						Root.CFrame = State.TripCFrame
						task.wait(HIDDEN_SETTINGS.LOOP_WAIT)
						return
					end

					local Now = os.clock()
					if Now >= State.NextCacheAt then
						State.NextCacheAt = Now + HIDDEN_SETTINGS.TARGET_CACHE_SECONDS
						ValidNapes = CollectNapes(LocalPlayer)
					end
					if #ValidNapes == 0 then
						Root.AssemblyLinearVelocity = HIDDEN_SETTINGS.ZERO_VECTOR
						return
					end

					local Target, IsBossTarget = PickTarget(LocalPlayer, Root.Position, ValidNapes)
					if not Target then return end
					State.CurrentTarget = Target

					local LocalPlayerAttr = LocalPlayer:GetAttribute("Weapon")
					local IsSpears = LocalPlayerAttr == "Spears"
					local AttackRange = math.max(1, tonumber(Config.AttackRange) or HIDDEN_SETTINGS.DEFAULT_ATTACK_RANGE)
					local AttackRangeSq = AttackRange * AttackRange

					local Destination
					if IsSpears then
						Destination = AttackManager.SpearHoverPos(Target.Position, IsBossTarget)
					else
						local Model = Target.Parent and Target.Parent.Parent and Target.Parent.Parent.Parent
						local TitanRoot = Model and Model:FindFirstChild("HumanoidRootPart")
						if TitanRoot then
							Destination = (TitanRoot.CFrame * CFrame.new(0, HIDDEN_SETTINGS.DEFAULT_HEIGHT_OFFSET, 30)).Position
						else
							Destination = Target.Position + Vector3.new(0, HIDDEN_SETTINGS.DEFAULT_HEIGHT_OFFSET, 0)
						end
					end

					local Delta = Destination - Root.Position
					if Delta.Magnitude > 1 then
						Root.AssemblyLinearVelocity = Delta.Unit * HIDDEN_SETTINGS.DEFAULT_MOVE_SPEED
					else
						Root.AssemblyLinearVelocity = HIDDEN_SETTINGS.ZERO_VECTOR
					end

					local Dx = Root.Position.X - Target.Position.X
					local Dz = Root.Position.Z - Target.Position.Z
					local InRange = (Dx * Dx + Dz * Dz) <= AttackRangeSq

					local IsShifted = Character:GetAttribute("Shifter") == true
					if IsShifted then return end

					local Weapon = LocalPlayerAttr
					if not Weapon then
						if type(State.SlotData) == "table" then Weapon = State.SlotData.Weapon end
					end
					if not Weapon then Weapon = "Blades" end

					local BladeBroken = false
					if Weapon == "Blades" then
						local Rig = Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
						if Rig and IsBladeBroken(Rig) then BladeBroken = true end
					end
					if BladeBroken then return end

					local Cooldown = HIDDEN_SETTINGS.DEFAULT_SWING_PERIOD
					if Weapon == "Blades" then
						Cooldown = AttackManager.SwingPeriod()
						if not AttackManager.SyncOk(Now) then return end
					end
					if not InRange then return end
					if (Now - State.LastAttack) < Cooldown then return end

					local HitTargets = AttackManager.PickHitTargets(Target, ValidNapes, Config.MultiHit and Config.MultiHitCount or 1, Config.TailFix == true)
					State.LastAttack = Now
					local Ok = AttackManager.Attack(Root, HitTargets, Target, IsBossTarget and Target or nil)
					if not Ok then State.LastAttack = 0 end
				end)
				task.wait(HIDDEN_SETTINGS.LOOP_WAIT)
			end
		end)
	end

	function AttackManager.StopFarm()
		State.FarmRunning = false
	end

	function AttackManager.Start()
		if State.LoopRunning then return end
		State.LoopRunning = true
		task.spawn(function()
			while State.LoopRunning do
				pcall(AttackManager.HandleWeaponReload)
				task.wait(HIDDEN_SETTINGS.RELOAD_WAIT)
			end
		end)
	end

	function AttackManager.Stop()
		State.LoopRunning = false
		State.FarmRunning = false
	end

	function AttackManager.DisconnectAll()
		if State.CombatConnection then
			State.CombatConnection:Disconnect()
			State.CombatConnection = nil
		end
		if State.EscapeConnection then
			State.EscapeConnection:Disconnect()
			State.EscapeConnection = nil
		end
		AttackManager.Stop()
	end

	return AttackManager
end)()

-- ═══════════════ zero-deploy bootstrap ═══════════════

local function Bootstrap()
	local AttackManager = Module.AttackManager
	_ENV.KA_ATTACK.Attack = AttackManager
	_ENV.KA_ATTACK.Stop = function()
		AttackManager.DisconnectAll()
		getgenv().__KA_ATTACK_RUNNING = nil
	end
	_ENV.KA_ATTACK.State = AttackManager.GetState()

	repeat task.wait() until game:IsLoaded()
	local Players = game:GetService("Players")
	repeat task.wait() until Players.LocalPlayer
	local LocalPlayer = Players.LocalPlayer
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Interface = nil
	pcall(function()
		local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 30)
		Interface = PlayerGui and PlayerGui:WaitForChild("Interface", 30)
	end)

	local Assets = nil
	local RemotesFolder = nil
	pcall(function()
		Assets = ReplicatedStorage:WaitForChild("Assets", 20)
		RemotesFolder = Assets and Assets:WaitForChild("Remotes", 10)
	end)
	if not RemotesFolder then
		getgenv().__KA_ATTACK_RUNNING = nil
		return
	end

	local GetRemote = RemotesFolder:WaitForChild("GET", 10)
	local PostRemote = RemotesFolder:WaitForChild("POST", 10)
	if not GetRemote or not PostRemote then
		getgenv().__KA_ATTACK_RUNNING = nil
		return
	end

	CFG.AttackRange = tonumber(CFG.AttackRange) or 300
	CFG.HitRadius = tonumber(CFG.HitRadius) or CFG.AttackRange
	CFG.MultiHit = CFG.MultiHit ~= false
	CFG.MultiHitCount = tonumber(CFG.MultiHitCount) or 20
	CFG.TailFix = CFG.TailFix == true
	CFG.SwingSync = CFG.SwingSync ~= false
	CFG.SwingSyncHold = tonumber(CFG.SwingSyncHold) or 0.9
	CFG.SwingPeriod = math.max(0.8, tonumber(CFG.SwingPeriod) or 0.85)
	CFG.HitSpeed = math.clamp(tonumber(CFG.HitSpeed) or 400, 0, 450)
	CFG.EarlyAttack = CFG.EarlyAttack ~= false
	CFG.SpearHover = math.clamp(tonumber(CFG.SpearHover) or 165, 150, 260)
	CFG.SpearBossBlasts = math.clamp(tonumber(CFG.SpearBossBlasts) or 9, 1, 9)
	CFG.InfiniteSpear = CFG.InfiniteSpear == true
	CFG.AutoReload = CFG.AutoReload ~= false
	CFG.Noclip = CFG.Noclip ~= false

	AttackManager.Init({
		GetRemote = GetRemote,
		PostRemote = PostRemote,
		LocalPlayer = LocalPlayer,
		RunService = game:GetService("RunService"),
		ReplicatedStorage = ReplicatedStorage,
		Interface = Interface,
		Ka = CFG,
		IsLobby = function() return game.PlaceId == HIDDEN_SETTINGS.LOBBY_PLACE_ID end,
		Running = function() return getgenv().__KA_ATTACK_RUNNING == true end,
		Log = function(Message) end,
	})

	local State = AttackManager.GetState()
	State.SlotData = nil
	State.ReloadEnabled = CFG.AutoReload
	State.RefillEnabled = CFG.AutoReload
	State.EscapeEnabled = true

	task.spawn(function()
		while true do
			pcall(function()
				local Info = nil
				if GetRemote then
					local Ok, Data = pcall(function() return GetRemote:InvokeServer("Data", "Copy") end)
					if Ok and type(Data) == "table" then
						local Slots = Data.Slots
						if type(Slots) == "table" then
							local Current = Data.Current_Slot
							if Current ~= nil and Slots[ Current ] ~= nil then Info = Slots[ Current ] end
							if not Info then
								for _, Value in Slots do
									if type(Value) == "table" then
										Info = Value
										break
									end
								end
							end
						end
					end
				end
				if Info and type(Info) == "table" and Info.Weapon then AttackManager.SetSlotData(Info) end
			end)
			task.wait(5)
		end
	end)

	AttackManager.WatchCombatEvents()
	AttackManager.WatchEscape(true)

	if CFG.Noclip then
		local NoclipConn = nil
		task.spawn(function()
			local RunServiceLocal = game:GetService("RunService")
			NoclipConn = RunServiceLocal.Stepped:Connect(function()
				if not getgenv().__KA_ATTACK_RUNNING then return end
				local Character = LocalPlayer.Character
				if not Character then return end
				for _, Part in Character:GetDescendants() do
					if Part:IsA("BasePart") then Part.CanCollide = false end
				end
			end)
		end)
	end

	AttackManager.Start()
	AttackManager.FarmLoop()
	AttackManager.WaveRefillLoop()

	task.spawn(function()
		while getgenv().__KA_ATTACK_RUNNING do
			pcall(function()
				local Vu = game:GetService("VirtualUser")
				LocalPlayer.Idled:Connect(function()
					Vu:CaptureController()
					Vu:ClickButton2(Vector2.new())
				end)
			end)
			break
		end
	end)

	_ENV.KA_ATTACK.Running = true
end

Bootstrap()

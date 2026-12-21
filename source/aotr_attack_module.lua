-- AOT:R attack core (standalone)
-- ถอดจาก source/aotr_stable.lua : สวิงดาบ / ยิงหอก / เติมกระสุน / หลบ Roar / หลุดตอนโดนจับ
-- เขียนตาม GOOD_CODE.md : PascalCase, ไม่มี .. ต่อสตริง, generalized iteration, ทุกอย่างเป็น field ของ Module
--
-- Usage:
--   local Module = loadstring(readfile("aotr_attack_module.lua"))()
--   local Attack = Module.AttackManager
--   Attack.Init({
--       GetRemote = GetRemote,
--       PostRemote = PostRemote,
--       LocalPlayer = Players.LocalPlayer,
--       RunService = game:GetService("RunService"),
--       ReplicatedStorage = game:GetService("ReplicatedStorage"),
--       Interface = PlayerGui:FindFirstChild("Interface"),
--       Ka = getgenv().KA,
--       IsLobby = function() return game.PlaceId == 14916516914 end,
--       Running = function() return true end,
--       Log = function(Message) print(Message) end,
--   })
--   Attack.WatchCombatEvents()
--   Attack.WatchEscape(true)
--   Attack.Start()
--   Attack.Attack(Root, Targets, AimPart, BossPart)

local Module, Cache = {}, {}

local _ENV = (getgenv or getrenv or getfenv)()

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
	HIDDEN_SETTINGS.DEFAULT_SPEAR_BOSS_BLASTS = 9
	HIDDEN_SETTINGS.DEFAULT_SPEAR_HOVER = 165
	HIDDEN_SETTINGS.MIN_SPEAR_HOVER = 150
	HIDDEN_SETTINGS.MAX_SPEAR_HOVER = 260
	HIDDEN_SETTINGS.BOSS_WEAKPOINT_OFFSET = 80
	HIDDEN_SETTINGS.DEFAULT_SWING_PERIOD = 0.85
	HIDDEN_SETTINGS.MIN_SWING_PERIOD = 0.8
	HIDDEN_SETTINGS.DEFAULT_SWING_SYNC_HOLD = 0.9
	HIDDEN_SETTINGS.REFILL_CACHE_SECONDS = 3
	HIDDEN_SETTINGS.ROAR_DODGE_SECONDS = 9
	HIDDEN_SETTINGS.ROAR_OFFSET = Vector3.new(900, 400, 0)
	HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS = 7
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
	end

	local function Log(Message)
		if not Dependencies.Log then return end
		pcall(Dependencies.Log, Message)
	end

	local function IsLobbyNow()
		local Value = Dependencies.IsLobby
		if type(Value) == "function" then return Value() == true end
		return Value == true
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

	-- ═══════════════ lifecycle ═══════════════

	function AttackManager.Init(Deps)
		if type(Deps) ~= "table" then return AttackManager end
		for Key, Value in Deps do
			Dependencies[ Key ] = Value
		end
		Config = Dependencies.Ka or {}
		_ENV.AOTR_ATTACK_STATE = State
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

	-- ═══════════════ blades : segments left / fully broken ═══════════════
	-- เกมมาร์กดาบหักด้วย attribute Broken ไล่ 7 ท่อนสองมือ (ODMG.module:51-58)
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

	-- ═══════════════ blades : swing animation ═══════════════
	-- weight 0.01 = ตัวละครไม่ขยับให้เห็น แต่เซิร์ฟยังนับ (วัดสด 11-01)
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
			do
				Ids[ 1 ] = PackData.Air_Hit_1.ID
				Ids[ 2 ] = PackData.Air_Hit_2.ID
				Ids[ 3 ] = PackData.Air_Hit_3.ID
			end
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
		State.AnimOwner, State.Tracks = Animator, Tracks
		State.Combo = 0
		return Tracks
	end

	-- ═══════════════ blades : one swing ═══════════════
	-- อนิเมชัน -> พุ่งด้วยความเร็วจริงสั้นๆ -> Slash true -> Register ทุกเป้า -> Slash false
	-- รันใน thread แยก ; State.Swinging กันสวิงซ้อน ; คืน false ถ้าสวิงเก่าไม่จบ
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
				-- ไคลเอนต์แท้ส่ง Slash false ~0.6 วิหลังปล่อยเมาส์ ; จบก่อนสวิงถัดไปเสมอ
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

	-- ═══════════════ spears : free parts on the arms ═══════════════
	-- Result.Best = เลขสูงสุดที่ว่าง, Result.Count = จำนวนว่าง,
	-- Result.Used = เลขต่ำสุดที่ Used แล้ว, Result.HasRig = มี rig ไหม (คี่ซ้าย คู่ขวา)
	function AttackManager.SpearFree(Character)
		local Result = {}
		do
			Result.Best = nil
			Result.Count = 0
			Result.Used = nil
			Result.HasRig = false
		end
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

	-- ═══════════════ spears : one shot ═══════════════
	-- S_Fire(ชื่อหอก) ต้องได้ true -> S_Explode(ตำแหน่ง, Time_Difference) สูงสุด 9 ลูกในเฟรมเดียว
	-- จุดระเบิดห่างจากตัวเรา >= 150 เสมอ (Glass Cannon โดนระเบิดตัวเองตายทันที)
	-- บอส = จุดอ่อน x Config.SpearBossBlasts ; InfiniteSpear = โหมดทดลองยิงพาร์ตที่ Used แล้ว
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
			-- S_Fire ติดกันเร็วกว่า ~1 วิ เซิร์ฟคืน nil อยู่แล้ว = ไม่นับเป็นการปฏิเสธที่แท้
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

	-- ═══════════════ pick the weapon and fire ═══════════════

	function AttackManager.Attack(Root, Targets, AimPart, BossPart)
		if not Root or not AimPart then return false end
		local LocalPlayer = Dependencies.LocalPlayer
		local Weapon = LocalPlayer and LocalPlayer:GetAttribute("Weapon")
		if not Weapon and type(State.SlotData) == "table" then Weapon = State.SlotData.Weapon end
		if Weapon == "Spears" then return AttackManager.Spear(Root, Targets, BossPart) end
		return AttackManager.Swing(Root, Targets, AimPart)
	end

	-- ═══════════════ extra targets : MultiHit / TailFix ═══════════════
	-- TailFix = เอาตัวที่เซิร์ฟนับฮิตน้อยสุดก่อน ทุกตัวตายพร้อมกันตอนท้าย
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
				do
					Entry.Nape = Nape
					Entry.Hits = State.Hits[ TitanModel ] or 0
					Entry.Index = Index
				end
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

	-- ═══════════════ timing helpers ═══════════════

	-- SwingSync : เซิร์ฟเพิ่งนับสวิง = สวิงใหม่ถูกทิ้ง ไม่ต้องยิง (ใช้กับดาบเท่านั้น)
	function AttackManager.SyncOk(Now)
		if Config.SwingSync == false then return true end
		return ((Now or os.clock()) - (State.Ack or 0)) >= (tonumber(Config.SwingSyncHold) or HIDDEN_SETTINGS.DEFAULT_SWING_SYNC_HOLD)
	end

	function AttackManager.SwingPeriod()
		return math.max(HIDDEN_SETTINGS.MIN_SWING_PERIOD, tonumber(Config.SwingPeriod) or HIDDEN_SETTINGS.DEFAULT_SWING_PERIOD)
	end

	-- ตำแหน่งลอยตอนตี : หอกลอยเหนือจุดระเบิด (+80 ตอนตีจุดอ่อนบอส)
	function AttackManager.SpearHoverPos(PartPosition, IsBossWeakPoint)
		local Hover = math.clamp(tonumber(Config.SpearHover) or HIDDEN_SETTINGS.DEFAULT_SPEAR_HOVER, HIDDEN_SETTINGS.MIN_SPEAR_HOVER, HIDDEN_SETTINGS.MAX_SPEAR_HOVER)
		local Offset = IsBossWeakPoint and HIDDEN_SETTINGS.BOSS_WEAKPOINT_OFFSET or 0
		return PartPosition + Vector3.new(0, Hover + Offset, 0)
	end

	-- ═══════════════ refill ═══════════════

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

			-- สถานีจริงอยู่ Unclimbable.Camps.Camp.GasTanks.Refill ; ด่าน Skirmish บางทีไม่มีเลย = คืน nil
			local Camps = Unclimbable:FindFirstChild("Camps")
			if Camps then
				local Refill = FindGasTanksRefill(Camps)
				if Refill then return Refill end
			end

			local Found = Unclimbable:FindFirstChild("Refill", true)
			if Found then return Found end
		end

		-- ใต้ Unclimbable ไม่มี : ลอง Climbable แล้วค่อยกวาดทั้ง workspace
		local Climbable = workspace:FindFirstChild("Climbable")
		local FromClimbable = FindGasTanksRefill(Climbable)
		if FromClimbable then return FromClimbable end
		local ClimbableRefill = Climbable and Climbable:FindFirstChild("Refill", true)
		if ClimbableRefill then return ClimbableRefill end
		return workspace:FindFirstChild("Refill", true)
	end

	local CachedPart, CachedAt = nil, 0
	local function GetCachedRefillPart()
		if CachedPart and CachedPart.Parent and (os.clock() - CachedAt) < HIDDEN_SETTINGS.REFILL_CACHE_SECONDS then
			return CachedPart
		end
		CachedPart = GetRefillPart()
		CachedAt = os.clock()
		return CachedPart
	end

	-- ไปยืนห่างถัง 6 studs + firetouchinterest + Reload(ถัง) ; คืน true = Refills ลดจริง
	-- ระหว่างทริป ลูปฟาร์มควรยึดตัวไว้ที่ State.TripCFrame (ไม่งั้นตัวถูกดึงกลับไปตีแล้วเติมไม่ติด)
	function AttackManager.RefillTrip(RefillPart, Done, What)
		if type(Done) ~= "function" then Done = function() return false end end
		-- กำลังหลบ Roar = รอก่อน (ถังอาจอยู่ใกล้บอส)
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

	-- ═══════════════ weapon HUD ═══════════════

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

	-- ═══════════════ reload / swap set ═══════════════

	local function HandleBladeReload(CanRefill)
		local LocalPlayer = Dependencies.LocalPlayer
		local Character = LocalPlayer and LocalPlayer.Character
		local Rig = Character and LocalPlayer and Character:FindFirstChild(`Rig_{LocalPlayer.Name}`)
		local Current = GetBladeCount() or 0
		local Broken = Rig and IsBladeBroken(Rig)
		local SegmentsLeft = Rig and BladeSegmentsLeft(Rig) or HIDDEN_SETTINGS.MAX_BLADE_SEGMENTS
		-- เติมเฉพาะตอนชุดหมดจริง (0/3) หรือสลับชุดไม่ติด 2 ครั้ง ; ชุดที่เหลือให้บล็อกสลับข้างล่างใช้ก่อน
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
			-- ไม่มีถังในแมพ : ยิงเปล่าครั้งเดียว ไม่ติดใน 3 วิ = พักแล้วสลับชุดแทน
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
		-- สลับชุดเมื่อทุกท่อนหัก + ยังมีชุดเหลือ : เว้น 6 วิหลังเติม กันสลับซ้อนตอนเพิ่งเติม
		if not (Broken and Current > 0 and (os.clock() - State.LastRefillTime) > 6) then return end
		State.IsReloading = true
		State.LastReloadTime = os.clock()
		if os.clock() - (State.SwapLogAt or 0) > 20 then
			State.SwapLogAt = os.clock()
			Log(`blade: swap set ({Current} left)`)
		end
		if Dependencies.GetRemote then pcall(function() Dependencies.GetRemote:InvokeServer("Blades", "Reload") end) end
		task.delay(0.5, function() State.IsReloading = false end)
		-- 1.5 วิแล้วดาบยังหักหมด = สลับไม่ติด ; 2 ครั้ง = ไปเติมที่ถังแทน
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
		-- นับพาร์ตหอกที่ยังว่างบนแขนเอง (attr/ป้าย HUD ไม่ตรงกับพาร์ตว่าง) ; ไม่มี rig = ไม่ตัดสิน
		local LocalPlayer = Dependencies.LocalPlayer
		local FreeInfo = AttackManager.SpearFree(LocalPlayer and LocalPlayer.Character)
		if not FreeInfo.HasRig then return end
		-- InfiniteSpear ทดลอง : ยังไม่โดนปฏิเสธครบ = ปล่อยให้ลูปฟาร์มลองยิงก่อน ไม่บินไปถัง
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

		-- เติมไม่ติด (Refills ไม่ลด / หมด) = พัก 20 วิ ให้บล็อกสลับชุดทำงานแทน
		local CanRefill = (AttackManager.RefillsLeft() or 1) > 0 and (os.clock() - (State.RefillFailAt or 0)) > 20
		if WeaponType == "Blades" then
			HandleBladeReload(CanRefill)
		elseif WeaponType == "Spears" then
			HandleSpearReload(CanRefill)
		end
	end

	-- ═══════════════ reload loop ═══════════════

	function AttackManager.Start()
		if State.LoopRunning then return end
		State.LoopRunning = true
		task.spawn(function()
			while State.LoopRunning do
				pcall(AttackManager.HandleWeaponReload)
				task.wait(0.5)
			end
		end)
	end

	function AttackManager.Stop()
		State.LoopRunning = false
	end

	-- ═══════════════ server signals ═══════════════
	-- Damage_Check = เซิร์ฟนับสวิง (SwingSync) ; Effects/Hit = จำนวนฮิตต่อไททัน (TailFix)
	-- Client 202/206/307/404 = บอสจะ Roar -> ไปจอดห่าง (900,400) 9 วิ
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

	-- หลุดตอนโดนไททันจับ : ซ่อนปุ่มแล้วยิง Slash_Escape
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

	-- ระหว่างหลบ Roar ลูปฟาร์มควรยึดตัวไว้ที่ตำแหน่งนี้
	function AttackManager.DodgeCFrame()
		if os.clock() >= (State.DodgeUntil or 0) then return nil end
		local From = State.DodgeFrom
		if not (From and From.Parent) then return nil end
		return CFrame.new(From.Position + HIDDEN_SETTINGS.ROAR_OFFSET)
	end

	-- ระหว่างทริปเติม ลูปฟาร์มควรยึดตัวไว้ที่ตำแหน่งนี้
	function AttackManager.TripCFrame()
		return State.TripCFrame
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

return Module

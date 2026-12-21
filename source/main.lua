repeat
    task.wait(0.1)
until game:IsLoaded() and game:GetService('Players') and game:GetService('Players').LocalPlayer

repeat
    task.wait(0.1)
until getactors and getactors()[1]

local _ENV = (getgenv or getrenv or getfenv)()

local Owner = "vita8it"
local Respoitory = "Novel"

local WAIT_FOR_LOAD = 0

local Module, Utils = {}, {}
local Cached, Configs = {}, {
    ['Multiple'] = 7,
    ['Performance'] = {
        White = false,
    },
    ['Skills Tree'] = false,
    ['Stucking'] = {  -- AFK CHECK / MINs
        Lobby = 1, Mission = 2
    },
    ['Rounds'] = 6, -- เล่นกี่ครั้งแล้วออกไปอัพของใน Lobby
    ['Prestige'] = {
        { 
            Gold = 3000000,
            Boost = "Gold Boost",
        },
        { 
            Gold = 3000000,
            Boost = "Gold Boost"
        },
        { 
            Gold = 3000000,
            Boost = "Gold Boost"
        },
        {
            Gold = 750 * 1000000,
            Boost = "Gold Boost" 
        },
        { 
            Gold = 1000 * 1000000,
            Boost = "Gold Boost"
        },
    },
    ['Thunder Spear'] = {
        Value = true,
        Prestige = 1,
        AFK_CHECK = 7,
    },
    ['Stage'] = {
        Map = 'Chapel',
        Objective = 'Skirmish',
        Difficulty = 'Hardest',
    },
    ['Wave Farming'] = {
        Value = false,
        Max = 90,
        Map = 'Trost',
    },
    ['Booster'] = {
        Value = true,
        JoinBoostedMap = true,
        Modifiers = {
            "No Perks",
            "No Skills",
            "No Memories",
            "Nightmare",
            "Oddball",
            "Injury Prone",
            "Chronic Injuries",
            "Fog",
            "Time Trial",
            "Fatigue",
            "Evolution"
        },
        Types = "Gold,XP"
    }
}

local VirtualInputManager = game:GetService('VirtualInputManager')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local CollectionService = game:GetService('CollectionService')
local TeleportService = game:GetService('TeleportService')
local TweenService = game:GetService('TweenService')
local HttpService = game:GetService('HttpService')
local RunService = game:GetService('RunService')
local StarterGui = game:GetService('StarterGui')
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService('Lighting')
local Players = game:GetService('Players')

local Modules = ReplicatedStorage:WaitForChild('Modules')
local Assets = ReplicatedStorage:WaitForChild('Assets')

local Storage = Modules:WaitForChild("Storage")
local Remotes = Assets:WaitForChild('Remotes')

local Values = require(Storage:WaitForChild("Values"))
local Items = require(Storage:WaitForChild("Items"))

local Render = RunService.RenderStepped
local Heartbeat = RunService.Heartbeat
local Stepped = RunService.Stepped

local PlaceId = game.PlaceId
local GameId = game.GameId

local Player = Players.LocalPlayer
local PlayerGui = Player.PlayerGui

local TitanTarget = Instance.new('ObjectValue') do
    TitanTarget.Name = "NVL_TARGET"
    TitanTarget.Value = nil
end

local Encoded = HttpService:JSONEncode(Configs) do
    workspace:SetAttribute('JSON_CONFIGS', Encoded)
end

function Module:Import(Path)
    local Github = 'https://raw.githubusercontent.com/%s'
    local Direct = `{Owner}/{Respoitory}/main/{Path}.luau`

    local Formater = Github:format(Direct)
    local Success, Result = pcall(function()
        return game:HttpGet(Formater)
    end)

    return loadstring(Result)
end 

function Module:Get( ... )
    return Remotes.GET:InvokeServer( ... )
end

function Module:Post( ... )
    return Remotes.POST:FireServer( ... )
end

Utils.Maids = (function()
    local Maids = {}

    local Connections = _ENV.Connections or {} do
        _ENV.Connections = Connections

        for i = 1, #Connections do
            Connections[i]:Disconnect()
        end

        table.clear(Connections)
    end

    function Maids:GiveTask(Signal, Action)
        local Connection = Signal:Connect(Action)
        table.insert(Connections, Connection) do
            return Connection 
        end
    end

    return Maids
end)()

Utils.TaskManager = (function()
    local TaskManager = {} do
        TaskManager.Tick = tick()
        TaskManager.Theards = {}
    end

    function TaskManager:NewTask(Flag, Function, Interval)
        self.Theards[ Flag ] = task.spawn(function()
            while _ENV.Tick == self.Tick do
                task.wait(Interval or 0.1)

                if _ENV.Tick ~= self.Tick then break end
                if Function then Function() end
            end

            self.Theards[ Flag ] = nil
        end)
    end

    function TaskManager:Register(Flag, Function, Interval)
        self.Theards[ Flag ] = { 
            Function = Function,
            Interval = Interval
        }
    end

    function TaskManager:RunTask()
        for Flag, Task in self.Theards do
            self:NewTask(Flag, Task.Function, Task.Interval)
        end
    end

    _ENV.Tick = TaskManager.Tick
    return TaskManager
end)()

Module.GameInfo = (function()
    local GameInfo = {
        MatchPlaceIds = {},
        CharacterPlaceIds = {},
        MissionLobbyPlaceIds = {},
    }

    local Interface = Modules:WaitForChild("User Interface")
    local LoadingScreen = require(Interface.Loading_Screen)

    function GameInfo:GetData()
        local Data, SlotData = Module:Get("Data", "Copy")

        if type(Data) == "table" then
            return Data, SlotData
        end

        return nil
    end

    function GameInfo:GetMapName(Data)
        if type(Data) ~= "table" then
            return nil
        end

        if type(Data.Map) == "string" then
            return Data.Map
        end

        if type(Data.Map) == "table" then
            if type(Data.Map.Name) == "string" then
                return Data.Map.Name
            end

            if type(Data.Map.Map) == "string" then
                return Data.Map.Map
            end
        end

        return nil
    end

    function GameInfo:IsCharacterSelection(Data)
        if self.CharacterPlaceIds[ PlaceId ] == true then
            return true
        end

        if type(Data) ~= "table" then
            Data = self:GetData()
        end

        if type(Data) ~= "table" then
            return false
        end

        local MapName = self:GetMapName(Data)

        return MapName == "Customisation" or MapName == "Menu"
    end

    function GameInfo:IsMissionLobby(Data)
        if self.MissionLobbyPlaceIds[ PlaceId ] == true then
            return true
        end

        if type(Data) ~= "table" then
            Data = self:GetData()
        end

        if type(Data) ~= "table" then
            return false
        end

        local MapName = self:GetMapName(Data)

        return MapName == "Lobby"
    end

    for Name, MapInfo in LoadingScreen.Maps do
        if type(MapInfo) == "table" and type(MapInfo.Place_ID) == "number" then
            if Name == "Customisation" or Name == "Menu" then
                GameInfo.CharacterPlaceIds[ MapInfo.Place_ID ] = true
            elseif Name == "Lobby" then
                GameInfo.MissionLobbyPlaceIds[ MapInfo.Place_ID ] = true
            elseif MapInfo.Selection == true then
                GameInfo.MatchPlaceIds[ MapInfo.Place_ID ] = Name
            end
        end
    end

    if not GameInfo:IsMissionLobby() and not GameInfo:IsCharacterSelection() then
        task.delay(Configs.Stucking.Mission * 60, function()
            if not Cached.ForcePlayed then
                TeleportService:Teleport(14916516914, Player) 
            end
        end)

        task.delay(Configs["Thunder Spear"].AFK_CHECK * 60, function()
            TeleportService:Teleport(14916516914, Player) 
        end)
    else
        task.delay(Configs.Stucking.Lobby * 60, function()
            TeleportService:Teleport(14916516914, Player)
        end)
    end

    return GameInfo
end)()

Module.EnemiesModule = (function()
    local EnemiesModule = {}

    function EnemiesModule:IsAlive(Model)
        local Humanoid = Model:FindFirstChildOfClass('Humanoid')
        if not Humanoid then return end

        return Humanoid.Health > 0
    end

    function EnemiesModule:GetClosest()
        local Titans = workspace:FindFirstChild('Titans')
        if not Titans then return end

        local BestTitan, BestScore, BestDistance = nil, -1, math.huge

        for _, Titan in Titans:GetChildren() do
            if self:IsAlive(Titan) then
                local TitanPos = Titan:GetPivot().Position
                local NeighborCount = 0

                for _, Other in Titans:GetChildren() do
                    if Other ~= Titan and self:IsAlive(Other) then
                        local Dist = (Other:GetPivot().Position - TitanPos).Magnitude
                        if Dist <= 500 then
                            NeighborCount += 1
                        end
                    end
                end

                local Magnitude = Player:DistanceFromCharacter(TitanPos)
                if NeighborCount > BestScore or (NeighborCount == BestScore and Magnitude < BestDistance) then
                    BestTitan, BestScore, BestDistance = Titan, NeighborCount, Magnitude
                end
            end
        end

        return BestTitan, BestDistance
    end

    return EnemiesModule
end)()

Module.MissionManager = (function()
    local MissionManager = {} do
        MissionManager.Cooldown = 5
        MissionManager.IsModifed = false
        MissionManager.LastJoin = 0
        MissionManager.LastData = {
            Name = "Chapel",
            Difficulty = "Normal", -- Easy
            Type = "Missions",
            Objective = "Skirmish",
        }
    end

    function MissionManager:Modify()
        if self.IsModifed then return end

        for _, Modifier in Configs.Booster.Modifiers do
            task.spawn(function()
                Module:Get("S_Missions", "Modify", Modifier)
            end)
        end

        self.IsModifed = true
    end

    function MissionManager:GetGrade()
        local Data, SlotData = Module:Get("Data", "Copy")
        if type(Data) ~= "table" then return nil end
        local Slot = SlotData
        if type(Slot) ~= "table" or not Slot.Progression then
            local Slots = Data.Slots
            if type(Slots) ~= "table" then return nil end
            local Current = Data.Current_Slot
            if Current ~= nil and Slots[Current] ~= nil then
                Slot = Slots[Current]
            else
                for _, Value in Slots do
                    if type(Value) == "table" then
                        Slot = Value
                        break
                    end
                end
            end
        end
        if type(Slot) ~= "table" then return nil end
        local Weapon = Player:GetAttribute("Weapon") or Slot.Weapon or "Blades"
        local Upgrades = type(Slot.Upgrades) == "table" and Slot.Upgrades[Weapon]
        if type(Upgrades) ~= "table" then return nil end
        local Sum, Count = 0, 0
        for _, Value in Upgrades do
            Sum += tonumber(Value) or 0
            Count += 1
        end
        if Count == 0 then return nil end
        return math.floor(Sum / Count)
    end

    function MissionManager:BestDifficulty()
        local Grade = self:GetGrade()
        if Grade == nil then
            return workspace:GetAttribute("MissionLevel") or "Easy"
        end
        for _, Entry in { { "Aberrant", 12 }, { "Severe", 9 }, { "Hard", 5 }, { "Normal", 2 }, { "Easy", 0 } } do
            if Grade >= Entry[2] then return Entry[1] end
        end
        return "Easy"
    end

    function MissionManager:Join(Mission)
        if tick() - self.LastJoin < self.Cooldown then
            return false
        end

        local Stage = Configs.Stage or {}
        local LastData = self.LastData do
            LastData.Name = Mission or Stage.Map or LastData.Name
            LastData.Objective = Stage.Objective or LastData.Objective
            local Wanted = Stage.Difficulty or "Hardest"
            if Wanted == "Hardest" then
                LastData.Difficulty = self:BestDifficulty()
            else
                LastData.Difficulty = Wanted
            end
        end

        Module:Get("S_Missions", "Create", LastData)

        self.LastJoin = tick()
        self.LastData = LastData

        task.wait(1) self:Modify() task.wait(1)
        Module:Get("S_Missions", "Start")
    end

    function MissionManager:JoinWave()
        if tick() - self.LastJoin < self.Cooldown then
            return false
        end

        local WaveCfg = Configs["Wave Farming"] or {}
        Module:Get("S_Missions", "Create", {
            Difficulty = "Easy",
            Type = "Waves",
            Objective = "Waves",
            Name = WaveCfg.Map or "Trost",
        })

        self.LastJoin = tick()
        task.wait(1)
        Module:Get("S_Missions", "Start")
        return true
    end

    function MissionManager:IsWaveMode()
        return workspace:FindFirstChild("Unclimbable") ~= nil
            and workspace.Unclimbable:FindFirstChild("Objective") ~= nil
            and workspace.Unclimbable.Objective:FindFirstChild("Waves") ~= nil
    end

    function MissionManager:JoinCustom(Data, Modifys)
        if tick() - self.LastJoin < self.Cooldown then
            return false
        end

        Module:Get("S_Missions", "Create", Data)

        self.LastJoin = tick()
        task.wait(1)

        for _, Modifier in Modifys do
            task.spawn(function()
                Module:Get("S_Missions", "Modify", Modifier)
            end)
        end

        task.wait(1)
        Module:Get("S_Missions", "Start")
    end

    function MissionManager:IsEnded()
        local Interface = PlayerGui:FindFirstChild('Interface')
        if not Interface then return end

        local Rewards = Interface:FindFirstChild('Rewards')
        if not Rewards then return end

        return Rewards.Visible
    end

    function MissionManager:Click(Button)
        local Connections = getconnections(Button.MouseButton1Click)

        for _, Function in Connections do
            if Function.Fire then Function:Fire() end
        end
    end

    function MissionManager:Retry()
        local Interface = PlayerGui:FindFirstChild('Interface')
        if not Interface then return end

        local Retry = Interface:FindFirstChild('Retry', true)
        if not Retry then return end

        MissionManager:Click(Retry)
    end

    function MissionManager:Leave()
        local Interface = PlayerGui:FindFirstChild('Interface')
        if not Interface then return end

        local Leave = Interface:FindFirstChild('Leave_2', true)
        if not Leave then return end

        MissionManager:Click(Leave)
    end

    return MissionManager
end)()

Module.LerpService = (function()
    local Maids = Utils.Maids

    local LerpService = {} do
        LerpService.IsRunning = false
        LerpService.LastTarget = nil
        LerpService.LastVelocity = 0
    end

    function LerpService.new(Target)
        LerpService.IsRunning = true
        LerpService.LastTarget = Target
    end

    function LerpService:Stop()
        LerpService.IsRunning = false
        LerpService.LastTarget = nil
        LerpService.LastDelta = 0
    end

    Maids:GiveTask(Heartbeat, function(Delta)
        if not LerpService.LastTarget then return end
        if not LerpService.IsRunning then return end
        if not Player.Character then return end

        local PrimaryPart = Player.Character:FindFirstChild('HumanoidRootPart')
        if not PrimaryPart then return end

        PrimaryPart.CFrame = LerpService.LastTarget
    end)

    return LerpService
end)()

Module.GoodNotes = (function()
    local GoodNotes = {} do
        GoodNotes.Folder = ".goodnotes" 
    end

    if not isfolder(GoodNotes.Folder) then
        makefolder(GoodNotes.Folder)
    end

    function GoodNotes:Write(FileName, Text)
        local Path = self.Folder .. "/" .. FileName
        return writefile(Path, tostring(Text))
    end

    function GoodNotes:Read(FileName)
        local Path = self.Folder .. "/" .. FileName

        if not isfile(Path) then
            return nil
        end

        return readfile(Path)
    end

    function GoodNotes:Exists(FileName)
        return isfile(self.Folder .. "/" .. FileName)
    end

    function GoodNotes:Delete(FileName)
        local Path = self.Folder .. "/" .. FileName

        if not isfile(Path) then
            return false
        end

        delfile(Path);return true
    end

    return GoodNotes
end)()


Module.PlayerManager = (function()
    local PlayerManager = {}

    local EnemiesModule = Module.EnemiesModule
    local HitsManager = Module.HitsManager
    local LerpService = Module.LerpService
    local Maids = Utils.Maids

    function PlayerManager:IsAlive()
        return Player.Character and Player.Character:FindFirstChildOfClass('Humanoid') and Player.Character.Humanoid.Health > 0
    end

    function PlayerManager:Teleport(Target, Velocity)
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Q, false, game)

        if not self:IsAlive() then
            return false
        end

        if typeof(Target) == 'Vector3' then
            Target = CFrame.new(Target)
        end

        PlayerManager:Noclip()
        LerpService.new(Target, Velocity)
        return true
    end

    function PlayerManager:Noclip()
        if not Player.Character then return end

        for _, BasePart in Player.Character:GetChildren() do
            if BasePart:IsA("BasePart") and BasePart.CanCollide then
                BasePart.CanCollide = false
            end
        end
    end

    Maids:GiveTask(Remotes.POST.OnClientEvent, function( ... )
        local Type, Event = ...

        if Type == "Titans" and Event == "Grab_Event" then
            Module:Post("Attacks", "Slash_Escape")
        end
    end)

    return PlayerManager
end)()


Module.AttackManager = (function()
    local AttackManager = {}
    AttackManager.State = {
        Swinging = false,
        Ack = 0,
        Acked = 0,
        Hits = setmetatable({}, { __mode = "k" }),
        VelUntil = 0,
        VelVec = Vector3.zero,
        Inf = { Rejects = 0, Dead = false, Ok = 0, LastTry = 0 },
        SwapFails = 0,
        IsReloading = false,
        LastReload = 0,
        LastRefill = 0,
        RefillFailAt = 0,
        LastAttack = 0,
        TripCFrame = nil,
        DodgeFrom = nil,
        DodgeUntil = 0,
        WaveEmptySince = nil,
        WaveLastTry = 0,
        LeaveFiredAt = 0,
        WaveLabel = nil,
        WaveScanAt = 0,
    }

    local Settings = {
        HitSpeed = 400,
        SwingPeriod = 0.85,
        SwingSyncHold = 0.9,
        MultiHitCount = 20,
        SpearHover = 165,
        SpearBossBlasts = 9,
        InfiniteSpear = false,
        AttackRange = 300,
        HeightOffset = 170,
    }

    function AttackManager:BladeSegmentsLeft(Rig)
        local LeftHand = Rig and Rig:FindFirstChild("LeftHand")
        local RightHand = Rig and Rig:FindFirstChild("RightHand")
        if not LeftHand or not RightHand then return 7 end
        local Count = 0
        for Index = 1, 7 do
            local Left = LeftHand:FindFirstChild(`Blade_{Index}`)
            local Right = RightHand:FindFirstChild(`Blade_{Index}`)
            if Left and Right and Left:GetAttribute("Broken") == nil then Count += 1 end
        end
        return Count
    end

    function AttackManager:IsBladeBroken(Rig)
        if not (Rig and Rig:FindFirstChild("LeftHand")) then return false end
        return self:BladeSegmentsLeft(Rig) == 0
    end

    function AttackManager:RigNow()
        local Character = Player.Character
        return Character and Character:FindFirstChild("Rig_" .. Player.Name) or nil
    end

    function AttackManager:SwingTracks(Character)
        local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
        local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
        if not Animator then return nil end
        if self.State.AnimOwner == Animator and self.State.Tracks then return self.State.Tracks end
        local Ids = { 14518648320, 14518651360, 14518654101 }
        local Tracks = {}
        for _, Id in Ids do
            local Animation = Instance.new("Animation")
            Animation.AnimationId = `rbxassetid://{Id}`
            local Ok, Track = pcall(function() return Animator:LoadAnimation(Animation) end)
            if Ok and Track then
                Track.Priority = Enum.AnimationPriority.Action4
                table.insert(Tracks, Track)
            end
        end
        if #Tracks == 0 then return nil end
        self.State.AnimOwner = Animator
        self.State.Tracks = Tracks
        self.State.Combo = 0
        return Tracks
    end

    function AttackManager:Swing(Root, Targets, AimPart)
        if self.State.Swinging or not Root or not AimPart then return false end
        self.State.Swinging = true
        task.spawn(function()
            local HeartbeatConn, Track
            pcall(function()
                local Character = Player.Character
                local Tracks = Character and self:SwingTracks(Character)
                if Tracks then
                    self.State.Combo = (self.State.Combo or 0) % #Tracks + 1
                    Track = Tracks[self.State.Combo]
                    Track:Play(0.1, 0.01, 0.65)
                end
                local Direction = AimPart.Position - Root.Position
                if Direction.Magnitude > 0 then
                    self.State.VelVec = Direction.Unit * Settings.HitSpeed
                else
                    self.State.VelVec = Vector3.zero
                end
                self.State.VelUntil = os.clock() + 0.3
                HeartbeatConn = Heartbeat:Connect(function()
                    if os.clock() < self.State.VelUntil and Root.Parent then
                        Root.AssemblyLinearVelocity = self.State.VelVec
                    end
                end)
                task.wait(0.1)
                Module:Post("Attacks", "Slash", true)
                task.wait(0.03)
                for _, Nape in Targets do
                    if Nape and Nape.Parent then
                        Module:Post("Hitboxes", "Register", Nape, 0.08 + math.random() * 0.05)
                    end
                end
                task.wait(0.12)
                self.State.VelUntil = 0
                task.wait(0.35)
                Module:Post("Attacks", "Slash", false)
            end)
            if HeartbeatConn then HeartbeatConn:Disconnect() end
            if Track then pcall(function() Track:Stop(0.2) end) end
            self.State.VelUntil = 0
            self.State.Swinging = false
        end)
        return true
    end

    function AttackManager:SpearFree(Character)
        local Result = { Best = nil, Count = 0, Used = nil, HasRig = false }
        local Rig = Character and Character:FindFirstChild("Rig_" .. Player.Name)
        if not Rig then return Result end
        Result.HasRig = true
        for _, Side in { "LeftLowerArm", "RightLowerArm" } do
            local Arm = Rig:FindFirstChild(Side)
            local Spears = Arm and Arm:FindFirstChild("Spears")
            if not Spears then continue end
            for _, Part in Spears:GetChildren() do
                local Index = tonumber(Part.Name)
                if not Index then continue end
                if Part:GetAttribute("Used") == nil then
                    Result.Count += 1
                    if not Result.Best or Index > Result.Best then Result.Best = Index end
                elseif not Result.Used or Index < Result.Used then
                    Result.Used = Index
                end
            end
        end
        return Result
    end

    function AttackManager:Spear(Root, Targets, BossPart)
        if self.State.Swinging or not Root then return false end
        local Free = self:SpearFree(Root.Parent)
        local Pick = Free.Best
        local Infinite = false
        if not Pick then
            local Inf = self.State.Inf
            if not Settings.InfiniteSpear or Inf.Dead or not Free.HasRig then return false end
            if os.clock() - Inf.LastTry < 1.2 then return false end
            Inf.LastTry = os.clock()
            Pick = Free.Used or 1
            Infinite = true
        end
        self.State.Swinging = true
        task.spawn(function()
            pcall(function()
                local Fired = Module:Get("Spears", "S_Fire", tostring(Pick)) == true
                if Infinite then
                    local Inf = self.State.Inf
                    if Fired then
                        Inf.Rejects = 0
                        Inf.Ok += 1
                    else
                        Inf.Rejects += 1
                        if Inf.Rejects >= 3 then Inf.Dead = true end
                        return
                    end
                elseif not Fired then
                    return
                end
                local Blasts, Seen = {}, {}
                local function Add(Part, Times)
                    if not (Part and Part.Parent) then return end
                    Times = math.max(1, math.min(tonumber(Times) or 1, 9))
                    local Delta = Part.Position - Root.Position
                    local Position = Part.Position
                    if Delta.Magnitude < 150 then
                        if Delta.Magnitude < 1 then return end
                        Position = Root.Position + Delta.Unit * 150
                    end
                    for _ = 1, Times do table.insert(Blasts, Position) end
                end
                if BossPart then
                    Add(BossPart, Settings.SpearBossBlasts)
                    local Model = BossPart.Parent and BossPart.Parent.Parent and BossPart.Parent.Parent.Parent
                    if Model then Seen[Model] = true end
                end
                for _, Target in Targets do
                    local Model = Target and Target.Parent and Target.Parent.Parent and Target.Parent.Parent.Parent
                    if Model and not Seen[Model] then
                        Seen[Model] = true
                        Add(Target, 1)
                    end
                end
                local TimeDiff = 0.3 + math.random() * 0.3
                for Index = 1, math.min(#Blasts, 9) do
                    Module:Post("Spears", "S_Explode", Blasts[Index], TimeDiff)
                end
            end)
            task.wait(0.2)
            self.State.Swinging = false
        end)
        return true
    end

    function AttackManager:SyncOk()
        return (os.clock() - self.State.Ack) >= Settings.SwingSyncHold
    end

    function AttackManager:NapeOf(Model)
        if not Model then return nil end
        local Hit = Model:FindFirstChild("Hitboxes") and Model.Hitboxes:FindFirstChild("Hit")
        return Hit and Hit:FindFirstChild("Nape") or nil
    end

    function AttackManager:AllNapes()
        local List = {}
        local Titans = workspace:FindFirstChild("Titans")
        if not Titans then return List end
        for _, Titan in Titans:GetChildren() do
            if Titan:GetAttribute("Killed") or Titan:GetAttribute("Dead") then continue end
            local Nape = self:NapeOf(Titan)
            if Nape then table.insert(List, Nape) end
        end
        return List
    end

    function AttackManager:AttackAt(Model)
        local Character = Player.Character
        local Root = Character and Character:FindFirstChild("HumanoidRootPart")
        local Nape = self:NapeOf(Model)
        if not Root or not Nape then return false end
        local Weapon = Player:GetAttribute("Weapon") or "Blades"
        local Targets = { Nape }
        local All = self:AllNapes()
        if #All > 1 then
            local Count = 1
            for _, Other in All do
                if Count >= Settings.MultiHitCount then break end
                if Other ~= Nape and Other.Parent then
                    local OtherModel = Other.Parent.Parent.Parent
                    if OtherModel and not OtherModel:GetAttribute("Dead") then
                        table.insert(Targets, Other)
                        Count += 1
                    end
                end
            end
        end
        local BossNames = { Attack_Titan = true, Armored_Titan = true, Female_Titan = true, Colossal_Titan = true }
        local IsBoss = BossNames[Model.Name] == true
        local Cooldown = Weapon == "Blades" and Settings.SwingPeriod or 1
        if Weapon == "Blades" and not self:SyncOk() then return false end
        if (os.clock() - self.State.LastAttack) < Cooldown then return false end
        self.State.LastAttack = os.clock()
        local Ok
        if Weapon == "Spears" then
            Ok = self:Spear(Root, Targets, IsBoss and Nape or nil)
        else
            local Rig = self:RigNow()
            if Rig and self:IsBladeBroken(Rig) then
                self.State.LastAttack = 0
                return false
            end
            Ok = self:Swing(Root, Targets, Nape)
        end
        if not Ok then self.State.LastAttack = 0 end
        return Ok
    end

    function AttackManager:GetRefillPart()
        local Unclimbable = workspace:FindFirstChild("Unclimbable")
        if Unclimbable then
            local Reloads = Unclimbable:FindFirstChild("Reloads")
            local GasTanks = Reloads and Reloads:FindFirstChild("GasTanks")
            local Refill = GasTanks and GasTanks:FindFirstChild("Refill")
            if Refill then return Refill end
            local Props = Unclimbable:FindFirstChild("Props")
            local HQ = Props and Props:FindFirstChild("HQ")
            if HQ then
                for _, Child in HQ:GetChildren() do
                    local Found = Child:FindFirstChild("Refill")
                    if Found then return Found end
                end
            end
            local Camps = Unclimbable:FindFirstChild("Camps")
            if Camps then
                for _, Descendant in Camps:GetDescendants() do
                    if Descendant.Name == "GasTanks" then
                        local Found = Descendant:FindFirstChild("Refill")
                        if Found then return Found end
                    end
                end
            end
            local AnyRefill = Unclimbable:FindFirstChild("Refill", true)
            if AnyRefill then return AnyRefill end
        end
        return workspace:FindFirstChild("Refill", true)
    end

    function AttackManager:RefillTrip(RefillPart, Done)
        local State = self.State
        while os.clock() < (State.DodgeUntil or 0) do task.wait(0.2) end
        if State.TripCFrame then return nil end
        local Before = tonumber(Player:GetAttribute("Refills"))
        local Mine
        pcall(function()
            local Position = (RefillPart.CFrame * CFrame.new(0, 0, -6)).Position
            Mine = CFrame.new(Position.X, RefillPart.Position.Y + 3, Position.Z)
            State.TripCFrame = Mine
            task.wait(1)
            local Character = Player.Character
            local Root = Character and Character:FindFirstChild("HumanoidRootPart")
            if Root and firetouchinterest then
                pcall(function()
                    firetouchinterest(Root, RefillPart, 0)
                    task.wait(0.1)
                    firetouchinterest(Root, RefillPart, 1)
                end)
            end
            Module:Post("Attacks", "Reload", RefillPart)
            local Started = os.clock()
            repeat task.wait(0.25) until os.clock() - Started > 5 or Done()
            task.wait(0.3)
        end)
        if Mine and State.TripCFrame == Mine then State.TripCFrame = nil end
        local After = tonumber(Player:GetAttribute("Refills"))
        return Before ~= nil and After ~= nil and After < Before
    end

    function AttackManager:BladeSetsLeft()
        local Interface = PlayerGui:FindFirstChild("Interface")
        local HUD = Interface and Interface:FindFirstChild("HUD")
        local Top = HUD and HUD:FindFirstChild("Main") and HUD.Main:FindFirstChild("Top")
        local Frame = Top and Top:FindFirstChild("7")
        local Blades = Frame and Frame:FindFirstChild("Blades")
        local Sets = Blades and Blades:FindFirstChild("Sets")
        return Sets and tonumber(tostring(Sets.Text):match("(%d+)")) or nil
    end

    function AttackManager:HandleReload()
        local State = self.State
        if State.IsReloading then return end
        if Module.GameInfo:IsMissionLobby() then return end
        if (os.clock() - State.LastReload) < 1 then return end
        local Rig = self:RigNow()
        if not Rig then return end
        local Weapon = Player:GetAttribute("Weapon") or "Blades"
        local CanRefill = (tonumber(Player:GetAttribute("Refills")) or 1) > 0 and (os.clock() - State.RefillFailAt) > 20
        if Weapon == "Blades" then
            local Current = self:BladeSetsLeft() or 0
            local SegLeft = self:BladeSegmentsLeft(Rig)
            local SwapStuck = State.SwapFails >= 2
            if (Current == 0 or SwapStuck) and SegLeft <= 2 and CanRefill then
                local RefillPart = self:GetRefillPart()
                if RefillPart and not State.TripCFrame then
                    State.IsReloading = true
                    State.LastReload = os.clock()
                    State.LastRefill = os.clock()
                    task.spawn(function()
                        local Ok = self:RefillTrip(RefillPart, function()
                            return (self:BladeSetsLeft() or 0) > Current
                        end)
                        if Ok then State.SwapFails = 0 end
                        if Ok == false then
                            State.RefillFailAt = os.clock()
                            State.LastRefill = 0
                        end
                        State.IsReloading = false
                    end)
                    return
                end
                if State.TripCFrame then return end
                State.IsReloading = true
                State.LastReload = os.clock()
                pcall(function() Module:Post("Attacks", "Reload") end)
                task.delay(3, function() State.IsReloading = false end)
                return
            end
            if self:IsBladeBroken(Rig) and Current > 0 and (os.clock() - State.LastRefill) > 6 then
                State.IsReloading = true
                State.LastReload = os.clock()
                pcall(function() Module:Get("Blades", "Reload") end)
                task.delay(0.5, function() State.IsReloading = false end)
                task.delay(1.5, function()
                    local LiveRig = self:RigNow()
                    if LiveRig and self:IsBladeBroken(LiveRig) then
                        State.SwapFails += 1
                    else
                        State.SwapFails = 0
                    end
                end)
            end
        elseif Weapon == "Spears" then
            local Free = self:SpearFree(Player.Character)
            if not Free.HasRig then return end
            if Free.Count == 0 and CanRefill and not State.Swinging then
                local RefillPart = self:GetRefillPart()
                if RefillPart and not State.TripCFrame then
                    State.IsReloading = true
                    State.LastReload = os.clock()
                    task.spawn(function()
                        local Ok = self:RefillTrip(RefillPart, function()
                            local LiveFree = self:SpearFree(Player.Character)
                            return LiveFree.Count >= 1
                        end)
                        if Ok == false then State.RefillFailAt = os.clock() end
                        State.IsReloading = false
                    end)
                end
            end
        end
    end

    function AttackManager:WaveStations()
        local List = {}
        local Folder = workspace:FindFirstChild("Unclimbable")
        Folder = Folder and Folder:FindFirstChild("Objective")
        Folder = Folder and Folder:FindFirstChild("Waves")
        if not Folder then return List end
        for _, Descendant in Folder:GetDescendants() do
            if Descendant.Name == "Refill" then table.insert(List, Descendant) end
        end
        return List
    end

    function AttackManager:StationPos(Station)
        if Station:IsA("BasePart") then return Station.Position end
        if Station:IsA("Model") then return Station:GetPivot().Position end
        local Part = Station:FindFirstChildWhichIsA("BasePart", true)
        return Part and Part.Position or nil
    end

    function AttackManager:DoWaveRefill()
        local State = self.State
        local Character = Player.Character
        local Root = Character and Character:FindFirstChild("HumanoidRootPart")
        if not Root then return false end
        local Stations = self:WaveStations()
        if #Stations == 0 then return false end
        local Best, BestDist = nil, math.huge
        for _, Station in Stations do
            local Pos = self:StationPos(Station)
            if Pos then
                local Dist = (Pos - Root.Position).Magnitude
                if Dist < BestDist then
                    BestDist = Dist
                    Best = Station
                end
            end
        end
        if not Best then return false end
        local Pos = self:StationPos(Best)
        if not Pos then return false end
        local Dest = CFrame.new(Pos.X, Pos.Y + 3, Pos.Z)
        State.TripCFrame = Dest
        local function StillBroken()
            local Rig = self:RigNow()
            return Rig and (self:IsBladeBroken(Rig) or self:BladeSegmentsLeft(Rig) <= 2)
        end
        local function PressPrompt(Station)
            local Prompt = Station:FindFirstChildWhichIsA("ProximityPrompt", true)
            if not Prompt then return false end
            if fireproximityprompt and pcall(fireproximityprompt, Prompt) then return true end
            pcall(function()
                Prompt:InputHoldBegin()
                task.wait((Prompt.HoldDuration or 0) + 0.15)
                Prompt:InputHoldEnd()
            end)
            return true
        end
        local Success = false
        for Attempt = 1, 3 do
            if Attempt > 1 then task.wait(0.3) end
            local LiveRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if not LiveRoot then break end
            LiveRoot.CFrame = Dest
            task.wait(0.4)
            if Attempt == 1 then
                if not PressPrompt(Best) then
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                        task.wait(0.2)
                        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                    end)
                end
            elseif Attempt == 2 then
                pcall(function()
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                    task.wait(0.2)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                end)
            else
                pcall(function() Module:Post("Attacks", "Reload", Best) end)
            end
            local Started = os.clock()
            while (os.clock() - Started) < 5 and StillBroken() do task.wait(0.2) end
            if not StillBroken() then
                Success = true
                break
            end
        end
        if State.TripCFrame == Dest then State.TripCFrame = nil end
        return Success
    end

    function AttackManager:WaveRefillTick()
        local State = self.State
        if State.TripCFrame or State.Swinging then return end
        local Rig = self:RigNow()
        if not Rig or not self:IsBladeBroken(Rig) then
            State.WaveEmptySince = nil
            return
        end
        local SetsLeft = self:BladeSetsLeft()
        if SetsLeft ~= nil and SetsLeft > 0 then
            State.WaveEmptySince = nil
            return
        end
        if not State.WaveEmptySince then
            State.WaveEmptySince = os.clock()
            return
        end
        if (os.clock() - State.WaveEmptySince) < 3 then return end
        if (os.clock() - State.WaveLastTry) < 10 then return end
        State.WaveLastTry = os.clock()
        self:DoWaveRefill()
        State.WaveEmptySince = nil
    end

    function AttackManager:WavesCleared()
        local State = self.State
        if State.WaveLabel and State.WaveLabel.Parent then
            local Number = tonumber(tostring(State.WaveLabel.Text):lower():match("%[(%d+)%s*/"))
            if Number then return Number end
            State.WaveLabel = nil
        end
        if (os.clock() - State.WaveScanAt) < 1 then return nil end
        State.WaveScanAt = os.clock()
        for _, Descendant in PlayerGui:GetDescendants() do
            if Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") then
                local Content = tostring(Descendant.Text):lower()
                if Content:match("^waves cleared%s*%[%d+%s*/%s*%d+%]") then
                    State.WaveLabel = Descendant
                    return tonumber(Content:match("%[(%d+)%s*/"))
                end
            end
        end
        return nil
    end

    function AttackManager:WaveLeaveTick()
        local State = self.State
        local WaveCfg = Configs["Wave Farming"] or {}
        if not WaveCfg.Value then return end
        local MaxWave = tonumber(WaveCfg.Max) or 90
        local Character = Player.Character
        local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
        local IsDead = Humanoid and Humanoid.Health <= 0
        local Cleared = self:WavesCleared()
        local Reached = Cleared ~= nil and Cleared >= MaxWave
        if not IsDead and not Reached then return end
        if (os.clock() - State.LeaveFiredAt) < 15 then return end
        State.LeaveFiredAt = os.clock()
        task.spawn(function()
            pcall(function() Module:Get("Functions", "Teleport", "Lobby") end)
        end)
        task.delay(30, function()
            if Module.GameInfo:IsMissionLobby() then return end
            pcall(function() TeleportService:Teleport(14916516914, Player) end)
        end)
    end

    function AttackManager:IsShown(Label)
        if not Label or not Label.Visible then return false end
        local Current = Label
        while Current and Current ~= PlayerGui do
            if Current:IsA("GuiObject") and not Current.Visible then return false end
            Current = Current.Parent
        end
        return true
    end

    function AttackManager:FindReadyButton(TitleLabel)
        local Root = TitleLabel
        for _ = 1, 6 do
            if not Root or not Root.Parent then break end
            Root = Root.Parent
        end
        if not Root then return nil end
        for _, Descendant in Root:GetDescendants() do
            if Descendant:IsA("TextButton") then
                if self:IsShown(Descendant) and tostring(Descendant.Text):upper():find("READY", 1, true) then
                    return Descendant
                end
            end
        end
        return nil
    end

    function AttackManager:ClickButton(Button)
        local Connections = getconnections(Button.MouseButton1Click)
        for _, Function in Connections do
            if Function.Fire then Function:Fire() end
        end
        if GuiService.SelectedObject ~= Button then GuiService.SelectedObject = Button end
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    end

    function AttackManager:VoteTick(WantedTitle, LastPressAt, Presses)
        local PlayerGuiLocal = PlayerGui
        for _, Descendant in PlayerGuiLocal:GetDescendants() do
            if Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") then
                if tostring(Descendant.Text):upper():gsub("^%s+", ""):gsub("%s+$", "") == WantedTitle and self:IsShown(Descendant) then
                    if Presses >= 8 then return LastPressAt, Presses end
                    if (os.clock() - LastPressAt) < 1.5 then return LastPressAt, Presses end
                    local Button = self:FindReadyButton(Descendant)
                    if Button then
                        self:ClickButton(Button)
                        return os.clock(), Presses + 1
                    end
                    return LastPressAt, Presses
                end
            end
        end
        return LastPressAt, 0
    end

    function AttackManager:StartLoops()
        local State = self.State
        local SkipPress, SkipCount = 0, 0
        local StartPress, StartCount = 0, 0
        task.spawn(function()
            while true do
                pcall(function() self:HandleReload() end)
                task.wait(0.5)
            end
        end)
        task.spawn(function()
            while true do
                task.wait(0.4)
                if Module.MissionManager:IsWaveMode() then
                    pcall(function() self:WaveRefillTick() end)
                end
            end
        end)
        task.spawn(function()
            while true do
                task.wait(1)
                pcall(function() self:WaveLeaveTick() end)
            end
        end)
        task.spawn(function()
            while true do
                task.wait(0.5)
                local WaveCfg = Configs["Wave Farming"] or {}
                if WaveCfg.Value and Module.MissionManager:IsWaveMode() then
                    pcall(function()
                        SkipPress, SkipCount = self:VoteTick("VOTE SKIP", SkipPress, SkipCount)
                        StartPress, StartCount = self:VoteTick("VOTE START", StartPress, StartCount)
                    end)
                end
            end
        end)
        Remotes.POST.OnClientEvent:Connect(function(A1, A2, A3, A4)
            if A1 == "Zones" and A2 == "Damage_Check" then
                State.Ack = os.clock()
                State.Acked += 1
            elseif A1 == "Effects" and A2 == "Hit" and typeof(A3) == "Instance" then
                State.Hits[A3] = (State.Hits[A3] or 0) + 1
            elseif A2 == "Client" and (tostring(A1) == "202" or tostring(A1) == "206" or tostring(A1) == "307" or tostring(A1) == "404") then
                pcall(function()
                    local Titans = workspace:FindFirstChild("Titans")
                    local Boss = typeof(A4) == "Instance" and A4 or (Titans and A4 ~= nil and Titans:FindFirstChild(tostring(A4)) or nil)
                    local BossRoot = Boss and Boss:FindFirstChild("HumanoidRootPart")
                    if BossRoot then
                        State.DodgeFrom = BossRoot
                        State.DodgeUntil = os.clock() + 9
                    end
                end)
            end
        end)
    end

    function AttackManager:GetTripCFrame()
        return self.State.TripCFrame
    end

    function AttackManager:GetDodgeCFrame()
        local State = self.State
        if os.clock() >= (State.DodgeUntil or 0) then return nil end
        local From = State.DodgeFrom
        if not (From and From.Parent) then return nil end
        return CFrame.new(From.Position + Vector3.new(900, 400, 0))
    end

    return AttackManager
end)()

Module.RunFunctions = (function()
    local RunFunctions = {}

    local Settings = {} do
        Settings.Mission = "Chapel"
        Settings.Difficulty = "Easy"

        Settings.LobbyId = 14916516914
        Settings.Velocity = 2000
        Settings.Rounds = 6

        Settings.BladeUpgrades = {
            "ODM_Damage", "Crit_Damage",
            "Crit_Chance", "ODM_Speed",
            "ODM_Control", "ODM_Range",
            "ODM_Gas", "Blade_Durability"
        }

        Settings.SpearUpgrades = {
            "TS_Damage", "Crit_Damage",
            "Crit_Chance", "TS_Speed",
            "TS_Control", "TS_Range",
            "TS_Gas", "Blast_Radius"
        }
    end

    local TaskManager = Utils.TaskManager
    local Maids = Utils.Maids

    local GoodNotes = Module.GoodNotes
    local GameInfo = Module.GameInfo

    local MissionManager = Module.MissionManager
    local PlayerManager = Module.PlayerManager

    local EnemiesModule = Module.EnemiesModule
    local FileName = tostring(Player.UserId) .. ".txt"

    if not GameInfo:IsMissionLobby() then
        local LastCount = tonumber(GoodNotes:Read(FileName)) or 0
        local CurrentCount = LastCount + 1

        Cached.CurrentCount = CurrentCount
        GoodNotes:Write(FileName, tostring(CurrentCount))

        local ReturnNumber = Configs.Rounds - Cached.CurrentCount
        local Message = Instance.new('Message') do
            Message.Parent = workspace
            Message.Text = "Return Lobby in " .. tostring(ReturnNumber == 0 and "this" or ReturnNumber) .. " round."
        end
    else GoodNotes:Write(FileName, 0) end

    RunFunctions.NeedRefill = function(Fast)
        local Character = Player.Character
        if not Character then return end

        local PlayerRig = Character:FindFirstChild("Rig_" .. Player.Name)
        if not PlayerRig then return end

        local LeftHand = PlayerRig:FindFirstChild('LeftHand')
        if not LeftHand then return end

        local Blade = LeftHand:FindFirstChild('Blade_1')
        if not Blade then return end

        local HUD = PlayerGui:FindFirstChild('HUD', true)
        if not HUD then return end

        local Blades = HUD:FindFirstChild('Blades', true)
        if not Blades then return end

        local Sets = Blades:FindFirstChild('Sets')
        if not Sets then return end

        if Fast then
            return Blade.Transparency == 1 and Sets.Text == '1 / 3'
        end

        return Blade.Transparency == 1 and Sets.Text == '0 / 3'
    end

    RunFunctions.GasTanks = function()
        local Unclimbable = workspace:FindFirstChild('Unclimbable')
        if not Unclimbable then return end

        local Titans = workspace:FindFirstChild('Titans')
        if not Titans then return end

        local TitanPositions = {}

        for _, Titan in Titans:GetChildren() do
            if Titan:IsA('Model') then
                local Root = Titan.PrimaryPart or Titan:FindFirstChild('HumanoidRootPart')

                if Root then
                    table.insert(TitanPositions, Root.Position)
                end
            end
        end

        if #TitanPositions == 0 then return end

        local BestGasTank = nil
        local MaxDistance = -math.huge

        for _, GasTank in Unclimbable:GetDescendants() do
            if GasTank.Name == 'GasTanks' then
                local Position = GasTank:GetPivot().Position
                local NearestDistance = math.huge

                for _, TitanPosition in TitanPositions do
                    local Distance = (Position - TitanPosition).Magnitude
                    NearestDistance = math.min(NearestDistance, Distance)
                end

                if NearestDistance > MaxDistance then
                    MaxDistance = NearestDistance
                    BestGasTank = GasTank
                end
            end
        end

        if not BestGasTank then return end
        return BestGasTank, MaxDistance
    end

    RunFunctions.Refills = function(Type)
        local GasTanks = RunFunctions.GasTanks()
        if not GasTanks then return end

        local Refill = GasTanks:FindFirstChild('Refill')
        if not Refill then return end

        local Distance = Player:DistanceFromCharacter(Refill.Position)
        PlayerManager:Teleport(Refill.CFrame - Vector3.new(0, 30, 0))

        if Type == "Blades" then task.wait(1)
            Module:Post("Attacks", "Reload", Refill) task.wait(3)
        end
    end

    RunFunctions.OnLobby = function()
        local WaveCfg = Configs["Wave Farming"] or {}
        if WaveCfg.Value then
            return MissionManager:JoinWave()
        end

        local Weapon = Player:GetAttribute('Weapon') or "Blades"
        local Refills = Player:GetAttribute('Refills') or 0

        local Prestige = Player:GetAttribute('Prestige') or 0
        local Gold = workspace:GetAttribute('Gold') or 0

        if Prestige < 5 and Gold >= Configs.Prestige[ Prestige + 1 ].Gold then
            if workspace:GetAttribute('CanPrestige') then
                return false
            end
        end

        if Weapon == 'Blades' then
            Module:Get("S_Equipment", "Upgrade", Settings.BladeUpgrades)
        else
            Module:Get("S_Equipment", "Upgrade", Settings.SpearUpgrades)
        end

        if Configs.Booster.JoinBoostedMap then
            local BoostedMap = workspace:GetAttribute('Boosted_Mission')
            if BoostedMap then return MissionManager:Join(BoostedMap) end
        end

        return MissionManager:Join()
    end

    RunFunctions.KillEnemies = function(Fast)
        local Weapon = Player:GetAttribute('Weapon') or "Blades"
        local Refills = Player:GetAttribute('Refills') or 0

        local AttackManager = Module.AttackManager
        if AttackManager then
            local Hold = AttackManager:GetTripCFrame() or AttackManager:GetDodgeCFrame()
            if Hold and Player.Character then
                local RootNow = Player.Character:FindFirstChild('HumanoidRootPart')
                if RootNow then
                    RootNow.AssemblyLinearVelocity = Vector3.zero
                    RootNow.CFrame = Hold
                end
                return
            end
        end

        local Enemy = EnemiesModule:GetClosest()
        TitanTarget.Value = Enemy

        if RunFunctions.NeedRefill(Fast) then
            if Refills == 0 and Enemy then
                return TeleportService:Teleport(Settings.LobbyId, Player)
            end

            return RunFunctions.Refills(Weapon)
        end

        if not Enemy then return end
        if PlayerManager:IsAlive() then
            local Pivot = Enemy:GetPivot() + Vector3.new(0, 200, 100)
            PlayerManager:Teleport(Pivot, Settings.Velocity)
            if AttackManager then
                AttackManager:AttackAt(Enemy)
            end
        end
    end

    local MissionFile = tostring(Player.UserId) .. 'SpearMission.txt'
    local HasSpearFile = tostring(Player.UserId) .. 'HasSpear.txt'

    TaskManager:Register('Farming', function()
        local Level = Player:GetAttribute('Level') or 0
        local Prestige = Player:GetAttribute('Prestige') or 0

        local Weapon = Player:GetAttribute('Weapon') or "Blades"
        local Refills = Player:GetAttribute('Refills') or 0

        local Gold = workspace:GetAttribute('Gold') or 0
        local Gems = workspace:GetAttribute('Gems') or 0

        local CurrentMission = GoodNotes:Read(MissionFile) or "None"
        local HaveSpears = GoodNotes:Read(HasSpearFile) or "0"

        if GameInfo:IsCharacterSelection() then
            return TeleportService:Teleport(Settings.LobbyId, Player)
        end

        if GameInfo:IsMissionLobby() and HaveSpears == "0" then
            local HasSpear = workspace:GetAttribute('HasSpear')

            if Configs['Thunder Spear'].Value and Prestige >= Configs['Thunder Spear'].Prestige then
                if not workspace:GetAttribute('CAN_JOIN_ABERRANT') then
                    return RunFunctions.OnLobby()
                end

                local Progress = game:GetAttribute('__SPEAR_PROGRESS')
                if not Progress then return end

                GoodNotes:Write(MissionFile, Progress)
                GoodNotes:Write(HasSpearFile, HasSpear and "1" or "0")

                if Progress == 'Towers' or Progress == 'Escort' then
                    MissionManager:JoinCustom({
                        Name = "Outskirts",
                        Difficulty = "Aberrant",
                        Type = "Missions",
                        Objective = "Skirmish",
                    }, { "Nightmare" })
                elseif Progress == 'Ice Burst Stones' then
                    MissionManager:JoinCustom({
                        Name = "Utgard",
                        Difficulty = "Aberrant",
                        Type = "Missions",
                        Objective = "Skirmish",
                    }, { "Nightmare" })
                elseif Progress == 'Defend Missing Supplies' or Progress == 'Retrieve Missing Supplies' then
                    MissionManager:JoinCustom({
                        Name = "Forest",
                        Difficulty = "Aberrant",
                        Type = "Missions",
                        Objective = "Skirmish",
                    }, { "Boring", "Simple" })
                end

                return true 
            end
        end

        if CurrentMission and CurrentMission ~= 'None' and HaveSpears == "0" and not GameInfo:IsMissionLobby() then
            Cached.ForcePlayed = true

            if CurrentMission == 'Towers' or CurrentMission == 'Escort' then
                if MissionManager:IsEnded() then task.wait(1)
                    return MissionManager:Leave()
                end

                for i = 1, 3 do
                    local Tower = workspace:FindFirstChild('WatchTower_' .. tostring(i))
                    if not Tower then continue end

                    local Watch_Tower = Tower:FindFirstChild('Watch_Tower')
                    if not Watch_Tower then continue end

                    local H = Watch_Tower:FindFirstChild('H')

                    if not H then
                        workspace:SetAttribute('NO_HITS', true)
                        return PlayerManager:Teleport(Tower:GetPivot() + Vector3.new(0, -100, 0))
                    end
                end

                workspace:SetAttribute('NO_HITS', false)

                local Unclimbable = workspace:FindFirstChild('Unclimbable')
                if not Unclimbable then return end

                local Escort = Unclimbable:FindFirstChild('Escort', true)
                if not Escort then return end

                if RunFunctions.NeedRefill() then
                    if Refills == 0 then
                        return TeleportService:Teleport(Settings.LobbyId, Player)
                    end

                    return RunFunctions.Refills(Weapon)
                end

                if not Escort then
                    return RunFunctions.KillEnemies(true)
                end

                PlayerManager:Teleport(Escort:GetPivot() + Vector3.new(0, 300, 0))
            elseif CurrentMission == 'Ice Burst Stones' then
                if MissionManager:IsEnded() then task.wait(1)
                    if Cached.CurrentCount >= 3 then
                        return MissionManager:Leave()
                    end

                    return MissionManager:Retry()
                end

                RunFunctions.KillEnemies()
            elseif CurrentMission == 'Retrieve Missing Supplies' or CurrentMission == 'Defend Missing Supplies' then
                if MissionManager:IsEnded() then
                    task.wait(1)
                    return MissionManager:Leave()
                end

                local Unclimbable = workspace:FindFirstChild('Unclimbable')
                if not Unclimbable then return end

                local Supplies_Circle = Unclimbable:FindFirstChild('Supplies_Circle')
                if not Supplies_Circle then return end

                for i = 1, 3 do
                    local Supplies = Unclimbable:FindFirstChild('ThunderSpear_Supplies' .. i)

                    if Supplies then
                        PlayerManager:Teleport(Supplies:GetPivot())
                        task.wait(0.3)

                        PlayerManager:Teleport(Supplies_Circle:GetPivot())
                        task.wait(0.5)

                        return true
                    end
                end

                if RunFunctions.NeedRefill() then
                    if Refills == 0 then
                        return TeleportService:Teleport(Settings.LobbyId, Player)
                    end

                    return RunFunctions.Refills(Weapon)
                end

                PlayerManager:Teleport(Supplies_Circle:GetPivot() + Vector3.new(0, 300, 0))
            end

            return true
        end

        if GameInfo:IsMissionLobby() then
            return RunFunctions.OnLobby()
        end

        if MissionManager:IsEnded() then task.wait(1)
            local WaveCfgNow = Configs["Wave Farming"] or {}
            if WaveCfgNow.Value then
                return MissionManager:Leave()
            end

            if Cached.CurrentCount >= Configs.Rounds then
                return MissionManager:Leave()
            end

            return MissionManager:Retry()
        end

        RunFunctions.KillEnemies()
    end)
end)()

task.defer(function() task.wait(WAIT_FOR_LOAD)
    pcall(run_on_actor, getactors()[1], [=[
    local _ENV = (getgenv or getrenv or getfenv)()

_ENV.RETRY_COLLECT = function()
    for _, Object in ipairs(getgc(true)) do
        if type(Object) == "table" then
            pcall(function()
                if not _ENV.GetPotential and type(Object.Get_Potential) == "function" then
                    _ENV.GetPotential = Object.Get_Potential
                end

                if not _ENV.Missions and type(Object.Missions) == "table"
                    and type(Object.Missions[1]) == "table"
                    and type(Object.Missions[1][2]) == "number" then
                    _ENV.Missions = Object.Missions
                end

                if not _ENV.PotentialTags and type(Object[0]) == "string"
                    and Object[1] == "E" and Object[15] == "S-" then
                    _ENV.PotentialTags = Object
                end

                if not _ENV.ClientContext and type(Object.Services) == "table"
                    and Object.Has_Loaded and Object.Weapon then
                    _ENV.ClientContext = Object
                end
            end)
        end
    end
end

_ENV.GET_MISSION_LEVEL = function()
    local Potential, Prestige = _ENV.GetPotential(_ENV.ClientContext)
    if not Potential then return end

    local BestMission = nil
    for _, Entry in ipairs(_ENV.Missions) do
        if Entry[2] <= Potential then
            BestMission = Entry[1]
        end
    end

    if BestMission == "Freedom" and (game.Players.LocalPlayer:GetAttribute('Prestige') or 0) < 3 then
        BestMission = "Aberrant"
    end

    return BestMission
end

_ENV.CAN_JOIN_ABERRANT = function()
    local Potential, Prestige = _ENV.GetPotential(_ENV.ClientContext)
    if not Potential then return end

    local BestMission = nil
    for _, Entry in ipairs(_ENV.Missions) do
        if Entry[2] <= Potential then
            BestMission = Entry[1]
        end
    end

    return BestMission == "Aberrant" or BestMission == "Freedom"
end

_ENV.GET_CURRENT = function(Name)
    local Modules = _ENV.ClientContext.Modules
    if not Modules.Update.Get_Data then return 0 end

    local Data, Slot = Modules.Update.Get_Data(_ENV.ClientContext, true)
    if not Slot then return 0 end

    return (Slot.Currency and Slot.Currency[Name]) or 0
end

_ENV.GET_EXP = function()
    local Modules = _ENV.ClientContext.Modules
    if not Modules.Update.Get_Data then return 0 end

    local Data, Slot = Modules.Update.Get_Data(_ENV.ClientContext, true)
    if not Slot then return 0 end

    return (Slot.Progression and Slot.Progression.XP) or 0
end

_ENV.HAS_THUNDER_SPEAR = function()
    local Modules = _ENV.ClientContext.Modules
    if not Modules.Update.Get_Data then return end

    local Data, Slot = Modules.Update.Get_Data(_ENV.ClientContext, true)
    if not Slot or not Data then return end

    return Slot.Has_Spears or Data.Has_Spears
end

_ENV.CAN_PRESTIGE = function()
    local Modules = _ENV.ClientContext.Modules

    local GetData = Modules.Update.Get_Data
    if not GetData then return end

    local Data, Slot = GetData(_ENV.ClientContext, true)
    if not Slot then return end

    local Progression = Slot.Progression
    if type(Progression) ~= "table" then return end

    local Prestige = Progression.Prestige or 0
    local Level = Progression.Level or 0
    local XP = Progression.XP or 0

    local RequiredLevel = 100 + (Prestige * 25)
    local RequiredXP = 0
    local TotalXP = 0

    for i = 1, Level do
        if i == Level then
            TotalXP = TotalXP + XP
        else
            TotalXP = TotalXP + Modules.Shared.XP(i, Prestige)
        end
    end

    for i = 1, RequiredLevel do
        RequiredXP = RequiredXP + Modules.Shared.XP(i, Prestige)
    end

    return Level >= RequiredLevel and TotalXP >= RequiredXP
end

while task.wait(0.1) do
    if not _ENV.ClientContext or not _ENV.Missions then
        _ENV.RETRY_COLLECT()
        task.wait(1);continue
    end

    workspace:SetAttribute('Gold', _ENV.GET_CURRENT("Gold"))
    workspace:SetAttribute('Gems', _ENV.GET_CURRENT("Gems"))

    workspace:SetAttribute('CanPrestige', _ENV.CAN_PRESTIGE())
    workspace:SetAttribute('HasSpear', _ENV.HAS_THUNDER_SPEAR())
    workspace:SetAttribute("MissionLevel", _ENV.GET_MISSION_LEVEL())
    print(_ENV.GET_MISSION_LEVEL())
    
    workspace:SetAttribute("CAN_JOIN_ABERRANT", _ENV.CAN_JOIN_ABERRANT())
end
    ]=])

    if Module.GameInfo:IsMissionLobby() then
        pcall( run_on_actor, getactors()[ 1 ], [=[
local _ENV = (getgenv or getrenv or getfenv)()

local HttpService = game:GetService( "HttpService" )
local Encoded = workspace:GetAttribute( "JSON_CONFIGS" )
local Decoded = {}

if type( Encoded ) == "string" then
    local Success, Result = pcall( HttpService.JSONDecode, HttpService, Encoded )

    if Success and type( Result ) == "table" and type( Result.Prestige ) == "table" then
        Decoded = Result
    end
end

local Default = {
    [ "Stucking" ] = 2,
    [ "Rounds" ] = 6,
    [ "Prestige" ] = {
        { Gold = 3000000, Boost = "Gold Boost" },
        { Gold = 3000000, Boost = "Gold Boost" },
        { Gold = 3000000, Boost = "Gold Boost" },
        { Gold = 3000000, Boost = "Gold Boost" },
        { Gold = 3000000, Boost = "Gold Boost" },
    },
    [ "Thunder Spear" ] = {
        Value = true,
        Prestige = 4,
    },
    [ "Booster" ] = {
        Value = true,
        JoinBoostedMap = true,
        Modifiers = {
            "No Perks",
            "No Skills",
            "No Memories",
            "Nightmare",
            "Oddball",
            "Injury Prone",
            "Chronic Injuries",
            "Fog",
            "Time Trial",
            "Fatigue",
            "Evolution",
        },
        Types = "Gold, XP",
    },
}

local Cached, Configs = {}, type( Decoded.Prestige ) == "table" and Decoded or Default

local PrestigeManager = {
    Cached = Cached,
    Configs = Configs,
}

function PrestigeManager:GetContext()
    local Context = self.Cached.Context

    if type( Context ) == "table" and Context.Has_Loaded == true and type( Context.Modules ) == "table" and type( Context.Cache ) == "table" and type( Context.Cache.Data ) == "table" then
        return Context
    end

    local Success, Contexts = pcall( filtergc, "table", { Keys = { "Prefix", "Invoked", "Cache", "Modules" } } )

    if not Success or type( Contexts ) ~= "table" then
        return nil
    end

    for Index, Candidate in Contexts do
        if type( Candidate ) == "table" and Candidate.Has_Loaded == true and type( Candidate.Modules ) == "table" and type( Candidate.Cache ) == "table" and type( Candidate.Cache.Data ) == "table" then
            self.Cached.Context = Candidate
            return Candidate
        end
    end

    return nil
end

function PrestigeManager:GetSlot( Context )
    local Data, Slot = Context.Modules.Update.Get_Data( Context, true )

    if type( Data ) ~= "table" or type( Slot ) ~= "table" or type( Slot.Progression ) ~= "table" or type( Slot.Currency ) ~= "table" then
        return nil
    end

    return Slot
end

function PrestigeManager:GetPrestigeEntry( Slot )
    local Prestige = tonumber( Slot.Progression.Prestige ) or 0

    if Prestige >= 5 then
        return nil
    end

    if type( self.Configs.Prestige ) ~= "table" then
        return nil
    end

    local Entry = self.Configs.Prestige[ Prestige + 1 ]

    if type( Entry ) ~= "table" or type( Entry.Boost ) ~= "string" then
        return nil
    end

    return Entry
end

function PrestigeManager:GetXpTotal( Context, Slot )
    local Progression = Slot.Progression
    local Level = tonumber( Progression.Level ) or 0
    local Prestige = tonumber( Progression.Prestige ) or 0
    local CurrentXp = tonumber( Progression.XP ) or 0
    local Shared = Context.Modules.Shared
    local Total = 0

    for Index = 1, Level do
        if Index < Level then
            local Success, Value = pcall( Shared.XP, Index, Prestige )
            Total = Total + ( Success and tonumber( Value ) or 0 )
        else
            Total = Total + CurrentXp
        end
    end

    return Total, Level, Prestige
end

function PrestigeManager:IsXpReady( Context, Slot )
    local Total, Level, Prestige = self:GetXpTotal( Context, Slot )
    local RequireLevel = 100 + Prestige * 25
    local Required = 0

    for Index = 1, RequireLevel do
        local Success, Value = pcall( Context.Modules.Shared.XP, Index, Prestige )
        Required = Required + ( Success and tonumber( Value ) or 0 )
    end

    local Ranks = Context.Modules.Ranks
    local HasNextRank = type( Ranks ) == "table" and Ranks[ Prestige + 1 ] ~= nil

    return RequireLevel <= Level and Required <= Total and HasNextRank
end

function PrestigeManager:IsGoldReady( Slot, Entry )
    local Gold = tonumber( Slot.Currency.Gold ) or 0

    return Gold >= tonumber( Entry.Gold or 0 )
end

function PrestigeManager:CanPrestige( Context, Slot, Entry )
    local Warning = Context.Modules.Warning
    local WarningOpen = type( Warning ) == "table" and Warning.Open == true

    return workspace:GetAttribute( "CanPrestige" ) ~= false
        and Context.Map == "Lobby"
        and not WarningOpen
        and self:IsXpReady( Context, Slot )
        and self:IsGoldReady( Slot, Entry )
end

function PrestigeManager:GetTalentList( Context, Slot )
    if type( Slot ) == "table" and Slot.Prestige_Roll ~= nil then
        return Slot.Next_Talents
    end

    Context.Invoked = false

    local Result, Talents = Context:Invoke( "S_Equipment", "Talents" )

    if type( Result ) == "table" and type( Result.Slots ) == "table" and Result.Current_Slot ~= nil then
        Context.Cache.Data = Result
    end

    return Talents
end

function PrestigeManager:FindTalentInfo( Context, TalentId )
    local Talents = Context.Modules.Memories and Context.Modules.Memories.Talents

    if type( Talents ) ~= "table" then
        return nil
    end

    for Category, Entries in Talents do
        if type( Entries ) == "table" then
            for Id, Info in Entries do
                if tostring( Id ) == tostring( TalentId ) and type( Info ) == "table" then
                    return Info
                end
            end
        end
    end

    return nil
end

function PrestigeManager:SelectTalent( Context, Talents )
    if type( Talents ) ~= "table" then
        return nil
    end

    local Best = nil

    for Index, TalentId in Talents do
        local Info = self:FindTalentInfo( Context, TalentId )

        if Info and type( Info.Tag ) == "string" then
            if not Best or ( tonumber( Info.Stars ) or 0 ) > ( tonumber( Best.Stars ) or 0 ) then
                Best = Info
            end
        end
    end

    return Best and Best.Tag or nil
end

function PrestigeManager:Invoke( Context, ... )
    local Args = table.pack( ... )

    Context.Invoked = false

    local Success, Result = pcall( function()
        return Context:Invoke( table.unpack( Args, 1, Args.n ) )
    end )

    if not Success then
        return nil
    end

    if type( Result ) == "table" and type( Result.Slots ) == "table" and Result.Current_Slot ~= nil then
        Context.Cache.Data = Result
    end

    return Result
end

function PrestigeManager:Commit( Context, Entry, TalentTag )
    local Selection = {
        Boosts = Entry.Boost,
        Talents = TalentTag,
    }

    self:Invoke( Context, "S_Equipment", "Prestige", Selection )

    local Fresh = self:Invoke( Context, "Data", "Copy" )

    if type( Fresh ) == "table" and type( Fresh.Slots ) == "table" and Fresh.Current_Slot ~= nil then
        Context.Cache.Data = Fresh
    end

    return true
end

function PrestigeManager:Run()
    while true do
        local Context = self:GetContext()

        if Context then
            local Slot = self:GetSlot( Context )

            if Slot then
                local Entry = self:GetPrestigeEntry( Slot )

                if Entry and self:CanPrestige( Context, Slot, Entry ) then
                    local Talents = self:GetTalentList( Context, Slot )
                    local TalentTag = self:SelectTalent( Context, Talents )

                    if not TalentTag then
                        task.wait( 8 )
                        continue
                    end

                    self:Commit( Context, Entry, TalentTag )
                    task.wait( 1.5 )
                end
            end
        end

        task.wait( 8 )
    end
end

PrestigeManager:Run()
]=])
        pcall( run_on_actor, getactors()[ 1 ], [=[
local _ENV = (getgenv or getrenv or getfenv)()

local ClaimManager = {
    Cached = {},
    Configs = {
        AchievementIds = {},
    },
}

function ClaimManager:GetContext()
    local Context = self.Cached.Context

    if type(Context) == "table" and Context.Has_Loaded == true and type(Context.Modules) == "table" and type(Context.Cache) == "table" and type(Context.Cache.Data) == "table" then
        return Context
    end

    local Success, Contexts = pcall(filtergc, "table", { Keys = { "Prefix", "Invoked", "Cache", "Modules" } })

    if not Success or type(Contexts) ~= "table" then
        return nil
    end

    for _, Candidate in Contexts do
        if type(Candidate) == "table" and Candidate.Has_Loaded == true and type(Candidate.Modules) == "table" and type(Candidate.Cache) == "table" and type(Candidate.Cache.Data) == "table" then
            self.Cached.Context = Candidate
            return Candidate
        end
    end

    return nil
end

function ClaimManager:GetSlot(Context)
    local Data, Slot = Context.Modules.Update.Get_Data(Context, true)

    if type(Data) ~= "table" or type(Slot) ~= "table" then
        return nil
    end

    return Data, Slot
end

function ClaimManager:Invoke(Context, ...)
    local Args = table.pack(...)

    Context.Invoked = false

    local Success, Result = pcall(function()
        return Context:Invoke(table.unpack(Args, 1, Args.n))
    end)

    if not Success then
        return nil
    end

    if type(Result) == "table" and type(Result.Slots) == "table" and Result.Current_Slot ~= nil then
        Context.Cache.Data = Result
    end

    return Result
end

function ClaimManager:GetQuestAmount(Context, Quest)
    local Amount = tonumber(Quest.Amount)

    if Amount then
        return Amount
    end

    local Definitions = Context.Modules.Quest

    if type(Definitions) ~= "table" then
        return nil
    end

    local Tag = Quest.Tag

    if type(Tag) ~= "string" then
        return nil
    end

    for _, Group in Definitions do
        if type(Group) == "table" and type(Group.Quests) == "table" then
            for _, Definition in Group.Quests do
                if type(Definition) == "table" and Definition.Tag == Tag then
                    return tonumber(Definition.Amount)
                end
            end
        end
    end

    return nil
end

function ClaimManager:IsQuestClaimable(Context, Quest)
    if type(Quest) ~= "table" then
        return false
    end

    if Quest.Rewarded == true then
        return false
    end

    local Tag = Quest.Tag

    if type(Tag) ~= "string" then
        return false
    end

    local Current = tonumber(Quest.Current) or 0
    local Amount = self:GetQuestAmount(Context, Quest)

    if not Amount then
        return false
    end

    return Current >= Amount
end

function ClaimManager:ClaimQuestEntry(Context, Quest, Category)
    if not self:IsQuestClaimable(Context, Quest) then
        return
    end

    self:Invoke(Context, "Functions", "Quest", Quest.Tag, Category)
end

function ClaimManager:ClaimQuestList(Context, List, Category)
    if type(List) ~= "table" then
        return
    end

    for _, Quest in List do
        pcall(function()
            self:ClaimQuestEntry(Context, Quest, Category)
        end)
    end
end

function ClaimManager:ClaimBattlepassQuests(Context, Slot)
    local Quests = type(Slot.Quests) == "table" and Slot.Quests or nil
    local Battlepass = type(Quests) == "table" and Quests.Battlepass or nil

    if type(Battlepass) ~= "table" then
        return
    end

    for WeekName, List in Battlepass do
        if type(WeekName) == "string" and string.find(WeekName, "Week_") ~= nil and type(List) == "table" then
            self:ClaimQuestList(Context, List, WeekName)
        end
    end
end

function ClaimManager:ClaimQuests(Context, Slot)
    local Quests = type(Slot.Quests) == "table" and Slot.Quests or nil

    if type(Quests) ~= "table" then
        return
    end

    for Category, Data in Quests do
        pcall(function()
            if type(Data) == "table" then
                if Category == "Battlepass" then
                    self:ClaimBattlepassQuests(Context, Slot)
                else
                    local IsList = false

                    for _, Value in Data do
                        if type(Value) == "table" and type(Value.Tag) == "string" then
                            IsList = true
                        end
                        break
                    end

                    if IsList then
                        self:ClaimQuestList(Context, Data, Category)
                    else
                        for SubCategory, List in Data do
                            if type(List) == "table" then
                                self:ClaimQuestList(Context, List, tostring(SubCategory))
                            end
                        end
                    end
                end
            end
        end)
    end
end

function ClaimManager:ClaimBattlepass(Context, Slot)
    local Battlepass = type(Slot.Battlepass) == "table" and Slot.Battlepass or nil

    if type(Battlepass) ~= "table" or type(Battlepass.Tier) ~= "number" then
        return
    end

    local Pass = Context.Modules.Pass
    local Items = type(Pass) == "table" and Pass.Items or nil

    if type(Items) ~= "table" then
        return
    end

    local Claimed = type(Battlepass.Claimed) == "table" and Battlepass.Claimed or {}
    local Premium = Battlepass.Premium == true
    local Pending = {}
    local Types = { "Free", "Paid" }
    local Recurring = 0

    if type(Context.Modules.Battlepass) == "table" then
        Recurring = tonumber(Context.Modules.Battlepass.Recurring) or 0
    end

    for Tier = 0, Battlepass.Tier do
        local IsValidTier = Items[ Tier ] ~= nil

        if not IsValidTier and Recurring > 0 and Tier > 100 and Tier <= 1000 and (Tier - 100) % Recurring == 0 then
            IsValidTier = true
        end

        if IsValidTier then
            for _, Type in Types do
                local Key = tostring(Tier) .. "_" .. Type

                if Claimed[ Key ] == nil and (Type == "Free" or Premium) then
                    Pending[ #Pending + 1 ] = { Tier = Tier, Type = Type }
                end
            end
        end
    end

    if #Pending > 0 then
        self:Invoke(Context, "Functions", "Tier", Pending)
    end
end

function ClaimManager:ClaimDailyReward(Context, Data, Slot)
    local Login = type(Slot.Login) == "table" and Slot.Login or nil

    if type(Data) ~= "table" or type(Login) ~= "table" then
        return
    end

    local Day = tonumber(Data.Day) or 0
    local LoginDay = tonumber(Login.Day) or 0

    if LoginDay >= Day then
        return
    end

    self:Invoke(Context, "Functions", "Login")
end

function ClaimManager:IsAchievementClaimable(Slot, Definition, Progress)
    if type(Definition) ~= "table" or type(Progress) ~= "table" then
        return false
    end

    if Progress.Owned ~= nil then
        return false
    end

    local Current = tonumber(Progress.Current) or 0
    local Requirement = tonumber(Definition.Requirement) or math.huge

    if Current < Requirement then
        return false
    end

    if type(Definition.Title) == "string" and Definition.Title ~= "Apex" and tonumber(Definition.Index or 0) < 68 and Definition.Rarity == "Mythic" then
        return false
    end

    return true
end

function ClaimManager:ClaimAchievements(Context, Slot)
    local Titles = type(Slot.Titles) == "table" and Slot.Titles or nil
    local Definitions = type(Context.Modules.Titles) == "table" and Context.Modules.Titles or nil

    if not Titles or not Definitions then
        return
    end

    for _, Category in Definitions do
        if type(Category) == "table" and type(Category.Titles) == "table" then
            for Id, Definition in Category.Titles do
                local Progress = Titles[ Id ]

                if self:IsAchievementClaimable(Slot, Definition, Progress) then
                    self:Invoke(Context, "S_Achievements", "Claim", Id)
                    local NewData, NewSlot = self:GetSlot(Context)

                    if type(NewSlot) == "table" and type(NewSlot.Titles) == "table" then
                        Slot = NewSlot
                        Titles = NewSlot.Titles
                    end
                end
            end

            local Item = Category.Item

            if type(Item) == "table" and Item.ID ~= nil then
                local Claimed = type(Slot.Claimed) == "table" and Slot.Claimed or {}
                local IsClaimed = table.find(Claimed, Item.ID) ~= nil

                if not IsClaimed then
                    local Total = 0
                    local Owned = 0

                    for Id, Definition in Category.Titles do
                        if Id ~= 72 then
                            local IsCounted = true

                            if Definition.Rarity == "Mythic" then
                                IsCounted = Definition.Title == "Apex"
                            elseif Definition.Rarity == "Exclusive" then
                                IsCounted = Definition.Title == "Apex"
                            end

                            if IsCounted then
                                Total = Total + 1
                                local Progress = Titles[ Id ]

                                if type(Progress) == "table" and Progress.Owned == true then
                                    Owned = Owned + 1
                                end
                            end
                        end
                    end

                    if Total > 0 and Owned >= Total then
                        self:Invoke(Context, "S_Achievements", "Category", Item.ID)
                    end
                end
            end
        end
    end
end

function ClaimManager:ClaimAll(Context)
    local Data, Slot = self:GetSlot(Context)

    if type(Data) ~= "table" or type(Slot) ~= "table" then
        return
    end

    pcall(function()
        self:ClaimDailyReward(Context, Data, Slot)
    end)

    Data, Slot = self:GetSlot(Context)

    if type(Data) ~= "table" or type(Slot) ~= "table" then
        return
    end

    pcall(function()
        self:ClaimBattlepass(Context, Slot)
    end)

    pcall(function()
        self:ClaimQuests(Context, Slot)
    end)

    pcall(function()
        self:ClaimAchievements(Context, Slot)
    end)
end

function ClaimManager:Run()
    while true do
        local Context = self:GetContext()

        if Context then
            self:ClaimAll(Context)
        end

        task.wait(15)
    end
end

ClaimManager:Run()
]=])

        game:SetAttribute( "__EBS_SELECT", Configs.Booster.Types)
        pcall( run_on_actor, getactors()[ 1 ], [=[
local _ENV = (getgenv or getrenv or getfenv)()

local HttpService = game:GetService("HttpService")
local Encoded = workspace:GetAttribute("JSON_CONFIGS")
local Decoded = {}

if type(Encoded) == "string" then
    local Success, Result = pcall(HttpService.JSONDecode, HttpService, Encoded)

    if Success and type(Result) == "table" and type(Result.BoostersBuys) == "table" and type(Result.BoostersUsages) == "table" then
        Decoded = Result
    end
end

local BoostManager = {
    CachedContext = nil,
    Categories = { "1_Boosts", "3_Boosts" },
    Configs = {
        BoostersBuys = {
            Gold = { "2x Gold Boost [15m]", "2x Gold Boost [30m]" },
            XP = { "2x XP Boost [15m]", "2x XP Boost [30m]" },
            Luck = { "2x Luck Boost [15m]", "2x Luck Boost [30m]" },
        },
        BoostersUsages = {
            Gold = { "2x Gold Boost [15m]", "2x Gold Boost [30m]", "2x Gold Boost [1h]", "2x Gold Boost [2h]" },
            XP = { "2x XP Boost [15m]", "2x XP Boost [30m]", "2x XP Boost [1h]", "2x XP Boost [2h]" },
            Luck = { "2x Luck Boost [15m]", "2x Luck Boost [30m]", "2x Luck Boost [1h]", "2x Luck Boost [2h]" },
        },
    },
}

if type(Decoded.BoostersBuys) == "table" and type(Decoded.BoostersUsages) == "table" then
    BoostManager.Configs = Decoded
end

function BoostManager:GetContext()
    local Context = self.CachedContext

    if type(Context) == "table" and Context.Has_Loaded == true and type(Context.Modules) == "table" then
        return Context
    end

    local Success, Contexts = pcall(filtergc, "table", { Keys = { "Prefix", "Invoked", "Cache", "Modules" } })

    if not Success or type(Contexts) ~= "table" then
        return nil
    end

    for _, Candidate in Contexts do
        if type(Candidate) == "table" and Candidate.Has_Loaded == true and type(Candidate.Modules) == "table" and type(Candidate.Cache) == "table" then
            self.CachedContext = Candidate
            return Candidate
        end
    end

    return nil
end

function BoostManager:GetKind(Part)
    if Part == "Lucky" then
        return "Luck"
    end

    if Part == "Gold" or Part == "XP" or Part == "Luck" then
        return Part
    end

    return nil
end

function BoostManager:IsBoostActive(Boosts, Kind)
    return type(Boosts) == "table" and (tonumber(Boosts[ Kind ]) or 0) > 0
end

function BoostManager:FindOwnedBoost(Items, Kind)
    local Names = self.Configs.BoostersUsages[ Kind ]

    if type(Names) ~= "table" or type(Items) ~= "table" then
        return nil
    end

    for _, Name in Names do
        local Count = tonumber(Items[ Name ]) or 0

        if Count > 0 then
            return Name, Count
        end
    end

    return nil, 0
end

function BoostManager:FindMarketOption(Shop, Kind, Currency)
    local Names = self.Configs.BoostersBuys[ Kind ]

    if type(Names) ~= "table" or type(Shop) ~= "table" then
        return nil
    end

    local Best = nil

    for _, Category in self.Categories do
        local CategoryTable = Shop[ Category ]

        if type(CategoryTable) == "table" then
            for Index, Info in CategoryTable do
                if type(Info) == "table" then
                    for _, Name in Names do
                        if Info.Tag == Name then
                            local CurrencyName = Info.Currency or "Gems"
                            local Cost = tonumber(Info.Cost) or 0
                            local Have = tonumber(Currency[ CurrencyName ]) or 0
                            local CanBuy = Have >= Cost
                            local Candidate = {
                                Category = Category,
                                Index = Index,
                                Name = Name,
                                Currency = CurrencyName,
                                Cost = Cost,
                                Have = Have,
                                CanBuy = CanBuy,
                            }

                            if Best == nil then
                                Best = Candidate
                            elseif Best.CanBuy == false and Candidate.CanBuy == true then
                                Best = Candidate
                            elseif Best.CanBuy == Candidate.CanBuy and Candidate.Cost < Best.Cost then
                                Best = Candidate
                            end
                        end
                    end
                end
            end
        end
    end

    return Best
end

function BoostManager:UseBoost(Context, Name)
    Context.Invoked = false

    local Success, Result = pcall(function()
        return Context:Invoke("S_Inventory", "Item", Name)
    end)

    if not Success or Result == nil then
        return false
    end

    if type(Result) == "table" and type(Result.Slots) == "table" and Result.Current_Slot ~= nil then
        Context.Cache.Data = Result
    end

    return true
end

function BoostManager:BuyBoost(Context, Option)
    Context.Invoked = false

    local Success, Result = pcall(function()
        return Context:Invoke("S_Market", "Buy", Option.Category, Option.Index, 1)
    end)

    if not Success or Result == nil then
        return false
    end

    if type(Result) == "table" and type(Result.Slots) == "table" and Result.Current_Slot ~= nil then
        Context.Cache.Data = Result
    end

    return true
end

function BoostManager:EnsureBoosts(Select)
    local Results = {}

    for _, Part in Select do
        local Kind = self:GetKind(Part)

        if not Kind then
            Results[ Part ] = "UNKNOWN:kind"
        else
            local Context = self:GetContext()

            if not Context then
                Results[ Part ] = "UNKNOWN:no_context"
            else
                local Data, Slot = Context.Modules.Update.Get_Data(Context, true)

                if type(Data) ~= "table" or type(Slot) ~= "table" then
                    Results[ Part ] = "UNKNOWN:no_data"
                else
                    local Boosts = type(Data.Boosts) == "table" and Data.Boosts or {}

                    if self:IsBoostActive(Boosts, Kind) then
                        local Remaining = tonumber(Boosts[ Kind ]) or 0
                        Results[ Part ] = "ACTIVE:" .. tostring(Remaining)
                    else
                        local Items = type(Slot.Inventory) == "table" and type(Slot.Inventory.Items) == "table" and Slot.Inventory.Items or {}
                        local Currency = type(Slot.Currency) == "table" and Slot.Currency or {}
                        local Owned = self:FindOwnedBoost(Items, Kind)

                        if Owned and self:UseBoost(Context, Owned) then
                            Results[ Part ] = "USED:" .. Owned
                        else
                            local Option = self:FindMarketOption(Context.Modules.Shop, Kind, Currency)

                            if not Option then
                                Results[ Part ] = "BUY_FAIL:no_shop_entry"
                            elseif not Option.CanBuy then
                                local Need = Option.Cost - Option.Have
                                Results[ Part ] = "BUY_FAIL:need " .. tostring(Need) .. " " .. Option.Currency .. " for " .. Option.Name
                            elseif self:BuyBoost(Context, Option) then
                                if self:UseBoost(Context, Option.Name) then
                                    Results[ Part ] = "USED:" .. Option.Name
                                else
                                    Results[ Part ] = "BOUGHT:" .. Option.Name
                                end
                            else
                                Results[ Part ] = "BUY_FAIL:remote"
                            end
                        end
                    end
                end
            end
        end
    end

    local Parts = {}

    for _, Part in Select do
        local Value = Results[ Part ] or "UNKNOWN"
        Parts[ #Parts + 1 ] = tostring(Part) .. "=" .. tostring(Value)
    end

    return table.concat(Parts, " | ")
end

local RawSelect = tostring(game:GetAttribute("__EBS_SELECT") or "Gold,XP")
local Selection = {}

for _, Part in string.split(RawSelect, ",") do
    local Trimmed = string.gsub(Part, "^%s*(.-)%s*$", "%1")

    if Trimmed ~= "" then
        Selection[ #Selection + 1 ] = Trimmed
    end
end

if #Selection == 0 then
    Selection = { "Gold", "XP", "Luck" }
end

while task.wait(1) do
if game.Players.LocalPlayer:GetAttribute("Prestige") >= 5 then continue end
local Result = BoostManager:EnsureBoosts(Selection)
game:SetAttribute("__EBS_RESULT", Result)
end
]=])

        pcall(run_on_actor, getactors()[1], [=[
        local _ENV = (getgenv or getrenv or getfenv)()

local function GetSpearProgress()
    local Success, Contexts = pcall(filtergc, "table", { Keys = { "Prefix", "Invoked", "Cache", "Modules" } })

    if not Success or type(Contexts) ~= "table" then
        return "no_context"
    end

    local Context = nil

    for _, Candidate in Contexts do
        if type(Candidate) == "table" and Candidate.Has_Loaded == true and type(Candidate.Modules) == "table" and type(Candidate.Cache) == "table" and type(Candidate.Cache.Data) == "table" then
            Context = Candidate
            break
        end
    end

    if not Context then
        return "no_context"
    end

    local Data, Slot = Context.Modules.Update.Get_Data(Context, true)

    if type(Data) ~= "table" or type(Slot) ~= "table" then
        return "no_data"
    end

    local Quests = type(Slot.Quests) == "table" and Slot.Quests or {}
    local Spears = type(Quests.Spears) == "table" and Quests.Spears or {}
    local Definitions = type(Context.Modules.Quest) == "table" and Context.Modules.Quest or {}
    for _, Quest in Spears do
        if type(Quest) == "table" then
            local Tag = tostring(Quest.Tag or "")
            local Current = tonumber(Quest.Current) or 0
            local Amount = tonumber(Quest.Amount)
            local Rewarded = Quest.Rewarded == true

            if not Amount then
                for _, Group in Definitions do
                    if type(Group) == "table" and type(Group.Quests) == "table" then
                        for _, Definition in Group.Quests do
                            if type(Definition) == "table" and Definition.Tag == Quest.Tag then
                                Amount = tonumber(Definition.Amount)
                                break
                            end
                        end
                    end
                end
            end

            Amount = Amount or 0

            local IsDone = Rewarded or ( Current >= Amount and Amount > 0 )

            if not IsDone then
                return Tag
            end
        end
    end

    return nil
end

local Result = GetSpearProgress()
game:SetAttribute("__SPEAR_PROGRESS", Result)
        ]=])

        if Configs['Skills Tree'] then
            pcall(run_on_actor, getactors()[1], [=[
local _ENV = (getgenv or getrenv or getfenv)()

local SkillUpgradeManager = {
    CachedContext = nil,
    Order = {
        "1",
        "2",
        "3",
        "4",
        "5",
        "6",
        "7",
        "8",
        "9",
        "10",
        "11",
        "12",
        "13",
        "14",
        "15",
        "16",
        "17",
        "18",
        "19",
        "20",
        "21",
        "22",
        "23",
        "24",
        "25",
        "169",
    },
}

function SkillUpgradeManager:GetContext()
    local Context = self.CachedContext

    if type(Context) == "table" and Context.Has_Loaded == true and type(Context.Modules) == "table" and type(Context.Cache) == "table" and type(Context.Cache.Data) == "table" then
        return Context
    end

    local Success, Contexts = pcall(filtergc, "table", { Keys = { "Prefix", "Invoked", "Cache", "Modules" } })

    if not Success or type(Contexts) ~= "table" then
        return nil
    end

    for _, Candidate in Contexts do
        if type(Candidate) == "table" and Candidate.Has_Loaded == true and type(Candidate.Modules) == "table" and type(Candidate.Cache) == "table" and type(Candidate.Cache.Data) == "table" then
            self.CachedContext = Candidate
            return Candidate
        end
    end

    return nil
end

function SkillUpgradeManager:GetSlot(Context)
    local Data, Slot = Context.Modules.Update.Get_Data(Context, true)

    if type(Data) ~= "table" or type(Slot) ~= "table" then
        return nil, nil
    end

    return Data, Slot
end

function SkillUpgradeManager:IsUnlocked(Slot, SkillId)
    local Unlocked = type(Slot.Skills) == "table" and Slot.Skills.Unlocked or nil

    if type(Unlocked) ~= "table" then
        return false
    end

    if table.find(Unlocked, SkillId) ~= nil then
        return true
    end

    local NumericId = tonumber(SkillId)

    if NumericId ~= nil and table.find(Unlocked, NumericId) ~= nil then
        return true
    end

    return false
end

function SkillUpgradeManager:UnlockSkill(Context, SkillId)
    Context.Invoked = false

    local Success, Data, Remaining, Extra = pcall(function()
        return Context:Invoke("S_Equipment", "Unlock", { SkillId })
    end)

    if not Success then
        return false, nil
    end

    if type(Data) ~= "table" then
        return false, nil
    end

    if type(Data.Slots) == "table" and Data.Current_Slot ~= nil then
        Context.Cache.Data = Data
    end

    return true, Data
end

function SkillUpgradeManager:Run()
    while true do
        local Context = self:GetContext()

        if Context then
            local Data, Slot = self:GetSlot(Context)

            if type(Data) == "table" and type(Slot) == "table" then
                for _, SkillId in self.Order do
                    if not self:IsUnlocked(Slot, SkillId) then
                        local Success, NewData = self:UnlockSkill(Context, SkillId)

                        if Success and type(NewData) == "table" then
                            local NewSlot = type(NewData.Slots) == "table" and NewData.Slots[ NewData.Current_Slot ] or nil

                            if type(NewSlot) == "table" then
                                Slot = NewSlot
                            else
                                local _, FreshSlot = self:GetSlot(Context)

                                if type(FreshSlot) == "table" then
                                    Slot = FreshSlot
                                end
                            end
                        end
                    end
                end
            end
        end

        task.wait(2)
    end
end

SkillUpgradeManager:Run()
]=])
        end
        repeat task.wait() until workspace:GetAttribute('MissionLevel')
    end

    if not Module.GameInfo:IsMissionLobby() and not Module.GameInfo:IsCharacterSelection() then
        workspace.Gravity = 0
        if Module.AttackManager then
            Module.AttackManager:StartLoops()
        end
    end

    Utils.TaskManager:RunTask()
    print('Run Task')

    RunService:Set3dRenderingEnabled(not Configs.Performance.White)
end)
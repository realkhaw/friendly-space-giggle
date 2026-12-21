local _ENV = (getgenv or getrenv or getfenv)()
getgenv().Configs = {
    ['Wave Farming'] = {
        Value = true,
        Max = 90,
    },
    ['Performance'] = {
        White = false,
    },
    ['Skills Tree'] = false,
    ['Stucking'] = {
        Lobby = 1, Mission = 2
    },
    ['Rounds'] = 6,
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



local __hybrid_wm="PRV-23e3b6c26618fc6c5ad653fa"
local __hybrid_mode="compat"
pcall(function()
    if getgenv then
        getgenv().__HYBRID_WM=__hybrid_wm
        getgenv().__HYBRID_MODE=__hybrid_mode
    end
end)
getgenv().KA = getgenv().KA or {}
local KA = getgenv().KA
getgenv().Configs = getgenv().Configs or {}
do
    local C = getgenv().Configs
    if type(C) == "table" then
        local WaveFarmingCfg = C["Wave Farming"]
        if type(WaveFarmingCfg) == "table" then
            KA.WaveFarming = WaveFarmingCfg.Value == true
            local WaveMax = tonumber(WaveFarmingCfg.Max)
            if WaveMax and WaveMax > 0 then KA.WaveMax = math.floor(WaveMax) end
            local WaveMap = WaveFarmingCfg.Map
            if type(WaveMap) == "string" and WaveMap ~= "" then KA.WaveMap = WaveMap end
        end
        local Performance = C.Performance
        if type(Performance) == "table" and Performance.White == true then
            KA.WhiteScreen = true
        end
        if C["Skills Tree"] == true then
            getgenv().AutoSkillTree = true
        end
        local Stucking = C.Stucking
        if type(Stucking) == "table" then
            local LobbyMins = tonumber(Stucking.Lobby)
            local MissionMins = tonumber(Stucking.Mission)
            if LobbyMins and LobbyMins > 0 then KA.StuckLobbySec = math.floor(LobbyMins * 60) end
            if MissionMins and MissionMins > 0 then KA.NoProgressSec = math.floor(MissionMins * 60) end
        end
        local Rounds = tonumber(C.Rounds)
        if Rounds and Rounds > 0 then KA.ReturnAfterGames = math.floor(Rounds) end
        local PrestigeList = C.Prestige
        if type(PrestigeList) == "table" and #PrestigeList > 0 then
            local Settings = {}
            for Index, Entry in PrestigeList do
                if type(Entry) == "table" then
                    Settings["P" .. tostring(Index)] = {
                        Boost = tostring(Entry.Boost or "Gold Boost"),
                        Gold = math.floor((tonumber(Entry.Gold) or 0) / 1000000),
                    }
                end
            end
            KA.PrestigeSettings = Settings
        end
        local ThunderSpearCfg = C["Thunder Spear"]
        if type(ThunderSpearCfg) == "table" then
            KA.ThunderSpear = ThunderSpearCfg.Value == true
            local PrestigeAt = tonumber(ThunderSpearCfg.Prestige)
            if PrestigeAt and PrestigeAt > 0 then KA.ThunderSpearAtPrestige = math.floor(PrestigeAt) end
            local TsAfkMins = tonumber(ThunderSpearCfg.AFK_CHECK)
            if TsAfkMins and TsAfkMins > 0 and KA.ThunderSpear then KA.NoProgressSec = math.floor(TsAfkMins * 60) end
        end
        local Booster = C.Booster
        if type(Booster) == "table" then
            KA.AutoBoost = Booster.Value == true
            KA.BoostBuy = Booster.Value == true and Booster.JoinBoostedMap == true
            local Modifiers = Booster.Modifiers
            if type(Modifiers) == "table" and #Modifiers > 0 then KA.ConfigModifiers = Modifiers end
            local Types = Booster.Types
            if type(Types) == "string" and Types ~= "" then
                local Parsed = {}
                for Token in string.gmatch(Types, "[^,%s]+") do
                    local Name = Token
                    if Name == "XP" then Name = "EXP" end
                    if Name == "Luck" then Name = "Lucky" end
                    Parsed[#Parsed + 1] = Name
                end
                if #Parsed > 0 then KA.BoostTypes = Parsed end
            end
        end
    end
end
if getgenv().__KA_RUNNING then return end
getgenv().__KA_RUNNING = true
repeat task.wait() until game:IsLoaded()
do
    local P = game:GetService("Players")
    repeat task.wait() until P.LocalPlayer
end
KA.PrestigeSettings = KA.PrestigeSettings or {
    P1 = { Boost = "Gold Boost", Gold = 0 },
    P2 = { Boost = "Gold Boost", Gold = 0 },
    P3 = { Boost = "Gold Boost", Gold = 0 },
    P4 = { Boost = "Gold Boost", Gold = 0 },
    P5 = { Boost = "Gold Boost", Gold = 0 },
}
KA.PrestigeGold  = tonumber(KA.PrestigeGold) or 0
KA.ThunderSpear  = (KA.ThunderSpear == true)
KA.PrestigeTarget = tonumber(KA.PrestigeTarget) or 0
KA.ThunderSpearAtPrestige = math.max(1, tonumber(KA.ThunderSpearAtPrestige) or 5)
KA.Slot           = tostring(KA.Slot or "A")
KA.Map            = tostring(KA.Map or "Chapel")
KA.Objective      = tostring(KA.Objective or "Skirmish")
KA.Difficulty     = tostring(KA.Difficulty or "Hardest")
KA.AllModifiers   = (KA.AllModifiers ~= false)
KA.SoloOnly       = (KA.SoloOnly ~= false)
KA.Noclip         = (KA.Noclip ~= false)
KA.DeleteMap      = (KA.DeleteMap ~= false)
KA.MultiHit       = (KA.MultiHit ~= false)
KA.MultiHitCount  = tonumber(KA.MultiHitCount) or 20
KA.AttackRange    = tonumber(KA.AttackRange) or 300
KA.HitRadius      = tonumber(KA.HitRadius) or nil
KA.AutoReload     = (KA.AutoReload ~= false)
KA.AutoReturnLobby  = (KA.AutoReturnLobby ~= false)
KA.ReturnAfterGames = tonumber(KA.ReturnAfterGames) or 10
KA.AutoBoost      = (KA.AutoBoost ~= false)
KA.BoostBuy       = (KA.BoostBuy ~= false)
KA.BoostTypes     = KA.BoostTypes or { "Gold", "EXP", "Lucky" }
KA.BoostCurrency  = tostring(KA.BoostCurrency or "Pumpkins")
KA.BoostExpUntilPrestige = tonumber(KA.BoostExpUntilPrestige) or -1
KA.AutoUpgrade    = (KA.AutoUpgrade ~= false)
KA.FailsafeSec    = tonumber(KA.FailsafeSec) or 600
KA.NoProgressSec  = tonumber(KA.NoProgressSec) or 150
KA.RetryStuckSec  = tonumber(KA.RetryStuckSec) or 13
KA.AutoClaim      = (KA.AutoClaim ~= false)
KA.AutoSell       = (KA.AutoSell ~= false)
KA.AutoBattlepass = (KA.AutoBattlepass ~= false)
KA.ClaimPerVisit  = tonumber(KA.ClaimPerVisit) or 8
KA.ClaimWaitSec   = tonumber(KA.ClaimWaitSec) or 15
KA.SwingSync      = (KA.SwingSync ~= false)
KA.SwingSyncHold  = tonumber(KA.SwingSyncHold) or 0.9
KA.EarlyAttack    = (KA.EarlyAttack ~= false)
KA.TailFix        = (KA.TailFix == true)
KA.HitSpeed       = math.clamp(tonumber(KA.HitSpeed) or 400, 0, 450)
KA.SwingPeriod    = math.max(0.8, tonumber(KA.SwingPeriod) or 0.85)
KA.SpearHover      = math.clamp(tonumber(KA.SpearHover) or 165, 150, 260)
KA.SpearBossBlasts = math.clamp(tonumber(KA.SpearBossBlasts) or 9, 1, 9)
KA.InfiniteSpear   = (KA.InfiniteSpear == true)
KA.SellKeepRarity  = tostring(KA.SellKeepRarity or "Mythic")
KA.RejoinOnKick    = (KA.RejoinOnKick ~= false)
KA.RemoveFog       = (KA.RemoveFog ~= false)
KA.NoFogModifier   = (KA.NoFogModifier == true)
KA.Webhook         = tostring(KA.Webhook or "")
KA.WebhookEvery    = math.max(1, math.floor(tonumber(KA.WebhookEvery) or 10))
KA.WebhookPing     = (KA.WebhookPing ~= false)
KA.WaveFarming     = (KA.WaveFarming == true)
KA.WaveMax         = math.max(1, math.floor(tonumber(KA.WaveMax) or 90))
KA.WaveMap         = tostring(KA.WaveMap or "Trost")
local log = function(s) end
local Library = {
    Notify = function(_, t)
    end,
    Toggles = nil,
}
local Toggles = {
    AutoKillToggle = { Value = true },
    AutoRollToggle = { Value = false, SetValue = function(self, v) self.Value = v end },
}
Library.Toggles = Toggles
local Options = {}
repeat task.wait() until game:IsLoaded()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local CharWaitStart = os.clock()
repeat task.wait(0.5) until (LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")) or os.clock() - CharWaitStart > 10
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local RemotesFolder
do
    local Assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets", 15)
    RemotesFolder = Assets and Assets:WaitForChild("Remotes", 5)
    if not RemotesFolder then
        getgenv().__KA_RUNNING = nil
        return
    end
end
local GetRemote = RemotesFolder:WaitForChild("GET")
local PostRemote = RemotesFolder:WaitForChild("POST")
local Vim = game:GetService("VirtualInputManager")
local INTERFACE = PlayerGui:WaitForChild("Interface", 30)
if not INTERFACE then getgenv().__KA_RUNNING = nil return end
local function UiKid(o, ...) for _, n in { ... } do o = o and o:FindFirstChild(n) end return o end
local Rewards = INTERFACE:FindFirstChild("Rewards")
local StatsFrame = UiKid(Rewards, "Main", "Info", "Main", "Stats")
local ItemsFrame = UiKid(Rewards, "Main", "Info", "Main", "Items")
local Customisation = INTERFACE:FindFirstChild("Customisation") or nil
local FamilyFrame = Customisation and Customisation:FindFirstChild("Family") or nil
local RollButton = UiKid(FamilyFrame, "Buttons", "Roll") or UiKid(FamilyFrame, "Buttons_2", "Roll")
local V3_ZERO = Vector3.new(0, 0, 0)
local LastPlayerData, LastSlotData, LastPlayerDataTime = nil, nil, 0
local function SlotOf(Payload, RawSlot)
    if type(Payload) ~= "table" then return nil end
    local Slots = Payload.Slots
    if type(Slots) ~= "table" then return nil end
    local cs = Payload.Current_Slot
    if cs ~= nil and Slots[ cs ] ~= nil then return Slots[ cs ] end
    if RawSlot ~= nil then
        if Slots[ RawSlot ] ~= nil then return Slots[ RawSlot ] end
        local n = tonumber(RawSlot)
        if n and Slots[ n ] ~= nil then return Slots[ n ] end
        local s = tostring(RawSlot)
        if Slots[ s ] ~= nil then return Slots[ s ] end
        if #s == 1 then
            local alpha = string.byte(string.upper(s)) - string.byte("A") + 1
            if alpha >= 1 and alpha <= 26 and Slots[ alpha ] ~= nil then return Slots[ alpha ] end
        end
    end
    local only, count = nil, 0
    for _, v in Slots do
        count = count + 1
        only = v
    end
    if count == 1 then return only end
    return nil
end
local DATA_GAP = 5
local function GetPlayerData()
    local Age = os.clock() - LastPlayerDataTime
    if LastPlayerData and Age < 1 then return LastPlayerData, LastSlotData end
    if not LastPlayerData and Age < DATA_GAP then return nil, nil end
    LastPlayerDataTime = os.clock()
    local ok, a, b = pcall(function() return GetRemote:InvokeServer("Data", "Copy") end)
    if ok and type(a) == "table" then
        LastPlayerData, LastSlotData = a, b
    end
    getgenv().__KA_LASTDATA = LastPlayerData
    return LastPlayerData, LastSlotData
end
local ProfileCachePath = "kaitan_aotr_profile_" .. tostring(LocalPlayer.UserId) .. ".txt"
local function SaveProfile(SlotData)
    if type(SlotData) ~= "table" then return end
    pcall(function()
        local p, c = SlotData.Progression, SlotData.Currency
        local Upgrades = type(SlotData.Upgrades) == "table" and SlotData.Upgrades[ SlotData.Weapon or "Blades" ]
        local Grade = 0
        if type(Upgrades) == "table" then
            local n, sum = 0, 0
            for _, v in Upgrades do n = n + 1 sum = sum + (tonumber(v) or 0) end
            if n > 0 then Grade = math.floor(sum / n) end
        end
        writefile(ProfileCachePath, table.concat({
            "Level=" .. tostring((p and p.Level) or 0),
            "Prestige=" .. tostring((p and p.Prestige) or 0),
            "Gold=" .. tostring((c and c.Gold) or 0),
            "Gems=" .. tostring((c and c.Gems) or 0),
            "Pumpkins=" .. tostring((c and c.Pumpkins) or 0),
            "Weapon=" .. tostring(SlotData.Weapon or "Blades"),
            "Grade=" .. tostring(Grade),
            "At=" .. tostring(os.time()),
        }, "\n"))
    end)
end
local function LoadProfile()
    local t
    pcall(function()
        if not (isfile and isfile(ProfileCachePath)) then return end
        t = {}
        for line in tostring(readfile(ProfileCachePath)):gmatch("[^\n]+") do
            local k, v = line:match("^(%w+)=(.*)$")
            if k then t[ k ] = tonumber(v) or v end
        end
    end)
    if not t or not t.Level then return nil end
    local liveLv = tonumber(LocalPlayer:GetAttribute("Level"))
    if liveLv and tonumber(t.Level) and tonumber(t.Level) > liveLv then
        t.Grade = nil
        t.Level = liveLv
    end
    return {
        Progression = { Level = t.Level, Prestige = t.Prestige },
        Currency    = { Gold = t.Gold, Gems = t.Gems },
        Weapon      = t.Weapon,
        __cached    = true,
        __grade     = t.Grade,
        __at        = t.At,
    }
end
local function GetSlotData()
    local pd, SlotData = GetPlayerData()
    if type(SlotData) ~= "table" or not SlotData.Progression then
        SlotData = SlotOf(pd, LocalPlayer:GetAttribute("Slot"))
    end
    if type(SlotData) == "table" and SlotData.Progression then
        SaveProfile(SlotData)
        return SlotData
    end
    return LoadProfile()
end
local MapData = nil
local startLoadTime = os.clock()
local isLobby = game.PlaceId == 14916516914
local isMenu  = game.PlaceId == 13379208636
local Claim = { file = "kaitan_aotr_claims_" .. tostring(LocalPlayer.UserId) .. ".json" }
function Claim.Mods()
    if Claim._m then return Claim._m end
    local M = ReplicatedStorage:FindFirstChild("Modules")
    local st = M and M:FindFirstChild("Storage")
    local ut = M and M:FindFirstChild("Utilities")
    local m = {}
    pcall(function() m.Quest = require(st.Quest) end)
    pcall(function() m.Titles = require(st.Titles) end)
    pcall(function() m.Format = require(ut.Format) end)
    pcall(function() m.Drops = require(st.Drops) end)
    pcall(function() m.Pass = require(st.Pass) end)
    pcall(function() m.Items = require(st.Items) end)
    pcall(function() m.Perks = require(st.Perks) end)
    if m.Quest and m.Titles then Claim._m = m end
    return m
end
Claim.RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Divine = 6, Secret = 7, Exclusive = 8 }
function Claim.SellOk(tag)
    if not KA.AutoSell then return false end
    local items = Claim.Mods().Items
    local it = type(items) == "table" and items[ tag ]
    if type(it) ~= "table" or it.Sell_Price == nil then return false end
    local r = Claim.RANK[ tostring(it.Rarity) ]
    if not r then return false end
    local keep = math.min(Claim.RANK[ KA.SellKeepRarity ] or 5, 5)
    return r < keep
end
function Claim.RarityOf(name)
    local m = Claim.Mods()
    local it = type(m.Items) == "table" and m.Items[ name ]
    if type(it) == "table" and it.Rarity then return tostring(it.Rarity) end
    if type(m.Perks) == "table" then
        for r, list in m.Perks do
            if type(list) == "table" and type(list[ name ]) == "table" then return tostring(r) end
        end
    end
    return nil
end
function Claim.Build(data)
    local m = Claim.Mods()
    if type(data) ~= "table" or not m.Quest or not m.Titles then return nil end
    local slot = SlotOf(data, LocalPlayer:GetAttribute("Slot"))
    if type(slot) ~= "table" then return nil end
    local plan = { quests = {}, titles = {}, sets = {}, reset = {}, at = os.time() }
    local function defOf(tag)
        for _, n in m.Quest do
            if type(n) == "table" and type(n.Quests) == "table" then
                for _, q in n.Quests do if q.Tag == tag then return n, q end end
            end
        end
    end
    local quests = type(slot.Quests) == "table" and slot.Quests or {}
    for _, cat in { "Main", "Side", "Daily", "Weekly" } do
        local list = quests[ cat ]
        if type(list) == "table" then
            for _, q in list do
                if type(q) == "table" and q.Tag and q.Rewarded == nil then
                    local n, d = defOf(q.Tag)
                    local amount = tonumber(q.Amount) or (d and tonumber(d.Amount))
                    local locked = false
                    if n and n.Pre_Requisite and type(m.Quest[ n.Pre_Requisite ]) == "table" then
                        local pq = m.Quest[ n.Pre_Requisite ].Quests and m.Quest[ n.Pre_Requisite ].Quests[ 1 ]
                        if pq then
                            for _, x in list do
                                if type(x) == "table" and x.Tag == pq.Tag and (tonumber(x.Current) or 0) < (tonumber(pq.Amount) or 0) then locked = true end
                            end
                        end
                    end
                    if amount and not locked and (tonumber(q.Current) or 0) >= amount then
                        plan.quests[ #plan.quests + 1 ] = { Tag = q.Tag, Category = cat }
                    end
                end
            end
        end
    end
    local titles = type(slot.Titles) == "table" and slot.Titles or {}
    local claimed = type(slot.Claimed) == "table" and slot.Claimed or {}
    for _, cat in m.Titles do
        if type(cat) == "table" and type(cat.Titles) == "table" then
            local own, tot = 0, 0
            for idx, t in cat.Titles do
                local s = titles[ idx ]
                if type(s) == "table" then
                    local req = t.Requirement
                    if type(req) == "string" then req = 1 end
                    if s.Owned == nil and type(req) == "number" and (tonumber(s.Current) or 0) >= req then
                        plan.titles[ #plan.titles + 1 ] = idx
                    end
                end
                if (t.Rarity == "Mythic" and t.Title == "Apex") or (t.Rarity ~= "Mythic" and (t.Rarity ~= "Exclusive" or t.Title == "Apex")) then
                    tot = tot + 1
                    if type(s) == "table" and s.Owned == true then own = own + 1 end
                end
            end
            if type(cat.Item) == "table" and cat.Item.ID and tot > 0 and own == tot and not table.find(claimed, cat.Item.ID) then
                plan.sets[ #plan.sets + 1 ] = cat.Item.ID
            end
        end
    end
    table.sort(plan.titles)
    local bp = type(slot.Battlepass) == "table" and slot.Battlepass
    if KA.AutoBattlepass and bp and m.Pass then
        plan.bp = {}
        local got = type(bp.Claimed) == "table" and bp.Claimed or {}
        for i = 0, tonumber(bp.Tier) or 0 do
            if (type(m.Pass.Items) == "table" and m.Pass.Items[ i ] ~= nil) or (i > 100 and i <= 1000 and (i - 100) % 10 == 0) then
                for _, ty in { "Free", "Paid" } do
                    if got[ i .. "_" .. ty ] == nil and (ty == "Free" or bp.Premium == true) then
                        plan.bp[ #plan.bp + 1 ] = { Tier = i, Type = ty }
                    end
                end
            end
        end
    end
    local inv = type(slot.Inventory) == "table" and type(slot.Inventory.Cosmetics) == "table" and slot.Inventory.Cosmetics
    if KA.AutoSell and inv and type(m.Drops) == "table" then
        plan.sell = {}
        local drop = {}
        for _, d in m.Drops.Difficulties or {} do if type(d) == "table" then for k in d do drop[ k ] = true end end end
        for _, mp in m.Drops.Maps or {} do
            if type(mp) == "table" then for _, d in mp do if type(d) == "table" then for k in d do drop[ k ] = true end end end end
        end
        local worn = {}
        local function walk(t, depth)
            if depth > 6 then return end
            for _, v in t do
                if type(v) == "string" then worn[ v ] = true elseif type(v) == "table" then walk(v, depth + 1) end
            end
        end
        if type(slot.Avatar) == "table" then walk(slot.Avatar, 0) end
        for tag, n in inv do
            n = tonumber(n) or 0
            if drop[ tag ] and not tostring(tag):find("Serum") and not tostring(tag):find(" Shard") and Claim.SellOk(tag) then
                if worn[ tag ] then n = n - 1 end
                if n > 0 then plan.sell[ #plan.sell + 1 ] = { Tag = tag, Qty = n } end
            end
        end
    end
    local now = os.time()
    local off = (m.Format and tonumber(m.Format.Offset)) or 0
    plan.day = math.floor((now - off) / 86400) + 1
    local t = os.date("!*t", now)
    plan.week = t.year + (t.yday - t.wday)
    if data.Day ~= plan.day then plan.reset[ #plan.reset + 1 ] = "Daily" end
    if data.Week ~= plan.week then plan.reset[ #plan.reset + 1 ] = "Weekly" end
    return plan
end
function Claim.Read()
    local p
    pcall(function()
        if isfile(Claim.file) then p = game:GetService("HttpService"):JSONDecode(readfile(Claim.file)) end
    end)
    return type(p) == "table" and p or nil
end
function Claim.Write(p)
    pcall(function() writefile(Claim.file, game:GetService("HttpService"):JSONEncode(p)) end)
end
function Claim.Save(data)
    local p = Claim.Build(data)
    if not p then return end
    local old = Claim.Read()
    p.resetDone = (old and type(old.resetDone) == "table") and old.resetDone or {}
    Claim.Write(p)
end
if not isLobby and not isMenu then
    repeat
        task.wait(1)
        MapData = GetRemote:InvokeServer("Data", "Copy")
        if not MapData then
            LastPlayerData = nil
            GetPlayerData()
        end
    until MapData ~= nil or os.clock() - startLoadTime > 15
    pcall(GetSlotData)
    if KA.AutoClaim and type(MapData) == "table" then pcall(Claim.Save, MapData) end
end
if MapData and type(MapData.Map) == "table" and MapData.Map.Type == "Raids" then
    local finalT0 = os.clock()
    repeat task.wait(0.25) until workspace:GetAttribute("Finalised") or os.clock() - finalT0 > 60
end
local function IsMissionReady()
    local activeType = workspace:GetAttribute("Type")
    if activeType then return true end
    MapData = GetRemote:InvokeServer("Data", "Copy")
    return MapData ~= nil and MapData.Map ~= nil and MapData.Slots ~= nil
end
local familyRaritiesOptions = {
    "Rare",
    "Epic",
    "Legendary",
    "Mythical"
}
if not isfolder("./THUB1") then makefolder("./THUB1") end
if not isfolder("./THUB1/aotr") then makefolder("./THUB1/aotr") end
local statDir = "./THUB1/aotr/" .. tostring(LocalPlayer.UserId) .. "/"
pcall(function()
    if makefolder then
        if isfolder and not isfolder("./THUB1") then makefolder("./THUB1") end
        if isfolder and not isfolder("./THUB1/aotr") then makefolder("./THUB1/aotr") end
        if isfolder and not isfolder(statDir) then makefolder(statDir) end
    end
end)
local ConfigFile = statDir .. "dropdown_config.json"
local returnCounterPath = statDir .. "return_lobby_counter.txt"
local HttpService = game:GetService("HttpService")
local TS_SEP = "\1"
local function TsMem(key, val)
    local fp = statDir .. "ts_" .. key .. ".txt"
    if val ~= nil then pcall(function() writefile(fp, tostring(val)) end); return val end
    local out; pcall(function() if isfile and isfile(fp) then out = readfile(fp) end end); return out
end
local function TsTag() return getgenv().KA_TSTag or TsMem("tag") end
local function TsPrestige()
    local pr = LocalPlayer:GetAttribute("Prestige")
    if pr and pr > 0 then TsMem("prestige", pr); return pr end
    return tonumber(TsMem("prestige")) or 0
end
local function TsSuppliesCur() return tonumber(getgenv()._tsSuppliesCur) or tonumber(TsMem("supcur")) or 0 end
local function TsLoadSpears()
    local out = {}
    pcall(function()
        if not (isfile and isfile(statDir .. "ts_spears.txt")) then return end
        for line in tostring(readfile(statDir .. "ts_spears.txt")):gmatch("[^\n]+") do
            local tag, cur, rw = line:match("^(.-)" .. TS_SEP .. "(.-)" .. TS_SEP .. "(.-)$")
            if tag then out[ tag ] = { Current = tonumber(cur) or 0, Rewarded = (rw == "true") } end
        end
    end)
    return out
end
local function TsSaveSpears(sp)
    if type(sp) ~= "table" then return end
    local merged = TsLoadSpears()
    local got = 0
    for _, q in sp do
        if type(q) == "table" and q.Tag then
            merged[ q.Tag ] = { Current = tonumber(q.Current) or 0, Rewarded = (q.Rewarded == true) }
            got = got + 1
        end
    end
    if got == 0 then return end
    local lines = {}
    for tag, v in merged do
        lines[ #lines + 1 ] = tag .. TS_SEP .. tostring(v.Current or 0) .. TS_SEP .. tostring(v.Rewarded == true)
    end
    table.sort(lines)
    pcall(function() writefile(statDir .. "ts_spears.txt", table.concat(lines, "\n")) end)
end
local TS_QUESTS = {
    { Tag = "Towers", Amount = 3, Map = "Outskirts", Objective = "Skirmish", ForceRemote = { "Quests", "Update_Spear_Towers", true }, LeaveAfterClear = true },
    { Tag = "Escort", Amount = 1, Map = "Outskirts", Objective = "Skirmish", PreReq = "Towers", Piece = "Thunder Spear - Handle", LeaveAfterClear = true },
    { Tag = "Ice Burst Stones", Amount = 3, Map = "Utgard", Objective = "Skirmish", AllMods = true, Piece = "Thunder Spear - Thruster", LeaveAfterClear = true },
    { Tag = "Retrieve Missing Supplies", Amount = 3, Map = "Forest", Objective = "Skirmish", CollectCrates = true, LeaveAfterClear = true },
    { Tag = "Defend Missing Supplies", Amount = 1, Map = "Forest", Objective = "Skirmish", PreReq = "Retrieve Missing Supplies", Piece = "Thunder Spear - Base", LeaveAfterClear = true },
}
local TS_DEF_BY_TAG = {}; for _, d in TS_QUESTS do TS_DEF_BY_TAG[ d.Tag ] = d end
local function TsLevel()
    local lv = tonumber(LocalPlayer:GetAttribute("Level"))
    if lv then TsMem("level", lv); return lv end
    return tonumber(TsMem("level")) or 0
end
local function IsTsComplete()
    local sp = TsLoadSpears(); local n = 0
    for _, d in TS_QUESTS do if d.Piece and (sp[ d.Tag ] or {}).Rewarded then n = n + 1 end end
    return n >= 3
end
local function IsTsShouldRun()
    if not KA.ThunderSpear then return false end
    local pr = TsPrestige()
    if pr < (KA.ThunderSpearAtPrestige or 5) then return false end
    if not KA.ThunderSpearAnyLevel and TsLevel() < (100 + pr * 25) then return false end
    if IsTsComplete() then return false end
    return true
end
local TS_ESCORT_WAIT = tonumber(KA.TSEscortWait) or 60
local function ShouldKeepEscortTitans(napeCount)
    if not getgenv().KA_TSActive or TsTag() ~= "Escort" then return false end
    if game.PlaceId == 14916516914 then return false end
    local objF = ReplicatedStorage:FindFirstChild("Objectives")
    local carts = objF and (objF:FindFirstChild("Defend_Horse_Supplies") or objF:FindFirstChild("Side_Carts"))
    if carts then getgenv()._tsEscortWaitStart = nil; return false end
    if napeCount == 0 then getgenv()._tsEscortWaitStart = nil; return false end
    if not getgenv()._tsEscortWaitStart then getgenv()._tsEscortWaitStart = os.clock() end
    if os.clock() - getgenv()._tsEscortWaitStart > TS_ESCORT_WAIT then return false end
    if napeCount > 5 then return false end
    return true
end
local function ShouldKeepSuppliesTitans(napeCount)
    if not getgenv().KA_TSActive or TsTag() ~= "Retrieve Missing Supplies" then getgenv()._tsSuppliesWaitStart = nil; getgenv()._tsSuppliesLastVal = nil; return false end
    if game.PlaceId == 14916516914 then getgenv()._tsSuppliesWaitStart = nil; return false end
    if TsSuppliesCur() >= 3 then getgenv()._tsSuppliesWaitStart = nil; return false end
    local objF = ReplicatedStorage:FindFirstChild("Objectives")
    local ms = objF and objF:FindFirstChild("Missing_Supplies")
    if ms then
        local req = ms:GetAttribute("Requirement") or 3
        local val = ms.Value or 0
        if val >= req then getgenv()._tsSuppliesWaitStart = nil; return false end
        if getgenv()._tsSuppliesLastVal == nil or val > getgenv()._tsSuppliesLastVal then getgenv()._tsSuppliesLastVal = val; getgenv()._tsSuppliesWaitStart = os.clock() end
    end
    if not getgenv()._tsSuppliesWaitStart then getgenv()._tsSuppliesWaitStart = os.clock() end
    if napeCount > 0 and (os.clock() - getgenv()._tsSuppliesWaitStart) > 40 then return false end
    return true
end
local function ShouldKeepDefendTitans(napeCount)
    if not getgenv().KA_TSActive or TsTag() ~= "Defend Missing Supplies" then return false end
    if game.PlaceId == 14916516914 then return false end
    local objF = ReplicatedStorage:FindFirstChild("Objectives")
    local defendActive = objF and objF:FindFirstChild("Defend_Supplies")
    local batch = getgenv().DefendBatchSize or 5
    if not defendActive then
        if napeCount == 0 then getgenv()._tsDefendWaitStart = nil; return false end
        if not getgenv()._tsDefendWaitStart then getgenv()._tsDefendWaitStart = os.clock() end
        if os.clock() - getgenv()._tsDefendWaitStart > 30 then return false end
        if napeCount > 5 then return false end
        return true
    end
    getgenv()._tsDefendWaitStart = nil
    if napeCount >= batch then getgenv()._tsDefendBatchStart = nil; return false end
    if napeCount == 0 then getgenv()._tsDefendBatchStart = nil; return false end
    if not getgenv()._tsDefendBatchStart then getgenv()._tsDefendBatchStart = os.clock() end
    if os.clock() - getgenv()._tsDefendBatchStart > 10 then getgenv()._tsDefendBatchStart = nil; return false end
    return true
end
local function TsKeepFloor()
    if not getgenv().KA_TSActive or game.PlaceId == 14916516914 then return 0 end
    local tag = TsTag()
    local objF = ReplicatedStorage:FindFirstChild("Objectives")
    if tag == "Escort" then
        if objF and (objF:FindFirstChild("Defend_Horse_Supplies") or objF:FindFirstChild("Side_Carts")) then return 0 end
        local ws = getgenv()._tsEscortWaitStart
        if ws and os.clock() - ws > TS_ESCORT_WAIT then return 0 end
        return 5
    elseif tag == "Defend Missing Supplies" then
        if objF and objF:FindFirstChild("Defend_Supplies") then return 0 end
        local ws = getgenv()._tsDefendWaitStart
        if ws and os.clock() - ws > 30 then return 0 end
        return 5
    end
    return 0
end
local function CollectSupplyCrates()
    if getgenv()._tsCollectingCrates then return 0 end
    local char = LocalPlayer.Character; local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return 0 end
    local function cf(o) return (o:IsA("Model") and o:GetPivot()) or (o:IsA("BasePart") and o.CFrame) or nil end
    local function touchCF(o)
        local hb = o:FindFirstChild("Box", true) or o:FindFirstChild("Hitbox", true)
        return (hb and hb:IsA("BasePart") and hb.CFrame) or cf(o)
    end
    local cand = workspace:GetDescendants()
    if getnilinstances then local ok, n = pcall(getnilinstances); if ok and type(n) == "table" then for _, c in n do cand[ #cand + 1 ] = c end end end
    local live, ghost, circle = {}, {}, nil
    for _, c in cand do
        if (c:IsA("Model") or c:IsA("BasePart")) then
            if string.find(c.Name, "ThunderSpear_Supplies", 1, true) then
                if c.Parent ~= nil then live[ #live + 1 ] = c else ghost[ #ghost + 1 ] = c end
            elseif string.find(c.Name, "Supplies_Circle", 1, true) then if c.Parent ~= nil or not circle then circle = c end end
        end
    end
    getgenv()._tsGhostSeen = getgenv()._tsGhostSeen or setmetatable({}, { __mode = "k" })
    if #live == 0 then
        local fresh = {}
        for _, g in ghost do
            if not getgenv()._tsGhostSeen[ g ] then getgenv()._tsGhostSeen[ g ] = true; fresh[ #fresh + 1 ] = g end
        end
        ghost = fresh
    end
    local crates = (#live > 0) and live or ghost
    if #crates == 0 then return 0 end
    if not circle then
        local ok, tg = pcall(function() return game:GetService("CollectionService"):GetTagged("Supply") end)
        if ok and type(tg) == "table" then for _, t in tg do if t.Name ~= "Skills" and (t:IsA("Model") or t:IsA("BasePart")) then circle = t; break end end end
    end
    circle = circle or workspace:FindFirstChild("Supplies_Circle", true)
    local circleCF = circle and touchCF(circle)
    if circleCF then getgenv()._tsCircleCF = circleCF elseif getgenv()._tsCircleCF then circleCF = getgenv()._tsCircleCF end
    local function snap(target)
        local t0 = os.clock(); repeat root.AssemblyLinearVelocity = V3_ZERO; root.CFrame = target; task.wait() until os.clock() - t0 > 0.5
    end
    getgenv()._tsCollectingCrates = true; local delivered = 0
    for _, crate in crates do
        if not KA.ThunderSpear then break end
        local ccf = touchCF(crate)
        if ccf then snap(ccf); if circleCF then snap(circleCF); delivered = delivered + 1 end end
    end
    getgenv()._tsCollectingCrates = false
    return delivered
end
if KA.ThunderSpear and not isLobby and not isMenu then
    pcall(function()
        local SlotData = GetSlotData()
        if SlotData and type(SlotData.Quests) == "table" then TsSaveSpears(SlotData.Quests.Spears) end
    end)
end
local function LoadConfig()
    if not isfile(ConfigFile) then
        return { Missions = {}, Raids = {}, DeleteMap = false }
    end
    local success, config = pcall(HttpService.JSONDecode, HttpService, readfile(ConfigFile))
    return success and config or { Missions = {}, Raids = {}, DeleteMap = false }
end
local function SaveConfig(config)
    pcall(writefile, ConfigFile, HttpService:JSONEncode(config))
end
local DropdownConfig = LoadConfig()
getgenv().AutoRoll = false
getgenv().AutoSlot = false
getgenv().AutoUpgrade = false
getgenv().AutoPerk = false
getgenv().AutoSkillTree = false
getgenv().AutoStart = false
getgenv().AutoChest = false
getgenv().AutoRetry = false
getgenv().AutoSkip = (KA.AutoSkip == true)
getgenv().AutoPrestige = (KA.AutoPrestige ~= false)
getgenv().AutoFailsafe = false
getgenv().RewardWebhook = false
getgenv().MythicalFamilyWebhook = false
getgenv().AutoReturnLobby = false
getgenv().ReturnAfterGames = 10
getgenv().WaitBeforeStart = false
getgenv().WaitBeforeStartSecs = 0
getgenv().MultiHit = false
getgenv().MultiHitCount = 3
getgenv().OpenSecondChest = false
getgenv().DeleteMap = DropdownConfig.DeleteMap or false
getgenv().AdminConfig = false
getgenv().HideDamageText = false
if not isfile(returnCounterPath) then writefile(returnCounterPath, "0") end
if isLobby then pcall(writefile, returnCounterPath, "0") end
function UpdateStatus(text) end
local function SaveSessionStats()
    writefile(statDir .. "s_games.txt",     tostring(sessionStats.gamesPlayed))
    writefile(statDir .. "s_gold.txt",      tostring(sessionStats.totalGold))
    writefile(statDir .. "s_gems.txt",      tostring(sessionStats.totalGems))
    writefile(statDir .. "s_xp.txt",        tostring(sessionStats.totalXP))
    writefile(statDir .. "s_mythicals.txt", tostring(sessionStats.mythicalDrops))
    writefile(statDir .. "s_crashes.txt",   tostring(sessionStats.crashes))
    local elapsed = os.time() - sessionStats.startTime
    writefile(statDir .. "s_elapsed.txt",   tostring(elapsed))
end
local function LoadSessionStats()
    local function rf(path, default)
        if isfile(path) then
            return tonumber(readfile(path)) or default
        end
        return default
    end
    local savedElapsed = rf(statDir .. "s_elapsed.txt", 0)
    return {
        startTime     = os.time() - savedElapsed,
        gamesPlayed   = rf(statDir .. "s_games.txt",     0),
        totalGold     = rf(statDir .. "s_gold.txt",      0),
        totalGems     = rf(statDir .. "s_gems.txt",      0),
        totalXP       = rf(statDir .. "s_xp.txt",        0),
        totalKills    = 0,
        mythicalDrops = rf(statDir .. "s_mythicals.txt", 0),
        crashes       = rf(statDir .. "s_crashes.txt",   0),
    }
end
sessionStats = LoadSessionStats()
local function GetSessionTime()
    local elapsed = os.time() - sessionStats.startTime
    local hours = math.floor(elapsed / 3600)
    local mins = math.floor((elapsed % 3600) / 60)
    local secs = math.floor(elapsed % 60)
    return string.format("%02d:%02d:%02d", hours, mins, secs)
end
local function GetGoldPerHour()
    local elapsed = (os.time() - sessionStats.startTime) / 3600
    if elapsed < 0.01 then return 0 end
    return math.floor(sessionStats.totalGold / elapsed)
end
local function GetGamesPerHour()
    local elapsed = (os.time() - sessionStats.startTime) / 3600
    if elapsed < 0.01 then return 0 end
    return math.floor(sessionStats.gamesPlayed / elapsed)
end
local function BladeSegmentsLeft(rig)
    local lh = rig and rig:FindFirstChild("LeftHand")
    local rh = rig and rig:FindFirstChild("RightHand")
    if not lh or not rh then return 7 end
    local c = 0
    for i = 1, 7 do
        local l, r = lh:FindFirstChild("Blade_" .. i), rh:FindFirstChild("Blade_" .. i)
        if l and r and l:GetAttribute("Broken") == nil then c = c + 1 end
    end
    return c
end
local function IsBladeBroken(rig)
    if not (rig and rig:FindFirstChild("LeftHand")) then return false end
    return BladeSegmentsLeft(rig) == 0
end
local AutoFarm = {}
AutoFarm._running = false
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(3)
    if Toggles and Toggles.AutoKillToggle and Toggles.AutoKillToggle.Value then
        AutoFarm:Stop()
        task.wait(0.5)
        AutoFarm:Start()
    end
end)
getgenv().AutoFarmConfig = {
    AttackCooldown = 1,
    ReloadCooldown = 1,
    AttackRange = 150,
    MoveSpeed = 400,
    HeightOffset = 250,
    MovementMode = "Hover",
}
getgenv().MasteryFarmConfig = {
    Enabled = false,
    Mode = "Both",
}
task.spawn(function()
    while true do
        local char = LocalPlayer.Character
        local Injuries = char and char:FindFirstChild("Injuries")
        if Injuries then
            for i, v in Injuries:GetChildren() do
                v:Destroy()
            end
        end
        task.wait(2.5)
    end
end)
local farmSync = { ack = 0, hits = setmetatable({}, { __mode = "k" }), held = false, velUntil = 0, velVec = V3_ZERO }
function farmSync.SwingTracks(char, SlotData)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if not animator then return nil end
    if farmSync.animOwner == animator and farmSync.tracks then return farmSync.tracks end
    local ids = { 14518648320, 14518651360, 14518654101 }
    pcall(function()
        local pack = type(SlotData) == "table" and SlotData.Animation_Pack
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local st = mods and mods:FindFirstChild("Storage")
        local am = st and st:FindFirstChild("Animations")
        local A = pack and am and require(am)
        local p = A and A.Blades and A.Blades[ pack ]
        if p and p.Air_Hit_1 and p.Air_Hit_2 and p.Air_Hit_3 then ids = { p.Air_Hit_1.ID, p.Air_Hit_2.ID, p.Air_Hit_3.ID } end
    end)
    local tracks = {}
    for _, id in ids do
        local a = Instance.new("Animation")
        a.AnimationId = "rbxassetid://" .. tostring(id)
        local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
        if ok and tr then tr.Priority = Enum.AnimationPriority.Action4 tracks[ #tracks + 1 ] = tr end
    end
    if #tracks == 0 then return nil end
    farmSync.animOwner, farmSync.tracks, farmSync.combo = animator, tracks, 0
    return tracks
end
function farmSync.Swing(root, targets, aimPart)
    if farmSync.Swinging or not root or not aimPart then return false end
    farmSync.Swinging = true
    task.spawn(function()
        local hb, tr
        pcall(function()
            local tracks = farmSync.SwingTracks(root.Parent, farmSync.SlotData)
            if tracks then
                farmSync.combo = (farmSync.combo or 0) % #tracks + 1
                tr = tracks[ farmSync.combo ]
                tr:Play(0.1, 0.01, 0.65)
            end
            local dir = aimPart.Position - root.Position
            farmSync.velVec = dir.Magnitude > 0 and dir.Unit * KA.HitSpeed or V3_ZERO
            farmSync.velUntil = os.clock() + 0.3
            hb = RunService.Heartbeat:Connect(function()
                if os.clock() < farmSync.velUntil and root.Parent then root.AssemblyLinearVelocity = farmSync.velVec end
            end)
            task.wait(0.1)
            PostRemote:FireServer("Attacks", "Slash", true)
            task.wait(0.03)
            local n = 0
            for _, nape in targets do
                if nape and nape.Parent then
                    PostRemote:FireServer("Hitboxes", "Register", nape, 0.08 + math.random() * 0.05)
                    n = n + 1
                end
            end
            farmSync.slash = (farmSync.slash or 0) + 1
            farmSync.reg = (farmSync.reg or 0) + n
            task.wait(0.12)
            farmSync.velUntil = 0
            task.wait(0.35)
            PostRemote:FireServer("Attacks", "Slash", false)
        end)
        if hb then hb:Disconnect() end
        if tr then pcall(function() tr:Stop(0.2) end) end
        farmSync.velUntil = 0
        farmSync.Swinging = false
    end)
    return true
end
function farmSync.SpearFree(char)
    local rig = char and char:FindFirstChild("Rig_" .. LocalPlayer.Name)
    local best, n, used = nil, 0, nil
    if not rig then return nil, 0, nil, false end
    for _, side in { "LeftLowerArm", "RightLowerArm" } do
        local arm = rig:FindFirstChild(side)
        local sp = arm and arm:FindFirstChild("Spears")
        if sp then
            for _, p in sp:GetChildren() do
                local k = tonumber(p.Name)
                if k and p:GetAttribute("Used") == nil then
                    n = n + 1
                    if not best or k > best then best = k end
                elseif k and (not used or k < used) then
                    used = k
                end
            end
        end
    end
    return best, n, used, true
end
farmSync.inf = { rejects = 0, dead = false, ok = 0, lastTry = 0 }
function farmSync.Spear(root, targets, bossPart)
    if farmSync.Swinging or not root then return false end
    local pick, _, usedPick, hasRig = farmSync.SpearFree(root.Parent)
    local infinite = false
    if not pick then
        local inf = farmSync.inf
        if not KA.InfiniteSpear or inf.dead or not hasRig then return false end
        if os.clock() - inf.lastTry < 1.2 then return false end
        inf.lastTry = os.clock()
        pick = usedPick or 1
        infinite = true
    end
    farmSync.Swinging = true
    task.spawn(function()
        pcall(function()
            local fired = GetRemote:InvokeServer("Spears", "S_Fire", tostring(pick)) == true
            if infinite then
                local inf = farmSync.inf
                if fired then
                    inf.rejects = 0
                    inf.ok = inf.ok + 1
                else
                    inf.rejects = inf.rejects + 1
                    if inf.rejects >= 3 then
                        inf.dead = true
                    end
                    return
                end
            elseif not fired then
                return
            end
            local blasts, seen = {}, {}
            local function add(part, times)
                if not (part and part.Parent) then return end
                local d = part.Position - root.Position
                local pos = part.Position
                if d.Magnitude < 150 then
                    if d.Magnitude < 1 then return end
                    pos = root.Position + d.Unit * 150
                end
                for _ = 1, times do blasts[ #blasts + 1 ] = pos end
            end
            if bossPart then
                add(bossPart, KA.SpearBossBlasts)
                local m = bossPart.Parent and bossPart.Parent.Parent and bossPart.Parent.Parent.Parent
                if m then seen[ m ] = true end
            end
            for _, t in targets do
                local m = t and t.Parent and t.Parent.Parent and t.Parent.Parent.Parent
                if m and not seen[ m ] then
                    seen[ m ] = true
                    add(t, 1)
                end
            end
            local td = 0.3 + math.random() * 0.3
            for i = 1, math.min(#blasts, 9) do PostRemote:FireServer("Spears", "S_Explode", blasts[ i ], td) end
            farmSync.reg = (farmSync.reg or 0) + math.min(#blasts, 9)
        end)
        task.wait(0.2)
        farmSync.Swinging = false
    end)
    return true
end
if not isLobby and not isMenu then
    local DODGE = { ["202"] = true, ["206"] = true, ["307"] = true, ["404"] = true }
    PostRemote.OnClientEvent:Connect(function(a1, a2, a3, a4)
        if a1 == "Zones" and a2 == "Damage_Check" then
            farmSync.ack = os.clock()
            farmSync.acked = (farmSync.acked or 0) + 1
        elseif a1 == "Effects" and a2 == "Hit" and typeof(a3) == "Instance" then
            farmSync.hits[ a3 ] = (farmSync.hits[ a3 ] or 0) + 1
        elseif a2 == "Client" and DODGE[ tostring(a1) ] then
            pcall(function()
                local tf = workspace:FindFirstChild("Titans")
                local boss = typeof(a4) == "Instance" and a4 or (tf and a4 ~= nil and tf:FindFirstChild(tostring(a4)))
                local bhrp = boss and boss:FindFirstChild("HumanoidRootPart")
                if bhrp then
                    farmSync.dodgeFrom = bhrp
                    farmSync.dodgeUntil = os.clock() + 9
                end
            end)
        end
    end)
end
local function ArmLeaveWatchdog()
    if farmSync.leaveDog then return end
    farmSync.leaveDog = true
    task.delay(30, function()
        pcall(function() TeleportService:Teleport(14916516914, LocalPlayer) end)
    end)
end
function AutoFarm:Start()
    if self._running then return end
    if isLobby then return end
    self._running = true
    task.spawn(function()
        UpdateStatus("Waiting for mission...")
        local function checkReady()
            local char = LocalPlayer.Character
            local playerReady = char and (char:GetAttribute("Shifter") or (char:FindFirstChild("Main") and char.Main:FindFirstChild("W")))
            local mapReady = workspace:FindFirstChild("Unclimbable") ~= nil
            local titans = workspace:FindFirstChild("Titans")
            local titansReady = false
            if titans then
                for _, v in titans:GetChildren() do
                    if v:FindFirstChild("Fake") or v:FindFirstChild("Hitboxes") then
                        titansReady = true
                        break
                    end
                end
            end
            local loadingDone = KA.EarlyAttack or PlayerGui:FindFirstChild("Loader") == nil
            local iface = PlayerGui:FindFirstChild("Interface")
            local hudVisible = KA.EarlyAttack or (iface and iface:FindFirstChild("HUD") and iface.HUD.Visible == true)
            return playerReady and mapReady and titansReady and loadingDone and hudVisible
        end
        local startTime = os.clock()
        while self._running and not checkReady() do
            if os.clock() - startTime > 10 then
                Library:Notify({
                    Title = "TITANIC HUB",
                    Description = "Still waiting for mission assets to load...",
                    Time = 5
                })
                startTime = os.clock()
            end
            task.wait(KA.EarlyAttack and 0.2 or 1)
        end
        if not self._running then return end
        UpdateStatus("Farming")
        local TitansFolder = workspace:FindFirstChild("Titans")
        local LastAttack = 0
        local CurrentChar, root, CharParts = nil, nil, {}
        local bossNames = {Attack_Titan = true, Armored_Titan = true, Female_Titan = true, Colossal_Titan = true}
        local AttackTitanSpawnTime = nil
        local AttackRangeSq = getgenv().AutoFarmConfig.AttackRange * getgenv().AutoFarmConfig.AttackRange
        local function updateCharState()
            local char = LocalPlayer.Character
            if not char then return false end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            if char ~= CurrentChar then
                CurrentChar = char
                root = hrp
                CharParts = {}
                for _, p in char:GetDescendants() do
                    if p:IsA("BasePart") then
                        p.CanCollide = false
                        table.insert(CharParts, p)
                    end
                end
            end
            return true
        end
        local ValidNapes = {}
        local nextTitanCacheUpdate = 0
        local nextObjectiveCacheUpdate = 0
        local cachedObjectivePart = nil
        local masteryComboIndex = 1
        local lastMasteryPunch = 0
        while self._running do
            if LocalPlayer:GetAttribute("Cutscene") then
                task.wait(0.05)
                continue
            end
            if not IsMissionReady() then
                UpdateStatus("Waiting for mission...")
                task.wait(1)
                continue
            end
            local SlotData = SlotOf(MapData, LocalPlayer:GetAttribute("Slot"))
            if not SlotData then
                UpdateStatus("Waiting for data...")
                task.wait(1)
                continue
            end
            if getgenv().DieAtStreak then
                local streak = LocalPlayer:GetAttribute("Streak") or 0
                if streak >= (getgenv().DieAtStreakCount or 10000) then
                    local char = LocalPlayer.Character
                    if char then
                        local hum = char:FindFirstChild("Humanoid")
                        if hum then hum.Health = 0 end
                    end
                end
            end
            local CurWeapon = LocalPlayer:GetAttribute("Weapon") or SlotData.Weapon
            if CurWeapon == "Blades" then
                getgenv().AutoFarmConfig.AttackCooldown = KA.SwingPeriod
            else
                getgenv().AutoFarmConfig.AttackCooldown = 1
            end
            if getgenv().AutoFailsafe then
                if not self.MissionStartTime then
                    self.MissionStartTime = os.clock()
                    self.progressAt = os.clock()
                    self.lastLiveCount = nil
                end
                local missionElapsedTime = os.clock() - self.MissionStartTime
                local stalled = self.progressAt and (os.clock() - self.progressAt)
                if stalled and stalled >= (KA.NoProgressSec or 150) and not self.isStallObjective and not getgenv().KA_TSActive then
                    self:Stop()
                    task.spawn(function() GetRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
                    task.wait(0.5)
                    TeleportService:Teleport(14916516914, LocalPlayer)
                    break
                end
                if missionElapsedTime >= (KA.FailsafeSec or 600) then
                    self:Stop()
                    task.spawn(function() GetRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
                    task.wait(0.5)
                    TeleportService:Teleport(14916516914, LocalPlayer)
                    break
                end
            end
            local playerCount = workspace:GetAttribute("Player_Count") or #Players:GetPlayers()
            if getgenv().SoloOnly and playerCount > 1 and not getgenv().KA_TSActive then
                self:Stop()
                task.spawn(function() GetRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
                task.wait(0.5)
                TeleportService:Teleport(14916516914, LocalPlayer)
                break
            end
            if not updateCharState() then task.wait(0.05) continue end
            TitansFolder = workspace:FindFirstChild("Titans") or TitansFolder
            local ws_ObjectiveFolder = workspace:FindFirstChild("Unclimbable") and workspace.Unclimbable:FindFirstChild("Objective")
            local rs_ObjectiveFolder = ReplicatedStorage:FindFirstChild("Objectives")
            local mapType = workspace:GetAttribute("Type") or (MapData and MapData.Map and MapData.Map.Type)
            local isArmoredRaid = ws_ObjectiveFolder:FindFirstChild("Armored_Boss")
            local isFemaleRaid = rs_ObjectiveFolder:FindFirstChild("Defeat_Annie")
            local femaleExists = ws_ObjectiveFolder:FindFirstChild("Female_Boss")
            local attackExists = ws_ObjectiveFolder:FindFirstChild("Attack_Boss")
            local armoredTitan = TitansFolder and TitansFolder:FindFirstChild("Armored_Titan")
            local hasReinerObjective = armoredTitan and armoredTitan:GetAttribute("State")
            local isColossalRaid = rs_ObjectiveFolder:FindFirstChild("Defeat_Bertholdt") or ws_ObjectiveFolder:FindFirstChild("Colossal_Boss")
            if isFemaleRaid and not femaleExists and not attackExists then
                task.wait(0.05)
                continue
            end
            if isColossalRaid then
                local stallObjective = rs_ObjectiveFolder:FindFirstChild("Stall_Colossal_Titan")
                local stallDone = stallObjective and stallObjective.Value >= (stallObjective:GetAttribute("Requirement") or 1)
                if not stallDone then
                    UpdateStatus("Colossal Raid - Phase 1: Cannon Stalling...")
                    local walls = workspace:FindFirstChild("Climbable") and workspace.Climbable:FindFirstChild("Walls")
                    local cannonModel = walls and walls:FindFirstChild("Wall") and
                        walls.Wall:FindFirstChild("Cannons") and
                        walls.Wall.Cannons:FindFirstChild("1")
                    if not cannonModel and walls then
                        for _, wall in walls:GetChildren() do
                            local c = wall:FindFirstChild("Cannons") and wall.Cannons:FindFirstChild("1")
                            if c then cannonModel = c break end
                        end
                    end
                    if cannonModel and not getgenv()._colossalCannonRunning then
                        getgenv()._colossalCannonRunning = true
                        task.spawn(function()
                            local function getLiveNapePos()
                                local ct = TitansFolder:FindFirstChild("Colossal_Titan")
                                if not ct then return nil end
                                local hit = ct:FindFirstChild("Hitboxes") and ct.Hitboxes:FindFirstChild("Hit")
                                if hit and hit:FindFirstChild("Nape") then return hit.Nape.Position end
                                local fake = ct:FindFirstChild("Fake")
                                local head = fake and fake:FindFirstChild("Head")
                                return head and head.Position or nil
                            end
                            local function isStallDone()
                                local so = ReplicatedStorage:FindFirstChild("Objectives") and ReplicatedStorage.Objectives:FindFirstChild("Stall_Colossal_Titan")
                                return so and so.Value >= (so:GetAttribute("Requirement") or 1)
                            end
                            local impactConn = PostRemote.OnClientEvent:Connect(function(a1, a2, cannonObj, hitbox, ...)
                                if a1 ~= "Skills" or a2 ~= "Impact" then return end
                                if not getgenv()._colossalCannonRunning then return end
                                local ref = cannonObj or workspace:FindFirstChild("Cannon")
                                if not ref then return end
                                for i = 1, 30 do
                                    local napePos = getLiveNapePos()
                                    if napePos then
                                        PostRemote:FireServer("S_Skills", "Impact", ref, napePos)
                                    end
                                end
                            end)
                            while self._running and not isStallDone() do
                                GetRemote:InvokeServer("Cannon", "State", cannonModel, true)
                                task.wait(0.1)
                                GetRemote:InvokeServer("Cannon", "Shoot", {BarrelWood = 40, Base = 0})
                                task.wait(2)
                            end
                            impactConn:Disconnect()
                            pcall(function() GetRemote:InvokeServer("Cannon", "State", cannonModel, false) end)
                            getgenv()._colossalCannonRunning = false
                            UpdateStatus("Colossal Raid - Phase 1 Complete!")
                        end)
                    end
                else
                    getgenv()._colossalCannonRunning = false
                    if not getgenv()._colossalPhase2Running then
                        getgenv()._colossalPhase2Running = true
                        task.spawn(function()
                            UpdateStatus("Colossal Raid - Phase 2: Kill Colossal!")
                            local function getNapeTarget()
                                local ct = TitansFolder:FindFirstChild("Colossal_Titan")
                                if not ct then return nil, nil end
                                local hit = ct:FindFirstChild("Hitboxes") and ct.Hitboxes:FindFirstChild("Hit")
                                local nape = hit and hit:FindFirstChild("Nape")
                                if nape then return nape, nape.Position + Vector3.new(0, 4, 0) end
                                return nil, nil
                            end
                            while self._running do
                                local napePart, napePos = getNapeTarget()
                                if not napePart or not napePos then task.wait() continue end
                                if LocalPlayer:GetAttribute("Weapon") == "Spears" then
                                    if os.clock() - (farmSync.colSpearAt or 0) >= 1 and farmSync.Spear(root, { napePart }, napePart) then farmSync.colSpearAt = os.clock() end
                                else
                                    farmSync.Swing(root, { napePart }, napePart)
                                end
                                task.wait()
                            end
                            getgenv()._colossalPhase2Running = false
                        end)
                    end
                end
            end
            if os.clock() < (farmSync.dodgeUntil or 0) and farmSync.dodgeFrom and farmSync.dodgeFrom.Parent then
                root.AssemblyLinearVelocity = V3_ZERO
                root.CFrame = CFrame.new(farmSync.dodgeFrom.Position + Vector3.new(900, 400, 0))
                UpdateStatus("Dodging roar...")
                task.wait(0.05)
                continue
            end
            if farmSync.tripCF then
                root.AssemblyLinearVelocity = V3_ZERO
                root.CFrame = farmSync.tripCF
                UpdateStatus("Refilling...")
                task.wait(0.05)
                continue
            end
            if math.fmod(os.clock(), 0.5) < 0.05 then
                for i = 1, #CharParts do
                    local p = CharParts[ i ]
                    if p and p.Parent then p.CanCollide = false end
                end
            end
            local now = os.clock()
            local IsShifted = CurrentChar and CurrentChar:GetAttribute("Shifter") or false
            if getgenv().MasteryFarmConfig.Enabled then
                local shiftReady = LocalPlayer:GetAttribute("Bar") and LocalPlayer:GetAttribute("Bar") == 100
                if not IsShifted and shiftReady then
                    repeat
                        GetRemote:InvokeServer("S_Skills", "Usage", "999", false)
                        task.wait(1)
                    until not self._running or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Shifter"))
                    continue
                end
            end
            if now >= nextTitanCacheUpdate then
                nextTitanCacheUpdate = now + 0.1
                table.clear(ValidNapes)
                for _, v in TitansFolder:GetChildren() do
                    if v:GetAttribute("Killed") then continue end
                    local hit = v:FindFirstChild("Hitboxes") and v.Hitboxes:FindFirstChild("Hit")
                    if hit then
                        local fake = v:FindFirstChild("Fake")
                        if fake and fake:FindFirstChild("Collision") and not fake.Collision.CanCollide then continue end
                        local nape = hit:FindFirstChild("Nape")
                        if nape then table.insert(ValidNapes, nape) end
                    end
                end
                if self.lastLiveCount ~= #ValidNapes then
                    self.lastLiveCount = #ValidNapes
                    self.progressAt = now
                end
            end
            local RootPos = root.Position
            local ReferencePos = RootPos
            local ObjectiveFound = false
            if now >= nextObjectiveCacheUpdate then
                nextObjectiveCacheUpdate = now + 1
                cachedObjectivePart = nil
                if ws_ObjectiveFolder then
                    for _, desc in ws_ObjectiveFolder:GetDescendants() do
                        if desc:IsA("BillboardGui") and desc.Parent and desc.Parent:IsA("BasePart") then
                            cachedObjectivePart = desc.Parent
                            break
                        end
                    end
                end
            end
            if cachedObjectivePart and cachedObjectivePart.Parent then
                ReferencePos = cachedObjectivePart.Position
                ObjectiveFound = true
            end
            local UseRangeLimit = ObjectiveFound and isArmoredRaid and not hasReinerObjective
            local ClosestDist, ClosestNape = math.huge, nil
            local candidates = {}
            local ClosestIsBoss = false
            local BossDist, BossHitPoint = math.huge, nil
            local AttackTitanFound = false
            local highestZ = -math.huge
            local isStall = MapData and MapData.Map and MapData.Map.Objective == "Stall"
            self.isStallObjective = isStall
            local BossIsRoaring = false
            for i = 1, #ValidNapes do
                local nape = ValidNapes[ i ]
                if not nape.Parent then continue end
                local titanModel = nape.Parent.Parent.Parent
                local fake = titanModel:FindFirstChild("Fake")
                if (fake and fake:FindFirstChild("Collision") and not fake.Collision.CanCollide) or (titanModel:GetAttribute("Dead")) then continue end
                local tName = titanModel.Name
                local isBoss = bossNames[ tName ]
                if isArmoredRaid and not hasReinerObjective and tName == "Armored_Titan" then continue end
                if isColossalRaid then
                    if tName == "Colossal_Titan" then continue end
                end
                if isBoss and not titanModel:GetAttribute("State") then continue end
                local isRoaring = isBoss and (titanModel:GetAttribute("Attack") == "Roar" or titanModel:GetAttribute("Attack") == "Berserk_Mode")
                if tName == "Attack_Titan" then AttackTitanFound = true end
                local dx = ReferencePos.X - nape.Position.X
                local dz = ReferencePos.Z - nape.Position.Z
                local d = dx*dx + dz*dz
                local adjustedDist = d
                if getgenv()._currentTargetNape == nape then
                    adjustedDist = adjustedDist - 15000
                end
                if UseRangeLimit then
                    if d > 90000 then continue end
                end
                candidates[ #candidates + 1 ] = nape
                if isBoss then
                    local hitPart = (titanModel:FindFirstChild("Marker") and titanModel.Marker.Adornee) or titanModel.Hitboxes.Hit.Nape
                    if hitPart and adjustedDist < BossDist then
                        BossDist = adjustedDist
                        BossHitPoint = hitPart
                        BossIsRoaring = isRoaring
                    end
                end
                if isStall then
                    if nape.Position.Z > highestZ then
                        highestZ = nape.Position.Z
                        ClosestNape = nape
                    end
                elseif adjustedDist < ClosestDist then
                    ClosestDist = adjustedDist
                    ClosestNape = nape
                    ClosestIsBoss = isBoss
                end
            end
            if not isStall and #candidates > 1 then
                local covR = tonumber(KA.HitRadius) or getgenv().AutoFarmConfig.AttackRange or 300
                local covR2 = covR * covR
                local bestScore, bestNape = -1, nil
                for a = 1, #candidates do
                    local na = candidates[ a ]
                    if na.Parent then
                        local pax, paz = na.Position.X, na.Position.Z
                        local cnt = 0
                        for b = 1, #candidates do
                            local nb = candidates[ b ]
                            local ex = pax - nb.Position.X
                            local ez = paz - nb.Position.Z
                            if ex * ex + ez * ez <= covR2 then cnt = cnt + 1 end
                        end
                        if getgenv()._currentTargetNape == na then cnt = cnt + 1 end
                        if cnt > bestScore then bestScore = cnt bestNape = na end
                    end
                end
                if bestNape then
                    ClosestNape = bestNape
                    ClosestIsBoss = bossNames[ bestNape.Parent.Parent.Parent.Name ] or false
                end
            end
            local TargetPart = BossHitPoint or ClosestNape
            local targetIsRoaring = (TargetPart ~= nil and TargetPart == BossHitPoint) and BossIsRoaring or false
            if UseRangeLimit and ClosestNape then
                TargetPart = ClosestNape
                targetIsRoaring = false
            end
            if not getgenv()._missionStartTime then
                getgenv()._missionStartTime = os.clock()
            end
            if TargetPart and #ValidNapes == 1 and mapType == "Missions" then
                local elapsed = os.clock() - getgenv()._missionStartTime
                if farmSync.holdFor ~= getgenv()._missionStartTime then
                    farmSync.holdFor = getgenv()._missionStartTime
                    farmSync.holdSecs = math.random(12, 20)
                end
                local requiredWait = farmSync.holdSecs
                if elapsed < requiredWait then
                    UpdateStatus("Waiting... " .. math.floor(requiredWait - elapsed) .. "s left")
                    TargetPart = nil
                    if not farmSync.held then
                        farmSync.held = true
                    end
                end
            end
            if TargetPart and (ShouldKeepEscortTitans(#ValidNapes) or ShouldKeepSuppliesTitans(#ValidNapes) or ShouldKeepDefendTitans(#ValidNapes)) then
                TargetPart = nil
            end
            getgenv()._currentTargetNape = TargetPart
            if AttackTitanFound then
                AttackTitanSpawnTime = AttackTitanSpawnTime or now
            else
                AttackTitanSpawnTime = nil
            end
            local attackTitanReady = not AttackTitanFound or (AttackTitanSpawnTime and (now - AttackTitanSpawnTime) >= 5)
            if TargetPart then
                UpdateStatus(ClosestIsBoss and "Attacking Boss..." or "Farming Titans...")
                local currentTitanModel = TargetPart
                while currentTitanModel and currentTitanModel.Parent ~= TitansFolder do
                    currentTitanModel = currentTitanModel.Parent
                end
                if IsShifted then
                    local targetHRP = currentTitanModel:FindFirstChild("HumanoidRootPart")
                    local targetCFrame = targetHRP and targetHRP.CFrame or TargetPart.CFrame
                    root.AssemblyLinearVelocity = V3_ZERO
                    root.CFrame = targetCFrame * CFrame.new(0, 0, 80)
                    local mode = getgenv().MasteryFarmConfig.Mode
                    local doPunch = mode == "Punching" or mode == "Both"
                    local doSkills = mode == "Skill Usage" or mode == "Both"
                    if not targetIsRoaring then
                        if doPunch and (now - lastMasteryPunch) >= 1 then
                            lastMasteryPunch = now
                            PostRemote:FireServer("Attacks", "Slash", true)
                            PostRemote:FireServer("Hitboxes", "Register", TargetPart, nil, masteryComboIndex)
                            masteryComboIndex = masteryComboIndex + 1
                            if masteryComboIndex > 4 then masteryComboIndex = 1 end
                        end
                        if doSkills and SlotData and SlotData.Skills and SlotData.Skills.Shifter and not getgenv().ShifterSkillsRunning then
                            getgenv().ShifterSkillsRunning = true
                            task.spawn(function()
                                for _, skillId in SlotData.Skills.Shifter do
                                    local idNum = tonumber(skillId)
                                    if idNum and idNum ~= 200 and idNum ~= 300 and idNum ~= 400 and idNum ~= 210 and idNum ~= 211 and idNum ~= 306 and idNum ~= 308 and idNum ~= 402 and idNum ~= 403 and idNum ~= 407 then
                                        GetRemote:InvokeServer("S_Skills", "Usage", tostring(skillId), false)
                                    end
                                    task.wait(1)
                                end
                                getgenv().ShifterSkillsRunning = false
                            end)
                        end
                    end
                    task.wait(0.05)
                    continue
                end
                local titanHRP = currentTitanModel:FindFirstChild("HumanoidRootPart")
                local targetHeightPos
                if CurWeapon == "Spears" then
                    targetHeightPos = TargetPart.Position + Vector3.new(0, KA.SpearHover + ((TargetPart == BossHitPoint) and 80 or 0), 0)
                elseif titanHRP then
                    targetHeightPos = (titanHRP.CFrame * CFrame.new(0, getgenv().AutoFarmConfig.HeightOffset, 30)).Position
                else
                    targetHeightPos = TargetPart.Position + Vector3.new(0, getgenv().AutoFarmConfig.HeightOffset, 0)
                end
                if getgenv().AutoFarmConfig.MovementMode == "Hover" then
                    local dir = targetHeightPos - RootPos
                    root.AssemblyLinearVelocity = dir.Magnitude > 1 and dir.Unit * getgenv().AutoFarmConfig.MoveSpeed or V3_ZERO
                else
                    root.AssemblyLinearVelocity = (os.clock() < farmSync.velUntil) and farmSync.velVec or V3_ZERO
                    root.CFrame = CFrame.new(targetHeightPos)
                end
                if not attackTitanReady then task.wait(0.05) continue end
                local dx = root.Position.X - TargetPart.Position.X
                local dz = root.Position.Z - TargetPart.Position.Z
                local BladeBroken = false
                if CurWeapon == "Blades" then
                    local bchar = LocalPlayer.Character
                    local brig = bchar and bchar:FindFirstChild("Rig_" .. LocalPlayer.Name)
                    if brig and IsBladeBroken(brig) then BladeBroken = true end
                end
                local syncOk = true
                if KA.SwingSync and CurWeapon == "Blades" and (now - farmSync.ack) < KA.SwingSyncHold then
                    syncOk = false
                end
                if not targetIsRoaring and not BladeBroken and syncOk and (dx*dx + dz*dz) <= AttackRangeSq and (now - LastAttack) >= getgenv().AutoFarmConfig.AttackCooldown then
                    LastAttack = now
                    local hitTargets = { TargetPart }
                    local hitCap = getgenv().MultiHitCount
                    local keepFloor = TsKeepFloor()
                    if keepFloor > 0 then hitCap = math.max(1, math.min(hitCap, #ValidNapes - keepFloor)) end
                    if getgenv().MultiHit and KA.TailFix then
                        local pool = {}
                        for i = 1, #ValidNapes do
                            local n = ValidNapes[ i ]
                            if n ~= TargetPart and n.Parent then
                                local tm = n.Parent.Parent.Parent
                                if not tm:GetAttribute("Dead") then
                                    pool[ #pool + 1 ] = { n = n, h = farmSync.hits[ tm ] or 0, i = i }
                                end
                            end
                        end
                        table.sort(pool, function(a, b)
                            if a.h ~= b.h then return a.h < b.h end
                            return a.i < b.i
                        end)
                        for k = 1, math.min(#pool, hitCap - 1) do
                            hitTargets[ #hitTargets + 1 ] = pool[ k ].n
                        end
                    elseif getgenv().MultiHit then
                        local count = 1
                        for i = 1, #ValidNapes do
                            if count >= hitCap then break end
                            local n = ValidNapes[ i ]
                            if n ~= TargetPart and n.Parent then
                                local tm = n.Parent.Parent.Parent
                                if not tm:GetAttribute("Dead") then
                                    table.insert(hitTargets, n)
                                    count = count + 1
                                end
                            end
                        end
                    end
                    if CurWeapon == "Blades" then
                        farmSync.SlotData = SlotData
                        if not farmSync.Swing(root, hitTargets, TargetPart) then LastAttack = 0 end
                    else
                        if not farmSync.Spear(root, hitTargets, (TargetPart == BossHitPoint) and TargetPart or nil) then LastAttack = 0 end
                    end
                end
            else
                root.AssemblyLinearVelocity = V3_ZERO
            end
            task.wait(0.05)
        end
    end)
end
function AutoFarm:Stop()
    self._running = false
    getgenv()._colossalCannonRunning = false
    getgenv()._colossalPhase2Running = false
end
local noclipConn = nil
local function SetNoclip(enabled)
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    if not enabled then
        local char = LocalPlayer.Character
        if char then
            for _, p in char:GetDescendants() do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
        return
    end
    noclipConn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        for _, p in char:GetDescendants() do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end
local lastMissionState = false
local crashCheckRunning = false
local function StartCrashDetection()
    if crashCheckRunning then return end
    crashCheckRunning = true
    task.spawn(function()
        while crashCheckRunning do
            task.wait(10)
            if not getgenv().AutoRejoin then continue end
            if isLobby then continue end
            if not AutoFarm._running then continue end
            local titans = workspace:FindFirstChild("Titans")
            local unclimbable = workspace:FindFirstChild("Unclimbable")
            if not titans and not unclimbable then
                task.wait(10)
                titans = workspace:FindFirstChild("Titans")
                unclimbable = workspace:FindFirstChild("Unclimbable")
                if not titans and not unclimbable then
                    sessionStats.crashes = sessionStats.crashes + 1
                    SaveSessionStats()
                    Library:Notify({
                        Title = "Auto Rejoin",
                        Description = "Crash detected! Rejoining... (" .. sessionStats.crashes .. " total)",
                        Time = 5
                    })
                    AutoFarm:Stop()
                    task.wait(0.5)
                    pcall(function() GetRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
                    task.wait(0.5)
                    pcall(function() TeleportService:Teleport(14916516914, LocalPlayer) end)
                end
            end
        end
    end)
end
local function StopCrashDetection()
    crashCheckRunning = false
end
local function FormatTable(tbl)
    local str = ""
    for k, v in tbl do
        str ..= string.format("%s: %s\n", k, tostring(v))
    end
    return str ~= "" and str or "None"
end
local GetPerkRarity
local function FormatItems(tbl)
    local str = ""
    for name, qty in tbl do
        name = string.gsub(name, "_", " ")
        str ..= string.format("[+] %s (x%s)\n", name, qty)
    end
    return str ~= "" and str or "None"
end
local data = {
    Stats = {},
    Total = {},
    Items = {},
    Special = {}
}
local path = statDir .. "games_played.txt"
if not isfile(path) then writefile(path, "0") end
local gamesPlayed = tonumber(readfile(path)) or 0
local webhook
local Flag
local Alert = { q = {}, accPath = statDir .. "wh_round.json" }
function Alert.url()
    local u = tostring(KA.Webhook or ""):match("^%s*(.-)%s*$") or ""
    for _, host in { "discord%.com", "discordapp%.com", "canary%.discord%.com", "ptb%.discord%.com" } do
        if u:match("^https://" .. host .. "/api/webhooks/%d+/[%w_%-]+$") then return u end
    end
    return nil
end
function Alert.num(n)
    local s, k = tostring(math.floor(tonumber(n) or 0)), 0
    repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
    return s
end
function Alert.block(list)
    local s = table.concat(list, "\n")
    if s == "" then s = "None" end
    if #s > 990 then s = s:sub(1, 987) .. "..." end
    return "```\n" .. s .. "\n```"
end
function Alert.embed(title, color, fields, ping)
    return {
        content = (ping and KA.WebhookPing) and "@everyone" or nil,
        embeds = { {
            title = title, color = color, fields = fields,
            footer = { text = "Kaitan AOTR | " .. LocalPlayer.Name },
            timestamp = DateTime.now():ToIsoDate(),
        } },
    }
end
function Alert.push(Payload, urgent)
    if not Alert.url() then return end
    if urgent then table.insert(Alert.q, 1, Payload) else Alert.q[ #Alert.q + 1 ] = Payload end
    while #Alert.q > 8 do table.remove(Alert.q) end
    if Alert.busy then return end
    Alert.busy = true
    task.spawn(function()
        local fn = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
        while #Alert.q > 0 do
            local gap = 2.5 - (os.clock() - (Alert.lastAt or -10))
            if gap > 0 then task.wait(gap) end
            local p = table.remove(Alert.q, 1)
            local u = Alert.url()
            if not (fn and u and p) then Alert.q = {} break end
            Alert.sending = true
            local ok, res = pcall(fn, { Url = u, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = HttpService:JSONEncode(p) })
            Alert.sending = false
            Alert.lastAt = os.clock()
            local code = ok and type(res) == "table" and tonumber(res.StatusCode) or nil
            if code == 429 then
                local ra = 5
                pcall(function() ra = tonumber(HttpService:JSONDecode(res.Body).retry_after) or 5 end)
                table.insert(Alert.q, 1, p)
                task.wait(math.clamp(ra, 1, 60))
            elseif not ok or (code and (code < 200 or code >= 300)) then
            end
        end
        Alert.busy = false
    end)
end
function Alert.flush(sec)
    local t0 = os.clock()
    while (#Alert.q > 0 or Alert.sending) and os.clock() - t0 < (sec or 3) do task.wait(0.1) end
end
function Alert.each(t, fn)
    if type(t) ~= "table" then return end
    for k, v in t do
        if type(v) == "string" then fn(v, 1) else fn(tostring(k), tonumber(v) or 1) end
    end
end
function Alert.rare(ob)
    local out = {}
    for _, key in { "Perks", "Drops", "Cosmetics" } do
        Alert.each(ob[ key ], function(nm, q)
            local r = Claim.RarityOf(nm)
            if r and (Claim.RANK[ r ] or 0) >= 5 and r ~= "Exclusive" then
                local k = (key == "Perks" and "Perk: " or "") .. nm .. " (" .. r .. ")"
                out[ k ] = (out[ k ] or 0) + q
            end
        end)
    end
    return out
end
function Alert.accRead()
    local a
    pcall(function() if isfile(Alert.accPath) then a = HttpService:JSONDecode(readfile(Alert.accPath)) end end)
    if type(a) ~= "table" then a = {} end
    a.games = tonumber(a.games) or 0
    a.cur = type(a.cur) == "table" and a.cur or {}
    a.items = type(a.items) == "table" and a.items or {}
    a.t0 = tonumber(a.t0) or os.time()
    return a
end
function Alert.round(ob, rare)
    if not Alert.url() then return end
    local a = Alert.accRead()
    a.games = a.games + 1
    for _, k in { "Gold", "XP", "Gems", "Shards", "BP_XP" } do
        local n = tonumber(ob[ k ])
        if n and n > 0 then a.cur[ k ] = (tonumber(a.cur[ k ]) or 0) + n end
    end
    local function add(pre) return function(nm, q) local k = pre .. nm a.items[ k ] = (tonumber(a.items[ k ]) or 0) + q end end
    Alert.each(ob.Perks, add("Perk: "))
    Alert.each(ob.Drops, add(""))
    Alert.each(ob.Cosmetics, add(""))
    Alert.each(ob.Chests, add("Chest: "))
    local hasRare = type(rare) == "table" and next(rare) ~= nil
    if a.games < KA.WebhookEvery and not hasRare then
        pcall(function() writefile(Alert.accPath, HttpService:JSONEncode(a)) end)
        return
    end
    local got = {}
    for _, k in { "Gold", "XP", "Gems", "Shards", "BP_XP" } do
        if a.cur[ k ] then got[ #got + 1 ] = (k:gsub("_", " ")) .. ": " .. Alert.num(a.cur[ k ]) end
    end
    local names = {}
    for k in a.items do names[ #names + 1 ] = k end
    table.sort(names)
    for _, k in names do got[ #got + 1 ] = k .. (a.items[ k ] > 1 and (" x" .. a.items[ k ]) or "") end
    local acct = { "Level: " .. tostring(LocalPlayer:GetAttribute("Level") or "-") }
    pcall(function()
        local SlotData = GetSlotData()
        if type(SlotData) == "table" then
            local p, c = SlotData.Progression or {}, SlotData.Currency or {}
            acct[ #acct + 1 ] = "Prestige: " .. tostring(p.Prestige or "-")
            acct[ #acct + 1 ] = "Gold: " .. Alert.num(c.Gold)
            acct[ #acct + 1 ] = "Gems: " .. Alert.num(c.Gems)
        end
    end)
    acct[ #acct + 1 ] = "Flag: " .. ((Flag and Flag.text and Flag.text()) or "-")
    local sess = { "Games: " .. tostring(sessionStats.gamesPlayed), "Gold/h: " .. Alert.num(GetGoldPerHour()),
        "Games/h: " .. tostring(GetGamesPerHour()), "Time: " .. GetSessionTime() }
    local mins = math.max(1, math.floor((os.time() - a.t0) / 60 + 0.5))
    local fields = {
        { name = "Last " .. a.games .. " games (" .. mins .. " min)", value = Alert.block(got), inline = true },
        { name = "Account", value = Alert.block(acct), inline = true },
        { name = "Session", value = Alert.block(sess), inline = true },
    }
    if hasRare then
        local list = {}
        for nm, q in rare do list[ #list + 1 ] = nm .. (q > 1 and (" x" .. q) or "") end
        fields[ #fields + 1 ] = { name = "Rare Drop", value = Alert.block(list), inline = false }
    end
    Alert.push(Alert.embed(hasRare and "Round Summary - Rare Drop" or "Round Summary", hasRare and 16711680 or 2829617, fields, hasRare), hasRare)
    pcall(function() if delfile then delfile(Alert.accPath) else writefile(Alert.accPath, "{}") end end)
end
Flag = { path = statDir .. "flag.txt" }
function Flag.load()
    local t = {}
    pcall(function()
        if isfile(Flag.path) then
            for line in tostring(readfile(Flag.path)):gmatch("[^\n]+") do
                local k, v = line:match("^(%w+)=(.*)$")
                if k then t[ k ] = v end
            end
        end
    end)
    return t
end
function Flag.save(t)
    pcall(function()
        local out = {}
        for k, v in t do out[ #out + 1 ] = k .. "=" .. tostring(v) end
        writefile(Flag.path, table.concat(out, "\n"))
    end)
end
function Flag.reason()
    local t = Flag.load()
    if t.attr and tostring(t.attr):find("Blacklisted") then return "Blacklisted" end
    return nil
end
function Flag.text()
    local r = Flag.reason()
    return r and ("FLAGGED (" .. r .. ")") or "Clean"
end
function Flag.check()
    local t = Flag.load()
    local before = Flag.reason()
    if LocalPlayer:GetAttribute("Blacklisted") == true then
        t.attr = "Blacklisted"
    elseif isLobby then
        t.attr = ""
    end
    t.data = nil
    Flag.save(t)
    local now = Flag.reason()
    if now and t.alerted ~= now and Alert.url() then
        t.alerted = now
        Flag.save(t)
        Alert.push(Alert.embed("Account Flagged", 16711680, {
            { name = "Reason", value = Alert.block({ now }), inline = false },
            { name = "Account", value = Alert.block({ "Level: " .. tostring(LocalPlayer:GetAttribute("Level") or "-"), "Prestige: " .. tostring(LocalPlayer:GetAttribute("Prestige") or "-") }), inline = false },
        }, true), true)
    elseif not now and t.alerted and t.alerted ~= "" then
        t.alerted = ""
        Flag.save(t)
    end
    return now
end
if Rewards then
    Rewards:GetPropertyChangedSignal("Visible"):Connect(function()
        if not Rewards.Visible then return end
        if KA.DebugFarm then
        end
        getgenv()._missionStartTime = nil
        farmSync.held = false
        AutoFarm.MissionStartTime = nil
        AutoFarm.progressAt = nil
        AutoFarm.lastLiveCount = nil
        gamesPlayed = gamesPlayed + 1
        writefile(statDir .. "games_played.txt", tostring(gamesPlayed))
        if getgenv().AutoReturnLobby and not (getgenv().KA_TSActive or IsTsShouldRun())
            and (tonumber(readfile(returnCounterPath)) or 0) + 1 >= getgenv().ReturnAfterGames then farmSync.returning = true end
        sessionStats.gamesPlayed = sessionStats.gamesPlayed + 1
        local ob = {}
        pcall(function()
            local res = GetRemote:InvokeServer("S_Rewards", "Get", true)
            if type(res) == "table" and type(res.Obtained) == "table" then ob = res.Obtained end
        end)
        sessionStats.totalGold = sessionStats.totalGold + (tonumber(ob.Gold) or 0)
        sessionStats.totalGems = sessionStats.totalGems + (tonumber(ob.Gems) or 0)
        sessionStats.totalXP = sessionStats.totalXP + (tonumber(ob.XP) or 0)
        local rare = {}
        pcall(function() rare = Alert.rare(ob) end)
        if next(rare) then sessionStats.mythicalDrops = sessionStats.mythicalDrops + 1 end
        SaveSessionStats()
        local gamesUntilReturn = tonumber(readfile(returnCounterPath)) or 0
        local willReturn = false
        if getgenv().AutoReturnLobby and not (getgenv().KA_TSActive or IsTsShouldRun()) then
            gamesUntilReturn = gamesUntilReturn + 1
            if gamesUntilReturn >= getgenv().ReturnAfterGames then
                gamesUntilReturn = 0
                willReturn = true
            end
            writefile(returnCounterPath, tostring(gamesUntilReturn))
        elseif gamesUntilReturn >= getgenv().ReturnAfterGames then
            gamesUntilReturn = 0
            writefile(returnCounterPath, "0")
        end
        if not willReturn then farmSync.returning = nil end
        pcall(Alert.round, ob, rare)
        if willReturn then
            Alert.flush(4)
            task.spawn(function()
                GetRemote:InvokeServer("Functions", "Teleport", "Lobby")
            end)
            task.wait(0.5)
            TeleportService:Teleport(14916516914, LocalPlayer)
            task.delay(30, function() farmSync.returning = nil end)
            return
        end
    end)
end
local Perks = {
    Legendary = {
        "Peerless Commander","Indefatigable","Tyrant's Stare","Invincible","Eviscerate",
        "Font of Vitality","Flame Rhapsody","Robust","Sixth Sense","Gear Master",
        "Carnifex","Munitions Master","Sanctified","Wind Rhapsody","Peerless Constitution",
        "Exhumation","Warchief","Peerless Focus","Perfect Form","Courage Catalyst",
        "Aegis","Unparalleled Strength","Perfect Soul"
    },
    Common = {
        "Cripple","Lucky","Enhanced Metabolism","First Aid","Mighty",
        "Fortitude","Hollow","Gear Beginner","Enduring"
    },
    Epic = {
        "Munitions Expert","Gear Expert","Butcher","Resilient","Speedy",
        "Reckless Abandon","Focus","Stalwart Durability","Adrenaline","Safeguard",
        "Warrior","Solo","Mutilate","Trauma Battery","Hardy",
        "Unbreakable","Siphoning","Flawed Release","Luminous","Peerless Strength"
    },
    Rare = {
        "Blessed","Gear Intermediate","Unyielding","Fully Stocked","Forceful",
        "Lightweight","Protection","Mangle","Experimental Shells","Critical Hunter",
        "Tough","Heightened Vitality"
    },
    Secret = {
        "Everlasting Flame","Heavenly Restriction","Adaptation","Maximum Firepower",
        "Soulfeed","Kengo","Black Flash","Font of Inspiration","Explosive Fortune",
        "Immortal","Art of War","Tatsujin","Founder's Blessing","Unwavering Belief"
    }
}
local PerkRarityMap = {}
for rarity, names in Perks do
    for _, name in names do PerkRarityMap[ name ] = rarity end
end
local Talents = {
    "Blitzblade","Crescendo","Swiftshot","Surgeshot","Guardian","Deflectra",
    "Mendmaster","Cooldown Blitz","Stalwart","Stormcharged","Aegisurge","Riposte",
    "Lifefeed","Vitalize","Gem Fiend","Luck Boost","EXP Boost","Gold Boost",
    "Furyforge","Quakestrike","Assassin","Amputation","Steel Frame","Resilience",
    "Vengeflare","Flashstep","Omnirange","Tactician","Gambler","Overslash",
    "Afterimages","Necromantic","Thanatophobia","Apotheosis","Bloodthief",
    "Supernova"
}
local Perk_Level_XP = {
    Common    = {50, 100, 150, 200, 250, 300, 350, 400, 450, 500},
    Rare      = {125, 250, 375, 500, 625, 750, 875, 1000, 1125, 1250},
    Epic      = {250, 500, 750, 1000, 1250, 1500, 1750, 2000, 2250, 2500},
    Legendary = {500, 1000, 1500, 2000, 2500, 3000, 3500, 4000, 4500, 5000},
    Secret    = {2000, 4000, 6000, 8000, 10000, 12000, 14000, 16000, 18000, 20000},
}
local Perk_Base_XP = {
    Common    = 100,
    Rare      = 250,
    Epic      = 625,
    Legendary = 2500,
    Secret    = 10000,
}
local Blades_Critical = {
    "1","2","3","4","5","6","7","8","9","10","11","12","13",
    "14","15","16","17","18","19","20","21","22","23","24","25"
}
local Blades_Damage = {
    "1","2","3","4","5","6","7","8","9","10","11","12","13",
    "26","27","28","29","30","31","32","33","34","35","36","37"
}
local Spears_Critical = {
    "113","114","115","116","117","118","119","120",
    "121","122","123","124","125",
    "126","127","128","129","130","131","132",
    "133","134","135","136","137"
}
local Spears_Damage = {
    "113","114","115","116","117","118","119","120",
    "121","122","123","124","125",
    "138","139","140","141","142","143","144",
    "145","146","147","148","149"
}
local Defense_Health = {
    "38","39","40","41","42","43","44","45",
    "46","47","48","49","50","51","52","53","54","55","56","57"
}
local Defense_Damage_Reduction = {
    "38","39","40","41","42","43","44","45",
    "58","59","60","61","62","63","64","65","66","67","68","69"
}
local Support_Regen = {
    "70","71","72","73","74","75","76","77","78","79","80",
    "81","82","83","84","85","86","87","88","89"
}
local Support_Cooldown_Reduction = {
    "70","71","72","73","74","75","76","77","78","79","80",
    "90","91","92","93","94","95","96","97","98"
}
local Missions = {
    ["Shiganshina"] = { "Skirmish", "Breach", "Random" },
    ["Trost"] = { "Skirmish", "Protect", "Random" },
    ["Outskirts"] = { "Skirmish", "Escort", "Random" },
    ["Forest"] = { "Skirmish", "Guard", "Random" },
    ["Utgard"] = { "Skirmish", "Defend", "Random" },
    ["Docks"] = { "Skirmish", "Stall", "Random" },
    ["Stohess"] = { "Skirmish", "Random" },
    ["Chapel"] = {"Skirmish", "Random"},
    ["Colossal"] = { "Random" },
    ["Waves"] = { "Waves" }
}
local RaidObjectives = {
    ["Trost"]       = "Attack Titan",
    ["Shiganshina"] = "Armored Titan",
    ["Stohess"]     = "Female Titan",
    ["Colossal"]    = "Colossal Titan",
}
local RaidMapNames = {
    ["Trost"]       = "Trost",
    ["Shiganshina"] = "Shiganshina",
    ["Stohess"]     = "Stohess",
    ["Colossal"]    = "Shiganshina",
}
local SkillPaths = {
    Blades = { Damage = Blades_Damage, Critical = Blades_Critical },
    Spears = { Damage = Spears_Damage, Critical = Spears_Critical },
    Defense = { Health = Defense_Health, ["Damage Reduction"] = Defense_Damage_Reduction },
    Support = { Regen = Support_Regen, ["Cooldown Reduction"] = Support_Cooldown_Reduction }
}
function GetPerkRarity(perkName)
    return PerkRarityMap[ perkName ]
end
local function GetPerkXP(rarity, level)
    local base = Perk_Base_XP[ rarity ] or 0
    return base * math.max(level, 1)
end
local function UseButton(button)
    if not button or not button.Parent then return false end
    if not button.Visible then return false end
    if GuiService.MenuIsOpen then
        Vim:SendKeyEvent(true, Enum.KeyCode.Escape, false, game)
        Vim:SendKeyEvent(false, Enum.KeyCode.Escape, false, game)
        task.wait(0.1)
    end
    GuiService.SelectedObject = button
    task.wait(0.05)
    Vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
    Vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    return true
end
local _deleteMapRunning = false
local function DeleteMap()
    if _deleteMapRunning or not getgenv().DeleteMap or getgenv().KA_TSActive or IsTsShouldRun() or not workspace:FindFirstChild("Climbable") then return end
    if MapData and MapData.Map and MapData.Map.Type == "Raids" then return end
    task.spawn(function()
        _deleteMapRunning = true
        while getgenv().DeleteMap do
            if not workspace:FindFirstChild("Climbable") then break end
            if getgenv().KA_TSActive or IsTsShouldRun() then break end
            if MapData and MapData.Map and MapData.Map.Type == "Raids" then break end
            for i, v in workspace.Climbable:GetChildren() do v:Destroy() end
            for i, v in workspace.Unclimbable:GetChildren() do
                if v.Name ~= "Reloads" and v.Name ~= "Objective" and v.Name ~= "Cutscene" then
                    v:Destroy()
                end
            end
            task.wait(3)
        end
        _deleteMapRunning = false
    end)
end
local GetCachedRefillPart
local function ExecuteImmediateAutomation()
    if getgenv().AutoSkip then
        local skip = INTERFACE:FindFirstChild("Skip")
        if skip and skip.Visible then
            for i = 1, 5 do
                local interact = skip:FindFirstChild("Interact")
                if interact then
                    UseButton(interact)
                end
                task.wait(0.3)
                if not skip.Visible then break end
            end
        end
    end
    if getgenv().AutoChest then
        local chests = INTERFACE:FindFirstChild("Chests")
        if chests and chests.Visible then
            local free = chests:FindFirstChild("Free")
            local premium = chests:FindFirstChild("Premium")
            local finish = chests:FindFirstChild("Finish")
            if free and free.Visible then
                UseButton(free)
                repeat task.wait(0.5) until not free.Visible or not chests.Visible
            end
            if premium and premium.Visible and getgenv().OpenSecondChest then
                task.wait(0.5)
                if premium.Visible then
                    UseButton(premium)
                    repeat task.wait(0.5) until not premium.Visible or not chests.Visible
                end
            end
            if finish and finish.Visible then
                task.wait(0.3)
                UseButton(finish)
            end
        end
    end
    if getgenv().KA_TSActive or IsTsShouldRun() then
        local rg = INTERFACE:FindFirstChild("Rewards")
        if rg and rg.Visible then
            if not farmSync.preLeave then
                farmSync.preLeave = true
                pcall(function()
                    LastPlayerDataTime = 0
                    local SlotData = GetSlotData()
                    if SlotData and type(SlotData.Quests) == "table" then TsSaveSpears(SlotData.Quests.Spears) end
                end)
            end
            local btns = rg:FindFirstChild("Main"); btns = btns and btns:FindFirstChild("Info")
            btns = btns and btns:FindFirstChild("Main"); btns = btns and btns:FindFirstChild("Buttons")
            local leave = btns and btns:FindFirstChild("Leave_2")
            if leave then for _ = 1, 3 do UseButton(leave); task.wait(0.35); if not rg.Visible then break end end ; ArmLeaveWatchdog() end
        end
    elseif getgenv().AutoRetry and not farmSync.returning then
        local rewardsGui = INTERFACE:FindFirstChild("Rewards")
        if rewardsGui and rewardsGui.Visible then
            local retryBtn = rewardsGui:FindFirstChild("Main")
                and rewardsGui.Main:FindFirstChild("Info")
                and rewardsGui.Main.Info:FindFirstChild("Main")
                and rewardsGui.Main.Info.Main:FindFirstChild("Buttons")
                and rewardsGui.Main.Info.Main.Buttons:FindFirstChild("Retry")
            if not retryBtn or not retryBtn.Visible then
                for _, btn in rewardsGui:GetDescendants() do
                    if (btn:IsA("TextButton") or btn:IsA("ImageButton")) and btn.Visible and btn.Active then
                        if btn.Name == "Retry" or (btn:IsA("TextButton") and btn.Text:find("Retry")) then
                            retryBtn = btn
                            break
                        end
                    end
                end
            end
            if retryBtn and retryBtn.Visible and retryBtn.Active then
                task.wait(0.5)
                local clicked = false
                clicked = UseButton(retryBtn)
                if not clicked then
                    GuiService.SelectedObject = retryBtn
                    task.wait(0.1)
                    Vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                    Vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                    clicked = true
                end
                if not clicked then
                    local pos = retryBtn.AbsolutePosition + retryBtn.AbsoluteSize / 2
                    Vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
                    task.wait(0.1)
                    Vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
                    clicked = true
                end
                if clicked then
                end
            else
                task.wait(0.5)
            end
        end
    end
end
local function RollFamily(targets, rarities)
    if not PlayerGui.Interface.Customisation.Visible then return end
    local familyString = PlayerGui.Interface.Customisation.Family.Family.Title.Text
    local familyName = targets and string.lower(string.split(familyString, " ")[1]) or nil
    local familyRarity = string.lower(string.match(familyString, "%((.-)%)") or "")
    local stopRolling = false
    if targets and familyName and table.find(targets, familyName) then stopRolling = true end
    if rarities and table.find(rarities, familyRarity) then stopRolling = true end
    if familyRarity == "mythical" then stopRolling = true end
    if stopRolling then
        getgenv().AutoRoll = false
        pcall(function()
            if Library and Library.Toggles and Library.Toggles.AutoRollToggle then
                Library.Toggles.AutoRollToggle:SetValue(false)
            end
        end)
        if familyRarity == "mythical" and webhook and webhook ~= "" then
            local rareMythicals = {"helos", "fritz", "reiss", "tybur"}
            local isRareMythical = false
            for _, name in rareMythicals do
                if string.find(string.lower(familyString), name) then
                    isRareMythical = true
                    break
                end
            end
            local Payload = {
                content = isRareMythical and "RARE MYTHICAL! @everyone" or "MYTHICAL FAMILY! @everyone",
                embeds = {{
                    title = "Family Roll",
                    color = isRareMythical and 16711680 or 16750848,
                    fields = {
                        {
                            name = "Information",
                            value = "```\n" ..
                                "User: " .. LocalPlayer.Name .. "\n" ..
                                "Family: " .. tostring(familyString) .. "\n" ..
                                "Rare Mythical: " .. (isRareMythical and "YES" or "No") .. "\n" ..
                                "\n```",
                            inline = true
                        }
                    },
                    footer = { text = "TITANIC HUB • " .. DateTime.now():FormatLocalTime("LTS", "en-us") },
                    timestamp = DateTime.now():ToIsoDate()
                }}
            }
            request({
                Url = webhook,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode(Payload)
            })
        end
        pcall(function()
            Library:Notify({
                Title = "TITANIC HUB",
                Description = "Target family rolled: " .. familyString,
                Time = 5,
            })
        end)
        return
    end
    if PlayerGui.Interface.Warning.Prompt.Visible then
        UseButton(PlayerGui.Interface.Warning.Prompt.Main.Yes)
        task.wait(0.5)
    end
    if FamilyFrame and not FamilyFrame.Visible then
        UseButton(PlayerGui.Interface.Customisation.Categories.Family.Interact)
        task.wait(1)
    end
    if RollButton then
        UseButton(RollButton)
    end
end
local lastReloadTime = 0
local autoReloadEnabled = (KA.AutoReload ~= false)
local autoRefillEnabled = (KA.AutoReload ~= false)
local isReloading = false
local function GetWeaponHUDFrame()
    local HUD = INTERFACE:FindFirstChild("HUD")
    if not HUD then return nil end
    local top = HUD:FindFirstChild("Main") and HUD.Main:FindFirstChild("Top")
    if not top then return nil end
    return top:FindFirstChild("7")
end
local function GetBladeCount()
    local frame7 = GetWeaponHUDFrame()
    if not frame7 then return nil end
    local blades = frame7:FindFirstChild("Blades")
    if not blades then return nil end
    local sets = blades:FindFirstChild("Sets")
    if not sets then return nil end
    return tonumber(sets.Text:match("(%d+)"))
end
local function FindGasTanksRefill(parent)
    if not parent then return nil end
    for _, d in parent:GetDescendants() do
        if d.Name == "GasTanks" then
            local r = d:FindFirstChild("Refill")
            if r then return r end
        end
    end
    return nil
end
local function GetRefillPart()
    local unclimbable = workspace:FindFirstChild("Unclimbable")
    if unclimbable then
        local reloads = unclimbable:FindFirstChild("Reloads")
        if reloads then
            local gasTanks = reloads:FindFirstChild("GasTanks")
            if gasTanks then
                local refill = gasTanks:FindFirstChild("Refill")
                if refill then return refill end
            end
        end
        local props = unclimbable:FindFirstChild("Props")
        if props then
            local hq = props:FindFirstChild("HQ")
            if hq then
                local gasTank = hq:FindFirstChild("GasTanks")
                if gasTank then
                    local refill = gasTank:FindFirstChild("Refill")
                    if refill then return refill end
                end
                for _, child in hq:GetChildren() do
                    local refill = child:FindFirstChild("Refill")
                    if refill then return refill end
                end
            end
        end
        local camps = unclimbable:FindFirstChild("Camps")
        if camps then local r = FindGasTanksRefill(camps); if r then return r end end
        local p = unclimbable:FindFirstChild("Refill", true)
        if p then return p end
    end
    return FindGasTanksRefill(workspace:FindFirstChild("Climbable"))
        or (workspace:FindFirstChild("Climbable") and workspace.Climbable:FindFirstChild("Refill", true))
        or workspace:FindFirstChild("Refill", true)
end
do
    local cachedPart, cachedAt = nil, 0
    GetCachedRefillPart = function()
        if cachedPart and cachedPart.Parent and (os.clock() - cachedAt) < 3 then return cachedPart end
        cachedPart, cachedAt = GetRefillPart(), os.clock()
        return cachedPart
    end
end
local function GetWeaponType()
    local frame7 = GetWeaponHUDFrame()
    if not frame7 then return nil end
    local bladesFrame = frame7:FindFirstChild("Blades")
    local spearsFrame = frame7:FindFirstChild("Spears")
    if bladesFrame and bladesFrame.Visible then return "Blades" end
    if spearsFrame and spearsFrame.Visible then return "Spears" end
    return nil
end
local lastBladeReloadTime = 0
local lastRefillTime = 0
function farmSync.RefillsLeft() return tonumber(LocalPlayer:GetAttribute("Refills")) end
function farmSync.RefillTrip(rpart, done, what)
    local t0 = os.clock()
    while os.clock() < (farmSync.dodgeUntil or 0) and os.clock() - t0 < 10 do task.wait(0.2) end
    if farmSync.tripCF or os.clock() < (farmSync.dodgeUntil or 0) then return nil end
    local before = farmSync.RefillsLeft()
    local mine
    pcall(function()
        local p = (rpart.CFrame * CFrame.new(0, 0, -6)).Position
        mine = CFrame.new(p.X, rpart.Position.Y + 3, p.Z)
        farmSync.tripCF = mine
        task.wait(1)
        local ch = LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp and firetouchinterest then
            pcall(function() firetouchinterest(hrp, rpart, 0) task.wait(0.1) firetouchinterest(hrp, rpart, 1) end)
        end
        PostRemote:FireServer("Attacks", "Reload", rpart)
        local t = os.clock()
        repeat task.wait(0.25) until os.clock() - t > 5 or done()
        task.wait(0.3)
    end)
    if mine and farmSync.tripCF == mine then farmSync.tripCF = nil end
    local after = farmSync.RefillsLeft()
    return before ~= nil and after ~= nil and after < before
end
local function HandleWeaponReload()
    if not autoReloadEnabled then return end
    if isReloading then return end
    if isLobby then return end
    if os.clock() - lastReloadTime < getgenv().AutoFarmConfig.ReloadCooldown then return end
    local HUD = INTERFACE:FindFirstChild("HUD")
    if not HUD then return end
    local weaponType = GetWeaponType()
    if not weaponType then return end
    local canRefill = (farmSync.RefillsLeft() or 1) > 0 and (os.clock() - (farmSync.refillFailAt or 0)) > 20
    if weaponType == "Blades" then
        local char = LocalPlayer.Character
        local rig = char and char:FindFirstChild("Rig_" .. LocalPlayer.Name)
        local current = GetBladeCount() or 0
        local broken = rig and IsBladeBroken(rig)
        local segLeft = rig and BladeSegmentsLeft(rig) or 7
        local swapStuck = (farmSync.swapFails or 0) >= 2
        if (current == 0 or swapStuck) and segLeft <= 2 and autoRefillEnabled and canRefill then
            local rpart = GetCachedRefillPart()
            if rpart and AutoFarm._running and not farmSync.tripCF then
                isReloading = true
                lastReloadTime = os.clock()
                lastRefillTime = os.clock()
                task.spawn(function()
                    local ok = farmSync.RefillTrip(rpart, function()
                        local r2 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Rig_" .. LocalPlayer.Name)
                        return (GetBladeCount() or 0) > current or (swapStuck and r2 and BladeSegmentsLeft(r2) > 2)
                    end, "blade")
                    if ok then farmSync.swapFails = 0 end
                    if ok == false then farmSync.refillFailAt = os.clock() lastRefillTime = 0 end
                    isReloading = false
                end)
                return
            end
            if farmSync.tripCF then return end
            isReloading = true
            lastReloadTime = os.clock()
            lastRefillTime = os.clock()
            local before = tonumber(LocalPlayer:GetAttribute("Refills"))
            pcall(function() PostRemote:FireServer("Attacks", "Reload") end)
            task.delay(3, function()
                if tonumber(LocalPlayer:GetAttribute("Refills")) == before then farmSync.refillFailAt = os.clock() lastRefillTime = 0 end
                isReloading = false
            end)
            return
        end
        if broken and current > 0 and (os.clock() - lastRefillTime) > 6 then
            isReloading = true
            lastReloadTime = os.clock()
            lastBladeReloadTime = os.clock()
            if os.clock() - (getgenv()._swapLogAt or 0) > 20 then getgenv()._swapLogAt = os.clock();  end
            pcall(function() GetRemote:InvokeServer("Blades", "Reload") end)
            task.delay(0.5, function() isReloading = false end)
            task.delay(1.5, function()
                local r2 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Rig_" .. LocalPlayer.Name)
                if r2 and IsBladeBroken(r2) then
                    farmSync.swapFails = (farmSync.swapFails or 0) + 1
                else
                    farmSync.swapFails = 0
                end
            end)
            return
        end
    elseif weaponType == "Spears" then
        local _, freeN, _, hasRig = farmSync.SpearFree(LocalPlayer.Character)
        if not hasRig then return end
        if KA.InfiniteSpear and not farmSync.inf.dead then return end
        if freeN == 0 and autoRefillEnabled and canRefill and not farmSync.Swinging then
            local rpart = GetCachedRefillPart()
            if rpart and AutoFarm._running and not farmSync.tripCF then
                isReloading = true
                lastReloadTime = os.clock()
                lastRefillTime = os.clock()
                task.spawn(function()
                    local ok = farmSync.RefillTrip(rpart, function()
                        local c2 = LocalPlayer.Character
                        local _, n2 = farmSync.SpearFree(c2)
                        return n2 >= (tonumber(c2 and c2:GetAttribute("Max_Spears")) or 1)
                    end, "spear")
                    if ok == false then farmSync.refillFailAt = os.clock() end
                    isReloading = false
                end)
            end
        end
    end
end
task.spawn(function()
    while true do
        pcall(HandleWeaponReload)
        task.wait(0.5)
    end
end)
task.spawn(function()
    if isLobby or isMenu then return end
    local stuckAt = nil
    while true do
        task.wait(1)
        pcall(function()
            local rg = INTERFACE:FindFirstChild("Rewards")
            if not (rg and rg.Visible) then
                stuckAt = nil
                return
            end
            stuckAt = stuckAt or os.clock()
            if os.clock() - stuckAt < KA.RetryStuckSec then return end
            local btns = rg:FindFirstChild("Main")
            btns = btns and btns:FindFirstChild("Info")
            btns = btns and btns:FindFirstChild("Main")
            btns = btns and btns:FindFirstChild("Buttons")
            local leave = btns and btns:FindFirstChild("Leave_2")
            if not leave then return end
            for _ = 1, 4 do
                UseButton(leave)
                task.wait(0.35)
                if not rg.Visible then break end
            end
            ArmLeaveWatchdog()
            stuckAt = nil
        end)
    end
end)

if KA.WaveFarming and not isLobby and not isMenu then
    task.spawn(function()
        local WaveLabel = nil
        local WaveScanAt = 0
        local LeaveFiredAt = 0
        local function WavesClearedNow()
            if WaveLabel and WaveLabel.Parent then
                local Found = tostring(WaveLabel.Text):lower():match("^waves cleared%s*%[%d+%s*/%s*%d+%]")
                if Found then
                    local Number = tonumber(tostring(WaveLabel.Text):match("%[(%d+)%s*/"))
                    if Number then return Number end
                end
                WaveLabel = nil
            end
            if (os.clock() - WaveScanAt) < 1 then return nil end
            WaveScanAt = os.clock()
            local PlayerGuiLocal = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if not PlayerGuiLocal then return nil end
            for _, Descendant in PlayerGuiLocal:GetDescendants() do
                if Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") then
                    local Content = tostring(Descendant.Text):lower()
                    if Content:match("^waves cleared%s*%[%d+%s*/%s*%d+%]") then
                        WaveLabel = Descendant
                        return tonumber(Content:match("%[(%d+)%s*/"))
                    end
                end
            end
            return nil
        end
        while KA.WaveFarming do
            task.wait(1)
            pcall(function()
                local Character = LocalPlayer.Character
                local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
                local IsDead = Humanoid and Humanoid.Health <= 0
                local Cleared = WavesClearedNow()
                local ReachedMax = Cleared ~= nil and Cleared >= KA.WaveMax
                if not (IsDead or ReachedMax) then return end
                if (os.clock() - LeaveFiredAt) < 15 then return end
                LeaveFiredAt = os.clock()
                ArmLeaveWatchdog()
                task.spawn(function() GetRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
            end)
        end
    end)
end


if KA.WaveFarming and not isLobby and not isMenu then
    task.spawn(function()
        local EmptySince = nil
        local LastTry = 0
        local function WaveStations()
            local List = {}
            local Folder = workspace:FindFirstChild("Unclimbable")
            Folder = Folder and Folder:FindFirstChild("Objective")
            Folder = Folder and Folder:FindFirstChild("Waves")
            if not Folder then return List end
            for _, Descendant in Folder:GetDescendants() do
                if Descendant.Name == "Refill" then List[#List + 1] = Descendant end
            end
            return List
        end
        local function StationPos(Station)
            if Station:IsA("BasePart") then return Station.Position end
            if Station:IsA("Model") then return Station:GetPivot().Position end
            local Part = Station:FindFirstChildWhichIsA("BasePart", true)
            return Part and Part.Position or nil
        end
        local function RigBrokenNow()
            local Character = LocalPlayer.Character
            local Rig = Character and Character:FindFirstChild("Rig_" .. LocalPlayer.Name)
            if not Rig then return false, 7 end
            return IsBladeBroken(Rig), BladeSegmentsLeft(Rig)
        end
        local function DoWaveRefill()
            local Character = LocalPlayer.Character
            local Root = Character and Character:FindFirstChild("HumanoidRootPart")
            if not Root then return false end
            local Stations = WaveStations()
            if #Stations == 0 then return false end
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
            if not Best then return false end
            local Pos = StationPos(Best)
            if not Pos then return false end
            local Dest = CFrame.new(Pos.X, Pos.Y + 3, Pos.Z)
            local Mine = Dest
            farmSync.tripCF = Mine
            local function StillBroken()
                local BrokenNow, Segments = RigBrokenNow()
                return BrokenNow or Segments <= 2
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
            local Success = false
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
                    pcall(function() PostRemote:FireServer("Attacks", "Reload", Best) end)
                end
                local Started = os.clock()
                while (os.clock() - Started) < 5 and StillBroken() do task.wait(0.2) end
                if not StillBroken() then
                    Success = true
                    break
                end
            end
            if farmSync.tripCF == Mine then farmSync.tripCF = nil end
            return Success
        end
        while KA.WaveFarming do
            task.wait(0.4)
            pcall(function()
                if farmSync.tripCF or farmSync.swinging then return end
                local Broken, Segments = RigBrokenNow()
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
                DoWaveRefill()
                EmptySince = nil
            end)
        end
    end)
end

if KA.WaveFarming and not isLobby and not isMenu then
    local function CleanUpperText(Label)
        if not Label or not Label:IsA("TextLabel") and not Label:IsA("TextButton") then return "" end
        return tostring(Label.Text):upper():gsub("^%s+", ""):gsub("%s+$", "")
    end
    local function IsShown(Label)
        if not Label or not Label.Visible then return false end
        local Current = Label
        while Current and Current ~= LocalPlayer.PlayerGui do
            if Current:IsA("GuiObject") and not Current.Visible then return false end
            Current = Current.Parent
        end
        return true
    end
    local function FindReadyButton(TitleLabel)
        local Root = TitleLabel
        for _ = 1, 6 do
            if not Root or not Root.Parent then break end
            Root = Root.Parent
        end
        if not Root then return nil end
        for _, Descendant in Root:GetDescendants() do
            if Descendant:IsA("TextButton") or Descendant:IsA("ImageButton") then
                if IsShown(Descendant) then
                    local Content = Descendant:IsA("TextButton") and CleanUpperText(Descendant) or ""
                    if Content:find("READY", 1, true) then return Descendant end
                end
            end
        end
        return nil
    end
    local function StartVoter(WantedTitle)
        task.spawn(function()
            local ScanAt = 0
            local LastPress = 0
            local Presses = 0
            while KA.WaveFarming do
                task.wait(0.5)
                pcall(function()
                    local PlayerGuiLocal = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    if not PlayerGuiLocal then return end
                    local TitleLabel = nil
                    if (os.clock() - ScanAt) >= 1 then
                        ScanAt = os.clock()
                        for _, Descendant in PlayerGuiLocal:GetDescendants() do
                            if (Descendant:IsA("TextLabel") or Descendant:IsA("TextButton")) and CleanUpperText(Descendant) == WantedTitle and IsShown(Descendant) then
                                TitleLabel = Descendant
                                break
                            end
                        end
                    end
                    if not TitleLabel then
                        Presses = 0
                        return
                    end
                    if Presses >= 8 then return end
                    if (os.clock() - LastPress) < 1.5 then return end
                    local Button = FindReadyButton(TitleLabel)
                    if not Button then return end
                    LastPress = os.clock()
                    Presses = Presses + 1
                    UseButton(Button)
                end)
            end
        end)
    end
    StartVoter("VOTE SKIP")
    StartVoter("VOTE START")
end

getgenv().AutoEscape = false
PostRemote.OnClientEvent:Connect(function(...)
    local args = {...}
    if getgenv().AutoEscape and args[ 1 ] == "Titans" and args[ 2 ] == "Grab_Event" then
        pcall(function()
            local btns = INTERFACE:FindFirstChild("Buttons")
            if btns then btns.Visible = not getgenv().AutoEscape end
        end)
        PostRemote:FireServer("Attacks", "Slash_Escape")
    end
end)
getgenv().AutoFarmConfig.MovementMode = "Teleport"
getgenv().AutoFarmConfig.HeightOffset = 170
getgenv().AutoFarmConfig.AttackRange  = KA.AttackRange
getgenv().MultiHit      = KA.MultiHit
getgenv().MultiHitCount = KA.MultiHitCount
getgenv().AutoRetry     = true
getgenv().AutoFailsafe  = true
getgenv().AutoSkip      = true
getgenv().AutoReturnLobby = KA.AutoReturnLobby
getgenv().ReturnAfterGames = KA.ReturnAfterGames
getgenv().SoloOnly      = KA.SoloOnly
getgenv().DeleteMap     = KA.DeleteMap
getgenv().AutoEscape    = (KA.AutoEscape ~= false)
getgenv().AutoChest     = (KA.AutoChest ~= false)
getgenv().AutoRejoin    = (KA.AutoRejoin ~= false)
Toggles.AutoKillToggle.Value = true
if KA.Noclip then SetNoclip(true) end
if getgenv().AutoRejoin then pcall(StartCrashDetection) end
if KA.DeleteMap then pcall(DeleteMap) end
task.spawn(function()
    while true do
        pcall(ExecuteImmediateAutomation)
        task.wait(0.5)
    end
end)
pcall(function()
    local vu = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end)
if (KA.RemoveFog or KA.WhiteScreen) and not isLobby and not isMenu then
    pcall(function()
        local Lighting = game:GetService("Lighting")
        local hooked = setmetatable({}, { __mode = "k" })
        local function clamp(atm)
            local Cap = KA.WhiteScreen and 0 or 0.15
            if atm.Density > Cap then atm.Density = Cap end
            if KA.WhiteScreen then
                local LightingLocal = game:GetService("Lighting")
                LightingLocal.FogEnd = 1000000
                LightingLocal.FogStart = 1000000
                LightingLocal.Brightness = 5
            end
        end
        local function watch(atm)
            if not atm:IsA("Atmosphere") or hooked[ atm ] then return end
            hooked[ atm ] = true
            pcall(clamp, atm)
            local busy = false
            atm:GetPropertyChangedSignal("Density"):Connect(function()
                if busy then return end
                busy = true
                task.delay(0.3, function() busy = false pcall(clamp, atm) end)
            end)
        end
        for _, c in Lighting:GetChildren() do watch(c) end
        Lighting.ChildAdded:Connect(function(c) pcall(watch, c) end)
    end)
end
task.spawn(function()
    task.wait(isLobby and 8 or 5)
    while true do
        pcall(Flag.check)
        task.wait(300)
    end
end)
if isLobby and KA.StuckLobbySec and KA.StuckLobbySec > 0 then
    task.spawn(function()
        local LobbySince = os.clock()
        while true do
            task.wait(10)
            pcall(function()
                if not isLobby then
                    LobbySince = os.clock()
                    return
                end
                if (os.clock() - LobbySince) < KA.StuckLobbySec then return end
                LobbySince = os.clock()
                pcall(function() TeleportService:Teleport(14916516914, LocalPlayer) end)
            end)
        end
    end)
end
pcall(function()
    GuiService.ErrorMessageChanged:Connect(function()
        if farmSync.rejoining then return end
        local msg = ""
        pcall(function() msg = tostring(GuiService:GetErrorMessage() or "") end)
        if msg == "" then return end
        farmSync.rejoining = true
        task.spawn(function()
            local low = msg:lower()
            if Alert.url() then
                Alert.push(Alert.embed("Disconnected", 16711680, { { name = "Reason", value = Alert.block({ msg:sub(1, 300) }), inline = false } }, false), true)
            end
            local skip = low:find("ban", 1, true) or low:find("exploit", 1, true) or low:find("different device", 1, true)
                or low:find("same account", 1, true) or low:find("logged in", 1, true)
            if not KA.RejoinOnKick or skip then
                return
            end
            task.wait(5)
            local still = false
            pcall(function()
                local nc = game:FindService("NetworkClient")
                still = nc ~= nil and #nc:GetChildren() > 0
            end)
            if still then
                farmSync.rejoining = false
                return
            end
            Alert.flush(3)
            for i = 1, 5 do
                local ok = pcall(function() TeleportService:Teleport(13379208636, LocalPlayer) end)
                task.wait(5)
            end
            farmSync.rejoining = false
        end)
    end)
end)
do
    local slot = LocalPlayer:GetAttribute("Slot")
    if not slot and not isMenu then
        slot = type(MapData) == "table" and MapData.Current_Slot or nil
    elseif not slot then
        local waited = 0
        repeat task.wait(0.5) waited = waited + 0.5 until LocalPlayer:GetAttribute("Slot") or waited >= 10
        slot = LocalPlayer:GetAttribute("Slot")
    end
    if not slot and isMenu then
        GetRemote:InvokeServer("Functions", "Select", KA.Slot)
        local waited = 0
        repeat task.wait(0.5) waited = waited + 0.5 until LocalPlayer:GetAttribute("Slot") or waited >= 5
        slot = LocalPlayer:GetAttribute("Slot")
    end
end
if isMenu then
    task.spawn(function()
        local waited = 0
        repeat task.wait(0.5) waited = waited + 0.5 until LocalPlayer:GetAttribute("Slot") or waited >= 8
        task.wait(1)
        GetRemote:InvokeServer("Functions", "Teleport", "Lobby")
    end)
end
task.spawn(function()
    while true do
        if not isLobby and not isMenu then
            if not AutoFarm._running then
                local ok, err = pcall(function() AutoFarm:Start() end)
            end
        elseif AutoFarm._running then
            pcall(function() AutoFarm:Stop() end)
        end
        task.wait(3)
    end
end)
local claimSettled = not KA.AutoClaim
task.spawn(function()
    if not KA.AutoClaim then return end
    if game.PlaceId ~= 14916516914 then claimSettled = true return end
    local plan0 = Claim.Read()
    local function cnt(t) return type(t) == "table" and #t or 0 end
    if not plan0 or (cnt(plan0.quests) + cnt(plan0.titles) + cnt(plan0.sets) + cnt(plan0.reset) + cnt(plan0.bp) + cnt(plan0.sell)) == 0 then
        claimSettled = true
        return
    end
    task.wait(2 + math.random())
    pcall(function()
        local plan = Claim.Read()
        if not plan then return end
        plan.resetDone = type(plan.resetDone) == "table" and plan.resetDone or {}
        for _, cat in plan.reset or {} do
            local mark = tostring(cat == "Daily" and plan.day or plan.week)
            if plan.resetDone[ cat ] ~= mark then
                plan.resetDone[ cat ] = mark
                Claim.Write(plan)
                local ok, q = pcall(function() return GetRemote:InvokeServer("Data", "Reset", cat) end)
                task.wait(1.2 + math.random() * 0.8)
            end
        end
        plan.reset = {}
        local function keepSellable(list)
            if type(list) ~= "table" then return list end
            local keep = {}
            for _, e in list do if type(e) == "table" and Claim.SellOk(e.Tag) then keep[ #keep + 1 ] = e end end
            return keep
        end
        plan.sell = keepSellable(plan.sell)
        local done, fails = 0, 0
        local cap = tonumber(KA.ClaimPerVisit) or 8
        while done < cap and fails < 2 do
            local kind, arg
            if type(plan.quests) == "table" and #plan.quests > 0 then kind, arg = "quest", table.remove(plan.quests, 1)
            elseif type(plan.titles) == "table" and #plan.titles > 0 then kind, arg = "achievement", table.remove(plan.titles, 1)
            elseif type(plan.sets) == "table" and #plan.sets > 0 then kind, arg = "achievement set", table.remove(plan.sets, 1)
            elseif type(plan.bp) == "table" and #plan.bp > 0 then kind, arg = "battlepass", plan.bp; plan.bp = {}
            elseif type(plan.sell) == "table" and #plan.sell > 0 then kind, arg = "sell", table.remove(plan.sell, 1)
            else break end
            local ok, d = pcall(function()
                if kind == "quest" then return GetRemote:InvokeServer("Functions", "Quest", arg.Tag, arg.Category) end
                if kind == "achievement" then return GetRemote:InvokeServer("S_Achievements", "Claim", arg) end
                if kind == "battlepass" then return GetRemote:InvokeServer("Functions", "Tier", arg) end
                if kind == "sell" then return GetRemote:InvokeServer("S_Inventory", "Sell", arg.Tag, arg.Qty) end
                return GetRemote:InvokeServer("S_Achievements", "Category", arg)
            end)
            done = done + 1
            local what = kind == "quest" and (tostring(arg.Tag) .. " (" .. tostring(arg.Category) .. ")")
                or kind == "battlepass" and (tostring(#arg) .. " rewards")
                or kind == "sell" and (tostring(arg.Tag) .. " x" .. tostring(arg.Qty))
                or ("#" .. tostring(arg))
            if ok and type(d) == "table" then
                fails = 0
                local np = Claim.Build(d)
                if np then
                    np.resetDone = plan.resetDone; np.reset = {}
                    if np.sell == nil then np.sell = plan.sell end
                    np.sell = keepSellable(np.sell)
                    if np.bp == nil then np.bp = plan.bp end
                    plan = np
                end
            else
                fails = fails + 1
            end
            Claim.Write(plan)
            task.wait(0.8 + math.random() * 0.6)
        end
    end)
    claimSettled = true
end)
local upgradeSettled = not KA.AutoUpgrade
task.spawn(function()
    if not KA.AutoUpgrade then return end
    if game.PlaceId ~= 14916516914 then return end
    local allKeys = {
        "ODM_Control", "ODM_Damage", "ODM_Gas", "ODM_Range",
        "Blade_Durability", "Crit_Chance", "Crit_Damage", "ODM_Speed",
    }
    local fails = 0
    while KA.AutoUpgrade do
        local wait = 0.6
        pcall(function()
            local SlotData = GetSlotData()
            local Upgrades = SlotData and type(SlotData.Upgrades) == "table" and SlotData.Upgrades[ SlotData.Weapon or "Blades" ]
            local gold = tonumber(SlotData and SlotData.Currency and SlotData.Currency.Gold)
            if gold and gold <= 0 then
                fails = fails + 1
                upgradeSettled = true
                return
            end
            local keys = table.clone(allKeys)
            if type(Upgrades) == "table" then
                table.sort(keys, function(a, b) return (tonumber(Upgrades[ a ]) or 0) < (tonumber(Upgrades[ b ]) or 0) end)
            end
            local ok, ret = pcall(function() return GetRemote:InvokeServer("S_Equipment", "Upgrade", keys) end)
            if ok and ret ~= nil and ret ~= false then
                fails = 0
                local nsd = SlotOf(ret, LocalPlayer:GetAttribute("Slot"))
                if type(nsd) == "table" and nsd.Progression then SaveProfile(nsd) end
                local NewUpgrades = nsd and type(nsd.Upgrades) == "table" and nsd.Upgrades[ nsd.Weapon or "Blades" ]
                if type(NewUpgrades) == "table" then
                    local sum, n = 0, 0
                    for _, v in NewUpgrades do sum = sum + (tonumber(v) or 0) n = n + 1 end
                else
                end
            else
                fails = fails + 1
                upgradeSettled = true
                if fails == 1 then
                end
            end
        end)
        if fails > 0 then wait = math.min(5 * fails, 120) end
        task.wait(wait)
    end
end)
local BOOST_SHOP = {
    Gold  = { key = "Gold", tiers = { {9, "2x Gold Boost [2h]", 13999, 2799}, {8, "2x Gold Boost [1h]", 7999, 1599}, {7, "2x Gold Boost [30m]", 4499, 999} } },
    EXP   = { key = "XP",   tiers = { {3, "2x XP Boost [2h]",   13999, 2799}, {2, "2x XP Boost [1h]",   7999, 1599}, {1, "2x XP Boost [30m]",   4499, 999} } },
    Lucky = { key = "Luck", tiers = { {6, "2x Luck Boost [2h]", 13999, 2799}, {5, "2x Luck Boost [1h]", 7999, 1599}, {4, "2x Luck Boost [30m]", 4499, 999} } },
}
local function BoostLeft(key)
    local f = LocalPlayer:FindFirstChild("Boosts")
    if not f then return nil end
    local v = f:FindFirstChild(key)
    if v and v:IsA("IntValue") then return v.Value or 0 end
    for _, c in f:GetChildren() do
        if c:IsA("IntValue") then return 0 end
    end
    return nil
end
local function ReadGems()
    local n
    pcall(function()
        local tb = INTERFACE:FindFirstChild("Topbar")
        local cur = tb and tb:FindFirstChild("Main") and tb.Main:FindFirstChild("Currencies")
        local lbl = cur and cur:FindFirstChild("Gems") and cur.Gems:FindFirstChild("Amount")
        if lbl then n = tonumber((tostring(lbl.Text):gsub("[^%d]", ""))) end
    end)
    return n
end
local boostPassAt = KA.AutoBoost and 0 or math.huge
local prestigeCheckedAt = 0
task.spawn(function()
    if not KA.AutoBoost then return end
    if game.PlaceId ~= 14916516914 then return end
    local retryPath = "kaitan_aotr_boost_" .. tostring(LocalPlayer.UserId) .. ".txt"
    local function retryAt(kind)
        local t = 0
        pcall(function() local p = retryPath:gsub("%.txt$", "_" .. kind .. ".txt") if isfile(p) then t = tonumber(readfile(p)) or 0 end end)
        return t
    end
    local function backoff(kind, sec)
        pcall(function() writefile((retryPath:gsub("%.txt$", "_" .. kind .. ".txt")), tostring(os.time() + sec)) end)
    end
    local function handle(kind)
        local info = BOOST_SHOP[ kind ]
        if not info then return end
        local left = BoostLeft(info.key)
        if left == nil then return end
        if left > 90 then return end
        for _, t in info.tiers do
            local oku, res = pcall(function() return GetRemote:InvokeServer("S_Inventory", "Item", t[ 2 ]) end)
            if oku and res ~= nil and res ~= false then
                return
            end
            task.wait(0.3)
        end
        if not KA.BoostBuy then return end
        if os.time() < retryAt(kind) then return end
        local pf = LoadProfile()
        local pumpkins = pf and tonumber(pf.Pumpkins)
        local gems = ReadGems()
        local plan = {}
        if KA.BoostCurrency ~= "Gems" then
            for _, t in info.tiers do plan[ #plan + 1 ] = { cat = "2_Boosts", idx = t[ 1 ], tag = t[ 2 ], cost = t[ 4 ], cur = "Pumpkins", have = pumpkins } end
        end
        if KA.BoostCurrency == "Gems" or KA.BoostCurrency == "Both" then
            for _, t in info.tiers do plan[ #plan + 1 ] = { cat = "1_Boosts", idx = t[ 1 ], tag = t[ 2 ], cost = t[ 3 ], cur = "Gems", have = gems } end
        end
        for _, b in plan do
            if b.have == nil or b.have >= b.cost then
                local okb, ret = pcall(function()
                    return GetRemote:InvokeServer("S_Market", "Buy", b.cat, b.idx, 1)
                end)
                task.wait(1.2)
                if okb and ret ~= nil and type(ret) ~= "string" then
                    if b.cur == "Pumpkins" and pumpkins then
                        pumpkins = pumpkins - b.cost
                        pcall(function()
                            local s = readfile(ProfileCachePath)
                            writefile(ProfileCachePath, (s:gsub("Pumpkins=[%-%d%.]+", "Pumpkins=" .. tostring(pumpkins))))
                        end)
                    end
                    local oku, res = pcall(function() return GetRemote:InvokeServer("S_Inventory", "Item", b.tag) end)
                    if oku and res ~= nil and res ~= false then
                        return
                    end
                end
                task.wait(0.5)
            end
        end
        backoff(kind, 1800)
    end
    while true do
        pcall(function()
            local kinds = KA.BoostTypes
            if KA.BoostExpUntilPrestige >= 0 and KA.BoostCurrency == "Gems" then
                local pres = tonumber(LocalPlayer:GetAttribute("Prestige")) or 0
                if pres < KA.BoostExpUntilPrestige then kinds = { "EXP" } end
            end
            for _, k in kinds do
                handle(k)
                task.wait(0.5)
            end
        end)
        boostPassAt = os.clock()
        task.wait(60)
    end
end)
local lobbyEnterAt = os.clock()
local function WaitLobbyTasks(maxSec)
    if game.PlaceId ~= 14916516914 then return true end
    local t0 = os.clock()
    while os.clock() - t0 < (tonumber(maxSec) or 45) do
        if boostPassAt >= lobbyEnterAt and prestigeCheckedAt >= lobbyEnterAt
            and upgradeSettled then return true end
        task.wait(0.5)
    end
    return false
end
local ALL_MODIFIERS = {"No Perks","No Skills","No Memories","Nightmare","Oddball","Injury Prone","Chronic Injuries","Fog","Glass Cannon","Time Trial","Fatigue","Evolution"}
if type(KA.ConfigModifiers) == "table" and #KA.ConfigModifiers > 0 then
    ALL_MODIFIERS = {}
    for _, ModifierName in KA.ConfigModifiers do
        ALL_MODIFIERS[#ALL_MODIFIERS + 1] = ModifierName
    end
end
if KA.NoFogModifier then
    local i = table.find(ALL_MODIFIERS, "Fog")
    if i then table.remove(ALL_MODIFIERS, i) end
end
getgenv().AutoStart = true
task.spawn(function()
    if game.PlaceId ~= 14916516914 then return end
    local function inv(a, b, c)
        local done, res = false, nil
        task.spawn(function()
            local ok, r = pcall(function() return GetRemote:InvokeServer(a, b, c) end)
            if ok then res = r else  end
            done = true
        end)
        local t0 = os.clock()
        while not done and os.clock() - t0 < 15 do task.wait(0.1) end
        return res
    end
    local MAX_RETRIES = 10
    local retries = 0
    local function getMyMission()
        local start = os.clock()
        while (os.clock() - start) < 4 do
            for _, mission in next, ReplicatedStorage.Missions:GetChildren() do
                if mission:FindFirstChild("Leader") and mission.Leader.Value == LocalPlayer.Name then
                    return mission
                end
            end
            task.wait(0.1)
        end
        return nil
    end
    while getgenv().AutoStart do
        if IsTsShouldRun() and game.PlaceId == 14916516914 then
            local _t0 = os.clock()
            repeat task.wait(0.5) until getgenv().KA_TSTag ~= nil or os.clock() - _t0 > 12 or not IsTsShouldRun() or not getgenv().AutoStart
        end
        for _, mission in next, ReplicatedStorage.Missions:GetChildren() do
            if mission:FindFirstChild("Leader") and mission.Leader.Value == LocalPlayer.Name then
                inv("S_Missions", "Leave")
            end
        end
        do
            local t0 = os.clock()
            while (not upgradeSettled or prestigeCheckedAt < lobbyEnterAt)
                and getgenv().AutoStart and os.clock() - t0 < 12 do task.wait(0.25) end
        end
        local mapName   = KA.Map
        local objective = KA.Objective
        local created   = false
        if KA.WaveFarming then
            inv("S_Missions", "Create", {
                Difficulty = "Easy", Type = "Waves", Objective = "Waves", Name = KA.WaveMap,
            })
            if getMyMission() then
                created = true
            end
        elseif KA.Difficulty == "Hardest" then
            local Grade = nil
            local SlotData = GetSlotData()
            if SlotData then
                local Upgrades = type(SlotData.Upgrades) == "table" and SlotData.Upgrades[ SlotData.Weapon or "Blades" ]
                if type(Upgrades) == "table" then
                    local sum, cnt = 0, 0
                    for _, v in Upgrades do sum = sum + (tonumber(v) or 0) cnt = cnt + 1 end
                    if cnt > 0 then Grade = math.floor(sum / cnt) end
                end
                Grade = Grade or tonumber(SlotData.__grade)
            end
            local picked
            if Grade then
                for _, t in { {"Aberrant", 12}, {"Severe", 9}, {"Hard", 5}, {"Normal", 2}, {"Easy", 0} } do
                    if Grade >= t[ 2 ] then picked = t[ 1 ] break end
                end
            end
            local ladder = picked and { picked, picked } or { "Aberrant", "Severe", "Hard", "Normal", "Easy" }
            for _, diff in ladder do
                if not getgenv().AutoStart then break end
                inv("S_Missions", "Create", {
                    Difficulty = diff, Type = "Missions", Name = mapName, Objective = objective,
                })
                if getMyMission() then
                    created = true
                    break
                end
            end
            if not created and picked then
                local below, past = {}, false
                for _, d in { "Aberrant", "Severe", "Hard", "Normal", "Easy" } do
                    if past then below[ #below + 1 ] = d end
                    if d == picked then past = true end
                end
                for _, diff in below do
                    if not getgenv().AutoStart then break end
                    inv("S_Missions", "Create", {
                        Difficulty = diff, Type = "Missions", Name = mapName, Objective = objective,
                    })
                    if getMyMission() then
                        created = true
                        break
                    end
                end
            end
        else
            inv("S_Missions", "Create", {
                Difficulty = KA.Difficulty, Type = "Missions", Name = mapName, Objective = objective,
            })
            if getMyMission() then created = true end
        end
        if not getgenv().AutoStart then break end
        if not created then
            retries = retries + 1
            local backoff = math.min(retries * 2, 20)
            if retries >= MAX_RETRIES then
                getgenv().AutoStart = false
                break
            end
            task.wait(backoff)
            continue
        end
        retries = 0
        if KA.AllModifiers and not KA.WaveFarming then
            for _, modifier in ALL_MODIFIERS do
                inv("S_Missions", "Modify", modifier)
                task.wait(0.2)
            end
            for pass = 1, 2 do
                task.wait(0.5)
                local m = getMyMission()
                local have = m and m:GetAttribute("Modifiers")
                if type(have) ~= "string" then break end
                local missing = {}
                for _, modifier in ALL_MODIFIERS do
                    if not have:find(modifier, 1, true) then missing[ #missing + 1 ] = modifier end
                end
                if #missing == 0 then break end
                for _, modifier in missing do
                    inv("S_Missions", "Modify", modifier)
                    task.wait(0.3)
                end
            end
        end
        task.wait(0.5)
        if KA.ClaimWaitSec > 0 and not claimSettled then
            local c0 = os.clock()
            repeat task.wait(0.25) until claimSettled or os.clock() - c0 > KA.ClaimWaitSec or not getgenv().AutoStart
        end
        local startRet = inv("S_Missions", "Start")
        local waited = 0
        while waited < 90 and getMyMission() do
            task.wait(1)
            waited = waited + 1
        end
    end
end)
task.spawn(function()
    if game.PlaceId ~= 14916516914 then return end
    task.wait(2)
    local rolledFor = nil
    while true do
        local ok = pcall(function()
            if not getgenv().AutoPrestige then return end
            local SlotData = GetSlotData()
            local prestige = tonumber(LocalPlayer:GetAttribute("Prestige"))
                or (SlotData and SlotData.Progression and SlotData.Progression.Prestige) or 0
            local level = tonumber(LocalPlayer:GetAttribute("Level"))
                or (SlotData and SlotData.Progression and SlotData.Progression.Level) or 0
            local gold = (SlotData and SlotData.Currency and tonumber(SlotData.Currency.Gold)) or nil
            if not gold then
                pcall(function()
                    local tb = INTERFACE:FindFirstChild("Topbar")
                    local cur = tb and tb:FindFirstChild("Main") and tb.Main:FindFirstChild("Currencies")
                    local lbl = cur and cur:FindFirstChild("Gold") and cur.Gold:FindFirstChild("Amount")
                    if lbl then gold = tonumber((tostring(lbl.Text):gsub("[^%d]", ""))) end
                end)
            end
            gold = gold or 0
            if KA.PrestigeTarget > 0 and prestige >= KA.PrestigeTarget then return end
            if level < (100 + prestige * 25) then return end
            if IsTsShouldRun() then return end
            local nextP = prestige + 1
            local ps
            if type(KA.PrestigeSettings) == "table" then
                ps = KA.PrestigeSettings["P" .. nextP]
                if not ps then
                    for i = nextP, 1, -1 do
                        ps = KA.PrestigeSettings["P" .. i]
                        if ps then break end
                    end
                end
            end
            local needGold = (ps and tonumber(ps.Gold)) or KA.PrestigeGold or 0
            local useBoost = (ps and tostring(ps.Boost)) or "Gold Boost"
            if needGold > 0 and gold < (needGold * 1000000) then return end
            if rolledFor ~= prestige then
                local okr = pcall(function() return GetRemote:InvokeServer("S_Equipment", "Talents") end)
                if not okr then
                    return
                end
                rolledFor = prestige
            end
            for _, Memory in Talents do
                local okp, res = pcall(function()
                    return GetRemote:InvokeServer("S_Equipment", "Prestige", { Boosts = useBoost, Talents = Memory })
                end)
                if okp and res then
                    pcall(function() if delfile then delfile(ProfileCachePath) else writefile(ProfileCachePath, "") end end)
                    return
                end
                task.wait(0.1)
            end
        end)
        prestigeCheckedAt = os.clock()
        task.wait(60)
    end
end)
if KA.ThunderSpear then
    local function spearsList()
        local SlotData = GetSlotData()
        if SlotData and type(SlotData.Quests) == "table" then return SlotData.Quests.Spears end
        return nil
    end
    local function questProgress(tag)
        local sp = spearsList()
        if type(sp) == "table" then
            for _, q in sp do if type(q) == "table" and q.Tag == tag then return (q.Current or 0), (q.Rewarded == true), true end end
            return 0, false, true
        end
        local f = TsLoadSpears()[tag]
        if f then return f.Current, f.Rewarded, true end
        return 0, false, false
    end
    local function preReqDone(def)
        if not def.PreReq then return true end
        local cur, rewarded, found = questProgress(def.PreReq)
        if not found then return false end
        local pd = TS_DEF_BY_TAG[ def.PreReq ]
        return rewarded or cur >= (pd and pd.Amount or 1)
    end
    local function nextQuest()
        local known = false
        for _, def in TS_QUESTS do local _, _, fnd = questProgress(def.Tag); if fnd then known = true; break end end
        if not known then return nil end
        for _, def in TS_QUESTS do
            local cur, rewarded = questProgress(def.Tag)
            if not rewarded and (cur or 0) < def.Amount and preReqDone(def) then return def, cur end
        end
        return nil
    end
    local function claimReady()
        if game.PlaceId ~= 14916516914 then return end
        getgenv()._tsClaimAt = getgenv()._tsClaimAt or {}
        for _, def in TS_QUESTS do
            local cur, rewarded, found = questProgress(def.Tag)
            if found and not rewarded and cur >= def.Amount and os.clock() - (getgenv()._tsClaimAt[ def.Tag ] or 0) >= 15 then
                getgenv()._tsClaimAt[ def.Tag ] = os.clock()
                local ok, v3 = pcall(function() return GetRemote:InvokeServer("Functions", "Quest", def.Tag, "Spears") end)
                local sq
                if ok and type(v3) == "table" then
                    if type(v3.Quests) == "table" then sq = v3.Quests
                    else
                        local s = SlotOf(v3, LocalPlayer:GetAttribute("Slot"))
                        if type(s) == "table" and type(s.Quests) == "table" then sq = s.Quests end
                    end
                end
                if sq then
                    TsSaveSpears(sq.Spears)
                elseif ok and v3 then
                    TsSaveSpears({ { Tag = def.Tag, Current = cur, Rewarded = true } })
                end
                task.wait(0.5)
            end
        end
    end
    getgenv().KA_TSActive = false
    getgenv().KA_TSTag = nil
    task.spawn(function()
        if game.PlaceId ~= 14916516914 then return end
        task.wait(2)
        pcall(function()
            local pr = TsPrestige()
            if pr < KA.ThunderSpearAtPrestige and getgenv().AutoPrestige == false then
            elseif KA.PrestigeTarget > 0 and KA.PrestigeTarget < KA.ThunderSpearAtPrestige and pr < KA.ThunderSpearAtPrestige then
            end
        end)
        while KA.ThunderSpear do
            local ok = pcall(function()
                if not IsTsShouldRun() then
                    local sv = TsMem("saved")
                    if sv and sv ~= "" then local m, o, d = tostring(sv):match("^(.-)" .. TS_SEP .. "(.-)" .. TS_SEP .. "(.-)$"); if m then KA.Map, KA.Objective, KA.Difficulty = m, o, d; TsMem("saved", "") end end
                    getgenv().KA_TSActive = false; getgenv().KA_TSTag = nil
                    if IsTsComplete() then TsMem("tag", "") end
                    return
                end
                getgenv().KA_TSActive = true
                claimReady()
                local def, cur = nextQuest()
                if not def then
                    getgenv().KA_TSTag = nil
                    return
                end
                if cur and cur >= def.Amount then claimReady(); return end
                getgenv().KA_TSActive = true; getgenv().KA_TSTag = def.Tag; TsMem("tag", def.Tag)
                KA.AllModifiers = (def.AllMods == true)
                if not TsMem("saved") or TsMem("saved") == "" then TsMem("saved", KA.Map .. TS_SEP .. KA.Objective .. TS_SEP .. KA.Difficulty) end
                if KA.Map ~= def.Map or KA.Objective ~= def.Objective or KA.Difficulty ~= "Aberrant" then
                    KA.Map, KA.Objective, KA.Difficulty = def.Map, def.Objective, "Aberrant"
                end
            end)
            task.wait(5)
        end
    end)
end
if KA.ThunderSpear then task.spawn(function()
        if isLobby or isMenu then return end
        getgenv().KA_TSActive = IsTsShouldRun()
        task.wait(3)
        pcall(function() local SlotData = GetSlotData(); if SlotData and type(SlotData.Quests) == "table" then TsSaveSpears(SlotData.Quests.Spears) end end)
        local function curMap() return (MapData and type(MapData.Map) == "table" and MapData.Map.Map) or workspace:GetAttribute("Map") end
        while KA.ThunderSpear do
            local def = TS_DEF_BY_TAG[ TsTag() or "" ]
            getgenv().KA_TSActive = IsTsShouldRun()
            if def then
                do
                    local ok, SlotData = pcall(GetSlotData)
                    local cur = (TsLoadSpears()[def.Tag] or {}).Current or 0
                    if ok and SlotData and type(SlotData.Quests) == "table" then
                        TsSaveSpears(SlotData.Quests.Spears)
                        for _, q in SlotData.Quests.Spears or {} do if q.Tag == def.Tag then cur = q.Current or cur; if q.Rewarded then cur = def.Amount end end end
                    end
                    if def.CollectCrates then getgenv()._tsSuppliesCur = cur; TsMem("supcur", cur) end
                    if cur >= def.Amount and not (TsLoadSpears()[def.Tag] or {}).Rewarded and game.PlaceId ~= 14916516914 and os.clock() - (getgenv()._tsDoneLeaveAt or 0) > 25 then
                        getgenv()._tsDoneLeaveAt = os.clock()
                        pcall(function() GetRemote:InvokeServer("S_Missions", "Leave") end)
                        task.wait(1.5)
                        if game.PlaceId ~= 14916516914 then pcall(function() TeleportService:Teleport(14916516914, LocalPlayer) end) end
                    end
                end
                if def.ForceRemote and curMap() == def.Map then
                    local cur = 0
                    pcall(function() local SlotData = GetSlotData(); if SlotData and type(SlotData.Quests) == "table" then for _, q in SlotData.Quests.Spears or {} do if q.Tag == def.Tag then cur = q.Current or 0 end end end end)
                    if cur == 0 then cur = (TsLoadSpears()[def.Tag] or {}).Current or 0 end
                    for _ = 1, math.max(0, def.Amount - cur) do
                        if not KA.ThunderSpear or curMap() ~= def.Map then break end
                        local ok, ret = pcall(function() return GetRemote:InvokeServer(def.ForceRemote[ 1 ], def.ForceRemote[ 2 ], def.ForceRemote[ 3 ]) end)
                        if ok and type(ret) == "table" and type(ret.Quests) == "table" then
                            TsSaveSpears(ret.Quests.Spears)
                            for _, q in ret.Quests.Spears or {} do if q.Tag == def.Tag then cur = q.Current or cur; if q.Rewarded then cur = def.Amount end end end
                        end
                        if cur >= def.Amount then break end
                        task.wait(0.6)
                    end
                end
                if def.CollectCrates and game.PlaceId ~= 14916516914 then
                    CollectSupplyCrates()
                end
            end
            task.wait(5)
        end
    end) end
if KA.ThunderSpear then task.spawn(function()
        if isLobby or isMenu then return end
        if game.PlaceId == 14916516914 then return end
        local rq0 = TsLoadSpears()["Retrieve Missing Supplies"]
        if rq0 and (rq0.Rewarded or (rq0.Current or 0) >= 3) then return end
        local t0 = os.clock()
        repeat task.wait(0.1) until (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")) or os.clock() - t0 > 12
        local nextChk, onRetrieve = 0, false
        while KA.ThunderSpear and game.PlaceId ~= 14916516914 do
            if os.clock() > nextChk then
                nextChk = os.clock() + 2
                local rq = TsLoadSpears()["Retrieve Missing Supplies"]
                if rq and (rq.Rewarded or (rq.Current or 0) >= 3) then break end
                onRetrieve = IsTsShouldRun() and TsTag() == "Retrieve Missing Supplies"
            end
            if onRetrieve then
                CollectSupplyCrates()
            end
            task.wait(0.2)
        end
    end) end

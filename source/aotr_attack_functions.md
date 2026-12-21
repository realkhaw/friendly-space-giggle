# AOT:R — ฟังก์ชันที่ใช้ในการโจมตีทั้งหมด

ถอดจาก `source/aotr_stable.lua` (4,422 บรรทัด) — เลขบรรทัดตรงกับไฟล์ต้นฉบับ

## 0. เส้นทางโจมตี (call graph)

```
AutoFarm:Start()                                    L1227
 ├─ เลือกเป้า (validNapes -> candidates -> density)   L1596-1705
 ├─ gate ก่อนฟัน (attackTitanReady/bladeBroken/syncOk/range/cooldown) L1739-1830
 ├─ ประกอบ hitTargets (MultiHit / TailFix)            L1833-1871
 │   └─ tsKeepFloor() กันฆ่าเกินตอนทำเควสหอก           L765-781
 ├─ curWeapon == "Blades" -> farmSync.swing()          L1053
 │                           └─ farmSync.swingTracks() L1025
 └─ curWeapon == "Spears" -> farmSync.spear()          L1124
                             └─ farmSync.spearFree()   L1099
 ├─ กรณีดาบหัก/หมดชุด -> handleWeaponReload()          L2903
 │   └─ farmSync.refillTrip() / refillsLeft()          L2874-2901
 ├─ Mastery (แปลงร่าง) -> Slash+Register+S_Skills      L1539-1548, L1754-1789
 ├─ Colossal Raid -> Cannon + S_Skills/Impact          L1412-1510
 ├─ หลบ Roar                                          L1191-1213
 └─ AutoEscape (โดนจับ) -> Attacks/Slash_Escape        L3049-3062
```

## 1. Remote ที่ใช้ในการโจมตีทุกตัว

| # | Remote | คำสั่ง | บรรทัด |
|---|--------|--------|--------|
| 1 | postRemote | `FireServer("Attacks", "Slash", true)` | L1072, L1767 |
| 2 | postRemote | `FireServer("Attacks", "Slash", false)` | L1087 |
| 3 | postRemote | `FireServer("Hitboxes", "Register", nape, 0.08 + math.random() * 0.05)` | L1077 |
| 4 | postRemote | `FireServer("Hitboxes", "Register", targetPart, nil, masteryComboIndex)` | L1768 |
| 5 | getRemote | `InvokeServer("Spears", "S_Fire", tostring(pick))` | L1141 |
| 6 | postRemote | `FireServer("Spears", "S_Explode", blasts[i], td)` | L1183 |
| 7 | postRemote | `FireServer("Attacks", "Reload", rpart)` | L2892 |
| 8 | postRemote | `FireServer("Attacks", "Reload")` | L2949 |
| 9 | getRemote | `InvokeServer("Blades", "Reload")` | L2963 |
| 10 | postRemote | `FireServer("Attacks", "Slash_Escape")` | L3060 |
| 11 | getRemote | `InvokeServer("S_Skills", "Usage", "999", false)` (แปลงร่าง) | L1543 |
| 12 | getRemote | `InvokeServer("S_Skills", "Usage", tostring(skillId), false)` | L1779 |
| 13 | postRemote | `FireServer("S_Skills", "Impact", ref, napePos)` | L1458 |
| 14 | getRemote | `InvokeServer("Cannon", "State", cannonModel, true/false)` | L1464, L1471 |
| 15 | getRemote | `InvokeServer("Cannon", "Shoot", {BarrelWood = 40, Base = 0})` | L1466 |

## 2. ฟังก์ชันแกนโจมตี

### 2.1 `farmSync.swing(root, targets, aimPart)` — ดาบ (L1053-1095)

หนึ่งสวิงเต็ม: เล่นอนิเมชัน -> พุ่งด้วยความเร็วจริงสั้นๆ -> `Slash true` -> `Register` ทุกเป้า -> `Slash false`
รันใน thread แยก, `farmSync.swinging` กันสวิงซ้อน, คืน `false` ถ้าสวิงเก่าไม่จบ

```lua
function farmSync.swing(root, targets, aimPart)
	if farmSync.swinging or not root or not aimPart then return false end
	farmSync.swinging = true
	task.spawn(function()
		local hb, tr
		pcall(function()
			local tracks = farmSync.swingTracks(root.Parent, farmSync.slotData)
			if tracks then
				farmSync.combo = (farmSync.combo or 0) % #tracks + 1
				tr = tracks[farmSync.combo]
				tr:Play(0.1, 0.01, 0.65)
			end
			local dir = aimPart.Position - root.Position
			farmSync.velVec = dir.Magnitude > 0 and dir.Unit * KA.HitSpeed or V3_ZERO
			farmSync.velUntil = os.clock() + 0.3
			hb = RunService.Heartbeat:Connect(function()
				if os.clock() < farmSync.velUntil and root.Parent then root.AssemblyLinearVelocity = farmSync.velVec end
			end)
			task.wait(0.1)
			postRemote:FireServer("Attacks", "Slash", true)
			task.wait(0.03)
			local n = 0
			for _, nape in ipairs(targets) do
				if nape and nape.Parent then
					postRemote:FireServer("Hitboxes", "Register", nape, 0.08 + math.random() * 0.05)
					n = n + 1
				end
			end
			farmSync.slash = (farmSync.slash or 0) + 1
			farmSync.reg = (farmSync.reg or 0) + n
			task.wait(0.12)
			farmSync.velUntil = 0
			-- ไคลเอนต์แท้ส่ง Slash false ~0.6 วิหลังปล่อยเมาส์ ; จบก่อนสวิงถัดไป (SwingPeriod 0.85) เสมอ
			task.wait(0.35)
			postRemote:FireServer("Attacks", "Slash", false)
		end)
		if hb then hb:Disconnect() end
		if tr then pcall(function() tr:Stop(0.2) end) end
		farmSync.velUntil = 0
		farmSync.swinging = false
	end)
	return true
end
```

### 2.2 `farmSync.swingTracks(char, slotData)` — อนิเมชันฟัน (L1025-1050)

โหลด Air_Hit_1/2/3 ของ animation pack ที่ผู้เล่นใส่, priority Action4, weight 0.01 (ไม่ขยับให้เห็นแต่เซิร์ฟนับ)

```lua
function farmSync.swingTracks(char, slotData)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	if farmSync.animOwner == animator and farmSync.tracks then return farmSync.tracks end
	local ids = { 14518648320, 14518651360, 14518654101 }
	pcall(function()
		local pack = type(slotData) == "table" and slotData.Animation_Pack
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local st = mods and mods:FindFirstChild("Storage")
		local am = st and st:FindFirstChild("Animations")
		local A = pack and am and require(am)
		local p = A and A.Blades and A.Blades[pack]
		if p and p.Air_Hit_1 and p.Air_Hit_2 and p.Air_Hit_3 then ids = { p.Air_Hit_1.ID, p.Air_Hit_2.ID, p.Air_Hit_3.ID } end
	end)
	local tracks = {}
	for _, id in ipairs(ids) do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. tostring(id)
		local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
		if ok and tr then tr.Priority = Enum.AnimationPriority.Action4 tracks[#tracks + 1] = tr end
	end
	if #tracks == 0 then return nil end
	farmSync.animOwner, farmSync.tracks, farmSync.combo = animator, tracks, 0
	return tracks
end
```

### 2.3 `farmSync.spearFree(char)` — นับหอกว่าง (L1099-1119)

คืน `(เลขสูงสุดที่ว่าง, จำนวนว่าง, เลขต่ำสุดที่ Used แล้ว, มี rig ไหม)` — คี่ซ้าย คู่ขวา

```lua
function farmSync.spearFree(char)
	local rig = char and char:FindFirstChild("Rig_" .. lp.Name)
	local best, n, used = nil, 0, nil
	if not rig then return nil, 0, nil, false end
	for _, side in ipairs({ "LeftLowerArm", "RightLowerArm" }) do
		local arm = rig:FindFirstChild(side)
		local sp = arm and arm:FindFirstChild("Spears")
		if sp then
			for _, p in ipairs(sp:GetChildren()) do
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
```

### 2.4 `farmSync.spear(root, targets, bossPart)` — หอก (L1124-1190)

`S_Fire(ชื่อหอก)` ต้องได้ `true` ก่อน -> `S_Explode(ตำแหน่ง, Time_Difference)` สูงสุด 9 ลูกในเฟรมเดียว
จุดระเบิดต้องห่างจากตัวเรา >= 150 studs (กันระเบิดตัวเอง), บอส = จุดอ่อน x `KA.SpearBossBlasts`
มีโหมดทดลอง `KA.InfiniteSpear` (ยิงพาร์ตที่ Used แล้ว) พร้อมตัวนับปฏิเสธ 3 ครั้งติด = ปิด

```lua
function farmSync.spear(root, targets, bossPart)
	if farmSync.swinging or not root then return false end
	local pick, _, usedPick, hasRig = farmSync.spearFree(root.Parent)
	local infinite = false
	if not pick then
		local inf = farmSync.inf
		if not KA.InfiniteSpear or inf.dead or not hasRig then return false end
		if os.clock() - inf.lastTry < 1.2 then return false end
		inf.lastTry = os.clock()
		pick = usedPick or 1
		infinite = true
	end
	farmSync.swinging = true
	task.spawn(function()
		pcall(function()
			local fired = getRemote:InvokeServer("Spears", "S_Fire", tostring(pick)) == true
			if infinite then
				local inf = farmSync.inf
				if fired then
					inf.rejects = 0
					inf.ok = inf.ok + 1
					if inf.ok == 1 or inf.ok % 50 == 0 then log("infinite spear: server ACCEPTED used spear #" .. tostring(pick) .. " (" .. inf.ok .. " shots)") end
				else
					inf.rejects = inf.rejects + 1
					if inf.rejects >= 3 then
						inf.dead = true
						log("infinite spear: server rejected used spear 3x - off for this place, refilling normally")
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
				for _ = 1, times do blasts[#blasts + 1] = pos end
			end
			if bossPart then
				add(bossPart, KA.SpearBossBlasts)
				local m = bossPart.Parent and bossPart.Parent.Parent and bossPart.Parent.Parent.Parent
				if m then seen[m] = true end
			end
			for _, t in ipairs(targets) do
				local m = t and t.Parent and t.Parent.Parent and t.Parent.Parent.Parent
				if m and not seen[m] then
					seen[m] = true
					add(t, 1)
				end
			end
			local td = 0.3 + math.random() * 0.3
			for i = 1, math.min(#blasts, 9) do postRemote:FireServer("Spears", "S_Explode", blasts[i], td) end
			farmSync.reg = (farmSync.reg or 0) + math.min(#blasts, 9)
		end)
		task.wait(0.2)
		farmSync.swinging = false
	end)
	return true
end
```

### 2.5 `bladeSegmentsLeft(rig)` / `isBladeBroken(rig)` — ตัวตัดสินว่าฟันได้ไหม (L961-976)

เกมมาร์กดาบหักด้วย attribute `Broken` ไล่ 7 ท่อนสองมือ (ODMG.module:51-58)

```lua
local function bladeSegmentsLeft(rig)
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

local function isBladeBroken(rig)
	if not (rig and rig:FindFirstChild("LeftHand")) then return false end
	return bladeSegmentsLeft(rig) == 0
end
```

## 3. ฟังก์ชันเติมกระสุน / รีโหลด (ส่วนหนึ่งของวงจรโจมตี)

### 3.1 `farmSync.refillsLeft()` (L2874)

```lua
function farmSync.refillsLeft() return tonumber(lp:GetAttribute("Refills")) end
```

### 3.2 `farmSync.refillTrip(rpart, done, what)` (L2875-2901)

ไปยืนห่างถัง 6 studs + `firetouchinterest` + `Attacks/Reload(ถัง)` ; คืน `true` = Refills ลดจริง

```lua
function farmSync.refillTrip(rpart, done, what)
	local t0 = os.clock()
	while os.clock() < (farmSync.dodgeUntil or 0) and os.clock() - t0 < 10 do task.wait(0.2) end
	if farmSync.tripCF or os.clock() < (farmSync.dodgeUntil or 0) then return nil end
	local before = farmSync.refillsLeft()
	local mine
	pcall(function()
		local p = (rpart.CFrame * CFrame.new(0, 0, -6)).Position
		mine = CFrame.new(p.X, rpart.Position.Y + 3, p.Z)
		farmSync.tripCF = mine
		task.wait(1)
		local ch = lp.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp and firetouchinterest then
			pcall(function() firetouchinterest(hrp, rpart, 0) task.wait(0.1) firetouchinterest(hrp, rpart, 1) end)
		end
		postRemote:FireServer("Attacks", "Reload", rpart)
		local t = os.clock()
		repeat task.wait(0.25) until os.clock() - t > 5 or done()
		task.wait(0.3)
	end)
	if mine and farmSync.tripCF == mine then farmSync.tripCF = nil end
	local after = farmSync.refillsLeft()
	log(tostring(what) .. ": refill trip (refills " .. tostring(before) .. " -> " .. tostring(after) .. ")")
	return before ~= nil and after ~= nil and after < before
end
```

### 3.3 `handleWeaponReload()` (L2903-3002)

วนทุก 0.5 วิ: ดาบหมดชุด/สลับชุดไม่ติด -> เติมที่ถังหรือ `Blades/Reload` ; หอกหมด -> เติมที่ถัง
ส่วนที่ยิง remote จริง:

- L2892 `postRemote:FireServer("Attacks", "Reload", rpart)` (ใน refillTrip)
- L2949 `pcall(function() postRemote:FireServer("Attacks", "Reload") end)` (ไม่มีถัง = ยิงเปล่าครั้งเดียว)
- L2963 `pcall(function() getRemote:InvokeServer("Blades", "Reload") end)` (สลับชุดดาบ)

```lua
local function handleWeaponReload()
	if not autoReloadEnabled then return end
	if isReloading then return end
	if isLobby then return end
	if os.clock() - lastReloadTime < getgenv().AutoFarmConfig.ReloadCooldown then return end

	local HUD = INTERFACE:FindFirstChild("HUD")
	if not HUD then return end

	local weaponType = getWeaponType()
	if not weaponType then return end

	-- เติมไม่ติด (Refills ไม่ลด / หมด) = พัก 20 วิ ให้บล็อกสลับชุดทำงานแทน
	local canRefill = (farmSync.refillsLeft() or 1) > 0 and (os.clock() - (farmSync.refillFailAt or 0)) > 20

	if weaponType == "Blades" then
		local char = lp.Character
		local rig = char and char:FindFirstChild("Rig_" .. lp.Name)
		local current = getBladeCount() or 0
		local broken = rig and isBladeBroken(rig)
		local segLeft = rig and bladeSegmentsLeft(rig) or 7
		local swapStuck = (farmSync.swapFails or 0) >= 2
		if (current == 0 or swapStuck) and segLeft <= 2 and autoRefillEnabled and canRefill then
			local rpart = getCachedRefillPart()
			if rpart and AutoFarm._running and not farmSync.tripCF then
				isReloading = true
				lastReloadTime = os.clock()
				lastRefillTime = os.clock()
				task.spawn(function()
					local ok = farmSync.refillTrip(rpart, function()
						local r2 = lp.Character and lp.Character:FindFirstChild("Rig_" .. lp.Name)
						return (getBladeCount() or 0) > current or (swapStuck and r2 and bladeSegmentsLeft(r2) > 2)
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
			local before = tonumber(lp:GetAttribute("Refills"))
			pcall(function() postRemote:FireServer("Attacks", "Reload") end)
			task.delay(3, function()
				if tonumber(lp:GetAttribute("Refills")) == before then farmSync.refillFailAt = os.clock() lastRefillTime = 0 end
				log("blade: full-reload no station (refills " .. tostring(before) .. " -> " .. tostring(lp:GetAttribute("Refills")) .. ")")
				isReloading = false
			end)
			return
		end
		if broken and current > 0 and (os.clock() - lastRefillTime) > 6 then
			isReloading = true
			lastReloadTime = os.clock()
			lastBladeReloadTime = os.clock()
			if os.clock() - (getgenv()._swapLogAt or 0) > 20 then getgenv()._swapLogAt = os.clock(); log("blade: swap set (" .. current .. " left)") end
			pcall(function() getRemote:InvokeServer("Blades", "Reload") end)
			task.delay(0.5, function() isReloading = false end)
			task.delay(1.5, function()
				local r2 = lp.Character and lp.Character:FindFirstChild("Rig_" .. lp.Name)
				if r2 and isBladeBroken(r2) then
					farmSync.swapFails = (farmSync.swapFails or 0) + 1
					if farmSync.swapFails == 2 then log("blade: swap not taking - forcing refill at station") end
				else
					farmSync.swapFails = 0
				end
			end)
			return
		end

	elseif weaponType == "Spears" then
		local _, freeN, _, hasRig = farmSync.spearFree(lp.Character)
		if not hasRig then return end
		if KA.InfiniteSpear and not farmSync.inf.dead then return end
		if freeN == 0 and autoRefillEnabled and canRefill and not farmSync.swinging then
			local rpart = getCachedRefillPart()
			if rpart and AutoFarm._running and not farmSync.tripCF then
				isReloading = true
				lastReloadTime = os.clock()
				lastRefillTime = os.clock()
				task.spawn(function()
					local ok = farmSync.refillTrip(rpart, function()
						local c2 = lp.Character
						local _, n2 = farmSync.spearFree(c2)
						return n2 >= (tonumber(c2 and c2:GetAttribute("Max_Spears")) or 1)
					end, "spear")
					if ok == false then farmSync.refillFailAt = os.clock() end
					isReloading = false
				end)
			end
		end
	end
end
```

## 4. การยิงในลูป AutoFarm

### 4.1 ประกอบชุดเป้า MultiHit / TailFix (L1833-1871)

```lua
					local hitTargets = { targetPart }
					-- ‼️ หอก Escort/Defend รอ objective : ห้ามฆ่าจนเหลือน้อยกว่าที่ต้องเก็บ (ดู tsKeepFloor)
					local hitCap = getgenv().MultiHitCount
					local keepFloor = tsKeepFloor()
					if keepFloor > 0 then hitCap = math.max(1, math.min(hitCap, #validNapes - keepFloor)) end
					if getgenv().MultiHit and KA.TailFix then
						local pool = {}
						for i = 1, #validNapes do
							local n = validNapes[i]
							if n ~= targetPart and n.Parent then
								local tm = n.Parent.Parent.Parent
								if not tm:GetAttribute("Dead") then
									pool[#pool + 1] = { n = n, h = farmSync.hits[tm] or 0, i = i }
								end
							end
						end
						table.sort(pool, function(a, b)
							if a.h ~= b.h then return a.h < b.h end
							return a.i < b.i
						end)
						for k = 1, math.min(#pool, hitCap - 1) do
							hitTargets[#hitTargets + 1] = pool[k].n
						end
					elseif getgenv().MultiHit then
						local count = 1
						for i = 1, #validNapes do
							if count >= hitCap then break end
							local n = validNapes[i]
							if n ~= targetPart and n.Parent then
								local tm = n.Parent.Parent.Parent
								if not tm:GetAttribute("Dead") then
									table.insert(hitTargets, n)
									count = count + 1
								end
							end
						end
					end
```

### 4.2 Gate ก่อนยิง + เรียก swing/spear (L1812-1882)

เงื่อนไขยิง: `not targetIsRoaring and not bladeBroken and syncOk and (dx*dx + dz*dz) <= AttackRangeSq and (now - lastAttack) >= AttackCooldown`

`syncOk` = SwingSync: ถ้าเซิร์ฟเพิ่งนับสวิง (`Damage_Check`) ภายใน `KA.SwingSyncHold` วินาที = ยังไม่ยิง

```lua
				local dx = root.Position.X - targetPart.Position.X
				local dz = root.Position.Z - targetPart.Position.Z

				local bladeBroken = false
				if curWeapon == "Blades" then
					local bchar = lp.Character
					local brig = bchar and bchar:FindFirstChild("Rig_" .. lp.Name)
					if brig and isBladeBroken(brig) then bladeBroken = true end
				end
				local syncOk = true
				if KA.SwingSync and curWeapon == "Blades" and (now - farmSync.ack) < KA.SwingSyncHold then
					syncOk = false
				end
				if not targetIsRoaring and not bladeBroken and syncOk and (dx*dx + dz*dz) <= AttackRangeSq and (now - lastAttack) >= getgenv().AutoFarmConfig.AttackCooldown then
					lastAttack = now

					-- ... hitTargets ประกอบด้านบน ...

					if curWeapon == "Blades" then
						farmSync.slotData = slotData
						-- สวิงเก่ายังไม่จบ = ไม่นับคูลดาวน์ รอบหน้าลองใหม่
						if not farmSync.swing(root, hitTargets, targetPart) then lastAttack = 0 end
					else
						if not farmSync.spear(root, hitTargets, (targetPart == bossHitPoint) and targetPart or nil) then lastAttack = 0 end
					end
				end
```

### 4.3 ตัวรับสัญญาณสวิงจากเซิร์ฟ (SwingSync / hit counter) (L1195-1212)

```lua
	postRemote.OnClientEvent:Connect(function(a1, a2, a3, a4)
		if a1 == "Zones" and a2 == "Damage_Check" then
			farmSync.ack = os.clock()
			farmSync.acked = (farmSync.acked or 0) + 1
		elseif a1 == "Effects" and a2 == "Hit" and typeof(a3) == "Instance" then
			farmSync.hits[a3] = (farmSync.hits[a3] or 0) + 1
		elseif a2 == "Client" and DODGE[tostring(a1)] then
```

### 4.4 Mastery / แปลงร่าง (L1539-1548, L1754-1789)

แปลงร่างเมื่อ Bar เต็ม:

```lua
			if getgenv().MasteryFarmConfig.Enabled then
				local shiftReady = lp:GetAttribute("Bar") and lp:GetAttribute("Bar") == 100
				if not isShifted and shiftReady then
					repeat 
						getRemote:InvokeServer("S_Skills", "Usage", "999", false) 
						task.wait(1) 
					until not self._running or (lp.Character and lp.Character:GetAttribute("Shifter"))
					continue
				end
			end
```

ตีตอนแปลงร่าง (Slash + Register พร้อม combo index + ยิงสกิล):

```lua
					if not targetIsRoaring then
						if doPunch and (now - lastMasteryPunch) >= 1 then
							lastMasteryPunch = now
							postRemote:FireServer("Attacks", "Slash", true)
							postRemote:FireServer("Hitboxes", "Register", targetPart, nil, masteryComboIndex) 
							masteryComboIndex = masteryComboIndex + 1
							if masteryComboIndex > 4 then masteryComboIndex = 1 end
						end

						if doSkills and slotData and slotData.Skills and slotData.Skills.Shifter and not getgenv().ShifterSkillsRunning then
							getgenv().ShifterSkillsRunning = true
							task.spawn(function()
								for _, skillId in ipairs(slotData.Skills.Shifter) do
									local idNum = tonumber(skillId)
									if idNum and idNum ~= 200 and idNum ~= 300 and idNum ~= 400 and idNum ~= 210 and idNum ~= 211 and idNum ~= 306 and idNum ~= 308 and idNum ~= 402 and idNum ~= 403 and idNum ~= 407 then
										getRemote:InvokeServer("S_Skills", "Usage", tostring(skillId), false)
									end
									task.wait(1)
								end
								getgenv().ShifterSkillsRunning = false
							end)
						end
					end
```

### 4.5 Colossal Raid

เฟส 1 — ยิงปืนใหญ่ (L1432-1475):

```lua
					if cannonModel and not getgenv()._colossalCannonRunning then
						getgenv()._colossalCannonRunning = true
						task.spawn(function()
							local function getLiveNapePos()
								local ct = titansFolder:FindFirstChild("Colossal_Titan")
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

							local impactConn = postRemote.OnClientEvent:Connect(function(a1, a2, cannonObj, hitbox, ...)
								if a1 ~= "Skills" or a2 ~= "Impact" then return end
								if not getgenv()._colossalCannonRunning then return end
								local ref = cannonObj or workspace:FindFirstChild("Cannon")
								if not ref then return end
								for i = 1, 30 do
									local napePos = getLiveNapePos()
									if napePos then
										postRemote:FireServer("S_Skills", "Impact", ref, napePos)
									end
								end
							end)

							while self._running and not isStallDone() do
								getRemote:InvokeServer("Cannon", "State", cannonModel, true)
								task.wait(0.1)
								getRemote:InvokeServer("Cannon", "Shoot", {BarrelWood = 40, Base = 0})
								task.wait(2)
							end

							impactConn:Disconnect()
							pcall(function() getRemote:InvokeServer("Cannon", "State", cannonModel, false) end)
							getgenv()._colossalCannonRunning = false
							UpdateStatus("Colossal Raid - Phase 1 Complete!")
						end)
					end
```

เฟส 2 — ฆ่า Colossal (L1479-1508): ใช้ `farmSync.spear` ถ้าถือหอก ไม่งั้น `farmSync.swing`

```lua
							while self._running do
								local napePart, napePos = getNapeTarget()
								if not napePart or not napePos then task.wait() continue end
								if lp:GetAttribute("Weapon") == "Spears" then
									if os.clock() - (farmSync.colSpearAt or 0) >= 1 and farmSync.spear(root, { napePart }, napePart) then farmSync.colSpearAt = os.clock() end
								else
									farmSync.swing(root, { napePart }, napePart)
								end
								task.wait()
							end
```

### 4.6 หลบ Roar (L1191-1213)

เซิร์ฟส่ง `("202"|"206"|"307"|"404","Client",nil,บอส)` ก่อนโดนจริง ~2.5 วิ -> ไปจอดห่าง (900,400) 9 วิ

```lua
	postRemote.OnClientEvent:Connect(function(a1, a2, a3, a4)
		if a1 == "Zones" and a2 == "Damage_Check" then
			farmSync.ack = os.clock()
			farmSync.acked = (farmSync.acked or 0) + 1
		elseif a1 == "Effects" and a2 == "Hit" and typeof(a3) == "Instance" then
			farmSync.hits[a3] = (farmSync.hits[a3] or 0) + 1
		elseif a2 == "Client" and DODGE[tostring(a1)] then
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
```

### 4.7 AutoEscape (โดนไททันจับ) (L3049-3062)

```lua
getgenv().AutoEscape = false
postRemote.OnClientEvent:Connect(function(...)
	local args = {...}
	if getgenv().AutoEscape and args[1] == "Titans" and args[2] == "Grab_Event" then
		pcall(function()
			local btns = INTERFACE:FindFirstChild("Buttons")
			if btns then btns.Visible = not getgenv().AutoEscape end
		end)
		postRemote:FireServer("Attacks", "Slash_Escape")
	end
end)
```

### 4.8 ตัวเลือกเป้า (L1596-1705)

สรุปตรรกะ:
- กรอง `validNapes` ที่ยังไม่ `Killed`, ไม่มี `Fake.Collision.CanCollide == false`, ไม่ `Dead`
- ข้ามบอสที่ยังไม่มี `State`, ข้าม Armored/Colossal ตามเงื่อนไข raid
- ระยะแนวราบอย่างเดียว `dx² + dz²` เทียบ `referencePos` (จุด objective ถ้ามี ไม่งั้นตัวเรา)
- ให้แต้มเป้าเดิม (`_currentTargetNape`) -15000 กันสลับเป้าไปมา
- เลือกเป้าด้วยความหนาแน่น: นับไททันอื่นในรัศมี `KA.HitRadius or AttackRange` แล้วเลือกตัวที่รุมมากสุด (ไม่ใช่ใกล้สุด)

คะแนนความหนาแน่น (L1673-1697):

```lua
			if not isStall and #candidates > 1 then
				local covR = tonumber(KA.HitRadius) or getgenv().AutoFarmConfig.AttackRange or 300
				local covR2 = covR * covR
				local bestScore, bestNape = -1, nil
				for a = 1, #candidates do
					local na = candidates[a]
					if na.Parent then
						local pax, paz = na.Position.X, na.Position.Z
						local cnt = 0
						for b = 1, #candidates do
							local nb = candidates[b]
							local ex = pax - nb.Position.X
							local ez = paz - nb.Position.Z
							if ex * ex + ez * ez <= covR2 then cnt = cnt + 1 end
						end
						if getgenv()._currentTargetNape == na then cnt = cnt + 1 end
						if cnt > bestScore then bestScore = cnt bestNape = na end
					end
				end
				if bestNape then
					closestNape = bestNape
					closestIsBoss = bossNames[bestNape.Parent.Parent.Parent.Name] or false
				end
			end
```

## 5. ค่าคอนฟิกที่คุมการโจมตี

| ค่า | ปริยาย | ใช้ที่ | หมายเหตุ |
|-----|--------|--------|----------|
| `KA.AttackRange` | 300 | L65, L3072 | ระยะเริ่มสวิงแนวราบ |
| `KA.HitRadius` | nil | L67, L1674 | รัศมีนับความหนาแน่นเป้า |
| `KA.MultiHit` | true | L60, L3073 | ยิงหลายเป้าต่อสวิง |
| `KA.MultiHitCount` | 20 | L62, L3074 | เพดานเป้าต่อสวิง |
| `KA.TailFix` | false | L125, L1838 | เลือกเป้าเสริมจากตัวที่โดนน้อยสุด |
| `KA.SwingSync` | true | L116, L1827 | พักยิงหลังเซิร์ฟนับสวิงแล้ว |
| `KA.SwingSyncHold` | 0.9 | L117 | หน้าต่างกันยิงเปล่า |
| `KA.SwingPeriod` | 0.85 (min 0.8) | L133, L1348 | คูลดาวน์ดาบต่อสวิง |
| `KA.HitSpeed` | 400 (clamp 0-450) | L130, L1066 | ความเร็วพุ่งตอนสวิง (เซิร์ฟคิดดาเมจจากความเร็วจริง) |
| `KA.EarlyAttack` | true | L120, L1251-1253, L1270 | เริ่มตีตั้งแต่ไททันเกิด ไม่รอหน้าโหลด |
| `KA.SpearHover` | 165 (150-260) | L136, L1795 | ลอยเหนือจุดระเบิด (+80 ตอนตีจุดอ่อนบอส) |
| `KA.SpearBossBlasts` | 9 (1-9) | L138, L1171 | จำนวน S_Explode ใส่บอสต่อ S_Fire หนึ่งครั้ง |
| `KA.InfiniteSpear` | false | L141, L1131 | โหมดทดลองยิงหอกที่ Used แล้ว |

## 6. ตัวกันพลาดที่เกี่ยวกับการโจมตี

- **SwingSync** (L1824-1830): ไม่ยิงสวิงใหม่ถ้าเซิร์ฟเพิ่ง ack `Damage_Check` ภายใน `SwingSyncHold`
- **bladeBroken** (L1818-1823): ไม่ยิง Slash/Register ตอนดาบหักหมด
- **attackTitanReady** (L1739-1745): หลัง Attack_Titan เกิด รอ 5 วิก่อนตี
- **tsKeepFloor** (L765-781): จำกัด MultiHit ไม่ให้ฆ่าไททันหมดระหว่างรอ objective ของเควสหอก
- **holdFor** (L1711-1730): ด่าน Missions ที่เหลือไททันตัวสุดท้าย รอ 12-20 วิ (สุ่มครั้งเดียวต่อด่าน)
- **min 150 studs** (L1164-1167, L1794-1795): ระยะจุดระเบิดหอกกับการลอยตัว กัน Glass Cannon ตายเอง

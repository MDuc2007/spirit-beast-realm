--[[
	Quái ngoài đất hoang (Config/Wilds): bầy lang thang quanh người chơi và tiểu trùm có tên riêng.
	Bầy quái là quái thường của vùng gần nhất nên vẫn tính vào nhiệm vụ của vùng đó. Đồ rơi của tiểu trùm ở DropService.mini.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Net = require(Shared.Net)
local Wilds = require(Shared.Config.Wilds)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local WorldService = require(script.Parent.WorldService)

local WildsService = {
	Packs = {} :: { any }, -- { Pos, Zone, List = { enemy } }
	Minis = {} :: { [string]: any }, -- [mã vùng] = { Def, Enemy = con đang có mặt hoặc nil, Next = os.clock() ra lần tới }
}
local rng = Random.new()
local resting: { any } = {} -- chỗ vừa bị diệt sạch: { Pos, Until }
local SKY = 280 -- cao hơn mức này là phòng riêng, hầm mỏ, đảo AFK
local STEP = 2

local function flatDist(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

-- Người chơi đang ở ngoài trời: { Player, Pos, Level }
local function outside(): { any }
	local list = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local _, humanoid, root = CharacterService.parts(player)
		if data and humanoid and root and humanoid.Health > 0 and root.Position.Y < SKY then
			table.insert(list, { Player = player, Pos = root.Position, Level = data.Level })
		end
	end
	return list
end

-- Chỗ này cho một bầy đứng được không; trả về vùng gần nhất
function WildsService.fits(x: number, z: number): any
	local rules = Wilds.Packs
	if x * x + z * z < rules.Town ^ 2 or WorldMap.isSafe(x, z) then
		return nil
	end
	local at = Vector3.new(x, 0, z)
	for _, place in WorldService.Points.settlements do
		if flatDist(place.Pos, at) < place.Radius + 55 then
			return nil
		end
	end
	for _, pack in WildsService.Packs do
		if flatDist(pack.Pos, at) < rules.Gap then
			return nil
		end
	end
	for _, spot in resting do
		if flatDist(spot.Pos, at) < rules.Gap then
			return nil
		end
	end
	for _, dens in WorldService.Points.dens do
		for _, den in dens do
			if flatDist(den, at) < 60 then
				return nil
			end
		end
	end
	return if WorldMap.border(x, z) > WorldMap.Range + 6 then WorldService.wild(x, z, 4, rules.Clear - 18, true) else nil
end

-- Loại quái cho người chơi cấp này; cả vùng đều mạnh hơn thì lấy loại yếu nhất
local function kindFor(zone, level: number): any
	local fit, weakest = {}, nil
	for _, def in Enemies.ByZone[zone.Id] or {} do
		if not def.Boss then
			if not weakest or def.Level < weakest.Level then
				weakest = def
			end
			if def.Level <= level + Wilds.Packs.Above then
				table.insert(fit, def)
			end
		end
	end
	return if #fit > 0 then fit[rng:NextInteger(1, #fit)] else weakest
end

local function gather(info): boolean
	local rules = Wilds.Packs
	for _ = 1, 12 do
		local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(rules.Ring[1], rules.Ring[2])
		local x, z = info.Pos.X + math.cos(a) * d, info.Pos.Z + math.sin(a) * d
		local zone = WildsService.fits(x, z)
		local def = zone and kindFor(zone, info.Level)
		if def then
			-- không hiện ra ngay trước mặt một người chơi khác
			for _, other in outside() do
				if flatDist(other.Pos, Vector3.new(x, 0, z)) < rules.Ring[1] * 0.8 then
					return false
				end
			end
			local pack = { Pos = WorldMap.ground(x, z), Zone = zone, List = {} :: { any } }
			local n = rng:NextInteger(rules.Size[1], rules.Size[2])
			for i = 1, n do
				local b = i / n * math.pi * 2
				local enemy = EnemyService.spawn(def, WorldMap.ground(x + math.cos(b) * 8, z + math.sin(b) * 8), { Elite = rng:NextNumber() < rules.Elite })
				enemy.Wild = true
				table.insert(pack.List, enemy)
			end
			table.insert(WildsService.Packs, pack)
			return true
		end
	end
	return false
end

local function tendPacks(infos: { any }, now: number)
	local rules = Wilds.Packs
	for i = #resting, 1, -1 do
		if now > resting[i].Until then
			table.remove(resting, i)
		end
	end
	for i = #WildsService.Packs, 1, -1 do
		local pack = WildsService.Packs[i]
		for k = #pack.List, 1, -1 do
			if pack.List[k].Dead then
				table.remove(pack.List, k)
			end
		end
		if #pack.List == 0 then
			table.remove(WildsService.Packs, i)
			table.insert(resting, { Pos = pack.Pos, Until = now + rules.Respawn })
			continue
		end
		local watched = false
		for _, info in infos do
			watched = watched or flatDist(info.Pos, pack.Pos) < rules.Forget
		end
		if not watched then
			for _, enemy in pack.List do
				EnemyService.remove(enemy)
			end
			table.remove(WildsService.Packs, i)
		end
	end
	for _, info in infos do
		if #WildsService.Packs >= rules.Total then
			break
		end
		local near = 0
		for _, pack in WildsService.Packs do
			if flatDist(info.Pos, pack.Pos) < rules.Sight then
				near += 1
			end
		end
		if near < rules.Near then
			gather(info) -- mỗi nhịp nhiều nhất một bầy cho một người
		end
	end
end

-- "north-west": trên bản đồ, bắc là -Z
local function bearing(from: Vector2, to: Vector3): string
	local names = { "east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east" }
	return names[math.round(math.atan2(to.Z - from.Y, to.X - from.X) / (math.pi / 4)) % 8 + 1]
end

function WildsService.rise(zoneId: string): any
	local slot, dens = WildsService.Minis[zoneId], WorldService.Points.dens[zoneId]
	if not slot or slot.Enemy or not dens or #dens == 0 then
		return nil
	end
	local rules, zone, def = Wilds.Mini, Zones.ById[zoneId], slot.Def
	local pos = dens[rng:NextInteger(1, #dens)]
	slot.Enemy = EnemyService.spawn(def, pos, { Hp = rules.Hp, Damage = rules.Damage, Loot = rules.Reward, Gems = rng:NextInteger(rules.Gems[1], rules.Gems[2]) })
	slot.Enemy.Wild = true
	-- chỉ báo, không có nút dịch chuyển; báo cho người hợp cấp hoặc đang ở gần
	for _, info in outside() do
		if def.Level - rules.Below <= info.Level and info.Level <= def.Level + rules.Over or flatDist(info.Pos, pos) < rules.Close then
			Net.fire(info.Player, "Announce", `{def.Name} (Lv.{def.Level}) prowls the wilds {bearing(zone.Center, pos)} of {zone.Name}`, "Epic")
		end
	end
	return slot.Enemy
end

local function tendMinis(now: number)
	for zoneId, slot in WildsService.Minis do
		local enemy = slot.Enemy
		if not enemy then
			if now >= slot.Next then
				WildsService.rise(zoneId)
			end
		elseif enemy.Hp < enemy.MaxHp and now - (enemy.HitAt or 0) > Wilds.Mini.Calm then
			EnemyService.heal(enemy, enemy.MaxHp)
			table.clear(enemy.Damagers)
			enemy.Target = nil
		end
	end
end

function WildsService.start()
	for zoneId, def in Wilds.ByZone do
		WildsService.Minis[zoneId] = { Def = def, Enemy = nil, Next = os.clock() + rng:NextNumber(Wilds.Mini.First[1], Wilds.Mini.First[2]) }
	end
	EnemyService.Died:Connect(function(enemy, contributors)
		local slot = enemy.Def.Mini and WildsService.Minis[enemy.Def.Zone]
		if slot and slot.Enemy == enemy then
			slot.Enemy, slot.Next = nil, os.clock() + Wilds.Mini.Respawn
			for _, player in contributors do
				Net.fire(player, "Announce", `{enemy.Def.Name} was defeated!`, "Epic")
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(STEP)
			local now = os.clock()
			local ok, err = pcall(function()
				tendPacks(outside(), now)
				tendMinis(now)
			end)
			if not ok then
				warn(`[Wilds] {err}`)
			end
		end
	end)
end

return WildsService

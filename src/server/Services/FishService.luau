--[[
	Câu cá: ném phao xuống nước, chờ cá cắn, giật cần kịp lúc rồi kéo khi vạch chạy vào vùng xanh.
	Máy chủ giữ hết: chỗ ném có phải nước không, cá gì, lúc nào cắn (chỉ báo khi cắn), kéo có trúng không. Bấm bừa liên tục thì cá chạy mất.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Gather = require(Shared.Config.Gather)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local GatherService = require(script.Parent.GatherService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local FishService = {}
local rules = Gather.Fishing
local rng = Random.new()
local flat = Vector3.new(1, 0, 1)
local casts: { [Player]: any } = {} -- { Fish, At, From, Stage = "wait" | "bite" | "pull", BiteAt, Until, Began, Left, Misses, Center, Width }
FishService.Casts = casts

local function finite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e5
end

-- Vùng có cá ở (x, z): trên đảo thì của đảo đó, thị trấn thì vùng gần nhất
local function zoneOf(x: number, z: number): string
	local id = WorldMap.landAt(x, z)
	if id and Zones.ById[id] then
		return id
	end
	local best, low = Zones.List[1].Id, math.huge
	for _, zone in Zones.List do
		local d = (zone.Center - Vector2.new(x, z)).Magnitude
		if d < low then
			best, low = zone.Id, d
		end
	end
	return best
end

-- Quay xem con gì cắn
function FishService.roll(kind: string, zoneId: string, level: number, tier: number)
	local list = Gather.FishOf[if kind == "lake" and rng:NextNumber() < rules.LakeChance then "lake" else zoneId]
	local total = 0
	for _, def in list do
		total += Gather.fishWeight(def.Rarity, level, tier)
	end
	local roll = rng:NextNumber() * total
	for _, def in list do
		roll -= Gather.fishWeight(def.Rarity, level, tier)
		if roll <= 0 then
			return def
		end
	end
	return list[1]
end

-- Thu cần. rest: giây phải nghỉ trước khi ném lại
local function finish(player: Player, rest: number, event: string, ...)
	local cast = casts[player]
	casts[player] = nil
	local session = DataService.session(player)
	if session then
		session.FishAt = os.clock() + rest
	end
	GatherService.near(cast.At, "Fish", event, player, ...)
end

local function cast(player: Player, x: any, z: any): (boolean, any)
	local why = GatherService.blocked(player)
	if why then
		return false, why
	elseif not finite(x) or not finite(z) then
		return false
	end
	local session = DataService.session(player)
	local _, humanoid, root = CharacterService.parts(player)
	if casts[player] or os.clock() < (session.FishAt or 0) or not humanoid or not root then
		return false
	end
	local from = root.Position
	local far = ((Vector3.new(x, 0, z) - from) * flat).Magnitude
	local kind, top = Gather.water(x, z)
	if from.Y > 280 or far > rules.Max + 4 or far < rules.Min - 3 or not kind or not top or math.abs(from.Y - top) > 40 then
		return false, "Cast into water nearby"
	end
	GatherService.stop(player)
	CharacterService.dismount(player)
	local data = DataService.get(player)
	casts[player] = {
		Fish = FishService.roll(kind, zoneOf(from.X, from.Z), GatherService.level(player, "fish"), data.Tools.fish),
		At = Vector3.new(x, top, z), From = from, Stage = "wait", Misses = 0,
		BiteAt = os.clock() + rng:NextNumber() * (rules.Wait[2] - rules.Wait[1]) + rules.Wait[1],
	}
	GatherService.near(from, "Fish", "cast", player, Vector3.new(x, top, z), data.Tools.fish)
	return true
end

-- Một lần kéo: vùng xanh ở chỗ mới
local function stage(player: Player, line)
	local info = rules.Rarity[line.Fish.Rarity]
	line.Width = info.Width * 0.92 ^ (info.Pulls - line.Left) + Gather.Tiers[DataService.get(player).Tools.fish].Rod
	line.Center = 0.3 + rng:NextNumber() * (0.92 - line.Width / 2 - 0.3)
	line.Began = os.clock()
	line.Until = line.Began + rules.Stage + rules.Lag
	return { State = "pull", Center = line.Center, Width = line.Width, Period = info.Period, Left = line.Left, Total = info.Pulls, Misses = line.Misses, Rarity = line.Fish.Rarity }
end

local function catch(player: Player, line)
	local def = line.Fish
	local info, data = rules.Rarity[def.Rarity], DataService.get(player)
	local share = rng:NextNumber() ^ 1.5
	local size = math.floor((def.Size[1] + (def.Size[2] - def.Size[1]) * share) * 10) / 10
	local old = data.Fish[def.Id]
	local count = if share >= rules.Trophy then 2 else 1
	local best = math.max(if old then old.Best else 0, size)
	DataService.set(player, { "Fish", def.Id }, { Count = (if old then old.Count else 0) + 1, Best = best })
	InventoryService.give(player, def.Id, count)
	DataService.add(player, { "Counters", "Fished" }, 1)
	local zone = Zones.ById[def.Zone]
	ProgressService.reward(player, { Xp = F.enemyXp({ Level = math.min(data.Level, if zone then zone.MaxLevel else data.Level) }) * info.Pulls * 1.5 })
	finish(player, rules.Rest, "catch", def.Id, size)
	GatherService.addXp(player, "fish", info.Xp)
	if def.Rarity == "Legendary" then
		Net.fireAll("Announce", `{player.DisplayName} caught a {def.Name} ({size} cm)!`, def.Rarity)
	end
	return { State = "caught", Id = def.Id, Size = size, Count = count, New = old == nil, Record = old ~= nil and size > old.Best, Xp = info.Xp }
end

-- t: vạch đã chạy bao nhiêu giây trên máy người chơi
local function pull(player: Player, t: any): (boolean, any)
	local line = casts[player]
	if not line or not CharacterService.parts(player) then
		return false
	end
	local now = os.clock()
	if line.Stage == "wait" then
		finish(player, rules.Scared, "stop")
		return true, { State = "scared" }
	elseif line.Stage == "bite" then
		line.Stage = "pull"
		line.Left = rules.Rarity[line.Fish.Rarity].Pulls
		GatherService.near(line.At, "Fish", "hook", player)
		return true, stage(player, line)
	elseif not finite(t) then
		return false
	end
	local real = now - line.Began
	-- máy người chơi chỉ được chậm hơn máy chủ đúng bằng độ trễ mạng
	local fair = t >= 0 and t <= real + 0.1 and t >= real - rules.Lag
	local at = Gather.needle(t, rules.Rarity[line.Fish.Rarity].Period)
	if fair and math.abs(at - line.Center) <= line.Width / 2 + 0.015 then
		line.Left -= 1
		if line.Left <= 0 then
			return true, catch(player, line)
		end
	else
		line.Misses += 1
		if line.Misses >= rules.Misses then
			finish(player, rules.Rest, "stop")
			return true, { State = "escaped" }
		end
	end
	return true, stage(player, line)
end

local function sell(player: Player, id: any): (boolean, string?)
	local data = DataService.get(player)
	if not data or id ~= nil and (type(id) ~= "string" or not Gather.FishById[id]) then
		return false
	elseif DataService.session(player).Trade then
		return false, "Finish your trade first"
	end
	local why = GatherService.away(player)
	if why then
		return false, why
	end
	local coins, sold = 0, 0
	for _, def in if id then { Gather.FishById[id] } else Gather.Fish do
		local have = data.Items[def.Id] or 0
		if have > 0 and InventoryService.take(player, def.Id, have) then
			coins += Gather.fishValue(def) * have
			sold += have
		end
	end
	if sold == 0 then
		return false, "No fish to sell"
	end
	DataService.add(player, "Coins", coins)
	return true, `Sold {sold} fish for {Format.number(coins)} 🪙`
end

function FishService.start()
	Net.action("FishCast", cast)
	Net.action("FishPull", pull)
	Net.action("FishStop", function(player)
		if casts[player] then
			finish(player, rules.Rest, "stop")
		end
		return true
	end)
	Net.action("SellFish", sell)
	Players.PlayerRemoving:Connect(function(player)
		if casts[player] then
			finish(player, 0, "stop")
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local now = os.clock()
			for player, line in table.clone(casts) do
				local _, _, root = CharacterService.parts(player)
				if not root or (root.Position - line.From).Magnitude > 10 or GatherService.blocked(player) then
					finish(player, rules.Rest, "stop")
				elseif line.Stage == "wait" and now >= line.BiteAt then
					line.Stage, line.Until = "bite", now + rules.Bite + rules.Lag
					GatherService.near(line.At, "Fish", "bite", player)
				elseif line.Stage ~= "wait" and now > line.Until then
					finish(player, rules.Rest, "stop")
				end
			end
		end
	end)
end

return FishService

-- Khám phá: địa danh, rương ngẫu nhiên (Config/Explore), sao băng kho báu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Craft = require(Shared.Config.Craft)
local Events = require(Shared.Config.Events)
local Explore = require(Shared.Config.Explore)
local F = require(Shared.Formulas)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local World = script.Parent.Parent.World
local Build = require(World.Build)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local GearService = require(script.Parent.GearService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local ExploreService = {}
local Loot = Explore.Chests
local rng = Random.new()
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB

local function chestModel(parent, cf: CFrame, color: Color3, s: number)
	local m = Build.model(parent, "Chest")
	local wood = rgb(134, 86, 52)
	Build.part(m, V(5, 2.6, 3.4) * s, cf * CF(0, 1.3 * s, 0), wood, { Material = M.WoodPlanks })
	local lid = Build.part(m, V(5, 3.4, 3.4) * s, cf * CF(0, 2.7 * s, 0) * A(0, 0, math.rad(90)), wood:Lerp(rgb(0, 0, 0), 0.12), { Material = M.WoodPlanks, Shape = "Cylinder" })
	lid.Size = V(5 * s, 3.3 * s, 3.3 * s)
	lid.CFrame = cf * CF(0, 2.6 * s, 0)
	for _, x in { -2, 2 } do
		Build.part(m, V(0.5, 4.5, 3.7) * s, cf * CF(x * s, 2.1 * s, 0), color, { Material = M.Metal })
	end
	Build.part(m, V(1, 1.2, 0.5) * s, cf * CF(0, 2.5 * s, -1.8 * s), rgb(255, 220, 90), { Material = M.Neon, Shadow = false })
	local anchor = Build.part(m, V(4, 4, 4) * s, cf * CF(0, 2 * s, 0), color, { Transparency = 1, Collide = false, Shadow = false })
	Build.light(anchor, color, 16 * s, 1.6)
	Build.emitter(anchor, "sparkles_main.dds", rgb(255, 226, 120), { Rate = 8, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.6, 0) })
	return m, anchor
end

function ExploreService.loot(player: Player, zone, mult: number, position: Vector3)
	local level = math.max(zone.Level, math.min(DataService.get(player).Level, zone.MaxLevel))
	local fake = { Level = level }
	ProgressService.reward(player, {
		Coins = F.enemyCoins(fake) * Loot.Coins * mult, Xp = F.enemyXp(fake) * Loot.Xp * mult, Gems = math.floor(rng:NextInteger(Loot.Gems[1], Loot.Gems[2]) * mult),
	}, position)
	-- quặng của vùng là phần chính trong rương
	local ore, gem = Craft.ore(zone.Id), Craft.gem(zone.Id)
	local count = math.floor(rng:NextInteger(Loot.Ore[1], Loot.Ore[2]) * mult)
	InventoryService.give(player, ore, count)
	local text = `Found {count} {Items.ById[ore].Name}`
	if rng:NextNumber() < Loot.Gem * mult then
		InventoryService.give(player, gem, 1)
		text ..= ` and 1 {Items.ById[gem].Name}`
	end
	Net.notify(player, text .. "!", "success")
	InventoryService.give(player, "stone", math.floor(rng:NextInteger(1, 3) * mult))
	if rng:NextNumber() < 0.35 * mult then
		GearService.drop(player, zone.Index, "Elite")
	end
	if rng:NextNumber() < 0.1 * mult then
		InventoryService.give(player, "gearticket", 1)
		Net.notify(player, "Found 1 🎫 Forge Ticket!", "success")
	end
	if rng:NextNumber() < 0.04 * mult then
		InventoryService.give(player, "heroticket", 1)
		Net.notify(player, "Found 1 🎟️ Hero Ticket!", "success")
	end
end

-- ===== Rương ngẫu nhiên: hiện ra ở đâu đó trên đảo, người mở trước lấy hết rồi rương biến mất =====
ExploreService.Chests = {} :: { any } -- mỗi chỗ một rương: { Zone, Wild, Part, Kind, Pos, Next = giờ hiện rương kế tiếp }
ExploreService.Ruins = {} :: { any } -- rương ở phế tích, cùng dạng, chỗ cố định Ruin
local chests: Folder
local ruins: Folder

local function pickKind()
	local roll = rng:NextNumber() * 100
	for _, kind in Explore.Chests.Kinds do
		roll -= kind.Weight
		if roll <= 0 then
			return kind
		end
	end
	return Explore.Chests.Kinds[1]
end

local function rest(slot, seconds: number)
	slot.Part, slot.Next = nil, os.clock() + seconds
end

local function open(slot, player: Player)
	local part = slot.Part
	local _, _, root = CharacterService.parts(player)
	if not DataService.get(player) or not part or slot.Opened or not root or (root.Position - part.Position).Magnitude > 20 then
		return
	end
	slot.Opened = true
	part.Prompt.Enabled = false
	part:SetAttribute("Open", true) -- máy người chơi vẽ cảnh bật nắp rồi tan biến
	local delay = Explore.Chests.Delay
	rest(slot, delay[1] + rng:NextNumber() * (delay[2] - delay[1]))
	DataService.add(player, { "Counters", "Chests" }, 1)
	ExploreService.loot(player, slot.Zone, slot.Kind.Loot, part.Position)
	if slot.Kind.Rarity == "Legendary" then
		Net.fireAll("Announce", `{player.DisplayName} opened a {slot.Kind.Name} in {slot.Zone.Name}!`, "Legendary")
	end
	task.delay(1.6, function()
		part:Destroy()
		if slot.Pos then
			WorldService.release(slot.Pos)
			slot.Pos = nil
		end
	end)
end

-- Đặt rương mới cho một chỗ. Khối vô hình có thuộc tính Kind; hình rương do Controllers/Gather vẽ
local function appear(slot)
	local at: CFrame
	local spots = slot.Wild and WorldService.Points.chests[slot.Zone.Id]
	if slot.Ruin then
		at = slot.Ruin
	elseif spots and #spots > 0 then
		at = spots[rng:NextInteger(1, #spots)]
	else
		local pos = WorldService.claim(slot.Zone, rng, 4, 1.05, 3)
		if not pos then
			rest(slot, 20)
			return
		end
		slot.Pos = pos
		at = CF(pos) * A(0, rng:NextNumber() * 6.28, 0)
	end
	local kind = pickKind()
	local part = Instance.new("Part")
	part.Name = "Chest_" .. slot.Zone.Id
	part.Anchored, part.CanTouch, part.CastShadow, part.Transparency = true, false, false, 1
	part.Size = V(5, 4, 3.6)
	part.CFrame = at * CF(0, 2, 0)
	part:SetAttribute("Kind", kind.Id)
	local prompt = Build.prompt(part, if slot.Ruin then "Search ruins" else "Open chest", kind.Name, function(player)
		open(slot, player)
	end, 0.6)
	prompt.Name = "Prompt"
	part:AddTag("WildChest")
	slot.Kind, slot.Part, slot.Opened = kind, part, false
	part.Parent = if slot.Ruin then ruins else chests
end

local function buildChests()
	chests = Instance.new("Folder")
	chests.Name = "Chests"
	chests.Parent = workspace
	for _, zone in Zones.List do
		for i = 1, Explore.Chests.Land + Explore.Chests.Wild do
			local slot = { Zone = zone, Wild = i > Explore.Chests.Land, Next = 0 }
			table.insert(ExploreService.Chests, slot)
			appear(slot)
		end
	end
	ruins = Instance.new("Folder")
	ruins.Name = "RuinChests"
	ruins.Parent = workspace
	for _, spot in WorldService.Points.ruins do
		local slot = { Zone = spot.Zone, Ruin = spot.At, Next = 0 }
		table.insert(ExploreService.Ruins, slot)
		appear(slot)
	end
end

-- Thả một sao băng kho báu xuống vùng (EventService gọi). Mỗi người mở được một lần.
function ExploreService.meteor(zone, lifetime: number, loot: number): Vector3
	local pos = WorldService.randomPoint(zone, rng, 6)
	local model, anchor = chestModel(WorldService.Root, CF(pos), rgb(255, 196, 70), 1.9)
	model.Name = "Meteor"
	-- cột sáng nhìn thấy từ xa
	Build.pillar(model, 3, 260, CF(pos + V(0, 130, 0)), rgb(255, 214, 110), { Material = M.Neon, Transparency = 0.55, Collide = false, Shadow = false })
	for i = 0, 8 do
		Build.part(model, V(5, 4, 5), CF(pos) * A(0, i * 0.7, 0) * CF(0, 0, -9) * A(i, i, 0), rgb(84, 70, 84), { Material = M.CrackedLava })
	end
	Build.label(anchor, "Meteor Treasure", "Everyone can open it once", rgb(255, 214, 110), 12, 400)
	local opened = {}
	Build.prompt(anchor, "Open treasure", "Meteor", function(player)
		if DataService.get(player) and not opened[player] then
			opened[player] = true
			-- mỗi trận mưa sao băng chỉ tính một lần dự sự kiện
			local event, session = Events.current(), DataService.session(player)
			if event and session.EventAt ~= event.StartedAt then
				session.EventAt = event.StartedAt
				DataService.add(player, { "Counters", "Events" }, 1)
			end
			ExploreService.loot(player, zone, loot, anchor.Position)
		end
	end, 1)
	task.delay(lifetime, model.Destroy, model)
	return pos
end

local function discover(player: Player, mark)
	local data = DataService.get(player)
	DataService.set(player, { "Discovered", mark.Id }, true)
	local zone = Zones.ById[mark.Zone]
	local complete = true
	for _, other in Explore.ByZone[mark.Zone] do
		complete = complete and data.Discovered[other.Id] == true
	end
	local gems = Explore.GemsPerLandmark + (if complete then Explore.ZoneCompleteGems else 0)
	ProgressService.reward(player, { Gems = gems, Xp = F.enemyXp({ Level = math.max(1, math.min(data.Level, zone.MaxLevel)) }) * 15 })
	Net.fire(player, "Discover", mark.Id, gems, complete)
	if complete then
		InventoryService.give(player, "heroticket", 1)
	end
end

function ExploreService.start()
	buildChests()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, list in { ExploreService.Chests, ExploreService.Ruins } do
				for _, slot in list do
					if not slot.Part and os.clock() >= slot.Next then
						appear(slot)
					end
				end
			end
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				local _, _, root = CharacterService.parts(player)
				if data and root then
					local p = root.Position
					for _, mark in Explore.List do
						if not data.Discovered[mark.Id] and (p.X - mark.X) ^ 2 + (p.Z - mark.Z) ^ 2 < Explore.Radius ^ 2 and math.abs(p.Y - WorldMap.height(mark.X, mark.Z)) < 90 then
							discover(player, mark)
						end
					end
				end
			end
		end
	end)
end

return ExploreService

--[[
	Thuyền của người chơi: mua và đóng ở chỗ thợ đóng thuyền, chở khách, rời thuyền, đồ trôi trên biển.
	Người lái tự điều khiển trên máy của mình (client Boat.luau) nhờ quyền vật lý; lúc không ai lái thì thuyền được neo lại.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Boats = require(Shared.Config.Boats)
local Look = require(Shared.Look)
local BoatModels = require(Shared.Models.BoatModels)
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Net = require(Shared.Net)
local SeaMap = require(Shared.SeaMap)
local WorldMap = require(Shared.WorldMap)
local Build = require(script.Parent.Parent.World.Build)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local WATER = WorldMap.WaterLevel
local ABANDON = 90 -- giây: thuyền trống mà chủ ở xa quá lâu thì cất đi
local rng = Random.new()

local BoatService = { List = {} :: { [Player]: any } }
local folder: Folder

local function rootOf(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and root and humanoid.Health > 0 then
		return humanoid, root
	end
	return nil, nil
end

-- Thuyền và ghế người chơi đang ngồi
function BoatService.of(player: Player): (any, Seat?)
	local humanoid = rootOf(player)
	local seat = humanoid and humanoid.SeatPart
	if seat then
		for _, boat in BoatService.List do
			if seat.Parent == boat.Model then
				return boat, seat :: Seat
			end
		end
	end
	return nil, nil
end

local function park(boat)
	if boat.Hull.Parent then
		boat.Hull.Anchored = true
		boat.Hull.AssemblyLinearVelocity = Vector3.zero
		boat.Deck.CanCollide = true
		-- người lái có thể rời đi đúng lúc sóng nhô lên: trả thuyền về mặt nước
		local at, look = boat.Hull.Position, boat.Hull.CFrame.LookVector * V(1, 0, 1)
		if look.Magnitude > 0.05 then
			boat.Hull.CFrame = CFrame.lookAt(V(at.X, WATER, at.Z), V(at.X, WATER, at.Z) + look)
		end
	end
end

-- Vừa rời ghế: đưa lên bến hoặc bãi cát gần nhất, giữa biển thì để bơi cạnh thuyền
local function ashore(player: Player, boat)
	task.wait(0.15)
	local humanoid, root = rootOf(player)
	if not humanoid or not root or humanoid.SeatPart then
		return
	end
	local at = boat.Hull.Position
	if (root.Position - at).Magnitude > 45 then
		return -- đã được dịch chuyển đi chỗ khác
	end
	local spot = SeaMap.shore(at.X, at.Z, boat.Def.Length / 2 + 26)
	if spot then
		CharacterService.teleport(player, spot)
	end
end

local function sit(player: Player, seat: Seat): boolean
	local humanoid, root = rootOf(player)
	if not humanoid or not root or seat.Occupant then
		return false
	end
	CharacterService.unseat(player)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = seat.CFrame * CF(0, 2, 0)
	seat:Sit(humanoid)
	return true
end

function BoatService.remove(player: Player)
	local boat = BoatService.List[player]
	if boat then
		BoatService.List[player] = nil
		boat.Gone = true
		for _, seat in boat.Seats do
			local character = seat.Occupant and seat.Occupant.Parent
			local rider = character and Players:GetPlayerFromCharacter(character)
			if rider then
				CharacterService.unseat(rider)
				task.spawn(ashore, rider, boat)
			end
		end
		task.defer(boat.Model.Destroy, boat.Model)
	end
end

local function launch(player: Player, def, at: Vector2, dir: Vector2)
	local rig = BoatModels.rig(def.Id)
	local model, hull = rig.Model, rig.Root
	model.Name = "Boat"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("Boat", def.Id)
	hull.Name = "Hull"
	hull.Size = V(def.Width - 1, 2, def.Length - 3)
	hull.CustomPhysicalProperties = PhysicalProperties.new(4, 0, 0)
	hull.CFrame = CFrame.lookAt(V(at.X, WATER, at.Y), V(at.X + dir.X, WATER, at.Y + dir.Y))
	local function weld(part: BasePart, offset: CFrame)
		part.CFrame = hull.CFrame * offset
		part.Transparency, part.Massless, part.CanTouch, part.CanQuery, part.CastShadow = 1, true, false, false, false
		local joint = Instance.new("Weld")
		joint.Part0, joint.Part1, joint.C0 = hull, part, offset
		joint.Parent = part
		part.Parent = model
	end
	local deck = Instance.new("Part")
	deck.Name = "Deck"
	deck.Size = V(def.Width - 1, 1, def.Length - 4)
	weld(deck, CF(0, 0.5, 0))
	local boat: any = { Owner = player, Def = def, Model = model, Hull = hull, Deck = deck, Seats = {}, Empty = 0 }
	for i, offset in BoatModels.Seats[def.Id] do
		local seat = Instance.new("Seat")
		seat.Name = if i == 1 then "Helm" else "Seat"
		seat.Size = V(2, 0.4, 1.6)
		seat.CanCollide = false
		weld(seat, CF(offset - V(0, 0.2, 0)))
		boat.Seats[i] = seat
		local rider: Player?
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local character = seat.Occupant and seat.Occupant.Parent
			local now = character and Players:GetPlayerFromCharacter(character)
			local before = rider
			rider = now
			if now then
				boat.Empty = 0
				if i == 1 then
					-- trao quyền lái cho máy của người ngồi ghế lái
					boat.Deck.CanCollide = false
					hull.Anchored = false
					local ok, err = pcall(hull.SetNetworkOwner, hull, now)
					if not ok then
						warn(`[Boat] {err}`)
					end
				end
			else
				if i == 1 then
					park(boat)
				end
				if before and not boat.Gone then
					task.spawn(ashore, before, boat)
				end
			end
		end)
	end
	local anchor = Instance.new("Part")
	anchor.Name = "Board"
	anchor.Size = V(1, 1, 1)
	anchor.CanCollide = false
	weld(anchor, CF(0, 4, 0))
	local prompt = Build.prompt(anchor, "Hop in", `{player.DisplayName}'s boat`, function(other: Player)
		if boat.Gone or BoatService.of(other) then
			return
		end
		-- chủ thuyền được ngồi ghế lái, khách ngồi các ghế còn lại
		for index, seat in boat.Seats do
			if not seat.Occupant and (index > 1) ~= (other == player) then
				sit(other, seat)
				return
			end
		end
		Net.notify(other, "This boat is full", "error")
	end)
	prompt.MaxActivationDistance = def.Length / 2 + 12
	model:AddTag("Boat")
	model.Parent = folder
	BoatService.List[player] = boat
	return boat
end

-- Chỗ đã có thuyền khác đậu
local function taken(x: number, z: number): boolean
	for _, boat in BoatService.List do
		local p = boat.Hull.Position
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < 18 ^ 2 then
			return true
		end
	end
	return false
end

local lastCall: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Đang đứng cạnh thợ đóng thuyền không (mua và đóng thuyền chỉ ở đó)
local function atYard(root: BasePart): boolean
	local _, _, far = Folk.wright(root.Position)
	return far < Folk.Reach and root.Position.Y < 280
end

-- Đóng thuyền id (nil = chiếc đang dùng) ở chỗ thợ rồi ngồi vào ghế lái. Đang ngồi thuyền thì rời thuyền.
function BoatService.call(player: Player, id: any): (boolean, string?)
	local data = DataService.get(player)
	local _, root = rootOf(player)
	if not data or not root then
		return false
	end
	if BoatService.of(player) then
		CharacterService.unseat(player)
		return true
	end
	local now = os.clock()
	if now - (lastCall[player] or 0) < 0.8 then
		return false
	end
	lastCall[player] = now
	local p = root.Position
	if id ~= nil and (type(id) ~= "string" or not data.Boats[id]) then
		return false, "You don't own this boat"
	end
	local def = Boats.ById[id or data.Boat] or Boats.List[1]
	local mine = BoatService.List[player]
	if mine and mine.Def == def and not mine.Seats[1].Occupant and (mine.Hull.Position - p).Magnitude < 50 then
		return sit(player, mine.Seats[1]) -- thuyền của mình còn neo gần đây
	elseif not atYard(root) then
		return false, "Talk to a shipwright at a dock to launch a boat"
	end
	if data.Boat ~= def.Id then
		DataService.set(player, "Boat", def.Id)
	end
	BoatService.remove(player)
	local at, dir = SeaMap.launch(p.X, p.Z, def.Length, def.Width, taken)
	if not at or not dir then
		return false, "No room to launch here"
	end
	return sit(player, launch(player, def, at, dir).Seats[1])
end

-- ===== Đồ trôi trên biển =====
local drifts: { any } = {}
local KIND_LIST, TOTAL = {}, 0
for id, kind in Boats.Drift.Kinds do
	TOTAL += kind.Weight
	table.insert(KIND_LIST, id)
end
table.sort(KIND_LIST)

local LOOK: { [string]: (any, CFrame) -> () } = {}
local function piece(m, cf: CFrame, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material?)
	Build.part(m, V(w, h, d), cf * CF(x + w / 2, y + h / 2, z + d / 2), color, { Material = material or Enum.Material.WoodPlanks, Collide = false, Shadow = material == nil })
end
function LOOK.crate(m, cf)
	piece(m, cf, -2, -1.6, -2, 4, 4, 4, rgb(206, 156, 98))
	for _, y in { -1.7, 1.6 } do
		piece(m, cf, -2.2, y, -2.2, 4.4, 0.8, 4.4, rgb(138, 92, 60))
	end
	piece(m, cf, -0.4, -0.9, -2.2, 0.8, 2.5, 4.4, rgb(138, 92, 60))
end
function LOOK.barrel(m, cf)
	if not Look.Pixel then
		local wood, hoop = { Shape = "Cylinder", Material = Enum.Material.WoodPlanks, Collide = false }, { Shape = "Cylinder", Material = Enum.Material.Metal, Collide = false }
		Build.part(m, V(5.2, 3, 3), cf, rgb(150, 98, 60), wood)
		Build.part(m, V(3, 3.4, 3.4), cf, rgb(168, 112, 68), wood)
		for _, x in { -1.6, 1.6 } do
			Build.part(m, V(0.5, 3.6, 3.6), cf * CF(x, 0, 0), rgb(120, 130, 152), hoop)
		end
		return
	end
	piece(m, cf, -2.6, -1.4, -1.2, 5.2, 2.8, 2.4, rgb(168, 112, 68))
	piece(m, cf, -2.6, -0.9, -1.7, 5.2, 1.8, 3.4, rgb(150, 98, 60))
	for _, x in { -1.8, 1.2 } do
		piece(m, cf, x, -1.6, -1.4, 0.6, 3.2, 2.8, rgb(120, 130, 152), Enum.Material.Metal)
		piece(m, cf, x, -1.1, -1.9, 0.6, 2.2, 3.8, rgb(120, 130, 152), Enum.Material.Metal)
	end
end
function LOOK.chest(m, cf)
	piece(m, cf, -2.6, -1.4, -1.8, 5.2, 2.6, 3.6, rgb(128, 78, 52))
	piece(m, cf, -2.6, 1.2, -1.8, 5.2, 1, 3.6, rgb(168, 104, 62))
	piece(m, cf, -2.6, 2.2, -1.2, 5.2, 0.6, 2.4, rgb(168, 104, 62))
	for _, x in { -2.2, 1.4 } do
		piece(m, cf, x, -1.5, -1.95, 0.8, 4.1, 3.9, rgb(255, 206, 96), Enum.Material.Metal)
	end
	piece(m, cf, -0.6, 0.3, -2.1, 1.2, 1.4, 0.5, rgb(255, 236, 130), Enum.Material.Neon)
end
function LOOK.bottle(m, cf)
	if not Look.Pixel then
		local glass = { Shape = "Cylinder", Material = Enum.Material.Neon, Collide = false, Shadow = false }
		Build.part(m, V(2.6, 1.8, 1.8), cf * CF(-0.3, 0, 0), rgb(130, 226, 196), glass)
		Build.part(m, V(1.4, 0.9, 0.9), cf * CF(1.6, 0, 0), rgb(96, 190, 164), glass)
		Build.part(m, V(0.7, 0.8, 0.8), cf * CF(2.5, 0, 0), rgb(196, 146, 96), { Shape = "Cylinder", Material = Enum.Material.Wood, Collide = false })
		return
	end
	piece(m, cf, -1.6, -0.8, -0.8, 2.6, 1.8, 1.6, rgb(130, 226, 196), Enum.Material.Neon)
	piece(m, cf, 1, -0.3, -0.4, 1.2, 0.8, 0.8, rgb(96, 190, 164), Enum.Material.Neon)
	piece(m, cf, 2.2, -0.3, -0.4, 0.6, 0.8, 0.8, rgb(196, 146, 96))
	piece(m, cf, -1.2, 1, -0.4, 1.6, 0.4, 0.8, rgb(255, 246, 220))
end

local function drop(slot)
	local at = SeaMap.randomPoint(rng)
	if not at then
		slot.At = os.clock() + 10
		return
	end
	local roll, id = rng:NextNumber() * TOTAL, KIND_LIST[1]
	for _, name in KIND_LIST do
		roll -= Boats.Drift.Kinds[name].Weight
		if roll <= 0 then
			id = name
			break
		end
	end
	local kind = Boats.Drift.Kinds[id]
	local cf = CF(at.X, WATER, at.Y) * CFrame.Angles(0, rng:NextInteger(0, 7) * math.pi / 4, 0)
	local model = Build.model(folder, "Drift")
	LOOK[id](model, cf)
	local core = Build.part(model, V(1, 1, 1), cf * CF(0, 1, 0), rgb(255, 255, 255), { Transparency = 1, Collide = false, Shadow = false })
	model.PrimaryPart = core
	Build.emitter(core, "sparkles_main.dds", rgb(255, 232, 150), { Rate = 5, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(60, 60), Size = NumberSequence.new(0.9) })
	if id == "chest" then
		Build.pillar(model, 1, 60, cf * CF(0, 32, 0), rgb(255, 214, 110), { Material = Enum.Material.Neon, Transparency = 0.6, Collide = false, Shadow = false })
	end
	model:AddTag("Bob")
	slot.Kind, slot.X, slot.Z, slot.Model = kind, at.X, at.Y, model
end

local function collect(player: Player, slot)
	local data, kind = DataService.get(player), slot.Kind
	local fake = { Level = data.Level }
	local gems = if kind.Gems then rng:NextInteger(kind.Gems[1], kind.Gems[2]) else 0
	local position = V(slot.X, WATER + 3, slot.Z)
	slot.Model:Destroy()
	slot.Model, slot.Kind = nil, nil
	slot.At = os.clock() + rng:NextNumber(Boats.Drift.Respawn[1], Boats.Drift.Respawn[2])
	ProgressService.reward(player, { Coins = F.enemyCoins(fake) * kind.Coins, Xp = F.enemyXp(fake) * kind.Xp, Gems = gems }, position)
	if kind.Stone then
		InventoryService.give(player, "stone", kind.Stone)
	end
	if kind.Ticket and rng:NextNumber() < kind.Ticket then
		InventoryService.give(player, "gearticket", 1)
		Net.notify(player, "The message hid 1 🎫 Forge Ticket!", "success")
	elseif kind.Gems then
		Net.notify(player, `{kind.Name}!`, "success")
	end
end

-- Quãng đường vừa đi có chạm món đồ trôi nào không (thuyền nhanh nên kiểm tra cả đoạn)
local function sweep(player: Player, from: Vector3, to: Vector3, reach: number)
	local d = V(to.X - from.X, 0, to.Z - from.Z)
	local length = d.Magnitude
	for _, slot in drifts do
		if slot.Model then
			local ox, oz = slot.X - from.X, slot.Z - from.Z
			local t = if length > 0.1 then math.clamp((ox * d.X + oz * d.Z) / (length * length), 0, 1) else 0
			if (ox - d.X * t) ^ 2 + (oz - d.Z * t) ^ 2 < reach * reach then
				collect(player, slot)
			end
		end
	end
end
BoatService.Drifts = drifts

function BoatService.start()
	folder = Instance.new("Folder")
	folder.Name = "Boats"
	folder.Parent = workspace

	Net.action("BuyBoat", function(player, id)
		local data = DataService.get(player)
		local def = type(id) == "string" and Boats.ById[id]
		if not data or not def then
			return false
		end
		local _, root = rootOf(player)
		if not root or not atYard(root) then
			return false, "Talk to a shipwright at a dock"
		end
		if not data.Boats[id] then
			if F.topLevel(data) < def.Level then
				return false, "Requires Lv." .. def.Level
			elseif not DataService.spend(player, "Coins", def.Cost) then
				return false, "Not enough coins"
			end
			DataService.set(player, { "Boats", id }, true)
			DataService.set(player, "Boat", id)
			return true, `{def.Name} is yours! Tap Launch to set sail`
		end
		DataService.set(player, "Boat", id)
		return true, `{def.Name} is ready to sail`
	end)
	Net.action("CallBoat", BoatService.call)

	for i = 1, Boats.Drift.Count do
		drifts[i] = { At = 0 }
		drop(drifts[i])
	end

	Players.PlayerRemoving:Connect(BoatService.remove)
	local last: { [Player]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.25)
			for _, player in Players:GetPlayers() do
				local _, root = rootOf(player)
				if root and root.Position.Y < WATER + 24 and DataService.get(player) and WorldMap.inland(root.Position.X, root.Position.Z) < 0 then
					local boat = BoatService.of(player)
					local from = last[player]
					local to = root.Position
					sweep(player, if from and (from - to).Magnitude < 60 then from else to, to, if boat then boat.Def.Width / 2 + 6 else 7)
					last[player] = to
				end
			end
			tick += 1
			if tick % 4 == 0 then
				local now = os.clock()
				for _, slot in drifts do
					if not slot.Model and now >= slot.At then
						drop(slot)
					end
				end
				for owner, boat in BoatService.List do
					local used = false
					for _, seat in boat.Seats do
						used = used or seat.Occupant ~= nil
					end
					local _, root = rootOf(owner)
					if used or root and (root.Position - boat.Hull.Position).Magnitude < 260 then
						boat.Empty = 0
					else
						boat.Empty += 1
						if boat.Empty > ABANDON then
							BoatService.remove(owner)
						end
					end
				end
			end
		end
	end)
end

return BoatService

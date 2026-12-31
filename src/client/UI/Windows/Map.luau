-- Bản đồ thế giới mở: mỗi vùng đất ghép từ các dải pixel theo đúng bờ biển thật, đường mòn, cầu nối, địa danh, sự kiện, vị trí người chơi, dịch chuyển nhanh.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local Craft = require(Shared.Config.Craft)
local Drops = require(Shared.Config.Drops)
local Enemies = require(Shared.Config.Enemies)
local Explore = require(Shared.Config.Explore)
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Gear = require(Shared.Config.Gear)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Look = require(Shared.Look)
local Merchant = require(Shared.Config.Merchant)
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)
local Weapons = require(Shared.Config.Weapons)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Boat = require(UI.Parent.Controllers.Boat)
local State = require(UI.Parent.Controllers.State)
local Alerts = require(UI.Alerts)
local Bosses = require(UI.Bosses)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Source = require(UI.Source)
local Travel = require(UI.Travel)
local WorldEvent = require(UI.WorldEvent)

local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local Window = {}
local bosses = {} -- [id vùng] = trùm
for _, def in Enemies.List do
	if def.Boss and def.Zone then
		bosses[def.Zone] = def
	end
end
local BOUNDS = WorldMap.Bounds
local MID = Vector2.new((BOUNDS.X0 + BOUNDS.X1) / 2, (BOUNDS.Z0 + BOUNDS.Z1) / 2)
local SPAN = math.max(BOUNDS.X1 - BOUNDS.X0, BOUNDS.Z1 - BOUNDS.Z0) - 40 -- stud hiển thị trên bản đồ
local SMOOTH = not Look.Pixel
local CELL, ROW = 48, if SMOOTH then 21 else 48 -- stud cho một ô; bản thường quét hàng mảnh hơn và nội suy mép bờ cho mượt
local SIDE = 530 -- cạnh khung bản đồ

local function at(x: number, z: number): UDim2
	return UDim2.fromScale(0.5 + (x - MID.X) / SPAN, 0.5 + (z - MID.Y) / SPAN)
end

function Window.start()
	local window = Kit.window({ Name = "Map", Title = "World Map", Icon = "map", Color = rgb(60, 190, 160), Width = 880, Height = 606, Parent = Manager.Main })
	local content = window.Content
	local selected: any = Checkpoints.List[2] -- một mục của Config/Checkpoints
	local refresh

	local sea = new("Frame", { Size = UDim2.fromOffset(SIDE, SIDE), Corner = 12, Grad = { rgb(46, 152, 214), rgb(24, 84, 160), 90 }, ClipsDescendants = true, Parent = content })
	-- gợn sóng
	local rng = Random.new(3)
	for _ = 1, 34 do
		new("Frame", { Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber()), Size = UDim2.fromOffset(rng:NextInteger(2, 4) * 5, 4), Corner = if SMOOTH then 1 else nil, Color = WHITE, Alpha = 0.84, Parent = sea })
	end

	-- đoạn thẳng nối hai điểm của thế giới
	local function line(a: Vector2, b: Vector2, extra: number, props)
		local mid, d = (a + b) / 2, b - a
		props.AnchorPoint, props.Position, props.Parent = Vector2.new(0.5, 0.5), at(mid.X, mid.Y), sea
		props.Size, props.Rotation = UDim2.new((d.Magnitude + extra) / SPAN, 0, 0, props.Thick), math.deg(math.atan2(d.Y, d.X))
		props.Thick = nil
		new("Frame", props)
	end

	-- Vùng đất: quét theo hàng, mỗi quãng liền nhau một dải. Ba lớp: bóng nước, bãi cát, mặt đất.
	local rows: { [string]: { any } } = {}
	for _, l in WorldMap.Lands do
		rows[l.Id] = {}
	end
	for row = BOUNDS.Z0 // ROW, BOUNDS.Z1 // ROW do
		local depth, owner = {}, {}
		for col = BOUNDS.X0 // CELL, BOUNDS.X1 // CELL do
			local shore, _, id = WorldMap.inland((col + 0.5) * CELL, (row + 0.5) * ROW)
			depth[col], owner[col] = shore, id
		end
		for pass, edge in { -18, 2, 26 } do
			-- mép bờ giữa hai ô cạnh nhau: nằm đúng chỗ độ sâu bằng edge
			local function coast(sea: number, land: number): number
				local a, b = depth[sea], depth[land]
				return if SMOOTH and a and b and a < edge and b > edge then math.min(sea, land) + 0.5 + math.abs(land - sea) * (if land > sea then (edge - a) / (b - a) else (b - edge) / (b - a)) else math.max(sea, land)
			end
			local from: number?
			local start = 0
			for col = BOUNDS.X0 // CELL, BOUNDS.X1 // CELL + 1 do
				local on = (depth[col] or -math.huge) > edge
				if from and (not on or owner[col] ~= owner[from]) then
					table.insert(rows[owner[from] :: string], { Pass = pass, Row = row, From = start, To = if on then col else coast(col, col - 1) })
					from = nil
				end
				if on and not from then
					from = col
					start = if (depth[col - 1] or 0) > edge then col else coast(col - 1, col)
				end
			end
		end
	end
	-- vẽ xong một lớp của mọi vùng mới tới lớp sau: các vùng liền đất không bị bóng của nhau đè lên
	local painted: { [string]: { any } } = {}
	for pass, layer in { { rgb(18, 66, 132), 10 }, { rgb(250, 224, 160), 0 }, { nil :: any, 0 } } do
		for id, list in rows do
			painted[id] = painted[id] or {}
			local zone = Zones.ById[id]
			for _, isle in WorldMap.Isles do
				zone = zone or isle.Id == id and Zones.ById[isle.Zone]
			end
			local color = if pass < 3 then layer[1] elseif zone then zone.Color:Lerp(BLACK, 0.12) else rgb(214, 170, 104)
			for _, r in list do
				if r.Pass == pass then
					local tone = if pass == 3 and not SMOOTH then math.sin(r.Row * 1.7) * 0.05 else 0
					local strip = new("Frame", {
						Position = at(r.From * CELL, r.Row * ROW) + UDim2.fromOffset(0, layer[2]), Size = UDim2.new((r.To - r.From) * CELL / SPAN, if pass == 3 then 1 else 0, ROW / SPAN, 1),
						Color = color:Lerp(if tone > 0 then WHITE else BLACK, math.abs(tone)), Parent = sea,
					})
					if pass == 3 then
						table.insert(painted[id], { Frame = strip, Color = strip.BackgroundColor3 })
					end
				end
			end
		end
	end
	-- đảo hoang giữa biển
	for _, islet in WorldMap.Islets do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(islet.X, islet.Z), Size = UDim2.fromOffset(8, 7), Corner = if SMOOTH then 1 else nil, Color = rgb(250, 224, 160), Stroke = { 1.5, rgb(18, 66, 132), 0.3 }, Parent = sea })
	end
	local lands = {}
	local function place(id: string, center: Vector2, radius: number, title: string, sub: string?)
		local button = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(center.X, center.Y), Size = UDim2.fromScale(radius / SPAN, radius / SPAN), ZIndex = 4, Parent = sea })
		-- tên nằm trên hoặc dưới biểu tượng cổng, không đè lên nhau; sát mép bản đồ thì lùi vào
		local gate = (Checkpoints.ById[id].Z - center.Y) / SPAN * SIDE
		local y = if gate > 8 then math.min(gate - (if sub then 36 else 20), -4) else math.max(gate + 20, -4)
		local x = math.min(0, SIDE - 66 - at(center.X, center.Y).X.Scale * SIDE)
		local text = Kit.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(130, 18), Text = title, TextSize = 14, Outline = 2, Parent = button })
		if sub then
			Kit.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y + 16), Size = UDim2.fromOffset(100, 16), Text = sub, TextSize = 12, TextColor3 = C.Gold, Parent = button })
		end
		lands[id] = { Strips = painted[id], Text = text }
		button.Activated:Connect(function()
			selected = Checkpoints.ById[id]
			refresh()
		end)
	end
	for _, zone in Zones.List do
		place(zone.Id, zone.Center, 640, zone.Name, "Lv." .. zone.Level)
	end
	place("hub", Vector2.zero, 380, "Origin Town")
	for _, isle in WorldMap.Isles do
		place(isle.Id, Vector2.new(isle.X, isle.Z), 260, isle.Name)
	end
	-- đường mòn, cầu, bến cảng
	for _, road in WorldMap.Roads do
		if road.Zone then
			line(road.Line.A, road.Line.B, 8, { Thick = 3, Color = rgb(255, 238, 190), Alpha = 0.35, ZIndex = 2 })
		end
	end
	for _, bridge in WorldMap.Bridges do
		line(bridge.A, bridge.B, 0, { Thick = 6, Color = rgb(196, 140, 88), Stroke = { 1.5, rgb(92, 58, 40), 0 }, ZIndex = 2 })
	end

	for _, dock in WorldMap.Docks do
		line(dock.A, dock.A + dock.Dir * (dock.Length + 10), 0, { Thick = 5, Color = rgb(196, 140, 88), Stroke = { 1.5, rgb(92, 58, 40), 0 }, ZIndex = 2 })
		local head = at(dock.A.X + dock.Dir.X * (dock.Length + 40), dock.A.Y + dock.Dir.Y * (dock.Length + 40))
		Kit.icon({ Id = "boat", AnchorPoint = Vector2.new(0.5, 0.5), Position = head, Size = UDim2.fromOffset(20, 20), ZIndex = 3, Parent = sea })
	end

	local marks = {}
	for _, mark in Explore.List do
		marks[mark.Id] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(mark.X, mark.Z), Size = UDim2.fromOffset(8, 8), Corner = if SMOOTH then 1 else nil, Stroke = { 1.5, C.Ink, 0.2 }, ZIndex = 3, Parent = sea })
	end
	-- cổng dịch chuyển: sáng màu đảo khi đã mở checkpoint
	local portals = {}
	for _, point in Checkpoints.List do
		local pin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(point.X, point.Z), Size = UDim2.fromOffset(20, 20), Corner = 5, Color = C.Ink, Alpha = 0.2, Stroke = { 2, point.Color, 0 }, ZIndex = 4, Parent = sea })
		portals[point.Id] = { Pin = pin, Icon = Kit.icon({ Id = "portal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), Parent = pin }), Stroke = pin:FindFirstChildOfClass("UIStroke") }
	end
	-- khu chợ từng vùng, và xe Travelling Market khi đang ghé
	for _, zone in Zones.List do
		Kit.icon({ Id = "shop", AnchorPoint = Vector2.new(0.5, 0.5), Position = at(zone.Market.X, zone.Market.Y), Size = UDim2.fromOffset(18, 18), ZIndex = 2, Parent = sea })
	end
	local wagon = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), Alpha = 1, Visible = false, ZIndex = 5, Parent = sea })
	Kit.icon({ Id = "merchant", Parent = wagon })
	Kit.pulse(wagon, true)
	local alert = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), Alpha = 1, Visible = false, ZIndex = 5, Parent = sea })
	local alertIcon = Kit.icon({ Id = "events", Parent = alert })
	Kit.pulse(alert, true)
	local me = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Rotation = 45, Color = C.Pink, Stroke = { 3, WHITE, 0 }, ZIndex = 6, Parent = sea })
	Kit.pulse(me, true)

	-- bảng bên phải
	local side = Kit.inset({ Position = UDim2.fromOffset(SIDE + 14, 0), Size = UDim2.new(1, -SIDE - 14, 0, SIDE), Parent = content })
	local icon = Kit.text({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 70), TextSize = 58, Outline = false, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 92), Size = UDim2.new(1, -16, 0, 30), TextSize = 24, Parent = side })
	local level = Kit.text({ Position = UDim2.fromOffset(8, 122), Size = UDim2.new(1, -16, 0, 20), TextSize = 15, TextColor3 = C.Muted, Parent = side })
local info = Kit.text({ Position = UDim2.fromOffset(20, 146), Size = UDim2.new(1, -40, 0, 20), TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, Parent = side })
	-- NPC của nơi đang chọn: bấm ai thì chấm đỏ bám đúng người đó
	local people = {}
	for i = 1, 8 do
		local button
		button = Kit.button({ Name = "Folk" .. i, Text = " ", Pixel = "talk", PixelSize = 24, Left = true, Color = C.Base, Position = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 12 else 3, 0, 172 + (i - 1) // 2 * 28), Size = UDim2.new(0.5, -15, 0, 25), TextSize = 12, Depth = 2, Corner = 8, Parent = side, Callback = function()
			local who = button.Who
			if who and who.Boss then
				Alerts.hunt(who.Boss)
			elseif who then
				Source.person(who.Place, who.Key)
			end
		end })
		people[i] = button
	end
	local function crowd(place: string)
		local list: { any } = Folk.of(place)
		for _, entry in Bosses.List do
			if entry.Zone.Id == place then
				table.insert(list, { Name = entry.Def.Name, Icon = "demon", Boss = entry })
			end
		end
		for i, button in people do
			local who = list[i]
			button.Root.Visible = who ~= nil
			button.Who = who
			if who then
				button.set(who.Name, if who.Boss then Color3.fromRGB(150, 60, 84) elseif who.Key == "npc" then Color3.fromRGB(176, 120, 24) else C.Base)
				button.Pixel.set(who.Icon)
			end
		end
	end
	-- đồ rơi từ trùm của vùng
	local dropTitle = Kit.text({ Position = UDim2.fromOffset(8, 286), Size = UDim2.new(1, -16, 0, 20), TextSize = 15, TextColor3 = C.Gold, Parent = side })
	local dropRow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 308), Size = UDim2.fromOffset(282, 92), Alpha = 1, Parent = side })
	local dropKey
	local function drops(zone)
		local style = Heroes.ById[State.Data.Hero].Style
		local key = if zone then zone.Id .. style else ""
		if key == dropKey then
			return
		end
		dropKey = key
		Kit.clear(dropRow)
		local boss = zone and bosses[zone.Id]
		dropTitle.Text = if boss then `👑 {boss.Name}` else ""
		if not boss then
			return
		end
		local weapon, pet = Weapons.ByBoss[boss.Id], Pets.ById[boss.Pet]
		local set = Gear.Sets[zone.Index]
		for i, entry in {
			{ weapon.Rarity, F.weaponName(weapon.Id, style), Drops.Weapon, function()
				local rig = GearModels.weapon(weapon.Id, nil, style)
				rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
				return rig
			end },
			{ "Epic", set.Name, Gear.DropChance.Boss, function()
				return GearModels.gear(set.Id, "Head")
			end },
			{ pet.Rarity, pet.Name, Drops.Pet, function()
				return PetModels.rig(pet.Id)
			end },
		} do
			Kit.card({ Rarity = entry[1], Title = entry[2], Sub = "", TextSize = 11, Badge = `{math.floor(entry[3] * 100 + 0.5)}%`, Rig = entry[4], Size = UDim2.fromOffset(88, 92), Position = UDim2.fromOffset((i - 1) * 97, 0), Parent = dropRow })
		end
	end
	-- đang lái thuyền: tự lái tới đảo đang chọn
	local sail = Kit.button({ Text = "Sail here", Pixel = "boat", Color = C.Cyan, Position = UDim2.new(0, 16, 1, -124), Size = UDim2.new(1, -32, 0, 46), TextSize = 17, Visible = false, Parent = side, Callback = function()
		Boat.sail(selected.Id)
		Manager.close()
	end })
	local found = Kit.button({ Text = "Discoveries", Pixel = "quests", Color = C.Base, Position = UDim2.new(0, 16, 1, -124), Size = UDim2.new(1, -32, 0, 46), TextSize = 17, Parent = side, Callback = function()
		Manager.open("Quests", "explore")
	end })
	local go = Kit.button({ Text = "Teleport", Color = C.Green, Position = UDim2.new(0, 16, 1, -70), Size = UDim2.new(1, -32, 0, 54), TextSize = 21, Parent = side, Callback = function()
		Travel.go(selected.Id)
	end })

	function refresh()
		local data = State.Data
		local current, zone = selected.Id, selected.Zone
		local unlocked = Checkpoints.has(data, current)
		sail.Root.Visible = Boat.Role == "driver"
		found.Root.Visible = not sail.Root.Visible
		for id, land in lands do
			local on = id == current
			land.Text.TextColor3 = if on then C.Gold else WHITE
			for _, strip in land.Strips do
				strip.Frame.BackgroundColor3 = if on then strip.Color:Lerp(WHITE, 0.32) else strip.Color
			end
		end
		for id, portal in portals do
			local on = Checkpoints.has(data, id)
			portal.Icon.dim(not on)
			portal.Stroke.Color = if on then Checkpoints.ById[id].Color else C.Gray
		end
		for _, mark in Explore.List do
			marks[mark.Id].BackgroundColor3 = if data.Discovered[mark.Id] then C.Gold else C.Gray
		end
		local event = WorldEvent.Current
		alert.Visible = event ~= nil and event.Zone ~= nil
		if event and event.Zone then
			local center = Zones.ById[event.Zone].Center
			alert.Position = at(event.X or center.X, event.Z or center.Y)
			alertIcon.set(WorldEvent.icon(event.Id))
		end
		local visit = Merchant.current()
		wagon.Visible = visit ~= nil
		if visit then
			wagon.Position = at(visit.X, visit.Z)
		end
		drops(zone)
		crowd(current)
		icon.Text, name.Text, name.TextColor3 = selected.Icon, selected.Name, selected.Color:Lerp(WHITE, 0.3)
		go.set(if unlocked then "Teleport" else "🔒 Find the portal", if unlocked then C.Green else C.Orange)
		if not zone then
			level.Text = if selected.Isle then "Hidden island" else "Safe zone"
			level.TextColor3 = C.Muted
			info.Text = if selected.Isle then "Only reachable by boat" else "Tap a name to track"
			return
		end
		level.Text = `Level {zone.Level} - {zone.MaxLevel}`
		level.TextColor3 = if data.Level < zone.Level then C.Red:Lerp(WHITE, 0.3) else C.Muted
		local ore = Items.ById[Craft.ore(zone.Id)]
		info.Text = `{ore.Icon} {ore.Name}  •  Tap a name to track`
	end
	Manager.register("Map", window, function(place: string?)
		-- mở ra là thấy ngay người ở chỗ mình đang đứng
		local body = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local here = place or body and body.Position.Y < 280 and WorldMap.landAt(body.Position.X, body.Position.Z)
		selected = here and Checkpoints.ById[here] or selected
		refresh()
		task.spawn(function()
			while window.IsOpen do
				local character = Players.LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				me.Visible = root ~= nil and math.max(math.abs(root.Position.X - MID.X), math.abs(root.Position.Z - MID.Y)) < SPAN / 2
				if root then
					me.Position = at(root.Position.X, root.Position.Z)
				end
				task.wait(0.2)
			end
		end)
	end)
	workspace:GetAttributeChangedSignal("Merchant"):Connect(function()
		if window.IsOpen then
			refresh()
		end
	end)
	WorldEvent.Changed:Connect(function()
		if window.IsOpen then
			refresh()
		end
	end)
end

return Window

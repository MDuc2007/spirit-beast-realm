--[[
	Bản đồ nhỏ ở góc màn hình và nút về checkpoint. Người chơi luôn ở giữa, hướng bắc ở trên; bấm vào thì mở World Map.
	Máy tính: góc phải trên, bảng nhiệm vụ (Hud) nằm dưới. Điện thoại: góc trái trên, dưới hàng nút, cạnh ví tiền.
	Đất, đường, sông dựng một lần thành các dải ngang không xoay, chia theo ô BLOCK stud. Ô ở xa được gỡ khỏi cây giao diện,
	mỗi nhịp chỉ dời tấm nền; điểm đánh dấu nằm lớp trên và chỉ hiện khi lọt hẳn vào khung.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local Elements = require(Shared.Config.Elements)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Look = require(Shared.Look)
local Markets = require(Shared.Config.Markets)
local Quests = require(Shared.Config.Quests)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Controllers = script.Parent.Parent.Controllers
local Effects = require(Controllers.Effects)
local EnemyRenderer = require(Controllers.EnemyRenderer)
local Guide = require(Controllers.Guide)
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Bosses = require(script.Parent.Bosses)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)
local Travel = require(script.Parent.Travel)

local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CENTER = Vector2.new(0.5, 0.5)
local SMOOTH = not Look.Pixel
local touch = Manager.Touch
local player = Players.LocalPlayer

local SIZE = if touch then 84 else 150
local TOP = if touch then 77 else 12
local EDGE = if touch then 3 else 4 -- viền sáng; đủ dày để che bốn góc vuông của khung cắt
local WALK, SAIL = if touch then 290 else 340, 840 -- nửa bề ngang nhìn thấy, tính bằng stud
local ICON = if touch then 13 else 18
local STEP = 0.1 -- giây giữa hai lần vẽ
local DOTS = 36 -- số chấm quái nhiều nhất
local FAR = 1200 -- thương nhân ở gần hơn chừng này thì ghim vào mép khung

local Minimap = {
	Size = SIZE,
	Bottom = TOP + SIZE + 14, -- mép dưới kể cả thẻ tên; bảng nhiệm vụ trên máy tính bắt đầu từ đây
	Cooldown = 8, -- giây chờ giữa hai lần về checkpoint
	Key = Enum.KeyCode.K,
	Marks = {} :: { any }, -- { Kind, Id, X, Z, Frame, Shown }
	Radius = WALK,
}

-- ===== Đất liền =====
local BLOCK = 288
local CELL, ROW = if SMOOTH then 48 else 36, if not SMOOTH then 36 elseif touch then 18 else 12
local BOUNDS = WorldMap.Bounds
local EDGES = { -20, 2, 26 } -- cách mép bờ bao nhiêu stud thì bắt đầu nước nông, bãi cát, mặt đất
local SAND, SHALLOW, WOOD = rgb(250, 224, 160), rgb(78, 184, 228), rgb(178, 122, 74)
local LIQUID = { water = rgb(66, 168, 232), ice = rgb(206, 242, 255), lava = rgb(255, 112, 40), slime = rgb(120, 226, 96), void = rgb(94, 44, 168) }
local TOWN = rgb(150, 206, 112)

-- Màu mặt đất của một vùng đất
local ground: { [string]: Color3 } = { hub = TOWN }
for _, zone in Zones.List do
	ground[zone.Id] = zone.Color:Lerp(BLACK, 0.12)
end
for _, isle in WorldMap.Isles do
	ground[isle.Id] = ground[isle.Zone]
end

-- Khoảng ngang của thanh bo tròn (đoạn thẳng dày w mỗi bên) trên hàng z
local function capsule(line, w: number, z: number): (number, number)
	local lo, hi = math.huge, -math.huge
	local a, b = line.A, line.B
	for _, p in { a, b } do
		local dz = math.abs(z - p.Y)
		if dz < w then
			local reach = math.sqrt(w * w - dz * dz)
			lo, hi = math.min(lo, p.X - reach), math.max(hi, p.X + reach)
		end
	end
	local n = Vector2.new(-line.Dir.Y, line.Dir.X) * w
	local box = { a + n, b + n, b - n, a - n }
	for i, p in box do
		local q = box[i % 4 + 1]
		if (p.Y <= z) ~= (q.Y <= z) then
			local x = p.X + (z - p.Y) / (q.Y - p.Y) * (q.X - p.X)
			lo, hi = math.min(lo, x), math.max(hi, x)
		end
	end
	return lo, hi
end

-- Tấm nền: cỡ bằng một ô BLOCK, gốc trùng gốc thế giới; các ô xếp theo Scale nên phóng to thu nhỏ chỉ cần đổi cỡ tấm nền
local function terrain(canvas)
	local blocks: { [string]: any } = {}
	local function block(ix: number, iz: number)
		local key = ix .. "," .. iz
		local item = blocks[key]
		if not item then
			item = { Last = {}, Full = nil, X = (ix + 0.5) * BLOCK, Z = (iz + 0.5) * BLOCK, Frame = new("Frame", { Name = key, Position = UDim2.fromScale(ix, iz), Size = UDim2.fromScale(1, 1), Alpha = 1, ZIndex = iz - BOUNDS.Z0 // BLOCK + 2 }) } -- ô phía dưới đè lên ô phía trên
			blocks[key] = item
		end
		return item
	end
	-- Một dải trên hàng row, cắt theo ô. Trùng khít với dải ngay trên thì kéo dài dải đó; mặt đất đã kín cả ô thì khỏi vẽ cát và nước bên dưới
	local function strip(x0: number, x1: number, row: number, color: Color3, layer: number)
		local iz = row * ROW // BLOCK
		for ix = x0 // BLOCK, (x1 - 0.01) // BLOCK do
			local from, to = math.max(x0 / BLOCK - ix, 0), math.min(x1 / BLOCK - ix, 1)
			local more = if x1 > (ix + 1) * BLOCK then 1 else 0 -- còn sang ô bên phải thì chờm một điểm ảnh cho khỏi hở khe
			local item = block(ix, iz)
			if layer < 3 and item.Full == row then
				continue
			elseif layer == 3 and to - from > 0.999 then
				item.Full = row
			end
			local last = item.Last[layer]
			if last and last.Row == row - last.Rows and last.From == from and last.To == to and last.More == more and last.Color == color then
				last.Rows += 1
				last.Frame.Size = UDim2.new(to - from, more, ROW / BLOCK * last.Rows, 1)
				continue
			end
			local frame = new("Frame", { Name = "S", Position = UDim2.fromScale(from, row * ROW / BLOCK - iz), Size = UDim2.new(to - from, more, ROW / BLOCK, 1), Color = color, ZIndex = layer, Parent = item.Frame })
			item.Last[layer] = { Frame = frame, Row = row, Rows = 1, From = from, To = to, More = more, Color = color }
		end
	end
	local function path(line, w: number, color: Color3, layer: number)
		w = math.max(w, ROW / 2)
		for row = (math.min(line.A.Y, line.B.Y) - w) // ROW, (math.max(line.A.Y, line.B.Y) + w) // ROW do
			local lo, hi = capsule(line, w, (row + 0.5) * ROW)
			if hi - lo > 2 then
				strip(lo, hi, row, color, layer)
			end
		end
	end
	local function disc(at: Vector2, radius: number, color: Color3, layer: number)
		new("Frame", { Name = "Disc", AnchorPoint = CENTER, Position = UDim2.fromScale(at.X / BLOCK, at.Y / BLOCK), Size = UDim2.fromScale(radius * 2 / BLOCK, radius * 2 / BLOCK), Corner = if SMOOTH then 1 else nil, Color = color, ZIndex = 100 + layer, Parent = canvas })
	end

	-- gợn sóng cho thấy mình đang chạy trên biển
	local rng = Random.new(5)
	for ix = BOUNDS.X0 // BLOCK - 1, BOUNDS.X1 // BLOCK + 1 do
		for iz = BOUNDS.Z0 // BLOCK - 1, BOUNDS.Z1 // BLOCK + 1 do
			for _ = 1, 2 do
				new("Frame", { Name = "Wave", Position = UDim2.fromScale(rng:NextNumber(0, 0.85), rng:NextNumber(0, 0.98)), Size = UDim2.new(rng:NextNumber(0.06, 0.12), 0, 0, if touch then 1 else 2), Color = WHITE, Alpha = 0.72, Parent = block(ix, iz).Frame })
			end
		end
	end
	disc(Vector2.zero, 56, rgb(196, 200, 216), 2) -- quảng trường thị trấn
	disc(Vector2.zero, 33, rgb(220, 222, 236), 3)
	disc(Vector2.zero, 13, LIQUID.water, 3)
	for _, islet in WorldMap.Islets do
		local at = Vector2.new(islet.X, islet.Z)
		disc(at, 34, SHALLOW, 2)
		disc(at, 24, SAND, 2)
	end
	-- khu boss: hào nước (nếu có) quanh sân tối màu
	for _, zone in Zones.List do
		local moat = zone.Lair.Moat
		if moat then
			disc(zone.Arena, moat[2], LIQUID[moat[3]], 2)
		end
		disc(zone.Arena, if moat then moat[1] else zone.Lair.Radius * 0.75, ground[zone.Id]:Lerp(BLACK, 0.34), 3)
	end
	-- quét từng hàng, mỗi quãng liền nhau một dải: nước nông, bãi cát, mặt đất. Cứ vài hàng nghỉ một nhịp cho máy khỏi khựng
	task.spawn(function()
		for row = BOUNDS.Z0 // ROW, BOUNDS.Z1 // ROW do
			local depth, owner = {}, {}
			for col = BOUNDS.X0 // CELL, BOUNDS.X1 // CELL do
				local shore, _, id = WorldMap.inland((col + 0.5) * CELL, (row + 0.5) * ROW)
				depth[col], owner[col] = shore, id
			end
			for pass = 3, 1, -1 do
				local edge = EDGES[pass]
				-- mép bờ giữa hai ô cạnh nhau: nằm đúng chỗ độ sâu bằng edge (bản pixel thì theo ô)
				local function coast(out: number, land: number): number
					local a, b = depth[out], depth[land]
					local near = math.max(out, land)
					return if SMOOTH and a and b and a > -1e6 and a < edge and b > edge then math.min(out, land) + 0.5 + math.abs(land - out) * (if land > out then (edge - a) / (b - a) else (b - edge) / (b - a)) else near
				end
				local from: number?
				local start = 0
				for col = BOUNDS.X0 // CELL, BOUNDS.X1 // CELL + 1 do
					local on = (depth[col] or -math.huge) > edge
					if from and (not on or owner[col] ~= owner[from]) then
						local stop = if on then col else coast(col, col - 1)
						strip(start * CELL, stop * CELL, row, if pass == 1 then SHALLOW elseif pass == 2 then SAND else ground[owner[from] :: string], pass)
						from = nil
					end
					if on and not from then
						from = col
						start = if (depth[col - 1] or -math.huge) > edge then col else coast(col - 1, col)
					end
				end
			end
			if row % 16 == 0 then
				task.wait()
			end
		end
	end)
	for _, stream in WorldMap.Streams do
		for _, line in stream.Lines do
			path(line, stream.Width, LIQUID[stream.Kind], 4)
		end
	end
	local done: { [string]: boolean } = {}
	for _, road in WorldMap.Roads do
		local a, b = road.Line.A, road.Line.B
		local key = `{a.X // 1},{a.Y // 1},{b.X // 1},{b.Y // 1}`
		if not done[key] then -- đường qua eo đất ghi hai lần, mỗi vùng một lần
			done[key] = true
			path(road.Line, 7, (if road.Zone then ground[road.Zone.Id] else TOWN):Lerp(rgb(255, 240, 200), 0.55), 5)
		end
	end
	for _, bridge in WorldMap.Bridges do
		path(bridge, 9, WOOD, 6)
	end
	for _, dock in WorldMap.Docks do
		path({ A = dock.A, B = dock.A + dock.Dir * dock.Length, Dir = dock.Dir }, 8, WOOD, 6)
	end
	return blocks
end

-- ===== Điểm đánh dấu =====
-- Giãn các biểu tượng đứng sát nhau trong trại cho khỏi đè lên nhau; dx, dy tính bằng điểm ảnh
local function spread(marks: { any })
	local k = SIZE / 2 / WALK
	for _ = 1, 14 do
		for i, a in marks do
			for j = i + 1, #marks do
				local b = marks[j]
				local dx, dy = (b.X - a.X) * k + b.DX - a.DX, (b.Z - a.Z) * k + b.DY - a.DY
				local gap = math.sqrt(dx * dx + dy * dy)
				local want = (a.Size + b.Size) * 0.5
				if gap < want then
					local push = (want - gap) * 0.3
					local ux, uy = if gap > 0.01 then dx / gap else 1, if gap > 0.01 then dy / gap else 0
					a.DX -= ux * push
					a.DY -= uy * push
					b.DX += ux * push
					b.DY += uy * push
				end
			end
		end
	end
end

local function marks(parent): { any }
	local list = Minimap.Marks
	local function add(kind: string, id: string, x: number, z: number, layer: number, look: () -> (string, Color3?), size: number?)
		local mark = { Kind = kind, Id = id, X = x, Z = z, DX = 0, DY = 0, Size = size or ICON, Layer = layer, Look = look, Key = "", Shown = false, Pin = 0 } :: any
		table.insert(list, mark)
		return mark
	end
	for _, zone in Zones.List do
		local first = #list + 1
		local boss
		for _, entry in Bosses.List do
			boss = if entry.Zone == zone then entry else boss
		end
		add("boss", zone.Id, zone.Arena.X, zone.Arena.Y, 3, function()
			return "demon", if boss and Bosses.alive(boss) then nil else C.Gray -- xám: boss chưa trở lại
		end, ICON + 2)
		local gate = WorldMap.dungeonGate(zone)
		add("dungeon", zone.Id, gate.X, gate.Y, 2, function()
			return "castle"
		end)
		add("market", zone.Id, zone.Market.X, zone.Market.Y, 2, function()
			return "shop"
		end)
		-- người giao nhiệm vụ: bong bóng vàng khi đang giữ nhiệm vụ kế tiếp của mình
		local spot = Workspace:GetAttribute("Guide_npc_" .. zone.Id)
		local at = if typeof(spot) == "Vector3" then Vector2.new(spot.X, spot.Z) else zone.Camp
		add("npc", zone.Id, at.X, at.Y, 5, function()
			local quest = Quests.Main[State.Data.Quest.Index] :: any
			return if quest and quest.By == zone.Id and not Quests.taken(State.Data) then "talk" else "dot"
		end)
		local point = Checkpoints.ById[zone.Id]
		add("portal", zone.Id, point.X, point.Z, 4, function()
			return if Checkpoints.has(State.Data, point.Id) then "portal" else "lock"
		end)
		local mine = Workspace:GetAttribute("Guide_mine_" .. zone.Id)
		if typeof(mine) == "Vector3" then
			add("mine", zone.Id, mine.X, mine.Z, 2, function()
				return "pickaxe"
			end)
		end
		spread(table.move(list, first, #list, 1, {}))
	end
	for _, point in Checkpoints.List do
		if not point.Zone then
			add("portal", point.Id, point.X, point.Z, 4, function()
				return if Checkpoints.has(State.Data, point.Id) then "portal" else "lock"
			end)
		end
	end
	Minimap.Merchant = add("merchant", "merchant", 0, 0, 6, function()
		return "merchant"
	end, ICON + 3)
	Minimap.Merchant.Off, Minimap.Merchant.Pin = true, FAR

	-- vẽ (lần đầu lọt vào khung mới vẽ)
	for _, mark in list do
		function mark.draw()
			local id, tint = mark.Look()
			local key = id .. (if tint then tint:ToHex() else "")
			if key == mark.Key then
				return
			end
			mark.Key = key
			if not mark.Frame then
				mark.Frame = new("Frame", { Name = mark.Kind, AnchorPoint = CENTER, Size = UDim2.fromOffset(mark.Size, mark.Size), Alpha = 1, ZIndex = mark.Layer, Visible = false, Parent = parent })
			end
			Kit.clear(mark.Frame)
			if id == "dot" then
				new("Frame", { Name = "Dot", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ICON * 0.4, ICON * 0.4), Corner = if SMOOTH then 1 else nil, Color = rgb(236, 232, 214), Stroke = { 1.5, C.Ink, 0 }, Parent = mark.Frame })
			else
				Icons.draw(mark.Frame, id, tint) -- bản pixel cũng dùng hình này: cỡ nhỏ thì hình khối 3D không đọc được
			end
		end
	end
	return list
end

-- Chỗ (x, y) điểm ảnh trong khung. Offset của UDim2 chỉ giữ số nguyên nên phải ghi bằng Scale, không thì đất lệch khỏi biểu tượng
local function spot(x: number, y: number): UDim2
	return UDim2.fromScale(x / SIZE, y / SIZE)
end

-- ===== Bản đồ =====
local function map(root)
	local holder = new("Frame", {
		Name = "Minimap", AnchorPoint = Vector2.new(if touch then 0 else 1, 0), Position = if touch then UDim2.fromOffset(10 + EDGE, TOP) else UDim2.new(1, -12 - EDGE, 0, TOP), Size = UDim2.fromOffset(SIZE, SIZE), Alpha = 1, Parent = root,
	})
	-- nền tối nhô ra ngoài viền sáng một chút
	local rim = EDGE + (if touch then 1.5 else 2.5)
	new("Frame", { Name = "Back", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, rim * 2, 1, rim * 2), Corner = if touch then 7 else 9, Color = C.Ink, Parent = holder })
	local view = new("Frame", { Name = "View", Size = UDim2.fromScale(1, 1), Grad = { rgb(50, 152, 214), rgb(34, 112, 190), 90 }, ClipsDescendants = true, ZIndex = 2, Parent = holder })
	local canvas = new("Frame", { Name = "Land", Alpha = 1, Parent = view })
	local pins = new("Frame", { Name = "Pins", Size = UDim2.fromScale(1, 1), Alpha = 1, ZIndex = 3, Parent = holder })
	local frame = new("Frame", { Name = "Frame", Size = UDim2.fromScale(1, 1), Alpha = 1, Corner = if touch then 3 else 5, Stroke = { EDGE, rgb(236, 230, 255), 0 }, ZIndex = 4, Parent = holder })
	local stroke = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
	local blocks = terrain(canvas)
	local list = marks(pins)

	-- mình: khuôn mặt nhân vật đang dùng, viền màu của nhân vật đó
	local wide = if touch then 26 else 34
	local me = new("Frame", { Name = "Me", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(wide, wide), Color = C.Ink, Corner = 1, Stroke = { if touch then 1.5 else 2, WHITE, 0 }, ZIndex = 9, Parent = pins })
	local disc = new("Frame", { Name = "Disc", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -2, 1, -2), Corner = 1, Parent = me })
	local face = Kit.viewport({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Angle = 0.12, Tilt = 0.05, ZIndex = 2, Parent = me })
	face.Frame.Ambient, face.Frame.LightColor = rgb(226, 224, 238), WHITE
	local function wear()
		local hero = Heroes.ById[State.Data.Hero]
		if hero and me:GetAttribute("Hero") ~= hero.Id then
			me:SetAttribute("Hero", hero.Id)
			disc.BackgroundColor3 = Elements.ById[hero.Element].Color:Lerp(WHITE, 0.25)
			face.show(HeroModels.face(hero.Id), 1.42) -- đầu vuông nằm gọn trong vòng tròn
			Kit.bump(me:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = me }), 1.3)
		end
	end
	State.watch({ "Hero" }, wear)
	local function pool(name: string, size: number, color: Color3, line: { any }, layer: number)
		local dots, used = {}, 0
		return function(x: number, y: number, big: boolean?)
			used += 1
			local dot = dots[used]
			if not dot then
				dot = new("Frame", { Name = name, AnchorPoint = CENTER, Corner = if SMOOTH then 1 else nil, Color = color, Stroke = { line[2], line[1], 0 }, ZIndex = layer, Parent = pins })
				dots[used] = dot
			end
			local wide = if big then size * 1.8 else size
			dot.Position, dot.Size, dot.Visible = spot(x, y), UDim2.fromOffset(wide, wide), true
		end, function()
			for i = used + 1, #dots do
				dots[i].Visible = false
			end
			used = 0
		end
	end
	local foe, foes = pool("Enemy", if touch then 3 else 4, rgb(255, 58, 66), { C.Ink, 1 }, 1)
	local mate, mates = pool("Player", if touch then 5 else 7, rgb(40, 170, 255), { WHITE, if touch then 1 else 1.5 }, 7)

	-- thẻ tên đảo nằm trên mép dưới
	local tag = Kit.panel({ Name = "Tag", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 1, EDGE), Size = UDim2.fromOffset(SIZE - (if touch then 2 else 14), if touch then 15 else 20), Alpha = 0, Corner = 1, Stroke = { if touch then 1.5 else 2, C.Ink, 0 }, ZIndex = 6, Parent = holder })
	local name = Kit.text({ Name = "Land", Size = UDim2.fromScale(1, 1), TextSize = if touch then 10 else 13, FontFace = Look.Button, Outline = if touch then 1 else 1.4, Parent = tag })
	local button = new("TextButton", { Name = "Open", Size = UDim2.new(1, 0, 1, if touch then -12 else 10), ZIndex = 7, Parent = holder }) -- điện thoại: chừa mép dưới cho cần điều khiển
	button.Activated:Connect(function()
		Sound.play("click")
		Manager.open("Map")
	end)

	local slow = 0
	local half = SIZE / 2
	-- việc không cần gấp: tên đảo, nét của các biểu tượng, thương nhân
	local function look(at: Vector3)
		local market = Markets.near(at)
		local id = WorldMap.landAt(at.X, at.Z)
		if market then
			name.Text, stroke.Color = market.Name, market.Zone.Color:Lerp(WHITE, 0.35)
		elseif id then
			name.Text, stroke.Color = Checkpoints.ById[id].Name, Checkpoints.ById[id].Color:Lerp(WHITE, 0.35)
		elseif not WorldMap.bridgeAt(at.X, at.Z) then
			name.Text, stroke.Color = "Open Sea", rgb(150, 220, 255)
		end
		local merchant = Minimap.Merchant
		local x, z, till = ReplicatedStorage:GetAttribute("Merchant_X"), ReplicatedStorage:GetAttribute("Merchant_Z"), ReplicatedStorage:GetAttribute("Merchant_Until")
		merchant.Off = not (type(x) == "number" and type(z) == "number" and type(till) == "number" and till > Workspace:GetServerTimeNow())
		if not merchant.Off then
			merchant.X, merchant.Z = x, z
		end
		for _, mark in list do
			if mark.Shown then
				mark.draw()
			end
		end
	end

	-- dt nhỏ hơn 0: vẽ ngay, không chuyển động thu phóng
	function Minimap.update(dt: number)
		local body = Effects.rootOf(player)
		if not body then
			return -- đang hồi sinh: giữ nguyên hình cũ
		end
		local at = body.Position
		local on = at.Y < 280 and not player:GetAttribute("Afk")
		Minimap.Outside = on
		holder.Visible = on
		if not on then
			slow = 0
			return
		end
		slow -= dt
		if slow <= 0 then
			slow = 0.5
			look(at)
		end
		-- ngồi thuyền thì nhìn rộng ra
		local want = if Guide.Sailing then SAIL else WALK
		local r = Minimap.Radius
		r = if math.abs(want - r) < 4 or dt < 0 then want else r + (want - r) * 0.22
		Minimap.Radius = r
		local k = half / r
		-- dời tấm nền theo bước tròn điểm ảnh thật cho các dải khỏi rung
		local dpi = if view.AbsoluteSize.X > 1 then view.AbsoluteSize.X / SIZE else 1
		local ox, oy = math.floor((half - at.X * k) * dpi + 0.5) / dpi, math.floor((half - at.Z * k) * dpi + 0.5) / dpi
		canvas.Size = spot(BLOCK * k, BLOCK * k)
		canvas.Position = spot(ox, oy)
		local reach = r + BLOCK / 2 + 8
		for _, block in blocks do
			local near = math.abs(block.X - at.X) < reach and math.abs(block.Z - at.Z) < reach
			if near ~= (block.On == true) then
				block.On = near
				block.Frame.Parent = if near then canvas else nil
			end
		end

		-- biểu tượng: lọt hẳn vào khung mới hiện, riêng loại có Pin thì ghim vào mép
		for _, mark in list do
			local x, y = ox + mark.X * k + mark.DX, oy + mark.Z * k + mark.DY
			local room = half - mark.Size / 2 + 2
			local far = math.max(math.abs(x - half), math.abs(y - half))
			local shown = not mark.Off and (far <= room or far / k < mark.Pin)
			if shown and far > room then
				x, y = half + (x - half) * room / far, half + (y - half) * room / far
			end
			if shown ~= mark.Shown then
				mark.Shown = shown
				if shown then
					mark.draw()
				end
				mark.Frame.Visible = shown
			end
			if shown then
				mark.Frame.Position = spot(x, y)
			elseif mark.Key ~= "" and far > SIZE * 1.5 then
				mark.Key = "" -- đi xa hẳn thì bỏ nét vẽ cho nhẹ
				Kit.clear(mark.Frame)
			end
		end
		local count = 0
		for _, enemy in EnemyRenderer.List do
			if not enemy.Dying and count < DOTS then
				local p = enemy.CFrame.Position
				local x, y = ox + p.X * k, oy + p.Z * k
				if math.max(math.abs(x - half), math.abs(y - half)) < half - 2 then
					count += 1
					foe(x, y, enemy.Def.Boss)
				end
			end
		end
		foes()
		for _, other in Players:GetPlayers() do
			local part = if other ~= player then Effects.rootOf(other) else nil
			if part and part.Position.Y < 280 then
				local x, y = ox + part.Position.X * k, oy + part.Position.Z * k
				if math.max(math.abs(x - half), math.abs(y - half)) < half - 3 then
					mate(x, y)
				end
			end
		end
		mates()
	end
end

-- ===== Nút về checkpoint =====
local function home(root)
	local ready = 0 -- os.clock() lúc dùng lại được
	local button
	local busy = false
	function Minimap.back()
		local body = Effects.rootOf(player)
		if busy or not body or body.Position.Y > 280 or player:GetAttribute("Afk") then
			return
		end
		local left = ready - os.clock()
		if left > 0 then
			Toast.show(`Checkpoint ready in {math.ceil(left)}s`, "error")
			return
		end
		busy = true
		local ok, went = pcall(Travel.go, Checkpoints.nearest(State.Data, body.Position.X, body.Position.Z).Id)
		busy = false
		if ok and went then
			ready = os.clock() + Minimap.Cooldown
		end
	end
	if touch then
		button = Kit.button({ Name = "Checkpoint", Text = "Checkpoint", Pixel = "portal", PixelSize = 24, Left = true, Color = C.Purple, Position = UDim2.fromOffset(108, 111), Size = UDim2.fromOffset(112, 31), TextSize = 12, Depth = 3, Parent = root, Callback = Minimap.back })
	else
		button = Kit.button({ Name = "Checkpoint", Text = "", Pixel = "portal", PixelSize = 42, Color = C.Purple, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIZE - 12 - EDGE * 2 - 12, 0, TOP - EDGE), Size = UDim2.fromOffset(76, 72), Corner = 11, Parent = root, Callback = Minimap.back })
		button.Pixel.Frame.Position = UDim2.new(0.5, 0, 0.5, -8)
		Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, 0, 0, 16), Text = "Checkpoint", TextSize = 12, FontFace = Look.Button, ZIndex = 4, Parent = button.Face })
		Kit.text({ Position = UDim2.fromOffset(5, 1), Size = UDim2.fromOffset(20, 20), Text = Minimap.Key.Name, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = button.Face })
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == Minimap.Key then
				Minimap.back()
			end
		end)
	end
	button.Face.ClipsDescendants = true
	local cover = new("Frame", { Name = "Wait", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Color = C.Ink, Alpha = 0.3, Corner = if touch then 9 else 11, ZIndex = 3, Parent = button.Face })
	local timer = if touch then button.Label else Kit.text({ Name = "Timer", Size = UDim2.fromScale(1, 1), TextSize = 25, ZIndex = 6, Parent = button.Face })
	timer.ZIndex = 6 -- chữ nằm trên lớp phủ tối
	local waiting = false
	return function()
		button.Root.Visible = Minimap.Outside == true
		local left = ready - os.clock()
		if left > 0 then
			waiting = true
			cover.Size = UDim2.fromScale(1, math.min(1, left / Minimap.Cooldown))
			timer.Text = if touch then `Ready in {math.ceil(left)}s` else tostring(math.ceil(left))
		elseif waiting then
			waiting = false
			cover.Size, timer.Text = UDim2.fromScale(1, 0), if touch then "Checkpoint" else ""
			Kit.bump(button.Scale, if touch then 1.06 else 1.12)
		end
	end
end

function Minimap.start(root)
	map(root)
	local refresh = home(root)
	if not touch then
		-- bảng người chơi của Roblox mở sẵn ở đúng góc này và đè lên bản đồ: cất đi, bấm Tab thì hiện lại
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false)
		local first
		first = UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Tab then
				first:Disconnect()
				pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, true)
			end
		end)
	end
	Minimap.update(-1)
	refresh()
	task.spawn(function()
		while true do
			local dt = task.wait(STEP)
			if Manager.Hud.Enabled then
				Minimap.update(dt)
				refresh()
			end
		end
	end)
end

return Minimap

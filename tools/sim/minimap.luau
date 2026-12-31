-- Bản đồ nhỏ và nút về checkpoint: chọn cổng gần nhất, chỗ đứng trên màn hình, điểm đánh dấu, ghim mép, ẩn trong phòng, dịch chuyển và thời gian chờ
-- chạy: minimap (máy tính) hoặc minimap phone; thêm rộng cao để thử cỡ màn hình khác: minimap phone 667 375
local process = require("@lune/process")
local T = require("./common")
local U = require("./uitools")
local phone = process.args[1] == "phone"
if phone then T.preboot = true end
local E = T.E
T.boot({})
local D, check = E.D, T.check
local WM, CP, Zones, Quests = T.WM, T.cfg("Checkpoints"), T.cfg("Zones"), T.cfg("Quests")
local V3, V2 = E.base.Vector3, E.base.Vector2
local UIS, WS, RS = E.game:GetService("UserInputService"), E.workspace, E.game:GetService("ReplicatedStorage")
if phone then D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false end
E.inset = 58
local W, H = tonumber(process.args[2]) or (if phone then 844 else 1280), tonumber(process.args[3]) or (if phone then 390 else 720)
WS.CurrentCamera.ViewportSize = V2.new(W, H)

-- ===== Hàm chọn cổng =====
local function data(...) local t = { Checkpoints = {} }; for _, id in { ... } do t.Checkpoints[id] = true end; return t end
local z = Zones.ById
local function pick(d, at) return CP.nearest(d, at.X, at.Y).Id end
check(pick(data(), V2.new(0, 0)) == "hub", "trong thị trấn thì về thị trấn")
check(pick(data("forest"), z.forest.Arena) == "forest", "đảo đang đứng đã mở thì về cổng của đảo")
check(pick(data(), z.forest.Arena) == "hub", "chưa mở gì thì về thị trấn")
for _, zone in Zones.List do
	local all = {}; for _, other in Zones.List do if other ~= zone then table.insert(all, other.Id) end end
	local got, best, dist = CP.nearest(data(table.unpack(all)), zone.Center.X, zone.Center.Y), nil, math.huge
	for _, p in CP.List do local d = (V2.new(p.X, p.Z) - zone.Center).Magnitude; if d < dist and CP.has(data(table.unpack(all)), p.Id) then best, dist = p.Id, d end end
	check(got.Id == best and got.Id ~= zone.Id, `{zone.Id} chưa mở: về {got.Id}, gần nhất là {best}`)
	check(pick(data(zone.Id), zone.Arena) == zone.Id, "từ khu boss về cổng của " .. zone.Id)
end
local sea = V2.new(-1000, -200); for x = -1500, 300, 60 do for y = -1500, 300, 60 do if WM.landAt(x, y) == nil and not WM.bridgeAt(x, y) and (V2.new(x, y) - V2.new(CP.ById.meadow.X, CP.ById.meadow.Z)).Magnitude < (V2.new(sea.X, sea.Y) - V2.new(CP.ById.meadow.X, CP.ById.meadow.Z)).Magnitude then sea = V2.new(x, y) end end end
check(WM.landAt(sea.X, sea.Y) == nil and pick(data("meadow", "snow"), sea) == "meadow", "trên biển thì về cổng đã mở gần nhất")

-- ===== Giao diện =====
local runEvent = T.svc("EventService").run
T.svc("EventService").run = function() return true end -- không cho sự kiện ngẫu nhiên chen vào
pcall(function() local shop = T.svc("MerchantService"); shop.arrive = function() end; shop.leave = function() end end) -- tự đặt chỗ thương nhân ở dưới
local a = U.client("An", { id = 777 })
local M, Mini, Guide = a.mod("UI.Manager"), a.mod("UI.Minimap"), a.mod("Controllers.Guide")
local function set(path, v) E.asServer(T.svc("DataService").set, a.player, path, v) end
local function client(f, ...) return E.asClient(a.player, f, ...) end
local function find(root, name) for _, x in root:GetDescendants() do if D[x].name == name then return x end end; return nil end
local function box(x) E.dirty = true; E.layout(); return D[x].abs end
local function calm() for _ = 1, 40 do if a.hum() and a.root() and a.hum().Health > 0 then break end; E.run(0.5) end; a.hum().MaxHealth = 1e9; a.hum().Health = 1e9 end -- vừa bị đánh gục thì đợi hồi sinh
local function go(at, t) if typeof(at) == "Vector2" then at = WM.ground(at.X, at.Y, 3) end; calm(); a.goto(at); E.run(t or 1); a.goto(at); calm(); E.run(0.3) end
set("Level", 60); E.run(8)
local holder = find(M.Hud, "Minimap"); check(holder ~= nil, "có bản đồ nhỏ")
local button = find(M.Hud, "Checkpoint"); check(button ~= nil, "có nút checkpoint")
local view, pins, land = holder.View, holder.Pins, holder.View.Land
local h = box(holder); local size = if phone then 84 else 150
check(D[view].props.ClipsDescendants == true, "nền được cắt theo khung"); check(math.abs(h.w / h.s - size) < 0.6, "cỡ khung: " .. h.w / h.s)
if phone then check(h.x < 30, "điện thoại: bên trái") else check(h.x + h.w > W - 30 and h.y < 58 + 30, "máy tính: góc phải trên") end

-- không đè lên phần tử nào khác của HUD, làn thông báo và danh sách hạ quái
local function clash(label)
	E.dirty = true; E.layout()
	local mine = { holder.Back, holder.Tag, button }
	local others = {}
	for _, name in { "Main", "Coins", "Gems", "Boosts", "Profile", "Skill1", "Skill2", "Skill3", "Skill4", "Attack", "Dash", "Potion", "Auto", "Run", "Boat", "KillFeed", "Lane" } do local x = find(M.Hud, name) or find(M.Top, name); if x and U.visible(x) then table.insert(others, x) end end
	for _, x in find(M.Hud, "Tracker"):GetChildren() do if E.isA(D[x].class, "GuiObject") and U.visible(x) then table.insert(others, x) end end
	local vp = WS.CurrentCamera.ViewportSize
	for i, m in mine do
		local p = D[m].abs
		check(p.x >= -1 and p.y >= 57 and p.x + p.w <= vp.X + 1 and p.y + p.h <= vp.Y + 1, `{label}: {D[m].name} nằm trong màn hình`)
		for _, o in others do local q = D[o].abs
			if q and q.w > 1 and q.h > 1 then
				local ox, oy = math.min(p.x + p.w, q.x + q.w) - math.max(p.x, q.x), math.min(p.y + p.h, q.y + q.h) - math.max(p.y, q.y)
				check(ox <= 0.6 or oy <= 0.6, `{label}: {D[m].name} đè lên {D[o].name} {math.floor(ox)}x{math.floor(oy)}`)
			end end
		if i == 3 then for _, o in { holder.Back, holder.Tag } do local q = D[o].abs; check(p.x + p.w <= q.x + 0.6 or q.x + q.w <= p.x + 0.6, label .. ": nút không đè bản đồ") end end
	end
	return #others
end
check(clash("thường") >= 10, "so với đủ phần tử")
local tracker = find(M.Hud, "Tracker")
local function bottom() local low = 0; E.dirty = true; E.layout(); for _, x in tracker:GetChildren() do if E.isA(D[x].class, "GuiObject") and U.visible(x) then low = math.max(low, D[x].abs.y + D[x].abs.h) end end; return low end
set("Quest", { Index = 5, Progress = 0, Taken = false }); set("Bounty", { Target = "slime", Count = 15, Progress = 9 }); E.run(1.5)
clash("có tiền thưởng"); check(bottom() <= WS.CurrentCamera.ViewportSize.Y, "bảng nhiệm vụ không tràn đáy: " .. bottom())
-- thêm dòng sự kiện và dòng theo dấu
E.asServer(runEvent, "market"); client(Guide.track, { Id = "x", Name = "X", Color = E.base.Color3.new(1, 1, 1), Icon = "target", Point = WM.ground(300, 0, 3) }); E.run(7)
clash("có sự kiện"); check(bottom() <= WS.CurrentCamera.ViewportSize.Y, "có sự kiện vẫn không tràn đáy: " .. bottom())
client(Guide.track, nil); E.run(1)

-- điểm đánh dấu
local function px(x) local q = D[x].props.Position; return { X = { Offset = q.X.Scale * size + q.X.Offset }, Y = { Offset = q.Y.Scale * size + q.Y.Offset } } end -- chỗ đứng tính bằng điểm ảnh của khung
local function mark(kind, id) for _, m in Mini.Marks do if m.Kind == kind and m.Id == id then return m end end; return nil end
local function where(x, zz) local k = size / 2 / Mini.Radius; local p = a.root().Position; return size / 2 + (x - p.X) * k, size / 2 + (zz - p.Z) * k end
check(#Mini.Marks == #Zones.List * 6 + (#CP.List - #Zones.List) + 1, "đủ điểm: mỗi đảo 6, cổng thị trấn và đảo phụ, thương nhân: " .. #Mini.Marks)
check(holder.Tag.Land.Text == CP.ById.hub.Name, "tên nơi đang đứng: " .. holder.Tag.Land.Text)
set({ "Checkpoints", "meadow" }, true)
local camp = z.meadow.Camp
go(camp + V2.new(4, 60), 3)
check(holder.Tag.Land.Text == CP.ById.meadow.Name or T.cfg("Markets").near(a.root().Position) ~= nil, "tên đảo: " .. holder.Tag.Land.Text)
for _, kind in { "portal", "dungeon", "market", "npc" } do
	local m = mark(kind, "meadow"); check(m.Shown and D[m.Frame].props.Visible, "trại Green Meadow hiện " .. kind)
	local x, y = where(m.X, m.Z); local pos = px(m.Frame); check(math.abs(pos.X.Offset - x) < 16 and math.abs(pos.Y.Offset - y) < 16, `{kind} đúng chỗ: {pos.X.Offset},{pos.Y.Offset} so với {x},{y}`)
end
for _, zone in Zones.List do local at = WS:GetAttribute("Guide_npc_" .. zone.Id); check(typeof(at) == "Vector3" and math.abs(at.X - mark("npc", zone.Id).X) < 0.1 and math.abs(at.Z - mark("npc", zone.Id).Z) < 0.1, "đúng chỗ người giao nhiệm vụ của " .. zone.Id) end
check(mark("portal", "meadow").Key == "portal", "cổng đã mở vẽ cổng"); check(mark("npc", "meadow").Key == (if Quests.Main[5].By == "meadow" then "talk" else "dot"), "người giao nhiệm vụ: " .. mark("npc", "meadow").Key)
local giver = nil; for i, q in Quests.Main do if q.By == "meadow" then giver = i end end
set("Quest", { Index = giver, Progress = 0, Taken = false }); E.run(1); check(mark("npc", "meadow").Key == "talk", "có nhiệm vụ mới thì bong bóng vàng")
set("Quest", { Index = giver, Progress = 0, Taken = true }); E.run(1); check(mark("npc", "meadow").Key == "dot", "nhận rồi thì thành chấm")
for _, m in Mini.Marks do if m.Shown then local p = px(m.Frame); local half = m.Size / 2; check(p.X.Offset - half >= -3 and p.X.Offset + half <= size + 3 and p.Y.Offset - half >= -3 and p.Y.Offset + half <= size + 3, m.Kind .. " " .. m.Id .. " nằm trong khung") end end
check(not mark("portal", "snow").Shown, "cổng đảo xa không hiện")

-- quái, người chơi khác, hướng nhìn
local function dots(name) local n = 0; for _, x in pins:GetChildren() do if D[x].name == name and D[x].props.Visible ~= false then n += 1 end end; return n end
check(dots("Enemy") > 0 and dots("Enemy") <= 36, "chấm quái: " .. dots("Enemy")); check(dots("Player") == 0, "chưa có người chơi khác")
local b = T.bot("Binh", { id = 778 }); b.goto(WM.ground(camp.X + 40, camp.Y + 60, 3)); E.run(1); check(dots("Player") == 1, "chấm người chơi khác: " .. dots("Player"))
b.goto(WM.ground(0, 0, 3)); E.run(1); check(dots("Player") == 0, "người ở xa thì không hiện")
-- giữa bản đồ là chân dung nhân vật đang dùng, không xoay; đổi nhân vật thì đổi hình
check(pins.Me:GetAttribute("Hero") == T.data(a).Hero, "chân dung đúng nhân vật: " .. tostring(pins.Me:GetAttribute("Hero"))); check(pins.Me:FindFirstChild("View") ~= nil and #pins.Me.View:GetDescendants() > 5, "có hình đầu nhân vật")
local CF = E.base.CFrame; local p = a.root().Position; a.root().CFrame = CF.lookAt(p, p + V3.new(0, 0, 1)); client(Mini.update, 0); check((D[pins.Me].props.Rotation or 0) == 0, "chân dung không xoay")
do local old = T.data(a).Hero; E.asServer(function() T.svc("DataService").set(a.player, "Hero", if old == "archer" then "wizard" else "archer") end); E.run(0.5); check(pins.Me:GetAttribute("Hero") ~= old, "đổi nhân vật thì đổi chân dung"); E.asServer(function() T.svc("DataService").set(a.player, "Hero", old) end); E.run(0.5) end

-- nền: chỉ các ô ở gần được gắn vào, dời theo người chơi
local function blocks() local n = 0; for _, x in land:GetChildren() do if D[x].name:find(",") then n += 1 end end; return n end
local n0 = blocks(); check(n0 > 4 and n0 < 40, "số ô đất đang gắn: " .. n0)
local shapes = 0; for _, x in holder:GetDescendants() do if E.isA(D[x].class, "GuiObject") then shapes += 1 end end; local whole = 0; for _, d in D do if d.class == "Frame" and d.name == "S" then whole += 1 end end; print("khung hình đang gắn:", shapes, "dải đất cả thế giới:", whole); check(shapes < 1500, "không quá nhiều khung hình: " .. shapes)
client(Mini.update, 0); local before, x0 = px(land), a.root().Position.X; a.goto(WM.ground(camp.X + 34, camp.Y + 60, 3)); client(Mini.update, 0); local after = px(land)
check(math.abs((before.X.Offset - after.X.Offset) - (a.root().Position.X - x0) * size / 2 / Mini.Radius) < 1.5 and a.root().Position.X - x0 > 15, "nền dời ngược chiều đi: " .. before.X.Offset - after.X.Offset)

-- đất khớp với biểu tượng ở mọi đảo: điểm mình đứng trên tấm nền phải rơi đúng giữa khung
for _, zone in Zones.List do
	a.goto(WM.ground(zone.Camp.X, zone.Camp.Y, 3)); client(Mini.update, 0); local at, o, wide = a.root().Position, px(land), D[land].props.Size.X.Scale * size + D[land].props.Size.X.Offset
	local dx, dy = o.X.Offset + at.X / 288 * wide - size / 2, o.Y.Offset + at.Z / 288 * wide - size / 2; check(math.abs(dx) < 1.1 and math.abs(dy) < 1.1, `{zone.Id}: đất lệch {dx}, {dy}`)
end

-- khu boss
go(z.meadow.Arena - z.meadow.Dir * 100, 1.5); local boss = mark("boss", "meadow"); check(boss.Shown and boss.Key:sub(1, 5) == "demon", "khu boss có dấu: " .. boss.Key)

-- thương nhân: gần thì ghim mép, hết giờ thì mất
local me = a.root().Position
RS:SetAttribute("Merchant_X", me.X + 60); RS:SetAttribute("Merchant_Z", me.Z); RS:SetAttribute("Merchant_Until", WS:GetServerTimeNow() + 25); E.run(1)
local trader = mark("merchant", "merchant"); check(trader.Shown, "thương nhân hiện"); local x = where(me.X + 60, me.Z); check(math.abs(px(trader.Frame).X.Offset - x) < 3, "đúng chỗ thương nhân")
RS:SetAttribute("Merchant_X", me.X + 500); E.run(1); check(trader.Shown and px(trader.Frame).X.Offset > size - trader.Size and px(trader.Frame).X.Offset < size, "ngoài khung thì ghim mép phải")
RS:SetAttribute("Merchant_X", me.X + 2500); E.run(1); check(not trader.Shown, "xa quá thì thôi"); RS:SetAttribute("Merchant_X", me.X + 60); E.run(1); check(trader.Shown, "lại gần thì hiện"); go(me, 24); check(not trader.Shown, "hết giờ thì mất")

-- không còn chấm chỉ dẫn hay đích trên bản đồ nhỏ
client(Guide.track, { Id = "test", Name = "Test", Color = E.base.Color3.new(1, 1, 1), Icon = "target", Point = a.root().Position + V3.new(80, 0, 0) }); E.run(1); for _, name in { "Goal", "Way", "Trail" } do check(holder:FindFirstChild(name, true) == nil, "không còn " .. name .. " trên bản đồ nhỏ") end; client(Guide.track, nil)

-- bấm mở World Map
U.click(find(holder, "Open")); E.run(1); check(M.Current ~= nil and M.Windows.Map ~= nil and U.visible(M.Windows.Map.Root), "bấm bản đồ mở World Map"); client(function() M.close() end); E.run(0.8)

-- ra khơi nhìn rộng hơn
client(function() Guide.Sailing = true end); local r0 = Mini.Radius; for _ = 1, 20 do client(Mini.update, 0.1) end; check(Mini.Radius > r0 * 1.8, "trên thuyền nhìn xa hơn: " .. Mini.Radius); client(function() Guide.Sailing = false end); E.run(3)

-- ===== Nút về checkpoint =====
local CharacterService = T.svc("CharacterService")
local function gap(id) local q = a.root().Position; return (V2.new(q.X, q.Z) - V2.new(CP.ById[id].X, CP.ById[id].Z)).Magnitude end
local function press() U.click(button); E.run(3) end
go(z.meadow.Arena - z.meadow.Dir * 60, 1); check(gap("meadow") > 60, "đang ở xa cổng"); press(); check(gap("meadow") < 40, "về cổng của đảo: còn " .. gap("meadow"))
local function shownText() local out = {}; for _, t in button:GetDescendants() do if D[t].class == "TextLabel" and U.visible(t) then table.insert(out, D[t].props.Text or "") end end; return table.concat(out, "|") end
check(shownText():find("%d") ~= nil, "nút hiện giây chờ: " .. shownText())
go(z.meadow.Arena - z.meadow.Dir * 60, 0.2); press(); check(gap("meadow") > 60, "đang chờ thì không đi"); E.run(6); check(shownText():find("%d") == nil, "hết giờ chờ: " .. shownText())
go(z.forest.Center, 1); press(); check(gap("hub") < 60 or gap("meadow") < 60, `đảo chưa mở: về cổng gần nhất đã mở, thị trấn {gap("hub")}, meadow {gap("meadow")}`); check(gap(CP.nearest(T.data(a), z.forest.Center.X, z.forest.Center.Y).Id) < 60, "đúng cổng gần nhất"); E.run(9)
if not phone then
	go(z.meadow.Arena - z.meadow.Dir * 60, 1)
	E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = E.Enum.KeyCode.K, UserInputType = E.Enum.UserInputType.Keyboard }, true); E.run(3); check(gap("meadow") > 60, "đang gõ chữ thì phím K không ăn")
	E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = E.Enum.KeyCode.K, UserInputType = E.Enum.UserInputType.Keyboard }, false); E.run(3); check(gap("meadow") < 40, "phím K"); E.run(9)
end

-- trong phòng và cõi AFK: ẩn cả bản đồ lẫn nút
a.call("ModeCreate", "dungeon", "meadow", 1); a.call("ModeStart"); E.run(5)
check(a.root().Position.Y > 280, "đã vào hầm ngục"); check(not U.visible(holder) and not U.visible(button), "trong hầm ngục thì ẩn")
a.call("ModeLeave"); E.run(6); if a.root().Position.Y > 280 then a.goto(WM.ground(camp.X, camp.Y, 3)); E.run(1) end; check(U.visible(holder) and U.visible(button), "ra ngoài thì hiện lại")
a.call("AfkToggle"); E.run(4); check(not U.visible(holder) and not U.visible(button), "cõi AFK thì ẩn"); a.call("AfkToggle"); E.run(5); check(U.visible(holder), "tỉnh dậy thì hiện lại")
clash("cuối"); check(#E.errors == 0, "không lỗi script: " .. tostring(E.errors[1]))
T.done()

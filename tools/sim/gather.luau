-- Chặt cây, đào đá, hầm mỏ, câu cá, dụng cụ, rương ngẫu nhiên, gồm cả các kiểu gian lận. dùng: lune run gather.luau [deferred]   gather ui: máy khách đầy đủ
local T = require("./common"); local E = T.E; local D, V3 = E.D, E.base.Vector3
T.boot({ deferred = require("@lune/process").args[1] == "deferred" }); T.calm()
local check, data = T.check, T.data
local GS, FS, XS, DS, PS, WS = T.svc("GatherService"), T.svc("FishService"), T.svc("ExploreService"), T.svc("DataService"), T.svc("ProgressService"), T.svc("WorldService")
local G, Items, Zones, Explore, Craft = T.cfg("Gather"), T.cfg("Items"), T.cfg("Zones"), T.cfg("Explore"), T.cfg("Craft")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function press(b, prompt) E.fire(D[prompt].signals.Triggered, nil, b.player) end
local function count(root) local n = 0; for _, x in root:GetDescendants() do if E.isA(D[x].class, "BasePart") then n += 1 end end; return n end
local function dist(p, q) return ((p - q) * V3.new(1, 0, 1)).Magnitude end
local function has(b, id) return data(b).Items[id] or 0 end
local function nodes(kind, zone) local out = {}; for part, n in GS.Nodes do if n.Kind == kind and not n.Down and (not zone or n.Zone.Id == zone) then table.insert(out, n) end end; return out end
-- khoẻ như trâu để quái ngoài đảo không cắt ngang
local function tough(b) set(b, "Level", 200); set(b, { "Stats", "Vitality" }, 1e6); E.asServer(PS.refresh, b.player); E.run(0.5) end

if require("@lune/process").args[1] == "ui" then
	local U = require("./uitools"); T.svc("EventService").run = function() return true end
	local c, far = U.client("Dung", { id = 7001 }), T.bot("Em"); tough(c); local M = c.mod("UI.Manager"); local Gat, Fis, Com, Amb = c.mod("Controllers.Gather"), c.mod("Controllers.Fishing"), c.mod("Controllers.Combat"), c.mod("Controllers.Ambience")
	local function client(f, ...) E.asClient(c.player, f, ...) end; local function hand() return c.player.Character:FindFirstChild("GatherTool") end
	local function weapon() for _, x in c.player.Character:GetChildren() do if D[x].class == "Tool" then for _, q in x:GetDescendants() do if E.isA(D[q].class, "BasePart") then return q end end end end end
	E.run(4); local tree = nodes("tree", "meadow")[1]; local at = tree.Part.Position; c.goto(at + V3.new(5, 0, 0)); E.run(1.5); check(#E.workspace.GatherModels:GetChildren() > 0, "vẽ cây khi tới gần"); press(c, tree.Prompt); E.run(1); check(hand() ~= nil and Gat.Working ~= nil, "cầm rìu lúc chặt"); check(weapon() == nil or weapon().LocalTransparencyModifier == 1, "vũ khí tạm giấu")
	E.run(12, nil, function() return tree.Down end); E.run(3); check(Gat.Working == nil and hand() == nil, "xong thì cất rìu"); check(weapon() == nil or weapon().LocalTransparencyModifier ~= 1, "vũ khí hiện lại"); E.run(8)
	local mine = WS.Points.mines.meadow; client(Com.setAuto, true); c.goto(mine.Front.Position + V3.new(0, 2, 0)); E.run(0.3); local gate; for _, x in mine.Door:GetDescendants() do if D[x].class == "ProximityPrompt" then gate = x end end; c.goto(mine.Front.Position + V3.new(0, 2, 0)); check(Com.Auto, "AUTO đang bật trước cửa hầm"); client(function() E.fire(D[E.game:GetService("ProximityPromptService")].signals.PromptTriggered, nil, gate, c.player) end); check(not Com.Auto, "bấm vào hầm thì AUTO tắt ngay"); press(c, gate); E.run(3)
	check(Gat.Cave == "meadow" and Amb.Scene == "cave" and not Com.Auto, "vào hầm: cảnh tối, tắt AUTO"); check(#c.mod("UI.Minimap").Marks > 0, "bản đồ nhỏ vẫn chạy"); E.asServer(GS.leave, c.player, "meadow"); c.goto(mine.Exit.Position); E.run(0.3); E.asServer(GS.leave, c.player, "meadow"); E.run(3); check(Gat.Cave == nil and Amb.Scene == nil, "ra hầm: trời sáng lại")
	-- bảng Gathering: tab, nâng dụng cụ bằng nút
	set(c, "Coins", 1e9); set(c, { "Jobs", "wood" }, 5000); set(c, "Items", { oakwood = 99, roughstone = 99, fish_carp = 2 }); client(function() M.open("Gather") end); E.run(1); local W = M.Windows.Gather
	for _, b in U.buttons(W.Root) do if D[b].name == "Upgrade" and b.Parent.Parent.Name == "Job_wood" or D[b].name == "Upgrade" and b.Parent.Name == "Job_wood" then U.click(b) end end; E.run(1); check(data(c).Tools.wood == 2, "bấm nút thì nâng rìu")
	client(function() M.open("Gather", "fish") end); E.run(1); for _, b in U.buttons(W.Root) do if D[b].name == "Sell" then U.click(b) end end; E.run(1); local tk = c.mod("Controllers.Guide").Track; check(tk and tk.Id:find("_fish$") ~= nil and not W.IsOpen and has(c, "fish_carp") == 2, "nút bán cá dẫn tới người câu cá: " .. tostring(tk and tk.Id)); client(function() c.mod("Controllers.Guide").track(nil); M.close() end)
	do local ct = Zones.ById.meadow.Camp; c.goto(T.WM.ground(ct.X, ct.Y, 3)); E.run(0.5) end; client(function() M.open("Gather") end); E.run(0.6); for _, b in U.buttons(W.Root) do if D[b].name == "FindMine" then U.click(b) end end; E.run(0.6); local tr = c.mod("Controllers.Guide").Track; check(tr and tr.Id == "mine_meadow" and not W.IsOpen, "chỉ đường tới hầm")
	-- câu cá bằng nút; bị đưa đi nơi khác thì thu cần
	local z = Zones.ById.meadow; local st; for r = 60, 460, 6 do for k = 0, 40 do local x, y = z.Center.X + math.cos(k / 41 * 6.28) * r, z.Center.Y + math.sin(k / 41 * 6.28) * r; if not st and G.water(x, y) then for q = 0, 11 do local sx, sz = x + math.cos(q) * 14, y + math.sin(q) * 14; if T.WM.landAt(sx, sz) == "meadow" and not T.WM.waterAt(sx, sz) and T.WM.height(sx, sz) > 1 then st = T.WM.ground(sx, sz, 3) end end end end end
	c.goto(st); E.run(1); check(Fis.Near, "gần nước thì có nút câu"); client(Fis.press); E.run(0.5); check(Fis.Equipped and Fis.State == "idle" and hand() ~= nil, "bấm lần đầu: cầm cần"); client(Fis.press); E.run(1); check(Fis.State == "wait" and hand() ~= nil and #E.workspace.FishingLines:GetChildren() == 1, "ném phao, cầm cần"); c.goto(st + V3.new(300, 60, 0)); E.run(3); check(not Fis.Near and not Fis.Equipped and Fis.State == "idle" and #E.workspace.FishingLines:GetChildren() == 0 and hand() == nil, "đi xa thì thu cần")
	c.goto(st); E.run(4); client(Fis.press); E.run(0.5); client(Com.attack, V3.new(1, 0, 0)); E.run(0.5); check(not Fis.Equipped, "đánh thì cất cần"); client(Fis.press); E.run(0.5); client(Fis.press); E.run(12, nil, function() return Fis.State == "bite" end); check(Fis.State == "bite", "cá cắn báo tới máy khách"); client(Fis.press); E.run(0.5); check(Fis.State == "pull" and M.Hud:FindFirstChild("Pull", true).Visible, "hiện thanh kéo")
	for _ = 1, 8 do local s = Fis.Stage; if not s then break end; for _ = 1, 600 do if math.abs(G.needle(E.now - s.Began, s.Period) - s.Center) < s.Width * 0.3 then break end; E.step() end; client(Fis.press); E.run(0.5) end; check(data(c).Counters.Fished == 1 and Fis.State == "idle", "kéo đúng lúc thì được cá")
	-- rương: vẽ khi gần, mở ra thì biến mất
	local s; for _, x in XS.Chests do if not x.Wild and x.Part then s = x; break end end; local n0 = #E.workspace.GatherModels:GetChildren(); c.goto(s.Part.Position + V3.new(3, 1, 0)); E.run(1.5); press(c, s.Part.Prompt); E.run(4); check(data(c).Counters.Chests == 1, "mở rương"); _ = n0
	T.synced(c, "gather ui"); for _, e in E.errors do print("LỖI", e) end; check(#E.errors == 0, "không có lỗi script"); T.done(); return
end

-- ===== Bố cục =====
local parts = { Caves = count(E.workspace.Caves), GatherNodes = count(E.workspace.GatherNodes), Chests = count(E.workspace.Chests), World = count(E.workspace.World) }
print(`khối: World {parts.World}, Caves {parts.Caves}, cây đá {parts.GatherNodes}, rương {parts.Chests}`)
check(parts.World + parts.Caves + parts.GatherNodes + parts.Chests <= 75000, "cả thế giới không quá 75.000 khối")
for _, zone in Zones.List do
	check(#nodes("tree", zone.Id) == G.Trees and #nodes("rock", zone.Id) == G.Rocks, `{zone.Id}: đủ cây và đá`)
	for _, n in nodes("tree", zone.Id) do
		local p = n.Part.Position
		check(T.WM.landAt(p.X, p.Z) == zone.Id and math.abs(p.Y - 4.2 - T.WM.height(p.X, p.Z)) < 1.5 and not T.WM.waterAt(p.X, p.Z), `{zone.Id}: cây mọc trên đất của đảo`)
	end
	local mine = WS.Points.mines[zone.Id]
	for _, n in nodes("rock", zone.Id) do check(G.caveAt(n.Part.Position) == zone.Id, "đá nằm trong hầm") end
	check(T.WM.landAt(mine.At.X, mine.At.Z) == zone.Id and #mine.Spots >= G.Rocks + 4, `{zone.Id}: cửa hầm trên đảo`)
	check(typeof(E.workspace:GetAttribute("Guide_mine_" .. zone.Id)) == "Vector3", "có điểm chỉ đường tới hầm")
	for _, id in { G.WoodOf[zone.Id], G.StoneOf[zone.Id] } do check(Items.ById[id] and Items.ById[id].Gather, "vật liệu " .. id) end
	check(#G.FishOf[zone.Id] == 4, "bốn loài cá mỗi đảo")
end
for _, def in G.Fish do check(Items.ById[def.Id].Fish and G.fishValue(def) > 0, "cá là vật phẩm: " .. def.Id) end

-- ===== Chặt cây =====
local a, b = T.bot("An"), T.bot("Binh"); tough(a); tough(b)
local tree = nodes("tree", "meadow")[1]
local at = tree.Part.Position
a.goto(at + V3.new(60, 0, 0)); E.run(0.2); press(a, tree.Prompt); E.run(3)
check(tree.Hp == tree.Max and next(tree.Hits) == nil, "đứng xa 60 stud thì không chặt được")
a.goto(at + V3.new(5, 0, 0)); E.run(0.2); a.events.Gather = 0; press(a, tree.Prompt); E.run(1)
local swings = a.events.Gather; press(a, tree.Prompt); press(a, tree.Prompt); E.run(1)
check(tree.Hp < tree.Max and a.events.Gather - swings <= 2, `bấm liên tục không vung nhanh hơn ({a.events.Gather - swings} nhát trong 1 giây)`)
a.goto(at + V3.new(40, 0, 0)); E.run(1.2); local hp = tree.Hp; E.run(3); check(tree.Hp == hp and not tree.Down, "bỏ đi thì thôi chặt")
b.goto(at + V3.new(-5, 0, 0)); E.run(0.2); press(b, tree.Prompt); E.run(1.2); a.goto(at + V3.new(5, 0, 0)); E.run(0.2); press(a, tree.Prompt)
local wa, wb, xa = has(a, "oakwood"), has(b, "oakwood"), data(a).Jobs.wood
E.run(15, nil, function() return tree.Down end); E.run(1)
check(tree.Down and tree.Part:GetAttribute("Down") == true and typeof(tree.Part:GetAttribute("Fall")) == "Vector3", "cây đổ")
check(has(a, "oakwood") >= wa + 2 and has(b, "oakwood") >= wb + 2, "hai người góp sức đều có gỗ"); check(data(a).Jobs.wood == xa + G.Xp[1] and data(a).Counters.Chopped == 1, "kinh nghiệm nghề, bộ đếm")
press(a, tree.Prompt); E.run(2); check(has(a, "oakwood") <= wa + 5, "cây đã đổ không chặt thêm được")
check(tree.Part.Parent == nil and #nodes("tree", "meadow") == G.Trees - 1, "cây biến mất"); E.run(G.TreeDelay[2] + 3); check(#nodes("tree", "meadow") == G.Trees, "cây mọc lại")
check(select(1, a.call("GatherStop")) == true, "GatherStop")

-- ===== Hầm mỏ =====
local mine = WS.Points.mines.meadow
a.goto(mine.Door.Position + V3.new(200, 0, 0)); E.run(0.2); E.asServer(GS.enter, a.player, "meadow"); E.run(1); check(not G.caveAt(a.root().Position), "đứng xa cửa hầm thì không vào được")
local function enter(who, id) local m = WS.Points.mines[id]; who.goto(m.Front.Position + V3.new(0, 2, 0)); E.run(0.3); for _, x in m.Door:GetDescendants() do if D[x].class == "ProximityPrompt" then press(who, x) end end; E.run(2.5); return G.caveAt(who.root().Position) end
for _, zone in Zones.List do check(enter(a, zone.Id) == zone.Id, "vào hầm " .. zone.Id); E.run(1); check(G.caveAt(a.root().Position) == zone.Id, "đứng vững trong hầm " .. zone.Id) end
check(enter(a, "volcano") == "volcano", "vào hầm núi lửa"); set(a, { "Tools", "mine" }, 5)
local seen = {}
for i = 1, 6 do
	local rock = nodes("rock", "volcano")[1]; a.goto(rock.Part.Position + V3.new(4, 1, 0)); E.run(0.2); local n = has(a, rock.Item); press(a, rock.Prompt); E.run(20, nil, function() return rock.Down end); E.run(0.8)
	check(rock.Down and has(a, rock.Item) > n, "đập vỡ " .. rock.Item); seen[rock.Item] = true; check(rock.Item == "obsidian" or rock.Item == "ore_volcano" or rock.Item == "gem_volcano", "đúng quặng của vùng")
end
check(data(a).Counters.Mined == 6 and data(a).Jobs.mine > 0, "bộ đếm đào đá")
do local exit = WS.Points.mines.volcano; a.goto(exit.Entry.Position); E.run(0.3); a.goto(exit.Exit.Position + V3.new(0, 0, 3)); E.run(0.2); E.asServer(GS.leave, a.player, "volcano"); E.run(2); check(dist(a.root().Position, exit.Front.Position) < 12 and a.root().Position.Y < 280, "ra khỏi hầm về đúng cửa") end
E.asServer(GS.leave, a.player, "volcano"); E.run(1); check(a.root().Position.Y < 280, "không ở trong hầm thì nút ra không làm gì")
-- chết trong hầm: hồi sinh ở đảo đó. AFK: quay lại đúng chỗ. Dịch chuyển, PvP
enter(a, "desert"); a.hum().Health = 0; E.run(9); do local p = a.root() and a.root().Position; check(p and p.Y < 280 and T.WM.landAt(p.X, p.Z) == "desert", `chết trong hầm thì hồi sinh trên đảo đó ({p and T.WM.landAt(p.X, p.Z)})`) end
tough(a); enter(a, "desert"); check((a.call("AfkToggle")), "bật AFK trong hầm"); E.run(3); local rock = nodes("rock", "desert")[1]; press(a, rock.Prompt); E.run(1.5); check(rock.Hp == rock.Max, "đang AFK thì không đào"); a.call("AfkToggle"); E.run(3); check(G.caveAt(a.root().Position) == "desert", "tắt AFK thì về lại hầm")
set(a, { "Checkpoints", "meadow" }, true); a.call("Travel", "meadow"); E.run(4); check(a.root().Position.Y < 280 or G.caveAt(a.root().Position) == "desert", "dịch chuyển từ hầm không kẹt")
local PV = T.svc("PvpService"); enter(a, "snow"); enter(b, "snow"); tough(a); tough(b); a.player:SetAttribute("Pvp", true); b.player:SetAttribute("Pvp", true)
do local got; E.asServer(function() got = PV.canHurt(a.player, b.player) end); check(got == false, "trong hầm không bị đánh PvP"); a.player:SetAttribute("Pvp", false); b.player:SetAttribute("Pvp", false) end
do -- vào hầm rồi thoát game, vào lại
	local c = T.bot("Chi"); enter(c, "forest"); E.leave(c.player); E.run(2); local c2 = T.bot("Chi"); E.run(2); check(c2.root() and c2.root().Position.Y < 280, "thoát trong hầm, vào lại đứng trong thế giới"); E.leave(c2.player); E.run(1)
end

-- ===== Dụng cụ =====
for _, bad in { 5, "sword", {}, 0 / 0, true } do check(not a.call("UpgradeTool", bad), "mã nghề sai bị từ chối") end; check(not a.call("UpgradeTool"), "thiếu mã nghề bị từ chối")
set(b, { "Jobs", "wood" }, 0); set(b, "Coins", 1e9); set(b, "Items", { oakwood = 500, roughstone = 500 }); check(not b.call("UpgradeTool", "wood"), "chưa đủ cấp nghề"); check(data(b).Coins == 1e9, "không mất tiền")
set(b, { "Jobs", "wood" }, 5000); local need = G.Tiers[2].Cost; set(b, "Coins", need.Coins - 1); check(not b.call("UpgradeTool", "wood"), "thiếu vàng"); set(b, "Coins", need.Coins); set(b, { "Items", "roughstone" }, 1); check(not b.call("UpgradeTool", "wood") and data(b).Coins == need.Coins, "thiếu đá")
set(b, { "Items", "roughstone" }, 500); check((b.call("UpgradeTool", "wood")), "nâng rìu"); check(data(b).Tools.wood == 2 and data(b).Coins == 0 and has(b, "oakwood") == 500 - need.Items.oakwood, "trừ đúng giá")
do local got = {}; for tier = 2, #G.Tiers do local def = G.Tiers[tier]; set(b, "Coins", def.Cost.Coins); set(b, { "Jobs", "mine" }, 1e6); for id, n in def.Cost.Items do set(b, { "Items", id }, n) end; got[tier] = b.call("UpgradeTool", "mine") end; check(got[6] == true and data(b).Tools.mine == 6 and not b.call("UpgradeTool", "mine"), "lên hết 6 bậc rồi dừng") end
check(G.level(1e9) == G.MaxLevel and select(3, G.level(1e9)) == 0, "cấp nghề có trần"); check(G.swingTime(30) > 0.5, "vung nhanh nhất vẫn trên 0,5 giây")

-- ===== Câu cá =====
local function water(zone) -- chỗ đứng trên bờ và chỗ ném
	for r = 0, 640, 6 do for k = 0, 40 do
		local x, z = zone.Center.X + math.cos(k / 41 * 6.28) * r, zone.Center.Y + math.sin(k / 41 * 6.28) * r
		if G.water(x, z) and select(2, G.water(x, z)) then
			for q = 0, 11 do local sx, sz = x + math.cos(q) * 14, z + math.sin(q) * 14; if T.WM.landAt(sx, sz) == zone.Id and not T.WM.waterAt(sx, sz) and T.WM.height(sx, sz) > 1 and T.WM.height(sx, sz) < 20 then return V3.new(sx, T.WM.height(sx, sz) + 3, sz), V3.new(x, 0, z) end end
		end
	end end
end
for _, zone in Zones.List do check(water(zone) ~= nil, zone.Id .. ": có chỗ câu") end
local stand, spot = water(Zones.ById.meadow)
b.goto(stand); E.run(0.3)
for _, bad in { { 0 / 0, 0 }, { spot.X, 0 / 0 }, { math.huge, spot.Z }, { "x", {} }, {}, { spot.X + 300, spot.Z }, { stand.X, stand.Z }, { 0, 0 } } do check(not b.call("FishCast", bad[1], bad[2]), "ném sai chỗ bị từ chối"); check(FS.Casts[b.player] == nil, "không có phao") end
check(not b.call("FishPull", 1), "chưa ném mà kéo"); check((b.call("FishCast", spot.X, spot.Z)), "ném phao"); check(not b.call("FishCast", spot.X, spot.Z), "không ném hai phao")
do local ok, r = b.call("FishPull"); check(ok and r.State == "scared", "kéo khi chưa cắn: cá sợ"); check(not b.call("FishCast", spot.X, spot.Z), "phải nghỉ sau khi làm cá sợ"); E.run(G.Fishing.Scared + 0.2) end
b.call("FishCast", spot.X, spot.Z); b.goto(stand + V3.new(20, 2, 0)); E.run(0.5); check(FS.Casts[b.player] == nil, "đi khỏi chỗ thì thu cần"); b.goto(stand); E.run(1.5)
b.call("FishCast", spot.X, spot.Z); E.run(12); check(FS.Casts[b.player] == nil and data(b).Counters.Fished == 0, "bỏ mặc thì cá đi mất")
-- câu đúng luật
local function round(rarity, how)
	E.run(3.2); local ok = b.call("FishCast", spot.X, spot.Z); if not ok then return "không ném được" end
	local line = FS.Casts[b.player]; if rarity then for _, d in G.Fish do if d.Rarity == rarity and d.Zone == "meadow" then line.Fish = d end end end
	E.run(12, nil, function() return line.Stage == "bite" end)
	local _, r = b.call("FishPull"); local n = 0
	while r and r.State == "pull" and n < 9 do n += 1
		local began, t = E.now, nil; for i = 0, 400 do local q = i * 0.01; if q > 0.15 and math.abs(G.needle(q, r.Period) - r.Center) < r.Width * 0.3 then t = q; break end end
		if how == "miss" then E.run(0.4); local k = 0.3; while math.abs(G.needle(k, r.Period) - r.Center) < r.Width / 2 + 0.05 do k += 0.05 end; if k > 0.42 then E.run(k - 0.4) end; t = k elseif how == "nan" then t = 0 / 0; E.run(0.2); local good = b.call("FishPull", t); check(not good, "NaN bị từ chối"); how = nil; continue elseif how == "cheat" then t = t + 4 elseif how == "stale" then E.run(t + 1.2) elseif how == "skip" then E.run(8); return FS.Casts[b.player] == nil and "gone" or "stuck" else E.run(t) end
		_, r = b.call("FishPull", t); _ = began
	end
	return r and r.State, r, n
end
for rarity, info in G.Fishing.Rarity do local s, r, n = round(rarity); check(s == "caught" and n == info.Pulls, `câu {rarity}: {s} sau {n} lần kéo`); if s == "caught" then local def = G.FishById[r.Id]; check(has(b, r.Id) >= 1 and r.Size >= def.Size[1] and r.Size <= def.Size[2] and r.New and data(b).Fish[r.Id].Best == r.Size, "ghi sổ cá " .. r.Id) end end
check(round("Common", "miss") == "escaped", "kéo trượt hai lần thì cá thoát"); check(round("Common", "cheat") == "escaped", "báo giờ chạy trước thì trượt"); check(round("Common", "stale") == "escaped", "báo giờ cũ quá độ trễ thì trượt"); check(round("Rare", "skip") == "gone", "không kéo thì cá đi mất"); round("Common", "nan")
do -- bấm bừa đều đặn (tự bấm) lời ít hơn hẳn người câu thật
	local got0, t0 = data(b).Counters.Fished, E.now; while E.now - t0 < 120 do if FS.Casts[b.player] then b.call("FishPull", 0.4) else b.call("FishCast", spot.X, spot.Z) end; E.run(0.45) end
	local auto = data(b).Counters.Fished - got0; print("tự bấm 2 phút được", auto, "con"); check(auto <= 2, "tự bấm liên tục gần như không được cá")
end
do local n = { lake = 0, all = 0 }; for _ = 1, 3000 do local d = FS.roll("lake", "volcano", 1, 1); n.all += 1; if d.Zone == "lake" then n.lake += 1 end; n[d.Rarity] = (n[d.Rarity] or 0) + 1 end; check(math.abs(n.lake / n.all - G.Fishing.LakeChance) < 0.05 and n.Common > n.Rare and n.Rare > n.Epic and n.Epic > n.Legendary, "tỉ lệ cá")
	local hi = 0; for _ = 1, 3000 do if FS.roll("pond", "volcano", 30, 5).Rarity == "Legendary" then hi += 1 end end; check(hi > n.Legendary, "cần tốt, cấp cao gặp cá hiếm nhiều hơn") end
-- bán, ăn
for _, bad in { 5, "oakwood", {}, 0 / 0 } do check(not b.call("SellFish", bad), "bán thứ không phải cá bị từ chối") end
set(b, { "Items", "fish_carp" }, 3); b.goto(T.WM.ground(T.cfg("Zones").ById.meadow.Arena.X, T.cfg("Zones").ById.meadow.Arena.Y, 3)); check(not b.call("SellFish") and has(b, "fish_carp") == 3, "đứng xa người câu cá thì không bán được")
set(b, { "Jobs", "fish" }, 5000); set(b, "Coins", 1e9); for id, n in G.Tiers[2].Cost.Items do set(b, { "Items", id }, n) end; check(not b.call("UpgradeTool", "fish") and data(b).Tools.fish == 1, "đứng xa thì không mua được cần"); b.goto(E.workspace:GetAttribute("Guide_fish_meadow") + E.base.Vector3.new(4, 1, 0)); check((b.call("UpgradeTool", "fish")) and data(b).Tools.fish == 2, "đứng gần thì mua được cần")
set(b, { "Items", "fish_minnow" }, 2); local coins = data(b).Coins; check((b.call("SellFish", "fish_minnow")) and data(b).Coins == coins + 2 * G.fishValue(G.FishById.fish_minnow) and has(b, "fish_minnow") == 0 and has(b, "fish_carp") == 3, "bán một loài đúng giá")
check((b.call("UseItem", "fish_carp")) and has(b, "fish_carp") == 2 and next(data(b).Boosts) ~= nil, "ăn cá có hiệu ứng"); check((b.call("SellFish")) and has(b, "fish_carp") == 0, "bán hết"); check(not b.call("SellFish"), "hết cá thì không bán được")
for _, id in { "oakwood", "roughstone" } do check(not b.call("UseItem", id), "gỗ đá không dùng trực tiếp") end

-- ===== Rương ngẫu nhiên =====
local rules = Explore.Chests; local list = XS.Chests
check(#list == (rules.Land + rules.Wild) * #Zones.List, "số ô rương " .. #list)
for _, slot in list do check(slot.Part and slot.Part.Parent, "rương nào cũng đang có"); if slot.Part and not slot.Wild then local p = slot.Part.Position; check(T.WM.landAt(p.X, p.Z) == slot.Zone.Id and math.abs(p.Y - 2 - T.WM.height(p.X, p.Z)) < 1.5, "rương nằm trên đất đảo") end end
local slot; for _, s in list do if s.Zone.Id == "forest" and not s.Wild then slot = s end end
local part, old = slot.Part, slot.Part.Position; local prompt = part.Prompt; local ca, cb = data(a).Coins, data(b).Coins; local n0 = data(a).Counters.Chests
press(a, prompt); E.run(0.3); check(data(a).Coins == ca and slot.Part == part, "đứng xa không mở được rương")
a.goto(old + V3.new(3, 1, 0)); b.goto(old + V3.new(-3, 1, 0)); E.run(0.3); press(a, prompt); press(b, prompt); E.run(0.3)
check(data(a).Coins > ca and data(b).Coins == cb and data(a).Counters.Chests == n0 + 1, "người mở trước được, người sau không"); check(part:GetAttribute("Open") == true, "rương bật nắp"); E.run(3); check(part.Parent == nil and slot.Part == nil, "mở xong rương biến mất");
E.run(rules.Delay[2] + 3); check(slot.Part and slot.Part ~= part and (slot.Part.Position - old).Magnitude > 5, "rương khác hiện ra chỗ khác")
for _, s in list do local kind = s.Part and s.Part:GetAttribute("Kind"); check(not s.Part or kind == "wood" or kind == "silver" or kind == "gold", "loại rương " .. tostring(kind)) end

-- ===== Chế đồ cần gỗ và đá =====
for _, def in T.cfg("Weapons").List do if def.Craft then local c = Craft.weaponCost(def); check(c.Wood > 0 and c.Stone > 0, "vũ khí chế cần gỗ, đá: " .. def.Id) end end
T.synced(a, "gather"); T.synced(b, "gather")
for _, e in E.errors do print("LỖI", e) end; check(#E.errors == 0, "không có lỗi script"); T.done()

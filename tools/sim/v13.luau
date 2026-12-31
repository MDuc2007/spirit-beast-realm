-- Bản 13: người câu cá ở mọi bến và cửa hàng của họ, tracking đúng NPC chọn trong World Map, dấu ! vàng, thẻ và cảnh lên cấp, màn hình tải, trùm giữ máu khi người chơi gục
local T = require("./common"); local U = require("./uitools"); local E = T.E
local phone = require("@lune/process").args[1] == "phone"
T.boot({}); T.calm(); local D, check, V3 = E.D, T.check, E.base.Vector3; local WS = E.workspace
local DS, ES = T.svc("DataService"), T.svc("EnemyService"); T.svc("EventService").run = function() return true end
local a = U.client("An", { id = 777, touch = phone }); local M, G = a.mod("UI.Manager"), a.mod("Controllers.Guide"); local Folk, Enemies, Zones, Gat = T.cfg("Folk"), T.cfg("Enemies"), T.cfg("Zones"), T.cfg("Gather")
local function set(p, v) E.asServer(DS.set, a.player, p, v) end
local function client(f, ...) return E.asClient(a.player, f, ...) end
local function find(name, root) for _, b in U.buttons(root or M.Main) do if D[b].name == name then return b end end; return nil end
local flat = V3.new(1, 0, 1)
E.run(3); set("Level", 40); set("Coins", 1e9); E.run(0.3)
-- người câu cá: có ở mọi bến, trên mặt cầu, bấm Talk thì mở cửa hàng
local n = 0
for land in Folk.Anglers do local at = Folk.at(land, "fish"); check(at ~= nil and at.Y > T.WM.WaterLevel, "người câu cá ở " .. land); if at then n += 1; local near, _, d = Folk.angler(at + V3.new(5, 0, 5)); check(near == land and d < 8, "gần nhất đúng người " .. land) end end
check(n == #T.WM.Docks, "bến nào cũng có người: " .. n)
local at = Folk.at("meadow", "fish"); a.goto(at + V3.new(3, 2, 0)); E.run(1); local talk; for _, x in WS:GetDescendants() do if D[x].class == "ProximityPrompt" and D[x].props.ActionText == "Talk" and D[x].parent and D[D[x].parent].class ~= nil and x.Parent:IsA("BasePart") and (x.Parent.Position - at).Magnitude < 8 then talk = x end end
check(talk ~= nil, "có nút Talk"); if talk then E.fire(D[talk].signals.Triggered, nil, a.player); E.run(1); local w = M.Windows.Angler; check(w and w.IsOpen, "mở cửa hàng cá") end
-- mua cần, bán cá bằng nút
set("Jobs", { wood = 0, mine = 0, fish = 5000 }); for id, k in Gat.Tiers[2].Cost.Items do set({ "Items", id }, k) end; set({ "Items", "fish_carp" }, 3); set({ "Items", "fish_minnow" }, 1); E.run(0.5); local W = M.Windows.Angler.Root
U.click(find("BuyRod", W)); E.run(1); check(T.data(a).Tools.fish == 2, "bấm nút thì mua cần"); local c0 = T.data(a).Coins; U.click(find("SellAll", W)); E.run(1); check((T.data(a).Items.fish_carp or 0) == 0 and T.data(a).Coins > c0, "bấm nút thì bán hết cá"); client(M.close); E.run(0.5)
-- World Map: bấm tên ai thì bám đúng người đó
a.goto(T.WM.ground(Zones.ById.snow.Camp.X, Zones.ById.snow.Camp.Y, 3)); E.run(1)
for _, land in { "meadow", "desert", "hub" } do
	for i, who in Folk.of(land) do if i > 7 then break end; client(M.open, "Map", land); E.run(0.8); local b = find("Folk" .. i, M.Windows.Map.Root); check(b ~= nil and U.visible(b), `nút {who.Name}`); if b then U.click(b) end; E.run(0.8); local want, tr = Folk.at(land, who.Key), G.Track
		check(tr ~= nil and want ~= nil and ((tr.Point - want) * flat).Magnitude < 1.5 and tr.Name == who.Name, `{land}/{who.Name}: bám {tr and tr.Name} lệch {tr and want and ((tr.Point - want) * flat).Magnitude}`); client(M.close); client(G.track, nil); E.run(0.2) end
end
client(G.person, "meadow", "weapon"); local smith = Folk.at("meadow", "weapon"); a.goto(smith + V3.new(40, 3, 0)); E.run(1); check(G.Track ~= nil and G.Mark and ((G.Mark.Point - smith) * flat).Magnitude < 1.5, "đang bám thợ rèn"); a.goto(smith + V3.new(5, 3, 0)); E.run(1); check(G.Track == nil, "tới nơi thì thôi")
-- dấu ! vàng vẫn hiện khi tắt Guide
set("Quest", { Index = 5, Progress = 0 }); local camp = Zones.ById.meadow.Camp; a.goto(T.WM.ground(camp.X + 80, camp.Y, 3)); E.run(1.2); local sheet; for _, g in a.gui():GetChildren() do if D[g].name == "Tracker" then sheet = g.Sheet end end
check(G.Call ~= nil and U.visible(sheet.Quest), "dấu ! vàng hiện"); local was = G.Enabled; client(function() G.Enabled = false end); E.run(0.8); check(U.visible(sheet.Quest) and not U.visible(sheet.Dot), "tắt Guide vẫn còn dấu ! vàng"); client(function() G.Enabled = was end)
E.asServer(DS.set, a.player, "Quest", { Index = 5, Progress = 0, Taken = true }); E.run(1); check(G.Call == nil and not U.visible(sheet.Quest), "nhận rồi thì hết dấu")
-- lên cấp: thẻ trên màn hình và cảnh trong thế giới
local lane = M.Top.Lane; local function cards() local k, last = 0, nil; for _, x in lane:GetChildren() do if D[x].name == "LevelUp" then k += 1; last = x end end; return k, last end
E.run(8); local F = require("./common").mod("ReplicatedStorage.Shared.Formulas"); E.asServer(T.svc("ProgressService").addXp, a.player, F.xpForLevel(T.data(a).Level) - T.data(a).Xp + 1); E.run(1); local k, card = cards(); check(k == 1, "một thẻ lên cấp: " .. k)
if card then local num = card:FindFirstChild("Number", true); check(num and D[num].props.Text == tostring(T.data(a).Level), "số cấp mới: " .. tostring(num and D[num].props.Text)); local lp = 0; for _, x in card:GetDescendants() do if D[x].name == "Chip" then lp += 1 end end; check(lp >= 2, "có phần nhận được: " .. lp) end
for _ = 1, 3 do E.asServer(T.svc("ProgressService").addXp, a.player, F.xpForLevel(T.data(a).Level) + 1); E.run(0.4) end; k, card = cards(); check(k == 1, "lên liên tiếp vẫn một thẻ: " .. k); E.run(0.8); if card then local num = card:FindFirstChild("Number", true); check(num and D[num].props.Text == tostring(T.data(a).Level), "số chạy theo") end; E.run(6); check(cards() == 0, "thẻ tự đi")
-- cả chế độ mốc 10 cấp, người chơi khác, chết giữa chừng
local Ef, Px = a.mod("Controllers.Effects"), a.mod("Controllers.Pixels"); client(Ef.levelUp, a.player, 50); local peak = 0; for _ = 1, 12 do E.run(0.1); client(function() peak = math.max(peak, (Px.count())) end) end; print("khối cao nhất lúc lên cấp:", peak); check(peak > 20 and peak < 480, "số khối vừa phải: " .. peak); client(Ef.levelUp, a.player, 60); E.run(0.2); a.hum().Health = 0; E.run(9); check(#E.errors == 0, "chết giữa cảnh: không lỗi")
-- màn hình tải: hiện, có phần trăm, tắt hẳn
local done; client(function() done = a.mod("UI.Loading").show() end); E.run(1.5); local L = M.Top:FindFirstChild("Loading"); check(L ~= nil, "màn hình tải hiện"); local p = L and L:FindFirstChild("Percent", true); if p then local x = tonumber((D[p].props.Text:gsub("%%", ""))); check(x > 10 and x < 95, "phần trăm: " .. x); E.run(1); check(tonumber((D[p].props.Text:gsub("%%", ""))) > x, "chạy tiếp") end; client(function() done() end); E.run(2.5); check(M.Top:FindFirstChild("Loading") == nil, "tắt hẳn")
-- trùm: người chơi gục rồi quay lại thì máu còn nguyên, còn đánh được
local boss; for _, d in Enemies.List do if d.Boss and d.Zone == "meadow" then boss = d end end; local e; for _, x in ES.List do if x.Def == boss then e = x end end
if e then set("Level", 60); a.goto(e.Pos + V3.new(0, 3, 14)); E.run(8); E.asServer(ES.damage, e, a.player, e.MaxHp * 0.5); local hp = e.Hp; a.hum().Health = 0; E.run(20); check(not e.Dead and e.Hp <= hp and e.Hp > 0, `gục rồi trùm không hồi máu: {e.Hp / e.MaxHp}`); a.goto(e.Pos + V3.new(0, 3, 14)); E.run(3); check(e.Hp <= hp, "quay lại đánh tiếp"); E.asServer(ES.damage, e, a.player, e.MaxHp); E.run(1); check(e.Dead or e.Hp <= 0, "hạ được") else check(false, "không thấy trùm") end
for _, x in E.errors do print("LỖI", x) end; check(#E.errors == 0, "không có lỗi script"); T.done()

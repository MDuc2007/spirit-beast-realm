-- Checkpoint: mở khoá khi tới gần cổng, dịch chuyển, bảng Portals, chỉ đường tới cổng chưa mở, hồi sinh ở cổng, dữ liệu cũ
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process = require("@lune/process")
T.boot({ deferred = process.args[1] == "deferred" }); local DS, check = T.svc("DataService"), T.check
local C, WM, Z = T.cfg("Checkpoints"), T.WM, T.cfg("Zones")
local EV = T.svc("EventService"); EV.run = function() return true end
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function texts(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class:find("Text") and U.visible(x) then local t = D[x].props.Text; if t and t ~= "" then table.insert(out, tostring(t)) end end end; return out end
local function has(root, text) for _, t in texts(root) do if t:find(text, 1, true) then return true end end; return false end
local function errs(label) check(#E.errors == 0, "không lỗi script sau " .. label .. ": " .. tostring(E.errors[1] or "")) end
local function flat(p, x, z) return ((p.X - x) ^ 2 + (p.Z - z) ^ 2) ^ 0.5 end
local function near(b, id, r) local p = C.ById[id]; return flat(b.root().Position, p.Land.X, p.Land.Y) < (r or 10) end

-- 1. Danh sách
check(#C.List == #Z.List + 3 and C.Total == #C.List - 1, "thị trấn + mọi vùng + 2 ốc đảo: " .. #C.List)
for _, l in WM.Lands do local p = C.ById[l.Id]; check(p ~= nil, "đảo có cổng: " .. l.Id); if p then
	check(WM.landAt(p.X, p.Z) == l.Id and WM.landAt(p.Land.X, p.Land.Y) == l.Id, "cổng nằm trên đúng đảo " .. l.Id); local g = WM.land(p.X, p.Z)
	for i = 0, 7 do local a = i * math.pi / 4; check(math.abs(WM.land(p.X + math.cos(a) * 9, p.Z + math.sin(a) * 9) - g) <= 1, "nền cổng phẳng " .. l.Id) end; check(math.abs(WM.land(p.Land.X, p.Land.Y) - g) <= 1, "chỗ bước ra ngang nền " .. l.Id) end end
for _, z in Z.List do local p = C.ById[z.Id]; check(WM.offRoad(z, p.X, p.Z, 14), "cổng không đứng trên đường mòn " .. z.Id); check(WM.isSafe(p.X, p.Z) and WM.isSafe(p.Land.X, p.Land.Y), "cổng trong vùng an toàn " .. z.Id) end
local tagged = E.game:GetService("CollectionService"):GetTagged("Checkpoint"); check(#tagged == #C.List, "đủ cổng trong thế giới: " .. #tagged)

-- 2. Mở khoá khi tới gần
local a = U.client("An", { id = 901 }); local M = a.mod("UI.Manager"); local function client(f, ...) E.asClient(a.player, f, ...) end
E.run(3); check(C.count(T.data(a)) == 0, "người mới chưa có checkpoint nào"); check(T.data(a).Checkpoints.hub == true, "thị trấn mở sẵn")
local ok, why = a.call("Teleport", "meadow"); check(ok == false and tostring(why):find("checkpoint"), "chưa có checkpoint thì không tới được: " .. tostring(why))
for _, bad in { "zzz", 5, false, {} } do check(a.call("Teleport", bad) == false, "gói tin sai bị từ chối") end; check(a.call("Teleport", nil) == false, "gói tin rỗng bị từ chối")
local m = C.ById.meadow; a.goto(WM.ground(m.X + 40, m.Z, 3)); E.run(1.5); check(not T.data(a).Checkpoints.meadow, "đứng xa 40 stud thì chưa mở")
a.goto(V3.new(m.X, 320, m.Z)); E.run(1.2); check(not T.data(a).Checkpoints.meadow, "ở trên cao (phòng đấu) không tính")
local g0 = T.data(a).Gems; a.goto(WM.ground(m.X + 14, m.Z, 3)); E.run(1.5); check(T.data(a).Checkpoints.meadow == true, "tới gần thì mở"); check(T.data(a).Gems == g0 + C.Gems, "thưởng kim cương: " .. T.data(a).Gems - g0); check(a.events.Checkpoint == 1, "báo một lần")
check(has(M.Top, "portal unlocked") or has(a.gui(), "portal unlocked"), "biểu ngữ hiện"); E.run(3); check(T.data(a).Gems == g0 + C.Gems and a.events.Checkpoint == 1, "đứng lại không nhận thêm"); T.synced(a, "sau mở khoá"); errs("mở khoá")

-- 3. Cổng phát sáng theo người chơi
local Glow = E.workspace:FindFirstChild("PortalGlow"); check(Glow ~= nil, "có phần phát sáng của cổng")
if Glow then local lit = 0; for _, p in Glow:GetChildren() do if p.Material == E.Enum.Material.Neon and p.Transparency < 0.5 and flat(p.Position, m.X, m.Z) < 14 then lit += 1 end end; check(lit > 30, "cổng đồng cỏ sáng: " .. lit)
	local f = C.ById.forest; local dark = 0; for _, p in Glow:GetChildren() do if p.Material == E.Enum.Material.Neon and p.Transparency < 0.5 and flat(p.Position, f.X, f.Z) < 14 then dark += 1 end end; check(dark == 0, "cổng rừng còn tắt: " .. dark) end

-- 4. Dịch chuyển, thời gian chờ
check(a.call("Teleport", "hub"), "về thị trấn"); E.run(0.5); check(near(a, "hub"), "đứng trước cổng thị trấn"); check(a.call("Teleport", "meadow") == false, "phải chờ 3 giây"); E.run(3.1)
set(a, "Level", 1); check(a.call("Teleport", "meadow"), "tới đồng cỏ"); E.run(0.5); check(near(a, "meadow"), "đứng trước cổng đồng cỏ"); E.run(3.1)

-- 5. Bước vào cổng thì mở bảng
local cf = C.frame(m); a.goto((cf * E.base.CFrame.new(0, 3, 0)).Position); E.run(1); check(M.Current == M.Windows.Portal, "bước vào cổng mở bảng Portals"); E.run(1); local W = M.Windows.Portal.Root
check(has(W, "Checkpoints 1/" .. C.Total), "ghi số checkpoint"); check(has(W, "You are here"), "ghi đảo đang đứng"); for _, p in C.List do check(has(W, p.Name), "có thẻ " .. p.Name) end
client(M.close); E.run(1.5); check(M.Current == nil, "đóng rồi thì không tự mở lại khi còn đứng trong cổng"); a.goto(WM.ground(m.X, m.Z + 30, 3)); E.run(0.5); a.goto((cf * E.base.CFrame.new(0, 3, 0)).Position); E.run(0.6); check(M.Current == M.Windows.Portal, "ra rồi vào lại thì mở")
local function go(id) for _, n in { "Place", "Go" } do for _, b in U.buttons(W) do if D[b].name == n and (n == "Go" or b:GetAttribute("Place") == id) then local text = U.label(b); U.click(b); if n == "Go" then return text end; text = nil; E.run(0.3); for _, g in U.buttons(W) do if D[g].name == "Go" then text = U.label(g); U.click(g); return text end end end end end; return nil end
E.run(3); check(go("hub") ~= nil, "bấm thẻ thị trấn"); E.run(2.5); check(near(a, "hub"), "đi bằng bảng tới thị trấn"); check(M.Current == nil, "bảng đóng lại"); local left = 0; for _, x in M.Top:GetChildren() do if D[x].name == "Travel" then left += 1 end end; check(left == 0, "màn phủ đã gỡ"); errs("bảng cổng")

-- 6. Cổng chưa mở: chỉ đường
local Guide = a.mod("Controllers.Guide"); client(function() M.open("Portal") end); E.run(1); local label = go("volcano"); check(label and label:find("Show the way") ~= nil, "nút chỉ đường: " .. tostring(label)); E.run(1)
check(M.Current == nil and Guide.Track and Guide.Track.Checkpoint == "volcano", "đang theo dấu cổng núi lửa"); check(Guide.Distance and Guide.Distance > 1000, "biết quãng đường: " .. tostring(Guide.Distance)); check(has(M.Hud, "Flame Volcano"), "HUD ghi tên đảo cần tới"); check(near(a, "hub"), "không bị dịch chuyển")
local v = C.ById.volcano; a.goto(WM.ground(v.Land.X, v.Land.Y, 3)); E.run(1.5); check(T.data(a).Checkpoints.volcano, "tới nơi thì mở"); check(Guide.Track == nil, "tự thôi theo dấu"); errs("chỉ đường")

-- 7. Bản đồ và tin sự kiện dùng chung luật
client(function() M.open("Map") end); E.run(1); local map = M.Windows.Map.Root; check(has(map, "Teleport"), "bản đồ: đồng cỏ đã mở"); check(has(map, "Smuggler's Cove") and has(map, "Frostbite Hollow"), "bản đồ có 2 đảo nhỏ")
for _, b in U.buttons(map) do if has(b, "Ancient Forest") then U.click(b) end end; E.run(0.5); check(has(map, "Find the portal"), "bản đồ: rừng chưa mở"); for _, b in U.buttons(map) do if U.label(b):find("Find the portal") then U.click(b) end end; E.run(1); check(Guide.Track and Guide.Track.Checkpoint == "forest", "bản đồ chỉ đường tới cổng rừng"); client(Guide.track, nil)
for _, id in { "cove", "frost" } do client(function() M.open("Map") end); E.run(0.6); for _, b in U.buttons(map) do if has(b, C.ById[id].Name) then U.click(b) end end; E.run(0.5); check(has(map, "Good fishing here"), "thông tin đảo " .. id); client(M.close); E.run(0.5) end
errs("bản đồ")

-- 8. Hồi sinh ở cổng của đảo
for _, id in { "cove", "frost" } do local p = C.ById[id]; set(a, { "Checkpoints", id }, true); a.goto(WM.ground(p.X + 34, p.Z - 6, 3)); E.run(0.6); a.hum().Health = 0; E.run(8); check(a.hum() and a.hum().Health > 0 and near(a, id, 14), "gục ở " .. id .. " hồi sinh ở cổng") end
local f = C.ById.forest; a.goto(WM.ground(f.X + 60, f.Z, 3)); E.run(0.6); check(not T.data(a).Checkpoints.forest, "rừng chưa mở"); a.hum().Health = 0; E.run(8); local yd = T.cfg("Markets").ById.forest.Yard; check((a.root().Position.X - yd.X) ^ 2 + (a.root().Position.Z - yd.Y) ^ 2 < 8 ^ 2, "chưa có checkpoint vẫn hồi sinh ở khu trứng của đảo"); errs("hồi sinh")

-- 9. Dữ liệu cũ: mở sẵn đảo đã tới
E.leave(a.player); E.run(1)
local old = T.bot("Cu", { id = 902 }); E.run(1); set(old, "Checkpoints", {}); set(old, "Discovered", { oasis = true }); set(old, "Chests", { snow2 = 5, crystal5 = 5 }); set(old, "Quest", { Index = 4, Progress = 0 }); E.run(1); E.leave(old.player); E.run(3)
local back = T.bot("Cu", { id = 902 }); E.run(1); local c = T.data(back).Checkpoints; local Q, En = T.cfg("Quests").Main, T.cfg("Enemies"); local done = {}; for i = 1, 3 do local q = Q[i]; local z = if q.Type == "killzone" then q.Target elseif q.Type == "kill" then En.ById[q.Target].Zone else nil; if z then done[z] = true end end
check(c.desert and c.snow and not c.volcano, "địa danh và rương đã mở thì có checkpoint"); check(not c.crystal, "rương ngoài khơi không tính"); check((c.meadow == true) == (done.meadow == true), "nhiệm vụ đã xong tính vào"); check(c.hub == true, "đã đánh dấu")
set(back, { "Discovered", "spire" }, true); E.run(1); E.leave(back.player); E.run(3); local again = T.bot("Cu", { id = 902 }); E.run(1); check(not T.data(again).Checkpoints.crystal and T.data(again).Checkpoints.desert, "chỉ xét một lần, checkpoint được lưu"); errs("dữ liệu cũ")
T.done()

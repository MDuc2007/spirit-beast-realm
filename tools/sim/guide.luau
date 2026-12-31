-- Dẫn đường: chấm đỏ bám mục tiêu (trên màn hình, ngoài màn hình, tới gần, né nút HUD), không còn vạch dưới đất, đường đi, đi thuyền, nút Guide nhớ lựa chọn
local T = require("./common")
local U = require("./uitools")
local E = T.E
local check, V3, D = T.check, E.base.Vector3, E.D
T.boot({}); T.calm()
local DS, ES, Zones, WS = T.svc("DataService"), T.svc("EnemyService"), T.cfg("Zones"), E.workspace
local a = U.client("An", { id = 777 })
local C = { Guide = a.mod("Controllers.Guide") }
local function server(f, ...) return E.asServer(f, ...) end
local function on(f) local out; E.asClient(a.player, function() out = table.pack(f()) end); return table.unpack(out, 1, out.n) end
local run = E.run
local function clearEnemies() server(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end
run(2)
on(function() C.Guide.Enabled = true end); clearEnemies(); server(function() DS.set(a.player, "Quest", { Index = 1, Progress = 0 }) end); a.goto(V3.new(0, 24, 60)); run(1)
local Guide, M, L = C.Guide, a.mod("UI.Manager"), require("./layout"); local UD, CF, V2 = E.base.UDim2, E.base.CFrame, E.base.Vector2
local cam = WS.CurrentCamera; cam.ViewportSize = V2.new(1280, 720)
local function dot() for _, g in a.gui():GetChildren() do if D[g].name == "Tracker" then return g.Sheet.Dot end end; return nil end
local function gem() return dot().Parent.Quest end
local function on2(name) local d = dot(); return d ~= nil and U.visible(d) and (name == nil or D[d[name]].props.Visible ~= false) end
local function at() local p = D[dot()].props.Position; return V2.new(p.X.Scale * cam.ViewportSize.X, p.Y.Scale * cam.ViewportSize.Y) end
local function text() return D[dot().Label].props.Text end
local function clean() for _, x in WS:GetChildren() do local n = D[x].name; if n == "Guide" or n == "GuidePin" or n == "RoomArrow" then return false end end; return true end
-- nhìn từ sau lưng nhân vật về phía một điểm (hoặc quay lưng lại với nó)
E.follow = nil; local function face(goal, away) local r = a.root().Position; local d = V3.new(goal.X - r.X, 0, goal.Z - r.Z); d = if d.Magnitude < 0.1 then V3.new(0, 0, -1) else d.Unit; if away then d = -d end; cam.CFrame = CF.lookAt(r - d * 16 + V3.new(0, 9, 0), r + d * 10 + V3.new(0, 2, 0)) end
local function pinned() return on2() end
on(function() Guide.track({ Id = "xa", Name = "X", Color = E.base.Color3.new(1, 1, 1), Icon = "target", Point = T.WM.ground(Zones.ById.meadow.Arena.X, Zones.ById.meadow.Arena.Y, 3) }) end); run(2.5)
local goal = Guide.Track.Point; face(goal); run(0.6)
check(clean(), "không còn vạch, ghim, mũi tên nào dưới đất"); check(pinned(), "chấm đỏ hiện"); check(#Guide.Path > 0, "có đường đi: " .. #Guide.Path)
-- trước mặt: nằm đúng chỗ mục tiêu chiếu lên màn hình, không có mũi nhọn, có quãng đường
local see = cam:WorldToViewportPoint(goal + V3.new(0, 12, 0)); check(math.abs(at().X - see.X) < 3 and see.Y - at().Y > 0 and see.Y - at().Y < 50 or on2("Chevron"), `chấm nằm trên mục tiêu: {at()} so với {see}`); check(text():match("^X  %d+m$") ~= nil, "chữ quãng đường: " .. text())
-- sau lưng: bám mép, có mũi nhọn, vẫn lọt trong màn hình
face(goal, true); run(1); local p = at(); check(on2("Chevron"), "sau lưng: có mũi nhọn"); check(p.X > 20 and p.X < 1260 and p.Y > 20 and p.Y < 700, "vẫn trong màn hình " .. tostring(p)); check(p.Y > 400, "ở sau lưng thì nằm nửa dưới")
-- quay một vòng: không lúc nào đè lên nút của HUD
local hud, bad, jump, last2 = {}, 0, 0, nil; E.inset = 58; E.dirty = true; E.layout(); for _, b in U.buttons(M.Hud) do local r = D[b].abs; if r and r.w > 3 then table.insert(hud, { b.Name, r.x, r.y, r.w, r.h }) end end
for i = 0, 71 do local r = a.root().Position; local g = i * math.pi / 36; local d = V3.new(math.cos(g), 0, math.sin(g)); cam.CFrame = CF.lookAt(r - d * 16 + V3.new(0, 9, 0), r + d * 10); run(0.5); local q = at(); for _, b in hud do if q.X > b[2] - 8 and q.X < b[2] + b[4] + 8 and q.Y > b[3] - 8 and q.Y < b[3] + b[5] + 8 then bad += 1; if bad < 3 then print("đè", b[1], q) end end end end
check(#hud > 6 and bad == 0, `quay một vòng không đè lên {#hud} nút: {bad}`)
-- tới gần: chấm thu nhỏ, hết chữ, có vòng dưới chân
local home = a.root().Position; a.goto(goal + V3.new(6, 3, 0)); face(goal); run(1.5); check(WS:FindFirstChild("TrackRing") ~= nil, "gần: vòng dưới chân"); check(text() == "", "gần: hết chữ"); check(D[dot():FindFirstChildOfClass("UIScale")].props.Scale < 0.75, "gần: chấm nhỏ lại")
a.goto(goal + V3.new(34, 3, 0)); face(goal); run(1.5); check(WS:FindFirstChild("TrackRing") == nil, "đi ra thì hết vòng"); check(text():find("^X  %d+m$") ~= nil, "hơi xa: có tên " .. text()); a.goto(home); face(goal); run(1.5)
-- bám theo quái đang chạy, không giật
local beast = server(function() ES.spawn(T.cfg("Enemies").ById.slime or T.cfg("Enemies").List[1], home + V3.new(30, 0, 0)) end); run(1); on(function() M.open("Quests") end); run(0.6); check(not on2(), "mở cửa sổ thì chấm ẩn"); on(function() M.close() end); run(0.6); check(on2(), "đóng cửa sổ thì chấm hiện lại"); clearEnemies(); run(0.5)
-- đi theo đường thì điểm đã qua được bỏ, không nhắc
local last = Guide.Path[#Guide.Path]; for _ = 1, 40 do local p = Guide.Path[1]; if not p then break end; local q = a.root().Position; local v = V3.new(p.X - q.X, 0, p.Z - q.Z); if v.Magnitude > 1 then local n = q + v.Unit * math.min(12, v.Magnitude); a.goto(T.WM.ground(n.X, n.Z, 3)) end; run(0.5) end
check((Guide.Path[#Guide.Path] - last).Magnitude < 1, "đích giữ nguyên"); check(Guide.Distance and Guide.Distance < 900, "đang tới gần: " .. tostring(Guide.Distance))
on(Guide.toggle); run(1); check(clean() and not pinned(), "tắt Guide: không còn gì trong thế giới"); check(T.data(a).Settings.Guide == false, "nhớ là đã tắt"); on(Guide.toggle); run(1); check(pinned() and T.data(a).Settings.Guide == true, "bật lại"); on(function() Guide.track(nil) end); run(1); 
-- quái: giữ một con cho tới khi có con gần hẳn
local En = a.mod("Controllers.EnemyRenderer"); local function fake(x) return { Def = { Id = "z" }, CFrame = E.base.CFrame.new(x, 0, 0), Dying = false } end
local real = En.List; local p, q = fake(100), fake(90); En.List = { p, q }; local yes = function() return true end
check(En.viewOf(V3.new(0, 0, 0), yes) == q and En.viewOf(V3.new(0, 0, 0), yes, p) == p, "giữ con đang nhắm"); q.CFrame = E.base.CFrame.new(20, 0, 0); check(En.viewOf(V3.new(0, 0, 0), yes, p) == q, "có con gần hẳn thì đổi"); q.Dying = true; check(En.viewOf(V3.new(0, 0, 0), yes, q) == p, "con đang nhắm chết thì đổi"); En.List = real
-- vùng xa: đường bộ dẫn thẳng tới đích, không xuống hồ
a.goto(T.WM.ground(Zones.ById.meadow.Camp.X, Zones.ById.meadow.Camp.Y, 3)); on(function() C.Guide.track({ Id = "xa", Name = "X", Color = E.base.Color3.new(1, 1, 1), Icon = "target", Point = T.WM.ground(Zones.ById.volcano.Arena.X, Zones.ById.volcano.Arena.Y, 3) }) end); run(6)
local arena = Zones.ById.volcano.Arena; local tip = C.Guide.Path[#C.Guide.Path]; check(tip ~= nil and (V2.new(tip.X, tip.Z) - arena).Magnitude < 40, "đích ở vùng xa: đường bộ tới nơi " .. tostring(tip))
local wet = 0; for i = 2, #C.Guide.Path do local p, q = C.Guide.Path[i - 1], C.Guide.Path[i]; for t = 0, 1, 0.05 do local w = p:Lerp(q, t); if T.WM.lakeShore(w.X, w.Z) < 0 then wet += 1 end end end; check(wet == 0, "không băng qua hồ: " .. wet); on(function() C.Guide.track(nil) end); run(1)
-- nhiệm vụ: NPC, quái, trùm. NPC thì chấm nằm trên bong bóng hội thoại; quái thì theo sát từng bước
server(function() DS.set(a.player, "Quest", { Index = 5, Progress = 0 }) end); a.goto(T.WM.ground(Zones.ById.meadow.Camp.X + 40, Zones.ById.meadow.Camp.Y, 3)); run(1.2); local npc = WS:GetAttribute("Guide_npc_meadow"); check(Guide.Mark and ((Guide.Mark.Point - npc) * V3.new(1, 0, 1)).Magnitude < 1 and Guide.Mark.Name == "Captain Rowan", "chấm trên đầu NPC " .. tostring(Guide.Mark and Guide.Mark.Name)); face(npc); run(0.6); local n = cam:WorldToViewportPoint(npc + V3.new(0, 9.4, 0)); local gold = gem(); check(U.visible(gold) and not on2(), "NPC giao nhiệm vụ: dấu ! vàng thay chấm đỏ"); check(D[gold].props.Position.Y.Scale * cam.ViewportSize.Y < n.Y, "dấu vàng cao hơn bong bóng")
server(function() DS.set(a.player, "Quest", { Index = 4, Progress = 0, Taken = true }) end); a.goto(T.WM.ground(Zones.ById.meadow.Center.X, Zones.ById.meadow.Center.Y, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; run(1); server(function() local q = a.root().Position; for i = 0, 2 do ES.spawn(T.cfg("Enemies").ById.slime, q + V3.new(30 + i * 12, -3, 8 - i * 14), { FloorY = q.Y - 3 }) end end); face(a.root().Position + V3.new(30, 0, 0)); run(2); local v = Guide.Mark and Guide.Mark.View; check(v ~= nil, "chấm bám con quái gần nhất")
if v then local worst = 0; for _ = 1, 40 do E.step(1 / 60); local view = Guide.Mark and Guide.Mark.View; if view then face(view.CFrame.Position); E.step(1 / 60); view = Guide.Mark.View; local q = view and cam:WorldToViewportPoint(view.CFrame.Position + V3.new(0, Guide.Mark.Lift, 0)); if q and not on2("Chevron") then worst = math.max(worst, (at() - V2.new(q.X, q.Y)).Magnitude) end end end; check(worst < 60, "chấm theo sát quái, lệch nhiều nhất " .. worst) end
check(#E.errors + #E.warns == 0, "không lỗi: " .. tostring(E.errors[1] or E.warns[1])); T.done(); require("@lune/process").exit(0)

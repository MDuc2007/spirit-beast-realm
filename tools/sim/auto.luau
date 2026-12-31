-- Nút AUTO: tìm quái, né đòn, không tự uống thuốc, gỡ kẹt, quay lại sau khi chết, nhường người chơi tự lái và tự ngắm, đi hết một dungeon
local T = require("./common"); local U = require("./uitools"); local E = T.E
local args = require("@lune/process").args; local part = args[1] or "field"
T.boot({ dt = 1 / 30 }); local D, En, check, V3 = E.D, E.Enum, T.check, E.base.Vector3
local DS, PS, ES = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"); local Enemies = T.cfg("Enemies"); T.svc("EventService").run = function() return true end
local function clear() E.asServer(function() for _, e in table.clone(ES.List) do e.Respawn = nil; ES.remove(e) end end) end
local a = U.client("An", { id = 777 }); local C, A, R = a.mod("Controllers.Combat"), a.mod("Controllers.AutoFight"), a.mod("Controllers.Reticle")
local function set(path, v) E.asServer(DS.set, a.player, path, v) end
local function on(v) E.asClient(a.player, function() C.setAuto(v) end) end
set("Level", 40); set("Stats", { Power = 80, Vitality = 60, Agility = 0, Luck = 0 }); set("Weapon", "katana"); set({ "Items", "hppotion" }, 5); E.asServer(PS.refresh, a.player); E.run(0.5)
local home = T.WM.ground(T.cfg("Zones").ById.meadow.Center.X, T.cfg("Zones").ById.meadow.Center.Y, 3)
local function put(x, z, def, hp) local made; E.asServer(function() made = ES.spawn(def or Enemies.ByZone.meadow[1], home + V3.new(x, -3, z), { FloorY = home.Y - 3 }); made.Respawn = nil; if hp then made.BaseHp, made.MaxHp, made.Hp = hp, hp, hp; made.Part:SetAttribute("MaxHp", hp); made.Part:SetAttribute("Hp", hp) end end); return made end
local function away(e) return ((a.root().Position - e.Pos) * V3.new(1, 0, 1)).Magnitude end
local function errs(label) if #E.errors + #E.warns > 0 then print(`-- {label}: {#E.errors} lỗi {#E.warns} cảnh báo`) end end
if part == "field" then
	-- phần này chỉ thử đánh: coi như đã nhận đủ nhiệm vụ và không có chỗ nào phải đi (đi nhận nhiệm vụ: auto quest)
	set("Quest", { Index = 20, Progress = 0, Taken = true }); set("Bounty", { Target = "slime", Count = 240, Progress = 0 }); set({ "Checkpoints", "meadow" }, true); a.mod("Controllers.Guide").nest = function() return nil end
	clear(); a.goto(home); E.run(0.5); on(true); check(C.Sprinting, "bật AUTO thì chạy nhanh"); E.run(1); check(A.Doing == "No monsters here", "không có quái thì báo: " .. A.Doing)
	local far = put(200, 0); E.run(1); check(A.Doing == "Searching" or A.Doing == "Chasing", "quái ở xa 200 vẫn đi tìm: " .. A.Doing); E.run(12); check(far.Dead, "tới nơi và hạ")
	-- né vòng báo đòn
	local big = put(208, 0, nil, 1e9); E.run(4); check(A.Doing == "Fighting" or A.Doing == "Dodging", "đang đánh: " .. A.Doing); local at = a.root().Position; big.StunUntil = 1e9
	E.asServer(T.mod("ReplicatedStorage.Shared.Net").fireAll, "Telegraph", at, 14, 1.4, E.base.Color3.new(1, 0, 0)); E.run(1.3); check(((a.root().Position - at) * V3.new(1, 0, 1)).Magnitude > 14, "chạy ra khỏi vòng báo đòn"); E.run(3); check(A.Doing == "Fighting", "xong thì quay lại đánh: " .. A.Doing)
	-- máu thấp: không đụng tới bình máu, bấm tay thì vẫn uống được
	local n = T.data(a).Items.hppotion; for _, k in { 0.45, 0.3, 0.15 } do a.hum().Health = a.hum().MaxHealth * k; E.run(1.2) end; check(T.data(a).Items.hppotion == n, "AUTO không tự uống thuốc"); a.hum().Health = a.hum().MaxHealth * 0.3; a.call("UseItem", "hppotion"); E.run(0.3); check(T.data(a).Items.hppotion == n - 1 and a.hum().Health > a.hum().MaxHealth * 0.5, "tự bấm thì uống"); a.hum().Health = a.hum().MaxHealth
	-- đang tự ngắm chiêu thì AUTO không chen
	E.run(8); local hp = big.Hp; C.Aiming = { Slot = 1, Skill = C.ready(1) or T.cfg("Skills").forHero(T.data(a).Hero)[1], At = E.now }; local ready = C.ready; C.ready = function() return nil end; E.run(0.6); C.Aiming = nil; C.ready = ready
	-- người chơi tự lái: không tự chạy, vẫn đánh quái trong tầm
	local steering = C.steering; C.steering = function() return true end; E.run(0.5); local p0, h0 = a.root().Position, big.Hp; E.run(3); check((a.root().Position - p0).Magnitude < 12, "tự lái thì AUTO không kéo đi"); check(big.Hp < h0, "vẫn đánh quái trong tầm"); C.steering = steering
	-- kẹt: nhảy, tìm đường vòng, rồi bỏ con đó
	E.asServer(function() ES.remove(big) end); E.run(0.3); local wall, easy = put(150, 0), put(262, 0); wall.StunUntil, easy.StunUntil = 1e9, 1e9; a.goto(home + V3.new(200, 0, 0)); local speed = a.hum().WalkSpeed; E.paths = 0; local jumped = false
	for _ = 1, 60 do a.hum().WalkSpeed = 0; if a.hum().Jump then jumped = true end; E.run(0.1) end; check(jumped, "kẹt thì nhảy"); check(E.paths > 0, "kẹt thì tìm đường vòng: " .. E.paths); a.hum().WalkSpeed = speed; E.run(12); check(wall.Dead or easy.Dead, "hết kẹt thì đánh tiếp")
	-- chết rồi hồi sinh: quay lại chỗ đang đánh
	clear(); local keep = put(200, 0, nil, 1e9); keep.StunUntil = 1e9; a.goto(home + V3.new(190, 0, 0)); E.run(3); check(A.Doing == "Fighting", "đánh trước khi chết: " .. A.Doing); E.asServer(function() ES.remove(keep) end); a.hum().Health = 0; E.run(8); local d0 = (a.root().Position - home).Magnitude; print("hồi sinh cách chỗ cũ", math.floor(d0), A.Doing, a.root().Position - home)
	E.run(1); check(A.Doing == "Going back" or d0 > 900 or (a.root().Position - home - V3.new(190, 0, 0)).Magnitude < 45, "quay lại chỗ cũ: " .. A.Doing)
	-- trùm: mạnh hơn nhiều thì không tự lao vào, đứng cạnh rồi bật thì đánh
	on(false); E.run(0.3); clear(); check(not C.Sprinting and A.Doing == "", "tắt AUTO thì thôi chạy nhanh"); local king = put(60, 0, Enemies.ById.voidlord, 1e12); king.StunUntil = 1e9; a.goto(home); E.run(0.5); on(true); E.run(3); check(away(king) > 50, "không tự lao vào trùm quá mạnh"); on(false); E.run(0.3); a.goto(home + V3.new(30, 0, 0)); E.run(0.3); on(true); E.run(4); check(king.Hp < 1e12, "đứng cạnh trùm rồi bật thì đánh trùm")
	on(false); E.run(0.3); local mark = E.workspace.Reticle:FindFirstChild("Mark"); check(mark ~= nil and mark.Position.Y < -400, "tắt thì cất vòng đánh dấu")
	-- không ngắm vào người chơi
	local b = T.bot("Binh"); for _, x in { a, b } do x.call("PvpToggle") end; clear(); a.goto(home); b.goto(home + V3.new(6, 0, 0)); b.hum().Health = b.hum().MaxHealth; on(true); E.run(4); check(b.hum().Health == b.hum().MaxHealth, "AUTO không đánh người chơi"); on(false)
elseif part == "quest" then
	-- có nhiệm vụ chờ nhận thì chạy tới NPC nhận, rồi đi tới chỗ quái; hết con săn thì nhận tiếp
	local Zones, Q = T.cfg("Zones"), T.cfg("Quests"); local W = E.workspace; local camp = Zones.ById.meadow.Camp; clear()
	local first; for i, q in Q.Main do if i > Q.Starters and q.By == "meadow" and q.Type == "kill" then first = i; break end end; first = first or 5
	set("Quest", { Index = first, Progress = 0 }); set("Level", 10); set({ "Checkpoints", "meadow" }, true); set("Bounty", { Count = 0, Progress = 0 }); a.goto(T.WM.ground(camp.X + 150, camp.Y + 40, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(0.5)
	E.asClient(a.player, function() a.mod("UI.Manager").open("Map") end); E.run(0.3); E.asClient(a.player, function() a.mod("UI.Manager").close() end)
	on(true); E.run(1); check(A.Doing == "Getting quest", "đi nhận nhiệm vụ: " .. A.Doing); local t0 = E.now; E.run(40, nil, function() return T.data(a).Quest.Taken == true end); check(T.data(a).Quest.Taken == true, "tới NPC và nhận: " .. math.floor(E.now - t0) .. "s")
	E.run(12, nil, function() return T.data(a).Bounty.Target ~= nil end); check(T.data(a).Bounty.Target ~= nil, "nhận luôn con săn: " .. tostring(T.data(a).Bounty.Target)); local want = Q.Main[first].Target; if Enemies.ById[want or ""] then check(T.data(a).Bounty.Target == want, "săn trùng nhiệm vụ") end
	E.run(3); local nest = a.mod("Controllers.Guide").nest(Enemies.ById[T.data(a).Bounty.Target]); local gap = nest and ((a.root().Position - nest) * V3.new(1, 0, 1)).Magnitude; check(A.Doing == "Going to quest" or A.Doing == "Fighting" or A.Doing == "Chasing" or A.Doing == "Searching" or A.Doing == "No monsters here" and gap ~= nil and gap < 42, `rồi tới chỗ quái: {A.Doing}, cách {gap}`)
	-- chưa đủ cấp: không đi
	on(false); local far; for i, q in Q.Main do if Zones.ById[q.By or ""] and Zones.ById[q.By].Level > 60 then far = i; break end end; set("Quest", { Index = far, Progress = 0 }); a.goto(T.WM.ground(camp.X + 60, camp.Y + 40, 3)); E.run(0.5); on(true); E.run(3); check(A.Doing ~= "Getting quest" and T.data(a).Quest.Taken ~= true, "chưa đủ cấp thì không đi nhận: " .. A.Doing)
	-- vừa huỷ thì không tự nhận lại, cũng không nhận lại con vừa huỷ săn
	on(false); set("Quest", { Index = first, Progress = 2, Taken = true }); set("Bounty", { Target = "slime", Count = 15, Progress = 1 }); E.run(0.3); check(a.call("DropQuest") and a.call("DropBounty"), "huỷ được cả hai"); a.goto(T.WM.ground(camp.X + 150, camp.Y + 40, 3)); on(true); E.run(25)
	check(T.data(a).Quest.Taken ~= true and T.data(a).Quest.Dropped == true, "AUTO không nhận lại nhiệm vụ vừa huỷ"); check(T.data(a).Bounty.Target ~= nil and T.data(a).Bounty.Target ~= "slime", "săn con khác: " .. tostring(T.data(a).Bounty.Target))
	-- tắt AUTO giữa đường thì đứng lại
	set("Quest", { Index = first, Progress = 0 }); a.goto(T.WM.ground(camp.X + 150, camp.Y + 40, 3)); on(false); E.run(0.3); on(true); E.run(2); check(A.Doing == "Getting quest", "lại đi nhận: " .. A.Doing); on(false); E.run(0.5); local p = a.root().Position; E.run(2); check((a.root().Position - p).Magnitude < 3 and A.Doing == "", "tắt AUTO thì đứng lại")
elseif part == "focus" then
	-- đang có nhiệm vụ: chỉ đánh quái của nhiệm vụ dù con khác ở sát hơn; hết nhiệm vụ, đang ở đảo hợp cấp thì đánh con nào cũng được
	clear(); a.mod("Controllers.Guide").nest = function() return nil end; set("Level", 12); E.asServer(PS.refresh, a.player); set({ "Checkpoints", "meadow" }, true)
	set("Quest", { Index = 5, Progress = 0, Taken = true }); set("Bounty", { Target = "bee", Count = 99, Progress = 0 }); a.goto(home)
	local slime, shroom, bee = put(-9, 0, Enemies.ById.slime, 1e9), put(60, 0, Enemies.ById.mushroom, 1e9), put(75, 10, Enemies.ById.bee, 1e9); for _, e in { slime, shroom, bee } do e.StunUntil = 1e9 end
	local aimed = {}; local ER = a.mod("Controllers.EnemyRenderer"); E.run(0.5); on(true); for _ = 1, 40 do E.run(0.25); a.hum().Health = a.hum().MaxHealth end
	check(shroom.Hp < 1e9 or bee.Hp < 1e9, "đánh quái nhiệm vụ"); check(slime.Hp == 1e9, "bỏ qua slime đứng sát: " .. (1e9 - slime.Hp)); on(false)
	local denied = false; set("Level", 8); set("Quest", { Index = 9, Progress = 0 }); set("Bounty", {}); set("Quest", { Index = 8, Progress = 0, Dropped = true }); E.asServer(function() ES.remove(shroom); ES.remove(bee) end); local Net; E.asClient(a.player, function() Net = E.require(E.clientCtx[a.player], E.find("ReplicatedStorage.Shared.Net")) end); a.goto(home); E.run(0.5); local call = Net.call; Net.call = function(name, ...) if name == "TakeHunt" then denied = true; return false, "" end; return call(name, ...) end; on(true); E.run(40, nil, function() return denied end); check(denied, "tới NPC hỏi nhiệm vụ"); E.run(0.3); a.goto(home); E.run(30, nil, function() return slime.Hp < 1e9 end); check(slime.Hp < 1e9, "không có nhiệm vụ thì đánh con nào cũng được: " .. A.Doing); Net.call = call
elseif part == "gather" then
	-- AUTO khai thác: chặt cây, câu cá, đào đá; không cần bấm gì thêm
	local G = a.mod("Controllers.Gather"); clear(); set("Quest", { Index = 9, Progress = 0 }); set("Bounty", {}); a.goto(home); E.run(1); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9
	local function job(id, key, want, limit) local n0, t0 = T.data(a).Counters[key], E.now; E.asClient(a.player, function() C.setAuto(true, id) end); E.run(limit, nil, function() return T.data(a).Counters[key] - n0 >= want end); local n = T.data(a).Counters[key] - n0; print(id, n, "trong", math.floor(E.now - t0), "giây", A.Doing); check(n >= want, `AUTO {id}: {n}/{want} {A.Doing}`); check(C.Auto and C.Job == id, id .. ": AUTO vẫn bật, việc " .. tostring(C.Job)); on(false); E.run(1); check(C.Job == nil, "tắt AUTO thì quên việc"); return n end
	job("wood", "Chopped", 2, 120); job("fish", "Fished", 1, 200); job("mine", "Mined", 2, 200); check(G.Cave ~= nil, "đang ở trong hầm")
elseif part == "travel" then
	for _, e in a.mod("UI.Bosses").List do E.game:GetService("ReplicatedStorage"):SetAttribute("Boss_" .. e.Def.Id, E.now + 1e6) end -- phần này không thử boss
	local WM = T.WM; local function here() local p = a.root().Position; return WM.landAt(p.X, p.Z) end
	-- AUTO chỉ dịch chuyển khi sang đảo khác đã mở cổng: đếm mọi lời gọi
	local Net; E.asClient(a.player, function() Net = E.require(E.clientCtx[a.player], E.find("ReplicatedStorage.Shared.Net")) end); local raw, ported = Net.call, 0; Net.call = function(name, ...) if name == "Teleport" then ported += 1 end; return raw(name, ...) end
	-- đủ cấp thì tự sang đảo mới; đã có checkpoint thì dịch chuyển đúng một lần
	clear(); set("Quest", { Index = 21, Progress = 0 }); set("Bounty", {}); set("Level", 26); a.goto(home); for _, id in { "meadow", "forest" } do set({ "Checkpoints", id }, true) end; E.run(0.5); on(true); local s0, prev, leap = E.now, a.root().Position, 0
	E.run(300, nil, function() local p = a.root().Position; leap = math.max(leap, (p - prev).Magnitude); prev = p; a.hum().Health = a.hum().MaxHealth; return here() == "forest" end); check(here() == "forest", "sang rừng: " .. tostring(here()) .. " " .. A.Doing); print("sang rừng sau", math.floor(E.now - s0), "giây, bước dài nhất", math.floor(leap)); check(ported == 1 and E.now - s0 < 60, `dịch chuyển đúng một lần: {ported}`); E.run(60, nil, function() return T.data(a).Bounty.Target ~= nil end); check(T.cfg("Enemies").ById[T.data(a).Bounty.Target or ""] and T.cfg("Enemies").ById[T.data(a).Bounty.Target].Zone == "forest", "nhận săn ở rừng: " .. tostring(T.data(a).Bounty.Target)); E.run(45, nil, function() a.hum().Health = a.hum().MaxHealth end); check(ported == 1, "ở trong đảo thì không dịch chuyển nữa: " .. ported); ported = 0
	-- chưa mở cổng vùng mới: đi đường bộ, đường dài thì tự cưỡi thú
	on(false); E.run(0.5); local goal = T.cfg("Zones").ById.desert; set("Bounty", {}); set("Level", goal.Level + 2); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; local rode, t0 = false, E.now; on(true)
	E.run(420, nil, function() rode = rode or a.player:GetAttribute("Mount") ~= nil; a.hum().Health = a.hum().MaxHealth; return here() == goal.Id end); check(rode, "tự cưỡi thú: " .. A.Doing); check(here() == goal.Id, `tới {goal.Id} sau {math.floor(E.now - t0)}s: {here()} {A.Doing}`)
	E.run(150, nil, function() a.hum().Health = a.hum().MaxHealth; return T.data(a).Checkpoints[goal.Id] == true and T.data(a).Bounty.Target ~= nil end); check(ported == 0, "cổng chưa mở thì đi bộ, không dịch chuyển: " .. ported); check(T.data(a).Checkpoints[goal.Id] == true, "mở cổng vùng mới"); check(T.data(a).Bounty.Target ~= nil, "nhận săn ở vùng mới: " .. tostring(T.data(a).Bounty.Target) .. " " .. A.Doing)
	-- đổi sang nhân vật yếu hơn: đang ở đảo quá cấp, còn nhiệm vụ cũ của đảo đó cũng bỏ qua, về đảo hợp cấp
	on(false); local foe = T.cfg("Enemies").ByZone[goal.Id][1].Id; set("Bounty", { Target = foe, Count = 15, Progress = 3 }); set("Level", 6); E.run(35); ported = 0; local k0 = T.data(a).Counters.Kills; on(true); E.run(60, nil, function() a.hum().Health = a.hum().MaxHealth; return here() == "meadow" end)
	check(here() == "meadow" and ported == 1, `quá cấp thì rời {goal.Id} về đồng cỏ: {here()} {ported} {A.Doing}`); check(T.data(a).Bounty.Progress == 3 or T.data(a).Bounty.Target ~= foe, "không farm tiếp ở đảo quá cấp"); ported = 0; E.run(20, nil, function() a.hum().Health = a.hum().MaxHealth end); check(here() == "meadow" and ported == 0, "ở lại đồng cỏ, không quay lại đảo cũ")
	set("Level", goal.Level + 2)
	-- quanh quẩn không thoát được: thử nhiều hướng nhưng vẫn không dịch chuyển
	on(false); set("Bounty", { Target = "slime", Count = 5, Progress = 0 }); E.run(1); on(true); local from, ways = a.root().Position, {}; local jumped = false
	for i = 1, 450 do local d = a.hum().MoveDirection; if d.Magnitude > 0.1 then ways[math.floor(math.deg(math.atan2(d.Z, d.X)) / 45)] = true end; jumped = jumped or a.hum().Jump; a.goto(from); E.run(0.1) end; local n = 0; for _ in ways do n += 1 end; check(jumped and n >= 4, `kẹt lâu thì nhảy và thử nhiều hướng: {n} {A.Doing}`); check(ported <= 1, "nhiệm vụ ở đảo khác đã mở cổng: dịch chuyển nhiều nhất một lần, kẹt cũng không gọi thêm: " .. ported); on(false); Net.call = raw
	-- bước vào cổng khi AUTO bật: không mở bảng
	local M = a.mod("UI.Manager"); local CP = T.cfg("Checkpoints").ById[goal.Id]; local gate = V3.new(CP.X, WM.land(CP.X, CP.Z) + 3, CP.Z); E.asClient(a.player, function() M.close() end); a.goto(V3.new(CP.Land.X, gate.Y, CP.Land.Y)); E.run(3); C.Auto = true; for _ = 1, 10 do a.goto(gate); E.run(0.1) end; check(M.Current == nil, "AUTO: cổng không mở bảng"); C.Auto = false; a.goto(V3.new(CP.Land.X, gate.Y, CP.Land.Y)); E.run(1); for _ = 1, 10 do a.goto(gate); E.run(0.1) end; check(M.Current ~= nil, "tự đi thì vẫn mở bảng"); on(true); E.run(0.3); check(M.Current == nil, "bật AUTO thì đóng bảng cổng")
elseif part == "boss" then
	-- boss có mặt và đủ cấp: nhận nhiệm vụ boss (kể cả ở đảo ngay trước), tới sân đánh; boss vắng thì trả, nhận săn quái hợp cấp
	local RS = E.game:GetService("ReplicatedStorage"); local B = a.mod("UI.Bosses"); local Zones = T.cfg("Zones"); clear(); E.run(0.5)
	local function boss(id, v) RS:SetAttribute("Boss_" .. id, v) end; for _, e in B.List do boss(e.Def.Id, E.now + 1e6) end; local camp = Zones.ById.forest.Camp
	set({ "Checkpoints", "meadow" }, true); set({ "Checkpoints", "forest" }, true); set("Quest", { Index = 7, Progress = 0, Taken = true }); set("Bounty", {}); set("Level", 20); E.asServer(PS.refresh, a.player); a.goto(T.WM.ground(camp.X + 60, camp.Y + 30, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(0.5)
	local function bounty() return T.data(a).Bounty.Target end; local function until_(limit, f) E.run(limit, nil, function() if a.hum() then a.hum().Health = a.hum().MaxHealth end; return f() end) end
	on(true); until_(40, function() return bounty() ~= nil end); check(bounty() and not Enemies.ById[bounty()].Boss and Enemies.ById[bounty()].Zone == "forest", "không có boss: săn quái hợp cấp: " .. tostring(bounty()))
	-- boss quá cấp có mặt: vẫn không nhận
	set("Bounty", {}); boss("elder", 0); until_(30, function() return bounty() ~= nil end); check(bounty() and not Enemies.ById[bounty()].Boss, "Elder Treant cấp 30, mình 20: không nhận: " .. tostring(bounty()))
	-- đã qua rừng: King Slime ở đồng cỏ có mặt, vừa cấp cũng không quay lại nhận
	local mc = Zones.ById.meadow.Camp; local function at(c, lv) on(false); set("Bounty", {}); set("Level", lv); E.asServer(PS.refresh, a.player); a.goto(T.WM.ground(c.X + 60, c.Y + 30, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(4); on(true) end
	boss("slimeking", 0); at(camp, 14); local boss_ = false; until_(60, function() boss_ = boss_ or bounty() == "slimeking"; return bounty() ~= nil end); check(not boss_ and bounty() ~= nil and Enemies.ById[bounty()].Zone == "forest", "đã qua đảo khác thì không nhận boss đảo cũ: " .. tostring(bounty()))
	-- vượt cấp boss: đứng ngay ở đồng cỏ cũng không nhận
	at(mc, 22); boss_ = false; until_(12, function() boss_ = boss_ or bounty() == "slimeking"; return false end); check(not boss_, "vượt cấp thì không nhận boss: " .. A.Doing)
	-- đang giữ nhiệm vụ boss mà vượt cấp: trả
	at(mc, 22); set("Bounty", { Target = "slimeking", Count = 1, Progress = 0 }); until_(12, function() return bounty() ~= "slimeking" end); check(bounty() ~= "slimeking", "vượt cấp thì trả nhiệm vụ boss")
	-- cấp 12, đủ cấp sang rừng nhưng boss đồng cỏ đang có mặt: nán lại săn quái; boss vắng thì mới đi
	at(mc, 12); local WM = T.WM; local function here() local p = a.root().Position; return WM.landAt(p.X, p.Z) end; until_(40, function() return bounty() ~= nil end); check(bounty() and Enemies.ById[bounty()].Zone == "meadow" and here() == "meadow", "chờ đủ cấp đánh boss: " .. tostring(bounty()) .. " " .. tostring(here()))
	local t0 = E.now; at(mc, 14); until_(60, function() return bounty() == "slimeking" end); check(bounty() == "slimeking", "vừa cấp, đúng đảo: nhận nhiệm vụ boss: " .. tostring(bounty()) .. " " .. A.Doing)
	local arena = Zones.ById.meadow.Arena; local foe; E.asServer(function() foe = ES.spawn(Enemies.ById.slimeking, T.WM.ground(arena.X, arena.Y, 0), {}); foe.Respawn = nil end); until_(200, function() return foe.Hp < foe.MaxHp end); check(foe.Hp < foe.MaxHp, "tới sân và đánh boss: " .. A.Doing); print("đánh boss sau", math.floor(E.now - t0), "giây")
	-- boss biến mất giữa chừng: trả nhiệm vụ, nhận quái hợp cấp
	E.asServer(function() ES.remove(foe) end); boss("slimeking", E.now + 1e6); until_(10, function() return bounty() == nil end); check(bounty() == nil, "boss vắng thì trả nhiệm vụ"); until_(260, function() return bounty() ~= nil end); check(bounty() and not Enemies.ById[bounty()].Boss, "rồi săn quái: " .. tostring(bounty()) .. " " .. A.Doing)
	-- báo có mặt mà tới sân không thấy: không đứng chờ mãi
	boss("slimeking", 0); set("Bounty", { Target = "slimeking", Count = 1, Progress = 0 }); a.goto(T.WM.ground(arena.X + 30, arena.Y, 3)); E.run(0.3); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; until_(60, function() return bounty() ~= "slimeking" end); check(bounty() ~= "slimeking", "sân trống thì trả nhiệm vụ: " .. A.Doing)
	on(false); on(true)
	-- gục hai lần vì boss: thôi, 15 phút sau mới nhận lại
	boss("slimeking", 0); set("Bounty", { Target = "slimeking", Count = 1, Progress = 0 }); for _ = 1, 2 do E.run(1); a.hum().Health = 0; E.run(8) end; E.run(5); check(bounty() ~= "slimeking", "gục hai lần thì trả nhiệm vụ boss: " .. tostring(bounty())); set("Bounty", {}); until_(30, function() return bounty() ~= nil end); check(bounty() ~= "slimeking", "chưa nhận lại ngay: " .. tostring(bounty())); on(false)
elseif part == "escape" then
	-- vật cản và nước thật: hộp chặn thân người, tia dò đụng hộp, bờ hồ dựng đứng chỉ lên được khi bật đủ cao
	local WM, boxes = T.WM, {}; local Heights = { up = 0, till = 0 }
	set("Quest", { Index = 20, Progress = 0, Taken = true }); set("Bounty", { Target = "slime", Count = 240, Progress = 0 }); set({ "Checkpoints", "meadow" }, true); a.mod("Controllers.Guide").nest = function() return nil end; clear()
	local Net; E.asClient(a.player, function() Net = E.require(E.clientCtx[a.player], E.find("ReplicatedStorage.Shared.Net")) end); local raw, ported = Net.call, 0; Net.call = function(name, ...) if name == "Teleport" then ported += 1 end; return raw(name, ...) end
	local flip = C.flip; C.flip = function() if E.now < Heights.till then Heights.up = 11.5; Heights.till = E.now + 0.6 end end
	E.cast = function(o, r, d) local best; for _, b in boxes do if o.Y - r < b.Top then local n, f, axis = 0, 1, nil; local ok = true
		for _, k in { "X", "Z" } do local lo, hi = b[k] - b.W[k] - r, b[k] + b.W[k] + r; if math.abs(d[k]) < 1e-6 then if o[k] < lo or o[k] > hi then ok = false end else local t1, t2 = (lo - o[k]) / d[k], (hi - o[k]) / d[k]; if t1 > t2 then t1, t2 = t2, t1 end; if t1 > n then n, axis = t1, k end; f = math.min(f, t2) end end
		if ok and n <= f and n > 0 and axis and (not best or n < best) then best = n end end end; return if best then { Distance = best * d.Magnitude, Normal = V3.new(1, 0, 0) } else nil end
	local function box(x, z, w, l, high) local g = WM.land(home.X + x, home.Z + z); table.insert(boxes, { X = home.X + x, Z = home.Z + z, W = { X = w, Z = l }, High = high, Top = g + high }) end
	local prev
	local function solid() local hum, root = a.hum(), a.root(); local p = root.Position; a.hum().Health = a.hum().MaxHealth; prev = prev or p
		if hum.Jump then hum.Jump = false; if E.now > Heights.till then Heights.up, Heights.till = 6.5, E.now + 0.7 end end
		local up = if E.now < Heights.till then Heights.up else 0; D[hum].state = if WM.lakeAt(p.X, p.Z) and E.now > (Heights.wet or 0) then En.HumanoidStateType.Swimming elseif up > 0 then En.HumanoidStateType.Freefall else En.HumanoidStateType.Running
		local v = root.AssemblyLinearVelocity.Y; root.AssemblyLinearVelocity = V3.new(0, 0, 0); if v > 50 then Heights.wet = E.now + 0.8 end
		local function hit(q) for _, b in boxes do if up < b.High and math.abs(q.X - b.X) < b.W.X + 1 and math.abs(q.Z - b.Z) < b.W.Z + 1 then return true end end
			return WM.lakeAt(prev.X, prev.Z) and WM.land(q.X, q.Z) - WM.WaterLevel > 0.5 and E.now > (Heights.wet or 0) end
		if hit(p) then local sx, sz = V3.new(p.X, p.Y, prev.Z), V3.new(prev.X, p.Y, p.Z); p = if not hit(sx) then sx elseif not hit(sz) then sz else prev; root.CFrame = E.base.CFrame.new(p) * root.CFrame.Rotation end; prev = p; return nil end
	local function try(name, limit, walls) table.clear(boxes); clear(); prev = nil; on(false); a.goto(home); E.run(0.4); for _, w in walls do box(table.unpack(w)) end; local foe = put(90, 0, Enemies.ById.slime, 1e4); foe.StunUntil = 1e9; prev = a.root().Position; local t0 = E.now; on(true)
		E.run(limit, nil, function() solid(); return foe.Dead end); check(foe.Dead, `{name}: {math.floor(E.now - t0)}s {A.Doing} {a.root().Position - home}`); print(name, math.floor((E.now - t0) * 10) / 10, "giây", a.root().Position - home) end
	if not args[2] or args[2] == "0" then try("đường trống", 20, {}); try("bậc thấp", 20, { { 40, 0, 3, 60, 4 } }); try("tường cao vừa, nhảy hai lần", 25, { { 40, 0, 2, 60, 10 } }); try("tường cao, vòng qua", 30, { { 40, 5, 2, 18, 40 } }); try("cây to", 20, { { 30, 0, 2, 2, 40 }, { 50, 3, 3, 3, 40 } })
	try("góc chữ U", 60, { { 40, 0, 2, 16, 40 }, { 26, -16, 14, 2, 40 }, { 26, 16, 14, 2, 40 } }) end
	-- rơi xuống hồ ở nhiều chỗ: tự lên bờ, hoặc leo lên cầu bến
	local function dry() local p = a.root().Position; return p.Y > 15.5 or not WM.lakeAt(p.X, p.Z) end
	table.clear(boxes); clear(); set("Bounty", { Target = "slime", Count = 5, Progress = 0 })
	for i, lake in WM.Lakes do if not (args[2] and i % 3 ~= tonumber(args[2])) then for k = 1, 3 do on(false); local r, t = lake.R * ({ 0, 0.45, 0.8 })[k], i * 1.7 + k * 2.1; local x, z = lake.X + math.cos(t) * r, lake.Z + math.sin(t) * r; if WM.lakeAt(x, z) and not WM.dockAt(x, z) then a.goto(V3.new(x, WM.WaterLevel - 1, z)); prev = nil; E.run(0.2); on(true); local t0, seen = E.now, ""; E.run(45, nil, function() solid(); if A.Doing == "Swimming out" then seen = A.Doing end; return dry() end); check((seen ~= "" or E.now - t0 < 0.5) and dry(), `hồ {i} chỗ {k}: lên bờ sau {math.floor(E.now - t0)}s, {A.Doing}`); print("hồ", i, k, math.floor(E.now - t0)) end end end end
	-- hồ chắn giữa hai bờ: đi vòng, không lao xuống
	do on(false); local lake = WM.Lakes[1]; local P = a.mod("Controllers.Pilot"); check(P.crosses(V3.new(lake.X - lake.R - 30, 0, lake.Z), V3.new(lake.X + lake.R + 30, 0, lake.Z)), "biết đường thẳng cắt qua hồ"); check(not P.crosses(home, home + V3.new(40, 0, 0)), "đồng cỏ thì không") end
	check(ported == 0, "không tự dịch chuyển: " .. ported); Net.call = raw; C.flip = flip; E.cast = nil
else
	-- AUTO đi hết một dungeon
	set("Level", 60); set("Stats", { Power = 400, Vitality = 300, Agility = 0, Luck = 0 }); E.asServer(PS.refresh, a.player); a.call("ModeCreate", "dungeon", "meadow", 1); a.call("ModeStart"); E.run(4); on(true); local last; local t0 = E.now
	while E.now - t0 < 240 do E.run(1); local room = DS.session(a.player).Room; if not room then break end; if room.State ~= last then last = room.State; print("dungeon", last, math.floor(E.now - t0)) end; if room.State == "ended" then check(a.mode ~= nil and a.mode.Won == true, "thắng dungeon bằng AUTO"); break end end
	check(last == "ended", "đi hết dungeon trong 240 giây: " .. tostring(last) .. " " .. A.Doing)
end
errs(part); T.done()

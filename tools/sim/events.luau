-- Sự kiện ngẫu nhiên: lịch, từng loại sự kiện, hệ số
local T = require("./common")
local E = T.E
local process = require("@lune/process")
local HttpService
T.boot({ deferred = process.args[1] == "deferred" })
local check, D, V3 = T.check, E.D, E.base.Vector3
local DS, PS, ES, Ev, Pvp = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("EventService"), T.svc("PvpService")
local Events, Enemies, Zones, Items = T.cfg("Events"), T.cfg("Enemies"), T.cfg("Zones"), T.cfg("Items")
local F = T.mod("ReplicatedStorage.Shared.Formulas")
local RS = E.find("ReplicatedStorage")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function now() return E.epoch + E.now end
local function ev() return Events.current() end
local said = {}
local Net = T.mod("ReplicatedStorage.Shared.Net"); local fireAll = Net.fireAll
Net.fireAll = function(name, ...) if name == "Announce" then table.insert(said, (...)) end; return fireAll(name, ...) end
-- lịch
local at = RS:GetAttribute("NextEventAt"); check(at and at - now() > 110 and at - now() <= 121, "sự kiện đầu sau 2 phút: " .. tostring(at and at - now())); check(RS:GetAttribute("WorldEvent") == nil and RS:GetAttribute("Invasion") == nil, "chưa có sự kiện")
local a = T.bot("An"); set(a, "Level", 100); set(a, "Weapon", "galaxy"); set(a, "Stats", { Power = 400, Vitality = 5000, Agility = 0, Luck = 0 }); E.asServer(PS.refresh, a.player)
for _, def in Events.List do def.Real = def.Duration; def.Duration = 20 end
E.run(130, nil, function() return ev() ~= nil end)
local e1 = ev(); check(e1 ~= nil, "sự kiện tự bắt đầu"); check(RS:GetAttribute("NextEventAt") == nil, "đang diễn ra thì không có NextEventAt")
local def = Events.ById[e1.Id]; check(e1.Name == def.Name and e1.Icon == def.Icon and e1.Desc == def.Desc and #e1.Color == 6 and e1.EndsAt - e1.StartedAt == 20 and math.abs(e1.StartedAt - now()) < 3, "đủ trường dữ liệu")
E.run(60, nil, function() return ev() == nil end); at = RS:GetAttribute("NextEventAt"); check(ev() == nil and at and at - now() >= 178 and at - now() <= 361, "nghỉ 3-6 phút: " .. tostring(at and at - now()))
E.run(at - now() + 8, nil, function() return ev() ~= nil end); check(ev() and ev().Id ~= e1.Id, "sự kiện thứ hai khác sự kiện đầu")
E.run(60, nil, function() return ev() == nil end)
local count, last, same = {}, nil, 0
for _ = 1, 20000 do local id = Ev.pick(last); if id == last then same += 1 end; count[id] = (count[id] or 0) + 1; last = id end
check(same == 0, "không lặp liên tiếp"); check(T.count(count) == #Events.List and #Events.List == 10, "đủ 10 loại"); check(count.invasion > count.frenzy, "theo trọng số")
-- từ đây chạy tay từng sự kiện
local run = Ev.run
Ev.run = function(id) return if id then run(id) else true end
local function start(id, seconds) Events.ById[id].Duration = seconds or 20; E.asServer(function() run(id) end); E.run(0.3); check(ev() and ev().Id == id, "bắt đầu " .. id); return ev() end
local function finish(id, limit) E.run(limit or 40, nil, function() return ev() == nil end); check(ev() == nil, "kết thúc " .. id); E.run(0.3); local left = 0; for _, e in ES.List do if e.Event then left += 1 end end; check(left == 0, "dọn quái " .. id); check(E.workspace:FindFirstChild("EventBeacon", true) == nil, "dọn cột sáng " .. id) end
local function earn() local c, x; E.asServer(function() c, x = PS.reward(a.player, { Coins = 1000, Xp = 1000 }) end); return c, x end
set(a, "Level", 60); E.run(0.2)
local c0, x0 = earn()
start("goldenhour"); local c, x = earn(); check(math.abs(c - 2 * c0) <= 1 and math.abs(x - x0) <= 1, `giờ vàng x2 vàng {c0} -> {c}`); check(E.asServer and run("wisdom") == false, "không chạy chồng"); finish("goldenhour"); c = earn(); check(c == c0, "hết giờ vàng")
start("wisdom"); c, x = earn(); check(math.abs(x - 2 * x0) <= 1 and c == c0, "gió trí tuệ x2 xp"); finish("wisdom")
local l0 = F.luck(T.data(a), now()); start("luckystars"); check(math.abs(F.luck(T.data(a), now()) / l0 - 2) < 1e-9, "sao may mắn x2"); T.market(a, "meadow"); check((a.call("Hatch", "meadow", 1)), "ấp trứng"); finish("luckystars")
set(a, "Gems", 1000); set(a, "Coins", 1e6); E.run(0.1)
local function price(id) T.market(a, T.cfg("Markets").selling(id)[1].Id); local g, k = T.data(a).Gems, T.data(a).Coins; check(a.call("BuyItem", id, 1), "mua " .. id); E.run(0.2); return (g - T.data(a).Gems) + (k - T.data(a).Coins) end
local pg, pc = price("coin"), price("hppotion"); start("market"); local _, shown = F.itemCost(Items.ById.coin, 60, 1); local sg, sc = price("coin"), price("hppotion"); check(sg == pg / 2 and math.abs(sc - pc / 2) <= 1 and shown == sg, `ngày hội giảm nửa {pg}->{sg} {pc}->{sc}`); finish("market"); check(price("coin") == pg, "giá về như cũ")
start("frenzy"); local h; E.asServer(function() h = Pvp.addHonor(a.player, 10) end); check(h == 20, "cuồng chiến x2 danh vọng"); finish("frenzy")
-- trăng máu
local function world() local n, el, hp, one = 0, 0, 0, nil; for _, e in ES.List do if not e.Group and not e.Event and not e.Def.Boss and not e.Def.Mini then n += 1; if e.Elite then el += 1 else hp += e.MaxHp / F.enemyHp(e.Def); one = one or e end end end; return n, el, hp / (n - el), one end
local n0, el0, hp0 = world(); start("bloodmoon"); E.run(1); local n1, el1, hp1, one = world()
check(math.abs(hp0 - 1) < 0.01 and math.abs(hp1 - 1.5) < 0.01, `máu quái x1.5: {hp0} -> {hp1}`); check(el1 > el0 + n0 * 0.08 and math.abs(n0 - n1) <= 3, `tinh nhuệ {el0} -> {el1} / {n1}`)
local function killOne(e) local k = T.data(a).Coins; E.asServer(function() ES.damage(e, a.player, 1e12) end); E.run(0.1); return T.data(a).Coins - k end
local kb = killOne(one); finish("bloodmoon"); local _, _, hp2 = world(); check(math.abs(hp2 - 1) < 0.02, "máu quái trở lại: " .. hp2)
local twin; for _, e in ES.List do if e.Def == one.Def and not e.Elite then twin = e end end; if twin then local kn = killOne(twin); check(math.abs(kb / kn - 2) < 0.02, `chiến lợi phẩm x2: {kn} -> {kb}`) end
-- mưa sao băng
Events.ById.meteor.Every = 6; Events.ById.meteor.Lifetime = 25; local m = start("meteor", 45); check(m.Zone and m.X and m.Z, "có vị trí sao băng")
E.run(34); local function meteors() local out = {}; for _, x in E.workspace:GetDescendants() do if D[x].class == "ProximityPrompt" and x.ActionText == "Open treasure" then table.insert(out, x) end end; return out end
local list = meteors(); check(#list >= 2, "nhiều sao băng cùng lúc: " .. #list); local g0 = T.data(a).Coins; E.fire(D[list[1]].signals.Triggered, nil, a.player); E.run(0.2); local g1 = T.data(a).Coins; check(g1 > g0, "mở sao băng"); E.fire(D[list[1]].signals.Triggered, nil, a.player); E.run(0.2); check(T.data(a).Coins == g1, "chỉ mở một lần")
local fell = 0; for _, s in said do if s:find("meteor landed") then fell += 1 end end; check(fell >= 5, "rơi đủ sao băng: " .. fell); finish("meteor"); E.run(1); check(#meteors() == 0, "sao băng biến mất")
-- xâm lăng
set(a, "Level", 100); E.asServer(PS.refresh, a.player); E.run(0.3)
local function hunt(limit) local t0 = E.now; while ev() and E.now - t0 < limit do for _, e in ES.List do if e.Event then a.goto(e.Pos + V3.new(3, 3, 0)); a.send("Attack", V3.new(-1, 0, 0)); break end end; E.run(0.25) end; return E.now - t0 end
local tk = T.data(a).Items.gearticket; local i = start("invasion", 300); check(i.Goal == 30 and i.Killed == 0 and i.Zone and i.X, "xâm lăng có mục tiêu"); E.run(3); print("xâm lăng xong sau", hunt(300)); check(ev() == nil and T.data(a).Items.gearticket == tk + 1, "thưởng xâm lăng"); finish("invasion")
start("invasion", 8); finish("invasion"); check(said[#said]:find("retreated") ~= nil, "xâm lăng thất bại khi hết giờ")
-- trùm nổi loạn
tk = T.data(a).Items.gearticket; local gm = T.data(a).Gems; local r = start("rampage", 200); E.run(1); local boss; for _, e in ES.List do if e.Event then boss = e end end; check(boss and boss.Def.Boss and r.Goal == 1, "trùm xuất hiện"); check(boss.Def.Level <= 110 and (boss.Pos - T.WM.ground(r.X, r.Z)).Magnitude < 30, "đúng vị trí")
E.asServer(function() ES.damage(boss, a.player, 1e12) end); finish("rampage"); check(T.data(a).Items.gearticket >= tk + 1 and T.data(a).Gems >= gm + 30, "thưởng trùm"); start("rampage", 6); finish("rampage"); check(said[#said]:find("got away") ~= nil, "trùm bỏ đi")
-- slime vàng
gm = T.data(a).Gems; local s = start("goldrush", 60); E.run(1); s = ev(); check(s.Goal == 12 and s.X, "12 slime vàng: " .. tostring(s.Goal)); local zonesSeen = {}; for _, e in ES.List do if e.Event then zonesSeen[e.Def.Zone] = true; check(e.Part:GetAttribute("Kind") == "goldslime" and Enemies.ById.goldslime ~= nil, "client dựng được") end end; check(T.count(zonesSeen) == 3, "trên 3 đảo")
for _, e in table.clone(ES.List) do if e.Event then E.asServer(function() ES.damage(e, a.player, 1e12) end) end end; E.run(1); finish("goldrush"); check(T.data(a).Gems >= gm + 60, "slime vàng cho kim cương " .. T.data(a).Gems - gm)
-- lỗi trong sự kiện không làm kẹt lịch; không có ai thì không chạy
check(#E.errors == 0, "không lỗi"); T.synced(a, "events"); E.leave(a.player); E.run(1); check(run("market") == false, "không có người chơi thì không chạy")
T.done()

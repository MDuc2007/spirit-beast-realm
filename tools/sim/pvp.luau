-- Đấu người với người và đấu trường
local T = require("./common")
local E = T.E
T.boot({})
local check, V3 = T.check, E.base.Vector3
local DS, PS, ES, Pvp, CS = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("PvpService"), T.svc("CharacterService")
local Zones, C, Heroes = T.cfg("Zones"), T.cfg("Pvp"), T.cfg("Heroes")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); T.svc("EventService").run = function() return true end
local function make(name, level, hero) local b = T.bot(name); b.hits, b.kills = {}, {}; E.asServer(function() DS.set(b.player, "Level", level); DS.set(b.player, "Weapon", "katana"); DS.set(b.player, { "Heroes", hero or "novice" }, 0); DS.set(b.player, "Hero", hero or "novice"); PS.refresh(b.player) end); return b end
local hits, kills, status = {}, {}, {}
local Net = T.mod("ReplicatedStorage.Shared.Net"); local fire, fireAll = Net.fire, Net.fireAll
Net.fire = function(p, name, ...) if name == "PvpHit" then table.insert(hits, { p, ... }) elseif name == "Status" then table.insert(status, { ... }) end; return fire(p, name, ...) end
local said = {}
Net.fireAll = function(name, ...) if name == "PvpKill" then table.insert(kills, { ... }) elseif name == "Announce" then table.insert(said, (...)) elseif name == "Status" then table.insert(status, { ... }) end; return fireAll(name, ...) end
local a, b, c = make("An", 50), make("Binh", 50), make("Chi", 50)
local field = T.WM.ground(Zones.ById.meadow.Center.X, Zones.ById.meadow.Center.Y, 3)
local function place() a.goto(field); b.goto(field + V3.new(6, 0, 0)); if c.player.Parent then c.goto(field + V3.new(60, 0, 0)) end end
local function full() for _, x in { a, b, c } do if x.hum() then x.hum().Health = x.hum().MaxHealth end end end
local function swing(from, dir, n) for _ = 1, n or 1 do from.send("Attack", dir or V3.new(1, 0, 0)); E.run(0.5) end end
E.run(6); place(); E.run(0.1)
check(a.player:GetAttribute("Pvp") == false and b.player:GetAttribute("Pvp") == false, "mặc định tắt")
swing(a, nil, 3); check(#hits == 0 and b.hum().Health == b.hum().MaxHealth, "tắt thì không đánh được nhau")
check(a.call("PvpToggle"), "An bật"); check(a.player:GetAttribute("Pvp") == true, "attribute bật"); swing(a, nil, 2); check(#hits == 0, "chỉ một bên bật thì không đánh được")
check(b.call("PvpToggle"), "Bình bật"); swing(a, nil, 1)
check(#hits == 2 and hits[1][2] == b.player and hits[1][3] > 0 and (hits[1][1] == a.player or hits[2][1] == a.player), "PvpHit gửi cho cả hai: " .. #hits); check(b.hum().Health < b.hum().MaxHealth, "Bình mất máu")
local ok, why = a.call("PvpToggle"); check(ok == false, "không tắt được khi đang giao tranh: " .. tostring(why)); check(b.call("PvpToggle") == false, "người bị đánh cũng không tắt được"); check(a.call("Teleport", "hub") == false, "không dịch chuyển chạy trốn")
E.run(15.2); check(a.call("PvpToggle"), "tắt được sau 15 giây"); check(a.player:GetAttribute("Pvp") == false, "đã tắt"); a.call("PvpToggle")
-- khu an toàn
full(); table.clear(hits); a.goto(V3.new(0, 24, 60)); b.goto(V3.new(5, 24, 60)); E.run(0.1); swing(a, nil, 3); check(#hits == 0, "thị trấn an toàn")
local camp = Zones.ById.meadow.Camp; a.goto(T.WM.ground(camp.X + 38, camp.Y, 3)); b.goto(T.WM.ground(camp.X + 32, camp.Y, 3)); E.run(0.1); swing(a, V3.new(-1, 0, 0), 3); check(#hits == 0, "không đánh người đứng trong trại"); swing(b, V3.new(1, 0, 0), 3); check(#hits == 0, "đứng trong trại không đánh ra ngoài được")
-- kẹp sát thương với chênh lệch cực lớn
local function strong(x, on) E.asServer(function() DS.set(x.player, "Level", if on then 200 else 50); DS.set(x.player, "Weapon", if on then "hammer" else "katana"); DS.set(x.player, "Stats", { Power = if on then 5000 else 0, Vitality = 0, Agility = if on then 2000 else 0, Luck = 0 }); PS.refresh(x.player) end); E.run(0.1) end
strong(a, true); place(); full(); table.clear(hits); local worst = 0
for _ = 1, 12 do full(); place(); local h = b.hum().Health; swing(a); worst = math.max(worst, (h - b.hum().Health) / b.hum().MaxHealth) end
check(worst > 0.1 and worst <= C.SwingCap + 0.005, "đòn thường tối đa 18%: " .. worst)
-- mọi chiêu của mọi nhân vật: mỗi nhịp <= 30%, cả chiêu <= 45%
local peak, most, silent = 0, 0, {}
for _, hero in Heroes.List do
	E.asServer(function() DS.set(a.player, { "Heroes", hero.Id }, 5); DS.set(a.player, "Hero", hero.Id); PS.refresh(a.player) end)
	for slot, skill in T.cfg("Skills").forHero(hero.Id) do
		place(); full(); E.asServer(function() local s = DS.session(a.player); s.Skills = {}; s.Rage = nil; DS.session(b.player).Burn = nil end); table.clear(hits)
		local before = b.hum().Health; a.send("UseSkill", slot, V3.new(1, 0, 0), 6); E.run((skill.Duration or 0) + 3.3)
		local sum = 0; for _, h in hits do if h[1] == b.player and h[2] == b.player then local f = h[3] / b.hum().MaxHealth; sum += f; peak = math.max(peak, f) end end
		most = math.max(most, sum); if skill.Mult and sum == 0 then table.insert(silent, skill.Name) end
	end
end
print("nhịp chiêu mạnh nhất", peak, "tổng một chiêu", most); check(peak <= C.SkillCap + 0.005, "mỗi nhịp chiêu tối đa 30%"); check(most > 0.4 and most <= C.CastCap + 0.01, "một chiêu tối đa 45%: " .. most); check(#silent == 0, "chiêu không trúng người: " .. table.concat(silent, ", "))
E.asServer(function() DS.set(a.player, "Hero", "novice"); PS.refresh(a.player) end); strong(a, false); E.run(1)
-- hạ gục
local function finish(x, y) for _ = 1, 200 do if not y.hum() or y.hum().Health <= 0 then return true end; if not y.root() then return true end; local p = field; x.goto(p); y.goto(p + V3.new(6, 0, 0)); E.run(0.03); x.send("Attack", V3.new(1, 0, 0)); E.run(0.2) end; return false end
E.run(3); full(); set(b, { "Pvp", "Streak" }, 3); table.clear(kills); local t0, h0, k0, cb = E.now, T.data(a).Pvp.Honor, T.data(a).Coins, T.data(b).Coins
check(finish(a, b), "An hạ Bình"); print("thời gian hạ gục ngang sức", E.now - t0); check(E.now - t0 > 4 and E.now - t0 < 25, "thời gian hạ gục hợp lý"); E.run(0.3)
local pa, pb = T.data(a).Pvp, T.data(b).Pvp; check(pa.Kills == 1 and pa.Streak == 1 and pa.Honor == h0 + C.Honor + 3 * C.HonorPerStreak, "danh vọng " .. pa.Honor); check(T.data(a).Coins > k0, "có vàng"); check(pb.Deaths == 1 and pb.Streak == 0 and T.data(b).Coins == cb, "người thua chỉ mất chuỗi"); check(#kills == 1 and kills[1][1] == "An" and kills[1][2] == "Binh" and kills[1][3] == 1, "PvpKill")
check(a.player:FindFirstChild("leaderstats"):FindFirstChild("Honor").Value == pa.Honor, "Honor trên bảng điểm")
-- khiên hồi sinh rồi chống cày
E.run(8, nil, function() return b.root() ~= nil and b.hum().Health > 0 end); table.clear(hits); place(); E.run(0.1); swing(a, nil, 4); check(#hits == 0, "5 giây đầu sau hồi sinh không bị đánh"); E.run(4)
local h1 = T.data(a).Pvp.Honor; finish(a, b); E.run(0.3); check(T.data(a).Pvp.Kills == 2 and T.data(a).Pvp.Honor == h1 and T.data(a).Pvp.Streak == 1, "hạ lại cùng người: không thưởng")
E.run(300); finish(a, b); E.run(0.3); check(T.data(a).Pvp.Honor > h1, "sau 5 phút lại có thưởng")
c.call("PvpToggle"); set(c, "Level", 20); E.asServer(PS.refresh, c.player); local h2 = T.data(a).Pvp.Honor; E.run(6); finish(a, c); E.run(0.3); check(T.data(a).Pvp.Kills == 4 and T.data(a).Pvp.Honor == h2, "người quá yếu: không thưởng")
-- chuỗi thắng
set(a, { "Pvp", "Streak" }, 4); E.asServer(function() DS.set(c.player, "Level", 50); PS.refresh(c.player) end); E.run(12); finish(a, c); E.run(0.3); local streak = false; for _, s in said do if s:find("5 knockout streak") then streak = true end end; check(streak and T.data(a).Pvp.Best == 5, "thông báo chuỗi 5")
-- hiệu ứng lên người chơi
E.run(12); full(); place(); E.asServer(function() DS.set(a.player, "Hero", "icemage"); PS.refresh(a.player); DS.session(a.player).Skills = {} end); E.run(0.2); place(); local sp = b.hum().WalkSpeed; a.send("UseSkill", 2, V3.new(1, 0, 0)); E.run(0.5); check(b.hum().WalkSpeed < sp * 0.7, `làm chậm {sp} -> {b.hum().WalkSpeed}`); E.run(4); check(math.abs(b.hum().WalkSpeed - sp) < 0.01, "hết chậm")
E.asServer(function() DS.set(a.player, "Hero", "ronin"); PS.refresh(a.player); DS.session(a.player).Skills = {} end); place(); table.clear(status); a.send("UseSkill", 1, V3.new(1, 0, 0)); E.run(0.5); local pushed; for _, s in status do if s[1] == b.player and s[2] == "push" then pushed = s[4] end end; check(pushed and pushed.X > 5, "gửi vectơ đẩy lùi")
-- hồi máu không giúp đối thủ
E.asServer(function() DS.set(a.player, "Hero", "saint"); PS.refresh(a.player); DS.session(a.player).Skills = {} end); full(); place(); b.hum().Health = b.hum().MaxHealth * 0.5; a.send("UseSkill", 4, V3.new(1, 0, 0)); E.run(0.1); check(b.hum().Health <= b.hum().MaxHealth * 0.51, "chiêu hồi máu không hồi cho đối thủ")
E.asServer(function() DS.set(a.player, "Hero", "novice"); PS.refresh(a.player) end)
-- AFK
E.run(16); for _, x in { a, b } do check(x.call("AfkToggle"), "vào đảo AFK") end; E.run(1); table.clear(hits); a.goto(b.root().Position + V3.new(-5, 0, 0)); E.run(0.1); swing(a, nil, 3); check(#hits == 0, "đảo AFK an toàn"); a.call("AfkToggle"); b.call("AfkToggle"); E.run(1)
-- phòng thường: không đánh nhau
check(a.call("ModeCreate", "dungeon", "meadow"), "mở hầm ngục"); check(a.call("PvpToggle") == false, "không bật tắt trong phòng"); local _, list = b.call("ModeList"); b.call("ModeJoin", list[1].Id); a.call("ModeStart"); E.run(3); check(a.player:GetAttribute("Pvp") == false, "PvP tắt trong hầm ngục"); b.goto(a.root().Position + V3.new(5, 0, 0)); table.clear(hits); swing(a, nil, 3); check(#hits == 0, "không đánh đồng đội"); a.call("ModeLeave"); b.call("ModeLeave"); E.run(8); check(a.player:GetAttribute("Pvp") == true, "ra phòng thì trở lại như cũ")
-- đấu trường
a.call("PvpToggle"); check(a.player:GetAttribute("Pvp") == false, "tắt trước khi vào đấu trường")
check(a.call("ModeCreate", "arena"), "mở đấu trường"); check(a.call("ModeStart") == false, "cần 2 người"); E.run(31); check(a.mode == nil and #E.workspace:GetChildren() > 0, "một mình thì tự huỷ")
local home = a.root().Position; a.call("ModeCreate", "arena"); _, list = b.call("ModeList"); check(list[1].Title == "PvP Arena", "thấy phòng đấu trường"); b.call("ModeJoin", list[1].Id); c.call("ModeJoin", list[1].Id); check(a.call("ModeStart"), "bắt đầu"); E.run(1); check(a.player:GetAttribute("Pvp") and b.player:GetAttribute("Pvp") and c.player:GetAttribute("Pvp"), "PvP bật bắt buộc")
E.run(6); check(a.mode and a.mode.State == "running" and #a.mode.Scores == 3, "bảng điểm"); local origin = a.root().Position
local before = { T.data(a).Pvp.Honor, T.data(b).Pvp.Honor, T.data(c).Pvp.Honor }; local ks = T.data(a).Pvp.Kills
local function arenaKill(x, y) for _ = 1, 200 do if not y.root() or y.hum().Health <= 0 then return end; if x.root() and x.root().Position.X > 2000 and y.root().Position.X > 2000 then y.goto(x.root().Position + V3.new(5, 0, 0)); E.run(0.03); x.send("Attack", V3.new(1, 0, 0)) end; E.run(0.2) end end
arenaKill(a, b); E.run(0.3); check(T.data(a).Pvp.Kills == ks + 1, "hạ trong đấu trường"); check(b.mode ~= nil, "gục không bị loại"); E.run(6); check(b.root() and b.root().Position.X > 2000, "hồi sinh trong đấu trường"); check(T.data(a).Pvp.Honor == before[1], "chưa thưởng giữa trận")
E.run(5); arenaKill(a, c); E.run(0.3); check(a.mode.Scores[1].Name == "An" and a.mode.Scores[1].Kills == 2 and a.mode.Stage:find("An") ~= nil, "dẫn đầu " .. tostring(a.mode.Stage)); E.run(10); arenaKill(c, b); E.run(1)
local wins = T.data(a).Pvp.Wins; E.run(200, nil, function() return a.mode and a.mode.State == "ended" end); check(a.mode.Won == true and b.mode.Won == false, "người thắng"); check(T.data(a).Pvp.Wins == wins + 1, "ghi số trận thắng")
check(T.data(a).Pvp.Honor == before[1] + 40 and T.data(c).Pvp.Honor == before[3] + 25 and T.data(b).Pvp.Honor == before[2] + 5, `thưởng theo hạng {T.data(a).Pvp.Honor - before[1]} {T.data(c).Pvp.Honor - before[3]} {T.data(b).Pvp.Honor - before[2]}`)
E.run(8); check(a.mode == nil and (a.root().Position - home).Magnitude < 15 and a.player:GetAttribute("Pvp") == false and b.player:GetAttribute("Pvp") == true, "về chỗ đã vào, trả lại trạng thái PvP"); local rooms = 0; for _, x in E.workspace:GetChildren() do if x.Name:match("^Room_") then rooms += 1 end end; check(rooms == 0, "dọn phòng")
-- thoát game khi đang thua thì mất chuỗi
E.run(15); a.call("PvpToggle"); set(b, { "Pvp", "Streak" }, 7); E.run(1); full(); place(); E.run(0.1); swing(a, nil, 1); E.leave(b.player); E.run(8); local b2 = T.bot("Binh", { id = b.player.UserId }); check(T.data(b2).Pvp.Streak == 0 and T.data(b2).Pvp.Deaths > 0, "thoát giữa trận mất chuỗi, dữ liệu được lưu")
T.synced(a, "pvp"); T.synced(c, "pvp"); T.done()

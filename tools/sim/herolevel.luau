-- Mỗi nhân vật một cấp riêng; đổi nhân vật thì hồi sinh bằng nhân vật mới với cấp của nó.
-- herolevel live | herolevel deferred | herolevel live phone
local T = require("./common"); local U = require("./uitools"); local L = require("./layout"); local E = T.E
local process = require("@lune/process"); local phone = process.args[2] == "phone"
if phone then T.preboot = true end
T.boot({ deferred = process.args[1] == "deferred" })
local D, check, V3 = E.D, T.check, E.base.Vector3
if phone then local UIS = E.game:GetService("UserInputService"); D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false end
E.workspace.CurrentCamera.ViewportSize = if phone then E.base.Vector2.new(812, 375) else E.base.Vector2.new(1280, 720)
local DS, PS, ES, CS, Board = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("CharacterService"), T.svc("BoardService")
local F, CP, Weapons = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Checkpoints"), T.cfg("Weapons")
T.svc("EventService").run = function() return true end; T.calm()
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function find(root, name) for _, x in root:GetDescendants() do if D[x].name == name then return x end end; return nil end
local function errs(label) check(#E.errors == 0, `không lỗi script sau {label}: {E.errors[1]}`) end
local function tag(b) local t = b.player.Character.Head:FindFirstChild("NameTag"); local s = ""; for _, x in t:GetDescendants() do if D[x].class == "TextLabel" then s ..= x.Text .. "|" end end; return s end
E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end)

-- ===== 1. Người mới, đổi qua lại =====
local a = U.client("An", { id = 4401 }); local M = a.mod("UI.Manager"); E.run(1)
for _, id in { "ronin", "gale" } do if T.cfg("Heroes").ById[id] then set(a, { "Heroes", id }, 0) end end
local B = if T.cfg("Heroes").ById.ronin then "ronin" else "archer"
set(a, { "Heroes", "archer" }, 0); set(a, { "Weapons", "iron" }, true); set(a, { "Weapons", "axe" }, true); set(a, { "Weapons", "thorn" }, true)
E.asServer(PS.addXp, a.player, F.xpForLevel(1) + F.xpForLevel(2) + F.xpForLevel(3) + 7); E.run(0.3)
local d = T.data(a); check(d.Level == 4 and d.Xp == 7 and d.StatPoints == 9, `lên cấp 4: {d.Level} {d.Xp} {d.StatPoints}`)
check(a.call("AddStat", "Power", 5), "cộng điểm"); set(a, "Level", 20); check(a.call("BuyWeapon", "thorn"), "cầm Thornblade"); set(a, "Xp", 33)
check(F.heroLevel(d, "novice") == 20 and F.heroLevel(d, B) == 1 and F.topLevel(d) == 20, "cấp trước khi đổi")
local old, spent = a.player.Character, a.hum().MaxHealth; a.goto(V3.new(0, 24, 60)); E.run(0.3); a.hum().Health = 5; local fired = 0; CS.Spawned:Connect(function(p) if p == a.player then fired += 1 end end)
local ok, msg = a.call("EquipHero", B); check(ok == true and tostring(msg):find("Lv.1"), "đổi được: " .. tostring(msg)); E.run(1)
d = T.data(a); check(d.Hero == B and d.Level == 1 and d.Xp == 0 and d.StatPoints == 0 and d.Stats.Power == 0, `nhân vật mới bắt đầu từ cấp 1: {d.Level} {d.Xp} {d.StatPoints} {d.Stats.Power}`)
local kept = d.HeroLv.novice; check(kept.Level == 20 and kept.Xp == 33 and kept.StatPoints == 4 and kept.Stats.Power == 5 and kept.Weapon == "thorn", "cất đủ của nhân vật cũ")
check(a.player.Character ~= old and old.Parent == nil and fired == 1, `hồi sinh bằng thân mới đúng 1 lần ({fired})`); check(a.hum().Health == a.hum().MaxHealth and a.hum().MaxHealth < spent, `máu đầy theo cấp mới: {a.hum().Health}/{a.hum().MaxHealth}, trước {spent}`)
check(d.Weapon == "wood", "vũ khí quá cấp được thay: " .. d.Weapon); check(a.player.Character.Costume:GetAttribute("Hero") == B, "mang hình nhân vật mới")
check(a.player:GetAttribute("Level") == 1 and a.player.leaderstats.Level.Value == 1 and tag(a):find("Lv.1 "), "bảng tên và bảng người chơi ghi cấp 1: " .. tag(a)); T.synced(a, "đổi lần 1")
check(F.topLevel(d) == 20 and F.heroLevel(d, "novice") == 20, "cấp cao nhất vẫn 20"); errs("đổi lần 1")
E.run(6); check(fired == 1 and a.player.Character.Parent == E.workspace, "không hồi sinh thêm lần nữa"); check(not table.find(a.notes or {}, "You were defeated"), "không báo gục")
for _, n in a.notes or {} do check(not tostring(n):find("defeated"), "không báo gục") end
-- luyện nhân vật mới rồi quay lại
E.asServer(PS.addXp, a.player, F.xpForLevel(1)); E.run(0.2); check(d.Level == 2 and d.StatPoints == 3 and a.call("AddStat", "Vitality", 2), "nhân vật mới lên cấp 2, có điểm riêng")
set(a, "Weapon", "wood"); check(a.call("BuyWeapon", "thorn") == false and d.Weapon == "wood", "cấp 2 chưa cầm được vũ khí cấp 16")
check(a.call("EquipHero", "novice"), "quay lại"); E.run(1); check(d.Hero == "novice" and d.Level == 20 and d.Xp == 33 and d.StatPoints == 4 and d.Stats.Power == 5 and d.Stats.Vitality == 0 and d.Weapon == "thorn", `lấy lại đủ: {d.Level} {d.Xp} {d.StatPoints} {d.Weapon}`)
check(F.heroLevel(d, B) == 2 and d.HeroLv[B].Stats.Vitality == 2 and d.HeroLv.novice.Stats ~= d.Stats, "nhân vật kia giữ cấp 2, không dùng chung bảng"); T.synced(a, "quay lại")
check(a.call("AddStat", "Power", 1) and d.Stats.Power == 6 and d.HeroLv.novice.Stats.Power == 5, "cộng điểm không đụng phần đã cất"); T.synced(a, "cộng điểm")
-- nhân vật đang dùng cấp 11: vũ khí cầm được mạnh nhất là rìu
E.run(3.1); check(a.call("EquipHero", "archer"), "sang cung"); set(a, "Level", 11); E.run(3.1); check(a.call("EquipHero", "novice"), "về"); E.run(3.1); check(a.call("EquipHero", "archer") and d.Level == 11, "cung cấp 11"); check(d.Weapon == "wood", "giữ vũ khí đã cầm: " .. d.Weapon)
check(F.bestWeapon(d, 11) == "axe" and F.bestWeapon(d, 5) == "iron" and F.bestWeapon(d, 1) == "wood", "chọn vũ khí theo cấp"); E.run(3.1)

-- ===== 2. Lúc không được đổi =====
check(a.call("EquipHero", "archer") == false, "đang dùng rồi"); check(a.call("EquipHero", "zzz") == false and a.call("EquipHero") == false and a.call("EquipHero", {}) == false, "gói tin sai")
local s = DS.session(a.player)
local function deny(label, key, value, keep) local before = s[key]; s[key] = value; local r, why = a.call("EquipHero", "novice"); check(r == false and type(why) == "string" and d.Hero == "archer" and d.Level == 11, `chặn khi {label}: {tostring(why)}`); s[key] = before; E.run(0.2) end
s.HurtAt = nil
deny("trong phòng", "Room", { State = "running" }); deny("AFK", "Afk", {}); deny("PvP", "PvpAt", E.now);
-- bấm một lần là đổi: đang tải dở, vừa bị quái đánh, vừa đổi xong đều không bị từ chối
s.Loading = true; check(a.call("CanEquipHero", "novice") == true and a.call("EquipHero", "novice") and d.Hero == "novice", "kẹt lúc tải: chờ rồi vẫn đổi"); E.run(1)
a.hum().Health = a.hum().MaxHealth * 0.3; s.HurtAt = E.now; check(a.call("EquipHero", "archer") and d.Hero == "archer", "vừa bị đánh vẫn đổi được"); local left = a.hum().Health / a.hum().MaxHealth; check(left > 0.24 and left < 0.41, `giữ phần trăm máu: {a.hum().Health}/{a.hum().MaxHealth}`)
local t0 = E.now; check(a.call("EquipHero", "novice") and d.Hero == "novice" and E.now - t0 < 2, `đổi liền hai lần: máy chủ chờ {E.now - t0} giây rồi đổi`); E.run(1); check(a.player.Character.Costume:GetAttribute("Hero") == "novice", "mang đúng hình"); s.HurtAt = nil; E.run(2) errs("lúc bị chặn")

-- ===== 3. Hồi sinh ở đâu; đang gục; đang ngồi thuyền =====
local z = T.cfg("Zones").ById.forest; set(a, { "Checkpoints", "forest" }, true); local lair = T.cfg("Zones").ById.meadow; local function camp() E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); s.HurtAt = nil; a.goto(T.WM.ground(z.Camp.X, z.Camp.Y, 3)); E.run(0.5) end
local function near(id) return (a.root().Position - CP.arrival(CP.ById[id])).Magnitude < 25 end
camp(); check(d.HeroLv.archer.Level == 11 and z.Level > 11 and a.call("EquipHero", "archer"), "đổi ở forest sang cấp 11"); E.run(1); check(T.WM.isSafe(a.root().Position.X, a.root().Position.Z), "forest quá sức, chưa mở cổng meadow: về thị trấn"); E.run(3)
set(a, { "Checkpoints", "meadow" }, true); camp(); check(a.call("EquipHero", B), "đổi sang cấp 2"); E.run(1); check(near(lair.Id), "forest quá sức: ra cổng meadow " .. tostring(a.root().Position)); E.run(3); camp(); check(a.call("EquipHero", "novice"), "đổi về cấp 20"); E.run(1); check(near("forest"), "đủ cấp: ra cổng forest " .. tostring(a.root().Position)); E.run(3); camp(); check(a.call("EquipHero", "archer"), "về lại cung"); E.run(3.2); set(a, "Level", 20); camp(); a.call("EquipHero", "novice"); E.run(3.2); camp(); check(a.call("EquipHero", "archer") and d.Level == 20, "cung cấp 20 ở forest"); E.run(1); set(a, "Level", 11)
check((a.root().Position - CP.arrival(CP.ById.forest)).Magnitude < 25, "ra cổng forest: " .. tostring(a.root().Position)); E.run(3)
local z2 = T.cfg("Zones").ById.desert; a.goto(T.WM.ground(z2.Camp.X, z2.Camp.Y, 3)); E.run(0.3); E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); s.HurtAt = nil; T.data(a).Checkpoints.desert = nil; check(a.call("EquipHero", "novice"), "đổi ở desert"); E.run(1); check(T.WM.isSafe(a.root().Position.X, a.root().Position.Z), "chưa có cổng desert thì về thị trấn"); E.run(3)
fired = 0; a.hum().Health = 0; E.run(0.5); check(a.call("EquipHero", "archer") and d.Hero == "archer", "đổi lúc đang gục"); E.run(1); check(a.hum().Health > 0 and a.player.Character.Costume:GetAttribute("Hero") == "archer", "đang gục mà đổi thì đứng dậy ngay"); E.run(8); check(fired == 1 and a.hum().Health > 0 and a.player.Character.Costume:GetAttribute("Hero") == "archer", `gục rồi hồi sinh đúng 1 lần bằng nhân vật mới ({fired})`)
errs("hồi sinh")

-- đổi nhân vật là bỏ hết nhiệm vụ đang nhận; phần hướng dẫn thì giữ
local Q = T.cfg("Quests"); local at = Q.Starters + 2; E.run(3); set(a, "Quest", { Index = at, Progress = 3, Taken = true }); set(a, "Bounty", { Target = "slime", Count = 15, Progress = 12 })
check(a.call("EquipHero", "novice"), "đổi khi đang có nhiệm vụ"); E.run(1); check(d.Bounty.Target == nil and d.Quest.Index == at and d.Quest.Progress == 0 and not Q.taken(d) and not d.Quest.Dropped, `bỏ hết nhiệm vụ: {d.Bounty.Target} {d.Quest.Index} {d.Quest.Progress} {d.Quest.Taken}`); T.synced(a, "bỏ nhiệm vụ")
E.run(3); set(a, "Quest", { Index = 1, Progress = 0 }); check(Q.guiding(d), "đang hướng dẫn"); check(a.call("EquipHero", "archer"), "đổi lúc hướng dẫn"); E.run(1); check(Q.guiding(d) and d.Quest.Index == 1, "hướng dẫn giữ nguyên"); E.run(3); errs("nhiệm vụ khi đổi")

-- ===== 4. Của chung tài khoản dùng cấp cao nhất =====
set(a, "Level", 3); check(F.topLevel(d) == 20, "cao nhất 20"); local Ach = T.cfg("Achievements"); check(Ach.ById.level.Read(d) == 20, "thành tựu đọc cấp cao nhất")
set(a, "Items", { stone = 500, core = 50 }); set(a, "Coins", 1e9)
local r, why = a.call("UpgradeSkill", "archer", 4); check(r == false, "chiêu cuối của nhân vật cấp 3: " .. tostring(why)); E.run(0.3); r, why = a.call("UpgradeSkill", "novice", 1); check(r == true, "nâng chiêu cho nhân vật cấp 20 đang cất: " .. tostring(why))
set(a, "Quest", { Index = 1, Progress = 0, Taken = true }); for i, q in T.cfg("Quests").Main do if q.Type == "level" then set(a, "Quest", { Index = i, Progress = 0, Taken = true }); E.asServer(T.svc("QuestService").sync, a.player); check(d.Quest.Index > i or d.Quest.Progress == math.min(q.Count, 20), `nhiệm vụ cấp {q.Count}: {d.Quest.Index}/{d.Quest.Progress}`); break end end
T.synced(a, "của chung")

-- ===== 5. Thoát ra vào lại; dữ liệu cũ chưa có HeroLv =====
set(a, "Level", 7); set(a, "Xp", 5); E.run(0.5); E.leave(a.player); E.run(3)
local b = T.bot("An", { id = 4401 }); E.run(2); d = T.data(b); check(d.Hero == "archer" and d.Level == 7 and d.Xp == 5 and d.HeroLv.novice.Level == 20 and F.heroLevel(d, B) == 2, `vào lại: {d.Hero} {d.Level} {d.HeroLv.novice.Level}`)
check(b.call("EquipHero", "novice"), "đổi sau khi vào lại"); E.run(1); check(d.Level == 20 and d.Stats.Power == 6, "cấp cũ còn nguyên sau khi vào lại"); T.synced(b, "vào lại"); E.asServer(PS.bestPower, b.player); check(d.BestPower >= F.combatPower(d, 0), `điểm sức mạnh cao nhất được ghi: {d.BestPower}`)
-- người chơi cũ: nhân vật khởi đầu đang ở cấp 40, chọn lối đánh khác thì cấp đi theo
local c = T.bot("Cu", { id = 4402, fresh = true }); set(c, "Level", 40); set(c, { "Counters", "Kills" }, 50); check(c.call("ChooseStarter", "wizard"), "chọn lối đánh"); E.run(1); check(T.data(c).Level == 40 and T.data(c).Hero == "wizard" and F.heroLevel(T.data(c), "novice") == 1, "người cũ giữ cấp 40")
errs("vào lại"); E.leave(b.player); E.leave(c.player); E.run(2)

-- ===== 6. Cửa sổ Heroes =====
a = U.client("An", { id = 4401 }); M = a.mod("UI.Manager"); E.run(2); d = T.data(a); set(a, { "Heroes", "archer" }, 1); local St = a.mod("Controllers.State")
local function text(root) local out = {}; for _, x in root:GetDescendants() do if (D[x].class == "TextLabel" or D[x].class == "TextButton") and U.visible(x) then table.insert(out, x.Text) end end; return table.concat(out, "|") end
E.asClient(a.player, function() M.open("Heroes") end); E.run(1); local W = M.Windows.Heroes
check(text(W.Root):find("Lv.20", 1, true) and text(W.Root):find("Lv.7", 1, true) and text(W.Root):find("Lv.2", 1, true), "lưới ghi cấp từng nhân vật")
local function button(root, want) for _, x in U.buttons(root) do if U.visible(x) and U.label(x):find(want, 1, true) then return x end end; return nil end
local robin = T.cfg("Heroes").ById.archer.Name; local card = button(W.Root, robin); check(card ~= nil, "thẻ " .. robin); U.click(card); E.run(0.5)
local use = button(W.Root, "Respawn as Lv.7"); check(use ~= nil, "nút ghi cấp sẽ hồi sinh: " .. text(W.Root):sub(1, 200)); if L.check then L.check(W.Root) end
local n, body = 0, a.player.Character; U.click(use); E.run(0.3); check(find(M.Top, "Travel") ~= nil and text(find(M.Top, "Travel")):find("Level 7"), "màn chuyển cảnh ghi cấp"); U.click(use); E.run(2.5)
check(d.Hero == "archer" and d.Level == 7 and a.player.Character ~= body, "bấm nút thì đổi và hồi sinh"); check(not W.IsOpen and find(M.Top, "Travel") == nil, "cửa sổ đóng, màn chuyển cảnh gỡ hết"); check(St.Data.Level == 7 and St.Data.Hero == "archer", "máy người chơi nhận đúng cấp")
local hud = text(M.Main.Parent or M.Main); check(hud:find("7", 1, true) ~= nil, "HUD")
-- bị từ chối: cửa sổ giữ nguyên, màn mở lại
E.run(3); DS.session(a.player).PvpAt = E.now + 50; E.asClient(a.player, function() M.open("Heroes") end); E.run(1); U.click(button(W.Root, T.cfg("Heroes").ById.novice.Name)); E.run(0.4); U.click(button(W.Root, "Respawn as")); E.run(0.3); check(find(M.Top, "Travel") == nil, "bị chặn thì không phủ màn hình"); E.run(1.2)
check(d.Hero == "archer" and W.IsOpen and find(M.Top, "Travel") == nil, "bị chặn thì giữ nguyên cửa sổ"); DS.session(a.player).PvpAt = nil
E.asClient(a.player, function() M.open("Skills", "novice") end); E.run(1); check(text(M.Windows.Skills.Root):find("Lv.20", 1, true), "Skills ghi cấp của nhân vật đang xem"); T.synced(a, "cửa sổ"); errs("cửa sổ")
T.done(); process.exit(0)

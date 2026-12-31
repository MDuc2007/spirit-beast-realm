-- Nâng cấp vũ khí, thành tựu, báo boss và sự kiện, màn ra mắt nhân vật hiếm, cõi AFK phía người chơi
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process = require("@lune/process")
T.boot({ deferred = process.args[1] == "deferred" }); local DS, ES, check = T.svc("DataService"), T.svc("EnemyService"), T.check
local F, Weapons, Ach = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Weapons"), T.cfg("Achievements")
local EV = T.svc("EventService"); local runEvent = EV.run; EV.run = function() return true end
local RS = E.game:GetService("ReplicatedStorage")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local a = U.client("An", { id = 777 }); local M = a.mod("UI.Manager")
local function client(f, ...) E.asClient(a.player, f, ...) end
local function texts(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class:find("Text") and U.visible(x) then local t = D[x].props.Text; if t and t ~= "" then table.insert(out, tostring(t)) end end end; return out end
local function has(root, text) for _, t in texts(root) do if t:find(text, 1, true) then return true end end; return false end
local function press(root, text) for _, x in U.buttons(root) do if U.label(x):find(text, 1, true) then U.click(x); return true end end; return false end
local function child(root, name) for _, x in root:GetDescendants() do if D[x].name == name and U.visible(x) then return x end end; return nil end
local function errs(label) check(#E.errors == 0, "không lỗi script sau " .. label .. ": " .. tostring(E.errors[1] or "")) end
set(a, "Level", 60); set(a, "Coins", 1e9); set(a, "Gems", 5000); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(1)

-- 1. Nâng cấp vũ khí
T.market(a, "meadow"); check(a.call("BuyWeapon", "iron"), "mua vũ khí thường"); check(a.call("UpgradeWeapon", "galaxy") == false, "chưa có thì không nâng được")
check(a.call("UpgradeWeapon", "khong_co") == false and a.call("UpgradeWeapon", nil) == false and a.call("UpgradeWeapon", 5) == false, "gói tin sai bị từ chối")
set(a, "Items", {}); check(a.call("UpgradeWeapon", "iron") == false, "thiếu đá thì không nâng")
T.rich(a); local Upgrade = T.cfg("Upgrade"); local dps0 = F.damage(T.data(a))
for lv = 1, Weapons.MaxLevel do
	local plan = Upgrade.weapon("iron", lv - 1); local c0, had = T.data(a).Coins, table.clone(T.data(a).Items)
	local ok, got = a.call("UpgradeWeapon", "iron"); check(ok and got == lv, `lên +{lv}: {got}`); local right, cores = c0 - T.data(a).Coins == plan.Coins, 0; for _, x in plan.Items do right = right and had[x[1]] - T.data(a).Items[x[1]] == x[2]; if x[1] == "core" then cores = x[2] end end; check(right, "trừ đúng nguyên liệu +" .. lv)
	check((cores > 0) == (lv >= Weapons.CoreFrom), "Boss Core từ +" .. Weapons.CoreFrom .. ", ở +" .. lv); E.run(0.3)
end
check(a.call("UpgradeWeapon", "iron") == false, "đã tối đa"); check(F.damage(T.data(a)) > dps0 * 1.5, `mạnh lên {dps0} -> {F.damage(T.data(a))}`)
local tool = a.player.Character:FindFirstChild("Weapon"); check(tool and tool:GetAttribute("Glow") == 3, "vũ khí +15 phát sáng bậc 3: " .. tostring(tool and tool:GetAttribute("Glow"))); T.synced(a, "sau nâng cấp")
set(a, { "Items", "core" }, 0); set(a, { "WeaponLv", "iron" }, 5); check(a.call("UpgradeWeapon", "iron") == false, "+6 cần Boss Core")
T.rich(a, 500); set(a, { "WeaponLv", "iron" }, 0); client(function() M.open("Gear", "Weapon") end); E.run(1.5); local up; for _, x in U.buttons(M.Windows.Gear.Root) do if D[x].name == "Enhance" then up = x end end; check(up ~= nil, "có nút nâng cấp trong bảng Gear"); if up then U.click(up) end; E.run(1.5); check(T.data(a).WeaponLv.iron == 1, "bấm nút thì lên +1"); errs("bảng vũ khí"); client(M.close); E.run(0.5)

-- 2. Thành tựu
check(a.call("ClaimAchievement", "khong_co") == false, "thành tựu lạ bị từ chối"); local ids = {}; for _, d in Ach.List do check(not ids[d.Id], "id trùng " .. d.Id); ids[d.Id] = true; for t = 2, #d.Tiers do check(d.Tiers[t][1] > d.Tiers[t - 1][1], "bậc tăng dần " .. d.Id) end end
a.call("ClaimAchievement"); E.run(6); local first = Ach.ById.kills or Ach.List[1]; local kills0 = T.data(a).Counters.Kills
set(a, { "Counters", "Kills" }, 1e7); E.run(0.8); check(child(M.Top, "Trophy") ~= nil, "thẻ mở khoá thành tựu hiện"); local waiting = Ach.summary(T.data(a)); check(waiting > 0, "có thành tựu chờ nhận: " .. waiting)
client(function() M.open("Quests", "trophy") end); E.run(1.5); check(has(M.Windows.Quests.Root, "unlocked"), "thẻ thành tựu mở"); local g0 = T.data(a).Gems; check(press(M.Windows.Quests.Root, "Claim"), "có nút nhận"); E.run(1); check(T.data(a).Gems > g0, "nhận kim cương: " .. T.data(a).Gems - g0)
a.call("ClaimAchievement"); check(a.call("ClaimAchievement") == false, "không nhận 2 lần"); check((Ach.summary(T.data(a))) == 0, "hết thứ chờ"); T.synced(a, "sau thành tựu"); client(M.close); E.run(6); errs("thành tựu")
local again = T.bot("Binh", { id = 778 }); check((Ach.summary(T.data(again))) == 0 and again.call("ClaimAchievement") == false, "người mới chưa có gì để nhận")

-- 3. Báo boss (trùm sa mạc chỉ ra khi có bão cát: gọi bão, kéo dài cho đủ một lần hồi)
T.calm(); T.storm("desert").End += 600
local Bosses = a.mod("UI.Bosses"); check(#Bosses.List == 10, "10 trùm ngoài thế giới: " .. #Bosses.List); local entry; for _, x in Bosses.List do local v = RS:GetAttribute("Boss_" .. x.Def.Id); check(type(v) == "number", "máy chủ công bố " .. x.Def.Id); if x.Zone.Id == "desert" then entry = x end end
local boss; for _, e in ES.List do if e.Def.Id == entry.Def.Id then boss = e end end; check(boss ~= nil and Bosses.alive(entry), "trùm đang có mặt")
a.goto(boss.Pos + V3.new(0, 3, 20)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(0.5); E.asServer(ES.damage, boss, a.player, 1e15); E.run(1); check(not Bosses.alive(entry) and Bosses.left(entry) > 5, "hạ xong đếm giờ trở lại: " .. math.floor(Bosses.left(entry))); a.goto(T.WM.ground(20, 60, 3))
local Dots = a.mod("UI.Dots"); client(function() M.open("Events", "boss") end); E.run(1.5); check(has(M.Windows.Events.Root, "Returns in"), "bảng trùm ghi giờ trở lại"); check(has(M.Windows.Events.Root, "HERE NOW"), "bảng trùm ghi con đang có mặt"); client(M.close); E.run(0.5); check(Dots.Alerts == 0, "mở bảng thì xoá huy hiệu")
E.run(Bosses.left(entry) + 20, 0.1, function() return Bosses.alive(entry) end); check(Bosses.alive(entry), "trùm trở lại"); E.run(1); local card = child(M.Top, "Alert"); check(card ~= nil and has(card, entry.Def.Name), "thẻ báo trùm hiện"); check(Dots.Alerts == 1, "huy hiệu số: " .. Dots.Alerts); check(child(M.Hud, "Dot") ~= nil, "nút Menu có huy hiệu")
local Guide = a.mod("Controllers.Guide"); set(a, { "Checkpoints", entry.Zone.Id }, true); E.run(0.3); local was = a.root().Position; check(not press(card, "GO"), "thẻ báo trùm không có nút dịch chuyển"); client(function() a.mod("UI.Alerts").hunt(entry) end); E.run(2); check((a.root().Position - was).Magnitude < 30, "chỉ đường chứ không dịch chuyển"); a.goto(T.WM.ground(entry.Zone.Camp.X, entry.Zone.Camp.Y, 3)); E.run(2); check(Guide.Track and Guide.Track.Id == entry.Def.Id, "đang theo dấu"); check((V3.new(a.root().Position.X, 0, a.root().Position.Z) - V3.new(entry.Zone.Camp.X, 0, entry.Zone.Camp.Y)).Magnitude < 40, "đã tới vùng có trùm"); check(Guide.Distance ~= nil, "mũi tên có khoảng cách: " .. tostring(Guide.Distance))
for _, e in ES.List do if e.Def.Id == entry.Def.Id then boss = e end end; a.goto(boss.Pos + V3.new(0, 3, 20)); E.asServer(ES.damage, boss, a.player, 1e15); E.run(1); check(Guide.Track == nil, "trùm chết thì thôi theo dấu"); check(Dots.Alerts == 0, "huy hiệu tự hết"); errs("báo trùm")
set(a, "Level", 5); E.run(0.3); check(not Bosses.fits(entry, 5), "không báo trùm của vùng chưa mở"); set(a, "Level", 60)

-- 4. Báo sự kiện
E.run(16); EV.run = runEvent; E.asServer(EV.run, "invasion"); E.run(2.5); local shown; for _, x in M.Top:GetDescendants() do if D[x].name == "Alert" and has(x, T.cfg("Events").ById.invasion.Name) then shown = x end end; check(shown ~= nil, "thẻ báo sự kiện hiện"); check(Dots.Alerts >= 1, "huy hiệu sự kiện"); client(function() M.open("Events") end); E.run(1); check(Dots.Alerts == 0, "xem rồi thì hết huy hiệu"); client(M.close); E.run(1); errs("sự kiện")

-- 5. Màn ra mắt
local R = a.mod("UI.Reveal"); local n0 = a.events.Showcase or 0
for _, h in T.cfg("Heroes").List do if h.Rarity ~= "Common" then
	client(R.play, { { Kind = "hero", Id = h.Id, Rarity = h.Rarity, New = true } }); local saw, t = false, 0; repeat E.run(0.25); t += 0.25; saw = saw or child(M.Top, "Entrance") ~= nil or child(a.gui(), "Entrance") ~= nil until not R.Busy or t > 25 or (saw and t > 12)
	local rank = T.cfg("Rarities")[h.Rarity].Rank; check(saw == (rank >= 4), `{h.Name} ({h.Rarity}) {if saw then "có" else "không có"} màn ra mắt`)
	local UIS = E.game:GetService("UserInputService"); for _ = 1, 40 do if not R.Busy then break end; E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = E.Enum.KeyCode.Unknown, UserInputType = E.Enum.UserInputType.MouseButton1 }, false); for _, b in U.buttons(a.gui()) do if D[b].name == "Skip" or D[b].name == "Reveal" then U.click(b) end end; E.run(0.5) end; check(not R.Busy, "đóng màn mở " .. h.Name)
end end
errs("màn ra mắt")
set(a, "Gems", 1e6); for _ = 1, 40 do a.call("Summon", "hero", 10); set(a, "Gems", 1e6); E.run(0.3); if (a.events.Showcase or 0) > n0 then break end end; check((a.events.Showcase or 0) > n0, "quay trúng Legendary thì cả máy chủ thấy cột sáng"); local s1 = a.events.Showcase; local other; for id in T.data(a).Heroes do if id ~= T.data(a).Hero then other = id end end; E.run(4); a.call("EquipHero", other); E.run(1); check(a.events.Showcase == s1 + 1, "đổi nhân vật có hiệu ứng"); errs("cột sáng")

-- 6. Cõi AFK phía người chơi
local Afk = a.mod("UI.Afk"); a.goto(T.WM.ground(20, 60, 3)); E.run(3); client(Afk.toggle); E.run(4); check(Afk.Active and a.player:GetAttribute("Afk"), "vào AFK từ nút"); check(D[M.Hud].props.Enabled == false, "ẩn HUD"); check(has(M.Scene, "AFK"), "màn hình AFK"); check(a.root().Position.Y > 250, "ở cõi AFK"); check(a.player.Character:FindFirstChild("Weapon") == nil, "cất vũ khí khi AFK"); E.run(62); check(a.afk and a.afk.Minutes >= 1, "có thưởng mỗi phút")
check(press(M.Scene, "Leave"), "nút Leave AFK"); E.run(4); check(not Afk.Active and D[M.Hud].props.Enabled ~= false, "hiện lại HUD"); check(a.root().Position.Y < 250 and not a.root().Anchored, "về thế giới"); check(a.player.Character:FindFirstChild("Weapon") ~= nil, "cầm lại vũ khí"); errs("AFK"); T.synced(a, "cuối")
T.done()

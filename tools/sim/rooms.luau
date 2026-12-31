-- Dungeon nhiều phòng, raid, leo tầng: cửa, bẫy, rương, hạng, số mạng, khiên, vùng nổ, đồ riêng, tầng mốc, cửa sổ chọn chế độ
-- dùng: rooms <dungeon|raid|tower|ui> [deferred]
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3, isA = E.D, E.base.Vector3, E.isA
local process = require("@lune/process"); local part = process.args[1] or "dungeon"
T.boot({ deferred = process.args[2] == "deferred" })
local DS, ES, MS, PS, GS, check = T.svc("DataService"), T.svc("EnemyService"), T.svc("ModeService"), T.svc("ProgressService"), T.svc("GearService"), T.check
local F, Weapons, Modes, Raids, Spoils, Gear, Zones, Items = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Weapons"), T.cfg("Modes"), T.cfg("Raids"), T.cfg("Spoils"), T.cfg("Gear"), T.cfg("Zones"), T.cfg("Items")
T.svc("EventService").run = function() return true end
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function strong(b, level, power) set(b, "Level", level); set(b, "Stats", { Power = power or 3000, Vitality = 4000, Agility = 0, Luck = 0 }); set(b, { "Weapons", "galaxy" }, true); set(b, "Weapon", "galaxy"); E.asServer(PS.refresh, b.player); E.run(0.3) end
local function rooms() local n = 0; for _, m in E.workspace:GetChildren() do if m.Name:match("^Room_") then n += 1 end end; return n end
local function doors() local out = {}; for _, m in E.workspace:GetChildren() do if m.Name:match("^Room_") then for _, x in m:GetDescendants() do if D[x].name == "Door" then table.insert(out, x) end end end end; return out end
local function foes() local out = {}; for _, e in ES.List do if e.Group and not e.Dead then table.insert(out, e) end end; return out end
local function errs(label) check(#E.errors == 0, "không lỗi script sau " .. label .. ": " .. tostring(E.errors[1] or "")) end
local function roomOf(b) return DS.session(b.player).Room end
local function kill(b, e) E.asServer(ES.damage, e, b.player, 1e15) end
local function killAll(b) for _, e in foes() do kill(b, e) end end
local function until_(f, limit) local t0 = E.now; while not f() and E.now - t0 < limit do E.run(0.25) end; return f() end
local function gearOf(b, setId) local n = 0; for _, g in T.data(b).Gear do if g.Set == setId then n += 1 end end; return n end
local function noted(b, text) for _, t in b.notes or {} do if tostring(t):find(text, 1, true) then return true end end; return false end

if part == "dungeon" then
	-- cấu hình bảng rơi
	for zi in Zones.List do for d = 1, 3 do local plan = Spoils.dungeon(zi, d, "S"); check(Weapons.ById[plan.Weapon.Id] and Gear.SetById[plan.Gear.Set], "bảng rơi dungeon hợp lệ"); for _, it in plan.Items do check(Items.ById[it.Id] and it.Min <= it.Max and it.Chance > 0 and it.Chance <= 1, "vật phẩm hợp lệ " .. it.Id) end end end
	check(Spoils.rank(100, 0, 1) == "S" and Spoils.rank(100, 1, 1) == "A" and Spoils.rank(9999, 0, 1) == "B" and Spoils.rank(300, 0, 3) == "S", "hạng theo thời gian, số lần gục, độ khó")
	local a, b = T.bot("An", { id = 777 }), T.bot("Binh", { id = 778 }); E.run(3); strong(a, 60); strong(b, 60)
	check(a.call("ModeCreate", "dungeon", "khong_co") == false and a.call("ModeCreate", "dungeon", "meadow", 9) == false and a.call("ModeCreate", "dungeon", nil, {}) == false, "gói tin sai bị từ chối"); check(roomOf(a) == nil, "không tạo phòng từ gói tin sai")
	check(a.call("ModeCreate", "dungeon", "forest", 2), "mở dungeon"); local _, list = b.call("ModeList"); check(list[1].Max == 6 and list[1].Title:find("Hard"), "tên phòng có độ khó: " .. tostring(list[1].Title)); check(b.call("ModeJoin", list[1].Id), "vào chung")
	a.call("ModeStart"); E.run(3); local room = roomOf(a); check(room and #room.Layout.Cells == 5 and #room.Layout.Links == 4, "5 phòng, 4 lối đi"); check(room.Layout.Cells[1].Kind == "fight" and room.Layout.Cells[5].Kind == "boss", "phòng đầu và cuối")
	local kinds = {}; for i = 2, 4 do kinds[room.Layout.Cells[i].Kind] = true end; check(kinds.trap and kinds.treasure and kinds.elite, "đủ phòng bẫy, kho báu, tinh nhuệ")
	check((a.root().Position - room.Layout.Cells[1].Entry).Magnitude < 14, "đứng ở phòng đầu"); check(a.mode.Lives == 2, "2 mạng: " .. tostring(a.mode.Lives)); check(#doors() == 8, "8 cửa: " .. #doors())
	local core0, g0, w0, hp = T.data(b).Items.core or 0, gearOf(b, "delver"), T.count(T.data(b).Gear), nil
	-- chết một lần: hồi sinh ngay trong phòng, mất 1 mạng
	b.hum().Health = 0; E.run(7); check(b.mode ~= nil and b.mode.Lives == 1, "gục còn 1 mạng: " .. tostring(b.mode and b.mode.Lives)); check(b.root().Position.X > 2000 and b.hum().Health > 0, "sống lại trong dungeon")
	for i, cell in room.Layout.Cells do
		check(room.Area == cell, "đang ở phòng " .. i); check(room.Goal == nil, "chưa có mũi tên khi còn quái"); until_(function() return #foes() > 0 end, 5)
		for _, e in foes() do check(math.abs(e.Pos.X - cell.Center.X) < cell.Half and math.abs(e.Pos.Z - cell.Center.Z) < cell.Half, "quái sinh trong phòng " .. i) end
		if i < 5 then check(room.Layout.Links[i].Exit.Model:GetAttribute("Open") ~= true, "cửa ra còn khoá"); check(room.Layout.Links[i].Exit.Wall.CanCollide, "tường chắn cửa") end
		if cell.Kind == "trap" then -- đứng giữa bẫy thì mất máu, đứng ngoài vòng thì không
			for _, e in foes() do e.StunUntil = E.now + 60; if e.Pos then e.Pos = cell.Center + V3.new(cell.Half - 6, 0.2, cell.Half - 6) end end
			a.goto(cell.Center + V3.new(-6, 3, -6)); a.hum().Health = a.hum().MaxHealth; local n0 = a.events.Telegraph or 0; local low = 1; for _ = 1, 24 do E.run(0.25); low = math.min(low, a.hum().Health / a.hum().MaxHealth) end
			check((a.events.Telegraph or 0) > n0, "bẫy báo trước"); check(low < 1, "bẫy gây sát thương: " .. low)
		end
		local loot0 = a.events.BossLoot or 0
		until_(function() killAll(a); return #foes() == 0 and (room.Goal ~= nil or room.State ~= "running") end, 12)
		if cell.Kind == "treasure" then check(cell.Chest:GetAttribute("Open") == true, "rương mở"); check((a.events.BossLoot or 0) == loot0 + 1 and a.last.BossLoot[2] == "TREASURE", "rương rơi đồ") end
		if i < 5 then
			check(room.Goal ~= nil and a.mode.Goal ~= nil, "có mũi tên sang phòng " .. i + 1); check(room.Layout.Links[i].Exit.Model:GetAttribute("Open") == true and room.Layout.Links[i].Enter.Model:GetAttribute("Open") == true, "cửa mở"); check(not room.Layout.Links[i].Exit.Wall.CanCollide, "đi qua được")
			a.goto(room.Goal + V3.new(0, 3, 6)); E.run(if i == 1 then 9 else 1.5); if i > 1 then b.goto(room.Layout.Cells[i + 1].Entry + V3.new(0, 3, 6)); E.run(1.5) end
			check(room.Layout.Links[i].Enter.Model:GetAttribute("Open") ~= true, "cửa sau lưng đóng lại"); local c2 = room.Layout.Cells[i + 1]; check(math.abs(b.root().Position.Z - c2.Center.Z) < c2.Half, "người đi sau được kéo vào")
		end
	end
	E.run(1); check(a.mode and a.mode.State == "ended" and a.mode.Won and a.mode.Rank == "A", "thắng, hạng A vì có người gục: " .. tostring(a.mode and a.mode.Rank)); check(T.data(b).Counters.Dungeons == 1, "đếm dungeon"); check(T.count(T.data(b).Gear) >= w0 + 4, "rương 1 + trùm 3 món trang bị: " .. T.count(T.data(b).Gear) - w0); check((T.data(b).Items.stone or 0) > 0, "có đá")
	for _, g in T.data(b).Gear do if g.Set == "delver" then check(F.gearTier(g) == 2, "đồ Delver bậc 2") end end
	E.run(10); check(rooms() == 0 and a.mode == nil and roomOf(a) == nil, "dọn phòng"); T.synced(a, "sau dungeon"); errs("dungeon")
	-- hết mạng thì bị đưa ra ngoài
	E.run(1); check(b.call("ModeCreate", "dungeon", "meadow", 1), "mở lại"); b.call("ModeStart"); E.run(4); b.hum().Health = 0; E.run(7); b.hum().Health = 0; E.run(7); check(b.mode ~= nil and b.mode.Lives == 0, "còn 0 mạng vẫn đánh tiếp"); b.hum().Health = 0; E.run(9); check(b.mode == nil and b.root().Position.X < 2000, "hết mạng thì ra ngoài"); check(rooms() == 0, "phòng trống được dọn"); errs("hết mạng")
	-- nhiều lượt: đồ riêng của dungeon rơi ra, cột mốc nhiệm vụ không lỗi
	E.asServer(function() local R = T.mod("ServerScriptService.Server.Modes.Rewards"); for i = 1, 60 do R.roll(a.player, Spoils.dungeon(6, 3, "S"), 150, "test") end end); check(gearOf(a, "delver") > 20, "đồ Delver: " .. gearOf(a, "delver")); check(T.data(a).Weapons[Spoils.dungeon(6, 3, "S").Weapon.Id], "60 lượt Nightmare có vũ khí trùm"); T.synced(a, "sau 60 lượt"); errs("60 lượt")
elseif part == "raid" then
	for i, r in Raids.List do local plan = Spoils.raid(r.Id); check(Weapons.ById[plan.Weapon.Id].Raid == r.Id and Weapons.ById[plan.Weapon.Id].Cost == nil, "vũ khí riêng " .. r.Id); check(r.Boss.Boss and r.Boss.Level > r.Level, "trùm " .. r.Id) end
	local list = {}; for i = 1, 8 do list[i] = T.bot("P" .. i, { id = 800 + i }) end; E.run(3); local a, b = list[1], list[2]; for _, x in list do strong(x, 30) end
	set(b, "Level", 12); check(a.call("ModeCreate", "raid", "worldeater") == false, "chưa đủ cấp cho World Eater"); check(a.call("ModeCreate", "raid", "meadow") == false and a.call("ModeCreate", "raid") == false, "raid lạ bị từ chối"); check(b.call("ModeCreate", "raid", "colossus") == false, "cấp 12 chưa tạo được raid cấp 20")
	check(a.call("ModeCreate", "raid", "colossus"), "tạo raid"); local _, rl = b.call("ModeList"); check(rl[1].Max == 8, "tối đa 8 người"); check(b.call("ModeJoin", rl[1].Id) == false, "cấp 12 không vào được"); set(b, "Level", 30); for i = 2, 8 do check(list[i].call("ModeJoin", rl[1].Id), "người " .. i .. " vào") end
	a.call("ModeStart"); E.run(4); local room = roomOf(a); local boss = foes()[1]; check(boss and boss.Def.Id == "raid_colossus", "trùm raid"); local solo = F.enemyHp(boss.Def) * Modes.raid.BossHp; check(math.abs(boss.MaxHp / solo - (1 + 7 * Modes.raid.HpPerPlayer)) < 0.05, "máu theo 8 người: " .. boss.MaxHp / solo); check(a.mode.Lives == 3, "3 mạng")
	-- đòn lớn: thiên thạch rồi nổ cả sân
	local seen = until_(function() return (a.events.Telegraph or 0) > 0 end, 14); check(seen, "có thiên thạch"); seen = until_(function() return (a.events.Blast or 0) > 0 end, 40); check(seen, "có đòn nổ cả sân"); check((b.events.Blast or 0) == a.events.Blast, "cả phòng cùng thấy")
	local spots, sr = a.last.Blast[3], a.last.Blast[4]; check(#spots == 2 and sr == Modes.raid.Blast.Radius, "2 vòng xanh"); a.goto(spots[1] + V3.new(0, 3, 0)); local far = room.Origin + V3.new(0, 3, 0); for _, s in spots do if (s - far).Magnitude < sr + 6 then far = room.Origin + (room.Origin - s).Unit * 40 + V3.new(0, 3, 0) end end; b.goto(far)
	for _, x in list do x.hum().Health = x.hum().MaxHealth end; boss.StunUntil = E.now + 6; local ha, hb = 1, 1; for _ = 1, 16 do boss.StunUntil = E.now + 3; E.run(0.25); if E.now then ha = math.min(ha, a.hum().Health / a.hum().MaxHealth); hb = math.min(hb, b.hum().Health / b.hum().MaxHealth) end end
	check(hb < 1, "đứng ngoài vòng xanh thì trúng: " .. hb); check(ha == 1, "trong vòng xanh thì không: " .. ha)
	-- khiên
	local function hit(x, frac) E.asServer(ES.damage, boss, x.player, boss.MaxHp * frac) end
	for phase, at in { 0.66, 0.33 } do
		hit(if phase == 1 then b else a, boss.Hp / boss.MaxHp - at + 0.01); E.run(0.6); check(boss.Shield == true and boss.Part:GetAttribute("Shield") == true, "khiên lần " .. phase); local h0 = boss.Hp; hit(a, 0.2); check(boss.Hp == h0, "khiên chặn sát thương")
		local gems, adds = {}, 0; for _, e in foes() do if e.Def.Id == "raidcrystal" then table.insert(gems, e) elseif e ~= boss then adds += 1 end end; check(#gems == 3 and adds >= 5, `3 pha lê và quái phụ: {#gems}/{adds}`); check(room.Stage == "Break the crystals" and a.mode.Banner ~= nil, "báo phá pha lê")
		local p0 = gems[1].Pos; E.run(2); check((gems[1].Pos - p0).Magnitude < 0.01, "pha lê đứng yên"); kill(a, gems[1]); kill(a, gems[2]); E.run(0.6); check(boss.Shield, "còn 1 viên thì vẫn còn khiên"); kill(b, gems[3]); E.run(0.6); check(not boss.Shield and boss.Part:GetAttribute("Shield") == false, "vỡ hết thì mất khiên"); h0 = boss.Hp; E.asServer(ES.damage, boss, a.player, 1000); check(h0 - boss.Hp > 1200, "choáng: nhận thêm 30%: " .. h0 - boss.Hp)
	end
	list[8].call("ModeLeave"); E.run(0.5); local c0 = {}; for i, x in list do c0[i] = T.data(x).Items.core or 0 end; local g0 = gearOf(a, "titan"); kill(a, boss); E.run(1.5)
	check(a.mode and a.mode.Won and a.mode.Stage:find("MVP P"), "thắng: " .. tostring(a.mode and a.mode.Stage)); check(#foes() == 0, "quái phụ biến mất"); local gained = {}; for i, x in list do gained[i] = (T.data(x).Items.core or 0) - c0[i] end; check(gained[8] == 0, "người rời không có thưởng"); local mvp = tonumber(a.mode.Stage:match("MVP P(%d)")); check(gained[mvp] >= 3, `MVP {mvp} nhận {gained[mvp]} core`); for i = 1, 7 do check(gained[i] >= 2 and T.data(list[i]).Counters.Raids == 1, "người " .. i .. " có thưởng") end; check(noted(list[mvp], "Raid MVP"), "báo MVP")
	E.run(11); check(rooms() == 0, "dọn phòng raid"); T.synced(a, "sau raid"); errs("raid")
	-- vũ khí chắc chắn ở lượt 8
	local key = Raids.List[1].Boss.Id; local worst = 0; E.asServer(function() local R = T.mod("ServerScriptService.Server.Modes.Rewards"); for i = 1, 7 do local x = list[i]; set(x, { "Weapons", "colossusmaul" }, nil); set(x, { "BossLuck", key }, 0); local n = 0; repeat n += 1; R.roll(x.player, Spoils.raid("colossus"), 24, "Stone Colossus") until T.data(x).Weapons.colossusmaul or n > 20; worst = math.max(worst, n) end end); check(worst <= 8, "muộn nhất lượt " .. worst)
	check(gearOf(a, "titan") > g0, "đồ Titan"); for _, g in T.data(a).Gear do if g.Set == "titan" then check(F.gearTier(g) == 3, "đồ Titan bậc 3") end end; check(a.call("BuyWeapon", "stormfang") == false, "không mua được vũ khí raid"); set(a, "Coins", 1e12); set(a, "Level", 200); check(a.call("BuyWeapon", "stormfang") == false, "đủ tiền cũng không mua được")
	for _, r in { "leviathan", "worldeater" } do check(a.call("ModeCreate", "raid", r), "tạo " .. r); a.call("ModeStart"); E.run(4); check(foes()[1].Def.Id == "raid_" .. r, "trùm " .. r); for _ = 1, 40 do E.run(0.5); if not a.mode or a.mode.State == "ended" then break end; for _, e in foes() do if e.Def.Id == "raidcrystal" or not e.Def.Boss then kill(a, e) else E.asServer(ES.damage, e, a.player, e.MaxHp * 0.15) end end end; check(T.data(a).Counters.Raids >= 2, "thắng " .. r); E.run(12) end
	-- hết giờ là thua
	a.call("ModeCreate", "raid", "colossus"); a.call("ModeStart"); E.run(4); roomOf(a).Deadline = E.now - 1; local n0 = T.data(a).Counters.Raids; E.run(1); check(a.mode == nil or not a.mode.Won, "hết giờ thì thua"); E.run(6); check(T.data(a).Counters.Raids == n0 and rooms() == 0, "không tính lượt thua"); T.synced(a, "cuối raid"); errs("cuối raid")
elseif part == "tower" then
	check(Spoils.startFloor(0) == 1 and Spoils.startFloor(9) == 1 and Spoils.startFloor(10) == 11 and Spoils.startFloor(37) == 31 and Spoils.startFloor(37, 5) == 1 and Spoils.startFloor(37, 999) == 31 and Spoils.startFloor(37, -4) == 1 and Spoils.startFloor(37, 0 / 0) == 31 and Spoils.startFloor(37, "x") == 31 and Spoils.startFloor(37, math.huge) == 31 and Spoils.startFloor(37, 24) == 21, "tầng bắt đầu")
	local a, b = T.bot("An", { id = 777 }), T.bot("Binh", { id = 778 }); E.run(3); strong(a, 60); strong(b, 60); set(a, "BestFloor", 12)
	check(a.call("ModeCreate", "tower", nil, 11), "vào từ tầng 11"); local _, rl = b.call("ModeList"); check(b.call("ModeJoin", rl[1].Id), "Bình vào chung"); a.call("ModeStart"); E.run(4); local room = roomOf(a); check(room.Floor == 11 and room.Stage == "Floor 11", "bắt đầu tầng 11: " .. tostring(room.Stage)); check(foes()[1].Def.Level == Spoils.floorLevel(11), "quái cấp 31")
	local zone0 = room.Zone
	for f = 11, 16 do
		check(until_(function() return room.Stage == "Floor " .. f and #foes() > 0 end, 8), "tới tầng " .. f); if f == 15 then check(#foes() == 1 and foes()[1].Def.Boss, "tầng 15 có trùm"); check(a.mode.Banner and a.mode.Banner[2] == "Boss floor", "báo tầng trùm") end
		local s0 = T.count(T.data(b).Gear); a.hum().Health = a.hum().MaxHealth * 0.3; killAll(a); E.run(0.6); if f == 15 then check(T.count(T.data(b).Gear) == s0 + 1, "tầng trùm chắc chắn 1 trang bị"); check(b.last.BossLoot[2] == "FLOOR 15", "bảng đồ rơi tầng 15") end; check(a.hum().Health > a.hum().MaxHealth * 0.5, "hồi máu sau mỗi tầng")
	end
	check(T.data(a).BestFloor == 16 and T.data(b).BestFloor == 16, "kỷ lục"); check(T.data(a).Weapons.skysaber and T.data(b).Weapons.skysaber, "Sky Saber ở mốc tầng 15"); check(room.Zone ~= zone0, "đổi khung cảnh sau tầng 15"); check(not T.data(a).Weapons.sunpiercer, "chưa tới mốc 35")
	b.hum().Health = 0; E.run(8); check(b.mode == nil and b.root().Position.X < 2000, "tháp: gục là ra ngoài"); check(a.mode ~= nil, "người còn lại leo tiếp"); a.call("ModeLeave"); E.run(4); check(a.mode == nil and rooms() == 0, "tự rời, dọn phòng"); T.synced(a, "sau tháp"); T.synced(b, "sau tháp B"); errs("tháp")
	-- đã qua mốc từ trước bản này: vẫn nhận vũ khí ở lượt leo kế tiếp
	set(a, "BestFloor", 62); a.call("ModeCreate", "tower", nil, 61); a.call("ModeStart"); E.run(4); killAll(a); E.run(1); check(T.data(a).Weapons.sunpiercer and T.data(a).Weapons.heavensedge, "nhận bù vũ khí mốc 35 và 60"); a.call("ModeLeave"); E.run(4); set(b, "Coins", 1e12); set(b, "Level", 200); check(b.call("BuyWeapon", "sunpiercer") == false and not T.data(b).Weapons.sunpiercer, "không mua được vũ khí tháp"); check(Spoils.nextMilestone(62) ~= nil and Spoils.nextMilestone(100) == nil and Spoils.nextMilestone(20).Id == "sunpiercer", "mốc kế tiếp")
	E.asServer(function() local R = T.mod("ServerScriptService.Server.Modes.Rewards"); for f = 1, 60 do R.roll(a.player, Spoils.floor(f), Spoils.floorLevel(f), "tower") end end); check(gearOf(a, "skybound") > 3, "đồ Skybound: " .. gearOf(a, "skybound")); local tiers = {}; for _, g in T.data(a).Gear do if g.Set == "skybound" then tiers[F.gearTier(g)] = true end end; check(T.count(tiers) >= 2, "đồ Skybound nhiều bậc")
	local uid, g = next(T.data(a).Gear); for id, x in T.data(a).Gear do if x.Set == "skybound" then uid, g = id, x end end; check(a.call("WearGear", uid), "mặc đồ Skybound"); E.run(0.5); check(F.gearName(g):find(" [IVX]+$") ~= nil, "tên có bậc: " .. F.gearName(g)); T.rich(a); check(a.call("EnhanceGear", uid), "cường hoá"); T.synced(a, "cuối tháp"); errs("cuối tháp")
else
	-- cửa sổ chọn chế độ, HUD, hiệu ứng cửa, mũi tên, khiên, vùng nổ phía người chơi
	local a = U.client("An", { id = 777 }); local M = a.mod("UI.Manager"); strong(a, 80); set(a, "BestFloor", 23); E.run(1)
	local function client(f, ...) E.asClient(a.player, f, ...) end
	local function texts(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class:find("Text") and U.visible(x) then local t = D[x].props.Text; if t and t ~= "" then table.insert(out, tostring(t)) end end end; return out end
	local function has(root, text) for _, t in texts(root) do if t:find(text, 1, true) then return true end end; return false end
	local function press(root, text) for _, x in U.buttons(root) do if U.label(x):find(text, 1, true) then U.click(x); E.run(0.8); return true end end; return false end
	local W = function() return M.Windows.Modes.Root end
	client(function() M.open("Modes") end); E.run(1.5); check(has(W(), "Possible drops") and has(W(), "Slime Cave"), "mở bảng chế độ"); for _, id in { "dungeon", "raid", "tower", "boss", "rush", "arena", "afk" } do local name = (if id == "afk" then Modes.Afk else Modes[id]).Name; check(press(W(), name), "bấm " .. name); check(has(W(), name), "hiện " .. name); errs("bảng " .. name) end
	press(W(), "Dungeon"); check(has(W(), "Delver") and has(W(), "3.5%"), "bảng rơi dungeon có tỉ lệ"); press(W(), "Nightmare"); check(has(W(), "12%"), "Nightmare 12%")
	press(W(), "Raid"); check(has(W(), "12%") and has(W(), "guaranteed by clear 8"), "raid ghi lượt chắc chắn"); press(W(), "Lv.140"); check(has(W(), "Requires Lv.140"), "raid khoá theo cấp"); press(W(), "Endless Tower"); check(has(W(), "Start at floor 21"), "bắt đầu cao nhất tầng 21"); press(W(), "-10"); check(has(W(), "Start at floor 11"), "lùi 10 tầng"); press(W(), "+10"); press(W(), "+10"); check(has(W(), "Start at floor 21"), "không vượt quá mốc"); check(has(W(), "Floor 35"), "mốc vũ khí kế tiếp")
	client(function() M.close() end); E.run(0.5); client(function() M.open("Modes", { Mode = "raid", Raid = "leviathan" }) end); E.run(1); check(has(W(), "Storm Leviathan Lv.72"), "mở thẳng raid"); check(press(W(), "Create room"), "tạo phòng raid"); E.run(1); check(roomOf(a) and roomOf(a).Raid.Id == "leviathan", "phòng leviathan"); check(has(M.Hud, "1/8"), "HUD: 1/8"); a.call("ModeStart"); E.run(5)
	local A = a.mod("Controllers.Ambience"); check(A.Scene == "raid", "trời raid: " .. tostring(A.Scene)); local boss = foes()[1]; local V = a.mod("Controllers.EnemyRenderer"); check(V.boss(a.root().Position) ~= nil, "thanh máu trùm"); check(has(M.Hud, "❤️ 3"), "HUD ghi số mạng")
	E.asServer(ES.damage, boss, a.player, boss.MaxHp * 0.4); E.run(1); check(has(M.Hud, "SHIELDED"), "thanh máu báo khiên"); local view; for _, v in V.List do if v.Def.Id == "raid_leviathan" then view = v end end; check(view and view.Shield == true, "hình trùm có khiên"); for _, e in foes() do if e ~= boss then kill(a, e) end end; E.run(1); check(not has(M.Hud, "SHIELDED"), "hết khiên"); check(until_(function() return (a.events.Blast or 0) > 0 end, 45), "vùng nổ"); E.run(5); errs("raid phía người chơi"); a.call("ModeLeave"); E.run(5); check(A.Scene == nil, "trả lại trời ngoài")
	client(function() M.open("Modes", { Mode = "dungeon", Zone = "desert" }) end); E.run(1); check(press(W(), "Create room"), "tạo dungeon"); a.call("ModeStart"); E.run(4); local room = roomOf(a); local R = a.mod("Controllers.Rooms"); local function dot() for _, g in a.gui():GetChildren() do if D[g].name == "Tracker" then return g.Sheet.Dot end end; return nil end; check(R.Goal == nil and not U.visible(dot()), "chưa có chấm chỉ đường"); local exit = room.Layout.Links[1].Exit.Model; local bar; for _, x in exit:GetChildren() do if D[x].name == "Bar" then bar = x; break end end; local y0 = bar.Position.Y
	until_(function() killAll(a); return room.Goal ~= nil end, 12); E.run(1.5); check(R.Goal ~= nil, "có phòng kế tiếp"); check(U.visible(dot()), "chấm đỏ chỉ sang phòng"); check(E.workspace:FindFirstChild("RoomArrow") == nil, "không còn khối mũi tên"); check(has(M.Hud, "Follow the red dot"), "HUD chỉ đường"); check(bar.Position.Y > y0 + 6 and bar.Size.Y < 2, "song sắt rút lên " .. bar.Position.Y - y0); check(A.Scene == "dungeon", "trời dungeon")
	for i = 2, 5 do a.goto(room.Goal + V3.new(0, 3, 6)); E.run(2); check(R.Goal == nil and not U.visible(dot()), "chấm tắt ở phòng " .. i); until_(function() killAll(a); return room.Goal ~= nil or room.State ~= "running" end, 14) end
	E.run(1.2); check(has(M.Top, "Rank S"), "bảng RANK"); check(U.visible(M.Hud) and not has(M.Top, "PHARAOH'S TOMB"), "đồ rơi chờ chữ RANK tắt"); E.run(3.6); E.run(2, nil, function() return has(M.Top, "PHARAOH'S TOMB") end); check(has(M.Top, "PHARAOH'S TOMB"), "danh sách đồ rơi"); check(math.abs(bar.Position.Y - y0) < 40, "không lệch"); E.run(12); check(A.Scene == nil and roomOf(a) == nil, "xong về thế giới"); errs("dungeon phía người chơi")
end
print(part); T.done()

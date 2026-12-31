local T = require("./common")
local E = T.E
local process = require("@lune/process")
local mode = process.args[1] or "live"
T.boot({ studio = mode == "studio", deferred = mode == "deferred" })
local DS, F = T.svc("DataService"), T.mod("ReplicatedStorage.Shared.Formulas")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local check = T.check

local a, b, c = T.bot("An"), T.bot("Binh"), T.bot("Chi")
E.run(3)
check(a.root() ~= nil, "An có nhân vật")
check(a.player.Character:FindFirstChild("Weapon") ~= nil, "có vũ khí")
check(a.player.Character:FindFirstChild("Costume") ~= nil, "có trang phục")
check(a.root().Position.Magnitude < 200, "An ở thị trấn: " .. tostring(a.root().Position))

-- 1. Đánh quái
local ES = T.svc("EnemyService")
local function nearestEnemy(kind) for _, e in ES.List do if e.Def.Id == kind then return e end end end
local first = T.cfg("Enemies").ByZone.meadow[1]
local t0, kills = E.now, T.data(a).Counters.Kills
while E.now - t0 < 90 do
	local e = nearestEnemy(first.Id)
	if e and a.root() then
		if (e.Pos - a.root().Position).Magnitude > 8 then a.goto(e.Pos + E.base.Vector3.new(4, 3, 0)) end
		a.send("Attack", (e.Pos - a.root().Position))
	end
	E.run(0.2)
end
local d = T.data(a)
print(`90s cày tay: hạ {d.Counters.Kills - kills}, cấp {d.Level}, vàng {d.Coins}, xp {d.Xp}, quest {d.Quest.Index}/{d.Quest.Progress}`)
check(d.Counters.Kills > 5, "hạ được quái"); check(d.Coins > 0, "có vàng"); check(d.Level > 1, "lên cấp")
check((a.events.Loot or 0) > 0 and (a.events.Hits or 0) > 0, "nhận sự kiện Loot/Hits")
T.synced(a, "sau khi cày")

-- chống gian lận tốc độ: spam 100 đòn/giây
local e = nearestEnemy(first.Id)
local dealt0 = a.events.Hits or 0
for i = 1, 60 do e = nearestEnemy(first.Id); if e then a.goto(e.Pos + E.base.Vector3.new(3, 3, 0)) end; for _ = 1, 4 do a.send("Attack", E.base.Vector3.new(1, 0, 0)) end; E.step() end
check((a.events.Hits or 0) - dealt0 <= 2 * 2 + 3, `spam đánh bị chặn ({(a.events.Hits or 0) - dealt0} đòn/2s)`)
a.send("Attack", "rác"); a.send("Attack", E.base.Vector3.new(0 / 0, 0, 0)); a.send("UseSkill", 99, nil); a.send("UseSkill", "x"); a.send("Sprint", {}); E.run(1)

-- 2. Lệnh rác
local keepLevel = T.data(a).Level; E.asServer(T.svc("DataService").set, a.player, "Level", math.min(keepLevel, 4)) -- tháp mở từ cấp 5: giữ dưới mốc để phép thử không phụ thuộc may rủi
for _, args in { { "Nope" }, { "AddStat", "Power", 0 / 0 }, { "AddStat", "Power", -5 }, { "AddStat", "zzz", 1 }, { "Hatch", "x", 1 }, { "Hatch", nil, nil }, { "Hatch", 5, 1e9 }, { "Summon", "hero", 7 }, { "Summon", "HardPity", 1 }, { "Summon", "SoftPity", 10 }, { "BuyItem", "stone", -5 }, { "BuyItem", "luck", 1.5 }, { "BuyWeapon", "zzz" }, { "BuyWeapon" }, { "Teleport", "crystal" }, { "Teleport", 5 }, { "Teleport" }, { "WearGear", 1 }, { "EnhanceGear", {} }, { "SalvageGear", "x" }, { "FusePet", 4 }, { "TradeRequest", a.player.UserId }, { "TradeRequest", "x" }, { "TradeRespond", 1, true }, { "TradeToggle", "Coins", "x" }, { "TradeGems", 5 }, { "TradeConfirm" }, { "ModeCreate", "tower", 1, 1 }, { "ModeCreate", "boss", "meadow", 9 }, { "ModeCreate", "boss", {}, 1 }, { "ModeJoin", 999 }, { "ModeJoin" }, { "ModeStart" }, { "UseItem", "stone" }, { "UseItem", 4 }, { "Rebirth" }, { "EquipHero", "phoenix" }, { "EquipHero" }, { "SetSetting", "Sfx", 5 }, { "SetSetting", "Hack", true }, { "TakeQuest", "meadow" }, { "TakeQuest", 5 }, { "TakeQuest" }, { "TakeHunt", "meadow", "zzz" }, { "TakeHunt", "zzz", "slime" }, { "TakeHunt" }, { "MerchantBuy", 1, 1 }, { "MerchantBuy" } } do
	local errs = #E.warns
	E.run(0.15)
	local ok = a.call(table.unpack(args, 1, 4))
	check(#E.warns == errs, "lệnh rác gây lỗi: " .. tostring(args[1]) .. " " .. tostring(args[2]))
	if args[1] ~= "AddStat" then check(ok == false, "lệnh rác được chấp nhận: " .. tostring(args[1]) .. " " .. tostring(args[2])) end
end

-- 3. Kinh tế
for _, x in { a, b, c } do set(x, "Coins", 5e6); set(x, "Gems", 5000); set(x, "Level", 60); set(x, "StatPoints", 100) end
E.run(0.2)
local gems = T.data(a).Gems
local Gacha, Rar = T.cfg("Gacha"), T.cfg("Rarities")
local best, results = 0, 0
for i = 1, 5 do
	local ok, res = a.call("Summon", "hero", 10)
	if ok then results += #res; local good = 0; for _, r in res do if Rar[r.Rarity].Rank >= Rar[Gacha.hero.SoftPity.Rarity].Rank then good += 1 end end; check(good >= 1, "x10 có ít nhất 1 " .. Gacha.hero.SoftPity.Rarity) end
	E.run(0.3)
end
check(results == 50, "quay 50 lượt"); check(gems - T.data(a).Gems <= 4500 and gems - T.data(a).Gems >= 4500 - 1500, `trừ kim cương: {gems - T.data(a).Gems}`)
set(a, "Gems", 5000); E.run(0.1)
a.goto(T.WM.ground(0, 0, 3)); E.run(0.2); check(a.call("Summon", "gear", 1) == false, "không đứng ở chợ thì không rèn được")
T.market(a, "meadow"); local made, whyNot = a.call("Summon", "gear", 10); E.run(0.3)
check(made and T.count(T.data(a).Gear) >= 10, `rèn được 10 trang bị: {tostring(made)} {if made then "" else tostring(whyNot)} máu {a.hum().Health} chỗ {a.root().Position}`)
check(a.call("WearBest"), "mặc tốt nhất"); E.run(0.2)
check(T.count(T.data(a).Worn) >= 3, "đang mặc " .. T.count(T.data(a).Worn))
T.rich(a); E.run(0.1)
local _, uid = next(T.data(a).Worn)
for i = 1, 16 do a.call("EnhanceGear", uid); E.run(0.2) end
check(T.data(a).Gear[uid].Lv == T.cfg("Gear").MaxLevel, "cường hoá tối đa: " .. T.data(a).Gear[uid].Lv)
local n0, all = T.count(T.data(a).Gear), {}
for u in T.data(a).Gear do table.insert(all, u); table.insert(all, u) end
a.call("SalvageGear", all); E.run(0.2)
check(T.count(T.data(a).Gear) == T.count(T.data(a).Worn), "phân giải giữ lại đồ đang mặc")
T.synced(a, "sau gacha/trang bị")

T.market(a, "meadow")
for i = 1, 12 do local ok, res = a.call("Hatch", "meadow", 3); check(ok, "ấp trứng: " .. tostring(res)); E.run(0.3) end
check(T.count(T.data(a).Pets) == 36, "36 pet: " .. T.count(T.data(a).Pets))
check(select(1, a.call("Hatch", "meadow", 3)) == true, "39 pet"); check(select(1, a.call("Hatch", "meadow", 3)) == false, "túi đầy chặn ấp")
a.call("EquipBestPets"); E.run(0.3)
check(#T.data(a).Equipped == 3, "mang 3 pet"); check(a.player:GetAttribute("Pets") ~= "[]", "công bố pet: " .. tostring(a.player:GetAttribute("Pets")))
local groups, fused = {}, false
for u, p in T.data(a).Pets do local k = p.Id .. p.Tier; groups[k] = groups[k] or {}; table.insert(groups[k], u) end
for _, g in groups do if #g >= 4 then local before = T.count(T.data(a).Pets); local ok, r = a.call("FusePet", g[1]); check(ok and r.Tier == 1, "hợp nhất"); check(T.count(T.data(a).Pets) == before - 3, "tốn 4 pet"); fused = true; break end end
check(fused, "có nhóm 4 pet"); E.run(0.2)
for _, u in T.data(a).Equipped do check(T.data(a).Pets[u] ~= nil, "Equipped không treo") end
for _, w in T.cfg("Weapons").List do if w.Level <= 60 and w.Cost then T.market(a, w.Zone); check(a.call("BuyWeapon", w.Id), "mua " .. w.Name); E.run(0.2) end end
for _, it in T.cfg("Items").List do if it.Cost or it.CoinCost then T.market(a, T.cfg("Markets").selling(it.Id)[1].Id); local ok, m = a.call("BuyItem", it.Id, 1); check(ok, "mua " .. it.Id .. ": " .. tostring(m)); E.run(0.2) end end
for _, it in T.cfg("Items").List do if it.Use then if not (it.Cost or it.CoinCost) then set(a, { "Items", it.Id }, 1); E.run(0.2) end; if it.Use == "heal" then a.hum().Health = 5 end; local ok, m = a.call("UseItem", it.Id); check(ok, "dùng " .. it.Id .. ": " .. tostring(m)); E.run(0.2) end end
check(a.hum().Health > 5, "bình máu hồi máu")
for i = 1, 4 do a.call("BuyUpgrade", "slot"); a.call("BuyUpgrade", "storage"); E.run(0.3) end
check(T.data(a).PetSlots > 3 and T.data(a).PetStorage > 40, "nâng cấp ô")
check(a.call("AddStat", "Power", 10), "cộng điểm"); check(a.call("ResetStats"), "hoàn điểm")
for id in T.data(a).Heroes do if T.data(a).Hero == id then continue end; check(a.call("EquipHero", id), "đổi anh hùng " .. id); E.run(3.3); check(a.player.Character:FindFirstChild("Costume") ~= nil, "trang phục " .. id) end
T.synced(a, "sau mua sắm")

-- 4. Kỹ năng: nhân vật vừa đổi sang mới cấp 1 nên chiêu còn khoá, lên cấp 60 thì tung được
a.goto(nearestEnemy("treant") and nearestEnemy("treant").Pos or E.base.Vector3.new(0, 50, 0))
if not T.data(a).HeroLv[T.data(a).Hero] then check(T.data(a).Level == 1, "nhân vật vừa đổi sang là cấp 1") end; do local h = a.events.Skill or 0; a.send("UseSkill", 4, E.base.Vector3.new(1, 0, 0)); E.run(1); check((a.events.Skill or 0) == h, "chiêu còn khoá thì không tung được") end
set(a, "Level", 60); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(0.3)
for s = 1, 4 do local h = a.events.Skill or 0; if not (a.hum() and a.hum().Health > 0) then E.run(5) end; a.hum().Health = a.hum().MaxHealth; a.send("UseSkill", s, E.base.Vector3.new(1, 0, 0)); E.run(2); check((a.events.Skill or 0) == h + 1, "kỹ năng " .. s) end

-- 5. Trao đổi
T.market(b, "meadow"); T.market(c, "meadow"); b.call("Hatch", "meadow", 3); b.call("Summon", "gear", 10); E.run(1)
local bp, bg = next(T.data(b).Pets), next(T.data(b).Gear)
local ap; for u in T.data(a).Pets do if not table.find(T.data(a).Equipped, u) then ap = u end end
check(a.call("TradeRequest", b.player.UserId), "mời trao đổi"); E.run(0.3)
check((b.events.TradeRequest or 0) == 1, "Bình nhận lời mời")
check(c.call("TradeRespond", a.player.UserId, true) == false, "Chi không cướp được lời mời")
check(b.call("TradeRespond", a.player.UserId, true), "đồng ý"); E.run(0.3)
check(a.trade and b.trade, "mở phòng trao đổi")
check(a.call("TradeToggle", "Pets", T.data(a).Equipped[1]) == false, "không đưa pet đang mang")
check(a.call("TradeToggle", "Pets", bp) == false, "không đưa đồ người khác")
check(a.call("TradeToggle", "Pets", ap), "An thêm pet"); check(b.call("TradeToggle", "Pets", bp), "Bình thêm pet"); check(b.call("TradeToggle", "Gear", bg), "Bình thêm trang bị")
a.call("TradeGems", 1e18); check(a.trade.Mine.Gems == T.data(a).Gems, "kẹp số kim cương"); a.call("TradeGems", -50); check(a.trade.Mine.Gems == 0, "không âm"); a.call("TradeGems", 100)
a.call("TradeReady"); b.call("TradeReady"); E.run(0.2)
check(a.trade.Phase == "confirm", "sang xác nhận"); check(a.call("TradeConfirm") == false, "chưa hết 3 giây khoá")
b.call("TradeGems", 1); check(a.trade.Phase == "offer" and not a.trade.Mine.Ready, "sửa đề nghị huỷ sẵn sàng")
check(a.call("EquipPet", ap) == false, "không mang pet khi đang trao đổi"); check(a.call("ModeCreate", "tower") == false, "không vào chế độ khi trao đổi")
a.call("TradeReady"); b.call("TradeReady"); E.run(3.2)
local ga, gb = T.data(a).Gems, T.data(b).Gems
local total = T.count(T.data(a).Pets) + T.count(T.data(b).Pets)
a.call("TradeConfirm"); check(T.data(a).Pets[ap] ~= nil, "một bên xác nhận chưa đổi"); b.call("TradeConfirm"); E.run(0.5)
check(T.data(b).Pets[ap] and not T.data(a).Pets[ap], "pet An -> Bình"); check(T.data(a).Pets[bp] and not T.data(b).Pets[bp], "pet Bình -> An"); check(T.data(a).Gear[bg] and not T.data(b).Gear[bg], "trang bị Bình -> An")
check(T.data(a).Gems == ga - 99 and T.data(b).Gems == gb + 99, "kim cương đúng"); check(total == T.count(T.data(a).Pets) + T.count(T.data(b).Pets), "tổng pet bảo toàn")
check(a.trade == nil and b.trade == nil, "đóng phòng"); T.synced(a, "sau trao đổi"); T.synced(b, "sau trao đổi")
-- rời giữa chừng
c.call("Hatch", "meadow", 1); E.run(0.3); local cp = next(T.data(c).Pets)
b.call("TradeRequest", c.player.UserId); E.run(0.2); c.call("TradeRespond", b.player.UserId, true); c.call("TradeToggle", "Pets", cp); b.call("TradeReady"); c.call("TradeReady"); E.run(3.2); c.call("TradeConfirm")
E.leave(c.player); E.run(1); check(b.trade == nil, "rời đi huỷ trao đổi"); check(T.data(b).Pets[cp] == nil, "không nhận pet khi huỷ")

-- 6. Vào lại: dữ liệu còn nguyên
E.run(8)
local c2 = T.bot("Chi", { id = c.player.UserId }); check(T.data(c2).Pets[cp] ~= nil, "Chi vào lại vẫn còn pet"); check(T.data(c2).Level == 60, "Chi giữ cấp")

-- 7. Quà ngày
check(a.call("ClaimDaily"), "nhận quà"); check(a.call("ClaimDaily") == false, "không nhận 2 lần")
for day = 2, 8 do E.epoch += 86400; E.run(0.2); check(a.call("ClaimDaily"), "ngày " .. day) end
check(T.data(a).Daily.Streak == 1, "quay vòng 7 ngày: " .. T.data(a).Daily.Streak)

-- 8. AFK
E.run(8, nil, function() local h = a.hum(); return h ~= nil and h.Health > 0 end); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(1) -- đang đứng giữa bầy quái: giữ cho khỏi gục lúc chờ hồi sinh xong
local was = a.root().Position; print("máu trước AFK", a.hum() and a.hum().Health); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.stream = 3; check(a.call("AfkToggle"), "bật AFK"); E.run(3); E.stream = nil; check(a.afk ~= nil, "mạng chậm vẫn vào AFK"); check(a.root().Position.Y > 250 and a.root().Anchored, "đã sang cõi AFK"); check(a.call("Teleport", "hub") == false, "không dịch chuyển khi AFK"); E.run(130); check(a.afk and a.afk.Minutes == 2, "AFK 2 phút: " .. tostring(a.afk and a.afk.Minutes)); check(a.afk and a.afk.Coins > 0, "AFK có vàng")
if a.afk then print(`AFK cấp 60: {a.afk.Coins} vàng, {a.afk.Xp} xp / 2 phút`) end
a.call("AfkToggle"); E.run(1); check(a.afk == nil, "tắt AFK"); check(a.root() and a.root().Position.Y < 250 and not a.root().Anchored, "ra khỏi cõi AFK"); if T.WM.inland(was.X, was.Z) > 0 then check((a.root().Position - was).Magnitude < 12, "về đúng chỗ cũ") end

-- 9. Dịch chuyển theo checkpoint
check(T.data(a).Rebirths == nil and a.call("Rebirth") == false, "không còn chuyển sinh"); E.run(0.5)
local ls = a.player:FindFirstChild("leaderstats"); check(ls:FindFirstChild("Honor") ~= nil and ls:FindFirstChild("Rebirths") == nil, "bảng điểm có Honor")
set(a, "Level", 160); check(a.call("Teleport", "crystal") == false, "đủ cấp nhưng chưa có checkpoint thì không tới được Crystal"); set(a, { "Checkpoints", "crystal" }, true); E.run(3.2)
check(a.call("Teleport", "crystal"), "có checkpoint thì tới được"); E.run(1); check((a.root().Position - T.cfg("Checkpoints").arrival(T.cfg("Checkpoints").ById.crystal)).Magnitude < 10, "tới trước cổng trong trại")

-- 10. Ngoại tuyến
E.leave(b.player); E.run(2); E.epoch += 3600 * 3; local b2 = T.bot("Binh", { id = b.player.UserId })
check(b2.call("OfflineInfo") == false and b2.call("OfflineClaim") == false, "không còn thưởng khi thoát game"); do local before = T.data(b2).Coins; E.run(3); check(T.data(b2).Coins == before and b2.events.Afk == nil, "vào lại không được cộng gì thêm") end
T.synced(b2, "cuối")
E.run(5)
for _, fn in E.closers do E.asServer(fn) end
E.run(3)
print("remote:", E.stats.remote, "save lớn nhất:", E.stats.maxSave, "byte"); T.done()

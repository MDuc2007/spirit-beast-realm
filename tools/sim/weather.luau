-- Thời tiết riêng của đảo và trùm đi theo thời tiết: lịch, trùm ra và rút lui, giờ trở lại, báo tin, bảng giờ giữa sân, màn ra mắt, người vào sau, người đang AFK hoặc ở dungeon
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process = require("@lune/process")
T.boot({ deferred = process.args[1] == "deferred" }); local DS, ES, WS, check = T.svc("DataService"), T.svc("EnemyService"), T.svc("WeatherService"), T.check
local W, Game, Zones, Enemies, WM = T.cfg("Weather"), T.cfg("Game"), T.cfg("Zones"), T.cfg("Enemies"), T.WM
local EV = T.svc("EventService"); local runEvent = EV.run; EV.run = function() return true end
local RS = E.game:GetService("ReplicatedStorage")
local function attr(k) return RS:GetAttribute(k) end
local function clock() return E.workspace:GetServerTimeNow() end
local function bossOf(zone) local l = Enemies.ByZone[zone]; return l[#l] end
local function boss(zone) for _, e in ES.List do if e.Def == bossOf(zone) and not e.Event then return e end end; return nil end
local function texts(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class:find("Text") and U.visible(x) then local t = D[x].props.Text; if t and t ~= "" then table.insert(out, tostring(t)) end end end; return out end
local function has(root, text) if not root then return false end; for _, t in texts(root) do if t:find(text, 1, true) then return true end end; return false end
local function press(root, text) for _, x in U.buttons(root) do if U.label(x):find(text, 1, true) then U.click(x); return true end end; return false end
local function child(root, name) for _, x in root:GetDescendants() do if D[x].name == name and U.visible(x) then return x end end; return nil end
local function errs(label) check(#E.errors == 0, "không lỗi script sau " .. label .. ": " .. tostring(E.errors[1] or "")) end
local GATED = { desert = "sandstorm", snow = "blizzard", crystal = "voidstorm", thunder = "thunderstorm" }

-- 1. Cấu hình và lúc server mở
check(#W.List == 4, "bốn vùng có thời tiết riêng"); for zone, id in GATED do check(W.ByZone[zone] and W.ByZone[zone].Id == id, "thời tiết của " .. zone) end
for _, z in Zones.List do local r = Game.BossRespawn[z.Id]; check(r and r >= 180 and r <= 480, "giờ hồi của trùm " .. z.Id); check(W.Mild[z.Weather] ~= nil, "tên thời tiết thường " .. z.Id) end
check(Game.BossRespawn.meadow == 180 and Game.BossRespawn.crystal == 360, "3 phút tới 6 phút")
for _, z in Zones.List do local d = bossOf(z.Id)
	if GATED[z.Id] then local w = attr("Weather_" .. z.Id); check(boss(z.Id) == nil, "chưa có thời tiết thì chưa có trùm " .. z.Id); check(type(w) == "number" and w < 0 and -w - clock() > 60 and -w - clock() < 290, "đợt đầu trong 2-4 phút " .. z.Id .. ": " .. tostring(w and -w - clock())); check(math.abs(attr("Boss_" .. d.Id) + w - W.Arrive) < 0.01, "giờ trùm ra đã công bố " .. z.Id)
	else check(boss(z.Id) ~= nil and attr("Boss_" .. d.Id) == 0, "trùm có sẵn " .. z.Id); check(attr("Weather_" .. z.Id) == nil, "không có thời tiết riêng " .. z.Id) end end

-- 2. Chạy 45 phút không có ai: chu kỳ, trùm chỉ ở trong thời tiết, giờ hẹn luôn đúng
do
	local dt = E.dt; E.dt = 0.5; local log, was, promise, late, outside, missing = {}, {}, {}, 0, 0, 0; for z in GATED do log[z] = {}; was[z] = false end
	local begin, both, wait = E.now, 0, 0
	while E.now - begin < 2700 do E.run(0.5); local on = 0
		for z in GATED do local w, b, key = attr("Weather_" .. z), boss(z), attr("Boss_" .. bossOf(z).Id); local active = w > 0; if active then on += 1 end
			if active ~= was[z] then was[z] = active; table.insert(log[z], { active, clock() }) end
			if b and not active and clock() - log[z][#log[z]][2] > 2 then outside += 1 end
			if active and not b and clock() - log[z][#log[z]][2] > W.Arrive + 2 then missing += 1 end
			check((key == 0) == (b ~= nil), "attribute khớp trùm " .. z); if key ~= 0 then promise[z] = key; wait = math.max(wait, key - clock()) elseif promise[z] then late = math.max(late, math.abs(clock() - promise[z])); promise[z] = nil end end
		if on > 1 and E.now - begin > 600 then both += 0.5 end end
	E.dt = dt
	for z, l in log do local n = 0; for i = 2, #l do local long = l[i][2] - l[i - 1][2]; if l[i - 1][1] then n += 1; check(math.abs(long - W.Duration) < 2, `{z} kéo dài {long}`) else check(long > W.MinGap - 2 and long < W.MaxGap + 2, `{z} nghỉ {long}`) end end; check(n >= 3, `{z}: {n} đợt trong 45 phút`) end
	check(outside == 0, "ngoài thời tiết không có trùm: " .. outside); check(missing == 0, "trong thời tiết luôn có trùm: " .. missing); check(late <= 1.5, "trùm ra đúng giờ hẹn, lệch " .. late); check(wait <= W.MaxGap + W.Arrive + 1, "chờ lâu nhất " .. math.floor(wait) .. "s")
	print(`35 phút sau đợt đầu: hai đảo cùng có bão {math.floor(both)} giây, chờ lâu nhất {math.floor(wait)} giây`); check(both < 1300, "các đảo cố tránh trùng giờ")
end
errs("45 phút không người")
local function long(t, stop) local dt = E.dt; E.dt = 0.4; E.run(t, nil, stop); E.dt = dt end -- chờ lâu: bước thô cho nhanh
-- đứng yên lịch tự nhiên để thử từng tình huống
local function hold() for _, s in WS.List do E.asServer(WS.finish, s.Zone.Id); s.Start = clock() + 5000; s.Return = s.Start + W.Arrive end; E.run(3); for _, s in WS.List do RS:SetAttribute("Weather_" .. s.Zone.Id, -s.Start); RS:SetAttribute("Boss_" .. s.Def.Id, s.Return) end; E.run(0.2) end
local function soon(zone, left) local s = WS.List[zone]; s.Start = clock() + left; s.Return = s.Start + W.Arrive; RS:SetAttribute("Weather_" .. zone, -s.Start); RS:SetAttribute("Boss_" .. s.Def.Id, s.Return) end
hold(); for z in GATED do check(boss(z) == nil, "hết bão thì trùm rút lui " .. z) end

-- 3. Người chơi trên đảo: tiêu đề khu trùm, bảng giờ, báo trước một phút
local a = U.client("An", { id = 961 }); local M, Bosses, Scene, Amb, Guide = a.mod("UI.Manager"), a.mod("UI.Bosses"), a.mod("Controllers.BossScene"), a.mod("Controllers.Ambience"), a.mod("Controllers.Guide")
local ER = a.mod("Controllers.EnemyRenderer")
local function client(f, ...) E.asClient(a.player, f, ...) end; local function set(b, p, v) E.asServer(DS.set, b.player, p, v) end
local function tough(b) b.hum().MaxHealth = 1e9; b.hum().Health = 1e9 end
set(a, "Level", 60); for _, z in Zones.List do set(a, { "Checkpoints", z.Id }, true) end; E.asServer(T.svc("ProgressService").refresh, a.player); E.run(1); tough(a)
local function sign() return E.workspace:FindFirstChild("BossSign") end
local function at(zone, off) local z = Zones.ById[zone]; return WM.ground(z.Arena.X + (off or 0), z.Arena.Y, 3) end
local desert = Zones.ById.desert; soon("desert", 240)
a.goto(WM.ground(desert.Camp.X, desert.Camp.Y, 3)); E.run(1.5); check(has(M.Top, "Level 28 - 48"), "biển tên đảo có cấp"); check(has(M.Top, "Dry wind, Sandstorm in "), "biển tên đảo có thời tiết: " .. table.concat(texts(M.Top), " | ")); check(Amb.Weather == "Dust" and Amb.Storm == nil, "chưa có bão: " .. tostring(Amb.Weather))
E.run(4); check(sign() ~= nil, "bảng giờ treo giữa sân trống"); if sign() then check(has(sign(), "Undying Pharaoh") or #sign():GetDescendants() > 5, "bảng có tên"); local seen = {}; for _, x in sign():GetDescendants() do if D[x].class == "TextLabel" then seen[D[x].name] = D[x].props.Text end end; check(seen.Boss == "Undying Pharaoh" and seen.Label == "Waiting for a Sandstorm" and tostring(seen.Timer):match("^3:%d%d$"), `chữ trên bảng: {seen.Boss} / {seen.Label} / {seen.Timer}`) end
a.goto(at("desert", 40)); E.run(1.2); check(Scene.Inside and Scene.Inside.Zone.Id == "desert", "biết đang ở trong sân trùm"); check(has(M.Top, "appears in the Sandstorm, in 3:"), "tiêu đề khu trùm nói giờ trùm ra"); check(child(M.Top, "Banner") ~= nil, "tiêu đề nằm trong làn thông báo")
E.run(6); soon("desert", 62); E.run(1); check(child(M.Top, "Announce") == nil, "chưa tới một phút thì chưa báo"); E.run(4); local ann = child(M.Top, "Announce"); check(has(ann, "Sandstorm in 1 minute"), "báo trước một phút cho người trên đảo"); E.run(12); check(child(M.Top, "Announce") == nil, "báo trước một lần"); errs("trên đảo chờ bão")

-- 4. Bão nổi lên lúc đang đứng trong sân: thẻ báo, trùm trồi lên có màn ra mắt, không báo hai lần
check(not Scene.Played.pharaoh, "chưa diễn màn ra mắt"); soon("desert", 2); E.run(3.4); check(attr("Weather_desert") > 0, "bão bắt đầu"); check(boss("desert") == nil, "trùm chưa ra ngay"); local card = child(M.Top, "Alert"); check(has(card, "A Sandstorm covers Golden Desert!") and has(card, "Undying Pharaoh awakens."), "thẻ báo bão: " .. table.concat(card and texts(card) or {}, " | ")); check(Amb.Storm == "desert" and Amb.Weather == "Sandstorm", "bầu trời đổi sang bão: " .. tostring(Amb.Weather))
E.run(4.5); check(boss("desert") ~= nil and attr("Boss_pharaoh") == 0, "trùm ra trong vài giây đầu"); E.run(1.5); check(Scene.Played.pharaoh == 1, "màn trồi lên diễn một lần: " .. tostring(Scene.Played.pharaoh)); check(has(M.Top, "Boss Lv.") and has(M.Top, "has appeared!"), "tiêu đề trùm xuất hiện"); check(not has(M.Top, "is here!"), "không báo trùm lần hai"); check(sign() == nil, "có trùm thì gỡ bảng giờ"); check(a.mod("UI.Dots").Alerts == 1, "huy hiệu đếm trùm"); check(ER.boss(a.root().Position) ~= nil and child(M.Hud, "Boss") ~= nil, "thanh máu trùm hiện"); errs("bão nổi lên")
local lights = E.game:GetService("Lighting"); local air; for _, x in lights:GetChildren() do if D[x].class == "Atmosphere" then air = x end end; check(air.Density > 0.45 and air.Density <= 0.55, "sương dày vừa phải: " .. air.Density)

-- 5. Ra vào sân khi trùm chưa ai đánh: mới thấy trùm thì chưa diễn lại, lâu sau vào lại thì diễn (luật đầy đủ ở bosses.luau)
local function out() a.goto(WM.ground(desert.Camp.X, desert.Camp.Y, 3)); E.run(1.2) end
local BossSrv = T.svc("BossService"); local again = BossSrv.SceneAgain; BossSrv.SceneAgain = 30
out(); check(Scene.Inside == nil, "đã ra khỏi sân"); a.goto(at("desert", 60)); E.run(3); check(Scene.Played.pharaoh == 1, "vào lại sớm thì không diễn lại"); out(); long(32); local reach, locked = false, false; a.goto(at("desert", 60)); for _ = 1, 60 do E.step(); for _, v in ER.List do if v.Def.Id == "pharaoh" then reach = reach or v.Reach == 0 end end; locked = locked or a.root().Anchored end
check(Scene.Played.pharaoh == 2, "lâu sau vào lại thì diễn lại: " .. tostring(Scene.Played.pharaoh)); check(reach, "thanh máu chờ hết màn"); check(locked, "đứng yên lúc xem"); E.run(1.5); check(has(M.Scene, "Undying Pharaoh") and has(M.Scene, "Lv."), "màn ra mắt ghi tên và cấp trùm"); E.run(3); for _, v in ER.List do if v.Def.Id == "pharaoh" then check(v.Staged == nil and v.Reach == nil, "xong thì trả tư thế") end end; check(a.hum().WalkSpeed > 0 and not a.root().Anchored and M.Hud.Enabled, "xong thì đi lại được"); BossSrv.SceneAgain = again; errs("ra vào sân")

-- 6. Bão tan: đang bị đánh thì ở lại, bỏ cuộc thì rút lui; chưa ai đánh thì rút lui ngay
local s = WS.List.desert; local p = boss("desert"); E.asServer(ES.damage, p, a.player, 10); s.End = clock() + 1; E.run(4.2); check(attr("Weather_desert") < 0, "bão đã tan"); check(boss("desert") == p and attr("Boss_pharaoh") == 0, "đang bị đánh thì ở lại"); check(has(M.Top, "stays for the fight"), "nói trùm còn ở lại"); E.run(2); check(Amb.Weather == "Dust" and Amb.Storm == nil, "trời trở lại bình thường")
local gone = false; for _ = 1, 30 do E.run(1); for _, v in ER.List do gone = gone or v.Leaving == true end; if not boss("desert") then break end end; check(boss("desert") == nil and gone, "không ai đánh nữa thì rút lui có cảnh"); E.run(2.5); local left = 0; for _, v in ER.List do if v.Def.Id == "pharaoh" then left += 1 end end; check(left == 0, "khối trùm đã gỡ"); check(math.abs(attr("Boss_pharaoh") - s.Start - W.Arrive) < 0.1, "giờ trở lại là đợt sau"); check(T.data(a).BossLuck == nil or (T.data(a).BossLuck.pharaoh or 0) == 0, "rút lui không tính là hạ"); E.run(2); check(sign() ~= nil, "bảng giờ treo lại"); errs("bão tan")
E.asServer(WS.begin, "desert"); E.run(6); check(boss("desert") ~= nil, "đợt sau trùm lại ra"); s.End = clock() + 0.5; E.run(1.6); check(boss("desert") == nil, "chưa ai đánh thì rút lui ngay"); E.run(3); check(has(M.Top, "The Sandstorm has passed. Undying Pharaoh returns in"), "báo bão tan và giờ trở lại")

-- 7. Hạ sớm thì hồi lại trong cùng đợt, hạ muộn thì chờ đợt sau. Nhiệm vụ hạ trùm vẫn xong
local Quests = T.cfg("Quests").Main; local qi; for i, q in Quests do if q.Type == "kill" and q.Target == "pharaoh" then qi = i end end; check(qi ~= nil, "có nhiệm vụ hạ Pharaoh")
set(a, "Quest", { Index = qi, Progress = 0, Taken = true }); E.run(1); client(function() Guide.Enabled = true end); out(); E.run(1); client(function() M.open("Quests", "quest") end); E.run(1); check(has(M.Windows.Quests.Root, "Only appears during a Sandstorm."), "bảng nhiệm vụ nói trùm cần bão"); client(M.close); E.run(0.6); check(has(child(M.Hud, "Quest"), "⏳"), "nhiệm vụ ghi còn bao lâu"); local goal = Guide.target(a.root().Position); check(goal and (V3.new(goal.X, 0, goal.Z) - V3.new(desert.Arena.X, 0, desert.Arena.Y)).Magnitude < 3, "mũi tên chỉ tới sân trùm")
E.asServer(WS.begin, "desert"); E.run(6); check(not has(child(M.Hud, "Quest"), "⏳"), "trùm có mặt thì thôi đếm giờ"); a.goto(at("desert", 20)); E.run(0.5); E.asServer(ES.damage, boss("desert"), a.player, 1e15); local killed = clock(); E.run(1); local d = T.data(a).Quest; check(d.Index > qi or d.Progress >= 1, "nhiệm vụ hạ trùm có tiến độ"); check(math.abs(attr("Boss_pharaoh") - killed - Game.BossRespawn.desert) < 1.5, "hạ sớm: hồi lại sau 4 phút trong cùng đợt")
E.run(5); local label; for _, x in sign() and sign():GetDescendants() or {} do if D[x].name == "Label" then label = D[x].props.Text end end; check(label == "Returns in", "bảng giờ ghi hồi lại, không ghi chờ bão: " .. tostring(label)); long(Game.BossRespawn.desert - 5); check(boss("desert") ~= nil, "hồi lại đúng giờ"); E.asServer(ES.damage, boss("desert"), a.player, 1e15); E.run(1); check(attr("Boss_pharaoh") == s.Next + W.Arrive, "hạ muộn: chờ đợt sau"); check(Bosses.status(Bosses.ById.pharaoh):find("Sandstorm in") ~= nil, "chữ trạng thái: " .. Bosses.status(Bosses.ById.pharaoh)); errs("hồi lại")

-- 8. Người ở xa: vẫn có thẻ báo, nút GO đưa tới; không báo trước một phút, không diễn màn ra mắt
hold(); a.goto(WM.ground(20, 60, 3)); E.run(14); set(a, "Level", 90); soon("snow", 58); E.run(3); check(child(M.Top, "Announce") == nil, "không ở đảo thì không báo trước"); soon("snow", 1); E.run(3); card = child(M.Top, "Alert"); check(has(card, "A Blizzard sweeps Frozen Tundra!"), "thẻ báo cho mọi người"); check(Amb.Storm == nil, "thị trấn không có bão"); E.run(5); check(not has(M.Top, "is here!"), "chỉ một thẻ"); check(not press(card, "GO"), "thẻ báo không có nút dịch chuyển"); client(function() a.mod("UI.Alerts").hunt(a.mod("UI.Bosses").ByZone.snow) end); local sn = Zones.ById.snow; a.goto(WM.ground(sn.Camp.X, sn.Camp.Y, 3)); E.run(4); check(Guide.Track and Guide.Track.Id == "icequeen", "theo dấu trùm"); check(Amb.Zone and Amb.Zone.Id == "snow" and Amb.Weather == "Blizzard", "tới nơi thì thấy bão: " .. tostring(Amb.Weather)); check(not Scene.Played.icequeen, "đứng ở trại thì chưa diễn"); a.goto(at("snow", 70)); E.run(2.5); check(Scene.Played.icequeen == 1, "bước vào sân thì diễn"); E.asServer(ES.damage, boss("snow"), a.player, 1e15); E.run(1.5); check(Guide.Track == nil, "hạ xong thôi theo dấu"); errs("người ở xa")
client(function() M.open("Events", "boss") end); E.run(1.5); local ev = M.Windows.Events.Root; check(has(ev, "Blizzard in ") and has(ev, "Sandstorm in ") and has(ev, "Void Storm in "), "bảng trùm ghi giờ thời tiết"); check(has(ev, "Blizzard, ") and has(ev, "HERE NOW"), "dòng thời tiết và trùm đang có mặt"); check(has(ev, "• Sandstorm") and has(ev, "every 3 min"), "bảng trùm ghi luật ra"); client(function() Bosses.away("slimeking"); M.close() end); E.run(1)

-- 9. Vào sau giữa cơn bão
local b = U.client("Binh", { id = 962 }); local BM, BA = b.mod("UI.Manager"), b.mod("Controllers.Ambience"); set(b, "Level", 60); E.run(2); check(child(BM.Top, "Alert") == nil, "người vào sau không nhận thẻ cũ"); b.goto(WM.ground(Zones.ById.snow.Camp.X, Zones.ById.snow.Camp.Y, 3)); E.run(1.5); check(BA.Storm == "snow" and BA.Weather == "Blizzard", "người vào sau vẫn thấy bão"); check(has(BM.Top, "Blizzard!"), "biển tên đảo ghi đang có bão"); errs("người vào sau")

-- 10. Đang ở dungeon hoặc AFK: không bị làm phiền
long(12); a.goto(WM.ground(20, 60, 3)); E.run(4); check(a.call("ModeCreate", "dungeon", "meadow", 1), "mở dungeon"); a.call("ModeStart"); E.run(4); tough(a); tough(b); b.call("AfkToggle"); E.run(6); check(b.mod("UI.Afk").Active, "Bình đang AFK"); set(a, "Level", 160); set(b, "Level", 160); local played = T.count(Scene.Played); soon("crystal", 1); E.run(8); check(attr("Weather_crystal") > 0 and boss("crystal") ~= nil, "bão hư không và Void Lord")
check(not has(M.Top, "Void Storm") and not has(M.Top, "Void Lord"), "trong dungeon không có thẻ báo"); check(BM.Top:FindFirstChild("Lane"):FindFirstChild("Alert") == nil, "đang AFK không có thẻ xếp hàng"); check(Amb.Storm == nil and BA.Storm == nil, "bầu trời phòng và cõi AFK giữ nguyên"); check(T.count(Scene.Played) == played and Scene.Inside == nil, "không có màn ra mắt"); a.call("ModeLeave"); b.call("AfkToggle"); E.run(4)
a.goto(at("crystal", 60)); E.run(4); check(Amb.Storm == "crystal" and Scene.Played.voidlord == 1, "ra ngoài rồi tới thì thấy bão và màn ra mắt"); E.run(20); local peak = 0; for _ = 1, 90 do E.step(); local n = 0; for _, x in E.workspace.Effects:GetChildren() do if D[x].class == "Part" and math.abs(x.Position.Y) < 3000 then n += 1 end end; peak = math.max(peak, n) end; check(peak > 20 and peak < 330, "số khối của bão: " .. peak); print("khối nhiều nhất trong Void Storm lúc đứng yên:", peak); errs("dungeon và AFK")

-- 11. Đảo thường: hồi theo giờ riêng; sự kiện Rampage vẫn chạy và không đổi giờ trùm
E.leave(b.player); E.run(1); for _, x in E.workspace:GetChildren() do if D[x].name == "BossSign" then x.Parent = nil end end; hold(); tough(a); a.goto(at("meadow", 30)); E.run(2); E.asServer(ES.damage, boss("meadow"), a.player, 1e15); E.run(5); check(math.abs(attr("Boss_slimeking") - clock() + 5 - Game.BossRespawn.meadow) < 2, "trùm đồng cỏ hồi sau 3 phút"); label = nil; for _, x in sign() and sign():GetDescendants() or {} do if D[x].name == "Label" then label = D[x].props.Text end end; check(label == "Returns in", "bảng giờ đảo thường: " .. tostring(label))
local key = attr("Boss_pharaoh"); set(a, "Level", 40); EV.run = runEvent; check(E.asServer(EV.run, "rampage") ~= false, "gọi Rampage"); E.run(3); check(attr("WorldEvent") ~= nil and attr("Boss_pharaoh") == key, "Rampage không đổi giờ trùm đảo"); EV.run = function() return true end
long(Game.BossRespawn.meadow - 7); check(boss("meadow") ~= nil and Bosses.away("slimeking") == nil, "trùm đồng cỏ trở lại"); errs("đảo thường")
T.done(); for i = 1, math.min(5, #E.errors) do print(E.errors[i]) end; for i = 1, math.min(5, #E.warns) do print("CẢNH BÁO", E.warns[i]) end; process.exit(0)

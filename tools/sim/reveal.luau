-- Màn ra mắt riêng của 5 tướng hiếm nhất: đúng phim, đúng độ dài, chạm và SKIP, quay nhiều lượt rút gọn, và mọi lối thoát đều dọn sạch
-- (hết phim, chết, đổi thân, lỗi giữa chừng, cửa sổ đóng). dùng: reveal [phone]
local T = require("./common"); local U = require("./uitools"); local E = T.E
local process = require("@lune/process")
local phone = process.args[1] == "phone"
if phone then T.preboot = true end
T.boot({}); T.calm()
local D, check, V3 = E.D, T.check, E.base.Vector3
local UIS, WS, Lighting, RS = E.game:GetService("UserInputService"), E.workspace, E.game:GetService("Lighting"), E.game:GetService("RunService")
if phone then D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false end
E.inset = 58; WS.CurrentCamera.ViewportSize = E.base.Vector2.new(if phone then 844 else 1280, if phone then 390 else 720)
local a = U.client("An", { id = 777 }); local M, R, Cinema, Legends = a.mod("UI.Manager"), a.mod("UI.Reveal"), a.mod("UI.Cinema"), a.mod("UI.Legends")
local Heroes, Rarities = T.cfg("Heroes"), T.cfg("Rarities")
E.run(4); T.svc("EventService").run = function() return true end
local STEP = 1 / 30
local function client(f, ...) return E.asClient(a.player, f, ...) end
local function named(root, name) if not root then return nil end; for _, x in root:GetDescendants() do if D[x].name == name then return x end end; return nil end
local function show() local r = named(M.Top, "Reveal"); return r and named(r, "Entrance"), r end
local function until_(f, limit) local t = 0; while t < limit do if f() then return true, t end; E.run(STEP, STEP); t += STEP end; return f(), t end
local function tap() E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = E.Enum.KeyCode.Unknown, UserInputType = E.Enum.UserInputType.MouseButton1 }, false) end
local function live(signal) local n = 0; for _, c in signal.conns do if c.Connected then n += 1 end end; return n end
local function links() return live(D[RS].signals.RenderStepped) + live(D[UIS].signals.InputBegan) end
-- chụp lại mọi thứ của thế giới mà phim không được đụng tới
local function world() local cam = WS.CurrentCamera; local h = a.hum(); return { cam.CameraType.Name, cam.FieldOfView, Lighting.Brightness, tostring(Lighting.Ambient), Lighting.FogEnd, tostring(Lighting.OutdoorAmbient), h and h.WalkSpeed, D[M.Hud].props.Enabled, #WS.CurrentCamera:GetChildren(), #M.Top:GetChildren() } end
local function same(p, q) for i = 1, 10 do if p[i] ~= q[i] and not (type(p[i]) == "number" and math.abs(p[i] - q[i]) < 0.02) then return false, `{i}: {tostring(p[i])} -> {tostring(q[i])}` end end; return true, "" end
local function roll(list) local out = {}; for _, id in list do table.insert(out, { Kind = "hero", Id = id, Rarity = Heroes.ById[id].Rarity, New = true }) end; return out end
local function clean(label, w, n) check(not R.Busy and select(2, show()) == nil and Cinema.Playing == nil, label .. ": màn đã đóng"); local ok, why = same(w, world()); check(ok, label .. ": camera, ánh sáng, HUD như cũ " .. why); E.run(1); check(links() <= n, `{label}: không sót kết nối ({n} -> {links()})`); check(#E.errors + #E.warns == 0, label .. ": không lỗi " .. tostring(E.errors[1] or E.warns[1])); table.clear(E.errors); table.clear(E.warns) end
local ORDER = { "dragoon", "saint", "assassin", "voidking", "emperor" }
for _, h in Heroes.List do local rank = Rarities[h.Rarity].Rank; check((Legends[h.Id] ~= nil) == (rank >= 5), `{h.Name} ({h.Rarity}) {if rank >= 5 then "có" else "không có"} phim riêng`) end

-- 1. Từng tướng: xem hết phim
local seen = {}
for _, id in ORDER do
	local w, n = world(), links(); client(R.play, roll({ id })); check(until_(function() return Cinema.Playing == id end, 6), id .. ": phim bắt đầu")
	local got, t = false, 0; local stage; local parts, most = 0, 0
	while Cinema.Playing == id and t < 9 do
		E.run(STEP, STEP); t += STEP; local e = show(); if e and not stage then stage = named(e, "Stage"); if stage then got = t end end
		if e then most = math.max(most, #e:GetDescendants()) end
	end
	local mythic = Rarities[Heroes.ById[id].Rarity].Rank >= 6; seen[id] = t
	check(if mythic then t > 5 and t < 7 else t > 3.6 and t < 5, `{id}: dài {math.floor(t * 100) / 100}s`); check(got and got > 1.5, `{id}: bảng tên hiện lúc {got}`); check(most < 3200, `{id}: nhiều nhất {most} vật`)
	until_(function() return not R.Busy end, 8); clean(id, w, n)
end
check(seen.voidking > seen.dragoon + 1 and seen.emperor > seen.saint + 1, "Mythic dài hơn Legendary")

-- 2. Chạm: lần đầu tới bảng tên, lần hai hết phim. SKIP bỏ hết
do
	local w, n = world(), links(); client(R.play, roll({ "emperor" })); E.run(1, STEP); tap(); check(until_(function() return Cinema.Playing ~= nil end, 1), "chạm khi ngôi sao đang rung: mở luôn"); E.run(0.4, STEP); check(named(show(), "Stage") == nil, "đang đoạn dạo"); tap(); E.run(0.15, STEP); check(named(show(), "Stage") ~= nil, "chạm lần một: tới bảng tên"); E.run(0.3, STEP); tap(); local _, t = until_(function() return Cinema.Playing == nil end, 3); check(t < 0.5, "chạm lần hai: hết phim sau " .. t); E.run(1, STEP); tap(); until_(function() return not R.Busy end, 8); clean("chạm", w, n)
	client(R.play, roll({ "dragoon", "voidking" })); until_(function() return Cinema.Playing ~= nil end, 6); E.run(0.3, STEP); U.click(named(show(), "Skip")); E.run(0.5, STEP); check(Cinema.Playing == nil and R.Busy, "SKIP: bỏ luôn phim còn lại, còn thẻ kết quả"); until_(function() return not R.Busy end, 9); clean("SKIP", w, n)
end

-- 3. Quay nhiều lượt: rút gọn, trùng tướng chỉ diễn một lần, hiếm nhất ra sau
do
	local w, n = world(), links(); local played, last, t0, spent = {}, nil, 0, {}; client(R.play, roll({ "voidking", "novice", "dragoon", "dragoon", "saint", "voidking" })); local t = 0
	while R.Busy and t < 40 do E.run(STEP, STEP); t += STEP; if Cinema.Playing ~= last then if last then table.insert(spent, t - t0) end; last = Cinema.Playing; if last then table.insert(played, last); t0 = t end end end
	check(#played == 3 and played[3] == "voidking", "diễn: " .. table.concat(played, ", ")); for i, s in spent do check(s < 3.2, `{played[i]}: bản rút gọn {math.floor(s * 100) / 100}s`) end; clean("quay nhiều", w, n)
end

-- 4. Thoát giữa chừng
local function during(label, act, id)
	local w, n = world(), links(); client(R.play, roll({ id })); until_(function() return Cinema.Playing == id end, 6); E.run(1.2, STEP); act(); local _, t = until_(function() return not R.Busy end, 4); check(t < 0.5, `{label}: đóng sau {math.floor(t * 100) / 100}s`); check(select(2, show()) == nil and Cinema.Playing == nil, label .. ": không còn khung nào"); E.run(7); w[7] = world()[7]; clean(label, w, n)
end
during("chết", function() a.hum().Health = 0 end, "voidking")
during("hồi sinh lại", function() E.asServer(function() a.player:LoadCharacter() end) end, "saint")
during("chết lúc bảng tên đang hiện", function() E.run(2, STEP); a.hum().Health = 0 end, "assassin")
do -- cửa sổ quay thưởng đóng lại trong lúc phim đang chạy
	local w, n = world(), links(); client(function() M.open("Gacha") end); E.run(1); client(R.play, roll({ "dragoon" })); until_(function() return Cinema.Playing ~= nil end, 6); E.run(0.5); client(function() M.close() end); E.run(0.5); check(Cinema.Playing == "dragoon", "đóng cửa sổ: phim vẫn chạy tiếp"); until_(function() return not R.Busy end, 14); E.run(1); clean("cửa sổ đóng", w, n)
end
do -- cảnh bị lỗi
	local w, n = world(), links(); local real = Legends.saint.Play; Legends.saint.Play = function(c) local f = real(c); return function(t, dt) if t > 1 then error("hỏng cảnh") end; f(t, dt) end end
	client(R.play, roll({ "saint" })); until_(function() return not R.Busy end, 14); Legends.saint.Play = real; check(#E.warns == 1 and #E.errors == 0, "lỗi trong cảnh: chỉ một cảnh báo"); table.clear(E.warns); clean("cảnh lỗi", w, n); client(R.play, roll({ "novice" })); E.run(0.5); check(R.Busy, "lần quay sau vẫn chạy"); until_(function() return not R.Busy end, 12)
end

-- 5. Màn hình: bảng tên và nút SKIP nằm gọn trong khung
for _, id in ORDER do
	client(R.play, roll({ id, "novice" })); until_(function() return Cinema.Playing == id end, 6); E.run(2, STEP); E.dirty = true; E.layout(); local e = show(); local W, H = WS.CurrentCamera.ViewportSize.X, WS.CurrentCamera.ViewportSize.Y
	for _, name in { "Skip", "Rarity", "Title" } do local x = named(e, name); local q = x and D[x].abs; check(q ~= nil and q.x >= -1 and q.y >= -1 and q.x + q.w <= W + 1 and q.y + q.h <= H + 1, `{id}: {name} trong màn hình {q and math.floor(q.x)},{q and math.floor(q.y)}`) end
	U.click(named(e, "Skip")); until_(function() return not R.Busy end, 10)
end

-- 6. Người đứng gần thấy cảnh nhỏ trong thế giới, thông báo toàn máy chủ
local b = T.bot("Ban", { id = 778 }); b.goto(a.root().Position + V3.new(12, 0, 0)); E.run(1); local fx = WS:FindFirstChild("Effects")
local function busy() local n, at = 0, a.root().Position; for _, x in fx:GetDescendants() do if E.isA(D[x].class, "BasePart") and x.Transparency < 0.98 and (x.Position - at).Magnitude < 90 then n += 1 end end; for _, x in WS.Terrain:GetDescendants() do if D[x].class == "Beam" and x.Enabled then n += 1 end end; return n end
for _, id in ORDER do local before = busy(); E.asServer(T.mod("ReplicatedStorage.Shared.Net").fireAll, "Showcase", b.player, "summon", id); local most = 0; for _ = 1, 30 do E.run(0.08); most = math.max(most, busy() - before) end; check(most > 8 and most < 700, `{id}: người khác thấy cảnh nhỏ ({most} khối và dải sáng)`); E.run(4); if busy() > before + 4 then local by = {}; for _, x in fx:GetDescendants() do if E.isA(D[x].class, "BasePart") and x.Transparency < 0.98 then local k = `{x.Material.Name} {x.Color:ToHex()} {D[x].parent.Name}`; by[k] = (by[k] or 0) + 1 end end; for k, n in by do print("   còn", k, n) end end
	local _, t = until_(function() return busy() <= before + 4 end, 5); check(busy() <= before + 4, `{id}: cảnh nhỏ tự hết ({before} -> {busy()}, thêm {t}s)`) end
check(#E.errors + #E.warns == 0, "không lỗi: " .. tostring(E.errors[1] or E.warns[1])); T.done(); process.exit(0)

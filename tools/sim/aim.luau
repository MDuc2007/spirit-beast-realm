-- Ngắm chiêu: máy chủ chỉ trúng khi ngắm đúng, máy tính ngắm bằng chuột, điện thoại kéo nút
local T = require("./common")
local U = require("./uitools")
local E = T.E
local process = require("@lune/process")
local phone = process.args[2] == "phone"
if phone then T.preboot = true end
T.boot({ deferred = process.args[1] == "deferred" })
local D, En, check, V3, V2 = E.D, E.Enum, T.check, E.base.Vector3, E.base.Vector2
local UIS = E.game:GetService("UserInputService")
if phone then D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false; E.workspace.CurrentCamera.ViewportSize = V2.new(844, 390) end
local DS, PS, ES = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService")
local Aim, Skills, Heroes = T.mod("ReplicatedStorage.Shared.Aim"), T.cfg("Skills"), T.cfg("Heroes")
E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); T.svc("EventService").run = function() return true end
local home = T.WM.ground(T.cfg("Zones").ById.meadow.Center.X, T.cfg("Zones").ById.meadow.Center.Y, 3)
local function hero(b, id) E.asServer(function() DS.set(b.player, "Level", 60); DS.set(b.player, { "Heroes", id }, 0); DS.set(b.player, "Hero", id); PS.refresh(b.player); DS.session(b.player).Skills = {} end) end

-- 1. Bảng tầm: chiêu nào cũng có tầm, có đủ gần, vừa, xa
local bands = {}
for _, h in Heroes.List do for _, s in Skills.forHero(h.Id) do local aim = Aim.of(s); check(aim.Reach > 0 or s.Pattern == "buff", `{s.Name} có tầm`); bands[Aim.band(s)] = (bands[Aim.band(s)] or 0) + 1; if aim.Kind == "point" then check(aim.Radius > 0, `{s.Name} có vùng trúng`) elseif aim.Kind == "line" then check(aim.Width > 0, `{s.Name} có bề rộng`) end end end
print("tầm chiêu", bands.Close, bands.Mid, bands.Long); check((bands.Close or 0) >= 8 and (bands.Mid or 0) >= 8 and (bands.Long or 0) >= 8, "đủ chiêu gần, vừa, xa")

-- 2. Máy chủ: đấu người, ngắm lệch thì trượt, ngắm đúng thì trúng
local x, y = T.bot("Xa"), T.bot("Yen"); for _, b in { x, y } do hero(b, "archer"); E.asServer(function() DS.set(b.player, "Weapon", "katana") end); b.call("PvpToggle") end
local function place(d, side) x.goto(home); y.goto(home + V3.new(d, 0, side or 0)); for _, b in { x, y } do b.hum().Health = b.hum().MaxHealth end end
local function shoot(slot, dir, asked) place(20); E.asServer(function() DS.session(x.player).Skills = {}; DS.session(y.player).Burn = nil end); E.run(0.1); local before = y.hum().Health; x.send("UseSkill", slot, dir, asked); E.run(3.2); return before - y.hum().Health end
E.run(6)
local EAST, NORTH, OFF = V3.new(1, 0, 0), V3.new(0, 0, -1), V3.new(1, 0, 0.6)
for slot, skill in Skills.forHero("archer") do
	check(shoot(slot, EAST, 20) > 0, `{skill.Name}: ngắm đúng thì trúng`)
	check(shoot(slot, NORTH, 60) == 0, `{skill.Name}: ngắm hướng khác thì trượt`)
	if Aim.of(skill).Kind ~= "point" then check(shoot(slot, OFF, 20) == 0, `{skill.Name}: ngắm lệch thì trượt`) else check(shoot(slot, EAST, 60) == 0, `{skill.Name}: ném quá xa thì trượt`) end
end
local function swing(dir) place(20); E.run(0.6); local before = y.hum().Health; x.send("Attack", dir); E.run(1); return before - y.hum().Health end
check(swing(EAST) > 0, "tên thường ngắm đúng thì trúng"); check(swing(NORTH) == 0, "tên thường không tự đuổi người ở hướng khác"); check(swing(OFF) == 0, "tên thường ngắm lệch thì trượt")
-- dữ liệu rác và tầm quá xa
local seen; local Net = T.mod("ReplicatedStorage.Shared.Net"); local all = Net.fireAll; Net.fireAll = function(n, ...) if n == "Skill" then seen = { ... } end; return all(n, ...) end
for _, junk in { 1e9, -50, 0 / 0, "rác", {} } do seen = nil; shoot(3, EAST, junk); local cast = seen and seen[2].Cast; check(cast and cast >= 0 and cast <= 70, "khoảng cách bị kẹp: " .. tostring(cast)) end
-- quái ở ngoài làn cũng không bị đạn tìm tới
local function dummy(at) local made; E.asServer(function() made = ES.spawn(T.cfg("Enemies").ByZone.meadow[1], at + V3.new(0, -3, 0), { FloorY = home.Y - 3 }) end); return made end
place(300); local ok, front, back = true, dummy(home + V3.new(24, 0, 3)), dummy(home + V3.new(-14, 0, 0)); if type(front) ~= "table" then ok = false end; check(ok, "dựng được quái thử")
if ok then local f0, b0 = front.Hp, back.Hp; E.asServer(function() DS.session(x.player).Skills = {} end); x.send("UseSkill", 2, EAST, 24); E.run(1.5); check(front.Hp < f0, "đạn đuổi quái trước mặt"); check(back.Hp == b0, "đạn không vòng ra sau lưng"); E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end

-- 3. Máy người chơi
local a = U.client("An", { id = 777 }); hero(a, "wizard"); a.goto(home); E.run(1)
local C, R, M = a.mod("Controllers.Combat"), a.mod("Controllers.Reticle"), a.mod("UI.Manager")
local function client(f) return E.asClient(a.player, f) end
local last; Net.fireAll = function(n, ...) if n == "Skill" then last = { ... } end; return all(n, ...) end
local function reset() last = nil; E.asServer(function() DS.session(a.player).Skills = {} end); table.clear(C.Cooldowns); a.goto(home); E.run(0.4) end
local function near(dir, want, text) check(dir ~= nil and dir:Dot(want) > 0.97, `{text}: {dir}`) end
if not phone then
	local function key(k, down) E.fire(D[UIS].signals[if down then "InputBegan" else "InputEnded"], nil, { KeyCode = En.KeyCode[k], UserInputType = En.UserInputType.Keyboard }, false) end
	local pointer = C.pointer; local spot = home + V3.new(0, -3, 30); C.pointer = function() return spot end
	reset(); key("V", true); E.run(0.4); check(R.Shown and C.Aiming ~= nil and last == nil, "giữ phím V thì hiện vạch, chưa ra chiêu"); key("V", false); E.run(0.4)
	check(last ~= nil and not R.Shown and C.Aiming == nil, "thả phím thì ra chiêu, vạch tắt"); near(last and last[4], V3.new(0, 0, 1), "chiêu bay về phía chuột"); check(last and math.abs(last[2].Cast - 30) < 2, "rơi đúng chỗ chuột: " .. tostring(last and last[2].Cast))
	reset(); spot = home + V3.new(400, -3, 0); key("V", true); key("V", false); E.run(0.4); check(last and last[2].Cast == Aim.of(Skills.forHero("wizard")[4]).Reach, "chuột ở quá xa thì dừng ở hết tầm")
	reset(); key("Z", true); E.run(0.1); key("X", true); E.run(0.1); key("Z", false); E.run(0.2); check(last == nil and C.Aiming and C.Aiming.Slot == 2, "bấm phím khác thì đổi chiêu đang ngắm"); key("X", false); E.run(0.3); check(last ~= nil, "chiêu thứ hai ra khi thả")
	E.run(0.2); local n = last; key("X", true); E.run(0.2); check(not R.Shown and C.Aiming == nil, "chiêu đang hồi thì không hiện vạch"); key("X", false); check(last == n, "và không ra chiêu")
	-- người chơi khác đứng sát bên: đòn thường và chiêu vẫn theo chuột
	a.call("PvpToggle"); y.goto(home + V3.new(6, 0, 0)); E.run(0.3); spot = home + V3.new(0, -3, -30); reset(); y.goto(home + V3.new(6, 0, 0)); client(function() C.skill(1) end); E.run(0.3); near(last and last[4], NORTH, "không tự ngắm vào người chơi")
	local sent; local send = a.mod("Controllers.Combat"); client(C.attack); E.run(0.1); near(a.root().CFrame.LookVector, NORTH, "đánh thường quay theo chuột")
	-- chuột thật: tia từ máy quay. Vật chắn trước máy quay không đổi hướng; đủ 8 hướng, đang chạy mặt vẫn giữ hướng ngắm
	C.pointer = pointer; y.goto(home + V3.new(300, 0, 0)); E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); E.run(1.5); local cam = E.workspace.CurrentCamera; local CF = E.base.CFrame; local ray; local meta = E.Methods.Camera.ViewportPointToRay; E.Methods.Camera.ViewportPointToRay = function() return ray end; local cast = E.Methods.Workspace.Raycast
	E.Methods.Workspace.Raycast = function(_, o, d) return { Position = o + d.Unit * 3, Distance = 3, Normal = V3.new(0, 1, 0) } end
	for i = 0, 7 do for _, far in { 6, 25 } do reset(); local r = a.root().Position; local eye = r + V3.new(0, 12, 18); local want = V3.new(math.sin(i * math.pi / 4), 0, math.cos(i * math.pi / 4)); local at = r - V3.new(0, 2.8, 0) + want * far; ray = { Origin = eye, Direction = (at - eye).Unit }; client(function() C.skill(1) end); E.run(0.2); near(last and last[4], want, `chiêu theo chuột hướng {i * 45} cách {far}`); near(a.root().CFrame.LookVector, want, "mặt quay theo chiêu") end end
	-- quái đứng gần nhưng không trỏ vào: đòn thường không tự xoay về nó; trỏ vào thân nó thì ngắm đúng nó
	reset(); local mob = dummy(home + V3.new(8, 0, 6)); E.run(0.6); local r = a.root().Position; local eye = r + V3.new(0, 12, 18); ray = { Origin = eye, Direction = (r + V3.new(12, -2.8, -3) - eye).Unit }; client(C.attack); E.run(0.05); near(a.root().CFrame.LookVector, V3.new(12, 0, -3).Unit, "đòn thường theo chuột, không hút vào quái")
	E.run(1.5); local view = a.mod("Controllers.EnemyRenderer").nearest(a.root().Position, 60); if check(view ~= nil, "thấy quái") then r = a.root().Position; ray = { Origin = eye, Direction = (view.CFrame.Position - eye).Unit }; client(C.attack); E.run(0.05); near(a.root().CFrame.LookVector, ((view.CFrame.Position - r) * V3.new(1, 0, 1)).Unit, "trỏ vào quái thì đánh đúng quái") end
	-- đang chạy ngang: hết giữ thì trả lại cho Roblox tự xoay
	check(a.hum().AutoRotate == false, "đang giữ hướng"); E.run(1); check(a.hum().AutoRotate == true, "xong thì trả lại"); E.Methods.Camera.ViewportPointToRay = meta; E.Methods.Workspace.Raycast = cast; E.asServer(function() ES.remove(mob) end)
	local p; client(function() p = C.pointer(a.root()) end); check(typeof(p) == "Vector3" and p.X == p.X, "đọc được điểm dưới chuột: " .. tostring(p))
else
	local function btn(slot) for _, b in M.Hud:GetDescendants() do if D[b].name == "Skill" .. slot then return b end end; return nil end
	local function touch(slot) local b = btn(slot); local f = { UserInputType = En.UserInputType.Touch, Position = V3.new(700, 300, 0), KeyCode = En.KeyCode.Unknown }; client(function() E.fire(D[b].signals.InputBegan, nil, f) end); return f end
	local function move(f, x1, y1) f.Position = V3.new(700 + x1, 300 + y1, 0); E.fire(D[UIS].signals.InputChanged, nil, f, true); E.run(0.1) end
	local function lift(f) E.fire(D[UIS].signals.InputEnded, nil, f, true); E.run(0.4) end
	E.workspace.CurrentCamera.CFrame = E.base.CFrame.lookAt(home + V3.new(0, 14, 20), home); local reach = Aim.of(Skills.forHero("wizard")[4]).Reach
	reset(); E.workspace.CurrentCamera.CFrame = E.base.CFrame.lookAt(home + V3.new(0, 14, 20), home); local f = touch(4); E.run(0.1); check(C.Aiming ~= nil and not R.Shown, "chạm nút: chưa kéo thì chưa hiện vạch"); move(f, 200, 0); check(R.Shown, "kéo ra thì hiện vạch"); check(last == nil, "chưa thả thì chưa ra chiêu"); lift(f)
	near(last and last[4], V3.new(1, 0, 0), "kéo sang phải bắn sang phải"); check(last and math.abs(last[2].Cast - reach) < 1, "kéo hết cỡ thì ném hết tầm"); check(not R.Shown, "thả tay thì vạch tắt")
	reset(); f = touch(4); move(f, 0, -200); lift(f); near(last and last[4], NORTH, "kéo lên bắn ra trước mặt")
	reset(); f = touch(4); move(f, 200, 0); move(f, 2, 1); lift(f); check(last == nil and C.Aiming == nil and not R.Shown, "kéo về giữa nút là huỷ"); check(C.Cooldowns[4] == nil, "huỷ thì không mất hồi chiêu")
	reset(); local foe = dummy(home + V3.new(-16, 0, 0)); E.run(1); local seen1 = a.mod("Controllers.EnemyRenderer").nearest(a.root().Position, 46); check(seen1 ~= nil, "có quái ở gần"); local want = seen1 and (seen1.CFrame.Position - a.root().Position) * V3.new(1, 0, 1); f = touch(1); lift(f); check(last ~= nil, "bấm nhanh vẫn ra chiêu"); near(last and last[4], want.Unit, "bấm nhanh ngắm giúp vào quái")
	E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); a.call("PvpToggle"); reset(); y.goto(home + V3.new(8, 0, 0)); a.root().CFrame = E.base.CFrame.lookAt(home, home + NORTH); E.run(0.2); f = touch(1); lift(f); near(last and last[4], NORTH, "bấm nhanh không ngắm giúp vào người chơi")
end
T.done()

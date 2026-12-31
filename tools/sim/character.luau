-- Vào game, thoát ra rồi vào lại, chết, vào phòng dungeon: lúc nào cũng phải mang hình nhân vật đang dùng, không phải avatar của tài khoản.
-- Bộ giả lập gắn avatar của tài khoản SAU khi CharacterAdded chạy (đúng thứ tự trong tài liệu Player:LoadCharacterAsync).
local T = require("./common") local E = T.E local D = E.D
T.boot({ deferred = require("@lune/process").args[1] == "deferred" })
local check, DS, Heroes = T.check, T.svc("DataService"), T.cfg("Heroes")
local function look(b, hero, where)
	local c = b.player.Character; if not check(c ~= nil and c.Parent == E.workspace, where .. ": có nhân vật") then return end
	local costume, head = c:FindFirstChild("Costume"), c:FindFirstChild("Head")
	check(T.data(b).Hero == hero, `{where}: dữ liệu ghi {T.data(b).Hero}, cần {hero}`)
	check(b.player:GetAttribute("Hero") == hero, where .. ": thuộc tính Hero")
	if not check(costume ~= nil, where .. ": có trang phục") then return end
	check(costume:GetAttribute("Hero") == hero, `{where}: trang phục của {costume:GetAttribute("Hero")}`)
	check(head.Transparency == 1, where .. ": đầu gốc của tài khoản phải ẩn")
	check(c:FindFirstChildOfClass("Accessory") == nil, where .. ": còn phụ kiện của tài khoản")
	local n, loose = 0, 0
	for _, w in costume:GetDescendants() do if D[w].class == "WeldConstraint" then n += 1; if not w.Part0 or not w.Part0:IsDescendantOf(c) then loose += 1 end end end
	check(n >= 6 and loose == 0, `{where}: {loose}/{n} mảnh trang phục gắn vào khối đã mất`)
	local shown = 0; for _, x in costume:GetDescendants() do if E.isA(D[x].class, "BasePart") and x.Transparency < 1 then shown += 1 end end
	check(shown > 20, `{where}: trang phục có {shown} khối`)
	check(c:FindFirstChild("Weapon") ~= nil, where .. ": có vũ khí")
	check(head:FindFirstChild("NameTag") ~= nil, where .. ": có bảng tên")
end
local id = 9001
local function join(opts) opts = opts or {}; opts.id = id; local b = T.bot("An", opts); E.run(3); return b end
local a = join(); look(a, "novice", "vào lần đầu, kiếm")
for i, hero in { "archer", "wizard", "ronin", Heroes.List[#Heroes.List].Id } do
	E.asServer(DS.set, a.player, { "Heroes", hero }, 0); E.run(3.2)
	check(a.call("EquipHero", hero), "đổi sang " .. hero); E.run(1); look(a, hero, "đổi sang " .. hero)
	E.leave(a.player); E.run(3)
	E.avatar = ({ 0.15, 2.5, 0.02, 6 })[i] -- avatar của tài khoản tải nhanh hoặc chậm
	a = join(); E.run(E.avatar); look(a, hero, `vào lại, avatar tải {E.avatar} giây, {hero}`)
	a.hum().Health = 0; E.run(8 + E.avatar * 2); look(a, hero, "hồi sinh, " .. hero)
end
E.avatar = nil
-- Roblox không tải được bộ mô tả: phải dùng cách dự phòng mà vẫn ra đúng nhân vật
E.noDesc = true; E.leave(a.player); E.run(3); a = join(); E.run(2); look(a, Heroes.List[#Heroes.List].Id, "dự phòng"); E.noDesc = nil
-- người mới chưa chọn lối đánh rồi chọn phép
local b = T.bot("Moi", { id = 9002, fresh = true }); E.run(2); check(b.call("ChooseStarter", "wizard"), "chọn phép"); E.run(1); look(b, "wizard", "vừa chọn phép")
E.leave(b.player); E.run(3); b = T.bot("Moi", { id = 9002, fresh = true }); E.run(3); look(b, "wizard", "người mới vào lại")
-- chết trên đảo thì hồi sinh ở khu trứng của đảo đó, chưa mở cổng cũng vậy, không bị Roblox kéo về thị trấn
local CP, V2 = T.cfg("Checkpoints"), E.base.Vector2; E.asServer(DS.set, b.player, { "Checkpoints", "forest" }, true); local z = T.cfg("Zones").ById.forest
b.goto(T.WM.ground(z.Camp.X, z.Camp.Y, 3)); E.run(0.5); b.hum().Health = 0; E.run(8)
local function yard(id, why) local m = T.cfg("Markets").ById[id]; local p = b.root().Position; check((V2.new(p.X, p.Z) - m.Yard).Magnitude < 6, why .. ": " .. tostring(p)); check(b.root().CFrame.LookVector:Dot((E.base.Vector3.new(m.Yard.X, 0, m.Yard.Y) - E.base.Vector3.new(m.Zone.Camp.X, 0, m.Zone.Camp.Y)).Unit) > 0.9, "quay mặt về trứng " .. id) end
yard("forest", "hồi sinh ở khu trứng forest"); look(b, "wizard", "hồi sinh ở khu trứng")
for _, z in T.cfg("Zones").List do b.goto(T.WM.ground(z.Arena.X, z.Arena.Y, 3)); E.run(0.4); b.hum().Health = 0; E.run(8); yard(z.Id, "chết ở sân trùm " .. z.Id) end
check(T.data(b).Checkpoints.snow == nil, "hồi sinh không tự mở cổng"); b.goto(T.WM.ground(30, 40, 3)); E.run(0.4); b.hum().Health = 0; E.run(8); check(b.root().Position.X ^ 2 + b.root().Position.Z ^ 2 < 130 ^ 2, "chết ở thị trấn về thị trấn")
-- vừa hồi sinh, đang chờ tải khu trứng mà bấm AFK thì không bị kéo ra khỏi khu AFK
b.goto(T.WM.ground(z.Camp.X, z.Camp.Y, 3)); E.run(0.4); E.stream = 3; b.hum().Health = 0; local old = b.player.Character; E.run(12, nil, function() return b.player.Character ~= old and b.root() ~= nil and b.hum() ~= nil and b.hum().Health > 0 end); local on = b.call("AfkToggle"); E.run(8); if not on then on = b.call("AfkToggle"); E.run(5) end; E.stream = nil; check(on, "bật AFK sau khi hồi sinh")
check(b.afk ~= nil and b.root().Position.Y > 250, "vẫn ở khu AFK: " .. tostring(b.root().Position)); b.call("AfkToggle"); E.run(1)
T.done() require("@lune/process").exit(0)

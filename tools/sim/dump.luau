local T = require("./common")
local U = require("./uitools")
local E = T.E
local D, isA = E.D, E.isA
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local OUT = "../view/data/"
local mode = process.args[1]
local W, H = tonumber(process.args[2] or "1280"), tonumber(process.args[3] or "720")
local TAG = process.args[4] or ""
if TAG:sub(1, 6) == "_phone" then T.preboot = true end
T.boot({}); if TAG:sub(1, 6) == "_phone" then local u = E.game:GetService("UserInputService"); D[u].props.TouchEnabled = true; D[u].props.KeyboardEnabled = false end; if mode ~= "world" then E.inset = 58 end; E.workspace.CurrentCamera.ViewportSize = E.base.Vector2.new(W, H)
local function r3(n) return math.floor(n * 1000 + 0.5) / 1000 end
local function hex(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
local function g(p, k, def) local ok, v = pcall(function() return p[k] end); if ok and v ~= nil then return v end; return def end
local MATS = {}
local function shape(p)
	for _, c in D[p].children do if D[c].class == "SpecialMesh" and g(c, "MeshType") == E.Enum.MeshType.Sphere then return 1 end end
	local s = g(p, "Shape"); local n = s and s.Name or "Block"
	return if n == "Ball" then 1 elseif n == "Cylinder" then 2 elseif n == "Wedge" then 3 else 0
end
local function part(p)
	local tr = g(p, "Transparency", 0); if tr >= 0.99 then return nil end
	local cf, s = p.CFrame, p.Size
	local out = { shape(p), g(p, "Material", E.Enum.Material.Plastic).Name, r3(tr) }
	local c = hex(p.Color); table.insert(out, c[1]); table.insert(out, c[2]); table.insert(out, c[3])
	for _, v in { cf:GetComponents() } do table.insert(out, r3(v)) end
	for _, v in { s.X, s.Y, s.Z } do table.insert(out, r3(v)) end
	return out
end
local function parts(root) local out = {}; for _, x in root:GetDescendants() do if isA(D[x].class, "BasePart") and D[x].class ~= "Terrain" then local q = part(x); if q then table.insert(out, q) end end end; return out end
local function seq(s, alpha) local out = {}; for _, k in s.Keypoints do table.insert(out, { k.Time, if alpha then k.Value else hex(k.Value) }) end; return out end
local function ui(p, px, py)
	local d = D[p]; local a = d.abs
	if not a or d.props.Visible == false then return nil end
	local n: any = { c = d.class, n = d.name, x = r3(a.x - px), y = r3(a.y - py), w = r3(a.w), h = r3(a.h), z = g(p, "ZIndex", 1), bg = hex(g(p, "BackgroundColor3", E.base.Color3.new(1, 1, 1))), ba = r3(1 - g(p, "BackgroundTransparency", 0)), clip = g(p, "ClipsDescendants", false) or d.class == "ScrollingFrame", rot = g(p, "Rotation", 0), k = {} }
	if d.class:find("Text") then
		n.t = if g(p, "MaxVisibleGraphemes", -1) == 0 then nil else g(p, "Text", ""); n.ts = r3(g(p, "TextSize", 14) * a.s); n.tc = hex(g(p, "TextColor3", E.base.Color3.new())); n.ta = r3(1 - g(p, "TextTransparency", 0))
		n.ax = g(p, "TextXAlignment", E.Enum.TextXAlignment.Center).Name; n.ay = g(p, "TextYAlignment", E.Enum.TextYAlignment.Center).Name; n.wrap = g(p, "TextWrapped", false); n.trunc = g(p, "TextTruncate", E.Enum.TextTruncate.None).Name ~= "None"
		if d.class == "TextBox" and n.t == "" then n.t = g(p, "PlaceholderText", ""); n.tc = hex(g(p, "PlaceholderColor3", E.base.Color3.fromRGB(178, 178, 178))) end
		local f = g(p, "FontFace"); n.fw = f and f.Weight and f.Weight.Name or "Heavy"; n.ff = f and tostring(f.Family) or nil; n.lh = g(p, "LineHeight", 1)
	end
	if d.class == "CanvasGroup" then n.ga = 1 - g(p, "GroupTransparency", 0) end
	if d.class == "ImageLabel" then n.img = tostring(g(p, "Image", "")) end
	if d.class == "ViewportFrame" then
		local cam = g(p, "CurrentCamera"); if cam then
			local cf = cam.CFrame; n.vp = { parts = parts(p), cam = { cf:GetComponents() }, fov = g(cam, "FieldOfView", 70), tint = hex(g(p, "ImageColor3", E.base.Color3.new(1, 1, 1))), a = 1 - g(p, "ImageTransparency", 0) } end
	end
	for _, c in d.children do local cd = D[c]
		if cd.class == "UICorner" then local r = c.CornerRadius; n.r = r3(math.min(a.w, a.h) * r.Scale + r.Offset * a.s)
		elseif cd.class == "UIStroke" and g(c, "Enabled", true) then local s = { r3(g(c, "Thickness", 1) * a.s), hex(c.Color), r3(1 - g(c, "Transparency", 0)) }; if (n.t or cd.parent and D[p].props.Text) and g(c, "ApplyStrokeMode").Name == "Contextual" then n.tst = s else n.st = s end
		elseif cd.class == "UIGradient" and g(c, "Enabled", true) then n.g = { seq(g(c, "Color", E.base.ColorSequence.new(E.base.Color3.new(1, 1, 1))), false), g(c, "Rotation", 0), if cd.props.Transparency then seq(c.Transparency, true) else nil }
		elseif cd.class == "UIPadding" and n.t then n.pad = { g(c, "PaddingLeft", E.base.UDim.new()).Offset * a.s, g(c, "PaddingRight", E.base.UDim.new()).Offset * a.s }
		elseif isA(cd.class, "GuiObject") and cd.abs then
			local k = ui(c, a.x, a.y); if k and k.y < 4000 then table.insert(n.k, k) end end
	end
	return n
end
local function screens(b)
	E.dirty = true; E.layout()
	local list = {}
	for _, s in b.gui():GetChildren() do if D[s].class == "ScreenGui" and g(s, "Enabled", true) then
		local kids = {}; for _, c in D[s].children do if isA(D[c].class, "GuiObject") then local k = ui(c, 0, 0); if k then table.insert(kids, k) end end end
		table.insert(list, { n = D[s].name, o = g(s, "DisplayOrder", 0), k = kids }) end end
	table.sort(list, function(x, y) return x.o < y.o end)
	return list
end
local set = function(b, path, v) E.asServer(T.svc("DataService").set, b.player, path, v) end
local a = U.client("Player1", { id = 777 })
set(a, "Coins", 2845000); set(a, "Gems", 9000); set(a, "Level", 47); set(a, "Quest", { Index = 12, Progress = 31 }); E.run(0.3)
local home = a.root().Position
for _, e in { "meadow", "forest", "desert", "desert", "forest" } do T.market(a, e); a.call("Hatch", e, 3); E.run(0.3) end
for i = 1, 3 do a.call("Summon", "gear", 10); E.run(0.2); set(a, "Gems", 9000); a.call("Summon", "hero", 10); E.run(0.2); set(a, "Gems", 9000) end
a.call("WearBest"); a.call("EquipBestPets"); T.market(a, "meadow"); a.call("BuyWeapon", "iron"); T.market(a, "desert"); a.call("BuyWeapon", "scimitar"); a.goto(home); set(a, { "Weapons", "hammer" }, true); a.call("EquipWeapon", "scimitar")
local best, bv = nil, 0; for id in T.data(a).Heroes do local dmg = T.cfg("Heroes").ById[id].Stats.Damage or 0; if dmg > bv then best, bv = id, dmg end end; if best then local lv = T.data(a).Level; a.call("EquipHero", best); set(a, "Level", lv) end
E.asServer(T.svc("ProgressService").refresh, a.player); set(a, "Gems", 1240); E.run(1)
local M = a.mod("UI.Manager")
local function save(name, t) fs.writeFile(OUT .. name .. TAG .. ".json", serde.encode("json", t)) end
if mode == "ui" then
	-- trạng thái mẫu: có sự kiện, có nhiệm vụ truy nã, một thuốc đang dùng
	set(a, "Items", { hppotion = 5, coin = 1, luck = 2, stone = 14 }); a.call("UseItem", "coin"); E.run(1.5); a.call("UseItem", "luck"); set(a, "Bounty", { Target = "slime", Count = 24, Progress = 9 }); set(a, "Pvp", { Kills = 128, Deaths = 74, Honor = 2310, Streak = 4, Best = 11, Wins = 9 })
	local svc = T.svc("EventService"); if svc and svc.run and process.args[6] ~= "calm" then pcall(function() E.asServer(svc.run, process.args[6] or "invasion") end) end
	E.run(if TAG:sub(1, 6) == "_phone" then 12 else 9)
	if tonumber(process.args[5] or "0") ~= 2 then save("ui_HUD", { w = W, h = H, ui = screens(a) }) end
	local names = {}; for n in M.Windows do table.insert(names, n) end; table.sort(names)
	local half = tonumber(process.args[5] or "0")
	for i, n in names do if half > 0 and i % 2 ~= half - 1 then continue end; 
		E.asClient(a.player, function() M.open(n, if n == "Egg" then "forest" else nil) end); E.run(1.6); save("ui_" .. n, { w = W, h = H, ui = screens(a) }); E.asClient(a.player, function() if M.Current then M.close() end end); E.run(0.6) end
	print("cửa sổ:", table.concat(names, " "))
elseif mode == "states" then
	-- các trạng thái đặc biệt của HUD, màn mở thưởng, màn tải
	local Net = T.mod("ReplicatedStorage.Shared.Net")
	local function shot(name) save("st_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function fire(name, ...) local args = { ... }; E.asServer(function() Net.fire(a.player, name, table.unpack(args)) end) end
	local function client(f) E.asClient(a.player, f) end
	E.run(12)
	set(a, "Quest", { Index = 3, Progress = 6 }); set(a, "Bounty", {}); a.call("EquipHero", "novice"); set(a, "Level", 4); set(a, "Coins", 120); a.player:SetAttribute("Pvp", true); E.run(2); shot("low")
	set(a, "Quest", { Index = 6, Progress = 0 }); set(a, "Level", 12); fire("TradeRequest", 5, "Player2", 24); E.run(2); shot("quest")
	client(function() a.mod("Controllers.Combat").setAuto(true) end); a.goto(T.WM.ground(T.cfg("Zones").ById.meadow.Center.X, T.cfg("Zones").ById.meadow.Center.Y, 3)); E.run(3); shot("auto"); client(function() a.mod("Controllers.Combat").setAuto(false) end)
	if process.args[5] == "quick" then T.done(); return end
	E.run(3.2); if best then a.call("EquipHero", best) end; set(a, "Level", 60); set(a, "Quest", { Index = 12, Progress = 31 }); set(a, "Bounty", { Target = "slime", Count = 24, Progress = 9 }); a.player:SetAttribute("Pvp", false); E.run(1)
	client(function() a.mod("UI.Toast").show("Bounty accepted: defeat 24 Slime", "success") end)
	fire("PvpKill", "Player2", "Player3", 5); fire("PvpKill", "Player4", "Player1", 0)
	T.storm("snow"); for _, e in T.svc("EnemyService").List do if e.Def.Boss and e.Def.Zone == "snow" then a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; a.goto(e.Pos + E.base.Vector3.new(0, 4, 30)); break end end
	E.run(1.5); shot("boss")
	a.goto(T.WM.ground(6, 62, 3)); E.run(6)
	fire("ModeState", { Id = 1, Mode = "arena", Title = "PvP Arena", State = "running", Host = 777, Players = { { Name = "Player1" }, { Name = "Player2" } }, TimeLeft = 132, Remaining = 0, Scores = { { Name = "Player1", UserId = 777, Kills = 6 }, { Name = "Player2", UserId = 2, Kills = 4 } } })
	fire("LevelUp", a.player, 61); E.run(0.9); shot("arena")
	fire("ModeState", nil); E.run(4)
	a.call("AfkToggle"); E.run(3); fire("Afk", { Minutes = 12, Coins = 45200, Xp = 88000, Gems = 6, Stones = 2, NextAt = E.now + 22 }); E.run(1.5); shot("afk"); a.call("AfkToggle"); E.run(3)
	local R = a.mod("UI.Reveal")
	E.asClient(a.player, R.play, { { Kind = "hero", Id = "voidking", Rarity = "Mythic", New = true } }); E.run(1.1); shot("shake"); E.run(2.2); shot("one"); E.run(6)
	local ten = {}; for i, id in { "ronin", "druid", "icemage", "thief", "berserker", "blossom", "dragoon", "thief", "ronin", "druid" } do local h = T.cfg("Heroes").ById[id]; table.insert(ten, { Kind = "hero", Id = h and id or T.cfg("Heroes").List[i].Id, Rarity = (h or T.cfg("Heroes").List[i]).Rarity, Star = 2 }) end
	E.run(20, nil, function() return not R.Busy end); E.asClient(a.player, R.play, ten); E.run(5.5); shot("ten"); E.run(9)
	E.asClient(a.player, a.mod("UI.Loading").show); E.run(2.2); shot("loading")
elseif mode == "cine" then
	-- phim ra mắt riêng của tướng hiếm nhất: mỗi tướng vài khoảnh khắc. CINE=mã tướng để chụp một tướng, AT=các giây
	local Legends, R = a.mod("UI.Legends"), a.mod("UI.Entrance"); local Ent = R
	local only, at = process.env.CINE, process.env.AT
	local MOMENTS = { dragoon = { 0.8, 1.55, 2.05, 3.6 }, saint = { 0.5, 1.3, 2.1, 3.4 }, assassin = { 0.45, 1, 2.05, 3.4 }, voidking = { 0.9, 1.35, 1.8, 3, 5.4 }, emperor = { 0.4, 1.7, 3.1, 4.2, 5.6 } }
	E.tweening = true
	if only ~= "epic" then for id, times in MOMENTS do
		if only and only ~= id then continue end
		if at then times = {}; for x in at:gmatch("[%d%.]+") do table.insert(times, tonumber(x) :: number) end end
		local h = T.cfg("Heroes").ById[id]; local rarity = require("./common").cfg("Rarities")[h.Rarity]; local clock = 0
		E.asClient(a.player, function() Ent.play(M.Top, { Id = id, Name = h.Name, Title = `{h.Title}  •  {T.cfg("Styles").ById[h.Style].Name}`, Rank = rarity.Rank, Rarity = rarity.Name, Color = rarity.Color, Element = h.Element, Rig = function() end, Note = "NEW!" }) end)
		for i, t in times do E.run(t - clock, 1 / 30); clock = t; save(`cine_{id}{i}`, { w = W, h = H, ui = screens(a) }) end; E.run(Legends[id].Length + 1.5 - clock)
	end end
	if not only or only == "epic" then E.asClient(a.player, a.mod("UI.Reveal").play, { { Kind = "hero", Id = "berserker", Rarity = "Epic", New = true } }); E.run(3.5); save("cine_epic", { w = W, h = H, ui = screens(a) }) end
elseif mode == "new" then
	-- màn chọn lối đánh, bảng đồ rơi từ trùm, bản đồ, nhân vật khởi đầu chưa mở
	local function shot(name) save("new_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f) E.asClient(a.player, f) end
	E.run(8); set(a, "Starter", ""); E.run(0.5); client(a.mod("UI.Starter").show); E.run(2); shot("starter")
	for _, x in U.buttons(M.Top) do if D[x].name == "Choose" and D[D[D[x].parent].parent].name == "archer" then U.click(x) end end; E.run(0.6); shot("confirm")
	a.call("ChooseStarter", "archer"); for _, x in D[M.Top].children do if D[x].name == "Starter" then x:Destroy() end end
	set(a, "Hero", "archer"); E.run(1); T.svc("EventService").run = function() return true end
	E.asServer(T.mod("ReplicatedStorage.Shared.Net").fire, a.player, "BossLoot", a.root().Position + E.base.Vector3.new(0, 3, -14), "slimeking", { { Kind = "weapon", Id = "royaljelly", Rarity = "Rare" }, { Kind = "gear", Set = T.cfg("Gear").Sets[1].Id, Slot = "Head", Name = "Meadow Helmet", Rarity = "Epic" }, { Kind = "item", Id = "gearticket", Amount = 1, Rarity = "Rare" }, { Kind = "item", Id = "stone", Amount = 5, Rarity = "Common" }, { Kind = "item", Id = "hppotion", Amount = 3, Rarity = "Common" } })
	E.run(12, nil, function() return M.Top:FindFirstChild("BossLoot", true) ~= nil end); E.run(1.6); shot("drops"); E.run(8)
	client(function() M.open("Map") end); E.run(1.5); shot("map"); client(function() M.close() end); E.run(0.5)
	client(function() M.open("Shop", "weapon") end); E.run(1.5); shot("shop"); client(function() M.close() end); E.run(0.5)
	client(function() M.open("Heroes") end); E.run(1.5); shot("heroes")
elseif mode == "notice" then
	-- làn thông báo ở mép trên: vào vùng + thông báo ngắn, thẻ boss + loa, bảng đồ rơi, mở cửa sổ
	local function shot(name) save("notice_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f) E.asClient(a.player, f) end
	E.run(10); T.svc("EventService").run = function() return true end
	local Toast, Alerts, B = a.mod("UI.Toast"), a.mod("UI.Alerts"), a.mod("UI.Bosses")
	client(function() Toast.banner("Green Meadow", "Level 1 - 12", T.cfg("Zones").ById.meadow.Color, 4); Toast.show("+5 Upgrade Stone", "loot:Rare"); Toast.show("Not enough coins", "error") end); E.run(1); shot("banner"); E.run(5)
	client(function() local e = B.List[1]; Alerts.card({ Key = "x", Title = e.Def.Name, Color = e.Zone.Color, Sub = `Boss Lv.{e.Def.Level} is here! {e.Zone.Name}`, Draw = function(box) a.mod("UI.Kit").viewport({ Size = E.base.UDim2.fromScale(1, 1), Parent = box }).show(T.mod("ReplicatedStorage.Shared.Models.EnemyModels").rig(e.Def), 1.05) end, Go = function() end }); Toast.announce("Someone summoned a Legendary hero: Dark King!", "Legendary"); Toast.show("Quest complete!", "success") end); E.run(1); shot("card"); E.run(12)
	client(function() M.open("Shop", "weapon"); Toast.show("Bought Iron Bow", "success"); Toast.show("Not enough coins", "error") end); E.run(1); shot("window")
elseif mode == "grow" then
	-- nâng cấp vũ khí, thành tựu, bảng trùm, thẻ báo, màn ra mắt
	local function shot(name) save("grow_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	local function close() client(function() if M.Current then M.close() end end); E.run(0.5) end
	local function press(root, text) for _, x in U.buttons(root) do if U.label(x):find(text, 1, true) then U.click(x); E.run(1); return end end; print("không thấy nút", text) end
	local RS = E.game:GetService("ReplicatedStorage")
	T.svc("EventService").run = function() return true end
	E.run(8); set(a, "Items", { stone = 420, core = 9, hppotion = 5, heroticket = 2 }); set(a, "WeaponLv", { scimitar = 7, iron = 2 }); set(a, "Gems", 1240); set(a, { "Counters", "Kills" }, 1360); a.call("ClaimAchievement"); E.run(6)
	if process.args[5] ~= "2" then
		client(function() M.open("Gear", "Weapon") end); E.run(1.6); shot("weapon"); do local V = require("./uitools"); for _, x in V.buttons(M.Windows.Gear.Root) do if D[x].name == "Enhance" then V.click(x) end end end; E.run(0.1); shot("upgraded"); E.run(2); close()
		client(function() M.open("Shop", "weapon") end); E.run(1.6); shot("shop"); close()
		client(function() M.open("Quests", "quest") end); E.run(1.6); shot("quests"); close()
		set(a, { "Counters", "Bosses" }, 26); set(a, { "Counters", "Enhanced" }, 60); E.run(1.2); shot("trophy"); E.run(6)
		client(function() M.open("Quests", "trophy") end); E.run(1.6); shot("trophies"); close()
		client(function() M.open("Modes", { Mode = "afk" }) end); E.run(1.6); shot("modes"); close()
	else
		local function at(t) return E.workspace:GetServerTimeNow() + t end; T.calm(); T.storm("desert"); RS:SetAttribute("Boss_elder", at(95)); RS:SetAttribute("Boss_dragon", at(200)); E.run(0.3); client(function() M.open("Events", "boss") end); E.run(1.6); shot("bosses"); close()
		RS:SetAttribute("Boss_pharaoh", at(1)); E.run(12); RS:SetAttribute("Boss_pharaoh", 0); RS:SetAttribute("Boss_elder", 0); E.run(1.3); shot("alerts"); E.run(16)
		local R = a.mod("UI.Reveal")
		client(R.play, { { Kind = "hero", Id = "voidking", Rarity = "Mythic", New = true } }); for i, t in { 1, 1.4, 1, 0.75, 0.4, 0.9, 1.6 } do E.run(t); shot("reveal" .. i) end; E.run(2.4); shot("card"); E.run(14)
		local UIS = E.game:GetService("UserInputService"); for _ = 1, 6 do E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = E.Enum.KeyCode.Unknown, UserInputType = E.Enum.UserInputType.MouseButton1 }, false); for _, x in U.buttons(M.Top) do if D[x].name == "Skip" or D[x].name == "Reveal" then U.click(x) end end; E.run(1) end
		a.goto(T.WM.ground(20, 60, 3)); E.run(1); a.call("AfkToggle"); E.run(4); client(function() end); E.asServer(function() T.mod("ReplicatedStorage.Shared.Net").fire(a.player, "Afk", { Minutes = 12, Coins = 45200, Xp = 88000, Gems = 6, Stones = 2, NextAt = 0 }) end); E.run(1.5); shot("afk")
	end
elseif mode == "skill" then
	-- bảng nâng cấp chiêu ở các cấp khác nhau, lúc vừa lên cấp và lên bậc, bảng nhân vật, menu, HUD có dấu bậc
	local function shot(name) save("skill_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	local function close() client(function() if M.Current then M.close() end end); E.run(0.5) end
	local function press(slot) for _, x in U.buttons(M.Windows.Skills.Root) do if D[x].name == "Upgrade" and x.Parent.Parent.Name == "Skill" .. slot then U.click(x) end end end
	T.svc("EventService").run = function() return true end
	for _, id in { "berserker", "saint", "voidking", "druid" } do set(a, { "Heroes", id }, 1) end
	E.run(8); set(a, "Items", { stone = 86, core = 3 }); set(a, "Hero", "berserker"); set(a, { "SkillLv", "berserker" }, { ["1"] = 3, ["2"] = 6, ["4"] = 10 }); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(0.5)
	client(function() M.open("Skills") end); E.run(1.6); shot("main"); press(1); E.run(0.32); shot("rankup"); E.run(2); press(2); E.run(2); set(a, "Coins", 900); E.run(0.5); shot("poor"); set(a, "Coins", 2845000)
	set(a, { "SkillLv", "saint" }, { ["1"] = 2, ["3"] = 7 }); client(function() M.open("Skills", "saint") end); E.run(1.6); press(1); E.run(0.25); shot("levelup"); E.run(1.5); close()
	client(function() M.open("Heroes") end); E.run(1.6); shot("heroes"); close(); client(function() M.open("Menu") end); E.run(1.6); shot("menu"); close(); E.run(1); shot("hud")
elseif mode == "weather" then
	-- biển tên đảo, tiêu đề khu trùm, bảng giờ, thẻ bão, báo trước, trùm xuất hiện, bảng Events
	local function shot(name) save("weather_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	local function close() client(function() if M.Current then M.close() end end); E.run(0.5) end
	T.svc("EventService").run = function() return true end; T.calm(); local WS = T.svc("WeatherService"); local z = T.cfg("Zones").ById.desert; a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(8)
	local RS = E.game:GetService("ReplicatedStorage"); local function soon(zone, t) local s = WS.List[zone]; s.Start = E.workspace:GetServerTimeNow() + t; s.Return = s.Start + 4; RS:SetAttribute("Weather_" .. zone, -s.Start); RS:SetAttribute("Boss_" .. s.Def.Id, s.Return) end
	set(a, "Level", 60); set(a, "Quest", { Index = 13, Progress = 0, Taken = true }); set(a, { "Checkpoints", "desert" }, true); E.run(8); soon("desert", 200); soon("snow", 90); soon("crystal", 330)
	a.goto(T.WM.ground(z.Camp.X, z.Camp.Y, 3)); E.run(1.6); shot("zone"); E.run(3); a.goto(T.WM.ground(z.Arena.X + 40, z.Arena.Y, 3)); E.run(1.6); shot("lair"); E.run(4)
	local board = E.workspace:FindFirstChild("BossSign"); if board then local gui = E.base.Instance.new("ScreenGui"); local box = E.base.Instance.new("Frame"); box.Size = E.base.UDim2.fromOffset(520, 160); box.Position = E.base.UDim2.fromOffset(380, 280); box.BackgroundTransparency = 1; box.Parent = gui; gui.Parent = a.gui(); local plate = board:FindFirstChild("Sign"):FindFirstChild("Plate"); plate.Parent = box; E.run(0.5); shot("sign"); plate.Parent = board:FindFirstChild("Sign"); gui.Parent = nil end
	soon("desert", 60); E.run(2); shot("warn"); a.goto(T.WM.ground(20, 60, 3)); E.run(8); soon("desert", 0); E.run(2.6); shot("card"); client(function() M.open("Events", "boss") end); E.run(5); shot("events"); client(function() M.open("Events", "event") end); E.run(1.5); shot("events2"); close(); E.run(9); set(a, "Level", 90)
	local s = WS.List.snow; local zs = T.cfg("Zones").ById.snow; a.goto(T.WM.ground(zs.Arena.X + 40, zs.Arena.Y, 3)); E.run(12); E.asServer(WS.begin, "snow"); E.run(7.6); shot("rise"); E.run(6); s.End = 0; E.run(3.2); shot("passed")
elseif mode == "boss" then
	-- phụ đề màn ra mắt trùm, tên chiêu và thẻ cuồng nộ
	local function shot(name) save("boss_" .. name, { w = W, h = H, ui = screens(a) }) end
	T.svc("EventService").run = function() return true end; T.calm(); local z = T.cfg("Zones").ById.volcano; local Srv = T.svc("BossService"); local f = T.WM.LairFront.volcano; set(a, "Level", 80); E.run(8)
	a.goto(T.WM.ground(z.Arena.X + f.X * 62, z.Arena.Y + f.Y * 62, 3)); for _ = 1, 60 do E.step(); if a.mod("Controllers.BossScene").Playing then break end end; E.run(2.7); shot("title"); E.run(4)
	for _, e in T.svc("EnemyService").List do if e.Def.Id == "dragon" then a.goto(T.WM.ground(z.Arena.X + f.X * 20, z.Arena.Y + f.Y * 20, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.asServer(T.svc("EnemyService").damage, e, a.player, e.MaxHp * 0.55); E.run(1.4); shot("rage") end end
elseif mode == "portal" then
	-- mở khoá checkpoint, bảng cổng, màn chuyển cảnh, chỉ đường tới cổng chưa mở, bản đồ
	local function shot(name) save("portal_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	T.svc("EventService").run = function() return true end
	local C = T.cfg("Checkpoints"); set(a, "Level", 34); for _, id in { "meadow", "forest", "cove" } do set(a, { "Checkpoints", id }, true) end
	local d = C.ById.desert; E.run(6); a.goto(T.WM.ground(d.Land.X, d.Land.Y, 3)); E.run(1.6); shot("unlock"); E.run(9)
	client(function() M.open("Portal") end); E.run(1.8); shot("board"); for _, b in U.buttons(M.Windows.Portal.Root) do if b:GetAttribute("Place") == "volcano" then U.click(b) end end; E.run(0.6); shot("lock"); for _, b in U.buttons(M.Windows.Portal.Root) do if b:GetAttribute("Place") == "cove" then U.click(b) end end; E.run(0.6); shot("cove")
	local function go(id) for _, n in { "Place", "Go" } do for _, b in U.buttons(M.Windows.Portal.Root) do if D[b].name == n and (n == "Go" or b:GetAttribute("Place") == id) then U.click(b); break end end; E.run(0.4) end end
	for _, b in U.buttons(M.Windows.Portal.Root) do if b:GetAttribute("Place") == "forest" then U.click(b) end end; E.run(0.5); for _, b in U.buttons(M.Windows.Portal.Root) do if D[b].name == "Go" then U.click(b) end end; E.run(0.2); shot("travel1"); E.run(0.45); shot("travel2"); E.run(0.72); shot("travel3"); E.run(5)
	client(function() M.open("Portal") end); E.run(1); go("volcano"); E.run(1.5); shot("track")
	client(function() M.open("Map") end); E.run(1.6); shot("map")
	for _, b in U.buttons(M.Windows.Map.Root) do for _, x in b:GetDescendants() do if D[x].class == "TextLabel" and D[x].props.Text == C.ById.frost.Name then U.click(b) end end end; E.run(0.8); shot("map2")
elseif mode == "king" then
	-- nhiệm vụ boss: bảng NPC, bảng bên phải khi đã nhận; phần hướng dẫn có nút Skip
	local function shot(name) save("king_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	set(a, "Quest", { Index = 2, Progress = 0 }); E.run(2); shot("guide")
	set(a, "Level", 32); set(a, "Quest", { Index = 9, Progress = 4, Taken = true }); T.npc(a, "forest"); E.run(8); client(function() M.open("Npc", "forest") end); E.run(1.5); shot("npc"); print(a.call("TakeHunt", "forest", "elder")); E.run(1); client(function() M.close() end); E.run(4); shot("taken")
elseif mode == "room" then
	-- bảng chế độ (dungeon, raid, tháp, boss), HUD trong dungeon và raid, bảng đồ rơi
	local function shot(name) save("room_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	local ES, DS = T.svc("EnemyService"), T.svc("DataService")
	T.svc("EventService").run = function() return true end
	set(a, "Level", 72); set(a, "Stats", { Power = 900, Vitality = 4000, Agility = 0, Luck = 0 }); set(a, "BestFloor", 23); set(a, { "Weapons", "colossusmaul" }, true); set(a, { "BossLuck", "raid_leviathan" }, 3); set(a, { "Counters", "Dungeons" }, 12); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(6)
	for _, x in { { "dungeon", { Mode = "dungeon", Zone = "desert" } }, { "raid", { Mode = "raid", Raid = "leviathan" } }, { "tower", { Mode = "tower" } }, { "boss", { Mode = "boss", Zone = "snow" } }, { "afk", { Mode = "afk" } } } do client(function() M.open("Modes", x[2]) end); E.run(1.6); shot(x[1]); client(function() M.close() end); E.run(0.5) end
	local function foes() local out = {}; for _, e in ES.List do if e.Group and not e.Dead then table.insert(out, e) end end; return out end
	local function room() return DS.session(a.player).Room end
	a.call("ModeCreate", "raid", "leviathan"); E.run(1); shot("lobby"); a.call("ModeStart"); E.run(4.4); shot("intro"); E.run(4); local boss = foes()[1]; E.asServer(ES.damage, boss, a.player, boss.MaxHp * 0.36); E.run(0.9); shot("shield"); E.run(3); shot("hud_raid")
	for _ = 1, 30 do if not room() or room().State == "ended" then break end; for _, e in foes() do E.asServer(ES.damage, e, a.player, if e == boss then e.MaxHp * 0.12 else 1e15) end; E.run(0.5) end; E.run(0.8); shot("win"); E.run(4.6); shot("loot"); E.run(8)
	a.call("ModeCreate", "dungeon", "desert", 1); a.call("ModeStart"); E.run(4); for _ = 1, 40 do for _, e in foes() do E.asServer(ES.damage, e, a.player, 1e15) end; if room().Goal then break end; E.run(0.25) end; E.run(4); shot("hud_dungeon")
elseif mode == "market" then
	-- khu chợ, NPC nhiệm vụ, Travelling Market, túi đồ
	local function shot(name) save("market_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f) E.asClient(a.player, f) end
	local function show(name, window, arg) client(function() M.open(window, arg) end); E.run(1.4); shot(name); client(function() if M.Current then M.close() end end); E.run(0.4) end
	local half = tonumber(process.args[5] or "0")
	E.run(7); T.npc(a, "desert"); set(a, "Quest", { Index = 13, Progress = 0 }); E.run(1)
	if half ~= 2 then
		shot("hud_talk"); show("npc", "Npc", "desert"); show("journal", "Quests", "quest"); a.call("TakeQuest", "desert"); a.call("TakeHunt", "desert", T.cfg("Enemies").ByZone.desert[2].Id); E.run(1.2); shot("hud_taken"); show("npc_taken", "Npc", "desert"); show("npc_other", "Npc", "meadow")
		set(a, "Quest", { Index = 5, Progress = 11 }); set(a, "Level", 12); E.run(5); E.asServer(function() T.svc("ProgressService").Event:Fire(a.player, "kill", "bee", 1) end); E.run(1); shot("done")
	end
	if half ~= 1 then
		set(a, "Level", 47); E.run(0.3); T.market(a, "desert"); show("weapon", "Shop", { Tab = "weapon", Market = "desert" }); show("item", "Shop", { Tab = "item", Market = "desert" }); show("egg", "Egg", "scarab"); show("forge", "Gacha", "gear")
		a.goto(home); E.run(0.3); show("shop_away", "Shop", "weapon"); show("item_away", "Shop", "item"); show("egg_gem", "Egg", "pharaoh"); show("forge_away", "Gacha", "gear"); show("merchant_away", "Merchant")
		local MS = T.svc("MerchantService"); E.asServer(MS.arrive, T.cfg("Zones").ById.desert); E.run(1.2); shot("alert"); local now = MS.current(); a.goto(T.WM.ground(now.X, now.Z, 3) + E.base.Vector3.new(0, 0, -8)); E.run(0.5); a.call("MerchantBuy", now.Visit, 3); show("merchant", "Merchant")
		set(a, "Items", { hppotion = 12, ironore = 3, moonore = 1, starore = 2, stone = 240, core = 9, heroticket = 2, luck = 1 }); E.run(0.3); show("bag", "Bag"); show("menu", "Menu"); show("map", "Map")
	end
elseif mode == "mount" then
	-- cạnh chuồng, đang cưỡi, bản đồ khi cưỡi, cửa sổ chuồng
	local function shot(name) save("mount_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f) E.asClient(a.player, f) end
	E.run(8); a.goto(T.cfg("Folk").at("hub", "mount") + E.base.Vector3.new(0, 1, 6)); E.run(2); shot("near")
	set(a, { "Boats", "sloop" }, true); set(a, "Boat", "sloop"); a.call("Ride"); E.run(2); shot("ride")
	client(function() M.open("Map") end); E.run(1.5); shot("map"); client(function() M.close() end); E.run(0.5)
	client(function() M.open("Stable", "hub") end); E.run(1.5); shot("shop")
elseif mode == "craft" then
	-- bàn chế đồ, nâng cấp bằng quặng, quặng trong túi, thưởng rơi của boss
	local function client(f) E.asClient(a.player, f) end
	local function shot(name) save("craft_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function show(name, window, arg, before) client(function() M.open(window, arg) end); E.run(1.4); if before then before(); E.run(0.8) end; shot(name); client(function() if M.Current then M.close() end end); E.run(0.4) end
	local U = require("./uitools"); local function press(name) return function() for _, x in U.buttons(M.Windows.Craft.Root) do if D[x].name == name then U.click(x) end end end end
	local bag = { stone = 240, core = 9, hppotion = 12 }; for i, z in T.cfg("Zones").List do bag["ore_" .. z.Id] = 130 - i * 19; bag["gem_" .. z.Id] = 15 - i * 2 end
	set(a, "Items", bag); set(a, "Level", 60); set(a, "Coins", 5e6); set(a, { "Weapons", "rubyfang" }, true); set(a, { "WeaponLv", "rubyfang" }, 7); set(a, "Weapon", "rubyfang"); E.run(9)
	show("away", "Craft", { Zone = "snow" }); T.market(a, "desert"); E.run(1); show("weapon", "Craft"); show("owned", "Craft", { Zone = "desert", Id = "rubyfang" }); show("gear", "Craft", { Zone = "desert", Id = "Head" }); show("fine", "Craft", { Zone = "desert", Id = "Neck" }, press("Grade_fine"))
	show("blade", "Gear", "Weapon"); show("bag", "Bag"); show("shop", "Shop", { Tab = "weapon", Market = "desert" })
	client(function() a.mod("UI.Reveal").play({ { Kind = "weapon", Id = "sungold", Rarity = "Rare" } }) end); E.run(4); shot("reveal")
elseif mode == "hero" then
	-- mỗi nhân vật một cấp: cửa sổ Heroes (đang dùng, chưa chơi), Skills, màn chuyển cảnh, HUD sau khi hồi sinh
	local function client(f) E.asClient(a.player, f) end
	local function shot(name) save("hero_" .. name, { w = W, h = H, ui = screens(a) }) end
	local ids = {}; for _, h in T.cfg("Heroes").List do if T.data(a).Heroes[h.Id] and h.Id ~= T.data(a).Hero then table.insert(ids, h.Id) end end
	for i, id in ids do if i % 3 ~= 0 then set(a, { "HeroLv", id }, { Level = (i * 37) % 90 + 2, Xp = 40, StatPoints = 6, Stats = { Power = 9, Vitality = 3, Agility = 0, Luck = 0 }, Weapon = "wood" }) end end
	E.run(9); client(function() M.open("Heroes") end); E.run(1.6); shot("list")
	local U, pick = require("./uitools"), T.cfg("Heroes").ById[ids[3] or ids[1]]; for _, x in U.buttons(M.Windows.Heroes.Root) do if U.label(x) == pick.Name then U.click(x); break end end; E.run(1); shot("new")
	client(function() M.open("Skills", pick.Id) end); E.run(1.4); shot("skills"); client(function() M.close() end); E.run(0.6)
	client(function() a.mod("UI.HeroSwap").go(pick.Id) end); E.run(0.4); shot("wipe"); E.run(1.6); shot("after")
elseif mode == "mini" then
	-- bản đồ nhỏ và nút checkpoint: thị trấn, trại có người giao nhiệm vụ, giữa bầy quái, khu boss, trên biển, lúc nút đang chờ
	local function shot(name) save("mini_" .. name, { w = W, h = H, ui = screens(a) }) end
	local Z = T.cfg("Zones").ById
	local run = T.svc("EventService").run; T.svc("EventService").run = function() return true end
	E.run(12); shot("town")
	for _, id in { "meadow", "desert", "snow" } do set(a, { "Checkpoints", id }, true) end; set(a, "Quest", { Index = 5, Progress = 0, Taken = false }); set(a, "Bounty", { Target = "slime", Count = 15, Progress = 9 })
	local b = T.bot("Player2", { id = 778 }); local m = Z.meadow; b.goto(T.WM.ground(m.Camp.X + 60, m.Camp.Y + 26, 3))
	local at = T.WM.ground(m.Camp.X - 14, m.Camp.Y + 24, 3); a.goto(at); a.hum().Health = 1e9; E.run(8); a.goto(at); E.run(1); shot("camp")
	local RS = E.game:GetService("ReplicatedStorage"); local q = T.WM.ground(Z.forest.Center.X + 20, Z.forest.Center.Y, 3); RS:SetAttribute("Merchant_X", q.X + 70); RS:SetAttribute("Merchant_Z", q.Z + 90); RS:SetAttribute("Merchant_Until", E.workspace:GetServerTimeNow() + 300)
	set(a, "Quest", { Index = 9, Progress = 3, Taken = true }); for _ = 1, 10 do a.goto(q); a.hum().Health = 1e9; E.run(0.6) end; shot("field")
	for _, x in U.buttons(M.Hud) do if D[x].name == "Checkpoint" then U.click(x) end end; E.run(3.5); shot("back")
	local v = Z.volcano; for _ = 1, 10 do a.goto(T.WM.ground(v.Arena.X - v.Dir.X * 90, v.Arena.Y - v.Dir.Y * 90, 3)); a.hum().Health = 1e9; E.run(0.5) end; shot("arena")
	a.goto(T.WM.ground(Z.meadow.Camp.X, Z.meadow.Camp.Y, 3)); E.run(2); a.call("Ride"); E.run(3); shot("ride")
	E.asServer(run, "market"); E.asClient(a.player, function() a.mod("Controllers.Guide").track({ Id = "boss_snow", Name = "Boss", Color = E.base.Color3.new(1, 1, 1), Icon = "demon", Point = T.WM.ground(Z.snow.Arena.X, Z.snow.Arena.Y, 3) }) end); E.run(7); shot("busy")
elseif mode == "v13" then
	local fire = function(name, ...) local args = { ... }; E.asServer(function() T.mod("ReplicatedStorage.Shared.Net").fire(a.player, name, table.unpack(args)) end) end
	-- màn hình tải, thẻ lên cấp, cửa hàng của người câu cá, bảng đồ có danh sách NPC, bản đồ nhỏ
	local function shot(name) save("v13_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	T.svc("EventService").run = function() return true end; T.calm(); E.run(6)
	set(a, "Tools", { wood = 2, mine = 3, fish = 2 }); set(a, "Jobs", { wood = 900, mine = 2600, fish = 1500 }); set(a, "Items", { oakwood = 64, stone = 14, fish_minnow = 3, fish_carp = 2, fish_scarab = 1 }); set(a, "Coins", 900000); set(a, "Level", 40); E.run(0.5)
	client(function() M.open("Angler", "snow") end); E.run(1.5); shot("angler"); client(function() M.close() end); E.run(0.6)
	client(function() M.open("Gather") end); E.run(1.5); shot("gather"); client(function() M.close() end); E.run(0.6)
	client(function() M.open("Map", "desert") end); E.run(1.5); shot("map"); client(function() M.close() end); E.run(0.6)
	fire("LevelUp", a.player, 41); E.run(1.2); shot("level"); fire("LevelUp", a.player, 50); E.run(1.2); shot("level10"); E.run(5)
	local done; E.asClient(a.player, function() done = a.mod("UI.Loading").show() end); E.run(2.6); shot("loading"); client(function() done() end); E.run(0.65); shot("loading_end"); E.run(2)
elseif mode == "gather" then
	-- bảng Gathering, sổ cá, menu, túi đồ, nút câu cá và thanh kéo
	local function shot(name) save("gather_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f, ...) E.asClient(a.player, f, ...) end
	T.svc("EventService").run = function() return true end; T.calm(); E.run(8); local G = T.cfg("Gather"); local FS = T.svc("FishService"); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9
	set(a, "Tools", { wood = 2, mine = 3, fish = 1 }); set(a, "Jobs", { wood = 900, mine = 2600, fish = 150 }); set(a, "Items", { oakwood = 64, roughstone = 31, frostwood = 12, granite = 40, stone = 14, core = 2, fish_minnow = 3, fish_carp = 2, fish_scarab = 1 })
	set(a, "Fish", { fish_minnow = { Count = 9, Best = 18.4 }, fish_carp = { Count = 3, Best = 51 }, fish_clover = { Count = 1, Best = 44 }, fish_sunray = { Count = 1, Best = 121 }, fish_scarab = { Count = 1, Best = 33 }, fish_mackerel = { Count = 4, Best = 40 } }); E.run(0.5)
	client(function() M.open("Gather") end); E.run(1.6); shot("tools"); client(function() M.open("Gather", "fish") end); E.run(1.6); shot("fish"); client(function() M.close() end); E.run(0.5)
	client(function() M.open("Menu") end); E.run(1.6); shot("menu"); client(function() M.close() end); E.run(0.5); client(function() M.open("Bag") end); E.run(1.6); shot("bag"); client(function() M.close() end); E.run(0.5)
	client(function() M.open("Craft", { Zone = "forest" }) end); E.run(1.6); shot("craft"); client(function() M.close() end); E.run(0.5)
	local z = T.cfg("Zones").ById.meadow; local stand
	for r = 60, 460, 6 do for k = 0, 40 do local x, y = z.Center.X + math.cos(k / 41 * 6.28) * r, z.Center.Y + math.sin(k / 41 * 6.28) * r; if not stand and G.water(x, y) then for q = 0, 11 do local sx, sz = x + math.cos(q) * 14, y + math.sin(q) * 14; if T.WM.landAt(sx, sz) == "meadow" and not T.WM.waterAt(sx, sz) and T.WM.height(sx, sz) > 1 then stand = T.WM.ground(sx, sz, 3) end end end end end
	a.goto(stand); E.run(1.2); a.goto(stand); E.run(1); local Fish = a.mod("Controllers.Fishing"); print("gần nước", Fish.Near); shot("near"); client(Fish.press); E.run(1.6); shot("wait")
	local line = FS.Casts[a.player]; if line then line.Fish = G.FishById.fish_clover; E.run(12, nil, function() return line.Stage == "bite" end); E.run(0.2); shot("bite"); client(Fish.press); E.run(0.7); shot("pull")
		for _ = 1, 6 do local s = Fish.Stage; if not s then break end; for _ = 1, 600 do if os and math.abs(G.needle(E.now - s.Began, s.Period) - s.Center) < s.Width * 0.3 then break end; E.step() end; client(Fish.press); E.run(0.45) end; print("kết quả", Fish.State, T.data(a).Counters.Fished); shot("caught") end
	for _, e in E.errors do print("LỖI", e) end
elseif mode == "tabs" then
	-- các thẻ phụ của cửa sổ + trao đổi
	local function shot(name) save("tab_" .. name, { w = W, h = H, ui = screens(a) }) end
	local function client(f) E.asClient(a.player, f) end
	local function press(root, text) for _, x in U.buttons(root) do if U.label(x):find(text, 1, true) then U.click(x); E.run(1); return end end; print("không thấy nút", text) end
	local function close() client(function() if M.Current then M.close() end end); E.run(0.5) end
	E.run(8); E.asServer(T.svc("EventService").run, "market"); E.run(4)
	client(function() M.open("Shop", "item") end); E.run(1.3); shot("shopitem"); press(M.Windows.Shop.Root, "Upgrades"); shot("shopup"); close()
	client(function() M.open("Gacha", "gear") end); E.run(1.3); shot("forge"); close()
	client(function() M.open("Quests", "explore") end); E.run(1.3); shot("explore"); close()
	client(function() M.open("Gifts") end); E.run(1); press(M.Windows.Gifts.Root, "Playtime"); shot("playtime"); press(M.Windows.Gifts.Root, "Codes"); shot("codes"); press(M.Windows.Gifts.Root, "Friends"); shot("friends"); close()
	client(function() M.open("Modes", { Mode = "arena" }) end); E.run(1.3); shot("arena"); close()
	client(function() M.open("Pets") end); E.run(1); press(M.Windows.Pets.Root, "Bulk"); shot("bulk"); close()
	E.asServer(T.mod("ReplicatedStorage.Shared.Net").fire, a.player, "Discover", T.cfg("Explore").List[1].Id, 25, false); E.run(0.8); shot("discover"); E.run(5)
	local b = U.client("Player2", { id = 778 }); local MB = b.mod("UI.Manager"); set(b, "Level", 20); set(b, "Coins", 1e5); E.run(0.3); T.market(b, "meadow"); b.call("Hatch", "meadow", 3); b.goto(home); E.run(0.5)
	b.call("TradeRequest", a.player.UserId); E.run(1); shot("invite"); for _, x in U.buttons(M.Top) do if U.label(x):find("Accept") then U.click(x) end end; E.run(1.5)
	local n = 0; for id in T.data(a).Pets do n += 1; if n <= 3 then a.call("TradeToggle", "Pets", id); E.run(0.3) end end; b.call("TradeToggle", "Pets", (next(T.data(b).Pets))); E.run(1); shot("trade")
else
	local WM, Zones = T.WM, T.cfg("Zones")
	local V3, CF = E.base.Vector3, E.base.CFrame
	local function scene(name, eye, look, fog, withUi)
		if withUi then E.follow = nil; E.workspace.CurrentCamera.CFrame = CF.lookAt(eye, look); E.run(1.5) end
		E.workspace.CurrentCamera.CFrame = CF.lookAt(eye, look)
		local list, labels = {}, {}
		for _, x in E.workspace:GetDescendants() do local d = D[x]
			if isA(d.class, "BasePart") and d.class ~= "Terrain" and (x.Position - eye).Magnitude < 620 then local q = part(x); if q then table.insert(list, q) end
			elseif d.class == "BillboardGui" then
				local host = g(x, "Adornee") or d.parent; local hp = host and (if isA(D[host].class, "BasePart") then host.Position else nil)
				if hp and (hp - eye).Magnitude < math.min(130, g(x, "MaxDistance", 1e9)) then
					local pos = hp + g(x, "StudsOffsetWorldSpace", V3.zero) + g(x, "StudsOffset", V3.zero); local lines, bar = {}, nil
					for _, t in x:GetDescendants() do if D[t].class == "TextLabel" and g(t, "Text", "") ~= "" then table.insert(lines, { t.Text, hex(t.TextColor3) }) elseif D[t].name == "Fill" or D[t].name == "Bar" then bar = { g(t, "Size").X.Scale, hex(t.BackgroundColor3) } end end
					local s = g(x, "Size"); table.insert(labels, { p = { pos.X, pos.Y, pos.Z }, l = lines, b = bar, s = { s.X.Scale, s.Y.Scale, s.X.Offset, s.Y.Offset } })
				end
			end
		end
		local step, half, hs, ms, idx, mats = 5, 500, {}, {}, {}, {}
		local cx, cz = math.floor(look.X / step) * step, math.floor(look.Z / step) * step
		for z = -half, half, step do for x = -half, half, step do
			local h = WM.height(cx + x, cz + z); local m = WM.material(cx + x, cz + z, h).Name
			if not idx[m] then table.insert(mats, m); idx[m] = #mats - 1 end
			table.insert(hs, r3(h)); table.insert(ms, idx[m]) end end
		save("world_" .. name, { w = W, h = H, eye = { eye.X, eye.Y, eye.Z }, look = { look.X, look.Y, look.Z }, fog = hex(fog), parts = list, labels = labels, ter = { step = step, half = half, cx = cx, cz = cz, h = hs, m = ms, mats = mats }, ui = if withUi then screens(a) else nil })
		print(name, #list, "khối", #labels, "nhãn")
	end
	local HUBFOG = E.base.Color3.fromRGB(199, 216, 255)
	E.follow = nil
	if mode == "track" then
		-- chấm đỏ chỉ đường: NPC ở xa, ngay bên cạnh, ở sau lưng, con quái, bến thuyền, đích bị một nút HUD che
		local function view(name, eye, look) scene("track_" .. name, eye, look, HUBFOG, true) end
		local function from(dir, back, up) local p = a.root().Position; return p - dir * (back or 16) + V3.new(0, up or 8, 0), p + dir * 14 + V3.new(0, 2, 0) end
		local function to(at) local p = a.root().Position; return (V3.new(at.X, 0, at.Z) - V3.new(p.X, 0, p.Z)).Unit end
		local m = Zones.ById.meadow; set(a, "Level", 5); set(a, "Quest", { Index = 5, Progress = 0 }); E.run(9)
		local npc = E.workspace:GetAttribute("Guide_npc_meadow"); local d0 = V3.new(m.Dir.X, 0, m.Dir.Y)
		local away = WM.ground(npc.X + d0.X * 70, npc.Z + d0.Z * 70, 3); a.goto(away); E.run(2); local d = to(npc); view("npc", from(d)); view("behind", from(-d)); view("side", from(V3.new(-d.Z, 0, d.X)))
		a.goto(npc + V3.new(d0.X * 8, 3, d0.Z * 8)); E.run(9); local q = to(npc); view("near", npc - q * 14 + V3.new(-q.Z * 13, 7, q.X * 13), npc + V3.new(0, 4, 0))
		set(a, "Quest", { Index = 1, Progress = 0 }); a.goto(WM.ground(m.Center.X, m.Center.Y, 3)); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(4); local G = a.mod("Controllers.Guide"); local mark = G.Mark; if mark then view("enemy", from(to(mark.View and mark.View.CFrame.Position or mark.Point))) end
		local v = Zones.ById.volcano; a.goto(WM.ground(m.Camp.X, m.Camp.Y, 3)); E.asClient(a.player, G.track, { Id = "x", Name = "Volcano", Color = v.Color, Icon = "portal", Point = WM.ground(v.Camp.X, v.Camp.Y) }); E.run(4); if G.Mark then view("far", from(to(G.Mark.Point))) end
	else
	a.goto(WM.ground(6, 62, 3)); E.run(2.5)
	local p = a.root().Position
	scene("hub", V3.new(20, p.Y + 24, 118), V3.new(-4, p.Y + 6, 0), HUBFOG, true)
	scene("aerial", V3.new(230, 210, 330), V3.new(-60, 10, -40), HUBFOG, false)
	for _, z in { Zones.ById.forest, Zones.ById.volcano } do
		local pos = WM.ground(z.Center.X, z.Center.Y, 3); E.follow = a.player; a.goto(pos); a.hum().Health = 1e9; E.run(3.2); a.goto(pos); E.run(0.1)
		local C = a.mod("Controllers.Combat"); E.asClient(a.player, function() C.attack() end); E.run(0.12)
		local c = a.root().Position; local dir = V3.new(z.Dir.X, 0, z.Dir.Y)
		scene(z.Id, c - dir * 26 + V3.new(9, 15, 0), c + dir * 12 + V3.new(0, 2, 0), z.Fog or HUBFOG, true)
	end
	local z = Zones.ById.snow; T.storm("snow"); for _, e in T.svc("EnemyService").List do if e.Def.Boss and e.Def.Zone == "snow" then
		local dir = V3.new(z.Dir.X, 0, z.Dir.Y); E.follow = a.player; a.goto(e.Pos - dir * 34 + V3.new(0, 4, 0)); a.hum().Health = 1e9; E.run(2.5); local c = a.root().Position; scene("boss", c - dir * 24 + V3.new(12, 13, 0), e.Pos + V3.new(0, 9, 0), z.Fog or HUBFOG, true) end end
	end
end
T.done()

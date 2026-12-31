local T = require("./common")
local U = require("./uitools")
local E = T.E
local process = require("@lune/process")
T.boot({ deferred = process.args[1] == "deferred" })
local DS, check = T.svc("DataService"), T.check
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local a = U.client("An", { id = 777 })
local function errs(label) if #E.errors + #E.warns > 0 then print(`-- sau {label}: {#E.errors} lỗi {#E.warns} cảnh báo`) end end
errs("khởi động"); local M = a.mod("UI.Manager")
check(T.count(M.Windows) >= 16, "đăng ký cửa sổ: " .. T.count(M.Windows))
set(a, "Coins", 1e7); set(a, "Gems", 9000); set(a, "Level", 60); set(a, "StatPoints", 90); E.run(0.5)
local home = a.root().Position; T.market(a, "meadow"); for i = 1, 5 do a.call("Hatch", "meadow", 3); E.run(0.2) end
a.call("Summon", "gear", 10); a.call("Summon", "hero", 10); a.goto(home); a.call("WearBest"); a.call("EquipBestPets"); E.run(1)
errs("nạp đồ")
-- chữ có ký tự mà phông Roblox thiếu phải được Glyphs vẽ thành hình (chữ gốc bị giấu); biển trong thế giới thì không được có
local G, seenBad = a.mod("UI.Glyphs"), {}
local function glyphs(root, where) for _, x in root:GetDescendants() do local cl = E.D[x].class
	if (cl == "TextLabel" or cl == "TextButton" or cl == "TextBox") and G.has(x.Text) and x.MaxVisibleGraphemes ~= 0 and not seenBad[x.Text] then seenBad[x.Text] = true; check(false, `ký tự lạ ở {where}: "{x.Text}" ({x:GetFullName()})`) end end end
local names = {}; for n in M.Windows do table.insert(names, n) end; table.sort(names)
do local k, half = {}, tonumber(process.args[2] or "0"); for i, n in names do if half == 0 or i % 2 == half - 1 then table.insert(k, n) end end; names = k end
local clicks = 0
for _, n in names do
	E.asClient(a.player, function() M.open(n) end); E.run(1.2)
	check(M.Current == M.Windows[n], "mở " .. n); errs("mở " .. n)
	-- bấm mọi nút đang thấy trong cửa sổ, 2 vòng
	for round = 1, 2 do
		for i, btn in U.buttons(M.Windows[n].Root) do
			if i > 60 then break end
			if M.Current ~= M.Windows[n] then E.asClient(a.player, function() M.open(n) end); E.run(0.3) end
			clicks += 1; U.click(btn); E.run(0.12)
			if #E.errors > 20 then break end
		end
		E.run(0.6)
	end
	errs("bấm trong " .. n)
	glyphs(a.player.PlayerGui, n)
	E.asClient(a.player, function() if M.Current then M.close() end end); E.run(0.8)
	a.call("ModeLeave"); a.call("TradeCancel"); if a.afk then a.call("AfkToggle") end
end
for _, btn in U.buttons(M.Hud) do clicks += 1; U.click(btn); E.run(0.3) end
errs("bấm HUD"); print("số lần bấm", clicks)
E.asClient(a.player, function() if M.Current then M.close() end end); E.run(1)

for i = 1, 6 do local z = T.cfg("Zones").List[i]; a.goto(E.base.Vector3.new(z.Market.X, T.WM.land(z.Market.X, z.Market.Y) + 4, z.Market.Y)); E.run(2.5) end
glyphs(a.player.PlayerGui, "HUD"); glyphs(E.workspace, "thế giới"); check(T.count(seenBad) == 0, "không còn chữ có ký tự lạ")
T.done()

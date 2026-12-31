local E = require("./engine")
local T = { E = E, fails = 0, passes = 0 }
function T.boot(opts)
	opts = opts or {}
	E.studio = opts.studio
	E.deferred = opts.deferred or false
	E.dt = opts.dt or 1 / 30
	E.load(require("@lune/process").env.RBXL or "../../build/SpiritBeastRealm.rbxl")
	E.runScript(E.serverCtx, E.find("ServerScriptService.Server.Main"))
	E.run(120, nil, function() for _, l in E.log do if l:find('Server ready') then return true end end; return false end)
	E.run(1)
	local WM = T.mod("ReplicatedStorage.Shared.WorldMap")
	E.ground = function(x, z) if x > WM.Bounds.X0 and x < WM.Bounds.X1 and z > WM.Bounds.Z0 and z < WM.Bounds.Z1 then return WM.height(x, z) end; return nil end
	T.WM = WM
end
function T.mod(path) return E.require(E.serverCtx, E.find(path)) end
function T.svc(name) return T.mod("ServerScriptService.Server.Services." .. name) end
function T.cfg(name) return T.mod("ReplicatedStorage.Shared.Config." .. name) end
function T.check(cond, text)
	if cond then T.passes += 1 else T.fails += 1; print("✗ FAIL: " .. text) end
	return cond
end
-- Người chơi giả: gọi remote như client thật
function T.bot(name, opts)
	opts = opts or {}
	local b = { name = name, events = {}, state = nil, afk = nil, trade = nil, mode = nil }
	opts.tap = function(event, ...)
		b.events[event] = (b.events[event] or 0) + 1
		b.last = b.last or {}; b.last[event] = table.pack(...)
		if event == "TradeState" then b.trade = ...
		elseif event == "ModeState" then b.mode = ...
		elseif event == "Afk" then b.afk = ...
		elseif event == "Notify" then b.notes = b.notes or {}; table.insert(b.notes, (...))
		elseif event == "State" and b.state then
			for _, patch in (...) do
				local node, path = b.state, patch[1]
				for i = 1, #path - 1 do node = node[path[i]]; assert(node, "patch thiếu nút " .. table.concat(path, ".")) end
				node[path[#path]] = patch[2]
			end
		end
	end
	b.player = E.join(name, opts)
	local remotes = E.find("ReplicatedStorage.Remotes")
	function b.call(action, ...)
		local args, res = table.pack(...), nil
		E.asClient(b.player, function() res = table.pack(remotes.Call:InvokeServer(action, table.unpack(args, 1, args.n))) end)
		local stop = E.now + 40
		while not res and E.now < stop do E.step() end
		assert(res, action .. " không trả lời")
		return table.unpack(res, 1, res.n)
	end
	function b.send(event, ...) local a = table.pack(...); E.asClient(b.player, function() remotes[event]:FireServer(table.unpack(a, 1, a.n)) end) end
	function b.root() local c = b.player.Character; return c and c:FindFirstChild("HumanoidRootPart") end
	function b.hum() local c = b.player.Character; return c and c:FindFirstChildOfClass("Humanoid") end
	function b.goto(pos) local r = b.root(); if r then r.CFrame = E.base.CFrame.new(pos) end end
	local ok, data = b.call("Ready")
	assert(ok, "Ready thất bại: " .. tostring(data))
	b.state = data
	if not opts.fresh and data.Starter == "" then b.call("ChooseStarter", "novice") end -- fresh: để nguyên màn chọn lối đánh
	E.run(1)
	return b
end
-- Đưa bot tới khu chợ của vùng, hoặc cạnh NPC giao nhiệm vụ
local function alive(b) for i = 1, 30 do local h = b.hum and b.hum(); if h and h.Health > 0 then if i > 1 then E.run(1) end; return end; E.run(0.3) end end -- vừa bị quái hạ thì chờ hồi sinh và ra tới cổng
function T.market(b, id) alive(b); local m = T.cfg("Markets").ById[id]; b.goto(T.WM.ground(m.At.X, m.At.Y, 3)); E.run(0.2) end
function T.npc(b, id) alive(b); local c = T.cfg("Zones").ById[id].Camp; b.goto(T.WM.ground(c.X, c.Y, 3)); E.run(0.2) end
function T.data(b) return T.svc("DataService").get(b.player) end
local function same(a, b, path)
	if type(a) ~= type(b) then return false, path end
	if type(a) ~= "table" then return a == b or (type(a) == "number" and math.abs(a - b) < 1e-9), path .. "=" .. tostring(a) .. "/" .. tostring(b) end
	for k, v in a do local ok, why = same(v, b[k], path .. "." .. tostring(k)); if not ok then return false, why end end
	for k in b do if a[k] == nil then return false, path .. "." .. tostring(k) .. " thừa" end end
	return true
end
function T.synced(b, label) E.run(0.2); local ok, why = same(T.data(b), b.state, "data"); T.check(ok, `{label}: client lệch server tại {why}`) end
-- Đứng yên lịch thời tiết của các đảo để bão không nổi lên giữa chừng; T.storm(vùng): gọi bão và trùm của nó ra ngay
function T.calm() for _, s in T.svc("WeatherService").List do if not s.Active then s.Start = E.workspace:GetServerTimeNow() + 1e5; s.Return = s.Start + 4 end end end
function T.storm(zone) local W = T.svc("WeatherService"); E.asServer(W.begin, zone); E.run(5.5); return W.List[zone] end
function T.count(t) local n = 0; for _ in t do n += 1 end; return n end
function T.done() print(`== {T.passes} đạt, {T.fails} trượt, lỗi script {#E.errors}, cảnh báo {#E.warns}`) end
-- Đưa đúng số tiền và nguyên liệu của một giá nâng cấp (Config/Upgrade)
function T.afford(client, cost)
	local items = {}; for _, entry in cost.Items do items[entry[1]] = (items[entry[1]] or 0) + entry[2] end
	E.asServer(function() local DS = T.svc("DataService"); DS.set(client.player, "Items", items); DS.set(client.player, "Coins", cost.Coins) end)
end
-- Chế độ thử thoải mái: đầy mọi nguyên liệu
function T.rich(client, n: number?)
	local items = {}; for _, item in T.cfg("Items").List do items[item.Id] = n or 99999 end
	E.asServer(function() local DS = T.svc("DataService"); DS.set(client.player, "Items", items); DS.set(client.player, "Coins", 1e12) end)
end
return T

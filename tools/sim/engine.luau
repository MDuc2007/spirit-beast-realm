-- Engine Roblox giả lập đủ dùng để chạy mã game trong Lune.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local Engine = { now = 0, epoch = 1_800_000_000, errors = {}, warns = {}, log = {}, dt = 1 / 30, taps = {}, quiet = true, ground = nil, deferred = false, stats = { remote = 0, bytes = 0 } }
local V3 = r.Vector3
local CF = {}
for _, k in { "Angles", "fromEulerAnglesXYZ", "fromEulerAnglesYXZ", "fromOrientation", "fromAxisAngle", "fromMatrix", "identity" } do CF[k] = r.CFrame[k] end
function CF.lookAt(eye, at, up)
	local z = (eye - at).Unit
	local x = (up or V3.new(0, 1, 0)):Cross(z)
	x = if x.Magnitude < 1e-4 then V3.new(1, 0, 0) else x.Unit
	local y = z:Cross(x)
	return r.CFrame.new(eye.X, eye.Y, eye.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end
CF.lookAlong = function(eye, dir, up) return CF.lookAt(eye, eye + dir, up) end
CF.new = function(...)
	local n, a, b = select("#", ...), ...
	if n == 0 then return r.CFrame.new() elseif n == 2 then return CF.lookAt(a, b) end
	return r.CFrame.new(...)
end

-- ===== Enum (interned để dùng làm khoá bảng) =====
local enumTypes = {}
local function internItem(item)
	local type_ = tostring(item.EnumType):gsub("^Enum%.", "")
	local t = enumTypes[type_]
	if not t then t = {}; enumTypes[type_] = t end
	if not t[item.Name] then t[item.Name] = item end
	return t[item.Name]
end
local Enum = setmetatable({}, { __index = function(self, name)
	local real = r.Enum[name]
	local proxy = setmetatable({ GetEnumItems = function()
		local out = {}
		for _, item in real:GetEnumItems() do table.insert(out, internItem(item)) end
		return out
	end }, { __index = function(t, key)
		local item = internItem(real[key])
		rawset(t, key, item)
		return item
	end, __tostring = function() return "Enum." .. name end })
	rawset(self, name, proxy)
	return proxy
end })
Engine.Enum = Enum

-- ===== typeof =====
local D = setmetatable({}, { __mode = "k" }) -- proxy -> dữ liệu
local SIGNAL, CONN = {}, {}
local function typeOf(v)
	if D[v] then return "Instance" end
	if type(v) == "table" then
		local mt = getmetatable(v)
		if mt == SIGNAL then return "RBXScriptSignal" elseif mt == CONN then return "RBXScriptConnection" end
		if type(mt) == "table" and mt.__rbx then return mt.__rbx end
	end
	return typeof(v)
end
Engine.typeof = typeOf

-- ===== Bộ lập lịch =====
local threadCtx = setmetatable({}, { __mode = "k" })
local serverCtx
local function currentCtx() return threadCtx[coroutine.running()] or serverCtx end
Engine.ctx = currentCtx
local timers, tcount = {}, 0 -- heap theo {at, seq, co, args}
local seq = 0
local function less(a, b) return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]) end
local function push(item)
	tcount += 1
	local i = tcount
	timers[i] = item
	while i > 1 do
		local p = i // 2
		if less(timers[i], timers[p]) then timers[i], timers[p] = timers[p], timers[i]; i = p else break end
	end
end
local function pop()
	local top = timers[1]
	timers[1] = timers[tcount]; timers[tcount] = nil; tcount -= 1
	local i = 1
	while true do
		local l, rr, m = i * 2, i * 2 + 1, i
		if l <= tcount and less(timers[l], timers[m]) then m = l end
		if rr <= tcount and less(timers[rr], timers[m]) then m = rr end
		if m == i then break end
		timers[i], timers[m] = timers[m], timers[i]; i = m
	end
	return top
end
local cancelled = setmetatable({}, { __mode = "k" })
local function report(co, err)
	local ctx = threadCtx[co]
	local text = `[{if ctx then ctx.name else "?"}] {err}\n{debug.traceback(co)}`
	table.insert(Engine.errors, text)
	if #Engine.errors <= 25 then print("!! LỖI " .. text) end
end
local function resume(co, ...)
	if cancelled[co] or coroutine.status(co) == "dead" then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok then report(co, err) end
end
local function toThread(f)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	if not threadCtx[co] then threadCtx[co] = currentCtx() end
	return co
end
local deferQueue = {}
local task = {}
function task.spawn(f, ...) local co = toThread(f); resume(co, ...); return co end
function task.defer(f, ...) local co = toThread(f); table.insert(deferQueue, { co, table.pack(...) }); return co end
function task.delay(t, f, ...)
	local co = toThread(f)
	seq += 1
	push({ Engine.now + math.max(t or 0, 0), seq, co, table.pack(...) })
	return co
end
function task.wait(t)
	local co, start = coroutine.running(), Engine.now
	seq += 1
	push({ Engine.now + math.max(t or 0, 0.0001), seq, co, "wait", start })
	return coroutine.yield()
end
function task.cancel(co) cancelled[co] = true end
Engine.task = task
local function flushDeferred()
	local guard = 0
	while #deferQueue > 0 do
		guard += 1
		if guard > 80 then error("defer re-entrancy") end
		local q = deferQueue; deferQueue = {}
		for _, item in q do resume(item[1], table.unpack(item[2], 1, item[2].n)) end
	end
end

-- ===== Signal =====
SIGNAL.__index = SIGNAL
CONN.__index = CONN
local function newSignal(name) return setmetatable({ name = name, conns = {} }, SIGNAL) end
function CONN:Disconnect() self.Connected = false end
CONN.disconnect = CONN.Disconnect
function SIGNAL:Connect(fn)
	assert(type(fn) == "function", "Connect cần function")
	local c = setmetatable({ Connected = true, fn = fn, ctx = currentCtx() }, CONN)
	table.insert(self.conns, c)
	if self.onConnect then self.onConnect(c) end
	return c
end
function SIGNAL:Once(fn) local c = self:Connect(fn); c.once = true; return c end
function SIGNAL:Wait() local co = coroutine.running(); self:Once(function(...) resume(co, ...) end); return coroutine.yield() end
local function fire(signal, filter, ...)
	if not signal then return end
	local conns = signal.conns
	if #conns == 0 then return end
	local dead = false
	for _, c in table.clone(conns) do
		if c.Connected and (not filter or filter(c)) then
			if c.once then c.Connected = false end
			local co = coroutine.create(c.fn)
			threadCtx[co] = c.ctx
			if Engine.deferred then table.insert(deferQueue, { co, table.pack(...) }) else resume(co, ...) end
		end
		dead = dead or not c.Connected
	end
	if dead then
		for i = #conns, 1, -1 do if not conns[i].Connected then table.remove(conns, i) end end
	end
end
Engine.fire = fire

-- ===== Instance =====
local validators, pristine = {}, {}
local function classOf(name)
	if not validators[name] then
		if name == "Player" or name == "Players" or name == "Terrain" or name:match("Service$") then
			local ok, v = pcall(r.Instance.new, name)
			validators[name] = ok and v or false
		else
			validators[name] = r.Instance.new(name)
		end
		pristine[name] = if validators[name] then r.Instance.new(name) else false
	end
	return validators[name], pristine[name]
end
local isaCache = {}
local SUPER = { Player = {}, Players = {}, Terrain = { BasePart = true, PVInstance = true }, Tween = { TweenBase = true } }
local function isA(class, target)
	if class == target or target == "Instance" then return true end
	local key = class .. "/" .. target
	if isaCache[key] == nil then
		local v = classOf(class)
		isaCache[key] = if v then v:IsA(target) else (SUPER[class] ~= nil and SUPER[class][target] == true)
	end
	return isaCache[key]
end
Engine.isA = isA

local EVENTS = {
	Instance = { "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "AncestryChanged", "Destroying", "AttributeChanged", "Changed" },
	GuiObject = { "MouseEnter", "MouseLeave", "InputBegan", "InputEnded", "InputChanged", "MouseMoved" },
	GuiButton = { "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" },
	TextBox = { "FocusLost", "Focused" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" }, BindableEvent = { "Event" },
	Players = { "PlayerAdded", "PlayerRemoving" }, Player = { "CharacterAdded", "CharacterRemoving", "Idled", "CharacterAppearanceLoaded" },
	Humanoid = { "Died", "StateChanged", "HealthChanged", "MoveToFinished", "Running" }, TextChatCommand = { "Triggered" }, ProximityPrompt = { "Triggered", "PromptShown", "PromptHidden" }, ProximityPromptService = { "PromptTriggered", "PromptShown", "PromptHidden" },
	RunService = { "Heartbeat", "RenderStepped", "Stepped", "PreSimulation", "PostSimulation", "PreRender" },
	UserInputService = { "InputBegan", "InputEnded", "InputChanged", "JumpRequest", "LastInputTypeChanged", "WindowFocusReleased" },
	Tween = { "Completed" }, BasePart = { "Touched", "TouchEnded" }, Sound = { "Ended" }, AnimationTrack = { "Stopped", "Ended" },
}
local eventCache = {}
local function hasEvent(class, key)
	local ck = class .. "/" .. key
	if eventCache[ck] == nil then
		local found = false
		for c, list in EVENTS do
			if table.find(list, key) and isA(class, c) then found = true; break end
		end
		eventCache[ck] = found
	end
	return eventCache[ck]
end

local FALLBACK = {
	Humanoid = { Health = 100, MaxHealth = 100, MoveDirection = V3.zero, WalkSpeed = 16, HipHeight = 2, JumpPower = 50, DisplayName = "", Sit = false, SeatPart = "NIL" }, Seat = { Occupant = "NIL" }, ProximityPromptService = { Enabled = true },
	BasePart = { AssemblyLinearVelocity = V3.zero, Mass = 1, Transparency = 0, LocalTransparencyModifier = 0 },
	Player = { UserId = 0, DisplayName = "", Character = "NIL", MembershipType = Enum.MembershipType.None, Neutral = true, Team = "NIL", AccountAge = 100 },
	UserInputService = { MouseEnabled = true, KeyboardEnabled = true, TouchEnabled = false, GamepadEnabled = false },
	Motor6D = { Transform = CF.new() },
	Camera = { ViewportSize = r.Vector2.new(1280, 720) }, Players = { LocalPlayer = "NIL", MaxPlayers = 20 },
	Workspace = { CurrentCamera = "NIL", DistributedGameTime = 0 }, DataModel = { PlaceId = 1, JobId = "sim-job", GameId = 1, PrivateServerId = "", PlaceVersion = 1 },
	ScreenGui = { AbsoluteSize = r.Vector2.new(1280, 720), AbsolutePosition = r.Vector2.zero },
	ImageLabel = { IsLoaded = true }, Sound = { IsPlaying = false, TimeLength = 1, Playing = false }, ProximityPrompt = {}, Terrain = {}, Lighting = { ClockTime = 14, Ambient = r.Color3.new(), OutdoorAmbient = r.Color3.new(), FogColor = r.Color3.new(), FogEnd = 1e5, Brightness = 2 },
}
local REFS = { PrimaryPart = true, Part0 = true, Part1 = true, Attachment0 = true, Attachment1 = true, Adornee = true, CurrentCamera = true, CameraSubject = true, Character = true, SoundGroup = true, SelectedObject = true, Value = true, RootPart = true, Head = true, Torso = true, LeftArm = true }
local GUI_DIRTY = { Size = true, Position = true, Visible = true, Parent = true, AutomaticSize = true, CanvasSize = true, AutomaticCanvasSize = true, CellSize = true, CellPadding = true, Padding = true, Scale = true, LayoutOrder = true, AnchorPoint = true, Text = true, TextSize = true, PaddingLeft = true, PaddingRight = true, PaddingTop = true, PaddingBottom = true, SortOrder = true, FillDirection = true, HorizontalAlignment = true, VerticalAlignment = true }
Engine.dirty = true

local Methods = {}
local newproxy_ = newproxy
local create
local function getEvent(d, key)
	local s = d.signals[key]
	if not s then s = newSignal(key); d.signals[key] = s end
	return s
end
local function partCF(d)
	local w = d.weld and D[d.weld]
	if w and w.parent ~= nil and not w.destroyed and w.props.Part0 then
		local base = partCF(D[w.props.Part0])
		if w.offset then return base * w.offset end
		return base * (w.props.C0 or CF.new()) * (w.props.C1 or CF.new()):Inverse()
	end
	return d.props.CFrame or CF.new()
end
Engine.partCF = function(p) return partCF(D[p]) end
local function attCF(d)
	local parent = d.parent and D[d.parent]
	local base = if parent and parent.class == "Attachment" then attCF(parent) elseif parent and isA(parent.class, "BasePart") and parent.class ~= "Terrain" then partCF(parent) else CF.new()
	return base * (d.props.CFrame or CF.new())
end
local function full(d) return if d.parent then full(D[d.parent]) .. "." .. d.name else d.name end

local mt = {}
local function getDefault(class, key)
	for c, list in FALLBACK do
		if list[key] ~= nil and isA(class, c) then return list[key], true end
	end
	local _, p = classOf(class)
	if p then
		local ok, v = pcall(function() return p[key] end)
		if ok then
			if typeof(v) == "EnumItem" then v = internItem(v) end
			return if v == nil then "NIL" else v, true
		end
		if tostring(v):find("missing default") or tostring(v):find("malformed") then return "NIL", true end
	end
	return nil, false
end
local methodCache = {}
local function findMethod(class, key)
	local ck = class .. "/" .. key
	if methodCache[ck] == nil then
		local found = false
		for c, list in Methods do
			if c ~= "Instance" and list[key] and isA(class, c) then found = list[key]; break end
		end
		methodCache[ck] = found or Methods.Instance[key] or false
	end
	return methodCache[ck]
end
function mt.__index(self, key)
	local d = D[self]
	if key == "Name" then return d.name elseif key == "Parent" then return d.parent elseif key == "ClassName" then return d.class end
	local v = d.props[key]
	if v ~= nil and key ~= "CFrame" and key ~= "Position" then return if v == "NIL" then nil else v end
	local m = findMethod(d.class, key)
	if m then return m end
	if hasEvent(d.class, key) then return getEvent(d, key) end
	if isA(d.class, "BasePart") then
		if key == "CFrame" then return partCF(d) elseif key == "Position" then return partCF(d).Position
		elseif key == "Orientation" then local x, y, z = partCF(d):ToOrientation(); return V3.new(math.deg(x), math.deg(y), math.deg(z)) end
	elseif d.class == "Attachment" then
		if key == "WorldPosition" then return attCF(d).Position elseif key == "WorldCFrame" then return attCF(d) elseif key == "Position" then return (d.props.CFrame or CF.new()).Position elseif key == "CFrame" then return d.props.CFrame or CF.new() end
	elseif d.class == "Players" and key == "LocalPlayer" then return currentCtx().player
	elseif d.class == "Humanoid" and key == "RootPart" then return d.parent and Methods.Instance.FindFirstChild(d.parent, "HumanoidRootPart")
	elseif d.class == "Workspace" and key == "Terrain" then return Methods.Instance.FindFirstChild(self, "Terrain")
	elseif d.class == "RemoteFunction" and (key == "OnServerInvoke" or key == "OnClientInvoke") then return d[key] end
	if v ~= nil then return if v == "NIL" then nil else v end
	if (key == "AbsoluteSize" or key == "AbsolutePosition" or key == "AbsoluteContentSize" or key == "AbsoluteCanvasSize" or key == "AbsoluteWindowSize" or key == "TextBounds") then
		if Engine.layout then Engine.layout() end
		local a = d.abs
		if key == "AbsoluteSize" or key == "AbsoluteWindowSize" then return if a then r.Vector2.new(a.w, a.h) else r.Vector2.zero
		elseif key == "AbsolutePosition" then return if a then r.Vector2.new(a.x, a.y) else r.Vector2.zero
		elseif key == "AbsoluteCanvasSize" then return if a then r.Vector2.new(a.cw or 0, a.ch or 0) else r.Vector2.zero
		else return r.Vector2.new(d.contentW or 0, d.contentH or 0) end
	end
	local def, ok = getDefault(d.class, key)
	if ok then return if def == "NIL" then nil else def end
	for _, child in d.children do if D[child].name == key then return child end end
	if d.class == "DataModel" then local ok2, s = pcall(Methods.DataModel.GetService, self, key); if ok2 then return s end end
	error(`{tostring(key)} is not a valid member of {d.class} "{full(d)}"`, 2)
end
local function changed(d, key)
	local s = d.propSignals and d.propSignals[key]
	if s then fire(s, nil) end
	local c = d.signals.Changed
	if c then fire(c, nil, if d.class:match("Value$") then d.props.Value else key) end
end
Engine.changed = changed
local setParent
function mt.__newindex(self, key, value)
	local d = D[self]
	if key == "Name" then assert(type(value) == "string", "Name phải là string"); d.name = value; changed(d, "Name"); return
	elseif key == "Parent" then setParent(self, value); return end
	if d.class == "RemoteFunction" and (key == "OnServerInvoke" or key == "OnClientInvoke") then d[key] = value; return end
	if REFS[key] and (value == nil or D[value]) then
		if key == "Part1" and value then
			D[value].weld = self
			if d.class == "WeldConstraint" and d.props.Part0 then
				local base, own = partCF(D[d.props.Part0]), D[value].props.CFrame or CF.new()
				d.offset = base:Inverse() * own
			end
		end
		d.props[key] = if value == nil then "NIL" else value
		changed(d, key)
		return
	end
	if hasEvent(d.class, key) or findMethod(d.class, key) then error(`{key} cannot be assigned to ({d.class})`, 2) end
	-- kiểm tra kiểu qua instance thật của Lune
	local v = classOf(d.class)
	local t = typeOf(value)
	if t == "ColorSequence" or t == "NumberSequence" then
		if (key == "Color" and t ~= "ColorSequence") or ((key == "Transparency" or key == "Size" or key == "WidthScale") and t ~= "NumberSequence") then error(`{d.class}.{key} sai kiểu {t}`, 2) end
	elseif v and not (FALLBACK[d.class] and FALLBACK[d.class][key] ~= nil) then
		local ok, err = pcall(function() v[key] = value end)
		if not ok then
			local text = tostring(err)
			if not text:find("malformed") then error(`Không gán được {d.class}.{key} = {tostring(value)} ({t}): {text:match("[^\n]*\n([^\n]*)") or text}`, 2) end
		end
		if t == "number" and value ~= value then error(`NaN gán vào {d.class}.{key}`, 2) end
	end
	if typeof(value) == "EnumItem" then value = internItem(value) end
	if isA(d.class, "BasePart") then
		if key == "Position" then value = CF.new(value) * partCF(d).Rotation; key = "CFrame"
		elseif key == "Orientation" then value = CF.new(partCF(d).Position) * CF.fromOrientation(math.rad(value.X), math.rad(value.Y), math.rad(value.Z)); key = "CFrame" end
		if key == "CFrame" then
			local p = value.Position
			if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then error("CFrame NaN", 2) end
		elseif key == "Size" and (value.X <= 0 or value.Y <= 0 or value.Z <= 0) then error("Part.Size <= 0: " .. tostring(value), 2) end
	elseif d.class == "Attachment" then
		if key == "Position" then key = "CFrame"; value = CF.new(value)
		elseif key == "WorldPosition" then d.pendingWorld = value; key = "CFrame"; value = CF.new(value) end
	elseif d.class == "Humanoid" then
		if key == "Health" then
			local before = d.props.Health or 100
			value = math.clamp(value, 0, d.props.MaxHealth or 100)
			d.props.Health = value
			if value ~= before then fire(d.signals.HealthChanged, nil, value); changed(d, "Health") end
			if value <= 0 and not d.dead then d.dead = true; fire(d.signals.Died, nil) end
			return
		elseif key == "MaxHealth" then
			d.props.MaxHealth = value
			if (d.props.Health or 100) > value then mt.__newindex(self, "Health", value) end
			changed(d, "MaxHealth")
			return
		end
	end
	local before = d.props[key]
	d.props[key] = if value == nil then "NIL" else value
	if GUI_DIRTY[key] then Engine.dirty = true end
	if before ~= value then changed(d, key) end
end
mt.__type = "Instance"
mt.__tostring = function(self) return D[self].name end
local count = 0
function create(class, name)
	local self = newproxy_(true)
	local m = getmetatable(self)
	for k, v in mt do m[k] = v end
	count += 1
	D[self] = { proxy = self, class = class, name = name or class, props = {}, children = {}, parent = nil, attrs = {}, signals = {}, tags = {}, id = count }
	return self
end
Engine.create, Engine.D = create, D

local tagSignals = {}
local tagged = {} -- [tag] = {[proxy]=true}
local function inGame(p) while p do local d = D[p]; if d.class == "DataModel" then return true end; p = d.parent end; return false end
local function eachDesc(p, fn) fn(p); for _, c in table.clone(D[p].children) do eachDesc(c, fn) end end
function setParent(self, parent)
	local d = D[self]
	if d.destroyed and parent ~= nil then error(`The Parent property of {d.name} is locked, current parent: NULL, new parent {D[parent].name}`, 3) end
	if parent ~= nil and not D[parent] then error("Parent phải là Instance, nhận " .. typeOf(parent), 3) end
	if d.parent == parent then return end
	local was = d.parent and inGame(d.parent)
	if d.parent then
		local list = D[d.parent].children
		table.remove(list, table.find(list, self))
		local old = d.parent
		d.parent = nil
		fire(D[old].signals.ChildRemoved, nil, self)
	end
	d.parent = parent
	Engine.dirty = true
	local is = false
	if parent then
		table.insert(D[parent].children, self)
		is = inGame(parent)
		fire(D[parent].signals.ChildAdded, nil, self)
	end
	if was ~= is then
		eachDesc(self, function(x)
			local xd = D[x]
			for tag in xd.tags do
				tagged[tag] = tagged[tag] or {}
				if is then tagged[tag][x] = true; if tagSignals[tag] then fire(tagSignals[tag].add, nil, x) end
				else tagged[tag][x] = nil; if tagSignals[tag] then fire(tagSignals[tag].rem, nil, x) end end
			end
		end)
	end
	if d.signals.AncestryChanged then fire(d.signals.AncestryChanged, nil, self, parent) end
	changed(d, "Parent")
end

-- ===== Phương thức chung =====
local I = {}
Methods.Instance = I
function I.IsA(self, c) return isA(D[self].class, c) end
function I.GetChildren(self) return table.clone(D[self].children) end
function I.GetDescendants(self) local out = {}; for _, c in D[self].children do eachDesc(c, function(x) table.insert(out, x) end) end; return out end
function I.FindFirstChild(self, name, rec)
	assert(D[self], "FindFirstChild gọi bằng '.' thay vì ':'?")
	for _, c in D[self].children do if D[c].name == name then return c end end
	if rec then for _, c in D[self].children do local f = I.FindFirstChild(c, name, true); if f then return f end end end
	return nil
end
function I.FindFirstChildOfClass(self, class) for _, c in D[self].children do if D[c].class == class then return c end end; return nil end
function I.FindFirstChildWhichIsA(self, class) for _, c in D[self].children do if isA(D[c].class, class) then return c end end; return nil end
function I.FindFirstAncestorOfClass(self, class) local p = D[self].parent; while p do if D[p].class == class then return p end; p = D[p].parent end; return nil end
function I.FindFirstAncestor(self, name) local p = D[self].parent; while p do if D[p].name == name then return p end; p = D[p].parent end; return nil end
function I.IsDescendantOf(self, other) local p = D[self].parent; while p do if p == other then return true end; p = D[p].parent end; return false end
function I.IsAncestorOf(self, other) return I.IsDescendantOf(other, self) end
function I.WaitForChild(self, name, timeout)
	local start = Engine.now
	while true do
		local c = I.FindFirstChild(self, name)
		if c then return c end
		if timeout and Engine.now - start > timeout then return nil end
		if not timeout and Engine.now - start > 20 then error(`Infinite yield: {full(D[self])}:WaitForChild("{name}")`, 2) end
		task.wait()
	end
end
function I.GetFullName(self) return full(D[self]) end
function I.ClearAllChildren(self) for _, c in table.clone(D[self].children) do I.Destroy(c) end end
function I.Destroy(self)
	local d = D[self]
	if d.destroyed then return end
	if d.name == "SeatWeld" and D[d.props.Part1] then D[d.props.Part1].props.CFrame = Engine.partCF(d.props.Part1) end -- rời ghế: đứng yên tại chỗ
	fire(d.signals.Destroying, nil)
	for _, c in table.clone(d.children) do I.Destroy(c) end
	setParent(self, nil)
	d.destroyed = true
	if d.class:match("Weld") and d.props.Part1 and D[d.props.Part1] then D[d.props.Part1].weld = nil end
	for _, s in d.signals do for _, c in s.conns do c.Connected = false end; s.conns = {} end
end
function I.Clone(self)
	local d = D[self]
	local c = create(d.class, d.name)
	local cd = D[c]
	for k, v in d.props do cd.props[k] = v end
	for k, v in d.attrs do cd.attrs[k] = v end
	for t in d.tags do cd.tags[t] = true end
	for _, ch in d.children do setParent(I.Clone(ch), c) end
	return c
end
function I.GetAttribute(self, k) return D[self].attrs[k] end
function I.GetAttributes(self) return table.clone(D[self].attrs) end
local ATTR = { string = true, number = true, boolean = true, Vector3 = true, Vector2 = true, CFrame = true, Color3 = true, UDim = true, UDim2 = true, BrickColor = true, NumberSequence = true, ColorSequence = true, NumberRange = true, Rect = true, Font = true, EnumItem = true, ["nil"] = true }
function I.SetAttribute(self, k, v)
	assert(ATTR[typeOf(v)], "Attribute không hỗ trợ kiểu " .. typeOf(v))
	assert(type(k) == "string" and k:match("^[%w_%-%./]+$"), "Tên attribute sai: " .. tostring(k))
	local d = D[self]
	if d.attrs[k] == v then return end
	d.attrs[k] = v
	if d.attrSignals and d.attrSignals[k] then fire(d.attrSignals[k], nil) end
	fire(d.signals.AttributeChanged, nil, k)
end
function I.GetAttributeChangedSignal(self, k)
	local d = D[self]
	d.attrSignals = d.attrSignals or {}
	d.attrSignals[k] = d.attrSignals[k] or newSignal("attr:" .. k)
	return d.attrSignals[k]
end
function I.GetPropertyChangedSignal(self, k)
	local d = D[self]
	d.propSignals = d.propSignals or {}
	d.propSignals[k] = d.propSignals[k] or newSignal("prop:" .. k)
	return d.propSignals[k]
end
function I.AddTag(self, tag)
	local d = D[self]
	if d.tags[tag] then return end
	d.tags[tag] = true
	if d.parent and inGame(d.parent) then
		tagged[tag] = tagged[tag] or {}
		tagged[tag][self] = true
		if tagSignals[tag] then fire(tagSignals[tag].add, nil, self) end
	end
end
function I.RemoveTag(self, tag) D[self].tags[tag] = nil; if tagged[tag] then tagged[tag][self] = nil; if tagSignals[tag] then fire(tagSignals[tag].rem, nil, self) end end end
function I.HasTag(self, tag) return D[self].tags[tag] == true end
function I.GetTags(self) local o = {}; for t in D[self].tags do table.insert(o, t) end; return o end

-- PVInstance
local function bounds(self)
	local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
	eachDesc(self, function(x)
		local d = D[x]
		if isA(d.class, "BasePart") then
			local cf, s = partCF(d), (x :: any).Size / 2
			local rx, ux, lx = cf.RightVector, cf.UpVector, cf.LookVector
			local e = V3.new(math.abs(rx.X) * s.X + math.abs(ux.X) * s.Y + math.abs(lx.X) * s.Z, math.abs(rx.Y) * s.X + math.abs(ux.Y) * s.Y + math.abs(lx.Y) * s.Z, math.abs(rx.Z) * s.X + math.abs(ux.Z) * s.Y + math.abs(lx.Z) * s.Z)
			lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
		end
	end)
	return lo, hi
end
Methods.PVInstance = {
	GetPivot = function(self)
		local d = D[self]
		if isA(d.class, "BasePart") then return partCF(d) end
		if d.props.PrimaryPart and D[d.props.PrimaryPart] then return partCF(D[d.props.PrimaryPart]) end
		if d.pivot or d.props.WorldPivot then return d.pivot or d.props.WorldPivot end
		local lo, hi = bounds(self)
		return if lo.X == math.huge then CF.new() else CF.new((lo + hi) / 2)
	end,
	PivotTo = function(self, cf)
		assert(typeOf(cf) == "CFrame", "PivotTo cần CFrame")
		local d = D[self]
		if isA(d.class, "BasePart") then mt.__newindex(self, "CFrame", cf); return end
		local delta = cf * Methods.PVInstance.GetPivot(self):Inverse()
		d.pivot = cf
		eachDesc(self, function(x)
			local xd = D[x]
			if isA(xd.class, "BasePart") and not (xd.weld and D[xd.weld].parent) then xd.props.CFrame = delta * (xd.props.CFrame or CF.new()) end
		end)
	end,
}
Methods.Model = {
	GetBoundingBox = function(self) local lo, hi = bounds(self); return CF.new((lo + hi) / 2), hi - lo end,
	GetExtentsSize = function(self) local lo, hi = bounds(self); return hi - lo end,
	GetScale = function() return 1 end,
	MoveTo = function(self, p) Methods.PVInstance.PivotTo(self, CF.new(p)) end,
}
Engine.bounds = bounds
Methods.Terrain = {
	WriteVoxels = function(self, region, res, mats, occ)
		assert(res == 4)
		local s = region.Size / 4
		local lo = region.CFrame.Position - region.Size / 2
		for _, v in { lo.X, lo.Y, lo.Z } do assert(math.abs(v / 4 - math.round(v / 4)) < 1e-3, "Region chưa căn lưới") end
		assert(math.abs(#mats - s.X) < 1e-3 and math.abs(#mats[1] - s.Y) < 1e-3 and math.abs(#mats[1][1] - s.Z) < 1e-3, `Kích thước voxel sai: {#mats},{#mats[1]},{#mats[1][1]} so với {s}`)
		assert(#occ == #mats and #occ[1] == #mats[1] and #occ[1][1] == #mats[1][1])
		assert(typeof(mats[1][1][1]) == "EnumItem" and type(occ[1][1][1]) == "number")
		local voxels = s.X * s.Y * s.Z
		assert(voxels <= 4194304, "Quá giới hạn voxel một lần ghi")
		Engine.stats.voxels = (Engine.stats.voxels or 0) + voxels
	end,
	FillBlock = function(self, cf, size, mat) table.insert(Engine.fills, { cf, size, mat }) end,
	Clear = function() end, SetMaterialColor = function(self, m, c) Engine.matColors[m.Name] = c end, GetMaterialColor = function() return r.Color3.new() end,
	FillBall = function() end, FillCylinder = function() end,
}
Engine.fills, Engine.matColors = {}, {}

-- Humanoid & Player
Methods.Humanoid = {
	TakeDamage = function(self, n) if n > 0 then mt.__newindex(self, "Health", (self :: any).Health - n) end end,
	MoveTo = function(self, p) assert(typeOf(p) == "Vector3"); D[self].moveTo = p; D[self].moveStart = Engine.now end,
	Move = function(self, dir) D[self].props.MoveDirection = dir end,
	GetState = function(self) return D[self].state or Enum.HumanoidStateType.Running end,
	ChangeState = function(self, s) D[self].state = s end,
	SetStateEnabled = function(self, s, on) D[self].off = D[self].off or {}; D[self].off[tostring(s)] = not on or nil end,
	GetStateEnabled = function(self, s) return not (D[self].off and D[self].off[tostring(s)]) end,
	ApplyDescription = function(self, desc)
		assert(D[desc].class == "HumanoidDescription")
		assert(I.IsDescendantOf(self, Engine.workspace), "Humanoid::ApplyDescription() DataModel was not available")
		local map = { Head = "HeadColor", UpperTorso = "TorsoColor", LowerTorso = "TorsoColor", LeftUpperArm = "LeftArmColor", LeftLowerArm = "LeftArmColor", LeftHand = "LeftArmColor", RightUpperArm = "RightArmColor", RightLowerArm = "RightArmColor", RightHand = "RightArmColor", LeftUpperLeg = "LeftLegColor", LeftLowerLeg = "LeftLegColor", LeftFoot = "LeftLegColor", RightUpperLeg = "RightLegColor", RightLowerLeg = "RightLegColor", RightFoot = "RightLegColor" }
		for part, prop in map do local p = I.FindFirstChild(D[self].parent, part); if p and D[desc].props[prop] then D[p].props.Color = D[desc].props[prop] end end
		for _, x in I.GetChildren(D[self].parent) do if D[x].class == "Accessory" then I.Destroy(x) end end
		task.wait(0.1)
	end,
	GetAppliedDescription = function() return create("HumanoidDescription") end,
	UnequipTools = function() end, EquipTool = function(self, tool) setParent(tool, D[self].parent) end,
}
-- Ghế: Sit gắn SeatWeld, mỗi bước kiểm tra xem người ngồi đã rời ghế chưa
local sitting = {}
Methods.Seat = { Sit = function(self, hum)
	local d = D[self]
	assert(D[hum] and D[hum].class == "Humanoid", "Seat:Sit cần Humanoid")
	if (self :: any).Occupant or D[hum].dead then return end
	local root = I.FindFirstChild(D[hum].parent, "HumanoidRootPart")
	local w = create("Weld", "SeatWeld")
	D[w].props.Part0 = self; D[w].props.Part1 = root; D[w].props.C0 = CF.new(0, d.props.Size.Y / 2 + 2, 0)
	setParent(w, self); D[root].weld = w
	d.props.Occupant = hum; D[hum].props.SeatPart = self; D[hum].props.Sit = true
	table.insert(sitting, { Seat = self, Hum = hum, Weld = w, Root = root })
	changed(d, "Occupant")
end }
local function stepSeats()
	for i = #sitting, 1, -1 do
		local s = sitting[i]
		local w, hum = D[s.Weld], D[s.Hum]
		local up = w.destroyed or hum.destroyed or hum.dead or hum.props.Sit == false or D[s.Seat].destroyed
		if up then
			if not w.destroyed and not D[s.Root].destroyed then
				local at = partCF(D[s.Root]); I.Destroy(s.Weld); if D[s.Root].weld == s.Weld then D[s.Root].weld = nil end; D[s.Root].props.CFrame = at
			end
			table.remove(sitting, i)
			hum.props.SeatPart = "NIL"; hum.props.Sit = false
			if D[s.Seat].props.Occupant == s.Hum then D[s.Seat].props.Occupant = "NIL"; changed(D[s.Seat], "Occupant") end
		end
	end
end
Engine.stepSeats = stepSeats
Methods.BasePart = Methods.BasePart or {}
Methods.BasePart.SetNetworkOwner = function(self, p)
	assert(not D[self].props.Anchored, "Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.")
	assert(p == nil or D[p].class == "Player"); D[self].netOwner = p
end
local animator = { LoadAnimation = function(self, a) assert(D[a].props.AnimationId, "Animation chưa có Id"); local t = create("AnimationTrack"); return t end, GetPlayingAnimationTracks = function() return {} end }
Methods.Animator = animator
SUPER.AnimationTrack = {}
Methods.AnimationTrack = { Play = function() end, Stop = function() end, AdjustSpeed = function() end, AdjustWeight = function() end }
local R15 = { { "HumanoidRootPart", 2, 2, 1, 0, 0 }, { "UpperTorso", 2, 1.6, 1, 0, 0.2 }, { "LowerTorso", 2, 0.4, 1, 0, -0.8 }, { "Head", 1.2, 1.2, 1.2, 0, 1.6 },
	{ "LeftUpperArm", 1, 1.17, 1, -1.5, 0.4 }, { "LeftLowerArm", 1, 1.05, 1, -1.5, -0.3 }, { "LeftHand", 1, 0.3, 1, -1.5, -0.95 }, { "RightUpperArm", 1, 1.17, 1, 1.5, 0.4 }, { "RightLowerArm", 1, 1.05, 1, 1.5, -0.3 }, { "RightHand", 1, 0.3, 1, 1.5, -0.95 },
	{ "LeftUpperLeg", 1, 1.2, 1, -0.5, -1.3 }, { "LeftLowerLeg", 1, 1.2, 1, -0.5, -2.1 }, { "LeftFoot", 1, 0.3, 1, -0.5, -2.85 }, { "RightUpperLeg", 1, 1.2, 1, 0.5, -1.3 }, { "RightLowerLeg", 1, 1.2, 1, 0.5, -2.1 }, { "RightFoot", 1, 0.3, 1, 0.5, -2.85 } }
local R15_JOINTS = {
	Root = { "HumanoidRootPart", "LowerTorso" }, Waist = { "LowerTorso", "UpperTorso" }, Neck = { "UpperTorso", "Head" },
	RightShoulder = { "UpperTorso", "RightUpperArm" }, RightElbow = { "RightUpperArm", "RightLowerArm" }, RightWrist = { "RightLowerArm", "RightHand" },
	LeftShoulder = { "UpperTorso", "LeftUpperArm" }, LeftElbow = { "LeftUpperArm", "LeftLowerArm" }, LeftWrist = { "LeftLowerArm", "LeftHand" },
	RightHip = { "LowerTorso", "RightUpperLeg" }, RightKnee = { "RightUpperLeg", "RightLowerLeg" }, RightAnkle = { "RightLowerLeg", "RightFoot" },
	LeftHip = { "LowerTorso", "LeftUpperLeg" }, LeftKnee = { "LeftUpperLeg", "LeftLowerLeg" }, LeftAnkle = { "LeftLowerLeg", "LeftFoot" },
}
Methods.Player = {
	GetNetworkPing = function(self) return D[self].ping or 0 end,
	LoadCharacterAsync = function(self, desc)
		local d = D[self]
		assert(d.parent, "LoadCharacter khi người chơi đã rời")
		if d.props.Character and D[d.props.Character] then local old = d.props.Character; fire(d.signals.CharacterRemoving, nil, old); I.Destroy(old) end
		local m = create("Model", d.name)
		local root
		for _, def in R15 do
			local p = create("Part", def[1])
			D[p].props.Size = V3.new(def[2], def[3], def[4])
			D[p].props.Color = r.Color3.fromRGB(234, 184, 146)
			D[p].props.CFrame = CF.new(def[5], def[6], 0)
			if root then
				local w = create("Weld", "Motor"); D[w].props.Part0 = root; D[w].props.C0 = CF.new(def[5], def[6], 0); D[w].props.Part1 = p; setParent(w, p); D[p].weld = w
				if def[1] == "RightHand" then local a = create("Attachment", "RightGripAttachment"); D[a].props.CFrame = CF.new(0, -0.15, 0); setParent(a, p) end
			else root = p; D[p].props.Transparency = 1; D[m].props.PrimaryPart = p end
			setParent(p, m)
		end
		local h = create("Humanoid"); setParent(create("Animator"), h); setParent(h, m)
		D[m].props.PrimaryPart = root
		-- khớp Motor6D như R15 thật (chỉ để ghi Transform, không làm dời khối)
		for joint, pair in R15_JOINTS do
			local a, b = I.FindFirstChild(m, pair[1]), I.FindFirstChild(m, pair[2])
			local j = create("Motor6D", joint); D[j].props.Part0 = a; D[j].props.Part1 = b; setParent(j, b)
		end
		do local a = create("Attachment", "RootAttachment"); setParent(a, root) end
		D[root].props.CFrame = CF.new(0, 60, 30)
		task.wait(0.05)
		if not d.parent then return end
		d.props.Character = m
		-- thứ tự như tài liệu Roblox: CharacterAdded chạy TRƯỚC khi avatar của tài khoản được gắn vào và trước khi vào workspace
		d.looks = false
		fire(d.signals.CharacterAdded, nil, m)
		task.wait(Engine.avatar or 0.15)
		if D[m].destroyed or not d.parent then return end
		-- avatar của tài khoản: đầu bị thay bằng khối khác, màu da bị ghi đè, phụ kiện của tài khoản được gắn thêm
		local old = I.FindFirstChild(m, "Head"); local head = create("Part", "Head")
		for _, k in { "Size", "CFrame" } do D[head].props[k] = D[old].props[k] end
		D[head].props.Color = desc and D[desc].props.HeadColor or r.Color3.fromRGB(234, 184, 146)
		do local up = I.FindFirstChild(m, "UpperTorso"); local neck = create("Motor6D", "Neck"); D[neck].props.Part0 = up; D[neck].props.Part1 = head; setParent(neck, head)
			local w = create("Weld", "Motor"); D[w].props.Part0 = root; D[w].props.C0 = CF.new(0, 1.6, 0); D[w].props.Part1 = head; setParent(w, head); D[head].weld = w end
		I.Destroy(old); setParent(head, m)
		if not desc then setParent(create("Accessory", "AccountHat"), m) end
		d.looks = true
		fire(d.signals.CharacterAppearanceLoaded, nil, m)
		setParent(m, Engine.workspace)
		task.wait(0.05)
		if not D[m].destroyed then D[root].props.CFrame = CF.new(0, 60, 30) end
	end,
	LoadCharacterWithHumanoidDescriptionAsync = function(self, desc)
		assert(D[desc].class == "HumanoidDescription"); assert(not Engine.noDesc, "HTTP 500"); Methods.Player.LoadCharacterAsync(self, desc)
	end,
	HasAppearanceLoaded = function(self) return D[self].looks == true end,
	Kick = function(self, msg) table.insert(Engine.log, `KICK {D[self].name}: {msg}`); D[self].kicked = msg; Engine.leave(self) end,
	RequestStreamAroundAsync = function() task.wait(Engine.stream or 0.03) end,
	IsFriendsWithAsync = function(self, id) task.wait(0.1); return (D[self].friends or {})[id] == true end, IsInGroupAsync = function() task.wait(0.1); return true end,
	GetJoinData = function(self) return D[self].joinData or {} end,
	GetMouse = function() return {} end, Move = function() end, IsInGroup = function() return false end, GetRankInGroup = function() return 0 end, GetRankInGroupAsync = function() return 0 end,
}
Methods.Player.LoadCharacter = Methods.Player.LoadCharacterAsync
Methods.Players = {
	GetPlayers = function(self) local out = {}; for _, c in D[self].children do if D[c].class == "Player" then table.insert(out, c) end end; return out end,
	GetPlayerByUserId = function(self, id) for _, c in D[self].children do if D[c].props.UserId == id then return c end end; return nil end,
	GetPlayerFromCharacter = function(self, ch) for _, c in D[self].children do if ch and D[c].props.Character == ch then return c end end; return nil end,
	GetHumanoidDescriptionFromUserId = function() task.wait(0.1); return create("HumanoidDescription") end,
	GetNameFromUserIdAsync = function(self, id) task.wait(0.05); return "User" .. id end,
}

-- Remote
local function copy(v, seen, depth)
	local t = typeOf(v)
	if t == "function" or t == "thread" then return nil end
	if type(v) ~= "table" or getmetatable(v) ~= nil then return v end
	depth = (depth or 0) + 1
	assert(depth < 60, "bảng lồng vòng")
	local n, strings, numbers = #v, 0, 0
	local out = {}
	for k, x in v do
		if type(k) == "number" then numbers += 1 elseif type(k) == "string" then strings += 1 else error("Khoá bảng qua Remote không hợp lệ: " .. typeOf(k)) end
		out[k] = copy(x, seen, depth)
	end
	if strings > 0 and numbers > 0 then error("Bảng trộn khoá số và chuỗi qua Remote") end
	if numbers ~= n then error("Mảng thưa qua Remote") end
	return out
end
Engine.copy = copy
local function copyArgs(...)
	local a = table.pack(...)
	for i = 1, a.n do a[i] = copy(a[i]) end
	Engine.stats.remote += 1
	return a
end
local function deliver(remote, player, args)
	local d = D[remote]
	if not D[player].parent then return end
	local tap = Engine.taps[player]
	if tap then
		local co = coroutine.create(tap); threadCtx[co] = Engine.clientCtx[player]
		resume(co, d.name, table.unpack(args, 1, args.n))
	end
	if Engine.clientCtx[player] and Engine.clientCtx[player].full then
		local s = getEvent(d, "OnClientEvent")
		local any = false
		for _, c in s.conns do if c.Connected and c.ctx.player == player then any = true end end
		if any then fire(s, function(c) return c.ctx.player == player end, table.unpack(args, 1, args.n))
		else
			d.pending = d.pending or {}
			table.insert(d.pending, { player, args })
			s.onConnect = function(c)
				local q = d.pending; d.pending = {}
				for _, e in q do if e[1] == c.ctx.player then task.defer(c.fn, table.unpack(e[2], 1, e[2].n)) else table.insert(d.pending, e) end end
			end
		end
	end
end
Methods.RemoteEvent = {
	FireServer = function(self, ...)
		local ctx = currentCtx(); assert(ctx.player, "FireServer gọi từ server")
		local args = copyArgs(...)
		task.defer(function() if D[ctx.player].parent then fire(getEvent(D[self], "OnServerEvent"), nil, ctx.player, table.unpack(args, 1, args.n)) end end)
	end,
	FireClient = function(self, player, ...) assert(not currentCtx().player, "FireClient gọi từ client"); assert(D[player] and D[player].class == "Player", "FireClient cần Player"); deliver(self, player, copyArgs(...)) end,
	FireAllClients = function(self, ...) assert(not currentCtx().player); local a = copyArgs(...); for _, p in Methods.Players.GetPlayers(Engine.players) do deliver(self, p, copyArgs(table.unpack(a, 1, a.n))) end end,
}
Methods.RemoteFunction = {
	InvokeServer = function(self, ...)
		local ctx = currentCtx(); assert(ctx.player, "InvokeServer gọi từ server")
		local args = copyArgs(...)
		local me, result, waiting = coroutine.running(), nil, false
		local co = coroutine.create(function()
			local res = table.pack(D[self].OnServerInvoke(ctx.player, table.unpack(args, 1, args.n)))
			result = copyArgs(table.unpack(res, 1, res.n))
			if waiting then resume(me) end
		end)
		threadCtx[co] = serverCtx
		resume(co)
		if not result then waiting = true; coroutine.yield() end
		return table.unpack(result, 1, result.n)
	end,
}
Methods.BindableEvent = { Fire = function(self, ...) fire(getEvent(D[self], "Event"), nil, ...) end }

-- GUI
Methods.TextBox = { CaptureFocus = function() end, ReleaseFocus = function() end, IsFocused = function(self) return D[self].focused == true end }
Methods.Sound = { Play = function(self) assert(D[self].props.SoundId); Engine.sounds[D[self].name] = (Engine.sounds[D[self].name] or 0) + 1 end, Stop = function() end, Pause = function() end, Resume = function() end }
Engine.sounds = {}
Methods.ParticleEmitter = { Emit = function() end, Clear = function() end }
Methods.Trail = { Clear = function() end }

-- Dịch vụ
Methods.DataModel = {
	GetService = function(self, name)
		for _, c in D[self].children do if D[c].class == name then return c end end
		local known = { TweenService = 1, UserInputService = 1, ContextActionService = 1, DataStoreService = 1, HttpService = 1, TeleportService = 1, MessagingService = 1, MarketplaceService = 1, RunService = 1, CollectionService = 1, GuiService = 1, ReplicatedFirst = 1, StarterGui = 1, SoundService = 1, Debris = 1, TextService = 1, Lighting = 1, Players = 1, ServerStorage = 1, ReplicatedStorage = 1, ServerScriptService = 1, StarterPlayer = 1, Workspace = 1, StarterPack = 1, Chat = 1, TextChatService = 1, PathfindingService = 1, PhysicsService = 1, MemoryStoreService = 1, ContentProvider = 1, BadgeService = 1, AnalyticsService = 1, SocialService = 1, PolicyService = 1, ProximityPromptService = 1 }
		if not known[name] then error("Không có service " .. name) end
		SUPER[name] = SUPER[name] or {}
		local s = create(name); setParent(s, self); return s
	end,
	BindToClose = function(self, fn) table.insert(Engine.closers, fn) end,
	IsLoaded = function() return true end,
}
Engine.closers = {}
local HAS_CTX = function() return currentCtx() end
Methods.RunService = {
	IsServer = function() return HAS_CTX().player == nil end, IsClient = function() return HAS_CTX().player ~= nil end, IsStudio = function() return Engine.studio == true end, IsRunning = function() return true end,
	BindToRenderStep = function(self, name, prio, fn) table.insert(Engine.binds, { name = name, prio = prio, fn = fn, ctx = currentCtx() }) end,
	UnbindFromRenderStep = function(self, name) for i = #Engine.binds, 1, -1 do if Engine.binds[i].name == name and Engine.binds[i].ctx == currentCtx() then table.remove(Engine.binds, i) end end end,
}
Engine.binds = {}
Methods.CollectionService = {
	GetTagged = function(self, tag) local o = {}; for p in tagged[tag] or {} do table.insert(o, p) end; return o end,
	GetInstanceAddedSignal = function(self, tag) tagSignals[tag] = tagSignals[tag] or { add = newSignal(), rem = newSignal() }; return tagSignals[tag].add end,
	GetInstanceRemovedSignal = function(self, tag) tagSignals[tag] = tagSignals[tag] or { add = newSignal(), rem = newSignal() }; return tagSignals[tag].rem end,
	AddTag = function(self, p, t) I.AddTag(p, t) end, HasTag = function(self, p, t) return I.HasTag(p, t) end, RemoveTag = function(self, p, t) I.RemoveTag(p, t) end,
}
local guid = 0
Methods.HttpService = {
	JSONEncode = function(self, v) return serde.encode("json", copy(v)) end, JSONDecode = function(self, s) return serde.decode("json", s) end,
	GenerateGUID = function(self, braces) guid += 1; local h = string.format("%08X-%04X-4%03X-8%03X-%012X", math.random(0, 2 ^ 30), math.random(0, 65535), math.random(0, 4095), math.random(0, 4095), guid); return if braces == false then h else "{" .. h .. "}" end,
	UrlEncode = function(self, s) return s end,
}
Methods.UserInputService = { GetMouseLocation = function() return Engine.mouse or r.Vector2.new(640, 360) end, IsKeyDown = function() return false end, GetLastInputType = function() return Enum.UserInputType.Keyboard end, IsMouseButtonPressed = function() return false end }
Methods.ContextActionService = { BindAction = function() end, UnbindAction = function() end, BindActionAtPriority = function() end }
Methods.GuiService = { GetGuiInset = function() return r.Vector2.new(0, 58), r.Vector2.zero end }
Methods.StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end, GetCore = function() end }
Methods.ReplicatedFirst = { RemoveDefaultLoadingScreen = function() end }
Methods.TeleportService = { TeleportAsync = function(self, place, players, opts) table.insert(Engine.log, "TELEPORT " .. #players); return {} end, GetLocalPlayerTeleportData = function() return nil end }
Methods.TeleportOptions = { SetTeleportData = function(self, v) D[self].data = v end, GetTeleportData = function(self) return D[self].data end }
-- tìm đường giả: đi thẳng, hoặc theo Engine.route(từ, tới) nếu bài test đặt
Methods.PathfindingService = { CreatePath = function() local path = { Status = Enum.PathStatus.NoPath, points = {} }
	function path.ComputeAsync(self, from, goal) Engine.paths = (Engine.paths or 0) + 1; task.wait(0.05); local list = if Engine.route then Engine.route(from, goal) else { from, goal }; self.Status = if list then Enum.PathStatus.Success else Enum.PathStatus.NoPath; self.points = list or {} end
	function path.GetWaypoints(self) local out = {}; for i, p in self.points do out[i] = { Position = p, Action = Enum.PathWaypointAction.Walk } end; return out end
	return path end }
Methods.Workspace = { BulkMoveTo = function(self, parts, frames, mode)
	assert(#parts == #frames, "BulkMoveTo: số khối và số CFrame khác nhau"); assert(mode == nil or typeOf(mode) == "EnumItem", "BulkMoveTo: sai mode")
	for i, p in parts do
		local d, f = D[p], frames[i]
		if d.destroyed then error("BulkMoveTo: khối đã huỷ", 2) end
		if f.X ~= f.X or f.Y ~= f.Y or f.Z ~= f.Z then error("BulkMoveTo: CFrame NaN", 2) end
		d.props.CFrame = f
	end
end, GetServerTimeNow = function() return Engine.epoch + Engine.now end, Raycast = function() return nil end, Spherecast = function(_, o, r, d) return if Engine.cast then Engine.cast(o, r, d) else nil end, GetPartBoundsInRadius = function() return {} end, GetPartBoundsInBox = function() return {} end }
Methods.Debris = { AddItem = function(self, x, t) task.delay(t or 10, function() I.Destroy(x) end) end }
Engine.funnel = {}
Methods.AnalyticsService = { LogOnboardingFunnelStepEvent = function(self, p, step, name) assert(D[p].class == 'Player' and type(step) == 'number'); table.insert(Engine.funnel, D[p].name .. ':' .. step) end }
Methods.SocialService = { CanSendGameInviteAsync = function() task.wait(0.05); return true end, PromptGameInvite = function() Engine.invited = true end }
Methods.MessagingService = { SubscribeAsync = function() return newSignal():Connect(function() end) end, PublishAsync = function() end }
-- tia qua điểm màn hình, tính theo CFrame, góc nhìn và cỡ màn hình của camera giả
Methods.Camera = { ViewportPointToRay = function(self, x, y)
	local size, cf = self.ViewportSize, self.CFrame
	local k = math.tan(math.rad((self.FieldOfView or 70) / 2))
	local dir = cf:VectorToWorldSpace(V3.new((x / size.X * 2 - 1) * k * size.X / size.Y, (1 - y / size.Y * 2) * k, -1)).Unit
	return { Origin = cf.Position, Direction = dir }
end }
-- điểm thế giới ra điểm ảnh; Z = khoảng cách tới camera, âm là ở sau lưng
Methods.Camera.WorldToViewportPoint = function(self, p)
	local size, at = self.ViewportSize, self.CFrame:PointToObjectSpace(p)
	local k = size.Y / 2 / math.tan(math.rad((self.FieldOfView or 70) / 2)) / math.max(1e-3, math.abs(at.Z)) * (if at.Z < 0 then 1 else -1)
	local x, y = size.X / 2 + at.X * k, size.Y / 2 - at.Y * k
	return V3.new(x, y, -at.Z), at.Z < 0 and x >= 0 and x <= size.X and y >= 0 and y <= size.Y
end
Methods.Camera.WorldToScreenPoint = function(self, p) local v, on = Methods.Camera.WorldToViewportPoint(self, p); return V3.new(v.X, v.Y - (Engine.inset or 0), v.Z), on end

-- DataStore trong bộ nhớ (qua JSON để bắt dữ liệu không lưu được)
Engine.stores = {}
local function keyInfo(e) return { Version = tostring(e.version), CreatedTime = e.created, UpdatedTime = e.updated, GetUserIds = function() return e.users or {} end, GetMetadata = function() return e.meta or {} end } end
SUPER.DataStore, SUPER.OrderedDataStore, SUPER.DataStorePages = {}, {}, {}
Methods.DataStoreService = {
	GetDataStore = function(self, name) local k = "ds:" .. name; if not Engine.stores[k] then Engine.stores[k] = create("DataStore", name); D[Engine.stores[k]].data = {} end; return Engine.stores[k] end,
	GetOrderedDataStore = function(self, name) local k = "ods:" .. name; if not Engine.stores[k] then Engine.stores[k] = create("OrderedDataStore", name); D[Engine.stores[k]].data = {} end; return Engine.stores[k] end,
}
local function enc(v) return serde.encode("json", copy(v)) end
local storeMethods = {
	GetAsync = function(self, key) task.wait(0.1); local e = D[self].data[key]; if not e then return nil end; return serde.decode("json", e.json), keyInfo(e) end,
	SetAsync = function(self, key, v) task.wait(0.1); local e = D[self].data[key] or { version = 0, created = Engine.epoch }; e.json = enc(v); e.version += 1; e.updated = Engine.now; D[self].data[key] = e; return tostring(e.version) end,
	UpdateAsync = function(self, key, fn)
		task.wait(0.1)
		local e = D[self].data[key]
		local v, users, meta = fn(if e then serde.decode("json", e.json) else nil, if e then keyInfo(e) else nil)
		if v == nil then return nil end
		e = e or { version = 0, created = Engine.epoch }
		e.json = enc(v); e.version += 1; e.users = users; e.meta = meta; e.updated = Engine.now
		D[self].data[key] = e
		Engine.stats.maxSave = math.max(Engine.stats.maxSave or 0, #e.json)
		return serde.decode("json", e.json), keyInfo(e)
	end,
	RemoveAsync = function(self, key) D[self].data[key] = nil end,
}
Methods.DataStore = storeMethods
Methods.OrderedDataStore = {
	SetAsync = function(self, key, v) assert(type(v) == "number" and v % 1 == 0, "OrderedDataStore cần số nguyên: " .. tostring(v)); D[self].data[key] = v end,
	GetSortedAsync = function(self, asc, size)
		local list = {}
		for k, v in D[self].data do table.insert(list, { key = k, value = v }) end
		table.sort(list, function(a, b) return if asc then a.value < b.value else a.value > b.value end)
		local page = create("DataStorePages"); D[page].list = { table.unpack(list, 1, math.min(size, #list)) }
		return page
	end,
}
Methods.DataStorePages = { GetCurrentPage = function(self) return D[self].list end, AdvanceToNextPageAsync = function() end }
SUPER.DataStoreOptions = {}
Methods.DataStoreOptions = { SetExperimentalFeatures = function() end }

-- Tween
local tweens = {}
Methods.TweenService = {
	Create = function(self, object, info, goals)
		assert(D[object], "Tween cần Instance"); assert(getmetatable(info) and getmetatable(info).__rbx == "TweenInfo", "Tween cần TweenInfo")
		local t = create("Tween")
		D[t].object, D[t].info, D[t].goals = object, info, goals
		local v = classOf(D[object].class)
		for k, g in goals do
			local cur = mt.__index(object, k)
			assert(cur == nil or typeOf(cur) == typeOf(g), `Tween {D[object].class}.{k}: {typeOf(cur)} -> {typeOf(g)}`)
			if v and not (FALLBACK[D[object].class] and FALLBACK[D[object].class][k] ~= nil) then local ok, err = pcall(function() v[k] = g end); if not ok and not tostring(err):find("malformed") then error("Tween: " .. tostring(err)) end end
		end
		return t
	end,
	GetValue = function(self, a) return a end,
}
Methods.Tween = {
	Play = function(self)
		local d = D[self]
		d.playing = true
		for k in d.goals do
			local key = d.object
			tweens[key] = tweens[key] or {}
			tweens[key][k] = self -- tween mới ghi đè tween cũ trên cùng thuộc tính
		end
		if Engine.tweening then d.t0, d.from = Engine.now + d.info.DelayTime, nil end
		if d.info.RepeatCount < 0 then return end
		task.delay(d.info.Time * (1 + d.info.RepeatCount) + d.info.DelayTime, function()
			if not d.playing then return end
			d.playing = false
			if not D[d.object].destroyed then
				for k, g in d.goals do if tweens[d.object] and tweens[d.object][k] == self then if not d.info.Reverses then (d.object :: any)[k] = g end; tweens[d.object][k] = nil end end
			end
			fire(d.signals.Completed, nil, Enum.PlaybackState.Completed)
		end)
	end,
	Cancel = function(self) D[self].playing = false end, Pause = function(self) D[self].playing = false end,
}
tweens = setmetatable(tweens, { __mode = "k" })

-- Bình thường tween nhảy thẳng tới đích khi hết giờ. Engine.tweening = true: chạy dần từng khung hình, để chụp hình giữa chừng.
local function between(a, b, k)
	local t = typeOf(a)
	if t == "number" then return a + (b - a) * k end
	if t == "UDim2" then return Engine.base.UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * k, a.X.Offset + (b.X.Offset - a.X.Offset) * k // 1, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * k, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * k // 1) end
	if t == "Color3" or t == "Vector3" or t == "Vector2" or t == "CFrame" then return a:Lerp(b, k) end
	return if k >= 1 then b else a
end
local function stepTweens()
	for object, list in tweens do
		if D[object] and not D[object].destroyed then
			for key, tween in list do
				local d = D[tween]
				if d.t0 and d.playing and Engine.now >= d.t0 then
					d.from = d.from or {}
					if d.from[key] == nil then d.from[key] = object[key] end
					local k = (Engine.now - d.t0) / math.max(1e-3, d.info.Time)
					if d.info.RepeatCount < 0 then k = if d.info.Reverses then 1 - math.abs(k % 2 - 1) else k % 1 else k = math.min(1, k) end
					local style, q = d.info.EasingStyle.Name, 1 - k
					k = if style == "Linear" or style == "Sine" then k elseif style == "Quart" then 1 - q ^ 4 elseif style == "Back" then 1 - 2.7 * q ^ 3 + 1.7 * q ^ 2 else 1 - q * q
					object[key] = between(d.from[key], d.goals[key], k)
				end
			end
		end
	end
end

-- ===== Môi trường toàn cục =====
local Random = { new = function(seed)
	local s = (seed or 1) % 2 ^ 31
	local function nxt() if not seed then return math.random() end; s = (s * 1103515245 + 12345) % 2147483648; return (s // 65536 % 32768 + (function() s = (s * 1103515245 + 12345) % 2147483648; return s // 65536 % 32768 end)() / 32768) / 32768 end
	local self = setmetatable({}, { __rbx = "Random" })
	for _ = 1, 3 do nxt() end
	return setmetatable({
		NextNumber = function(_, a, b) if a then assert(b, "NextNumber cần 0 hoặc 2 tham số"); return a + nxt() * (b - a) end; return nxt() end,
		NextInteger = function(_, a, b) assert(a % 1 == 0 and b % 1 == 0, `NextInteger cần số nguyên {a},{b}`); assert(a <= b, `NextInteger khoảng rỗng {a},{b}`); return math.min(b, a + math.floor(nxt() * (b - a + 1))) end,
		NextUnitVector = function() local a, z = nxt() * math.pi * 2, nxt() * 2 - 1; local q = math.sqrt(1 - z * z); return V3.new(math.cos(a) * q, z, math.sin(a) * q) end,
		Shuffle = function(_, t) for i = #t, 2, -1 do local j = 1 + math.floor(nxt() * i); t[i], t[j] = t[j], t[i] end end, Clone = function() return self end,
	}, { __rbx = "Random" })
end }
local TI = { __rbx = "TweenInfo" }
local TweenInfo = { new = function(t, style, dir, rep, rev, delay) return setmetatable({ Time = t or 1, EasingStyle = style or Enum.EasingStyle.Quad, EasingDirection = dir or Enum.EasingDirection.Out, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0 }, TI) end }
local CSmt, NSmt, CKmt, NKmt = { __rbx = "ColorSequence" }, { __rbx = "NumberSequence" }, { __rbx = "ColorSequenceKeypoint" }, { __rbx = "NumberSequenceKeypoint" }
local function CK(t, c) assert(typeOf(c) == "Color3"); return setmetatable({ Time = t, Value = c }, CKmt) end
local function NK(t, n, e) assert(type(n) == "number"); return setmetatable({ Time = t, Value = n, Envelope = e or 0 }, NKmt) end
local function sequence(meta, K, name) return { new = function(a, b)
	if typeOf(a) == "table" then
		assert(#a >= 2 and a[1].Time == 0 and a[#a].Time == 1, name .. " phải bắt đầu 0 và kết thúc 1")
		for i = 2, #a do assert(a[i].Time >= a[i - 1].Time, name .. " không tăng dần") end
		return setmetatable({ Keypoints = a }, meta)
	end
	return setmetatable({ Keypoints = { K(0, a), K(1, if b == nil then a else b) } }, meta)
end } end

local base = {}
for _, k in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Font", "BrickColor", "Rect", "Region3", "Ray", "NumberRange", "PhysicalProperties", "Vector3int16", "Vector2int16", "Axes", "Faces" } do base[k] = r[k] end
for _, k in { "assert", "error", "getmetatable", "setmetatable", "ipairs", "pairs", "next", "pcall", "xpcall", "rawequal", "rawget", "rawset", "rawlen", "select", "tonumber", "tostring", "type", "unpack", "_VERSION", "math", "string", "table", "coroutine", "bit32", "utf8", "buffer", "vector", "newproxy" } do base[k] = (getfenv and getfenv()[k]) end
base.assert, base.error, base.getmetatable, base.setmetatable, base.ipairs, base.pairs, base.next, base.pcall, base.xpcall = assert, error, getmetatable, setmetatable, ipairs, pairs, next, pcall, xpcall
base.rawequal, base.rawget, base.rawset, base.rawlen, base.select, base.tonumber, base.tostring, base.type = rawequal, rawget, rawset, rawlen, select, tonumber, tostring, type
base.math, base.string, base.table, base.bit32, base.utf8, base.buffer, base.vector, base.newproxy, base.unpack = math, string, table, bit32, utf8, buffer, vector, newproxy, table.unpack
base.coroutine = setmetatable({ create = function(f) local co = coroutine.create(f); threadCtx[co] = currentCtx(); return co end, wrap = function(f) local co = coroutine.create(f); threadCtx[co] = currentCtx(); return function(...) local x = table.pack(coroutine.resume(co, ...)); if not x[1] then error(x[2], 2) end; return table.unpack(x, 2, x.n) end end }, { __index = coroutine })
base.CFrame = CF
base.typeof, base.Enum, base.task, base.Random, base.TweenInfo = typeOf, Enum, task, Random, TweenInfo
base.ColorSequence, base.NumberSequence = sequence(CSmt, CK, "ColorSequence"), sequence(NSmt, NK, "NumberSequence")
base.ColorSequenceKeypoint, base.NumberSequenceKeypoint = { new = CK }, { new = NK }
base.os = { clock = function() return Engine.now end, time = function(t) return if t then os.time(t) else math.floor(Engine.epoch + Engine.now) end, date = function(f, t) return os.date(f, t or math.floor(Engine.epoch + Engine.now)) end }
base.time = function() return Engine.now end
base.tick = function() return Engine.epoch + Engine.now end
base.debug = { traceback = debug.traceback, info = debug.info, profilebegin = function() end, profileend = function() end, setmemorycategory = function() end }
base.print = function(...) local t = table.pack(...); for i = 1, t.n do t[i] = tostring(t[i]) end; table.insert(Engine.log, table.concat(t, " ")); if not Engine.quiet then print("[game]", ...) end end
base.warn = function(...) local t = table.pack(...); for i = 1, t.n do t[i] = tostring(t[i]) end; local s = table.concat(t, " "); table.insert(Engine.warns, s); if #Engine.warns <= 40 then print("?? WARN " .. s) end end
base.OverlapParams, base.RaycastParams = { new = function() return {} end }, { new = function() return {} end }
base._G, base.shared = {}, {}
base.Instance = { new = function(class, parent)
	local v = classOf(class)
	if not v and class ~= "Player" then error("Unable to create an Instance of type " .. class) end
	local p = create(class)
	if parent then setParent(p, parent) end
	return p
end }
Engine.base = base

-- ===== Nạp place =====
function Engine.load(path)
	local place = r.deserializePlace(fs.readFile(path))
	local game = create("DataModel", "Game")
	local function conv(real, parent)
		local class = real.ClassName
		pcall(function() SUPER[class] = SUPER[class] or {} end)
		local p = create(class, real.Name)
		if class == "ModuleScript" or class == "Script" or class == "LocalScript" then D[p].source = real.Source end
		if class == "Workspace" then Engine.workspace = p end
		if class == "Lighting" then for _, k in { "ClockTime", "Ambient", "OutdoorAmbient", "Brightness" } do local ok, v = pcall(function() return real[k] end); if ok then D[p].props[k] = v end end end
		setParent(p, parent)
		for _, c in real:GetChildren() do conv(c, p) end
	end
	for _, c in place:GetChildren() do conv(c, game) end
	Engine.game = game
	base.game = game
	base.workspace = Engine.workspace
	if not I.FindFirstChild(Engine.workspace, "Terrain") then setParent(create("Terrain"), Engine.workspace) end
	local cam = create("Camera"); setParent(cam, Engine.workspace); D[Engine.workspace].props.CurrentCamera = cam
	D[cam].props.CFrame = CF.new(0, 60, 60)
	Engine.players = Methods.DataModel.GetService(game, "Players")
	serverCtx = { name = "server", modules = {} }
	Engine.serverCtx = serverCtx
	Engine.clientCtx = {}
	return game
end
local bytecode = {}
local function run(ctx, script)
	local d = D[script]
	local name = full(d):gsub("^Game%.", "")
	bytecode[script] = bytecode[script] or luau.compile(d.source, { optimizationLevel = 1, debugLevel = 1 })
	local env = setmetatable({ script = script, require = function(m)
		assert(D[m], "require cần ModuleScript, nhận " .. tostring(m))
		local c = ctx.modules[m]
		if c then
			if c.loading then error(`Vòng lặp require: {full(D[m])} (từ {name})`, 2) end
			return c.value
		end
		assert(D[m].class == "ModuleScript", full(D[m]) .. " không phải ModuleScript")
		c = { loading = true }
		ctx.modules[m] = c
		local results = table.pack(run(ctx, m))
		assert(results.n == 1 and results[1] ~= nil, full(D[m]) .. " phải trả về đúng 1 giá trị")
		c.value, c.loading = results[1], false
		return c.value
	end }, { __index = function(_, k) local v = base[k]; if v == nil then error("Biến toàn cục không tồn tại: " .. tostring(k), 2) end; return v end })
	return luau.load(bytecode[script], { debugName = name, environment = env, injectGlobals = false, codegenEnabled = true })()
end
function Engine.runScript(ctx, script)
	local co = coroutine.create(function() run(ctx, script) end)
	threadCtx[co] = ctx
	resume(co)
end
function Engine.require(ctx, script)
	local value
	local co = coroutine.create(function() local c = ctx.modules[script]; if c then value = c.value else local v = run(ctx, script); ctx.modules[script] = { value = v }; value = v end end)
	threadCtx[co] = ctx
	local ok, err = coroutine.resume(co)
	if not ok then error(err .. debug.traceback(co)) end
	return value
end
function Engine.find(path) local p = Engine.game; for part in path:gmatch("[^%.]+") do p = assert(I.FindFirstChild(p, part), "không thấy " .. part) end; return p end

-- ===== Người chơi =====
local nextId = 1000
function Engine.join(name, opts)
	opts = opts or {}
	nextId += 1
	local p = create("Player", name)
	local d = D[p]
	d.props.UserId, d.props.DisplayName = opts.id or nextId, name
	d.joinData = opts.joinData
	d.friends = opts.friends
	setParent(create("PlayerGui"), p); setParent(create("PlayerScripts"), p); setParent(create("Backpack"), p)
	Engine.clientCtx[p] = { name = "client:" .. name, player = p, modules = {}, full = opts.full }
	if opts.tap then Engine.taps[p] = opts.tap end
	setParent(p, Engine.players)
	fire(getEvent(D[Engine.players], "PlayerAdded"), nil, p)
	return p
end
SUPER.PlayerGui, SUPER.PlayerScripts, SUPER.Backpack, SUPER.Tween = { BasePlayerGui = true }, {}, {}, { TweenBase = true }
function Engine.leave(p)
	local d = D[p]
	if d.leaving then return end
	d.leaving = true
	fire(getEvent(D[Engine.players], "PlayerRemoving"), nil, p)
	if d.props.Character and D[d.props.Character] then fire(d.signals.CharacterRemoving, nil, d.props.Character); I.Destroy(d.props.Character) end
	setParent(p, nil)
	Engine.taps[p] = nil
end
function Engine.asClient(p, fn, ...)
	local co = coroutine.create(fn); threadCtx[co] = Engine.clientCtx[p]; resume(co, ...); return co
end
function Engine.asServer(fn, ...) local co = coroutine.create(fn); threadCtx[co] = serverCtx; resume(co, ...); return co end

-- ===== Vòng lặp =====
local function stepHumanoids(dt)
	Engine.stepSeats()
	for _, p in Methods.Players.GetPlayers(Engine.players) do
		local ch = D[p].props.Character
		local h = ch and D[ch] and I.FindFirstChildOfClass(ch, "Humanoid")
		local root = ch and D[ch] and I.FindFirstChild(ch, "HumanoidRootPart")
		local push = root and I.FindFirstChildOfClass(root, "LinearVelocity")
		if push and D[push].props.PlaneVelocity then
			-- LinearVelocity kiểu Plane: dời ngang theo vận tốc, bám mặt đất
			local v, pos = D[push].props.PlaneVelocity, partCF(D[root]).Position
			local x, z = pos.X + v.X * dt, pos.Z + v.Y * dt
			local g = Engine.ground and Engine.ground(x, z)
			D[root].props.CFrame = CF.new(x, if g and math.abs(g + 3 - pos.Y) < 12 then g + 3 else pos.Y, z) * partCF(D[root]).Rotation
		end
		if h and root and D[h].moveTo and not D[h].dead then
			local pos, goal = partCF(D[root]).Position, D[h].moveTo
			local flat = V3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
			local speed = (D[h].props.WalkSpeed or 16) * dt
			if flat.Magnitude <= math.max(1, speed) or Engine.now - D[h].moveStart > 8 then
				local reached = flat.Magnitude <= math.max(1, speed)
				D[h].moveTo = nil; D[h].props.MoveDirection = V3.zero
				fire(D[h].signals.MoveToFinished, nil, reached)
			else
				local np = pos + flat.Unit * speed
				local y = pos.Y
				if Engine.ground then local g = Engine.ground(np.X, np.Z); if g and math.abs(g + 3 - y) < 80 then y = g + 3 end end
				D[h].props.MoveDirection = flat.Unit
				D[root].props.CFrame = CF.lookAt(V3.new(np.X, y, np.Z), V3.new(np.X, y, np.Z) + flat.Unit)
			end
		end
	end
end
function Engine.step(dt)
	dt = dt or Engine.dt
	Engine.now += dt
	local RS = D[Methods.DataModel.GetService(Engine.game, "RunService")]
	if #Engine.binds > 0 then
		local list = table.clone(Engine.binds)
		table.sort(list, function(a, b) return a.prio < b.prio end)
		for _, b in list do local co = coroutine.create(b.fn); threadCtx[co] = b.ctx; resume(co, dt) end
	end
	if Engine.follow then
		local ch = Engine.follow.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local cam = Engine.workspace.CurrentCamera
		if r and cam and D[cam].props.CameraType ~= Engine.Enum.CameraType.Scriptable then
			local rp = r.Position
			cam.CFrame = CF.lookAt(rp + V3.new(0, 9, 16), rp + V3.new(0, 2, 0))
		end
	end
	if Engine.tweening then stepTweens() end
	fire(RS.signals.RenderStepped, nil, dt); fire(RS.signals.PreRender, nil, dt)
	fire(RS.signals.Stepped, nil, Engine.now, dt)
	stepHumanoids(dt)
	while tcount > 0 and timers[1][1] <= Engine.now do
		local item = pop()
		if item[4] == "wait" then resume(item[3], Engine.now - item[5]) else resume(item[3], table.unpack(item[4], 1, item[4].n)) end
	end
	flushDeferred()
	fire(RS.signals.Heartbeat, nil, dt)
	flushDeferred()
	if Engine.layout and Engine.dirty and Engine.autoLayout then Engine.layout() end
end
function Engine.run(seconds, dt, untilFn)
	local stop = Engine.now + seconds
	while Engine.now < stop do
		Engine.step(dt)
		if untilFn and untilFn() then return true end
	end
	return false
end
Engine.Methods, Engine.isInGame = Methods, inGame
return Engine

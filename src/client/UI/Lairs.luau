--[[
	Giao diện của trùm và thời tiết ngoài thế giới:
	- Tiêu đề khu trùm trong làn thông báo khi bước vào sân, và khi trùm trồi lên lúc đang đứng trong sân.
	- Bảng giờ treo giữa sân trống: tên trùm, "Returns in 2:31" hoặc "Waiting for a Sandstorm".
	- Thẻ báo mọi người khi một đảo nổi bão (nút GO theo dấu trùm), báo trước một phút cho người đang ở đảo đó, và câu báo khi bão tan.
	- Dòng thời tiết ba đảo trong bảng Events.
	Cảnh trùm ra mắt nằm ở Controllers/BossScene, hình bão ở Controllers/Storms.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BossSkills = require(Shared.Config.BossSkills)
local Format = require(Shared.Format)
local Weather = require(Shared.Config.Weather)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Controllers = script.Parent.Parent.Controllers
local Ambience = require(Controllers.Ambience)
local BossFx = require(Controllers.BossFx)
local BossScene = require(Controllers.BossScene)
local Rooms = require(Controllers.Rooms)
local Sound = require(Controllers.Sound)
local Afk = require(script.Parent.Afk)
local Alerts = require(script.Parent.Alerts)
local Bosses = require(script.Parent.Bosses)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left = Enum.TextXAlignment.Left
local Lairs = {}
local TITLE_GAP = 30 -- giây, không lặp lại tiêu đề của cùng một sân sớm hơn
local QUIET = 15 -- bão vừa bắt đầu chừng này giây thì thẻ bão đã nói về trùm, không báo thêm
local EMPTY = 2.5 -- sân trống được chừng này giây thì treo bảng giờ (chờ cảnh hạ gục, rút lui xong)

-- Đang AFK hoặc trong phòng chế độ: không báo gì
local function busy(): boolean
	return Afk.Active or Rooms.Inside or BossScene.absent()
end

local function onIsland(zoneId: string): boolean
	return not busy() and Ambience.Zone ~= nil and Ambience.Zone.Id == zoneId
end

-- ===== Tiêu đề khu trùm =====
local titled: { [string]: number } = {}
local function title(entry)
	local id, now = entry.Def.Id, os.clock()
	if now - (titled[id] or -TITLE_GAP) < TITLE_GAP then
		return
	end
	titled[id] = now
	task.wait(0.4)
	if BossScene.Playing then
		return -- màn ra mắt đã ghi tên trùm
	end
	local boss, storm = entry.Def.Name, Bosses.waiting(entry)
	local line
	if Bosses.alive(entry) then
		line = `👑 {boss}  Lv.{entry.Def.Level}`
	elseif storm then
		line = `{boss} appears in the {storm.Name}, in {Format.time(Bosses.left(entry))}`
	else
		line = `{boss} returns in {Format.time(Bosses.left(entry))}`
	end
	Toast.banner(entry.Zone.Lair.Name, line, entry.Zone.Color, 3)
end

-- ===== Bảng giờ giữa sân =====
local function board()
	local anchor = Instance.new("Part")
	anchor.Name = "BossSign"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(26, 8)
	gui.MaxDistance = 240
	gui.LightInfluence = 0
	gui.Parent = anchor
	local plate = new("Frame", { Name = "Plate", Size = UDim2.fromScale(1, 1), Color = C.Ink, Alpha = 0.28, Corner = 14, Parent = gui })
	local edge = new("UIStroke", { Thickness = 3, Color = WHITE, Parent = plate })
	new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), Color = WHITE, Corner = 14, Grad = { WHITE, WHITE, 0, Alpha = { 0.6, 1 } }, Parent = plate })
	local icon = Kit.icon({ Id = "demon", Position = UDim2.fromScale(0.025, 0.12), Size = UDim2.fromScale(0.234, 0.76), ZIndex = 2, Parent = plate })
	local function line(y: number, h: number, color: Color3)
		return Kit.text({ Position = UDim2.fromScale(0.285, y), Size = UDim2.fromScale(0.69, h), TextScaled = true, TextSize = 30, TextColor3 = color, TextXAlignment = Left, ZIndex = 2, Parent = plate })
	end
	local name, label, timer = line(0.07, 0.3, WHITE), line(0.37, 0.19, WHITE), line(0.55, 0.4, C.Gold)
	name.Name, label.Name, timer.Name = "Boss", "Label", "Timer"
	return { Part = anchor, Edge = edge, Wash = plate:FindFirstChild("Wash"), Icon = icon, Name = name, Label = label, Timer = timer }
end

local function boards()
	local sign = board()
	local current: any = nil
	local seen: { [string]: number } = {} -- lần cuối thấy trùm còn trong sân
	for _, entry in Bosses.List do
		seen[entry.Def.Id] = -EMPTY
	end
	while true do
		local now = os.clock()
		for _, entry in Bosses.List do
			if Bosses.alive(entry) then
				seen[entry.Def.Id] = now
			end
		end
		local entry = if Ambience.Zone and not busy() then Bosses.ByZone[Ambience.Zone.Id] else nil
		if entry and (Bosses.alive(entry) or now - seen[entry.Def.Id] < EMPTY) then
			entry = nil
		end
		if entry ~= current then
			current = entry
			sign.Part.Parent = nil
			if entry then
				local zone, tint = entry.Zone, entry.Zone.Color
				sign.Part.CFrame = CFrame.new(WorldMap.ground(zone.Arena.X, zone.Arena.Y, 13))
				sign.Edge.Color, (sign.Wash :: Frame).BackgroundColor3 = tint, tint
				sign.Name.Text = entry.Def.Name
				sign.Name.TextColor3 = tint:Lerp(WHITE, 0.55)
				sign.Icon.set(if entry.Weather then entry.Weather.Icon else "demon")
				sign.Part.Parent = Workspace
			end
		end
		if entry then
			local storm, left = Bosses.waiting(entry), Bosses.left(entry)
			sign.Label.Text = if storm then `Waiting for a {storm.Name}` elseif left > 0 then "Returns in" else "Returns"
			sign.Timer.Text = if left > 0 then Format.time(left) else "Any moment now"
		end
		task.wait(0.25)
	end
end

-- ===== Bão nổi lên, sắp tới, tan đi =====
local began: { [string]: number } = {}
local function rose(def)
	local zone, entry = Zones.ById[def.Zone], Bosses.ByZone[def.Zone]
	began[def.Zone] = os.clock()
	if busy() then
		return
	end
	Sound.play("boom", 0.5)
	Alerts.card({
		Key = "weather_" .. def.Zone, Wide = 520, Color = def.Color, Title = `A {def.Name} {def.Verb} {zone.Name}!`,
		Sub = if Bosses.alive(entry) then `{entry.Def.Name} is still here. Boss Lv.{entry.Def.Level}` else `{entry.Def.Name} awakens. Boss Lv.{entry.Def.Level}`,
		Draw = function(box)
			Kit.icon({ Id = def.Icon, Size = UDim2.fromScale(1, 1), Parent = box })
		end,
	})
end

local function passed(def)
	-- máy chủ cho trùm rút lui ngay sau khi bão tan: đợi một nhịp để nói đúng
	task.wait(1.2)
	if onIsland(def.Zone) and not Weather.active(def.Zone) then
		local entry = Bosses.ByZone[def.Zone]
		Toast.show(`The {def.Name} has passed. ` .. (if Bosses.alive(entry) then `{entry.Def.Name} stays for the fight!` else `{entry.Def.Name} returns in {Format.time(Bosses.left(entry))}`), "info")
	end
end

local function forecast()
	local warned: { [string]: number } = {}
	while true do
		task.wait(0.5)
		for _, def in Weather.List do
			local wait = Weather.wait(def.Zone)
			if wait and wait > 12 and wait <= Weather.Warn and os.clock() > (warned[def.Zone] or 0) and onIsland(def.Zone) then
				warned[def.Zone] = os.clock() + Weather.Warn + 5
				Toast.announce(`{def.Name} in {if wait > 55 then "1 minute" else math.ceil(wait) .. " seconds"}! {Bosses.ByZone[def.Zone].Def.Name} is coming.`, "Epic")
			end
		end
	end
end

-- ===== Dòng thời tiết trong bảng Events =====
-- Ba ô nhỏ nằm ngang, trả về hàm cập nhật giờ
function Lairs.row(parent: Instance, position: UDim2): () -> ()
	local cells = {}
	local row = new("Frame", { Name = "Weather", AnchorPoint = Vector2.new(1, 0), Position = position, Size = UDim2.fromOffset(556, 46), Alpha = 1, Parent = parent })
	Kit.list(row, "x", 8, Enum.HorizontalAlignment.Right)
	for i, def in Weather.List do
		local cell = Kit.inset({ Size = UDim2.fromOffset(180, 44), LayoutOrder = i, Stroke = { 2, def.Color, 1 }, Parent = row })
		Kit.icon({ Id = def.Icon, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(34, 34), Parent = cell })
		Kit.text({ Position = UDim2.fromOffset(46, 4), Size = UDim2.new(1, -50, 0, 18), Text = Zones.ById[def.Zone].Name, TextSize = 13, TextColor3 = def.Color:Lerp(WHITE, 0.45), TextXAlignment = Left, Parent = cell })
		local text = Kit.text({ Position = UDim2.fromOffset(46, 22), Size = UDim2.new(1, -50, 0, 16), TextSize = 12, TextXAlignment = Left, Parent = cell })
		cells[i] = { Def = def, Text = text, Stroke = cell:FindFirstChildOfClass("UIStroke") }
	end
	return function()
		for _, cell in cells do
			local def = cell.Def
			local on = Weather.active(def.Zone)
			cell.Text.Text = if on then `{def.Name}, {Format.time(Weather.left(def.Zone))} left` else `{def.Name} in {Format.time(Weather.wait(def.Zone) or 0)}`
			cell.Text.TextColor3 = if on then C.Green else C.Muted
			cell.Stroke.Transparency = if on then 0 else 1
		end
	end
end

function Lairs.start()
	BossScene.start()
	BossScene.Entered:Connect(title)
	BossScene.Appeared:Connect(function(entry)
		titled[entry.Def.Id] = os.clock()
		Toast.banner(entry.Def.Name, `Boss Lv.{entry.Def.Level} has appeared!`, entry.Zone.Color, 3)
	end)
	BossFx.Enraged:Connect(function(def)
		if not Afk.Active then
			Toast.banner(`{def.Name} is enraged!`, BossSkills.Kits[def.Id].Rage, def.C, 3)
		end
	end)
	-- thẻ "trùm xuất hiện" im lặng khi thẻ bão vừa nói rồi, khi trùm trồi lên ngay trước mặt, khi AFK hoặc trong phòng
	Alerts.Mute = function(entry): boolean
		return busy() or BossScene.Inside == entry or os.clock() - (began[entry.Zone.Id] or -QUIET) < QUIET
	end
	for _, def in Weather.List do
		local was = Weather.active(def.Zone)
		ReplicatedStorage:GetAttributeChangedSignal("Weather_" .. def.Zone):Connect(function()
			local on = Weather.active(def.Zone)
			if on ~= was then
				was = on
				task.spawn(if on then rose else passed, def)
			end
		end)
	end
	task.spawn(boards)
	task.spawn(forecast)
end

return Lairs

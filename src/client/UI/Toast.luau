--[[
	Làn thông báo: mọi tin đều xếp dọc ở mép trên màn hình, không tin nào nằm giữa màn hình.
	Từ trên xuống: lời mời, loa toàn server, thẻ boss và sự kiện, món lớn (biểu ngữ, thành tựu, bảng đồ rơi), thông báo ngắn.
	Làn nằm dưới thanh máu trùm khi có trùm, và lên sát mép khi mở cửa sổ. Dòng hạ gục PvP nằm riêng ở góc trái trên.
]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local Toast = { Banner = false, LootUntil = 0, Bar = nil :: any } -- Banner: biểu ngữ đang hiện. LootUntil: bảng đồ rơi còn chiếm chỗ tới lúc này. Bar: thanh máu trùm
local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Back = Enum.EasingStyle.Back

-- ===== Làn =====
local touch = Manager.Touch
local lane = new("Frame", { Name = "Lane", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, if touch then 14 else 0, 0, 10), Size = UDim2.fromOffset(if touch then 560 else 760, 0), Alpha = 1, Parent = Manager.Top })
Kit.list(lane, "y", 6, Enum.HorizontalAlignment.Center)
Manager.autoScale(lane, 0.5, 1.35, 1.25)
local ORDER = { invite = 0, announce = 1, card = 2, big = 3, short = 4 }
local LIFT = 170 -- mặt thẻ trượt xuống từ khoảng này

-- Chỗ trong làn. Trả về khung giữ chỗ; hình vẽ đặt bên trong rồi cho trượt bằng Toast.slide
function Toast.place(name: string, kind: string, width: number, height: number, class: string?)
	return new(class or "Frame", { Name = name, Size = UDim2.fromOffset(width, height), Alpha = 1, LayoutOrder = ORDER[kind], Parent = lane })
end

function Toast.slide(face: GuiObject, on: boolean)
	if on then
		face.Position = UDim2.fromOffset(0, -LIFT)
		Kit.tween(face, 0.42, { Position = UDim2.new() }, Back)
	else
		Kit.tween(face, 0.24, { Position = UDim2.fromOffset(0, -LIFT) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end

local laneY = 10
local function settle()
	local y = 10
	local bar = Toast.Bar
	if not Manager.Current and Manager.Hud.Enabled and bar and bar.Visible then
		y = GuiService:GetGuiInset().Y + bar.Position.Y.Offset + bar.AbsoluteSize.Y + 12
	end
	if math.abs(laneY - y) > 1 then
		laneY = y
		Kit.tween(lane, 0.2, { Position = UDim2.new(0.5, lane.Position.X.Offset, 0, y) })
	end
	for _, child in lane:GetChildren() do
		-- tin nền không hiện trong màn hình AFK; thẻ và bảng đồ rơi không che cửa sổ đang mở
		if child.Name == "Announce" then
			child.Visible = Manager.Hud.Enabled
		elseif child.Name == "Alert" or child.Name == "BossLoot" then
			child.Visible = Manager.Hud.Enabled and Manager.Current == nil
		end
	end
end
task.spawn(function()
	while true do
		settle()
		task.wait(0.15)
	end
end)

-- Món lớn đang chiếm chỗ: biểu ngữ, thành tựu hoặc bảng đồ rơi
function Toast.busy(): boolean
	return Toast.Banner or lane:FindFirstChild("Trophy") ~= nil or lane:FindFirstChild("LevelUp") ~= nil or lane:FindFirstChild("BossLoot") ~= nil
end

-- ===== Thông báo ngắn =====
local stack = new("Frame", { Name = "Toasts", LayoutOrder = ORDER.short, Size = UDim2.fromOffset(460, 0), Alpha = 1, Parent = lane })
Kit.list(stack, "y", 6, Enum.HorizontalAlignment.Center)

local STYLES = { info = C.Cyan, success = C.Green, error = C.Red }
local order = 0
local alive: { any } = {}

function Toast.show(text: string, kind: string?)
	if not text or text == "" then
		return
	end
	local rarity = kind and kind:match("^loot:(%a+)$")
	local color = if rarity then Rarities[rarity].Color else STYLES[kind or "info"] or C.Cyan
	if kind == "error" then
		Sound.play("error")
	end
	order += 1
	local width = math.clamp(utf8.len(text) :: number * 9 + 44, 180, 460)
	local holder = new("Frame", { Size = UDim2.fromOffset(width, if width >= 460 then 48 else 36), Alpha = 1, LayoutOrder = order, Parent = stack })
	local face = Kit.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -18), Size = UDim2.fromScale(1, 1), Alpha = 0.12, Parent = holder })
	local scale = new("UIScale", { Scale = 0.6, Parent = face })
	new("Frame", { Position = UDim2.new(0, 6, 0.5, -10), Size = UDim2.fromOffset(4, 20), Color = color, Corner = 2, Parent = face })
	Kit.text({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -28, 1, 0), Text = text, TextSize = 16, TextColor3 = color:Lerp(WHITE, 0.65), TextWrapped = true, Parent = face })
	Kit.tween(scale, 0.24, { Scale = 1 }, Back)
	Kit.tween(face, 0.24, { Position = UDim2.fromScale(0.5, 0.5) }, Back)
	table.insert(alive, holder)
	while #alive > (if Toast.busy() then 2 else 3) do
		(table.remove(alive, 1) :: any):Destroy()
	end
	task.delay(3.2, function()
		if holder.Parent then
			Kit.tween(scale, 0.15, { Scale = 0.5 })
			task.wait(0.15)
			local at = table.find(alive, holder)
			if at then
				table.remove(alive, at)
			end
			holder:Destroy()
		end
	end)
end

-- Kết quả của Net.call: ok, thông điệp
function Toast.result(ok: boolean, message: any)
	if type(message) == "string" then
		Toast.show(message, if ok then "success" else "error")
	end
end

-- ===== Loa toàn server =====
local queue, showing = {}, false

function Toast.announce(text: string, rarity: string?)
	table.insert(queue, { text, rarity })
	if showing then
		return
	end
	showing = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1) :: any
			local color = Rarities[item[2] or "Rare"].Color
			-- đợi món lớn tắt cho làn khỏi dài, nhưng không đợi lâu
			local limit = os.clock() + 5
			while Toast.busy() and os.clock() < limit do
				task.wait(0.2)
			end
			local holder = Toast.place("Announce", "announce", 520, if utf8.len(item[1]) :: number > 58 then 50 else 36)
			local face = Kit.panel({ Size = UDim2.fromScale(1, 1), Alpha = 0.15, Stroke = { 2, color, 0 }, Parent = holder })
			Kit.text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Text = "📣 " .. item[1], TextSize = 15, TextColor3 = color:Lerp(WHITE, 0.5), TextWrapped = true, Parent = face })
			Toast.slide(face, true)
			task.wait(if #queue > 2 then 1.8 else 4)
			Toast.slide(face, false)
			task.wait(0.26)
			holder:Destroy()
		end
		showing = false
	end)
end

-- ===== Dòng hạ gục PvP =====
local feed = new("Frame", { Name = "KillFeed", Position = UDim2.fromOffset(if touch then 10 else 92, if touch then 112 else 90), Size = UDim2.fromOffset(300, 120), Alpha = 1, Parent = Manager.Hud })
Kit.list(feed, "y", 4)
local feedScale = Manager.autoScale(feed, 0.5, 1.35, 1.36)
if touch then -- nằm ngay dưới bản đồ nhỏ; UIScale không phóng vị trí nên tự nhân
	local function under()
		feed.Position = UDim2.fromOffset(10, 178 * feedScale.Scale)
	end
	feedScale:GetPropertyChangedSignal("Scale"):Connect(under)
	under()
end

function Toast.kill(killer: string, victim: string, streak: number?)
	order += 1
	local row = new("Frame", { Size = UDim2.fromOffset(300, 28), Alpha = 1, LayoutOrder = order, Parent = feed })
	local face = Kit.panel({ Position = UDim2.fromOffset(-320, 0), Size = UDim2.fromScale(1, 1), Alpha = 0.35, Corner = 6, Parent = row })
	Kit.icon({ Id = "pvp", Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(24, 24), Parent = face })
	Kit.text({ Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -38, 1, 0), Text = `{killer} defeated {victim}{if streak and streak > 1 then `  x{streak} streak` else ""}`, TextSize = 14, TextColor3 = Color3.fromRGB(255, 190, 190), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
	Kit.tween(face, 0.3, { Position = UDim2.new() }, Back)
	task.delay(5, function()
		Kit.tween(face, 0.25, { Position = UDim2.fromOffset(-320, 0) })
		task.wait(0.25)
		row:Destroy()
	end)
end

-- ===== Biểu ngữ lớn: dải màu mở ra, từng chữ nảy xuống =====
local WIDE = if touch then 540 else 640
local banner = new("Frame", { Name = "Banner", LayoutOrder = ORDER.big, Size = UDim2.fromOffset(WIDE, 96), Alpha = 1, Visible = false, Parent = lane })
local bannerScale = new("UIScale", { Parent = banner })
local strip = new("Frame", { Name = "Strip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 1), Color = C.Ink, Parent = banner })
local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.25), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1) })
new("UIGradient", { Transparency = FADE, Parent = strip })
local lines = {}
for i = 0, 1 do
	local line = new("Frame", { Position = UDim2.new(0, 0, i, if i == 0 then 0 else -4), Size = UDim2.new(1, 0, 0, 4), Color = C.Gold, Parent = strip })
	new("UIGradient", { Transparency = FADE, Parent = line })
	lines[i + 1] = line
end
local letters = new("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 44), Alpha = 1, Parent = banner })
local bannerSub = Kit.text({ Position = UDim2.fromOffset(40, 55), Size = UDim2.new(1, -80, 0, 36), TextSize = 16, TextWrapped = true, Parent = banner })
local bannerId = 0

function Toast.banner(title: string, sub: string, color: Color3, time: number?)
	bannerId += 1
	Toast.Banner = true
	local id = bannerId
	Kit.clear(letters)
	local text = title:upper():gsub("[^%w%p ]", ""):match("^%s*(.-)%s*$") :: string
	for i, letter in Kit.spell(text, 32, WIDE - 60) do
		local label = Kit.text({
			Display = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, letter.X, 0.5, -40), Size = UDim2.fromOffset(letter.Wide, letter.Size), Text = letter.Char, TextSize = letter.Size, TextTransparency = 1,
			TextColor3 = color:Lerp(WHITE, if i % 2 == 0 then 0.25 else 0.4), Parent = letters,
		})
		Kit.tween(label, 0.3, { Position = UDim2.new(0.5, letter.X, 0.5, 0), TextTransparency = 0 }, Back, nil, 0.06 + i * 0.022)
	end
	bannerSub.Text = sub
	bannerSub.TextTransparency = 1
	Kit.tween(bannerSub, 0.3, { TextTransparency = 0 }, nil, nil, 0.3)
	for _, line in lines do
		line.BackgroundColor3 = color
	end
	banner.Visible = true
	bannerScale.Scale = 1
	strip.Size = UDim2.fromScale(0, 1)
	Kit.tween(strip, 0.35, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quint)
	task.delay(time or 2.6, function()
		if bannerId == id then
			Kit.tween(bannerScale, 0.22, { Scale = 0 }, Back, Enum.EasingDirection.In)
			task.wait(0.22)
			if bannerId == id then
				Toast.Banner = false
				banner.Visible = false
			end
		end
	end)
end

return Toast

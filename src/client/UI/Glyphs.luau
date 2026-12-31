--[[
	Biểu tượng nằm giữa dòng chữ. Phông chữ của Roblox không có nhiều emoji và dấu lạ (đồng xu, dấu X...), hiện ra ô vuông hoặc mất hẳn,
	nên chữ có emoji được tách thành từng đoạn: đoạn chữ là TextLabel, emoji là hình vẽ bằng Frame trong Icons.luau.
	Kit.new gắn sẵn cho mọi TextLabel, TextButton. Nơi dùng cứ viết emoji trong Text như thường; emoji không có trong bảng ID thì bị bỏ đi.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Icons = require(script.Parent.Icons)

local Glyphs = {}

local ID: { [string]: string } = {
	["✕"] = "cross", ["✅"] = "check", ["👍"] = "check", ["⬜"] = "unchecked", ["🔒"] = "lock", ["🔓"] = "unlock", ["❔"] = "mystery", ["⚠"] = "warn",
	["🪙"] = "coin", ["💎"] = "gem", ["💠"] = "item/stone", ["🔮"] = "item/core", ["🎫"] = "item/gearticket", ["🎟"] = "item/heroticket", ["🪨"] = "item/ironore", ["🌘"] = "item/moonore", ["🔶"] = "item/starore",
	["🧪"] = "item/hppotion", ["🍖"] = "item/petfood", ["💰"] = "item/coin", ["📘"] = "item/xp", ["🍀"] = "item/luck", ["🎒"] = "bag", ["📦"] = "chest",
	["⚔"] = "modes", ["🗡"] = "attack", ["🪓"] = "axe", ["⛏"] = "pickaxe", ["🎣"] = "rod", ["🏹"] = "bow", ["🔱"] = "trident", ["💀"] = "skull", ["🛡"] = "gear", ["🪖"] = "helmet", ["🥾"] = "boots",
	["💍"] = "ring", ["📿"] = "necklace", ["🪽"] = "wings", ["⚒"] = "craft", ["🔨"] = "craft", ["🎯"] = "target", ["⚡"] = "bolt", ["💢"] = "nova", ["👟"] = "sprint", ["🩸"] = "drop",
	["❤"] = "heart", ["⏳"] = "clock", ["⏱"] = "clock", ["✨"] = "Light", ["👑"] = "crown", ["🏆"] = "trophy", ["🏅"] = "medal", ["⭐"] = "star", ["🌟"] = "star",
	["★"] = "star", ["☆"] = "starout", ["✦"] = "star", ["●"] = "dot", ["▲"] = "up", ["⬆"] = "up", ["▼"] = "down", ["→"] = "arrow", ["📍"] = "pin", ["👥"] = "friends",
	["♻"] = "recycle", ["🗑"] = "trash", ["📣"] = "horn", ["🔊"] = "sound", ["🎵"] = "note", ["📳"] = "shake", ["💬"] = "talk", ["💌"] = "gifts", ["🤝"] = "trade",
	["🛒"] = "shop", ["🥚"] = "egg", ["🐾"] = "pets", ["📜"] = "quests", ["🐎"] = "mount", ["🏰"] = "castle", ["🏟"] = "pvp", ["🗼"] = "tower",
	["🐲"] = "raid", ["🐉"] = "raid", ["👹"] = "demon", ["🗿"] = "castle", ["☄"] = "rain", ["🌕"] = "afk", ["🌠"] = "star", ["🌌"] = "vortex", ["🌀"] = "vortex",
	["🌿"] = "Nature", ["🌲"] = "Nature", ["🌳"] = "Nature", ["🌾"] = "Nature", ["🌴"] = "Nature", ["🌸"] = "orbit", ["🏜"] = "Light", ["🌋"] = "Fire", ["🔥"] = "Fire",
	["❄"] = "Ice", ["🧊"] = "Ice", ["🏔"] = "Ice", ["🌬"] = "Wind", ["🌪"] = "Wind", ["🔭"] = "star", ["⛩"] = "castle", ["🏕"] = "map", ["🔺"] = "castle", ["🦴"] = "skull", ["🧿"] = "merchant",
	["🧟"] = "skull", ["👼"] = "wings", ["🪦"] = "skull", ["🛖"] = "castle", ["⛪"] = "castle", ["🏯"] = "castle", ["🌩"] = "thunderstorm", ["⛈"] = "thunderstorm", ["🏛"] = "castle", ["🌅"] = "Light", ["☁"] = "Wind",
}
-- quặng, đá quý, gỗ, cá: Icon là ký tự riêng (vùng U+E000) ghi ở Config/Items
for _, item in Items.List do
	if item.Zone or item.Gather or item.Fish then
		ID[item.Icon] = "item/" .. item.Id
	end
end
-- dấu có trong phông chữ, để nguyên
local KEEP = { [0x2022] = true, [0x2013] = true, [0x2014] = true, [0x201C] = true, [0x201D] = true, [0x2018] = true, [0x2019] = true, [0x2026] = true }
local MEDALS = { ["🥇"] = Color3.fromRGB(255, 196, 50), ["🥈"] = Color3.fromRGB(200, 212, 232), ["🥉"] = Color3.fromRGB(214, 134, 80) }

local function odd(code: number): boolean
	return code >= 0x2000 and not KEEP[code]
end

-- Có ký tự nào phải thay bằng hình không
function Glyphs.has(text: string): boolean
	return text:find("[\226\238\240]") ~= nil and (function()
		for _, code in utf8.codes(text) do
			if odd(code) then
				return true
			end
		end
		return false
	end)()
end

type Run = { Icon: string?, Tint: Color3?, Text: string? }
-- Tách thành từng dòng, mỗi dòng là các đoạn chữ và hình xen kẽ
function Glyphs.parse(text: string): { { Run } }
	local lines, line, word = {}, {} :: { Run }, ""
	local dropped = false
	local function flush()
		if word ~= "" then
			table.insert(line, { Text = word })
			word = ""
		end
	end
	for _, code in utf8.codes(text) do
		local char = utf8.char(code)
		if code == 10 then
			flush()
			table.insert(lines, line)
			line = {}
		elseif odd(code) then
			local id = if MEDALS[char] then "medal" else ID[char]
			if id then
				-- khoảng trống hai bên hình do cách dòng của danh sách lo
				word = (word:gsub(" $", ""))
				flush()
				table.insert(line, { Icon = id, Tint = MEDALS[char] })
			end
			dropped = true
			continue
		elseif not (dropped and code == 32) then
			word ..= char
		end
		dropped = false
	end
	flush()
	table.insert(lines, line)
	return lines
end

-- Chữ còn lại sau khi bỏ hết hình
function Glyphs.strip(text: string): string
	if not Glyphs.has(text) then
		return text
	end
	local out = {}
	for _, line in Glyphs.parse(text) do
		local parts = {}
		for _, run in line do
			if run.Text then
				table.insert(parts, run.Text)
			end
		end
		table.insert(out, table.concat(parts, " "))
	end
	return table.concat(out, "\n")
end

local LONG = 26 -- dòng dài hơn chừng này chữ trong ô cho xuống dòng thì tách từng từ

local function build(label: any)
	local root = Instance.new("Frame")
	root.Name = "Mix"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	local rows = Instance.new("UIListLayout")
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rows.Parent = root
	local texts: { { Label: TextLabel, Line: number, Run: number } } = {}
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local size = label.TextSize
	local high = math.ceil(size * 1.2)
	local gap = math.max(2, math.floor(size * 0.2))
	local across = Enum.HorizontalAlignment[label.TextXAlignment.Name]
	rows.VerticalAlignment = Enum.VerticalAlignment[label.TextYAlignment.Name]
	local lines = Glyphs.parse(label.Text)
	for i, line in lines do
		local long = 0
		for _, run in line do
			long += if run.Text then utf8.len(run.Text) or 0 else 2
		end
		local wrap = label.TextWrapped and long > LONG
		local row = Instance.new("Frame")
		row.Name = "Line"
		row.BackgroundTransparency = 1
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, high)
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.HorizontalAlignment = across
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, gap)
		if wrap then
			row.AutomaticSize = Enum.AutomaticSize.Y;
			(list :: any).Wraps = true
		end
		list.Parent = row
		local order = 0
		local function write(text: string, run: number)
			order += 1
			local piece = Instance.new("TextLabel")
			piece.Name = "Run"
			piece.BackgroundTransparency = 1
			piece.LayoutOrder = order
			piece.FontFace = label.FontFace
			piece.TextSize = size
			piece.TextColor3 = label.TextColor3
			piece.TextTransparency = label.TextTransparency
			piece.TextXAlignment = Enum.TextXAlignment.Left
			piece.Text = text
			if stroke then
				stroke:Clone().Parent = piece
			end
			if #line == 2 and run == 2 and label.TextTruncate ~= Enum.TextTruncate.None then
				piece.TextTruncate = label.TextTruncate
				piece.Size = UDim2.new(1, -high - gap, 0, high)
			else
				piece.AutomaticSize = Enum.AutomaticSize.X
				piece.Size = UDim2.fromOffset(0, high)
			end
			piece.Parent = row
			table.insert(texts, { Label = piece, Line = i, Run = if wrap then -1 else run })
		end
		for k, run in line do
			if run.Icon then
				order += 1
				local art = Instance.new("Frame")
				art.Name = "Glyph"
				art.BackgroundTransparency = 1
				art.LayoutOrder = order
				art.Size = UDim2.fromOffset(high, high)
				Icons.draw(art, run.Icon, run.Tint)
				art.Parent = row
			elseif wrap then
				for word in (run.Text :: string):gmatch("%S+") do
					write(word, k)
				end
			else
				write(run.Text :: string, k)
			end
		end
		row.Parent = root
	end
	root.Parent = label
	return root, texts
end

-- Khung của các đoạn, dùng lại được khi chỉ có chữ đổi (đồng hồ đếm giây, số tiền)
local function shape(text: string): string
	local out = {}
	for _, line in Glyphs.parse(text) do
		for _, run in line do
			table.insert(out, if run.Icon then run.Icon .. (if run.Tint then run.Tint:ToHex() else "") else "+")
		end
		table.insert(out, "/")
	end
	return table.concat(out, ",")
end

function Glyphs.attach(label: any)
	local root, texts, form
	local links: { RBXScriptConnection } = {}
	local function clear()
		if root then
			root:Destroy()
			root, texts, form = nil, nil, nil
			for _, link in links do
				link:Disconnect()
			end
			table.clear(links)
			label.MaxVisibleGraphemes = -1
		end
	end
	local function refresh()
		local text = label.Text
		if not Glyphs.has(text) then
			clear()
			return
		end
		local now = shape(text)
		if root and now == form and not label.TextWrapped then
			local lines = Glyphs.parse(text)
			for _, item in texts do
				item.Label.Text = lines[item.Line][item.Run].Text :: string
			end
			return
		end
		clear()
		form = now
		label.MaxVisibleGraphemes = 0 -- giấu chữ gốc, giữ nguyên Text
		root, texts = build(label)
		for _, key in { "TextColor3", "TextTransparency" } do
			table.insert(links, label:GetPropertyChangedSignal(key):Connect(function()
				for _, item in texts or {} do -- tín hiệu hoãn: chữ có thể vừa bị dọn trước khi tới lượt
					item.Label[key] = label[key]
				end
			end))
		end
		for _, key in { "TextSize", "TextXAlignment", "TextYAlignment", "TextWrapped", "TextTruncate" } do
			table.insert(links, label:GetPropertyChangedSignal(key):Connect(function()
				clear()
				refresh()
			end))
		end
	end
	label:GetPropertyChangedSignal("Text"):Connect(refresh)
	refresh()
end

-- Hình rời đặt trong thế giới: máy chủ gắn thẻ "Icon2D" và thuộc tính Icon cho một Frame, máy người chơi vẽ vào
function Glyphs.start()
	local CollectionService = game:GetService("CollectionService")
	local function draw(frame: Instance)
		if frame:IsA("GuiObject") and not frame:FindFirstChild("I") then
			Icons.draw(frame, (frame:GetAttribute("Icon") or "mystery") :: string, frame:GetAttribute("Tint") :: Color3?)
		end
	end
	CollectionService:GetInstanceAddedSignal("Icon2D"):Connect(draw)
	for _, frame in CollectionService:GetTagged("Icon2D") do
		draw(frame)
	end
end

return Glyphs

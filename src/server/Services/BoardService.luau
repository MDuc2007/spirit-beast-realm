-- Bảng xếp hạng toàn cầu (OrderedDataStore) hiển thị ở thị trấn.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local DataService = require(script.Parent.DataService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local BoardService = {}
local FONT = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
local REFRESH = 90
local ROWS = 10
local names = {}

local SCORES = {
	level = function(_, data)
		return F.topLevel(data)
	end,
	power = function(player)
		return ProgressService.bestPower(player)
	end,
	tower = function(_, data)
		return data.BestFloor
	end,
}
local SHOW = {
	level = function(v)
		return "Lv." .. v
	end,
	power = Format.number,
	tower = function(v)
		return "Floor " .. v
	end,
}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok then name else "Player " .. userId
	end
	return names[userId]
end

local function draw(id: string, rows)
	local board = WorldService.Points.boards[id]
	local gui = board.Part:FindFirstChild("Gui")
	if gui then
		gui:Destroy()
	end
	gui = Instance.new("SurfaceGui")
	gui.Name = "Gui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Brightness = 1.4
	local function text(parent, content, size, pos, dim, color, align)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.FontFace = FONT
		label.Text = content
		label.TextSize = size
		label.TextColor3 = color
		label.Position = pos
		label.Size = dim
		label.TextXAlignment = align or Enum.TextXAlignment.Center
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = parent
		return label
	end
	text(gui, board.Title, 64, UDim2.fromOffset(0, 18), UDim2.new(1, 0, 0, 80), board.Color)
	local medals = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(210, 222, 240), Color3.fromRGB(226, 146, 90) }
	for i = 1, ROWS do
		local entry = rows[i]
		local row = Instance.new("Frame")
		row.BackgroundColor3 = if i % 2 == 1 then Color3.fromRGB(52, 44, 96) else Color3.fromRGB(40, 34, 76)
		row.BorderSizePixel = 0
		row.Position = UDim2.new(0, 20, 0, 110 + (i - 1) * 71)
		row.Size = UDim2.new(1, -40, 0, 65)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = row
		row.Parent = gui
		text(row, "#" .. i, 38, UDim2.fromOffset(8, 0), UDim2.new(0, 70, 1, 0), medals[i] or Color3.fromRGB(170, 164, 210))
		text(row, if entry then entry[1] else "-", 34, UDim2.fromOffset(88, 0), UDim2.new(0.58, -88, 1, 0), Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
		text(row, if entry then SHOW[id](entry[2]) else "", 34, UDim2.fromScale(0.58, 0), UDim2.new(0.42, -18, 1, 0), board.Color, Enum.TextXAlignment.Right)
	end
	gui.Parent = board.Part
end

local function refresh(id: string)
	local rows
	local ok = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(Game.BoardStoreName:format(id))
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			local score = data and math.floor(SCORES[id](player, data)) or 0
			if score > 0 then
				store:SetAsync(tostring(player.UserId), score)
			end
		end
		rows = {}
		for _, entry in store:GetSortedAsync(false, ROWS):GetCurrentPage() do
			table.insert(rows, { nameOf(tonumber(entry.key) :: number), entry.value })
		end
	end)
	if not ok or not rows then
		-- Studio chưa bật API: xếp hạng người trong server
		rows = {}
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			if data then
				table.insert(rows, { player.DisplayName, math.floor(SCORES[id](player, data)) })
			end
		end
		table.sort(rows, function(a, b)
			return a[2] > b[2]
		end)
	end
	draw(id, rows)
end

function BoardService.start()
	for id in SCORES do
		draw(id, {})
	end
	task.spawn(function()
		task.wait(12)
		while true do
			for id in SCORES do
				refresh(id)
				task.wait(1)
			end
			task.wait(REFRESH)
		end
	end)
end

return BoardService

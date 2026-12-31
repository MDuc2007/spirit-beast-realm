-- Lệnh admin trong khung chat: tặng kim cương, vàng, kinh nghiệm, vật phẩm; chỉnh cấp; buff; hồi máu; gọi sự kiện (danh sách ở Config/Admin).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Admin)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Weapons = require(Shared.Config.Weapons)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EventService = require(script.Parent.EventService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local AdminService = {}
local BOOSTS = { "coin", "xp", "damage", "luck" }

-- Chỉ những tài khoản Roblox ghi ở đây dùng được lệnh (tên đăng nhập @..., không phải tên hiển thị; không phân biệt hoa thường).
-- Chủ game không có tên trong danh sách thì cũng không dùng được. Để ở máy chủ, máy người chơi không đọc được.
AdminService.Names = { "iamronaldo67gg" }

function AdminService.allowed(player: Player): boolean
	local name = string.lower(player.Name)
	for _, allowed in AdminService.Names do
		if string.lower(allowed) == name then
			return true
		end
	end
	return false
end

-- "me", "all", tên đầy đủ hoặc phần đầu tên (tên đăng nhập hay tên hiển thị)
local function find(sender: Player, word: string?): ({ Player }, string?)
	local want = string.lower(word or "me")
	if want == "me" then
		return { sender }
	elseif want == "all" then
		return Players:GetPlayers()
	end
	local close = {}
	for _, player in Players:GetPlayers() do
		local name, shown = string.lower(player.Name), string.lower(player.DisplayName)
		if name == want then
			return { player }
		elseif string.sub(name, 1, #want) == want or string.sub(shown, 1, #want) == want then
			table.insert(close, player)
		end
	end
	if #close == 1 then
		return close
	end
	return {}, if #close == 0 then `No player named "{word}" in this server` else `"{word}" matches {#close} players. Type more of the name`
end

local function whole(word: string?): number?
	local n = tonumber(word)
	return if n and n == n and math.abs(n) < math.huge then math.floor(n) else nil
end

-- Đặt cấp cho nhân vật đang dùng. Hạ cấp thì điểm chỉ số được trả lại hết, vũ khí quá cấp thì đổi sang món cầm được
local function setLevel(player: Player, level: number)
	local data = DataService.get(player)
	local before = data.Level
	DataService.set(player, "Level", level)
	DataService.set(player, "Xp", 0)
	if level >= before then
		DataService.add(player, "StatPoints", (level - before) * Game.PointsPerLevel)
	else
		DataService.set(player, "Stats", { Power = 0, Vitality = 0, Agility = 0, Luck = 0 })
		DataService.set(player, "StatPoints", (level - 1) * Game.PointsPerLevel)
		if Weapons.ById[data.Weapon].Level > level then
			DataService.set(player, "Weapon", F.bestWeapon(data, level))
			CharacterService.equipWeapon(player)
		end
	end
	ProgressService.refresh(player)
	if level > before then
		Net.fireAll("LevelUp", player, level)
		ProgressService.LeveledUp:Fire(player, level)
		ProgressService.Event:Fire(player, "level", nil, level)
	end
end

-- Mỗi việc nhận (người được cho, số, mã) và trả về câu báo
local GIVE: { [string]: (Player, number, string?) -> string } = {
	gem = function(player, n)
		DataService.add(player, "Gems", n)
		return `+{Format.number(n)} gems`
	end,
	gold = function(player, n)
		DataService.add(player, "Coins", n)
		return `+{Format.number(n)} coins`
	end,
	xp = function(player, n)
		ProgressService.addXp(player, n)
		return `+{Format.number(n)} XP`
	end,
	level = function(player, n)
		local level = math.clamp(n, 1, Game.MaxLevel)
		setLevel(player, level)
		return `level set to {level}`
	end,
	buff = function(player, n)
		local minutes = math.min(n, 1440)
		for _, id in BOOSTS do
			DataService.set(player, { "Boosts", id }, os.time() + minutes * 60)
		end
		ProgressService.refresh(player)
		return `all boosts for {minutes} min`
	end,
	heal = function(player)
		local _, humanoid = CharacterService.parts(player)
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = humanoid.MaxHealth
		end
		return "full HP"
	end,
	item = function(player, n, id)
		InventoryService.give(player, id :: string, n)
		return `+{n} {Items.ById[id].Name}`
	end,
}

-- Chạy một câu lệnh. Trả về câu báo cho người gõ, nil nếu không có quyền hay không phải lệnh admin
function AdminService.run(sender: Player, text: string): string?
	if not AdminService.allowed(sender) then
		return nil
	end
	local words = string.split((string.gsub(string.sub(text, 1, 200), "%s+", " ")), " ")
	if words[#words] == "" then
		table.remove(words)
	end
	local name = string.lower((string.gsub(words[1] or "", "^/", "")))
	local def: any = nil
	for _, entry in Config.List do
		if entry[1] == name or entry[2] == name then
			def = entry
		end
	end
	if not def then
		return nil
	end
	name = def[1]
	local usage = "Use: " .. def[3]
	if name == "admin" then
		local lines = {}
		for _, entry in Config.List do
			table.insert(lines, `{entry[3]} - {entry[4]}`)
		end
		table.insert(lines, "[player] = part of a name, me, or all. Leave it out for yourself.")
		Net.fire(sender, "AdminLines", lines)
		return "Admin commands are listed in the chat"
	elseif name == "event" then
		local id = string.lower(words[2] or "")
		if not Events.ById[id] then
			local ids = {}
			for key in Events.ById do
				table.insert(ids, key)
			end
			table.sort(ids)
			return "Events: " .. table.concat(ids, ", ")
		elseif EventService.current() then
			return "Another event is still running"
		end
		task.spawn(EventService.run, id)
		return `Started {Events.ById[id].Name}`
	end
	-- số ở cuối câu; vật phẩm có thêm mã đứng trước số
	local last, amount = #words, nil :: number?
	if name ~= "heal" then
		amount = whole(words[last])
		if amount and last > 1 then
			last -= 1
		else
			amount = if name == "buff" then Config.BuffMinutes elseif name == "item" then 1 else nil
		end
		if not amount or amount < 1 then
			return usage
		end
		amount = math.min(amount, Config.Most)
	end
	local id: string? = nil
	if name == "item" then
		id = string.lower(words[last])
		if last < 2 or not Items.ById[id] then
			return `No item "{id}". {usage}`
		end
		last -= 1
	end
	if last > 2 then
		return usage
	end
	local list, problem = find(sender, words[2] ~= nil and last == 2 and words[2] or nil)
	if problem then
		return problem
	end
	local note, done = "", {}
	for _, player in list do
		if DataService.get(player) and DataService.session(player) then
			note = GIVE[name](player, amount or 0, id)
			table.insert(done, player.DisplayName)
			if player ~= sender then
				Net.notify(player, `Admin gift: {note}`, "success")
			end
		end
	end
	print(`[Admin] {sender.Name} ({sender.UserId}): {text}`)
	return if #done == 0 then "That player is still loading" else `{if #done > 3 then #done .. " players" else table.concat(done, ", ")}: {note}`
end

function AdminService.start()
	for _, entry in Config.List do
		local command = Instance.new("TextChatCommand")
		command.Name = "Admin_" .. entry[1]
		command.PrimaryAlias, command.SecondaryAlias = "/" .. entry[1], "/" .. entry[2]
		command.AutocompleteVisible = false
		command.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			local reply = player and (if AdminService.allowed(player) then AdminService.run(player, text) else `@{player.Name} can't use admin commands`)
			if player and reply then
				Net.notify(player, reply, "info")
			end
		end)
		command.Parent = TextChatService
	end
end

return AdminService

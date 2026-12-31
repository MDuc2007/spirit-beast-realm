-- Lưu trữ bằng ProfileStore (khoá phiên, chống nhân đôi vật phẩm) + đồng bộ từng phần xuống client.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ProfileStore = require(script.Parent.Parent.Packages.ProfileStore)

local TEMPLATE = {
	Level = 1, Xp = 0, Coins = 300, Gems = 100, StatPoints = 0,
	Stats = { Power = 0, Vitality = 0, Agility = 0, Luck = 0 },
	Weapons = { wood = true }, Weapon = "wood", WeaponLv = {}, -- WeaponLv: [id vũ khí] = cấp nâng
	SkillLv = {}, -- [id nhân vật] = { ["1".."4"] = cấp chiêu } (Config/SkillLevels)
	Hero = "novice", Heroes = { novice = 0 }, Starter = "", -- Starter: lối đánh đã chọn lúc bắt đầu, rỗng = chưa chọn
	-- Level, Xp, StatPoints, Stats là của nhân vật ĐANG DÙNG. Nhân vật khác cất ở đây lúc đổi (ProgressService.swapHero), chưa có = cấp 1
	HeroLv = {}, -- [id nhân vật] = { Level, Xp, StatPoints, Stats, Weapon }
	Pets = {}, Equipped = {}, PetSlots = Game.BasePetSlots, PetStorage = Game.BasePetStorage, PetIndex = {},
	Gear = {}, Worn = {},
	Items = { hppotion = 5, heroticket = 1, gearticket = 1 },
	Boosts = {},
	Pity = {},
	Quest = { Index = 1, Progress = 0 },
	Bounty = {},
	Daily = { Day = 0, Streak = 0 },
	Play = { Day = 0, Seconds = 0, Claimed = 0 }, -- quà online trong ngày
	Codes = {}, Referred = false, Invites = 0, GroupClaimed = false, Funnel = {},
	Chests = {}, Discovered = {}, -- Chests: rương cố định của bản cũ, chỉ còn CheckpointService đọc
	Tools = { wood = 1, mine = 1, fish = 1 }, Jobs = { wood = 0, mine = 0, fish = 0 }, -- bậc dụng cụ, tổng kinh nghiệm nghề (Config/Gather)
	Fish = {}, -- [id cá] = { Count, Best (cm) }
	Checkpoints = {}, -- [id đảo] = true: cổng dịch chuyển đã mở (Config/Checkpoints)
	Boats = { raft = true }, Boat = "raft",
	BestFloor = 0, BestRush = 0, BestPower = 0,
	Achievements = {}, -- [id thành tựu] = số bậc đã nhận thưởng
	BossLuck = {}, -- [id trùm] = số lần hạ liên tiếp chưa rơi vũ khí
	Pvp = { Kills = 0, Deaths = 0, Honor = 0, Streak = 0, Best = 0, Wins = 0 },
	Settings = { Sfx = true, Music = true, Shake = true, OtherFx = true, Guide = true },
	Counters = { Kills = 0, Bosses = 0, Hatched = 0, Fused = 0, Trades = 0, Summons = 0, Bounties = 0, Enhanced = 0, Events = 0, Dungeons = 0, Raids = 0, Crafted = 0, Chopped = 0, Mined = 0, Fished = 0, Chests = 0 },
}

local store = ProfileStore.New(Game.DataStoreName, TEMPLATE)

local DataService = {
	Loaded = Signal.new(), -- (player, data)
	Leaving = Signal.new(), -- (player, data)
}

local profiles = {}
local sessions = {} -- trạng thái tạm thời, không lưu
local queue = {} -- [player] = { {path, value}, ... }

function DataService.get(player: Player)
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.session(player: Player)
	return sessions[player]
end

function DataService.uid(): string
	return HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 14)
end

-- set(player, {"Stats", "Power"}, 5): ghi dữ liệu và đẩy thay đổi xuống client
function DataService.set(player: Player, path, value)
	local data = DataService.get(player)
	if not data then
		return
	end
	if type(path) == "string" then
		path = { path }
	end
	local node = data
	for i = 1, #path - 1 do
		node = node[path[i]]
	end
	node[path[#path]] = value
	local q = queue[player]
	if q then
		table.insert(q, { path, value })
	end
end

function DataService.add(player: Player, path, amount: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	if type(path) == "string" then
		path = { path }
	end
	local node = data
	for i = 1, #path - 1 do
		node = node[path[i]]
	end
	DataService.set(player, path, (node[path[#path]] or 0) + amount)
end

function DataService.spend(player: Player, currency: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount < 0 or data[currency] < amount then
		return false
	end
	DataService.set(player, currency, data[currency] - amount)
	return true
end

function DataService.save(player: Player)
	local profile = profiles[player]
	if profile then
		profile:Save()
	end
end

local function flush()
	for player, changes in queue do
		if #changes > 0 then
			queue[player] = {}
			Net.fire(player, "State", changes)
		end
	end
end

local function onPlayer(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick("Couldn't load your data. Please rejoin.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your session has ended. Please rejoin.")
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	sessions[player] = {}
	profiles[player] = profile
	DataService.Loaded:Fire(player, profile.Data)
end

function DataService.start()
	Net.action("Ready", function(player)
		local deadline = os.clock() + 30
		while not profiles[player] and player.Parent == Players and os.clock() < deadline do
			task.wait(0.1)
		end
		local data = DataService.get(player)
		if not data then
			return false, "Data not loaded yet"
		end
		-- Từ thời điểm này client nhận các bản vá tiếp theo
		queue[player] = {}
		return true, data
	end)

	Net.action("SetSetting", function(player, key, value)
		local data = DataService.get(player)
		if not data or type(key) ~= "string" or type(value) ~= "boolean" or data.Settings[key] == nil then
			return false
		end
		DataService.set(player, { "Settings", key }, value)
		return true
	end)

	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile then
			DataService.Leaving:Fire(player, profile.Data)
			profile:EndSession()
		end
		profiles[player] = nil
		sessions[player] = nil
		queue[player] = nil
	end)
	RunService.Heartbeat:Connect(flush)
end

return DataService

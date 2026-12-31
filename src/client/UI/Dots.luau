-- Chấm đỏ nhắc việc: cửa sổ nào đang có thứ để nhận, và số tin sự kiện / trùm chưa xem.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Achievements = require(ReplicatedStorage.Shared.Config.Achievements)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Social = require(ReplicatedStorage.Shared.Config.Social)
local State = require(script.Parent.Parent.Controllers.State)

local Dots = {
	Alerts = 0, -- Alerts.luau đặt
	Changed = Signal.new(),
}

-- Những phần dữ liệu làm đổi tiến độ thành tựu
Dots.AchievementKeys = { "Counters", "Weapons", "WeaponLv", "Level", "Quest", "PetIndex", "Heroes", "Discovered", "Checkpoints", "Boats", "BestFloor", "Pvp", "Achievements" }
local KEYS = table.clone(Dots.AchievementKeys)
for _, key in { "StatPoints", "Daily", "Play", "Items" } do
	table.insert(KEYS, key)
end

function Dots.alerts(count: number)
	if Dots.Alerts ~= count then
		Dots.Alerts = count
		Dots.Changed:Fire()
	end
end

-- fn({ [tên cửa sổ] = bật/tắt hoặc số }) được gọi ngay và mỗi khi dữ liệu đổi
function Dots.watch(fn)
	local function update()
		local data = State.Data
		local gift = Social.Playtime[data.Play.Claimed + 1]
		local trophies = Achievements.summary(data)
		fn({
			Stats = data.StatPoints > 0,
			Quests = trophies > 0,
			Gifts = data.Daily.Day < os.time() // 86400 or (gift ~= nil and data.Play.Seconds >= gift.Minutes * 60),
			Gacha = (data.Items.heroticket or 0) > 0 or (data.Items.gearticket or 0) > 0,
			Events = if Dots.Alerts > 0 then Dots.Alerts else false,
		})
	end
	Dots.Changed:Connect(update)
	return State.watch(KEYS, update)
end

return Dots

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared")
local Net = require(ReplicatedStorage.Shared.Net)
require(ReplicatedStorage.Shared.Config.Wilds) -- ghi tiểu trùm vào Enemies.ById trước khi có con nào được vẽ
local Controllers = script.Parent.Controllers
local UI = script.Parent.UI
local State = require(Controllers.State)
local Manager = require(UI.Manager)

-- Màn hình tiêu đề trong lúc server dựng thế giới và nạp dữ liệu
local finishLoading = require(UI.Loading).show()
ReplicatedFirst:RemoveDefaultLoadingScreen()

State.load()

require(Controllers.Sound).startMusic()
for _, name in { "Effects", "SkillFx", "LevelFx", "EnemyRenderer", "BossFx", "PetRenderer", "Guide", "Ambience", "Combat", "Mounts", "Gather", "Fishing", "Loot", "Showcase", "Checkpoint", "Rooms", "AutoFight", "Story", "Figures" } do
	require(Controllers:WaitForChild(name)).start()
end
require(UI.Glyphs).start()
require(UI.Hud).start()
require(UI.Fishing).start()
require(UI.Tracker).start()
require(UI.Afk).start()
require(UI.Lairs).start()
require(UI.Alerts).start()
for _, name in { "Pets", "Gear", "Heroes", "Skills", "Bag", "Craft", "Gather", "Angler", "Stable", "Gacha", "Shop", "Egg", "Modes", "Quests", "Npc", "Merchant", "Map", "Portal", "Trade", "Gifts", "Events", "Misc", "Menu" } do
	local ok, err = pcall(function()
		require(UI.Windows:WaitForChild(name)).start()
	end)
	if not ok then
		warn(`[UI] {name}: {err}`)
	end
end
Manager.start()
Net.on("OpenWindow", Manager.open)

finishLoading()
require(UI.Starter).show()

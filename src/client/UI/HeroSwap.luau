-- Đổi nhân vật: phủ màn hình, máy chủ cho hồi sinh bằng nhân vật mới với cấp riêng của nó, rồi mở màn hình ra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Controllers = script.Parent.Parent.Controllers
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)
local Wipe = require(script.Parent.Wipe)

local HeroSwap = { Busy = false }

-- Thân mới đã mặc đồ của nhân vật này chưa
local function wearing(heroId: string): boolean
	local character = Players.LocalPlayer.Character
	local costume = character and character:FindFirstChild("Costume")
	return costume ~= nil and costume:GetAttribute("Hero") == heroId
end

local function swap(heroId: string): (boolean, any)
	-- hỏi máy chủ trước: chưa đổi được thì chỉ báo lý do, không phủ màn hình
	local can, why = Net.call("CanEquipHero", heroId)
	if not can then
		return false, why
	end
	local hero = Heroes.ById[heroId]
	Sound.play("reveal", 1.2)
	local open = Wipe.cover(hero.Name, Elements.ById[hero.Element].Color, `Level {F.heroLevel(State.Data, heroId)}`)
	task.wait(0.42)
	local called, ok, message = pcall(Net.call, "EquipHero", heroId)
	if called and ok then
		Manager.close()
		local stop = os.clock() + 4
		repeat
			task.wait(0.1)
		until wearing(heroId) or os.clock() > stop
		task.wait(0.25)
	end
	open()
	return called and ok == true, if called then message else nil
end

-- Bấm một lần là đổi. Trả về true nếu đã đổi xong
function HeroSwap.go(heroId: string): boolean
	if HeroSwap.Busy then
		return false
	end
	HeroSwap.Busy = true
	local ran, ok, message = pcall(swap, heroId)
	HeroSwap.Busy = false
	ok = ran and ok == true
	Toast.show(if ran and type(message) == "string" then message else "Couldn't change heroes. Try again.", if ok then "success" else "error")
	return ok
end

return HeroSwap

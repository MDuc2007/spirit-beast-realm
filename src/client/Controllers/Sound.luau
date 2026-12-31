-- Âm thanh có sẵn trong Roblox (rbxasset), không cần tải ID ngoài.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Game = require(ReplicatedStorage.Shared.Config.Game)
local State = require(script.Parent.State)

local Sound = {}

local FILES = {
	click = { "clickfast.wav", 0.4, 1.1 },
	hover = { "clickfast.wav", 0.12, 1.7 },
	open = { "swoosh.wav", 0.35, 1.3 },
	coin = { "electronicpingshort.wav", 0.18, 1.8 },
	swing = { "swordslash.wav", 0.35, 1.1 },
	hit = { "hit.wav", 0.3, 1.2 },
	level = { "victory.wav", 0.5, 1 },
	error = { "bass.wav", 0.35, 1.4 },
	boom = { "impact_explosion_03.mp3", 0.45, 1 },
	pop = { "snap.wav", 0.35, 1.2 },
	reveal = { "unsheath.wav", 0.5, 1.1 },
}
local pool = {}
local last = {}

function Sound.play(name: string, pitch: number?)
	local info = FILES[name]
	if not info or (State.Data and not State.Data.Settings.Sfx) then
		return
	end
	local now = os.clock()
	if last[name] and now - last[name] < 0.05 then
		return
	end
	last[name] = now
	local sound = pool[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = "rbxasset://sounds/" .. info[1]
		sound.Volume = info[2]
		sound.Parent = SoundService
		pool[name] = sound
	end
	sound.PlaybackSpeed = info[3] * (pitch or 1) * (0.96 + math.random() * 0.08)
	sound:Play()
end

function Sound.startMusic()
	if Game.MusicId == 0 then
		return
	end
	local music = Instance.new("Sound")
	music.Name = "Music"
	music.SoundId = "rbxassetid://" .. Game.MusicId
	music.Looped = true
	music.Volume = 0.25
	music.Parent = SoundService
	State.watch({ "Settings" }, function(data)
		music.Playing = data.Settings.Music
	end)
end

return Sound

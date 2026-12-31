-- Chạy Motion thật ở máy người chơi rồi ghi góc vải của từng nhân vật ra data/cloth.json, heroshot.luau đọc lại để vẽ. dùng: clothshot <hero...>
local T = require("./common"); local U = require("./uitools"); local E = T.E; local V3, CF = E.base.Vector3, E.base.CFrame
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
T.boot({}); local DS, PS, CS = T.svc("DataService"), T.svc("ProgressService"), T.svc("CharacterService"); T.svc("EventService").run = function() return true end
local a = U.client("An", { id = 778 }); local Heroes = T.cfg("Heroes"); a.mod("Controllers.Motion")
local all = {}; local ids = process.args; if #ids == 0 then ids = {}; for _, h in Heroes.List do table.insert(ids, h.Id) end end
for _, id in ids do
	E.asServer(function() DS.set(a.player, { "Heroes", id }, 5); DS.set(a.player, "Hero", id); PS.refresh(a.player) end); E.asServer(CS.applyHero, a.player); E.run(2)
	local root, costume = a.root(), a.player.Character.Costume; root.Anchored = true
	local out, line, n = {}, {}, 0
	for _, mode in { "idle", "run" } do
		local speed = if mode == "run" then 28 else 0
		for _ = 1, 90 do root.AssemblyLinearVelocity = V3.new(0, 0, -speed); E.step(1 / 60) end
		out[mode] = {}
		for _, x in costume:GetDescendants() do local name = x:GetAttribute("Cloth"); if name then local w = x:FindFirstChildOfClass("Weld"); out[mode][name] = { w.C0:GetComponents() }; local d = x:GetAttribute("Rest"):Inverse() * w.C0; local _, ang = d:ToAxisAngle(); if mode == "run" then n += 1; table.insert(line, `{name} {math.floor(math.deg(ang) + 0.5)}`) end end end
	end
	all[id] = out; print(`{id}: {n}/{costume:GetAttribute("Cloths") or 0} món vải; góc khi chạy (độ): {table.concat(line, ", ")}`)
end
fs.writeFile("data/cloth.json", serde.encode("json", all)); process.exit(0)

local T = require("./common")
local E = T.E
local L = require("./layout")
local D = E.D
local U = {}
function U.client(name, opts)
	opts = opts or {}; opts.full = true
	local b = T.bot(name, opts)
	local ctx = E.clientCtx[b.player]
	E.follow = E.follow or b.player
	E.runScript(ctx, E.find("StarterPlayer.StarterPlayerScripts.Client.Main"))
	E.run(6)
	b.ctx = ctx
	E.follow = E.follow or b.player
	function b.mod(path) return E.require(ctx, E.find("StarterPlayer.StarterPlayerScripts.Client." .. path)) end
	function b.gui() return b.player:FindFirstChild("PlayerGui") end
	return b
end
function U.visible(p) local d = D[p]; while d do if d.props.Visible == false or d.props.Enabled == false then return false end; if d.class == "PlayerGui" then return true end; d = d.parent and D[d.parent] end; return false end
function U.buttons(root) local out = {}; for _, x in root:GetDescendants() do if E.isA(D[x].class, "GuiButton") and U.visible(x) then table.insert(out, x) end end; return out end
function U.click(p) if D[p] and not D[p].destroyed then local s = D[p].signals.Activated; if s then E.fire(s, nil) end end end
function U.label(p) for _, x in p:GetDescendants() do if D[x].class == "TextLabel" and D[x].props.Text and D[x].props.Text ~= "" then return D[x].props.Text end end; return "" end
return U

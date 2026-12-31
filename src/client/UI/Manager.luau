-- Quản lý ScreenGui, mở/đóng cửa sổ, tỉ lệ theo màn hình, parallax và làm mờ nền.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.Kit)
local Sound = require(script.Parent.Parent.Controllers.Sound)

local Manager = { Windows = {}, Current = nil :: any, Scale = 1, Touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled }
local new = Kit.new
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function screen(name: string, order: number, full: boolean?)
	local gui = new("ScreenGui", {
		Name = name, DisplayOrder = order, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = full == true, Parent = playerGui,
	})
	return gui
end

Manager.Hud = screen("Hud", 1)
Manager.Scene = screen("Scene", 3, true) -- màn hình riêng của một chế độ (AFK), nằm dưới các cửa sổ
Manager.Dim = screen("Dim", 4, true)
Manager.Main = screen("Windows", 5)
Manager.Top = screen("Top", 20, true)

local dim = new("Frame", { Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(10, 6, 30), Alpha = 1, Visible = false, Active = true, Parent = Manager.Dim })
local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

local scaled = {}
-- Gắn UIScale tự động: thiết kế trên khung 1280x720. boost: phóng to thêm trên điện thoại.
function Manager.autoScale(frame: GuiObject, min: number?, max: number?, boost: number?)
	local scale = new("UIScale", { Parent = frame })
	scaled[scale] = { min or 0.5, max or 1.35, if Manager.Touch then boost or 1 else 1 }
	scale.Scale = math.clamp(Manager.Scale * scaled[scale][3], scaled[scale][1], scaled[scale][2])
	return scale
end

-- Tỉ lệ lớn nhất để cửa sổ vẫn nằm gọn trong màn hình
local function fit(window): number
	local size = Manager.Main.AbsoluteSize
	if size.X < 10 then
		size = Workspace.CurrentCamera.ViewportSize
	end
	local room = math.min((size.X - 44) / window.Width, (size.Y - 24) / window.Height)
	return math.clamp(math.min(room, math.max(Manager.Scale, 0.95)), 0.35, 1.35)
end

local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	Manager.Scale = math.min(size.X / 1280, size.Y / 720)
	for scale, range in scaled do
		scale.Scale = math.clamp(Manager.Scale * range[3], range[1], range[2])
	end
	if Manager.Current then
		Manager.Current.Scale.Scale = fit(Manager.Current)
	end
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

function Manager.register(name: string, window, onOpen, onClose)
	window.OnOpen, window.OnClose = onOpen, onClose
	window.RequestClose = function()
		Manager.close()
	end
	Manager.Windows[name] = window
end

-- Nút chuyển nhanh giữa các cửa sổ cùng nhóm, nằm trên thanh tiêu đề. list: { { Tên, Chữ, Biểu tượng, Màu } }
function Manager.links(window, current: string, list)
	local width = 0
	for _, item in list do
		width += (item[5] or 104) + 6
	end
	local row = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -52, 0, 7), Size = UDim2.fromOffset(width, 36), Alpha = 1, ZIndex = 5, Parent = window.Root })
	Kit.list(row, "x", 6, Enum.HorizontalAlignment.Right)
	for i, item in list do
		local on = item[1] == current
		local button = Kit.button({
			Text = item[2], Pixel = item[3], PixelSize = 26, Left = true, Color = if on then item[4] else Kit.Colors.Base, Size = UDim2.fromOffset(item[5] or 104, 36), TextSize = 15, LayoutOrder = i, Parent = row,
			Callback = function()
				if not on then
					Manager.open(item[1])
				end
			end,
		})
		button.Label.TextColor3 = if on then Kit.Colors.Text else Kit.Colors.Muted
	end
end

function Manager.open(name: string, arg)
	local window = Manager.Windows[name]
	if not window then
		return
	end
	local swap = Manager.Current ~= nil
	if swap and Manager.Current ~= window then
		Manager.close(true)
	end
	Manager.Current = window
	window.IsOpen = true
	window.Root.Visible = true
	if window.Prepare then
		window.Prepare()
	end
	local target = fit(window)
	window.Lift = if swap then 0 else 70
	window.Scale.Scale = target * (if swap then 0.92 else 0.6)
	Kit.tween(window.Scale, if swap then 0.22 else 0.38, { Scale = target }, Enum.EasingStyle.Back)
	dim.Visible = true
	Kit.tween(dim, 0.2, { BackgroundTransparency = 0.45 })
	Kit.tween(blur, 0.25, { Size = 12 })
	Sound.play("open")
	if window.OnOpen then
		Kit.Fresh = true
		window.OnOpen(arg)
		Kit.Fresh = false
	end
end

function Manager.close(quick: boolean?)
	local window = Manager.Current
	if not window then
		return
	end
	Manager.Current = nil
	window.IsOpen = false
	if window.OnClose then
		window.OnClose()
	end
	if quick then
		window.Root.Visible = false
		return
	end
	Kit.tween(window.Scale, 0.16, { Scale = window.Scale.Scale * 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.15, function()
		if not window.IsOpen then
			window.Root.Visible = false
		end
	end)
	Kit.tween(dim, 0.18, { BackgroundTransparency = 1 })
	Kit.tween(blur, 0.2, { Size = 0 })
	task.delay(0.18, function()
		if not Manager.Current then
			dim.Visible = false
		end
	end)
end

function Manager.toggle(name: string, arg)
	if Manager.Current and Manager.Current == Manager.Windows[name] then
		Manager.close()
	else
		Manager.open(name, arg)
	end
end

function Manager.start()
	rescale()
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and Manager.Current then
			Manager.close()
		end
	end)
	-- Cửa sổ trượt lên khi mở và trôi nhẹ theo chuột; tiêu đề trôi nhanh hơn tạo chiều sâu
	local px, py = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		local window = Manager.Current
		if not window then
			return
		end
		if UserInputService.MouseEnabled then
			local mouse, size = UserInputService:GetMouseLocation(), Workspace.CurrentCamera.ViewportSize
			local k = math.min(1, dt * 7)
			px += (((mouse.X / size.X) - 0.5) * 2 - px) * k
			py += (((mouse.Y / size.Y) - 0.5) * 2 - py) * k
		end
		window.Lift *= math.max(0, 1 - dt * 12)
		window.Root.Position = UDim2.new(0.5, -px * 6, 0.5, 6 - py * 4 + window.Lift)
		window.Header.Position = UDim2.fromOffset(-px * 5, -py * 3)
	end)
end

return Manager

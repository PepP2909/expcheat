--==================================================================
--  expcheat  •  ROWORLD  (place 137151641329864)
--  Built for how RoWorld actually plays: LMB expands/attacks,
--  RMB radial menu, HUD build buttons. No aimbot/ESP needed.
--
--  RightShift = menu      F2 = set build point      End = unload
--==================================================================
if not game:IsLoaded() then game.Loaded:Wait() end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Lighting         = game:GetService("Lighting")
local HttpService      = game:GetService("HttpService")
local VIM              = game:GetService("VirtualInputManager")
local TeleportService  = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

if getgenv and getgenv().EXPCHEAT_UNLOAD then
	pcall(getgenv().EXPCHEAT_UNLOAD)
end

--==================================================================
--  CONFIG
--==================================================================
local Config = {
	Map   = { Fov = 70, Zoom = 1200, Fullbright = false, FreeCam = false, CamSpeed = 220 },
	Click = { Enabled = false, Key = Enum.KeyCode.F, CPS = 10, UseFixedPoint = false, Jitter = 3 },
	Build = { Auto = false, Keyword = "city", Interval = 3, CheckPrice = true },
	Misc  = { AntiAfk = false, Overlay = true, MenuKey = Enum.KeyCode.Home },
}

local State = {
	Connections = {},
	PlacePoint  = nil,
	BuildBtns   = {},
	CamOld      = nil,
	FreeCamConn = nil,
	ClickConn   = nil,
	AfkConn     = nil,
	LightingOld = nil,
}

local Theme = {
	Bg       = Color3.fromRGB(16, 18, 23),
	Panel    = Color3.fromRGB(23, 26, 33),
	Stroke   = Color3.fromRGB(43, 48, 60),
	Text     = Color3.fromRGB(235, 238, 245),
	Muted    = Color3.fromRGB(140, 148, 165),
	Accent   = Color3.fromRGB(0, 235, 160),
	Warn     = Color3.fromRGB(255, 170, 60),
	Font     = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local function track(conn) table.insert(State.Connections, conn) return conn end

--==================================================================
--  HELPERS
--==================================================================
local function create(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then o[k] = v end
	end
	if parent then o.Parent = parent end
	return o
end

local function corner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end

local function stroke(parent, color, thickness)
	return create("UIStroke", { Color = color or Theme.Stroke, Thickness = thickness or 1 }, parent)
end

local function notify(text)
	local gui = State.Gui
	if not gui then return end
	local box = create("TextLabel", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.965, 0),
		Size = UDim2.new(0, 260, 0, 30), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Accent,
		Font = Theme.Font, TextSize = 12, Text = text, BackgroundTransparency = 1, TextTransparency = 1,
		BorderSizePixel = 0, ZIndex = 60,
	})
	corner(box, 8)
	stroke(box, Theme.Accent)
	TweenService:Create(box, TweenInfo.new(0.15), { BackgroundTransparency = 0.1, TextTransparency = 0 }):Play()
	task.delay(1.8, function()
		TweenService:Create(box, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.delay(0.35, function() box:Destroy() end)
	end)
end

-- mouse position in real viewport space (includes the top inset)
local function viewportMouse()
	local loc = UserInputService:GetMouseLocation()
	return Vector2.new(loc.X, loc.Y + 36)
end

local function clickAt(x, y)
	local sent = pcall(function()
		VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
	end)
	task.wait(0.03)
	pcall(function()
		VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
	if not sent then
		pcall(function()
			mousemoveabs(x, y)
			mouse1click()
		end)
	end
end

local function clickInstance(gui)
	if not gui or not gui.Visible then return false end
	pcall(function()
		local center = gui.AbsolutePosition + gui.AbsoluteSize / 2
		local m = gui:FindFirstAncestorWhichIsA("GuiObject")
		while m do
			if not m.Visible then return end
			m = m:FindFirstAncestorWhichIsA("GuiObject")
		end
		clickAt(center.X, center.Y)
	end)
	return true
end

local function getCam()
	local cam = workspace.CurrentCamera
	if cam then Camera = cam end
	return Camera
end

-- "1.25M" / "125,000" / "4.2K" -> number
local function toNumber(s)
	if s == nil then return nil end
	s = tostring(s):gsub(",", ""):gsub("%s", "")
	local num, suf = s:match("([%d%.]+)([KkMmBb]?)")
	if not num then return nil end
	local n = tonumber(num)
	if not n then return nil end
	suf = (suf or ""):upper()
	if suf == "K" then n = n * 1e3
	elseif suf == "M" then n = n * 1e6
	elseif suf == "B" then n = n * 1e9
	end
	return math.floor(n)
end

local function shortNum(n)
	if n >= 1e9 then return ("%.2fB"):format(n / 1e9) end
	if n >= 1e6 then return ("%.2fM"):format(n / 1e6) end
	if n >= 1e3 then return ("%.1fK"):format(n / 1e3) end
	return tostring(n)
end

-- the game's own gold label, found once and reused
local goldRef, goldScanAt = nil, 0
local function findGoldLabel()
	if goldRef and goldRef.Parent then return goldRef end
	if os.clock() - goldScanAt < 5 then return nil end
	goldScanAt = os.clock()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(string.lower(d.Name), "gold") and toNumber(d.Text) then
			if not (State.Gui and d:IsDescendantOf(State.Gui)) then
				goldRef = d
				return d
			end
		end
	end
	return nil
end

local function readGold()
	local lbl = findGoldLabel()
	return lbl and toNumber(lbl.Text) or nil
end

--==================================================================
--  GUI SHELL
--==================================================================
local Gui = create("ScreenGui", {
	Name = "expcheat", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- gethui() is the only container this executor actually draws (verified by test)
local function parentGui()
	local placed = false
	if gethui then
		placed = pcall(function() Gui.Parent = gethui() end) and Gui.Parent ~= nil
	end
	if not placed then
		pcall(function() Gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
	end
	if not Gui.Parent then
		pcall(function() Gui.Parent = game:GetService("CoreGui") end)
	end
	print("[expcheat] gui parent = " .. tostring(Gui.Parent and Gui.Parent:GetFullName() or "none"))
end
parentGui()
State.Gui = Gui

-- if nothing laid out, fall back to PlayerGui
task.delay(1.5, function()
	if Gui.Parent and Gui.AbsoluteSize.Magnitude < 1 then
		pcall(function() Gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
		print("[expcheat] gui re-parented to PlayerGui, size was 0")
	end
end)

local hint = create("TextLabel", {
	Parent = Gui, Position = UDim2.new(0, 14, 1, -40), Size = UDim2.new(0, 420, 0, 20),
	BackgroundTransparency = 1, Font = Theme.Font, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Theme.Muted, Text = "expcheat/roworld  •  click ≡ menu  •  F2 build point  •  End unload",
})
task.delay(9, function()
	TweenService:Create(hint, TweenInfo.new(1), { TextTransparency = 1 }):Play()
end)

local Main = create("Frame", {
	Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 440, 0, 320), BackgroundColor3 = Theme.Bg, BorderSizePixel = 0,
	ClipsDescendants = true,
})
corner(Main, 10)
stroke(Main, Theme.Stroke)

local Header = create("Frame", {
	Parent = Main, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
})

-- live gold overlay (reads the game's own label)
local Overlay = create("Frame", {
	Parent = Gui, Position = UDim2.new(0, 12, 0, 74), Size = UDim2.new(0, 190, 0, 58),
	BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.35, BorderSizePixel = 0,
})
corner(Overlay, 8)
stroke(Overlay, Theme.Stroke)
local goldOut = create("TextLabel", {
	Parent = Overlay, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 20),
	BackgroundTransparency = 1, Font = Theme.FontBold, TextSize = 14, TextColor3 = Theme.Accent,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "gold:  -",
})
local statusOut = create("TextLabel", {
	Parent = Overlay, Position = UDim2.new(0, 10, 0, 30), Size = UDim2.new(1, -20, 0, 18),
	BackgroundTransparency = 1, Font = Theme.Font, TextSize = 11, TextColor3 = Theme.Muted,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "idle",
})
-- always-visible open button (works without a keyboard)
local OpenBtn = create("TextButton", {
	Parent = Gui, Position = UDim2.new(0, 12, 0, 14), Size = UDim2.new(0, 74, 0, 30),
	BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.1, BorderSizePixel = 0,
	Font = Theme.FontBold, TextSize = 15, TextColor3 = Theme.Bg, Text = "≡ menu", ZIndex = 40,
})
corner(OpenBtn, 8)
stroke(OpenBtn, Theme.Accent)
OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
create("TextLabel", {
	Parent = Header, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -110, 1, 0),
	BackgroundTransparency = 1, Font = Theme.FontBold, TextSize = 14, TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "expcheat  •  RoWorld",
})
create("TextLabel", {
	Parent = Header, Position = UDim2.new(1, -100, 0, 0), Size = UDim2.new(0, 88, 1, 0),
	BackgroundTransparency = 1, Font = Theme.Font, TextSize = 11, TextColor3 = Theme.Muted,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "menu / Home key",
})

local CloseBtn = create("TextButton", {
	Parent = Header, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6),
	Size = UDim2.new(0, 22, 0, 22), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
	Font = Theme.FontBold, TextSize = 16, TextColor3 = Theme.Text, Text = "×", ZIndex = 6,
})
corner(CloseBtn, 6)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

local TabBar = create("Frame", {
	Parent = Main, Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(0, 96, 1, -34),
	BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
})
local ContentScroll = create("ScrollingFrame", {
	Parent = Main, Position = UDim2.new(0, 96, 0, 34), Size = UDim2.new(1, -96, 1, -34),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
	ScrollBarImageColor3 = Theme.Stroke, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
})
create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, ContentScroll)

local Pages, TabBtn, currentPage = {}, {}, nil

local function switchPage(name)
	for n, page in pairs(Pages) do page.Visible = (n == name) end
	for n, btn in pairs(TabBtn) do
		btn.BackgroundColor3 = (n == name) and Theme.Bg or Theme.Panel
		btn.TextColor3      = (n == name) and Theme.Accent or Theme.Muted
	end
	currentPage = name
end

local function addPage(name)
	local page = create("Frame", {
		Parent = ContentScroll, Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y, Visible = false,
	})
	create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, page)
	Pages[name] = page

	local btn = create("TextButton", {
		Parent = TabBar, Position = UDim2.new(0, 6, 0, 8 + (#TabBtn) * 32), Size = UDim2.new(1, -12, 0, 26),
		BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		Font = Theme.Font, TextSize = 12, TextColor3 = Theme.Muted, Text = name, Name = name,
	})
	corner(btn, 6)
	TabBtn[name] = btn
	btn.MouseButton1Click:Connect(function() switchPage(name) end)
	if not currentPage then switchPage(name) end
	return page
end

--==================================================================
--  UI COMPONENTS
--==================================================================
local function spacer(page, h)
	return create("Frame", { Parent = page, Size = UDim2.new(1, 0, 0, h or 4), BackgroundTransparency = 1 })
end

local function section(page, title)
	return create("TextLabel", {
		Parent = page, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
		Font = Theme.FontBold, TextSize = 11, TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(title),
	})
end

local function note(page, text)
	return create("TextLabel", {
		Parent = page, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, TextWrapped = true, Font = Theme.Font, TextSize = 11,
		TextColor3 = Theme.Muted, TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left, Text = text,
	})
end

local function toggle(page, title, get, set)
	local row = create("Frame", {
		Parent = page, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.35, BorderSizePixel = 0,
	})
	corner(row, 6)
	create("TextLabel", {
		Parent = row, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1, Font = Theme.Font, TextSize = 12, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = title,
	})
	local box = create("Frame", {
		Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 34, 0, 16), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0,
	})
	corner(box, 8)
	local dot = create("Frame", {
		Parent = box, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.new(0, 12, 0, 12), BackgroundColor3 = Theme.Text, BorderSizePixel = 0,
	})
	corner(dot, 6)

	local function render()
		local on = get()
		TweenService:Create(box, TweenInfo.new(0.15), { BackgroundColor3 = on and Theme.Accent or Theme.Stroke }):Play()
		TweenService:Create(dot, TweenInfo.new(0.15), {
			Position = on and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
			BackgroundColor3 = on and Theme.Bg or Theme.Text,
		}):Play()
	end

	create("TextButton", {
		Parent = row, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 2,
	}).MouseButton1Click:Connect(function()
		set(not get())
		render()
	end)
	render()
	return spacer(page)
end

local function slider(page, title, min, max, decimals, get, set)
	local row = create("Frame", {
		Parent = page, Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.35, BorderSizePixel = 0,
	})
	corner(row, 6)
	create("TextLabel", {
		Parent = row, Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(1, -60, 0, 16),
		BackgroundTransparency = 1, Font = Theme.Font, TextSize = 12, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = title,
	})
	local valueLabel = create("TextLabel", {
		Parent = row, Position = UDim2.new(1, -60, 0, 5), Size = UDim2.new(0, 50, 0, 16),
		BackgroundTransparency = 1, Font = Theme.FontBold, TextSize = 12, TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local bar = create("Frame", {
		Parent = row, Position = UDim2.new(0, 10, 0, 29), Size = UDim2.new(1, -20, 0, 4),
		BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0,
	})
	corner(bar, 2)
	local fill = create("Frame", {
		Parent = bar, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
	})
	corner(fill, 2)

	local function paint()
		fill.Size = UDim2.new((get() - min) / (max - min), 0, 1, 0)
		valueLabel.Text = string.format("%." .. tostring(decimals) .. "f", get())
	end

	local dragging = false
	create("TextButton", {
		Parent = row, Position = UDim2.new(0, 0, 0, 18), Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1, Text = "", ZIndex = 2,
	}).MouseButton1Down:Connect(function() dragging = true end)
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end))
	track(UserInputService.InputChanged:Connect(function(i)
		if not dragging or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local alpha = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local mult = 10 ^ decimals
		set(math.floor((min + (max - min) * alpha) * mult + 0.5) / mult)
		paint()
	end))
	paint()
	return spacer(page)
end

local function button(page, text, callback, color)
	local row = create("TextButton", {
		Parent = page, Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.35, BorderSizePixel = 0, Font = Theme.Font, TextSize = 12,
		TextColor3 = color or Theme.Text, Text = text,
	})
	corner(row, 6)
	row.MouseButton1Click:Connect(callback)
	spacer(page)
	return row
end

--==================================================================
--  HUD DISCOVERY (the game's own buttons)
--==================================================================
local KEYWORDS = { "city", "factory", "port", "defense", "post", "silo", "sam", "warship", "missile", "boat", "nuke" }

local function visibleChain(gui)
	local m = gui
	while m do
		if not m.Visible then return false end
		m = m:FindFirstAncestorWhichIsA("GuiObject")
	end
	return true
end

local function scanHud()
	State.BuildBtns = {}
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextButton") and d.Visible and visibleChain(d) and d.AbsoluteSize.Magnitude > 1
			and not (State.Gui and d:IsDescendantOf(State.Gui)) then
			local txt = string.lower(d.Text or "")
			if #txt > 0 and #txt < 40 then
				for _, kw in ipairs(KEYWORDS) do
					if string.find(txt, kw, 1, true) then
						table.insert(State.BuildBtns, { button = d, text = d.Text })
						break
					end
				end
			end
		end
	end
end
track(task.spawn(function()
	while Gui.Parent do
		pcall(scanHud)
		task.wait(2)
	end
end))

local function findBuildButton(keyword)
	keyword = string.lower(keyword)
	local exact, loose
	for _, e in ipairs(State.BuildBtns) do
		local txt = string.lower(e.text)
		if string.find(txt, keyword, 1, true) then
			if txt:sub(1, #keyword) == keyword then
				exact = exact or e
			else
				loose = loose or e
			end
		end
	end
	return exact or loose
end

local function placePointOrMouse()
	if State.PlacePoint then return State.PlacePoint.X, State.PlacePoint.Y end
	local p = viewportMouse()
	return p.X, p.Y
end

local function buildOnce(keyword)
	local entry = findBuildButton(keyword)
	if not entry then return false, "button not found" end
	if Config.Build.CheckPrice then
		local price = toNumber(entry.text)
		local gold = readGold()
		if price and gold and gold < price then
			return false, ("needs %d gold"):format(price)
		end
	end
	local center = entry.button.AbsolutePosition + entry.button.AbsoluteSize / 2
	clickAt(center.X, center.Y)
	task.wait(0.18)
	local x, y = placePointOrMouse()
	clickAt(x, y)
	return true
end

--==================================================================
--  CAMERA / VISION
--==================================================================
local function setFullbright(on)
	Config.Map.Fullbright = on
	if on then
		if not State.LightingOld then
			State.LightingOld = {
				Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
				Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
				FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
			}
		end
		Lighting.Brightness = 3
		Lighting.ClockTime = 13.5
		Lighting.Ambient = Color3.fromRGB(170, 170, 170)
		Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
		Lighting.FogStart = 0
		Lighting.FogEnd = 1000000
	elseif State.LightingOld then
		for k, v in pairs(State.LightingOld) do pcall(function() Lighting[k] = v end) end
		State.LightingOld = nil
	end
end

local function setFreeCam(on)
	Config.Map.FreeCam = on
	if State.FreeCamConn then State.FreeCamConn:Disconnect() State.FreeCamConn = nil end
	if not on then
		pcall(function()
			getCam().CameraType = State.CamOld or Enum.CameraType.Custom
		end)
		return
	end
	local cam = getCam()
	State.CamOld = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	State.FreeCamConn = RunService.RenderStepped:Connect(function(dt)
		local c = getCam()
		local dir = Vector3.new(
			(UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0),
			0,
			(UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		)
		if dir.Magnitude > 0 then
			local flat = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z))
			local pos = flat.Position + (flat.RightVector * dir.X - flat.LookVector * dir.Z) * Config.Map.CamSpeed * dt
			c.CFrame = CFrame.lookAt(pos, pos + flat.LookVector)
		end
	end)
end

local function setZoom(dist)
	Config.Map.Zoom = dist
	pcall(function() LocalPlayer.CameraMaxZoomDistance = dist end)
end

local function applyZoomOut()
	setZoom(Config.Map.Zoom)
	local p = viewportMouse()
	for _ = 1, 25 do
		pcall(function() VIM:SendMouseWheelEvent(p.X, p.Y, 0, -1) end)
		task.wait(0.01)
	end
end

local function setFov(fov)
	Config.Map.Fov = fov
	pcall(function() getCam().FieldOfView = fov end)
end

--==================================================================
--  CLICKER
--==================================================================
local function stopClicker()
	Config.Click.Enabled = false
	State.ClickToken = nil
	State.ClickConn = nil
end

local function startClicker()
	Config.Click.Enabled = true
	local token = {}
	State.ClickToken = token
	State.ClickConn = task.spawn(function()
		while Config.Click.Enabled and State.ClickToken == token do
			local x, y
			if Config.Click.UseFixedPoint and State.PlacePoint then
				x, y = State.PlacePoint.X, State.PlacePoint.Y
			else
				local p = viewportMouse()
				x, y = p.X, p.Y
			end
			local j = Config.Click.Jitter
			if j > 0 then
				x = x + math.random(-j, j)
				y = y + math.random(-j, j)
			end
			clickAt(x, y)
			task.wait(math.max(1 / math.max(Config.Click.CPS, 1), 0.02) * (0.85 + math.random() * 0.3))
		end
	end)
end

--==================================================================
--  SERVER / ANTI-KICK
--==================================================================
local function setAntiAfk(on)
	Config.Misc.AntiAfk = on
	if State.AfkConn then State.AfkConn:Disconnect() State.AfkConn = nil end
	if not on then return end
	State.AfkConn = LocalPlayer.Idled:Connect(function()
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end)
end

local function hopServer()
	local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"):format(game.PlaceId)
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if not ok then return notify("Server list failed") end
	local okDecode, data = pcall(function() return HttpService:JSONDecode(body) end)
	if not okDecode or not data or not data.data then return notify("Server list unreadable") end

	local best
	for _, s in ipairs(data.data) do
		if s.id ~= game.JobId and (s.playing or 99) < (best and best.playing or 99) then best = s end
	end
	if not best then return notify("No other server found") end
	notify("Hopping to a " .. tostring(best.playing) .. "-player server")
	task.delay(0.5, function()
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, LocalPlayer)
		end)
	end)
end

--==================================================================
--  PAGES
--==================================================================
local pBuild = addPage("Build")
local pClick = addPage("Clicker")
local pMap   = addPage("Camera")
local pSrv   = addPage("Server")
local pMoney = addPage("Money")
local pDbg   = addPage("HUD")

-- Build ------------------------------------------------------------
section(pBuild, "Auto build")
note(pBuild, "Sets a build point, then clicks the game's own build button and that point on a loop. Set the point on land you own.")
toggle(pBuild, "Enable auto build", function() return Config.Build.Auto end, function(v)
	Config.Build.Auto = v
	if v and not State.PlacePoint then notify("Tip: press F2 on your land first") end
end)
button(pBuild, "Set build point to mouse (F2)", function()
	State.PlacePoint = viewportMouse()
	notify("Build point set")
end)
button(pBuild, "Clear build point (use cursor)", function()
	State.PlacePoint = nil
	notify("Build point cleared")
end)
slider(pBuild, "Loop interval (s)", 1, 20, 0, function() return Config.Build.Interval end, function(v)
	Config.Build.Interval = v
end)
toggle(pBuild, "Only buy when affordable", function() return Config.Build.CheckPrice end, function(v)
	Config.Build.CheckPrice = v
end)

section(pBuild, "What to build")
local buildTypes = { "city", "factory", "port", "defense", "silo", "sam", "warship" }
local typeBtns = {}
local function paintTypes()
	for kw, btn in pairs(typeBtns) do
		local on = (Config.Build.Keyword == kw)
		btn.Text = (on and "•  " or "    ") .. kw
		btn.TextColor3 = on and Theme.Accent or Theme.Text
	end
end
for _, kw in ipairs(buildTypes) do
	local btn = button(pBuild, "    " .. kw, function()
		Config.Build.Keyword = kw
		paintTypes()
		notify("Auto build: " .. kw)
	end)
	btn.TextXAlignment = Enum.TextXAlignment.Left
	typeBtns[kw] = btn
end
paintTypes()
button(pBuild, "Build one now", function()
	local ok, err = buildOnce(Config.Build.Keyword)
	if not ok then notify("Build failed: " .. tostring(err)) end
end)
note(pBuild, "Tip: post is the cheap border building, so use 'defense' for borders and 'city' for troop cap.")

-- Clicker ----------------------------------------------------------
section(pClick, "Auto clicker")
note(pClick, "Spams left clicks so expansion and attacks go out far faster than you can tap. Cursor mode clicks wherever the mouse is.")
toggle(pClick, "Enable clicker", function() return Config.Click.Enabled end, function(v)
	if v then startClicker() else stopClicker() end
end)
slider(pClick, "Clicks per second", 1, 40, 0, function() return Config.Click.CPS end, function(v) Config.Click.CPS = v end)
slider(pClick, "Aim jitter (px)", 0, 40, 0, function() return Config.Click.Jitter end, function(v) Config.Click.Jitter = v end)
toggle(pClick, "Always click the build point", function() return Config.Click.UseFixedPoint end, function(v)
	Config.Click.UseFixedPoint = v
end)

-- Camera -----------------------------------------------------------
section(pMap, "Camera")
slider(pMap, "Max zoom out", 100, 10000, 0, function() return Config.Map.Zoom end, function(v) setZoom(v) end)
button(pMap, "Apply max zoom", applyZoomOut)
slider(pMap, "Field of view", 30, 120, 0, function() return Config.Map.Fov end, function(v) setFov(v) end)
toggle(pMap, "Free camera (WASD pan)", function() return Config.Map.FreeCam end, function(v) setFreeCam(v) end)
slider(pMap, "Free camera speed", 50, 800, 0, function() return Config.Map.CamSpeed end, function(v) Config.Map.CamSpeed = v end)
section(pMap, "Vision")
toggle(pMap, "Fullbright + no fog", function() return Config.Map.Fullbright end, function(v) setFullbright(v) end)

-- Server -----------------------------------------------------------
section(pSrv, "Server")
toggle(pSrv, "Anti kick (stay idle)", function() return Config.Misc.AntiAfk end, function(v) setAntiAfk(v) end)
button(pSrv, "Hop to emptiest server", hopServer)
button(pSrv, "Rejoin this server", function()
	pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
end)
button(pSrv, "Copy JobId", function()
	pcall(function() setclipboard(game.JobId) end)
	notify("JobId copied")
end)

section(pSrv, "Script")
local menuKeyBtn = button(pSrv, "Menu key:  " .. Config.Misc.MenuKey.Name, function() end)
do
	local listening = false
	menuKeyBtn.MouseButton1Click:Connect(function()
		if listening then return end
		listening = true
		menuKeyBtn.Text = "Press any key..."
		local conn
		conn = UserInputService.InputBegan:Connect(function(input, gpe)
			if gpe or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			Config.Misc.MenuKey = input.KeyCode
			menuKeyBtn.Text = "Menu key:  " .. input.KeyCode.Name
			listening = false
			conn:Disconnect()
		end)
	end)
end
button(pSrv, "Unload cheat", function()
	if getgenv and getgenv().EXPCHEAT_UNLOAD then getgenv().EXPCHEAT_UNLOAD() end
end, Theme.Muted)

-- Money -----------------------------------------------------------
section(pMoney, "Gold")
note(pMoney, "Gold lives on the server, so this edits the client copy. In Solo mode it usually sticks and lets you build; in public PvP the HUD often snaps back. Lock keeps pushing the value if the game overwrites it.")

local goldFound = {}
local goldOrig = {}
local goldList, goldLabel
local goldSelected = nil

local function goldPath(v)
	local ok, full = pcall(function() return v:GetFullName() end)
	full = ok and full or v.Name
	if #full > 55 then full = "…" .. full:sub(-54) end
	return full
end

local function renderGold()
	for _, c in ipairs(goldList:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	if #goldFound == 0 then
		create("TextLabel", {
			Parent = goldList, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
			Font = Theme.Font, TextSize = 11, TextColor3 = Theme.Muted,
			Text = "  nothing found - try 'scan everything'",
		})
		return
	end
	for i, v in ipairs(goldFound) do
		local row = create("TextButton", {
			Parent = goldList, Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.45, BorderSizePixel = 0, Font = Theme.Font, TextSize = 11,
			TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i,
			Text = ("  %s = %s   %s"):format(tostring(v.Value), v.Name, goldPath(v)),
		})
		if goldSelected == v then
			row.BackgroundColor3 = Theme.Accent
			row.TextColor3 = Theme.Bg
		end
		row.MouseButton1Click:Connect(function()
			goldSelected = v
			goldLabel.Text = ("%s = %s"):format(v.Name, tostring(v.Value))
			renderGold()
		end)
	end
end

goldLabel = create("TextLabel", {
	Parent = pMoney, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = Theme.FontBold,
	TextSize = 12, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, Text = "no value selected",
})

goldList = create("ScrollingFrame", {
	Parent = pMoney, Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = Theme.Panel,
	BackgroundTransparency = 0.55, BorderSizePixel = 0, ScrollBarThickness = 2,
	ScrollBarImageColor3 = Theme.Stroke, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
corner(goldList, 6)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, goldList)
create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, goldList)

local goldAll = true
local function scanGold(everything)
	goldFound, goldSelected = {}, nil
	local seen = {}
	local roots = { LocalPlayer, LocalPlayer:FindFirstChild("PlayerGui"), game:GetService("ReplicatedStorage"), workspace }
	for _, root in ipairs(roots) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("IntValue") or d:IsA("NumberValue")) and not seen[d] then
					seen[d] = true
					local nm = string.lower(d.Name)
					if everything or nm:find("gold") or nm:find("money") or nm:find("cash")
						or nm:find("coin") or nm:find("balance") or nm:find("treasury") or nm:find("bank") then
						table.insert(goldFound, d)
						goldOrig[d] = tonumber(d.Value) or 0
						if #goldFound >= 80 then break end
					end
				end
			end
		end
	end
	goldLabel.Text = ("%d value(s) found"):format(#goldFound)
	renderGold()
end

local function goldTargets()
	if goldSelected then return { goldSelected } end
	if goldAll then return goldFound end
	return {}
end

local function applyGold(fn)
	local list = goldTargets()
	if #list == 0 then return notify("Select a value or enable 'apply to all'") end
	local last
	for _, v in ipairs(list) do
		local ok, err = pcall(function()
			local nv = fn(tonumber(v.Value) or 0)
			v.Value = nv
			last = nv
		end)
		if not ok then return notify("Write failed: " .. tostring(err)) end
	end
	State.GoldTarget = last
	goldLabel.Text = "target = " .. tostring(last)
	renderGold()
end

button(pMoney, "Scan gold values", function() scanGold(false) end)
button(pMoney, "Scan everything numeric", function() scanGold(true) end)
button(pMoney, "+ 100,000", function() applyGold(function(v) return v + 100000 end) end)
button(pMoney, "x 10", function() applyGold(function(v) return v * 10 end) end)
button(pMoney, "Set 1,000,000", function() applyGold(function() return 1000000 end) end)
button(pMoney, "Set 1,000,000,000", function() applyGold(function() return 1000000000 end) end)
toggle(pMoney, "Apply to every found value", function() return goldAll end, function(v) goldAll = v end)
button(pMoney, "Restore original values", function()
	local list = goldTargets()
	if #list == 0 then return notify("Nothing to restore") end
	for _, v in ipairs(list) do
		if goldOrig[v] then pcall(function() v.Value = goldOrig[v] end) end
	end
	State.GoldTarget = nil
	renderGold()
	notify("Originals restored")
end)
toggle(pMoney, "Lock (re-apply to selected)", function() return State.GoldLock end, function(v)
	State.GoldLock = v
	if v and not goldSelected then notify("Pick a value first") end
end)

-- HUD --------------------------------------------------------------
section(pDbg, "Detected game buttons")
note(pDbg, "What the script found in the game UI. If a build keyword is missing here, tell me the exact button text.")
local listBox = create("ScrollingFrame", {
	Parent = pDbg, Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = Theme.Panel,
	BackgroundTransparency = 0.55, BorderSizePixel = 0, ScrollBarThickness = 2,
	ScrollBarImageColor3 = Theme.Stroke, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
corner(listBox, 6)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, listBox)
create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, listBox)

local function refreshList()
	for _, c in ipairs(listBox:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	if #State.BuildBtns == 0 then
		create("TextLabel", {
			Parent = listBox, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
			Font = Theme.Font, TextSize = 11, TextColor3 = Theme.Muted, Text = "nothing detected yet",
		})
		return
	end
	for i, e in ipairs(State.BuildBtns) do
		create("TextButton", {
			Parent = listBox, Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.4, BorderSizePixel = 0, Font = Theme.Font, TextSize = 11,
			TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i,
			Text = "  " .. e.text,
		}).MouseButton1Click:Connect(function()
			clickInstance(e.button)
		end)
	end
end
button(pDbg, "Refresh list", refreshList)
button(pDbg, "Print list to console", function()
	refreshList()
	for _, e in ipairs(State.BuildBtns) do print("[expcheat/hud]", e.text) end
end)
button(pDbg, "Copy list", function()
	refreshList()
	local lines = {}
	for _, e in ipairs(State.BuildBtns) do table.insert(lines, e.text) end
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	notify("HUD list copied")
end)

toggle(pDbg, "Show gold overlay", function() return Config.Misc.Overlay end, function(v)
	Config.Misc.Overlay = v
end)

section(pDbg, "Probe")
note(pDbg, "Collects the live game's buttons, remotes and gold values into one report. Run it, then paste the clipboard (or the F9 console) to me.")
button(pDbg, "Run probe + copy report", function()
	local out = {}
	local function w(s) table.insert(out, s) end
	local function vchain(g)
		local m = g
		while m do
			if not m.Visible then return false end
			m = m:FindFirstAncestorWhichIsA("GuiObject")
		end
		return true
	end

	w("=== expcheat probe ===")
	w("place: " .. tostring(game.PlaceId) .. "  job: " .. tostring(game.JobId))
	w("players: " .. tostring(#Players:GetPlayers()))

	w("-- visible gui buttons --")
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextButton") and d.Visible and vchain(d) and not (State.Gui and d:IsDescendantOf(State.Gui)) then
				local t = (d.Text or ""):gsub("%s+", " ")
				if #t > 0 and #t < 50 then w("  [btn] " .. t) end
			end
		end
	end

	w("-- remotes --")
	local rs = game:GetService("ReplicatedStorage")
	for _, d in ipairs(rs:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
			w("  [remote] " .. d:GetFullName())
		end
	end

	w("-- numeric values --")
	local seen = 0
	for _, root in ipairs({ LocalPlayer, pg, rs, workspace }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("IntValue") or d:IsA("NumberValue")) and seen < 200 then
					seen = seen + 1
					w(("  [num] %s = %s  (%s)"):format(d.Name, tostring(d.Value), d:GetFullName():sub(1, 70)))
				end
			end
		end
	end

	local report = table.concat(out, "\n")
	pcall(function() setclipboard(report) end)
	for _, line in ipairs(out) do print(line) end
	notify("Probe copied (" .. #out .. " lines)")
end)

task.spawn(function()
	while Gui.Parent do
		if State.GoldLock and State.GoldTarget and goldSelected then
			pcall(function() goldSelected.Value = State.GoldTarget end)
		end
		task.wait(0.25)
	end
end)

task.spawn(function()
	while Gui.Parent do
		Overlay.Visible = Config.Misc.Overlay
		if Config.Misc.Overlay then
			local g = readGold()
			goldOut.Text = "gold:  " .. (g and shortNum(g) or "-")
			goldOut.TextColor3 = g and Theme.Accent or Theme.Muted
		end
		task.wait(0.5)
	end
end)

local autoBuildConn = task.spawn(function()
	while Gui.Parent do
		if Config.Build.Auto then
			local ok, err = buildOnce(Config.Build.Keyword)
			statusOut.Text = ok and ("built " .. Config.Build.Keyword) or ("skip: " .. tostring(err))
			statusOut.TextColor3 = ok and Theme.Accent or Theme.Warn
			task.wait(math.max(Config.Build.Interval, 1))
		else
			statusOut.Text = "auto build off"
			statusOut.TextColor3 = Theme.Muted
			task.wait(0.5)
		end
	end
end)

--==================================================================
--  DRAG + KEYS
--==================================================================
do
	local dragging, dragStart, startPos = false, nil, nil
	create("TextButton", {
		Parent = Header, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 1,
	}).MouseButton1Down:Connect(function()
		dragging = true
		dragStart = viewportMouse()
		startPos = Main.Position
	end)
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end))
	track(UserInputService.InputChanged:Connect(function(i)
		if not dragging or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local delta = viewportMouse() - dragStart
		Main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end))
end

track(UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Config.Misc.MenuKey or input.KeyCode == Enum.KeyCode.Insert
		or input.KeyCode == Enum.KeyCode.Home or input.KeyCode == Enum.KeyCode.M
		or input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.F1 then
		Main.Visible = not Main.Visible
	elseif input.KeyCode == Enum.KeyCode.F2 then
		State.PlacePoint = viewportMouse()
		notify("Build point set")
	elseif input.KeyCode == Enum.KeyCode.End then
		if getgenv and getgenv().EXPCHEAT_UNLOAD then getgenv().EXPCHEAT_UNLOAD() end
	elseif input.KeyCode == Config.Click.Key then
		if Config.Click.Enabled then stopClicker() else startClicker() end
	end
end))

--==================================================================
--  START + UNLOAD
--==================================================================
setZoom(Config.Map.Zoom)
State.ZoomOld = LocalPlayer.CameraMaxZoomDistance
State.FovOld = getCam().FieldOfView
pcall(function() LocalPlayer.CameraMinZoomDistance = 8 end)
refreshList()

local function unload()
	for _, c in ipairs(State.Connections) do pcall(function() c:Disconnect() end) end
	State.Connections = {}
	stopClicker()
	if State.FreeCamConn then pcall(function() State.FreeCamConn:Disconnect() end) end
	if State.AfkConn then pcall(function() State.AfkConn:Disconnect() end) end
	setFullbright(false)
	pcall(function() getCam().CameraType = State.CamOld or Enum.CameraType.Custom end)
	pcall(function()
		LocalPlayer.CameraMaxZoomDistance = State.ZoomOld or 400
		getCam().FieldOfView = State.FovOld or 70
	end)
	if getgenv then getgenv().EXPCHEAT_UNLOAD = nil end
	pcall(function() Gui:Destroy() end)
end
if getgenv then getgenv().EXPCHEAT_UNLOAD = unload end

notify("expcheat/roworld loaded")
print("[expcheat/roworld] loaded - Insert menu, F2 build point, End unload")

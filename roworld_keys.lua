--==================================================================
--  expcheat  •  ROWORLD  •  keybind build (no GUI needed)
--  Insert  = auto build on/off      F2 = set build point
--  F3      = cycle build type       F4 = auto clicker on/off
--  F5      = fullbright             F6 = free camera
--  F7      = report gold + state    End = unload
--==================================================================
if not game:IsLoaded() then game.Loaded:Wait() end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local StarterGui       = game:GetService("StarterGui")
local VIM              = game:GetService("VirtualInputManager")
local TeleportService  = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

if getgenv and getgenv().EXPCHEAT_UNLOAD then pcall(getgenv().EXPCHEAT_UNLOAD) end

local State = {
	Auto       = false,
	Keyword    = "city",
	Interval   = 3,
	CheckPrice = true,
	Clicker    = false,
	CPS        = 10,
	PlacePoint = nil,
	Fullbright = false,
	FreeCam    = false,
	Conn       = {},
	ClickToken = nil,
	FreeCamConn = nil,
	LightOld   = nil,
	Busy       = false,
}

local TYPES = { "city", "factory", "defense", "port" }

--==================================================================
--  FEEDBACK (chat + toast, both optional)
--==================================================================
local function say(msg)
	print("[expcheat] " .. msg)
	pcall(function()
		StarterGui:SetCore("ChatMakeSystemMessage", {
			Text = "[expcheat] " .. msg,
			Color = Color3.fromRGB(0, 235, 160),
			Font = Enum.Font.SourceSansBold,
			FontSize = 18,
		})
	end)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "expcheat", Text = msg, Duration = 2 })
	end)
end

local function track(c) table.insert(State.Conn, c) return c end

local function viewportMouse()
	local loc = UserInputService:GetMouseLocation()
	return Vector2.new(loc.X, loc.Y + 36)
end

local function clickAt(x, y)
	local sent = pcall(function() VIM:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
	task.wait(0.03)
	pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
	if not sent then
		pcall(function() mousemoveabs(x, y) mouse1click() end)
	end
end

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

--==================================================================
--  GAME READING
--==================================================================
local goldRef, goldAt = nil, 0
local function findGoldLabel()
	if goldRef and goldRef.Parent then return goldRef end
	if os.clock() - goldAt < 5 then return nil end
	goldAt = os.clock()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(string.lower(d.Name), "gold") and toNumber(d.Text) then
			goldRef = d
			return d
		end
	end
	return nil
end

local function readGold()
	local l = findGoldLabel()
	return l and toNumber(l.Text)
end

local KEYWORDS = { "city", "factory", "port", "defense", "post", "silo", "sam", "warship" }
local function findBuildButton(keyword)
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end
	keyword = string.lower(keyword)
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextButton") and d.Visible and d.AbsoluteSize.Magnitude > 1 then
			if string.find(string.lower(d.Text or ""), keyword, 1, true) then return d end
		end
	end
	return nil
end

--==================================================================
--  ACTIONS
--==================================================================
local function buildOnce()
	if State.Busy then return false, "busy" end
	State.Busy = true
	local btn = findBuildButton(State.Keyword)
	if not btn then State.Busy = false return false, "button not found" end
	if State.CheckPrice then
		local price = toNumber(btn.Text)
		local gold = readGold()
		if price and gold and gold < price then
			State.Busy = false
			return false, (price > 1e6 and ("needs %.1fM"):format(price / 1e6) or ("needs %d"):format(price))
		end
	end
	local c = btn.AbsolutePosition + btn.AbsoluteSize / 2
	clickAt(c.X, c.Y)
	task.wait(0.18)
	local x, y
	if State.PlacePoint then
		x, y = State.PlacePoint.X, State.PlacePoint.Y
	else
		local p = viewportMouse()
		x, y = p.X, p.Y
	end
	clickAt(x, y)
	State.Busy = false
	return true
end

local function startClicker()
	State.Clicker = true
	local token = {}
	State.ClickToken = token
	task.spawn(function()
		while State.Clicker and State.ClickToken == token do
			local x, y
			if State.PlacePoint then
				x, y = State.PlacePoint.X, State.PlacePoint.Y
			else
				local p = viewportMouse()
				x, y = p.X, p.Y
			end
			clickAt(x + math.random(-2, 2), y + math.random(-2, 2))
			task.wait(math.max(1 / State.CPS, 0.02))
		end
	end)
	say("clicker ON at " .. State.CPS .. " cps")
end

local function stopClicker()
	State.Clicker = false
	State.ClickToken = nil
	say("clicker OFF")
end

local function setFullbright(on)
	State.Fullbright = on
	if on then
		if not State.LightOld then
			State.LightOld = {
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
	elseif State.LightOld then
		for k, v in pairs(State.LightOld) do pcall(function() Lighting[k] = v end) end
		State.LightOld = nil
	end
end

local function setFreeCam(on)
	State.FreeCam = on
	if State.FreeCamConn then State.FreeCamConn:Disconnect() State.FreeCamConn = nil end
	local cam = workspace.CurrentCamera
	if not on then
		pcall(function() cam.CameraType = Enum.CameraType.Custom end)
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	State.FreeCamConn = RunService.RenderStepped:Connect(function(dt)
		local c = workspace.CurrentCamera
		local dir = Vector3.new(
			(UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0),
			0,
			(UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		)
		if dir.Magnitude > 0 then
			local flat = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z))
			local pos = flat.Position + (flat.RightVector * dir.X - flat.LookVector * dir.Z) * 250 * dt
			c.CFrame = CFrame.lookAt(pos, pos + flat.LookVector)
		end
	end)
end

--==================================================================
--  AUTO BUILD LOOP
--==================================================================
task.spawn(function()
	while true do
		if State.Auto then
			local ok, err = buildOnce()
			if not ok and err ~= "busy" then say("skip: " .. tostring(err)) end
			task.wait(State.Interval)
		else
			task.wait(0.4)
		end
	end
end)

--==================================================================
--  KEYS
--==================================================================
track(UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.Insert then
		State.Auto = not State.Auto
		if State.Auto then
			say("auto build ON [" .. State.Keyword .. "] every " .. State.Interval .. "s" .. (State.PlacePoint and "" or " (cursor)"))
		else
			say("auto build OFF")
		end
	elseif k == Enum.KeyCode.F2 then
		State.PlacePoint = viewportMouse()
		say("build point set")
	elseif k == Enum.KeyCode.F3 then
		if not table.find(TYPES, State.Keyword) then State.Keyword = TYPES[1] end
		for i, t in ipairs(TYPES) do
			if t == State.Keyword then
				State.Keyword = TYPES[(i % #TYPES) + 1]
				break
			end
		end
		say("build type: " .. State.Keyword)
	elseif k == Enum.KeyCode.F4 then
		if State.Clicker then stopClicker() else startClicker() end
	elseif k == Enum.KeyCode.F5 then
		setFullbright(not State.Fullbright)
		say("fullbright " .. (State.Fullbright and "ON" or "OFF"))
	elseif k == Enum.KeyCode.F6 then
		setFreeCam(not State.FreeCam)
		say("freecam " .. (State.FreeCam and "ON" or "OFF"))
	elseif k == Enum.KeyCode.F7 then
		local g = readGold()
		say(("gold %s | type %s | auto %s | point %s"):format(
			g and shortNum(g) or "?",
			State.Keyword,
			State.Auto and "ON" or "OFF",
			State.PlacePoint and "set" or "cursor"
		))
	elseif k == Enum.KeyCode.End then
		if getgenv and getgenv().EXPCHEAT_UNLOAD then getgenv().EXPCHEAT_UNLOAD() end
	end
end))

track(LocalPlayer.Idled:Connect(function()
	pcall(function()
		local vu = game:GetService("VirtualUser")
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
	end)
end))

--==================================================================
--  UNLOAD
--==================================================================
local function unload()
	for _, c in ipairs(State.Conn) do pcall(function() c:Disconnect() end) end
	State.Conn = {}
	State.Auto = false
	State.Clicker = false
	State.ClickToken = nil
	if State.FreeCamConn then pcall(function() State.FreeCamConn:Disconnect() end) end
	setFullbright(false)
	pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end)
	if getgenv then getgenv().EXPCHEAT_UNLOAD = nil end
	say("unloaded")
end
if getgenv then getgenv().EXPCHEAT_UNLOAD = unload end

say("loaded - Insert auto build | F2 point | F3 type | F4 clicker | F7 report | End unload")

-- expcheat diagnostic - paste directly, no loader needed
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local LP = Players.LocalPlayer

local lines = {}
local function log(s)
	table.insert(lines, tostring(s))
	print("[probe] " .. tostring(s))
end

local gui = Instance.new("ScreenGui")
gui.Name = "expcheat_probe"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9999
local coreOk = pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then
	gui.Parent = LP:WaitForChild("PlayerGui")
	log("CoreGui blocked -> fell back to PlayerGui")
end

local box = Instance.new("TextLabel")
box.Parent = gui
box.Position = UDim2.new(0, 16, 0, 90)
box.Size = UDim2.new(0, 460, 0, 260)
box.BackgroundColor3 = Color3.new(0, 0, 0)
box.BackgroundTransparency = 0.25
box.TextColor3 = Color3.new(0, 1, 0.6)
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.Font = Enum.Font.Code
box.TextSize = 12
box.TextWrapped = true
box.Text = "expcheat diagnostic running...\n"

local function show()
	box.Text = table.concat(lines, "\n")
end

log("script executed OK")
log("executor: " .. tostring((pcall(function() return identifyexecutor() end) and identifyexecutor()) or "unknown"))
log("drawing api: " .. tostring(pcall(function() return Drawing.new("Square") end)))
log("coregui gui parent ok: " .. tostring(coreOk))

local pg = LP:FindFirstChild("PlayerGui")
local buttons = 0
if pg then
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextButton") and d.Visible then buttons = buttons + 1 end
	end
end
log("visible TextButtons in PlayerGui: " .. buttons)
show()

task.spawn(function()
	task.wait(3)
	local center = Vector2.new(workspace.CurrentCamera.ViewportSize.X / 2, workspace.CurrentCamera.ViewportSize.Y / 2)
	log("--- click test ---")
	local okDown = pcall(function() VIM:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 1) end)
	log("SendMouseButtonEvent down: " .. tostring(okDown))
	task.wait(0.1)
	local okUp = pcall(function() VIM:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 1) end)
	log("SendMouseButtonEvent up: " .. tostring(okUp))
	log("vimenum ok: " .. tostring(VIM ~= nil))
	if mouse1click then
		pcall(function() mouse1click() end)
		log("mouse1click ran")
	end
	log("--- end ---")
	log("Paste this report to exp-code")
	show()
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
end)

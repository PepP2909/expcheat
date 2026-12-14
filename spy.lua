-- expcheat remote spy - logs every RemoteEvent/RemoteFunction call
-- Run this FIRST, then run the script you want to copy, then read the log.

local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local lines = {}
local MAX = 400

local sg = Instance.new("ScreenGui")
sg.Name = "expcheat_spy"
sg.DisplayOrder = 99999
sg.IgnoreGuiInset = true
local placed = gethui and pcall(function() sg.Parent = gethui() end)
if not placed then pcall(function() sg.Parent = LP:WaitForChild("PlayerGui") end) end

local box = Instance.new("ScrollingFrame")
box.Parent = sg
box.Position = UDim2.new(0, 10, 0, 80)
box.Size = UDim2.new(0, 520, 0, 420)
box.BackgroundColor3 = Color3.new(0, 0, 0)
box.BackgroundTransparency = 0.15
box.BorderSizePixel = 0
box.ScrollBarThickness = 4
box.CanvasSize = UDim2.new(0, 0, 0, 0)
box.AutomaticCanvasSize = Enum.AutomaticSize.Y

local list = Instance.new("UIListLayout")
list.Parent = box
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 1)

local head = Instance.new("TextLabel")
head.Parent = sg
head.Position = UDim2.new(0, 10, 0, 10)
head.Size = UDim2.new(0, 520, 0, 60)
head.BackgroundTransparency = 1
head.Font = Enum.Font.Code
head.TextSize = 12
head.TextColor3 = Color3.new(0, 1, 0.6)
head.TextXAlignment = Enum.TextXAlignment.Left
head.TextYAlignment = Enum.TextYAlignment.Top
head.TextWrapped = true

local function fmt(v, depth)
	local t = typeof(v)
	if t == "string" then
		if #v > 60 then v = v:sub(1, 60) .. "…" end
		return string.format("%q", v)
	elseif t == "number" or t == "boolean" or t == "nil" then
		return tostring(v)
	elseif t == "Instance" then
		return v:GetFullName()
	elseif t == "Vector3" or t == "Vector2" or t == "CFrame" or t == "Color3" then
		return tostring(v)
	elseif t == "table" then
		if depth >= 2 then return "{…}" end
		local parts = {}
		local n = 0
		for k, val in pairs(v) do
			n = n + 1
			if n > 8 then parts[#parts + 1] = "…" break end
			parts[#parts + 1] = tostring(k) .. "=" .. fmt(val, depth + 1)
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return tostring(v)
end

local function add(text)
	lines[#lines + 1] = text
	if #lines > MAX then table.remove(lines, 1) end
	local lbl = Instance.new("TextLabel")
	lbl.Parent = box
	lbl.Size = UDim2.new(1, -6, 0, 0)
	lbl.AutomaticSize = Enum.AutomaticSize.Y
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 11
	lbl.TextWrapped = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.new(0.85, 0.95, 0.9)
	lbl.Text = text
	lbl.LayoutOrder = #lines
	head.Text = ("remote spy: %d calls   [copy] = clipboard,  scroll box for full log"):format(#lines)
end

local copyBtn = Instance.new("TextButton")
copyBtn.Parent = sg
copyBtn.Position = UDim2.new(0, 10, 0, 46)
copyBtn.Size = UDim2.new(0, 70, 0, 24)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 120)
copyBtn.Text = "copy log"
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 12
copyBtn.MouseButton1Click:Connect(function()
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	head.Text = "copied " .. #lines .. " lines to clipboard"
end)

head.Text = "remote spy running - fire a buy / gold action now"

-- list the remotes up front so we know what exists
local rs = game:GetService("ReplicatedStorage")
local remoteNames = {}
for _, d in ipairs(rs:GetDescendants()) do
	if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
		remoteNames[#remoteNames + 1] = d:GetFullName()
	end
end
add("--- " .. #remoteNames .. " remotes under ReplicatedStorage ---")
for _, n in ipairs(remoteNames) do add("  " .. n) end

local hooked = false
local getRM = getrawmetatable or debug.getrawmetatable
local hookFn = hookfunction or replaceclosure or detours and detours.hook
local hookMM = hookmetamethod

if getRM and hookFn then
	local mt = getRM(game)
	local orig = mt.__namecall
	hookFn(orig, function(self, ...)
		local args = table.pack(...)
		local ok, res = pcall(function()
			local method = getnamecallmethod()
			if (method == "FireServer" or method == "InvokeServer")
				and (typeof(self) == "Instance")
				and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction") or self:IsA("UnreliableRemoteEvent")) then
				local shown = {}
				for i = 1, math.min(args.n, 8) do shown[i] = fmt(args[i], 0) end
				add(("[%s] %s ( %s )"):format(method, self:GetFullName(), table.concat(shown, ", ")))
				print("[spy]", method, self:GetFullName(), table.concat(shown, ", "))
			end
			return orig(self, table.unpack(args, 1, args.n))
		end)
		if ok then return res end
		return orig(self, table.unpack(args, 1, args.n))
	end)
	hooked = true
elseif hookMM then
	local orig
	orig = hookMM(game, "__namecall", function(self, ...)
		local method = getnamecallmethod()
		if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
			local shown = {}
			local args = table.pack(...)
			for i = 1, math.min(args.n, 8) do shown[i] = fmt(args[i], 0) end
			add(("[%s] %s ( %s )"):format(method, self:GetFullName(), table.concat(shown, ", ")))
		end
		return orig(self, table.unpack(args, 1, args.n))
	end)
	hooked = true
end

if not hooked then
	add("!! no metamethod hook available - only the remote list above is usable")
end
add("hooked: " .. tostring(hooked))

local Library = {}

local function createIncognito(settings, player, ID)
	local alias = { name = settings.Name or "hidden", user = settings.UserName or "hidden" }
	local FILE = ID .. "_incognito.txt"
	local DARK, LIGHT = Color3.fromRGB(5, 5, 6), Color3.fromRGB(190, 190, 196)
	local enabled, session = false, 0
	local listeners, targets, connections = {}, {}, {}
	local originals, overlays, seen = {}, {}, {}
	local api = { draw = nil }

	local function shape(parent, x, y, w, h, color, z, round)
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = color, 0, z
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(round, 0), f
		f.Parent = parent
		return f
	end
	function api.draw(parent, z)
		local icon = shape(parent, 0.5, 0.5, 1, 1, DARK, z, 0.5)
		icon.Name = "IncognitoIcon"
		local parts = {}
		local function dot(x, y, size)
		    local scale = 0.7
		    x = 0.5 + (x - 0.5) * scale
		    y = 0.5 + (y - 0.5) * scale
		    size = size * scale
		    table.insert(parts, { frame = shape(icon, x, y, size, size, LIGHT, z + 1, 0.5), y = y })
		end
		-- the hook
		for i = 0, 30 do
			local a = math.rad(180 + 225 * i / 30)
			dot(0.5 + 0.16 * math.cos(a), 0.37 + 0.16 * math.sin(a), 0.1)
		end
		-- the curve down into the stem
		local from, bend, to = Vector2.new(0.613, 0.483), Vector2.new(0.5, 0.596), Vector2.new(0.5, 0.66)
		for i = 1, 12 do
			local t = i / 12
			local point = from:Lerp(bend, t):Lerp(bend:Lerp(to, t), t)
			dot(point.X, point.Y, 0.1)
		end
		-- the bottom dot
		dot(0.5, 0.815, 0.14)
		return icon, parts
	end

	-- change a property but remember the real value
	local function put(object, property, fake)
		if object[property] == fake then return end
		originals[object] = originals[object] or {}
		originals[object][property] = { real = object[property], fake = fake }
		object[property] = fake
	end
	local function real(object, property)
		local saved = originals[object] and originals[object][property]
		if saved and object[property] == saved.fake then return saved.real end
		return object[property]
	end
	local function undo(object, property)
		local saved = originals[object] and originals[object][property]
		if not saved then return end
		originals[object][property] = nil
		if object[property] == saved.fake then object[property] = saved.real end
	end

	local function isWord(str, i)
		return str:sub(i, i):match("[%w_]") ~= nil
	end
	local function mask(str)
		local lower = str:lower()
		local out, i = {}, 1
		while i <= #str do
			local from, to
			for _, name in ipairs({ player.DisplayName:lower(), player.Name:lower() }) do
				local s, e = lower:find(name, i, true)
				while s and (isWord(lower, s - 1) or isWord(lower, e + 1)) do
					s, e = lower:find(name, s + 1, true)
				end
				if s and (not from or s < from or (s == from and e > to)) then from, to = s, e end
			end
			if not from then break end
			table.insert(out, str:sub(i, from - 1))
			table.insert(out, str:sub(from - 1, from - 1) == "@" and alias.user or alias.name)
			i = to + 1
		end
		table.insert(out, str:sub(i))
		return table.concat(out)
	end

	local function connect(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end
	local function watch(root, handle)
		local function visit(object)
			if seen[object] then return end
			seen[object] = true
			pcall(handle, object)
		end
		connect(root.DescendantAdded, visit)
		for _, object in ipairs(root:GetDescendants()) do visit(object) end
	end

	-- hive signs, platforms and any other world text
	local function world(object)
		if not (object:IsA("TextLabel") or object:IsA("TextButton")) then return end
		local function update()
			local masked = mask(object.Text)
			if masked ~= object.Text then put(object, "Text", masked) end
		end
		connect(object:GetPropertyChangedSignal("Text"), update)
		update()
	end

	-- one row of the Roblox menu's people list
	local function refreshRow(left)
		local names, avatar = left:FindFirstChild("NameContainer"), left:FindFirstChild("Avatar")
		local display = names and names:FindFirstChild("DisplayName")
		local user = names and names:FindFirstChild("UserName")
		if not (user and user:IsA("TextLabel")) then return end
		local image = avatar and avatar:FindFirstChild("Image")
		local mine = real(user, "Text"):lower():gsub("^@", "") == player.Name:lower()
		if mine then
			if display then put(display, "Text", alias.name) end
			local at = real(user, "Text"):sub(1, 1) == "@" and "@" or ""
			put(user, "Text", at .. alias.user)
		else
			if display then undo(display, "Text") end
			undo(user, "Text")
		end
		if image and image:IsA("ImageLabel") then
			if mine then
				put(image, "Image", "")
				overlays[image] = overlays[image] or api.draw(image, image.ZIndex + 1)
			else
				undo(image, "Image")
				if overlays[image] then overlays[image]:Destroy() overlays[image] = nil end
			end
		end
	end
	local function person(object)
		local parent = object.Parent
		local property
		if object:IsA("TextLabel") and parent.Name == "NameContainer" then
			property = "Text"
		elseif object:IsA("ImageLabel") and object.Name == "Image" and parent.Name == "Avatar" then
			property = "Image"
		else
			return
		end
		local left = parent.Parent
		local function update() pcall(refreshRow, left) end
		connect(object:GetPropertyChangedSignal(property), update)
		update()
	end

	local function apply(on)
		if on == enabled then return end
		enabled = on
		session += 1
		if on then
			for _, root in ipairs(targets) do watch(root, world) end
			local mine = session
			task.spawn(function()
				local robloxGui = game:GetService("CoreGui"):WaitForChild("RobloxGui", 10)
				if robloxGui and session == mine then watch(robloxGui, person) end
			end)
		else
			for _, c in ipairs(connections) do c:Disconnect() end
			for object, properties in pairs(originals) do
				for property in pairs(properties) do pcall(undo, object, property) end
			end
			for _, icon in pairs(overlays) do icon:Destroy() end
			table.clear(connections)
			table.clear(originals)
			table.clear(overlays)
			table.clear(seen)
		end
		for _, listener in ipairs(listeners) do listener(on) end
	end

	function api.enabled() return enabled end
	function api.set(on)
		if on == enabled then return end
		apply(on)
		pcall(function() writefile(FILE, on and "1" or "0") end)
	end
	function api.onChange(callback)
		table.insert(listeners, callback)
		callback(enabled)
	end
	function api.addTarget(root)
		table.insert(targets, root)
		if enabled then watch(root, world) end
	end
	function api.destroy() apply(false) end
	api.alias = alias

	local ok, stored = pcall(function() return readfile(FILE) end)
	apply(ok and stored == "1")
	return api
end

function Library:CreateWindow(config)
config = config or {}
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local POPUP = config.Popup == true
local WIDTH, HEIGHT = POPUP and 600 or 760, POPUP and 480 or 560
local CONTENTX = POPUP and 12 or 161
local SCROLLW, SCROLLH = WIDTH - CONTENTX - 12, HEIGHT - 60
local FULLW = SCROLLW - 48
local HALFW = math.floor((FULLW - 9) / 2)
local COL2X = 30 + HALFW + 9
local BASE = config.Background or Color3.fromRGB(5, 5, 6)
local DISTANCE = 8
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
local ID = "UI_" .. (config.Title or "UI")
if env[ID] then pcall(env[ID]) end
local scriptStart = os.clock()
local QUALITY = 5 -- adapted to the on-screen size every frame (up to 8)
local function asset(value)
	return type(value) == "number" and "rbxassetid://" .. value or value
end
local logoImage = asset(config.Logo)
local CHEVRON = asset(config.Chevron or 72436148617777)
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 145)

local part = Instance.new("Part")
part.Name, part.Anchored, part.Transparency = "GridPanel", true, 1
part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, true, false
part.Parent = workspace

local gui = Instance.new("SurfaceGui")
gui.Name, gui.Adornee, gui.Face = "GridPanel", part, Enum.NormalId.Front
gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(WIDTH, HEIGHT) * QUALITY
gui.AlwaysOnTop, gui.LightInfluence, gui.ResetOnSpawn = true, 0, false
gui.ZIndexBehavior, gui.Active = Enum.ZIndexBehavior.Sibling, true
gui.Parent = playerGui

local function make(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel, o.ZIndex, o.BackgroundTransparency = 0, 2, 1 end
	if o:IsA("TextButton") then o.AutoButtonColor = false end
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function box(parent, x, y, w, h, color, transparency, radius)
	local f = make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or WHITE, BackgroundTransparency = transparency or 0 }, parent)
	if radius then make("UICorner", { CornerRadius = UDim.new(0, radius) }, f) end
	return f
end
local function text(parent, str, x, y, w, h, size, color, font, align)
	return make("TextLabel", { Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextSize = size, TextColor3 = color or WHITE, Font = font or Enum.Font.BuilderSans,
		TextXAlignment = align or Enum.TextXAlignment.Left }, parent)
end
local function button(parent, str, x, y, w, h)
	local b = make("TextButton", { Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextSize = 16, TextColor3 = GREY, Font = Enum.Font.BuilderSans, BackgroundColor3 = WHITE }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	return b
end

local function tween(object, goal, duration)
	TweenService:Create(object, TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quint), goal):Play()
end
local function chevron(parent, x, y, size, color)
	return make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
		Image = CHEVRON, ImageColor3 = color }, parent)
end
local root = box(gui, 0, 0, WIDTH, HEIGHT, WHITE, 1)
local rootScale = make("UIScale", { Scale = QUALITY }, root)

local background = make("CanvasGroup", { Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundColor3 = BASE,
	BackgroundTransparency = 0, GroupTransparency = 0.06, ZIndex = 0 }, root)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, background)
local content = box(background, CONTENTX, 0, WIDTH - CONTENTX, HEIGHT, WHITE, 1)
content.ClipsDescendants = true
for i, radius in ipairs({ 420, 500, 590 }) do
	local arc = box(content, 560 - radius, 520 - radius, radius * 2, radius * 2, WHITE, 1, radius)
	make("UIStroke", { Color = WHITE, Transparency = 0.97 + i * 0.006, Thickness = 2 }, arc)
end
local glow = box(content, 0, 0, 0, 0, WHITE, 1)
glow.ZIndex = 3
for i = 1, 10 do
	local layer = box(glow, 0, 0, i * 28, i * 28, WHITE, 0.996, i * 14)
	layer.AnchorPoint = Vector2.new(0.5, 0.5)
end
local glowAt = Vector2.new(280, 216)

local outline = box(root, 1, 1, WIDTH - 2, HEIGHT - 2, WHITE, 1, 13)
make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1.5 }, outline)
local divider = box(root, 160, 0, 2, HEIGHT, WHITE, 0.93)
if POPUP then divider.Visible = false end
local SHIMMER_TIME, SHIMMER_PAUSE = 1.8, 0.3
local BASE_LETTER, SHINE_LETTER = Color3.fromRGB(150, 150, 155), Color3.fromRGB(235, 235, 240)
local titleRow = box(root, 14, 16, 132, 32, WHITE, 1)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 2) }, titleRow)

if logoImage then
	local logoHolder = box(titleRow, 0, 0, 37, 30, WHITE, 1)
	make("ImageLabel", { Size = UDim2.fromOffset(30, 30), Image = logoImage }, logoHolder)
end

local letters = {}
local title = {}
for character in (config.Title or "UI"):gmatch(utf8.charpattern) do table.insert(title, character) end
for i, character in ipairs(title) do
	letters[i] = text(titleRow, character, 0, 0, 0, 32, math.min(24, math.floor(150 / #title)), BASE_LETTER,
		Enum.Font.BuilderSansMedium)
	letters[i].AutomaticSize, letters[i].LayoutOrder = Enum.AutomaticSize.X, i
end
local function updateShimmer()
	local gap = SHIMMER_TIME / #letters
	local now = os.clock() % (SHIMMER_TIME + gap * (#letters - 1) + SHIMMER_PAUSE)
	for i, letter in ipairs(letters) do
		local progress = math.clamp((now - (i - 1) * gap) / SHIMMER_TIME, 0, 1)
		letter.TextColor3 = BASE_LETTER:Lerp(SHINE_LETTER, math.sin(progress * math.pi) ^ 2)
	end
end

local footLine = box(root, 14, HEIGHT - 44, 132, 2, WHITE, 0.93)
if POPUP then footLine.Visible = false end
local setFooter, makeSwapper
do
	local TextService = game:GetService("TextService")
	local function width(str)
		return TextService:GetTextSize(str, 56, Enum.Font.BuilderSans, Vector2.new(4000, 100)).X / 4
	end
	local function move(label, goal, delayFor)
		TweenService:Create(label, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delayFor),
			goal):Play()
	end
	local function leave(label, delayFor)
		move(label, { Position = UDim2.fromOffset(label.Position.X.Offset, -10), TextTransparency = 1 }, delayFor)
		task.delay(delayFor + 0.25, function() label:Destroy() end)
	end
	function makeSwapper(parent, x0, y0, w, textSize, color, limit)
	local holder = make("CanvasGroup", { Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(w, 20) }, parent)
	local slots = {}
	return function(prefixText, name)
		local characters = {}
		for character in name:gmatch(utf8.charpattern) do table.insert(characters, character) end
		if #characters > limit then
			characters = { table.unpack(characters, 1, limit - 1) }
			table.insert(characters, "…")
		end
		local full = prefixText .. table.concat(characters)
		local letters = {}
		for character in full:gmatch(utf8.charpattern) do table.insert(letters, character) end
		local x, prefix, changed = w / 2 - width(full) * textSize / 14 / 2, "", 0
		for i = 1, math.max(#letters, #slots) do
			local character, old = letters[i], slots[i]
			local at = x + width(prefix) * textSize / 14
			if character and old and old.Text == character then
				move(old, { Position = UDim2.fromOffset(at, 0), TextTransparency = 0 }, 0)
			else
				local wait = changed * 0.04
				changed += 1
				if old then leave(old, wait) end
				slots[i] = nil
				if character then
					local label = text(holder, character, at, 10, 16, 20, textSize, color)
					label.TextTransparency = 1
					move(label, { Position = UDim2.fromOffset(at, 0), TextTransparency = 0 }, wait)
					slots[i] = label
				end
			end
			prefix ..= character or ""
		end
	end
	end
	local footer = not POPUP and makeSwapper(root, 4, HEIGHT - 32, 152, 14, GREY, 22) or nil
	function setFooter(value) if footer then footer("", value) end end
	if not POPUP then setFooter(config.Footer or "") end
end

local incognito = POPUP and { alias = { name = "", user = "" }, enabled = function() return false end,
	set = function() end, onChange = function() end, addTarget = function() end,
	draw = function() return nil end, destroy = function() end }
	or createIncognito(config.Incognito or {}, player, ID)
local pages, tabs = {}, {}
local dragging
local lastPoint = Vector2.zero
local toggleKey, keyHeld, capturing = config.ToggleKey or Enum.KeyCode.LeftControl, false, false
local registry = {}
local current
local side = make("ScrollingFrame", { Position = UDim2.fromOffset(0, 62), Size = UDim2.fromOffset(160, HEIGHT - 110),
	CanvasSize = UDim2.new(), ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y }, root)
if POPUP then side.Visible = false end
local highlight = box(side, 14, 0, 132, 30, WHITE, 0.91, 8)
local fading
local function gather(container, list)
	local function add(o, property) table.insert(list, { o, property, o[property] }) end
	for _, o in ipairs(container:GetDescendants()) do
		if o:FindFirstAncestorWhichIsA("CanvasGroup") then continue end
		if o:IsA("CanvasGroup") then add(o, "GroupTransparency") continue end
		if o:IsA("UIStroke") then add(o, "Transparency") end
		if o:IsA("ScrollingFrame") then add(o, "ScrollBarImageTransparency") end
		if o:IsA("GuiObject") then add(o, "BackgroundTransparency") end
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then add(o, "TextTransparency") end
		if o:IsA("ImageLabel") then add(o, "ImageTransparency") end
	end
	return list
end
local function setOpacity(list, a)
	for _, r in ipairs(list) do r[1][r[2]] = 1 - (1 - r[3]) * a end
end
local function finishFade()
	if not fading then return end
	setOpacity(fading.items, 1)
	fading = nil
	for n, page in pairs(pages) do page.Visible = n == current end
end
local function stepFade(dt)
	if not fading then return end
	fading.t += dt / 0.18
	if fading.out then
		setOpacity(fading.items, math.max(0, 1 - fading.t))
		if fading.t >= 1 then
			setOpacity(fading.items, 1)
			for n, page in pairs(pages) do page.Visible = n == current end
			fading = { out = false, t = 0, items = gather(pages[current], {}) }
			setOpacity(fading.items, 0)
		end
	else
		setOpacity(fading.items, math.min(1, fading.t))
		if fading.t >= 1 then finishFade() end
	end
end

local GROUPS, PARENT, restore = {}, {}, {}
table.insert(restore, incognito.destroy)
local ORDER = {}
local open, hovered = {}, nil
local chevrons, guides = {}, {}
local hover = box(side, 14, 0, 132, 30, WHITE, 1, 8)

local function layout()
	local spots, y = {}, 0
	for _, name in ipairs(ORDER) do
		if PARENT[name] then
			if open[PARENT[name]] then
				spots[name] = { x = 40, y = y, w = 106, h = 27 }
				y += 29
			end
		else
			spots[name] = { x = 14, y = y, w = 132, h = 30 }
			y += 33
		end
	end
	return spots, y
end
local function place(surface, spot, duration)
	tween(surface, { Position = UDim2.fromOffset(spot.x, spot.y), Size = UDim2.fromOffset(spot.w, spot.h) }, duration)
end
local function relayout()
	local spots, height = layout()
	side.CanvasSize = UDim2.fromOffset(0, height)
	for name, tab in pairs(tabs) do
		if spots[name] then
			tween(tab.button, { Position = UDim2.fromOffset(spots[name].x, spots[name].y) }, 0.3)
		end
		tab.paint((name == current or name == hovered) and WHITE or GREY)
	end
	for group, line in pairs(guides) do
		tween(line, { Position = UDim2.fromOffset(31, spots[group].y + 33), Size = UDim2.fromOffset(2, #GROUPS[group] * 29 - 4),
			BackgroundTransparency = open[group] and 0.91 or 1 }, 0.3)
	end
	place(highlight, spots[current] or spots[PARENT[current]], 0.35)
end
local function show(name)
	finishFade()
	local previous = current
	current = name
	relayout()
	if previous ~= name then
		fading = { out = true, t = 0, items = gather(pages[previous], {}) }
	else
		pages[name].Visible = true
	end
end

local function isActive(name)
	return name == current or (PARENT[current] == name and not open[name])
end

local function toggleGroup(group)
	local opening = not open[group]
	local changed = {}
	for other in pairs(GROUPS) do
		local value = opening and other == group
		if open[other] ~= value then
			open[other] = value
			table.insert(changed, other)
		end
	end
	local spots = layout()
	for _, each in ipairs(changed) do
		tween(chevrons[each], { Rotation = open[each] and 90 or 0 }, 0.35)
		for _, name in ipairs(GROUPS[each]) do
			local b = tabs[name].button
			if open[each] then
				b.Visible, b.TextTransparency = true, 1
				b.Position = UDim2.fromOffset(spots[name].x + 8, spots[name].y)
				tween(b, { TextTransparency = 0 }, 0.3)
			else
				tween(b, { TextTransparency = 1 }, 0.15)
				task.delay(0.15, function()
					if not open[each] then b.Visible = false end
				end)
			end
		end
	end
	relayout()
	if opening then
		local bottom = spots[group].y + 30 + #GROUPS[group] * 29
		local offset = math.clamp(side.CanvasPosition.Y / QUALITY, math.max(0, bottom - (HEIGHT - 110)), spots[group].y)
		tween(side, { CanvasPosition = Vector2.new(0, offset * QUALITY) }, 0.3)
	end
end

local function addTab(name, parent, image)
	assert(not tabs[name], "tab names must be unique: " .. name)
	if parent then
		PARENT[name] = parent
		if not GROUPS[parent] then
			GROUPS[parent], open[parent] = {}, false
			chevrons[parent] = chevron(tabs[parent].button, 72, 8, 14, GREY)
			guides[parent] = box(side, 31, 0, 2, 54, WHITE, 1)
		end
		table.insert(GROUPS[parent], name)
		table.insert(ORDER, table.find(ORDER, parent) + #GROUPS[parent], name)
	elseif not table.find(ORDER, name) then
		table.insert(ORDER, name)
	end
	local tab = button(side, name, parent and 40 or 14, 0, parent and 106 or 132, parent and 27 or 30)
	tab.TextSize, tab.TextXAlignment = parent and 13 or 14, Enum.TextXAlignment.Left
	local padding = (parent or not image) and 12 or 38
	make("UIPadding", { PaddingLeft = UDim.new(0, padding) }, tab)
	local picture
	if not parent and image then
		picture = make("ImageLabel", { Position = UDim2.fromOffset(-27, 7), Size = UDim2.fromOffset(16, 16),
			Image = asset(image), ImageColor3 = GREY }, tab)
	end
	if parent then
		tab.Visible, tab.TextTransparency = false, 1
	end
	local function paint(color)
		tween(tab, { TextColor3 = color }, 0.25)
		if picture then tween(picture, { ImageColor3 = color }, 0.25) end
	end
	tabs[name] = { button = tab, paint = paint }
	pages[name] = box(root, CONTENTX, 48, WIDTH - CONTENTX, HEIGHT - 48, WHITE, 1)
	current = current or name
	pages[name].Visible = name == current
	tab.MouseEnter:Connect(function()
		local goal = layout()[name]
		if not goal then return end
		hovered = name
		paint(WHITE)
		if isActive(name) then tween(hover, { BackgroundTransparency = 1 }) return end
		tween(hover, { Position = UDim2.fromOffset(goal.x, goal.y), Size = UDim2.fromOffset(goal.w, goal.h),
			BackgroundTransparency = 0.94 }, 0.25)
	end)
	tab.MouseLeave:Connect(function()
		if current ~= name then paint(GREY) end
		if hovered == name then hovered = nil end
		task.delay(0.08, function()
			if not hovered then tween(hover, { BackgroundTransparency = 1 }) end
		end)
	end)
	tab.Activated:Connect(function()
		tween(hover, { BackgroundTransparency = 1 })
		if GROUPS[name] then toggleGroup(name) else show(name) end
	end)
	relayout()
end
local Options = {}

local history, listeners = {}, {}
local function note(message)
	local entry = os.date("%H:%M:%S") .. "  " .. message
	table.insert(history, entry)
	if #history > 100 then table.remove(history, 1) end
	for _, listener in ipairs(listeners) do listener(entry) end
end
local function buildConsole(parent)
	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(30, 58), Size = UDim2.fromOffset(FULLW, SCROLLH - 66),
		CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE,
		ScrollBarImageTransparency = 0.6, BackgroundColor3 = WHITE, BackgroundTransparency = 0.97 }, parent)
	local lines = {}
	local function push(entry)
		local line = text(list, entry, 8, 0, 480, 18, 13, GREY, Enum.Font.Code)
		line.TextTruncate = Enum.TextTruncate.AtEnd
		table.insert(lines, line)
		if #lines > 100 then table.remove(lines, 1):Destroy() end
		for i, each in ipairs(lines) do each.Position = UDim2.fromOffset(8, 6 + (i - 1) * 18) end
		list.CanvasSize = UDim2.fromOffset(0, #lines * 18 + 12)
		list.CanvasPosition = Vector2.new(0, math.max(0, #lines * 18 - (SCROLLH - 78)) * QUALITY)
	end
	for _, entry in ipairs(history) do push(entry) end
	table.insert(listeners, push)
end

local function heading(page, title, sub)
	text(page, title, 30, 2, 300, 28, 22, WHITE, Enum.Font.BuilderSansBold)
	text(page, sub, 30, 30, 400, 18, 14, GREY)
end
local repaints = {}
-- box fills from 70%, then the tick draws itself one stroke at a time
local function checkbox(card)
	local frame = box(card, 10, 9, 18, 18, WHITE, 1, 5)
	local border = make("UIStroke", { Color = WHITE, Transparency = 0.55, Thickness = 1.5 }, frame)
	local fill = box(frame, 9, 9, 18, 18, WHITE, 1, 5)
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = make("UIScale", { Scale = 0.7 }, fill)
	local function stroke(x1, y1, x2, y2)
		local bar = box(frame, x1, y1, 0, 2, BASE, 0, 1)
		bar.AnchorPoint, bar.ZIndex = Vector2.new(0.5, 0.5), 4
		bar.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
		local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 1
		return function(on, duration, delayFor, instant)
			local goal = { Size = UDim2.fromOffset(on and length or 0, 2),
				Position = UDim2.fromOffset(on and (x1 + x2) / 2 or x1, on and (y1 + y2) / 2 or y1) }
			if instant then
				for k, v in pairs(goal) do bar[k] = v end
			else
				TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false,
					delayFor), goal):Play()
			end
		end
	end
	local short, long = stroke(4, 9.5, 7.5, 13), stroke(7.5, 13, 14, 5.5)
	return function(on, instant)
		if instant then
			fill.BackgroundTransparency, scale.Scale, border.Transparency = on and 0 or 1, on and 1 or 0.7, on and 1 or 0.55
		else
			tween(fill, { BackgroundTransparency = on and 0 or 1 }, 0.3)
			tween(scale, { Scale = on and 1 or 0.7 }, 0.3)
			tween(border, { Transparency = on and 1 or 0.55 }, 0.3)
		end
		short(on, 0.12, on and 0.15 or 0, instant)
		long(on, on and 0.18 or 0.12, on and 0.27 or 0, instant)
	end
end

local function toggleCard(page, name, x, y, w, store, onChange, asCheckbox)
	local card = button(page, "", x, y, w, asCheckbox and 36 or 42)
	card.BackgroundTransparency = 0.96
	make("UIStroke", { Color = WHITE, Transparency = 0.93, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	local paint
	store[name] = false
	if asCheckbox then
		text(card, name, 38, 0, w - 48, 36, 13)
		local draw = checkbox(card)
		function paint(instant) draw(store[name], instant) end
	else
		local label = text(card, name, 10, 0, w - 54, 42, 13)
		label.TextWrapped = true
		local track = box(card, w - 40, 12, 32, 18, WHITE, 0.85, 9)
		local knob = box(track, 3, 3, 12, 12, WHITE, 0, 6)
		function paint(instant)
			local on = store[name]
			local fill = { BackgroundTransparency = on and 0.05 or 0.85 }
			local spot = { Position = UDim2.fromOffset(on and 17 or 3, 3), BackgroundColor3 = on and BASE or WHITE }
			if instant then
				for k, v in pairs(fill) do track[k] = v end
				for k, v in pairs(spot) do knob[k] = v end
			else
				tween(track, fill)
				tween(knob, spot)
			end
		end
	end
	table.insert(repaints, paint)
	local function set(on, quiet)
		local changed = store[name] ~= on
		store[name] = on
		paint()
		if onChange then onChange(on) end
		if changed and not quiet then note(name .. (on and " enabled" or " disabled")) end
	end
	registry[name] = { get = function() return store[name] end, set = set }
	card.Activated:Connect(function() set(not store[name]) end)
	return card, set
end
local function watchScroll(scroll, viewHeight, update)
	local marker = box(scroll, 0, 0, 0, 0, WHITE, 1)
	local function refresh()
		local offset = math.max(0, (scroll.AbsolutePosition.Y - marker.AbsolutePosition.Y) / QUALITY)
		local range = scroll.CanvasSize.Y.Offset - viewHeight
		update(offset, math.clamp(offset / 20, 0, 1), math.clamp((range - offset) / 20, 0, 1))
	end
	marker:GetPropertyChangedSignal("AbsolutePosition"):Connect(refresh)
	scroll:GetPropertyChangedSignal("CanvasSize"):Connect(refresh)
	refresh()
end

local function scrollPage(page, canvasHeight, noFade)
	local scroll = make("ScrollingFrame", { Size = UDim2.fromOffset(SCROLLW, SCROLLH), CanvasSize = UDim2.fromOffset(0, canvasHeight),
		ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y }, page)
	if noFade then return scroll end
	local function edge(y, rotation)
		local frame = box(page, 0, y, 538, 40, BASE, 0)
		frame.ZIndex = 6
		return make("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(1) }, frame)
	end
	local top, bottom = edge(0, 90), edge(SCROLLH - 40, 270)
	local function shade(gradient, amount)
		gradient.Transparency = NumberSequence.new(1 - amount, 1)
	end
	watchScroll(scroll, SCROLLH, function(_, above, below)
		shade(top, above)
		shade(bottom, below)
	end)
	return scroll
end

local center = Enum.TextXAlignment.Center
local function buildProfile(home)
	local avatar = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	local pfp = make("ImageLabel", { Position = UDim2.fromOffset(math.floor((WIDTH - CONTENTX) / 2) - 55, 14), Size = UDim2.fromOffset(110, 110),
		Image = avatar, BackgroundColor3 = WHITE, BackgroundTransparency = 0.94 }, home)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pfp)
	make("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1.5 }, pfp)
	local display = text(home, "", 0, 136, WIDTH - CONTENTX, 40, 34, WHITE, Enum.Font.BuilderSansBold, center)
	local user = text(home, "", 0, 176, WIDTH - CONTENTX, 22, 16, GREY, nil, center)
	local icon, parts = incognito.draw(pfp, 3)
	local base, shine = Color3.fromRGB(175, 175, 182), Color3.new(1, 1, 1)
	local shimmer = RunService.RenderStepped:Connect(function()
		if not icon.Visible then return end
		local now = os.clock() % (SHIMMER_TIME + SHIMMER_PAUSE)
		for _, part in ipairs(parts) do
			local progress = math.clamp((now - part.y * 0.7) / 1.1, 0, 1)
			part.frame.BackgroundColor3 = base:Lerp(shine, math.sin(progress * math.pi) ^ 2)
		end
	end)
	table.insert(restore, function() shimmer:Disconnect() end)
	incognito.onChange(function(on)
		pfp.Image = on and "" or avatar
		icon.Visible = on
		display.Text = on and incognito.alias.name or player.DisplayName
		user.Text = "@" .. (on and incognito.alias.user or player.Name)
	end)
end
local timers = {}
local function odometer(parent, w, h)
	local TextService = game:GetService("TextService")
	local holder = make("CanvasGroup", { Size = UDim2.fromOffset(w, h) }, parent)
	local shape, wheels = nil, {}
	local function width(character)
		return TextService:GetTextSize(character, 28, Enum.Font.BuilderSans, Vector2.new(200, 50)).X
	end
	local function rebuild(newShape)
		local old = wheels
		shape, wheels = newShape, {}
		for _, child in ipairs(holder:GetChildren()) do child:Destroy() end
		local x = w / 2
		for character in newShape:gmatch(".") do x -= width(character) / 2 end
		for i = 1, #newShape do
			local character = newShape:sub(i, i)
			local size = width(character)
			if character == "0" then
				local cell = box(holder, x, (h - 32) / 2, size, 32, WHITE, 1)
				cell.ClipsDescendants = true
				local wheel = box(cell, 0, 0, size, 960, WHITE, 1)
				for row = 0, 29 do
					text(wheel, tostring(row % 10), 0, row * 32, size, 32, 28, WHITE, nil, center)
				end
				table.insert(wheels, { frame = wheel, at = i, digit = 0 })
			else
				text(holder, character, x, (h - 32) / 2, size, 32, 28, WHITE, nil, center)
			end
			x += size
		end
		for back = 0, math.min(#old, #wheels) - 1 do
			local from, to = old[#old - back], wheels[#wheels - back]
			to.digit = from.digit
			to.frame.Position = from.frame.Position
		end
	end
	return function(value, down, duration)
		local newShape = (value:gsub("%d", "0"))
		if newShape ~= shape then rebuild(newShape) end
		for _, wheel in ipairs(wheels) do
			local digit = tonumber(value:sub(wheel.at, wheel.at))
			if digit ~= wheel.digit then
				wheel.digit = digit
				local row = -wheel.frame.Position.Y.Offset / 32
				row = (down and 20 or 10) + row % 10
				wheel.frame.Position = UDim2.fromOffset(0, math.floor(-row * 32 + 0.5))
				local goal
				if down then
					goal = math.floor(row)
					goal -= (goal - digit) % 10
				else
					goal = math.ceil(row)
					goal += (digit - goal) % 10
				end
				tween(wheel.frame, { Position = UDim2.fromOffset(0, -goal * 32) }, duration or 0.6)
			end
		end
	end
end
local function format(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%dh %02dm %02ds", seconds // 3600, seconds // 60 % 60, seconds % 60)
end

local function addRipple(b)
	local clip = make("CanvasGroup", { Size = UDim2.fromScale(1, 1) }, b)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, clip)
	b.MouseButton1Down:Connect(function()
		local at = lastPoint - b.AbsolutePosition / QUALITY
		local circle = box(clip, at.X, at.Y, 8, 8, WHITE, 0.7, 500)
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		local grow = TweenService:Create(circle, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 1 })
		grow.Completed:Connect(function() circle:Destroy() end)
		grow:Play()
	end)
end
local keyButtons, keyListeners = {}, {}
local function setKey(key)
	toggleKey = key
	for _, b in ipairs(keyButtons) do b.Text = key.Name end
	for _, fn in ipairs(keyListeners) do pcall(fn, key.Name) end
end
local capture = UIS.InputBegan:Connect(function(input)
	if not capturing or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	capturing, keyHeld = false, true
	setKey(input.KeyCode)
	note(input.KeyCode.Name .. " now shows and hides the UI")
end)
table.insert(restore, function() capture:Disconnect() end)

local function buildKeybind(page)
	local keyButton = button(page, "", 30, 58, FULLW, 42)
	keyButton.BackgroundTransparency, keyButton.TextColor3, keyButton.TextSize = 0.96, WHITE, 13
	make("UIStroke", { Color = WHITE, Transparency = 0.93, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, keyButton)
	addRipple(keyButton)
	keyButton.MouseEnter:Connect(function() tween(keyButton, { BackgroundTransparency = 0.86 }) end)
	keyButton.MouseLeave:Connect(function() tween(keyButton, { BackgroundTransparency = 0.96 }) end)
	keyButton.Activated:Connect(function()
		capturing = true
		keyButton.Text = "Press a key..."
	end)
	table.insert(keyButtons, keyButton)
	setKey(toggleKey)
end

local searchIndex = {}
-- builds the carded-group factory shared by tabs and config panels
local function run(callback, value)
	if callback then
		task.spawn(callback, value)
	end
end

local function makeGroupFactory(add, reflow, mark, sizes)
	return function(title, full)
		local card, item = add(34, not full)
		item.card = true
		item.label = title
		local inner = (full and sizes.full or sizes.half) - 16
		local cardW = inner + 16
		card.BackgroundTransparency = 0.97
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, card)
		make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1 }, card)
		text(card, title, 10, 4, inner - 4, 22, 14, WHITE, Enum.Font.BuilderSansBold)
		box(card, 8, 28, inner, 1, WHITE, 0.92)
		mark(title, card, nil, nil, "section")
		local rows = {}
		local function stack()
			local y = 34
			for _, row in ipairs(rows) do
				if row.visible ~= false then
					tween(row.frame, { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(inner, row.height) }, 0.25)
					y += row.height + 5
				end
			end
			item.height = y + 4
			tween(card, { Size = UDim2.fromOffset(cardW, item.height) }, 0.25)
			reflow()
		end
		local function row(height, label)
			local entry = { frame = box(card, 8, 34, inner, height, WHITE, 1), height = height, visible = true }
			table.insert(rows, entry)
			if label then mark(label, entry.frame) end
			function entry.setVisible(v)
				entry.visible = v == true
				entry.frame.Visible = entry.visible
				stack()
			end
			stack()
			return entry.frame, entry
		end
		local function flat(parent, str, x, y, w, h)
			local b = button(parent, str, x, y, w, h)
			b.BackgroundTransparency, b.TextColor3, b.TextSize = 0.94, WHITE, 12
			b.MouseEnter:Connect(function() tween(b, { BackgroundTransparency = 0.88 }) end)
			b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = 0.94 }) end)
			return b
		end

		local Group = {}
		function Group:CreateLabel(value)
			local frame, entry = row(22)
			local label = text(frame, value, 2, 0, inner - 4, 22, 12, GREY)
			return {
				Set = function(v) label.Text = v end,
				Show = function(v) entry.setVisible(v) end,
			}
		end
		function Group:CreateButton(o)
			local frame, entry = row(28, o.Name)
			local b = flat(frame, o.Name, 0, 0, inner, 28)
			addRipple(b)
			b.Activated:Connect(function() run(o.Callback) end)
			return {
				SetText = function(v) b.Text = v end,
				Show = function(v) entry.setVisible(v) end,
			}
		end
		function Group:CreateKeybind()
			local b = flat(row(28, "Toggle UI Key"), "", 0, 0, inner, 28)
			local label = text(b, "Toggle UI Key: " .. toggleKey.Name, 8, 0, inner - 16, 28, 12)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			table.insert(keyListeners, function(name)
				label.Text = "Toggle UI Key: " .. name
			end)
			b.Activated:Connect(function()
				capturing = true
				label.Text = "Press a key..."
			end)
		end
		function Group:CreateSwitch(o)
			local frame, entry = row(28, o.Name)
			local b = flat(frame, "", 0, 0, inner, 28)
			local gearWidth = o.SettingsCallback and 26 or 0
			local label = text(b, o.Name, 8, 0, inner - 47 - gearWidth, 28, 12)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			if o.SettingsCallback then
				local gear = button(b, "", inner - 62, 5, 24, 18)
				gear.BackgroundTransparency = 1
				local icon = make("ImageLabel", { Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(16, 16),
					Image = "rbxassetid://10734950309", ImageColor3 = GREY, BackgroundTransparency = 1 }, gear)
				gear.MouseEnter:Connect(function() tween(icon, { ImageColor3 = WHITE }) end)
				gear.MouseLeave:Connect(function() tween(icon, { ImageColor3 = GREY }) end)
				gear.Activated:Connect(function() run(o.SettingsCallback) end)
			end
			local track = box(b, inner - 34, 7, 28, 14, WHITE, 0.85, 7)
			local knob = box(track, 2, 2, 10, 10, WHITE, 0, 5)
			local on = false
			local function set(v, quiet)
				on = v
				tween(track, { BackgroundTransparency = on and 0.05 or 0.85 })
				tween(knob, { Position = UDim2.fromOffset(on and 16 or 2, 2), BackgroundColor3 = on and BASE or WHITE })
				if not quiet then
					run(o.Callback, on)
					note(o.Name .. (on and " enabled" or " disabled"))
				end
			end
			b.Activated:Connect(function() set(not on) end)
			return {
				Set = set,
				Show = function(v) entry.setVisible(v) end,
			}
		end
		function Group:CreateSlider(o)
			local frame, entry = row(34, o.Name)
			text(frame, o.Name, 2, 0, inner - 49, 16, 12)
			local label = text(frame, "", inner - 82, 0, 80, 16, 12, GREY, nil, Enum.TextXAlignment.Right)
			local hit = button(frame, "", 0, 17, inner, 16)
			local rail = box(hit, 2, 6, inner - 4, 4, WHITE, 0.85, 2)
			local fill = box(rail, 0, 0, 0, 4, WHITE, 0, 2)
			local value
			local function set(v, quiet)
				v = math.clamp(math.floor(v + 0.5), o.Min, o.Max)
				if v == value then return end
				value, label.Text = v, tostring(v)
				fill.Size = UDim2.fromOffset((inner - 4) * (v - o.Min) / math.max(1, o.Max - o.Min), 4)
				if not quiet then run(o.Callback, v) end
			end
			set(o.Default or o.Min, true)
			hit.MouseButton1Down:Connect(function()
				dragging = function()
					set(o.Min + (o.Max - o.Min) * math.clamp((lastPoint.X - rail.AbsolutePosition.X / QUALITY) / (inner - 4), 0, 1))
				end
			end)
			return {
				Set = set,
				Show = function(v) entry.setVisible(v) end,
			}
		end
		function Group:CreateTextbox(o)
			local frame, entry = row(28, o.Name)
			local field = make("TextBox", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(inner - 16, 28), Text = "",
				PlaceholderText = o.Name, PlaceholderColor3 = GREY, TextColor3 = WHITE, TextSize = 12,
				Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
				ClipsDescendants = true, BackgroundTransparency = 1 }, frame)
			field.FocusLost:Connect(function() run(o.Callback, field.Text) end)
			return {
				Set = function(v) field.Text = v end,
				IsFocused = function() return field:IsFocused() end,
				Show = function(v) entry.setVisible(v) end,
			}
		end
		-- a real dropdown, single or multi select, animated open with fading scroll edges
		function Group:CreateDropdown(o)
			local frame, entry = row(30, o.Name)
			local header = flat(frame, "", 0, 0, inner, 30)
			local caption = text(header, o.Name, 8, 0, inner - 31, 30, 12)
			caption.TextTruncate = Enum.TextTruncate.AtEnd
			local arrow = chevron(header, inner - 20, 9, 12, GREY)
			local holder = make("CanvasGroup", { Position = UDim2.fromOffset(0, 34), Size = UDim2.fromOffset(inner, 0),
				BackgroundTransparency = 1, Visible = false, ClipsDescendants = true }, frame)
			local fade = make("UIGradient", { Rotation = 90 }, holder)
			local list = make("ScrollingFrame", { Size = UDim2.fromOffset(inner, 0), ScrollBarThickness = 2,
				ScrollingDirection = Enum.ScrollingDirection.Y, BackgroundTransparency = 1 }, holder)
			local options, selected, opened, lines, height = {}, {}, false, {}, 0
			local function paint()
				local count, only = 0, nil
				for _, option in ipairs(options) do
					local on
					if o.Multi then on = selected[option] == true else on = selected == option end
					if on then count += 1; only = option end
					if lines[option] then
						lines[option].TextColor3 = on and WHITE or GREY
						lines[option].Text = (on and "●  " or "○  ") .. option
					end
				end
				if o.Multi then
					caption.Text = o.Name .. "  " .. count .. "/" .. #options
				else
					caption.Text = o.Name .. ": " .. (only or "none")
				end
			end
			local function shade()
				local offset = list.CanvasPosition.Y / QUALITY
				local range = #options * 24 - height
				fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(offset / 20, 0, 1)),
					NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0),
					NumberSequenceKeypoint.new(1, math.clamp((range - offset) / 20, 0, 1)) })
			end
			local function size()
				height = math.min(168, #options * 24 + 4)
				list.Size = UDim2.fromOffset(inner, height)
				holder.Visible = opened or holder.Size.Y.Offset > 2
				entry.height = opened and 34 + height or 30
				stack()
				tween(holder, { Size = UDim2.fromOffset(inner, opened and height or 0) }, 0.25)
				if not opened then
					task.delay(0.27, function()
						if not opened then holder.Visible = false end
					end)
				end
				shade()
			end
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(shade)
			local api = {}
			function api.SetOptions(new)
				options, lines = new, {}
				for _, child in ipairs(list:GetChildren()) do child:Destroy() end
				for i, option in ipairs(options) do
					local line = button(list, "", 0, (i - 1) * 24, inner - 4, 22)
					line.TextSize, line.TextXAlignment = 12, Enum.TextXAlignment.Left
					line.BackgroundTransparency = 0.94
					line.MouseEnter:Connect(function() tween(line, { BackgroundTransparency = 0.86 }) end)
					line.MouseLeave:Connect(function() tween(line, { BackgroundTransparency = 0.94 }) end)
					make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, line)
					lines[option] = line
					line.Activated:Connect(function()
						if o.Multi then
							selected[option] = not selected[option] or nil
							paint()
							run(o.Callback, selected)
						else
							selected, opened = option, false
							paint()
							size()
							tween(arrow, { Rotation = 0 })
							run(o.Callback, option)
						end
					end)
				end
				list.CanvasPosition = Vector2.zero
				list.CanvasSize = UDim2.fromOffset(0, #options * 24 + 4)
				paint()
				size()
				shade()
			end
			function api.Set(value)
				selected = o.Multi and table.clone(value or {}) or value
				paint()
			end
			api.Show = function(v) entry.setVisible(v) end
			header.Activated:Connect(function()
				opened = not opened
				tween(arrow, { Rotation = opened and 90 or 0 })
				size()
				shade()
			end)
			selected = o.Multi and {} or nil
			api.SetOptions(o.Options or {})
			return api
		end
		return Group
	end
end
local function makeTab(name)
	local scroll = scrollPage(pages[name], SCROLLH, true)
	local items = {}
	local lastLeft, lastRight, fillerToken
	local function reflow()
		local left, right = 12, 12
		for _, item in ipairs(items) do
			if item.visible == false then continue end
			local x, y
			if item.half then
				item.column = item.column or (if left <= right then 1 else 2)
				if item.column == 1 then
					x, y = 30, left
					left += item.height + 12
				else
					x, y = COL2X, right
					right += item.height + 12
				end
			else
				x, y = 30, math.max(left, right)
				left = y + item.height + 12
				right = left
			end
			tween(item.frame, { Position = UDim2.fromOffset(x, y) }, 0.25)
			if item.column == 1 or not item.half then
				lastLeft = item
			end
			if item.column == 2 or not item.half then
				lastRight = item
			end
		end
		if fillerToken then
			task.cancel(fillerToken)
		end
		fillerToken = task.delay(0.4, function()
			local short, diff = nil, left - right
			if diff > 40 then
				short, diff = lastRight, diff
			elseif diff < -40 then
				short, diff = lastLeft, -diff
			end
			if short and short.frame.Parent then
				tween(short.frame, { Size = UDim2.fromOffset(short.frame.Size.X.Offset, short.frame.Size.Y.Offset + diff) }, 0.25)
			end
		end)
		tween(scroll, { CanvasSize = UDim2.fromOffset(0, math.max(left, right) + 12) }, 0.25)
	end
	local function add(height, half)
		local item = { frame = box(scroll, 30, 12, half and HALFW or FULLW, height, WHITE, 1), height = height, half = half,
			last = height + 10 }
		table.insert(items, item)
		reflow()
		return item.frame, item
	end
	local function run(callback, value)
		if callback then task.spawn(callback, value) end
	end

	local function piece(build, top, height)
		build(box(add(height), -30, -top, WIDTH - CONTENTX, top + height, WHITE, 1))
	end

	local function mark(label, target, reveal, under, kind)
		table.insert(searchIndex, { label = label, tab = name, under = under, scroll = scroll, target = target, reveal = reveal, kind = kind })
	end
	local function lastFrame() return items[#items].frame end

	local Tab = {}
	function Tab:CreateProfile() piece(buildProfile, 14, 184) mark("Profile", lastFrame()) end
	function Tab:CreateTimer(o)
		local frame = add(88, true)
		mark(o.Title or "Timer", frame)
		text(frame, o.Title or "Timer", 0, 0, HALFW, 20, 15, GREY, nil, center)
		local pill = box(frame, 0, 26, HALFW, 62, WHITE, 0.95, 31)
		make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1.5 }, pill)
		local display
		if o.Animation == "Slide" then
			display = odometer(pill, HALFW, 62)
		else
			local label = text(pill, "", 0, 0, HALFW, 62, 28, WHITE, nil, center)
			display = function(value) label.Text = value end
		end
		local intro
		local shownStep
		local elapsed, since, finished = 0, os.clock(), false
		local function passed() return elapsed + (since and os.clock() - since or 0) end
		table.insert(timers, function()
			local value
			if o.Source then
				local ok, result = pcall(o.Source)
				value = ok and type(result) == "number" and result or nil
			elseif o.Countdown then
				value = math.max(0, math.ceil(o.Countdown - passed()))
				if value == 0 and not finished then
					finished = true
					run(o.OnFinish)
				end
			else
				value = passed()
			end
			local counting = false
			if value and (o.Animation == "Count" or o.Animation == "Slide") then
				intro = intro or os.clock()
				local time = os.clock() - intro
				local length = o.Duration or 2.5
				counting = time < length
				if counting then
					if o.Animation == "Slide" then
						local step = time // 0.09
						if step == shownStep then return end
						shownStep, time = step, step * 0.09
					end
					value = math.floor(value * (1 - (1 - time / length) ^ 4))
				end
			end
			display(value and (o.Format or format)(value) or "--",
				o.Countdown ~= nil and not counting, counting and 0.12 or 0.6)
		end)
		return {
			Pause = function() elapsed, since = passed(), nil end,
			Resume = function() since = since or os.clock() end,
			Reset = function() elapsed, since, finished = 0, since and os.clock(), false end,
		}
	end
	function Tab:CreateKeybind() piece(buildKeybind, 58, 42) mark("Toggle key", keyButtons[#keyButtons]) end
	function Tab:CreateConsole() piece(buildConsole, 58, SCROLLH - 58) mark("Console", lastFrame()) end
	function Tab:CreateSubTab(sub)
		addTab(sub, name)
		return makeTab(sub)
	end
	local tabGroups = makeGroupFactory(add, reflow, mark, { full = FULLW, half = HALFW })
	function Tab:CreateGroup(title, full)
		return tabGroups(title, full)
	end
	-- hides every card whose title does not match the filter text
	function Tab:SetFilter(text)
		text = (text or ""):lower()
		for _, item in ipairs(items) do
			local match = text == "" or (item.label ~= nil and item.label:lower():find(text, 1, true) ~= nil)
			item.visible = match
			item.frame.Visible = match
		end
		reflow()
	end
	function Tab:CreateSection(title)
		local frame = add(20)
		text(frame, title, 0, 0, FULLW, 20, 14, GREY)
		mark(title, frame, nil, nil, "section")
	end
	function Tab:CreateIncognitoToggle()
		local frame = add(42)
		local _, set = toggleCard(frame, "Incognito", 0, 0, FULLW, {}, incognito.set)
		registry.Incognito = nil -- keep it out of presets
		incognito.onChange(function(on) set(on, true) end)
		mark("Incognito", frame)
	end
	function Tab:CreateToggle(o)
		local frame = add(42, true)
		local _, set = toggleCard(frame, o.Name, 0, 0, HALFW, {}, function(on) run(o.Callback, on) end)
		registry[name .. "/" .. o.Name] = registry[o.Name]
		registry[o.Name] = nil
		mark(o.Name, frame)
		if o.Default then set(true, true) end
		return { Set = set }
	end
	local function newButton(parent, o, x, w)
		local b = button(parent, o.Name, x, 0, w, 36)
		b.BackgroundTransparency, b.TextColor3, b.TextSize = 0.93, WHITE, 13
		addRipple(b)
		b.MouseEnter:Connect(function() tween(b, { BackgroundTransparency = 0.86 }) end)
		b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = 0.93 }) end)
		b.Activated:Connect(function() run(o.Callback) end)
		return { SetText = function(value) b.Text = value end }, b
	end
	local function searchableButton(parent, o, x, w)
		local api, b = newButton(parent, o, x, w)
		mark(function() return b.Text end, b)
		return api
	end
	function Tab:CreateButton(o) return searchableButton(add(36), o, 0, FULLW) end
	function Tab:CreateRow(columns)
		local frame, used = add(36), 0
		local w = (FULLW - (columns - 1) * 8) / columns
		local Row = {}
		function Row:CreateButton(o)
			assert(used < columns, "this row is full")
			used += 1
			return searchableButton(frame, o, (used - 1) * (w + 8), w)
		end
		return Row
	end
	function Tab:CreateSelector(o)
		local frame = add(36)
		local options, index = o.Options or {}, 1
		local middle = newButton(frame, { Name = "", Callback = function() end }, 48, FULLW - 96)
		local shown = frame:FindFirstChildWhichIsA("TextButton")
		local swap = makeSwapper(shown, 0, 8, 403, 13, WHITE, 30)
		local function draw() swap("", options[index] or o.Empty or "Nothing yet") end
		local function step(direction)
			if #options == 0 then return end
			index = (index - 1 + direction) % #options + 1
			draw()
			run(o.Callback, options[index])
		end
		newButton(frame, { Name = "<", Callback = function() step(-1) end }, 0, 40)
		newButton(frame, { Name = ">", Callback = function() step(1) end }, FULLW - 40, 40)
		shown.Activated:Connect(function() step(1) end)
		draw()
		return {
			Get = function() return options[index] end,
			Set = function(list, selected)
				options, index = list, table.find(list, selected) or 1
				draw()
			end,
		}
	end
	function Tab:CreateTextbox(o)
		local height = o.Height or 34
		local frame = box(add(height), 0, 0, FULLW, height, WHITE, 0.95, 8)
		mark(o.Name or "Textbox", frame)
		local view = make("ScrollingFrame", { Size = UDim2.fromOffset(FULLW, height), CanvasSize = UDim2.new(),
			ScrollBarThickness = o.Multiline and 3 or 0, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6,
			ScrollingDirection = Enum.ScrollingDirection.Y }, frame)
		local field = make("TextBox", { Size = UDim2.fromOffset(FULLW - 4, height), Text = o.Default or "",
			PlaceholderText = o.Name or "", ClearTextOnFocus = false, ClipsDescendants = true, TextSize = 13,
			MultiLine = o.Multiline == true, TextWrapped = o.Multiline == true,
			Font = o.Multiline and Enum.Font.Code or Enum.Font.BuilderSans, TextColor3 = WHITE, PlaceholderColor3 = GREY,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = o.Multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center }, view)
		local pad = UDim.new(0, o.Multiline and 10 or 0)
		make("UIPadding", { PaddingTop = pad, PaddingBottom = pad, PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10) }, field)
		local function fit()
			if not o.Multiline then return end
			local lines = 0
			for line in (field.Text .. "\n"):gmatch("([^\n]*)\n") do
				lines += math.max(1, math.ceil(#line / 60))
			end
			local tall = math.max(height, lines * 13 + 30)
			field.Size, view.CanvasSize = UDim2.fromOffset(FULLW - 4, tall), UDim2.fromOffset(0, tall)
		end
		field:GetPropertyChangedSignal("Text"):Connect(fit)
		if o.Live then
			field:GetPropertyChangedSignal("Text"):Connect(function()
				run(o.Callback, field.Text)
			end)
		end
		field.FocusLost:Connect(function() run(o.Callback, field.Text) end)
		fit()
		return {
			Get = function() return field.Text end,
			Set = function(value) field.Text = value end,
			IsFocused = function() return field:IsFocused() end,
			Focus = function() field:CaptureFocus() end,
		}
	end
	function Tab:CreateSlider(o)
		local frame = add(40)
		text(frame, o.Name, 0, 0, 300, 18, 14)
		local label = text(frame, "", 299, 0, 200, 18, 14, GREY, nil, Enum.TextXAlignment.Right)
		local hit = button(frame, "", 0, 20, FULLW, 18)
		local rail = box(hit, 0, 6, FULLW, 6, WHITE, 0.85, 3)
		local fill = box(rail, 0, 0, 0, 6, WHITE, 0, 3)
		local value
		local function set(v)
			v = math.clamp(math.floor(v + 0.5), o.Min, o.Max)
			if v == value then return end
			value, label.Text = v, tostring(v)
			fill.Size = UDim2.fromOffset(FULLW * (v - o.Min) / (o.Max - o.Min), 6)
			run(o.Callback, v)
		end
		set(o.Default or o.Min)
		hit.MouseButton1Down:Connect(function()
			dragging = function()
				set(o.Min + (o.Max - o.Min) * math.clamp((lastPoint.X - rail.AbsolutePosition.X / QUALITY) / FULLW, 0, 1))
			end
		end)
		registry[name .. "/" .. o.Name] = { get = function() return value end, set = set }
		mark(o.Name, frame)
		return { Set = set }
	end
	function Tab:CreateDropdown(o)
		local frame, item = add(40)
		local header = button(frame, "", 0, 0, FULLW, 40)
		header.BackgroundTransparency = 0.96
		text(header, o.Name, 12, 0, 300, 40, 13)
		local arrow = chevron(header, 474, 13, 14, GREY)
		local listHeight = math.min(150, #o.Options * 40 + 4)
		local holder = make("CanvasGroup", { Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(FULLW, 0) }, frame)
		local fade = make("UIGradient", { Rotation = 90 }, holder)
		local list = make("ScrollingFrame", { Size = UDim2.fromOffset(FULLW, listHeight), ScrollBarThickness = 3,
			ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.5, ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(0, #o.Options * 40 + 4) }, holder)
		local selected, rows, setters = {}, {}, {}
		for i, option in ipairs(o.Options) do
			local card, set = toggleCard(list, option, 0, 0, FULLW - 16, selected, function() run(o.Callback, selected) end, true)
			card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(math.floor(FULLW / 2) - 2, (i - 1) * 40 + 20)
			rows[i] = make("UIScale", {}, card)
			setters[option] = set
			registry[name .. "/" .. o.Name .. "/" .. option] = registry[option]
			registry[option] = nil
			if o.Default and table.find(o.Default, option) then set(true, true) end
		end
		local depth = math.min(0.45, 40 / listHeight)
		watchScroll(list, listHeight, function(offset, top, bottom)
			fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, top), NumberSequenceKeypoint.new(depth, 0),
				NumberSequenceKeypoint.new(1 - depth, 0), NumberSequenceKeypoint.new(1, bottom) })
			for i, scale in ipairs(rows) do
				local middle = (i - 1) * 40 + 20 - offset
				local near = top * (1 - math.clamp(middle / 70, 0, 1))
				local far = bottom * (1 - math.clamp((listHeight - middle) / 70, 0, 1))
				scale.Scale = 1 - 0.03 * math.max(near, far)
			end
		end)
		local opened = false
		local function flip()
			opened = not opened
			item.height = opened and 46 + listHeight or 40
			tween(arrow, { Rotation = opened and 90 or 0 }, 0.35)
			tween(holder, { Size = UDim2.fromOffset(FULLW, opened and listHeight or 0) }, 0.35)
			tween(frame, { Size = UDim2.fromOffset(FULLW, item.height) }, 0.35)
			reflow()
		end
		header.Activated:Connect(flip)
		local function expand()
			if not opened then flip() end
		end
		mark(o.Name, header)
		for i, option in ipairs(o.Options) do
			mark(option, header, function()
				expand()
				list.CanvasPosition = Vector2.new(0, (i - 1) * 40 * QUALITY)
			end, o.Name)
		end
		return { Selected = selected, SetSelected = function(map)
			for option, set in pairs(setters) do set(map[option] == true, true) end
		end }
	end
	return Tab
end

local Window = {}
function Window:AddIncognitoTarget(root) incognito.addTarget(root) end
function Window:SetIncognito(on) incognito.set(on) end
function Window:IsIncognito() return incognito.enabled() end
function Window:CreateTab(name, image)
	addTab(name, nil, image)
	return makeTab(name)
end
function Window:Log(message) note(message) end
function Window:GetConfig()
	local data = { key = toggleKey.Name, values = {} }
	for name, entry in pairs(registry) do data.values[name] = entry.get() end
	return data
end
function Window:LoadConfig(data)
	for name, value in pairs(data.values or {}) do
		local entry = registry[name]
		if entry and type(value) == type(entry.get()) and value ~= entry.get() then entry.set(value) end
	end
	local ok, key = pcall(function() return Enum.KeyCode[data.key] end)
	if ok and key then setKey(key) end
end
function Window:SetFooter(value) setFooter(value) end
function Window:OnClose(callback) table.insert(restore, callback) end

local blur, dimPart, dimGui, dim
if not POPUP then
	blur = Instance.new("BlurEffect")
	blur.Name, blur.Size, blur.Parent = "UIBlur", 0, game:GetService("Lighting")

	dimPart = Instance.new("Part")
	dimPart.Anchored, dimPart.Transparency = true, 1
	dimPart.CanCollide, dimPart.CanTouch, dimPart.CanQuery, dimPart.CastShadow = false, false, false, false
	dimPart.Parent = workspace
	dimGui = make("SurfaceGui", { Adornee = dimPart, Face = Enum.NormalId.Front, AlwaysOnTop = true,
		LightInfluence = 0, ResetOnSpawn = false }, playerGui)
	dim = box(dimGui, 0, 0, 0, 0, Color3.new(0, 0, 0), 1)
	dim.Size = UDim2.fromScale(1, 1)
end

local hud, topButton
local REST, HOVER = Color3.fromRGB(18, 18, 21), Color3.fromRGB(34, 35, 41)
if not POPUP then
pcall(function()
	local node = game:GetService("CoreGui")
	for _, child in ipairs({ "TopBarApp", "TopBarApp", "TopBarFrame", "TopLeftFrame", "Controls" }) do
		node = assert(node:WaitForChild(child, 3))
	end
	local previous = node:FindFirstChild(ID)
	if previous then previous:Destroy() end
	local clone = assert(node:WaitForChild("TriggerPoint", 3)):Clone()
	clone.Name, clone.LayoutOrder = ID, 9999
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d.Name == "Hover" or d.Name == "Highlight" or d.Name == "HoverLayer" or d.Name == "Icon" then
			d:Destroy()
		end
	end
	clone.Image, clone.ImageTransparency, clone.AutoButtonColor = "", 1, false
	clone.Parent = node
	topButton = clone
end)
if not topButton then
	hud = make("ScreenGui", { Name = ID, ResetOnSpawn = false, IgnoreGuiInset = true }, playerGui)
	topButton = make("ImageButton", { Position = UDim2.fromOffset(116, 11), Size = UDim2.fromOffset(44, 44) }, hud)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, topButton)
end
topButton.BackgroundColor3, topButton.BackgroundTransparency = REST, 0.08
if logoImage then
	make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28), Image = logoImage, ZIndex = 5 }, topButton)
else
	text(topButton, (config.Title or "UI"):match(utf8.charpattern), 0, 0, 44, 44, 22, WHITE,
		Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
end
topButton.MouseEnter:Connect(function() tween(topButton, { BackgroundColor3 = HOVER }) end)
topButton.MouseLeave:Connect(function() tween(topButton, { BackgroundColor3 = REST }) end)
end
if not topButton then
	topButton = make("TextButton", { Text = "", Visible = false, BackgroundTransparency = 1 }, gui)
end

local alpha, target, closing = 0, 1, false
local records = {}
local function snapshot()
	table.clear(records)
	gather(root, records)
end
local function applyFade(a)
	for _, r in ipairs(records) do r[1][r[2]] = 1 - (1 - r[3]) * a end
	if blur then blur.Size = (config.Blur or 20) * a end
	if dim then dim.BackgroundTransparency = 1 - 0.4 * a end
end

local closeSearch = function() end
local function setVisible(value)
	if closing then return end
	finishFade()
	if alpha >= 1 then snapshot() end
	target = value and 1 or 0
	closeSearch()
	part.CanQuery = value
	if value then
		gui.Enabled = true
		if dimGui then dimGui.Enabled = true end
	end
end
local function toggle() setVisible(target == 0) end
topButton.Activated:Connect(toggle)

function Window:SetVisible(value) setVisible(value) end
function Window:Show() setVisible(true) end
function Window:Hide() setVisible(false) end

function Window:BindConfig(id, get, set)
	registry[id] = { get = get, set = set }
end

function Window:BindConfig(id, get, set)
	registry[id] = { get = get, set = set }
end

-- centered overlay panels, styled like the search overlay, for editing configs
local panelOverlay, panelOnClose
local function closePanel()
	if not panelOverlay then return end
	local old, onClose = panelOverlay, panelOnClose
	panelOverlay, panelOnClose = nil, nil
	if onClose then pcall(onClose) end
	tween(old, { GroupTransparency = 1 }, 0.25)
	if blur and target == 1 then tween(blur, { Size = config.Blur or 20 }, 0.25) end
	task.delay(0.26, function() old:Destroy() end)
end

function Window:OpenPanel(o)
	o = o or {}
	closePanel()
	local wide, tall = 600, HEIGHT - 60
	local overlay = make("CanvasGroup", { Size = UDim2.fromOffset(WIDTH, HEIGHT), GroupTransparency = 1, ZIndex = 20 }, root)
	local scrim = make("TextButton", { Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.08 }, overlay)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, scrim)
	scrim.Activated:Connect(function() closePanel() end)
	local panel = make("Frame", { Position = UDim2.fromOffset((WIDTH - wide) / 2, (HEIGHT - tall) / 2),
		Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = BASE, ZIndex = 3 }, overlay)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
	make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1.5 }, panel)
	text(panel, o.Title or "", 18, 12, wide - 110, 28, 18, WHITE, Enum.Font.BuilderSansBold)
	local closeBtn = button(panel, "", wide - 48, 10, 36, 30)
	closeBtn.Text = ""
	for _, angle in ipairs({ 45, -45 }) do
		local bar = box(closeBtn, 18, 15, 13, 2, WHITE, 0, 1)
		bar.AnchorPoint, bar.Rotation = Vector2.new(0.5, 0.5), angle
	end
	closeBtn.Activated:Connect(function() closePanel() end)
	local scroll = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 48), Size = UDim2.fromOffset(wide - 28, tall - 62),
		CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
	local pitems = {}
	local pfull = wide - 76
	local phalf = math.floor((pfull - 9) / 2)
	local preflow
	local function padd(height, half)
		local item = { frame = box(scroll, 30, 12, half and phalf or pfull, height, WHITE, 1), height = height, half = half }
		table.insert(pitems, item)
		preflow()
		return item.frame, item
	end
	preflow = function()
		local left, right = 12, 12
		for _, item in ipairs(pitems) do
			if item.visible == false then continue end
			local x, y
			if item.half then
				item.column = item.column or (if left <= right then 1 else 2)
				if item.column == 1 then
					x, y = 30, left
					left += item.height + 12
				else
					x, y = 30 + phalf + 9, right
					right += item.height + 12
				end
			else
				x, y = 30, math.max(left, right)
				left = y + item.height + 12
				right = left
			end
			tween(item.frame, { Position = UDim2.fromOffset(x, y) }, 0.25)
		end
		tween(scroll, { CanvasSize = UDim2.fromOffset(0, math.max(left, right) + 12) }, 0.25)
	end
	local createGroup = makeGroupFactory(padd, preflow, function() end, { full = pfull, half = phalf })
	panelOnClose = o.OnClose
	panelOverlay = overlay
	tween(overlay, { GroupTransparency = 0 }, 0.3)
	if blur then tween(blur, { Size = (config.Blur or 20) + 12 }, 0.3) end
	return {
		CreateGroup = function(_, title, full)
			return createGroup(title, full)
		end,
	}
end

local function keyPressed()
	if keyHeld or capturing then return end
	keyHeld = true
	if not UIS:GetFocusedTextBox() then toggle() end
end
local keyConnection = not POPUP and UIS.InputBegan:Connect(function(input)
	if input.KeyCode == toggleKey then keyPressed() end
end) or nil

if not POPUP then
do
	local searchKey = config.SearchKey
	if searchKey == nil then searchKey = Enum.KeyCode.Tab end
	local overlay, field, move, choose

	local function goTo(entry)
		closeSearch()
		local name = entry.tab
		if GROUPS[name] and not entry.target then name = GROUPS[name][1] end
		local parent = PARENT[name]
		if parent and not open[parent] then toggleGroup(parent) end
		show(name)
		if not entry.target then return end
		if entry.reveal then entry.reveal() end
		task.delay(0.45, function()
			local target, scroll = entry.target, entry.scroll
			if current ~= name or not target.Parent then return end
			local y = (target.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y) / QUALITY
			local lowest = math.max(0, scroll.CanvasSize.Y.Offset - SCROLLH)
			tween(scroll, { CanvasPosition = Vector2.new(0, math.clamp(y - 40, 0, lowest) * QUALITY) }, 0.35)
		end)
	end

	local function path(tabName)
		return PARENT[tabName] and PARENT[tabName] .. " › " .. tabName or tabName
	end
	local function find(query)
		query = query:lower()
		local found, order, seen = {}, 0, {}
		local function consider(entry, label, where)
			local at = label:lower():find(query, 1, true)
			local score = at == 1 and 1 or at and 2 or where:lower():find(query, 1, true) and 3
			local key = entry.tab .. "/" .. label
			if not score or seen[key] then return end
			seen[key] = true
			order += 1
			table.insert(found, { entry = entry, label = label, score = score, order = order })
		end
		for _, tabName in ipairs(ORDER) do
			if not GROUPS[tabName] then consider({ tab = tabName }, tabName, path(tabName)) end
		end
		for _, entry in ipairs(searchIndex) do
			if query ~= "" or entry.kind == "section" then
				local label = type(entry.label) == "function" and entry.label() or entry.label
				consider(entry, label, path(entry.tab) .. (entry.under and " › " .. entry.under or ""))
			end
		end
		table.sort(found, function(a, b)
			if query ~= "" and a.score ~= b.score then return a.score < b.score end
			return a.order < b.order
		end)
		return found
	end

	local function ease(object, goal, duration)
		TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
	end

	closeSearch = function()
		if not overlay then return end
		local old, box_ = overlay, field
		overlay, field, move, choose = nil, nil, nil, nil
		box_.TextEditable = false
		box_:ReleaseFocus()
		ease(old, { GroupTransparency = 1 }, 0.3)
		if target == 1 and not closing then ease(blur, { Size = config.Blur or 20 }, 0.3) end
		task.delay(0.3, function() old:Destroy() end)
	end

	local function openSearch()
		if target == 0 then setVisible(true) end
		overlay = make("CanvasGroup", { Size = UDim2.fromOffset(WIDTH, HEIGHT), GroupTransparency = 1, ZIndex = 20 }, root)
		local scrim = make("TextButton", { Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.2 }, overlay)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, scrim)
		scrim.Activated:Connect(function() closeSearch() end)

		local panel = make("TextButton", { Text = "", Position = UDim2.fromOffset(WIDTH / 2, 40),
			AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(440, 340), BackgroundColor3 = BASE,
			BackgroundTransparency = 0, ZIndex = 3 }, overlay)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
		local bar = box(panel, 12, 12, 416, 42, WHITE, 0.95, 10)
		field = make("TextBox", { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(388, 42), Text = "",
			PlaceholderText = "Search tabs and settings...", PlaceholderColor3 = GREY, TextColor3 = WHITE, TextSize = 15,
			Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
			ClipsDescendants = true }, bar)
		local holder = make("CanvasGroup", { Position = UDim2.fromOffset(12, 68), Size = UDim2.fromOffset(416, 256) }, panel)
		local fade = make("UIGradient", { Rotation = 90 }, holder)
		local list = make("ScrollingFrame", { Size = UDim2.fromOffset(416, 256),
			CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE,
			ScrollBarImageTransparency = 0.6, ScrollingDirection = Enum.ScrollingDirection.Y }, holder)

		local results, rows, selected = {}, {}, 1
		local glide
		local function select(index, follow)
			if #rows == 0 then return end
			selected = (index - 1) % #rows + 1
			local spot = UDim2.fromOffset(0, (selected - 1) * 38)
			if glide.BackgroundTransparency == 1 then glide.Position = spot end
			tween(glide, { Position = spot, BackgroundTransparency = 0.94 }, 0.25)
			for i, row in ipairs(rows) do
				tween(row:FindFirstChildOfClass("TextLabel"), { TextColor3 = i == selected and WHITE or GREY }, 0.25)
			end
			if follow then
				local top, offset = (selected - 1) * 38, list.CanvasPosition.Y / QUALITY
				offset = math.clamp(offset, math.max(0, top + 36 - 256), top)
				list.CanvasPosition = Vector2.new(0, offset * QUALITY)
			end
		end
		local function shade()
			local offset = list.CanvasPosition.Y / QUALITY
			local range = #rows * 38 - 256
			local top = math.clamp(offset / 20, 0, 1)
			local bottom = math.clamp((range - offset) / 20, 0, 1)
			fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, top), NumberSequenceKeypoint.new(0.16, 0),
				NumberSequenceKeypoint.new(0.84, 0), NumberSequenceKeypoint.new(1, bottom) })
			for i, row in ipairs(rows) do
				local center = (i - 1) * 38 + 18 - offset
				local near = top * (1 - math.clamp(center / 70, 0, 1))
				local far = bottom * (1 - math.clamp((256 - center) / 70, 0, 1))
				row:FindFirstChildOfClass("UIScale").Scale = 1 - 0.03 * math.max(near, far)
			end
		end
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(shade)
		local function draw()
			for _, child in ipairs(list:GetChildren()) do child:Destroy() end
			results, rows, selected = find(field.Text), {}, 1
			glide = box(list, 0, 0, 408, 36, WHITE, 1, 8)
			glide.ZIndex = 1
			for i, result in ipairs(results) do
				local row = button(list, "", 204, (i - 1) * 38 + 18, 408, 36)
				row.AnchorPoint = Vector2.new(0.5, 0.5)
				make("UIScale", {}, row)
				text(row, result.label, 12, 0, 384, 36, 14, GREY)
				row.MouseEnter:Connect(function() select(i) end)
				row.Activated:Connect(function()
					if overlay then goTo(result.entry) end
				end)
				rows[i] = row
			end
			if #results == 0 then
				text(list, "Nothing found", 0, 20, 408, 20, 14, GREY, nil, Enum.TextXAlignment.Center)
			end
			list.CanvasSize = UDim2.fromOffset(0, #results * 38)
			list.CanvasPosition = Vector2.zero
			shade()
		end
		list.MouseLeave:Connect(function() tween(glide, { BackgroundTransparency = 1 }) end)
		move = function(direction)
			if glide.BackgroundTransparency == 1 then
				select(selected, true)
			else
				select(selected + direction, true)
			end
		end
		choose = function()
			if results[selected] then goTo(results[selected].entry) end
		end
		field:GetPropertyChangedSignal("Text"):Connect(function()
			if field.Text:find("\t") then
				field.Text = field.Text:gsub("\t", "")
				return
			end
			draw()
		end)
		field.FocusLost:Connect(function(enter)
			if enter and choose then choose() end
		end)
		draw()

		ease(overlay, { GroupTransparency = 0 }, 0.35)
		ease(blur, { Size = (config.Blur or 20) + 12 }, 0.35)
		local mine = field
		task.defer(function()
			if field == mine then mine:CaptureFocus() end
		end)
	end

	local connection = UIS.InputBegan:Connect(function(input)
		if closing or not searchKey then return end
		if input.KeyCode == searchKey and searchKey ~= toggleKey then
			if overlay then
				closeSearch()
			elseif target == 1 and not capturing and not UIS:GetFocusedTextBox() then
				openSearch()
			end
		elseif overlay and input.KeyCode == Enum.KeyCode.Down then
			move(1)
		elseif overlay and input.KeyCode == Enum.KeyCode.Up then
			move(-1)
		end
	end)
	table.insert(restore, function() connection:Disconnect() end)
end
end

local dragOffset, dragState = Vector2.zero, nil
local uiScale, resizeState = 1, nil
local function pressDrag(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 or alpha <= 0 or dragState then return end
	if dragging or UIS:GetFocusedTextBox() then return end
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local viewHeight = 2 * DISTANCE * math.tan(math.rad(camera.FieldOfView) / 2)
	local viewWidth = viewHeight * screen.X / screen.Y
	local width = math.min(viewWidth * 0.48, viewHeight * 0.62 * WIDTH / HEIGHT) * uiScale
	local half = Vector2.new(width / viewWidth * screen.X, width * HEIGHT / WIDTH / viewHeight * screen.Y) / 2
	local center = Vector2.new(screen.X / 2 + dragOffset.X / viewWidth * screen.X,
		screen.Y / 2 - dragOffset.Y / viewHeight * screen.Y)
	local mouse = UIS:GetMouseLocation()
	local bandBottom = center.Y - half.Y + 46
	if mouse.Y >= center.Y - half.Y - 6 and mouse.Y <= bandBottom and math.abs(mouse.X - center.X) <= half.X then
		dragState = {
			ax = mouse.X - center.X,
			ay = mouse.Y - center.Y,
			vw = viewWidth,
			vh = viewHeight,
		}
	end
end
local function startDrag(input)
	if alpha <= 0 or dragState or dragging or UIS:GetFocusedTextBox() then return end
	if not input or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local viewHeight = 2 * DISTANCE * math.tan(math.rad(camera.FieldOfView) / 2)
	local viewWidth = viewHeight * screen.X / screen.Y
	local mouse = UIS:GetMouseLocation()
	dragState = {
		ax = mouse.X - screen.X / 2,
		ay = mouse.Y - screen.Y / 2,
		vw = viewWidth,
		vh = viewHeight,
	}
end
UIS.InputBegan:Connect(pressDrag)
background.InputBegan:Connect(pressDrag)
titleRow.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then startDrag() end
end)
for _, letter in ipairs(letters) do
	letter.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then startDrag() end
	end)
end

local releaseConnection = UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = nil
		dragState = nil
		resizeState = nil
	end
end)

local function cleanup()
	RunService:UnbindFromRenderStep("GridPanel_" .. ID)
	if keyConnection then keyConnection:Disconnect() end
	releaseConnection:Disconnect()
	for _, undo in ipairs(restore) do undo() end
	topButton:Destroy()
	for _, object in ipairs({ gui, part, dimGui, dimPart, blur }) do
		if object then object:Destroy() end
	end
	if hud then hud:Destroy() end
	env[ID] = nil
end
env[ID] = cleanup

local function windowButton(x, size, hoverColor, angles)
	local b = button(root, "", x, 26 - (size + 10) / 2, size + 12, size + 10)
	local bars = {}
	for _, angle in ipairs(angles) do
		local bar = box(b, (size + 12) / 2, (size + 10) / 2, size * 0.8, 2, WHITE, 0, 1)
		bar.AnchorPoint, bar.Rotation = Vector2.new(0.5, 0.5), angle
		table.insert(bars, bar)
	end
	local function paint(color)
		for _, bar in ipairs(bars) do tween(bar, { BackgroundColor3 = color }, 0.3) end
	end
	b.MouseEnter:Connect(function() paint(hoverColor) end)
	b.MouseLeave:Connect(function() paint(WHITE) end)
	return b
end
windowButton(WIDTH - 80, 18, Color3.fromRGB(70, 140, 255), { 0 }).Activated:Connect(function() setVisible(false) end)
windowButton(WIDTH - 46, 22, Color3.fromRGB(240, 65, 75), { 45, -45 }).Activated:Connect(function()
	setVisible(false)
	topButton.Visible = false
	closing = true
end)

local ready = false
if not POPUP then
	task.defer(function() note("Press " .. toggleKey.Name .. " to show or hide the UI") end)
end

local MAX_TILT = config.Tilt or 1.5
local tilt, tiltSpeed = Vector2.zero, Vector2.zero

	-- corner grip: an L along the border (bottom line, curve, right line)
	local gripLineH = box(root, WIDTH - 98, HEIGHT - 13, 74, 2, GREY, 0.4, 1)
	local gripCurve = make("Frame", { Position = UDim2.fromOffset(WIDTH - 26, HEIGHT - 26), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1 }, root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, gripCurve)
	make("UIStroke", { Color = GREY, Transparency = 0.4, Thickness = 2 }, gripCurve)
	local gripLineV = box(root, WIDTH - 13, HEIGHT - 98, 2, 74, GREY, 0.4, 1)
	local grip = button(root, "", WIDTH - 34, HEIGHT - 34, 30, 30)
	grip.ZIndex = 15
	grip.BackgroundTransparency = 1
	grip.MouseEnter:Connect(function()
		tween(gripLineH, { BackgroundTransparency = 0 })
		tween(gripLineV, { BackgroundTransparency = 0 })
		tween(gripCurve.UIStroke, { Transparency = 0 })
	end)
	grip.MouseLeave:Connect(function()
		tween(gripLineH, { BackgroundTransparency = 0.4 })
		tween(gripLineV, { BackgroundTransparency = 0.4 })
		tween(gripCurve.UIStroke, { Transparency = 0.4 })
	end)
	grip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local mouse = UIS:GetMouseLocation()
			resizeState = { start = uiScale, mx = mouse.X, my = mouse.Y }
		end
	end)

RunService:BindToRenderStep("GridPanel_" .. ID, Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not ready then
		ready = true
		for _, paint in ipairs(repaints) do paint(true) end
		snapshot()
		applyFade(0)
	end
	if not POPUP and UIS:IsKeyDown(toggleKey) then keyPressed() else keyHeld = false end
	for _, update in ipairs(timers) do update() end
	stepFade(dt)
	if alpha ~= target then
		alpha = target > alpha and math.min(1, alpha + dt / 0.35) or math.max(0, alpha - dt / 0.35)
		applyFade(alpha)
		if alpha == 1 then
			for _, paint in ipairs(repaints) do paint() end
		end
		if alpha == 0 then
			if closing then cleanup() return end
			gui.Enabled = false
			if dimGui then dimGui.Enabled = false end
		end
	end
	if alpha == 0 then return end
	updateShimmer()
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local viewHeight = 2 * DISTANCE * math.tan(math.rad(camera.FieldOfView) / 2)
	local width = math.min(viewHeight * screen.X / screen.Y * 0.48, viewHeight * 0.62 * WIDTH / HEIGHT)
	local size = Vector3.new(width, width * HEIGHT / WIDTH, 0.05)

	local onScreen = width / (viewHeight * screen.X / screen.Y) * screen.X
	local wanted = math.clamp(math.floor(onScreen * 1.15 / WIDTH * 20 + 0.5) / 20, 1, 8)
	if wanted ~= QUALITY then
		QUALITY = wanted
		rootScale.Scale = wanted
		gui.CanvasSize = Vector2.new(WIDTH, HEIGHT) * wanted
	end

	local mouse = UIS:GetMouseLocation()
	local goal = Vector2.new(math.clamp(mouse.X / screen.X * 2 - 1, -1, 1), math.clamp(mouse.Y / screen.Y * 2 - 1, -1, 1))
	if resizeState then
		uiScale = math.clamp(resizeState.start + (mouse.X - resizeState.mx) / 300 + (mouse.Y - resizeState.my) / 300,
			0.6, 1.6)
	elseif dragState then
		if UIS:GetFocusedTextBox() or dragging then
			dragState = nil
		else
			dragOffset = Vector2.new(
				(mouse.X - dragState.ax - screen.X / 2) / screen.X * dragState.vw,
				(screen.Y / 2 - (mouse.Y - dragState.ay)) / screen.Y * dragState.vh)
			local maxX = math.max(0, (viewHeight * screen.X / screen.Y - size.X) / 2)
			local maxY = math.max(0, (viewHeight - size.Y) / 2)
			if maxX > 0 and math.abs(dragOffset.X) >= maxX * 0.8 then
				dragOffset = Vector2.new(math.sign(dragOffset.X) * maxX, dragOffset.Y)
			end
			if maxY > 0 and math.abs(dragOffset.Y) >= maxY * 0.8 then
				dragOffset = Vector2.new(dragOffset.X, math.sign(dragOffset.Y) * maxY)
			end
			dragOffset = Vector2.new(math.clamp(dragOffset.X, -maxX, maxX), math.clamp(dragOffset.Y, -maxY, maxY))
			goal = tilt
		end
	end
	local step = math.min(dt, 1 / 30)
	tiltSpeed += ((goal - tilt) * 140 - tiltSpeed * 18) * step
	tilt += tiltSpeed * step
	local cf = camera.CFrame * CFrame.new(0, 0, -DISTANCE) * CFrame.new(dragOffset.X, dragOffset.Y, 0)
		* CFrame.Angles(math.rad(tilt.Y * MAX_TILT), math.pi + math.rad(tilt.X * MAX_TILT), 0)
	part.Size, part.CFrame = size, cf
	dimPart.Size = Vector3.new(viewHeight * screen.X / screen.Y * 2, viewHeight * 2, 0.05)
	dimPart.CFrame = camera.CFrame * CFrame.new(0, 0, -(DISTANCE + 2)) * CFrame.Angles(0, math.pi, 0)

	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local origin = cf:PointToObjectSpace(ray.Origin)
	local direction = cf:VectorToObjectSpace(ray.Direction)
	local hit = origin + direction * ((-size.Z / 2 - origin.Z) / direction.Z)
	local point = Vector2.new((0.5 - hit.X / size.X) * WIDTH, (0.5 - hit.Y / size.Y) * HEIGHT)

	if dragging then dragging(point.X) end
	lastPoint = point
	glowAt = glowAt:Lerp(point - Vector2.new(161, 0), math.min(1, dt * 14))
	glow.Position = UDim2.fromOffset(glowAt.X, glowAt.Y)
end)

return Window
end

return Library

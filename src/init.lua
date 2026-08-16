--!nocheck
-- iOSx UI Library
-- Functional, non-OOP Roblox Luau UI library for Studio and executor environments.

local GlobalEnvironment = (type(getgenv) == "function" and getgenv()) or _G
if type(GlobalEnvironment.__IOSX_UI_LIBRARY__) == "table"
	and GlobalEnvironment.__IOSX_UI_LIBRARY__.__alive == true then
	warn("iOSx existing instance detected; reusing the active library")
	return GlobalEnvironment.__IOSX_UI_LIBRARY__
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local iOS = {
	Version = "1.0.0",
	Build = "2026.08.16",
	API_VERSION = 1,
	__alive = true,
	Settings = {
		AllowMultipleWindows = true,
		ReplaceExisting = false,
		DeveloperNotifications = true,
	},
}

local Core = {}
local Components = {}
local Services = {}
local Utils = {}

local State = {
	NextId = 0,
	Root = nil,
	Layers = {},
	Windows = {},
	Elements = {},
	Flags = {},
	FlagHandles = {},
	Themes = {},
	ThemeName = "Dark",
	Theme = nil,
	ThemeBindings = {},
	Tweens = setmetatable({}, { __mode = "k" }),
	Connections = {},
	Signals = {},
	Hotkeys = {},
	Keybinds = {},
	Pointer = nil,
	MemoryConfigs = {},
	AutoSave = nil,
	Locales = {},
	Language = "en",
	ComponentRegistry = {},
	CustomComponents = {},
	ReducedMotion = false,
	UIScale = 1,
	Debug = false,
	Ready = false,
	ActiveWindow = nil,
	Tooltip = nil,
	AcrylicUsers = 0,
	BlurEffect = nil,
}

local Z = {
	Base = 10,
	Sidebar = 20,
	Dropdown = 100,
	Popover = 120,
	ContextMenu = 140,
	Sheet = 160,
	Modal = 180,
	Notification = 220,
	Tooltip = 260,
}

local function debugLog(...)
	if State.Debug then
		print("[iOSx]", ...)
	end
end

local function warnLog(...)
	warn("[iOSx]", ...)
end

local function shallowCopy(source)
	local copy = {}
	for key, value in pairs(source or {}) do
		copy[key] = value
	end
	return copy
end

local function merge(defaults, options)
	local result = shallowCopy(defaults)
	for key, value in pairs(options or {}) do
		result[key] = value
	end
	return result
end

local function clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

local function round(value, increment)
	increment = increment or 1
	if increment == 0 then
		return value
	end
	return math.floor((value / increment) + 0.5) * increment
end

local function arrayFind(array, target)
	for index, value in ipairs(array or {}) do
		if value == target then
			return index
		end
	end
	return nil
end

local function removeValue(array, target)
	local index = arrayFind(array, target)
	if index then
		table.remove(array, index)
		return true
	end
	return false
end

local function nextId(prefix)
	State.NextId += 1
	return string.format("%s_%d", prefix or "Handle", State.NextId)
end

local function isInstance(value)
	return typeof(value) == "Instance"
end

local function safeDestroy(instance)
	if isInstance(instance) then
		pcall(function()
			instance:Destroy()
		end)
	end
end

local function new(className, properties, children)
	local instance = Instance.new(className)
	local parent = properties and properties.Parent
	for property, value in pairs(properties or {}) do
		if property ~= "Parent" then
			local ok, err = pcall(function()
				instance[property] = value
			end)
			if not ok then
				warnLog("Could not set", className .. "." .. tostring(property), err)
			end
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent, radius)
	return new("UICorner", {
		CornerRadius = UDim.new(0, radius or 12),
		Parent = parent,
	})
end

local function padding(parent, left, right, top, bottom)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, left or 0),
		PaddingRight = UDim.new(0, right or left or 0),
		PaddingTop = UDim.new(0, top or left or 0),
		PaddingBottom = UDim.new(0, bottom or top or left or 0),
		Parent = parent,
	})
end

local function listLayout(parent, spacing, horizontal)
	return new("UIListLayout", {
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		HorizontalAlignment = horizontal and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, spacing or 0),
		Parent = parent,
	})
end

local function newMaid()
	return { Tasks = {}, Cleaned = false }
end

local function maidGive(maid, taskItem)
	if taskItem == nil then
		return taskItem
	end
	if maid.Cleaned then
		if typeof(taskItem) == "RBXScriptConnection" then
			taskItem:Disconnect()
		elseif isInstance(taskItem) then
			taskItem:Destroy()
		elseif type(taskItem) == "function" then
			taskItem()
		end
		return taskItem
	end
	table.insert(maid.Tasks, taskItem)
	return taskItem
end

local function maidClean(maid)
	if not maid or maid.Cleaned then
		return
	end
	maid.Cleaned = true
	for index = #maid.Tasks, 1, -1 do
		local taskItem = maid.Tasks[index]
		maid.Tasks[index] = nil
		pcall(function()
			local itemType = typeof(taskItem)
			if itemType == "RBXScriptConnection" then
				taskItem:Disconnect()
			elseif itemType == "Instance" then
				taskItem:Destroy()
			elseif itemType == "Tween" then
				taskItem:Cancel()
			elseif type(taskItem) == "function" then
				taskItem()
			elseif type(taskItem) == "table" and type(taskItem.Disconnect) == "function" then
				taskItem.Disconnect()
			elseif type(taskItem) == "table" and type(taskItem.Destroy) == "function" then
				taskItem.Destroy()
			end
		end)
	end
end

local function safeCall(callback, ...)
	if type(callback) ~= "function" then
		return true, nil
	end
	local arguments = table.pack(...)
	local ok, result = pcall(function()
		return callback(table.unpack(arguments, 1, arguments.n))
	end)
	if not ok then
		warnLog("Callback error:", result)
		if iOS.Settings.DeveloperNotifications and iOS.Notify then
			task.defer(function()
				iOS.Notify({
					Title = "Callback error",
					Content = tostring(result),
					Type = "Error",
					Duration = 5,
				})
			end)
		end
	end
	return ok, result
end

local function connect(signal, callback, maid)
	local connection = signal:Connect(callback)
	table.insert(State.Connections, connection)
	if maid then
		maidGive(maid, connection)
	end
	return connection
end

local function makeSignal(name)
	local listeners = {}
	local signal = {}
	function signal.Connect(callback)
		local token = { Connected = true, Callback = callback }
		table.insert(listeners, token)
		return {
			Disconnect = function()
				token.Connected = false
				removeValue(listeners, token)
			end,
		}
	end
	function signal.Fire(...)
		for _, token in ipairs(shallowCopy(listeners)) do
			if token.Connected then
				task.spawn(safeCall, token.Callback, ...)
			end
		end
	end
	function signal.Destroy()
		for _, token in ipairs(listeners) do
			token.Connected = false
		end
		table.clear(listeners)
	end
	State.Signals[name] = signal
	return signal
end

local function getSignal(name)
	return State.Signals[name] or makeSignal(name)
end

local function makeHandle(kind, instance, metadata)
	local handle = {
		Id = nextId(kind),
		Type = kind,
	}
	metadata = metadata or {}
	metadata.Handle = handle
	metadata.Instance = instance
	metadata.Type = kind
	metadata.Maid = metadata.Maid or newMaid()
	State.Elements[handle.Id] = metadata
	debugLog("created", kind, handle.Id)
	return handle, metadata
end

local function getMeta(handle, expectedType)
	if type(handle) ~= "table" or type(handle.Id) ~= "string" then
		return nil
	end
	local metadata = State.Elements[handle.Id]
	if expectedType and metadata and metadata.Type ~= expectedType then
		return nil
	end
	return metadata
end

local Styles = {
	Fast = { Duration = 0.12, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
	Normal = { Duration = 0.22, Style = Enum.EasingStyle.Quint, Direction = Enum.EasingDirection.Out },
	Slow = { Duration = 0.38, Style = Enum.EasingStyle.Quint, Direction = Enum.EasingDirection.Out },
	Spring = { Duration = 0.42, Style = Enum.EasingStyle.Back, Direction = Enum.EasingDirection.Out },
	Bounce = { Duration = 0.48, Style = Enum.EasingStyle.Bounce, Direction = Enum.EasingDirection.Out },
	Fade = { Duration = 0.2, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
	Slide = { Duration = 0.25, Style = Enum.EasingStyle.Quint, Direction = Enum.EasingDirection.Out },
	Scale = { Duration = 0.28, Style = Enum.EasingStyle.Back, Direction = Enum.EasingDirection.Out },
}

function Utils.Tween(instance, durationOrPreset, properties, style, direction)
	if not isInstance(instance) then
		return nil
	end
	local preset = type(durationOrPreset) == "string" and Styles[durationOrPreset] or nil
	local duration = preset and preset.Duration or tonumber(durationOrPreset) or Styles.Normal.Duration
	local easingStyle = style or (preset and preset.Style) or Enum.EasingStyle.Quint
	local easingDirection = direction or (preset and preset.Direction) or Enum.EasingDirection.Out
	if State.ReducedMotion then
		duration = 0
	end
	local previous = State.Tweens[instance]
	if previous then
		pcall(function()
			previous:Cancel()
		end)
	end
	if duration <= 0 then
		for property, value in pairs(properties) do
			instance[property] = value
		end
		return nil
	end
	local tween = TweenService:Create(instance, TweenInfo.new(duration, easingStyle, easingDirection), properties)
	State.Tweens[instance] = tween
	tween:Play()
	connect(tween.Completed, function()
		if State.Tweens[instance] == tween then
			State.Tweens[instance] = nil
		end
	end)
	return tween
end

iOS.Tween = Utils.Tween

local function color(r, g, b)
	return Color3.fromRGB(r, g, b)
end

State.Themes = {
	Light = {
		Background = color(242, 242, 247), SecondaryBackground = color(250, 250, 252), Card = color(255, 255, 255),
		CardHover = color(246, 246, 249), Text = color(22, 22, 24), SubText = color(102, 102, 110),
		Accent = color(0, 122, 255), AccentSecondary = color(90, 180, 255), Border = color(214, 214, 220),
		Shadow = color(30, 30, 40), Success = color(52, 199, 89), Warning = color(255, 149, 0), Danger = color(255, 59, 48),
	},
	Dark = {
		Background = color(20, 20, 23), SecondaryBackground = color(28, 28, 32), Card = color(38, 38, 43),
		CardHover = color(48, 48, 55), Text = color(246, 246, 248), SubText = color(174, 174, 182),
		Accent = color(10, 132, 255), AccentSecondary = color(100, 190, 255), Border = color(63, 63, 70),
		Shadow = color(0, 0, 0), Success = color(48, 209, 88), Warning = color(255, 159, 10), Danger = color(255, 69, 58),
	},
	Midnight = {
		Background = color(8, 13, 23), SecondaryBackground = color(13, 21, 35), Card = color(19, 30, 48),
		CardHover = color(27, 42, 65), Text = color(238, 244, 255), SubText = color(146, 165, 194),
		Accent = color(67, 137, 255), AccentSecondary = color(112, 178, 255), Border = color(42, 61, 88),
		Shadow = color(0, 3, 10), Success = color(53, 210, 126), Warning = color(255, 181, 71), Danger = color(255, 92, 106),
	},
	OLED = {
		Background = color(0, 0, 0), SecondaryBackground = color(7, 7, 7), Card = color(14, 14, 14),
		CardHover = color(25, 25, 25), Text = color(255, 255, 255), SubText = color(165, 165, 170),
		Accent = color(10, 132, 255), AccentSecondary = color(94, 190, 255), Border = color(42, 42, 44),
		Shadow = color(0, 0, 0), Success = color(48, 209, 88), Warning = color(255, 159, 10), Danger = color(255, 69, 58),
	},
	Blue = {
		Background = color(218, 236, 255), SecondaryBackground = color(232, 244, 255), Card = color(247, 251, 255),
		CardHover = color(226, 241, 255), Text = color(18, 49, 85), SubText = color(75, 108, 144),
		Accent = color(0, 102, 225), AccentSecondary = color(55, 154, 255), Border = color(169, 206, 243),
		Shadow = color(30, 80, 130), Success = color(42, 181, 102), Warning = color(238, 141, 0), Danger = color(235, 62, 62),
	},
	Purple = {
		Background = color(29, 22, 42), SecondaryBackground = color(39, 29, 56), Card = color(51, 38, 70),
		CardHover = color(63, 48, 85), Text = color(249, 244, 255), SubText = color(190, 172, 210),
		Accent = color(175, 82, 222), AccentSecondary = color(205, 129, 255), Border = color(86, 65, 108),
		Shadow = color(10, 5, 18), Success = color(58, 210, 115), Warning = color(255, 174, 45), Danger = color(255, 77, 91),
	},
	Rose = {
		Background = color(45, 23, 31), SecondaryBackground = color(58, 29, 40), Card = color(72, 38, 50),
		CardHover = color(88, 47, 61), Text = color(255, 244, 247), SubText = color(220, 174, 188),
		Accent = color(255, 55, 95), AccentSecondary = color(255, 120, 149), Border = color(108, 64, 79),
		Shadow = color(18, 5, 10), Success = color(58, 205, 111), Warning = color(255, 177, 55), Danger = color(255, 69, 58),
	},
	Green = {
		Background = color(18, 38, 30), SecondaryBackground = color(24, 49, 39), Card = color(31, 62, 49),
		CardHover = color(40, 76, 61), Text = color(241, 255, 248), SubText = color(164, 205, 184),
		Accent = color(48, 209, 88), AccentSecondary = color(103, 232, 139), Border = color(59, 98, 79),
		Shadow = color(4, 17, 11), Success = color(48, 209, 88), Warning = color(255, 174, 45), Danger = color(255, 75, 70),
	},
	Red = {
		Background = color(43, 20, 20), SecondaryBackground = color(56, 26, 26), Card = color(70, 34, 34),
		CardHover = color(86, 43, 43), Text = color(255, 245, 245), SubText = color(218, 173, 173),
		Accent = color(255, 69, 58), AccentSecondary = color(255, 124, 116), Border = color(106, 59, 59),
		Shadow = color(18, 4, 4), Success = color(52, 205, 100), Warning = color(255, 177, 55), Danger = color(255, 69, 58),
	},
	Monochrome = {
		Background = color(25, 25, 25), SecondaryBackground = color(34, 34, 34), Card = color(45, 45, 45),
		CardHover = color(57, 57, 57), Text = color(247, 247, 247), SubText = color(177, 177, 177),
		Accent = color(220, 220, 220), AccentSecondary = color(245, 245, 245), Border = color(72, 72, 72),
		Shadow = color(0, 0, 0), Success = color(190, 190, 190), Warning = color(210, 210, 210), Danger = color(240, 240, 240),
	},
	HighContrast = {
		Background = color(0, 0, 0), SecondaryBackground = color(0, 0, 0), Card = color(15, 15, 15),
		CardHover = color(30, 30, 30), Text = color(255, 255, 255), SubText = color(230, 230, 230),
		Accent = color(0, 170, 255), AccentSecondary = color(120, 220, 255), Border = color(255, 255, 255),
		Shadow = color(0, 0, 0), Success = color(0, 255, 120), Warning = color(255, 220, 0), Danger = color(255, 60, 60),
	},
}

State.Theme = State.Themes.Dark

local function bindTheme(instance, property, themeKey, transform)
	table.insert(State.ThemeBindings, {
		Instance = instance,
		Property = property,
		Key = themeKey,
		Transform = transform,
	})
	local value = State.Theme[themeKey]
	if transform then
		value = transform(value, State.Theme)
	end
	pcall(function()
		instance[property] = value
	end)
	return instance
end

local function refreshTheme()
	for index = #State.ThemeBindings, 1, -1 do
		local binding = State.ThemeBindings[index]
		if not binding.Instance or binding.Instance.Parent == nil then
			table.remove(State.ThemeBindings, index)
		else
			local value = State.Theme[binding.Key]
			if binding.Transform then
				value = binding.Transform(value, State.Theme)
			end
			pcall(function()
				binding.Instance[binding.Property] = value
			end)
		end
	end
	for _, metadata in pairs(State.Elements) do
		if type(metadata.ThemeRefresh) == "function" then
			pcall(metadata.ThemeRefresh)
		end
	end
end

function iOS.CreateTheme(name, values)
	assert(type(name) == "string" and name ~= "", "Theme name must be a non-empty string")
	assert(type(values) == "table", "Theme values must be a table")
	local base = shallowCopy(State.Themes.Dark)
	for key, value in pairs(values) do
		base[key] = value
	end
	State.Themes[name] = base
	return true
end

function iOS.SetTheme(name)
	local theme = State.Themes[name]
	if not theme then
		return false, "Unknown theme: " .. tostring(name)
	end
	State.ThemeName = name
	State.Theme = theme
	refreshTheme()
	getSignal("ThemeChanged").Fire(name, shallowCopy(theme))
	return true
end

function iOS.GetTheme()
	return State.ThemeName, shallowCopy(State.Theme)
end

function iOS.SetAccent(accent)
	if typeof(accent) ~= "Color3" then
		return false
	end
	State.Theme.Accent = accent
	refreshTheme()
	getSignal("ThemeChanged").Fire(State.ThemeName, shallowCopy(State.Theme))
	return true
end

local Icons = {
	home = "⌂", settings = "⚙", user = "●", search = "⌕", menu = "☰", close = "×",
	plus = "+", minus = "−", check = "✓", x = "×", warning = "!", info = "i",
	play = "▶", pause = "Ⅱ", trash = "⌫", copy = "⧉", save = "▣", folder = "▤",
	download = "⇣", upload = "⇡", ["chevron-right"] = "›", ["chevron-left"] = "‹",
	["chevron-down"] = "⌄", eye = "◉", ["eye-off"] = "⊘", lock = "◆", unlock = "◇",
	bell = "◔", palette = "◐", code = "</>", terminal = ">_", gamepad = "✣", wifi = "⌁",
	server = "▥", cpu = "▦", database = "▧", calendar = "□", clock = "◷", more = "•••",
}

function iOS.GetIcon(name)
	return Icons[string.lower(tostring(name or ""))] or tostring(name or "")
end

local Environment = {
	IsExecutor = type(getgenv) == "function" or type(identifyexecutor) == "function" or type(gethui) == "function",
	IsStudio = RunService:IsStudio(),
	ExecutorName = "Unknown",
	HasFileSystem = type(writefile) == "function" and type(readfile) == "function",
	HasClipboard = type(setclipboard) == "function",
}

if type(identifyexecutor) == "function" then
	local ok, name = pcall(identifyexecutor)
	if ok and name then
		Environment.ExecutorName = tostring(name)
	end
elseif syn then
	Environment.ExecutorName = "Synapse-compatible"
	elseif Environment.IsExecutor then
	Environment.ExecutorName = "Executor"
end

function iOS.GetEnvironment()
	return shallowCopy(Environment)
end

function iOS.IsExecutor()
	return Environment.IsExecutor
end

function iOS.HasFileSystem()
	return Environment.HasFileSystem
end

function iOS.HasClipboard()
	return Environment.HasClipboard
end

function iOS.GetExecutorName()
	return Environment.ExecutorName
end

local function rootParent()
	if type(gethui) == "function" then
		local ok, result = pcall(gethui)
		if ok and isInstance(result) then
			return result
		end
	end
	local player = Players.LocalPlayer
	if player then
		local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
		if playerGui then
			return playerGui
		end
	end
	return CoreGui
end

local function createLayer(name, zIndex)
	local layer = new("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = zIndex,
		Parent = State.Root,
	})
	State.Layers[name] = layer
	return layer
end

local function ensureRoot()
	if State.Root and State.Root.Parent then
		return State.Root
	end
	local parent = rootParent()
	local existing = parent and parent:FindFirstChild("iOSxUI")
	if existing then
		existing:Destroy()
	end
	State.Root = new("ScreenGui", {
		Name = "iOSxUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		DisplayOrder = 100000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
	if syn and type(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, State.Root)
	elseif type(protectgui) == "function" then
		pcall(protectgui, State.Root)
	end
	local scale = new("UIScale", { Scale = State.UIScale, Parent = State.Root })
	State.RootScale = scale
	createLayer("Base", Z.Base)
	createLayer("Dropdown", Z.Dropdown)
	createLayer("Popover", Z.Popover)
	createLayer("ContextMenu", Z.ContextMenu)
	createLayer("Sheet", Z.Sheet)
	createLayer("Modal", Z.Modal)
	createLayer("Notification", Z.Notification)
	createLayer("Tooltip", Z.Tooltip)
	if not State.Ready then
		State.Ready = true
		task.defer(function()
			getSignal("Ready").Fire(iOS)
		end)
	end
	return State.Root
end

local function ensureBlur()
	State.AcrylicUsers += 1
	if State.BlurEffect and State.BlurEffect.Parent then
		return State.BlurEffect
	end
	local blur = new("BlurEffect", {
		Name = "iOSxAcrylicBlur",
		Size = State.ReducedMotion and 8 or 0,
		Parent = Lighting,
	})
	State.BlurEffect = blur
	Utils.Tween(blur, "Normal", { Size = 16 })
	return blur
end

local function releaseBlur()
	State.AcrylicUsers = math.max(0, State.AcrylicUsers - 1)
	if State.AcrylicUsers == 0 and State.BlurEffect then
		local blur = State.BlurEffect
		State.BlurEffect = nil
		local tween = Utils.Tween(blur, "Fast", { Size = 0 })
		if tween then
			connect(tween.Completed, function()
				safeDestroy(blur)
			end)
		else
			safeDestroy(blur)
		end
	end
end

local function beginPointer(moveCallback, endCallback)
	State.Pointer = { Move = moveCallback, Finish = endCallback }
end

local function endPointer(input)
	local pointer = State.Pointer
	State.Pointer = nil
	if pointer and pointer.Finish then
		safeCall(pointer.Finish, input)
	end
end

connect(UserInputService.InputChanged, function(input)
	local pointer = State.Pointer
	if pointer and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		safeCall(pointer.Move, input.Position, input)
	end
end)

connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		endPointer(input)
	end
	for _, binding in pairs(State.Keybinds) do
		if binding.Mode == "Hold" and binding.Active and (input.KeyCode == binding.Key or input.UserInputType == binding.Key) then
			binding.Active = false
			safeCall(binding.Callback, false)
		end
	end
end)

connect(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed then
		return
	end
	for name, binding in pairs(State.Hotkeys) do
		if input.KeyCode == binding.Key or input.UserInputType == binding.Key then
			debugLog("hotkey", name)
			safeCall(binding.Callback, input)
		end
	end
	for _, binding in pairs(State.Keybinds) do
		if not binding.Capturing and (input.KeyCode == binding.Key or input.UserInputType == binding.Key) then
			if binding.Mode == "Hold" then
				binding.Active = true
				safeCall(binding.Callback, true)
			elseif binding.Mode == "Toggle" then
				binding.Active = not binding.Active
				safeCall(binding.Callback, binding.Active)
			elseif binding.Mode == "Press" then
				safeCall(binding.Callback)
			end
		end
	end
	if input.KeyCode == Enum.KeyCode.K and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
		if State.ActiveWindow then
			iOS.OpenCommandPalette(State.ActiveWindow.Handle)
		end
	end
end)

function iOS.Bind(name, key, callback)
	assert(type(name) == "string", "Binding name must be a string")
	State.Hotkeys[name] = { Key = key, Callback = callback }
	return true
end

function iOS.Unbind(name)
	State.Hotkeys[name] = nil
	return true
end

local function registerDrag(target, moved, finished, maid)
	connect(target.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		beginPointer(moved, finished)
		if moved then
			moved(input.Position, input)
		end
	end, maid)
end

local function applyTextStyle(label, size, bold, themeKey)
	label.Font = bold and Enum.Font.GothamMedium or Enum.Font.Gotham
	label.TextSize = size or 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.BackgroundTransparency = 1
	bindTheme(label, "TextColor3", themeKey or "Text")
	return label
end

local function addStroke(instance, thickness, transparency)
	local stroke = new("UIStroke", {
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = instance,
	})
	bindTheme(stroke, "Color", "Border")
	return stroke
end

GlobalEnvironment.__IOSX_UI_LIBRARY__ = iOS

local function createIconLabel(parent, icon, size, zIndex)
	local label = new("TextLabel", {
		Name = "Icon",
		Size = UDim2.fromOffset(size or 24, size or 24),
		Text = iOS.GetIcon(icon),
		TextScaled = false,
		TextSize = math.max(12, (size or 24) - 4),
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		ZIndex = zIndex or Z.Base,
		Parent = parent,
	})
	bindTheme(label, "TextColor3", "Text")
	return label
end

local function createTopButton(parent, text, order, callback)
	local button = new("TextButton", {
		Name = "WindowControl",
		LayoutOrder = order,
		Size = UDim2.fromOffset(30, 30),
		Text = text,
		TextSize = 17,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		ZIndex = Z.Base + 5,
		Parent = parent,
	})
	bindTheme(button, "TextColor3", "SubText")
	corner(button, 9)
	connect(button.MouseEnter, function()
		Utils.Tween(button, "Fast", { BackgroundTransparency = 0.45 })
		bindTheme(button, "BackgroundColor3", "CardHover")
	end)
	connect(button.MouseLeave, function()
		Utils.Tween(button, "Fast", { BackgroundTransparency = 1 })
	end)
	connect(button.Activated, callback)
	return button
end

local function viewportSize()
	local camera = workspace.CurrentCamera
	return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local function clampWindow(meta)
	if not meta.Frame or not meta.Frame.Parent then
		return
	end
	local viewport = viewportSize()
	local size = meta.Frame.AbsoluteSize
	local position = meta.Frame.AbsolutePosition
	local insetTopLeft = Vector2.new(0, 0)
	pcall(function()
		insetTopLeft = select(1, GuiService:GetGuiInset())
	end)
	local x = clamp(position.X, 8, math.max(8, viewport.X - size.X - 8))
	local y = clamp(position.Y, insetTopLeft.Y + 8, math.max(insetTopLeft.Y + 8, viewport.Y - size.Y - 8))
	local delta = Vector2.new(x - position.X, y - position.Y)
	if delta.Magnitude > 0 then
		meta.Frame.Position = UDim2.new(
			meta.Frame.Position.X.Scale,
			meta.Frame.Position.X.Offset + delta.X,
			meta.Frame.Position.Y.Scale,
			meta.Frame.Position.Y.Offset + delta.Y
		)
	end
end

local function updateSidebar(meta, compact)
	compact = compact == true
	meta.Compact = compact
	local width = compact and 72 or 188
	Utils.Tween(meta.Sidebar, "Normal", { Size = UDim2.new(0, width, 1, 0) })
	Utils.Tween(meta.Content, "Normal", {
		Position = UDim2.fromOffset(width, 0),
		Size = UDim2.new(1, -width, 1, 0),
	})
	meta.SidebarHeaderText.Visible = not compact
	meta.SidebarSubtitle.Visible = not compact
	meta.SearchBox.Visible = not compact
	if meta.ProfileFrame then
		meta.ProfileFrame.Visible = not compact
	end
	for _, tab in ipairs(meta.Tabs) do
		if tab.Label then
			tab.Label.Visible = not compact
		end
		if tab.Button then
			tab.Button:SetAttribute("Compact", compact)
		end
	end
end

local function applyResponsive(meta)
	if not meta.Frame or not meta.Frame.Parent then
		return
	end
	local viewport = viewportSize()
	local mobile = viewport.X < 500
	local tablet = viewport.X >= 500 and viewport.X < 700
	meta.ResponsiveMode = mobile and "Mobile" or (tablet and "Tablet" or "Desktop")
	meta.MobileMenu.Visible = mobile
	meta.ResizeGrip.Visible = meta.Options.Resizable and not mobile and meta.WindowState ~= "Maximized"
	if mobile then
		meta.StoredDesktopSize = meta.StoredDesktopSize or meta.Frame.Size
		meta.StoredDesktopPosition = meta.StoredDesktopPosition or meta.Frame.Position
		meta.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
		meta.Frame.Position = UDim2.fromScale(0.5, 0.5)
		meta.Frame.Size = UDim2.new(1, -16, 1, -24)
		meta.Sidebar.Visible = meta.DrawerOpen == true
		meta.Sidebar.Size = UDim2.new(0, math.min(280, viewport.X - 40), 1, 0)
		meta.Sidebar.ZIndex = Z.Sidebar + 20
		meta.Content.Position = UDim2.fromOffset(0, 0)
		meta.Content.Size = UDim2.fromScale(1, 1)
	else
		meta.Sidebar.Visible = true
		if meta.StoredDesktopSize and meta.WindowState ~= "Maximized" then
			meta.Frame.Size = meta.StoredDesktopSize
			meta.Frame.Position = meta.StoredDesktopPosition
			meta.StoredDesktopSize = nil
			meta.StoredDesktopPosition = nil
		end
		updateSidebar(meta, tablet or meta.CompactRequested)
	end
	if meta.Options.SafeArea ~= false then
		clampWindow(meta)
	end
end

local function selectTabMeta(tabMeta, recordHistory)
	local windowMeta = tabMeta and tabMeta.Window
	if not windowMeta or tabMeta.Disabled or not tabMeta.Visible or not tabMeta.Page then
		return false
	end
	for _, candidate in ipairs(windowMeta.Tabs) do
		local selected = candidate == tabMeta
		if candidate.Page then
			candidate.Page.Visible = selected
		end
		if candidate.Selection then
			Utils.Tween(candidate.Selection, "Fast", { BackgroundTransparency = selected and 0 or 1 })
		end
		if candidate.Label then
			bindTheme(candidate.Label, "TextColor3", selected and "Text" or "SubText")
		end
	end
	if recordHistory ~= false and windowMeta.SelectedTab ~= tabMeta then
		while #windowMeta.History > windowMeta.HistoryIndex do
			table.remove(windowMeta.History)
		end
		table.insert(windowMeta.History, tabMeta)
		windowMeta.HistoryIndex = #windowMeta.History
	end
	windowMeta.SelectedTab = tabMeta
	windowMeta.ContentTitle.Text = tabMeta.Name
	windowMeta.Breadcrumb.Text = tabMeta.Name
	State.ActiveWindow = windowMeta
	if tabMeta.Page then
		tabMeta.Page.Position = UDim2.fromOffset(10, 0)
		Utils.Tween(tabMeta.Page, "Slide", { Position = UDim2.fromOffset(0, 0) })
	end
	if windowMeta.ResponsiveMode == "Mobile" then
		windowMeta.DrawerOpen = false
		windowMeta.Sidebar.Visible = false
	end
	safeCall(tabMeta.Options.OnOpened, tabMeta.Handle)
	return true
end

function iOS.CreateWindow(options)
	ensureRoot()
	options = merge({
		Title = "iOSx",
		Subtitle = "Modern interface",
		Icon = "home",
		Size = UDim2.fromOffset(640, 440),
		MinSize = Vector2.new(450, 300),
		MaxSize = Vector2.new(1000, 760),
		Theme = State.ThemeName,
		Acrylic = true,
		Blur = false,
		Transparency = 0.08,
		Resizable = true,
		Draggable = true,
		MobileButton = true,
		Search = true,
		SafeArea = true,
		RememberPosition = true,
		RememberSize = true,
	}, options)
	if State.Themes[options.Theme] then
		iOS.SetTheme(options.Theme)
	end

	local maid = newMaid()
	local frame = new("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = options.Size,
		BackgroundTransparency = clamp(options.Transparency or 0.08, 0, 0.8),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = Z.Base,
		Parent = State.Layers.Base,
	})
	bindTheme(frame, "BackgroundColor3", "Background")
	corner(frame, 20)
	addStroke(frame, 1, 0.2)

	local scale = new("UIScale", { Scale = State.ReducedMotion and 1 or 0.96, Parent = frame })
	local sidebar = new("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 188, 1, 0),
		BorderSizePixel = 0,
		ZIndex = Z.Sidebar,
		Parent = frame,
	})
	bindTheme(sidebar, "BackgroundColor3", "SecondaryBackground")

	local sidebarHeader = new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 76),
		BackgroundTransparency = 1,
		ZIndex = Z.Sidebar + 1,
		Parent = sidebar,
	})
	local logo = createIconLabel(sidebarHeader, options.Icon, 34, Z.Sidebar + 2)
	logo.Position = UDim2.fromOffset(14, 18)
	local headerText = applyTextStyle(new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(56, 13),
		Size = UDim2.new(1, -68, 0, 28),
		Text = tostring(options.Title),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = Z.Sidebar + 2,
		Parent = sidebarHeader,
	}), 17, true)
	local subtitle = applyTextStyle(new("TextLabel", {
		Name = "Subtitle",
		Position = UDim2.fromOffset(56, 39),
		Size = UDim2.new(1, -68, 0, 20),
		Text = tostring(options.Subtitle or ""),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = Z.Sidebar + 2,
		Parent = sidebarHeader,
	}), 11, false, "SubText")

	local searchWrap = new("Frame", {
		Name = "Search",
		Position = UDim2.fromOffset(12, 76),
		Size = UDim2.new(1, -24, 0, 34),
		BorderSizePixel = 0,
		Visible = options.Search ~= false,
		ZIndex = Z.Sidebar + 2,
		Parent = sidebar,
	})
	bindTheme(searchWrap, "BackgroundColor3", "Card")
	corner(searchWrap, 10)
	local searchIcon = createIconLabel(searchWrap, "search", 20, Z.Sidebar + 3)
	searchIcon.Position = UDim2.fromOffset(7, 7)
	bindTheme(searchIcon, "TextColor3", "SubText")
	local searchBox = applyTextStyle(new("TextBox", {
		Name = "Input",
		Position = UDim2.fromOffset(31, 0),
		Size = UDim2.new(1, -36, 1, 0),
		Text = "",
		PlaceholderText = "Search",
		ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = Z.Sidebar + 3,
		Parent = searchWrap,
	}), 12, false, "Text")
	bindTheme(searchBox, "PlaceholderColor3", "SubText")

	local tabList = new("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(8, options.Search == false and 80 or 120),
		Size = UDim2.new(1, -16, 1, options.Search == false and -132 or -172),
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = Z.Sidebar + 2,
		Parent = sidebar,
	})
	listLayout(tabList, 4)

	local profileFrame = new("Frame", {
		Name = "Profile",
		Position = UDim2.new(0, 10, 1, -48),
		Size = UDim2.new(1, -20, 0, 38),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = Z.Sidebar + 2,
		Parent = sidebar,
	})

	local collapse = new("TextButton", {
		Name = "Collapse",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -10),
		Size = UDim2.fromOffset(28, 28),
		Text = "‹",
		TextSize = 20,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BackgroundTransparency = 0.3,
		ZIndex = Z.Sidebar + 4,
		Parent = sidebar,
	})
	bindTheme(collapse, "BackgroundColor3", "Card")
	bindTheme(collapse, "TextColor3", "SubText")
	corner(collapse, 9)

	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(188, 0),
		Size = UDim2.new(1, -188, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = Z.Base + 1,
		Parent = frame,
	})
	local topbar = new("Frame", {
		Name = "Topbar",
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = Z.Base + 2,
		Parent = content,
	})
	local mobileMenu = new("TextButton", {
		Name = "MobileMenu",
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.fromOffset(30, 30),
		Text = iOS.GetIcon("menu"),
		TextSize = 18,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = Z.Base + 5,
		Parent = topbar,
	})
	bindTheme(mobileMenu, "TextColor3", "Text")
	local contentTitle = applyTextStyle(new("TextLabel", {
		Name = "PageTitle",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -150, 0, 28),
		Text = "Overview",
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = Z.Base + 3,
		Parent = topbar,
	}), 18, true)
	local breadcrumb = applyTextStyle(new("TextLabel", {
		Name = "Breadcrumb",
		Position = UDim2.fromOffset(16, 34),
		Size = UDim2.new(1, -150, 0, 17),
		Text = "Overview",
		Visible = options.Breadcrumb ~= false,
		ZIndex = Z.Base + 3,
		Parent = topbar,
	}), 10, false, "SubText")

	local controls = new("Frame", {
		Name = "Controls",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 12),
		Size = UDim2.fromOffset(96, 32),
		BackgroundTransparency = 1,
		ZIndex = Z.Base + 4,
		Parent = topbar,
	})
	local controlsLayout = listLayout(controls, 2, true)
	controlsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right

	local pages = new("Frame", {
		Name = "Pages",
		Position = UDim2.fromOffset(12, 58),
		Size = UDim2.new(1, -24, 1, -70),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = Z.Base + 2,
		Parent = content,
	})

	local resizeGrip = new("TextButton", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(24, 24),
		Text = "◢",
		TextSize = 13,
		Font = Enum.Font.Gotham,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		ZIndex = Z.Base + 8,
		Parent = frame,
	})
	bindTheme(resizeGrip, "TextColor3", "SubText")

	local handle, meta = makeHandle("Window", frame, {
		Maid = maid,
		Options = options,
		Frame = frame,
		Scale = scale,
		Sidebar = sidebar,
		SidebarHeaderText = headerText,
		SidebarSubtitle = subtitle,
		SearchWrap = searchWrap,
		SearchBox = searchBox,
		TabList = tabList,
		ProfileFrame = profileFrame,
		Content = content,
		Topbar = topbar,
		ContentTitle = contentTitle,
		Breadcrumb = breadcrumb,
		Pages = pages,
		MobileMenu = mobileMenu,
		ResizeGrip = resizeGrip,
		Tabs = {},
		Commands = {},
		History = {},
		HistoryIndex = 0,
		SelectedTab = nil,
		Visible = true,
		WindowState = "Normal",
		DrawerOpen = false,
	})
	meta.Handle = handle
	meta.WindowId = handle.Id
	State.Windows[handle.Id] = meta
	State.ActiveWindow = meta

	createTopButton(controls, "−", 1, function()
		if meta.WindowState == "Minimized" then
			iOS.RestoreWindow(handle)
		else
			meta.RestoreSize = frame.Size
			meta.RestorePosition = frame.Position
			meta.WindowState = "Minimized"
			content.Visible = false
			Utils.Tween(frame, "Normal", { Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, 58) })
		end
	end)
	createTopButton(controls, "□", 2, function()
		if meta.WindowState == "Maximized" then
			iOS.RestoreWindow(handle)
		else
			meta.RestoreSize = frame.Size
			meta.RestorePosition = frame.Position
			meta.WindowState = "Maximized"
			frame.AnchorPoint = Vector2.new(0.5, 0.5)
			Utils.Tween(frame, "Normal", {
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -20, 1, -28),
			})
			resizeGrip.Visible = false
		end
	end)
	createTopButton(controls, "×", 3, function()
		iOS.DestroyWindow(handle)
	end)

	connect(collapse.Activated, function()
		meta.CompactRequested = not meta.CompactRequested
		collapse.Text = meta.CompactRequested and "›" or "‹"
		updateSidebar(meta, meta.CompactRequested)
	end, maid)
	connect(mobileMenu.Activated, function()
		meta.DrawerOpen = not meta.DrawerOpen
		sidebar.Visible = meta.DrawerOpen
	end, maid)
	connect(searchBox:GetPropertyChangedSignal("Text"), function()
		iOS.Search(handle, searchBox.Text)
	end, maid)

	if options.Draggable then
		connect(topbar.InputBegan, function(input)
			if meta.WindowState ~= "Normal" then
				return
			end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local startPointer = input.Position
			local startPosition = frame.Position
			beginPointer(function(position)
				local delta = position - startPointer
				frame.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
			end, function()
				clampWindow(meta)
			end)
		end, maid)
	end

	if options.Resizable then
		connect(resizeGrip.InputBegan, function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local startPointer = input.Position
			local startSize = frame.AbsoluteSize
			beginPointer(function(position)
				local delta = position - startPointer
				local width = clamp(startSize.X + delta.X, options.MinSize.X, options.MaxSize.X)
				local height = clamp(startSize.Y + delta.Y, options.MinSize.Y, options.MaxSize.Y)
				frame.Size = UDim2.fromOffset(width, height)
			end, function()
				clampWindow(meta)
			end)
		end, maid)
	end

	local camera = workspace.CurrentCamera
	if camera then
		connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
			applyResponsive(meta)
		end, maid)
	end
	if options.Acrylic and options.Blur then
		ensureBlur()
		meta.UsesBlur = true
	end
	if options.MobileButton then
		task.defer(function()
			if meta.Frame and meta.Frame.Parent then
				meta.MobileButton = iOS.CreateFloatingButton({
					Icon = type(options.MobileButton) == "table" and options.MobileButton.Icon or "menu",
					Size = type(options.MobileButton) == "table" and options.MobileButton.Size or 48,
					VisibleOnDesktop = false,
					Callback = function()
						iOS.ToggleWindow(handle)
					end,
				})
			end
		end)
	end

	applyResponsive(meta)
	Utils.Tween(scale, "Spring", { Scale = 1 })
	return handle
end

function iOS.ShowWindow(window)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	meta.Visible = true
	meta.Frame.Visible = true
	meta.Scale.Scale = State.ReducedMotion and 1 or 0.97
	Utils.Tween(meta.Scale, "Spring", { Scale = 1 })
	State.ActiveWindow = meta
	safeCall(meta.Options.OnOpened, window)
	return true
end

function iOS.HideWindow(window)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	meta.Visible = false
	local tween = Utils.Tween(meta.Scale, "Fast", { Scale = State.ReducedMotion and 1 or 0.97 })
	if tween then
		connect(tween.Completed, function()
			if not meta.Visible and meta.Frame then
				meta.Frame.Visible = false
			end
		end)
	else
		meta.Frame.Visible = false
	end
	safeCall(meta.Options.OnClosed, window)
	return true
end

function iOS.ToggleWindow(window)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	if meta.Visible then
		return iOS.HideWindow(window)
	end
	return iOS.ShowWindow(window)
end

function iOS.RestoreWindow(window)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	meta.WindowState = "Normal"
	meta.Content.Visible = true
	meta.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
	Utils.Tween(meta.Frame, "Normal", {
		Size = meta.RestoreSize or meta.Options.Size,
		Position = meta.RestorePosition or UDim2.fromScale(0.5, 0.5),
	})
	meta.ResizeGrip.Visible = meta.Options.Resizable and meta.ResponsiveMode ~= "Mobile"
	return true
end

function iOS.SetWindowTitle(window, title, subtitle)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	meta.Options.Title = tostring(title)
	meta.SidebarHeaderText.Text = tostring(title)
	if subtitle ~= nil then
		meta.Options.Subtitle = tostring(subtitle)
		meta.SidebarSubtitle.Text = tostring(subtitle)
	end
	return true
end

function iOS.DestroyWindow(window)
	local meta = getMeta(window, "Window")
	if not meta then
		return false
	end
	meta.Visible = false
	if meta.UsesBlur then
		releaseBlur()
	end
	if meta.MobileButton then
		iOS.DestroyElement(meta.MobileButton)
	end
	for id, element in pairs(shallowCopy(State.Elements)) do
		if element.WindowId == window.Id and id ~= window.Id then
			iOS.DestroyElement(element.Handle)
		end
	end
	State.Windows[window.Id] = nil
	State.Elements[window.Id] = nil
	maidClean(meta.Maid)
	local tween = Utils.Tween(meta.Scale, "Fast", { Scale = State.ReducedMotion and 1 or 0.94 })
	if tween then
		connect(tween.Completed, function()
			safeDestroy(meta.Frame)
		end)
	else
		safeDestroy(meta.Frame)
	end
	if State.ActiveWindow == meta then
		State.ActiveWindow = nil
	end
	debugLog("destroyed", "Window", window.Id)
	return true
end

function iOS.CreateTab(window, options)
	local windowMeta = getMeta(window, "Window")
	assert(windowMeta, "CreateTab expects a valid Window handle")
	options = merge({ Name = "Tab", Icon = "settings", Visible = true, Disabled = false, Type = "Normal" }, options)
	local tabType = string.lower(tostring(options.Type or "Normal"))
	local maid = newMaid()

	if tabType == "separator" then
		local separator = new("Frame", {
			Name = "Separator",
			Size = UDim2.new(1, -12, 0, 1),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			LayoutOrder = #windowMeta.Tabs + 1,
			ZIndex = Z.Sidebar + 2,
			Parent = windowMeta.TabList,
		})
		bindTheme(separator, "BackgroundColor3", "Border")
		local handle, meta = makeHandle("Tab", separator, {
			Window = windowMeta, WindowId = window.Id, Options = options, Name = options.Name,
			Visible = options.Visible, Disabled = true, Page = nil, Maid = maid,
		})
		table.insert(windowMeta.Tabs, meta)
		return handle
	elseif tabType == "category" or tabType == "section" then
		local category = applyTextStyle(new("TextLabel", {
			Name = "Category",
			Size = UDim2.new(1, -12, 0, 28),
			Text = string.upper(tostring(options.Name)),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = #windowMeta.Tabs + 1,
			ZIndex = Z.Sidebar + 2,
			Parent = windowMeta.TabList,
		}), 10, true, "SubText")
		padding(category, 8, 4, 6, 0)
		local handle, meta = makeHandle("Tab", category, {
			Window = windowMeta, WindowId = window.Id, Options = options, Name = options.Name,
			Visible = options.Visible, Disabled = true, Page = nil, Maid = maid,
		})
		table.insert(windowMeta.Tabs, meta)
		return handle
	end

	local button = new("TextButton", {
		Name = tostring(options.Name),
		Size = UDim2.new(1, 0, 0, 40),
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Visible = options.Visible ~= false,
		Active = options.Disabled ~= true,
		LayoutOrder = #windowMeta.Tabs + 1,
		ZIndex = Z.Sidebar + 2,
		Parent = windowMeta.TabList,
	})
	corner(button, 11)
	local selection = new("Frame", {
		Name = "Selection",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = Z.Sidebar + 2,
		Parent = button,
	})
	bindTheme(selection, "BackgroundColor3", "Card")
	corner(selection, 11)
	local icon = createIconLabel(button, options.Icon, 24, Z.Sidebar + 3)
	icon.Position = UDim2.fromOffset(10, 8)
	bindTheme(icon, "TextColor3", options.Disabled and "Border" or "SubText")
	local label = applyTextStyle(new("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(43, 0),
		Size = UDim2.new(1, -54, 1, 0),
		Text = tostring(options.Name),
		TextTransparency = options.Disabled and 0.5 or 0,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = Z.Sidebar + 3,
		Parent = button,
	}), 13, true, "SubText")
	local badge = applyTextStyle(new("TextLabel", {
		Name = "Badge",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -7, 0.5, 0),
		Size = UDim2.fromOffset(30, 18),
		Text = tostring(options.Badge or ""),
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = options.Badge ~= nil,
		ZIndex = Z.Sidebar + 4,
		Parent = button,
	}), 9, true, "Text")
	bindTheme(badge, "BackgroundColor3", "Accent")
	badge.BackgroundTransparency = 0.15
	corner(badge, 9)

	local page = new("ScrollingFrame", {
		Name = tostring(options.Name) .. "Page",
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.35,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = Z.Base + 3,
		Parent = windowMeta.Pages,
	})
	padding(page, 2, 8, 2, 10)
	local layout = listLayout(page, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local handle, meta = makeHandle("Tab", page, {
		Window = windowMeta,
		WindowId = window.Id,
		Options = options,
		Name = tostring(options.Name),
		Button = button,
		Label = label,
		Icon = icon,
		Selection = selection,
		Badge = badge,
		Page = page,
		Layout = layout,
		Visible = options.Visible ~= false,
		Disabled = options.Disabled == true,
		Maid = maid,
	})
	table.insert(windowMeta.Tabs, meta)
	connect(button.Activated, function()
		selectTabMeta(meta, true)
	end, maid)
	connect(button.MouseEnter, function()
		if windowMeta.SelectedTab ~= meta and not meta.Disabled then
			Utils.Tween(selection, "Fast", { BackgroundTransparency = 0.55 })
		end
	end, maid)
	connect(button.MouseLeave, function()
		if windowMeta.SelectedTab ~= meta then
			Utils.Tween(selection, "Fast", { BackgroundTransparency = 1 })
		end
	end, maid)
	if not windowMeta.SelectedTab and meta.Visible and not meta.Disabled then
		selectTabMeta(meta, true)
	end
	return handle
end

function iOS.SelectTab(tab)
	return selectTabMeta(getMeta(tab, "Tab"), true)
end

function iOS.SetTabVisible(tab, visible)
	local meta = getMeta(tab, "Tab")
	if not meta then
		return false
	end
	meta.Visible = visible == true
	if meta.Button then
		meta.Button.Visible = meta.Visible
	elseif meta.Instance then
		meta.Instance.Visible = meta.Visible
	end
	if not meta.Visible and meta.Window.SelectedTab == meta then
		for _, candidate in ipairs(meta.Window.Tabs) do
			if candidate.Visible and not candidate.Disabled and candidate.Page then
				selectTabMeta(candidate, true)
				break
			end
		end
	end
	return true
end

function iOS.SetTabBadge(tab, value)
	local meta = getMeta(tab, "Tab")
	if not meta or not meta.Badge then
		return false
	end
	meta.Badge.Text = tostring(value or "")
	meta.Badge.Visible = value ~= nil and tostring(value) ~= ""
	return true
end

function iOS.GoBack(window)
	local meta = getMeta(window, "Window")
	if not meta or meta.HistoryIndex <= 1 then
		return false
	end
	meta.HistoryIndex -= 1
	return selectTabMeta(meta.History[meta.HistoryIndex], false)
end

function iOS.GoForward(window)
	local meta = getMeta(window, "Window")
	if not meta or meta.HistoryIndex >= #meta.History then
		return false
	end
	meta.HistoryIndex += 1
	return selectTabMeta(meta.History[meta.HistoryIndex], false)
end

local function resolveContainer(parent)
	local meta = getMeta(parent)
	if not meta then
		return nil, nil
	end
	if meta.Type == "Tab" then
		return meta.Page, meta
	elseif meta.Type == "Section" or meta.Type == "Group" then
		return meta.Container, meta
	end
	return nil, meta
end

local function inheritWindowId(parentMeta)
	if not parentMeta then
		return nil
	end
	return parentMeta.WindowId or (parentMeta.Window and parentMeta.Window.Handle.Id)
end

function iOS.AddSection(parent, options)
	local container, parentMeta = resolveContainer(parent)
	assert(container, "AddSection expects a Tab, Section, or Group handle")
	options = merge({ Title = "Section", Description = "", Collapsible = false, DefaultCollapsed = false }, options)
	local frame = new("Frame", {
		Name = tostring(options.Title),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = container,
	})
	local header = new("TextButton", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, options.Description ~= "" and 48 or 34),
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Parent = frame,
	})
	local title = applyTextStyle(new("TextLabel", {
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, -38, 0, 30),
		Text = tostring(options.Title),
		Parent = header,
	}), 14, true)
	local description = applyTextStyle(new("TextLabel", {
		Position = UDim2.fromOffset(4, 27),
		Size = UDim2.new(1, -38, 0, 18),
		Text = tostring(options.Description or ""),
		Visible = options.Description ~= "",
		Parent = header,
	}), 11, false, "SubText")
	local chevron = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 2),
		Size = UDim2.fromOffset(24, 28),
		Text = options.DefaultCollapsed and "›" or "⌄",
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = options.Collapsible == true,
		Parent = header,
	}), 17, true, "SubText")
	local body = new("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, header.Size.Y.Offset),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = not options.DefaultCollapsed,
		Parent = frame,
	})
	local bodyLayout = listLayout(body, 8)
	bodyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local handle, meta = makeHandle("Section", frame, {
		WindowId = inheritWindowId(parentMeta), Parent = parentMeta, Options = options,
		Container = body, Header = header, TitleLabel = title, DescriptionLabel = description,
		Chevron = chevron, Collapsed = options.DefaultCollapsed, Maid = newMaid(),
	})
	if options.Collapsible then
		connect(header.Activated, function()
			meta.Collapsed = not meta.Collapsed
			body.Visible = not meta.Collapsed
			chevron.Text = meta.Collapsed and "›" or "⌄"
		end, meta.Maid)
	end
	return handle
end

function iOS.AddGroup(parent, options)
	local container, parentMeta = resolveContainer(parent)
	assert(container, "AddGroup expects a Tab or Section handle")
	options = options or {}
	local frame = new("Frame", {
		Name = tostring(options.Title or "Group"),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = container,
	})
	bindTheme(frame, "BackgroundColor3", "Card")
	corner(frame, options.CornerRadius or 14)
	addStroke(frame, 1, 0.45)
	local layout = listLayout(frame, 1)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local handle = makeHandle("Group", frame, {
		WindowId = inheritWindowId(parentMeta), Parent = parentMeta, Options = options,
		Container = frame, Layout = layout, Maid = newMaid(),
	})
	return handle
end

local scheduleAutoSave = function() end

local function valuesEqual(left, right)
	if typeof(left) ~= typeof(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not valuesEqual(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function elementAncestry(parentMeta)
	local tabMeta = nil
	local sectionMeta = nil
	local current = parentMeta
	while current do
		if current.Type == "Tab" then
			tabMeta = current
			break
		elseif current.Type == "Section" then
			sectionMeta = current
		end
		current = current.Parent
	end
	return tabMeta, sectionMeta
end

local function cardHeight(options, defaultHeight)
	local height = defaultHeight or 58
	if options.Description and tostring(options.Description) ~= "" then
		height = math.max(height, 68)
	end
	return height
end

local function createCard(parent, kind, options, height)
	local container, parentMeta = resolveContainer(parent)
	assert(container, kind .. " expects a Tab, Section, or Group handle")
	options = options or {}
	local inGroup = parentMeta.Type == "Group"
	local frame = new("Frame", {
		Name = tostring(options.Title or kind),
		Size = UDim2.new(1, 0, 0, cardHeight(options, height)),
		BackgroundTransparency = inGroup and 1 or 0,
		BorderSizePixel = 0,
		Visible = options.Visible ~= false,
		Parent = container,
	})
	bindTheme(frame, "BackgroundColor3", "Card")
	if not inGroup then
		corner(frame, options.CornerRadius or 14)
		addStroke(frame, 1, 0.5)
	else
		local divider = new("Frame", {
			Name = "Divider",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.new(1, -18, 0, 1),
			BackgroundTransparency = 0.58,
			BorderSizePixel = 0,
			Parent = frame,
		})
		bindTheme(divider, "BackgroundColor3", "Border")
	end

	local textLeft = options.Icon and 52 or 16
	local iconLabel = nil
	if options.Icon then
		iconLabel = createIconLabel(frame, options.Icon, 28, Z.Base + 4)
		iconLabel.Position = UDim2.new(0, 15, 0.5, -14)
	end
	local title = applyTextStyle(new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(textLeft, options.Description and 10 or 0),
		Size = UDim2.new(1, -(textLeft + 140), 0, options.Description and 27 or frame.Size.Y.Offset),
		Text = tostring(options.Title or kind),
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	}), 14, true)
	local description = applyTextStyle(new("TextLabel", {
		Name = "Description",
		Position = UDim2.fromOffset(textLeft, 34),
		Size = UDim2.new(1, -(textLeft + 118), 0, 24),
		Text = tostring(options.Description or ""),
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = options.Description ~= nil and tostring(options.Description) ~= "",
		Parent = frame,
	}), 11, false, "SubText")
	local control = new("Frame", {
		Name = "Control",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(116, math.max(34, frame.Size.Y.Offset - 18)),
		BackgroundTransparency = 1,
		Parent = frame,
	})

	local tabMeta, sectionMeta = elementAncestry(parentMeta)
	local handle, meta = makeHandle(kind, frame, {
		WindowId = inheritWindowId(parentMeta),
		Parent = parentMeta,
		Tab = tabMeta,
		Section = sectionMeta,
		Options = options,
		Title = tostring(options.Title or kind),
		Description = tostring(options.Description or ""),
		TitleLabel = title,
		DescriptionLabel = description,
		IconLabel = iconLabel,
		Control = control,
		Visible = options.Visible ~= false,
		Disabled = options.Disabled == true,
		Flag = options.Flag,
		Callback = options.Callback or options.OnChanged,
		Value = options.Default,
		Maid = newMaid(),
	})
	meta.SearchText = string.lower(meta.Title .. " " .. meta.Description .. " " .. (tabMeta and tabMeta.Name or ""))
	if options.Flag then
		State.FlagHandles[options.Flag] = meta
		if State.Flags[options.Flag] ~= nil then
			meta.Value = State.Flags[options.Flag]
		else
			State.Flags[options.Flag] = meta.Value
		end
	end
	return handle, meta, frame, control
end

local function evaluateDependencies()
	for _, meta in pairs(State.Elements) do
		if type(meta.Dependency) == "function" and meta.Instance then
			local ok, allowed = pcall(meta.Dependency)
			allowed = ok and allowed == true
			if meta.DependencyMode == "Hide" then
				meta.Instance.Visible = allowed and meta.Visible ~= false
			else
				meta.DependencyDisabled = not allowed
				if meta.ApplyDisabled then
					meta.ApplyDisabled(meta.Disabled or meta.DependencyDisabled)
				else
					meta.Instance.Active = allowed and not meta.Disabled
				end
			end
		end
	end
end

local function setMetaValue(meta, value, fireCallback)
	if not meta then
		return false
	end
	if meta.NormalizeValue then
		value = meta.NormalizeValue(value)
	end
	local changed = not valuesEqual(meta.Value, value)
	meta.Value = value
	if meta.ApplyValue then
		meta.ApplyValue(value)
	end
	if meta.Flag then
		State.Flags[meta.Flag] = value
		if changed then
			scheduleAutoSave()
		end
	end
	if changed and fireCallback ~= false then
		safeCall(meta.Callback, value, meta.Handle)
	end
	if changed then
		evaluateDependencies()
	end
	return true, changed
end

local function applyDisabledVisual(meta, disabled)
	meta.Instance.Active = not disabled
	Utils.Tween(meta.Instance, "Fast", { BackgroundTransparency = disabled and 0.45 or meta.BaseTransparency or meta.Instance.BackgroundTransparency })
	if meta.TitleLabel then
		Utils.Tween(meta.TitleLabel, "Fast", { TextTransparency = disabled and 0.5 or 0 })
	end
	if meta.DescriptionLabel then
		Utils.Tween(meta.DescriptionLabel, "Fast", { TextTransparency = disabled and 0.65 or 0 })
	end
end

function iOS.SetValue(handle, value, fireCallback)
	return setMetaValue(getMeta(handle), value, fireCallback)
end

function iOS.GetValue(handle)
	local meta = getMeta(handle)
	if not meta then
		return nil
	end
	return meta.Value
end

function iOS.SetVisible(handle, visible)
	local meta = getMeta(handle)
	if not meta or not meta.Instance then
		return false
	end
	meta.Visible = visible == true
	if not meta.Dependency or meta.DependencyMode ~= "Hide" then
		meta.Instance.Visible = meta.Visible
	else
		evaluateDependencies()
	end
	return true
end

function iOS.SetDisabled(handle, disabled)
	local meta = getMeta(handle)
	if not meta then
		return false
	end
	meta.Disabled = disabled == true
	if meta.ApplyDisabled then
		meta.ApplyDisabled(meta.Disabled or meta.DependencyDisabled)
	elseif meta.Instance then
		applyDisabledVisual(meta, meta.Disabled or meta.DependencyDisabled)
	end
	return true
end

function iOS.SetTitle(handle, title)
	local meta = getMeta(handle)
	if not meta or not meta.TitleLabel then
		return false
	end
	meta.Title = tostring(title)
	meta.TitleLabel.Text = meta.Title
	meta.SearchText = string.lower(meta.Title .. " " .. (meta.Description or ""))
	return true
end

function iOS.SetDescription(handle, description)
	local meta = getMeta(handle)
	if not meta or not meta.DescriptionLabel then
		return false
	end
	meta.Description = tostring(description or "")
	meta.DescriptionLabel.Text = meta.Description
	meta.DescriptionLabel.Visible = meta.Description ~= ""
	meta.SearchText = string.lower((meta.Title or "") .. " " .. meta.Description)
	return true
end

function iOS.SetDependency(handle, predicate, mode)
	local meta = getMeta(handle)
	if not meta or type(predicate) ~= "function" then
		return false
	end
	meta.Dependency = predicate
	meta.DependencyMode = mode == "Hide" and "Hide" or "Disable"
	evaluateDependencies()
	return true
end

function iOS.DestroyElement(handle)
	local meta = getMeta(handle)
	if not meta then
		return false
	end
	if meta.Type == "Window" then
		return iOS.DestroyWindow(handle)
	end
	if meta.Flag and State.FlagHandles[meta.Flag] == meta then
		State.FlagHandles[meta.Flag] = nil
	end
	if meta.Type == "Tab" and meta.Window then
		removeValue(meta.Window.Tabs, meta)
	end
	if meta.Destroy then
		safeCall(meta.Destroy)
	end
	maidClean(meta.Maid)
	State.Elements[handle.Id] = nil
	safeDestroy(meta.Instance)
	debugLog("destroyed", meta.Type, handle.Id)
	return true
end

function iOS.AddButton(parent, options)
	options = merge({ Title = "Button", Type = "Normal", Feedback = true, Confirm = false, ConfirmDuration = 2 }, options)
	local handle, meta, frame, control = createCard(parent, "Button", options, 58)
	local action = new("TextButton", {
		Name = "Action",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(options.Compact and 40 or 88, 34),
		Text = options.ButtonText or "Run",
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BackgroundTransparency = 0.08,
		Parent = control,
	})
	corner(action, 10)
	local variant = string.lower(tostring(options.Type))
	local themeKey = variant == "success" and "Success"
		or variant == "warning" and "Warning"
		or variant == "danger" and "Danger"
		or ((variant == "accent" or variant == "normal") and "Accent" or "CardHover")
	bindTheme(action, "BackgroundColor3", themeKey)
	bindTheme(action, "TextColor3", variant == "ghost" and "Text" or "Text")
	meta.Action = action
	meta.ConfirmedAt = 0
	meta.ApplyDisabled = function(disabled)
		action.Active = not disabled
		action.TextTransparency = disabled and 0.55 or 0
		applyDisabledVisual(meta, disabled)
	end
	connect(action.MouseEnter, function()
		if not meta.Disabled and not meta.DependencyDisabled then
			Utils.Tween(action, "Fast", { BackgroundTransparency = 0.25 })
		end
	end, meta.Maid)
	connect(action.MouseLeave, function()
		Utils.Tween(action, "Fast", { BackgroundTransparency = 0.08 })
	end, meta.Maid)
	connect(action.Activated, function()
		if meta.Disabled or meta.DependencyDisabled or meta.Loading then
			return
		end
		if options.Confirm then
			local now = os.clock()
			if now - meta.ConfirmedAt > options.ConfirmDuration then
				meta.ConfirmedAt = now
				action.Text = options.ConfirmText or "Confirm?"
				task.delay(options.ConfirmDuration, function()
					if meta.Action and os.clock() - meta.ConfirmedAt >= options.ConfirmDuration then
						action.Text = options.ButtonText or "Run"
					end
				end)
				return
			end
		end
		action.Text = options.ButtonText or "Run"
		meta.ConfirmedAt = 0
		if options.Feedback then
			Utils.Tween(meta.ScaleObject or action, "Fast", { Size = UDim2.fromOffset((options.Compact and 40 or 88) - 3, 31) })
			task.delay(0.1, function()
				if action.Parent then
					Utils.Tween(action, "Fast", { Size = UDim2.fromOffset(options.Compact and 40 or 88, 34) })
				end
			end)
		end
		safeCall(options.Callback or options.OnClicked, handle)
	end, meta.Maid)
	meta.ApplyDisabled(meta.Disabled)
	return handle
end

function iOS.SetLoading(handle, loading)
	local meta = getMeta(handle)
	if not meta then
		return false
	end
	meta.Loading = loading == true
	if meta.Action then
		if meta.Loading then
			meta.PreviousActionText = meta.Action.Text
			meta.Action.Text = "◌"
			local tween = TweenService:Create(meta.Action, TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
			meta.LoadingTween = tween
			tween:Play()
		else
			if meta.LoadingTween then
				meta.LoadingTween:Cancel()
				meta.LoadingTween = nil
			end
			meta.Action.Rotation = 0
			meta.Action.Text = meta.PreviousActionText or "Run"
		end
	end
	if meta.Skeletons then
		for _, skeleton in ipairs(meta.Skeletons) do
			skeleton.Visible = meta.Loading
		end
	end
	return true
end

function iOS.AddToggle(parent, options)
	options = merge({ Title = "Toggle", Default = false }, options)
	local handle, meta, _, control = createCard(parent, "Toggle", options, 58)
	local switch = new("TextButton", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(50, 30),
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Parent = control,
	})
	corner(switch, 15)
	local knob = new("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(15, 15),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = color(255, 255, 255),
		BorderSizePixel = 0,
		Parent = switch,
	})
	corner(knob, 12)
	meta.Switch = switch
	meta.Knob = knob
	meta.NormalizeValue = function(value)
		return value == true
	end
	meta.ApplyValue = function(value)
		Utils.Tween(switch, "Fast", { BackgroundColor3 = value and State.Theme.Accent or State.Theme.CardHover })
		Utils.Tween(knob, "Spring", { Position = UDim2.fromOffset(value and 35 or 15, 15) })
	end
	meta.ThemeRefresh = function()
		meta.ApplyValue(meta.Value)
	end
	meta.ApplyDisabled = function(disabled)
		switch.Active = not disabled
		switch.BackgroundTransparency = disabled and 0.5 or 0
		applyDisabledVisual(meta, disabled)
	end
	connect(switch.Activated, function()
		if not meta.Disabled and not meta.DependencyDisabled then
			setMetaValue(meta, not meta.Value, true)
		end
	end, meta.Maid)
	setMetaValue(meta, meta.Value == true, false)
	meta.ApplyDisabled(meta.Disabled)
	return handle
end

local function sliderText(value, options)
	local decimals = 0
	local incrementString = tostring(options.Increment or 1)
	local dot = string.find(incrementString, "%.")
	if dot then
		decimals = #incrementString - dot
	end
	return string.format("%." .. decimals .. "f", value) .. tostring(options.Suffix or "")
end

function iOS.AddSlider(parent, options)
	options = merge({ Title = "Slider", Min = 0, Max = 100, Default = 0, Increment = 1, Suffix = "" }, options)
	local handle, meta, frame, control = createCard(parent, "Slider", options, 76)
	meta.TitleLabel.Size = UDim2.new(1, -150, 0, 30)
	local valueBox = applyTextStyle(new("TextBox", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(70, 30),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		ClearTextOnFocus = false,
		Parent = control,
	}), 12, true, "Accent")
	local track = new("Frame", {
		Name = "Track",
		Position = UDim2.new(0, -frame.AbsoluteSize.X + 145, 1, -10),
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.new(0, 0, 0, 5),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = frame,
	})
	track.Position = UDim2.new(0, 16, 1, -14)
	track.Size = UDim2.new(1, -32, 0, 5)
	bindTheme(track, "BackgroundColor3", "CardHover")
	corner(track, 3)
	local fill = new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = track,
	})
	bindTheme(fill, "BackgroundColor3", "Accent")
	corner(fill, 3)
	local knob = new("TextButton", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(18, 18),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = color(255, 255, 255),
		Parent = track,
	})
	corner(knob, 9)
	addStroke(knob, 1, 0.25)
	meta.Track = track
	meta.Fill = fill
	meta.Knob = knob
	meta.ValueBox = valueBox
	meta.NormalizeValue = function(value)
		value = tonumber(value) or options.Min
		return clamp(round(value, options.Increment), options.Min, options.Max)
	end
	meta.ApplyValue = function(value)
		local alpha = options.Max == options.Min and 0 or (value - options.Min) / (options.Max - options.Min)
		Utils.Tween(fill, "Fast", { Size = UDim2.fromScale(alpha, 1) })
		Utils.Tween(knob, "Fast", { Position = UDim2.fromScale(alpha, 0.5) })
		valueBox.Text = sliderText(value, options)
	end
	meta.ApplyDisabled = function(disabled)
		knob.Active = not disabled
		track.Active = not disabled
		track.BackgroundTransparency = disabled and 0.55 or 0
		applyDisabledVisual(meta, disabled)
	end
	local function updateFromPosition(position)
		if meta.Disabled or meta.DependencyDisabled then
			return
		end
		local alpha = clamp((position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		setMetaValue(meta, options.Min + (options.Max - options.Min) * alpha, true)
	end
	registerDrag(track, updateFromPosition, nil, meta.Maid)
	registerDrag(knob, updateFromPosition, nil, meta.Maid)
	connect(valueBox.FocusLost, function()
		setMetaValue(meta, tonumber(valueBox.Text) or meta.Value, true)
	end, meta.Maid)
	setMetaValue(meta, meta.Value or options.Default, false)
	meta.ApplyDisabled(meta.Disabled)
	return handle
end

function iOS.AddRangeSlider(parent, options)
	options = merge({ Title = "Range", Min = 0, Max = 100, Default = { 25, 75 }, Increment = 1, Suffix = "" }, options)
	local handle, meta, frame = createCard(parent, "RangeSlider", options, 82)
	local track = new("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 16, 1, -19),
		Size = UDim2.new(1, -32, 0, 5),
		BorderSizePixel = 0,
		Parent = frame,
	})
	bindTheme(track, "BackgroundColor3", "CardHover")
	corner(track, 3)
	local fill = new("Frame", { Name = "Fill", BorderSizePixel = 0, Parent = track })
	bindTheme(fill, "BackgroundColor3", "Accent")
	corner(fill, 3)
	local knobs = {}
	for index = 1, 2 do
		local knob = new("TextButton", {
			Name = "Knob" .. index,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(18, 18),
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = color(255, 255, 255),
			Parent = track,
		})
		corner(knob, 9)
		addStroke(knob, 1, 0.25)
		knobs[index] = knob
	end
	local valueLabel = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(130, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	}), 12, true, "Accent")
	meta.NormalizeValue = function(value)
		value = type(value) == "table" and value or options.Default
		local low = clamp(round(tonumber(value[1]) or options.Min, options.Increment), options.Min, options.Max)
		local high = clamp(round(tonumber(value[2]) or options.Max, options.Increment), options.Min, options.Max)
		return { math.min(low, high), math.max(low, high) }
	end
	meta.ApplyValue = function(value)
		local lowAlpha = (value[1] - options.Min) / (options.Max - options.Min)
		local highAlpha = (value[2] - options.Min) / (options.Max - options.Min)
		knobs[1].Position = UDim2.fromScale(lowAlpha, 0.5)
		knobs[2].Position = UDim2.fromScale(highAlpha, 0.5)
		fill.Position = UDim2.fromScale(lowAlpha, 0)
		fill.Size = UDim2.fromScale(highAlpha - lowAlpha, 1)
		valueLabel.Text = sliderText(value[1], options) .. " – " .. sliderText(value[2], options)
	end
	for index, knob in ipairs(knobs) do
		registerDrag(knob, function(position)
			if meta.Disabled or meta.DependencyDisabled then return end
			local alpha = clamp((position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local value = options.Min + (options.Max - options.Min) * alpha
			local range = { meta.Value[1], meta.Value[2] }
			range[index] = value
			setMetaValue(meta, range, true)
		end, nil, meta.Maid)
	end
	setMetaValue(meta, meta.Value or options.Default, false)
	return handle
end

function iOS.AddInput(parent, options)
	options = merge({ Title = "Input", Placeholder = "Enter text...", Default = "", Type = "Text", ClearButton = false }, options)
	local handle, meta, _, control = createCard(parent, "Input", options, 64)
	local box = new("TextBox", {
		Name = "TextBox",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(112, 36),
		Text = tostring(meta.Value or ""),
		PlaceholderText = tostring(options.Placeholder),
		ClearTextOnFocus = false,
		TextSize = 12,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = control,
	})
	bindTheme(box, "BackgroundColor3", "CardHover")
	bindTheme(box, "TextColor3", "Text")
	bindTheme(box, "PlaceholderColor3", "SubText")
	corner(box, 10)
	padding(box, 10, options.ClearButton and 28 or 10, 0, 0)
	local clear = nil
	if options.ClearButton then
		clear = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			Text = "×",
			TextSize = 15,
			Font = Enum.Font.Gotham,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Parent = box,
		})
		bindTheme(clear, "TextColor3", "SubText")
		connect(clear.Activated, function()
			box.Text = ""
			setMetaValue(meta, "", true)
		end, meta.Maid)
	end
	local inputType = string.lower(tostring(options.Type))
	if inputType == "password" then
		box.Text = string.rep("•", #tostring(meta.Value or ""))
	end
	meta.TextBox = box
	meta.RawText = tostring(meta.Value or "")
	meta.NormalizeValue = function(value)
		value = tostring(value or "")
		if inputType == "number" then
			return tonumber(value) or 0
		end
		if options.CharacterLimit then
			value = string.sub(value, 1, options.CharacterLimit)
		end
		return value
	end
	meta.ApplyValue = function(value)
		meta.RawText = tostring(value)
		box.Text = inputType == "password" and string.rep("•", #meta.RawText) or meta.RawText
	end
	meta.ApplyDisabled = function(disabled)
		box.TextEditable = not disabled
		box.BackgroundTransparency = disabled and 0.5 or 0
		applyDisabledVisual(meta, disabled)
	end
	connect(box.Focused, function()
		if inputType == "password" then box.Text = meta.RawText end
		safeCall(options.OnFocus, handle)
	end, meta.Maid)
	connect(box.FocusLost, function(enterPressed)
		local value = box.Text
		local valid = true
		local message = nil
		if type(options.Validate) == "function" then
			local ok, result, validationMessage = pcall(options.Validate, value)
			valid = ok and result ~= false
			message = validationMessage
		end
		if valid then
			setMetaValue(meta, value, true)
			box.TextColor3 = State.Theme.Text
		else
			box.TextColor3 = State.Theme.Danger
			if message then iOS.SetTooltip(handle, tostring(message)) end
		end
		if inputType == "password" then box.Text = string.rep("•", #meta.RawText) end
		safeCall(options.OnBlur, meta.Value, enterPressed)
	end, meta.Maid)
	setMetaValue(meta, meta.Value or options.Default, false)
	meta.ApplyDisabled(meta.Disabled)
	return handle
end

local function popupPosition(anchor, popup, width, height)
	local viewport = viewportSize()
	local absolute = anchor.AbsolutePosition
	local anchorSize = anchor.AbsoluteSize
	local x = clamp(absolute.X + anchorSize.X - width, 8, viewport.X - width - 8)
	local below = absolute.Y + anchorSize.Y + 6
	local y = below + height <= viewport.Y - 8 and below or math.max(8, absolute.Y - height - 6)
	popup.Position = UDim2.fromOffset(x, y)
	popup.Size = UDim2.fromOffset(width, height)
end

local function selectedSummary(meta, multi)
	if multi then
		local selected = {}
		for _, value in ipairs(meta.Values) do
			if meta.Selected[tostring(value)] then
				table.insert(selected, tostring(value))
			end
		end
		if #selected == 0 then
			return "None"
		elseif #selected <= 2 then
			return table.concat(selected, ", ")
		end
		return tostring(#selected) .. " selected"
	end
	return meta.Value ~= nil and tostring(meta.Value) or "Select"
end

local function closeDropdown(meta)
	if meta.PopupBlocker then
		safeDestroy(meta.PopupBlocker)
		meta.PopupBlocker = nil
		meta.Popup = nil
		meta.Open = false
		if meta.Chevron then
			meta.Chevron.Text = "⌄"
		end
		safeCall(meta.Options.OnClosed, meta.Handle)
	end
end

local function openDropdown(meta, multi)
	if meta.Open then
		closeDropdown(meta)
		return
	end
	ensureRoot()
	local blocker = new("TextButton", {
		Name = "DropdownBlocker",
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		ZIndex = Z.Dropdown,
		Parent = State.Layers.Dropdown,
	})
	local popupHeight = math.min(310, (meta.Options.Search and 44 or 0) + math.max(1, math.min(#meta.Values, 7)) * 38 + 14)
	local popup = new("Frame", {
		Name = "Dropdown",
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = Z.Dropdown + 2,
		Parent = blocker,
	})
	bindTheme(popup, "BackgroundColor3", "SecondaryBackground")
	corner(popup, 14)
	addStroke(popup, 1, 0.25)
	popupPosition(meta.Selector, popup, math.max(210, meta.Selector.AbsoluteSize.X + 70), popupHeight)
	meta.PopupBlocker = blocker
	meta.Popup = popup
	meta.Open = true
	meta.Chevron.Text = "⌃"
	connect(blocker.Activated, function()
		closeDropdown(meta)
	end)
	connect(popup.InputBegan, function() end)

	local searchHeight = meta.Options.Search and 42 or 0
	local searchBox = nil
	if meta.Options.Search then
		searchBox = new("TextBox", {
			Name = "Search",
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 0, 32),
			Text = "",
			PlaceholderText = "Search values",
			ClearTextOnFocus = false,
			TextSize = 12,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = Z.Dropdown + 4,
			Parent = popup,
		})
		bindTheme(searchBox, "BackgroundColor3", "Card")
		bindTheme(searchBox, "TextColor3", "Text")
		bindTheme(searchBox, "PlaceholderColor3", "SubText")
		corner(searchBox, 9)
		padding(searchBox, 10, 10, 0, 0)
	end
	local list = new("ScrollingFrame", {
		Name = "Values",
		Position = UDim2.fromOffset(6, searchHeight + 6),
		Size = UDim2.new(1, -12, 1, -(searchHeight + 12)),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 2,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = Z.Dropdown + 3,
		Parent = popup,
	})
	local filtered = shallowCopy(meta.Values)
	local rowHeight = 38
	local poolCount = math.max(3, math.ceil(list.AbsoluteSize.Y / rowHeight) + 3)
	local pool = {}

	local function choose(value)
		if multi then
			local key = tostring(value)
			meta.Selected[key] = not meta.Selected[key] or nil
			local result = {}
			for _, candidate in ipairs(meta.Values) do
				if meta.Selected[tostring(candidate)] then
					table.insert(result, candidate)
				end
			end
			setMetaValue(meta, result, true)
			meta.ValueLabel.Text = selectedSummary(meta, true)
		else
			setMetaValue(meta, value, true)
			meta.ValueLabel.Text = selectedSummary(meta, false)
			closeDropdown(meta)
		end
	end

	for poolIndex = 1, poolCount do
		local row = new("TextButton", {
			Name = "Value",
			Size = UDim2.new(1, -4, 0, rowHeight - 3),
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			ZIndex = Z.Dropdown + 4,
			Parent = list,
		})
		corner(row, 9)
		local label = applyTextStyle(new("TextLabel", {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -42, 1, 0),
			Text = "",
			ZIndex = Z.Dropdown + 5,
			Parent = row,
		}), 12, false)
		local check = applyTextStyle(new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 0),
			Size = UDim2.fromOffset(24, rowHeight - 3),
			Text = "✓",
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
			ZIndex = Z.Dropdown + 5,
			Parent = row,
		}), 13, true, "Accent")
		local entry = { Button = row, Label = label, Check = check, Index = 0, Value = nil }
		pool[poolIndex] = entry
		connect(row.MouseEnter, function()
			Utils.Tween(row, "Fast", { BackgroundTransparency = 0.25 })
			bindTheme(row, "BackgroundColor3", "CardHover")
		end)
		connect(row.MouseLeave, function()
			Utils.Tween(row, "Fast", { BackgroundTransparency = 1 })
		end)
		connect(row.Activated, function()
			if entry.Value ~= nil then
				choose(entry.Value)
			end
		end)
	end

	local function refreshRows()
		list.CanvasSize = UDim2.fromOffset(0, #filtered * rowHeight)
		local first = math.max(1, math.floor(list.CanvasPosition.Y / rowHeight) + 1)
		for poolIndex, entry in ipairs(pool) do
			local valueIndex = first + poolIndex - 1
			local value = filtered[valueIndex]
			entry.Index = valueIndex
			entry.Value = value
			entry.Button.Visible = value ~= nil
			entry.Button.Position = UDim2.fromOffset(2, (valueIndex - 1) * rowHeight)
			if value ~= nil then
				entry.Label.Text = tostring(value)
				entry.Check.Visible = multi and meta.Selected[tostring(value)] == true or (not multi and valuesEqual(meta.Value, value))
			end
		end
	end
	connect(list:GetPropertyChangedSignal("CanvasPosition"), refreshRows)
	if searchBox then
		connect(searchBox:GetPropertyChangedSignal("Text"), function()
			local query = string.lower(searchBox.Text)
			filtered = {}
			for _, value in ipairs(meta.Values) do
				if query == "" or string.find(string.lower(tostring(value)), query, 1, true) then
					table.insert(filtered, value)
				end
			end
			list.CanvasPosition = Vector2.new(0, 0)
			refreshRows()
		end)
		task.defer(function()
			if searchBox.Parent then searchBox:CaptureFocus() end
		end)
	end
	refreshRows()
	safeCall(meta.Options.OnOpened, meta.Handle)
end

local function addDropdown(parent, options, multi)
	options = merge({ Title = multi and "Multi Dropdown" or "Dropdown", Values = {}, Search = false }, options)
	local kind = multi and "MultiDropdown" or "Dropdown"
	local handle, meta, _, control = createCard(parent, kind, options, 62)
	meta.Values = shallowCopy(options.Values)
	meta.Selected = {}
	if multi then
		local defaults = type(meta.Value) == "table" and meta.Value or (options.Default or {})
		for _, value in ipairs(defaults) do
			meta.Selected[tostring(value)] = true
		end
		meta.Value = shallowCopy(defaults)
	else
		meta.Value = meta.Value ~= nil and meta.Value or options.Default or meta.Values[1]
	end
	local selector = new("TextButton", {
		Name = "Selector",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(116, 36),
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Parent = control,
	})
	bindTheme(selector, "BackgroundColor3", "CardHover")
	corner(selector, 10)
	local valueLabel = applyTextStyle(new("TextLabel", {
		Position = UDim2.fromOffset(9, 0),
		Size = UDim2.new(1, -34, 1, 0),
		Text = selectedSummary(meta, multi),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = selector,
	}), 11, false)
	local chevron = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 0),
		Size = UDim2.fromOffset(22, 36),
		Text = "⌄",
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = selector,
	}), 14, true, "SubText")
	meta.Selector = selector
	meta.ValueLabel = valueLabel
	meta.Chevron = chevron
	meta.Multi = multi
	meta.NormalizeValue = function(value)
		if multi then
			return type(value) == "table" and shallowCopy(value) or {}
		end
		return value
	end
	meta.ApplyValue = function(value)
		if multi then
			meta.Selected = {}
			for _, selected in ipairs(value or {}) do
				meta.Selected[tostring(selected)] = true
			end
		end
		valueLabel.Text = selectedSummary(meta, multi)
	end
	meta.ApplyDisabled = function(disabled)
		selector.Active = not disabled
		selector.BackgroundTransparency = disabled and 0.5 or 0
		applyDisabledVisual(meta, disabled)
	end
	meta.Destroy = function()
		closeDropdown(meta)
	end
	connect(selector.Activated, function()
		if not meta.Disabled and not meta.DependencyDisabled then
			openDropdown(meta, multi)
		end
	end, meta.Maid)
	setMetaValue(meta, meta.Value, false)
	meta.ApplyDisabled(meta.Disabled)
	return handle
end

function iOS.AddDropdown(parent, options)
	return addDropdown(parent, options, false)
end

function iOS.AddMultiDropdown(parent, options)
	return addDropdown(parent, options, true)
end

function iOS.SetValues(handle, values)
	local meta = getMeta(handle)
	if not meta or (meta.Type ~= "Dropdown" and meta.Type ~= "MultiDropdown") or type(values) ~= "table" then
		return false
	end
	closeDropdown(meta)
	meta.Values = shallowCopy(values)
	if meta.Multi then
		local kept = {}
		for _, value in ipairs(meta.Value or {}) do
			if arrayFind(meta.Values, value) then table.insert(kept, value) end
		end
		setMetaValue(meta, kept, true)
	elseif not arrayFind(meta.Values, meta.Value) then
		setMetaValue(meta, meta.Values[1], true)
	end
	return true
end

function iOS.AddKeybind(parent, options)
	options = merge({ Title = "Keybind", Default = Enum.KeyCode.RightShift, Mode = "Toggle" }, options)
	local handle, meta, _, control = createCard(parent, "Keybind", options, 58)
	local button = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(108, 34),
		Text = tostring(options.Default.Name or options.Default),
		TextSize = 11,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Parent = control,
	})
	bindTheme(button, "BackgroundColor3", "CardHover")
	bindTheme(button, "TextColor3", "Text")
	corner(button, 9)
	meta.Value = options.Default
	meta.Button = button
	meta.Binding = {
		Key = options.Default,
		Mode = options.Mode,
		Callback = options.Callback,
		Active = options.Mode == "Always",
		Capturing = false,
	}
	State.Keybinds[handle.Id] = meta.Binding
	meta.ApplyValue = function(value)
		meta.Binding.Key = value
		button.Text = value and tostring(value.Name or value) or "None"
	end
	meta.Destroy = function()
		State.Keybinds[handle.Id] = nil
	end
	connect(button.Activated, function()
		if meta.Disabled then return end
		meta.Binding.Capturing = true
		button.Text = "Press a key…"
		local capture
		capture = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement then return end
			local key = input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode or input.UserInputType
			meta.Binding.Capturing = false
			capture:Disconnect()
			setMetaValue(meta, key, true)
		end)
	end, meta.Maid)
	setMetaValue(meta, options.Default, false)
	if options.Mode == "Always" then
		task.defer(safeCall, options.Callback, true)
	end
	return handle
end

local function colorToHex(value)
	return string.format("#%02X%02X%02X", math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5))
end

local function hexToColor(text)
	text = string.gsub(tostring(text), "#", "")
	if #text == 3 then
		text = string.sub(text, 1, 1):rep(2) .. string.sub(text, 2, 2):rep(2) .. string.sub(text, 3, 3):rep(2)
	end
	if #text ~= 6 or not string.match(text, "^[%da-fA-F]+$") then return nil end
	return Color3.fromRGB(tonumber(string.sub(text, 1, 2), 16), tonumber(string.sub(text, 3, 4), 16), tonumber(string.sub(text, 5, 6), 16))
end

local function closeColorPicker(meta)
	if meta.ColorPopupBlocker then
		safeDestroy(meta.ColorPopupBlocker)
		meta.ColorPopupBlocker = nil
		meta.ColorPopup = nil
	end
end

local function openColorPicker(meta)
	if meta.ColorPopup then closeColorPicker(meta) return end
	local blocker = new("TextButton", {
		Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false,
		BackgroundTransparency = 1, ZIndex = Z.Popover, Parent = State.Layers.Popover,
	})
	local popup = new("Frame", {
		BackgroundTransparency = 0.02, BorderSizePixel = 0, ZIndex = Z.Popover + 2, Parent = blocker,
	})
	bindTheme(popup, "BackgroundColor3", "SecondaryBackground")
	corner(popup, 16)
	addStroke(popup, 1, 0.25)
	popupPosition(meta.Swatch, popup, 260, 286)
	meta.ColorPopupBlocker = blocker
	meta.ColorPopup = popup
	connect(blocker.Activated, function() closeColorPicker(meta) end)

	local hue, saturation, brightness = meta.Value:ToHSV()
	local alpha = meta.Alpha or 0
	local square = new("Frame", {
		Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 150),
		BackgroundColor3 = Color3.fromHSV(hue, 1, 1), BorderSizePixel = 0, ZIndex = Z.Popover + 3, Parent = popup,
	})
	corner(square, 10)
	local whiteLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color(255,255,255), BorderSizePixel = 0, ZIndex = Z.Popover + 4, Parent = square })
	corner(whiteLayer, 10)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = whiteLayer })
	local blackLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color(0,0,0), BorderSizePixel = 0, ZIndex = Z.Popover + 5, Parent = square })
	corner(blackLayer, 10)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }), Parent = blackLayer })
	local cursor = new("Frame", {
		AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(saturation, 1-brightness),
		Size = UDim2.fromOffset(14,14), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = Z.Popover + 7, Parent = square,
	})
	corner(cursor, 7)
	local cursorStroke = new("UIStroke", { Color = color(255,255,255), Thickness = 2, Parent = cursor })

	local hueBar = new("Frame", { Position = UDim2.fromOffset(12, 174), Size = UDim2.new(1,-24,0,12), BorderSizePixel = 0, ZIndex = Z.Popover + 3, Parent = popup })
	corner(hueBar, 6)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0,1,1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17,1,1)),
			ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33,1,1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5,1,1)),
			ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67,1,1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83,1,1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1,1,1)),
		}), Parent = hueBar,
	})
	local hueKnob = new("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(hue,0.5), Size = UDim2.fromOffset(8,18), BackgroundColor3 = color(255,255,255), BorderSizePixel = 0, ZIndex = Z.Popover + 5, Parent = hueBar })
	corner(hueKnob, 4)

	local alphaBar = new("Frame", { Position = UDim2.fromOffset(12, 198), Size = UDim2.new(1,-24,0,12), BackgroundColor3 = meta.Value, BorderSizePixel = 0, ZIndex = Z.Popover + 3, Parent = popup })
	corner(alphaBar, 6)
	new("UIGradient", { Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,0.85)}), Parent = alphaBar })
	local alphaKnob = new("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(alpha,0.5), Size = UDim2.fromOffset(8,18), BackgroundColor3 = color(255,255,255), BorderSizePixel = 0, ZIndex = Z.Popover + 5, Parent = alphaBar })
	corner(alphaKnob, 4)

	local hexBox = new("TextBox", {
		Position = UDim2.fromOffset(12, 224), Size = UDim2.new(0.48,-8,0,38), Text = colorToHex(meta.Value),
		TextSize = 12, Font = Enum.Font.Code, ClearTextOnFocus = false, BackgroundTransparency = 0,
		BorderSizePixel = 0, ZIndex = Z.Popover + 4, Parent = popup,
	})
	bindTheme(hexBox, "BackgroundColor3", "Card")
	bindTheme(hexBox, "TextColor3", "Text")
	corner(hexBox, 10)
	local rgbLabel = applyTextStyle(new("TextLabel", {
		Position = UDim2.new(0.5,4,0,224), Size = UDim2.new(0.5,-16,0,38), TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0, ZIndex = Z.Popover + 4, Parent = popup,
	}), 10, false, "SubText")
	bindTheme(rgbLabel, "BackgroundColor3", "Card")
	corner(rgbLabel, 10)

	local function commitColor(fire)
		local selected = Color3.fromHSV(hue, saturation, brightness)
		meta.Alpha = alpha
		square.BackgroundColor3 = Color3.fromHSV(hue,1,1)
		alphaBar.BackgroundColor3 = selected
		cursor.Position = UDim2.fromScale(saturation, 1-brightness)
		hueKnob.Position = UDim2.fromScale(hue,0.5)
		alphaKnob.Position = UDim2.fromScale(alpha,0.5)
		hexBox.Text = colorToHex(selected)
		rgbLabel.Text = string.format("RGB %d, %d, %d", selected.R*255, selected.G*255, selected.B*255)
		setMetaValue(meta, selected, fire)
		if fire then safeCall(meta.ColorCallback, selected, alpha) end
	end
	registerDrag(square, function(position)
		saturation = clamp((position.X-square.AbsolutePosition.X)/math.max(square.AbsoluteSize.X,1),0,1)
		brightness = 1-clamp((position.Y-square.AbsolutePosition.Y)/math.max(square.AbsoluteSize.Y,1),0,1)
		commitColor(true)
	end)
	registerDrag(hueBar, function(position)
		hue = clamp((position.X-hueBar.AbsolutePosition.X)/math.max(hueBar.AbsoluteSize.X,1),0,1)
		commitColor(true)
	end)
	registerDrag(alphaBar, function(position)
		alpha = clamp((position.X-alphaBar.AbsolutePosition.X)/math.max(alphaBar.AbsoluteSize.X,1),0,1)
		commitColor(true)
	end)
	connect(hexBox.FocusLost, function()
		local parsed = hexToColor(hexBox.Text)
		if parsed then
			hue, saturation, brightness = parsed:ToHSV()
			commitColor(true)
		else
			hexBox.Text = colorToHex(meta.Value)
		end
	end)
	commitColor(false)
end

function iOS.AddColorPicker(parent, options)
	options = merge({ Title = "Color", Default = Color3.fromRGB(0, 122, 255), Transparency = 0 }, options)
	local handle, meta, _, control = createCard(parent, "ColorPicker", options, 60)
	local swatch = new("TextButton", {
		AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,0,0.5,0), Size = UDim2.fromOffset(56,34),
		Text = "", AutoButtonColor = false, BackgroundColor3 = options.Default, BorderSizePixel = 0, Parent = control,
	})
	corner(swatch, 10)
	addStroke(swatch, 2, 0.15)
	meta.Swatch = swatch
	meta.Value = typeof(meta.Value) == "Color3" and meta.Value or options.Default
	meta.Alpha = clamp(options.Transparency or 0,0,1)
	meta.ColorCallback = options.Callback
	meta.Callback = nil
	meta.NormalizeValue = function(value) return typeof(value) == "Color3" and value or meta.Value end
	meta.ApplyValue = function(value) swatch.BackgroundColor3 = value end
	meta.Destroy = function() closeColorPicker(meta) end
	connect(swatch.Activated, function()
		if not meta.Disabled then openColorPicker(meta) end
	end, meta.Maid)
	setMetaValue(meta, meta.Value, false)
	return handle
end

function iOS.AddParagraph(parent, options)
	options = merge({ Title = "Information", Content = "" }, options)
	options.Description = options.Content
	local handle, meta, frame = createCard(parent, "Paragraph", options, 82)
	meta.TitleLabel.Size = UDim2.new(1, -32, 0, 28)
	meta.DescriptionLabel.Size = UDim2.new(1, -32, 0, 0)
	meta.DescriptionLabel.AutomaticSize = Enum.AutomaticSize.Y
	frame.AutomaticSize = Enum.AutomaticSize.Y
	padding(frame, 0, 0, 0, 12)
	return handle
end

function iOS.AddLabel(parent, options)
	if type(options) == "string" then options = { Title = options } end
	options = options or {}
	local handle, meta, frame = createCard(parent, "Label", options, 36)
	frame.BackgroundTransparency = 1
	meta.TitleLabel.Size = UDim2.new(1, -24, 1, 0)
	return handle
end

function iOS.AddDivider(parent, options)
	options = options or {}
	local container, parentMeta = resolveContainer(parent)
	assert(container, "AddDivider expects a valid parent")
	local frame = new("Frame", { Name = "Divider", Size = UDim2.new(1,-12,0,1), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = container })
	bindTheme(frame, "BackgroundColor3", "Border")
	local handle = makeHandle("Divider", frame, { WindowId = inheritWindowId(parentMeta), Parent = parentMeta, Options = options, Maid = newMaid() })
	return handle
end

function iOS.AddSpacer(parent, options)
	if type(options) == "number" then options = { Height = options } end
	options = merge({ Height = 12 }, options)
	local container, parentMeta = resolveContainer(parent)
	assert(container, "AddSpacer expects a valid parent")
	local frame = new("Frame", { Name = "Spacer", Size = UDim2.new(1,0,0,options.Height), BackgroundTransparency = 1, Parent = container })
	local handle = makeHandle("Spacer", frame, { WindowId = inheritWindowId(parentMeta), Parent = parentMeta, Options = options, Maid = newMaid() })
	return handle
end

function iOS.AddProgress(parent, options)
	options = merge({ Title = "Progress", Value = 0, Max = 100 }, options)
	options.Default = options.Value
	local handle, meta, frame = createCard(parent, "Progress", options, 72)
	local valueLabel = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-14,0,8), Size = UDim2.fromOffset(70,28),
		TextXAlignment = Enum.TextXAlignment.Right, Parent = frame,
	}), 12, true, "Accent")
	local track = new("Frame", {
		Position = UDim2.new(0,16,1,-16), Size = UDim2.new(1,-32,0,7), BackgroundTransparency = 0,
		BorderSizePixel = 0, Parent = frame,
	})
	bindTheme(track, "BackgroundColor3", "CardHover")
	corner(track, 4)
	local fill = new("Frame", { Size = UDim2.fromScale(0,1), BorderSizePixel = 0, Parent = track })
	bindTheme(fill, "BackgroundColor3", "Accent")
	corner(fill, 4)
	meta.Max = math.max(0.0001, tonumber(options.Max) or 100)
	meta.NormalizeValue = function(value) return clamp(tonumber(value) or 0, 0, meta.Max) end
	meta.ApplyValue = function(value)
		Utils.Tween(fill, "Normal", { Size = UDim2.fromScale(value/meta.Max,1) })
		valueLabel.Text = string.format("%d%%", math.floor((value/meta.Max)*100+0.5))
	end
	setMetaValue(meta, options.Value, false)
	return handle
end

function iOS.SetProgress(handle, value, maximum)
	local meta = getMeta(handle, "Progress")
	if not meta then return false end
	if maximum then meta.Max = math.max(0.0001, tonumber(maximum) or meta.Max) end
	return setMetaValue(meta, value, true)
end

function iOS.AddStatus(parent, options)
	options = merge({ Title = "Status", Status = "Unknown", Type = "Neutral" }, options)
	local handle, meta, _, control = createCard(parent, "Status", options, 56)
	local pill = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,0,0.5,0), Size = UDim2.fromOffset(94,28),
		Text = tostring(options.Status), TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0.1, Parent = control,
	}), 11, true)
	corner(pill, 14)
	local typeName = string.lower(tostring(options.Type))
	local key = typeName == "success" and "Success" or typeName == "warning" and "Warning"
		or typeName == "danger" and "Danger" or typeName == "info" and "Accent" or "CardHover"
	bindTheme(pill, "BackgroundColor3", key)
	meta.Value = options.Status
	meta.ApplyValue = function(value) pill.Text = tostring(value) end
	setMetaValue(meta, options.Status, false)
	return handle
end

function iOS.AddNavigation(parent, options)
	options = merge({ Title = "Navigation", Icon = "settings" }, options)
	local handle, meta, frame = createCard(parent, "Navigation", options, 60)
	local chevron = applyTextStyle(new("TextLabel", {
		AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-14,0.5,0), Size = UDim2.fromOffset(24,30),
		Text = "›", TextXAlignment = Enum.TextXAlignment.Center, Parent = frame,
	}), 22, true, "SubText")
	local hit = new("TextButton", { Size = UDim2.fromScale(1,1), Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = frame })
	connect(hit.MouseEnter, function() Utils.Tween(frame,"Fast",{BackgroundColor3=State.Theme.CardHover}) end, meta.Maid)
	connect(hit.MouseLeave, function() Utils.Tween(frame,"Fast",{BackgroundColor3=State.Theme.Card}) end, meta.Maid)
	connect(hit.Activated, function()
		if not meta.Disabled then safeCall(options.Callback or options.OnClicked, handle) end
	end, meta.Maid)
	return handle
end

function iOS.AddSegmentedControl(parent, options)
	options = merge({ Title = "", Values = {"First","Second"} }, options)
	options.Default = options.Default or options.Values[1]
	local handle, meta, frame = createCard(parent, "SegmentedControl", options, options.Title ~= "" and 88 or 56)
	local holder = new("Frame", {
		Position = options.Title ~= "" and UDim2.new(0,14,1,-48) or UDim2.fromOffset(10,10),
		Size = options.Title ~= "" and UDim2.new(1,-28,0,36) or UDim2.new(1,-20,1,-20),
		BorderSizePixel = 0, Parent = frame,
	})
	bindTheme(holder,"BackgroundColor3","CardHover")
	corner(holder,10)
	local layout = listLayout(holder,2,true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local buttons = {}
	meta.NormalizeValue = function(value) return arrayFind(options.Values,value) and value or options.Values[1] end
	meta.ApplyValue = function(value)
		for index, entry in ipairs(buttons) do
			local selected = entry.Value == value
			Utils.Tween(entry.Button,"Fast",{BackgroundTransparency=selected and 0 or 1})
			entry.Button.TextColor3 = selected and State.Theme.Text or State.Theme.SubText
		end
	end
	meta.ThemeRefresh = function() meta.ApplyValue(meta.Value) end
	for index,value in ipairs(options.Values) do
		local button = new("TextButton", {
			LayoutOrder=index, Size=UDim2.new(1/#options.Values,-3,1,-4), Text=tostring(value), TextSize=11,
			Font=Enum.Font.GothamMedium, AutoButtonColor=false, BackgroundTransparency=1, BorderSizePixel=0, Parent=holder,
		})
		bindTheme(button,"BackgroundColor3","Card")
		corner(button,8)
		buttons[index]={Button=button,Value=value}
		connect(button.Activated,function() if not meta.Disabled then setMetaValue(meta,value,true) end end,meta.Maid)
	end
	setMetaValue(meta,meta.Value or options.Default,false)
	return handle
end

function iOS.AddStepper(parent, options)
	options = merge({ Title="Amount", Default=1, Min=0, Max=100, Step=1 },options)
	local handle,meta,_,control=createCard(parent,"Stepper",options,58)
	local holder=new("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(112,34),BorderSizePixel=0,Parent=control})
	bindTheme(holder,"BackgroundColor3","CardHover")
	corner(holder,10)
	local minus=new("TextButton",{Size=UDim2.fromOffset(34,34),Text="−",TextSize=18,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=1,Parent=holder})
	local valueLabel=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(34,0),Size=UDim2.new(1,-68,1,0),TextXAlignment=Enum.TextXAlignment.Center,Parent=holder}),12,true)
	local plus=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=UDim2.fromOffset(34,34),Text="+",TextSize=18,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=1,Parent=holder})
	bindTheme(minus,"TextColor3","Accent") bindTheme(plus,"TextColor3","Accent")
	meta.NormalizeValue=function(value) return clamp(round(tonumber(value) or options.Min,options.Step),options.Min,options.Max) end
	meta.ApplyValue=function(value) valueLabel.Text=tostring(value) end
	connect(minus.Activated,function() if not meta.Disabled then setMetaValue(meta,meta.Value-options.Step,true) end end,meta.Maid)
	connect(plus.Activated,function() if not meta.Disabled then setMetaValue(meta,meta.Value+options.Step,true) end end,meta.Maid)
	setMetaValue(meta,meta.Value or options.Default,false)
	return handle
end

function iOS.AddRadioGroup(parent, options)
	options=merge({Title="Mode",Values={},Default=nil},options)
	options.Default=options.Default or options.Values[1]
	local handle,meta,frame=createCard(parent,"RadioGroup",options,54+#options.Values*36)
	local holder=new("Frame",{Position=UDim2.fromOffset(12,44),Size=UDim2.new(1,-24,0,#options.Values*34),BackgroundTransparency=1,Parent=frame})
	local layout=listLayout(holder,2) layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
	local rows={}
	meta.NormalizeValue=function(value) return arrayFind(options.Values,value) and value or options.Values[1] end
	meta.ApplyValue=function(value)
		for _,entry in ipairs(rows) do
			entry.Dot.BackgroundColor3=entry.Value==value and State.Theme.Accent or State.Theme.CardHover
			entry.Label.TextColor3=entry.Value==value and State.Theme.Text or State.Theme.SubText
		end
	end
	meta.ThemeRefresh=function() meta.ApplyValue(meta.Value) end
	for _,value in ipairs(options.Values) do
		local row=new("TextButton",{Size=UDim2.new(1,0,0,32),Text="",AutoButtonColor=false,BackgroundTransparency=1,Parent=holder})
		local dot=new("Frame",{Position=UDim2.fromOffset(4,7),Size=UDim2.fromOffset(18,18),BorderSizePixel=0,Parent=row}) corner(dot,9)
		local label=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(32,0),Size=UDim2.new(1,-32,1,0),Text=tostring(value),Parent=row}),12,false,"SubText")
		table.insert(rows,{Value=value,Dot=dot,Label=label})
		connect(row.Activated,function() if not meta.Disabled then setMetaValue(meta,value,true) end end,meta.Maid)
	end
	setMetaValue(meta,meta.Value or options.Default,false)
	return handle
end

function iOS.AddCheckbox(parent,options)
	options=merge({Title="Checkbox",Default=false},options)
	local handle,meta,_,control=createCard(parent,"Checkbox",options,56)
	local box=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(28,28),Text="",TextSize=16,Font=Enum.Font.GothamBold,AutoButtonColor=false,BorderSizePixel=0,Parent=control})
	corner(box,8) addStroke(box,1,0.2)
	meta.NormalizeValue=function(value)return value==true end
	meta.ApplyValue=function(value) box.Text=value and "✓" or "" box.BackgroundColor3=value and State.Theme.Accent or State.Theme.CardHover end
	meta.ThemeRefresh=function()meta.ApplyValue(meta.Value)end
	connect(box.Activated,function()if not meta.Disabled then setMetaValue(meta,not meta.Value,true)end end,meta.Maid)
	setMetaValue(meta,meta.Value==true,false)
	return handle
end

local function addDateTimePicker(parent,options,isTime)
	options=options or {}
	local now=os.date("!*t")
	local defaults=isTime and {Hour=now.hour,Minute=now.min} or {Year=now.year,Month=now.month,Day=now.day}
	options=merge({Title=isTime and "Time" or "Date",Default=defaults},options)
	local handle,meta,_,control=createCard(parent,isTime and "TimePicker" or "DatePicker",options,62)
	local fields=isTime and {{"Hour",0,23},{"Minute",0,59}} or {{"Year",1970,2100},{"Month",1,12},{"Day",1,31}}
	local holder=new("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(isTime and 96 or 116,36),BackgroundTransparency=1,Parent=control})
	local layout=listLayout(holder,3,true) layout.HorizontalAlignment=Enum.HorizontalAlignment.Right
	local boxes={}
	meta.NormalizeValue=function(value)
		value=type(value)=="table" and value or defaults
		local result={}
		for _,field in ipairs(fields) do result[field[1]]=clamp(tonumber(value[field[1]]) or defaults[field[1]],field[2],field[3]) end
		return result
	end
	meta.ApplyValue=function(value)
		for _,field in ipairs(fields) do boxes[field[1]].Text=string.format(field[1]=="Year" and "%04d" or "%02d",value[field[1]]) end
	end
	for _,field in ipairs(fields) do
		local box=new("TextBox",{Size=UDim2.new(1/#fields,-2,1,0),Text="",TextSize=10,Font=Enum.Font.GothamMedium,ClearTextOnFocus=false,BackgroundTransparency=0,BorderSizePixel=0,Parent=holder})
		bindTheme(box,"BackgroundColor3","CardHover") bindTheme(box,"TextColor3","Text") corner(box,8)
		boxes[field[1]]=box
		connect(box.FocusLost,function()
			local value=shallowCopy(meta.Value) value[field[1]]=tonumber(box.Text) or value[field[1]] setMetaValue(meta,value,true)
		end,meta.Maid)
	end
	setMetaValue(meta,meta.Value or options.Default,false)
	return handle
end

function iOS.AddDatePicker(parent,options)return addDateTimePicker(parent,options,false)end
function iOS.AddTimePicker(parent,options)return addDateTimePicker(parent,options,true)end

local function rebuildList(meta)
	for _,child in ipairs(meta.ListBody:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
	for index,item in ipairs(meta.Items)do
		local row=new("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,LayoutOrder=index,Parent=meta.ListBody})
		local label=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(8,0),Size=UDim2.new(1,-44,1,0),Text=type(item)=="table" and tostring(item.Title or item.Value or index)or tostring(item),Parent=row}),11,false)
		local remove=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-5,0.5,0),Size=UDim2.fromOffset(24,24),Text="×",TextSize=14,Font=Enum.Font.Gotham,AutoButtonColor=false,BackgroundTransparency=1,Visible=meta.Options.Removable==true,Parent=row})
		bindTheme(remove,"TextColor3","Danger")
		connect(remove.Activated,function()iOS.ListRemoveItem(meta.Handle,index)end,meta.Maid)
	end
end

function iOS.AddList(parent,options)
	options=merge({Title="List",Items={},Removable=false},options)
	local handle,meta,frame=createCard(parent,"List",options,60+math.min(#options.Items,6)*34)
	frame.AutomaticSize=Enum.AutomaticSize.Y
	local body=new("Frame",{Position=UDim2.fromOffset(12,46),Size=UDim2.new(1,-24,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Parent=frame})
	listLayout(body,1)
	meta.Items=shallowCopy(options.Items) meta.ListBody=body meta.Value=meta.Items
	rebuildList(meta)
	return handle
end

function iOS.ListAddItem(handle,item)
	local meta=getMeta(handle,"List") if not meta then return false end
	table.insert(meta.Items,item) meta.Value=meta.Items rebuildList(meta) safeCall(meta.Callback,meta.Items) return true
end

function iOS.ListRemoveItem(handle,indexOrValue)
	local meta=getMeta(handle,"List") if not meta then return false end
	local index=type(indexOrValue)=="number" and indexOrValue or arrayFind(meta.Items,indexOrValue)
	if not index or not meta.Items[index]then return false end
	table.remove(meta.Items,index) meta.Value=meta.Items rebuildList(meta) safeCall(meta.Callback,meta.Items) return true
end

local function rebuildTable(meta)
	for _,child in ipairs(meta.TableBody:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
	local columns=meta.Columns
	local function addRow(values,header,index)
		local row=new("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=header and 0.25 or 1,LayoutOrder=index,Parent=meta.TableBody})
		if header then bindTheme(row,"BackgroundColor3","CardHover") corner(row,7)end
		for columnIndex,column in ipairs(columns)do
			local value=header and column or (type(values)=="table" and (values[column]~=nil and values[column] or values[columnIndex]) or values)
			local label=applyTextStyle(new("TextLabel",{Position=UDim2.new((columnIndex-1)/#columns,6,0,0),Size=UDim2.new(1/#columns,-10,1,0),Text=tostring(value or ""),TextTruncate=Enum.TextTruncate.AtEnd,Parent=row}),10,header,"Text")
		end
	end
	addRow(columns,true,1)
	for index,row in ipairs(meta.Rows)do addRow(row,false,index+1)end
end

function iOS.AddTable(parent,options)
	options=merge({Title="Table",Columns={},Rows={}},options)
	local handle,meta,frame=createCard(parent,"Table",options,100+math.min(#options.Rows,6)*34)
	local scroll=new("ScrollingFrame",{Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,0,math.min(238,34*(#options.Rows+1))),CanvasSize=UDim2.fromOffset(0,34*(#options.Rows+1)),ScrollBarThickness=2,BackgroundTransparency=1,BorderSizePixel=0,Parent=frame})
	local body=new("Frame",{Size=UDim2.new(1,-4,0,34*(#options.Rows+1)),BackgroundTransparency=1,Parent=scroll}) listLayout(body,1)
	meta.Columns=shallowCopy(options.Columns) meta.Rows=shallowCopy(options.Rows) meta.TableBody=body meta.Value=meta.Rows
	rebuildTable(meta)
	return handle
end

function iOS.TableSetRows(handle,rows)
	local meta=getMeta(handle,"Table")if not meta or type(rows)~="table"then return false end
	meta.Rows=shallowCopy(rows) meta.Value=meta.Rows rebuildTable(meta)return true
end

function iOS.AddCode(parent,options)
	options=merge({Title="Code",Language="lua",Content="",LineNumbers=true},options)
	local lines={} for line in (tostring(options.Content).."\n"):gmatch("(.-)\n")do table.insert(lines,line)end
	if options.LineNumbers then for index,line in ipairs(lines)do lines[index]=string.format("%3d  %s",index,line)end end
	local display=table.concat(lines,"\n")
	local handle,meta,frame=createCard(parent,"Code",options,190)
	local copyButton=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,8),Size=UDim2.fromOffset(54,26),Text="Copy",TextSize=10,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=0,Parent=frame})
	bindTheme(copyButton,"BackgroundColor3","CardHover")bindTheme(copyButton,"TextColor3","Text")corner(copyButton,8)
	local box=new("TextBox",{Position=UDim2.fromOffset(12,44),Size=UDim2.new(1,-24,1,-56),Text=display,TextSize=12,Font=Enum.Font.Code,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextEditable=false,ClearTextOnFocus=false,MultiLine=true,TextWrapped=false,BackgroundTransparency=0,BorderSizePixel=0,Parent=frame})
	bindTheme(box,"BackgroundColor3","Background")bindTheme(box,"TextColor3","Text")corner(box,9)padding(box,10,10,8,8)
	meta.Value=options.Content meta.CodeBox=box
	connect(copyButton.Activated,function()iOS.Copy(options.Content,true)end,meta.Maid)
	return handle
end

local function appendConsole(meta,text,typeName)
	local prefix=typeName=="Warning" and "[WARN] " or typeName=="Error" and "[ERROR] " or "[INFO] "
	table.insert(meta.Lines,{Text=prefix..tostring(text),Type=typeName})
	while #meta.Lines>meta.MaxLines do table.remove(meta.Lines,1)end
	local rendered={}for _,line in ipairs(meta.Lines)do table.insert(rendered,line.Text)end
	meta.Output.Text=table.concat(rendered,"\n")
	task.defer(function()
		if meta.OutputScroll and meta.OutputScroll.Parent then
			meta.OutputScroll.CanvasPosition=Vector2.new(0,math.max(0,meta.OutputScroll.AbsoluteCanvasSize.Y-meta.OutputScroll.AbsoluteSize.Y))
		end
	end)
end

function iOS.AddConsole(parent,options)
	options=merge({Title="Console",MaxLines=100},options)
	local handle,meta,frame=createCard(parent,"Console",options,220)
	local scroll=new("ScrollingFrame",{Position=UDim2.fromOffset(12,44),Size=UDim2.new(1,-24,1,-56),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=2,BackgroundTransparency=0,BorderSizePixel=0,Parent=frame})
	bindTheme(scroll,"BackgroundColor3","Background")corner(scroll,9)
	local output=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(10,8),Size=UDim2.new(1,-20,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text="",TextSize=11,Font=Enum.Font.Code,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=false,Parent=scroll}),11,false,"Text")
	meta.Output=output meta.OutputScroll=scroll meta.Lines={} meta.MaxLines=options.MaxLines meta.Value=meta.Lines
	return handle
end

function iOS.ConsolePrint(handle,text)local meta=getMeta(handle,"Console")if not meta then return false end appendConsole(meta,text,"Info")return true end
function iOS.ConsoleWarn(handle,text)local meta=getMeta(handle,"Console")if not meta then return false end appendConsole(meta,text,"Warning")return true end
function iOS.ConsoleError(handle,text)local meta=getMeta(handle,"Console")if not meta then return false end appendConsole(meta,text,"Error")return true end
function iOS.ClearConsole(handle)local meta=getMeta(handle,"Console")if not meta then return false end table.clear(meta.Lines)meta.Output.Text=""return true end

function iOS.AddChangelog(parent,options)
	options=merge({Version="1.0.0",Changes={}},options)
	local content={}for _,change in ipairs(options.Changes)do table.insert(content,"• "..tostring(change))end
	return iOS.AddParagraph(parent,{Title="Version "..tostring(options.Version),Content=table.concat(content,"\n"),Icon="code"})
end

function iOS.AddCard(parent,options)
	options=options or {}
	local handle,meta=createCard(parent,"Card",options,64)
	meta.Value=options.Value
	return handle
end

function iOS.AddStat(parent,options)
	options=merge({Title="Statistic",Value="0",Animated=false},options)
	local handle,meta,_,control=createCard(parent,"Stat",options,64)
	local valueLabel=applyTextStyle(new("TextLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(108,38),Text=tostring(options.Value),TextXAlignment=Enum.TextXAlignment.Right,Parent=control}),20,true,"Accent")
	meta.Value=options.Value
	meta.ApplyValue=function(value)
		if options.Animated and type(value)=="number"and type(meta.DisplayedValue)=="number"then
			local number=Instance.new("NumberValue")number.Value=meta.DisplayedValue
			connect(number.Changed,function(v)valueLabel.Text=tostring(math.floor(v+0.5))end,meta.Maid)
			local tween=TweenService:Create(number,TweenInfo.new(0.35),{Value=value})tween:Play()connect(tween.Completed,function()number:Destroy()end,meta.Maid)
		else valueLabel.Text=tostring(value)end
		meta.DisplayedValue=value
	end
	setMetaValue(meta,options.Value,false)
	return handle
end

function iOS.AddBanner(parent,options)
	options=merge({Title="Banner",Content="",Type="Info"},options)
	options.Description=options.Content
	local handle,meta,frame=createCard(parent,"Banner",options,78)
	local kind=string.lower(tostring(options.Type))
	local key=kind=="success"and"Success"or kind=="warning"and"Warning"or kind=="danger"and"Danger"or"Accent"
	local stripe=new("Frame",{Size=UDim2.new(0,5,1,-16),Position=UDim2.fromOffset(8,8),BorderSizePixel=0,Parent=frame})bindTheme(stripe,"BackgroundColor3",key)corner(stripe,3)
	meta.TitleLabel.Position=UDim2.fromOffset(24,10)meta.DescriptionLabel.Position=UDim2.fromOffset(24,36)
	return handle
end

function iOS.AddImage(parent,options)
	options=merge({Title="Image",Image="",Height=180,CornerRadius=16},options)
	local container,parentMeta=resolveContainer(parent)assert(container,"AddImage expects a valid parent")
	local image=new("ImageLabel",{Name=tostring(options.Title),Size=UDim2.new(1,0,0,options.Height),Image=tostring(options.Image),ScaleType=options.ScaleType or Enum.ScaleType.Crop,BackgroundTransparency=0,BorderSizePixel=0,Parent=container})
	bindTheme(image,"BackgroundColor3","Card")corner(image,options.CornerRadius)
	local handle,meta=makeHandle("Image",image,{WindowId=inheritWindowId(parentMeta),Parent=parentMeta,Options=options,Value=options.Image,Maid=newMaid()})
	meta.ApplyValue=function(value)image.Image=tostring(value)end
	return handle
end

function iOS.AddAvatar(parent,options)
	options=merge({Title="Avatar",UserId=1,Size=48},options)
	local handle,meta,_,control=createCard(parent,"Avatar",options,math.max(64,options.Size+16))
	local image=new("ImageLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(options.Size,options.Size),BackgroundTransparency=0,BorderSizePixel=0,Parent=control})
	bindTheme(image,"BackgroundColor3","CardHover")corner(image,math.floor(options.Size/2))
	task.spawn(function()
		local ok,result=pcall(function()return Players:GetUserThumbnailAsync(options.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)end)
		if ok and image.Parent then image.Image=result end
	end)
	meta.Image=image meta.Value=options.UserId
	return handle
end

function iOS.AddBadge(parent,options)
	if type(options)=="string"or type(options)=="number"then options={Text=tostring(options)}end
	options=merge({Text="NEW",Type="Accent"},options)
	local handle,meta,frame=createCard(parent,"Badge",{Title=options.Title or "Badge"},48)
	local badge=applyTextStyle(new("TextLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,0),Size=UDim2.fromOffset(50,24),Text=tostring(options.Text),TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,Parent=frame}),10,true)
	local key=State.Theme[options.Type]and options.Type or"Accent"bindTheme(badge,"BackgroundColor3",key)corner(badge,12)
	meta.Badge=badge meta.Value=options.Text meta.ApplyValue=function(value)badge.Text=tostring(value)end
	return handle
end

function iOS.SetBadge(handle,value)
	local meta=getMeta(handle)if not meta then return false end
	if meta.Badge then meta.Badge.Text=tostring(value or"")meta.Badge.Visible=value~=nil and tostring(value)~=""return true end
	local badge=applyTextStyle(new("TextLabel",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,8),Size=UDim2.fromOffset(38,20),Text=tostring(value or""),TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,Parent=meta.Instance}),9,true)
	bindTheme(badge,"BackgroundColor3","Accent")corner(badge,10)meta.Badge=badge return true
end

local function ensureNotificationContainer()
	ensureRoot()
	if State.NotificationContainer and State.NotificationContainer.Parent then return State.NotificationContainer end
	local container=new("Frame",{
		Name="Notifications",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,14),
		Size=UDim2.new(0,330,1,-28),BackgroundTransparency=1,ZIndex=Z.Notification,Parent=State.Layers.Notification,
	})
	local layout=listLayout(container,9)layout.HorizontalAlignment=Enum.HorizontalAlignment.Right layout.VerticalAlignment=Enum.VerticalAlignment.Top
	State.NotificationContainer=container
	return container
end

local function dismissNotification(meta)
	if not meta or meta.Dismissed then return false end
	meta.Dismissed=true
	local frame=meta.Instance
	State.Elements[meta.Handle.Id]=nil
	maidClean(meta.Maid)
	local tween=Utils.Tween(frame,"Normal",{Position=UDim2.new(1,350,0,0),BackgroundTransparency=1})
	if tween then connect(tween.Completed,function()safeDestroy(frame)end)else safeDestroy(frame)end
	safeCall(meta.Options.OnClosed,meta.Handle)
	return true
end

function iOS.Notify(options)
	if type(options)=="string"then options={Title="iOSx",Content=options}end
	options=merge({Title="Notification",Content="",Duration=4,Type="Info",Actions={}},options)
	local container=ensureNotificationContainer()
	local hasActions=type(options.Actions)=="table"and #options.Actions>0
	local frame=new("Frame",{
		Name="Notification",Size=UDim2.new(1,0,0,hasActions and 112 or 82),Position=UDim2.new(1,350,0,0),
		BackgroundTransparency=0.03,BorderSizePixel=0,ClipsDescendants=true,ZIndex=Z.Notification+2,Parent=container,
	})
	bindTheme(frame,"BackgroundColor3","SecondaryBackground")corner(frame,16)addStroke(frame,1,0.3)
	local typeName=string.lower(tostring(options.Type))
	local key=typeName=="success"and"Success"or typeName=="warning"and"Warning"or typeName=="error"and"Danger"or"Accent"
	local icon=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(12,12),Size=UDim2.fromOffset(30,30),Text=typeName=="success"and"✓"or typeName=="warning"and"!"or typeName=="error"and"×"or typeName=="loading"and"◌"or"i",TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,Parent=frame}),14,true)
	bindTheme(icon,"BackgroundColor3",key)corner(icon,15)
	local title=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(52,8),Size=UDim2.new(1,-88,0,25),Text=tostring(options.Title),TextTruncate=Enum.TextTruncate.AtEnd,Parent=frame}),13,true)
	local content=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(52,31),Size=UDim2.new(1,-68,0,35),Text=tostring(options.Content),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Parent=frame}),11,false,"SubText")
	local close=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-7,0,7),Size=UDim2.fromOffset(24,24),Text="×",TextSize=15,Font=Enum.Font.Gotham,AutoButtonColor=false,BackgroundTransparency=1,Parent=frame})
	bindTheme(close,"TextColor3","SubText")
	local progress=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,0.035),BorderSizePixel=0,Parent=frame})
	bindTheme(progress,"BackgroundColor3",key)
	local handle,meta=makeHandle("Notification",frame,{Options=options,TitleLabel=title,ContentLabel=content,Icon=icon,Progress=progress,Maid=newMaid(),Revision=0})
	connect(close.Activated,function()dismissNotification(meta)end,meta.Maid)
	if type(options.Callback)=="function"then
		local hit=new("TextButton",{Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundTransparency=1,ZIndex=frame.ZIndex+1,Parent=frame})
		hit.ZIndex=frame.ZIndex+1 close.ZIndex=hit.ZIndex+1
		connect(hit.Activated,function()safeCall(options.Callback,handle)end,meta.Maid)
	end
	if hasActions then
		local actions=new("Frame",{Position=UDim2.fromOffset(48,73),Size=UDim2.new(1,-60,0,30),BackgroundTransparency=1,Parent=frame})
		local layout=listLayout(actions,6,true)layout.HorizontalAlignment=Enum.HorizontalAlignment.Right
		for index,actionInfo in ipairs(options.Actions)do
			local button=new("TextButton",{LayoutOrder=index,Size=UDim2.fromOffset(78,28),Text=tostring(actionInfo.Title or actionInfo),TextSize=10,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=0,Parent=actions})
			bindTheme(button,"BackgroundColor3",actionInfo.Type=="Danger"and"Danger"or"CardHover")bindTheme(button,"TextColor3","Text")corner(button,8)
			connect(button.Activated,function()safeCall(actionInfo.Callback,handle)dismissNotification(meta)end,meta.Maid)
		end
	end
	local startPos=nil
	connect(frame.InputBegan,function(input)
		if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
		startPos=input.Position
		beginPointer(function(position)
			local delta=position.X-startPos.X
			if delta>0 then frame.Position=UDim2.fromOffset(delta,frame.Position.Y.Offset)end
		end,function()
			if frame.Position.X.Offset>120 then dismissNotification(meta)else Utils.Tween(frame,"Fast",{Position=UDim2.fromOffset(0,0)})end
		end)
	end,meta.Maid)
	meta.Revision+=1
	local revision=meta.Revision
	if options.Duration~=math.huge then
		progress.Size=UDim2.fromScale(1,0.035)
		Utils.Tween(progress,tonumber(options.Duration)or 4,{Size=UDim2.fromScale(0,0.035)},Enum.EasingStyle.Linear)
		task.delay(tonumber(options.Duration)or 4,function()if not meta.Dismissed and meta.Revision==revision then dismissNotification(meta)end end)
	else progress.Visible=false end
	Utils.Tween(frame,"Spring",{Position=UDim2.fromOffset(0,0)})
	return handle
end

function iOS.UpdateNotification(handle,options)
	local meta=getMeta(handle,"Notification")if not meta then return false end
	options=options or {} meta.Revision+=1
	if options.Title then meta.TitleLabel.Text=tostring(options.Title)end
	if options.Content then meta.ContentLabel.Text=tostring(options.Content)end
	if options.Type then
		local typeName=string.lower(tostring(options.Type))local key=typeName=="success"and"Success"or typeName=="warning"and"Warning"or typeName=="error"and"Danger"or"Accent"
		meta.Icon.Text=typeName=="success"and"✓"or typeName=="warning"and"!"or typeName=="error"and"×"or typeName=="loading"and"◌"or"i"
		meta.Icon.BackgroundColor3=State.Theme[key]meta.Progress.BackgroundColor3=State.Theme[key]
	end
	if options.Duration then
		meta.Progress.Visible=options.Duration~=math.huge
		meta.Progress.Size=UDim2.fromScale(1,0.035)
		local revision=meta.Revision
		if options.Duration~=math.huge then
			Utils.Tween(meta.Progress,tonumber(options.Duration),{Size=UDim2.fromScale(0,0.035)},Enum.EasingStyle.Linear)
			task.delay(tonumber(options.Duration),function()if not meta.Dismissed and meta.Revision==revision then dismissNotification(meta)end end)
		end
	end
	return true
end

function iOS.DismissNotification(handle)return dismissNotification(getMeta(handle,"Notification"))end

function iOS.Toast(message,duration)
	ensureRoot()
	local toast=new("TextLabel",{
		Name="Toast",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,40),Size=UDim2.fromOffset(260,42),
		Text=tostring(message),TextSize=12,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Center,
		BackgroundTransparency=0.05,BorderSizePixel=0,ZIndex=Z.Notification+10,Parent=State.Layers.Notification,
	})
	bindTheme(toast,"BackgroundColor3","SecondaryBackground")bindTheme(toast,"TextColor3","Text")corner(toast,14)addStroke(toast,1,0.35)
	Utils.Tween(toast,"Spring",{Position=UDim2.new(0.5,0,1,-24)})
	task.delay(duration or 2.2,function()
		if toast.Parent then local tween=Utils.Tween(toast,"Normal",{Position=UDim2.new(0.5,0,1,40),TextTransparency=1})if tween then connect(tween.Completed,function()safeDestroy(toast)end)else safeDestroy(toast)end end
	end)
	return toast
end

local function closeOverlay(meta,result)
	if not meta or meta.Closed then return false end
	meta.Closed=true
	State.Elements[meta.Handle.Id]=nil
	maidClean(meta.Maid)
	local panel=meta.Panel
	local blocker=meta.Instance
	Utils.Tween(panel,"Fast",{Position=meta.ClosePosition or panel.Position,BackgroundTransparency=1})
	Utils.Tween(blocker,"Fast",{BackgroundTransparency=1})
	task.delay(State.ReducedMotion and 0 or 0.14,function()safeDestroy(blocker)end)
	safeCall(meta.Options.OnClosed,result,meta.Handle)
	return true
end

function iOS.Dialog(options)
	options=merge({Title="Alert",Content="",Buttons={{Title="OK"}}},options)
	ensureRoot()
	local blocker=new("TextButton",{Name="Dialog",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=color(0,0,0),BackgroundTransparency=0.42,ZIndex=Z.Modal,Parent=State.Layers.Modal})
	local hasInput=options.Input~=nil or options.Placeholder~=nil
	local panel=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.48),Size=UDim2.fromOffset(330,hasInput and 230 or 190),BackgroundTransparency=0.02,BorderSizePixel=0,ZIndex=Z.Modal+2,Parent=blocker})
	bindTheme(panel,"BackgroundColor3","SecondaryBackground")corner(panel,20)addStroke(panel,1,0.25)
	local scale=new("UIScale",{Scale=State.ReducedMotion and 1 or 0.9,Parent=panel})
	local title=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-40,0,30),Text=tostring(options.Title),TextXAlignment=Enum.TextXAlignment.Center,Parent=panel}),16,true)
	local content=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(20,48),Size=UDim2.new(1,-40,0,hasInput and 58 or 76),Text=tostring(options.Content),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,TextXAlignment=Enum.TextXAlignment.Center,Parent=panel}),12,false,"SubText")
	local inputBox=nil
	if hasInput then
		inputBox=new("TextBox",{Position=UDim2.fromOffset(18,110),Size=UDim2.new(1,-36,0,38),Text=tostring(options.Default or""),PlaceholderText=tostring(options.Placeholder or"Enter text..."),ClearTextOnFocus=false,TextSize=12,Font=Enum.Font.Gotham,BackgroundTransparency=0,BorderSizePixel=0,ZIndex=Z.Modal+3,Parent=panel})
		bindTheme(inputBox,"BackgroundColor3","Card")bindTheme(inputBox,"TextColor3","Text")bindTheme(inputBox,"PlaceholderColor3","SubText")corner(inputBox,10)padding(inputBox,10,10,0,0)
	end
	local buttons=new("Frame",{Position=UDim2.new(0,14,1,-52),Size=UDim2.new(1,-28,0,38),BackgroundTransparency=1,ZIndex=Z.Modal+3,Parent=panel})
	local layout=listLayout(buttons,7,true)layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
	local handle,meta=makeHandle("Dialog",blocker,{Options=options,Panel=panel,Input=inputBox,Maid=newMaid(),ClosePosition=UDim2.fromScale(0.5,0.53)})
	connect(blocker.Activated,function()if options.DismissOnBackdrop then closeOverlay(meta,nil)end end,meta.Maid)
	for index,buttonInfo in ipairs(options.Buttons)do
		local info=type(buttonInfo)=="table"and buttonInfo or{Title=tostring(buttonInfo)}
		local button=new("TextButton",{LayoutOrder=index,Size=UDim2.new(1/#options.Buttons,-5,1,0),Text=tostring(info.Title or"OK"),TextSize=12,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=0,BorderSizePixel=0,ZIndex=Z.Modal+4,Parent=buttons})
		bindTheme(button,"BackgroundColor3",info.Type=="Danger"and"Danger"or info.Type=="Cancel"and"CardHover"or"Accent")bindTheme(button,"TextColor3","Text")corner(button,10)
		connect(button.Activated,function()
			local value=inputBox and inputBox.Text or info.Value or info.Title
			if type(info.Callback)=="function"then local ok,result=safeCall(info.Callback,value,handle)if ok and result==false then return end end
			closeOverlay(meta,value)
		end,meta.Maid)
	end
	Utils.Tween(scale,"Spring",{Scale=1})Utils.Tween(panel,"Normal",{Position=UDim2.fromScale(0.5,0.5)})
	return handle
end

function iOS.CloseDialog(handle,result)return closeOverlay(getMeta(handle,"Dialog"),result)end

function iOS.OpenSheet(options)
	options=merge({Title="Options",Height=300,Content="",Actions={}},options)
	ensureRoot()
	local blocker=new("TextButton",{Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=color(0,0,0),BackgroundTransparency=0.48,ZIndex=Z.Sheet,Parent=State.Layers.Sheet})
	local panel=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,options.Height+30),Size=UDim2.new(1,-20,0,options.Height),BackgroundTransparency=0.01,BorderSizePixel=0,ZIndex=Z.Sheet+2,Parent=blocker})
	if viewportSize().X>=700 then panel.Size=UDim2.fromOffset(math.min(520,viewportSize().X-30),options.Height)end
	bindTheme(panel,"BackgroundColor3","SecondaryBackground")corner(panel,22)addStroke(panel,1,0.3)
	local grab=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,8),Size=UDim2.fromOffset(44,5),BorderSizePixel=0,Parent=panel})bindTheme(grab,"BackgroundColor3","Border")corner(grab,3)
	local title=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(18,22),Size=UDim2.new(1,-36,0,30),Text=tostring(options.Title),TextXAlignment=Enum.TextXAlignment.Center,Parent=panel}),15,true)
	local body=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(20,58),Size=UDim2.new(1,-40,0,math.max(30,options.Height-126)),Text=tostring(options.Content or""),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Parent=panel}),12,false,"SubText")
	local handle,meta=makeHandle("Sheet",blocker,{Options=options,Panel=panel,Maid=newMaid(),ClosePosition=UDim2.new(0.5,0,1,options.Height+30)})
	connect(blocker.Activated,function()closeOverlay(meta,nil)end,meta.Maid)
	if #options.Actions>0 then
		local actions=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-14),Size=UDim2.new(1,-28,0,40),BackgroundTransparency=1,Parent=panel})
		local layout=listLayout(actions,7,true)layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
		for index,actionInfo in ipairs(options.Actions)do
			local info=type(actionInfo)=="table"and actionInfo or{Title=tostring(actionInfo)}
			local button=new("TextButton",{LayoutOrder=index,Size=UDim2.new(1/#options.Actions,-5,1,0),Text=tostring(info.Title),TextSize=11,Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=0,Parent=actions})
			bindTheme(button,"BackgroundColor3",info.Type=="Danger"and"Danger"or"Card")bindTheme(button,"TextColor3","Text")corner(button,10)
			connect(button.Activated,function()safeCall(info.Callback,info.Title,handle)closeOverlay(meta,info.Title)end,meta.Maid)
		end
	end
	Utils.Tween(panel,"Spring",{Position=UDim2.new(0.5,0,1,-10)})
	return handle
end

function iOS.ActionSheet(options)
	options=options or{}
	local actions={}for _,action in ipairs(options.Actions or{})do if type(action)=="table"then table.insert(actions,action)else table.insert(actions,{Title=tostring(action),Callback=function()safeCall(options.Callback,action)end})end end
	return iOS.OpenSheet({Title=options.Title or"Select Action",Content=options.Content or"",Height=options.Height or 220,Actions=actions,OnClosed=options.OnClosed})
end

local function showMenuAt(anchor,items,layerName,title)
	ensureRoot()
	local blocker=new("TextButton",{Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundTransparency=1,ZIndex=Z.ContextMenu,Parent=State.Layers[layerName or"ContextMenu"]})
	local height=(title and 36 or 8)+#items*38+8
	local panel=new("Frame",{BackgroundTransparency=0.02,BorderSizePixel=0,ZIndex=Z.ContextMenu+2,Parent=blocker})
	bindTheme(panel,"BackgroundColor3","SecondaryBackground")corner(panel,13)addStroke(panel,1,0.3)
	popupPosition(anchor,panel,210,height)
	if title then applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(10,4),Size=UDim2.new(1,-20,0,30),Text=tostring(title),Parent=panel}),11,true,"SubText")end
	local offset=title and 38 or 6
	for index,item in ipairs(items)do
		local info=type(item)=="table"and item or{Title=tostring(item)}
		local button=new("TextButton",{Position=UDim2.fromOffset(6,offset+(index-1)*38),Size=UDim2.new(1,-12,0,34),Text="",AutoButtonColor=false,BackgroundTransparency=1,ZIndex=Z.ContextMenu+3,Parent=panel})corner(button,9)
		local icon=createIconLabel(button,info.Icon or"",22,Z.ContextMenu+4)icon.Position=UDim2.fromOffset(7,6)
		local label=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(36,0),Size=UDim2.new(1,-42,1,0),Text=tostring(info.Title),Parent=button}),11,false,info.Type=="Danger"and"Danger"or"Text")
		connect(button.MouseEnter,function()button.BackgroundColor3=State.Theme.CardHover button.BackgroundTransparency=0.2 end)
		connect(button.MouseLeave,function()button.BackgroundTransparency=1 end)
		connect(button.Activated,function()safeCall(info.Callback,info.Title)safeDestroy(blocker)end)
	end
	connect(blocker.Activated,function()safeDestroy(blocker)end)
	return blocker,panel
end

function iOS.CreateContextMenu(handle,items)
	local meta=getMeta(handle)local anchor=meta and meta.Instance or (isInstance(handle)and handle)
	if not anchor or type(items)~="table"then return nil end
	local token={Id=nextId("ContextMenu"),Type="ContextMenuBinding"}
	local function open()showMenuAt(anchor,items,"ContextMenu")end
	local connection=connect(anchor.InputBegan,function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton2 then open()
		elseif input.UserInputType==Enum.UserInputType.Touch then
			local stamp=os.clock()token.TouchStamp=stamp task.delay(0.55,function()if token.TouchStamp==stamp then open()end end)
		end
	end,meta and meta.Maid)
	connect(anchor.InputEnded,function(input)if input.UserInputType==Enum.UserInputType.Touch then token.TouchStamp=nil end end,meta and meta.Maid)
	token.Disconnect=function()connection:Disconnect()end
	return token
end

function iOS.Popover(handle,options)
	options=options or{}
	local meta=getMeta(handle)local anchor=meta and meta.Instance or(isInstance(handle)and handle)
	if not anchor then return nil end
	local items=options.Items or options.Actions or{}
	if #items>0 then return showMenuAt(anchor,items,"Popover",options.Title)end
	local blocker,panel=showMenuAt(anchor,{},"Popover",options.Title)
	panel.Size=UDim2.fromOffset(options.Width or 240,options.Height or 120)
	local content=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(14,options.Title and 38 or 12),Size=UDim2.new(1,-28,1,-50),Text=tostring(options.Content or""),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Parent=panel}),11,false,"SubText")
	return blocker
end

function iOS.Search(window,query)
	local windowMeta=getMeta(window,"Window")if not windowMeta then return{}end
	query=string.lower(tostring(query or""))
	local results={}
	for _,meta in pairs(State.Elements)do
		if meta.WindowId==window.Id and meta.Instance and meta.Type~="Window"and meta.Type~="Tab"and meta.Type~="Section"and meta.Type~="Group"then
			local matches=query==""or string.find(meta.SearchText or"",query,1,true)~=nil
			if not meta.Dependency or meta.DependencyMode~="Hide"then meta.Instance.Visible=matches and meta.Visible~=false end
			if matches and query~=""then table.insert(results,meta.Handle)end
		end
	end
	if query~=""and results[1]then
		local first=getMeta(results[1])
		if first and first.Tab then
			selectTabMeta(first.Tab,true)
			task.defer(function()
				if first.Tab.Page and first.Instance.Parent then
					local relative=first.Instance.AbsolutePosition.Y-first.Tab.Page.AbsolutePosition.Y+first.Tab.Page.CanvasPosition.Y
					first.Tab.Page.CanvasPosition=Vector2.new(0,math.max(0,relative-20))
					local original=first.Instance.BackgroundColor3
					first.Instance.BackgroundColor3=State.Theme.Accent
					task.delay(0.45,function()if first.Instance and first.Instance.Parent then Utils.Tween(first.Instance,"Normal",{BackgroundColor3=original})end end)
				end
			end)
		end
	end
	return results
end

function iOS.AddCommand(window,options)
	local meta=getMeta(window,"Window")if not meta then return nil end
	options=merge({Name="Command",Description="",Callback=function()end},options)
	local command={Id=nextId("Command"),Type="Command",Name=tostring(options.Name),Description=tostring(options.Description or""),Callback=options.Callback,Icon=options.Icon}
	table.insert(meta.Commands,command)
	return command
end

local function closeCommandPalette(windowMeta)
	if windowMeta.CommandPalette then safeDestroy(windowMeta.CommandPalette)windowMeta.CommandPalette=nil end
end

function iOS.OpenCommandPalette(window)
	local windowMeta=getMeta(window,"Window")if not windowMeta then return false end
	if windowMeta.CommandPalette then closeCommandPalette(windowMeta)return true end
	ensureRoot()
	local blocker=new("TextButton",{Name="CommandPalette",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=color(0,0,0),BackgroundTransparency=0.52,ZIndex=Z.Modal,Parent=State.Layers.Modal})
	local panel=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,math.max(35,viewportSize().Y*0.14)),Size=UDim2.fromOffset(math.min(560,viewportSize().X-28),390),BackgroundTransparency=0.01,BorderSizePixel=0,ClipsDescendants=true,ZIndex=Z.Modal+2,Parent=blocker})
	bindTheme(panel,"BackgroundColor3","SecondaryBackground")corner(panel,18)addStroke(panel,1,0.25)
	local search=new("TextBox",{Position=UDim2.fromOffset(12,12),Size=UDim2.new(1,-24,0,46),Text="",PlaceholderText="Search commands, tabs, and themes…",ClearTextOnFocus=false,TextSize=14,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=0,BorderSizePixel=0,ZIndex=Z.Modal+3,Parent=panel})
	bindTheme(search,"BackgroundColor3","Card")bindTheme(search,"TextColor3","Text")bindTheme(search,"PlaceholderColor3","SubText")corner(search,12)padding(search,14,14,0,0)
	local results=new("Frame",{Position=UDim2.fromOffset(12,68),Size=UDim2.new(1,-24,1,-80),BackgroundTransparency=1,ZIndex=Z.Modal+3,Parent=panel})
	local layout=listLayout(results,5)layout.VerticalAlignment=Enum.VerticalAlignment.Top
	windowMeta.CommandPalette=blocker
	local function rebuild()
		for _,child in ipairs(results:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
		local query=string.lower(search.Text)local entries={}
		for _,tab in ipairs(windowMeta.Tabs)do if tab.Page and tab.Visible and not tab.Disabled then table.insert(entries,{Name=tab.Name,Description="Open tab",Icon=tab.Options.Icon,Run=function()selectTabMeta(tab,true)end})end end
		for _,command in ipairs(windowMeta.Commands)do table.insert(entries,{Name=command.Name,Description=command.Description,Icon=command.Icon,Run=command.Callback})end
		for themeName in pairs(State.Themes)do table.insert(entries,{Name=themeName,Description="Switch theme",Icon="palette",Run=function()iOS.SetTheme(themeName)end})end
		local visible=0
		for _,entry in ipairs(entries)do
			local searchable=string.lower(entry.Name.." "..entry.Description)
			if query==""or string.find(searchable,query,1,true)then
				visible+=1 if visible>7 then break end
				local row=new("TextButton",{LayoutOrder=visible,Size=UDim2.new(1,0,0,40),Text="",AutoButtonColor=false,BackgroundTransparency=1,ZIndex=Z.Modal+4,Parent=results})corner(row,10)
				local icon=createIconLabel(row,entry.Icon or"search",24,Z.Modal+5)icon.Position=UDim2.fromOffset(8,8)
				local name=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(42,2),Size=UDim2.new(1,-50,0,21),Text=entry.Name,Parent=row}),12,true)
				local description=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(42,20),Size=UDim2.new(1,-50,0,17),Text=entry.Description,Parent=row}),10,false,"SubText")
				connect(row.MouseEnter,function()row.BackgroundColor3=State.Theme.CardHover row.BackgroundTransparency=0.2 end)
				connect(row.MouseLeave,function()row.BackgroundTransparency=1 end)
				connect(row.Activated,function()closeCommandPalette(windowMeta)safeCall(entry.Run)end)
			end
		end
	end
	connect(search:GetPropertyChangedSignal("Text"),rebuild)
	connect(blocker.Activated,function()closeCommandPalette(windowMeta)end)
	local escapeConnection
	escapeConnection=UserInputService.InputBegan:Connect(function(input)if input.KeyCode==Enum.KeyCode.Escape then escapeConnection:Disconnect()closeCommandPalette(windowMeta)end end)
	connect(blocker.Destroying,function()if escapeConnection.Connected then escapeConnection:Disconnect()end end)
	rebuild()task.defer(function()if search.Parent then search:CaptureFocus()end end)
	return true
end

function iOS.SetProfile(window,options)
	local meta=getMeta(window,"Window")if not meta then return false end
	options=merge({Name="User",Description="",Image=""},options)
	local frame=meta.ProfileFrame
	for _,child in ipairs(frame:GetChildren())do child:Destroy()end
	frame.Visible=true
	local avatar=new("ImageLabel",{Position=UDim2.fromOffset(0,1),Size=UDim2.fromOffset(36,36),Image=tostring(options.Image or""),BackgroundTransparency=0,BorderSizePixel=0,Parent=frame})bindTheme(avatar,"BackgroundColor3","Card")corner(avatar,18)
	local name=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(44,0),Size=UDim2.new(1,-44,0,21),Text=tostring(options.Name),TextTruncate=Enum.TextTruncate.AtEnd,Parent=frame}),11,true)
	local description=applyTextStyle(new("TextLabel",{Position=UDim2.fromOffset(44,19),Size=UDim2.new(1,-44,0,17),Text=tostring(options.Description),TextTruncate=Enum.TextTruncate.AtEnd,Parent=frame}),9,false,"SubText")
	meta.Profile={Options=options,Avatar=avatar,Name=name,Description=description}
	return true
end

function iOS.SetTooltip(handle,text,delay)
	local meta=getMeta(handle)local target=meta and meta.Instance or(isInstance(handle)and handle)
	if not target then return false end
	local tooltipText=tostring(text)local hoverToken=0
	local function hide()
		hoverToken+=1
		if State.Tooltip then safeDestroy(State.Tooltip)State.Tooltip=nil end
	end
	local function show()
		hide()ensureRoot()
		local label=applyTextStyle(new("TextLabel",{Name="Tooltip",AutomaticSize=Enum.AutomaticSize.Y,Text=tooltipText,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0.02,BorderSizePixel=0,ZIndex=Z.Tooltip+2,Parent=State.Layers.Tooltip}),10,false)
		padding(label,10,10,7,7)corner(label,9)addStroke(label,1,0.35)
		label.Size=UDim2.fromOffset(math.min(260,math.max(80,#tooltipText*6)),0)
		local pos=UserInputService:GetMouseLocation()label.Position=UDim2.fromOffset(clamp(pos.X+12,8,viewportSize().X-270),clamp(pos.Y+14,8,viewportSize().Y-60))
		State.Tooltip=label
	end
	connect(target.MouseEnter,function()hoverToken+=1 local token=hoverToken task.delay(delay or 0.45,function()if hoverToken==token then show()end end)end,meta and meta.Maid)
	connect(target.MouseLeave,hide,meta and meta.Maid)
	connect(target.InputBegan,function(input)if input.UserInputType==Enum.UserInputType.Touch then hoverToken+=1 local token=hoverToken task.delay(0.55,function()if hoverToken==token then show()end end)end end,meta and meta.Maid)
	connect(target.InputEnded,function(input)if input.UserInputType==Enum.UserInputType.Touch then hide()end end,meta and meta.Maid)
	if meta then meta.Tooltip=tooltipText end
	return true
end

function iOS.AddSkeleton(parent,options)
	options=merge({Height=72,Rows=2},options)
	local container,parentMeta=resolveContainer(parent)assert(container,"AddSkeleton expects a valid parent")
	local frame=new("Frame",{Size=UDim2.new(1,0,0,options.Height),BackgroundTransparency=0,BorderSizePixel=0,Parent=container})bindTheme(frame,"BackgroundColor3","Card")corner(frame,14)
	local bars={}
	for index=1,options.Rows do
		local bar=new("Frame",{Position=UDim2.new(0,14,0,12+(index-1)*24),Size=UDim2.new(index==1 and 0.55 or 0.8,0,0,12),BackgroundTransparency=0.25,BorderSizePixel=0,Parent=frame})bindTheme(bar,"BackgroundColor3","CardHover")corner(bar,6)table.insert(bars,bar)
	end
	local handle,meta=makeHandle("Skeleton",frame,{WindowId=inheritWindowId(parentMeta),Parent=parentMeta,Options=options,Skeletons=bars,Loading=true,Maid=newMaid()})
	local gradient=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.45),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,0.45)}),Parent=frame})
	local tween=TweenService:Create(gradient,TweenInfo.new(1.2,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1),{Offset=Vector2.new(1,0)})tween:Play()maidGive(meta.Maid,function()tween:Cancel()end)
	return handle
end

function iOS.CreateFloatingButton(options)
	options=merge({Icon="menu",Size=48,Callback=function()end,VisibleOnDesktop=true},options)
	ensureRoot()
	local size=tonumber(options.Size)or 48
	local button=new("TextButton",{Name="FloatingButton",AnchorPoint=Vector2.new(1,1),Position=options.Position or UDim2.new(1,-18,1,-18),Size=UDim2.fromOffset(size,size),Text=iOS.GetIcon(options.Icon),TextSize=math.floor(size*0.4),Font=Enum.Font.GothamMedium,AutoButtonColor=false,BackgroundTransparency=0.03,BorderSizePixel=0,ZIndex=Z.Notification-10,Visible=options.VisibleOnDesktop or UserInputService.TouchEnabled,Parent=State.Layers.Base})
	bindTheme(button,"BackgroundColor3","Accent")bindTheme(button,"TextColor3","Text")corner(button,math.floor(size/2))addStroke(button,1,0.3)
	local handle,meta=makeHandle("FloatingButton",button,{Options=options,Maid=newMaid(),Moved=false})
	local start=nil local startPosition=nil
	connect(button.InputBegan,function(input)
		if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
		start=input.Position startPosition=button.Position meta.Moved=false
		beginPointer(function(position)
			local delta=position-start if delta.Magnitude>5 then meta.Moved=true end
			button.Position=UDim2.new(startPosition.X.Scale,startPosition.X.Offset+delta.X,startPosition.Y.Scale,startPosition.Y.Offset+delta.Y)
		end,function()
			local viewport=viewportSize()local absolute=button.AbsolutePosition
			local x=clamp(absolute.X,8,viewport.X-size-8)local y=clamp(absolute.Y,8,viewport.Y-size-8)
			button.AnchorPoint=Vector2.new(0,0)button.Position=UDim2.fromOffset(x,y)
			if not meta.Moved then safeCall(options.Callback,handle)end
		end)
	end,meta.Maid)
	return handle
end

function iOS.CreateWatermark(options)
	if type(options)=="string"then options={Text=options}end options=merge({Text="iOSx"},options)
	ensureRoot()
	local label=applyTextStyle(new("TextLabel",{Name="Watermark",Position=options.Position or UDim2.fromOffset(12,12),AutomaticSize=Enum.AutomaticSize.XY,Text=tostring(options.Text),BackgroundTransparency=0.04,BorderSizePixel=0,ZIndex=Z.Notification-5,Parent=State.Layers.Base}),11,true)
	bindTheme(label,"BackgroundColor3","SecondaryBackground")padding(label,10,10,7,7)corner(label,10)addStroke(label,1,0.4)
	local handle,meta=makeHandle("Watermark",label,{Options=options,Value=options.Text,Maid=newMaid()})
	meta.ApplyValue=function(value)label.Text=tostring(value)end
	State.Watermark=meta
	return handle
end

function iOS.SetWatermarkText(handleOrText,text)
	local meta=nil local value=nil
	if type(handleOrText)=="table"then meta=getMeta(handleOrText,"Watermark")value=text else meta=State.Watermark value=handleOrText end
	if not meta then return false end return setMetaValue(meta,value,false)
end

function iOS.CreateKeyDialog(options)
	options=merge({Title="Authentication",Placeholder="Enter key...",Validate=function()return false end},options)
	return iOS.Dialog({Title=options.Title,Content=options.Content or"Enter your access key.",Placeholder=options.Placeholder,Default=options.Default,Buttons={
		{Title=options.CancelText or"Cancel",Type="Cancel",Callback=options.OnCancel},
		{Title=options.SubmitText or"Continue",Callback=function(value)
			local ok,result,message=pcall(options.Validate,value)
			if ok and result==true then safeCall(options.OnSuccess,value)return true end
			iOS.Notify({Title="Invalid key",Content=tostring(message or(ok and"The key was not accepted."or result)),Type="Error",Duration=4})
			safeCall(options.OnFailure,value,message)return false
		end},
	},DismissOnBackdrop=false})
end

local function serializeValue(value)
	local valueType=typeof(value)
	if valueType=="Color3"then return{__iosxType="Color3",R=value.R,G=value.G,B=value.B}
	elseif valueType=="EnumItem"then
		local text=tostring(value)local enumName,itemName=string.match(text,"Enum%.([^.]+)%.(.+)")
		return{__iosxType="EnumItem",Enum=enumName,Name=itemName}
	elseif valueType=="Vector2"then return{__iosxType="Vector2",X=value.X,Y=value.Y}
	elseif valueType=="Vector3"then return{__iosxType="Vector3",X=value.X,Y=value.Y,Z=value.Z}
	elseif valueType=="UDim2"then return{__iosxType="UDim2",XS=value.X.Scale,XO=value.X.Offset,YS=value.Y.Scale,YO=value.Y.Offset}
	elseif type(value)=="table"then
		local result={}for key,item in pairs(value)do result[key]=serializeValue(item)end return result
	elseif type(value)=="string"or type(value)=="number"or type(value)=="boolean"or value==nil then return value end
	return tostring(value)
end

local function deserializeValue(value)
	if type(value)~="table"then return value end
	if value.__iosxType=="Color3"then return Color3.new(value.R,value.G,value.B)
	elseif value.__iosxType=="EnumItem"then
		local enumType=value.Enum and Enum[value.Enum]return enumType and enumType[value.Name]or nil
	elseif value.__iosxType=="Vector2"then return Vector2.new(value.X,value.Y)
	elseif value.__iosxType=="Vector3"then return Vector3.new(value.X,value.Y,value.Z)
	elseif value.__iosxType=="UDim2"then return UDim2.new(value.XS,value.XO,value.YS,value.YO)end
	local result={}for key,item in pairs(value)do result[key]=deserializeValue(item)end return result
end

local function safeConfigName(name)
	name=tostring(name or"default")name=string.gsub(name,"[^%w%-%_]","_")return name~=""and name or"default"
end

local function configPath(name)return"iOSx/configs/"..safeConfigName(name)..".json"end

local function prepareConfigFolder()
	if type(makefolder)~="function"then return false end
	pcall(function()
		if type(isfolder)~="function"or not isfolder("iOSx")then makefolder("iOSx")end
		if type(isfolder)~="function"or not isfolder("iOSx/configs")then makefolder("iOSx/configs")end
	end)
	return true
end

function iOS.SaveConfig(name)
	name=safeConfigName(name)
	local data={Version=iOS.Version,Theme=State.ThemeName,Flags=serializeValue(State.Flags)}
	State.MemoryConfigs[name]=data
	if Environment.HasFileSystem then
		local ok,result=pcall(function()prepareConfigFolder()writefile(configPath(name),HttpService:JSONEncode(data))return true end)
		if not ok then warnLog("Config save failed:",result)return false,tostring(result)end
		debugLog("config saved",name,"file")return true,"file"
	end
	debugLog("config saved",name,"memory")return true,"memory"
end

function iOS.LoadConfig(name)
	name=safeConfigName(name)local data=State.MemoryConfigs[name]
	if Environment.HasFileSystem and type(isfile)=="function"and isfile(configPath(name))then
		local ok,result=pcall(function()return HttpService:JSONDecode(readfile(configPath(name)))end)
		if ok then data=result else return false,tostring(result)end
	end
	if type(data)~="table"then return false,"Config not found"end
	local flags=deserializeValue(data.Flags or{})
	for flag,value in pairs(flags)do
		State.Flags[flag]=value
		local meta=State.FlagHandles[flag]if meta then setMetaValue(meta,value,true)end
	end
	if data.Theme and State.Themes[data.Theme]then iOS.SetTheme(data.Theme)end
	debugLog("config loaded",name)return true
end

function iOS.DeleteConfig(name)
	name=safeConfigName(name)State.MemoryConfigs[name]=nil
	if Environment.HasFileSystem and type(isfile)=="function"and isfile(configPath(name))and type(delfile)=="function"then
		local ok,err=pcall(delfile,configPath(name))if not ok then return false,tostring(err)end
	end
	return true
end

scheduleAutoSave=function()
	local settings=State.AutoSave if not settings then return end
	settings.Token+=1 local token=settings.Token
	task.delay(settings.Interval,function()if State.AutoSave==settings and settings.Token==token then iOS.SaveConfig(settings.Config)end end)
end

function iOS.EnableAutoSave(options)
	if type(options)=="string"then options={Config=options}end
	options=merge({Config="default",Interval=10},options)
	State.AutoSave={Config=safeConfigName(options.Config),Interval=math.max(1,tonumber(options.Interval)or 10),Token=0}
	return true
end

function iOS.DisableAutoSave()
	if State.AutoSave then State.AutoSave.Token+=1 end State.AutoSave=nil return true
end

function iOS.GetFlag(flag)return State.Flags[flag]end

function iOS.SetFlag(flag,value,fireCallback)
	State.Flags[flag]=value local meta=State.FlagHandles[flag]
	if meta then return setMetaValue(meta,value,fireCallback)end scheduleAutoSave()return true
end

function iOS.Copy(text,notify)
	if type(setclipboard)=="function"then
		local ok=pcall(setclipboard,tostring(text or""))
		if ok and notify~=false then iOS.Toast("Copied to clipboard")end
		return ok
	end
	if notify then iOS.Toast("Clipboard is unavailable")end
	return false
end

function iOS.Request(options)
	assert(type(options)=="table"and options.Url,"Request expects a table with Url")
	local executorRequest=nil
	if type(request)=="function"then executorRequest=request
	elseif type(http_request)=="function"then executorRequest=http_request
	elseif syn and type(syn.request)=="function"then executorRequest=syn.request end
	if executorRequest then
		local ok,result=pcall(executorRequest,options)return ok and result or nil,ok and nil or tostring(result)
	end
	local requestOptions={Url=options.Url,Method=options.Method or"GET",Headers=options.Headers or{},Body=options.Body}
	local ok,result=pcall(function()return HttpService:RequestAsync(requestOptions)end)
	return ok and result or nil,ok and nil or tostring(result)
end

function iOS.SetDebug(enabled)State.Debug=enabled==true debugLog("debug mode enabled")return true end

function iOS.On(eventName,callback)
	assert(type(eventName)=="string"and type(callback)=="function","On expects an event name and callback")
	local connection=getSignal(eventName).Connect(callback)
	return{Id=nextId("Event"),Type="EventConnection",Disconnect=connection.Disconnect}
end

function iOS.Off(connection)
	if type(connection)=="table"and type(connection.Disconnect)=="function"then connection.Disconnect()return true end return false
end

State.Locales.en={Search="Search",Cancel="Cancel",Confirm="Confirm",Close="Close"}
State.Locales.id={Search="Cari",Cancel="Batal",Confirm="Konfirmasi",Close="Tutup"}

function iOS.AddLocale(language,dictionary)
	assert(type(language)=="string"and type(dictionary)=="table","AddLocale expects a language and dictionary")
	State.Locales[language]=merge(State.Locales[language]or{},dictionary)return true
end

function iOS.SetLanguage(language)
	if not State.Locales[language]then return false,"Unknown locale"end State.Language=language getSignal("LanguageChanged").Fire(language)return true
end

function iOS.Translate(key,fallback,...)
	local dictionary=State.Locales[State.Language]or{}local value=dictionary[key]or fallback or key
	if select("#",...)>0 then local ok,result=pcall(string.format,value,...)if ok then return result end end return value
end

function iOS.SetReducedMotion(enabled)State.ReducedMotion=enabled==true return true end

function iOS.SetUIScale(scale)
	scale=clamp(tonumber(scale)or 1,0.7,1.5)State.UIScale=scale
	if State.RootScale then Utils.Tween(State.RootScale,"Normal",{Scale=scale})end return true
end

function iOS.RegisterComponent(name,factory,info)
	assert(type(name)=="string"and type(factory)=="function","RegisterComponent expects a name and factory")
	State.CustomComponents[name]=factory State.ComponentRegistry[name]=merge({Name=name,Custom=true},info)return true
end

function iOS.AddCustom(parent,name,options)
	local factory=State.CustomComponents[name]if not factory then return nil,"Unknown custom component: "..tostring(name)end
	local container,parentMeta=resolveContainer(parent)if not container then return nil,"Invalid parent"end
	local context={iOS=iOS,Parent=container,ParentHandle=parent,Theme=State.Theme,Create=new,BindTheme=bindTheme,Tween=Utils.Tween}
	local ok,result=pcall(factory,context,options or{})if not ok then warnLog("Custom component failed:",result)return nil,result end
	if type(result)=="table"and result.Id then return result end
	local instance=isInstance(result)and result or(isInstance(result and result.Instance)and result.Instance)
	if not instance then return nil,"Custom component must return an Instance or handle"end
	if not instance.Parent then instance.Parent=container end
	local handle=makeHandle(name,instance,{WindowId=inheritWindowId(parentMeta),Parent=parentMeta,Options=options or{},Maid=newMaid()})
	return handle
end

local BuiltInComponents={
	Button="Action button with confirmation and loading states",Toggle="iOS-style switch",Slider="Numeric slider with touch and manual input",
	RangeSlider="Dual-knob numeric range",Dropdown="Virtualized single-select menu",MultiDropdown="Virtualized multi-select menu",
	Input="Validated text, number, password, or search field",Keybind="Centralized keyboard or mouse binding",ColorPicker="HSV, HEX, RGB, and alpha picker",
	Paragraph="Rich information card",Label="Text label",Divider="Visual separator",Spacer="Layout spacer",Progress="Animated progress bar",
	Status="Semantic status pill",Navigation="Chevron navigation row",SegmentedControl="iOS segmented picker",Stepper="Numeric stepper",
	RadioGroup="Single-choice radio list",Checkbox="Checkbox control",DatePicker="Validated date fields",TimePicker="Validated time fields",
	List="Dynamic list",Table="Simple data table",Code="Copyable code block",Console="Bounded live console",Changelog="Version changelog",
	Card="Information card",Stat="Statistic card",Banner="Semantic banner",Image="Rounded image",Avatar="Roblox avatar thumbnail",
	Badge="Badge card",Skeleton="Animated loading skeleton",
}
for name,description in pairs(BuiltInComponents)do State.ComponentRegistry[name]={Name=name,Description=description,Custom=false}end

function iOS.GetComponents()
	local names={}for name in pairs(State.ComponentRegistry)do table.insert(names,name)end table.sort(names)return names
end

function iOS.GetComponentInfo(name)return State.ComponentRegistry[name]and shallowCopy(State.ComponentRegistry[name])or nil end

local BuilderFunctions={
	Button="AddButton",Toggle="AddToggle",Slider="AddSlider",RangeSlider="AddRangeSlider",Dropdown="AddDropdown",MultiDropdown="AddMultiDropdown",
	Input="AddInput",Keybind="AddKeybind",ColorPicker="AddColorPicker",Paragraph="AddParagraph",Label="AddLabel",Divider="AddDivider",Spacer="AddSpacer",
	Progress="AddProgress",Status="AddStatus",Navigation="AddNavigation",SegmentedControl="AddSegmentedControl",Stepper="AddStepper",RadioGroup="AddRadioGroup",
	Checkbox="AddCheckbox",DatePicker="AddDatePicker",TimePicker="AddTimePicker",List="AddList",Table="AddTable",Code="AddCode",Console="AddConsole",
	Changelog="AddChangelog",Card="AddCard",Stat="AddStat",Banner="AddBanner",Image="AddImage",Avatar="AddAvatar",Badge="AddBadge",Skeleton="AddSkeleton",
}

function iOS.Build(schema)
	assert(type(schema)=="table","Build expects a declarative schema table")
	local window=iOS.CreateWindow(schema.Window or{})local result={Window=window,Tabs={},Sections={},Elements={}}
	for _,tabSchema in ipairs(schema.Tabs or{})do
		local tab=iOS.CreateTab(window,{Name=tabSchema.Name or tabSchema.Title or"Tab",Icon=tabSchema.Icon,Disabled=tabSchema.Disabled,Visible=tabSchema.Visible,Badge=tabSchema.Badge})
		table.insert(result.Tabs,tab)
		for _,element in ipairs(tabSchema.Elements or{})do
			local functionName=BuilderFunctions[element.Type]
			if functionName and iOS[functionName]then table.insert(result.Elements,iOS[functionName](tab,element))end
		end
		for _,sectionSchema in ipairs(tabSchema.Sections or{})do
			local section=iOS.AddSection(tab,{Title=sectionSchema.Name or sectionSchema.Title or"Section",Description=sectionSchema.Description,Collapsible=sectionSchema.Collapsible})
			table.insert(result.Sections,section)
			for _,element in ipairs(sectionSchema.Elements or{})do
				local functionName=BuilderFunctions[element.Type]
				if functionName and iOS[functionName]then table.insert(result.Elements,iOS[functionName](section,element))end
			end
		end
	end
	return result
end

function iOS.Destroy()
	if not iOS.__alive then return false end
	getSignal("Destroy").Fire(iOS)
	if State.AutoSave then iOS.SaveConfig(State.AutoSave.Config)State.AutoSave.Token+=1 State.AutoSave=nil end
	endPointer(nil)
	for _,meta in pairs(State.Elements)do maidClean(meta.Maid)if meta.Destroy then pcall(meta.Destroy)end end
	for _,connection in ipairs(State.Connections)do pcall(function()if connection.Connected then connection:Disconnect()end end)end
	for _,tween in pairs(State.Tweens)do pcall(function()tween:Cancel()end)end
	for _,signal in pairs(State.Signals)do signal.Destroy()end
	if State.BlurEffect then safeDestroy(State.BlurEffect)State.BlurEffect=nil end
	if State.Root then safeDestroy(State.Root)State.Root=nil end
	table.clear(State.Windows)table.clear(State.Elements)table.clear(State.Flags)table.clear(State.FlagHandles)table.clear(State.Hotkeys)table.clear(State.Keybinds)table.clear(State.ThemeBindings)
	iOS.__alive=false
	if GlobalEnvironment.__IOSX_UI_LIBRARY__==iOS then GlobalEnvironment.__IOSX_UI_LIBRARY__=nil end
	return true
end

return iOS

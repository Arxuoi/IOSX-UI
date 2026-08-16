local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luneTask = require("@lune/task")
local baseTypeof = typeof

local function signal()
	local listeners = {}
	return {
		Connect = function(_, callback)
			table.insert(listeners, callback)
			local connection = { Connected = true }
			connection.Disconnect = function()
				connection.Connected = false
			end
			return connection
		end,
		Fire = function(_, ...)
			for _, callback in ipairs(listeners) do
				callback(...)
			end
		end,
	}
end

local tweenService = {}
function tweenService:Create(instance, _, properties)
	local completed = signal()
	return {
		Completed = completed,
		Play = function()
			for key, value in pairs(properties) do
				instance[key] = value
			end
			completed:Fire()
		end,
		Cancel = function() end,
	}
end

local eventNames = {
	Activated = true, MouseEnter = true, MouseLeave = true, InputBegan = true, InputEnded = true,
	Focused = true, FocusLost = true, Destroying = true, Changed = true,
}
local proxyByInstance = setmetatable({}, { __mode = "k" })
local instanceByProxy = setmetatable({}, { __mode = "k" })

local function wrapInstance(real)
	if proxyByInstance[real] then
		return proxyByInstance[real]
	end
	local properties = {}
	local events = {}
	local proxy = {}
	proxyByInstance[real] = proxy
	instanceByProxy[proxy] = real
	setmetatable(proxy, {
		__index = function(_, key)
			if key == "__mockInstance" then return true end
			if eventNames[key] then
				events[key] = events[key] or signal()
				return events[key]
			elseif key == "Destroy" then
				return function()
					if events.Destroying then events.Destroying:Fire() end
					real:Destroy()
				end
			elseif key == "IsA" then
				return function(_, className) return real:IsA(className) end
			elseif key == "GetChildren" then
				return function()
					local children = {}
					for _, child in ipairs(real:GetChildren()) do table.insert(children, wrapInstance(child)) end
					return children
				end
			elseif key == "FindFirstChild" then
				return function(_, name)
					local child = real:FindFirstChild(name)
					return child and wrapInstance(child) or nil
				end
			elseif key == "WaitForChild" then
				return function(_, name)
					local child = real:FindFirstChild(name)
					return child and wrapInstance(child) or nil
				end
			elseif key == "GetPropertyChangedSignal" then
				return function(_, property)
					events["Property_" .. property] = events["Property_" .. property] or signal()
					return events["Property_" .. property]
				end
			elseif key == "SetAttribute" then
				return function(_, name, value) properties["Attribute_" .. name] = value end
			elseif key == "CaptureFocus" then
				return function() end
			end
			if properties[key] ~= nil then return properties[key] end
			local ok, value = pcall(function() return real[key] end)
			if ok then
				if baseTypeof(value) == "Instance" then return wrapInstance(value) end
				return value
			end
			if key == "AbsolutePosition" or key == "AbsoluteSize" then return roblox.Vector2.zero end
			if key == "AbsoluteCanvasSize" or key == "CanvasPosition" then return roblox.Vector2.zero end
			return nil
		end,
		__newindex = function(_, key, value)
			local rawValue = instanceByProxy[value] or value
			local ok = pcall(function() real[key] = rawValue end)
			if not ok then properties[key] = value end
			local changed = events["Property_" .. key]
			if changed then changed:Fire() end
		end,
	})
	return proxy
end

local mockInstance = {
	new = function(className)
		return wrapInstance(roblox.Instance.new(className))
	end,
}

local userInput = {
	InputChanged = signal(), InputEnded = signal(), InputBegan = signal(), TouchEnabled = false,
	IsKeyDown = function() return false end,
	GetMouseLocation = function() return roblox.Vector2.new(100, 100) end,
}

local cameraChanged = signal()
local camera = {
	ViewportSize = roblox.Vector2.new(1280, 720),
	GetPropertyChangedSignal = function() return cameraChanged end,
}

local coreGui = roblox.Instance.new("Folder")
coreGui.Name = "CoreGui"
local lighting = roblox.Instance.new("Folder")
lighting.Name = "Lighting"

local services = {
	Players = { LocalPlayer = nil }, TweenService = tweenService, UserInputService = userInput,
	HttpService = {}, RunService = { IsStudio = function() return true end },
	GuiService = { GetGuiInset = function() return roblox.Vector2.zero, roblox.Vector2.zero end },
	Lighting = lighting, CoreGui = coreGui,
}

local base = getfenv()
local environment = {
	game = { GetService = function(_, name) return services[name] end },
	workspace = { CurrentCamera = camera },
	Enum = roblox.Enum, Color3 = roblox.Color3, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...) return { ... } end },
	Instance = mockInstance,
	task = luneTask,
	typeof = function(value)
		if instanceByProxy[value] then return "Instance" end
		if type(value) == "table" and value.__mockConnection then return "RBXScriptConnection" end
		return baseTypeof(value)
	end,
}
setmetatable(environment, { __index = base })
environment._G = environment
environment.getgenv = function() return environment end

local chunk = assert(loadstring(fs.readFile("src/init.lua"), "@src/init.lua"))
setfenv(chunk, environment)
local iOS = chunk()

local window = iOS.CreateWindow({ Title = "Smoke", Blur = false, MobileButton = false })
local tab = iOS.CreateTab(window, { Name = "Main", Icon = "home" })
local section = iOS.AddSection(tab, { Title = "Controls" })
local toggle = iOS.AddToggle(section, { Title = "Enabled", Flag = "Enabled", Default = false })
local slider = iOS.AddSlider(section, { Title = "Speed", Min = 0, Max = 100, Default = 16 })
local dropdown = iOS.AddDropdown(section, { Title = "Mode", Values = { "A", "B", "C" }, Default = "A" })
local input = iOS.AddInput(section, { Title = "Name", Default = "Rin" })
local progress = iOS.AddProgress(tab, { Title = "Progress", Value = 25 })
local range = iOS.AddRangeSlider(section, { Title = "Range", Default = { 10, 40 } })
local multi = iOS.AddMultiDropdown(section, { Title = "Multi", Values = { "A", "B" }, Default = { "B" } })
local keybind = iOS.AddKeybind(section, { Title = "Key", Default = roblox.Enum.KeyCode.K })
local picker = iOS.AddColorPicker(section, { Title = "Color", Default = roblox.Color3.fromRGB(1, 2, 3) })
iOS.AddParagraph(tab, { Title = "Info", Content = "Smoke test" })
iOS.AddLabel(tab, "Label")
iOS.AddDivider(tab)
iOS.AddSpacer(tab, 4)
iOS.AddStatus(tab, { Title = "Server", Status = "Online", Type = "Success" })
iOS.AddNavigation(tab, { Title = "Advanced" })
iOS.AddSegmentedControl(tab, { Values = { "Low", "High" }, Default = "Low" })
iOS.AddStepper(tab, { Title = "Amount", Default = 2 })
iOS.AddRadioGroup(tab, { Title = "Mode", Values = { "A", "B" }, Default = "A" })
iOS.AddCheckbox(tab, { Title = "Check", Default = true })
iOS.AddDatePicker(tab, { Title = "Date" })
iOS.AddTimePicker(tab, { Title = "Time" })
local list = iOS.AddList(tab, { Title = "List", Items = { "One", "Two" }, Removable = true })
local dataTable = iOS.AddTable(tab, { Title = "Table", Columns = { "A", "B" }, Rows = { { 1, 2 } } })
iOS.AddCode(tab, { Title = "Code", Content = "print('ok')" })
local console = iOS.AddConsole(tab, { Title = "Console", MaxLines = 5 })
iOS.AddChangelog(tab, { Version = "1.0", Changes = { "Built" } })
iOS.AddCard(tab, { Title = "Card" })
iOS.AddStat(tab, { Title = "Stat", Value = 10 })
iOS.AddBanner(tab, { Title = "Banner", Content = "Hello" })
iOS.AddImage(tab, { Image = "rbxassetid://0", Height = 80 })
iOS.AddAvatar(tab, { UserId = 1, Size = 32 })
iOS.AddBadge(tab, { Text = "NEW" })
iOS.AddSkeleton(tab, { Rows = 2 })

assert(iOS.GetValue(toggle) == false)
assert(iOS.SetValue(toggle, true, false))
assert(iOS.GetFlag("Enabled") == true)
assert(iOS.SetValue(slider, 250, false))
assert(iOS.GetValue(slider) == 100)
assert(iOS.SetValues(dropdown, { "X", "Y" }))
assert(iOS.GetValue(dropdown) == "X")
assert(iOS.GetValue(input) == "Rin")
assert(iOS.SetProgress(progress, 80))
assert(iOS.GetValue(progress) == 80)
assert(iOS.GetValue(range)[1] == 10)
assert(iOS.GetValue(multi)[1] == "B")
assert(iOS.GetValue(keybind) == roblox.Enum.KeyCode.K)
assert(iOS.GetValue(picker) == roblox.Color3.fromRGB(1, 2, 3))
assert(iOS.ListAddItem(list, "Three"))
assert(iOS.ListRemoveItem(list, "One"))
assert(iOS.TableSetRows(dataTable, { { 3, 4 } }))
assert(iOS.ConsolePrint(console, "ready"))
assert(iOS.ConsoleWarn(console, "warn"))
assert(iOS.ConsoleError(console, "error"))
assert(iOS.ClearConsole(console))
local notification = iOS.Notify({ Title = "Ready", Duration = math.huge })
assert(notification.Type == "Notification")
local dialog = iOS.Dialog({ Title = "Confirm" })
assert(dialog.Type == "Dialog")
local sheet = iOS.OpenSheet({ Title = "Sheet", Height = 180 })
assert(sheet.Type == "Sheet")
iOS.SetProfile(window, { Name = "Tester", Description = "Smoke" })
iOS.SetTooltip(toggle, "Toggle the smoke flag")
local watermark = iOS.CreateWatermark({ Text = "Smoke" })
assert(iOS.SetWatermarkText(watermark, "Smoke 2"))
local floating = iOS.CreateFloatingButton({ MobileButton = false })
assert(floating.Type == "FloatingButton")
assert(iOS.SaveConfig("smoke"))
assert(iOS.LoadConfig("smoke"))
assert(iOS.SetTheme("Midnight"))
assert(iOS.DestroyWindow(window))

print("ui construction smoke ok")

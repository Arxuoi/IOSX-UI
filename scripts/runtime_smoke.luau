local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local function signal()
	local listeners = {}
	return {
		Connect = function(_, callback)
			table.insert(listeners, callback)
			local connected = true
			return {
				Connected = true,
				Disconnect = function()
					connected = false
				end,
			}
		end,
	}
end

local userInput = {
	InputChanged = signal(),
	InputEnded = signal(),
	InputBegan = signal(),
	TouchEnabled = false,
	IsKeyDown = function()
		return false
	end,
}

local services = {
	Players = { LocalPlayer = nil },
	TweenService = {},
	UserInputService = userInput,
	HttpService = {},
	RunService = { IsStudio = function() return true end },
	GuiService = {},
	Lighting = {},
	CoreGui = {},
}

local baseEnvironment = getfenv()
local environment = {
	game = {
		GetService = function(_, name)
			return services[name]
		end,
	},
	workspace = { CurrentCamera = nil },
	Enum = roblox.Enum,
	Color3 = roblox.Color3,
	Vector2 = roblox.Vector2,
	Vector3 = roblox.Vector3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Instance = roblox.Instance,
}

setmetatable(environment, { __index = baseEnvironment })
environment._G = environment
environment.getgenv = function()
	return environment
end

local source = fs.readFile("src/init.lua")
local chunk, syntaxError = loadstring(source, "@src/init.lua")
assert(chunk, syntaxError)
setfenv(chunk, environment)
local library = chunk()

assert(library.Version == "1.0.0", "unexpected version")
assert(library.API_VERSION == 1, "unexpected API version")
assert(#library.GetComponents() >= 30, "component registry is incomplete")
assert(library.SetTheme("OLED") == true, "theme switch failed")
assert(select(1, library.GetTheme()) == "OLED", "theme state did not update")
assert(library.CreateTheme("Smoke", { Accent = roblox.Color3.fromRGB(1, 2, 3) }) == true)
assert(library.SetLanguage("id") == true)
assert(library.Translate("Cancel") == "Batal")
assert(library.SetFlag("SmokeFlag", true) == true)
assert(library.GetFlag("SmokeFlag") == true)
assert(library.Bind("Smoke", roblox.Enum.KeyCode.K, function() end) == true)
assert(library.Unbind("Smoke") == true)

print(string.format("runtime smoke ok: v%s, %d components", library.Version, #library.GetComponents()))

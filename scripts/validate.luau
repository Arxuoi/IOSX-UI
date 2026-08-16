local fs = require("@lune/fs")

local paths = {
	"src/init.lua",
	"dist/iosx.lua",
	"examples/basic.lua",
	"examples/config.lua",
	"examples/showcase.lua",
}

for _, path in ipairs(paths) do
	local source = fs.readFile(path)
	local chunk, syntaxError = loadstring(source, "@" .. path)
	if not chunk then
		error(syntaxError)
	end
	print(string.format("syntax ok: %s (%d bytes)", path, #source))
end

local source = fs.readFile("src/init.lua")
local requiredApis = {
	"CreateWindow", "CreateTab", "AddSection", "AddButton", "AddToggle", "AddSlider",
	"AddRangeSlider", "AddDropdown", "AddMultiDropdown", "AddInput", "AddKeybind",
	"AddColorPicker", "Notify", "Dialog", "SaveConfig", "LoadConfig", "Destroy",
}

for _, api in ipairs(requiredApis) do
	if not string.find(source, "function iOS%." .. api, 1, false) then
		error("missing required API: " .. api)
	end
end

print(string.format("api smoke check ok: %d required functions", #requiredApis))

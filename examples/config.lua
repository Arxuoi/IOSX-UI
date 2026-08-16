local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()

local Window = iOS.CreateWindow({
    Title = "Config Example",
    Subtitle = iOS.HasFileSystem() and "Filesystem persistence" or "Memory fallback",
    Theme = "Midnight",
})

local Settings = iOS.CreateTab(Window, {
    Name = "Settings",
    Icon = "settings",
})

iOS.AddToggle(Settings, {
    Title = "Notifications",
    Flag = "Notifications",
    Default = true,
})

iOS.AddSlider(Settings, {
    Title = "Volume",
    Flag = "Volume",
    Min = 0,
    Max = 100,
    Default = 65,
    Suffix = "%",
})

iOS.AddColorPicker(Settings, {
    Title = "Accent",
    Flag = "Accent",
    Default = Color3.fromRGB(10, 132, 255),
    Callback = function(value)
        iOS.SetAccent(value)
    end,
})

iOS.AddButton(Settings, {
    Title = "Save config",
    Icon = "save",
    Type = "Accent",
    Callback = function()
        local success, storage = iOS.SaveConfig("example")
        iOS.Notify({
            Title = success and "Saved" or "Save failed",
            Content = success and ("Storage: " .. tostring(storage)) or "Could not save the config.",
            Type = success and "Success" or "Error",
        })
    end,
})

iOS.AddButton(Settings, {
    Title = "Load config",
    Icon = "folder",
    Callback = function()
        local success, message = iOS.LoadConfig("example")
        iOS.Toast(success and "Config loaded" or tostring(message))
    end,
})

iOS.EnableAutoSave({
    Config = "example",
    Interval = 10,
})

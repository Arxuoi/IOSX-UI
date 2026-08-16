local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()

local Window = iOS.CreateWindow({
    Title = "iOSx",
    Subtitle = "Complete component showcase",
    Icon = "palette",
    Size = UDim2.fromOffset(720, 500),
    MinSize = Vector2.new(470, 330),
    MaxSize = Vector2.new(980, 720),
    Theme = "Dark",
    Acrylic = true,
    Blur = false,
    Resizable = true,
    Draggable = true,
    MobileButton = true,
    Search = true,
    Breadcrumb = true,
})

iOS.SetProfile(Window, {
    Name = "Rin",
    Description = "iOSx user",
})

local Home = iOS.CreateTab(Window, { Name = "Home", Icon = "home", Badge = "NEW" })
local Controls = iOS.CreateTab(Window, { Name = "Controls", Icon = "settings" })
local Data = iOS.CreateTab(Window, { Name = "Data", Icon = "database" })
iOS.CreateTab(Window, { Name = "Preferences", Type = "Category" })
local Appearance = iOS.CreateTab(Window, { Name = "Appearance", Icon = "palette" })

iOS.AddBanner(Home, {
    Title = "iOSx 1.0",
    Content = "Responsive, non-OOP, and compatible with Studio or guarded executor APIs.",
    Type = "Info",
})

local Stats = iOS.AddGroup(Home)
iOS.AddStat(Stats, { Title = "Components", Value = #iOS.GetComponents(), Icon = "code" })
iOS.AddStatus(Stats, { Title = "Library", Status = "Online", Type = "Success" })
iOS.AddNavigation(Stats, {
    Title = "Open controls",
    Description = "Jump to the interactive showcase",
    Icon = "settings",
    Callback = function()
        iOS.SelectTab(Controls)
    end,
})

iOS.AddChangelog(Home, {
    Version = iOS.Version,
    Changes = {
        "Added responsive sidebar and mobile drawer",
        "Added virtualized dropdown rendering",
        "Added config persistence and lifecycle cleanup",
    },
})

local Basics = iOS.AddSection(Controls, {
    Title = "Basic controls",
    Description = "Common interactive components",
    Collapsible = true,
})

local Enabled = iOS.AddToggle(Basics, {
    Title = "Enabled",
    Description = "Controls the dependent slider",
    Flag = "Enabled",
    Default = true,
})

local Strength = iOS.AddSlider(Basics, {
    Title = "Strength",
    Flag = "Strength",
    Min = 0,
    Max = 100,
    Default = 50,
    Increment = 1,
    Suffix = "%",
})

iOS.SetDependency(Strength, function()
    return iOS.GetValue(Enabled)
end)

iOS.AddRangeSlider(Basics, {
    Title = "Allowed range",
    Default = { 20, 80 },
    Min = 0,
    Max = 100,
})

iOS.AddInput(Basics, {
    Title = "Display name",
    Placeholder = "Enter a name...",
    Default = "Rin",
    CharacterLimit = 24,
    ClearButton = true,
})

iOS.AddDropdown(Basics, {
    Title = "Quality",
    Values = { "Low", "Medium", "High", "Ultra" },
    Default = "High",
    Search = true,
})

iOS.AddMultiDropdown(Basics, {
    Title = "Channels",
    Values = { "General", "Updates", "Development", "Support" },
    Default = { "General", "Updates" },
    Search = true,
})

iOS.AddSegmentedControl(Basics, {
    Title = "Performance mode",
    Values = { "Low", "Balanced", "High" },
    Default = "Balanced",
})

iOS.AddStepper(Basics, {
    Title = "Retries",
    Default = 3,
    Min = 0,
    Max = 10,
})

iOS.AddCheckbox(Basics, {
    Title = "Remember choice",
    Default = true,
})

local Advanced = iOS.AddSection(Controls, {
    Title = "Advanced controls",
    Collapsible = true,
})

iOS.AddRadioGroup(Advanced, {
    Title = "Update channel",
    Values = { "Stable", "Preview", "Nightly" },
    Default = "Stable",
})

iOS.AddDatePicker(Advanced, { Title = "Date" })
iOS.AddTimePicker(Advanced, { Title = "Time" })
iOS.AddKeybind(Advanced, {
    Title = "Toggle UI",
    Default = Enum.KeyCode.RightShift,
    Mode = "Press",
    Callback = function()
        iOS.ToggleWindow(Window)
    end,
})

local Progress = iOS.AddProgress(Advanced, {
    Title = "Progress",
    Value = 35,
    Max = 100,
})

iOS.AddButton(Advanced, {
    Title = "Advance progress",
    Type = "Accent",
    Callback = function()
        iOS.SetProgress(Progress, (iOS.GetValue(Progress) + 10) % 110)
    end,
})

iOS.AddButton(Advanced, {
    Title = "Open alert",
    Callback = function()
        iOS.Dialog({
            Title = "Example alert",
            Content = "Dialogs use the shared modal layer.",
            Buttons = {
                { Title = "Cancel", Type = "Cancel" },
                { Title = "Continue", Callback = function() iOS.Toast("Continued") end },
            },
        })
    end,
})

iOS.AddButton(Advanced, {
    Title = "Open action sheet",
    Callback = function()
        iOS.ActionSheet({
            Title = "Select an action",
            Actions = { "Save", "Share", "Cancel" },
            Callback = function(action)
                iOS.Toast(action)
            end,
        })
    end,
})

local Collection = iOS.AddSection(Data, { Title = "Dynamic data" })
local ServerList = iOS.AddList(Collection, {
    Title = "Servers",
    Items = { "Singapore", "Tokyo", "Sydney" },
    Removable = true,
})

iOS.AddButton(Collection, {
    Title = "Add server",
    Callback = function()
        iOS.ListAddItem(ServerList, "Server " .. tostring(math.random(100, 999)))
    end,
})

iOS.AddTable(Collection, {
    Title = "Latency",
    Columns = { "Region", "Ping", "Status" },
    Rows = {
        { "Singapore", "42 ms", "Online" },
        { "Tokyo", "65 ms", "Online" },
        { "Sydney", "88 ms", "Busy" },
    },
})

iOS.AddCode(Collection, {
    Title = "Functional API",
    Language = "lua",
    Content = [[
local Toggle = iOS.AddToggle(Tab, {
    Title = "Enabled"
})

iOS.SetValue(Toggle, true)
]],
})

local Console = iOS.AddConsole(Collection, { Title = "Console", MaxLines = 100 })
iOS.ConsolePrint(Console, "Showcase initialized")
iOS.ConsoleWarn(Console, "This is an example warning")

local Themes = iOS.AddSection(Appearance, { Title = "Theme and color" })
iOS.AddColorPicker(Themes, {
    Title = "Accent color",
    Default = Color3.fromRGB(10, 132, 255),
    Callback = function(value)
        iOS.SetAccent(value)
    end,
})

iOS.AddDropdown(Themes, {
    Title = "Theme",
    Values = { "Light", "Dark", "Midnight", "OLED", "Blue", "Purple", "Rose", "Green", "Red", "Monochrome", "HighContrast" },
    Default = "Dark",
    Search = true,
    Callback = function(value)
        iOS.SetTheme(value)
    end,
})

iOS.AddSlider(Themes, {
    Title = "UI scale",
    Min = 0.8,
    Max = 1.3,
    Default = 1,
    Increment = 0.05,
    Callback = function(value)
        iOS.SetUIScale(value)
    end,
})

iOS.AddToggle(Themes, {
    Title = "Reduced motion",
    Default = false,
    Callback = function(value)
        iOS.SetReducedMotion(value)
    end,
})

iOS.AddButton(Themes, {
    Title = "Save configuration",
    Icon = "save",
    Type = "Accent",
    Callback = function()
        local success, storage = iOS.SaveConfig("showcase")
        iOS.Notify({
            Title = success and "Saved" or "Save failed",
            Content = success and ("Stored in " .. tostring(storage)) or "Configuration could not be saved.",
            Type = success and "Success" or "Error",
        })
    end,
})

iOS.AddButton(Themes, {
    Title = "Unload iOSx",
    Type = "Danger",
    Confirm = true,
    Callback = function()
        iOS.Destroy()
    end,
})

iOS.AddCommand(Window, {
    Name = "Open controls",
    Description = "Navigate to the controls tab",
    Icon = "settings",
    Callback = function()
        iOS.SelectTab(Controls)
    end,
})

iOS.AddCommand(Window, {
    Name = "Unload UI",
    Description = "Destroy the complete iOSx interface",
    Icon = "trash",
    Callback = function()
        iOS.Destroy()
    end,
})

iOS.EnableAutoSave({ Config = "showcase", Interval = 10 })
iOS.Notify({
    Title = "iOSx ready",
    Content = "Press Ctrl + K to open the command palette.",
    Type = "Success",
})

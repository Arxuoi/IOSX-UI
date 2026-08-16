local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()

local Window = iOS.CreateWindow({
    Title = "iOSx Example",
    Subtitle = "Basic non-OOP usage",
    Icon = "home",
    Theme = "Dark",
    Size = UDim2.fromOffset(620, 430),
    Search = true,
    MobileButton = true,
})

local Home = iOS.CreateTab(Window, {
    Name = "Home",
    Icon = "home",
})

iOS.AddParagraph(Home, {
    Title = "Welcome",
    Content = "This interface was created with the functional iOSx API.",
})

local Enabled = iOS.AddToggle(Home, {
    Title = "Enabled",
    Description = "A stateful iOS-style switch",
    Flag = "Enabled",
    Default = false,
    Callback = function(value)
        print("Enabled:", value)
    end,
})

iOS.AddButton(Home, {
    Title = "Toggle from code",
    Type = "Accent",
    Callback = function()
        iOS.SetValue(Enabled, not iOS.GetValue(Enabled))
    end,
})

iOS.AddButton(Home, {
    Title = "Show notification",
    Callback = function()
        iOS.Notify({
            Title = "Ready",
            Content = "The basic example is working.",
            Type = "Success",
        })
    end,
})

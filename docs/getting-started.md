# Getting started

## Load the library

Executor environments can load the standalone distribution:

```lua
local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()
```

In Studio, place `src/init.lua` in a client-accessible `ModuleScript` and use `require`. Create UI from a `LocalScript` because the library depends on client input and `PlayerGui`.

## Create a window and tab

```lua
local Window = iOS.CreateWindow({
    Title = "Example",
    Subtitle = "Settings",
    Icon = "settings",
    Size = UDim2.fromOffset(620, 430),
    Theme = "Dark",
    Acrylic = true,
    Blur = false,
    Resizable = true,
    Draggable = true,
    MobileButton = true,
    Search = true,
})

local General = iOS.CreateTab(Window, {
    Name = "General",
    Icon = "settings",
})
```

`Blur` is disabled in this example because Roblox `BlurEffect` affects the complete 3D view. Enable it deliberately when that visual treatment is appropriate.

## Add elements

```lua
local Controls = iOS.AddSection(General, {
    Title = "Controls",
    Description = "Basic stateful elements",
    Collapsible = true,
})

local Enabled = iOS.AddToggle(Controls, {
    Title = "Enabled",
    Flag = "Enabled",
    Default = false,
})

local Strength = iOS.AddSlider(Controls, {
    Title = "Strength",
    Flag = "Strength",
    Min = 0,
    Max = 100,
    Default = 50,
    Increment = 1,
    Suffix = "%",
})
```

## Change state dynamically

```lua
iOS.SetValue(Enabled, true)
iOS.SetDisabled(Strength, true)
iOS.SetDescription(Strength, "Unavailable while processing")
iOS.SetVisible(Strength, false)
```

Callbacks run only when a value actually changes. User callbacks are protected with `pcall`, so one callback cannot crash the library.

## Clean up

```lua
iOS.DestroyElement(Strength)
iOS.DestroyWindow(Window)

-- Or remove every iOSx instance, connection, tween, and blur effect:
iOS.Destroy()
```

The library reuses an existing live global instance if the standalone script is executed twice.

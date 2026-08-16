# iOSx UI Library

A production-oriented Roblox Luau UI library with an iOS/iPadOS-inspired design, a functional non-OOP API, responsive mobile layouts, and graceful compatibility fallbacks.

```lua
local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()

local Window = iOS.CreateWindow({
    Title = "iOSx",
    Subtitle = "UI Library Showcase",
    Theme = "Dark",
    Acrylic = true,
    Search = true,
})

local Home = iOS.CreateTab(Window, {
    Name = "Home",
    Icon = "home",
})

iOS.AddButton(Home, {
    Title = "Say hello",
    Type = "Accent",
    Callback = function()
        iOS.Notify({
            Title = "Hello",
            Content = "iOSx is ready.",
            Type = "Success",
        })
    end,
})
```

## Highlights

- Functional, non-OOP public API: `iOS.AddToggle(...)`, `iOS.SetValue(...)`, and plain handle tables.
- Modern iOS-style windows, sidebar navigation, rounded cards, theme transitions, sheets, alerts, and notifications.
- Desktop, tablet, and mobile layouts with touch input, safe bounds, a sidebar drawer, and a floating mobile button.
- Ten built-in themes plus high contrast, custom themes, live accent changes, UI scaling, and reduced motion.
- 34 registered components, including virtualized dropdowns, range sliders, color picker, console, table, date/time inputs, and loading skeletons.
- Executor compatibility detection with guarded filesystem, clipboard, HTTP, GUI-parent, and protection APIs.
- JSON config persistence when file APIs exist, with an in-memory fallback in Roblox Studio.
- Centralized tween cancellation, pointer input, hotkeys, state, flags, Z-index layers, and cleanup.
- Global search, navigation history, command palette, localization engine, custom components, lifecycle hooks, and declarative builder.
- Standalone `dist/iosx.lua`; no external runtime dependency.

## Installation

### Executor/loadstring

```lua
local iOS = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Arxuoi/IOSX-UI/main/dist/iosx.lua"
))()
```

Availability of filesystem, clipboard, HTTP request, and GUI-protection features depends on the environment. Every optional executor API is checked before use.

### Roblox Studio

1. Add `src/init.lua` as a client-side `ModuleScript`.
2. Require it from a `LocalScript`:

```lua
local iOS = require(path.To.iOSx)
```

UI creation is intended for the client. Configs use memory storage when executor filesystem APIs are unavailable.

## API style

Creation functions return plain handles:

```lua
local Enabled = iOS.AddToggle(Home, {
    Title = "Enabled",
    Flag = "Enabled",
    Default = false,
})

iOS.SetValue(Enabled, true)
print(iOS.GetValue(Enabled))
iOS.SetDisabled(Enabled, true)
```

Handles contain only identity information such as `Id` and `Type`. Components are controlled through functions on `iOS`; method chaining and public metatables are not required.

## Built-in components

`Button`, `Toggle`, `Slider`, `RangeSlider`, `Dropdown`, `MultiDropdown`, `Input`, `Keybind`, `ColorPicker`, `Paragraph`, `Label`, `Divider`, `Spacer`, `Progress`, `Status`, `Navigation`, `SegmentedControl`, `Stepper`, `RadioGroup`, `Checkbox`, `DatePicker`, `TimePicker`, `List`, `Table`, `Code`, `Console`, `Changelog`, `Card`, `Stat`, `Banner`, `Image`, `Avatar`, `Badge`, and `Skeleton`.

Use `iOS.GetComponents()` and `iOS.GetComponentInfo(name)` for runtime discovery.

## Configs and flags

```lua
local Volume = iOS.AddSlider(Home, {
    Title = "Volume",
    Flag = "Volume",
    Min = 0,
    Max = 100,
    Default = 50,
})

iOS.EnableAutoSave({ Config = "default", Interval = 10 })
iOS.SaveConfig("default")
iOS.LoadConfig("default")
```

Supported values are serialized recursively, including `Color3`, `EnumItem`, `Vector2`, `Vector3`, and `UDim2`.

## Project structure

```text
src/init.lua            canonical source
dist/iosx.lua           standalone distribution
examples/               basic, config, and showcase scripts
docs/                   guides and API reference
scripts/build.py        deterministic dist build
scripts/validate.luau   syntax and API validation
scripts/ui_smoke.luau   mocked UI construction test
```

Build and validate:

```bash
python3 scripts/build.py
npx --yes rbx-lune run scripts/validate.luau
npx --yes rbx-lune run scripts/runtime_smoke.luau
npx --yes rbx-lune run scripts/ui_smoke.luau
```

## Documentation

- [Getting started](docs/getting-started.md)
- [Elements](docs/elements.md)
- [Themes](docs/themes.md)
- [API reference](docs/api.md)
- [Original specification](docs/specification.md)

## Scope

iOSx is a general UI toolkit. It does not include game-specific automation, bypasses, or a hardcoded licensing backend. The optional key dialog only presents UI and invokes the validator callback supplied by the developer.

## License

[MIT](LICENSE)

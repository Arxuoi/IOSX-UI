# Elements

All creation functions accept a parent handle and an options table. The parent can be a tab, section, or group where appropriate.

## Stateful controls

| Component | Creation API | Value shape |
|---|---|---|
| Toggle | `AddToggle` | boolean |
| Slider | `AddSlider` | number |
| Range slider | `AddRangeSlider` | `{minimum, maximum}` |
| Dropdown | `AddDropdown` | selected value |
| Multi dropdown | `AddMultiDropdown` | array of selected values |
| Input | `AddInput` | string or number |
| Keybind | `AddKeybind` | `EnumItem` |
| Color picker | `AddColorPicker` | `Color3` |
| Segmented control | `AddSegmentedControl` | selected value |
| Stepper | `AddStepper` | number |
| Radio group | `AddRadioGroup` | selected value |
| Checkbox | `AddCheckbox` | boolean |
| Date picker | `AddDatePicker` | `{Year, Month, Day}` |
| Time picker | `AddTimePicker` | `{Hour, Minute}` |

Use `SetValue(handle, value)` and `GetValue(handle)` consistently across these components.

## Dropdowns

Dropdown values are rendered through a small reusable row pool. Large lists—such as 1,000 values—do not create 1,000 buttons.

```lua
local Mode = iOS.AddDropdown(Tab, {
    Title = "Mode",
    Values = { "Low", "Medium", "High" },
    Default = "Medium",
    Search = true,
})

iOS.SetValues(Mode, { "Balanced", "Performance" })
```

## Input validation

```lua
iOS.AddInput(Tab, {
    Title = "Port",
    Type = "Number",
    Default = 8080,
    Validate = function(text)
        local number = tonumber(text)
        return number ~= nil and number >= 1 and number <= 65535,
            "Port must be between 1 and 65535"
    end,
})
```

Supported `Type` values are `Text`, `Number`, `Password`, and `Search`.

## Dependencies

```lua
local Enabled = iOS.AddToggle(Tab, { Title = "Enabled" })
local Detail = iOS.AddSlider(Tab, { Title = "Detail", Min = 0, Max = 10 })

iOS.SetDependency(Detail, function()
    return iOS.GetValue(Enabled)
end, "Disable")
```

The mode can be `Disable` or `Hide`.

## Dynamic collections

```lua
local List = iOS.AddList(Tab, { Title = "Servers", Items = {}, Removable = true })
iOS.ListAddItem(List, "Singapore")
iOS.ListRemoveItem(List, "Singapore")

local Table = iOS.AddTable(Tab, {
    Columns = { "Name", "Ping" },
    Rows = { { "Singapore", 42 } },
})
iOS.TableSetRows(Table, { { "Tokyo", 65 } })
```

## Console

```lua
local Console = iOS.AddConsole(Tab, { MaxLines = 100 })
iOS.ConsolePrint(Console, "Ready")
iOS.ConsoleWarn(Console, "Retrying")
iOS.ConsoleError(Console, "Request failed")
iOS.ClearConsole(Console)
```

## Overlays

Notifications, toasts, dialogs, command palette, context menus, popovers, sheets, and action sheets use centralized Z-index layers so scrolling containers cannot clip them.

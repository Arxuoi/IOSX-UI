# API reference

## Environment

- `GetEnvironment()`
- `IsExecutor()`
- `HasFileSystem()`
- `HasClipboard()`
- `GetExecutorName()`
- `Copy(text, notify?)`
- `Request(options)`

## Window and navigation

- `CreateWindow(options)`
- `ShowWindow(window)` / `HideWindow(window)` / `ToggleWindow(window)`
- `RestoreWindow(window)` / `DestroyWindow(window)`
- `SetWindowTitle(window, title, subtitle?)`
- `CreateTab(window, options)` / `SelectTab(tab)`
- `SetTabVisible(tab, visible)` / `SetTabBadge(tab, value)`
- `GoBack(window)` / `GoForward(window)`
- `AddSection(parent, options)` / `AddGroup(parent, options)`
- `SetProfile(window, options)`
- `Search(window, query)`
- `AddCommand(window, options)` / `OpenCommandPalette(window)`

## Components

- `AddButton`, `AddToggle`, `AddSlider`, `AddRangeSlider`
- `AddDropdown`, `AddMultiDropdown`, `AddInput`, `AddKeybind`, `AddColorPicker`
- `AddParagraph`, `AddLabel`, `AddDivider`, `AddSpacer`
- `AddProgress`, `AddStatus`, `AddNavigation`, `AddSegmentedControl`, `AddStepper`
- `AddRadioGroup`, `AddCheckbox`, `AddDatePicker`, `AddTimePicker`
- `AddList`, `AddTable`, `AddCode`, `AddConsole`, `AddChangelog`
- `AddCard`, `AddStat`, `AddBanner`, `AddImage`, `AddAvatar`, `AddBadge`, `AddSkeleton`

## Dynamic state

- `SetValue(handle, value, fireCallback?)` / `GetValue(handle)`
- `SetVisible(handle, visible)` / `SetDisabled(handle, disabled)`
- `SetTitle(handle, title)` / `SetDescription(handle, description)`
- `SetLoading(handle, loading)` / `SetDependency(handle, predicate, mode?)`
- `DestroyElement(handle)`
- `SetValues(dropdown, values)` / `SetProgress(progress, value, maximum?)`
- `SetBadge(handle, value)` / `SetTooltip(handle, text, delay?)`

## Collections and console

- `ListAddItem(list, item)` / `ListRemoveItem(list, indexOrValue)`
- `TableSetRows(table, rows)`
- `ConsolePrint`, `ConsoleWarn`, `ConsoleError`, `ClearConsole`

## Overlays

- `Notify(options)` / `UpdateNotification(handle, options)` / `DismissNotification(handle)`
- `Toast(message, duration?)`
- `Dialog(options)` / `CloseDialog(handle, result?)`
- `OpenSheet(options)` / `ActionSheet(options)`
- `CreateContextMenu(handle, items)` / `Popover(handle, options)`
- `CreateKeyDialog(options)`

## Themes and accessibility

- `CreateTheme(name, values)` / `SetTheme(name)` / `GetTheme()`
- `SetAccent(color)` / `SetReducedMotion(enabled)` / `SetUIScale(scale)`

## Config and flags

- `SaveConfig(name)` / `LoadConfig(name)` / `DeleteConfig(name)`
- `EnableAutoSave(options)` / `DisableAutoSave()`
- `GetFlag(name)` / `SetFlag(name, value, fireCallback?)`

## Extras

- `CreateWatermark(options)` / `SetWatermarkText(handleOrText, text?)`
- `CreateFloatingButton(options)`
- `Bind(name, key, callback)` / `Unbind(name)`
- `GetIcon(name)`
- `RegisterComponent(name, factory, info?)` / `AddCustom(parent, name, options)`
- `GetComponents()` / `GetComponentInfo(name)`
- `Build(schema)`
- `AddLocale(language, dictionary)` / `SetLanguage(language)` / `Translate(key, fallback?, ...)`
- `On(eventName, callback)` / `Off(connection)`
- `SetDebug(enabled)`
- `Destroy()`

## Lifecycle events

Built-in events include `Ready`, `ThemeChanged`, `LanguageChanged`, and `Destroy`.

```lua
local Connection = iOS.On("ThemeChanged", function(name, theme)
    print(name, theme.Accent)
end)

iOS.Off(Connection)
```

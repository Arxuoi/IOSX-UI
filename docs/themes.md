# Themes

Built-in themes:

`Light`, `Dark`, `Midnight`, `OLED`, `Blue`, `Purple`, `Rose`, `Green`, `Red`, `Monochrome`, and `HighContrast`.

```lua
iOS.SetTheme("Midnight")
iOS.SetAccent(Color3.fromRGB(88, 166, 255))
```

Theme changes immediately update existing bound instances. Stateful controls such as toggles, checkboxes, and segmented controls re-apply their selected-state colors after the global refresh.

## Custom theme

```lua
iOS.CreateTheme("Ocean", {
    Background = Color3.fromRGB(5, 18, 28),
    SecondaryBackground = Color3.fromRGB(9, 28, 42),
    Card = Color3.fromRGB(14, 40, 58),
    CardHover = Color3.fromRGB(20, 54, 76),
    Text = Color3.fromRGB(241, 250, 255),
    SubText = Color3.fromRGB(154, 190, 207),
    Accent = Color3.fromRGB(0, 170, 255),
    AccentSecondary = Color3.fromRGB(98, 211, 255),
    Border = Color3.fromRGB(47, 78, 96),
    Shadow = Color3.fromRGB(0, 4, 8),
    Success = Color3.fromRGB(42, 210, 132),
    Warning = Color3.fromRGB(255, 176, 64),
    Danger = Color3.fromRGB(255, 78, 92),
})

iOS.SetTheme("Ocean")
```

Missing custom keys inherit from `Dark`.

## Accessibility

```lua
iOS.SetReducedMotion(true)
iOS.SetUIScale(1.1)
iOS.SetTheme("HighContrast")
```

UI scale is clamped between `0.7` and `1.5`.

# Prompt — iOS-Style Roblox UI Library, WindUI-Inspired, Executor-Compatible, Non-OOP

Buat sebuah **Roblox Luau UI Library production-ready** yang terinspirasi dari kelengkapan fitur library seperti **WindUI**, tetapi memiliki desain visual khas **iOS/iPadOS modern**: minimalis, rounded, clean, translucent, smooth, dan premium.

Library harus dibuat untuk penggunaan umum di Roblox dan **wajib mendukung executor environment maupun penggunaan normal di Roblox Studio** sejauh API yang dipakai tersedia.

## 1. Konsep Utama

Nama sementara library:

**iOSx UI Library**

Fokus utama:

- UI seperti iOS/iPadOS.
- Animasi lembut dan responsif.
- Ringan.
- Modular.
- Sangat banyak komponen.
- Mudah dipakai pemula.
- Bisa digunakan lewat `loadstring`.
- Mendukung desktop dan mobile.
- Tidak bergantung pada framework eksternal.
- API utama menggunakan gaya **non-OOP**.
- Jangan mengharuskan syntax seperti `Library.new()`, class, metatable, inheritance, `:` method chaining, atau object-oriented programming.

Contoh penggunaan yang diinginkan:

```
local iOS = loadstring(game:HttpGet("RAW_URL"))()

local Window = iOS.CreateWindow({
    Title = "iOS Hub",
    Subtitle = "Welcome back",
    Icon = "rbxassetid://...",
    Size = UDim2.fromOffset(620, 430)
})

local Home = iOS.CreateTab(Window, {
    Name = "Home",
    Icon = "house"
})

iOS.AddButton(Home, {
    Title = "Hello",
    Description = "Example button",
    Callback = function()
        print("Hello!")
    end
})

```

Boleh juga menyediakan shortcut:

```
local Home = Window.Tab("Home")

```

tetapi API non-OOP di atas harus menjadi API resmi dan selalu tersedia.

---

# 2. Struktur Library

Pisahkan internal library menjadi sistem yang jelas:

```
iOSx
├── Core
│   ├── Window
│   ├── Tabs
│   ├── Elements
│   ├── Animation
│   ├── Theme
│   ├── Input
│   ├── Mobile
│   └── State
│
├── Components
│   ├── Button
│   ├── Toggle
│   ├── Slider
│   ├── Input
│   ├── Dropdown
│   ├── MultiDropdown
│   ├── Keybind
│   ├── ColorPicker
│   ├── Paragraph
│   ├── Section
│   ├── Image
│   ├── Progress
│   └── ...
│
├── Services
│   ├── Config
│   ├── Notifications
│   ├── Dialog
│   ├── Search
│   └── Icons
│
└── Utils
    ├── Tween
    ├── Maid
    ├── Signal
    ├── Drag
    ├── Ripple
    └── Compatibility

```

Jika seluruh library dibuat menjadi single-file untuk executor, struktur tersebut tetap harus dipertahankan secara internal melalui tables/local modules.

---

# 3. Compatibility Layer

Buat Compatibility Manager yang mendeteksi environment secara otomatis.

Contoh:

```
local Environment = {
    IsExecutor = false,
    IsStudio = false,
    ExecutorName = "Unknown"
}

```

Deteksi secara aman keberadaan fungsi seperti:

```
getgenv
identifyexecutor
gethui
protectgui
writefile
readfile
isfile
makefolder
setclipboard
request
http_request
syn

```

Jangan langsung menjalankan fungsi executor tanpa pengecekan.

Contoh:

```
if typeof(gethui) == "function" then
    Parent = gethui()
else
    Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

```

Library tidak boleh error hanya karena salah satu API executor tidak tersedia.

Buat helper seperti:

```
iOS.GetEnvironment()
iOS.IsExecutor()
iOS.HasFileSystem()
iOS.HasClipboard()
iOS.GetExecutorName()

```

---

# 4. iOS Visual Design

Desain harus sangat menyerupai pengalaman aplikasi iOS/iPadOS modern.

Gunakan:

- `UICorner`
- `UIStroke`
- `UIGradient`
- `UIBlurEffect` jika cocok dan aman
- transparansi
- shadow
- smooth tween
- spring-like animations
- rounded cards
- floating elements
- contextual menus

Gunakan radius dominan:

```
8
10
12
14
16
18
20
24

```

Window utama seperti aplikasi iPad.

Elemen UI seperti:

- Settings iOS
- Control Center
- Apple Music
- App Store
- iPad sidebar

Jangan membuat UI terlalu ramai.

---

# 5. Theme System

Wajib mempunyai:

```
iOS.SetTheme("Dark")

```

Theme bawaan:

```
Light
Dark
Midnight
OLED
Blue
Purple
Rose
Green
Red
Monochrome

```

Theme harus mengatur:

```
Background
SecondaryBackground
Card
CardHover
Text
SubText
Accent
AccentSecondary
Border
Shadow
Success
Warning
Danger

```

Tambahkan:

```
iOS.CreateTheme("MyTheme", {
    ...
})

```

dan:

```
iOS.GetTheme()
iOS.SetAccent(Color3.fromRGB(...))

```

Perubahan theme harus langsung memperbarui komponen yang telah dibuat tanpa reload window.

---

# 6. Window

Implementasikan:

```
iOS.CreateWindow({
    Title = "iOS Hub",
    Subtitle = "Premium Interface",
    Icon = "...",

    Size = UDim2.fromOffset(620, 430),

    MinSize = Vector2.new(450, 300),
    MaxSize = Vector2.new(900, 700),

    Theme = "Dark",

    Acrylic = true,
    Blur = true,

    Resizable = true,
    Draggable = true,

    MobileButton = true,

    Search = true
})

```

Fitur window:

- draggable
- resize
- minimize
- maximize
- restore
- close
- hide/show
- smooth opening
- smooth closing
- window state
- remember position
- remember size
- viewport clamping
- safe-area support mobile

API:

```
iOS.ShowWindow(Window)
iOS.HideWindow(Window)
iOS.ToggleWindow(Window)
iOS.DestroyWindow(Window)
iOS.SetWindowTitle(Window, "New Title")

```

---

# 7. Sidebar

Sidebar seperti iPad Settings.

Terdapat:

- logo
- title
- subtitle
- profile area
- tab list
- search
- footer
- collapse button

Sidebar dapat berubah menjadi compact mode.

Desktop:

```
┌──────────────────────────────────────┐
│ Sidebar │ Content                    │
│         │                            │
│ Home    │                            │
│ Player  │                            │
│ Visual  │                            │
│ Config  │                            │
└──────────────────────────────────────┘

```

Mobile:

```
┌──────────────────────┐
│ < Menu       Title   │
│                      │
│      Content         │
└──────────────────────┘

```

---

# 8. Tabs

API:

```
local Home = iOS.CreateTab(Window, {
    Name = "Home",
    Icon = "house"
})

```

Support:

- normal tab
- section/category tab
- separator
- hidden tab
- disabled tab
- badge

Contoh:

```
iOS.SetTabBadge(Home, "NEW")
iOS.SetTabVisible(Home, false)
iOS.SelectTab(Home)

```

Tab transition harus menggunakan animasi.

---

# 9. Section

```
local Main = iOS.AddSection(Home, {
    Title = "Main",
    Description = "Main settings"
})

```

Section opsional.

Element boleh dimasukkan langsung ke Tab maupun Section.

Support collapsible sections.

---

# 10. Button

```
iOS.AddButton(Home, {
    Title = "Execute",
    Description = "Run the selected action",

    Icon = "play",

    Callback = function()
        print("Clicked")
    end
})

```

Variasi:

```
Normal
Accent
Success
Warning
Danger
Ghost

```

Support:

- disabled
- loading
- confirmation
- double click prevention
- icon
- description

---

# 11. Toggle

```
iOS.AddToggle(Home, {
    Title = "Auto Farm",
    Description = "Automatically farms resources",

    Default = false,

    Callback = function(Value)
        print(Value)
    end
})

```

Switch harus menyerupai iOS switch.

API tambahan:

```
iOS.SetValue(Toggle, true)
iOS.GetValue(Toggle)
iOS.SetDisabled(Toggle, true)

```

---

# 12. Slider

```
iOS.AddSlider(Home, {
    Title = "WalkSpeed",

    Min = 0,
    Max = 100,
    Default = 16,

    Increment = 1,
    Suffix = " studs",

    Callback = function(Value)
    end
})

```

Support:

- mouse drag
- touch drag
- manual numeric entry
- clamp
- decimals

Tambahkan range slider:

```
iOS.AddRangeSlider(...)

```

---

# 13. Dropdown

```
iOS.AddDropdown(Home, {
    Title = "Target",

    Values = {
        "Nearest",
        "Lowest HP",
        "Highest HP"
    },

    Default = "Nearest",

    Search = true,

    Callback = function(Value)
    end
})

```

Dropdown harus floating dan tidak terpotong oleh scrolling frame.

Support dynamic values:

```
iOS.SetValues(Dropdown, {
    "A",
    "B",
    "C"
})

```

---

# 14. Multi Dropdown

```
iOS.AddMultiDropdown(Home, {
    Title = "Targets",

    Values = {
        "Players",
        "NPC",
        "Boss"
    },

    Default = {"NPC"},

    Callback = function(Values)
    end
})

```

---

# 15. Text Input

```
iOS.AddInput(Home, {
    Title = "Player Name",
    Placeholder = "Enter username...",

    Default = "",

    ClearButton = true,

    Callback = function(Text)
    end
})

```

Input types:

```
Text
Number
Password
Search

```

Support:

- character limit
- validation
- error state

---

# 16. Keybind

```
iOS.AddKeybind(Home, {
    Title = "Toggle UI",

    Default = Enum.KeyCode.RightShift,

    Mode = "Toggle",

    Callback = function()
    end
})

```

Modes:

```
Toggle
Hold
Always
Press

```

Support mouse buttons.

---

# 17. Color Picker

Buat color picker modern bergaya iOS.

Support:

```
iOS.AddColorPicker(Home, {
    Title = "ESP Color",

    Default = Color3.fromRGB(0, 122, 255),

    Transparency = 0,

    Callback = function(Color, Alpha)
    end
})

```

Features:

- saturation square
- hue slider
- alpha slider
- RGB
- HEX
- HSV
- color history
- presets

---

# 18. Paragraph / Label

```
iOS.AddParagraph(Home, {
    Title = "Information",
    Content = "This is an example paragraph."
})

```

Tambahkan:

```
iOS.AddLabel(...)
iOS.AddDivider(...)
iOS.AddSpacer(...)

```

---

# 19. Progress Bar

```
local Progress = iOS.AddProgress(Home, {
    Title = "Loading",
    Value = 35,
    Max = 100
})

iOS.SetProgress(Progress, 70)

```

Support animated progress.

---

# 20. Status Element

```
iOS.AddStatus(Home, {
    Title = "Server",
    Status = "Online",
    Type = "Success"
})

```

Types:

```
Success
Warning
Danger
Info
Neutral

```

---

# 21. Notification System

iOS notification style.

```
iOS.Notify({
    Title = "Success",
    Content = "Configuration loaded.",
    Duration = 4,
    Type = "Success"
})

```

Types:

```
Info
Success
Warning
Error
Loading

```

Support:

- notification stacking
- auto dismiss
- progress timer
- swipe dismiss
- click callback
- action buttons

Contoh:

```
local Notification = iOS.Notify({
    Title = "Downloading",
    Content = "Please wait...",
    Duration = math.huge,
    Type = "Loading"
})

iOS.UpdateNotification(Notification, {
    Content = "Finished",
    Type = "Success",
    Duration = 3
})

```

---

# 22. Dialog / Alert

Buat dialog menyerupai iOS alert.

```
iOS.Dialog({
    Title = "Are you sure?",
    Content = "This cannot be undone.",

    Buttons = {
        {
            Title = "Cancel"
        },

        {
            Title = "Delete",
            Type = "Danger",

            Callback = function()
            end
        }
    }
})

```

Support:

- text input dialog
- confirmation
- icon
- loading dialog

---

# 23. Toast

Selain notification, buat toast kecil.

```
iOS.Toast("Copied to clipboard")

```

---

# 24. Context Menu

```
iOS.CreateContextMenu(Button, {
    {
        Title = "Copy",
        Icon = "copy",
        Callback = function() end
    },

    {
        Title = "Delete",
        Icon = "trash",
        Type = "Danger",
        Callback = function() end
    }
})

```

---

# 25. Search System

Window harus mempunyai global component search.

User dapat mencari:

```
Auto Farm
WalkSpeed
ESP
Config
Teleport

```

Search result langsung membawa user ke Tab dan Section terkait.

Tambahkan:

```
iOS.Search(Window, "WalkSpeed")

```

---

# 26. Command Palette

Tambahkan command palette ala Spotlight.

Dibuka melalui:

```
Ctrl + K

```

atau API:

```
iOS.OpenCommandPalette(Window)

```

Bisa mencari:

- tabs
- settings
- actions
- commands
- themes

Contoh custom command:

```
iOS.AddCommand(Window, {
    Name = "Unload UI",
    Description = "Destroy the interface",

    Callback = function()
        iOS.Destroy()
    end
})

```

---

# 27. Mobile Support

Library wajib benar-benar usable di HP.

Support:

- touch sliders
- touch dropdown
- touch drag
- safe area
- virtual keyboard
- responsive layout

Buat floating mobile button:

```
◉

```

Tap:

```
show/hide UI

```

Long press:

```
drag button

```

Configuration:

```
MobileButton = {
    Enabled = true,
    Icon = "...",
    Size = 48
}

```

---

# 28. Config System

Sediakan config manager.

Untuk executor yang mendukung file API:

```
iOS.SaveConfig("default")
iOS.LoadConfig("default")
iOS.DeleteConfig("default")

```

Folder:

```
iOSx/
└── configs/
    └── default.json

```

Config menggunakan `HttpService:JSONEncode()`.

Untuk environment tanpa filesystem, buat memory configuration fallback.

Elements yang memiliki:

```
Flag = "AutoFarm"

```

harus otomatis tersimpan.

Contoh:

```
iOS.AddToggle(Home, {
    Title = "Auto Farm",
    Flag = "AutoFarm",
    Default = false
})

```

API:

```
iOS.GetFlag("AutoFarm")
iOS.SetFlag("AutoFarm", true)

```

---

# 29. Auto Save

Support:

```
iOS.EnableAutoSave({
    Config = "default",
    Interval = 10
})

```

Jangan spam `writefile`.

Gunakan debounce.

---

# 30. Profile System

Tambahkan profile card:

```
iOS.SetProfile(Window, {
    Name = "Rin",
    Description = "Premium User",
    Image = "..."
})

```

Dapat ditampilkan di sidebar.

---

# 31. Icon System

Buat built-in icon system.

Gunakan icon registry:

```
iOS.GetIcon("home")

```

Icon names:

```
home
settings
user
search
menu
close
plus
minus
check
x
warning
info
play
pause
trash
copy
save
folder
download
upload
chevron-right
chevron-left
chevron-down
eye
eye-off
lock
unlock
bell
palette
code
terminal
gamepad
wifi
server
cpu
database

```

Boleh menggunakan Roblox asset IDs atau internal vector/icon implementation.

---

# 32. Tooltip

```
iOS.SetTooltip(Element, "This enables automatic farming.")

```

Tooltip harus muncul setelah hover delay.

Pada mobile gunakan long press.

---

# 33. Loading / Skeleton

Tambahkan:

```
iOS.SetLoading(Element, true)

```

dan skeleton cards.

Loading spinner harus animated.

---

# 34. Element Dependencies

Element dapat bergantung pada element lain.

Contoh:

```
local Toggle = iOS.AddToggle(Home, {
    Title = "Enable ESP"
})

local Color = iOS.AddColorPicker(Home, {
    Title = "ESP Color"
})

iOS.SetDependency(Color, function()
    return iOS.GetValue(Toggle) == true
end)

```

Ketika dependency false:

- disable
  atau
- hide

sesuai configuration.

---

# 35. Dynamic UI

Semua element harus bisa:

```
iOS.SetTitle(Element, "New title")
iOS.SetDescription(Element, "...")
iOS.SetVisible(Element, false)
iOS.SetDisabled(Element, true)

iOS.DestroyElement(Element)

```

Tidak boleh perlu membuat ulang tab.

---

# 36. State Manager

Gunakan centralized state.

Contoh internal:

```
State.Flags = {}
State.Windows = {}
State.Elements = {}
State.Themes = {}

```

Flag callbacks hanya berjalan ketika value benar-benar berubah.

---

# 37. Animation Engine

Jangan membuat tween berulang secara sembarangan.

Buat helper:

```
Tween(Object, Duration, Properties, Style, Direction)

```

Tambahkan animation presets:

```
Fast
Normal
Slow
Spring
Bounce
Fade
Slide
Scale

```

Tween sebelumnya harus dapat dibatalkan sehingga spam klik tidak membuat animasi rusak.

---

# 38. Ripple

Buttons boleh mempunyai optional subtle iOS-inspired touch feedback.

Jangan gunakan ripple Material Design yang terlalu mencolok.

Berikan:

```
Feedback = true

```

---

# 39. Drag Manager

Buat reusable Drag Manager yang support:

```
MouseButton1
Touch

```

Jangan membuat event listener berlebihan untuk setiap frame.

---

# 40. Connection Cleaner

Library wajib mempunyai connection management.

Ketika element/window dihapus:

- disconnect events
- destroy temporary Instances
- cancel tweens
- clear references

Buat Maid/Janitor sederhana tanpa dependency eksternal.

Library tidak boleh menghasilkan memory leak.

---

# 41. Responsive Layout Engine

Gunakan breakpoint.

Contoh:

```
Desktop >= 700px
Tablet >= 500px
Mobile < 500px

```

Pada layar kecil:

- sidebar menjadi drawer
- descriptions bisa diperkecil
- modal mengambil sebagian besar layar
- window mengikuti safe bounds

---

# 42. Acrylic / Blur

Implementasikan optional acrylic effect.

Jika blur/background technique tidak didukung environment, gunakan fallback transparansi tanpa error.

Configuration:

```
Acrylic = true
Blur = true
Transparency = 0.15

```

---

# 43. Navigation History

Tambahkan:

```
iOS.GoBack(Window)
iOS.GoForward(Window)

```

Menyimpan history tab sebelumnya.

---

# 44. Breadcrumb

Optional breadcrumb:

```
Settings > Visual > ESP

```

---

# 45. Element Groups

Support group seperti iOS Settings:

```
╭────────────────────────────╮
│ Wi-Fi                 >    │
├────────────────────────────┤
│ Bluetooth             >    │
├────────────────────────────┤
│ Mobile Data           >    │
╰────────────────────────────╯

```

API:

```
local Group = iOS.AddGroup(Home)

iOS.AddToggle(Group, {...})
iOS.AddDropdown(Group, {...})

```

---

# 46. Navigation Item

Tambahkan element:

```
iOS.AddNavigation(Home, {
    Title = "Advanced Settings",
    Description = "Configure advanced options",
    Icon = "settings",

    Callback = function()
    end
})

```

Dengan chevron khas iOS.

---

# 47. Segmented Control

```
iOS.AddSegmentedControl(Home, {
    Values = {
        "Low",
        "Medium",
        "High"
    },

    Default = "Medium",

    Callback = function(Value)
    end
})

```

Visual seperti segmented picker iOS.

---

# 48. Stepper

```
iOS.AddStepper(Home, {
    Title = "Amount",

    Default = 1,
    Min = 0,
    Max = 100,

    Step = 1
})

```

Dengan tombol:

```
−  1  +

```

---

# 49. Radio Group

```
iOS.AddRadioGroup(Home, {
    Title = "Mode",

    Values = {
        "Legit",
        "Normal",
        "Aggressive"
    },

    Default = "Normal"
})

```

---

# 50. Checkbox

Selain toggle:

```
iOS.AddCheckbox(...)

```

---

# 51. Date / Time Picker

Buat:

```
iOS.AddDatePicker(...)
iOS.AddTimePicker(...)

```

dengan wheel-like picker jika memungkinkan.

---

# 52. List Element

```
iOS.AddList(Home, {
    Items = {...}
})

```

Support dynamic add/remove.

---

# 53. Table Element

Tambahkan simple data table:

```
iOS.AddTable(Home, {
    Columns = {
        "Player",
        "Distance",
        "Status"
    }
})

```

Tidak perlu kompleks seperti spreadsheet.

---

# 54. Code Block

```
iOS.AddCode(Home, {
    Language = "lua",
    Content = [[
        print("Hello")
    ]]
})

```

Support:

- copy button
- horizontal scrolling
- line numbers opsional

---

# 55. Console

Tambahkan console mini:

```
local Console = iOS.AddConsole(Home, {
    MaxLines = 100
})

iOS.ConsolePrint(Console, "Loaded!")
iOS.ConsoleWarn(Console, "Warning!")
iOS.ConsoleError(Console, "Error!")
iOS.ClearConsole(Console)

```

---

# 56. Changelog

Built-in changelog component.

```
iOS.AddChangelog(Home, {
    Version = "1.2.0",

    Changes = {
        "Added mobile layout",
        "Improved dropdown",
        "Fixed config"
    }
})

```

---

# 57. Information Card

```
iOS.AddCard(Home, {
    Title = "Server",
    Description = "Singapore #42",
    Icon = "server"
})

```

---

# 58. Statistics Card

```
iOS.AddStat(Home, {
    Title = "Players",
    Value = "12/20",
    Icon = "user"
})

```

Tambahkan optional animated count.

---

# 59. Banner

```
iOS.AddBanner(Home, {
    Title = "New Update",
    Content = "Version 1.2 has been released.",
    Type = "Info"
})

```

---

# 60. Modal Sheet

Buat bottom sheet seperti iOS.

```
iOS.OpenSheet({
    Title = "Options",
    Height = 300
})

```

Mobile harus terasa natural.

---

# 61. Action Sheet

```
iOS.ActionSheet({
    Title = "Select Action",

    Actions = {
        "Save",
        "Share",
        "Delete"
    }
})

```

---

# 62. Popover

Untuk desktop/tablet:

```
iOS.Popover(Element, {
    ...
})

```

Popover harus menyesuaikan posisi agar tidak keluar viewport.

---

# 63. Badge

```
iOS.SetBadge(Element, "3")

```

atau:

```
iOS.AddBadge(...)

```

---

# 64. Avatar

```
iOS.AddAvatar(Home, {
    UserId = 1,
    Size = 48
})

```

Gunakan `Players:GetUserThumbnailAsync()` jika tersedia.

---

# 65. Image Element

```
iOS.AddImage(Home, {
    Image = "rbxassetid://...",
    Height = 180,

    CornerRadius = 16
})

```

---

# 66. Clipboard Compatibility

```
iOS.Copy("Hello")

```

Jika executor mempunyai `setclipboard`, gunakan itu.

Jika tidak tersedia:

- return false
- notification optional
- jangan error

---

# 67. HTTP Helper

Buat optional compatibility wrapper:

```
iOS.Request({
    Url = "...",
    Method = "GET"
})

```

Prioritas:

```
request
http_request
syn.request
HttpService

```

Hanya gunakan metode yang memang tersedia dan sesuai environment.

---

# 68. Performance

Target:

- idle CPU sangat rendah
- minim RenderStepped
- event-driven architecture
- tidak ada infinite loop tanpa kebutuhan
- tidak membuat 1 RenderStepped per component
- reuse tween helpers
- reuse input manager

Scrolling besar harus tetap lancar.

---

# 69. Virtualized Dropdown

Untuk list besar, misalnya 1000 item, jangan membuat seluruh UI sekaligus jika tidak diperlukan.

Implementasikan lightweight virtualization atau pagination.

---

# 70. ZIndex Manager

Centralized layering:

```
Base UI
Sidebar
Dropdown
Popover
Context Menu
Sheet
Modal
Notification
Tooltip

```

Tidak boleh ada dropdown muncul di belakang window.

---

# 71. Error Handling

Callbacks user harus dibungkus:

```
local Success, Error = pcall(Callback, Value)

```

Jika callback error:

- UI tidak crash
- tampilkan warning di console
- optional developer notification

---

# 72. Debug Mode

```
iOS.SetDebug(true)

```

Debug information:

- created components
- destroyed components
- connections
- config status
- environment
- execution errors

---

# 73. API Version

Library menyediakan:

```
iOS.Version
iOS.Build
iOS.API_VERSION

```

Contoh:

```
print(iOS.Version)

```

---

# 74. Initialization

Library harus bisa langsung digunakan setelah:

```
local iOS = loadstring(game:HttpGet("https://example.com/iosx.lua"))()

```

Module harus mengembalikan satu table:

```
return iOS

```

---

# 75. Duplicate Execution Protection

Jika script dijalankan dua kali:

```
iOSx existing instance detected

```

Library harus bisa:

- reuse
  atau
- destroy instance sebelumnya

Configuration:

```
AllowMultipleWindows = true
ReplaceExisting = false

```

---

# 76. Global Destroy

```
iOS.Destroy()

```

Harus:

- destroy seluruh UI
- disconnect seluruh connections
- cancel animations
- remove blur
- clear tables
- reset globals

Tanpa meninggalkan GUI atau connections.

---

# 77. Key System Component

Sediakan komponen UI key system generik:

```
iOS.CreateKeyDialog({
    Title = "Authentication",

    Placeholder = "Enter key...",

    Validate = function(Key)
        return Key == "example"
    end,

    OnSuccess = function()
    end
})

```

Library hanya menyediakan UI + callback validator.

Jangan hardcode sistem lisensi tertentu.

---

# 78. Watermark

```
iOS.CreateWatermark({
    Text = "iOSx | 60 FPS | 42ms"
})

```

Support dynamic:

```
iOS.SetWatermarkText(...)

```

---

# 79. Floating Button

```
iOS.CreateFloatingButton({
    Icon = "menu",

    Callback = function()
        iOS.ToggleWindow(Window)
    end
})

```

Draggable dan mobile friendly.

---

# 80. Hotkey Manager

Centralized hotkey system.

Contoh:

```
iOS.Bind("ToggleUI", Enum.KeyCode.RightShift, function()
end)

iOS.Unbind("ToggleUI")

```

Hindari conflict dengan `gameProcessedEvent`.

---

# 81. Callback API

Setiap component sebaiknya mempunyai callback events standar:

```
OnChanged
OnClicked
OnOpened
OnClosed
OnFocus
OnBlur

```

Tetapi jangan paksa semuanya jika tidak relevan.

---

# 82. Handles, Bukan Object OOP

Walaupun library non-OOP, fungsi creation boleh mengembalikan **handle table** sederhana:

```
local Toggle = iOS.AddToggle(...)

```

Handle hanya menyimpan identifier/internal references.

Contoh:

```
Toggle = {
    Id = "...",
    Type = "Toggle"
}

```

User tetap mengontrol melalui:

```
iOS.SetValue(Toggle, true)

```

bukan:

```
Toggle:SetValue(true)

```

Ini merupakan aturan penting.

---

# 83. Jangan Gunakan Metatable sebagai API Publik

Internal metatable masih boleh digunakan jika benar-benar diperlukan.

Namun API publik harus functional/non-OOP.

Tidak boleh mengharuskan:

```
Window:AddTab()
Tab:AddButton()
Toggle:SetValue()

```

Gunakan:

```
iOS.CreateTab(Window, ...)
iOS.AddButton(Tab, ...)
iOS.SetValue(Toggle, ...)

```

---

# 84. API Consistency

Semua functions harus konsisten.

Contoh:

```
CreateWindow
CreateTab

AddButton
AddToggle
AddSlider
AddInput
AddDropdown

SetValue
GetValue

SetVisible
SetDisabled

SetTitle
SetDescription

DestroyElement

```

Jangan membuat nama campuran acak.

---

# 85. Fluent Builder Opsional

Boleh menyediakan helper builder sebagai feature tambahan, tetapi bukan default.

Contoh:

```
iOS.Build({
    Window = {...},

    Tabs = {
        {
            Name = "Home",

            Elements = {
                {
                    Type = "Toggle",
                    Title = "Example"
                }
            }
        }
    }
})

```

Dengan begitu seluruh UI dapat dibuat dari satu table declarative.

---

# 86. Declarative UI Schema

Support:

```
local UI = {
    Window = {
        Title = "Example"
    },

    Tabs = {
        {
            Name = "Main",

            Sections = {
                {
                    Name = "Player",

                    Elements = {
                        {
                            Type = "Toggle",
                            Title = "Enabled",
                            Flag = "Enabled"
                        },

                        {
                            Type = "Slider",
                            Title = "Speed",
                            Min = 0,
                            Max = 100
                        }
                    }
                }
            }
        }
    }
}

iOS.Build(UI)

```

---

# 87. Documentation Generator

Tambahkan internal registry API sehingga developer dapat melakukan:

```
iOS.GetComponents()

```

dan mendapatkan:

```
{
    "Button",
    "Toggle",
    "Slider",
    ...
}

```

Tambahkan:

```
iOS.GetComponentInfo("Slider")

```

---

# 88. Accessibility

Support:

- scalable UI
- high contrast theme
- reduced animations

API:

```
iOS.SetReducedMotion(true)
iOS.SetUIScale(1.1)

```

---

# 89. Localization

Siapkan architecture untuk localization.

```
iOS.SetLanguage("en")

```

Custom dictionary:

```
iOS.AddLocale("id", {
    Search = "Cari",
    Cancel = "Batal",
    Confirm = "Konfirmasi"
})

```

Tidak perlu menerjemahkan semua element secara otomatis, cukup buat engine-nya.

---

# 90. Custom Components

Developer dapat mendaftarkan komponen.

```
iOS.RegisterComponent("CustomCard", function(Context, Options)
    ...
end)

```

Kemudian:

```
iOS.AddCustom(Home, "CustomCard", {...})

```

---

# 91. Lifecycle Hooks

Support:

```
iOS.On("Ready", function()
end)

iOS.On("ThemeChanged", function(Theme)
end)

iOS.On("Destroy", function()
end)

```

Implementasikan Signal/EventEmitter ringan.

---

# 92. Example Showcase

Setelah library selesai, buat file example lengkap yang memperlihatkan sebanyak mungkin features.

Contoh:

```
local iOS = loadstring(game:HttpGet("RAW_URL"))()

local Window = iOS.CreateWindow({
    Title = "iOSx",
    Subtitle = "UI Library Showcase",
    Theme = "Dark",
    Acrylic = true,
    Search = true
})

local Home = iOS.CreateTab(Window, {
    Name = "Home",
    Icon = "home"
})

local Player = iOS.CreateTab(Window, {
    Name = "Player",
    Icon = "user"
})

local Settings = iOS.CreateTab(Window, {
    Name = "Settings",
    Icon = "settings"
})

iOS.AddParagraph(Home, {
    Title = "Welcome",
    Content = "This interface demonstrates the iOSx UI Library."
})

iOS.AddButton(Home, {
    Title = "Notification",
    Callback = function()
        iOS.Notify({
            Title = "Hello",
            Content = "Notification works!",
            Type = "Success"
        })
    end
})

local Enabled = iOS.AddToggle(Player, {
    Title = "Enabled",
    Flag = "Enabled",
    Default = false
})

local Speed = iOS.AddSlider(Player, {
    Title = "Speed",
    Flag = "Speed",
    Min = 0,
    Max = 100,
    Default = 16
})

local Mode = iOS.AddDropdown(Player, {
    Title = "Mode",
    Values = {
        "Normal",
        "Fast",
        "Extreme"
    },
    Default = "Normal"
})

iOS.AddColorPicker(Settings, {
    Title = "Accent",
    Default = Color3.fromRGB(0, 122, 255),
    Callback = function(Color)
        iOS.SetAccent(Color)
    end
})

iOS.AddDropdown(Settings, {
    Title = "Theme",
    Values = {
        "Light",
        "Dark",
        "Midnight",
        "OLED"
    },

    Default = "Dark",

    Callback = function(Value)
        iOS.SetTheme(Value)
    end
})

iOS.AddButton(Settings, {
    Title = "Save Config",

    Callback = function()
        iOS.SaveConfig("default")
    end
})

iOS.AddButton(Settings, {
    Title = "Unload",

    Type = "Danger",

    Callback = function()
        iOS.Destroy()
    end
})

```

---

# 93. Coding Standard

Gunakan:

```
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

```

Cache services.

Hindari:

- global variables berlebihan
- event connections tanpa cleanup
- polling loop
- duplicate code
- hardcoded absolute position yang merusak mobile
- deprecated APIs
- blocking operations pada UI thread

Gunakan camel/Pascal naming secara konsisten.

---

# 94. File Output

Jika project dibuat multi-file, hasilkan:

```
iosx-library/
├── src/
│   ├── init.lua
│   ├── core/
│   ├── components/
│   ├── services/
│   └── utils/
│
├── dist/
│   └── iosx.lua
│
├── examples/
│   ├── showcase.lua
│   ├── basic.lua
│   └── config.lua
│
├── docs/
│   ├── getting-started.md
│   ├── elements.md
│   ├── themes.md
│   └── api.md
│
├── README.md
└── LICENSE

```

`dist/iosx.lua` harus standalone sehingga bisa langsung digunakan executor dengan `loadstring`.

---

# 95. Hasil Akhir

Jangan hanya membuat mockup UI.

Yang diminta adalah library yang benar-benar functional.

Prioritaskan urutan implementasi:

1. Core architecture
2. Environment compatibility
3. Window
4. Theme
5. Tabs
6. Sections
7. Basic elements
8. Dropdown/modal layering
9. Config
10. Notifications
11. Mobile responsiveness
12. Advanced elements
13. Cleanup system
14. Documentation
15. Showcase

Pastikan tidak ada function kosong seperti:

```
function iOS.AddSlider()
    -- TODO
end

```

atau placeholder pseudo-code.

Semua feature utama harus memiliki implementasi nyata.

Jika output terlalu panjang, kerjakan secara modular tetapi pertahankan API yang sama.

Target akhirnya adalah sebuah **WindUI-class feature-rich Roblox UI Library dengan desain iOS/iPadOS**, tetapi mempunyai identitas desain sendiri, ringan, modern, executor-friendly, Studio-compatible, responsive, modular, dan terutama menggunakan **functional/non-OOP public API**.
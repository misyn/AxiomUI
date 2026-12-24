# Axiom UI — 1.0.0

Original, client-side Roblox Luau UI framework. Axiom uses a modern graphite workspace, lavender accent, responsive navigation, native Roblox widgets, and an extensible, dependency-free source architecture.

This is an original project, not a port or replica of any reference menu. It is a UI framework: it does not include gameplay modifications, remote interception, injection, anti-cheat avoidance, account services, or hidden network requests.

## Quick start

### Run the showcase

Execute **dist/AxiomUI-Demo.luau** as a complete client script; it creates a live demonstration with controls, mock data, a command palette, profile manager, and settings. It returns the session object if your host captures return values. Nothing external is fetched.

### Load the library

When using a local executor that explicitly offers file reading and a compiler, put `AxiomUI.luau` in its workspace and run:

```lua
local Axiom = loadstring(readfile("AxiomUI.luau"))()
local ui = Axiom.new({ Namespace = "MyProject", Theme = "Graphite" })
local window = ui:Window({ Name = "My Project" })
local tab = window:Tab("Main")
local group = tab:Section("Preferences")

group:Toggle({
    Name = "Enabled",
    Flag = "settings.enabled",
    Default = true,
    Callback = function(value, source)
        print(value, source)
    end,
})

group:Slider({
    Name = "Intensity",
    Flag = "settings.intensity",
    Min = 0, Max = 100, Step = 5, Default = 50,
})

ui:MountSettings(window)
```

If you do not have `readfile`, the standalone demo requires neither file APIs nor network access. For an authorized environment that supports ModuleScripts, paste the library into a ModuleScript named AxiomUI and `require` it from a LocalScript:

```lua
local Axiom = require(game:GetService("ReplicatedStorage"):WaitForChild("AxiomUI"))
local ui = Axiom.new({ Namespace = "MyProject" })
```

The default parent is LocalPlayer.PlayerGui. You can pass your own authorized parent via `Parent`. File persistence is optional; the UI otherwise uses normal Roblox client APIs.

### Loader

`loaders/Loader.luau` supplies a callable factory for local source, local files, or a trusted release URL. See [deployment](docs/DEPLOYMENT.md). The library and demo are fully offline; the loader only fetches when explicitly told to do so.

## Controls and systems

| System | Available functionality |
|---|---|
| Window | Multiple windows, focus ordering, drag, resize, center, minimize, show/hide, responsive navigation |
| Navigation | Tabs, subtabs, two-column sections, collapse, scroll; compact mobile layout |
| Interactive controls | Toggle, slider, range, number input, segmented selection, searchable dropdown, multiselect, textbox, keybind, HSV/hex color picker, button |
| Display controls | Label, paragraph, separator, progress, chart, table, image, custom components |
| Interface services | Command search, confirmation dialog, bounded timed notifications, tooltip, draggable FPS/clock watermark |
| State | Unique flags, default values, validated writes, subscriptions, batched changes, conditional visibility, silent updates, snapshots and reset |
| Themes | Graphite, Linen, Ocean, Ember; live color-token changes; reduced motion |
| Profiles | Memory or optional local filesystem, save/load/list/delete, JSON export/import, version migration, debounced autosave |
| Input | Mouse, touch, desktop shortcut, controller chord, native selectable GUI elements |
| Extensions | Registered custom component builders with scoped cleanup |
| Lifecycle | Window/control destruction, session unload, centralized pointer routing and key dispatch |

The included settings tab exercises themes, accent, reduced motion, menu key, window sizing, watermark, profile operations and JSON exchange, and runtime diagnostics.

Read [API](docs/API.md), [architecture](docs/ARCHITECTURE.md), [deployment](docs/DEPLOYMENT.md), and [testing](docs/TESTING.md).

## Build

Python 3 (standard library only):

```sh
python3 tools/build.py
```

The build wraps each original source module in a private factory; there are no remote dependencies or package managers. It emits `dist/AxiomUI.luau` (library return value) and `dist/AxiomUI-Demo.luau` (self-contained interactive showcase).

Run the portable headless test harness with a Lua 5.3+ interpreter:

```sh
lua tests/contracts.lua .
# or texlua tests/contracts.lua .
```

**Validation status:** syntax parsed and headless contract assertions passed at packaging time. Real Roblox rendering, input behavior, and individual executor variants require live testing. No claim of universal executor compatibility is made.

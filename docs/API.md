# Public API reference

All methods use colon syntax unless noted. Options shown are optional except where explicitly required. Controls return handles. Callbacks run protected via pcall; callback exceptions log rather than stopping the entire UI. Callbacks should stay fast and not yield when ordering matters.

## Library and session

`Axiom.Version`, `Axiom.ThemePresets`.

```lua
local ui = Axiom.new({
    Namespace = "MyGame", -- persistent folder namespace, defaults to PlaceId
    Parent = nil, -- defaults to LocalPlayer.PlayerGui
    ScreenName = "AxiomUI",
    Theme = "Graphite",
    Tokens = { Accent = Color3.fromRGB(166,151,255) },
    ToggleKey = Enum.KeyCode.RightAlt,
    MobileButton = false, -- automatically shown on touch-capable devices
    ReduceMotion = false,
    DisplayOrder = 50,
    FileAdapter = nil,
    Config = { Version = 1, Delay = 0.5, Migrate = nil },
})
```

| Method | Behavior |
|---|---|
| ui:Window(options) / CreateWindow | Create window |
| ui:Toggle() | Toggle focused window; dismiss open modal first |
| ui:SetVisible(bool) | Show/hide all windows |
| ui:SetToggleKey(KeyCode/string) | Change menu shortcut |
| ui:SetTheme(name) | Apply named preset |
| ui:PatchTheme(tokens) | Update token colors after validation |
| ui:SetReduceMotion(bool) | Disable animations made after this setting |
| ui:GetFlag(flag) | Read defensive copy |
| ui:SetFlag(flag,value,silent?) | Normalize and update |
| ui:ApplyFlags(map,silent?) | Validate registered flags before batch commit |
| ui:Snapshot() | Copy current state |
| ui:Reset(silent?) | Reset all registered values |
| ui:Notify(options) | Create a toast; returns Close() handle |
| ui:Confirm(options) | Confirm/cancel modal |
| ui:OpenSearch(window?) | Search all or specified window |
| ui:CloseModal() | Dismiss modal |
| ui:Watermark(options) | Draggable FPS/clock display |
| ui:MountSettings(window,options?) | Built-in settings tab with profiles and diagnostics |
| ui:RegisterComponent(name,builder) | Register scoped custom control type |
| ui:MountComponent(section,name,options?) | Instantiate registered builder |
| ui:GetDiagnostics() | Version, capability flags, windows, controls, flags, animations |
| ui:Destroy() / Unload | Final autosave, dismiss overlays, disconnect, destroy instances |

`ui.Flags.someFlag` is a read/write proxy, not a raw table. Use ui:Snapshot() for iteration. `ui.Store.Changed:Connect(function(flag,value,previous,source,silent) ... end)` observes each change; `ui.Store.BatchChanged` receives an array of committed records, source, silent. Both return disconnectable connections. `ui.Destroyed` is emitted during unload.

Source values are `user`, `api`, `init`, `reset`, `profile`, or lower-level caller supplied strings. Silent writes still notify rendering, signals, and dependencies, but suppress control Callback. No callback is fired for identical normalized values. `FireOnInit=true` opts into initial callback.

## Window hierarchy

```lua
local w = ui:Window({Name="Axiom", Subtitle="Project", Width=840, Height=540, Status="Ready"})
local tab = w:Tab({Name="Main"})
local page = tab:Subtab("General")
local a = page:Section({Name="Left panel",Column="Left"})
local b = page:Section({Name="Right panel",Column="Right",Collapsed=false})
```

Tab:Section shortcuts through a General subtab. AddTab, AddSubtab, AddSection, AddGroup aliases exist. On narrow windows, right panels are stacked below left panels. Window methods: Focus(), Toggle(), SetVisible(bool), Minimize(bool), Center(), SetSize(width,height), SetTitle(text), SetStatus(text), Destroy(). Tabs and pages expose Select(), Destroy(). Section supports SetCollapsed(bool), SetVisible(bool), Destroy().

## Shared control options and handle

- Name: row label.
- Flag: unique string; explicitly named flags persist by default. Omitted flags are generated and are session-only.
- Default: typed initial value.
- Callback(value,source,previous): validated value changes. Buttons use Callback(control).
- Description / Tooltip: hover explanation; no touch-only tooltip.
- Persistent=false: exclude named flag from profiles.
- Enabled=false or Visible=false: initial state.
- FireOnInit=true: initial callback.

Value control handles: `Get()`, `Set(value,silent?)`, `SetName(text)`, `SetEnabled(bool)`, `SetVisible(bool)`, `DependsOn(flags,predicate)`, `Destroy()`, `Changed:Connect(function(value,previous,source) ... end)`. Dependencies govern visibility separately from manual visibility. Set() remains available for programmatic changes to disabled controls.

### Toggle
```lua
local enabled = a:Toggle({Name="Enabled",Flag="enabled",Default=true})
```

### Slider / Range / NumberInput
```lua
local s = a:Slider({Name="Level",Flag="level",Min=0,Max=1,Step=0.05,Default=0.5,Decimals=2,Suffix="%"})
local r = a:Range({Name="Bounds",Flag="range",Min=0,Max=100,Default={20,80},Step=1})
local n = a:NumberInput({Name="Count",Flag="count",Min=1,Max=25,Default=5,Step=1})
s:DependsOn("enabled",function(v) return v end)
```
Range uses sorted two-element arrays. Slider clamps and snaps to step relative to Min, with exact endpoints. Suffix is display-only (a value of 0.5 with "%" suffix renders 0.5%, not 50%). Range slider selects nearest handle on pointer press. Controller step buttons adjust lower and upper endpoints outward; NumberInput has explicit +/- buttons.

### Dropdown / Segmented
```lua
local d = a:Dropdown({Name="Style",Flag="style",Values={"A","B","C"},Default="B"})
local m = a:Dropdown({Name="Layers",Flag="layers",Values={"Grid","Text","Icons"},Multi=true,MaxSelected=2,Default={"Grid"}})
d:Refresh({"B","D"})
local layout = a:Segmented({Name="Layout",Values={"Compact","Normal","Wide"},Default="Normal"})
```
Options are unique strings or finite numbers. Single dropdowns normalize missing choices to first item (or empty string for none); multi rejects unlisted items by filtering, deduplicates in option order, and enforces MaxSelected. Segmented allows 1–8 choices, rejects invalid values.

### Textbox
```lua
a:Textbox({Name="Label",Flag="label",Default="Project",MaxLength=32,Placeholder="Name",Validate=function(v) return #v>0 end})
a:Textbox({Name="Notes",Multiline=true,Default=""})
```
Commit on focus loss, invalid user text reverts with toast; MaxLength counts bytes, so avoid byte limits for arbitrary multibyte text if preserving every character is essential.

### Keybind
```lua
a:Keybind({
  Name="Action", Flag="hotkey", Default=Enum.KeyCode.Q,
  Mode="Action", -- Action / Toggle / Hold
  Callback=function(key) print("New assignment",key) end,
  OnTrigger=function(active,key) print(active,key) end,
})
```
Click the key display and then press a supported key or controller button; Escape clears it. Bind callbacks receive the new assigned KeyCode; OnTrigger receives active state. Duplicate bindings intentionally fan out; avoid conflicts with the menu shortcut. Typing in text fields and processed game input normally suppresses shortcuts.

### ColorPicker
```lua
local color=a:ColorPicker({Name="Accent",Flag="accent",Default="#A697FF"})
color:Set(Color3.fromRGB(25,100,200))
```
HSV sliders and hexadecimal input. No alpha channel. Color3 is serialized by profile codec.

### Buttons, content, progress
```lua
a:Button({Name="Continue",Confirm="Proceed?",Callback=function() print("Approved") end})
a:Label({Text="Label"})
a:Paragraph({Name="Information",Text="Details and instructions"})
a:Separator()
local p=a:Progress({Name="Progress",Default=0.4})
p:Set(0.7)
local c=a:Chart({Name="History",Default={3,5,4,6},MaxPoints=32,Min=0,Max=10})
c:Push(7)
local grid=a:Table({Name="Data",Columns={"Name","Status"},Default={{"Item","Ready"}},OnSelect=function(row,i) print(i,row[1]) end})
grid:Set({{"New","Ready"}})
a:Image({Name="Preview",Asset="rbxassetid://YOUR_AUTHORIZED_ASSET_ID",Height=128})
```
Charts use pooled bars, 2–128 points. Tables rebuild up to 500 rows; use pagination externally for larger datasets. Display controls are not profile flags.

### Custom components
```lua
ui:RegisterComponent("Badge",function(root,scope,session,o)
  local label=scope:Give(Instance.new("TextLabel"))
  label.Parent=root
  label.Size=UDim2.fromScale(1,1)
  label.Text=o.Text
  label.BackgroundTransparency=1
  session.Theme:Bind(label,"TextColor3","Accent",scope)
end)
ui:MountComponent(a,"Badge",{Text="Ready",Height=40})
```
To build without registering, call section:Custom({Name="Custom",Height=64,Build=function(root,scope,session) ... end}). Scope methods: Give(instance/connection/function/Destroyable), Connect(signal,callback), Child(), Remove(item), Destroy(). Remove detaches ownership without disposing. Register every owned resource immediately.

## Overlays

```lua
local toast=ui:Notify({Title="Done",Message="Saved settings.",Kind="Success",Duration=4})
-- Kind Success, Danger, Warning; default uses Accent. Duration <=0 stays until closed.
ui:Confirm({Title="Reset",Message="Reset options?",Action="Reset",Callback=function() ui:Reset() end})
local mark=ui:Watermark({Name="MY PROJECT",Position=UDim2.fromOffset(10,10)})
mark:SetVisible(false)
mark:SetName("NEW PROJECT")
mark:Destroy()
```

## Theme tokens

Canvas, Surface, Raised, Hover, Border, Text, Muted, Accent, OnAccent, Success, Danger, Warning. All are Color3. Use compatible contrasting Accent/OnAccent when changing palettes. Theme presets: Graphite, Linen, Ocean, Ember.

## Profiles

```lua
local ok, result=ui.Config:Save("Default")
local ok2, changed=ui.Config:Load("Default")
local list=ui.Config:List()
ui.Config:AutoSave("Default")
ui.Config:AutoSave(nil)
local json=ui.Config:Export()
local ok3, result3=ui.Config:Import(json)
ui.Config:Delete("Default")
```

Names use 1–64 ASCII letters, digits, underscore, hyphen. Save/load/import/delete return (ok,result/error); export may throw if encoding fails. Loading affects registered persistent flags only, ignores absent/unknown flags, and never executes profile contents. A failed value normalization prevents all writes. Load before selecting an autosave target when switching profiles; autosave remains pinned to the chosen name.

The file adapter is optional and passed through Axiom.new:
```lua
FileAdapter={
    read=function(path) ... end,
    write=function(path,contents) ... end,
    exists=function(path) ... end,
    mkdir=function(path) ... end,
    list=function(path) ... end, -- optional
    delete=function(path) ... end, -- optional
}
```
An adapter function should throw on I/O failure. Without list/delete functions, discovery/deletion may be limited. Disk writes are not inherently atomic; backup important JSON files.

Schema: {format="axiom.profile",version=1,flags={...}}. To migrate, provide Config.Migrate(payload,targetVersion) returning validated migrated payload with target version. Metadata is not executable.

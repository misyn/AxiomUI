local Scope=import("Scope")
local U=import("Util")
local Signal=import("Signal")
local Store=import("Store")
local Runtime=import("Runtime")
local Theme=import("Theme")
local Input=import("Input")
local Config=import("Config")
local UI=import("UI")
local Window=import("Window")
local Overlays=import("Overlays")
local Settings=import("Settings")
local E=Enum
local Axiom={Version="1.0.0",ThemePresets=U.copy(Theme.Presets)}
local Session={}
Session.__index=Session
local function key(v)
    if type(v)=="string" then v=E.KeyCode[v] end
    assert(typeof(v)=="EnumItem" and v.EnumType==E.KeyCode,"Expected KeyCode")
    return v
end
function Axiom.new(o)
    o=o or {}
    local runtime=Runtime.new(o)
    local self=setmetatable({Version=Axiom.Version,Runtime=runtime,Scope=Scope.new(),Windows={},Index={},Controls={},Counter=0,
        Dead=false,ReduceMotion=o.ReduceMotion==true,Animations={},AnimationOwners=setmetatable({},{__mode="k"}),Components={},Destroyed=Signal.new(),MenuKey=key(o.ToggleKey or E.KeyCode.RightAlt)},Session)
    self.Store=Store.new(); self.Theme=Theme.new(o.Theme,o.Tokens)
    self.Scope:Give(self.Store); self.Scope:Give(self.Theme)
    self.Flags=setmetatable({},{
        __index=function(_,k) return self.Store:Get(k) end,
        __newindex=function(_,k,v) self.Store:Set(k,v) end
    })
    self.Screen=UI.new(self,self.Scope,"ScreenGui",{Name=o.ScreenName or "AxiomUI",Parent=runtime.Parent,ResetOnSpawn=false,
        ZIndexBehavior=E.ZIndexBehavior.Sibling,DisplayOrder=o.DisplayOrder or 50,IgnoreGuiInset=false})
    self.Root=UI.frame(self,self.Scope,self.Screen,{Size=UDim2.fromScale(1,1)})
    self.Input=Input.new(runtime,self.Scope)
    Overlays.setup(self)
    self.Config=Config.new(self,o.Namespace or tostring(game.PlaceId),o.Config)
    self.Input:Bind(self.Scope,function() return self.MenuKey end,function(down) if down then self:Toggle() end end)
    self.Input:Bind(self.Scope,function() return E.KeyCode.Slash end,function(down)
        if down and self.ActiveWindow and self.ActiveWindow.Visible and not self.ModalScope then self:OpenSearch(self.ActiveWindow) end
    end)
    self.Input:Chord(self.Scope,E.KeyCode.ButtonL1,E.KeyCode.ButtonR1,function() self:Toggle() end)
    if runtime.Capabilities.Touch or o.MobileButton then
        self.MobileButton=UI.button(self,self.Scope,self.Layer,"A",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,10,0.5,0),Size=UDim2.fromOffset(46,46),ZIndex=6},function() self:Toggle() end)
        UI.styleButton(self,self.Scope,self.MobileButton,"Accent","OnAccent")
    end
    self.Scope:Connect(self.Screen.Destroying,function() if not self.Dead then self:Destroy() end end)
    return self
end
function Session:Window(o) assert(not self.Dead,"Session destroyed"); return Window.new(self,o) end
Session.CreateWindow=Session.Window
function Session:FocusWindow(w)
    U.remove(self.Windows,w); table.insert(self.Windows,w)
    for i,v in ipairs(self.Windows) do v.Root.ZIndex=i end
    self.ActiveWindow=w
end
function Session:Toggle()
    if self.Dead then return end
    if self.ModalScope then Overlays.close(self); return end
    if self.ActiveWindow then self.ActiveWindow:Toggle() end
end
function Session:SetVisible(value)
    if value then
        for _,w in ipairs(self.Windows) do w.Visible=true; w.Root.Visible=true end
    else
        for _,w in ipairs(self.Windows) do w.Visible=false; w.Root.Visible=false end
        Overlays.close(self); self.Tooltip.Visible=false; self.Input:CancelDrag()
    end
    return self
end
function Session:SetToggleKey(v) self.MenuKey=key(v); return self end
function Session:SetTheme(name) self.Theme:Use(name); return self end
function Session:PatchTheme(tokens) self.Theme:Patch(tokens); return self end
function Session:SetReduceMotion(v) self.ReduceMotion=v~=false; return self end
function Session:GetFlag(flag) return self.Store:Get(flag) end
function Session:SetFlag(flag,value,silent) self.Store:Set(flag,value,"api",silent); return self end
function Session:ApplyFlags(values,silent) return self.Store:Apply(values,"api",silent) end
function Session:Snapshot() return self.Store:Snapshot() end
function Session:Reset(silent) self.Store:Reset(silent); return self end
function Session:Notify(o) return Overlays.notify(self,o) end
function Session:Confirm(o) return Overlays.confirm(self,o) end
function Session:OpenSearch(w) return Overlays.search(self,w) end
function Session:CloseModal() Overlays.close(self) end
function Session:AttachTooltip(scope,target,text) Overlays.attachTooltip(self,scope,target,text) end
function Session:Watermark(o) return Overlays.watermark(self,o) end
function Session:RegisterComponent(name,builder)
    assert(type(name)=="string" and type(builder)=="function" and not self.Components[name],"Invalid or duplicate component")
    self.Components[name]=builder; return self
end
function Session:MountComponent(section,name,o)
    local builder=assert(self.Components[name],"Unknown component: "..tostring(name))
    o=o or {}
    return section:Custom({Name=name,Height=o.Height,Build=function(root,scope,s) builder(root,scope,s,o) end})
end
function Session:MountSettings(window,o) return Settings.mount(self,window,o) end
function Session:GetDiagnostics()
    local flags=0; for _ in pairs(self.Store.entries) do flags=flags+1 end
    local animations=0; for _ in pairs(self.Animations) do animations=animations+1 end
    return {Version=self.Version,Windows=#self.Windows,Controls=#self.Index,Flags=flags,ActiveAnimations=animations,Capabilities=U.copy(self.Runtime.Capabilities)}
end
function Session:Destroy()
    if self.Dead then return end
    self.Dead=true
    self.Config:Destroy()
    Overlays.close(self)
    self.Input:Destroy()
    for i=#self.Windows,1,-1 do self.Windows[i]:Destroy() end
    for _,t in pairs(self.Animations) do pcall(function() t:Cancel() end) end
    self.Animations={}
    self.Destroyed:Fire(); self.Destroyed:Destroy()
    self.Scope:Destroy()
end
Session.Unload=Session.Destroy
return Axiom

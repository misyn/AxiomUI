-- Headless contract mock: tests application logic only, not Roblox engine rendering.
local M={}
local function typed(t,name)
    return setmetatable(t,{__type=name})
end
function typeof(v)
    local mt=type(v)=="table" and getmetatable(v)
    return mt and mt.__type or type(v)
end
function warn(...) io.stderr:write(table.concat({...}," ").."\n") end
local function event()
    local e={listeners={}}
    function e:Connect(fn)
        local c=typed({Connected=true},"RBXScriptConnection")
        function c:Disconnect() self.Connected=false; e.listeners[self]=nil end
        self.listeners[c]=fn; return c
    end
    function e:Fire(...)
        local copy={}
        for c,fn in pairs(self.listeners) do copy[c]=fn end
        for c,fn in pairs(copy) do if c.Connected then fn(...) end end
    end
    return e
end
M.event=event
local function vec(x,y)
    return setmetatable({X=x or 0,Y=y or 0},{__type="Vector2",
        __add=function(a,b) return vec(a.X+b.X,a.Y+b.Y) end,
        __sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y) end,
        __div=function(a,b) return vec(a.X/b,a.Y/b) end})
end
Vector2={new=vec}
local function ud(x,a,y,b)
    return setmetatable({X={Scale=x,Offset=a},Y={Scale=y,Offset=b}},{__type="UDim2",
        __sub=function(q,r) return ud(q.X.Scale-r.X.Scale,q.X.Offset-r.X.Offset,q.Y.Scale-r.Y.Scale,q.Y.Offset-r.Y.Offset) end})
end
UDim2={new=ud,fromOffset=function(x,y) return ud(0,x,0,y) end,fromScale=function(x,y) return ud(x,0,y,0) end}
UDim={new=function(s,o) return typed({Scale=s,Offset=o},"UDim") end}
local function color(r,g,b)
    local c=typed({R=r,G=g,B=b},"Color3")
    function c:ToHSV() return self.R,self.G,self.B end
    return c
end
Color3={new=color,fromRGB=function(r,g,b) return color(r/255,g/255,b/255) end,fromHSV=color}
Enum=setmetatable({},{__index=function(t,k)
    local enum=setmetatable({},{__tostring=function() return "Enum."..k end})
    getmetatable(enum).__index=function(e,n) local v=typed({Name=n,EnumType=e},"EnumItem"); rawset(e,n,v); return v end
    rawset(t,k,enum); return enum
end})
local events={Activated=true,MouseEnter=true,MouseLeave=true,InputBegan=true,InputChanged=true,InputEnded=true,Destroying=true,FocusLost=true,Focused=true}
local instMethods={}
local instances={}
function instMethods:GetPropertyChangedSignal(k)
    if not self._signals[k] then self._signals[k]=event() end
    return self._signals[k]
end
function instMethods:GetChildren() local out={}; for i in pairs(self._children) do out[#out+1]=i end; return out end
function instMethods:SetAttribute(k,v) self._attributes[k]=v end
function instMethods:GetAttribute(k) return self._attributes[k] end
function instMethods:CaptureFocus() end
function instMethods:Destroy()
    if self._dead then return end
    self._dead=true; self.Destroying:Fire()
    for _,c in ipairs(self:GetChildren()) do c:Destroy() end
    self.Parent=nil; instances[self]=nil
end
local mt={__type="Instance"}
mt.__index=function(self,k)
    if instMethods[k] then return instMethods[k] end
    if events[k] and not self._props[k] then self._props[k]=event() end
    return self._props[k]
end
mt.__newindex=function(self,k,v)
    if k=="Parent" then
        local old=self._props.Parent
        if old then old._children[self]=nil end
        if v then v._children[self]=true end
    end
    local old=self._props[k]; self._props[k]=v
    if old~=v and self._signals[k] then self._signals[k]:Fire() end
end
Instance={}
function Instance.new(class)
    local obj=setmetatable({_props={ClassName=class,AbsoluteSize=vec(800,600),AbsolutePosition=vec(0,0),CanvasPosition=vec(0,0)},_signals={},_children={},_attributes={},_dead=false},mt)
    instances[obj]=true; return obj
end
function M.live()
    local n=0; for _ in pairs(instances) do n=n+1 end; return n
end
local playerGui=Instance.new("PlayerGui")
local player={}
function player:WaitForChild(name) assert(name=="PlayerGui"); return playerGui end
local UIS={TouchEnabled=false,KeyboardEnabled=true,GamepadEnabled=true,InputBegan=event(),InputEnded=event(),InputChanged=event(),WindowFocusReleased=event(),LastInputTypeChanged=event()}
function UIS:GetFocusedTextBox() return nil end
function UIS:GetLastInputType() return Enum.UserInputType.Keyboard end
function UIS:GetMouseLocation() return vec(50,50) end
TweenInfo={new=function(...) return {...} end}
local tween={}
function tween:Create(inst,info,props)
    local t={Completed=event()}
    function t:Play() for k,v in pairs(props) do inst[k]=v end; self.Completed:Fire() end
    function t:Cancel() self.Completed:Fire() end
    function t:Destroy() end
    return t
end
-- Test-only object-token serializer to exercise Config validation without a JSON dependency.
local json={map={},count=0}
function json:JSONEncode(data) self.count=self.count+1; local token="MOCK_JSON_"..self.count; self.map[token]=data; return token end
function json:JSONDecode(token) return assert(self.map[token],"invalid mock JSON") end
local services={Players={LocalPlayer=player},UserInputService=UIS,GuiService={},TweenService=tween,HttpService=json,
    RunService={RenderStepped=event(),IsStudio=function() return false end}}
game={PlaceId=123}
function game:GetService(name) return assert(services[name],name) end
task={defer=function(f) f() end,delay=function() end}
M.services=services
return M

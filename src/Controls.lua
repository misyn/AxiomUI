local U=import("Util")
local UI=import("UI")
local Signal=import("Signal")
local E=Enum
local C={}
local Control={}
Control.__index=Control
local function opts(o) return type(o)=="string" and {Name=o} or (o or {}) end
local function size(w,h) return UDim2.fromOffset(w,h) end
local function name(o,fallback) return tostring(o.Name or fallback) end
function Control:Get()
    if self.Flag then return self.Session.Store:Get(self.Flag) end
    return self.Value
end
function Control:Set(value,silent)
    assert(not self.Dead,"Control destroyed")
    if self.Flag then self.Session.Store:Set(self.Flag,value,"api",silent)
    else self.Value=value; if self.Render then self.Render(value) end end
    return self
end
function Control:SetVisible(value)
    self.ManualVisible=value~=false; self:_visibility(); return self
end
function Control:_visibility()
    if self.Dead then return end
    self.Root.Visible=self.ManualVisible and self.DependencyVisible
end
function Control:SetEnabled(value)
    self.Enabled=value~=false
    self.Root.GroupTransparency=self.Enabled and 0 or 0.5
    self.Root.Interactable=self.Enabled
    return self
end
function Control:SetName(value)
    self.Name=tostring(value)
    if self.Title then self.Title.Text=self.Name end
    return self
end
function Control:DependsOn(flags,predicate)
    assert(type(predicate)=="function","Expected predicate")
    if type(flags)=="string" then flags={flags} end
    if self.DepScope then self.DepScope:Destroy() end
    self.DepScope=self.Scope:Child()
    local function update()
        local values={}
        for i,flag in ipairs(flags) do values[i]=self.Session.Store:Get(flag) end
        local ok,visible=pcall(predicate,table.unpack(values))
        self.DependencyVisible=ok and not not visible; self:_visibility()
    end
    self.DepScope:Give(self.Session.Store.BatchChanged:Connect(update))
    update(); return self
end
function Control:Destroy()
    if self.Dead then return end
    self.Dead=true
    if self.Flag and self.Session.Controls[self.Flag]==self then
        self.Session.Controls[self.Flag]=nil
        self.Session.Store:Remove(self.Flag)
    end
    U.remove(self.Session.Index,self)
    U.remove(self.Section.Controls,self)
    self.Scope:Destroy()
end
local function base(section,o,kind,height)
    o=opts(o)
    local s=section.Session
    s.Counter=s.Counter+1
    local scope=section.Scope:Child()
    local self=setmetatable({Session=s,Section=section,Scope=scope,Kind=kind,Name=name(o,kind),Enabled=true,
        ManualVisible=o.Visible~=false,DependencyVisible=true,Changed=Signal.new(),Options=o},Control)
    scope:Give(self.Changed)
    self.Root=UI.new(s,scope,"CanvasGroup",{Parent=section.Body,Size=UDim2.new(1,0,0,height or 42),
        BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=s.Counter,GroupTransparency=0})
    self.Title=UI.label(s,scope,self.Root,self.Name,{Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,-8,0,20),Font=E.Font.GothamMedium})
    if o.Description then self.Title.Text=self.Name end
    section.Controls[#section.Controls+1]=self
    s.Index[#s.Index+1]=self
    scope:Give(function()
        U.remove(s.Index,self); U.remove(section.Controls,self)
        if self.Flag and s.Controls[self.Flag]==self then s.Controls[self.Flag]=nil; s.Store:Remove(self.Flag) end
        self.Dead=true
    end)
    if o.Tooltip or o.Description then s:AttachTooltip(scope,self.Root,tostring(o.Tooltip or o.Description)) end
    self:SetEnabled(o.Enabled~=false); self:_visibility()
    return self,o
end
local function bind(self,o,default,normalizer,render)
    local s=self.Session
    local flag=o.Flag or ("_auto_"..s.Counter)
    assert(type(flag)=="string" and flag~="","Invalid flag")
    if s.Store.entries[flag] then self:Destroy(); error("Duplicate flag: "..flag,2) end
    local ok,signal=pcall(function() return s.Store:Register(flag,default,normalizer,o.Persistent~=false and o.Flag~=nil) end)
    if not ok then self:Destroy(); error(signal,2) end
    self.Flag=flag; s.Controls[flag]=self; self.Render=render
    self.Scope:Give(signal:Connect(function(v,old,source,silent)
        if self.Dead then return end
        render(v)
        self.Changed:Fire(U.copy(v),U.copy(old),source)
        if not silent then U.safe(o.Callback,U.copy(v),source,U.copy(old)) end
    end))
    render(self:Get())
    if o.FireOnInit then U.safe(o.Callback,self:Get(),"init",nil) end
    return self
end
local function user(self,v) if self.Enabled and not self.Dead then self.Session.Store:Set(self.Flag,v,"user") end end
local function switchTitle(self,offset)
    self.Title.Size=UDim2.new(1,-offset,1,0)
end
function C.Toggle(section,o)
    local self; self,o=base(section,o,"Toggle",35)
    local s,sc=self.Session,self.Scope
    switchTitle(self,56)
    local b=UI.button(s,sc,self.Root,"",{Position=UDim2.new(1,-46,0.5,-12),Size=size(46,24)},function() user(self,not self:Get()) end)
    local knob=UI.frame(s,sc,b,{Size=size(18,18),Position=UDim2.fromOffset(3,3)},"Text")
    UI.corner(s,sc,knob,9)
    local hit=UI.new(s,sc,"TextButton",{Parent=self.Root,Size=UDim2.new(1,-54,1,0),Text="",BackgroundTransparency=1,AutoButtonColor=false,Selectable=false})
    sc:Connect(hit.Activated,function() user(self,not self:Get()) end)
    return bind(self,o,o.Default==true,function(v) assert(type(v)=="boolean","Expected boolean"); return v end,function(v)
        UI.styleButton(s,sc,b,v and "Accent" or "Raised",v and "OnAccent" or "Text")
        s.Theme:Bind(knob,"BackgroundColor3",v and "OnAccent" or "Muted",sc)
        UI.animate(s,sc,knob,{Position=UDim2.fromOffset(v and 25 or 3,3)},0.12)
    end)
end
local function numericOptions(o)
    local min,max,step=o.Min or 0,o.Max or 100,o.Step or o.Increment or 1
    assert(U.finite(min) and U.finite(max) and U.finite(step) and max>min and step>0,"Invalid slider bounds")
    return min,max,step
end
local function format(n,o)
    local digits=o.Decimals
    if digits then return string.format("%."..math.floor(U.clamp(digits,0,8)).."f",n) end
    return string.format("%.8g",n)
end
local function slider(section,o,range)
    o=opts(o)
    local min,max,step=numericOptions(o)
    local self; self,o=base(section,o,range and "Range" or "Slider",58)
    local s,sc=self.Session,self.Scope
    self.Title.Size=UDim2.new(0.55,0,0,20)
    local display=UI.label(s,sc,self.Root,"",{Position=UDim2.new(0.55,0,0,0),Size=UDim2.new(0.45,0,0,20),TextXAlignment=E.TextXAlignment.Right},"Muted")
    local track=UI.button(s,sc,self.Root,"",{Position=UDim2.fromOffset(0,31),Size=UDim2.new(1,0,0,18)},nil,"Raised")
    local fill=UI.frame(s,sc,track,{Size=UDim2.fromScale(0,1)},"Accent")
    UI.corner(s,sc,fill,7)
    local function norm(v)
        if range then
            assert(type(v)=="table","Expected range array")
            local a,b=U.round(v[1],min,max,step),U.round(v[2],min,max,step)
            return {math.min(a,b),math.max(a,b)}
        end
        return U.round(v,min,max,step)
    end
    local function fraction(v) return (v-min)/(max-min) end
    local function render(v)
        if range then
            fill.Position=UDim2.fromScale(fraction(v[1]),0); fill.Size=UDim2.fromScale(fraction(v[2])-fraction(v[1]),1)
            display.Text=format(v[1],o).." – "..format(v[2],o)..(o.Suffix or "")
        else
            fill.Position=UDim2.fromScale(0,0); fill.Size=UDim2.fromScale(fraction(v),1)
            display.Text=(o.Prefix or "")..format(v,o)..(o.Suffix or "")
        end
    end
    s.Input:Drag(sc,track,function(p)
        if not self.Enabled then return end
        local function raw(pos)
            return min+U.clamp((pos.X-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1)*(max-min)
        end
        local current=self:Get()
        local index=range and (math.abs(raw(p)-current[1])<=math.abs(raw(p)-current[2]) and 1 or 2) or nil
        local function update(pos)
            local v=raw(pos)
            if range then
                local values=self:Get()
                if index==1 then values[1]=math.min(v,values[2]) else values[2]=math.max(v,values[1]) end
                user(self,values)
            else user(self,v) end
        end
        update(p); return update
    end)
    -- Controller/keyboard selectable step buttons.
    local minus=UI.button(s,sc,self.Root,"−",{Position=UDim2.new(1,-51,0,25),Size=size(23,26),Visible=false},function()
        local v=self:Get(); if range then user(self,{v[1]-step,v[2]}) else user(self,v-step) end
    end)
    local plus=UI.button(s,sc,self.Root,"+",{Position=UDim2.new(1,-25,0,25),Size=size(25,26),Visible=false},function()
        local v=self:Get(); if range then user(self,{v[1],v[2]+step}) else user(self,v+step) end
    end)
    local function mode()
        local t=s.Runtime.UIS:GetLastInputType()
        local gamepad=t.Name:match("^Gamepad")~=nil
        minus.Visible=gamepad; plus.Visible=gamepad
        track.Size=UDim2.new(1,gamepad and -58 or 0,0,18)
    end
    sc:Connect(s.Runtime.UIS.LastInputTypeChanged,mode); mode()
    return bind(self,o,o.Default or (range and {min,max} or min),norm,render)
end
function C.Slider(section,o) return slider(section,o,false) end
function C.Range(section,o) return slider(section,o,true) end
local function values(input)
    local out,seen={},{}
    for _,v in ipairs(input or {}) do
        assert(type(v)=="string" or type(v)=="number","Options must be strings or numbers")
        assert(type(v)~="number" or U.finite(v),"Option must be finite")
        if not seen[v] then seen[v]=true; table.insert(out,v) end
    end
    return out,seen
end
function C.Dropdown(section,o)
    o=opts(o)
    if o.MaxSelected~=nil then assert(U.finite(o.MaxSelected) and o.MaxSelected>=0 and o.MaxSelected%1==0,"Invalid MaxSelected") end
    local initial,allowed=values(o.Values or o.Options)
    local self; self,o=base(section,o,"Dropdown",56)
    local s,sc=self.Session,self.Scope
    self.Choices=initial
    local multi=o.Multi==true
    local b=UI.button(s,sc,self.Root,"Choose…",{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,30),TextXAlignment=E.TextXAlignment.Left})
    UI.pad(s,sc,b,10,0)
    local function norm(v)
        if multi then
            assert(type(v)=="table","Expected selection array")
            local selected,out={},{}
            for _,x in ipairs(v) do if allowed[x] then selected[x]=true end end
            for _,x in ipairs(self.Choices) do if selected[x] then table.insert(out,x) end end
            if o.MaxSelected then while #out>o.MaxSelected do table.remove(out) end end
            return out
        end
        if allowed[v] then return v end
        return self.Choices[1] or ""
    end
    local function render(v)
        if multi then
            local labels={}; for _,x in ipairs(v) do table.insert(labels,tostring(x)) end
            b.Text=(#labels>0 and table.concat(labels,", ") or "Choose…").."  ▾"
        else b.Text=tostring(v=="" and "Choose…" or v).."  ▾" end
    end
    local panelScope
    local function close()
        if panelScope then panelScope:Destroy(); panelScope=nil end
        if not self.Dead then self.Root.Size=UDim2.new(1,0,0,56) end
    end
    sc:Give(close)
    local function open()
        if panelScope then close(); return end
        panelScope=sc:Child()
        local search=UI.textbox(s,panelScope,self.Root,{Position=UDim2.fromOffset(0,58),Size=UDim2.new(1,0,0,30),PlaceholderText="Filter choices"})
        local list=UI.scroll(s,panelScope,self.Root,{Position=UDim2.fromOffset(0,93),Size=UDim2.new(1,0,0,math.min(6,math.max(1,#self.Choices))*31)})
        UI.list(s,panelScope,list,3)
        self.Root.Size=UDim2.new(1,0,0,98+math.min(6,math.max(1,#self.Choices))*31)
        local rows
        local function rebuild()
            if rows then rows:Destroy() end
            rows=panelScope:Child()
            local filter=string.lower(search.Text)
            local selected=self:Get()
            local index=0
            for _,v in ipairs(self.Choices) do
                if string.find(string.lower(tostring(v)),filter,1,true) then
                    index=index+1
                    local active=not multi and selected==v
                    if multi then for _,x in ipairs(selected) do if x==v then active=true end end end
                    local item=UI.button(s,rows,list,(active and "✓  " or "    ")..tostring(v),{LayoutOrder=index,Size=UDim2.new(1,-5,0,28),TextXAlignment=E.TextXAlignment.Left},function()
                        if multi then
                            local next=self:Get()
                            if not U.remove(next,v) then
                                if o.MaxSelected and #next>=o.MaxSelected then return end
                                table.insert(next,v)
                            end
                            user(self,next); rebuild()
                        else user(self,v); close() end
                    end)
                    if active then UI.styleButton(s,rows,item,"Accent","OnAccent") end
                end
            end
            if index==0 then UI.label(s,rows,list,"No matching choices",{Size=UDim2.new(1,0,0,28)},"Muted") end
        end
        panelScope:Connect(search:GetPropertyChangedSignal("Text"),rebuild)
        rebuild()
    end
    sc:Connect(b.Activated,open)
    function self:Refresh(list)
        local new,map=values(list); self.Choices=new; allowed=map
        self:Set(self:Get()); if panelScope then close(); open() end
        return self
    end
    local default=o.Default
    if default==nil then default=multi and {} or (initial[1] or "") end
    return bind(self,o,default,norm,render)
end
function C.Textbox(section,o)
    o=opts(o)
    local self; self,o=base(section,o,"Textbox",o.Multiline and 98 or 58)
    local s,sc=self.Session,self.Scope
    local box=UI.textbox(s,sc,self.Root,{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,o.Multiline and 70 or 31),MultiLine=o.Multiline==true,
        TextWrapped=o.Multiline==true,PlaceholderText=o.Placeholder or "Enter text"})
    local function norm(v)
        assert(type(v)=="string","Expected text")
        if o.MaxLength then v=string.sub(v,1,o.MaxLength) end
        if o.Validate then assert(o.Validate(v),"Text did not pass validation") end
        return v
    end
    local function commit()
        local ok,err=pcall(user,self,box.Text)
        if not ok then box.Text=self:Get(); s:Notify({Title="Invalid input",Message=tostring(err),Kind="Danger"}) end
    end
    sc:Connect(box.FocusLost,commit)
    return bind(self,o,o.Default or "",norm,function(v) if box.Text~=v then box.Text=v end end)
end
function C.Keybind(section,o)
    o=opts(o)
    local self; self,o=base(section,o,"Keybind",37)
    local s,sc=self.Session,self.Scope
    switchTitle(self,116)
    local b=UI.button(s,sc,self.Root,"Unbound",{Position=UDim2.new(1,-108,0.5,-14),Size=size(108,28)})
    local active=false
    local function norm(v)
        if type(v)=="string" then v=E.KeyCode[v] end
        assert(typeof(v)=="EnumItem" and v.EnumType==E.KeyCode,"Expected KeyCode")
        return v
    end
    local last
    local function render(v)
        if active and last and last~=v and o.Mode=="Hold" then active=false; U.safe(o.OnTrigger,false,last) end
        last=v; b.Text=v==E.KeyCode.Unknown and "Unbound" or v.Name
    end
    sc:Connect(b.Activated,function()
        if not self.Enabled then return end
        b.Text="Press a key…"
        s.Input:Capture(sc,function(key) user(self,key); render(self:Get()) end,function() if not self.Dead then render(self:Get()) end end)
    end)
    s.Input:Bind(sc,function() return self:Get() end,function(down)
        if not self.Enabled and down then return end
        if o.Mode=="Hold" then
            if active~=down then active=down; U.safe(o.OnTrigger,active,self:Get()) end
        elseif down and o.Mode=="Toggle" then active=not active; U.safe(o.OnTrigger,active,self:Get())
        elseif down then U.safe(o.OnTrigger,true,self:Get()) end
    end)
    sc:Give(function() if active and o.Mode=="Hold" then U.safe(o.OnTrigger,false,last) end end)
    return bind(self,o,o.Default or E.KeyCode.Unknown,norm,render)
end
function C.ColorPicker(section,o)
    o=opts(o)
    local self; self,o=base(section,o,"ColorPicker",37)
    local s,sc=self.Session,self.Scope
    switchTitle(self,110)
    local hex=UI.label(s,sc,self.Root,"",{Position=UDim2.new(1,-110,0,0),Size=size(72,37),TextXAlignment=E.TextXAlignment.Right},"Muted")
    local b=UI.button(s,sc,self.Root,"",{Position=UDim2.new(1,-30,0.5,-12),Size=size(30,24)})
    local swatch=UI.frame(s,sc,b,{Position=size(0,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=0})
    UI.corner(s,sc,swatch,7); UI.stroke(s,sc,swatch)
    local panel,fields
    local function hexstring(v) return string.format("#%02X%02X%02X",math.floor(v.R*255+0.5),math.floor(v.G*255+0.5),math.floor(v.B*255+0.5)) end
    local function norm(v)
        if type(v)=="string" then
            local a,c,d=v:match("^#?(%x%x)(%x%x)(%x%x)$")
            assert(a,"Expected #RRGGBB"); v=Color3.fromRGB(tonumber(a,16),tonumber(c,16),tonumber(d,16))
        end
        assert(typeof(v)=="Color3","Expected Color3 or hex"); return v
    end
    local function render(v)
        swatch.BackgroundColor3=v; hex.Text=hexstring(v)
        if fields then
            local h,sat,val=v:ToHSV()
            local nums={h,sat,val}
            for i,f in ipairs(fields.bars) do f.fill.Size=UDim2.fromScale(nums[i],1); f.label.Text=f.name.."  "..math.floor(nums[i]*100+0.5).."%" end
            fields.hex.Text=hexstring(v)
        end
    end
    local function close()
        if panel then panel:Destroy(); panel=nil; fields=nil end
        if not self.Dead then self.Root.Size=UDim2.new(1,0,0,37) end
    end
    sc:Give(close)
    sc:Connect(b.Activated,function()
        if panel then close(); return end
        panel=sc:Child(); fields={bars={}}
        for i,label in ipairs({"Hue","Saturation","Brightness"}) do
            local y=38+(i-1)*46
            local t=UI.label(s,panel,self.Root,label,{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,20)},"Muted")
            local bar=UI.button(s,panel,self.Root,"",{Position=UDim2.fromOffset(0,y+22),Size=UDim2.new(1,0,0,17)})
            local fill=UI.frame(s,panel,bar,{Size=UDim2.fromScale(0,1)},"Accent"); UI.corner(s,panel,fill,7)
            fields.bars[i]={label=t,fill=fill,name=label}
            s.Input:Drag(panel,bar,function(p)
                local function change(pos)
                    local h,sa,v=self:Get():ToHSV(); local vals={h,sa,v}
                    vals[i]=U.clamp((pos.X-bar.AbsolutePosition.X)/math.max(1,bar.AbsoluteSize.X),0,1)
                    user(self,Color3.fromHSV(vals[1],vals[2],vals[3]))
                end
                change(p); return change
            end)
        end
        fields.hex=UI.textbox(s,panel,self.Root,{Position=UDim2.fromOffset(0,178),Size=UDim2.new(1,0,0,29),PlaceholderText="#RRGGBB"})
        panel:Connect(fields.hex.FocusLost,function()
            if not pcall(user,self,fields.hex.Text) then render(self:Get()) end
        end)
        self.Root.Size=UDim2.new(1,0,0,212); render(self:Get())
    end)
    return bind(self,o,o.Default or Color3.new(1,1,1),norm,render)
end
function C.Button(section,o)
    local self; self,o=base(section,o,"Button",36)
    local s,sc=self.Session,self.Scope
    self.Title.Visible=false
    local busy=false
    local b=UI.button(s,sc,self.Root,self.Name,{Size=UDim2.new(1,0,0,34)},function()
        if busy or not self.Enabled then return end
        local function execute()
            if self.Dead then return end
            busy=true
            local ok=U.safe(o.Callback,self)
            busy=false
            self.Changed:Fire(ok)
        end
        if o.Confirm then s:Confirm({Title=self.Name,Message=type(o.Confirm)=="string" and o.Confirm or "Continue?",Callback=execute}) else execute() end
    end)
    function self:SetName(v) self.Name=tostring(v); b.Text=self.Name; return self end
    return self
end
function C.Label(section,o)
    local self; self,o=base(section,o,"Label",26)
    self.Value=tostring(o.Text or o.Name or "")
    self.Title.Size=UDim2.fromScale(1,1)
    self.Title.Text=self.Value
    self.Render=function(v) self.Title.Text=tostring(v) end
    return self
end
function C.Paragraph(section,o)
    local self; self,o=base(section,o,"Paragraph",76)
    local s,sc=self.Session,self.Scope
    local body=UI.label(s,sc,self.Root,o.Text or "",{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,48),TextWrapped=true,
        TextTruncate=E.TextTruncate.None,TextYAlignment=E.TextYAlignment.Top,AutomaticSize=E.AutomaticSize.Y},"Muted")
    self.Value=o.Text or ""
    local function layout() self.Root.Size=UDim2.new(1,0,0,29+body.AbsoluteSize.Y) end
    sc:Connect(body:GetPropertyChangedSignal("AbsoluteSize"),layout)
    self.Render=function(v) body.Text=tostring(v); layout() end
    return self
end
function C.Separator(section,o)
    local self; self,o=base(section,o,"Separator",9)
    self.Title.Visible=false
    UI.frame(self.Session,self.Scope,self.Root,{Position=UDim2.fromOffset(0,4),Size=UDim2.new(1,0,0,1)},"Border")
    return self
end
function C.Progress(section,o)
    local self; self,o=base(section,o,"Progress",44)
    local s,sc=self.Session,self.Scope
    local back=UI.frame(s,sc,self.Root,{Position=UDim2.fromOffset(0,25),Size=UDim2.new(1,0,0,10)},"Raised")
    UI.corner(s,sc,back,5)
    local fill=UI.frame(s,sc,back,{Size=UDim2.fromScale(0,1)},"Accent"); UI.corner(s,sc,fill,5)
    self.Value=0
    function self:Set(v)
        assert(U.finite(v),"Expected number")
        self.Value=U.clamp(v,0,1); self.Title.Text=self.Name.."  "..math.floor(self.Value*100+0.5).."%"
        UI.animate(s,sc,fill,{Size=UDim2.fromScale(self.Value,1)})
        self.Changed:Fire(self.Value); return self
    end
    self:Set(o.Default or 0); return self
end
function C.Custom(section,o)
    local self; self,o=base(section,o,"Custom",opts(o).Height or 80)
    self.Title.Visible=false
    if o.Build then
        local ok,err=pcall(o.Build,self.Root,self.Scope,self.Session)
        if not ok then self:Destroy(); error(err,2) end
    end
    return self
end
function C.Segmented(section,o)
    o=opts(o)
    local choices,allowed=values(o.Values or o.Options)
    assert(#choices>0 and #choices<=8,"Segmented control requires 1–8 values")
    local self; self,o=base(section,o,"Segmented",56)
    local s,sc=self.Session,self.Scope
    local container=UI.frame(s,sc,self.Root,{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,31)},"Raised")
    UI.corner(s,sc,container,7)
    local buttons={}
    for i,v in ipairs(choices) do
        local b=UI.button(s,sc,container,tostring(v),{Position=UDim2.new((i-1)/#choices,2,0,2),Size=UDim2.new(1/#choices,-4,1,-4),TextSize=12},function() user(self,v) end)
        buttons[v]=b
    end
    return bind(self,o,o.Default or choices[1],function(v) assert(allowed[v],"Unknown segmented value"); return v end,function(v)
        for x,b in pairs(buttons) do UI.styleButton(s,sc,b,x==v and "Accent" or "Raised",x==v and "OnAccent" or "Text") end
    end)
end
function C.NumberInput(section,o)
    o=opts(o)
    local min,max,step=numericOptions(o)
    local self; self,o=base(section,o,"NumberInput",57)
    local s,sc=self.Session,self.Scope
    local minus=UI.button(s,sc,self.Root,"−",{Position=UDim2.fromOffset(0,23),Size=UDim2.fromOffset(31,30)},function() user(self,self:Get()-step) end)
    local box=UI.textbox(s,sc,self.Root,{Position=UDim2.fromOffset(37,23),Size=UDim2.new(1,-74,0,30),TextXAlignment=E.TextXAlignment.Center})
    UI.button(s,sc,self.Root,"+",{Position=UDim2.new(1,-31,0,23),Size=UDim2.fromOffset(31,30)},function() user(self,self:Get()+step) end)
    sc:Connect(box.FocusLost,function()
        local n=tonumber(box.Text)
        if U.finite(n) then user(self,n) end
        box.Text=format(self:Get(),o)
    end)
    return bind(self,o,o.Default or min,function(v) return U.round(v,min,max,step) end,function(v) box.Text=format(v,o) end)
end
function C.Chart(section,o)
    o=opts(o)
    local self; self,o=base(section,o,"Chart",o.Height or 116)
    local s,sc=self.Session,self.Scope
    local plot=UI.frame(s,sc,self.Root,{Position=UDim2.fromOffset(0,25),Size=UDim2.new(1,0,1,-43)},"Raised")
    UI.corner(s,sc,plot,6)
    local lower=UI.label(s,sc,self.Root,"",{Position=UDim2.new(0,0,1,-16),Size=UDim2.new(0.5,0,0,16),TextSize=10},"Muted")
    local upper=UI.label(s,sc,self.Root,"",{Position=UDim2.new(0.5,0,1,-16),Size=UDim2.new(0.5,0,0,16),TextXAlignment=E.TextXAlignment.Right,TextSize=10},"Muted")
    local maxPoints=math.floor(U.clamp(o.MaxPoints or 32,2,128))
    local bars={}
    for i=1,maxPoints do
        bars[i]=UI.frame(s,sc,plot,{Position=UDim2.fromScale((i-1)/maxPoints,1),AnchorPoint=Vector2.new(0,1),Size=UDim2.new(1/maxPoints,-2,0,0),Visible=false},"Accent")
        UI.corner(s,sc,bars[i],2)
    end
    function self:Set(data)
        assert(type(data)=="table","Chart expects an array")
        local sample={}
        for i=math.max(1,#data-maxPoints+1),#data do assert(U.finite(data[i]),"Chart expects finite numbers"); table.insert(sample,data[i]) end
        local min,max=o.Min,o.Max
        if min==nil then min=#sample>0 and math.min(table.unpack(sample)) or 0 end
        if max==nil then max=#sample>0 and math.max(table.unpack(sample)) or 1 end
        assert(U.finite(min) and U.finite(max) and max>=min,"Invalid chart bounds")
        if max==min then max=min+1 end
        for i,b in ipairs(bars) do
            local v=sample[i]
            b.Visible=v~=nil
            if v~=nil then
                b.Position=UDim2.fromScale((i-1)/math.max(1,#sample),1)
                b.Size=UDim2.new(1/math.max(1,#sample),-2,U.clamp((v-min)/(max-min),0,1),0)
            end
        end
        self.Value=sample; lower.Text="Min "..format(min,o); upper.Text="Max "..format(max,o)
        self.Changed:Fire(U.copy(sample)); return self
    end
    function self:Push(v) local sample=U.copy(self.Value); table.insert(sample,v); return self:Set(sample) end
    function self:Get() return U.copy(self.Value) end
    self:Set(o.Default or {}); return self
end
function C.Table(section,o)
    o=opts(o)
    local columns=o.Columns or {"Name","Value"}
    assert(type(columns)=="table" and #columns>0 and #columns<=8,"1–8 table columns required")
    local self; self,o=base(section,o,"Table",o.Height or 180)
    local s,sc=self.Session,self.Scope
    local header=UI.frame(s,sc,self.Root,{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,26)},"Raised")
    UI.corner(s,sc,header,5)
    for i,col in ipairs(columns) do
        UI.label(s,sc,header,col,{Position=UDim2.new((i-1)/#columns,5,0,0),Size=UDim2.new(1/#columns,-10,1,0),TextSize=11,Font=E.Font.GothamBold},"Muted")
    end
    local list=UI.scroll(s,sc,self.Root,{Position=UDim2.fromOffset(0,53),Size=UDim2.new(1,0,1,-53)})
    UI.list(s,sc,list,3)
    local rows
    function self:Set(data)
        assert(type(data)=="table","Table expects rows")
        assert(#data<=500,"Maximum 500 rows")
        for _,r in ipairs(data) do assert(type(r)=="table","Expected row array") end
        if rows then rows:Destroy() end
        rows=sc:Child(); self.Value=U.copy(data)
        for i,r in ipairs(data) do
            local b=UI.button(s,rows,list,"",{Size=UDim2.new(1,-5,0,27),LayoutOrder=i},function()
                U.safe(o.OnSelect,U.copy(r),i)
                self.Changed:Fire(U.copy(r),i)
            end,i%2==0 and "Raised" or "Surface")
            for j=1,#columns do UI.label(s,rows,b,tostring(r[j]~=nil and r[j] or ""),{Position=UDim2.new((j-1)/#columns,5,0,0),Size=UDim2.new(1/#columns,-10,1,0),TextSize=11}) end
        end
        return self
    end
    function self:Get() return U.copy(self.Value) end
    self:Set(o.Default or {}); return self
end
function C.Image(section,o)
    o=opts(o)
    local self; self,o=base(section,o,"Image",(o.Height or 120)+24)
    local s,sc=self.Session,self.Scope
    local img=UI.new(s,sc,"ImageLabel",{Parent=self.Root,Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,1,-23),BackgroundTransparency=1,ScaleType=E.ScaleType.Fit,Image=""})
    self.Render=function(v) img.Image=tostring(v) end
    return self:Set(o.Asset or "")
end
return C

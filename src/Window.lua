local U=import("Util")
local UI=import("UI")
local C=import("Controls")
local E=Enum
local Window={}; Window.__index=Window
local Tab={}; Tab.__index=Tab
local Page={}; Page.__index=Page
local Section={}; Section.__index=Section
local function options(o) return type(o)=="string" and {Name=o} or (o or {}) end
local function sz(w,h) return UDim2.fromOffset(w,h) end
local function label(s,scope,p,text,props,token) return UI.label(s,scope,p,text,props,token) end
function Window.new(s,o)
    o=options(o)
    local scope=s.Scope:Child()
    local self=setmetatable({Session=s,Scope=scope,Name=o.Name or "Axiom",Tabs={},Visible=true,Minimized=false,
        PreferredWidth=o.Width or 840,PreferredHeight=o.Height or 540,Position=nil,Dead=false},Window)
    self.Root=UI.frame(s,scope,s.Root,{Size=sz(840,540),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
        ClipsDescendants=true,ZIndex=1},"Canvas")
    UI.corner(s,scope,self.Root,12); UI.stroke(s,scope,self.Root)
    self.Header=UI.frame(s,scope,self.Root,{Size=UDim2.new(1,0,0,52),Active=true},"Surface")
    local mark=UI.frame(s,scope,self.Header,{Position=sz(15,18),Size=sz(6,17)},"Accent"); UI.corner(s,scope,mark,3)
    self.HeaderTitle=label(s,scope,self.Header,self.Name,{Position=sz(29,6),Size=UDim2.new(1,-250,0,24),Font=E.Font.GothamBold,TextSize=17})
    self.HeaderSub=label(s,scope,self.Header,o.Subtitle or "Workspace",{Position=sz(29,28),Size=UDim2.new(1,-250,0,17),TextSize=11},"Muted")
    self.SearchButton=UI.button(s,scope,self.Header,"Search   /",{Position=UDim2.new(1,-207,0,12),Size=sz(112,28)},function() s:OpenSearch(self) end)
    UI.button(s,scope,self.Header,"−",{Position=UDim2.new(1,-87,0,12),Size=sz(34,28)},function() self:Minimize(not self.Minimized) end)
    UI.button(s,scope,self.Header,"×",{Position=UDim2.new(1,-45,0,12),Size=sz(34,28)},function() self:SetVisible(false) end)
    self.Nav=UI.scroll(s,scope,self.Root,{Position=sz(8,60),Size=UDim2.new(0,164,1,-92)})
    self.NavLayout=UI.list(s,scope,self.Nav,5)
    self.Main=UI.frame(s,scope,self.Root,{Position=sz(182,60),Size=UDim2.new(1,-190,1,-92)})
    self.Footer=UI.frame(s,scope,self.Root,{Position=UDim2.new(0,0,1,-27),Size=UDim2.new(1,0,0,27)},"Surface")
    self.Status=label(s,scope,self.Footer,o.Status or "Ready",{Position=sz(12,0),Size=UDim2.new(1,-110,1,0),TextSize=11},"Muted")
    label(s,scope,self.Footer,"AXIOM / "..s.Version,{Position=UDim2.new(1,-123,0,0),Size=sz(102,27),TextSize=10,TextXAlignment=E.TextXAlignment.Right},"Muted")
    self.Grip=UI.button(s,scope,self.Root,"◢",{Position=UDim2.new(1,-20,1,-21),Size=sz(18,18),TextSize=10},nil,"Surface")
    local function viewport()
        local w,h=s.Root.AbsoluteSize.X,s.Root.AbsoluteSize.Y
        return math.max(1,w),math.max(1,h)
    end
    function self:_layout()
        if self.Dead then return end
        local vw,vh=viewport()
        if vw<=1 or vh<=1 then return end
        local w=math.min(math.max(self.PreferredWidth,320),math.max(1,vw-14))
        local fullHeight=math.min(math.max(self.PreferredHeight,260),math.max(1,vh-14))
        local h=self.Minimized and 52 or fullHeight
        self.Root.Size=sz(w,h)
        local compact=w<620
        self.Compact=compact
        self.HeaderTitle.Size=UDim2.new(1,compact and -167 or -250,0,24)
        self.HeaderSub.Size=self.HeaderTitle.Size-UDim2.fromOffset(0,7)
        self.SearchButton.Size=sz(compact and 36 or 112,28)
        self.SearchButton.Position=UDim2.new(1,compact and -129 or -207,0,12)
        self.SearchButton.Text=compact and "⌕" or "Search   /"
        self.Nav.Visible=not self.Minimized
        self.Main.Visible=not self.Minimized; self.Footer.Visible=not self.Minimized; self.Grip.Visible=not self.Minimized
        if compact then
            self.Nav.Position=sz(8,59); self.Nav.Size=UDim2.new(1,-16,0,40)
            self.NavLayout.FillDirection=E.FillDirection.Horizontal
            self.Nav.ScrollingDirection=E.ScrollingDirection.X; self.Nav.AutomaticCanvasSize=E.AutomaticSize.X
            self.Main.Position=sz(8,104); self.Main.Size=UDim2.new(1,-16,1,-134)
        else
            self.Nav.Position=sz(8,60); self.Nav.Size=UDim2.new(0,164,1,-92)
            self.NavLayout.FillDirection=E.FillDirection.Vertical
            self.Nav.ScrollingDirection=E.ScrollingDirection.Y; self.Nav.AutomaticCanvasSize=E.AutomaticSize.Y
            self.Main.Position=sz(182,60); self.Main.Size=UDim2.new(1,-190,1,-92)
        end
        for _,tab in ipairs(self.Tabs) do
            tab.Button.Size=compact and sz(120,33) or UDim2.new(1,-5,0,38)
            for _,page in ipairs(tab.Pages) do page:_layout() end
        end
        if self.Position then
            local function clampAxis(value,span,length)
                if length>=span then return span/2 end
                return U.clamp(value,length/2,span-length/2)
            end
            self.Position=Vector2.new(clampAxis(self.Position.X,vw,w),clampAxis(self.Position.Y,vh,h))
            self.Root.Position=UDim2.fromOffset(self.Position.X,self.Position.Y)
        end
    end
    scope:Connect(s.Root:GetPropertyChangedSignal("AbsoluteSize"),function() self:_layout() end)
    s.Input:Drag(scope,self.Header,function(p)
        if self.Dead then return end
        local start=self.Root.AbsolutePosition+self.Root.AbsoluteSize/2-s.Root.AbsolutePosition
        self:Focus()
        return function(pos) self.Position=start+Vector2.new(pos.X-p.X,pos.Y-p.Y); self:_layout() end
    end)
    s.Input:Drag(scope,self.Grip,function(p)
        local old=self.Root.AbsoluteSize
        return function(pos)
            self.PreferredWidth=old.X+2*(pos.X-p.X); self.PreferredHeight=old.Y+2*(pos.Y-p.Y); self:_layout()
        end
    end)
    scope:Connect(self.Root.InputBegan,function(i)
        if i.UserInputType==E.UserInputType.MouseButton1 or i.UserInputType==E.UserInputType.Touch then self:Focus() end
    end)
    table.insert(s.Windows,self)
    self:_layout(); self:Focus()
    return self
end
function Window:Focus()
    if self.Dead then return end
    self.Session:FocusWindow(self)
end
function Window:SetVisible(v)
    if self.Dead then return self end
    self.Visible=v~=false; self.Root.Visible=self.Visible
    if self.Visible then self:Focus() else self.Session.Input:CancelDrag() end
    return self
end
function Window:Toggle() return self:SetVisible(not self.Visible) end
function Window:Minimize(v)
    self.Minimized=v~=false; self:_layout(); return self
end
function Window:SetTitle(v) self.Name=tostring(v); self.HeaderTitle.Text=self.Name; return self end
function Window:SetStatus(v) self.Status.Text=tostring(v); return self end
function Window:SetSize(w,h) self.PreferredWidth=w; self.PreferredHeight=h; self:_layout(); return self end
function Window:Center() self.Position=nil; self.Root.Position=UDim2.fromScale(0.5,0.5); self:_layout(); return self end
function Window:Tab(o)
    assert(not self.Dead,"Window destroyed")
    o=options(o)
    local s,scope=self.Session,self.Scope:Child()
    local tab=setmetatable({Window=self,Session=s,Scope=scope,Name=o.Name or "Tab",Pages={},Dead=false},Tab)
    tab.Button=UI.button(s,scope,self.Nav,tab.Name,{LayoutOrder=#self.Tabs+1,Size=UDim2.new(1,-5,0,38),TextXAlignment=E.TextXAlignment.Left},function() tab:Select() end)
    UI.pad(s,scope,tab.Button,10,0)
    tab.Root=UI.frame(s,scope,self.Main,{Size=UDim2.fromScale(1,1),Visible=false})
    tab.Heading=label(s,scope,tab.Root,tab.Name,{Size=UDim2.new(1,0,0,28),Font=E.Font.GothamBold,TextSize=21})
    tab.Nav=UI.scroll(s,scope,tab.Root,{Position=sz(0,33),Size=UDim2.new(1,0,0,34)},true)
    UI.list(s,scope,tab.Nav,5,true)
    tab.Body=UI.frame(s,scope,tab.Root,{Position=sz(0,73),Size=UDim2.new(1,0,1,-73)})
    table.insert(self.Tabs,tab); self:_layout()
    if not self.ActiveTab then tab:Select() end
    return tab
end
Window.AddTab=Window.Tab
function Tab:Select()
    if self.Dead then return end
    local w=self.Window
    for _,t in ipairs(w.Tabs) do
        t.Root.Visible=t==self
        UI.styleButton(self.Session,t.Scope,t.Button,t==self and "Accent" or "Surface",t==self and "OnAccent" or "Text")
    end
    w.ActiveTab=self; w:SetStatus(self.Name)
    if self.ActivePage then self.ActivePage:Select() end
end
function Tab:Subtab(o)
    assert(not self.Dead,"Tab destroyed")
    o=options(o)
    local s,scope=self.Session,self.Scope:Child()
    local page=setmetatable({Tab=self,Session=s,Scope=scope,Name=o.Name or "General",Sections={},Dead=false},Page)
    page.Button=UI.button(s,scope,self.Nav,page.Name,{LayoutOrder=#self.Pages+1,Size=sz(114,29)},function() page:Select() end)
    page.Scroll=UI.scroll(s,scope,self.Body,{Size=UDim2.fromScale(1,1),Visible=false})
    page.Content=UI.frame(s,scope,page.Scroll,{Size=UDim2.new(1,-7,0,0),AutomaticSize=E.AutomaticSize.Y})
    page.Layout=UI.list(s,scope,page.Content,10,true)
    page.Left=UI.frame(s,scope,page.Content,{Size=UDim2.new(0.5,-5,0,0),AutomaticSize=E.AutomaticSize.Y,LayoutOrder=1})
    page.Right=UI.frame(s,scope,page.Content,{Size=UDim2.new(0.5,-5,0,0),AutomaticSize=E.AutomaticSize.Y,LayoutOrder=2})
    UI.list(s,scope,page.Left,10); UI.list(s,scope,page.Right,10)
    scope:Connect(page.Scroll:GetPropertyChangedSignal("AbsoluteSize"),function() page:_layout() end)
    table.insert(self.Pages,page); page:_layout()
    if not self.ActivePage then page:Select() end
    return page
end
Tab.AddSubtab=Tab.Subtab
function Page:_layout()
    if self.Dead then return end
    local w=self.Scroll.AbsoluteSize.X
    if w<1 then return end
    local two=w>=610
    self.Layout.FillDirection=two and E.FillDirection.Horizontal or E.FillDirection.Vertical
    self.Left.Size=UDim2.new(two and 0.5 or 1,two and -5 or 0,0,0)
    self.Right.Size=self.Left.Size
    self.Right.Visible=#self.Right:GetChildren()>1
end
function Page:Select()
    if self.Dead then return end
    self.Tab.ActivePage=self
    for _,p in ipairs(self.Tab.Pages) do
        p.Scroll.Visible=p==self
        UI.styleButton(self.Session,p.Scope,p.Button,p==self and "Accent" or "Raised",p==self and "OnAccent" or "Text")
    end
    self.Tab.Window:SetStatus(self.Tab.Name.."  /  "..self.Name)
end
function Tab:Section(o)
    if not self.DefaultPage or self.DefaultPage.Dead then self.DefaultPage=self:Subtab("General") end
    return self.DefaultPage:Section(o)
end
Tab.AddSection=Tab.Section; Tab.AddGroup=Tab.Section
function Page:Section(o)
    assert(not self.Dead,"Page destroyed")
    o=options(o)
    local s,scope=self.Session,self.Scope:Child()
    local name=o.Name or "Section"
    local right=o.Column=="Right" or o.Column==2
    local section=setmetatable({Page=self,Session=s,Scope=scope,Name=name,Controls={},Collapsed=false,Dead=false},Section)
    section.Root=UI.frame(s,scope,right and self.Right or self.Left,{Size=UDim2.new(1,0,0,0),AutomaticSize=E.AutomaticSize.Y,LayoutOrder=#self.Sections+1},"Surface")
    UI.corner(s,scope,section.Root,10); UI.stroke(s,scope,section.Root)
    UI.pad(s,scope,section.Root,12,9); UI.list(s,scope,section.Root,6)
    section.Header=UI.button(s,scope,section.Root,name.."  −",{Size=UDim2.new(1,0,0,29),LayoutOrder=1,TextXAlignment=E.TextXAlignment.Left},function() section:SetCollapsed(not section.Collapsed) end,"Surface")
    section.Body=UI.frame(s,scope,section.Root,{Size=UDim2.new(1,0,0,0),AutomaticSize=E.AutomaticSize.Y,LayoutOrder=2})
    UI.list(s,scope,section.Body,7)
    table.insert(self.Sections,section); self:_layout()
    if o.Collapsed then section:SetCollapsed(true) end
    return section
end
Page.AddSection=Page.Section; Page.AddGroup=Page.Section
function Section:SetCollapsed(v)
    self.Collapsed=v~=false; self.Body.Visible=not self.Collapsed
    self.Header.Text=self.Name..(self.Collapsed and "  +" or "  −")
    return self
end
function Section:SetVisible(v) self.Root.Visible=v~=false; return self end
function Section:Destroy()
    if self.Dead then return end
    self.Dead=true
    for i=#self.Controls,1,-1 do self.Controls[i]:Destroy() end
    U.remove(self.Page.Sections,self); self.Scope:Destroy(); self.Page:_layout()
end
function Page:Destroy()
    if self.Dead then return end
    self.Dead=true
    for i=#self.Sections,1,-1 do self.Sections[i]:Destroy() end
    local tab=self.Tab; U.remove(tab.Pages,self); self.Scope:Destroy()
    if tab.ActivePage==self then tab.ActivePage=nil; if tab.Pages[1] then tab.Pages[1]:Select() end end
end
function Tab:Destroy()
    if self.Dead then return end
    self.Dead=true
    for i=#self.Pages,1,-1 do self.Pages[i]:Destroy() end
    local window=self.Window; U.remove(window.Tabs,self); self.Scope:Destroy()
    if window.ActiveTab==self then window.ActiveTab=nil; if window.Tabs[1] then window.Tabs[1]:Select() end end
end
function Window:Destroy()
    if self.Dead then return end
    self.Dead=true
    for i=#self.Tabs,1,-1 do self.Tabs[i]:Destroy() end
    U.remove(self.Session.Windows,self)
    if self.Session.ActiveWindow==self then self.Session.ActiveWindow=self.Session.Windows[#self.Session.Windows] end
    self.Scope:Destroy()
end
local aliases={Input="Textbox",Combo="Dropdown",Colorpicker="ColorPicker",Bind="Keybind",RangeSlider="Range"}
for kind,fn in pairs(C) do
    Section[kind]=function(self,o) assert(not self.Dead,"Section destroyed"); return fn(self,o) end
    Section["Add"..kind]=Section[kind]
end
for alias,target in pairs(aliases) do Section[alias]=Section[target]; Section["Add"..alias]=Section[target] end
return Window

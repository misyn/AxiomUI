local UI=import("UI")
local U=import("Util")
local E=Enum
local O={}
local function sz(w,h) return UDim2.fromOffset(w,h) end
function O.setup(s)
    local sc=s.Scope
    s.Layer=UI.frame(s,sc,s.Root,{Size=UDim2.fromScale(1,1),ZIndex=100})
    s.ToastHolder=UI.frame(s,sc,s.Layer,{Position=UDim2.new(1,-12,1,-12),AnchorPoint=Vector2.new(1,1),Size=UDim2.new(0,310,0,0),AutomaticSize=E.AutomaticSize.Y,ZIndex=10})
    UI.list(s,sc,s.ToastHolder,8)
    s.Toasts={}
    s.Tooltip=UI.label(s,sc,s.Layer,"",{Position=sz(0,0),Size=sz(245,42),TextWrapped=true,TextTruncate=E.TextTruncate.None,
        BackgroundTransparency=0,Visible=false,ZIndex=25},"Text")
    s.Theme:Bind(s.Tooltip,"BackgroundColor3","Raised",sc); UI.corner(s,sc,s.Tooltip,8); UI.pad(s,sc,s.Tooltip,8,5); UI.stroke(s,sc,s.Tooltip)
    local function layout()
        s.ToastHolder.Size=UDim2.new(0,math.min(310,math.max(130,s.Root.AbsoluteSize.X-24)),0,0)
    end
    sc:Connect(s.Root:GetPropertyChangedSignal("AbsoluteSize"),layout); layout()
end
function O.attachTooltip(s,scope,target,text)
    local owner={}
    local generation=0
    local function hide()
        generation=generation+1
        if s.TooltipOwner==owner then s.Tooltip.Visible=false; s.TooltipOwner=nil end
    end
    scope:Connect(target.MouseEnter,function()
        generation=generation+1; local g=generation
        task.delay(0.45,function()
            if scope.dead or g~=generation or s.Dead or s.ModalScope then return end
            local p=s.Runtime.UIS:GetMouseLocation()-s.Root.AbsolutePosition
            s.Tooltip.Text=text
            s.Tooltip.Position=sz(U.clamp(p.X+12,0,math.max(0,s.Root.AbsoluteSize.X-250)),U.clamp(p.Y+18,0,math.max(0,s.Root.AbsoluteSize.Y-50)))
            s.TooltipOwner=owner; s.Tooltip.Visible=true
        end)
    end)
    scope:Connect(target.MouseLeave,hide); scope:Give(hide)
end
function O.notify(s,o)
    o=type(o)=="string" and {Message=o} or (o or {})
    if s.Dead then return end
    while #s.Toasts>=5 do s.Toasts[1]:Close() end
    local sc=s.Scope:Child()
    local toast={Scope=sc,Closed=false}
    s.Counter=s.Counter+1
    local root=UI.frame(s,sc,s.ToastHolder,{Size=UDim2.new(1,0,0,83),LayoutOrder=s.Counter},"Surface")
    UI.corner(s,sc,root,9); UI.stroke(s,sc,root)
    local tone=({Success="Success",Danger="Danger",Warning="Warning"})[o.Kind] or "Accent"
    local strip=UI.frame(s,sc,root,{Position=sz(0,10),Size=sz(4,63)},tone); UI.corner(s,sc,strip,2)
    UI.label(s,sc,root,o.Title or "Axiom",{Position=sz(14,8),Size=UDim2.new(1,-58,0,21),Font=E.Font.GothamBold})
    UI.label(s,sc,root,o.Message or "",{Position=sz(14,30),Size=UDim2.new(1,-30,0,35),TextWrapped=true,TextTruncate=E.TextTruncate.None,TextYAlignment=E.TextYAlignment.Top},"Muted")
    UI.button(s,sc,root,"×",{Position=UDim2.new(1,-34,0,7),Size=sz(27,25)},function() toast:Close() end,"Surface")
    local timer=UI.frame(s,sc,root,{Position=UDim2.new(0,14,1,-8),Size=UDim2.new(1,-28,0,3)},tone); UI.corner(s,sc,timer,2)
    function toast:Close()
        if self.Closed then return end
        self.Closed=true; U.remove(s.Toasts,self); sc:Destroy()
    end
    table.insert(s.Toasts,toast)
    local duration=o.Duration or 4
    if duration>0 then
        if not s.ReduceMotion then UI.animate(s,sc,timer,{Size=UDim2.new(0,0,0,3)},duration) end
        task.delay(duration,function() if not toast.Closed then toast:Close() end end)
    end
    return toast
end
function O.close(s)
    if s.ModalScope then local sc=s.ModalScope; s.ModalScope=nil; sc:Destroy() end
end
local function modal(s,title,w,h)
    O.close(s)
    local sc=s.Scope:Child(); s.ModalScope=sc
    s.Tooltip.Visible=false
    local backdrop=UI.new(s,sc,"TextButton",{Parent=s.Layer,Size=UDim2.fromScale(1,1),Text="",BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.4,AutoButtonColor=false,Selectable=false,ZIndex=30})
    sc:Connect(backdrop.Activated,function() O.close(s) end)
    local panel=UI.frame(s,sc,backdrop,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
        Size=sz(math.min(w,math.max(160,s.Root.AbsoluteSize.X-25)),math.min(h,math.max(120,s.Root.AbsoluteSize.Y-25))),Active=true,ZIndex=31},"Surface")
    UI.corner(s,sc,panel,12); UI.stroke(s,sc,panel)
    UI.label(s,sc,panel,title,{Position=sz(16,12),Size=UDim2.new(1,-62,0,27),Font=E.Font.GothamBold,TextSize=17})
    UI.button(s,sc,panel,"×",{Position=UDim2.new(1,-39,0,12),Size=sz(28,28)},function() O.close(s) end)
    s.Input:Bind(sc,function() return E.KeyCode.Escape end,function(down) if down then O.close(s) end end,true)
    return sc,panel
end
function O.confirm(s,o)
    local sc,p=modal(s,o.Title or "Confirm",380,180)
    UI.label(s,sc,p,o.Message or "Continue?",{Position=sz(16,49),Size=UDim2.new(1,-32,1,-104),TextWrapped=true,TextTruncate=E.TextTruncate.None,TextYAlignment=E.TextYAlignment.Top},"Muted")
    UI.button(s,sc,p,"Cancel",{Position=UDim2.new(0.5,-6,1,-43),AnchorPoint=Vector2.new(1,0),Size=sz(106,32)},function() O.close(s) end)
    local action=UI.button(s,sc,p,o.Action or "Continue",{Position=UDim2.new(0.5,6,1,-43),Size=sz(106,32)},function() O.close(s); U.safe(o.Callback) end)
    UI.styleButton(s,sc,action,"Accent","OnAccent")
end
function O.search(s,window)
    local sc,p=modal(s,"Find a control",500,420)
    local search=UI.textbox(s,sc,p,{Position=sz(16,48),Size=UDim2.new(1,-32,0,36),PlaceholderText="Search controls, sections, tabs…"})
    local list=UI.scroll(s,sc,p,{Position=sz(16,94),Size=UDim2.new(1,-32,1,-110)})
    UI.list(s,sc,list,5)
    local rows
    local function rebuild()
        if rows then rows:Destroy() end
        rows=sc:Child()
        local q=string.lower(search.Text)
        local matches={}
        for _,c in ipairs(s.Index) do
            local section=c.Section; local page=section.Page; local tab=page.Tab
            if not c.Dead and (not window or tab.Window==window) then
                local path=tab.Name.." / "..page.Name.." / "..section.Name
                if (c.Kind~="Separator" and c.Kind~="Custom") and string.find(string.lower(c.Name.." "..path.." "..(c.Flag or "")),q,1,true) then
                    table.insert(matches,{control=c,path=path})
                end
            end
        end
        for i,m in ipairs(matches) do
            if i>100 then break end
            local c=m.control
            local b=UI.button(s,rows,list,"",{LayoutOrder=i,Size=UDim2.new(1,-5,0,49)},function()
                if c.Dead then O.close(s); return end
                local sec=c.Section; local page=sec.Page; local tab=page.Tab; local w=tab.Window
                O.close(s); w:SetVisible(true); w:Minimize(false); tab:Select(); page:Select(); sec:SetCollapsed(false)
                task.defer(function()
                    if c.Dead then return end
                    local y=c.Root.AbsolutePosition.Y-page.Scroll.AbsolutePosition.Y+page.Scroll.CanvasPosition.Y
                    page.Scroll.CanvasPosition=Vector2.new(0,math.max(0,y-12))
                end)
            end)
            UI.label(s,rows,b,c.Name,{Position=sz(9,4),Size=UDim2.new(1,-18,0,22),Font=E.Font.GothamMedium})
            UI.label(s,rows,b,m.path,{Position=sz(9,26),Size=UDim2.new(1,-18,0,17),TextSize=11},"Muted")
        end
        if #matches==0 then UI.label(s,rows,list,"No matching controls",{Size=UDim2.new(1,0,0,36)},"Muted") end
    end
    sc:Connect(search:GetPropertyChangedSignal("Text"),rebuild); rebuild()
    if not s.Runtime.UIS.TouchEnabled then task.defer(function() if not sc.dead then search:CaptureFocus() end end) end
end
function O.watermark(s,o)
    o=o or {}
    local sc=s.Scope:Child()
    local w={Scope=sc,Visible=true}
    local root=UI.frame(s,sc,s.Layer,{Position=o.Position or UDim2.fromOffset(12,12),Size=sz(245,34),ZIndex=5,Active=true},"Surface")
    UI.corner(s,sc,root,8); UI.stroke(s,sc,root)
    local title=UI.label(s,sc,root,o.Name or "AXIOM",{Position=sz(10,0),Size=sz(95,34),Font=E.Font.GothamBold},"Accent")
    local info=UI.label(s,sc,root,"",{Position=sz(104,0),Size=UDim2.new(1,-112,1,0),TextSize=11},"Muted")
    local frames,elapsed=0,0
    sc:Connect(s.Runtime.Run.RenderStepped,function(dt)
        if not w.Visible then return end
        frames=frames+1; elapsed=elapsed+dt
        if elapsed>=0.5 then
            info.Text=string.format("%d FPS  •  %s",math.floor(frames/elapsed+0.5),os.date("%H:%M"))
            frames=0; elapsed=0
        end
    end)
    s.Input:Drag(sc,root,function(p)
        local start=root.AbsolutePosition-s.Root.AbsolutePosition
        return function(pos)
            local x=start.X+pos.X-p.X; local y=start.Y+pos.Y-p.Y
            root.Position=sz(U.clamp(x,0,math.max(0,s.Root.AbsoluteSize.X-root.AbsoluteSize.X)),U.clamp(y,0,math.max(0,s.Root.AbsoluteSize.Y-root.AbsoluteSize.Y)))
        end
    end)
    function w:SetVisible(v) self.Visible=v~=false; root.Visible=self.Visible; return self end
    function w:SetName(v) title.Text=tostring(v); return self end
    function w:Destroy() sc:Destroy() end
    return w
end
return O

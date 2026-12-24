local U=import("Util")
local UI={}
local E=Enum
function UI.new(session,scope,class,props,bindings)
    local obj=Instance.new(class)
    local parent=props and props.Parent
    for k,v in pairs(props or {}) do if k~="Parent" then obj[k]=v end end
    if scope then scope:Give(obj) end
    for prop,token in pairs(bindings or {}) do session.Theme:Bind(obj,prop,token,scope) end
    obj.Parent=parent
    return obj
end
function UI.corner(s,scope,parent,n)
    return UI.new(s,scope,"UICorner",{Parent=parent,CornerRadius=UDim.new(0,n or 8)})
end
function UI.stroke(s,scope,parent,token)
    return UI.new(s,scope,"UIStroke",{Parent=parent,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border},{Color=token or "Border"})
end
function UI.pad(s,scope,parent,x,y)
    return UI.new(s,scope,"UIPadding",{Parent=parent,PaddingLeft=UDim.new(0,x),PaddingRight=UDim.new(0,x),PaddingTop=UDim.new(0,y),PaddingBottom=UDim.new(0,y)})
end
function UI.list(s,scope,parent,gap,horizontal)
    return UI.new(s,scope,"UIListLayout",{Parent=parent,SortOrder=E.SortOrder.LayoutOrder,Padding=UDim.new(0,gap or 0),FillDirection=horizontal and E.FillDirection.Horizontal or E.FillDirection.Vertical})
end
function UI.frame(s,scope,parent,props,token)
    props=U.merge({Parent=parent,BorderSizePixel=0,BackgroundTransparency=token and 0 or 1},props)
    return UI.new(s,scope,"Frame",props,token and {BackgroundColor3=token} or nil)
end
function UI.label(s,scope,parent,text,props,token)
    props=U.merge({Parent=parent,BackgroundTransparency=1,BorderSizePixel=0,Text=tostring(text or ""),Font=E.Font.Gotham,TextSize=13,
        TextXAlignment=E.TextXAlignment.Left,TextYAlignment=E.TextYAlignment.Center,RichText=false,TextTruncate=E.TextTruncate.AtEnd},props)
    return UI.new(s,scope,"TextLabel",props,{TextColor3=token or "Text"})
end
function UI.button(s,scope,parent,text,props,fn,token)
    props=U.merge({Parent=parent,BackgroundTransparency=0,BorderSizePixel=0,Text=tostring(text or ""),Font=E.Font.GothamMedium,TextSize=13,
        AutoButtonColor=false,Selectable=true,TextTruncate=E.TextTruncate.AtEnd},props)
    local b=UI.new(s,scope,"TextButton",props,{BackgroundColor3=token or "Raised",TextColor3="Text"})
    UI.corner(s,scope,b,7)
    if fn then scope:Connect(b.Activated,fn) end
    local base=token or "Raised"
    scope:Connect(b.MouseEnter,function() s.Theme:Bind(b,"BackgroundColor3","Hover",scope) end)
    scope:Connect(b.MouseLeave,function() s.Theme:Bind(b,"BackgroundColor3",b:GetAttribute("AxiomBaseToken") or base,scope) end)
    b:SetAttribute("AxiomBaseToken",base)
    return b
end
function UI.styleButton(s,scope,b,token,textToken)
    b:SetAttribute("AxiomBaseToken",token)
    s.Theme:Bind(b,"BackgroundColor3",token,scope)
    s.Theme:Bind(b,"TextColor3",textToken or "Text",scope)
end
function UI.textbox(s,scope,parent,props)
    props=U.merge({Parent=parent,BorderSizePixel=0,BackgroundTransparency=0,Font=E.Font.Gotham,TextSize=13,
        ClearTextOnFocus=false,TextXAlignment=E.TextXAlignment.Left,Text="",PlaceholderText=""},props)
    local b=UI.new(s,scope,"TextBox",props,{BackgroundColor3="Raised",TextColor3="Text",PlaceholderColor3="Muted"})
    UI.corner(s,scope,b,7); UI.pad(s,scope,b,9,0)
    return b
end
function UI.scroll(s,scope,parent,props,horizontal)
    props=U.merge({Parent=parent,BorderSizePixel=0,BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(0,0),
        AutomaticCanvasSize=horizontal and E.AutomaticSize.X or E.AutomaticSize.Y,ScrollingDirection=horizontal and E.ScrollingDirection.X or E.ScrollingDirection.Y,
        ScrollBarThickness=4,ClipsDescendants=true,VerticalScrollBarInset=E.ScrollBarInset.ScrollBar},props)
    return UI.new(s,scope,"ScrollingFrame",props,{ScrollBarImageColor3="Border"})
end
function UI.animate(s,scope,instance,props,duration)
    if s.ReduceMotion then for k,v in pairs(props) do instance[k]=v end; return end
    if not s.AnimationOwners[instance] then
        s.AnimationOwners[instance]=true
        scope:Give(function()
            local active=s.Animations[instance]
            s.Animations[instance]=nil
            if active then pcall(function() active:Cancel(); active:Destroy() end) end
            s.AnimationOwners[instance]=nil
        end)
    end
    local old=s.Animations[instance]
    if old then old:Cancel() end
    local tween=s.Runtime.Tween:Create(instance,TweenInfo.new(duration or 0.16,E.EasingStyle.Quad,E.EasingDirection.Out),props)
    s.Animations[instance]=tween
    local connection
    connection=tween.Completed:Connect(function()
        if s.Animations[instance]==tween then s.Animations[instance]=nil end
        connection:Disconnect(); pcall(function() tween:Destroy() end)
    end)
    tween:Play()
end
return UI

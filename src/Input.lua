local U=import("Util")
local Input={}
Input.__index=Input
local E=Enum
function Input.new(runtime,scope)
    local self=setmetatable({runtime=runtime,scope=scope:Child(),keys={},drag=nil,capture=nil,chords={},pressed={}},Input)
    local u=runtime.UIS
    self.scope:Connect(u.InputBegan,function(i,gp)
        local key=i.KeyCode
        if self.capture and key~=E.KeyCode.Unknown then
            local c=self.capture; self.capture=nil; c.scope:Remove(c.cleanup); U.safe(c.finish,key==E.KeyCode.Escape and E.KeyCode.Unknown or key)
            return
        end
        self.pressed[key]=true
        local blocked=gp or u:GetFocusedTextBox()~=nil
        local snapshot={}
        for token,entry in pairs(self.keys) do snapshot[token]=entry end
        for token,entry in pairs(snapshot) do
            if self.keys[token] and (not blocked or entry.allowProcessed) and entry.key()==key and key~=E.KeyCode.Unknown then U.safe(entry.fn,true) end
        end
        for _,c in pairs(self.chords) do
            if not blocked and not c.active and self.pressed[c.a] and self.pressed[c.b] then c.active=true; U.safe(c.fn) end
        end
    end)
    self.scope:Connect(u.InputEnded,function(i)
        self.pressed[i.KeyCode]=nil
        for _,c in pairs(self.chords) do if i.KeyCode==c.a or i.KeyCode==c.b then c.active=false end end
        for _,entry in pairs(self.keys) do if entry.key()==i.KeyCode then U.safe(entry.fn,false) end end
        local d=self.drag
        if d and (i==d.pointer or (d.mouse and i.UserInputType==E.UserInputType.MouseButton1)) then self:CancelDrag() end
    end)
    self.scope:Connect(u.InputChanged,function(i)
        local d=self.drag
        if d and ((d.mouse and i.UserInputType==E.UserInputType.MouseMovement) or i==d.pointer) then U.safe(d.move,i.Position) end
    end)
    self.scope:Connect(u.WindowFocusReleased,function()
        self:CancelDrag(); self.pressed={}
        for _,c in pairs(self.chords) do c.active=false end
        for _,entry in pairs(self.keys) do U.safe(entry.fn,false) end
    end)
    return self
end
function Input:Bind(scope,key,fn,allowProcessed)
    local token={}
    self.keys[token]={key=key,fn=fn,allowProcessed=allowProcessed}
    scope:Give(function() self.keys[token]=nil end)
end
function Input:Chord(scope,a,b,fn)
    local token={}
    self.chords[token]={a=a,b=b,fn=fn,active=false}
    scope:Give(function() self.chords[token]=nil end)
end
function Input:Capture(scope,finish,cancel)
    if self.capture then
        local old=self.capture; self.capture=nil
        old.scope:Remove(old.cleanup); U.safe(old.cancel)
    end
    local c={finish=finish,cancel=cancel,scope=scope}
    c.cleanup=function() if self.capture==c then self.capture=nil; U.safe(cancel) end end
    self.capture=c
    scope:Give(c.cleanup)
end
function Input:CancelDrag()
    local d=self.drag; self.drag=nil
    if d then U.safe(d.finish) end
end
function Input:Drag(scope,gui,start)
    scope:Connect(gui.InputBegan,function(i)
        local mouse=i.UserInputType==E.UserInputType.MouseButton1
        if not mouse and i.UserInputType~=E.UserInputType.Touch then return end
        self:CancelDrag()
        local move,finish=start(i.Position)
        if move then
            self.drag={pointer=i,mouse=mouse,move=move,finish=finish,owner=scope}
        end
    end)
    scope:Give(function() if self.drag and self.drag.owner==scope then self:CancelDrag() end end)
end
function Input:Destroy()
    self:CancelDrag()
    if self.capture then self.capture.scope:Remove(self.capture.cleanup); U.safe(self.capture.cancel) end
    self.capture=nil; self.keys={}; self.chords={}; self.scope:Destroy()
end
return Input

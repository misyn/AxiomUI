local U=import("Util")
local Signal={}
Signal.__index=Signal
function Signal.new() return setmetatable({listeners={},dead=false},Signal) end
function Signal:Connect(fn)
    assert(not self.dead,"Signal destroyed")
    assert(type(fn)=="function","Expected function")
    local signal=self
    local c={Connected=true}
    function c:Disconnect()
        if not self.Connected then return end
        self.Connected=false
        signal.listeners[self]=nil
    end
    self.listeners[c]=fn
    return c
end
function Signal:Fire(...)
    if self.dead then return end
    local snapshot={}
    for c,fn in pairs(self.listeners) do snapshot[c]=fn end
    for c,fn in pairs(snapshot) do if c.Connected then U.safe(fn,...) end end
end
function Signal:Once(fn)
    local c
    c=self:Connect(function(...) c:Disconnect(); fn(...) end)
    return c
end
function Signal:Destroy()
    if self.dead then return end
    self.dead=true
    for c in pairs(self.listeners) do c.Connected=false end
    self.listeners={}
end
return Signal

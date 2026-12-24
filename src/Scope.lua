local Scope={}
Scope.__index=Scope
function Scope.new() return setmetatable({items={},dead=false},Scope) end
local function dispose(item)
    local t=typeof(item)
    if t=="RBXScriptConnection" then item:Disconnect()
    elseif t=="Instance" then item:Destroy()
    elseif type(item)=="function" then item()
    elseif type(item)=="table" and item.Destroy then item:Destroy()
    elseif type(item)=="table" and item.Disconnect then item:Disconnect()
    elseif t=="thread" and task and task.cancel then task.cancel(item) end
end
function Scope:Give(item)
    if self.dead then pcall(dispose,item) else table.insert(self.items,item) end
    return item
end
function Scope:Remove(item)
    for i=#self.items,1,-1 do if self.items[i]==item then table.remove(self.items,i); return true end end
    return false
end
function Scope:Connect(signal,fn) return self:Give(signal:Connect(fn)) end
function Scope:Child()
    local child=Scope.new()
    self:Give(child)
    child:Give(function() self:Remove(child) end)
    return child
end
function Scope:Destroy()
    if self.dead then return end
    self.dead=true
    local items=self.items
    self.items={}
    for i=#items,1,-1 do pcall(dispose,items[i]) end
end
return Scope

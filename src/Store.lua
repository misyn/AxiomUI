local U=import("Util")
local Signal=import("Signal")
local Store={}
Store.__index=Store
function Store.new()
    return setmetatable({entries={},Changed=Signal.new(),BatchChanged=Signal.new(),dead=false},Store)
end
function Store:Register(flag,default,normalize,persist)
    assert(not self.dead,"Store destroyed")
    assert(type(flag)=="string" and #flag>0,"Flag must be nonempty")
    assert(not self.entries[flag],"Duplicate flag: "..flag)
    local value=normalize(U.copy(default))
    self.entries[flag]={value=U.copy(value),default=U.copy(value),normalize=normalize,persist=persist~=false,signal=Signal.new()}
    return self.entries[flag].signal
end
function Store:Get(flag)
    local e=self.entries[flag]
    return e and U.copy(e.value)
end
function Store:Subscribe(flag,fn)
    assert(self.entries[flag],"Unknown flag: "..tostring(flag))
    return self.entries[flag].signal:Connect(fn)
end
function Store:_commit(changes,source,silent)
    -- Commit all values before notifying so dependent controls see a coherent snapshot.
    local touched={}
    for _,c in ipairs(changes) do
        local e=self.entries[c.flag]
        if not U.equal(e.value,c.value) then
            local old=U.copy(e.value)
            e.value=U.copy(c.value)
            table.insert(touched,{flag=c.flag,value=U.copy(e.value),old=old})
        end
    end
    for _,c in ipairs(touched) do
        local e=self.entries[c.flag]
        if e and U.equal(e.value,c.value) then
            e.signal:Fire(U.copy(c.value),U.copy(c.old),source,silent==true)
            if self.entries[c.flag]==e and U.equal(e.value,c.value) then
                self.Changed:Fire(c.flag,U.copy(c.value),U.copy(c.old),source,silent==true)
            end
        end
    end
    if #touched>0 then self.BatchChanged:Fire(U.copy(touched),source,silent==true) end
    return #touched
end
function Store:Set(flag,value,source,silent)
    assert(not self.dead,"Store destroyed")
    local e=assert(self.entries[flag],"Unknown flag: "..tostring(flag))
    local normalized=e.normalize(U.copy(value))
    return self:_commit({{flag=flag,value=normalized}},source or "api",silent)
end
function Store:Apply(values,source,silent)
    assert(type(values)=="table","Expected a flag table")
    local staged={}
    for flag,value in pairs(values) do
        local e=self.entries[flag]
        if e then table.insert(staged,{flag=flag,value=e.normalize(U.copy(value))}) end
    end
    table.sort(staged,function(a,b) return a.flag<b.flag end)
    return self:_commit(staged,source or "batch",silent)
end
function Store:Snapshot(persistentOnly)
    local out={}
    for flag,e in pairs(self.entries) do if not persistentOnly or e.persist then out[flag]=U.copy(e.value) end end
    return out
end
function Store:Reset(silent)
    local values={}
    for flag,e in pairs(self.entries) do values[flag]=U.copy(e.default) end
    return self:Apply(values,"reset",silent)
end
function Store:Remove(flag)
    local e=self.entries[flag]
    if e then e.signal:Destroy(); self.entries[flag]=nil end
end
function Store:Destroy()
    if self.dead then return end
    self.dead=true
    for flag in pairs(self.entries) do self:Remove(flag) end
    self.Changed:Destroy(); self.BatchChanged:Destroy()
end
return Store

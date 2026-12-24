local U=import("Util")
local Config={}
Config.__index=Config
function Config.new(session,namespace,options)
    options=options or {}
    assert(U.profileName(namespace),"Invalid configuration namespace")
    local self=setmetatable({session=session,root="AxiomUI",path="AxiomUI/"..namespace,localData={},active=nil,
        adapter=session.Runtime.Files,version=options.Version or 1,migrate=options.Migrate,delay=options.Delay or 0.5,dirty=0},Config)
    if self.adapter then
        pcall(function()
            self.adapter.mkdir(self.root)
        end)
        -- Existing directories may cause some adapters to throw; verify by actual operations later.
        pcall(self.adapter.mkdir,self.path)
    end
    session.Scope:Give(session.Store.BatchChanged:Connect(function(_,source,silent)
        if self.active and source~="profile" and not self.dead then
            self.dirty=self.dirty+1
            local generation=self.dirty
            task.delay(self.delay,function()
                if not self.dead and self.active and self.dirty==generation then
                    local ok,err=self:Save(self.active)
                    if not ok then warn("[AxiomUI] Autosave: "..tostring(err)) end
                end
            end)
        end
    end))
    return self
end
function Config:_path(name)
    assert(U.profileName(name),"Profile names: 1-64 letters, digits, underscores, hyphens")
    return self.path.."/"..name..".json"
end
function Config:Export()
    return self.session.Runtime.Http:JSONEncode({format="axiom.profile",version=self.version,flags=U.encode(self.session.Store:Snapshot(true))})
end
function Config:Import(json,silent)
    local ok,result=pcall(function()
        assert(type(json)=="string" and #json<=1024*1024,"Invalid or oversized configuration")
        local payload=self.session.Runtime.Http:JSONDecode(json)
        assert(type(payload)=="table" and payload.format=="axiom.profile" and type(payload.flags)=="table","Not an Axiom profile")
        if payload.version~=self.version then
            assert(self.migrate,"Unsupported profile version")
            payload=self.migrate(payload,self.version)
            assert(type(payload)=="table" and payload.version==self.version and type(payload.flags)=="table","Migration failed")
        end
        local flags=U.decode(payload.flags)
        local filtered={}
        for name,value in pairs(flags) do
            local e=self.session.Store.entries[name]
            if e and e.persist then filtered[name]=value end
        end
        return self.session.Store:Apply(filtered,"profile",silent)
    end)
    return ok,result
end
function Config:Save(name)
    return pcall(function()
        local path=self:_path(name)
        local json=self:Export()
        if self.adapter then self.adapter.write(path,json) end
        self.localData[name]=json
        return name
    end)
end
function Config:Load(name,silent)
    local ok,json=pcall(function()
        local path=self:_path(name)
        if self.adapter and self.adapter.exists(path) then return self.adapter.read(path) end
        assert(self.localData[name],"Profile not found")
        return self.localData[name]
    end)
    if not ok then return false,json end
    return self:Import(json,silent)
end
function Config:Delete(name)
    if self.active==name then self:AutoSave(nil) end
    return pcall(function()
        local path=self:_path(name)
        if self.adapter and self.adapter.exists(path) then
            assert(self.adapter.delete,"File deletion unsupported")
            self.adapter.delete(path)
        end
        self.localData[name]=nil
    end)
end
function Config:List()
    local found={}
    for name in pairs(self.localData) do found[name]=true end
    if self.adapter and self.adapter.list then
        local ok,paths=pcall(self.adapter.list,self.path)
        if ok and type(paths)=="table" then
            for _,path in ipairs(paths) do
                local name=tostring(path):match("([^/\\]+)%.json$")
                if name and U.profileName(name) then found[name]=true end
            end
        end
    end
    local result={}
    for name in pairs(found) do table.insert(result,name) end
    table.sort(result); return result
end
function Config:AutoSave(name)
    if name~=nil then self:_path(name) end
    if self.active and self.active~=name then self:Save(self.active) end
    self.dirty=self.dirty+1; self.active=name
end
function Config:Destroy()
    if self.dead then return end
    self.dead=true
    if self.active then
        local ok,err=self:Save(self.active)
        if not ok then warn("[AxiomUI] Final save: "..tostring(err)) end
    end
    self.active=nil
end
return Config

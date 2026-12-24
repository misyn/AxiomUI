local Util = {}
function Util.copy(value)
    if type(value) ~= "table" or typeof(value) ~= "table" then return value end
    local out = {}
    for k,v in pairs(value) do out[k] = Util.copy(v) end
    return out
end
function Util.equal(a,b)
    if a == b then return true end
    if typeof(a) ~= "table" or typeof(b) ~= "table" then return false end
    for k,v in pairs(a) do if not Util.equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
function Util.merge(a,b)
    local out = Util.copy(a or {})
    for k,v in pairs(b or {}) do out[k] = Util.copy(v) end
    return out
end
function Util.clamp(n,a,b) return math.max(a,math.min(b,n)) end
function Util.finite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end
function Util.round(n,min,max,step)
    if not Util.finite(n) then error("Expected finite number", 2) end
    if n <= min then return min end
    if n >= max then return max end
    return Util.clamp(min+math.floor((n-min)/step+0.5)*step,min,max)
end
function Util.safe(fn,...)
    if not fn then return true end
    local ok,result=pcall(fn,...)
    if not ok then warn("[AxiomUI] "..tostring(result)) end
    return ok,result
end
function Util.remove(array,item)
    for i=#array,1,-1 do if array[i]==item then table.remove(array,i); return true end end
    return false
end
function Util.name(value)
    return tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
end
function Util.profileName(value)
    return type(value)=="string" and #value>0 and #value<=64 and value:match("^[%w_%-]+$")~=nil
end
function Util.encode(v)
    local t=typeof(v)
    if t=="Color3" then return {__axiom="color", r=v.R,g=v.G,b=v.B} end
    if t=="EnumItem" then return {__axiom="enum", name=v.Name, enum=tostring(v.EnumType)} end
    if t=="table" then
        local out={}
        for k,x in pairs(v) do out[k]=Util.encode(x) end
        return out
    end
    if t=="string" or t=="boolean" or t=="number" or v==nil then return v end
    error("Unsupported persisted type: "..t)
end
function Util.decode(v)
    if type(v)~="table" then return v end
    if v.__axiom=="color" then
        assert(Util.finite(v.r) and Util.finite(v.g) and Util.finite(v.b),"Malformed color")
        return Color3.new(Util.clamp(v.r,0,1),Util.clamp(v.g,0,1),Util.clamp(v.b,0,1))
    end
    if v.__axiom=="enum" then
        assert(v.enum=="Enum.KeyCode","Unsupported enum")
        local key=Enum.KeyCode[v.name]
        assert(key,"Unknown key")
        return key
    end
    local out={}
    for k,x in pairs(v) do out[k]=Util.decode(x) end
    return out
end
return Util

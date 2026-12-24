local U=import("Util")
local Signal=import("Signal")
local C=Color3.fromRGB
local Theme={}
Theme.__index=Theme
Theme.Presets={
    Graphite={Canvas=C(17,19,24),Surface=C(24,27,34),Raised=C(33,37,46),Hover=C(43,48,59),Border=C(52,57,70),Text=C(241,244,250),Muted=C(155,166,184),Accent=C(166,151,255),OnAccent=C(20,19,32),Success=C(98,215,168),Danger=C(255,111,135),Warning=C(255,196,113)},
    Linen={Canvas=C(236,238,244),Surface=C(250,251,253),Raised=C(229,232,239),Hover=C(213,219,230),Border=C(196,203,216),Text=C(31,37,51),Muted=C(84,97,119),Accent=C(83,69,199),OnAccent=C(255,255,255),Success=C(21,129,81),Danger=C(185,46,68),Warning=C(151,98,15)},
    Ocean={Canvas=C(11,25,36),Surface=C(17,34,47),Raised=C(24,47,63),Hover=C(32,61,79),Border=C(44,75,91),Text=C(225,244,249),Muted=C(132,177,191),Accent=C(90,219,223),OnAccent=C(12,39,46),Success=C(98,215,168),Danger=C(255,111,135),Warning=C(255,196,113)},
    Ember={Canvas=C(25,18,22),Surface=C(35,25,30),Raised=C(48,34,40),Hover=C(59,43,49),Border=C(77,54,60),Text=C(255,239,234),Muted=C(194,154,154),Accent=C(255,145,112),OnAccent=C(40,18,14),Success=C(115,215,153),Danger=C(255,96,126),Warning=C(250,193,100)}
}
function Theme.new(preset,overrides)
    local self=setmetatable({Tokens=U.merge(Theme.Presets[preset] or Theme.Presets.Graphite,{}),Name=Theme.Presets[preset] and preset or "Graphite",Bindings={},Changed=Signal.new()},Theme)
    self:Patch(overrides or {})
    return self
end
function Theme:Bind(instance,prop,token,scope)
    assert(self.Tokens[token]~=nil,"Unknown theme token: "..tostring(token))
    local by=self.Bindings[instance]
    if not by then
        by={}; self.Bindings[instance]=by
        if scope then scope:Give(function() self.Bindings[instance]=nil end) end
    end
    by[prop]=token
    instance[prop]=self.Tokens[token]
end
function Theme:Patch(tokens)
    for k,v in pairs(tokens) do assert(self.Tokens[k]~=nil and typeof(v)=="Color3","Invalid theme token: "..tostring(k)) end
    for k,v in pairs(tokens) do self.Tokens[k]=v end
    for instance,props in pairs(self.Bindings) do
        for prop,key in pairs(props) do pcall(function() instance[prop]=self.Tokens[key] end) end
    end
    self.Changed:Fire(U.copy(self.Tokens))
end
function Theme:Use(name)
    assert(Theme.Presets[name],"Unknown theme: "..tostring(name))
    self.Name=name; self:Patch(Theme.Presets[name])
end
function Theme:Destroy() self.Bindings={}; self.Changed:Destroy() end
return Theme

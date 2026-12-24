local U=import("Util")
local Settings={}
function Settings.mount(s,window,o)
    o=o or {}
    local prefix=o.Prefix or "_axiom_settings."
    local tab=window:Tab(o.Name or "Settings")
    local page=tab:Subtab("Appearance")
    local style=page:Section("Appearance")
    local themeNames={}
    for k in pairs(s.Theme.Presets) do table.insert(themeNames,k) end
    table.sort(themeNames)
    local accent
    style:Dropdown({Name="Theme",Flag=prefix.."theme",Values=themeNames,Default=o.Theme or s.Theme.Name,Callback=function(v,source)
        s:SetTheme(v)
        if accent then
            if source=="profile" or source=="reset" or source=="batch" then s:PatchTheme({Accent=accent:Get()})
            else accent:Set(s.Theme.Tokens.Accent,true) end
        end
    end})
    accent=style:ColorPicker({Name="Accent",Flag=prefix.."accent",Default=s.Theme.Tokens.Accent,Callback=function(v) s:PatchTheme({Accent=v}) end})
    style:Toggle({Name="Reduce motion",Flag=prefix.."motion",Default=s.ReduceMotion,Callback=function(v) s:SetReduceMotion(v) end})
    style:Keybind({Name="Menu shortcut",Flag=prefix.."key",Default=s.MenuKey,Callback=function(v) s:SetToggleKey(v) end})
    local layout=page:Section({Name="Window",Column="Right"})
    layout:Button({Name="Center window",Callback=function() window:Center() end})
    layout:Button({Name="Reset size",Callback=function() window:SetSize(840,540); window:Center() end})
    local watermark=s:Watermark({Name=o.WatermarkName or window.Name})
    watermark:SetVisible(false)
    layout:Toggle({Name="Show watermark",Flag=prefix.."watermark",Default=false,Callback=function(v) watermark:SetVisible(v) end})
    if o.AllowUnload~=false then layout:Button({Name="Unload UI",Confirm="Close this session and release UI resources?",Callback=function() s:Destroy() end}) end
    local profiles=tab:Subtab("Profiles")
    local p=profiles:Section("Configuration")
    local loader=p:Dropdown({Name="Saved profile",Values=s.Config:List(),Persistent=false})
    local entry=p:Textbox({Name="Profile name",Default="Default",MaxLength=64,Persistent=false})
    local function report(ok,value)
        s:Notify({Title=ok and "Profile updated" or "Profile error",Message=tostring(value or "Done"),Kind=ok and "Success" or "Danger"})
    end
    p:Button({Name="Save profile",Callback=function()
        local ok,err=s.Config:Save(entry:Get()); report(ok,err)
        if ok then loader:Refresh(s.Config:List()); loader:Set(entry:Get()) end
    end})
    p:Button({Name="Load profile",Callback=function()
        local chosen=loader:Get(); local ok,err=s.Config:Load(chosen)
        if ok then entry:Set(chosen); report(ok,chosen) else report(ok,err) end
    end})
    p:Button({Name="Delete profile",Confirm="Delete the selected profile?",Callback=function()
        local ok,err=s.Config:Delete(loader:Get()); report(ok,err); loader:Refresh(s.Config:List())
    end})
    p:Toggle({Name="Autosave to profile name",Default=false,Persistent=false,Callback=function(v)
        if v then
            local ok,err=pcall(function() s.Config:AutoSave(entry:Get()) end)
            if not ok then report(false,err) end
        else s.Config:AutoSave(nil) end
    end})
    p:Paragraph({Name="Storage",Text=s.Runtime.Capabilities.FileStorage and "Local profile files are available." or "Memory-only profiles. Export JSON for persistence."})
    local portability=profiles:Section({Name="JSON exchange",Column="Right"})
    local json=portability:Textbox({Name="Profile JSON",Multiline=true,Persistent=false})
    portability:Button({Name="Export to text",Callback=function() local ok,data=pcall(function() return s.Config:Export() end); if ok then json:Set(data) else report(false,data) end end})
    portability:Button({Name="Import from text",Confirm="Apply this profile to registered flags?",Callback=function() report(s.Config:Import(json:Get())) end})
    local advanced=tab:Subtab("Diagnostics")
    local diag=advanced:Section("Session")
    local display=diag:Table({Name="Runtime details",Columns={"Property","Value"},Height=240})
    local function refresh()
        local info=s:GetDiagnostics()
        local rows={{"Version",info.Version},{"Windows",info.Windows},{"Controls",info.Controls},{"Flags",info.Flags},{"Animations",info.ActiveAnimations}}
        for k,v in pairs(info.Capabilities) do table.insert(rows,{k,tostring(v)}) end
        display:Set(rows)
    end
    diag:Button({Name="Refresh diagnostics",Callback=refresh})
    refresh()
    return tab
end
return Settings

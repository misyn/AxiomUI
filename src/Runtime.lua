local Runtime={}
function Runtime.new(options)
    options=options or {}
    local Players=game:GetService("Players")
    local player=Players.LocalPlayer
    assert(player,"AxiomUI is a client library")
    local parent=options.Parent or player:WaitForChild("PlayerGui",15)
    assert(parent,"PlayerGui not ready; pass Parent explicitly")
    local adapter=options.FileAdapter
    if not adapter then
        -- Optional executor filesystem capabilities. Never required for UI mounting.
        local rf,wf,ff,cf,lf,df=readfile,writefile,isfile,makefolder,listfiles,delfile
        if type(rf)=="function" and type(wf)=="function" and type(ff)=="function" and type(cf)=="function" then
            adapter={
                read=rf,write=wf,exists=ff, mkdir=cf,
                list=type(lf)=="function" and lf or nil,
                delete=type(df)=="function" and df or nil
            }
        end
    end
    return {
        Parent=parent,Player=player,Files=adapter,
        UIS=game:GetService("UserInputService"),Gui=game:GetService("GuiService"),
        Tween=game:GetService("TweenService"),Http=game:GetService("HttpService"),
        Run=game:GetService("RunService"),
        Capabilities={FileStorage=adapter~=nil,Touch=game:GetService("UserInputService").TouchEnabled,
            Keyboard=game:GetService("UserInputService").KeyboardEnabled,
            Gamepad=game:GetService("UserInputService").GamepadEnabled,
            Studio=game:GetService("RunService"):IsStudio()}
    }
end
return Runtime

-- Place dist/AxiomUI.luau into a ModuleScript named AxiomUI in ReplicatedStorage.
-- Put this LocalScript in StarterPlayerScripts.
local Axiom=require(game:GetService("ReplicatedStorage"):WaitForChild("AxiomUI"))
local ui=Axiom.new({Namespace="StudioExample"})
local w=ui:Window({Name="Studio example"})
local t=w:Tab("Main")
local section=t:Section("Settings")
section:Toggle({Name="Enabled",Flag="enabled",Default=true,Callback=print})
section:Slider({Name="Volume",Flag="volume",Default=50,Min=0,Max=100,Callback=print})
ui:MountSettings(w)

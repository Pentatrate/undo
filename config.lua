if not utilitools then imgui.Text("Utilitools is disabled") return end
local configHelpers = utilitools.configHelpers
if configHelpers.setMod(mod) then return end

configHelpers.input("tooltips")
configHelpers.presets.menuButtons()
configHelpers.presets.updateOptions()

imgui.Separator()

configHelpers.input("undoHistory")
configHelpers.input("groupTimeDifference", nil, nil, "%.3f")

imgui.Separator()

configHelpers.input("undoMultiple")
configHelpers.input("redoMultiple")
configHelpers.input("undoSingle")
configHelpers.input("redoSingle")

imgui.Separator()

configHelpers.input("hideVanillaUndo")

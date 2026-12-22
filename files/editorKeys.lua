return {
	undoSingle = function() utilitools.files.undo.undo.keybind(true, false) end,
	redoSingle = function() utilitools.files.undo.undo.keybind(false, false) end,
	undoMultiple = function() utilitools.files.undo.undo.keybind(true, true) end,
	redoMultiple = function() utilitools.files.undo.undo.keybind(false, true) end
}
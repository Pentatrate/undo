return {
	tooltips = {
		type = "combo",
		name = "Tooltips",
		tooltips = { short = "Tooltip length when hovering" },
		values = { "long", "short", "none" },
		valueTooltips = {
			{ long = "When hovering over menu options, display a detailed tooltip", short = "Display detailed tooltip" },
			{ short = "Shorten tooltip" }
		},
		default = "long"
	},

	undoHistory = {
		type = "bool",
		name = "Undo History",
		tooltips = { short = "Shows all changes with the ability to jump between them" },
		default = true,
		off = false
	},
	groupTimeDifference = {
		type = "float",
		name = "Group Time Diff",
		tooltips = { long = "Grouped changes (that get undone/redone in one ctrl button press) have this much time difference to the next change in seconds", short = "Minimum time difference for a undo/redo change group to form" },
		default = 0.5
	},

	undoMultiple = {
		type = "key",
		name = "Undo Hotkey",
		tooltips = { long = "Hotkey to undo (default: ctrl + z)", short = "Undo multiple changes" },
		default = { { { ["bind:ctrl"] = true }, "key:z" } },
		off = {}
	},
	redoMultiple = {
		type = "key",
		name = "Redo Hotkey",
		tooltips = { long = "Hotkey to redo (default: ctrl + shift + z)", short = "Redo multiple changes" },
		default = { { { ["bind:ctrl"] = true, ["bind:shift"] = true }, "key:z" } },
		off = {}
	},
	undoSingle = {
		type = "key",
		name = "Undo Single Hotkey",
		tooltips = { long = "Hotkey to undo a single change (default: z)", short = "Undo single change" },
		default = { { {}, "key:z" } },
		off = {}
	},
	redoSingle = {
		type = "key",
		name = "Redo Single Hotkey",
		tooltips = { long = "Hotkey to redo a single change (default: shift + z)", short = "Redo single change" },
		default = { { { ["bind:shift"] = true }, "key:z" } },
		off = {}
	},

	hideVanillaUndo = {
		type = "bool",
		name = "Hide Vanilla Undo",
		tooltips = { short = "Hide the vanilla undo/redo window" },
		default = false,
		off = false
	}
}

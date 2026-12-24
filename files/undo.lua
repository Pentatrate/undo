local undo = {
	changes = {},
	index = 0,
	lastCheck = 0,
	indexOf = {},
	undoing = false
}
--[[
	linkFiles = {
		eventVisuals = true,
		eventStacking = true,
		easing = true,
		biggestBeat = true,
		eventGroups = true,
		tag = true,
		moreSuggestions = true,
		eventPacking = true,
		undo = true
	}
]]

function undo.dontTrack(func)
	if type(func) ~= "function" then return end
	undo.undoing = true func() undo.undoing = false
end
function undo.keyTracked(k) return true end
function undo.areSimilar(list1, list2, doReason, dontRepeat, path, realPath)
	if type(path or "") ~= "string" then modwarn(mod, "undo.areSimilar: invalid path", path) path = nil end
	if type(realPath or {}) ~= "table" then modwarn(mod, "undo.areSimilar: invalid realPath", realPath) realPath = nil end
	if type(dontRepeat or {}) ~= "table" then modwarn(mod, "undo.areSimilar: invalid dontRepeat", dontRepeat) dontRepeat = nil end
	path, realPath, dontRepeat = path or "base", realPath or {}, dontRepeat or {}
	dontRepeat[list1], dontRepeat[list2] = path .. " (A)", path .. " (B)"

	local reason = doReason and ({ readableTable = {}, changeTable = {}, log = nil, single = "" })[doReason]
	local singleChange = not doReason or ({ readableTable = false, changeTable = false, log = true, single = true })[doReason]

	local function addReason(path, realPath, text, key, value, value2, additional, additional2, overrideAdd) -- always returns true
		if not doReason then return true end
		local add
		if overrideAdd then add = overrideAdd else
			add = "[" .. path .. "] " .. tostring(text) .. ": " .. tostring(key)
			if value ~= nil or value2 ~= nil then add = add .. ": " .. tostring(value) end
			if value2 ~= nil then add = add .. " >> " .. tostring(value2) end
			if additional ~= nil or additional2 ~= nil then add = add .. ": " .. tostring(additional) end
			if additional2 ~= nil then add = add .. " >> " .. tostring(additional2) end
		end
		local action = {
			readableTable = function() table.insert(reason, add) end,
			changeTable = function() table.insert(reason, { path = path, realPath = realPath, text = text, key = key, value = value, value2 = value2, additional = additional, additional2 = additional2 }) end,
			log = function() modlog(mod, add) end,
			single = function() reason = add end
		}
		if action[doReason] then action[doReason]() end
		return true
	end

	local recheck = {}
	local function compare(list3, list4)
		local valid, first = true, list3 == list1
		local function doReturn() if singleChange then return true end valid = false end

		if type(list3) ~= "table" or type(list4) ~= "table" then return addReason(path, realPath, "expected table", "-", list3, list4) end
		local function compareKeyValue(k, v) -- returns true if different
			local v2 = list4[k]
			if not undo.keyTracked(k) then return end
			if v2 == nil then
				return first and addReason(path, realPath, "removed", k, v, nil) or addReason(path, realPath, "added", k, nil, v)
			elseif not first then
				return false -- do nothing, already checked if different or not
			elseif type(v) ~= type(v2) then
				return addReason(path, realPath, "type", k, v, v2)
			elseif type(v) == "table" then
				if dontRepeat[tostring(v)] or dontRepeat[v2] then
					if v == v2 then return false end -- the same circular reference
					return addReason(path, realPath, "circular", k, v, v2, dontRepeat[v], dontRepeat[v2])
				end
				recheck[k] = true
				return false
			elseif v ~= v2 then
				return addReason(path, realPath, "changed", k, v, v2)
			end
			return false -- not different
		end
		for k, v in pairs(list3) do if compareKeyValue(k, v) then if singleChange then return false end valid = false end end
		return valid
	end

	local valid1, valid2 = compare(list1, list2), compare(list2, list1)
	local valid = valid1 and valid2
	for k, _ in ipairs(recheck) do
		local realPath2 = { unpack(realPath) }
		table.insert(realPath2, k)
		local valid3, reasons = undo.areSimilar(list1[k], list2[k], doReason, dontRepeat, path .. "." .. tostring(k), realPath2)
		if not valid3 then
			valid = false
			if singleChange then
				if not reasons then break end
				if type(reasons) == "table" then modwarn(mod, "undo.areSimilar: singleChange but reasons is a table?!?", reasons) end
				addReason(nil, nil, nil, nil, nil, nil, nil, nil, reasons)
				break
			elseif type(reasons) == "table" then
				for _, reason2 in ipairs(reasons) do table.insert(reason, reason2) end
			else modwarn(mod, "undo.areSimilar: not singleChange but reasons is not a table?!?", reasons) end
		end
	end
	return valid, reason
end
function undo.setParams(event, params) for k, _ in pairs(event) do event[k] = nil end for k, v in pairs(params) do event[k] = helpers.copy(v) end end

function undo.fullIndex()
	undo.indexOf = {}
	for i, event in ipairs(cs.level.events) do undo.indexOf[event] = i end
end
function undo.shiftIndices(up, pos, event)
	if true then undo.fullIndex() return  end

	local mismatch
	local t = helpers.copy(undo.indexOf)
	if not up then undo.indexOf[event] = nil end
	for event2, i in pairs(undo.indexOf) do
		if (up and i >= pos) or (not up and i > pos) then undo.indexOf[event2] = i + (up and 1 or -1) end
		if tostring(cs.level.events[i]) ~= event2 then mismatch = true end
	end
	if up then undo.indexOf[event] = pos end
	local temp2 = {}
	for i, v in ipairs(cs.level.events) do
		temp2[tostring(v)] = i
	end
	local function convert(t)
		local t2 = utilitools.table.keysToValues(t)
		table.sort(t2)
		for i = #t2, 1, -1 do table.insert(t2, i + 1, t[t2[i]]) end
		return t2
	end
	if mismatch then
		modlog(mod, up, pos, tostring(event))
		modlog(mod, "before  ", convert(t))
		modlog(mod, "actually", convert(temp2))
		modlog(mod, "after   ", convert(undo.indexOf))
		modlog(mod, "shift mismatch")
	end
end
function undo.unselect(event) -- unfinished
	cs.selectedEvent = nil
	cs.multiselect = nil

	cs.multiselectStartBeat = nil
	cs.multiselectEndBeat = nil
	cs.multiselectStartAngle = nil
	cs.multiselectEndAngle = nil

	cs.holdEndSelected = nil
	cs.deletePending = nil

	--[[
		if cs.selectedEvent == event then cs:noSelection() return true end
		if cs.multiselect and cs.multiselect.eventTypes[event.type] then
			for _, v in ipairs(cs.multiselect.events) do if v == event then cs:beattoolsCtrlSelect(event, true) return true end end
		end
	]]
end

function undo.init()
	undo.changes = {}
	undo.index = 0
end

function undo.doForLinked(name, func)
	for modId, data in pairs(utilitools.mods) do
		if data.undo then
			for file, _ in pairs(data.undo) do
				local func2 = utilitools.files[modId][file][name]
				if func2 then func(func2, utilitools.files[modId][file]) end
			end
		end
	end
end
function undo.doCacheEvent(event, remove, k, from, to, isFullSave)
	undo.doForLinked("cacheEvent", function(func, file)
		if not k or type(file.listen) ~= "table" or file.listen[k] then
			func(event, remove, k, from, to, isFullSave)
		end
	end)
end
function undo.doCheckEvent(event, remove, k, from, to)
	local deny = false
	undo.doForLinked("checkEvent", function(func, file)
		if not k or type(file.listen) ~= "table" or file.listen[k] then
			deny = func(event, remove, k, from, to) or deny
		end
	end)
	return deny
end
function undo.doInit() undo.doForLinked("init", function(func) func() end) end
function undo.doAfterSave() undo.doForLinked("afterSave", function(func) func() end) end

function undo.injectMetatable(event)
	local hidden = helpers.copy(event)
	for k in pairs(event) do event[k] = nil end
	event.undoArbitraryKeyThatMustNeverBeNil = "arbitraryValueThatMustNeverBeNil" -- we put this here so json.lua converts it to an object, not an array and dpf.lua saves it correctly
	setmetatable(event, {
		__index = function (t, k) return hidden[k] end,
		__newindex = function (t, k, v) utilitools.files.undo.undo.change(t, k, v, hidden) end,
		__metatable = { undoInjected = true, hidden = hidden }
	})
end
function undo.injectMetatables()
	setmetatable(cs.level.events, {
		__newindex = function (t, k, v)
			modlog(mod, "newindex GAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH\nGAHHHHHHHHHHHHHHH")
			rawset(t, k, v)
		end
	})

	undo.indexOf = {}
	for i, event in ipairs(cs.level.events) do
		local meta = getmetatable(event)
		if meta == nil or not meta.undoInjected then undo.injectMetatable(event) end
		undo.indexOf[cs.level.events[i]] = i
	end
end

function undo.newChangePre()
	while #undo.changes > undo.index do table.remove(undo.changes) end
	undo.lastCheck = love.timer.getTime()
end
function undo.newChangeSub() undo.index = undo.index + 1 end

function undo.pairs(list)
	if cs and cs.name == "Editor" and cs.level and cs.level.events and getmetatable(list) and getmetatable(list).undoInjected then return _G.undo.hooks.pairs(getmetatable(list).hidden) end
	return _G.undo.hooks.pairs(list)
end
function undo.insert(list, pos, value)
	if not (cs and cs.name == "Editor" and cs.level and cs.level.events and list == cs.level.events) then return true end

	if value == nil and type(list) == "table" then value, pos = pos, #list + 1 end

	local meta = getmetatable(value)
	if meta == nil or not meta.undoInjected then undo.injectMetatable(value) end

	if undo.doCheckEvent(value) then modlog(mod, "add refused " .. pos) return false end

	local pc, nc = undo.changes[undo.index], undo.changes[undo.index + 1] -- prevChange, nextChange
	if nc and nc.type == "add" and undo.areSimilar(nc.ref, value) then -- and lastChange.index == pos
		value = nc.ref
		nc.index = pos
		undo.index = undo.index + 1
		-- modlog(mod, "Manual redo insert")
	elseif pc and pc.type == "remove" and undo.areSimilar(undo.changes[undo.index].ref, value) then -- and prevChange.index == pos
		value = pc.ref
		pc.index = pos
		undo.index = undo.index - 1
		-- modlog(mod, "Manual undo delete")
	else
		undo.newChangePre()
		table.insert(undo.changes, {
			type = "add",
			event = helpers.copy(value),
			ref = value, index = pos,
			time = undo.lastCheck
		})
		undo.newChangeSub()
		-- modlog(mod, "Adding: " .. "\tindex: " .. tostring(pos))
	end

	_G.undo.hooks.insert(list, pos, value)
	undo.shiftIndices(true, pos, value)

	undo.doCacheEvent(value)

	cs:updateBiggestBeat()
	return false
end
function undo.remove(list, pos)
	if not (cs and cs.name == "Editor" and cs.level and cs.level.events and list == cs.level.events) then return true end
	local event, returnValue = list[pos]
	if not event then return true end

	if not undo.indexOf[event] then modwarn(mod, "INDEX IS NIL!!!\nINDEX IS NIL!!!\nINDEX IS NIL!!!\nINDEX IS NIL!!!", pos) undo.fullIndex() end
	if undo.doCheckEvent(event, true) then modlog(mod, "remove refused " .. pos) return false, returnValue end

	local pc, nc = undo.changes[undo.index], undo.changes[undo.index + 1] -- prevChange, nextChange
	if nc and nc.type == "remove" and nc.ref == event and nc.index == pos and undo.areSimilar(nc.event, event) then
		undo.index = undo.index + 1
		-- modlog(mod, "Manual redo delete")
	elseif pc and pc.type == "add" and pc.ref == event and pc.index == pos and undo.areSimilar(pc.event, event) then
		undo.index = undo.index - 1
		-- modlog(mod, "Manual undo insert")
	else
		undo.newChangePre()
		table.insert(undo.changes, {
			type = "remove",
			event = helpers.copy(event),
			ref = event, index = pos,
			time = undo.lastCheck
		})
		undo.newChangeSub()
		-- modlog(mod, "Removing:" .. "\tindex: " .. tostring(pos))
	end

	undo.doCacheEvent(event, true)

	returnValue = _G.undo.hooks.remove(list, pos)
	undo.shiftIndices(false, pos, returnValue)

	cs:updateBiggestBeat()
	return false, returnValue
end
function undo.change(t, k, v, hidden)
	if not (cs and cs.name == "Editor" and cs.level and cs.level.events) then hidden[k] = v return end
	if undo.undoing then hidden[k] = v return end
	if not undo.keyTracked(k) then hidden[k] = v return end
	local curr = hidden[k]
	if curr == v or (type(curr) == "table" and type(v) == "table" and undo.areSimilar(curr, v, true)) then return end

	if not undo.indexOf[t] then modwarn(mod, "INDEX IS NIL!!!\nINDEX IS NIL!!!\nINDEX IS NIL!!!\nINDEX IS NIL!!!", t, k, v, hidden) undo.fullIndex() end
	if undo.doCheckEvent(t, nil, k, curr, v) then modlog(mod, "change refused " .. k .. " from " .. tostring(curr) .. " to " .. tostring(v)) return end

	local pc, nc = undo.changes[undo.index], undo.changes[undo.index + 1] -- prevChange, nextChange
	if nc and nc.type == "change" and nc.ref == t and nc.index == undo.indexOf[t] and nc.key == k and nc.from == curr and nc.to == v then
		undo.index = undo.index + 1
		-- modlog(mod, "Manual redo change")
	elseif pc and pc.type == "change" and pc.ref == t and pc.index == undo.indexOf[t] and pc.key == k and pc.from == v and pc.to == curr then
		undo.index = undo.index - 1
		-- modlog(mod, "Manual undo change")
	else
		undo.newChangePre()
		table.insert(undo.changes, {
			type = "change",
			ref = t, index = undo.indexOf[t],
			key = k,
			from = hidden[k], to = v,
			time = undo.lastCheck
		})
		undo.newChangeSub()
		-- modwarn(mod, "Changing:" .. "\tindex: " .. tostring(undo.indexOf[t]) .. "\n".. "\tkey: " .. tostring(k) .. "\n".. "\tfrom: " .. tostring(hidden[k]) .. "\n" .. "\tto: " .. tostring(v))
	end

	undo.doCacheEvent(t, true, k, curr, v)
	hidden[k] = v
	undo.doCacheEvent(t, nil, k, hidden[k], v)

	cs:updateBiggestBeat()
end
function undo.fullSave()
	undo.newChangePre()
	local events = {}
	for i, v in ipairs(cs.level.events) do
		events[i] = { event = helpers.copy(v), ref = v, index = i }
		undo.doCacheEvent(v, nil, nil, nil, nil, true)
	end
	table.insert(undo.changes, {
		type = "fullSave",
		events = events,
		time = undo.lastCheck
	})
	undo.newChangeSub()
	undo.doAfterSave()
end

function undo.doHook()
	_G.undo = _G.undo or {}
	_G.undo.hooks = _G.undo.hooks or {}
	if not _G.undo.hooks.pairs then
		_G.undo.hooks.pairs = pairs
		_G.pairs = function(...) return utilitools.files.undo.undo.pairs(...) end
	end
	if not _G.undo.hooks.insert then
		_G.undo.hooks.insert = table.insert
		---@diagnostic disable-next-line: duplicate-set-field
		table.insert = function(...) if utilitools.files.undo.undo.insert(...) then _G.undo.hooks.insert(...) end end
	end
	if not _G.undo.hooks.remove then
		_G.undo.hooks.remove = table.remove
		---@diagnostic disable-next-line: duplicate-set-field
		table.remove = function(...)
			local dontOverride, returnValue = utilitools.files.undo.undo.remove(...)
			if dontOverride then return _G.undo.hooks.remove(...) else return returnValue end
		end
	end
end

function undo.update()
	if not cs.level then return end

	undo.doHook()
	if getmetatable(cs.level.events) == nil then undo.doInit() undo.injectMetatables() end
	if #undo.changes == 0 then undo.fullSave() end
end

function undo.keybind(doUndo, doMultiple)
	if undo.index < 0 then undo.index = 0 end
	if undo.index > #undo.changes then undo.index = #undo.changes end
	local onlyBeenFullSaves = true

	local change
	while true do
		local tempTime = change and change.time or 0
		change = undo.changes[undo.index + (doUndo and 0 or 1)]

		if not change then break end
		if change.type ~= "fullSave" and not onlyBeenFullSaves and math.abs(tempTime - change.time) >= (doMultiple and mods.undo.config.groupTimeDifference or 0.02) then break end

		local function reAdd(action, data)
			if not undo.areSimilar(data.ref, data.event, "log") then modlog(mod, "PARAMS DO NOT MATCH", tostring(action)) undo.setParams(data.ref, data.event) end

			_G.undo.hooks.insert(cs.level.events, data.index, data.ref)
			undo.shiftIndices(true, data.index, data.ref)

			undo.doCacheEvent(data.ref)

			return true
		end
		local function reRemove(action, data)
			local event = cs.level.events[data.index]
			if not event then modlog(mod, "EVENT DOES NOT EXIST", action, data.index) return end
			if event ~= data.ref then modlog(mod, "REF DOES NOT MATCH", action) return end

			if not undo.areSimilar(event, data.event, "log") then modlog(mod, "PARAMS DO NOT MATCH", tostring(action)) undo.setParams(data.ref, data.event) end
			undo.unselect(data.ref)

			undo.doCacheEvent(data.ref, true)

			_G.undo.hooks.remove(cs.level.events, data.index)
			undo.shiftIndices(false, data.index, data.ref)

			return true
		end

		local funcs = {
			fullSave = function()
				if #cs.level.events ~= #change.events then -- full recreate
					while #cs.level.events > 0 do undo.unselect(cs.level.events[#cs.level.events]) _G.undo.hooks.remove(cs.level.events) end
					for _, event in ipairs(change.events) do reAdd("full recreate", event) end
					return true
				end
				-- lazy
				for i, v in ipairs(cs.level.events) do
					local data = change.events[i]
					if v ~= data.ref then
						modlog(mod, "EVENT DOES NOT MATCH: lazy recreate")
						undo.unselect(v)
						v = data.ref
						cs.level.events[i] = v
					end
					if not undo.areSimilar(v, data.event, "log") then modlog(mod, "PARAMS DO NOT MATCH | lazy recreate") undo.setParams(v, data.event) end
				end
				return true
			end,
			change = function()
				local event = cs.level.events[change.index]
				if not event then modlog(mod, "EVENT DOES NOT EXIST", change.index) return end
				if event ~= change.ref then modlog(mod, "REF DOES NOT MATCH", tostring(event), tostring(change.ref)) return end

				local from, to = change.from, change.to
				if doUndo then from, to = to, from end

				if event[change.key] ~= from then modlog(mod, "EVENT VALUE DOES NOT MATCH", event[change.key], from) end
				-- modlog(mod, (doUndo and "un" or "re") .. "do " .. change.key .. " from " .. tostring(event[change.key]) .. " to " .. tostring(after))

				undo.doCacheEvent(event, true, change.key, from, to)
				event[change.key] = helpers.copy(to)
				undo.doCacheEvent(event, nil, change.key, from, to)

				return true
			end,
			add = function() if doUndo then return reRemove("undo add", change) else return reAdd("redo add", change) end end,
			remove = function() if doUndo then return reAdd("undo remove", change) else return reRemove("redo remove", change) end end
		}
		if not (change.type and funcs[change.type]) then modlog(mod, "NO CHANGE TYPE", change.type) break end

		undo.undoing = true
		if not funcs[change.type]() then undo.undoing = false break end
		undo.undoing = false

		if change.type ~= "fullSave" then onlyBeenFullSaves = false end
		undo.index = undo.index + (doUndo and -1 or 1)
	end
	if undo.index < 1 then undo.index = 1 end
end

if cs and cs.name == "Editor" and cs.level and cs.level.events then setmetatable(cs.level.events, nil) end

return undo
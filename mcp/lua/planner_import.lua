-- Import of PoE2 in-game BuildPlanner files (".build", JSON) into the loaded PoB build.
--
-- PoB can export this format (src/Modules/BuildExportPoE2.lua) but not import it.
-- This module is the inverse of that exporter, built only from public PoB entry points:
--   ascendancy  "Shadow1"            -> PassiveSpec:ImportFromNodeList (internal ascendancy name)
--   passives    { id = stringId, weapon_set = n } -> node.stringId, allocMode
--   skills      gem metadata ids     -> data.gems[*].gameId
--   items       inventory_id/slot_x  -> data.buildFileInventorySlotMap; additional_text -> item text
--
-- Returns a table of command functions to be registered by bridge.lua.

local M = { }

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- inventory_id + slot_x -> PoB slot name (inverse of Data/InventorySlots.lua)
local function slotLookup()
	local map = { }
	for slotName, info in pairs(data.buildFileInventorySlotMap) do
		map[info.id .. ":" .. (info.slot_x or 0)] = slotName
	end
	-- The game writes charms as "Charm1" with slot_x 0-2; PoB's exporter uses Flask1 slot_x 2-4.
	for slotName, info in pairs(data.buildFileInventorySlotMap) do
		local n = slotName:match("^Charm (%d+)$")
		if n and info.id == "Flask1" then
			map["Charm1:" .. (tonumber(n) - 1)] = slotName
		end
	end
	return map
end

local function gemByGameId()
	local map = { }
	for gemId, gem in pairs(build.data.gems) do
		if gem.gameId and not map[gem.gameId] then
			map[gem.gameId] = gemId
		end
	end
	return map
end

local function findUniqueText(name)
	local target = name:lower()
	for _, list in pairs(build.data.uniques) do
		if type(list) == "table" then
			for _, raw in ipairs(list) do
				if type(raw) == "string" then
					local first = raw:match("^%s*([^\n]+)")
					if first and trim(first):lower() == target then
						return raw
					end
				end
			end
		end
	end
end

-- "Base Name\n1. mod\n2. mod" -> PoB item text
local function itemTextFromPlanner(entry, slotName)
	if entry.unique_name then
		local raw = findUniqueText(entry.unique_name)
		if not raw then
			return nil, "unique '" .. entry.unique_name .. "' not found in PoB's unique database"
		end
		return "Rarity: UNIQUE\n" .. raw
	end
	local text = entry.additional_text
	if not text or text == "" then
		return nil, "no item text"
	end
	local lines = { }
	for line in text:gmatch("[^\n]+") do
		table.insert(lines, trim(line))
	end
	local base = table.remove(lines, 1)
	local mods = { }
	for _, line in ipairs(lines) do
		local mod = line:match("^%d+%.%s*(.+)$") or line
		table.insert(mods, mod)
	end
	-- The planner lists only the mods the author chose; every item of a base still has that base's
	-- implicits (e.g. a Topaz Ring's Lightning Resistance), so add them back explicitly.
	local implicits = { }
	local candidates = data.itemBasesByName[base]
	if candidates and candidates[1] then
		implicits = candidates[1].implicitLines or { }
	end
	local body = base
	if #implicits > 0 then
		body = body .. "\nImplicits: " .. #implicits .. "\n" .. table.concat(implicits, "\n")
	end
	if #mods == 0 then
		return "Rarity: NORMAL\n" .. body
	end
	return "Rarity: RARE\nPlanner " .. slotName .. "\n" .. body .. "\n" .. table.concat(mods, "\n")
end

local function importPassives(planner, warnings)
	local spec = build.spec
	local byStringId = { }
	for id, node in pairs(spec.nodes) do
		if node.stringId then byStringId[node.stringId] = id end
	end
	-- A node can be listed more than once: as shared (no weapon_set) and/or per weapon set.
	-- Shared, or present in both sets, means allocated for both (allocMode 0); only nodes that
	-- appear in exactly one set are weapon-set specific. Letting a later per-set entry win
	-- would turn shared path nodes into set-only nodes and disconnect the rest of the tree.
	local hashList, weaponSets, missing = { }, { }, { }
	local setsById = { }
	for _, passive in ipairs(planner.passives or { }) do
		local id = byStringId[passive.id]
		if id then
			if not setsById[id] then
				setsById[id] = { }
				table.insert(hashList, id)
			end
			local set = tonumber(passive.weapon_set) or 0
			setsById[id][set > 0 and set or "shared"] = true
		else
			table.insert(missing, passive.id)
		end
	end
	for id, sets in pairs(setsById) do
		if not sets.shared then
			local only
			for set in pairs(sets) do only = (only == nil) and set or false end
			if only then weaponSets[id] = only end
		end
	end
	spec:ImportFromNodeList(planner.ascendancy, nil, nil, nil, hashList, weaponSets, { }, { }, nil)
	if not planner.ascendancy then
		table.insert(warnings, "File has no ascendancy; class left as imported default")
	end
	if #missing > 0 then
		table.insert(warnings, "Passives not found in tree " .. spec.treeVersion .. ": " .. table.concat(missing, ", "))
	end
	spec:AddUndoState()
	return #hashList, missing
end

local function importSkills(planner, gemLevel, warnings)
	local skillsTab = build.skillsTab
	local lookup = gemByGameId()
	local function gemEntry(gameId)
		local gemId = lookup[gameId]
		if not gemId then
			table.insert(warnings, "Gem not found: " .. gameId)
			return nil
		end
		return { gemId = gemId, level = gemLevel, quality = 0, enabled = true,
			enableGlobal1 = true, enableGlobal2 = true, count = 1 }
	end
	wipeTable(skillsTab.socketGroupList)
	for _, skill in ipairs(planner.skills or { }) do
		local group = { label = "", enabled = true, includeInFullDPS = false, gemList = { } }
		local active = gemEntry(skill.id)
		if active then
			table.insert(group.gemList, active)
			for _, support in ipairs(skill.support_skills or { }) do
				local entry = gemEntry(support.id)
				if entry then table.insert(group.gemList, entry) end
			end
			skillsTab:ProcessSocketGroup(group)
			table.insert(skillsTab.socketGroupList, group)
		end
	end
	skillsTab:AddUndoState()
end

local function importItems(planner, equipItem, warnings)
	local slots = slotLookup()
	local equipped = { }
	for _, entry in ipairs(planner.inventory_slots or { }) do
		local slotName = slots[(entry.inventory_id or "") .. ":" .. (entry.slot_x or 0)]
		if not slotName then
			table.insert(warnings, "Unknown inventory slot " .. tostring(entry.inventory_id) .. " x=" .. tostring(entry.slot_x))
		else
			local text, err = itemTextFromPlanner(entry, slotName)
			if not text then
				table.insert(warnings, slotName .. ": " .. err)
			else
				local ok, res = pcall(equipItem, text, slotName)
				if ok then
					equipped[slotName] = res
				else
					table.insert(warnings, slotName .. ": " .. tostring(res):gsub("^.-:%d+: ", ""))
				end
			end
		end
	end
	return equipped
end

-- Pick the imported group with the highest CombinedDPS as the main skill.
-- Only the first `importedCount` groups come from the file; later ones are skills PoB adds
-- for items/passives (e.g. a dagger's default attack) and are not part of the planned build.
local function chooseMainSkill(importedCount)
	local best, bestDps = 1, -1
	for i = 1, math.min(importedCount, #build.skillsTab.socketGroupList) do
		build.mainSocketGroup = i
		build.buildFlag = true
		runCallback("OnFrame")
		local dps = build.calcsTab.mainOutput.CombinedDPS or 0
		if dps > bestDps then best, bestDps = i, dps end
	end
	build.mainSocketGroup = best
	build.buildFlag = true
	runCallback("OnFrame")
	return best
end

---@param deps table { json = dkjson, equipItem = function(text, slot) -> summary, info = function() -> table,
---  assignAttributes = function() -> { [attribute] = nodeCount } }
function M.commands(deps)
	local commands = { }

	-- args: { planner = <decoded .build table> | json = <string>, level = 90, gemLevel = 20, mainSkill = index? }
	function commands.import_planner(args)
		local planner = args.planner or deps.json.decode(args.json or "")
		if type(planner) ~= "table" or not planner.passives then
			error("Not a BuildPlanner file: expected JSON with 'passives', 'skills' and 'inventory_slots'")
		end
		local warnings = { }
		newBuild()
		build.buildName = planner.name or "BuildPlanner import"
		local allocated = importPassives(planner, warnings)
		local level = math.min(math.max(tonumber(args.level) or 90, 1), 100)
		build.characterLevel = level
		build.characterLevelAutoMode = false
		importSkills(planner, tonumber(args.gemLevel) or 20, warnings)
		local importedCount = #build.skillsTab.socketGroupList
		local equipped = importItems(planner, deps.equipItem, warnings)
		local attributeNodes = deps.assignAttributes()
		local main = tonumber(args.mainSkill) or chooseMainSkill(importedCount)
		build.mainSocketGroup = main
		build.buildFlag = true
		runCallback("OnFrame")
		local result = deps.info()
		result.import = {
			source = planner.link, author = planner.author,
			passivesAllocated = allocated, itemsEquipped = equipped,
			assumptions = { characterLevel = level, gemLevel = tonumber(args.gemLevel) or 20, gemQuality = 0,
				attributeNodes = attributeNodes,
				mainSkill = "group " .. main .. (args.mainSkill and " (given)" or " (highest CombinedDPS)") },
			warnings = warnings,
		}
		return result
	end

	return commands
end

return M

-- Assignment of "+5 to any Attribute" passive nodes (node.isAttribute) in the loaded PoB build.
--
-- In PoE2 each of these nodes grants Strength, Dexterity or Intelligence, chosen by the player.
-- Build Planner files do not record the choice, and PoB leaves imported nodes unassigned, so
-- the build can fail attribute requirements of gems and items. This module picks the choice
-- greedily from the build's requirements, using only public PassiveSpec entry points:
--   spec:GetAttributeIndexForNodeId, spec:SwitchAttributeNode, spec:ReplaceNode.

local M = { }

local ATTRIBUTES = {
	{ name = "Strength", stat = "Str" },
	{ name = "Dexterity", stat = "Dex" },
	{ name = "Intelligence", stat = "Int" },
}
local POINTS_PER_NODE = 5

local function recalc()
	build.buildFlag = true
	runCallback("OnFrame")
end

local function allocatedAttributeNodes(spec)
	local ids = { }
	for id, node in pairs(spec.allocNodes) do
		if node.isAttribute then table.insert(ids, id) end
	end
	table.sort(ids)
	return ids
end

-- Each node goes to the attribute with the largest remaining requirement deficit (ReqX - X);
-- once all requirements are met, to the attribute with the highest requirement.
-- Nodes are counted at their base +5; "increased Attributes" bonuses only add slack.
-- Returns { [attributeName] = nodeCount }.
function M.assign()
	local spec = build.spec
	local ids = allocatedAttributeNodes(spec)
	if #ids == 0 then return { } end
	recalc()
	local out = build.calcsTab.mainOutput
	local deficit, req = { }, { }
	for _, attr in ipairs(ATTRIBUTES) do
		req[attr.name] = out["Req" .. attr.stat] or 0
		deficit[attr.name] = req[attr.name] - (out[attr.stat] or 0)
	end
	-- Remove what the nodes grant today so a rebalance starts from the same point as a fresh import.
	for _, id in ipairs(ids) do
		local current = spec.hashOverrides[id]
		if current and current.isAttribute and deficit[current.dn] then
			deficit[current.dn] = deficit[current.dn] + POINTS_PER_NODE
		end
	end
	local counts = { }
	for _, id in ipairs(ids) do
		local best, bestKey
		for _, attr in ipairs(ATTRIBUTES) do
			if spec:GetAttributeIndexForNodeId(id, attr.name) > 0 then
				local key = deficit[attr.name] > 0 and (1e6 + deficit[attr.name]) or req[attr.name]
				if not bestKey or key > bestKey then best, bestKey = attr.name, key end
			end
		end
		if best then
			spec:SwitchAttributeNode(id, spec:GetAttributeIndexForNodeId(id, best))
			local node = spec.nodes[id]
			if node and spec.hashOverrides[id] then
				spec:ReplaceNode(node, spec.hashOverrides[id])
			end
			deficit[best] = deficit[best] - POINTS_PER_NODE
			counts[best] = (counts[best] or 0) + 1
		end
	end
	spec:BuildAllDependsAndPaths()
	spec:AddUndoState()
	return counts
end

---@param deps table { mutate = function(fn) -> result with statChanges }
function M.commands(deps)
	local commands = { }

	-- Re-pick every allocated attribute node from the build's current requirements.
	function commands.rebalance_attributes()
		return deps.mutate(function()
			local counts = M.assign()
			recalc()
			local out = build.calcsTab.mainOutput
			local summary = { }
			for _, attr in ipairs(ATTRIBUTES) do
				summary[attr.stat] = { value = out[attr.stat] or 0, required = out["Req" .. attr.stat] or 0 }
			end
			return { attributeNodes = counts, attributes = summary }
		end)
	end

	return commands
end

return M

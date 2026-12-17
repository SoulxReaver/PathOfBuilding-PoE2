-- Value of each allocated passive node in the loaded PoB build: what the build loses if the node
-- is removed. Used to suggest which points to move ("swap out" candidates).
--
-- Each allocated node (not class/ascendancy starts, ascendancy nodes or masteries) is removed in
-- a what-if calculation (calcsTab:GetMiscCalculator with removeNodes); the build itself is not
-- changed. Only the node itself is removed, not nodes that depend on it for their path.
--
-- Flags help read the numbers honestly:
--   unmodelled  some of the node's lines are not understood by PoB (node.unknown / node.extra),
--               so a 0% change does NOT mean the node is worthless
--   attribute   the node only gives attributes; removing it can break gem or item requirements,
--               which PoB's numbers don't show
--   weaponSet   1 or 2 when the node only applies to that weapon set (it scores 0 while the other
--               set is active)
--   socket      a jewel socket: what it's worth depends on the jewel in it
-- Uses only public PoB entry points.

local M = { }

local EHP_STATS = { TotalEHP = true, PhysicalMaximumHitTaken = true, FireMaximumHitTaken = true,
	ColdMaximumHitTaken = true, LightningMaximumHitTaken = true, ChaosMaximumHitTaken = true }

local function statValue(out, stat)
	return type(out[stat]) == "number" and out[stat] or 0
end

local function round(v, places)
	local m = 10 ^ (places or 0)
	return math.floor(v * m + 0.5) / m
end

local function isAttributeOnly(node)
	if not node.sd or #node.sd == 0 then return false end
	for _, line in ipairs(node.sd) do
		if not line:match("^%+%d+ to [%a ]+$") or not (line:match("Strength") or line:match("Dexterity")
			or line:match("Intelligence") or line:match("Attributes")) then
			return false
		end
	end
	return true
end

--- args.stats: list of output stats to measure (default CombinedDPS, TotalEHP)
--- args.limit: how many of the lowest-value nodes to return (default all)
function M.rankRemovals(args)
	local stats = (args and type(args.stats) == "table" and #args.stats > 0) and args.stats or { "CombinedDPS", "TotalEHP" }
	local needEHP = false
	for _, stat in ipairs(stats) do
		if EHP_STATS[stat] then needEHP = true end
	end
	local calcFunc, base = build.calcsTab:GetMiscCalculator()
	local baseValues = { }
	for _, stat in ipairs(stats) do baseValues[stat] = statValue(base, stat) end

	local rows = { }
	for _, node in pairs(build.spec.allocNodes) do
		if node.type ~= "ClassStart" and node.type ~= "AscendClassStart" and node.type ~= "Mastery"
			and not node.ascendancyName then
			local out = calcFunc({ removeNodes = { [node] = true } }, false, nil, not needEHP)
			local changes, total = { }, 0
			for _, stat in ipairs(stats) do
				local b = baseValues[stat]
				local pct = b ~= 0 and (statValue(out, stat) - b) / math.abs(b) * 100 or 0
				changes[stat] = round(pct, 2)
				total = total + pct
			end
			table.insert(rows, {
				id = node.id, name = node.dn, type = node.type, stats = node.sd,
				changePercent = changes, totalChangePercent = round(total, 2),
				unmodelled = (node.unknown or node.extra) and true or false,
				attribute = isAttributeOnly(node),
				weaponSet = (node.allocMode and node.allocMode ~= 0) and node.allocMode or nil,
				socket = node.type == "Socket" and true or nil,
			})
		end
	end
	-- Least valuable first: the smallest loss when removed (closest to zero or positive).
	table.sort(rows, function(a, b) return a.totalChangePercent > b.totalChangePercent end)
	local limit = tonumber(args and args.limit) or #rows
	local outRows = { }
	for i = 1, math.min(limit, #rows) do outRows[i] = rows[i] end
	return { stats = stats, base = baseValues, evaluated = #rows, nodes = outRows }
end

function M.commands()
	return { rank_removals = M.rankRemovals }
end

return M

-- Passive tree geometry and build state for drawing the tree outside PoB (web advisor).
--
-- tree_layout  every drawable node (position, type, name, stat lines, ascendancy) and every edge
--              (straight line, or an arc on a group orbit), in PoB's tree coordinates. Same for every
--              build on a tree version, so callers can cache it by `treeVersion`.
-- tree_state   the loaded build: allocated node ids (with weapon set), class and ascendancy.
-- node_paths   for node ids, the nodes PoB would allocate to reach each one from the current tree
--              (node.path), in order from the allocated tree outwards.
-- Geometry follows PassiveTree:BuildConnector (src/Classes/PassiveTree.lua). Uses only public data.

local M = { }

local m_atan2, m_sqrt, m_pi = math.atan2, math.sqrt, math.pi

local function round(v)
	return math.floor(v * 10 + 0.5) / 10
end

local function shorterArc(a1, a2)
	-- Return start angle and sweep (0..pi) of the shorter arc from a1 to a2 (radians, canvas convention).
	local d = (a2 - a1) % (2 * m_pi)
	if d > m_pi then
		return a2, 2 * m_pi - d
	end
	return a1, d
end

local function edgeGeometry(tree, n1, n2, connection)
	-- Curved connection with an explicit orbit (PoE2 data): circle through both nodes.
	local orbit = connection.orbit or 0
	if orbit ~= 0 and tree.orbitRadii[math.abs(orbit) + 1] then
		local r = tree.orbitRadii[math.abs(orbit) + 1] * tree.scaleImage
		local dx, dy = n2.x - n1.x, n2.y - n1.y
		local dist = m_sqrt(dx * dx + dy * dy)
		if dist > 0 and dist < r * 2 then
			local perp = m_sqrt(r * r - (dist * dist) / 4) * (orbit > 0 and 1 or -1)
			local cx = n1.x + dx / 2 + perp * (dy / dist)
			local cy = n1.y + dy / 2 - perp * (dx / dist)
			local start, sweep = shorterArc(m_atan2(n1.y - cy, n1.x - cx), m_atan2(n2.y - cy, n2.x - cx))
			return { cx = round(cx), cy = round(cy), r = round(r), a = start, s = sweep }
		end
		return nil
	end
	-- Same group and orbit: arc around the group centre.
	if n1.g == n2.g and n1.o == n2.o and n1.o and n1.o > 0 and n1.group then
		local cx, cy = n1.group.x * tree.scaleImage, n1.group.y * tree.scaleImage
		local r = tree.orbitRadii[n1.o + 1] * tree.scaleImage
		local start, sweep = shorterArc(m_atan2(n1.y - cy, n1.x - cx), m_atan2(n2.y - cy, n2.x - cx))
		return { cx = round(cx), cy = round(cy), r = round(r), a = start, s = sweep }
	end
	return nil -- straight line
end

local DRAWN = { Normal = true, Notable = true, Keystone = true, Socket = true, ClassStart = true,
	AscendClassStart = true }

function M.treeLayout()
	local tree = build.spec.tree
	local nodes, edges, seen = { }, { }, { }
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for id, node in pairs(tree.nodes) do
		if DRAWN[node.type] and node.x and node.group then
			table.insert(nodes, {
				id = id, x = round(node.x), y = round(node.y), t = node.type, n = node.dn, sd = node.sd,
				asc = node.ascendancyName, ascStart = node.isAscendancyStart or nil,
				attr = node.isAttribute or nil,
			})
			if not node.ascendancyName then
				minX, minY = math.min(minX, node.x), math.min(minY, node.y)
				maxX, maxY = math.max(maxX, node.x), math.max(maxY, node.y)
			end
		end
	end
	for id, node in pairs(tree.nodes) do
		if DRAWN[node.type] and node.x then
			for _, connection in ipairs(node.connections or { }) do
				local other = tree.nodes[connection.id]
				local key = math.min(id, connection.id) .. ":" .. math.max(id, connection.id)
				if other and other.x and DRAWN[other.type] and id ~= connection.id and not seen[key]
					and node.ascendancyName == other.ascendancyName
					and not node.classesStart and not other.classesStart then
					seen[key] = true
					table.insert(edges, { a = id, b = connection.id, arc = edgeGeometry(tree, node, other, connection) })
				end
			end
		end
	end
	return {
		treeVersion = build.spec.treeVersion,
		bounds = { minX = round(minX), minY = round(minY), maxX = round(maxX), maxY = round(maxY) },
		nodes = nodes, edges = edges,
	}
end

function M.treeState()
	local spec = build.spec
	local allocated = { }
	for id, node in pairs(spec.allocNodes) do
		table.insert(allocated, { id = id, ws = (node.allocMode and node.allocMode ~= 0) and node.allocMode or nil })
	end
	return {
		treeVersion = spec.treeVersion,
		className = spec.curClassName,
		ascendancy = spec.curAscendClassName ~= "None" and spec.curAscendClassName or nil,
		allocated = allocated,
	}
end

--- args.ids: node ids (numbers or numeric strings)
function M.nodePaths(args)
	local out = { }
	for _, raw in ipairs(args and args.ids or { }) do
		local id = tonumber(raw)
		local node = id and build.spec.nodes[id]
		if node then
			local path = { }
			-- node.path runs from the target back towards the allocated tree; reverse it.
			for i = #(node.path or { }), 1, -1 do
				table.insert(path, node.path[i].id)
			end
			out[tostring(id)] = { allocated = node.alloc or false, path = path }
		end
	end
	return out
end

function M.commands()
	return { tree_layout = M.treeLayout, tree_state = M.treeState, node_paths = M.nodePaths }
end

return M

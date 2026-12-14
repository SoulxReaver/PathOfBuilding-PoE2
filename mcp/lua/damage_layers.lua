-- Damage-layer analysis of the main skill in the loaded PoB build.
--
-- Two views:
--   1. Layers as PoB computed them for the main hand (or the skill itself): flat base damage per
--      type, total "increased" and "more" multipliers per type, crit, speed, hit chance and
--      the enemy mitigation multiplier (resistance, penetration, damage taken).
--   2. Probes: standard-sized upgrades (e.g. "30% increased Damage", "10% more Damage") added
--      one at a time as temporary Config-tab custom modifiers, with the CombinedDPS gain of each.
--      Additive layers you have already stacked give little; under-invested layers give a lot,
--      so the ranking shows which layer is lacking.
-- Uses only public PoB entry points: calcsTab.mainEnv, configTab custom mod groups, BuildModList.

local M = { }

local DAMAGE_TYPES = { "Physical", "Lightning", "Cold", "Fire", "Chaos" }

-- One "unit" per layer, roughly what a single good affix or notable gives.
M.DEFAULT_PROBES = {
	{ layer = "Increased damage (generic)", mod = "30% increased Damage" },
	{ layer = "Increased physical damage", mod = "30% increased Physical Damage" },
	{ layer = "Increased elemental damage", mod = "30% increased Elemental Damage" },
	{ layer = "More damage multiplier", mod = "10% more Damage" },
	{ layer = "Flat added physical (attacks)", mod = "Adds 10 to 20 Physical Damage to Attacks" },
	{ layer = "Flat added lightning (attacks)", mod = "Adds 1 to 40 Lightning Damage to Attacks" },
	{ layer = "Gain as extra damage", mod = "Gain 10% of Damage as Extra Chaos Damage" },
	{ layer = "Critical hit chance (increased)", mod = "30% increased Critical Hit Chance" },
	{ layer = "Critical hit chance (base)", mod = "+1% to Critical Hit Chance" },
	{ layer = "Critical damage bonus", mod = "30% increased Critical Damage Bonus" },
	{ layer = "Attack speed", mod = "10% increased Attack Speed" },
	{ layer = "Lightning penetration", mod = "Damage Penetrates 10% Lightning Resistance" },
	{ layer = "Enemy damage taken", mod = "Nearby Enemies take 10% increased Damage" },
}

local function recalc()
	build.buildFlag = true
	runCallback("OnFrame")
end

local function num(s)
	if type(s) == "number" then return s end
	return s and tonumber(tostring(s):match("[%d%.]+")) or 1
end

local function r2(v) return v and math.floor(v * 100 + 0.5) / 100 end

-- The per-hand output/breakdown for dual-wield attacks; the skill-level one otherwise.
local function passData(player)
	local out, bd = player.output, player.breakdown or { }
	if out.MainHand then return out.MainHand, bd.MainHand or { }, "Main Hand" end
	return out, bd, nil
end

local function damageTypeLayers(out, bd)
	local total = 0
	for _, t in ipairs(DAMAGE_TYPES) do total = total + (out[t .. "HitAverage"] or 0) end
	local rows = { }
	for _, t in ipairs(DAMAGE_TYPES) do
		local avg = out[t .. "HitAverage"] or 0
		if avg > 0 then
			local sources = { }
			for _, row in ipairs((bd[t] and bd[t].damageTypes) or { }) do
				if row.base then
					table.insert(sources, { from = row.source, base = row.base,
						increased = r2(num(row.inc or 1)), more = r2(num(row.more or 1)) })
				end
			end
			table.insert(rows, {
				type = t,
				sharePercent = total > 0 and r2(avg / total * 100) or 0,
				averageHit = r2(avg),
				flatBase = { min = r2(out[t .. "MinBase"] or 0), max = r2(out[t .. "MaxBase"] or 0) },
				sources = sources,
				enemyMultiplier = r2(out[t .. "EffMult"] or 1),
			})
		end
	end
	table.sort(rows, function(a, b) return a.sharePercent > b.sharePercent end)
	return rows
end

local function probe(line)
	local mods, extra = modLib.parseMod(line)
	if not mods or extra then return nil, "PoB cannot parse this modifier" end
	local list = build.configTab.configSets[build.configTab.activeConfigSetId].customModsList
	local block = { title = "mcp-damage-probe", enabled = true, text = line }
	table.insert(list, block)
	local ok, value = pcall(function()
		build.configTab:BuildModList()
		recalc()
		return build.calcsTab.mainOutput.CombinedDPS or 0
	end)
	for i = #list, 1, -1 do
		if list[i] == block then table.remove(list, i) end
	end
	build.configTab:BuildModList()
	recalc()
	if not ok then error(value, 0) end
	return value
end

-- args: { probes = { "mod line", ... }? }
function M.analyse(args)
	recalc()
	local env = build.calcsTab.mainEnv
	local player = env.player
	local skill = player.mainSkill
	if not skill then error("No main skill selected; use set_main_skill first") end
	local out, bd, hand = passData(player)
	local main = build.calcsTab.mainOutput
	local critChance = (out.CritChance or 0) / 100
	local critMulti = out.CritMultiplier or 1
	local result = {
		skill = skill.activeEffect.grantedEffect.name,
		hand = hand,
		dps = { combined = r2(main.CombinedDPS or 0), hit = r2(main.TotalDPS or 0),
			bleed = r2(main.BleedDPS or 0), ignite = r2(main.IgniteDPS or 0), poison = r2(main.PoisonDPS or 0) },
		layers = {
			averageHit = r2(out.AverageHit or 0),
			hitChancePercent = r2(out.HitChance or 100),
			critChancePercent = r2(out.CritChance or 0),
			critMultiplier = r2(critMulti),
			critFactor = r2(1 + critChance * (critMulti - 1)),
			usesPerSecond = r2(main.Speed or out.Speed or 0),
		},
		damageTypes = damageTypeLayers(out, bd),
	}
	local base = main.CombinedDPS or 0
	local probes = { }
	local list = M.DEFAULT_PROBES
	if args and type(args.probes) == "table" and #args.probes > 0 then
		list = { }
		for _, line in ipairs(args.probes) do table.insert(list, { layer = "custom", mod = line }) end
	end
	for _, p in ipairs(list) do
		local value, err = probe(p.mod)
		if value then
			table.insert(probes, { layer = p.layer, mod = p.mod, dps = r2(value),
				gainPercent = base > 0 and r2((value / base - 1) * 100) or 0 })
		else
			table.insert(probes, { layer = p.layer, mod = p.mod, error = err })
		end
	end
	table.sort(probes, function(a, b) return (a.gainPercent or -1e9) > (b.gainPercent or -1e9) end)
	result.probes = probes
	return result
end

function M.commands()
	return { damage_layers = M.analyse }
end

return M

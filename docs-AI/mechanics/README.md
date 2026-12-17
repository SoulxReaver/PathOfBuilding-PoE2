# Game mechanics (as Path of Building calculates them)

**Path of Building is the rulebook for this project.** These pages say how PoB computes PoE2 mechanics, with the formulas and constants from its code. When a guide, video or wiki disagrees, the page notes it and PoB wins. PoB itself can be wrong or incomplete, so each page also says what it does **not** model.

Checked against PoB at upstream `868135a` (2026-12-16). When `src/` is updated from the community, re-check the formulas that matter (`src/Modules/CalcOffence.lua`, `CalcDefence.lua`, `CalcPerform.lua`, `CalcSetup.lua`, `src/Data/Misc.lua`).

| Page | What it covers |
|---|---|
| [Damage](damage.md) | Order of the damage calculation, conversion (converted damage uses only its final type's modifiers), crit, lucky, accuracy, armour vs hit size, penetration vs exposure, armour break, Rage, charges, culling |
| [Ailments](ailments.md) | Bleed / poison / ignite (only the strongest counts by default), ignite flammability, shock and chill formulas, freeze / electrocute / heavy stun / pin buildup vs poise, Daze |
| [Defences](defences.md) | Resistance caps, armour, block, ES recharge, Guard (and Cloak of Darkness), how EHP and max hit differ |
| [Evasion and deflection](evasion-and-deflection.md) | Evade and deflect formulas, deflection from evasion, Blind, a common guide's mistake |
| [Skills: Spirit, speed, cooldowns, costs](skills-spirit-speed.md) | Spirit pool and reservation efficiency, attack / cast / action speed, server-tick limits, cooldown rounding, support cost multipliers |
| [Triggers and meta gems](triggers.md) | Energy (from cast time; added cast time counts double), Energy per crit / hit / ailment / block / dodge, Monster Power, Invocations, on-kill assumptions |
| [Minions, companions and totems](minions-totems.md) | Minion level from gem level, ally life / damage tables, which modifiers reach minions, per-minion reservation, totems |
| [Special mechanics](special-mechanics.md) | Impale (PoE2 30% / 20 stacks vs PoB's PoE1 10% / 5; impale → bleed combo), parry, dual wield, weapon sets, area rounding, projectiles and single-target DPS, combo, momentum, Presence |
| [Recovery and debuffs](recovery-debuffs.md) | Leech (strongest instance only, enemy leech resistance up to about 93%), recoup, flasks, curse and mark limits, debuff base values |

## Rules that change how to build

1. **Conversion is not free scaling.** Converted damage only uses modifiers for the type it ends up as. Build around the final type.
2. **Penetration does nothing below 0% resistance; exposure does.** Against low-resistance enemies, or after other resistance reduction, use exposure.
3. **Armour is weak against big hits, on both sides.** Enemy armour hurts slow, big hits least. Your own armour protects least against boss slams.
4. **Bleed, poison and ignite use only the strongest instance by default.** They scale with your biggest (critical) hits, not your attack speed, unless something lets them stack.
5. **Ailment chances and buildup depend on enemy level.** The ailment and poise thresholds rise steeply with level. Set the enemy level before judging shock, chill, freeze or stun.
6. **Crits roll accuracy twice.** Low hit chance cuts crit chance too.
7. **"More" beats "increased"** once you have a lot of increased. Rage is "more" (1% per Rage).
8. **Charges do nothing on their own in PoE2.** Only skills that consume them or "per charge" modifiers count.
9. **Chance-based defences raise EHP but not max hit.** Evasion, deflection and block make you tanky on average; only armour, resistances and pools stop one-shots.
10. **Leech barely works against endgame enemies.** Monster leech resistance is about 93% at level 82. Plan other sustain.
11. **Minions only use minion modifiers.** Your own damage and speed lines do nothing for them; minion gem level drives their base stats.
12. **Area grows radius by the square root, with rounding.** Small area bonuses often change nothing; check the breakpoints.
13. **PoB's DPS is single-target.** Extra projectiles, chains and pierce help clear, which PoB doesn't measure.
14. **Meta gem triggers depend on enemy level and on the socketed skills' cast times.** Added cast time counts double against Energy.
15. **Impale needs a second attack.** A hit that impales can't extract, and each attack hit extracts one impale (the strongest). PoE2 stores 30% × magnitude, up to 20 stacks; PoB uses PoE1 values (10%, 5) and lets the same skill extract its own impales. See [Special mechanics](special-mechanics.md#impale).

## What PoB does not model

**PoB ignores any modifier line it cannot fully read.** Lines with leftover text are flagged as unsupported and add nothing, on items (`Item.lua`) and passives (`PassiveTree.lua`, `PassiveSpec.lua`). A node or item whose value comes from such lines shows **0%** in PoB. That does not mean it is worthless.

PoB's mod cache (`src/Data/ModCache.lua`, 2026-12-16) knows 10,711 lines: 7,668 are fully applied, 1,123 only partly understood (so not applied), and 1,920 not at all (some of those have nothing to model).

Approximate count of not-applied lines by PoE2 mechanic:

| Mechanic | Lines not applied |
|---|---|
| Presence | about 106 |
| Glory | about 43 |
| Remnants | about 38 |
| Shades / Darkness | about 37 |
| Infusions / Archon | about 36 |
| Ambush | about 33 |
| Stealth | about 31 |
| Deflection | about 30 |

Charges, totems, block, impale and others also have dozens of lines each.

For the Shadow / Assassin mechanics (Ambush, Darkness, Shades, Stealth, Eclipse, Glory, Jagged Edge shards) see [Findings](../project/findings.md) and the [Eclipse Assassin build log](../build-logs/eclipse-assassin.md#6-engine-limits-and-how-to-read-before-re-testing).

**How to handle it when building:**

- Treat PoB's numbers as a **floor** for builds that rely on unmodelled mechanics. Compare options with it, but don't read it as real DPS.
- When an unmodelled effect matters, **approximate it with a modelled modifier** and write the approximation down. Example: Jagged Edge shards as "Adds 63 to 84 Physical Damage to Attacks".
- Check a specific line in `ModCache.lua`. If its entry ends with leftover text or is `nil`, PoB is not applying it.

## Settings that change the answers

- **Enemy level** (the Eclipse Assassin builds use 82): drives enemy accuracy, evasion, armour, ailment and poise thresholds, damage and life.
- **Enemy resistances and boss presets**, **enemy damage type**, conditions like Blinded, Dazed, Intimidated, Fully Broken Armour, and **charge / Rage / combo counts**.
- Record the settings with every measured number (the build logs do this).

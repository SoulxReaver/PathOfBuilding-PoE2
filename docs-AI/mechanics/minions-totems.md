# Minions, companions and totems

How PoB builds minions, companions and totems, and which of your modifiers reach them. From `src/Modules/CalcActiveSkill.lua` (minion creation), `CalcPerform.lua` (`initMinionModDB`, `addMinionModifiers`), `CalcDefence.lua` (reservation) and `src/Data/Misc.lua` (ally tables). PoB at upstream `868135a`, checked 2026-12-16. Part of [Game mechanics](README.md).

## Minion level comes from the gem level

- `data.minionLevelTable` maps **gem level → minion level: 2 per gem level** (gem 1 = level 2, gem 20 = level 40, gem 40 = level 80), capped at 100.
- Some skills override this: the minion takes the enemy level, the player level, or the triggering skill's level.
- *Builder's rule:* **+levels to minion gems are a huge multiplier.** Level drives both base life and base damage through the ally tables.

## Base stats

- **Life** = `monsterAllyLifeTable[minion level]` × the minion type's life multiplier. Hostile-type summons use the normal monster table instead. Some minions convert part of life to energy shield.
- **Damage** = `monsterAllyDamageTable[minion level]` × the minion type's damage multiplier × its attack time (unless the type ignores attack time).
- **Resistances** come from the minion type. **Companions** have their own resistance values.

## Which modifiers reach minions

- **Only modifiers written for minions apply to them** ("Minions deal X% increased damage", "Minions have +X% to resistances", "Minions have X% increased attack speed"). PoB passes these through `MinionModifier` lists.
- **Your own damage, speed and crit modifiers do not apply** to minion skills. Generic "increased damage" on your gear does nothing for a minion build unless it says minion.
- Auras and buffs that affect allies reach minions through their own rules.
- Minion skills are calculated as the minion's skills (the Calcs tab "Minion" section), using its own level, stats and items if the minion can hold items.

## Reservation and limits

- Minion skills reserve Spirit **per minion** ("multiple reservation"). Some modifiers make a number of minions free (`MinionFreeSpiritCount`). See [Skills: Spirit](skills-spirit-speed.md#reservation).
- Revive time: base from `global_resummon_time_ms` (companions: `global_companion_resummon_time_ms`).
- Minions take a different base stun duration from the player's.

## Totems and ballistas

- **Totem level** also comes from `minionLevelTable` (by the skill level).
- **Totems have their own maximum resistances** (75% base, `TotemFireResistMax` and similar).
- Totem skills use **totem placement speed** (base placement time 0.6 s; ballistas 0.35 s) and **totem action speed**, not your attack or cast speed alone.
- **Active totem limit** (`ActiveTotemLimit` / `ActiveBallistaLimit`) multiplies totem DPS and the number of ailments totems keep up.
- Some totem auras turn their reservation into a cost when the totem is placed.

## Not modelled or approximate

- Many minion-specific lines with conditions PoB can't read are ignored like any other unsupported line (see [What PoB does not model](README.md#what-pob-does-not-model)). Check minion items and passives in `ModCache.lua`.
- PoB assumes minions attack the configured enemy constantly. Pathing, uptime and deaths are not simulated.

## Related

- [Skills: Spirit, speed](skills-spirit-speed.md), [Damage](damage.md), [Ailments](ailments.md), [Mechanics index](README.md).

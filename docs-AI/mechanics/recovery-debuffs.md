# Recovery and debuffs: leech, recoup, flasks, curses, marks, wither and others

From `src/Modules/CalcOffence.lua` (leech), `CalcDefence.lua` (recoup, flasks), `CalcPerform.lua` (curses, debuffs) and `CalcSetup.lua` (base debuff values), PoB at upstream `868135a`, checked 2026-12-16. Part of [Game mechanics](README.md).

## Leech

- Each hit starts a **leech instance** that lasts **1 second** (`LeechBaseDuration`). "Faster leech" shortens it; leech rate is clamped so it never reaches zero.
- **Only the strongest active instance counts.** PoB works out the expected highest roll among active instances (crit share and damage range included), not a sum of all of them.
- The leechable amount per hit is capped at **40,000 damage** (`EffectiveMaxDamageForLeech`).
- **Enemies resist leech, more at higher level** (`data.monsterLeechResistanceTable`, applied as `1 − resistance`):

  | Enemy level | Leech resistance | Leech that applies |
  |---|---|---|
  | 1–30 | 0% | 100% |
  | 50 | 60% | 40% |
  | 70 | 84% | 16% |
  | 82 | 93% | 7% |
  | 84 | 94% | 6% |

  *Builder's rule:* **don't rely on leech for endgame sustain.** A "3% leech" line is worth about 0.2% against level-82 enemies. Check PoB's leech rate at the enemy level you play.
- "Instant leech" moves a share of each instance to instant recovery. Some modifiers make mana leech recover energy shield instead.
- **Dual wield:** both hands' instances are pooled into one expected highest roll.

## Recoup

- A share of damage taken is **recovered over time** as life, mana or ES, scaled by that pool's **recovery rate**. PoB counts recoup in EHP only when the setting allows it.

## Flasks and charms

- Flask effect: the flask's own increased effect plus "increased flask effect" (and magic-utility variants). PoB uses the **active** flasks you enable.
- Charm-related triggers use the charm charges per second you set (see [Triggers](triggers.md)).

## Curses and marks

- **Limits:** 1 curse and 1 mark on an enemy by default (`EnemyCurseLimit`, `EnemyMarkLimit`). Extra limit only from modifiers.
- **Curse effect** = base × (1 + increased curse effect + enemy's "curse effect on self") × more × **Magnitude**.
- **Hexproof** enemies block curses unless a modifier says curses ignore it. Marks still apply.
- **Doom** adds increased curse effect per Doom stack, up to a maximum.
- Consecrated ground on you halves curse effect on you.

## Debuffs and their base values

| Debuff | On the target | Source |
|---|---|---|
| Blind | 20% less accuracy and 20% less evasion | `CalcPerform.lua` |
| Intimidate | 10% increased damage taken, 10% reduced damage | `CalcSetup.lua` |
| Unnerve | 10% increased spell damage taken | `CalcSetup.lua` |
| Debilitate | 10% less damage | `CalcSetup.lua` |
| Crushed | −15% physical damage reduction | `CalcSetup.lua` |
| Maim | 30% reduced movement speed, 15% reduced evasion | `CalcSetup.lua` |
| Hinder | 30% reduced movement speed | `CalcSetup.lua` |
| Wither | Increased damage over time taken per stack, **up to 10 stacks** (some versions also add chaos damage taken from hits) | `CalcPerform.lua` |
| Shock | Increased damage taken (see [Ailments](ailments.md#shock)) | `CalcOffence.lua` |
| Exposure | Lower resistance (see [Damage](damage.md#elements-and-chaos-resistance)) | |
| Fully Broken Armour | 25% increased physical damage taken from hits | `CalcPerform.lua` |

Buffs on you with fixed base values: **Elusive** gives 15% chance to avoid all hit damage and 30% increased movement speed, both scaled by Elusive effect.

## Related

- [Defences](defences.md), [Damage](damage.md), [Ailments](ailments.md), [Mechanics index](README.md).

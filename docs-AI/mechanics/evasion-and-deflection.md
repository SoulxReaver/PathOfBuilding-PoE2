# Evasion and deflection (defence mechanics)

How PoE2's two Dexterity-side defences work, and exactly how PoB calculates them. **The formulas here are taken from the code** (`src/Modules/CalcDefence.lua`, PoB at upstream `868135a`). Where a community guide says something different, this page says so.

Part of [Game mechanics](README.md).

## In one minute

- **Evasion stops a hit completely.** An evaded hit does no damage, so it can't apply ailments either.
- **Deflection makes a hit weaker.** If a hit gets past evasion, deflection gets its own separate roll. A deflected hit deals 40% less damage by default.
- **They stack as two separate rolls**, evasion first, then deflection. PoB's average damage taken is `(1 − evade chance) × (1 − deflect chance × deflect effect)`.
- **Both get better when enemy accuracy drops.** Blinding an enemy cuts its accuracy by 20%.
- **Deflection often comes from evasion.** Modifiers like "Gain Deflection Rating equal to 10% of Evasion Rating" turn evasion you already have into a second layer.

## Evasion

### PoB's formula (monsters hitting you)

`calcs.monsterHitChance(evasion, accuracy)`:

```
enemy hit chance = 1 − (0.95 × Evasion) / (Evasion + 4 × EnemyAccuracy)
evade chance     = 0.95 × Evasion / (Evasion + 4 × EnemyAccuracy)
```

- The result is rounded and clamped: the enemy always hits at least 5% and at most 100% of the time.
- The evade cap is `data.misc.EvadeChanceCap`, the game constant `DefaultMaxEvadeChancePercent` = **95%**, unless a modifier changes `EvadeChanceMax`.
- Flat "+% chance to evade" (`EvadeChance` BASE) is added before the enemy's own hit-chance modifiers are applied.
- PoB works out melee, projectile, spell and spell-projectile evade chance separately, and splits the display when they differ.
- "Chance to Evade is Unlucky" (`UnluckyEvade`) squares the chance: `p × p / 100`.
- "Cannot Evade" or an enemy that "Cannot be Evaded" sets the chance to 0. "Always Evade" sets it to 100%.

### Where the video formula goes wrong

The guide describes evade chance as `1 − (1.25 × Accuracy) / (Accuracy + 0.3 × Evasion)`. In PoB that is `calcs.hitChance`, the formula for **your** hits against monster evasion. Monsters hitting you use the formula above. The two give similar numbers at mid-range evasion but drift apart:

| Evasion | Video formula | PoB (actual) |
|---|---|---|
| 5,245 | 42% | **47%** |
| 10,000 | 61% | **62%** |
| 20,000 | 77% | **75%** |

All three rows use an enemy accuracy of 1,353, the level-82 default in PoB. Trust PoB's number; the Calcs tab breakdown shows it.

### Enemy accuracy

- Base enemy accuracy comes from `data.monsterAccuracyTable[enemyLevel]` (`src/Data/Misc.lua`), so the enemy level set in the Configuration tab matters.
- "Enemies have an accuracy penalty against you based on distance" (`EnemyAccuracyDistancePenalty`) scales accuracy down linearly between 20 and 120 units of distance, to a minimum of 10%.

## Deflection

### PoB's formula

`calcs.deflectChance(deflection, accuracy)`:

```
deflect chance = 150 × (1 − EnemyAccuracy / (EnemyAccuracy + 0.12 × DeflectionRating))
```

The code writes it as "chance not to deflect = 150 × A / (A + 0.12 × D) − 50", which is the same thing. It is rounded and capped at **95%** (`data.misc.DeflectionChanceCap`). A rating below 1 gives 0%.

**The video's deflection formula matches the code.**

### Deflection rating

```
DeflectionRating = flat Deflection Rating
                 + (Evasion × EvasionGainAsDeflection% + Armour × ArmourGainAsDeflection%) × (1 + increased Deflection Rating)
```

- PoB parses "Gain Deflection Rating equal to X% of Evasion Rating" (17 variants in `ModCache.lua`) and the Armour version.
- "Increased Deflection Rating" scales the converted part, which is why those nodes are strong on high-evasion builds.

### Deflect effect

- A deflected hit takes **40% less damage** by default: game constant `BasePercentDamageDeflected`, stat `DeflectEffect`. Modifiers add to it, up to 100%.
- "Chance to Deflect is Lucky" (`DeflectIsLucky`, also a low-life version) gives `1 − (1 − p)²`.

### How PoB uses deflection in its numbers

- **Average damage and EHP** use `1 − deflect chance × deflect effect`. For example, 30% chance × 40% effect = 12% less damage on average.
- **Maximum hit taken** ignores deflection unless the chance is 100%, because one big hit may not be deflected.

### Example ratings

At enemy accuracy 1,353 (level-82 default):

| Deflection rating | Deflect chance |
|---|---|
| 525 (10% of 5,245 evasion) | 7% |
| 1,000 | 12% |
| 3,000 | 32% |
| 5,000 | 46% |

## Blind

Blind on the enemy (Configuration tab: "Is the enemy Blinded?") gives the enemy **20% less Accuracy** (and 20% less Evasion), scaled by blind effect (`CalcPerform.lua`). Less accuracy raises both evade and deflect chance.

## Not modelled, or only claimed by the guide

- The guide says deflection also reduces the **ailments** from a deflected hit. PoB's defence code applies deflection to hit damage only. Treat ailment reduction as unconfirmed in PoB numbers.
- An evaded hit avoids its ailments because it deals no damage. PoB has no separate ailment-avoidance figure for this.

## Applied: Eclipse Assassin (main build, 2026-12-16)

- Evasion 5,245 gives **47% evade** against level-82 accuracy (1,353).
- **Deflection rating 0, so 0% deflect.** The build has no "gain deflection from evasion" source, so this whole layer is unused. See the [build log](../build-logs/eclipse-assassin.md).

## Sources

- Code: `src/Modules/CalcDefence.lua` (`calcs.monsterHitChance`, `calcs.hitChance`, `calcs.deflectChance`, defence section around the `DeflectionRating` output), `src/Modules/CalcPerform.lua` (Blind), `src/Modules/Data.lua` and `src/Data/Misc.lua` (caps, base deflect effect, monster accuracy table).
- Community: a "PoE2 Guides" video on evasion and deflection (transcript supplied by the user, 2026-12-16). Its deflection formula matches PoB; its evasion formula is PoB's player hit-chance formula, not monster-vs-player evasion.

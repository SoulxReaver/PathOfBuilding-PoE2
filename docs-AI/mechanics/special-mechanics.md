# Special mechanics: impale, parry, dual wield, weapon sets, area, projectiles, combo, momentum, Presence

Smaller rules that change build choices. From `src/Modules/CalcOffence.lua`, `CalcPerform.lua`, `CalcSetup.lua` and `ConfigOptions.lua`, PoB at upstream `868135a`, checked 2026-12-16. Part of [Game mechanics](README.md).

## Impale

Sources: PoE2 wiki text on Impale (supplied by the user, 2026-12-16), PoB's own game constants (`src/Data/Misc.lua`) and skill text (`src/Data/Skills/`), and a Satang community video (2026-12-16). The wiki text and PoB's constants agree on every number.

### Rules

| Rule | Value / detail |
|---|---|
| What is stored | **30% of the pre-mitigation physical hit damage** of the impaling hit, × impale magnitude (game constant `ImpalePercentage` = 0.3) |
| Who can inflict | Any hit with physical damage, but **only if a modifier or skill enables impale**. Nothing impales by default |
| Who can extract | **Attack hits only.** A spell never extracts |
| **A hit that impales cannot extract** | The same hit can't both apply and use an impale |
| Per hit | **One impale per extracting attack hit**, always the **strongest** first. Supports such as "remove an additional Impale on Hit" extract more |
| Stacks | Up to **20** impales on a target (`ImpaleMaximumStacks`), each keeping its own stored damage. Over the cap, the **weakest** is discarded |
| Duration on monsters | **Unlimited.** Removed only by extracting or by the cap |
| Duration on you | 4 seconds (can be reduced) |
| Scaling | Stored damage is **not scaled again** by the extracting hit's damage modifiers. It was scaled on the impaling hit. **Impale magnitude** scales what is stored. Example from the wiki: a skill with 200% more impale magnitude stores 30% × 3 = **90%** |
| Mitigation | Stored damage is **pre-mitigation**. On extraction it is **added to the extracting hit's pre-mitigation damage**, and then the enemy's armour and other mitigation apply to that whole hit |
| Poisoned target | Extracting from a poisoned target causes an **explosion**: 20% of the impale's stored damage as unscalable physical damage to the target and everything within **1.5 m** (`PoisonImpaleAoEDamagePercentage` 0.2, `BaseImpaleAOERadius` 15). Struck targets get **Festering Wounds**: +2% poison effect for 4 s, up to 20 stacks |
| Other variants in the data | Spectral impale (60% area damage), electrified impale (40% plus extra electrocute buildup) |

### What this means for building

- **Impale needs two kinds of hits.** A skill that impales on **every** hit never extracts its own impales. Pair it with another attack that doesn't impale, or use a chance below 100%, or a skill or support that applies but doesn't extract (the Impale support says it impales "but be unable to extract Impales").
- **Extraction is limited by attack hits:** at most one impale per hit (unless a support adds more). Extraction rate = extracting attack hits per second. A slow impaler plus a fast extractor wastes nothing as long as the impaler keeps the stack topped up.
- **Big, slow impaling hits make the best stores.** The strongest impale is used first, and the weakest is dropped over 20.
- **The impale → bleed / poison combo.** Extracted damage joins the extracting hit's pre-mitigation damage, and bleed and poison are based on hit damage. So the bleed from a fast, high-magnitude skill (Satang's example: **Rake**) can scale with the impale stored by a big hitter (**Hammer Fall**). That follows directly from the wiki rule; worth one in-game check that the ailment really includes it.
- **Poison builds:** extracting from poisoned targets adds a small area explosion and up to +40% poison effect from Festering Wounds.
- **Impale magnitude modifiers** are the way to scale impale itself; damage modifiers on the extracting skill don't touch it.

### What PoB does instead (a big modelling gap)

| Topic | Game (wiki) | PoB (`CalcOffence.lua` impale section) |
|---|---|---|
| Stored amount | 30% × magnitude | **10%** (`ImpaleStoredDamageBase`, from a PoE1 source) |
| Max stacks | 20 | **5** (`ImpaleStacksMax`) |
| Who extracts | Another attack hit; an impaling hit can't extract | **The same skill**, as extra "Impale DPS" on its own hits |
| Mitigation | Applied to the extracting hit as a whole | Armour applied to the stored amount separately |
| Feeds the extracting hit's ailments | Yes (follows from the rule) | **No.** Ailments use the hit before impale |
| Impale magnitude modifiers | Scale the stored damage | Mostly **not parsed**; only a spell version parses |
| Poisoned-target explosion, Festering Wounds | Yes | Not modelled |

The 30% and 20-stack constants are loaded in PoB's data but nothing reads them.

**Result:**
- PoB **undervalues** impale per extraction.
- PoB **overvalues** a single skill that impales on every hit (it can't extract its own impales).
- PoB **can't show** impale combos between skills or impale feeding bleed or poison.

### How to approximate it in PoB until it's fixed

1. Measure the impaling skill's average **pre-mitigation** physical hit (Calcs tab).
2. Stored per impale = that hit × 30% × (1 + increased impale magnitude) × more impale magnitude.
3. Add a custom modifier in the Configuration tab: `Adds N to N Physical Damage to Attacks`, with N = stored per impale × impales extracted per hit (normally 1). Custom modifiers apply to every attack, so make the **extracting** skill the main skill and read only its numbers, or work in a copy of the build.
4. Set PoB's own impale stacks to **0** so its PoE1 impale DPS doesn't count as well.
5. Check supply: impales applied per second must be at least the extracting hits per second. If not, scale N down by the ratio.
6. Write the approximation in the build log.

## Parry

- A skill that can parry sets `CanParry`. A successful parry puts a **"more damage taken" debuff** on the enemy. Its size is the skill's base magnitude × parry debuff magnitude modifiers. The Calcs tab shows it under parry.
- PoB applies the debuff through the Configuration options; it doesn't simulate the timing of a parry.

## Dual wielding

- Skills that **hit with both weapons at once** get **double DPS** (`doubleHitsWhenDualWielding`).
- Other attacks **alternate**: PoB averages the two hands' damage and speed. Crit chance is averaged too, unless the skill combines both hands into one hit, in which case the two chances combine.
- Leech from both hands is pooled; see [Recovery and debuffs](recovery-debuffs.md).

## Weapon sets

- Passives saved under weapon set 1 or 2 only apply while that set is active. PoB calculates with the active set, so **the other set's passives score 0**. See [Findings](../project/findings.md).
- Points spent per weapon set: level needed = points used + 1 − 24 (quest points) − min(set 1 points, set 2 points). From the [Eclipse Assassin build log](../build-logs/eclipse-assassin.md#6-engine-limits-and-how-to-read-before-re-testing).

## Area of effect

```
area % = round(100 × (1 + increased area)) × round(100 × more area) / 100, rounded toward zero
radius = floor(base radius × floor(100 × √(area %/100)) / 100)
```

- **Radius grows with the square root of area:** +100% area is only about +41% radius.
- Rounding happens at every step, so small area changes often **don't change the radius at all**. PoB shows the next breakpoint for increased and more area.
- "Final radius" modifiers apply after area is converted to radius.

## Projectiles, chain, pierce, fork

- **PoB's DPS is for one target.** Extra projectiles raise the "projectile count" but **don't multiply DPS** unless the skill has a part for several projectiles hitting the same target, or repeats (Barrage-style skills turn extra projectiles into repeats).
- Chances such as "chance to fire 2 additional projectiles" count by their average.
- Chain, pierce and fork counts are shown, but **clear speed isn't simulated**. Judge clear yourself.

## Combo

- Combo is built by striking enemies. PoB doesn't simulate it: set the **Combo count** in the Configuration tab (`multiplierCombo`). Skills that spend Combo use that number.

## Momentum

- If a skill has momentum, PoB assumes the **average stacks** (halfway to maximum, plus any extra), unless you set a count.

## Presence and "Surrounded"

- **Presence** radius starts at **40** (`base_presence_radius`). Many Presence modifiers (about 106 lines) are not modelled.
- **Surrounded** means at least **5 enemies** within radius **30**. PoB uses the condition you set; it doesn't count enemies.

## Culling, Rage, charges, armour break

See [Damage](damage.md).

## Related

- [Damage](damage.md), [Ailments](ailments.md), [Skills: Spirit, speed](skills-spirit-speed.md), [Mechanics index](README.md).

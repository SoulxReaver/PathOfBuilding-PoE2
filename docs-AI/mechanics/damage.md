# Damage: hits, conversion, crit and enemy mitigation

How PoB turns a skill into hit damage, then how much of it the enemy actually takes. All formulas are from `src/Modules/CalcOffence.lua` and `CalcPerform.lua` (PoB at upstream `868135a`, checked 2026-12-16). Constants come from `src/Data/Misc.lua` and `src/Modules/Data.lua`.

## The order things happen

1. **Base damage:** the weapon (attacks) or the skill gem (spells), plus **added damage** ("Adds X to Y").
2. **Conversion and gain.** Skill conversion first, then global conversion, then "gain as extra".
3. **Modifiers:** increased/reduced (added together) × each "more/less" (multiplied).
4. **Double/triple damage, crit, lucky rolls.**
5. **Enemy mitigation:** armour for physical, resistance for elements and chaos, then "damage taken" modifiers.
6. **Speed × hit chance** gives DPS.

## Conversion (big PoE2 rule)

- **Converted damage only uses modifiers for the type it ends up as.** PoB pools converted damage into the final type *before* modifiers and applies only that type's modifiers (`calcDamage` is called with no inherited type flags). There is no PoE1-style "converted damage keeps earlier modifiers".
  - *Builder's rule:* after converting physical to cold, "increased physical damage" no longer helps the converted part, but "increased cold damage" does.
- **Order:** skill conversion (from the gem) is applied first. Global conversion (items, tree) then applies to what is left unconverted **and** to what the skill already converted.
- **Over 100%:** if conversions from one type add up to more than 100%, PoB scales them down proportionally to 100%. Each final share is rounded to a whole percent, as the game does.
- **Conversion order:** Physical → Lightning → Cold → Fire → Chaos.
- **Gain as extra** ("Gain X% of Physical as extra Cold") is worked out from the unmodified base, after conversion, and added on top. It does not remove the original damage.

## Modifiers

- All "increased/reduced" that apply are **added together**; each "more/less" is a **separate multiplier**. So a new "more" is usually worth more than the same number of "increased".
- **Rage:** each point of Rage gives **1% more attack damage** (spells only with a modifier that says so). Base maximum Rage is **30** (`BaseMaximumRage`).
- **Charges** (power, frenzy, endurance; base maximum 3 each) have **no effect on their own** in PoE2. PoB only counts them where a skill consumes them or a modifier says "per charge".

## Critical hits

- **Crit chance** = (base crit of weapon or skill + flat crit) × (1 + increased) × more, capped at **100%**.
- **Crits need a second accuracy roll.** In PoB's effective DPS, crit chance is multiplied by your chance to hit.
- **Crit damage bonus:** the player starts with **+100%** (`base_critical_hit_damage_bonus`), so a crit deals 2× by default. Bonus = flat × (1 + increased) × more.
- **Lucky crit chance** = 1 − (1 − p)².

## Lucky damage

- A lucky hit averages **min/3 + 2·max/3** instead of (min + max)/2. That is a bigger gain the wider the damage range is, for example lightning.
- PoB applies it per damage type: "Lucky hits", "critical hits are lucky" (crits only), elemental-only versions, and partial "chance for hits to be lucky".

## Hitting the enemy (accuracy)

```
your chance to hit = 1.25 × Accuracy / (Accuracy + 0.3 × EnemyEvasion), clamped to 5–100%
```

- Accuracy: 6 per character level, plus **6 per Dexterity** (`AccuracyPerDexBase`).
- Enemy evasion comes from `data.monsterEvasionTable[enemyLevel]`.
- Accuracy drops with distance between 20 and 90 units, down to −90% at maximum range.

## Enemy mitigation

### Physical: armour

```
reduction = EnemyArmour / (EnemyArmour + 10 × hit damage)
```

- Armour works worse against **bigger hits**: the same armour stops less of a huge hit.
- Enemy physical reduction cap: **75%**.
- **Negative armour** (armour broken below zero, when a source allows it) makes the enemy take *more* physical damage, up to +100%.
- **Fully Broken Armour:** the enemy takes **25% increased physical damage from hits** (scaled by "Fully Broken Armour effect"). Some modifiers extend this to fire, cold, lightning, or to all hit damage.
- "Ignore armour", "chance to ignore enemy physical damage reduction" and partial-ignore modifiers are applied before the cap.
- Enemy base armour comes from `data.monsterArmourTable[enemyLevel]`.

### Elements and chaos: resistance

- Enemy resistance is limited by its maximum (default **75%**, configurable up to the 90% hard cap) and a floor of −200%.
- **Penetration cannot push resistance below 0%.** It only lowers resistance down to a minimum (0% by default): `resist > min ? max(resist − pen, min) : resist`. Penetration does nothing against an enemy already at or below 0%.
- **Exposure** lowers the enemy's resistance itself, so it can take it below 0%.
- Some modifiers make chaos or elemental damage use the enemy's lowest (or highest) resistance; penetration then follows the element actually used.

### Damage taken

- Enemy "increased damage taken" is additive; "more damage taken" is multiplicative.
- Common sources: Intimidate (+10% damage taken), Unnerve (+10% spell damage taken), shock, Fully Broken Armour.

## Culling

Hits kill an enemy below a life threshold when a source grants culling:

| Enemy rarity | Threshold |
|---|---|
| Normal | 35% |
| Magic | 20% |
| Rare | 10% |
| Unique | 5% |

"Increased culling" scales these.

## Related

- [Ailments](ailments.md): bleed, poison, ignite, shock, chill, freeze, electrocute, stun.
- [Defences](defences.md) and [Evasion and deflection](evasion-and-deflection.md).
- [What PoB does not model](README.md#what-pob-does-not-model).

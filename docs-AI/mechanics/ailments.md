# Ailments and buildup (bleed, poison, ignite, shock, chill, freeze, electrocute, stun)

How PoB decides whether a hit applies an ailment and how strong it is. From `src/Modules/CalcOffence.lua` (ailment section) and constants in `src/Data/Misc.lua` / `src/Modules/Data.lua`, PoB at upstream `868135a`, checked 2026-12-16.

## The two numbers that drive most ailments

- **Ailment threshold** (shock, chill, ignite, and freeze / electrocute through poise): `data.monsterAilmentThresholdTable[enemyLevel]`. It grows steeply. At enemy level 82 it is **71,303**.
- **Poise threshold** (freeze, electrocute, heavy stun, pin): `data.monsterPoiseThresholdTable[enemyLevel]`.

Both scale with the enemy level set in the Configuration tab. **Bosses and high-level enemies need much bigger hits.** Check the enemy level before judging an ailment build.

## Damaging ailments: bleed, poison, ignite

| Ailment | Scales from | Deals | Base per second (of the hit's damage) | Base duration |
|---|---|---|---|---|
| Bleed | Physical | Physical | 30% | 8 s |
| Poison | Physical + Chaos | Chaos | 20% | 4 s |
| Ignite | Fire | Fire | 20% | 5 s |

The percentages come from the game constants (`BleedingHitDamagePercentPerMinute` 1,800, `Poison…` 1,200, `Ignite…` 1,200).

- **Only the strongest one counts.** By default each target holds **one** bleed, one poison and one ignite from you (`BleedStacksMax`, `PoisonStacksMax` and `IgniteStacksMax` are 1). PoB uses the strongest recent application, not the sum.
  - *Builder's rule:* damaging ailments scale with your **biggest hit**, not your hit rate. Faster hits help only by making a strong (for example critical) application more likely to be the active one.
- **Stacking needs a source:** "targets can be affected by +N of your poisons", a support that lets poison stack, "you can inflict an additional ignite", or "any number of poisons from this weapon".
- **Ailment damage is based on the hit before enemy mitigation.** PoB uses the stored hit damage before armour and resistance; the ailment's own damage type is then mitigated as damage over time.
- Ailment strength scales with "Magnitude" modifiers and the ailment's own damage modifiers. Duration scales with ailment-duration modifiers and is divided by "faster/slower" rate modifiers.

### Chance to bleed or poison

A flat chance: base × (1 + increased) × more, capped at 100%. Separate values on crits are possible.

### Chance to ignite (flammability)

```
flammability per hit = 20 × fire hit damage / ailment threshold, then (+ flat chance) × (1 + increased) × more
```

- Uses fire damage **before** mitigation.
- Flammability **adds up over the last 8 seconds of hits** (`BaseFlammabilityDuration`). Fast fire hits build ignite chance even when each hit is small.

## Non-damaging elemental ailments

### Shock

- **Chance** = 25 × lightning hit damage / ailment threshold (+ flat chance) × modifiers. Shock uses damage **after** mitigation.
- **Effect** = 50 × (damage ÷ threshold)^0.4 × effect modifiers, **base 20%**. The shocked enemy takes increased damage.
- Base duration 8 s.

### Chill

- Applies only if cold damage is above **1% of the ailment threshold** (threshold ÷ 100).
- **Effect** = 100 × cold damage ÷ threshold × effect modifiers, **capped at 50%** (`ChillMaxEffect`). Chilling-area skills start from **30%**. Duration 8 s.

## Buildup ailments: freeze, electrocute, heavy stun, pin

Each hit adds buildup; reaching 100% triggers the effect.

```
buildup per hit (%) = DamageScale × hit damage / poise threshold × (1 + increased buildup) × more × 100
```

| Effect | DamageScale | Damage that builds it | Notes |
|---|---|---|---|
| Freeze | 2.1 | Cold | Base duration 4 s |
| Electrocute | 1.7 | Only from sources that grant it (for example "lightning damage can electrocute") | 5 s on enemies |
| Heavy stun | 0.58 | Physical, fire, lightning, chaos | **Cold cannot heavy stun by default** (`ColdCannotHeavyStun`) |
| Pin | 4.2 | Only from sources that grant it | Counts as immobilisation |

- **Daze** on the enemy: **50% more heavy stun buildup**.
- "Immobilisation buildup" modifiers apply to freeze, electrocute and pin; ailment-threshold modifiers also affect freeze and electrocute.
- A skill with "freeze buildup instead of stun buildup" moves its stun modifiers to freeze.

## Exposure

A skill or modifier with an exposure chance (or "inflict exposure") lets you apply fire, cold or lightning exposure, which lowers that resistance on the enemy. See [Damage](damage.md#elements-and-chaos-resistance) for why exposure beats penetration against low-resistance enemies.

## Checked example: Eclipse Assassin, main build (Shadow Assault, enemy level 82)

| Stat | PoB |
|---|---|
| Ailment threshold | 71,303 |
| Bleed chance | 100% |
| Bleed DPS | 2,523 |
| Bleed duration | 8.8 s |
| Bleed max stacks | 1 |
| Ignite DPS | 3 (side damage only) |
| Heavy stun buildup per hit | about 0.02% |

The build's bleed depends on its biggest crits (3.5× crit damage). Heavy stun is not a real option against level-82 poise.

## Related

- [Damage](damage.md), [Defences](defences.md), [Mechanics index](README.md).

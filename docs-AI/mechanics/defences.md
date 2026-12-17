# Defences: resistances, armour, block, energy shield, EHP

Player-side defence rules as PoB computes them. From `src/Modules/CalcDefence.lua` and `CalcSetup.lua` (PoB at upstream `868135a`, checked 2026-12-16). Evasion and deflection have their own page: [Evasion and deflection](evasion-and-deflection.md).

## Layers in the order a hit meets them

1. **Avoid the hit:** evasion (attacks and, where modelled, spells), block, other avoidance.
2. **Make it weaker:** deflection, armour (physical), resistances (elemental and chaos), "damage taken" modifiers.
3. **Absorb it:** energy shield, then life (unless modifiers change the order, for example ES bypass).
4. **Recover:** regeneration, leech, recoup, recharge.

## Resistances

- Maximum resistance starts at **75%** for fire, cold, lightning and chaos. It can be raised up to the **90%** hard cap (`MaxResistCap`).
- Resistance below the maximum is wasted damage taken; over-cap counts as a buffer against resistance reduction (PoB shows `…ResistOverCap`).
- Enemy curses and exposure on you lower resistance; the Configuration tab sets these.

## Armour (physical)

```
physical reduction = Armour / (Armour + 10 × hit damage)
```

- Same formula as against enemies, with a player cap of **90%**.
- **Armour is strong against many small hits and weak against one big hit.** Check PoB's max-hit numbers, not only the average.
- Some modifiers convert part of armour into deflection rating (see [Evasion and deflection](evasion-and-deflection.md)).

## Block

- Base maximum block chance: **50%**. It can be raised, up to an absolute **90%** cap (`BlockChanceCap`).
- Spell block has its own base maximum (also 50%).

## Energy shield

- **Recharge:** 12.5% of maximum ES per second (`energy_shield_recharge_rate_per_minute_%` = 750), scaled by recharge rate modifiers.
- **Recharge starts 4 seconds** after you last took damage (`EnergyShieldRechargeDelay`). "Faster start of recharge" divides the delay.
- Some builds recharge from life instead (the code handles both).

## Guard

**Guard** is a temporary buffer that takes damage **before energy shield and life**.

- **How PoB applies it** (`CalcDefence.lua`): a hit is first reduced by your mitigation. Then Guard absorbs its **absorb rate** (up to 100%) of what remains, until the Guard runs out. The rest goes to ES and life.
- **Cap:** Guard can't exceed **2 × maximum life** (or 2 × maximum ES with a modifier that bases it on ES).
- **Sources don't add up in PoB:** it takes the **largest** Guard amount (`GuardAbsorbLimit` uses the maximum). Whether the game stacks Guard from different sources is not confirmed.
- **Short duration.** Guard sources last seconds: Cloak of Darkness 4 s, the mana-flask source 4 s, the Combo source 0.5 s, the excess-life-recovery source 10–20 s. Guard helps only if it's up when the big hit lands.
- **What PoB models:** only Guard from **flasks** ("Using a Mana/Life Flask grants Guard equal to X% of the flask's recovery") and from **Guard buff skills**. Most Guard lines are **not parsed**, including "Also grants N Guard", "Gain 750/1000 Guard per Combo expended", "Excess Life Recovery added as Guard" and **Cloak of Darkness**.

### Who benefits

Guard is best where it is **large compared with your life and ES** and **refreshed often**:

- **Combo spenders:** 750–1,000 Guard per Combo spent, for 0.5 s, timed with the spender.
- **Flask builds:** Guard equal to the flask's recovery for 4 s, if you drink often.
- **Excess-recovery builds:** strong regeneration or leech that is wasted at full life becomes Guard for 10–20 s. Given enemy leech resistance (see [Recovery](recovery-debuffs.md#leech)), regeneration is the realistic source.
- **Darkness builds with Cloak of Darkness:** large Darkness pools consumed often (see below).
- It matters most for **one-shot protection**: when it's up, it adds directly to the biggest hit you survive.

### Cloak of Darkness (Shadow skill)

- Persistent buff, **60 Spirit at every gem level**.
- While active, **Darkness you consume becomes Guard** lasting **4 s**: 4 Guard per Darkness at gem level 1, 6 at 5, 8 at 10, 12 at 15, **22 at 20**.
- Base maximum Darkness is 30 (`BaseMaximumDarkness`). Example: spending 42 Darkness at gem level 20 gives about **920 Guard** for 4 s. Gem level matters a lot.
- **PoB doesn't calculate it** (its stat has no mapping), and Darkness itself isn't modelled. Use the numbers here.

## Debuffs on the enemy that protect you

- **Blind** on the enemy: 20% less accuracy, which raises both your evade and deflect chance.
- **Intimidate** and other debuffs mostly raise *your* damage, not your defence; see [Damage](damage.md).

## How PoB measures survival

- **EHP (effective hit pool):** PoB simulates repeated enemy hits (enemy damage scales with `data.monsterDamageTable[enemyLevel]`, type from the "enemy damage type" setting) against all your layers, and reports how much raw damage you can take.
- **Average layers** (evasion, deflection, block) count by their chance: average damage taken × (1 − chance × effect).
- **Maximum hit taken** per damage type ignores chance-based layers unless they are guaranteed (100%). That is the "one-shot" number.
- *Builder's rule:* use EHP for "how tanky in general"; use maximum hit for "will a boss slam kill me". A build can have high EHP from evasion and still be one-shot.

## Related

- [Evasion and deflection](evasion-and-deflection.md), [Damage](damage.md), [Ailments](ailments.md), [Mechanics index](README.md).

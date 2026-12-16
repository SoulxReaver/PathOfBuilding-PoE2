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

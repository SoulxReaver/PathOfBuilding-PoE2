# Skills: Spirit, reservation, speed, cooldowns and costs

How PoB handles the Spirit pool, reserving skills, how fast skills run, cooldowns and costs. From `src/Modules/CalcDefence.lua` (`doActorLifeManaSpirit`, `doActorLifeManaSpiritReservation`), `CalcOffence.lua` (speed, `calcSkillCooldown`, costs) and `CalcPerform.lua` (action speed). PoB at upstream `868135a`, checked 2026-12-16. Part of [Game mechanics](README.md).

## Spirit

- **Pool** = (base Spirit) × (1 + increased) × more. The same formula as life and mana.
- **Sources:** the player starts with **0**. Spirit comes from quest rewards (+30, +30 and +40 in `QuestRewards.lua`), item bases with Spirit (body armour, sceptres; PoB reads the item's Spirit value) and modifiers.

### Reservation

```
reserved = base reservation × (1 + increased reserved) × more reserved / (1 + reservation efficiency) / more efficiency
```

- Flat values round to a whole number; percentage values to 2 decimals.
- **Efficiency divides**, so its value grows as it stacks: +100% efficiency halves the cost.
- **Skills that summon several things** (minions and other "multiple reservation" skills) reserve **per active instance**. Some modifiers make a number of minions free (`MinionFreeSpiritCount`).
- Some modifiers turn Spirit reservation into a percentage of life reserved per point of Spirit (`LifeReservePercentPerSpirit`).
- Unreserved Spirit is what's left after all reservations. The Calcs tab lists each skill's share.

*Builder's rule:* add up Spirit before planning persistent buffs and minions. Grim Bargain, Jagged Edge and similar each cost a fixed amount. One extra 30-Spirit gem needs 30 free Spirit, not "some".

## Skill speed

### Attacks

```
attack time = 1 / weapon attack rate (+ flat time added by the skill), then ÷ (1 + increased attack speed) ÷ more
```

- Speed comes from the **weapon's** attacks per second. Some skills replace it with their own time, or scale it by a fixed multiplier.
- **Dual wielding** alternates hands; PoB combines both hands' rates.

### Spells

```
cast time = the skill's base cast time (+ flat), then ÷ (1 + increased cast speed) ÷ more
```

### Action speed

- **Action speed** multiplies self-cast skills and attacks. Chill, freeze and slows lower it; some effects set a minimum.
- **Totems** use their own action speed.

### Hard limits

- Non-channelled skills can't run faster than the **server tick rate**: about 30.3 uses per second (`ServerTickTime` = 0.033 s), times repeats.
- A cooldown also caps speed: at most one use per cooldown (× repeats), unless the skill says the cooldown doesn't limit it.

## Cooldowns

```
cooldown = (base cooldown + added cooldown) / (1 + increased cooldown recovery rate)
```

- The result is **rounded up to a whole number of server ticks** (multiples of 0.033 s). Recovery speed only helps when it crosses a tick boundary; PoB shows the breakpoints.
- Skills that can **store extra uses** don't round.
- "Chance to not consume a cooldown" counts as extra uses on average.

## Costs

- **Supports multiply cost.** The gem's base cost is multiplied by every support's cost multiplier (`SupportManaMultiplier`), so long links get expensive fast.
- Flat additional costs (for example "+X to total mana cost") and "cost efficiency" or increased-cost modifiers apply after that. The result is rounded down.
- Costs can be in mana, life, energy shield, Rage or a percentage of a pool. Some modifiers move part of the mana cost to life or ES, or make a share of a reservation into a cost (totem auras, Divine Blessing–type skills).
- PoB rounds the way the game does, but its own comment says costs "may be slightly off due to rounding differences".

## Related

- [Triggers and meta gems](triggers.md), [Minions, companions and totems](minions-totems.md), [Damage](damage.md).

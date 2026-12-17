# Triggers, meta gems and Energy

How PoB works out how often triggered skills fire. From `src/Modules/CalcTriggers.lua`, PoB at upstream `868135a`, checked 2026-12-16. Part of [Game mechanics](README.md).

## Meta gems (Cast on Critical, Cast on Melee Hit, Cast on Elemental Ailment, on Block, on Dodge, on Charm use, Invocations)

A meta gem **gains Energy** from its condition. When Energy reaches its maximum, it **triggers every skill socketed in it** and resets.

### Maximum Energy

- Some meta gems have a fixed maximum. Others (and all **Invocations**) need the **sum of the socketed skills' Energy costs**.
- A socketed skill's cost comes from its **cast time**: `base cast time × energy per second + added cast time × energy per second × 2`. **Added cast time counts double.**
  - *Builder's rule:* socketing a slow spell, or anything that adds cast time, makes the whole package trigger less often.
- **Invocations** store Energy up to their own maximum ("maximum Energy" modifiers raise it). If the socketed skills cost more than an Invocation can hold, PoB falls back to treating them as self-cast.
- Ordinary meta gems **discard excess Energy** when they trigger; Invocations keep it.
- "Chance to refund half the Energy spent" and "chance to consume only half" are averaged over every outcome per triggered skill.

### Energy per event

| Meta gem | Event | Energy per event |
|---|---|---|
| Cast on Critical | Each critical hit | `energy per power × Monster Power × crit damage ÷ enemy ailment threshold`, **capped at Monster Power** |
| Cast on Melee Hit (fire / lightning spell) | Each melee hit | Same formula with the non-crit average hit |
| Cast on Elemental Ailment, Elemental Invocation | Each shock / ignite / freeze | Shock and freeze: a fixed amount × Monster Power. Ignite: scaled by unmitigated ignite damage ÷ ailment threshold, capped at Monster Power |
| Cast on Block | Each block | Fixed. Evaded or dodged hits can't be blocked, and it depends on enemy attack rate |
| Cast on Dodge | Each **whole metre** of dodge roll | Roll distance grows with √(movement speed). PoB assumes you roll continuously |
| Cast on Charm use | Each charm charge used | Uses the configured charm charges per second |

- **Monster Power** defaults to **20**, PoB's value for a unique enemy (`MonsterPower`). Configurable.
- "Increased Energy generated" multiplies every gain. Energy is rounded down to 0.01 per event.
- Hit-based energy uses **damage before enemy mitigation** relative to the enemy's **ailment threshold**. Bigger hits and lower-level enemies charge faster, up to the per-hit cap.

```
trigger rate ≈ (energy per event × events per second) / maximum Energy
```

## Other triggers

PoB keeps a list of other triggered skills (`CalcTriggers.lua` near the end), each with its own rule:

- **Trigger on use** (some supports): fires when the source skill is used.
- **On kill / on death** (for example Fiery Death, bone shrapnel, Volcanic Eruption): PoB **assumes every hit kills**. That is an upper bound; real rates are lower against bosses.
- **Chance from modifiers:** rate = source rate × chance.
- **Crit comparers** pick the best source skill by crit rate.
- Trigger **cooldowns round to server ticks** like normal cooldowns (see [Skills](skills-spirit-speed.md#cooldowns)), so cooldown recovery only helps at breakpoints.

## What to watch for

- If PoB says "assuming self-cast" or "no triggering skill found", the triggered skill's DPS is **not** a trigger rate. Check the source skill setup.
- Triggered skills get modifiers from the meta gem's quality and supports (`TriggeredSkillMod`).
- Energy and trigger rates depend on the **enemy level** (ailment threshold) and **Monster Power** settings. Record them with any measured number.

## Related

- [Skills: Spirit, speed, cooldowns](skills-spirit-speed.md), [Ailments](ailments.md) (ailment threshold), [Mechanics index](README.md).

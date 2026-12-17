# Eclipse Assassin (Shadow / Assassin, daggers): build log

The **working record** for the user's Eclipse + Ambush Assassin. It lists what was tested, the numbers, what was decided and why, and what PoB can't measure. Read this first, before re-analysing the build. Add new tests here so they don't have to be redone.

- **Core:** dual daggers. **Shadow Assault** (single target) and **Blade of Night** (clear, Eclipse dump). Shroud / Bloodstalker for stealth resets, **Eclipse** with **Grim Bargain** for permanent ambush.
- **Constraints set by the user:** keep elemental resistances capped. Uniques are allowed, and crafted rares cover whatever a unique lacks. Never overwrite the user's own builds; only update builds in `Builds/AI Builds/`.
- **Builds folder:** `C:\Users\<user>\Documents\Path of Building (PoE2)\Builds\AI Builds\` (moved off OneDrive; see [Running the App](../project/running-the-app.md)).

---

## 1. Saved builds (newest first)

| File (`AI Builds/…`) | What it is | SA DPS | BoN DPS | EHP | Notes |
|---|---|---|---|---|---|
| `SiahZ Perma Eclipse - Freeze Tech.xml` | SiahZ's freeze update applied to the Lazy Exile upgrades build | 10,700 frozen / ~4,500 not | 12,284 frozen / ~7,800 not | 15,850 | Conversion simulated, see §4 |
| `SiahZ Perma Eclipse - Endgame (Lazy Exile upgrades).xml` | **Main physical/bleed version.** SiahZ endgame + Lazy Exile takeaways | 8,422 | 8,658 | 13,907 | Coin slots empty; Tailwind off |
| `SiahZ Perma Eclipse - Endgame (uniques + crafted, tuned).xml` | Earlier unique/crafted pass | 2,095 (uber cfg) | 2,314 (uber cfg) | — | Measured with the uber config (§6) |
| `SiahZ Perma Eclipse - Endgame (uniques + crafted).xml`, `(improved)`, `(imported)` | Earlier stages | — | — | — | History only |
| `Lazy Exile Eclipse - Red Map (imported).xml` | Reference: Lazy Exile league starter | 3,714 | 4,213 | 4,808 | Level 90, gems 20 |

All numbers are PoB output at level 90 with gem level 20, using each file's saved config. Because Darkness, Ambush and Shades are not modelled (§5), **PoB DPS is a floor**. Use it to compare options, not as real DPS.

### 1.1 Main build snapshot: "Lazy Exile upgrades"

- **Weapons:** Ornate Knife MH (implicit: ambushing hits are Lucky) + Plate Piercer OH (implicit: ambushing hits break 1,750 armour). Both have +135%/110% phys, flat phys, 1–85 lightning and crit.
- **Armour:** Reckoner Jacket body (95% inc Evasion & ES; the base grants Tailwind on entering Stealth). Grinning Mask helmet (+120 life, +48 ES, 30% crit, fire/cold res). Daggerfoot Shoes (+100 life, 25% MS, res). Maligaro's Virtuosity gloves.
- **Jewellery:** Choir of the Storm amulet, Ryslatha's Coil belt, and crafted Topaz/Sapphire rings that cover the remaining resistances.
- **Skills:** Shroud (Conceal, Second Wind III, Resilient Shades II, Volatile Shades); Blade of Night (Inner Rage, Rageforged II, Chaos Attunement, Elemental Armament II); Shadow Assault (Crescendo II, Close Combat II, Bleed III, Overabundance II). Spirit: Grim Bargain (60), Jagged Edge (30), Mana Remnants L12 (30, needed for mana). Spirit 143, **23 unreserved**.
- **Tree:** 121 points (the level-90 budget). Includes Spectral Ward, First Principle of the Hollow, Mindful Awareness, the Evasion & ES nodes, and Pocket Sand.
- **Defence:** life 1,827, ES 1,546, evasion 5,245 (47%), all elemental res 75%, phys max hit 3,373, about 3.3 hits survived.
- **Deflection: rating 0, so 0% deflect** (checked 2026-12-16, enemy level 82). The build has no "gain Deflection Rating equal to X% of Evasion Rating" source, so this layer is unused. How it works: [Evasion and deflection](../mechanics/evasion-and-deflection.md).
- **Next defensive nodes (rank_passives, EHP):** Subterfuge Mask (5 pts, +15%), Deflection and Evasion (3–4 pts, +9–11%), Lucidity (5 pts, +10.6%).

---

## 2. Decision log

| Decision | Why (numbers) | Status |
|---|---|---|
| Use Ornate Knife + Plate Piercer (Lazy Exile) | Lucky ambush + 1,750 armour break are base implicits; big jump over the imported daggers | In main build |
| Spectral Ward + Reckoner Jacket + Evasion/ES nodes | EHP 4.8k (Lazy) → 13.9k; res all capped | In main build |
| Mana Remnants at level 12 | L20 needs 157 Int; L12 needs 86 | In main build |
| Keep Grim Bargain | Fuels Eclipse uptime; freeing its 60 Spirit isn't worth it | Kept |
| Don't remove the "Critical Damage" branch | It carries Ambush Damage ×3, Oath of the Brotherhood and a jewel socket (7 points) | Kept |
| Fill both Prospero's Coin slots | They were **empty**: free damage | **To do in main build** (§3.2) |
| Freeze tech (SiahZ update) | +27% SA / +42% BoN vs frozen targets; −47% SA unfrozen | Separate build; see §4 |
| 30-Spirit flex slot | Jagged Edge vs War Banner vs Wind Dancer; see §3.1 | **Open:** depends on the impale engine |

---

## 3. Tested options (measured on the main build unless noted)

### 3.1 Spirit gems (30 Spirit each; only one fits without more Spirit)

| Gem | Effect in PoB | Notes |
|---|---|---|
| **Jagged Edge** | **0%** (shards not modelled) | Gem level 20: up to **21 shards × 3–4 added phys** to melee hits. Simulated with "Adds 63 to 84 Physical Damage to Attacks": **+37% SA / +35% BoN** at full shards, about +18% at half. Shards come from **extracting Impales**, so you need an impale engine (Malice coin or Winter's Bite). |
| **War Banner** (planted) | **+28%** (+25% on Freeze Tech) | Bossing only; needs 30 Spirit (would leave −7) |
| **Wind Dancer** (3 stages) | +1,574 evasion (47→53%), **+13% EHP** | Stages are lost when hit; config `windDancerStacks` |
| **Ghost Dance** | 0 EHP (PoB only counts Ghost Shrouds = 3) | ES recovery on hit isn't modelled; config `useGhostShrouds` |
| **Cloak of Darkness** (60 Spirit) | Not calculated by PoB | Consumed Darkness becomes Guard for 4 s: 22 per Darkness at gem 20 (12 at 15). The build has about 42 max Darkness (30 + two items with +5–7), so a full spend gives about 920 Guard (gem 20), about 27% of the 3,373 phys max hit. It needs **60 Spirit; the build has 23 free**, so it only fits by dropping Grim Bargain or both 30-Spirit gems. Not adopted (2026-12-16); revisit with more Spirit. See [Defences: Guard](../mechanics/defences.md#guard). |
| Herald of Ice / Thunder | Clear only (shatter / shock explosions) | Not a DPS stat |

Spirit sources if you want a fourth buff: a Spirit roll on the body armour (SiahZ) or amulet. Dropping Jagged Edge or Mana Remnants frees 30. Dropping Grim Bargain frees 60 but costs Eclipse uptime.

### 3.2 Prospero's Coins (Assassin, Prospero's Blade node; 2 slots)

Main build (physical):

| Coin suffix | SA | BoN | EHP |
|---|---|---|---|
| **Back Stab** (50% ignore phys DR) | **+7.5%** | **+7.1%** | — |
| Integrated Efficiency, red (12%/red support) | +3.0% | **+8.9%** | — |
| Advanced Thaumaturgy (+10% quality) | 0 | +8.7% | — |
| Integrated Efficiency, green (4% skill speed/green) | +4.7% | 0 | — |
| Integrated Efficiency, blue (8% crit/blue) | +1.9% | +2.7% | — |
| Slink Away (deflection = 15% evasion) | — | — | **+4.3%** |
| Weapon Mastery: Malice ("Hits with Empowered Attacks Impale") | 0 (not modelled) | — | — |
| Grasp of the Void, Strike True, Shademaster, Lurk (+Darkness), Glory gen | `[UNSUPPORTED]` | | |

Freeze Tech: Back Stab does **nothing** (no physical damage left). IE red +7.8% BoN, IE green +6.6% SA, Thaumaturgy +6.7% BoN, Slink Away +5.2% EHP. That build has IE red + IE green equipped.

Coin item text for tests: `Rarity: Magic` / `<name>` / `Prospero's Coin` / `<mod line>`, equipped in slot `Prospero's Coin 1` or `2`.

### 3.3 Other measured effects

| Change | Effect |
|---|---|
| **Tailwind 10 stacks** (Reckoner Jacket base; config `multiplierTailwind`) | **+12% SA / +17% BoN** (main), +16% / +17% (Freeze). Lost when hit. Saved builds keep it **off** (conservative). |
| Ancestral Crescendo instead of Crescendo II | 0 in PoB (Empowered / ancestral boost not modelled) |
| **Deflection cluster** (measured 2026-12-16): Enhanced Reflexes (2 pts) + Deflection and Evasion (1 more pt) | EHP 13,907 → **15,186 (+9.2%)**, deflect 0 → **7%**, evade 47 → 50%. Adding the second Deflection and Evasion (1 pt, 4 total): **15,381 (+10.6%)**, deflect **10%**. DPS unchanged; phys max hit unchanged (chance-based). Tree is full (121), so points must come from elsewhere; candidates are judgment calls because PoB scores Ambush / Shade / High Alert nodes at 0 (unmodelled): Paralysed in Fear (dropped in the Freeze variant too), Eye for Trouble (only vs High Alert enemies). |
| **Jagged Edge has no shard source** (2026-12-16) | Shards come from **extracting impales**, and the main build has no impale source (coin slots empty, no Winter's Bite). So Jagged Edge's 30 Spirit currently does nothing in game either. Either add an impale source (Weapon Mastery: Malice coin, if your attacks are Empowered) or swap it for Wind Dancer (+13% EHP, §3.1). Impale rules: [Special mechanics](../mechanics/special-mechanics.md#impale). |

---

## 4. Freeze tech (SiahZ endgame update)

**Source:** SiahZ video update. Crescent Daggers (implicit "Ambushing Strikes are Lunaris Boosted" = 100% phys→cold + 100% inc freeze buildup). **Winter's Bite** (Glass Shank unique; freezes with Opening Blows, i.e. on enemies at ≥95% life, and impales frozen enemies 5×) on weapon set 2 with Whirling Blades, for instant Eclipse on bosses. Heavy Frost (frozen enemies: ignore non-negative ele res). Herald of Ice for clear. Rune of Renown (+50% Glory gen) in gloves. Coins: Integrated Efficiency + Grasp of the Void. Ascendancy: Prospero's Blade, Bloodstalker, Dark Fortune, then Marked for Death.

**How it was modelled in `Freeze Tech.xml`:**
- Both weapons rebased to **Crescent Dagger**, explicit mods kept. Because "Lunaris Boosted" is unparsed, each dagger carries an extra line, `100% of Physical Damage Converted to Cold Damage`, to stand in for it. The freeze-buildup half isn't modelled.
- **Heavy Frost** allocated (6 points through two +12% cold nodes). Paid for by dropping **Shade Life (4), Paralysed in Fear (1), Storm Surge (1)**, the lowest-value nodes once you freeze. Still 121 points.
- Shadow Assault: Bleed III → **Biting Frost II** (+40% vs frozen; bleed is dead after conversion).
- Jagged Edge → **Wind Dancer** (3 stages). *Revisit:* Winter's Bite impales feed Jagged Edge shards, so Jagged Edge may be stronger in game; see §3.1.
- Coins: IE red + IE green. Config `conditionEnemyFrozen = true`.

| | Main build | Freeze, frozen | Freeze, not frozen |
|---|---|---|---|
| Shadow Assault | 8,422 | **10,700** | ~4,500 |
| Blade of Night | 8,658 | **12,284** | ~7,800 |
| EHP | 13,907 | 15,850 | 15,850 |

**Verdict:** freeze is better for **mapping** (frozen packs, Herald of Ice shatter clear) and solves boss Eclipse generation through Winter's Bite. Against **bosses** it depends on freeze uptime, and ubers resist repeated freezes. Bleed + armour break gives steadier single-target damage until freeze buildup is high enough to re-freeze reliably.

**Not in PoB:** Winter's Bite (missing from the unique data), Lunaris Boost, Glory and Rune of Renown, Grasp of the Void, Shadowcloak (Dark Fortune).

---

## 5. Community sources compared

| | **SiahZ** (perma-Eclipse, freeze update) | **Lazy Exile** (red-map starter) | **Scria** (shade hit-based, campaign → early maps) |
|---|---|---|---|
| Damage type | Phys → cold (freeze) | Phys + lightning | Phys + flat (no DoT) |
| Single target | Shadow Assault + freeze + Heavy Frost | Shadow Assault | Shadow Assault + impale engine + War Banner |
| Clear | BoN + Herald of Ice + Bloodstalker | BoN + Shroud | BoN + Herald of Thunder |
| Defence | Spectral Ward, Subterfuge Mask planned | Weak (EHP 4.8k) | Evasion/ES, self-admittedly dies a lot |
| What we took | Core skills, coins idea, freeze variant | Daggers, Shroud supports, ES/evasion core | Tailwind, War Banner, Back Stab coin, impale → Jagged Edge (§3) |

### Scria: pros and cons for our build

**Pros (worth taking):**
- **Tailwind from the Reckoner Jacket we already wear:** +12–17% DPS and move/skill speed. Free.
- **Back Stab coin** (Scria's own coin): +7% on the physical build. That's the best single coin there.
- **War Banner** for bosses: +25–28% while planted. Needs 30 Spirit.
- **Impale engine → Jagged Edge:** the Malice coin ("Hits with Empowered Attacks Impale") + **Ancestral Crescendo** on Shadow Assault means every final strike impales and the next one extracts. That keeps Jagged Edge shards near max (about +35% simulated). It's the only source here that gives Jagged Edge a real job past levelling.
- Stacking the shade limit to 5 and pre-stacking shades with Shadow Assault during boss intros: same as ours.

**Cons / cautions:**
- It's a **campaign-end, unoptimised** character ("grabbed everything that made sense"), and he dies a lot. Don't copy his tree or defences.
- **Ancestral Crescendo replaces Crescendo II,** which loses the repeated final strike (fewer shades per cycle). PoB can't measure either side.
- The impale engine **takes a coin slot** away from Back Stab or Integrated Efficiency. That trade is unmodelled; test it in game.
- Reaper's Touch early and dismissing Bloodstalker conflict with SiahZ, who uses Bloodstalker for AoE/stealth. He plans Dark Fortune later too.
- On the **Freeze build**, Back Stab and bleed are useless. Jagged Edge still works because its flat phys gets converted to cold, as long as impales get extracted (Winter's Bite applies 5 to frozen enemies).
- Death Eater: he's never seen it proc. Skip.

**Combined recommendation (physical main build):**
1. Coins: **Back Stab** + **Malice** (impale engine) *or* **IE red**.
2. 30-Spirit slot: **Jagged Edge** if running the impale engine, otherwise **War Banner** for bosses.
3. Shadow Assault: test Ancestral Crescendo vs Crescendo II in game.
4. Wind Dancer / War Banner as a fourth buff once you get a Spirit roll.

---

## 6. Engine limits and how-to (read before re-testing)

- **Not modelled:** Ambush/Darkness/Shades/Stealth/Eclipse lines ([findings](../project/findings.md)), Lunaris Boost, Glory, Jagged Edge shards, Ghost Dance ES recovery, Empowered-attack impale, Ancestral Crescendo's boost, Winter's Bite (missing unique), several coin suffixes. Nodes that only carry these show **0%** in removal tests. That doesn't make them worthless.
- **Weapon-set passives:** nodes saved under `<WeaponSet2>` only apply when weapon set 2 is active. Calcs use set 1, so set-2 nodes score 0.
- **Point budget:** level needed = points used + 1 − 24 (quest points) − min(weapon set 1, weapon set 2 points). At level 90 this build has 121 points.
- **Deallocating** a node removes it and the nodes that depend on it, but not the path you took to reach it.
- **Approximations used:** Jagged Edge = `Adds 63 to 84 Physical Damage to Attacks` (full shards) through `damage_layers` probes. Lunaris = `100% of Physical Damage Converted to Cold Damage` on the weapons.
- **Uber config** (§1 tuned build): enemy takes 70% less damage (`DamageTaken MORE −70`), 50% elemental res.
- **Ad-hoc scripts:** run the MCP server's Python functions in the image (`import server as s`), with the builds folder mounted at `/builds`. See [MCP server](../project/mcp-server.md) for the tool list.

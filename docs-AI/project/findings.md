# Findings & Observations

[← Back to index](../README.md)

Things noticed while analysing the repository (state as of 2026-12-12, branch `dev`, commit `868135ae4`). Each item says where to look.

## Data gaps

| Finding | Detail |
|---|---|
| **No uniques for several weapon classes** | `Data/Uniques/sword.lua`, `dagger.lua`, `axe.lua`, `claw.lua`, `flail.lua`, `traptool.lua`, `fishing.lua`, `coin.lua`, `incursionlimb.lua` contain only section comments. Sword's history shows it inherited PoE1 content and was later emptied. |
| **Orphan unique files** | `Data/Uniques/soulcore.lua` and `tincture.lua` exist (empty) but are not in `itemTypes` in `Modules/Data.lua`, so they are never loaded. `tincture` is a PoE1 leftover. |
| **Empty mod file** | `Data/ModIncursionLimb.lua` is 106 bytes with no mods, so Transcendent Limbs only have implicits. |
| **`Uniques/Special/New.lua` is empty** | Placeholder for announced-but-unreleased uniques. |

## Code / data quirks

| Finding | Detail |
|---|---|
| **`Warstaff` weapon type is unreachable** | Quarterstaves are `type = "Staff", subType = "Warstaff"`. `Item:BuildModListForSlotNum` sets `weaponData.type = base.type` (`"Staff"`), and ModParser maps "with Quarterstaves" to `ModFlag.Staff`. The `["Warstaff"]` entry in `data.weaponTypeInfo` and `ModFlag.Warstaff` (Global.lua) are not used by any base. Probably harmless, but could confuse contributors. |
| **`Thrusting One Hand Sword` legacy entry** | Still in `weaponTypeInfo`; no PoE2 base uses it. |
| **34 duplicate base display names** | e.g. *Golden Blade* (Demigod vs. normal), *Montante*, *Studded Boots*, and many Runeforged/Runemastered bases. Bases are keyed by GGG ID; `data.itemBasesByName` + `Item:ResolveBaseCandidate` pick one using the saved ID, level and attribute requirements. Pasting item text without a `Base Type Id` relies on this heuristic. |
| **Hidden bases are common** | 301 of 1,840 bases are `hidden` (unique-only, Runeforged, Demigod, test bases like *Energy Blade*, *Keyblade*). They are in the data but not offered in normal base lists. |
| **Darkness / Ambush / Shade / Stealth stats are not modelled** | Checked against the 1.0 tree: ModParser parses none of the lines about Ambushing Skills, Maximum Darkness, Darkness regeneration or consumption, Shade limit / duration / life, Remnants, or "enemies Hitting you are Unlucky". Only "while in Stealth" movement speed and mana regen lines, and "against Rare/Unique enemies" damage, parse. Persistent buffs like Eclipse, Grim Bargain and Jagged Edge, and supports like Crescendo, Overabundance, Inner Rage and Rageforged, change no damage stat. For Shadow / Assassin Darkness builds, PoB's DPS is a floor; compare options with it, but don't read it as real DPS. |
| **More Assassin / dagger mechanics not modelled** | `Ambushing Strikes are Lunaris Boosted` (Crescent Dagger implicit) parses to nothing. Glory and "increased Glory generation" are not modelled. Jagged Edge has no shard count config, so its added damage never applies. Several Prospero's Coin suffixes (Grasp of the Void, Strike True, Shademaster, Lurk in the Shadows, Glory generation, Weapon Mastery: Malice impale) are unsupported or have no effect. The *Winter's Bite* Glass Shank unique is missing from `Data/Uniques`. Workarounds and measured approximations: [Eclipse Assassin build log](../build-logs/eclipse-assassin.md#6-engine-limits-and-how-to-read-before-re-testing). |
| **Impale uses PoE1 values** | `CalcOffence.lua` stores 10% per impale (`data.misc.ImpaleStoredDamageBase`) with 5 max stacks (`ImpaleStacksMax` in `CalcSetup.lua`), citing a PoE1 source. PoE2's game constants loaded in `Data/Misc.lua` say 30% (`ImpalePercentage`) and 20 stacks (`ImpaleMaximumStacks`), but nothing reads them. Impale is a separate DPS line on the impaling skill itself, but in PoE2 a hit that impales can't extract, and only attack hits extract (one per hit, strongest first). So PoB overvalues single-skill impale, undervalues stored damage, and never adds impale damage to the extracting hit (no impale-to-bleed/poison combos). Most "Impale Magnitude" lines don't parse. Candidate for an upstream PR. Details: [Special mechanics](../mechanics/special-mechanics.md#impale). |
| **Weapon-set passives only apply to their set** | Nodes saved under `<WeaponSet1>` / `<WeaponSet2>` get a `WeaponSetN` condition (`CalcSetup.lua`). Calculations use the active set, so the other set's nodes add nothing to the shown stats. |
| **`liveTargetVersion = "0_1"`** | In `GameVersions.lua`, while `latestTreeVersion` is `1_0`. This is the *build format* target, not the tree version, but the naming is easy to mix up. |

## Documentation

| Finding | Detail |
|---|---|
| **`docs/rundown.md` is out of date** | Mentions PoE1 concepts (bandits, pantheon, Shaper/Elder, Necromantic Aegis, `New.lua` in `Data/`) and is missing newer files (CalcTriggers, Compare tab, Party tab, trade, PoEAPI, BuildExportPoE2, set services). |
| **Good existing docs** | `docs/modSyntax.md`, `docs/addingMods.md`, `docs/addingSkills.md`, `docs/calcOffence.md` are the best starting points. Some of their line-number links are stale (e.g. `modSyntax.md` points `createMod` at `ModTools.lua#L20-L46`; it is now at line 57). |

## Size & complexity hot spots

| File | Lines | Note |
|---|---|---|
| `Modules/ModParser.lua` | 7,496 | `specialModList` alone is ~4,200 lines of one-off patterns |
| `Modules/CalcOffence.lua` | 6,820 | `calcs.offence` is one very long function |
| `Classes/ItemsTab.lua` | 4,614 | UI + crafting + item set logic in one class |
| `Modules/CalcDefence.lua` | 4,364 | EHP simulation is the most intricate part |

## Healthy signs

- 62 busted spec files covering offence, defence, items, tree, import and UI; runnable in Docker.
- Clear separation between generated data (`src/Data`, never hand-edited) and templates (`src/Export`).
- Recent commits are small and focused (renames, crash fixes, import reporting).
- Only 17 `TODO`/`FIXME` markers across `Modules/` and `Classes/`.

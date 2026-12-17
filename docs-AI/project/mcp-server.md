# MCP Server (AI build assistant)

[← Back to index](../README.md)

Lets Claude (or any MCP client) create, inspect and improve builds using **PoB's own calculation engine**, running headless in Docker. Builds are saved straight into your PoB `Builds` folder so you can open them in the desktop app.

## How it works

```
Claude Code ──MCP stdio──► docker run -i pob-mcp
                              python3 mcp/server.py      (stdlib only, mcp/minimcp.py)
                                │ JSON lines
                                ▼
                              luajit mcp/lua/bridge.lua  (loads src/HeadlessWrapper.lua once, ~8 s)
                                └─ real PoB: Build, CalcsTab, ItemsTab, SkillsTab, PassiveSpec
```

Every tool that changes the build returns `statChanges` (before → after for DPS, life, ES, resists, EHP, …).

## Setup

1. Start **Docker Desktop**.
2. Build the image (from the repo root):
   ```bash
   docker compose -f mcp/docker-compose.yml build
   ```
3. Check it works:
   ```bash
   docker compose -f mcp/docker-compose.yml run --rm selftest
   ```
   It should end with `SELFTEST PASSED`.
4. In Claude Code, open this repo. `.mcp.json` registers the `pob` server; approve it when asked (or run `/mcp`).

**Rebuild the image after updating the repo** (step 2), because the image contains a copy of `src/`.

### Builds folder

The default is `%USERPROFILE%\Documents\Path of Building (PoE2)\Builds`.

- `.mcp.json` mounts it with `--mount type=bind,source=${USERPROFILE}/Documents/Path of Building (PoE2)/Builds,target=/builds`. Claude Code expands only plain `${VAR}` there; a nested default like `${A:-${B}}` is passed through literally and Docker fails with `invalid mode: /builds`. If your builds folder is elsewhere, add a local-scoped override instead of editing the shared file (local scope takes precedence over the project's `.mcp.json`; user scope does not): `claude mcp add pob --scope local -- docker run -i --rm --mount "type=bind,source=<your folder>,target=/builds" pob-mcp:latest`.
- `docker-compose.yml` (build and selftest) honours `POB_BUILDS_DIR` if set.

If Claude Code reports the `pob` server as failed to connect, check that Docker Desktop is running and the image exists (`docker image ls pob-mcp`), then reconnect with `/mcp`.

New builds are saved to `Builds/AI Builds/`, and existing files are never overwritten unless you ask. To **view** a build, open PoB → the build list → `AI Builds` folder, or paste the returned `buildCode` into *Import/Export Build → Import*.

The PoB desktop app only lists that folder if its build path is the same one the container mounts. If Windows redirects Documents to OneDrive, the app uses `OneDrive\Documents\Path of Building (PoE2)\Builds` by default: either set *Options → Build save path* to the mounted folder, or mount the OneDrive folder through the local override above.

### HTTPS-scanning antivirus / proxy

If `docker build` fails with `certificate verify failed`, your antivirus or proxy is re-signing HTTPS traffic. On this machine that was Norton "Web/Mail Shield". Put its root certificate (PEM) in `mcp/certs/*.crt` and rebuild. Those files are git-ignored. To export it on Windows (PowerShell):

```powershell
$c = Get-ChildItem Cert:\LocalMachine\Root | ? Subject -like "*Norton*" | select -First 1
"-----BEGIN CERTIFICATE-----`n" + [Convert]::ToBase64String($c.RawData,'InsertLineBreaks') + "`n-----END CERTIFICATE-----" | Set-Content mcp\certs\norton-root.crt -Encoding ascii
```

## Tools

| Area | Tools |
|---|---|
| Build I/O | `load_build` (build code, pobb.in / poe.ninja / pastebin link, XML, or saved build name), `import_build_planner` (in-game Build Planner `.build` file or `.zip` of stages, see below), `new_build`, `save_build`, `export_build_code`, `list_saved_builds` (PoB `.xml` builds plus `.build` / `.zip` planner files) |
| Inspect | `build_info`, `get_stats`, `get_breakdown`, `damage_layers` (see below) |
| Character & tree | `set_class`, `set_level`, `search_passives`, `allocate_passives`, `deallocate_passives`, `rank_passives` (results marked `ascendancy` cost ascendancy points), `rank_removals` (value of each allocated passive, least valuable first; flags `unmodelled`, `attribute`, `weaponSet`, `socket`), `rebalance_attribute_nodes` |
| Items | `list_equipped_items`, `get_item_text`, `equip_item`, `unequip_item`, `list_item_slots`, `search_uniques`, `search_bases` |
| Skills | `add_skill_group`, `remove_skill_group`, `set_main_skill`, `edit_gem`, `rank_supports`, `search_gems` |
| Config | `list_config`, `set_config` |

### Damage layers

`damage_layers` explains the main skill's damage and shows which layer is lacking:

- **Layers** (main hand for dual-wield attacks): per damage type, the share of the hit, flat base damage, the total *increased* and *more* multipliers, and the enemy multiplier (resistance, penetration, armour, damage taken). Also hit chance, crit chance, crit multiplier, the crit factor `1 + chance × (multiplier − 1)`, and uses per second.
- **Probes:** standard-sized upgrades, each applied alone as a temporary Config-tab custom modifier and ranked by CombinedDPS gain. Defaults: 30% increased Damage / Physical / Elemental, 10% more Damage, flat added physical and lightning, 10% gain as extra chaos, 30% increased crit chance, +1% base crit, 30% increased crit damage bonus, 10% attack speed, 10% lightning penetration, enemies take 10% increased damage. Pass `probes` to test your own lines. Lines PoB can't parse come back with an `error`.

How to read it: additive layers you have already stacked (e.g. ×4 increased) give little per probe, while an under-invested layer gives close to its face value (10% more ≈ +10%). A probe with 0% gain means that layer is capped or overridden, for example Maligaro's Virtuosity fixes the crit damage bonus. The probes are removed afterwards, so the build is unchanged.

### Importing Build Planner files

PoE2's in-game Build Planner (and sites such as Mobalytics that export it) uses a JSON `.build` format. PoB can only **export** it ([`BuildExportPoE2.lua`](../../src/Modules/BuildExportPoE2.lua)); `import_build_planner` is the fork's inverse of that exporter. Pass a path inside the Builds folder to a `.build` file, or to a `.zip` of them plus `stage` (a substring of the file name, e.g. `"Endgame"`, `"ACT 2"`).

| `.build` field | Mapped to |
|---|---|
| `ascendancy` (e.g. `Shadow1`) | class + ascendancy via `spec:ImportFromNodeList` |
| `passives[].id`, `weapon_set` | tree node `stringId`, weapon-set allocation. A node may be listed several times; listed as shared or in both sets → shared, in one set only → that set |
| `skills[].id`, `support_skills` | gem `gameId`, one socket group per skill |
| `inventory_slots[]` (`inventory_id`, `slot_x`) | PoB slot via `data.buildFileInventorySlotMap`; the game's `Charm1` x=0-2 → `Charm 1-3` |
| `additional_text` / `unique_name` | rare item text (base + listed mods) or the unique from PoB's database |

The format does not record everything, so the importer fills gaps and reports each choice under `import.assumptions` (and anything it could not map under `import.warnings`):

- **Character level** (default 90) and **gem level** (default 20, quality 0). Level-20 gems can have attribute requirements the build can't meet; lower utility gems with `edit_gem` and run `rebalance_attribute_nodes`.
- **Main skill:** the imported group with the highest CombinedDPS. Skills PoB adds itself (e.g. a weapon's default attack) are not considered.
- **"+5 to any Attribute" nodes:** each goes to the attribute with the largest unmet requirement, then to the most-required attribute ([`attribute_nodes.lua`](../../mcp/lua/attribute_nodes.lua)).
- **Base implicits:** the planner lists only the mods the author chose, so the importer adds the base's implicits (e.g. a Topaz Ring's Lightning Resistance).

Planner builds are plans, not rolled items. Use the numbers to compare options, not as in-game DPS.

## Files

| File | Purpose |
|---|---|
| [`mcp/lua/bridge.lua`](../../mcp/lua/bridge.lua) | JSON command loop inside headless PoB; registers the command modules below |
| [`mcp/lua/planner_import.lua`](../../mcp/lua/planner_import.lua) | `import_planner` command: Build Planner `.build` → PoB build |
| [`mcp/lua/damage_layers.lua`](../../mcp/lua/damage_layers.lua) | `damage_layers` command: layer breakdown and probe ranking |
| [`mcp/lua/node_values.lua`](../../mcp/lua/node_values.lua) | `rank_removals` command: what each allocated passive is worth (what-if removal) |
| [`mcp/lua/tree_view.lua`](../../mcp/lua/tree_view.lua) | `tree_layout` (node positions, edges and orbit arcs), `tree_state` (allocated nodes), `node_paths` (nodes to allocate to reach a node). Used by the web advisor's tree; bridge commands only, not MCP tools |
| [`mcp/lua/attribute_nodes.lua`](../../mcp/lua/attribute_nodes.lua) | Attribute-node assignment (used by the importer) and the `rebalance_attributes` command |
| [`mcp/pob_client.py`](../../mcp/pob_client.py) | `Bridge`: starts and talks to the LuaJIT engine process. Shared with the poe2-build-coach web app, which uses this fork as a submodule |
| [`mcp/server.py`](../../mcp/server.py) | MCP tools, build-code encode/decode, saving to the Builds folder |
| [`mcp/minimcp.py`](../../mcp/minimcp.py) | Minimal MCP stdio protocol (no pip dependencies, so no PyPI access needed) |
| [`mcp/selftest.py`](../../mcp/selftest.py) | End-to-end check without an MCP client |
| `mcp/Dockerfile`, `mcp/Dockerfile.dockerignore`, `mcp/docker-compose.yml` | Image based on the upstream test image (`pathofbuilding-tests`, Alpine + LuaJIT) |
| `mcp/certs/` | Optional extra CA certificates |

## Staying in sync with the community repo

The MCP server is fork-owned code and modifies no upstream file. Follow the sync procedure in the [Development Guide](development-guide.md#2-syncing-with-the-community-upstream), then rebuild the image (it contains a copy of `src/`) and run `selftest`.

The bridge only calls PoB's public-ish entry points: `HeadlessWrapper.lua` (`newBuild`, `loadBuildFromXML`), `build:SaveDB`, `calcsTab.mainOutput` / `GetMiscCalculator`, `itemsTab:CreateDisplayItemFromRaw` / `AddDisplayItem`, `skillsTab:ProcessSocketGroup`, `spec:AllocNode` / `SelectClass` / `ImportFromNodeList` / `SwitchAttributeNode`, `configTab.input` / custom modifier groups + `BuildModList`. The upstream test suite uses the same functions, so they rarely change. If an upstream change does break one, `selftest` will show which tool failed.

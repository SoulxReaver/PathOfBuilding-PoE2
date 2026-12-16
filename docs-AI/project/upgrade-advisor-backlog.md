# Upgrade advisor — backlog and decisions

Working backlog for the **upgrade advisor web app**: a UI that loads your current build and the build you want, and recommends what to upgrade, with Path of Building as the calculation core. Claude keeps this page up to date as the single place for plans, open questions and decisions.

## How this page is used

- **IDs never change or get reused.** Epics `E#`, stories `E#-##`, questions `Q-##`, decisions `D-##`.
- **Story status:** Todo → Ready → In progress → Done (or Blocked / Dropped, with a reason).
- **Question status:** Open → Assumed (working default, still to confirm) → Decided (moves to the decision log).
- **Milestones:** MVP (first usable version), v1, Later.
- Every change of plan, answer or finished story is recorded here in the same change as the code, as with the rest of docs-AI.
- New work found while building gets a new story here before it starts.

## Decision log

| ID | Decision | Why |
|---|---|---|
| D-01 | PoB stays the calculation engine, wrapped through the existing bridge (`mcp/lua/bridge.lua`); no changes to `src/`. | PoB's numbers are the value; wrapping keeps upstream merges clean (CLAUDE.md rule 1). |
| D-02 | Backend: Python + FastAPI, sharing one bridge client module with the MCP server. | The bridge client already exists in Python; FastAPI gives validation, async and API docs. The no-PyPI rule applies to the MCP server only. |
| D-03 | Frontend: React + TypeScript + Vite, Tailwind + shadcn/ui, TanStack Query; PixiJS for the tree later. | Ecosystem for tables, charts and canvas work. Confirmed by D-17. |
| D-04 | New top-level `webui/` folder (`api/`, `app/`), registered in the development guide. | Fork code may only live in registered fork folders. |
| D-05 | Run with Docker Compose next to `pob-mcp`; desktop wrapper (Tauri) only later. | Same workflow as the MCP server; one command to start. |
| D-06 | Long jobs stream progress over Server-Sent Events, run on a pool of 2–4 bridge workers. | Each LuaJIT process does one calculation at a time. |
| D-07 | Single user, runs locally. No hosting or app accounts. | Answer to Q-01. |
| D-08 | (Replaced by D-22.) Current character loads through PoE account sign-in in the MVP. Pasting a PoB code stays as a fallback for development and if sign-in is blocked. | Answer to Q-02. Risk: the official API needs a registered OAuth client; E2-04 must confirm this is possible for a personal app before E2 work depends on it. |
| D-10 | Target builds come from guide stages: in-game Build Planner `.build` files (the format Mobalytics and the game export), single or zipped by stage, imported with `import_build_planner`. The stage that fits the current character's level is picked automatically, with manual override. | Answer to Q-03. Stage names ("ACT 2", "Endgame") need mapping to levels: E2-05. |
| D-11 | (Replaced by D-26.) Recommendations show cost from the MVP. | Answer to Q-05. Conflicts with D-12 for rare items, which have no fixed price: Q-13. |
| D-12 | Gear in the MVP: stat weights per slot plus a weighted trade-search link. No automated listing fetches. | Answer to Q-06. |
| D-13 | Items with UNSUPPORTED mods get a warning and are never ranked as gains. | Answer to Q-07. |
| D-14 | (Replaced by D-26.) Prices are estimates from market price data for uniques, gems and currency. Rare items show "check trade link" instead of a price. Which data source (and its terms) is settled in E4-01. | Answer to Q-13. |
| D-15 | Recommend any upgrade, ranked together; upgrades on the path to the target build are marked. | Answer to Q-12. |
| D-16 | A full recommendation run may take up to a minute, with a progress bar and cancel. | Answer to Q-10. Final candidate limits follow E3-07 measurements. |
| D-17 | Front end is React. | Answer to Q-08. |
| D-18 | Browser only for now (localhost). The Tauri spike E7-03 stays in Later. | Answer to Q-09. |
| D-19 | The app saves builds, scoring profiles and recommendation history to a local SQLite file. | Answer to Q-11. |
| D-20 | The user's current character and its guide are the test case for every recommendation feature. | Answer to Q-14. Gives a real build to judge results against. |
| D-21 | The user creates branches and commits. Claude leaves changes uncommitted and says which files changed. | Answer to Q-15. |
| D-22 | The advisor never signs in or holds PoE tokens. You sign in and import your character in the PoB app (its existing sign-in), and save the build; the advisor loads the newest saved build from the Builds folder. Pasting a PoB code stays as the fallback (E2-01). | Answer to Q-16, from the E2-04 findings: PoB's sign-in uses PoB's own client id, the API rules forbid sharing it, and no new client ids are issued. |
| D-23 | Run recommendations on a pool of 3 warm bridge workers. Each loads the build once, then takes one category (passives, supports, gear). Start limits: passives within 5 points, top mod tiers only for gear; widen if runs stay well under the budget. | E3-07: 4–9 ms per candidate, a full run about 6–8 s on three workers. |
| D-24 | (Replaced by D-26; findings kept in E4-01.) Price estimates come from poe.ninja's PoE2 economy API: uniques from the item overview, currency and uncut / lineage gems from the exchange overview. The local API fetches them with a descriptive User-Agent, caches for at least an hour per league, and shows the price age. | E4-01. Settles where D-14's prices come from. |
| D-25 | Trade links are built offline the way PoB does it (`trade2/search/<league>/<deflate + base64url query>`), using PoB's own trade-stat data. The advisor makes no trade API calls; E4-03 stays blocked. | E4-01. Fits D-12 and D-22. |
| D-26 | The advisor shows no prices. Recommendations rank by gain only; the user judges cost through the trade-search link (E4-02). No price data is fetched. | User decision, 2026-12-14. Replaces D-11, D-14, D-24. Removes the only outside data source from the MVP. |
| D-09 | Default scoring: meet resistance caps and a health floor first, then maximise damage. Other presets selectable. | Answer to Q-04. |

## Open questions

| ID | Question | Epic | Status | Working answer |
|---|---|---|---|---|
| Q-01 | Who will use it: just you, friends, or the public? | E7 | Decided | Just you, running locally. See D-07. |
| Q-02 | How do you bring in your current character for v1? | E2 | Decided | PoE account sign-in. See D-08. |
| Q-03 | Where do target builds come from? | E2 | Decided | Guide stages by level. See D-10. |
| Q-04 | What should better mean by default? | E3 | Decided | Survive first, then damage. See D-09. |
| Q-05 | Should recommendations know what upgrades cost? | E4 | Decided | No. The user checks prices on the trade site. See D-26. |
| Q-06 | Gear in the first version: stat weights only, or real listings? | E4 | Decided | Stat weights per slot plus a weighted trade-search link. See D-12. |
| Q-07 | Is PoB data current enough for the 1.0 league? | E3 | Decided | Warn on UNSUPPORTED mods and never rank them as gains. See D-13. |
| Q-08 | React or Svelte for the front end? | E5 | Decided | React. See D-17. |
| Q-09 | Browser only, or a desktop app later? | E7 | Decided | Browser for now. See D-18. |
| Q-10 | How long may a full recommendation run take? | E1 | Decided | Up to a minute, with a progress bar. See D-16. |
| Q-11 | Where does state live: memory per session or SQLite? | E1 | Decided | Saved to a local file. See D-19. |
| Q-12 | Recommend only toward the target build, or also off-plan upgrades? | E3 | Decided | Any upgrade, on-plan ones marked. See D-15. |
| Q-14 | Which build is the real test case during development? | E0 | Decided | The user's current character and its guide. See D-20. |
| Q-15 | Who handles git branches and commits? | E7 | Decided | The user. See D-21. |
| Q-16 | How does the character get from PoB's sign-in into the advisor? | E2 | Decided | Import in PoB, the advisor picks up the saved build. See D-22. |
| Q-13 | Where do prices come from, given the app does not fetch trade listings (D-12)? | E4 | Dropped | No prices in the app (D-26). |

## Milestones

- **MVP** (34): E0-01, E0-02, E0-03, E0-04, E0-05, E1-01, E1-02, E1-03, E1-04, E1-05, E1-07, E1-08, E2-01, E2-02, E2-03, E2-04, E2-05, E2-06, E3-01, E3-02, E3-03, E3-04, E3-07, E4-01, E4-02, E5-01, E5-02, E5-03, E5-04, E5-05, E5-06, E6-01, E6-02, E7-01
- **v1** (5): E1-06, E3-05, E3-06, E6-03, E7-02
- **Later** (3): E4-03, E5-07, E7-03

## Epics and stories

### E0 · Foundation

Repo layout, shared bridge client and dev environment, within the fork rules in CLAUDE.md.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E0-01 | Story | Register the webui folder in the development guide | Ready | P0 | S | MVP |
| E0-02 | Story | Extract the bridge client from mcp/server.py into a shared module | Ready | P0 | M | MVP |
| E0-03 | Story | Docker Compose services for the API and the app | Todo | P0 | M | MVP |
| E0-04 | Chore | Test and lint setup for API and app | Todo | P1 | S | MVP |
| E0-05 | Chore | Test case from the user's current character and guide | Todo | P0 | S | MVP |

**E0-01 — Register the webui folder in the development guide.** Add webui/ as a new top-level fork folder, as CLAUDE.md rule 1 requires, and give it a docs-AI page.
- [ ] Development guide lists webui/ as a fork folder
- [ ] docs-AI/project/webui.md describes the architecture
- [ ] The upstream diff check in CLAUDE.md prints nothing

**E0-02 — Extract the bridge client from mcp/server.py into a shared module.** Move process start, read and call into mcp/pob_client.py so the MCP server and the web API share one way of talking to PoB.
- [ ] mcp/pob_client.py owns starting the bridge and sending commands
- [ ] server.py imports it and behaves the same
- [ ] MCP selftest passes unchanged
- [ ] docs-AI mcp-server.md updated

**E0-03 — Docker Compose services for the API and the app.** Run the API and the front end side by side, with hot reload in development.
- [ ] One compose command serves API and app on localhost
- [ ] PoB src is mounted read-only
- [ ] Builds folder path comes from an environment variable
- [ ] API image uses the same LuaJIT base as `mcp/Dockerfile` (PoB needs LuaJIT `2460b3f`+, see E3-07)

**E0-05 — Test case from the user's current character and guide.** Store the user's character (as a PoB code until sign-in works) and the guide's `.build` stages as test fixtures, per D-20.
- [ ] Character and guide stages load in tests
- [ ] A note in this page records which character and guide they are

**E0-04 — Test and lint setup for API and app.** pytest for the API, ESLint and tsc for the app, one command runs both.
- [ ] Tests run in CI and locally with one command
- [ ] New endpoints need a test to merge

### E1 · Bridge API

A FastAPI service that runs Path of Building calculations through a pool of headless workers.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E1-01 | Story | FastAPI skeleton with health check and error model | Todo | P0 | S | MVP |
| E1-02 | Story | Pool of bridge workers | Todo | P0 | M | MVP |
| E1-03 | Story | Load build endpoint | Todo | P0 | S | MVP |
| E1-04 | Story | Stats and breakdown endpoints | Todo | P0 | S | MVP |
| E1-05 | Story | Long jobs with progress stream and cancel | Todo | P0 | M | MVP |
| E1-06 | Chore | Session lifetime and cleanup | Todo | P2 | S | v1 |
| E1-08 | Chore | Bridge: rank_supports fails on builds with no main skill group | Todo | P1 | S | MVP |
| E1-07 | Story | Local SQLite store for builds, profiles and history | Todo | P1 | M | MVP |

**E1-01 — FastAPI skeleton with health check and error model.** Base service with validated inputs and clear errors.
- [ ] /health returns the PoB version
- [ ] Errors are JSON with code, message and hint
- [ ] Inputs validated at the boundary

**E1-02 — Pool of bridge workers.** Two to four LuaJIT bridge processes. Each session is pinned to one worker that holds its build.
- [ ] Pool size set by environment variable
- [ ] A crashed worker is reported and replaced
- [ ] Concurrent requests never mix build state

**E1-03 — Load build endpoint.** Accept a PoB code, a pobb.in or poe.ninja link, or a saved file, and return a session id with build info.
- [ ] All four sources load
- [ ] Bad input returns an actionable error

**E1-04 — Stats and breakdown endpoints.** Expose get_stats and get_breakdown for a session.
- [ ] Key stats returned in one call
- [ ] Breakdown available for any stat name

**E1-05 — Long jobs with progress stream and cancel.** Ranking runs report progress over Server-Sent Events and can be cancelled.
- [ ] Progress events carry done, total and current best
- [ ] Cancel stops work within a second
- [ ] Jobs time out with a clear message

**E1-07 — Local SQLite store for builds, profiles and history.** One local database file (path from an environment variable, git-ignored) per D-19.
- [ ] Loaded builds, scoring profiles and past recommendation runs survive a restart
- [ ] Schema versioned with simple migrations
- [ ] Database file is never committed

**E1-08 — Bridge: rank_supports fails on builds with no main skill group.** Found in E3-07: `rank_supports` errors with "No skill group nil" when the build has no main skill group (a fresh level-1 build). Fix in `mcp/lua/bridge.lua` (fork code) with a clear error or a fallback group, and a selftest case.
- [ ] Clear, actionable error or sensible default group
- [ ] Test added to `mcp/selftest.py`

**E1-06 — Session lifetime and cleanup.** Expire idle sessions and free their worker.
- [ ] Idle sessions expire after a set time
- [ ] Expired session returns a clear error

### E2 · Build import and target

Load your current character and the build you want, and show the gap between them.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E2-01 | Story | Load current character from a PoB code or link (fallback) | Todo | P1 | S | MVP |
| E2-02 | Story | Pick a target build | Todo | P0 | M | MVP |
| E2-03 | Story | Gap analysis between current and target | Todo | P1 | L | MVP |
| E2-04 | Spike | Import a live character through PoE account sign-in | Done | P0 | M | MVP |
| E2-06 | Story | Pick up the newest character saved from PoB | Todo | P0 | M | MVP |
| E2-05 | Story | Pick the guide stage that fits the current level | Todo | P0 | M | MVP |

**E2-01 — Load current character from a PoB code or link (fallback).** Kept as the fallback to account sign-in (D-08): used during development and if sign-in is not available.
- [ ] Paste box accepts code or link
- [ ] Character class, level and main skill shown after load

**E2-02 — Pick a target build.** Choose the build you are aiming for: a link, a saved file, or a planner stage at a given level (import_build_planner).
- [ ] Target loads into its own session
- [ ] Planner stage and level can be chosen

**E2-03 — Gap analysis between current and target.** Show what differs: passives, gems and supports, and gear slots.
- [ ] Target passives not yet taken, with point cost
- [ ] Gem and support differences per skill group
- [ ] Slots where the target item differs
- [ ] Key stats side by side

**E2-05 — Pick the guide stage that fits the current level.** Map stage names in a guide's `.build` zip to level ranges (SiahZ's guide has: "ACT 1", "ACT 2", "ACT 3", "ACT 4 & Beyond", "Day 3 Endgame") and pick the one that fits the character; let the user override.
- [ ] Stage chosen automatically from the character's level
- [ ] User can switch stage
- [ ] Unknown stage names ask the user once and remember the mapping

**E2-06 — Pick up the newest character saved from PoB.** Watch the Builds folder (path from configuration) and offer the most recently saved build as the current character, per D-22.
- [ ] Newest saved build offered on the load screen, with its name and save time
- [ ] Saving again in PoB updates it in the advisor without a restart
- [ ] Builds written by the advisor itself (`AI Builds/`) are not picked as the current character
- [ ] docs-AI explains the steps: sign in and import in PoB, save, open the advisor

**E2-04 — Import a live character through PoE account sign-in.** Find out what the official sign-in flow needs (LaunchServer.lua handles it in the desktop app) and whether a personal local web app can use it: client registration, scopes, token storage, rate limits.
- [x] Written finding: feasible or not, and what it would take
- [x] Outcome: D-08 revisited; replaced by D-22, follow-up story E2-06

Findings so far (2026-12-14):
- PoB already signs in: `src/Classes/PoEAPI.lua` runs OAuth with PKCE as a public client (`client_id=pob`), redirecting to `localhost:49082–49084` via `src/LaunchServer.lua`. Scopes: `account:profile`, `account:leagues`, `account:characters`, `account:trade`. Characters come from `api.pathofexile.com/character/poe2` (list) and `/character/poe2/<name>`; `ImportTab.lua` turns the response into a build. Tokens are kept in PoB's settings (`lastToken`, `lastRefreshToken`, `tokenExpiry`).
- GGG's developer docs: new applications are not being accepted, so the app cannot get its own client id. Apps must identify themselves with their own client id in the User-Agent, keep one product per application, and not share credentials. Public-client tokens last 10 hours, refresh tokens 7 days.
- So calling the API as `client_id=pob` from the advisor would present it as PoB, against those rules. The clean route is to let PoB itself sign in and import, then hand the build to the advisor (Q-16).

### E3 · Recommendation engine

Rank upgrades across passives, gems and gear by a scoring profile you control.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E3-01 | Story | Scoring profile: what better means | Todo | P0 | M | MVP |
| E3-02 | Story | Passive recommendations toward the target tree | Todo | P0 | M | MVP |
| E3-03 | Story | Support gem and gem swap recommendations | Todo | P0 | M | MVP |
| E3-04 | Story | Stat weights per gear slot | Todo | P0 | L | MVP |
| E3-05 | Story | One next-best-upgrade list | Todo | P1 | M | v1 |
| E3-06 | Chore | Cache evaluated candidates per build | Todo | P2 | S | v1 |
| E3-07 | Spike | Measure how fast PoB recalculates | Done | P0 | S | MVP |

**E3-01 — Scoring profile: what better means.** Weights for damage, effective health, resistance caps and a custom stat, with presets such as mapping, bossing and hardcore.
- [ ] One score function used by every ranker
- [ ] Profile saved per build
- [ ] Presets selectable
- [ ] Survival score includes evade and deflect chance as PoB computes them ([Evasion and deflection](../mechanics/evasion-and-deflection.md)); deflection counts for average damage taken, not for max hit
- [ ] Test: on the Eclipse Assassin main build (0 deflection), deflection-from-evasion nodes appear among the top survival upgrades

**E3-02 — Passive recommendations toward the target tree.** Use rank_nodes and rank_passives, scored by the profile, and flag nodes on the path to the target tree.
- [ ] Ranked by gain per point
- [ ] Nodes on the target path marked
- [ ] Ascendancy nodes listed apart

**E3-03 — Support gem and gem swap recommendations.** Use rank_supports to suggest swaps per skill group.
- [ ] Top swaps per skill group with stat change
- [ ] Gems PoB cannot model are flagged

**E3-04 — Stat weights per gear slot.** Simulate adding each mod to each slot and turn the gains into weights, reusing the approach in TradeQueryGenerator.lua.
- [ ] Top weighted mods per slot with gain percent
- [ ] Mods marked UNSUPPORTED are flagged

**E3-05 — One next-best-upgrade list.** Merge passives, gems and gear into one ranked list.
- [ ] Each item shows type, cost and gain
- [ ] Filter by type

**E3-06 — Cache evaluated candidates per build.** Skip re-running a candidate when the build has not changed.
- [ ] Cache keyed by build hash and profile
- [ ] Second run is measurably faster

**E3-07 — Measure how fast PoB recalculates.** How many candidates one worker evaluates per second on a typical build. Decides pool size and how many candidates to try.
- [x] Numbers for three builds of different complexity
- [x] Recommendation for pool size and candidate limits (D-23)

Findings (2026-12-14). Measured with `mcp/lua/bridge.lua` on PoB `src` at upstream `868135a`, one LuaJIT process on a 2-vCPU cloud machine (a desktop PC should be faster). "Candidate" = one what-if recalculation; times include damage and effective health unless noted.

| Build | Load | Passives (DPS) | Passives (EHP) | Supports | Gear mods |
|---|---|---|---|---|---|
| Eclipse Assassin, main (lvl 90) | 0.9 s | 525 in 2.7 s (5.1 ms) | 525 in 2.0 s (3.8 ms) | 294 in 2.7 s (9.2 ms) | 320 in 1.9 s (6.1 ms) |
| Lazy Exile Eclipse (lvl 90) | 1.1 s | 564 in 3.2 s (5.6 ms) | 564 in 3.5 s (6.1 ms) | 283 in 1.3 s (4.7 ms) | — |
| Burning Minion (lvl 97, large file) | 2.1 s | 741 in 4.2 s (5.7 ms) | 741 in 5.2 s (7.0 ms) | 266 in 2.0 s (7.3 ms) | 320 in 3.0 s (9.4 ms) |

- Bridge start-up: 2.6 s. Importing a guide stage (`import_planner`): 1.7–3.1 s per stage.
- Passives: all node types within 5 points. Gear: test mods added to each equipped item (parse + recalculation).
- A full run (passives + supports for 2–3 skill groups + about 1,000 gear-mod candidates) is roughly 15–20 s on one worker, 6–8 s split over three. Well inside the one-minute budget (D-16).
- PoB `src` needs LuaJIT at commit `2460b3f` or later (the code uses `+=`); a stock distro LuaJIT fails to load `Modules/Main.lua`. The API image must use the same base as `mcp/Dockerfile`.
- Found: `rank_supports` errors with "No skill group nil" on a build without a main skill group (E1-08).

### E4 · Gear and trade

Turn stat weights into item searches, then real listings ranked by gain per cost.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E4-01 | Spike | PoE2 trade site and price data access, terms and rate limits | Done | P0 | M | MVP |
| E4-02 | Story | Weighted trade search link from stat weights | Todo | P0 | M | MVP |
| E4-03 | Story | Fetch listings and rank by real gain per cost | Blocked | P2 | L | Later |
| E4-04 | Story | Budget filter and currency normalisation | Dropped | P2 | M | Later |
| E4-05 | Story | Price estimates on recommendations | Dropped | P0 | M | MVP |

**E4-01 — PoE2 trade site access, terms and rate limits.** Check what the trade site allows and how PoB's TradeQuery files handle it.
- [x] Written finding on terms and limits
- [x] Decision on automated fetching or links only (D-24, D-25)

Findings (2026-12-14):
- **Trade links need no API.** PoB opens `https://www.pathofexile.com/trade2/search/<league>/<query>` where `<query>` is the search JSON, deflated and base64url-encoded (`TradeHelpers.B64GzipEncode`, used in `TradeQuery.lua`). The weighted-sum stat filter (`type: "weight"`) is supported. Mod-to-trade-stat ids ship with PoB in `src/Data/QueryMods.lua` and `src/Data/TradeSiteStats.lua`, so links can be built offline.
- **Trade API is out of reach.** PoB's searches and listing fetches (`api/trade2/search`, `api/trade2/fetch`) send PoB's OAuth token (`account:trade` scope). The advisor has no client id of its own (see D-22), so E4-03 (fetch listings) is blocked.
- **Price estimates: poe.ninja.** Its documented economy endpoints cover PoE2: `/poe2/api/economy/stash/current/item/overview` (unique weapons, armours, accessories, flasks, charms, jewels, relics, tablets) and `/poe2/api/economy/exchange/current/overview` (currency, uncut gems, lineage supports, runes, soul cores, essences and more). Regular skill gems are not listed; price them through uncut gems. Rules: send a descriptive User-Agent with contact, respect HTTP caching (about 5 minutes, ETag), don't poll faster than the hourly refresh, keep volume low, desktop apps should go through their own backend, no stability guarantee. Prices for uniques are estimated from the official trade API.
- PoB also reads currency rates from `web.poecdn.com/api/currency-exchange`; not needed if poe.ninja's exchange overview is used.

**E4-02 — Weighted trade search link from stat weights.** Build a weighted search and open it on the trade site in the browser. No automated fetching.
- [ ] One link per slot
- [ ] Search uses the slot's stat weights

**E4-03 — Fetch listings and rank by real gain per cost.** Simulate each listed item in PoB and rank by gain per currency.
- [ ] Respects rate limits
- [ ] Shows gain and price per item

Blocked (2026-12-14): needs the trade API with an OAuth client id of the advisor's own; none are issued (E4-01, D-22). Revisit if GGG opens applications again.

**E4-05 — Price estimates on recommendations.** *Dropped (2026-12-14, D-26): the user checks prices on the trade site.* Attach an estimated price to uniques, gems and currency-based upgrades from the source chosen in E4-01 (D-14); rares show "check trade link". Cache prices per league and show their age.
- [ ] Unique, gem and currency upgrades show an estimated price
- [ ] Rare items show a trade link instead of a price
- [ ] Price age shown; refresh at most once per set period

**E4-04 — Budget filter and currency normalisation.** *Dropped (2026-12-14, D-26): needs prices.* Compare prices in one currency and filter by budget.
- [ ] Budget input
- [ ] Prices shown in one currency

### E5 · Web app

React front end: load builds, compare them, browse and try recommendations.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E5-01 | Story | App shell: React, TypeScript, Vite, Tailwind, shadcn/ui | Todo | P0 | S | MVP |
| E5-02 | Story | Load build screen | Todo | P0 | S | MVP |
| E5-03 | Story | Build overview: current against target | Todo | P0 | M | MVP |
| E5-04 | Story | Recommendations list with try-it preview | Todo | P0 | L | MVP |
| E5-05 | Story | Progress display for long jobs | Todo | P0 | S | MVP |
| E5-06 | Story | Gear slot view with stat weights | Todo | P0 | M | MVP |
| E5-07 | Story | Passive tree viewer | Todo | P2 | XL | Later |

**E5-01 — App shell: React, TypeScript, Vite, Tailwind, shadcn/ui.** Base app with routing, theme and an API client.
- [ ] App builds and runs in Docker
- [ ] API client typed from the OpenAPI schema

**E5-02 — Load build screen.** Paste or pick the current build and the target build.
- [ ] Both builds load with clear errors
- [ ] Recent builds remembered

**E5-03 — Build overview: current against target.** Key stats side by side with the gap highlighted.
- [ ] Damage, health, resistances and defences shown
- [ ] Gap highlighted

**E5-04 — Recommendations list with try-it preview.** Each recommendation shows its stat changes and can be tried in the session and reverted.
- [ ] Try applies the change and shows new stats
- [ ] Revert restores the previous state
- [ ] Filter by type and milestone

**E5-05 — Progress display for long jobs.** Show real progress and a cancel button while ranking runs.
- [ ] Progress bar from the event stream
- [ ] Cancel button works

**E5-06 — Gear slot view with stat weights.** Paper-doll of slots, each with its top weighted mods and trade link.
- [ ] Every slot clickable
- [ ] Weights and link shown per slot

**E5-07 — Passive tree viewer.** Draw the tree from src/TreeData with PixiJS and highlight recommendations and the target path.
- [ ] Pan and zoom
- [ ] Recommended nodes highlighted

### E6 · Save and export

Write results back to Path of Building and keep a history of what you tried.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E6-01 | Story | Save tried changes as a new build | Todo | P1 | S | MVP |
| E6-02 | Story | Copy PoB code of the result | Todo | P1 | S | MVP |
| E6-03 | Story | Snapshot history and compare | Todo | P2 | M | v1 |

**E6-01 — Save tried changes as a new build.** Write to Builds/AI Builds with save_build. Never overwrite the user's own build.
- [ ] New file opens in the PoB desktop app
- [ ] Existing names are never overwritten

**E6-02 — Copy PoB code of the result.** One click copies the export code.
- [ ] Copy button gives a code PoB imports

**E6-03 — Snapshot history and compare.** Keep snapshots of tried states and compare any two.
- [ ] List of snapshots
- [ ] Side-by-side stats

### E7 · Packaging and upkeep

One-command start, optional desktop wrapper, and safe syncing with the community repo.

| ID | Type | Story | Status | Pri | Size | Milestone |
|---|---|---|---|---|---|---|
| E7-01 | Story | One-command start and docs | Todo | P1 | S | MVP |
| E7-02 | Chore | Upstream sync check in CI | Todo | P1 | S | v1 |
| E7-03 | Spike | Desktop wrapper with Tauri | Todo | P2 | M | Later |

**E7-01 — One-command start and docs.** Start everything with one command, documented in docs-AI.
- [ ] Fresh clone runs with one command
- [ ] docs-AI page updated

**E7-02 — Upstream sync check in CI.** Run the CLAUDE.md diff check on every PR.
- [ ] CI fails if any community file changed

**E7-03 — Desktop wrapper with Tauri.** Can the web app ship as an installable app with the PoB workers bundled?
- [ ] Written finding with size and effort

## Change log

- 2026-12-14: Backlog created: 8 epics, 38 stories and spikes, 12 questions. Q-01, Q-02, Q-03, Q-04 and Q-06 set to working assumptions, waiting for confirmation.
- 2026-12-14: Q-01, Q-02, Q-04 decided (D-07, D-08, D-09). E2-04 sign-in spike moved to MVP, P0, Ready; E2-01 paste becomes the fallback (P1).
- 2026-12-14: Q-03, Q-05, Q-06, Q-07 decided (D-10 to D-13). Added E2-05 (stage by level) and Q-13 (price source). E3-04, E4-01, E4-02, E5-06 moved to MVP so cost and gear weights ship together.
- 2026-12-14: Q-08, Q-10, Q-12, Q-13 decided (D-14 to D-17). Added E4-05 (price estimates, MVP). Q-09 and Q-11 left open with defaults.
- 2026-12-14: Q-09, Q-11 decided; Q-14, Q-15 added and decided (D-18 to D-21). Added E0-05 (test case) and E1-07 (local SQLite store). No open questions left.
- 2026-12-14: E2-04 in progress: PoB's sign-in studied, GGG rules checked; Q-16 opened on how to use it.
- 2026-12-14: E2-04 done. Q-16 decided (D-22): the advisor uses PoB's own sign-in through saved builds and never handles tokens; D-08 replaced. Added E2-06.
- 2026-12-14: Spikes E3-07 and E4-01 done (D-23, D-24, D-25). E4-03 blocked. Added E1-08 (bridge bug found while measuring). E2-05 and E0-03 updated with findings.
- 2026-12-14: Prices removed from the app (D-26): Q-05 reversed, Q-13, E4-04 and E4-05 dropped. Trade-search links (E4-02) stay.
- 2026-12-16: E3-01 criteria extended with evasion and deflection (new page docs-AI/mechanics/evasion-and-deflection.md).

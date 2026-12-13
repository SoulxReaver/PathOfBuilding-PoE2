# Running the Application

[← Back to index](../README.md)

There are two ways to run Path of Building (PoE2). **Use the installed app to view and play with builds.** Use dev mode when you want to run this repository's code.

## Option 1: installed app (recommended for using builds)

Install it once from the community releases: <https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases>. Then launch it from:

- **Start menu:** search for **Path of Building Community (PoE2)**
- **Or directly:** `%APPDATA%\Path of Building Community (PoE2)\Path of Building-PoE2.exe`

Facts that matter for this fork:

| | |
|---|---|
| Builds folder | `%USERPROFILE%\Documents\Path of Building (PoE2)\Builds`, the same folder the [MCP server](mcp-server.md) mounts |
| Builds made by Claude | Build list → **AI Builds** folder |
| Build codes | *Import/Export Build* → paste into **Import** |
| Updates | Updates itself from the community release |

## Option 2: run this repository ("dev mode")

From the repo root (Windows PowerShell):

```powershell
& ".\runtime\Path{space}of{space}Building-PoE2.exe"
```

The literal `{space}` is part of the file name. On Linux: `wine ./runtime/Path{space}of{space}Building-PoE2.exe`.

Running from the repository automatically enables **Dev Mode** (`src/Launch.lua` detects the repo manifest):

| Key | Effect |
|---|---|
| `F5` | Restart the program in place |
| `Ctrl` + `~` | Toggle the console (US keyboard layout) |
| hold `Alt` | Debug info in tooltips: internal mods, unparsed stat text, node IDs and power |
| hold `Ctrl` while launching | Rebuild the mod cache |

Auto-updates are disabled in dev mode. Update by [syncing with upstream](development-guide.md#2-syncing-with-the-community-upstream).

> **Builds location in dev mode:** dev mode stores user data next to the code, so builds go under `src\Builds\`, inside a community folder. It won't see `AI Builds` by default. Open **Options**, set the **build save path** to `%USERPROFILE%\Documents\Path of Building (PoE2)\Builds`, and both modes and the MCP server will share one folder.

## Option 3: headless (no window)

Used by tests and by the MCP server. See [Testing](testing.md) and [MCP server](mcp-server.md):

```bash
docker compose -f mcp/docker-compose.yml build
docker compose -f mcp/docker-compose.yml run --rm selftest
```

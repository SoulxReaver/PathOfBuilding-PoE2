"""MCP server for Path of Building (PoE2).

Runs the real PoB calculation engine headless (LuaJIT + src/HeadlessWrapper.lua)
through mcp/lua/bridge.lua, and exposes build-editing tools over MCP stdio.

Environment:
  POB_SRC_DIR     PoB `src` directory           (default: /app/src)
  POB_BRIDGE      path to bridge.lua            (default: /app/mcp/lua/bridge.lua)
  POB_LUAJIT      LuaJIT executable             (default: luajit)
  POB_BUILDS_DIR  where builds are read/saved   (default: /builds)
"""
from __future__ import annotations

import base64
import json
import os
import re
import subprocess
import sys
import threading
import urllib.request
import zipfile
import zlib
from pathlib import Path
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from minimcp import MiniMCP  # noqa: E402  (stdlib-only MCP stdio server)

SRC_DIR = os.environ.get("POB_SRC_DIR", "/app/src")
BRIDGE = os.environ.get("POB_BRIDGE", "/app/mcp/lua/bridge.lua")
LUAJIT = os.environ.get("POB_LUAJIT", "luajit")
BUILDS_DIR = Path(os.environ.get("POB_BUILDS_DIR", "/builds"))
AI_FOLDER = "AI Builds"
PREFIX = "@@POB@@"

mcp = MiniMCP("pob")


# --------------------------------------------------------------------------- bridge
class Bridge:
    """Owns one long-lived LuaJIT process with PoB loaded (startup takes ~8s)."""

    def __init__(self) -> None:
        self.proc: subprocess.Popen[str] | None = None
        self.lock = threading.Lock()
        self.next_id = 1

    def _start(self) -> None:
        self.proc = subprocess.Popen(
            [LUAJIT, BRIDGE], cwd=SRC_DIR, text=True, encoding="utf-8",
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=sys.stderr, bufsize=1,
        )
        self._read()  # wait for the ready message

    def _read(self) -> dict[str, Any]:
        assert self.proc and self.proc.stdout
        while True:
            line = self.proc.stdout.readline()
            if not line:
                raise RuntimeError("PoB engine exited unexpectedly (see server stderr)")
            if line.startswith(PREFIX):
                return json.loads(line[len(PREFIX):])

    def call(self, cmd: str, **args: Any) -> Any:
        with self.lock:
            if self.proc is None or self.proc.poll() is not None:
                self._start()
            assert self.proc and self.proc.stdin
            req_id = self.next_id
            self.next_id += 1
            args = {k: v for k, v in args.items() if v is not None}
            self.proc.stdin.write(json.dumps({"id": req_id, "cmd": cmd, "args": args}) + "\n")
            self.proc.stdin.flush()
            resp = self._read()
        if not resp.get("ok"):
            raise RuntimeError(resp.get("error", "unknown error"))
        return resp.get("result")


bridge = Bridge()


# --------------------------------------------------------------------------- build codes
def decode_build_code(code: str) -> str:
    code = code.strip().replace("-", "+").replace("_", "/")
    code += "=" * (-len(code) % 4)
    return zlib.decompress(base64.b64decode(code)).decode("utf-8")


def encode_build_code(xml: str) -> str:
    return base64.b64encode(zlib.compress(xml.encode("utf-8"), 9)).decode().replace("+", "-").replace("/", "_")


SITES = [
    (re.compile(r"pobb\.in/(?:pob/)?([\w-]+)"), "https://pobb.in/pob/{}"),
    (re.compile(r"poe2?\.ninja/(?:poe2/)?pob/(?:raw/)?([\w-]+)"), "https://poe.ninja/poe2/pob/raw/{}"),
    (re.compile(r"pastebin\.com/(?:raw/)?(\w+)"), "https://pastebin.com/raw/{}"),
]


def fetch_code(url: str) -> str:
    for pattern, raw in SITES:
        m = pattern.search(url)
        if m:
            url = raw.format(m.group(1))
            break
    req = urllib.request.Request(url, headers={"User-Agent": "pob-mcp"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8").strip()


def safe_build_path(name: str) -> Path:
    name = name.strip().removesuffix(".xml")
    if not name or ".." in Path(name).parts:
        raise ValueError("Invalid build name")
    path = (BUILDS_DIR / f"{name}.xml").resolve()
    if BUILDS_DIR.resolve() not in path.parents:
        raise ValueError("Build path must stay inside the builds folder")
    return path


# --------------------------------------------------------------------------- tools: build I/O
@mcp.tool()
def load_build(source: str, name: str | None = None) -> dict:
    """Load a build into the engine. `source` can be: a PoB build code, a pobb.in /
    poe.ninja / pastebin link, raw build XML, or the name of a saved build in the
    user's PoB Builds folder (see list_saved_builds). Returns a build summary."""
    src = source.strip()
    if src.startswith("<"):
        xml = src
    elif src.startswith("http") or re.search(r"pobb\.in|poe2?\.ninja|pastebin\.com", src):
        xml = decode_build_code(fetch_code(src))
    else:
        path = None
        if len(src) < 200:  # build codes are long; saved-build names are not
            try:
                path = safe_build_path(src)
                path = path if path.exists() else None
            except (ValueError, OSError):
                path = None
        if path:
            xml = path.read_text(encoding="utf-8")
            name = name or path.stem
        else:
            xml = decode_build_code(src)
    return bridge.call("load_xml", xml=xml, name=name or "Imported build")


def read_planner(source: str, stage: str | None) -> tuple[dict, str]:
    """Return (decoded BuildPlanner JSON, entry name) from JSON text, a .build file or a .zip of them."""
    src = source.strip()
    if src.startswith("{"):
        return json.loads(src), "pasted JSON"
    path = (BUILDS_DIR / src).resolve()
    if BUILDS_DIR.resolve() not in path.parents or not path.is_file():
        raise ValueError(f"'{src}' is not a file inside the builds folder (see list_saved_builds)")
    if path.suffix.lower() == ".zip":
        with zipfile.ZipFile(path) as z:
            entries = [n for n in z.namelist() if n.lower().endswith(".build")]
            if not entries:
                raise ValueError("The zip contains no .build files")
            matches = [n for n in entries if stage and stage.lower() in n.lower()]
            if len(matches) != 1:
                listed = "; ".join(entries)
                raise ValueError(f"Choose a stage (part of the file name). Stages in this zip: {listed}")
            return json.loads(z.read(matches[0]).decode("utf-8")), matches[0]
    return json.loads(path.read_text(encoding="utf-8")), path.name


@mcp.tool()
def import_build_planner(source: str, stage: str | None = None, level: int = 90, gem_level: int = 20,
                         main_skill: int | None = None) -> dict:
    """Import a PoE2 in-game Build Planner build (.build JSON — the format Mobalytics and the
    game export). `source`: path inside the Builds folder to a .build file or a .zip of them
    (pass `stage`, e.g. 'Endgame' or 'ACT 2', to pick one), or the raw JSON. The format has no
    character/gem levels, so `level` and `gem_level` are assumptions; the main skill defaults to
    the group with the highest CombinedDPS. '+5 to any Attribute' nodes are assigned to cover
    attribute requirements and base implicits are added to rare items. Returns the build summary
    plus `import.assumptions` and `import.warnings`."""
    planner, entry = read_planner(source, stage)
    result = bridge.call("import_planner", planner=planner, level=level, gemLevel=gem_level, mainSkill=main_skill)
    result["import"]["file"] = entry
    return result


@mcp.tool()
def new_build(pob_class: str | None = None, ascendancy: str | None = None, level: int | None = None) -> dict:
    """Start an empty build, optionally with a class (e.g. Witch, Ranger, Warrior,
    Sorceress, Huntress, Mercenary, Monk, Druid, Duelist, Shadow), ascendancy and level."""
    return bridge.call("new_build", **{"class": pob_class, "ascendancy": ascendancy, "level": level})


@mcp.tool()
def save_build(name: str, overwrite: bool = False) -> dict:
    """Save the current build as XML into the user's Path of Building Builds folder
    (under 'AI Builds/' unless `name` contains a folder) so they can open it in the
    desktop app. Also returns a build code to paste into PoB's Import tab."""
    if "/" not in name and "\\" not in name:
        name = f"{AI_FOLDER}/{name}"
    path = safe_build_path(name)
    if path.exists() and not overwrite:
        raise ValueError(f"'{path.relative_to(BUILDS_DIR)}' already exists; pass overwrite=true to replace it")
    xml = bridge.call("save_xml")["xml"]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(xml, encoding="utf-8")
    return {"savedTo": str(path.relative_to(BUILDS_DIR)), "buildCode": encode_build_code(xml)}


@mcp.tool()
def export_build_code() -> dict:
    """Return the current build as a PoB build code (paste into PoB > Import/Export > Import)."""
    return {"buildCode": encode_build_code(bridge.call("save_xml")["xml"])}


@mcp.tool()
def list_saved_builds(query: str = "") -> list[dict]:
    """List builds in the user's PoB Builds folder (name, class, ascendancy, level)."""
    out = []
    if not BUILDS_DIR.exists():
        return out
    for p in sorted(BUILDS_DIR.rglob("*.xml")):
        rel = str(p.relative_to(BUILDS_DIR).with_suffix("")).replace("\\", "/")
        if query.lower() not in rel.lower():
            continue
        head = p.read_text(encoding="utf-8", errors="replace")[:2000]
        m = re.search(r"<Build ([^>]*)>", head)
        attrs = dict(re.findall(r'(\w+)="([^"]*)"', m.group(1))) if m else {}
        out.append({"name": rel, "format": "pob-xml", "class": attrs.get("className"),
                    "ascendancy": attrs.get("ascendClassName"), "level": attrs.get("level")})
    for pattern in ("*.build", "*.zip"):
        for p in sorted(BUILDS_DIR.rglob(pattern)):
            rel = str(p.relative_to(BUILDS_DIR)).replace("\\", "/")
            if query.lower() in rel.lower():
                out.append({"name": rel, "format": "build-planner",
                            "hint": "use import_build_planner" + (" with stage=" if p.suffix == ".zip" else "")})
    return out


# --------------------------------------------------------------------------- tools: inspect
@mcp.tool()
def build_info() -> dict:
    """Summary of the loaded build: class, level, points used, key passives, skill
    groups (with indexes), equipped items and key stats."""
    return bridge.call("info")


@mcp.tool()
def get_stats(all_stats: bool = False, keys: list[str] | None = None) -> dict:
    """Calculated stats for the main skill. Default: curated key stats (DPS, life, ES,
    resists, EHP, max hits…). `all_stats=true` returns every numeric output;
    `keys` returns specific output fields."""
    return bridge.call("stats", all=all_stats or None, keys=keys)


@mcp.tool()
def get_breakdown(stat: str, minion: bool = False) -> dict:
    """Calculation breakdown for an output stat (e.g. 'Life', 'CritChance', 'FireResist', 'Speed')."""
    return bridge.call("breakdown", stat=stat, minion=minion or None)


# --------------------------------------------------------------------------- tools: character & tree
@mcp.tool()
def set_class(pob_class: str | None = None, ascendancy: str | None = None) -> dict:
    """Change class and/or ascendancy. May reset the tree if the new class start is not connected."""
    return bridge.call("set_class", **{"class": pob_class, "ascendancy": ascendancy})


@mcp.tool()
def set_level(level: int) -> dict:
    """Set character level (1-100). Returns stat changes."""
    return bridge.call("set_level", level=level)


@mcp.tool()
def search_passives(query: str = "", node_type: str | None = None, reachable_only: bool = False,
                    limit: int = 25) -> dict:
    """Search passive tree nodes by name or stat text. node_type: Normal, Notable,
    Keystone, Socket. Results show allocation state and path cost (points needed)."""
    return bridge.call("search_nodes", query=query, type=node_type, reachableOnly=reachable_only or None, limit=limit)


@mcp.tool()
def allocate_passives(nodes: list[str | int]) -> dict:
    """Allocate passive nodes (by id or exact name), including the shortest path to
    them. Returns points spent and stat changes."""
    return bridge.call("allocate", nodes=nodes)


@mcp.tool()
def deallocate_passives(nodes: list[str | int]) -> dict:
    """Deallocate passive nodes (and nodes that depend on them). Returns stat changes."""
    return bridge.call("deallocate", nodes=nodes)


@mcp.tool()
def rebalance_attribute_nodes() -> dict:
    """Re-pick Strength/Dexterity/Intelligence for every allocated '+5 to any Attribute' node so
    the build meets its gem and item attribute requirements (largest deficit first; surplus
    nodes go to the most-required attribute). Run after changing gems, gem levels or items.
    Returns node counts per attribute, value vs requirement, and stat changes."""
    return bridge.call("rebalance_attributes")


@mcp.tool()
def rank_passives(stat: str = "CombinedDPS", max_cost: int = 5, node_types: list[str] | None = None,
                  limit: int = 15) -> dict:
    """Rank unallocated passives within `max_cost` points by gain in `stat` per point
    spent (includes the path). Common stats: CombinedDPS, FullDPS, TotalEHP, Life,
    EnergyShield, PhysicalMaximumHitTaken. node_types default Notable+Keystone; use ['all'] for every node.
    Results with an `ascendancy` field cost ascendancy points, not regular passive points."""
    return bridge.call("rank_nodes", stat=stat, maxCost=max_cost, types=node_types, limit=limit)


# --------------------------------------------------------------------------- tools: items
@mcp.tool()
def list_equipped_items() -> dict:
    """Equipped items per slot with their mod lines. Lines PoB can't model are tagged [UNSUPPORTED]."""
    return bridge.call("list_items")


@mcp.tool()
def get_item_text(slot: str) -> dict:
    """Full PoB item text of the item in a slot (useful to edit and re-equip)."""
    return bridge.call("get_item_text", slot=slot)


@mcp.tool()
def equip_item(item_text: str, slot: str | None = None) -> dict:
    """Equip an item from its text (as copied in game / from PoB, e.g. 'Rarity: Rare\\nName\\nBase\\nmods...').
    Replaces whatever is in the slot. Slot defaults to the item's primary slot;
    use 'Ring 2', 'Weapon 2', 'Weapon 1 Swap' etc. for others. Returns stat changes."""
    return bridge.call("equip_item", text=item_text, slot=slot)


@mcp.tool()
def unequip_item(slot: str) -> dict:
    """Remove the item from a slot. Returns stat changes."""
    return bridge.call("unequip_item", slot=slot)


@mcp.tool()
def list_item_slots() -> list:
    """Names of all equipment slots."""
    return bridge.call("list_slots")


@mcp.tool()
def search_uniques(query: str = "", category: str | None = None, with_text: bool = False, limit: int = 20) -> dict:
    """Search unique items (name, base, mod text). category e.g. 'helmet', 'ring', 'staff'.
    with_text=true includes the raw item text you can pass to equip_item."""
    return bridge.call("search_uniques", query=query, category=category, withText=with_text or None, limit=limit)


@mcp.tool()
def search_bases(query: str = "", item_type: str | None = None, limit: int = 30) -> dict:
    """Search item base types (e.g. query 'Wand', item_type 'Body Armour')."""
    return bridge.call("search_bases", query=query, type=item_type, limit=limit)


# --------------------------------------------------------------------------- tools: skills
@mcp.tool()
def add_skill_group(gems: list[dict], label: str | None = None, slot: str | None = None,
                    set_main: bool = True, include_in_full_dps: bool = True) -> dict:
    """Add a socket group. gems: [{"name": "Fireball", "level": 20, "quality": 0}, {"name": "Fire Penetration II"}].
    The first gem should be the active skill. Returns group index and stat changes."""
    return bridge.call("add_skill_group", gems=gems, label=label, slot=slot, setMain=set_main,
                       includeInFullDPS=include_in_full_dps)


@mcp.tool()
def remove_skill_group(index: int) -> dict:
    """Remove the socket group at `index` (from build_info)."""
    return bridge.call("remove_skill_group", index=index)


@mcp.tool()
def set_main_skill(index: int, skill_part: int | None = None) -> dict:
    """Choose which socket group is the main skill for stats."""
    return bridge.call("set_main_skill", index=index, skillPart=skill_part)


@mcp.tool()
def edit_gem(group: int, gem: int, name: str | None = None, level: int | None = None,
             quality: int | None = None, enabled: bool | None = None, remove: bool = False) -> dict:
    """Edit gem #`gem` in socket group #`group` (1-based). Use a gem index past the end to add a gem."""
    return bridge.call("set_gem", group=group, gem=gem, name=name, level=level, quality=quality,
                       enabled=enabled, remove=remove or None)


@mcp.tool()
def damage_layers(probes: list[str] | None = None) -> dict:
    """Break the main skill's damage into layers (flat base per damage type, increased and more
    multipliers, crit, speed, hit chance, enemy mitigation) and rank standard-sized upgrades
    ('probes', e.g. '30% increased Damage', '10% more Damage') by CombinedDPS gain. The
    highest-gain probes show the under-invested layers. Pass `probes` (modifier lines PoB can
    parse) to test your own; the build is left unchanged."""
    return bridge.call("damage_layers", probes=probes)


@mcp.tool()
def rank_supports(group: int | None = None, stat: str = "CombinedDPS", limit: int = 15) -> dict:
    """Try every compatible support gem not already in the group and rank by gain in `stat`."""
    return bridge.call("rank_supports", group=group, stat=stat, limit=limit)


@mcp.tool()
def search_gems(query: str = "", support: bool | None = None, with_description: bool = False,
                limit: int = 30) -> dict:
    """Search skill/support gems by name, tags or description."""
    return bridge.call("search_gems", query=query, support=support, withDescription=with_description or None,
                       limit=limit)


# --------------------------------------------------------------------------- tools: config
@mcp.tool()
def list_config(query: str = "", limit: int = 40) -> list:
    """Search Configuration tab options (enemy type/boss, buffs, conditions, charges…) with current values."""
    return bridge.call("list_config", query=query, limit=limit)


@mcp.tool()
def set_config(var: str, value: Any) -> dict:
    """Set a Configuration option by its `var` (from list_config). Returns stat changes."""
    return bridge.call("set_config", var=var, value=value)


if __name__ == "__main__":
    mcp.run()

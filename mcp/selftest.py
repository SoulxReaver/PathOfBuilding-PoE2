"""End-to-end check of the MCP tools without an MCP client.
Does not write anything to the builds folder."""
import json
import sys

sys.path.insert(0, "/app/mcp")
import server as s  # noqa: E402


def show(title, value, limit=400):
    text = json.dumps(value, default=str)
    print(f"[ok] {title}: {text[:limit]}{'...' if len(text) > limit else ''}")


show("new_build", s.new_build("Witch", "Infernalist", 90)["stats"]["Life"])
show("add_skill_group", s.add_skill_group([{"name": "Fireball"}])["statChanges"].get("CombinedDPS"))
show("rank_passives", [n["name"] for n in s.rank_passives(max_cost=4, limit=3)["nodes"]])
show("rank_supports", [g["name"] for g in s.rank_supports(limit=3)["supports"]])
# A fresh build has no passives: allocate the best-ranked regular (non-ascendancy) one, then rank removals.
s.allocate_passives([next(n["id"] for n in s.rank_passives(max_cost=6, node_types=["all"], limit=200)["nodes"] if not n.get("ascendancy"))])
removals = s.rank_removals(limit=5)
assert removals["evaluated"] > 0 and len(removals["nodes"]) <= 5, removals
assert all("CombinedDPS" in n["changePercent"] for n in removals["nodes"]), removals
show("rank_removals", [(n["name"], n["totalChangePercent"]) for n in removals["nodes"]])
# Tree view commands (used by the web advisor): layout, state, and paths to unallocated nodes.
layout = s.bridge.call("tree_layout")
assert len(layout["nodes"]) > 1000 and len(layout["edges"]) > 1000, (len(layout["nodes"]), len(layout["edges"]))
tree_state = s.bridge.call("tree_state")
assert tree_state["treeVersion"] == layout["treeVersion"] and tree_state["allocated"], tree_state
target = s.rank_passives(max_cost=4, node_types=["all"], limit=1)["nodes"][0]["id"]
path = s.bridge.call("node_paths", ids=[target])[str(target)]["path"]
assert path and path[-1] == target, path
show("tree_view", {"nodes": len(layout["nodes"]), "edges": len(layout["edges"]), "pathToTop": len(path)})
# damage_layers: Fireball deals fire damage; probes must leave the build unchanged.
dps_before = s.get_stats(keys=["CombinedDPS"])["stats"]["CombinedDPS"]
layers = s.damage_layers(probes=["10% more Damage", "not a real modifier"])
assert layers["skill"] == "Fireball" and layers["damageTypes"][0]["type"] == "Fire", layers
by_mod = {p["mod"]: p for p in layers["probes"]}
assert 9 < by_mod["10% more Damage"]["gainPercent"] < 11, by_mod
assert "error" in by_mod["not a real modifier"], by_mod
assert s.get_stats(keys=["CombinedDPS"])["stats"]["CombinedDPS"] == dps_before, "probe left a modifier behind"
show("damage_layers", {p["mod"]: p.get("gainPercent", p.get("error")) for p in layers["probes"]})
code = s.export_build_code()["buildCode"]
info = s.load_build(code)
show("build code round-trip", {"class": info["class"], "groups": len(info["skillGroups"])})
show("list_saved_builds", f"{len(s.list_saved_builds())} builds visible in /builds")

# Build Planner (.build) import: ascendancy by internal id, passives by stringId, gems by gameId,
# rare/normal/unique items by inventory slot. Expect no warnings.
planner = {
    "ascendancy": "Shadow1",
    "passives": [{"id": "attack_speed25"}, {"id": "attack_speed27"}, {"id": "shadow_monk_notable1"},
                 # same node listed again for one weapon set: must stay shared, not prune the tree
                 {"id": "attack_speed25", "weapon_set": 2}],
    "skills": [{"id": "Metadata/Items/Gems/SkillGemBladeOfNight",
                "support_skills": [{"id": "Metadata/Items/Gems/SupportGemInnerRage"}]}],
    "inventory_slots": [
        {"inventory_id": "Weapon1", "slot_x": 0, "additional_text": "Phantom Kris\n1. 50% increased Physical Damage"},
        {"inventory_id": "Amulet1", "slot_x": 0, "unique_name": "Stone of Lazhwar"},
        {"inventory_id": "Flask1", "slot_x": 0, "additional_text": "Ultimate Life Flask"},
        {"inventory_id": "Ring1", "slot_x": 0, "additional_text": "Topaz Ring\n1. +11% to Fire Resistance"},
        {"inventory_id": "Charm1", "slot_x": 0, "additional_text": "Thawing Charm"},
    ],
}
imp = s.import_build_planner(json.dumps(planner), level=80)
assert imp["class"] == "Shadow" and imp["ascendancy"], imp
assert imp["import"]["passivesAllocated"] == 3, imp["import"]
# Listing a node again for one weapon set must not change what gets allocated.
no_dup = s.import_build_planner(json.dumps({**planner, "passives": planner["passives"][:3]}), level=80)
assert imp["passivePointsUsed"] == no_dup["passivePointsUsed"] > 0, (imp["passivePointsUsed"], no_dup["passivePointsUsed"])
imp = s.import_build_planner(json.dumps(planner), level=80)
assert set(imp["import"]["itemsEquipped"]) == {"Weapon 1", "Amulet", "Flask 1", "Ring 1", "Charm 1"}, imp["import"]
assert not imp["import"]["warnings"], imp["import"]["warnings"]
# The planner omits base implicits; the importer must add them (Topaz Ring -> Lightning Resistance).
ring = imp["import"]["itemsEquipped"]["Ring 1"]["item"]
assert any("Lightning Resistance" in line for line in ring["implicits"]), ring

# rebalance_attribute_nodes: Shadow start has attribute nodes near the start; allocate one, then rebalance.
attr = s.search_passives("+5 to any Attribute", limit=50)
near = [n for n in attr["nodes"] if not n["allocated"] and n["pathCost"] and n["pathCost"] <= 4]
assert near, "no reachable attribute node from the Shadow start"
s.allocate_passives([near[0]["id"]])
reb = s.rebalance_attribute_nodes()
assert sum(reb["attributeNodes"].values()) >= 1, reb
assert set(reb["attributes"]) == {"Str", "Dex", "Int"}, reb
show("rebalance_attribute_nodes", reb["attributeNodes"])
show("import_build_planner", {"ascendancy": imp["ascendancy"], "main": imp["mainSkill"],
                              "items": sorted(imp["import"]["itemsEquipped"])})
print("SELFTEST PASSED")

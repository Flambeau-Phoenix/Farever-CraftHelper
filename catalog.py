"""Project only the pinned item and craft tables for the standalone build."""
import hashlib
import json
import os
import re
from pathlib import Path

root = Path(__file__).resolve().parent
raw = Path(os.environ.get("FAREVER_CDB", root / "metadata/data.cdb")).read_bytes()
digest = hashlib.sha256(raw).hexdigest()
if digest != "18fc30a9fcdd6e6d78d92dbfbe00f5f62038b8e5c37dc6033aaa91dd098f5243":
    raise ValueError("Expected the December 22 v7 466-sheet export")
source = raw.decode("utf8").replace("\r\n", "\n")


def lines(sheet):
    start = source.index('\n\t\t\t"name": "' + sheet + '",')
    marker = '\n\t\t\t"lines": '
    pos = source.index(marker, start) + len(marker)
    return json.JSONDecoder().raw_decode(source, pos)[0]


unique = root / "unique"
recipes = lines("craft")
curated = unique / "curated_cdb_export.json"
if len(recipes) != 291 or (curated.exists() and recipes != json.loads(curated.read_bytes())["categories"]["craft"]):
    raise ValueError("Craft rows differ from pinned CDB")
index = unique / "export-20261213T092101-459024Z.json"
manifest = json.loads(index.read_bytes()) if index.exists() else {"entries": []}
if index.exists() and manifest["cdb"]["sha256"].lower() != digest:
    raise ValueError("Icon manifest belongs to a different CDB")
icons = {e["record"]: e["output"] for e in manifest["entries"]
         if e.get("output") and (root / e["output"]).is_file()}
items = {r["id"]: r for r in lines("item") if r.get("id")}
# Item.flags is a CastleDB bitset. Only display sources supported by the
# pinned data. The generic WorldRecipeWithJob roll has no individual odds.
columns = source.split('\n\t\t\t"name": "item",', 1)[1].split('"columns": ', 1)[1]
fields, _ = json.JSONDecoder().raw_decode(columns)
flags = next(c["typeStr"] for c in fields if c["name"] == "flags")
world = 1 << flags.split(":")[1].split(",").index("WorldLoot")
tables = {t["id"]: t["loot"] for t in lines("lootTable")}
enemies = {}
for unit in lines("unit"):
    for field in ("lootTable", "bossLootTable", "heroicLootTable"):
        table = unit.get("props", {}).get(field)
        for roll in tables.get(table, []):
            key = roll.get("item")
            if items.get(key, {}).get("type") == "Recipe" and roll.get("proba", 0) > 0:
                enemies.setdefault(key, set()).add(unit["texts"]["name"])
templates = {j["id"]: j["texts"]["recipeName"] for j in lines("job") if j.get("recipeModels")}
for r in recipes:
    key = r.get("unlockSource")
    if not key:
        continue
    if key in enemies:
        r["drop"] = ", ".join(sorted(enemies[key]))
    elif items[key].get("flags", 0) & world:
        r["drop"] = "World loot"
    output = items[r["item"]]["texts"].get("name") or r["item"]
    if r["job"] == "Enchanter":
        output = output.removeprefix("Magic Formula: ")
    r["unlockName"] = templates[r["job"]].replace("::item::", output)
ids = {x["item"] for r in recipes for x in [r, *r["input"]]}
ids.update(r["unlockSource"] for r in recipes if r.get("unlockSource"))
catalog = {}
for key in sorted(ids):
    item = items[key]
    catalog[key] = dict(name=item.get("texts", {}).get("name") or key,
                        icon=icons.get("item/" + key, "?"))
# The unit type owns the usual loot table. Follow positive, unconditional
# child rolls with level gates intact. Do not invent a source for a generic roll.
regions = {z["id"]: z["texts"]["name"] for z in lines("zone")
           if z["type"] == 0 and z.get("texts", {}).get("name")}
types = {u["id"]: u.get("lootTable") for u in lines("unitType")}
inputs = {x["item"] for r in recipes for x in r["input"]}
region_refs = {k: re.findall(r"\[(\w+_Region)\]", items[k].get("texts", {}).get("flavorDesc", ""))
               for k in inputs}


def drops(table, level, seen=()):
    if not table or table in seen:
        return
    for row in tables.get(table, []):
        if row.get("proba", 0) <= 0 or row.get("conds") or row.get("conditions"):
            continue
        if level is None and ("minLvl" in row or "maxLvl" in row):
            continue
        if level is not None and not row.get("minLvl", 0) <= level <= row.get("maxLvl", 999):
            continue
        if row.get("item") in inputs:
            yield row["item"]
        yield from drops(row.get("lootTable"), level, (*seen, table))


# Prefer ordinary world enemies. Z<n>W identifies the region in the unit ID.
hints = {}
for u in lines("unit"):
    uid = u["id"]
    match = re.search(r"_(Z[0-9]+)W(?:_|$)", uid)
    label = u.get("texts", {}).get("name")
    if not match or not label or not u.get("lvl") or re.search(r"_(FS|E|U)[0-9]*(_|$)", uid):
        continue
    bases = [b.get("ref") for b in u.get("inherit", [])]
    if not any(b in ("W_Base", "W_Base_Big") for b in bases):
        continue
    region = match[1] + "_Region"
    if region not in regions:
        continue
    for table in (types.get(u.get("type")), u.get("props", {}).get("lootTable")):
        for key in drops(table, u["lvl"]):
            refs = region_refs[key]
            if refs and region not in refs:
                continue
            score = (refs.index(region) if refs else 0, "W_Base" not in bases, len(label), uid)
            if key not in hints or score < hints[key][0]:
                hints[key] = (score, regions[region] + " / " + label)

# Plants and deposits can be identified by their own hit tables. Require
# the item's region to match the primary resource of the same node.
for node in lines("gatherable"):
    loot = list(drops(node.get("hitLoot"), None))
    label = node.get("texts", {}).get("name")
    if not loot or not label or len(region_refs[loot[0]]) != 1:
        continue
    region = region_refs[loot[0]][0]
    for key in loot:
        if key not in hints and region in regions and region in region_refs[key]:
            hints[key] = ((), regions[region] + " / " + label)
for key, (_, hint) in hints.items():
    catalog[key]["source"] = hint
# Inventory combinations are prep steps, never station unlocks.
combinations = []
for key, item in items.items():
    combo = item.get("props", {}).get("completable") or {}
    req, reward = combo.get("require", []), combo.get("reward", [])
    if len(req) != 1 or len(reward) != 1 or req[0].get("kind") != key:
        continue
    target = reward[0].get("kind")
    if target in inputs and reward[0].get("amount") == 1 and req[0].get("amount", 0) > 0:
        catalog[target]["combine"] = dict(name=item.get("texts", {}).get("name") or key, count=req[0]["amount"])
        catalog.setdefault(key, dict(name=catalog[target]["combine"]["name"], icon="?"))
        combinations.append(dict(item=target, job="Combine", level=0, slots=0,
                                 input=[dict(item=key, count=req[0]["amount"])]))
print(len(hints), "reagent sources")
print(len(items), "items,", len(ids), "joined,", sum(x["icon"] == "?" for x in catalog.values()), "art fallbacks")
out = root / "build"
out.mkdir(exist_ok=True)
(out / "catalog.json").write_text(json.dumps(dict(items=catalog, recipes=recipes, combinations=combinations)), encoding="utf8")

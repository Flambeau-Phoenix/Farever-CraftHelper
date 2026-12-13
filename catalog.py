"""Project only the pinned item and craft tables for the standalone build."""
import hashlib
import json
import os
from pathlib import Path

root = Path(__file__).resolve().parent
raw = Path(os.environ.get("FAREVER_CDB", root / "metadata/data.cdb")).read_bytes()
digest = hashlib.sha256(raw).hexdigest()
if digest != "0c9c33242eac60c51dfb61037e32a1bddc3995da187dc991194fb516446a8ce4":
    raise ValueError("Expected the December 12 v7 466-sheet export")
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
print(len(items), "items,", len(ids), "joined,", sum(x["icon"] == "?" for x in catalog.values()), "art fallbacks")
out = root / "build"
out.mkdir(exist_ok=True)
(out / "catalog.json").write_text(json.dumps(dict(items=catalog, recipes=recipes)), encoding="utf8")

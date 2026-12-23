# Updating Craft Helper

## Known baseline

Craft Helper 1.2.0 builds independently on Windows with HLX. The December 12 catalog is a reproducible input. The runtime treats the game hash as diagnostic information.

The local installation reported SHA-256 `5ae460beebc32fc85c2a8de7251066d7a1fdbe7ced4b7f9440b1522484a08157`. Live testing on that build is pending.

| Input | December 12 build |
| --- | --- |
| hlboot.dat SHA-256 | `faa9137e9099147e4916f14949f11aef266c6e68402eb3c9f3af4e8049559fd7` |
| data.cdb SHA-256 | `0c9c33242eac60c51dfb61037e32a1bddc3995da187dc991194fb516446a8ce4` |
| CastleDB | 466 sheets, 1,718 items, 291 unique recipe outputs |
| Toolchain | Haxe 4.3.7, hl-ver 1.17.0, Python 3.12, PowerShell 7 |

## Rebuild from a checkout

1. Use a matching generated GameLib and install or point haxelib at `farever-gamelib`, `hlx-runtime`, `hl-imgui` with SFimgui bindings and `format`. Confirm each path with `haxelib path`. The user supplies the game database extracted from their own matching install. Keep raw game data, SDKs, logs and screenshots outside source control.
2. In PowerShell run the following from the checkout. Use the installed paths on that machine. Omit -Plugins to compile without making a ZIP.

```powershell
./build.ps1 -Cdb 'D:/private/metadata/data.cdb' -Icons 'D:/private/atlas' -Plugins 'D:/Games/Farever/hlx/plugins'
```

3. The script calls `python catalog.py`, `haxe -cp src -main Check --interp`, `haxe compile.hxml` and optionally `python package_mod.py <plugins-directory>`. The catalog uses FAREVER_CDB or metadata/data.cdb. Private curated data in unique/ is optional and must match the pinned craft rows. Missing art falls back to text. The standalone build needs no PNG pack. For a release build, pass `-Icons` with a local folder of matching atlas_*.png and JSON frame maps. PowerShell 7 and System.Drawing generate a compact atlas. Keep raw atlas inputs out of Git.
4. Check build/crafthelper.hl and dist/. The packager pins the helper and font hashes, includes notices and checks the ZIP against the exact file list. A known HookDiscoveryMacro initialization warning occurred with this toolchain. Investigate new warnings or missing hooks.
5. For local diagnostics only, use `haxe compile.hxml -D craft_debug` after generating the catalog. This enables Log sample and plan traces. Rebuild normally for distribution. Never publish a player's logs or profile.

## Publishing the player files

The standalone entry, tests and debug probe live in `src/`. Shared planner and UI sources live in `src/solarflare/craft/`. This namespace requires no external Solar Flare checkout. A normal compile writes only `build/crafthelper.hl`. Packaging with -Plugins writes the verified module, archive and checksums to `dist/`. Builds without an atlas go in `dist/text-only/`. Copy the verified release module with the approved atlas from `dist/` to the repository root before tagging. Attach the versioned ZIP and SHA256SUMS.txt to the matching GitHub release. Keep the ZIP rooted at `hlx/`, with the addon at `hlx/mods/CraftHelper/crafthelper.hl`. Compare the SHA-256 of the loose binary with the one extracted from the downloaded release. HLX derives the filename from the folder name. Use a lowercase folder on case-sensitive filesystems.

## What runs where

- **PlanReport.hx** compares direct, prepared and merchant-assisted maxima. Requirements follow the highest verified projection, even when some finished items are possible without shopping. Show first-batch blockers only when the player cannot make a batch. Guild Merchant estimates use the prices in Planner.price and assume sufficient coins.
- **MaterialGuide.hx** and **GuideView.hx** provide 160 searchable entries. Keep the eight inventory combinations separate from the 291 station recipes. StationRead skips station recipe calls for those steps.
- **Materials.hx** uses pooled demand. Individual ingredient capacities are independent and cannot be summed.

- **ModEntry.hx** checks hlboot.dat, registers one ImGui frame and observes ui.win.CraftUI.init and onRemove. Both postfix callbacks take self and result. CraftUI can initialize again on a profession change. Read the item from selectedEntry.craft.item. Only accept selectedEntry.maxCount as All when CraftPanel.request.craft agrees. Keep counts unknown while waiting for a matching request. The addon owns its window and leaves the native panel intact.
- **StationRead.hx** reads CraftStation.getInventories, Loadout.getItemCount and CraftStation.getNeededCount. Only station-visible stock enters the planner. Probe.hx reads bags and last-seen bank data separately for diagnostics. Never add that snapshot to the station total.
- **Planner.hx** is pure Haxe. One recipe per output, cycle guard, demand aggregation across a directed acyclic graph, spend inventory before expanding a deficit, round up multi-output batches, sum shared inputs once. Craft point costs use completed crafts and mastery. The maximum uses exponential search followed by binary search. Unknown requirements at the boundary prevent a definitive maximum.
- **PlanView.hx** refreshes at 0.8 second intervals and on selection or All changes. An active goal may differ from the native selection. Only compare All for the selected item. The queue reverses dependency order. A pin displays last-seen data while closed.
- **RecipeBook.hx and CollectionView.hx** group by profession and poll every three seconds while visible. HeroSpecialization.getJob, learnedCrafts and hasJobCraft supply player state. Missing objects or failed reads stay Unknown. Craft.unlockSource identifies an item. job.texts.recipeName supplies the prefix. Item flags and named unit loot tables supply drop hints. Recheck the WorldLoot bit and loot table references after every schema change. Never infer a learned state from materials, a kill, a level or an unlock item.
- **Theme.hx** scopes all color changes to this window. Keep every begin/end and push/pop balanced because the renderer is shared.

## Updating for a game patch

1. Preserve the working release. Record both new hashes with Get-FileHash. Confirm the CDB came from the same release as hlboot.dat. Avoid the old 465-sheet copy.
2. Regenerate GameLib outside this repo. When available use the Farever skill, verify health and provenance, then check the Farever Atlas Planner and function bodies. Baseline function IDs are discovery hints only. Re-resolve by symbol. Check CraftUI.init 9750 and onRemove 9757, CraftPanel.set_selectedEntry 9827, CraftEntry.init 9767, getNeededCount 21380, getMasteredCost 21381, getInventories 21382, Loadout.getItemCount 45680, getJob 47651, hasJobCraft 47662 and getCompletedCrafts 47664.
3. Review the data and helper signatures. Keep the input pin in catalog.py until the new data is validated. Capabilities.hx independently checks the station lifecycle, inventory, profession and craft-point helpers. Check the CastleDB column format and indentation. Compare counts, duplicate outputs, yields, cost curves, slots, new professions and unlock sources. Update Check.hx expectations only for explained changes.
4. Rebuild, inspect the changed catalog locally, run smoke tests and record results. An unknown hash alone must never block the window. Test missing capabilities independently. Update the filenames in package_mod.py, README and release notes for the new version.

## Release checks

Run both the text-only fallback and release artwork builds. Check that the ZIP contains the exact loose module and that the two output directories stay separate. The UI fixtures exercise minimum and default size, folded mode and material scrolling. Mark the live checks below separately. Keep private logs, raw catalogs, artwork and recorded gameplay outside Git.

## Regression checklist

- Offline baseline has 962 checks. Five Naya, 24 Frigid Eyes, 57 Sticky Fins and 67 Spark Samples should give 5 Ice directly and 24 after 19 Naya. With 66 samples expect 23. An unlearned Naya recipe caps that fixture at 5.
- Earlier live observations include Precious Fresh Essence 0 → 72 after 72 Frozen Flower Powder and Mote of Lightning 13 → 42 after 29 Motes of Aoyl. These are examples tied to particular inventories.
- Launch with the installed build. Verify open, selection, profession switch, draggable positioning, close, pin, reopen and two UI scales. Check the background and all three status markers. Confirm unrelated mod windows keep their styling.
- Compare one learned and one unlearned plan against the game. Check All professions, Drops only, switch character and verify no stale counts. Test a personal goal through one manually crafted intermediate batch.
- With consent for an in-game test, manually move a known stack from bag to bank. Compare deltas, total and All before and after. Check a bank-only ingredient. Do not claim server-side consumption from an All reading alone.
- Test ZIP extraction into a clean staging folder, then Vortex deployment and conflict handling separately. Validate the GitHub asset hash after upload. For rollback close Farever, restore the previous crafthelper.hl and retain matching shared plugins. A new game version may require disabling the addon instead.

## Nexus Mods

Use the Craft Helper Nexus workflow on main after publishing the stable GitHub release. The repository Actions secret NEXUS_MODS_API_KEY is provisioned privately from the Agent Secrets Broker. Keep the two repositories independent. On key rotation update both repositories and repeat read-only checks.

Run `gh workflow run nexus.yml --ref main -f tag=v1.2.0 -f publish=false` with the new tag. Compare the logged ZIP digest with the approved build. Confirm [Farever 44](https://www.nexusmods.com/farever/mods/44) still uses global mod 41455024341036 and main file 8591175. Only after publication approval repeat with `-f publish=true`. This archives the prior version, makes the new version primary and updates the page version. If interrupted, inspect the version history before retrying. Verify the live download and Vortex update separately.

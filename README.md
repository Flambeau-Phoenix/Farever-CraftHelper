![Craft Helper](docs/craft-helper.png)

# Craft Helper for Farever

**[Download the ready-to-install ZIP](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/releases/download/v1.0.0-beta.2/CraftHelper-v1.0.0-beta.2.zip)** · [Download crafthelper.hl only](https://raw.githubusercontent.com/Flambeau-Phoenix/Farever-CraftHelper/main/crafthelper.hl)

Players need no compiler or GameLib extraction. Choose the ZIP for a first install. The loose file is for players who already have HLX, SFimgui and SFCursor installed.

[Release notes](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/releases/tag/v1.0.0-beta.2) · [Maintenance guide](docs/MAINTENANCE.md) · [Report an issue](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/issues)

See how many items you can make **after crafting the ingredients**. Craft Helper opens beside the crafting station in a separate draggable window. You do the crafting. The addon reads station inventory and character progress, with no automatic crafting, transfers or recipe learning.

For example, the station showed **13 Motes of Lightning** in one live test. Craft Helper found enough materials for 29 more Motes of Aoyl, bringing the plan to **42 Motes of Lightning**. The 113 Spark Samples needed across both steps count against the same stock.

## Install

For the December 12 v7 build of Farever on Windows. Install the [HLX framework](https://github.com/hlx-framework/hlx-core/releases) first. SolarFlare is optional.

1. Close Farever. Download **CraftHelper-v1.0.0-beta.2.zip** from Releases. Use the release ZIP for the correct directory layout and bundled helpers.
2. For manual installation, merge the ZIP's `hlx` folder into the folder containing `Farever.exe`. For Vortex, manage Farever with the [Farever extension](https://www.nexusmods.com/site/mods/2120), install the ZIP from file, enable and deploy it.
3. Check for `hlx/mods/CraftHelper/crafthelper.hl`. The ZIP also contains shared SFimgui and SFCursor helpers and Noto Sans under `hlx/plugins`. If you already use these with other mods, keep one compatible copy. Back up differing files before replacing them.
4. Launch the game and open the crafting station. If no window appears, check `hlx/logs/hlx.log` for CraftHelper registration and verify the game version. The addon checks the game build at startup.

After extraction the game folder should look like this.

```text
Farever/
├── Farever.exe
└── hlx/
    ├── mods/
    │   └── CraftHelper/
    │       └── crafthelper.hl
    └── plugins/
        ├── sfimgui/
        └── sfcursor/
```

**Updating with the loose file** — Close Farever and replace the existing `crafthelper.hl` in that folder. Keep only one copy of the addon. On case-sensitive filesystems, use `hlx/mods/crafthelper/crafthelper.hl` so the folder and filename match exactly.

To uninstall, remove `hlx/mods/CraftHelper` with the game closed or disable and redeploy in Vortex. Leave shared helpers in place when other mods use them.

## At the station

- Select a recipe. Click its name in Craft Helper for **Now**, **After prep**, a numbered list of batches and the materials needed. **Limited by** identifies what stops the next batch.
- Choose **Keep goal** before switching to a lower-tier ingredient. **Follow selection** resumes tracking the station selection. **Pin** retains the last reading after the station closes. The title-bar **X** dismisses the helper until the station initializes again.
- Open **Collection** for missing drops in the current profession. Turn on **All professions** for the full list or clear **Drops only** to browse all 291 recipes. The default filter includes 92 world-loot recipes and four boss jewelry plans. Source labels are data-based hints, not guaranteed drops.
- Coral **[!]** means missing, mint **[+]** means learned and amber **[?]** means unknown. Level and stock are separate from learned status.

**Beta limits.** The planner uses the station's live inventory pool. It does not add cached bank counts. An unverified maximum, variable yield or mismatch with native All can show Unknown. The planner and selection tracking were observed in game. The latest visual pass, full drop checklist and Vortex deployment still need wider testing.

[Third-party notices](NOTICE.md)

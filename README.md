![Craft Helper](docs/craft-helper.png)

# Craft Helper for Farever

**How many can I make if I craft the ingredients first?** Select a recipe at a station to see what you can finish, what to prepare in order, and what to pick up from the Guild Merchant.

[Download 1.3.0 ZIP](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/releases/download/v1.3.0/CraftHelper-v1.3.0.zip) · [Release notes](docs/RELEASE.md) · [Build guide](docs/MAINTENANCE.md) · [Report a problem](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/issues)

[Download the loose module](https://github.com/Flambeau-Phoenix/Farever-CraftHelper/releases/download/v1.3.0/crafthelper.hl) if you already have the matching shared plugins.

The ZIP and loose module both include 363 item icons. No separate atlas download is needed.

## Read the plan

Imagine you select **Magic Formula — Superior Strength**. The station shows zero. You have enough materials for the intermediate crafts except for six Blank Pages.

| Ready now | After prep | With merchant |
| ---: | ---: | ---: |
| 0 | 0 | **6** |

In this example, buy six Blank Pages for 300 coins, then follow **Craft in order**. Each number is a complete estimate. Adding them together would count the same supplies twice.

- **Ready now** uses finished ingredients available to the station.
- **After prep** also counts ingredients you can make, including mote conversions. Shared supplies count once across the plan.
- **With merchant** includes eligible purchases and assumes you have enough coins. Craft Helper never spends them.

The **Short** column shows what you lack before preparation. A question mark means a quantity could not be verified. If no batch is possible, the helper explains the requirements for one.

## Use the three views

| View | What to do |
| --- | --- |
| Crafting Plan | Choose **Keep goal** before switching to an ingredient recipe. **Follow selection** returns to the station selection. |
| Recipe Collection | Check missing recipes, filter by profession or drops, and see known sources. Turn off **Drops only** to browse all 291 recipes. |
| Materials | Search 160 entries by name, profession, enemy or region. **In plan** shows the quantity required for your target. |

**Fold** keeps the totals and first action visible. **Pin** retains the last reading after you leave. Close the helper to dismiss it until another station opens.

Craft Helper is a standalone, read-only HLX addon. It uses the inventory the station can access. You handle crafting, purchases, transfers and recipe learning. Solar Flare is optional. If you also run its integrated helper, disable **Open at crafting stations** in Solar Flare to avoid two automatic windows.

## Install on Windows

Install the [HLX framework](https://github.com/hlx-framework/hlx-core/releases) first. SolarFlare is optional.

1. Close Farever. Download **CraftHelper-v1.3.0.zip** from Releases. Use the release ZIP for the correct directory layout and bundled helpers.
2. For manual installation, merge the ZIP's `hlx` folder into the folder containing `Farever.exe`. For Vortex, manage Farever with the [Farever extension](https://www.nexusmods.com/site/mods/2120), install the ZIP from file, enable and deploy it.
3. Check for `hlx/mods/CraftHelper/crafthelper.hl`. The ZIP also contains shared SFimgui and SFCursor helpers and Noto Sans under `hlx/plugins`. If you already use these with other mods, keep one compatible copy. Back up differing files before replacing them.
4. Launch the game and open the crafting station. If no window appears, check `hlx/logs/hlx.log` for CraftHelper registration and verify the game version. The addon checks the game build at startup.

After extraction the game folder should look like this.

```text
Farever/
â”œâ”€â”€ Farever.exe
â””â”€â”€ hlx/
    â”œâ”€â”€ mods/
    â”‚   â””â”€â”€ CraftHelper/
    â”‚       â””â”€â”€ crafthelper.hl
    â””â”€â”€ plugins/
        â”œâ”€â”€ sfimgui/
        â””â”€â”€ sfcursor/
```

**Updating with the loose file** â€” Close Farever and replace the existing `crafthelper.hl` in that folder. Keep only one copy of the addon. On case-sensitive filesystems, use `hlx/mods/crafthelper/crafthelper.hl` so the folder and filename match exactly.

To uninstall, remove `hlx/mods/CraftHelper` with the game closed or disable and redeploy in Vortex. Leave shared helpers in place when other mods use them.

## Troubleshooting

If the window stays closed, check the installed version, the folder layout and the CraftHelper lines in `hlx/logs/hlx.log`. Craft Helper logs an unfamiliar game build and checks the available game methods. A missing required hook can still prevent startup.

For a count issue, include the recipe, profession level, station **All** value and the three totals. Remove personal details from screenshots and logs.

[Release history](CHANGELOG.md) · [Third-party notices](NOTICE.md)

# Craft Helper 1.3.0

Press F4 to open or close Craft Helper anywhere. File → Language follows Farever by default and supports a per-mod override. Craft Helper reads translated names from the installed game. Spanish item names were verified in game. Untranslated captions use English. For Japanese, Korean, and Simplified Chinese, install the matching optional SFImGui font pack.


**A station count of zero can still be a workable plan.** Craft Helper now shows how far your materials can take you after preparing ingredients and buying missing merchant supplies.

## Three totals, one plan

- **Ready now** shows how many finished items you can make immediately.
- **After prep** includes the ingredients you can craft from station-accessible supplies.
- **With merchant** includes preparation and eligible Guild Merchant purchases, assuming sufficient coins.

The largest figure highlights the best confirmed result. The quantities below it describe that same result. If you already have two Blank Pages and need six, the shopping list asks for four. Merchant estimates now also appear when you can make some items without shopping.

## A clearer workbench

- **Crafting Plan** puts missing ingredients first, with separate columns for what you have, the total required and the shortfall. Follow the preparation steps in order.
- **Recipe Collection** groups recipes by profession and separates learned, missing and unknown states.
- **Materials** has a framed, scrolling directory with a fixed header, selectable rows and quantities for the current plan.
- **Fold** keeps the recipe, totals and first action on screen. **Keep goal**, **Follow selection** and **Pin** remain available.

## Fixes for game updates

- An unfamiliar game build now produces a warning. Craft Helper checks the game methods it needs before using them.
- Selecting a recipe updates the plan while the station finishes updating its request. A delayed request can no longer supply the previous recipe’s limit.
- Unverified quantities stay unknown. Missing optional information leaves unaffected views available.

## Install or update

Install HLX on Windows and download **CraftHelper-v1.3.0.zip**. Solar Flare is optional. If you run both helpers, turn off **Open at crafting stations** in Solar Flare to avoid two automatic windows. Close Farever and back up your existing module. Merge the ZIP’s `hlx` folder into the game folder, or replace just `hlx/mods/CraftHelper/crafthelper.hl` if the matching shared plugins are installed. Keep one copy of each shared plugin.

The ZIP and loose module include 363 item icons. Items without artwork keep their text labels. No separate icon pack or Solar Flare installation is required.

**Verification** · 962 offline checks passed. The interface was inspected with fixture data at 1920 × 1080. Current and legacy game startup, live inventory counts and in-game cursor behavior still need confirmation.

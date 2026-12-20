# Pactolus: CurseForge listing pack

Everything needed to create and fill in the CurseForge project. Items marked **DECIDE** need your input.

## 1\. Project fields

|Field|Value|
|---|---|
|Project name|**Pactolus - Midas Price Bridge for Auctionator-Based Addons** (set on CurseForge 2026-12-13; the addon's `## Title` stays `Pactolus`)|
|Slug (URL)|`pactolus`|
|Summary (one line)|**Makes every addon that reads Auctionator prices use your Midas prices instead, with Auctionator as the automatic fallback.** (121 characters)|
|Main category|**Auction \& Economy** (CurseForge's name; flat list, there is no "under Midas" or "under Auctionator"; show the link through Relations and the description).|
|In-game category|**Auctions.** Declared in the `.toc` the same way Auctionator does it: `## Category-enUS: Auctions` plus its translations for the other client languages (and a plain `## Category: Auctions`), so the in-game AddOns list files Pactolus next to Auctionator.|
|Additional categories (up to 4)|Suggested: Tooltip, Professions, Bags \& Inventory. Pick whichever of these the category picker offers.|
|Game version|**WoW Forever** (interface 16001, patch 1.60.1). CurseForge lists Forever as its own game version; the `.toc` has no `-forever` suffix.|
|Release type|**Beta** (the tag contains "beta") until the in-game checks pass (see section 5), then a plain tag for Release.|
|Logo|PNG, 1:1, at least 400x400 (CurseForge downscales larger). Brief in section 4.|
|License|**MIT**, copyright "goever" (`LICENSE` file in the package, `## X-License: MIT` in the `.toc`).|
|Relations|Midas: **required dependency** if Midas has a Forever file on CurseForge, otherwise name it in the description only. Auctionator: **optional dependency** (since beta 2 Pactolus works without it). Keep `OptionalDeps` in the `.toc` so the addon still loads, and does nothing harmful, if either is missing.|
|AI disclosure|CurseForge project pages show an AI-usage label (Auctionator's reads "AI Not Used"). Pactolus was written with Claude's help, so choose the option that says AI was used. **DECIDE** wording with the options the form offers.|
|Links|Source and Issues: https://github.com/go-colin/Pactolus (issues: its Issues tab). Author profile: https://www.curseforge.com/members/goever/projects. Discord or donation links are optional.|
|`.toc`|`## X-Curse-Project-ID: 1868342` and `## Author: goever` are set. Optionally `## X-Website:`.|

## 2\. Description (paste into the CurseForge editor)

# **Pactolus** 
## Midas prices for every addon that asks Auctionator

Many addons read their auction prices from Auctionator: MasterCraft, Syndicator (and through it Baganator), OneForAll, ForeverFishing and more. If you track your market with Midas, those addons keep showing Auctionator's numbers. Pactolus sits in between and answers them with Midas prices instead. If Auctionator is installed it stays the backup; if it is not, Pactolus stands in for it.

Named after the river whose golden sands gave Midas his gold, and the river he washed the touch off in.

### What it does

* Answers Auctionator price, age and "has a price" lookups with Midas data, per calling addon.
* Choose the price type: current lowest (default), fair market, live, quick sell (Midas's price for selling fast), or cheapest units average (what buying a few units costs, from Midas' last full scan).
* Falls back to Auctionator when Midas has no price, or when Midas's data is out of date and Auctionator's is newer (you set how many days).
* Prices random-suffix gear per variant ("of the Beast"), not as one cheapest-of-all price. When a rarely listed variant's Midas data is old (7 days by default), it uses the any-suffix price instead of an out-of-date one.
* Sanity guard: one 1c listing or a typo will not drag a price down; a price more than 75% below Midas's fair price is replaced by the fair price (adjustable).
* Upper price guard (off by default): a price more than 200% above Midas's fair price is replaced by the fair price (adjustable).
* Tells addons when Midas has new prices, so they refresh on their own.
* Works without Auctionator: if it is not installed, Pactolus answers in its place, so MasterCraft, OneForAll and Syndicator keep their Auctionator options and still get Midas prices (switch in settings, on by default).
* Ages are exact: Midas data from a few hours ago reads as fresh, not "1 day old".
* Per-addon control: send any addon back to Auctionator, or give it a different price type, on the Callers page. Your installed addons are listed, and any other addon appears as soon as it asks for a price.
* Forever Fishing: optionally take the auction house cut off the prices it gets (off by default; 5%, or 15% for a neutral auction house). A small badge on its fishing bar shows the cut and changes it with a click; drag it to move it, right-click to hide it (`/pactolus badge` brings it back). No other addon is affected.

### Requirements

WoW Forever (interface 16001) and [Midas](https://www.curseforge.com/wow/addons/midas); Pactolus does nothing without Midas. [Auctionator](https://www.curseforge.com/wow/addons/auctionator) is optional. With it, anything Midas cannot answer (no price, out of date, or not ready yet at login) falls back to Auctionator, and you can send any addon back to it on the Callers page. Without it, Pactolus serves Midas prices alone to the addons that look for Auctionator (random-suffix gear is then priced from the suffix in the item's name, English only).

### Install

Use the CurseForge app (choose your Forever installation), or unzip the `Pactolus` folder into `World of Warcraft\_forever_\Interface\AddOns`.

### Using it

Open **Settings > AddOns > Pactolus**, or type `/pactolus`.

|Command|What it does|
|---|---|
|`/pactolus`|Open the settings|
|`/pactolus callers`|Open the Callers page|
|`/pactolus status`|What is wrapped, and what each addon received this session|
|`/pactolus item <id or link>`|Compare Auctionator and Midas for one item; shows the variant for suffix gear|
|`/pactolus misses`|Items Midas had no price for this session; soulbound, quest and key items are left out, and so are bind-on-equip items you own as a bound copy (equipped or in your bags) (`clear` empties the list; `scan` asks Midas to scan them, with the auction house open)|
|`/pactolus on` / `off`|Switch Pactolus on or off|
|`/pactolus welcome \[on/off]`|Show the login status message, or turn it on or off|

### Good to know

* Only price, age and "has a price" lookups are changed. Auctionator's vendor, shopping-list and search functions go to Auctionator as before. Disenchant values come out in Midas prices too: Auctionator and MasterCraft work them out from material prices they ask for like any other. On the Callers page, "Auctionator (disenchant)" and "Reagent Search (crafting)" are Auctionator's own two requests.
* Addons that read Auctionator's saved data directly instead of asking for a price (GoldSense and Auctionator PriceTracker, for example) are not affected.
* Price lines drawn by Auctionator itself (for example inside another addon's tooltip) still show Auctionator's numbers; Pactolus cannot change those.
* MasterCraft keeps its own record of per-version prices for suffix gear it has seen at the auction house, and prefers it. Set MasterCraft's "Prices from" to "Auctionator first" so it uses these prices instead of its own saved ones (suffix gear it has version prices for still uses its own).
* Midas holds a price for an item until it is seen again, so a rarely listed item can show an old price. `/pactolus item` shows how old it is.

### Support

Report problems on the issue tracker (link above). Include the output of `/pactolus status` and any error text from [BugSack](https://www.curseforge.com/wow/addons/bugsack).

---

**AI use disclaimer:** built with the assistance of Claude.



## 3\. Screenshots to capture

1. Settings > AddOns > Pactolus (main page).
2. The Callers page with MasterCraft, Syndicator and OneForAll listed.
3. `/pactolus item` for a suffix-gear link, showing variant and any-suffix prices.
4. A MasterCraft craft cost or a Baganator tooltip with a Midas price, next to the same item before Pactolus.

## 4\. Icon (generated)

Concept: a polished gold coin with a teal river running across it, thin at its source and wide at its mouth. One coin, not Midas's two; no gavel. The lore: the river Pactolus carried gold dust out of the hills of Lydia, the first coins were struck from that gold, and King Midas washed his golden touch away in it.

Two tiers, so the large logo can be fancier than the small in-game icon:

|Tier|Sizes|What it has|
|---|---|---|
|Full (CurseForge logo, master)|512, 1024, SVG|Warm gold glow in the dark water, bevelled metal rim with a reeded edge, polished-metal reflections across the face, a ring of engraved waves (the river on the coin), gold flecks carried in the current and drifting past the mouth, glints of light.|
|Mid|256|Metal bevel, reflections, flecks, glints; no reeded edge or wave ring.|
|In-game list (`Media/Icon.tga`)|128|Metallic bevel and reflections, a few flecks and one glint; clean enough to read at list size.|
|Small|64, 32, 16|Flat bold coin and river only.|

Colours: gold #E8B44A (the addon's chat colour), teal #2FA7B8, navy #14243A.

|File|Use|
|---|---|
|`docs/release/icon/pactolus-icon-512.png`|**CurseForge logo**, full-detail version (the minimum is 400x400, 1:1 PNG).|
|`docs/release/icon/pactolus-icon-1024.png`, `pactolus-icon.svg`|Master (PNG, editable vector) for banners and later re-exports.|
|`docs/release/icon/pactolus-icon-256/128/64/32/16.png`|Other sizes, for WoWInterface, Wago, GitHub, social cards.|
|`Media/Icon.tga`|**In-game addon list** icon: 128x128, 32-bit TGA with alpha (same format as Auctionator's and Syndicator's), set by `## IconTexture` in the `.toc`. Ships inside the addon.|
|`docs/release/icon/review-sheet.png`|All sizes on dark and light backgrounds, small ones enlarged.|
|`docs/release/icon/make\_icon.py`|Regenerates everything: `python3 docs/release/icon/make\_icon.py docs/release/icon Media` (needs cairocffi and Pillow).|

## 5\. Before publishing

* \[x] License (MIT), author name (goever), LICENSE file, in-game category, icon, GitHub repository and CurseForge project (ID 1868342, in the `.toc`) are done.
* \[x] Packaging: the `Release` workflow's `curseforge` job asks CurseForge to package each tag (setup in `docs/RELEASING.md`); `.pkgmeta` keeps development files out.
* \[ ] Paste section 2 into the project description whenever it changes (CurseForge has no API for it); check Relations (Midas required, Auctionator optional) and the AI-usage option.
* \[ ] In-game acceptance (matrix V-010 to V-033): settings pages and persistence, the icon and Auctions grouping, MasterCraft showing Midas prices, the login message, each Midas/Auctionator combination.
* \[ ] After a few clean days on Beta, tag a plain release (and call it 1.0.0).

## 6\. Source notes

* Logo size, category limits and `.pkgmeta` changelog syntax: CurseForge support articles.
* `X-Curse-Project-ID` in the `.toc`: BigWigs packager documentation.
* Forever interface 16001 listed as a separate game version: CurseForge pages of other Forever addons.


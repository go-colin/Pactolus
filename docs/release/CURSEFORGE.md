# Pactolus: CurseForge listing pack

Everything needed to create and fill in the CurseForge project. Items marked **DECIDE** need your input.

## 1. Project fields

| Field | Value |
|---|---|
| Project name | **Pactolus** |
| Slug (URL) | `pactolus` |
| Summary (one line) | **Makes every addon that reads Auctionator prices use your Midas prices instead, with Auctionator as the automatic fallback.** (121 characters) |
| Main category | **Auction & Economy** (CurseForge's name; flat list, there is no "under Midas" or "under Auctionator"; show the link through Relations and the description). |
| In-game category | **Auctions.** Declared in the `.toc` the same way Auctionator does it: `## Category-enUS: Auctions` plus its translations for the other client languages (and a plain `## Category: Auctions`), so the in-game AddOns list files Pactolus next to Auctionator. |
| Additional categories (up to 4) | Suggested: Tooltip, Professions, Bags & Inventory. Pick whichever of these the category picker offers. |
| Game version | **WoW Forever** (interface 16001, patch 1.60.1). CurseForge lists Forever as its own game version; the `.toc` has no `-forever` suffix. |
| Release type for the first file | **Beta** until the in-game checks pass (see section 5), then Release. |
| Logo | PNG, 1:1, at least 400x400 (CurseForge downscales larger). Brief in section 4. |
| License | **MIT**, copyright "goever" (`LICENSE` file in the package, `## X-License: MIT` in the `.toc`). |
| Relations | Midas: **required dependency** if Midas has a Forever file on CurseForge, otherwise name it in the description only. Auctionator: **optional dependency** (since beta 2 Pactolus works without it). Keep `OptionalDeps` in the `.toc` so the addon still loads, and does nothing harmful, if either is missing. |
| AI disclosure | CurseForge project pages show an AI-usage label (Auctionator's reads "AI Not Used"). Pactolus was written with Claude's help, so choose the option that says AI was used. **DECIDE** wording with the options the form offers. |
| Links | Source and Issues: **DECIDE** (a GitHub repo is the usual choice). Author profile: https://www.curseforge.com/members/goever/projects. Discord or donation links are optional. |
| `.toc` additions after the project exists | `## X-Curse-Project-ID: <number from "About Project">` and optionally `## X-Website:`. `## Author: goever` is already set. |

## 2. Description (paste into the CurseForge editor)

**Pactolus: Midas prices for every addon that asks Auctionator**

Many addons read their auction prices from Auctionator: MasterCraft, Syndicator (and through it Baganator), OneForAll, ForeverFishing and more. If you track your market with Midas, those addons keep showing Auctionator's numbers. Pactolus sits in between and answers them with Midas prices instead. Auctionator stays installed and stays the backup.

Named after the river whose golden sands gave Midas his gold, and the river he washed the touch off in.

### What it does
- Answers Auctionator price, age and "has a price" lookups with Midas data, per calling addon.
- Choose the price type: current lowest (default), fair market, or live.
- Falls back to Auctionator when Midas has no price, or when Midas's data is out of date and Auctionator's is newer (you set how many days).
- Prices random-suffix gear per variant ("of the Beast"), not as one cheapest-of-all price. When a rarely listed variant's Midas data is old (7 days by default), it uses the any-suffix price instead of an out-of-date one.
- Sanity guard: one 1c listing or a typo will not drag a price down; a freak low price is replaced by Midas's fair price (adjustable).
- Tells addons when Midas has new prices, so they refresh on their own.
- Works without Auctionator: if it is not installed, Pactolus answers in its place, so MasterCraft, OneForAll and Syndicator keep their Auctionator options and still get Midas prices (switch in settings, on by default).
- Ages are exact: Midas data from a few hours ago reads as fresh, not "1 day old".
- Per-addon control: send any addon back to Auctionator, or give it a different price type, on the Callers page.

### Requirements
WoW Forever (interface 16001) and Midas. Auctionator is optional: with it, Pactolus passes on anything Midas cannot answer; without it, Pactolus serves Midas prices alone (random-suffix gear then has no price). Without Midas, Pactolus passes everything straight to Auctionator.

### Install
Use the CurseForge app (choose your Forever installation), or unzip the `Pactolus` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

### Using it
Open **Settings > AddOns > Pactolus**, or type `/pactolus`.

| Command | What it does |
|---|---|
| `/pactolus` | Open the settings |
| `/pactolus callers` | Open the Callers page |
| `/pactolus status` | What is wrapped, and what each addon received this session |
| `/pactolus item <id or link>` | Compare Auctionator and Midas for one item; shows the variant for suffix gear |
| `/pactolus misses` | Items Midas had no price for this session (`clear` empties the list) |
| `/pactolus on` / `off` | Switch Pactolus on or off |
| `/pactolus welcome [on/off]` | Show the login status message, or turn it on or off |

### Good to know
- Only price, age and "has a price" lookups are changed. Disenchant, vendor, shopping-list and search lookups go to Auctionator as before.
- Price lines drawn by Auctionator itself (for example inside another addon's tooltip) still show Auctionator's numbers; Pactolus cannot change those.
- MasterCraft keeps its own record of per-version prices for suffix gear it has seen at the auction house, and prefers it. Set MasterCraft's "Prices from" to "Auctionator first" so it uses these prices instead of its own saved ones (suffix gear it has version prices for still uses its own).
- Midas holds a price for an item until it is seen again, so a rarely listed item can show an old price. `/pactolus item` shows how old it is.

### Support
Report problems on the issue tracker (link above). Include the output of `/pactolus status` and any error text from BugSack.

## 3. Screenshots to capture
1. Settings > AddOns > Pactolus (main page).
2. The Callers page with MasterCraft, Syndicator and OneForAll listed.
3. `/pactolus item` for a suffix-gear link, showing variant and any-suffix prices.
4. A MasterCraft craft cost or a Baganator tooltip with a Midas price, next to the same item before Pactolus.

## 4. Icon (generated)

Concept: a polished gold coin with a teal river running across it, thin at its source and wide at its mouth. One coin, not Midas's two; no gavel. The lore: the river Pactolus carried gold dust out of the hills of Lydia, the first coins were struck from that gold, and King Midas washed his golden touch away in it.

Two tiers, so the large logo can be fancier than the small in-game icon:

| Tier | Sizes | What it has |
|---|---|---|
| Full (CurseForge logo, master) | 512, 1024, SVG | Warm gold glow in the dark water, bevelled metal rim with a reeded edge, polished-metal reflections across the face, a ring of engraved waves (the river on the coin), gold flecks carried in the current and drifting past the mouth, glints of light. |
| Mid | 256 | Metal bevel, reflections, flecks, glints; no reeded edge or wave ring. |
| In-game list (`Media/Icon.tga`) | 128 | Metallic bevel and reflections, a few flecks and one glint; clean enough to read at list size. |
| Small | 64, 32, 16 | Flat bold coin and river only. |

Colours: gold #E8B44A (the addon's chat colour), teal #2FA7B8, navy #14243A.

| File | Use |
|---|---|
| `docs/release/icon/pactolus-icon-512.png` | **CurseForge logo**, full-detail version (the minimum is 400x400, 1:1 PNG). |
| `docs/release/icon/pactolus-icon-1024.png`, `pactolus-icon.svg` | Master (PNG, editable vector) for banners and later re-exports. |
| `docs/release/icon/pactolus-icon-256/128/64/32/16.png` | Other sizes, for WoWInterface, Wago, GitHub, social cards. |
| `Media/Icon.tga` | **In-game addon list** icon: 128x128, 32-bit TGA with alpha (same format as Auctionator's and Syndicator's), set by `## IconTexture` in the `.toc`. Ships inside the addon. |
| `docs/release/icon/review-sheet.png` | All sizes on dark and light backgrounds, small ones enlarged. |
| `docs/release/icon/make_icon.py` | Regenerates everything: `python3 docs/release/icon/make_icon.py docs/release/icon Media` (needs cairocffi and Pillow). |

## 5. Before publishing
- [ ] In-game acceptance (matrix V-010..V-015): settings page opens, the icon and the Auctions grouping show in the AddOns list, per-addon choices persist across restart, MasterCraft shows Midas prices, `/ginvite` works, login message reads correctly.
- [x] License (MIT), author name (goever), LICENSE file, in-game category and icon are done.
- [ ] Create the GitHub repository (see `docs/RELEASING.md`), then set Source and Issues links on the project and Automatic Packaging to "packager will package any new tagged commits it sees when code is published".
- [ ] Create the CurseForge project, copy the project ID into the `.toc` (`## X-Curse-Project-ID`).
- [ ] Package: run the BigWigs packager (the `.pkgmeta` leaves out `tests` and `docs` and uses `CHANGELOG.md`), or zip the `Pactolus` folder by hand without those two folders.
- [ ] Upload as Beta for Forever; paste the changelog; after a few clean days promote to Release and call it 1.0.0.

## 6. Source notes
- Logo size, category limits and `.pkgmeta` changelog syntax: CurseForge support articles.
- `X-Curse-Project-ID` in the `.toc`: BigWigs packager documentation.
- Forever interface 16001 listed as a separate game version: CurseForge pages of other Forever addons.

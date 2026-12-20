<p align="center"><img src="docs/release/icon/pactolus-icon-256.png" width="128" alt="Pactolus icon"></p>

# Pactolus

**Makes every addon that reads Auctionator prices use your Midas prices instead, with Auctionator as the automatic fallback.**

A price wrapper for WoW Forever. MasterCraft, Syndicator (and through it Baganator), OneForAll, ForeverFishing and other addons read their auction prices from Auctionator. If you track your market with Midas, those addons keep showing Auctionator's numbers. Pactolus answers their price requests with Midas prices, per calling addon. If Auctionator is installed it stays the backup; if it is not, Pactolus stands in for it.

Named after the river whose golden sands gave Midas his gold, and the river he washed the touch off in.

## Features

- Wraps `Auctionator.API.v1` price, age and "is exact" lookups, and relays Midas price updates so other addons refresh on their own.
- Price type: current lowest (default), fair market, live, quick sell (Midas's price for selling fast), or cheapest units average (what buying a few units costs, from Midas' last full scan).
- Fallback rule: Midas unless its data is older than a limit you set *and* Auctionator's is newer. "Always Midas" and "newest data wins" are also available.
- Random-suffix gear ("of the Beast") is priced per variant: the key comes from Auctionator when it is installed, otherwise from the suffix in the item's name. A variant whose Midas data is old uses the any-suffix price instead.
- Sanity guard: a price more than 75% below Midas's fair price (a 1c listing, a typo) is replaced by the fair price (adjustable).
- Upper price guard (off by default): a price more than 200% above Midas's fair price is replaced by the fair price (adjustable).
- Works without Auctionator: the other addons then get an Auctionator-compatible price service backed by Midas alone, so their Auctionator options stay switched on.
- Per-addon control on the Callers page: send any addon back to Auctionator, or give it its own price type. Installed addons and any addon that asks for a price are listed, as soon as it asks, with the addon's folder name when it asks under another one.
- Forever Fishing: optionally take the auction house cut off the prices it gets (off by default; 5%, or 15% for a neutral auction house). A small badge on its fishing bar shows the cut and changes it with a click; drag it to move it, right-click to hide it (`/pactolus badge` brings it back). No other addon is affected.
- Small footprint: no network access and no secure-action code. Pactolus only wraps Auctionator's API calls and keeps its own saved variables.

## Requirements

WoW Forever (interface 16001) and Midas: Pactolus does nothing without it. Auctionator is optional. With it, anything Midas cannot answer (no price, out of date, or not ready yet at login) falls back to Auctionator, and you can send any addon back to it on the Callers page. Without it, Pactolus offers the other addons an Auctionator-compatible price service backed by Midas alone (switch in Settings, on by default), so MasterCraft, OneForAll and Syndicator keep their Auctionator options. Random-suffix gear is still priced per variant, from the suffix in the item's name (English names only without Auctionator).

## Install

- **CurseForge app:** choose your WoW Forever installation and install Pactolus.
- **Manually:** put the `Pactolus` folder in `World of Warcraft\_forever_\Interface\AddOns\`. Download a release zip from this repository's Releases page, not the repository's "Download ZIP" (that one contains development files and has the wrong folder name).

## Use

Open **Settings > AddOns > Pactolus**, or type `/pactolus`.

| Command | What it does |
|---|---|
| `/pactolus` | Open the settings |
| `/pactolus callers` | Open the Callers page |
| `/pactolus status` | What is wrapped, and what each addon received this session |
| `/pactolus item <id or link>` | Compare Auctionator and Midas for one item; shows the variant for suffix gear |
| `/pactolus misses` | Items Midas had no price for this session; soulbound, quest and key items are left out, and so are bind-on-equip items you own as a bound copy (equipped or in your bags) (`clear` empties the list; `scan` asks Midas to scan them, with the auction house open) |
| `/pactolus on` / `off` | Switch Pactolus on or off |
| `/pactolus welcome [on/off]` | Show the login status message, or turn it on or off |

## Good to know

- Only price, age and "is exact" lookups are changed. Auctionator's vendor, shopping-list and search functions go to Auctionator as before. Disenchant values come out in Midas prices too: Auctionator and MasterCraft work them out from material prices they ask for like any other. On the Callers page, "Auctionator (disenchant)" and "Reagent Search (crafting)" are Auctionator's own two requests.
- Addons that read Auctionator's saved data directly instead of asking for a price (GoldSense and Auctionator PriceTracker, for example) are not affected.
- Price lines that Auctionator draws itself (for example inside another addon's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version prices for suffix gear it has seen at the auction house and prefers them. Its "Prices from" setting also decides whether Auctionator or its own book wins.
- OneForAll uses its own scan while it is under 3 days old, whatever its pricing setting says.
- Midas holds a price until the item is seen again, so a rarely listed item can show an old price. `/pactolus item` shows how old.

## How it works

Auctionator's public API takes a caller ID with every call. Pactolus replaces the price, age and "is exact" functions on `Auctionator.API.v1` with wrappers that look at the caller ID, decide a source (Midas or Auctionator) from the settings, and return that source's answer; anything it cannot answer goes to the original function. The decision logic lives in `Resolver.lua`, the wrapping in `Wrapper.lua`, the stand-in API used when Auctionator is missing in `Standalone.lua`, the per-addon rules in `CallerModule/`, the settings pages in `Options.lua`, and the slash commands in `Commands.lua`.

## Development

Tests run offline under Lua 5.1 (through [lupa](https://pypi.org/project/lupa/)) against a stubbed WoW API, Auctionator, Midas and Settings. They include a trap that fails if the addon writes any global other than its own slash command and saved variable.

```
pip install "lupa>=2.0"
python3 -I tests/run_tests.py          # offline tests
python3 -I tools/check_release.py      # versions, .toc, icon and package contents
```

The static WoW Forever validator used in CI is [WoWAddonAPIAgents](https://github.com/JBurlison/WoWAddonAPIAgents) (`validate-addon.mjs --target forever`).

Layout:

```
Pactolus.toc, *.lua, Media/    the addon (what ships)
CallerModule/                  one file per addon that needs a rule of its own
LICENSE, CHANGELOG.md          ship with the addon
tests/                         offline test suite
tools/                         release checks
docs/                          plans (requirements, implementation matrix), releasing, CurseForge listing copy, icon files
.github/                       CI and release workflows
AGENTS.md, CLAUDE.md, .claude/ guidance and project skills for Claude Code (not packaged)
```

Pactolus was written with AI assistance (Claude) and is checked by the author in game.

Releases: see [docs/RELEASING.md](docs/RELEASING.md). Changes: [CHANGELOG.md](CHANGELOG.md) (this release), [docs/CHANGELOG-HISTORY.md](docs/CHANGELOG-HISTORY.md) (earlier ones).

## License

[MIT](LICENSE) © goever

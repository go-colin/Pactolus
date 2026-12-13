<p align="center"><img src="docs/release/icon/pactolus-icon-256.png" width="128" alt="Pactolus icon"></p>

# Pactolus

**Makes every addon that reads Auctionator prices use your Midas prices instead, with Auctionator as the automatic fallback.**

A price wrapper for WoW Forever. MasterCraft, Syndicator (and through it Baganator), OneForAll, ForeverFishing and other addons read their auction prices from Auctionator. If you track your market with Midas, those addons keep showing Auctionator's numbers. Pactolus answers their price requests with Midas prices, per calling addon. Auctionator stays installed and stays the backup.

Named after the river whose golden sands gave Midas his gold, and the river he washed the touch off in.

## Features

- Wraps `Auctionator.API.v1` price, age and "is exact" lookups, and relays Midas price updates so other addons refresh on their own.
- Price type: current lowest (default), fair market, or live.
- Fallback rule: Midas unless its data is older than a limit you set *and* Auctionator's is newer. "Always Midas" and "newest data wins" are also available.
- Random-suffix gear ("of the Beast") is priced per variant with the same key Auctionator uses. A variant whose Midas data is old uses the any-suffix price instead.
- Sanity guard: a freak low price (a 1c listing, a typo) is replaced by Midas's fair price.
- Works without Auctionator: the other addons then get an Auctionator-compatible price service backed by Midas alone, so their Auctionator options stay switched on.
- Per-addon control on the Callers page: send any addon back to Auctionator, or give it its own price type.
- Small footprint: no network access and no secure-action code. Pactolus only wraps Auctionator's API calls and keeps its own saved variables.

## Requirements

WoW Forever (interface 16001) and Midas. Auctionator is optional: with it, Pactolus passes anything Midas cannot answer to Auctionator. Without it, Pactolus offers the other addons an Auctionator-compatible price service backed by Midas alone (switch in Settings, on by default), so MasterCraft, OneForAll and Syndicator keep their Auctionator options. Random-suffix gear gets no price in that mode, since telling variants apart needs Auctionator's suffix tables. Without Midas, Pactolus passes every request straight to Auctionator.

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
| `/pactolus misses` | Items Midas had no price for this session (`clear` empties the list) |
| `/pactolus on` / `off` | Switch Pactolus on or off |
| `/pactolus welcome [on/off]` | Show the login status message, or turn it on or off |

## Good to know

- Only price, age and "is exact" lookups are changed. Disenchant, vendor, shopping-list and search lookups go to Auctionator as before.
- Price lines that Auctionator draws itself (for example inside another addon's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version prices for suffix gear it has seen at the auction house and prefers them. Its "Prices from" setting also decides whether Auctionator or its own book wins.
- OneForAll uses its own scan while it is under 3 days old, whatever its pricing setting says.
- Midas holds a price until the item is seen again, so a rarely listed item can show an old price. `/pactolus item` shows how old.

## How it works

Auctionator's public API takes a caller ID with every call. Pactolus replaces the price, age and "is exact" functions on `Auctionator.API.v1` with wrappers that look at the caller ID, decide a source (Midas or Auctionator) from the settings, and return that source's answer; anything it cannot answer goes to the original function. The decision logic lives in `Resolver.lua`, the wrapping in `Wrapper.lua`, the stand-in API used when Auctionator is missing in `Standalone.lua`, the settings pages in `Options.lua`, and the slash commands in `Commands.lua`.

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
LICENSE, CHANGELOG.md          ship with the addon
tests/                         offline test suite
tools/                         release checks
docs/                          requirements, implementation matrix, CurseForge listing copy, icon files and generator
.github/                       CI and release workflows
```

Pactolus was written with AI assistance (Claude) and is checked by the author in game.

Releases: see [docs/RELEASING.md](docs/RELEASING.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE) © goever

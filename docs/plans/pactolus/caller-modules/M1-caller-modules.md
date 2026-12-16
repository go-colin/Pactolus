# Caller modules

Status: implemented 2026-12-16, offline tests only, not run in game.

## Problem
Caller handling was one hard-coded list in `Core.lua` with one rule for everyone. A rule for one addon (ForeverFishing
values catches without the auction house cut) had nowhere to live without risking the others.

## Evidence
ForeverFishing asks `GetAuctionPriceByItemID` as `ForeverFishing` (`Statistics.lua`), multiplies by the catch count and
takes no cut. MasterCraft, OneForAll profit, Jettison and Auctionator crafting take the 5% themselves. Jettison and
ItemTree read `MidasAPI` directly. Callers were already detected on their first price, age or exact request.

## Decision
- `CallerModule/`: `Registry.lua`, `Default.lua` (known addons with no rule), one file per addon with rules. All are
  listed in the TOC; the client has no `require`, and load-on-demand addons would be far more than a few small files
  need. A file registers a table: `id`, `addon`, `nativeMidas`, `options`, `adjustPrice`.
- The default for any caller is the existing default source and price settings; no key changed.
- Module settings live in `PactolusDB.modules[id]` (schema 2). `callers[]` is unchanged, so downgrading loses nothing.
- Settings UI: native. Detected callers stay rows on the Callers page (already dynamic); a module with options gets a
  native subcategory, known at load. A custom window would add controller and layout work for nothing needed today.
- Known addons are listed when installed; `nativeMidas` ones only once they ask, labelled "(reads Midas)".
- Not listed: addons that only register for updates (nothing to choose a price for).
- ForeverFishing AH cut: off by default, floor(price * 95 / 100), on every price it receives (Midas, fallback or
  pass-through) so a total never mixes net and gross; off with the master switch.

## Tests
`tests/run.lua`, "caller module" and "callers:" cases.

## Acceptance (in game, not run)
1. Settings > AddOns > Pactolus has a ForeverFishing page with the cut unticked.
2. Tick it: the Forever Fishing journal's auction value drops by 5% without `/reload`; MasterCraft and OneForAll do not change.
3. The Callers page lists installed addons and whoever asked, with earlier choices kept.
4. `/pactolus status` shows "5% AH cut" on the ForeverFishing line.

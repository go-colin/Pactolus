# M2: the stand-in needs Midas; messages and the Callers page for each combination (REQ-020, DEC-015)

## Problem
With Midas disabled and Auctionator also disabled, `/pactolus` said the same as with only Midas disabled ("Midas was not
found. All price requests go to Auctionator."), which is false when Auctionator is gone. The user asked whether the
stand-in bypasses itself without Midas.

## Evidence (trace)
`InstallStandalone` (beta 2) checks only the setting and that no `Auctionator` global exists. It does not look for
Midas, so with neither addon the stand-in is created and answers nil to everything: addons see an Auctionator that
knows no prices. The greeting then reaches the Midas-missing branch. The user's reading is right: it does not bypass.

## Decision
1. The stand-in is created only while `MidasAPI` exists. It is tried again when Midas loads late (`ADDON_LOADED`
   Midas, `PLAYER_LOGIN`).
2. `ns.HasRealAuctionator()` is true only for an Auctionator that is not our stand-in.
3. Combinations and what the user is told:
   - Midas and Auctionator: unchanged.
   - Midas only: stand-in active ("Active without Auctionator: addons ... receive Midas prices only.").
   - Auctionator only: "Midas was not found. All price requests go to Auctionator." (unchanged).
   - Neither: "Neither Midas nor Auctionator was found. Pactolus has nothing to do."
   - Midas only, stand-in setting off: a line saying so.
4. Without a real Auctionator a caller's effective source is Midas: a saved or default "Auctionator" choice is ignored
   while Auctionator is absent (the saved value is kept for when it returns). The Callers page shows "Midas", the source
   button is disabled with a tooltip saying why, and the default-source dropdown offers Midas only.

## Tests
No stand-in without Midas and none with the setting off; stand-in created when Midas loads late; each welcome and
status line; a caller saved as "Auctionator" is routed to Midas with no real Auctionator and goes back to Auctionator
when one is present; Callers page source button disabled.

## Acceptance (in game, not run)
Disable Midas: message unchanged. Disable both: the new "neither" message. Disable Auctionator only: Midas-only message,
Callers page shows Midas and the source button is greyed out.

## Status
Implemented 2026-12-13; 63 tests pass; mutation checks (stand-in without the Midas test, saved source not overridden) fail the new tests.

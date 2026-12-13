# M1: items that can never be listed are not misses (REQ-019, DEC-014)

## Problem
`/pactolus misses` fills with items no one can ever sell at the auction house: Hearthstone (x26), Transformative Cocoon,
Satchel of Potions, crafted soulbound gear (Warder's Gauntlet, Acolyte's Silvered Chain Leggings), The Scarlet Key,
Seal of Sylvanas. They are not gaps in Midas' data, and MasterCraft and others already say "soulbound, can't be listed"
in their tooltips. The 0.1.4 beta 2 filter only covered the quest item class.

## Evidence
- Auctionator's own rule (`Source/Utilities/IsBound.lua`): an item is bound unless its bind type is None, On Equip or
  On Use. `bindType` is the 14th return of `C_Item.GetItemInfo` and is a fixed property of the item.
- `C_Item.GetItemInfoInstant` (used so far) has no bind type; `GetItemInfo` needs the item cached.
- Beta 2 benchmark: an unpriced lookup costs about 3.5 microseconds; 2,000 bag items add under 10 ms in Pactolus.

## Decision
1. One classifier, `Resolver.NeverListed(id)`: item class Quest (12) or Key (13), or a bind type outside
   {None 0, On Equip 2, On Use 3}. The answer is cached per id (cap 20,000).
2. Item info not cached yet: unknown, never cached as "listable"; one `RequestLoadItemDataByID` per id; the lookup is
   recorded as a miss as before.
3. `/pactolus misses` re-checks each entry when listing, so an item whose info arrived later (the Hearthstone x26) drops
   out and the count shrinks.
4. **Answers do not change.** The user's words: the price can still be reported when asked; only the miss list changes.
   Skipping the lookups themselves is not done: the saving is microseconds, and a skipped lookup could hide a price
   that exists (for instance an item whose bind type is wrong in the client data).
5. A bind that applies to one item instance only (a Bind-on-Equip piece that is soulbound in a bag) cannot be known
   from an ID or link; it stays outside this rule.

## Tests
Bind type 1 (Hearthstone), 4 (quest), 7 and 8 (account) and class 13 (key) are not recorded; 0, 2 and 3 are. Unknown bind
type is recorded, then dropped from the list once the info is available. Unlisted items still get answered. A mutation
(classifier always false) fails the tests.

## Acceptance (in game, not run)
After hovering the items above, `/pactolus misses` no longer lists them; an ordinary unlisted-by-Midas item still does.

## Status
Implemented 2026-12-13 (`Resolver.NeverListed`, `ns.RecordMiss`, `ns.MissList`); mutation check (bind rule disabled) fails both new tests.

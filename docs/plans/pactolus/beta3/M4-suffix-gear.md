# M4: suffix gear (REQ-022, DEC-017)

## Problem
`/pactolus item` shows a variant price for gear like "Carnelian Loop of the Beast", but a tooltip shows the general
price. The user also asked whether the key can be taken from the link, so that language does not matter.

## Evidence
- **Tooltip callers.** MasterCraft (`Prices.lua`, `ns.PriceForLink`) and OneForAll ask by item ID only, so Pactolus
  answers with the plain-item price, which is the any-suffix price (the cheapest variant). That is Auctionator's
  contract for an ID. Syndicator (`GetAuctionPriceByItemLink`) and ItemTree (link when it has one) ask by link and get
  variant prices. No change on our side can give an ID-only caller a variant price; MasterCraft already has the link in
  `PriceForLink` and would have to ask by link (it is not ours to edit).
- **The key.** On Forever, Auctionator derives the key from the item **name**: the text after the base name is looked up
  in its suffix list, and the list position is the key (11972 "of the Beast" -> `gr:11972:36`). Item links carry no
  suffix number to read. The name test is therefore the same one Auctionator uses, and the numbers are a storage detail.
- **Midas** stores variants under the suffix text (`gr:11972:of the Beast`) and its API accepts both the text form and the
  number form (`Midas/Data.lua`, `GearKey`, `API.lua` `keyOf`).
- **Licence.** Auctionator is All Rights Reserved: its suffix table is not copied.
- **What exists.** `ResolveLink` takes Auctionator's `DBKeyFromLink` key when the helper answers at once; otherwise a
  suffixed item was passed through, which in standalone mode means no price. The variant settings ("Old variant price",
  "Variant data is old after") already apply to every variant target.

## Decision
When Auctionator's helper is absent or the item info is not loaded yet, a gear link whose name is "<base name> <text>"
resolves to the variant key `gr:<id>:<text>`, a variant target like any other (so the existing variant settings and the
any-suffix fallback apply). The name comes from the link's own `[text]`, the base name from the item cache; if either is
missing the request passes through as before. Midas finds no series for a text it does not know and the existing fallback
answers.

## Tests
Standalone variant link is priced under its text key; an unknown suffix text falls back to the any-suffix price; variant
settings still apply; base-name-only links stay plain; links with no cached base name pass through; real-Auctionator keys
still win when available.

## Status
Implemented 2026-12-13 (`Resolver.ResolveLink`). The suffix text is read from the link's own `[name]` first, then from the client's name for the link; both must begin with the base item's name plus a space. A name that cannot be told from the base name still passes through. Mutation check (text key disabled) fails the standalone variant test. Two earlier assertions changed on purpose: a suffixed link with no Midas variant is now counted as a fallback (Auctionator's variant price answers) instead of a pass-through. 67 tests pass.

Open for in-game check: that the link text of a real Forever suffix item is "<base name> <suffix text>", and that Midas' text keys match the English suffix names (`/pactolus item <link>` shows the key and both sources).

# Pactolus changelog history

Earlier releases, newest first. `CHANGELOG.md` holds only the release being shipped: CurseForge and GitHub show it as
that file's changelog, and each earlier file keeps its own. When you start a release, move the section from
`CHANGELOG.md` to the top of this file (below this introduction), then write the new section.

## 0.1.4 - beta 2

Auctionator is now optional, and ages read correctly.

### Added
- Works without Auctionator installed. Pactolus then offers the other addons an Auctionator-compatible price service backed by Midas, so MasterCraft, OneForAll and Syndicator keep their Auctionator options and prices instead of switching them off. Settings has a switch ("Work without Auctionator installed", on by default, takes effect after /reload). Nothing is created when Auctionator is installed. `/pactolus status` says when it is active.

### Fixed
- Ages are counted from the exact time Midas last scanned an item. Data from a few hours ago now reads 0 days instead of "1 day" just after midnight, so MasterCraft no longer labels fresh Midas prices "Auctionator (1d old)", and "newest data wins" no longer prefers an Auctionator price that is actually older.
- Quest items (Nimboya's Pike, Shrunken Head ...) are left out of `/pactolus misses`: they are never on the auction house, so having no price is expected. Their lookups are answered as before.

### Known limits
- Disenchant, vendor, shopping-list and search lookups are not changed; Midas has no equivalent.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house, and labels every price that comes through the Auctionator API "Auctionator", even when it is Midas data.
- Made for WoW Forever (interface 16001).

## 0.1.4 - beta 1 (first public beta)

Pactolus answers other addons' Auctionator price requests with Midas prices. Auctionator stays the fallback.

### Added
- Routes `Auctionator.API.v1` price, age and "is exact" lookups by the calling addon. MasterCraft, Syndicator (and so Baganator), OneForAll, ForeverFishing and any other caller get Midas prices by default; any caller can be switched back to Auctionator.
- Price choice: current lowest (default), fair market or live price.
- Fallback rule: Midas unless its data is out of date (default 3 days) and Auctionator's is newer. "Always Midas" and "newest data wins" are also available.
- Gear with a random suffix ("of the Beast") is priced per variant, using the same key Auctionator uses. When a variant's Midas data is old (7 days by default, adjustable) and the item was seen more recently under another suffix, the any-suffix price is used instead; the same applies when no one has a price for the variant.
- Sanity guard: a freak low price (under 25% of the fair price by default) is replaced by the fair price. Adjustable or off.
- Addons are told when Midas prices change, so MasterCraft and others refresh without waiting.
- Settings page (Settings > AddOns > Pactolus) with a Callers page: choose price source and price type per addon.
- `/pactolus status`, `/pactolus item <id or link>` (compare Auctionator and Midas), `/pactolus misses` (items Midas had no price for), `/pactolus on|off`, `/pactolus welcome [on|off]`.
- One-line status message at login (can be turned off).
- Listed under Auctions in the in-game AddOns list, with its own metallic gold coin and river icon.

### Known limits
- Disenchant, vendor, shopping-list and search lookups are not changed; Midas has no equivalent.
- Price lines that Auctionator draws itself (for example in OneForAll's tooltip) still show Auctionator's numbers.
- MasterCraft keeps its own per-version price for random-suffix gear it has seen at the auction house.
- Made for WoW Forever (interface 16001).

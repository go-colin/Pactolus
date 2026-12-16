-- Pactolus: the addons known to ask for prices that need no rule of their own. They behave exactly like a newly
-- detected addon; registering them only lists them in the settings before their first request.
-- Baganator has no entry: it reads prices through Syndicator.
local addonName, ns = ...
local Register = ns.CallerModules.Register

Register({ id = "Mastercraft" })
Register({ id = "Syndicator" })
Register({ id = "OneForAll" })
-- these two read Midas themselves: they are listed only if they ask Auctionator's API after all
Register({ id = "Jettison", nativeMidas = true })
Register({ id = "ItemTree", nativeMidas = true })

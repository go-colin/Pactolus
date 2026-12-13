-- Pactolus: Standalone. Without Auctionator installed, publishes an empty Auctionator.API.v1 so addons that
-- need to "see" Auctionator before they offer its prices (MasterCraft, OneForAll, Syndicator ...) still switch
-- those options on. The stub knows no prices of its own: every answer comes from Midas through the wrappers in
-- Wrapper.lua, and anything Midas cannot answer is nil, which is what Auctionator says for an unknown item.
-- Nothing is created when any Auctionator is present, and the setting can switch this off (needs /reload).
local addonName, ns = ...

ns.standalone = false

local function noAnswer() return nil end
local function notExact() return false end

function ns.InstallStandalone()
    if ns.standalone then return true end
    local db = ns.db
    if not db or not db.standalone then return false end
    if rawget(_G, "Auctionator") ~= nil then return false end

    local v1 = {
        GetAuctionPriceByItemID = noAnswer,
        GetAuctionPriceByItemLink = noAnswer,
        GetAuctionAgeByItemID = noAnswer,
        GetAuctionAgeByItemLink = noAnswer,
        IsAuctionDataExactByItemID = notExact,
        IsAuctionDataExactByItemLink = notExact,
        -- the wrapper keeps the callback and calls it when Midas has new prices
        RegisterForDBUpdate = function() end,
    }
    _G.Auctionator = { API = { v1 = v1 }, PactolusStandalone = true }
    ns.standalone = true
    ns.InstallWrappers()
    return true
end

ns.On("ADDON_LOADED", function(name)
    if name == addonName then
        ns.InstallStandalone()
    elseif name == "Auctionator" and ns.standalone then
        -- the real one loaded after us and replaced our table: wrap its functions instead
        local A = rawget(_G, "Auctionator")
        if type(A) ~= "table" or not A.PactolusStandalone then
            ns.standalone = false
            ns.Reinstall()
        end
    end
end)

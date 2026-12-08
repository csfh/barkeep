-- Paging: the main action bar stays on its own page; the player cannot turn it to another.
--
-- The game lets the player turn the main bar through six pages: with the arrows beside it (MainActionBar's
-- ActionBarPageNumber: the page number and its up and down buttons) and with eight key bindings (ACTIONPAGE1 to 6,
-- NEXTACTIONPAGE, PREVIOUSACTIONPAGE: by default Shift-1 to Shift-6 and Shift with the mouse wheel). Barkeep:
--
--   * hides the arrows, and hides them again whenever anything shows them (Edit Mode's Hide Bar Scrolling setting
--     turned off, say): a hook on their OnShow. The page number is outside the bar's layout, so nothing moves.
--   * blocks every key bound to those eight with a blank override binding, as the game's own gamepad code blocks a
--     key (SetOverrideBinding(owner, false, key, "")). The player's bindings are not changed: Barkeep owns only its
--     overrides, on its own frame, and drops them all when it applies them again. Again whenever the bindings change
--     (UPDATE_BINDINGS); override bindings cannot be changed in combat, so that waits for combat to end.
--   * turns the bar back to page 1 at login if it was left on another (out of combat).
--
-- Not blocked: the game's own swaps of the main bar (stances, forms, stealth, a vehicle, possession), and macros
-- that change the page.

local _, Barkeep = ...
Barkeep = Barkeep or {} -- (the tests load this file alone)

Barkeep.PAGING = { "ACTIONPAGE1", "ACTIONPAGE2", "ACTIONPAGE3", "ACTIONPAGE4", "ACTIONPAGE5", "ACTIONPAGE6",
    "NEXTACTIONPAGE", "PREVIOUSACTIONPAGE" }

-- The keys bound to the paging commands, sorted, and as one string to compare. (GetBindingKey reads the player's
-- bindings, not override bindings: bar addons clear and set overrides on every UPDATE_BINDINGS and read the keys this
-- way. Were it to count Barkeep's blanks, the guard in Block would see a change on every UPDATE_BINDINGS and apply
-- again; it would still end, as override changes do not raise that event.)
local function PagingKeys()
    local keys, seen = {}, {}
    for _, command in ipairs(Barkeep.PAGING) do
        for _, key in ipairs({ GetBindingKey(command) }) do
            if type(key) == "string" and not seen[key] then
                seen[key] = true
                keys[#keys + 1] = key
            end
        end
    end
    table.sort(keys)
    return keys, table.concat(keys, " ")
end

local owner = CreateFrame("Frame")
local applied -- the keys last blocked, as one string; nil before the first time
local applying, pending, pageWaiting = false, false, false

-- Block the keys bound to paging (out of combat; otherwise once combat ends).
local function Block()
    if applying then
        return
    end
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false
    local _, now = PagingKeys()
    if now == applied then
        return -- (setting an override can raise UPDATE_BINDINGS: nothing has changed)
    end
    applying = true
    ClearOverrideBindings(owner)
    local keys, joined = PagingKeys()
    for _, key in ipairs(keys) do SetOverrideBinding(owner, false, key, "") end
    applied = joined
    applying = false
end
Barkeep.BlockPaging = Block

-- The arrows beside the main bar: hidden, and hidden again when shown.
local pager = type(MainActionBar) == "table" and MainActionBar.ActionBarPageNumber
if type(pager) == "table" and pager.HookScript then
    pager:HookScript("OnShow", pager.Hide)
    pager:Hide()
end

-- The bar back on page 1, if it was left on another (after combat, at a login in combat: the arrows and keys are gone,
-- so the player could not turn it back).
local function FirstPage()
    if type(C_ActionBar) ~= "table" then
        return
    end
    if InCombatLockdown() then
        pageWaiting = true
        return
    end
    pageWaiting = false
    local page = tonumber(C_ActionBar.GetActionBarPage and C_ActionBar.GetActionBarPage())
    if page and page ~= 1 then C_ActionBar.SetActionBarPage(1) end
end

owner:RegisterEvent("PLAYER_LOGIN")
owner:RegisterEvent("UPDATE_BINDINGS")
owner:RegisterEvent("PLAYER_REGEN_ENABLED")
owner:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        FirstPage()
        Block()
    elseif event == "UPDATE_BINDINGS" then
        Block()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pageWaiting then FirstPage() end
        if pending then Block() end
    end
end)

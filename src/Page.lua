-- Page: Barkeep's page in the game's Settings, and its line in the Addon Compartment. Barkeep has nothing to set:
-- the page says what it changes.

-- A page in the game's Settings (Options > AddOns), drawn like the game's own: the title, the divider under it, then
-- short sections, each a gold heading over white text.
local page = CreateFrame("Frame")
page:Hide()

local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
title:SetPoint("TOPLEFT", 7, -22)
title:SetText("Barkeep")

local divider = page:CreateTexture(nil, "ARTWORK")
divider:SetAtlas("Options_HorizontalDivider", true)
divider:SetPoint("TOP", 0, -50)

local last -- the lowest line so far

-- A line under the last (or under the divider), as wide as the page. `template` is one of the game's font objects.
local function Line(template, text, gap)
    local line = page:CreateFontString(nil, "ARTWORK", template)
    line:SetJustifyH("LEFT")
    if last then
        line:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -(gap or 4))
    else
        line:SetPoint("TOPLEFT", 7, -70)
    end
    line:SetPoint("RIGHT", page, "RIGHT", -24, 0)
    line:SetText(text)
    last = line
    return line
end

Line("GameFontHighlight",
    "Barkeep changes how the key bindings and cooldown numbers on the action bars look, and keeps the main " ..
    "action bar on its own page. There is nothing to set.")
Line("GameFontNormal", "Key bindings", 18)
Line("GameFontHighlight", "Written short: each modifier as one capital against the key, in the game's order (Alt, " ..
    "Ctrl, Shift), and the space bar as _. Shift-1 is S1, Ctrl-1 C1, Alt-1 A1, Ctrl-Alt-Q ACQ and Shift-Space S_. " ..
    "Gamepad bindings, and buttons with no binding, are left as the game shows them.", 6)
Line("GameFontNormal", "Cooldowns", 18)
Line("GameFontHighlight", "The countdown numbers on the buttons, in the same font as the bindings, at the game's " ..
    "size. They show when the game shows them (Options > Action Bars).", 6)
Line("GameFontNormal", "Main bar page", 18)
Line("GameFontHighlight", "The main action bar stays on page 1: the page arrows beside it are hidden, and the keys " ..
    "that turn it (Shift-1 to Shift-6 and Shift with the mouse wheel, by default) do nothing. Your bindings are " ..
    "not changed. The game still swaps the bar for stances, forms, stealth and vehicles.", 6)
Line("GameFontNormal", "Where", 18)
Line("GameFontHighlight", "The main action bar, the other action bars and the pet bar.", 6)
Line("GameFontNormal", "Text", 18)
Line("GameFontHighlight", "Fira Sans Bold (from Swatch), outlined, with a shadow.", 6)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(page, "Barkeep")
    Settings.RegisterAddOnCategory(category)
end

--------------------------------------------------------------------------------
-- The line in the game's Addon Compartment (the TOC names these three): a click opens this page, hovering says what
-- the addon does (its Notes).
--------------------------------------------------------------------------------

-- The game will not open its Settings for an addon in combat (ShowUIPanel refuses and says an addon was blocked), so a
-- click in combat opens the page once combat ends.
local combatWait
local function openWhenFree(id)
    if not (InCombatLockdown and InCombatLockdown() == true) then return Settings.OpenToCategory(id) end
    if not combatWait then
        combatWait = CreateFrame("Frame")
        combatWait:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            if self.id then Settings.OpenToCategory(self.id) end
        end)
    end
    combatWait.id = id
    combatWait:RegisterEvent("PLAYER_REGEN_ENABLED")
    print("|cff55ff55Barkeep|r settings open when combat ends")
end

function Barkeep_OnAddonCompartmentClick()
    if category then openWhenFree(category:GetID()) end
end

function Barkeep_OnAddonCompartmentEnter(addonName, button)
    local meta = C_AddOns and C_AddOns.GetAddOnMetadata
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(meta and meta(addonName, "Title") or addonName)
    local notes = meta and meta(addonName, "Notes")
    if notes then GameTooltip:AddLine(notes, 1, 1, 1, true) end
    GameTooltip:Show()
end

function Barkeep_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

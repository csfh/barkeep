-- Luacheck settings for Barkeep: from the addon's root, `luacheck .`.
std = "lua51"
max_line_length = 120

read_globals = {
    "Swatch", "hooksecurefunc", "GetBindingText", "GetBindingKey", "IsBindingForGamePad",
    "ActionBarButtonEventsFrame", "NUM_PET_ACTION_SLOTS",
    "CreateFrame", "Settings", "C_AddOns", "GameTooltip",
    "MainActionBar", "C_ActionBar", "InCombatLockdown", "ClearOverrideBindings", "SetOverrideBinding",
}
globals = { "Barkeep_OnAddonCompartmentClick", "Barkeep_OnAddonCompartmentEnter", "Barkeep_OnAddonCompartmentLeave" }

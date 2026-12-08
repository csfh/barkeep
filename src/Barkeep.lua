-- Barkeep: the key bindings on the action bars, written short and in Fira Sans Bold, and the cooldown numbers in the
-- same font.
--
-- Text: the game writes a button's binding abbreviated (GetBindingText(key, 1): "s-1", "c-1", "a-1"). Barkeep writes
-- it again from the key itself: each modifier as one capital (SHIFT S, CTRL C, ALT A, META M), straight against the
-- key, in the game's order (ALT, CTRL, SHIFT, META), and the space bar as "_". So SHIFT-1 is "S1", Ctrl-Alt-Q
-- (ALT-CTRL-Q) is "ACQ" and SHIFT-SPACE is "S_". The key's own name
-- stays the game's abbreviation (mouse button 3 is still the game's "M3", and so on). A gamepad binding, and a button
-- with no binding (the game's range dot), are left as the game has them.
--
-- Where: after the game writes the text (a hook on each button's UpdateHotkeys; the pet bar's SetHotkeys), on every
-- button the game lists in ActionBarButtonEventsFrame.frames (the main and multi bars), and on the pet bar. Only the
-- text and the font are touched: no game function or value is replaced, so nothing is tainted.
--
-- Cooldowns: the countdown numbers of each button's cooldown (and its charge cooldown) in the same font, at the
-- game's size. Barkeep sets the countdown's font string (GetCountdownFontString) itself rather than calling
-- Cooldown:SetCountdownFont, which takes a font object by name and is marked AllowedWhenUntainted. It does so at load,
-- and again whenever a cooldown starts (a hook on the cooldown's SetCooldown), in case the game put its own back.
-- SetCooldown runs on every global cooldown, so a font already right is left alone. A countdown the game has not
-- given a font yet is left until it has.
--
-- Font: Swatch.Style: Fira Sans Bold at the game's size, outlined, with a black shadow. Where the client does not
-- know the font's file yet (Swatch added without a restart), the game's font stays, outlined.

local _, Barkeep = ...
Barkeep = Barkeep or {} -- (the tests load this file alone)

local MODIFIERS = { SHIFT = "S", CTRL = "C", ALT = "A", META = "M" }

-- Pure: a binding written short. `key` as the game gives it ("SHIFT-SPACE"); `name(k)` the game's short name for the
-- key without its modifiers. nil for no key.
function Barkeep.Short(key, name)
    if type(key) ~= "string" or key == "" then
        return nil
    end
    local mods, rest = "", key
    while true do
        local mod, after = rest:match("^(%u+)%-(.+)$")
        if not (mod and MODIFIERS[mod]) then break end
        mods, rest = mods .. MODIFIERS[mod], after
    end
    return mods .. (rest == "SPACE" and "_" or name(rest))
end

local done = {} -- the buttons and cooldowns hooked already

local gameSize = {} -- [countdown font string] = the game's size for it, as first seen

-- A cooldown's countdown numbers in Barkeep's font.
local function StyleCountdown(cooldown)
    local text = cooldown.GetCountdownFontString and cooldown:GetCountdownFontString()
    if not text then
        return
    end
    local font, size = text:GetFont()
    if not font then
        return
    end
    gameSize[text] = gameSize[text] or size
    Swatch.Style(text, gameSize[text])
end

local function HookCooldown(cooldown)
    if type(cooldown) ~= "table" or done[cooldown] or not cooldown.SetCooldown then
        return
    end
    done[cooldown] = true
    hooksecurefunc(cooldown, "SetCooldown", StyleCountdown)
    StyleCountdown(cooldown)
end

local function ShortName(k)
    return GetBindingText(k, 1)
end

-- After the game wrote a button's binding: Barkeep's text and font.
local function Relabel(button, key)
    local hotkey = button.HotKey
    if not hotkey then
        return
    end
    Swatch.Style(hotkey)
    if not key or (IsBindingForGamePad and IsBindingForGamePad(key)) then
        return
    end
    local text = Barkeep.Short(key, ShortName)
    if text then
        hotkey:SetText(text)
    end
end

-- The key bound to an action button, found as the game finds it (ActionBarActionButtonMixin:UpdateHotkeys).
local function ActionKey(button)
    local key = button.bindingAction and GetBindingKey(button.bindingAction)
    if not key and button.GetName and button:GetName() then
        key = GetBindingKey("CLICK " .. button:GetName() .. ":LeftButton")
    end
    return key
end

local function Hook(button, method, keyOf)
    if done[button] or type(button) ~= "table" or not button[method] or not button.HotKey then
        return
    end
    done[button] = true
    hooksecurefunc(button, method, function(self) Relabel(self, keyOf(self)) end)
    HookCooldown(button.cooldown)
    HookCooldown(button.chargeCooldown)
    Relabel(button, keyOf(button)) -- (the game wrote it before Barkeep loaded)
end

local function HookAction(button)
    Hook(button, "UpdateHotkeys", ActionKey)
end

local events = ActionBarButtonEventsFrame
if events then
    for _, button in ipairs(events.frames or {}) do HookAction(button) end
    if events.RegisterFrame then hooksecurefunc(events, "RegisterFrame", function(_, button) HookAction(button) end) end
end

local function PetKey(button)
    return GetBindingKey("BONUSACTIONBUTTON" .. button:GetID())
end
for i = 1, tonumber(NUM_PET_ACTION_SLOTS) or 10 do
    local button = _G["PetActionButton" .. i]
    if button then Hook(button, "SetHotkeys", PetKey) end
end

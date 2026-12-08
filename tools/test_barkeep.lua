-- Barkeep against a stub of the game's action and pet buttons: the bindings written short, in Fira Sans Bold.
--   lua5.1 tools/test_barkeep.lua

local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local passed, failed = 0, 0
local function check(ok, what)
    if ok then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end
end
local function is(got, want, what)
    check(got == want, ("%s: got %s, wanted %s"):format(what, tostring(got), tostring(want)))
end

local FIRA = "Interface\\AddOns\\Swatch\\Media\\Fonts\\FiraSans-Bold.ttf"

-- the game's short names for keys without modifiers, and its abbreviated text with them (GetBindingText(key, 1))
local NAMES = { BUTTON3 = "M3", MOUSEWHEELUP = "MwU", NUMPAD1 = "N1", ["-"] = "-" }
local function gameText(key)
    if not key then return "" end
    return (key:gsub("SHIFT%-", "s-"):gsub("CTRL%-", "c-"):gsub("ALT%-", "a-"):gsub("SPACE", "Spc")
        :gsub("[%w]+$", function(k) return NAMES[k] or k end))
end

local bindings = {} -- binding action -> key
local function NewHotKey()
    local t = { text = "", font = "Fonts\\ARIALN.TTF", size = 12, flags = "", shadow = { 0, 0, 0, 0 } }
    function t:GetFont() return self.font, self.size, self.flags end
    function t:SetFont(f, s, fl)
        self.font, self.size, self.flags = f, s, fl
        self.sets = (self.sets or 0) + 1
    end
    function t:SetShadowColor(...) self.shadow = { ... } end
    function t:SetShadowOffset(x, y) self.offset = { x, y } end
    function t:GetShadowOffset() if self.offset then return self.offset[1], self.offset[2] end return 0, 0 end
    function t:SetText(s) self.text = s end
    return t
end
-- a cooldown: its countdown font string, which the game gives a font (or not yet: `bare`); SetCooldown starts one
local function NewCooldown(bare, resets)
    local c = { text = NewHotKey(), starts = 0 }
    c.text.size = 18
    if bare then c.text.font = nil end
    function c:GetCountdownFontString() return self.text end
    function c:SetCooldown()
        self.starts = self.starts + 1
        if resets then self.text.font, self.text.size, self.text.flags = "Fonts\\FRIZQT__.TTF", 18, "OUTLINE" end
    end
    return c
end
-- an action button: UpdateHotkeys writes the game's abbreviated text (ActionButton.lua: ActionBarActionButtonMixin)
local function NewActionButton(name, id)
    local b = { HotKey = NewHotKey(), id = id, name = name, cooldown = NewCooldown(id == 6, id == 2) }
    if id == 1 then b.chargeCooldown = NewCooldown() end
    function b:GetName() return self.name end
    function b:UpdateHotkeys()
        self.bindingAction = "ACTIONBUTTON" .. self.id
        local key = bindings[self.bindingAction] or bindings["CLICK " .. self.name .. ":LeftButton"]
        local text = gameText(key)
        self.HotKey:SetText(text == "" and "*" or text) -- (RANGE_INDICATOR)
    end
    b:UpdateHotkeys()
    return b
end
local function NewPetButton(id)
    local b = { HotKey = NewHotKey(), id = id, cooldown = NewCooldown() }
    function b:GetID() return self.id end
    function b:SetHotkeys()
        local text = gameText(bindings["BONUSACTIONBUTTON" .. self.id])
        self.HotKey:SetText(text == "" and "*" or text)
    end
    b:SetHotkeys()
    return b
end

local function boot(withFont)
    for k in pairs(bindings) do bindings[k] = nil end
    bindings.ACTIONBUTTON1 = "SHIFT-1"
    bindings.ACTIONBUTTON2 = "CTRL-1"
    bindings.ACTIONBUTTON3 = "ALT-1"
    bindings.ACTIONBUTTON4 = "SHIFT-SPACE"
    bindings.ACTIONBUTTON5 = "PADLSHOULDER"
    bindings.BONUSACTIONBUTTON1 = "CTRL-2"
    local buttons = {}
    for i = 1, 6 do buttons[i] = NewActionButton("ActionButton" .. i, i) end
    local registered = { frames = { buttons[1], buttons[2], buttons[3], buttons[4], buttons[5], buttons[6] } }
    function registered:RegisterFrame(f) table.insert(self.frames, f) end
    local pet = NewPetButton(1)
    local env = setmetatable({
        GetBindingKey = function(action) return bindings[action] end,
        GetBindingText = function(k) return NAMES[k] or k end,
        IsBindingForGamePad = function(k) return k:find("^PAD") ~= nil end,
        ActionBarButtonEventsFrame = registered,
        PetActionButton1 = pet,
        NUM_PET_ACTION_SLOTS = 10,
        hooksecurefunc = function(t, name, post)
            local orig = t[name]
            t[name] = function(...) orig(...); post(...) end
        end,
        LibStub = function()
            local function fetch(_, kind, n)
                return withFont and kind == "font" and n == "Fira Sans Bold" and FIRA or nil
            end
            return {
                MediaType = { FONT = "font" }, LOCALE_BIT_western = 1, LOCALE_BIT_ruRU = 2,
                Register = function() end, Fetch = fetch,
            }
        end,
    }, { __index = _G })
    env._G = env
    -- Swatch first (Barkeep depends on it), then Barkeep
    local swatch = assert(loadfile(here .. "/../../swatch/src/Swatch.lua"))
    setfenv(swatch, env)
    swatch("Swatch", {})
    local chunk = assert(loadfile(here .. "/../src/Barkeep.lua"))
    setfenv(chunk, env)
    local ns = {}
    chunk("Barkeep", ns)
    return ns, buttons, pet, registered
end

local B, buttons, pet, registered = boot(true)
local name = function(k) return NAMES[k] or k end

-- the short form
is(B.Short("SHIFT-1", name), "S1", "Shift: S")
is(B.Short("CTRL-1", name), "C1", "Ctrl: C")
is(B.Short("ALT-1", name), "A1", "Alt: A")
is(B.Short("SHIFT-SPACE", name), "S_", "Shift-Space: S_")
is(B.Short("SPACE", name), "_", "Space alone: _")
is(B.Short("ALT-CTRL-Q", name), "ACQ", "Ctrl-Alt-Q, as the game writes it (ALT-CTRL-Q): ACQ")
is(B.Short("ALT-CTRL-SHIFT-F", name), "ACSF", "three")
is(B.Short("META-1", name), "M1", "Meta (Command on a Mac): M")
is(B.Short("SHIFT-BUTTON3", name), "SM3", "the key's own name stays the game's short one")
is(B.Short("NUMPAD1", name), "N1", "no modifier: the game's short name")
is(B.Short("SHIFT--", name), "S-", "the minus key")
is(B.Short("-", name), "-", "... alone")
is(B.Short(nil, name), nil, "no key: nil")
is(B.Short("", name), nil, "... or empty")

-- the buttons, as the game left them before Barkeep loaded
is(buttons[1].HotKey.text, "S1", "Shift-1 on the bar: S1")
is(buttons[2].HotKey.text, "C1", "Ctrl-1: C1")
is(buttons[3].HotKey.text, "A1", "Alt-1: A1")
is(buttons[4].HotKey.text, "S_", "Shift-Space: S_")
is(buttons[5].HotKey.text, "PADLSHOULDER", "a gamepad binding is left as the game wrote it")
is(buttons[6].HotKey.text, "*", "no binding: the game's range dot is left")
is(pet.HotKey.text, "C2", "the pet bar too")

-- the font
local hk = buttons[1].HotKey
is(hk.font, FIRA, "Fira Sans Bold")
is(hk.size, 12, "... at the game's size")
is(hk.flags, "OUTLINE", "... outlined")
is(hk.shadow[4], 1, "... with a black shadow")
check(hk.offset[1] == 1 and hk.offset[2] == -1, "... down and right")
is(buttons[6].HotKey.font, FIRA, "a button with no binding gets the font too")

-- the cooldown numbers
local cd = buttons[1].cooldown.text
is(cd.font, FIRA, "cooldown numbers in Fira Sans Bold")
is(cd.size, 18, "... at the game's size")
is(cd.flags, "OUTLINE", "... outlined")
check(cd.shadow[4] == 1 and cd.offset[2] == -1, "... with the shadow")
is(buttons[1].chargeCooldown.text.font, FIRA, "the charge cooldown's numbers too")
is(pet.cooldown.text.font, FIRA, "the pet bar's too")
buttons[1].cooldown:SetCooldown(1, 2)
is(buttons[1].cooldown.starts, 1, "the game's SetCooldown still runs")
local sets = cd.sets
buttons[1].cooldown:SetCooldown(1, 2)
is(cd.sets, sets, "a new cooldown with the font already right: no SetFont (it runs every global cooldown)")
local hsets = buttons[1].HotKey.sets
buttons[1]:UpdateHotkeys()
is(buttons[1].HotKey.sets, hsets, "... nor on the hotkey")
local reset = buttons[2].cooldown
local rsets = reset.text.sets or 0
reset:SetCooldown(1, 2)
is(reset.text.sets, rsets + 1, "the game put its font back: one SetFont")
is(reset.text.font, FIRA, "the game putting its font back on a new cooldown: Barkeep's again")
is(reset.text.size, 18, "... still the game's size")
local bare = buttons[6].cooldown.text
is(bare.font, nil, "a countdown with no font yet is left")
bare.font, bare.size = "Fonts\\FRIZQT__.TTF", 16
buttons[6].cooldown:SetCooldown(1, 2)
check(bare.font == FIRA and bare.size == 16, "... until it has one, then at its size")

-- the game writes again (bindings changed): Barkeep after it
bindings.ACTIONBUTTON1 = "CTRL-SHIFT-E"
buttons[1]:UpdateHotkeys()
is(buttons[1].HotKey.text, "CSE", "a changed binding is written short again")
bindings.BONUSACTIONBUTTON1 = "ALT-SPACE"
pet:SetHotkeys()
is(pet.HotKey.text, "A_", "... on the pet bar too")

-- a button registered later
local late = NewActionButton("MultiBar5Button1", 7)
bindings.ACTIONBUTTON7 = "SHIFT-7"
registered:RegisterFrame(late)
is(late.HotKey.text, "S7", "a button the game registers later")

-- without Swatch's font known
local _, b2 = boot(false)
is(b2[1].HotKey.font, "Fonts\\ARIALN.TTF", "font file not known yet: the game's font stays")
is(b2[1].HotKey.flags, "OUTLINE", "... outlined")
is(b2[1].HotKey.text, "S1", "... and the text is short all the same")

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)

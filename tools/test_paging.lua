-- Barkeep's Paging.lua against a stub game: the main bar's page arrows hidden, the paging keys blocked with blank
-- override bindings, the bar back on page 1.
--   lua5.1 tools/test_paging.lua

local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local passed, failed = 0, 0
local function check(ok, what)
    if ok then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end
end
local function is(got, want, what)
    check(got == want, ("%s: got %s, wanted %s"):format(what, tostring(got), tostring(want)))
end

local function boot(opts)
    opts = opts or {}
    local game = {
        bindings = { -- command -> its keys, as the player bound them
            ACTIONPAGE1 = { "SHIFT-1" }, ACTIONPAGE2 = { "SHIFT-2" },
            NEXTACTIONPAGE = { "SHIFT-MOUSEWHEELDOWN" }, PREVIOUSACTIONPAGE = { "SHIFT-MOUSEWHEELUP", "CTRL-9" },
            ACTIONBUTTON1 = { "1" },
        },
        overrides = {}, -- owner -> { key = action }
        combat = opts.combat or false,
        page = opts.page or 1,
        sets = 0, clears = 0, depth = 0, maxDepth = 0,
        frames = {},
    }
    local frame -- Barkeep's frame (the only one Paging.lua makes)
    -- an event, as the game delivers it: to every frame registered for it (RegisterEvent, or RegisterUnitEvent for that
    -- unit), in the order the frames were made, through its OnEvent script; to no other frame
    function game.fire(event, ...)
        local unit = ...
        local listening = {}
        for _, f in ipairs(game.frames) do listening[#listening + 1] = f end
        for _, f in ipairs(listening) do
            local on = f.events[event]
            if on and (on == true or on[unit]) and f.onEvent then f.onEvent(f, event, ...) end
        end
    end
    local function updateBindings() -- the game raises it as the bindings change (here: at once, inside the call)
        game.depth = game.depth + 1
        game.maxDepth = math.max(game.maxDepth, game.depth)
        if game.depth < 50 then game.fire("UPDATE_BINDINGS") end
        game.depth = game.depth - 1
    end
    game.updateBindings = updateBindings
    local pager = { shown = true, hooks = {} }
    function pager:Hide() self.shown = false end
    function pager:Show()
        self.shown = true
        for _, f in ipairs(self.hooks) do f(self) end
    end
    function pager:HookScript(name, f) if name == "OnShow" then table.insert(self.hooks, f) end end
    game.pager = pager

    local env = setmetatable({
        GetBindingKey = function(command) return unpack(game.bindings[command] or {}) end,
        ClearOverrideBindings = function(owner)
            assert(not game.combat, "ClearOverrideBindings in combat")
            game.clears = game.clears + 1
            game.overrides[owner] = nil
            updateBindings()
        end,
        SetOverrideBinding = function(owner, priority, key, action)
            assert(not game.combat, "SetOverrideBinding in combat")
            assert(priority == false, "not a priority override")
            game.sets = game.sets + 1
            game.overrides[owner] = game.overrides[owner] or {}
            game.overrides[owner][key] = action
            updateBindings()
        end,
        InCombatLockdown = function() return game.combat end,
        CreateFrame = function()
            local f = { events = {} } -- events[event] = true, or the units a RegisterUnitEvent named
            function f:RegisterEvent(e) self.events[e] = true end
            function f:RegisterUnitEvent(e, ...)
                local units = {}
                for i = 1, select("#", ...) do units[(select(i, ...))] = true end
                self.events[e] = units
            end
            function f:UnregisterEvent(e) self.events[e] = nil end
            function f:UnregisterAllEvents() self.events = {} end
            function f:SetScript(name, fn) if name == "OnEvent" then self.onEvent = fn end end
            frame = f
            game.frames[#game.frames + 1] = f
            return f
        end,
        MainActionBar = (not opts.noBar) and { ActionBarPageNumber = pager } or nil,
        C_ActionBar = {
            GetActionBarPage = function() return game.page end,
            SetActionBarPage = function(p) assert(not game.combat, "page in combat"); game.page = p end,
        },
    }, { __index = _G })
    env._G = env
    local chunk = assert(loadfile(here .. "/../src/Paging.lua"))
    setfenv(chunk, env)
    local ns = {}
    chunk("Barkeep", ns)
    game.frame = frame
    game.blocked = function()
        local o = game.overrides[frame] or {}
        local keys = {}
        for k, v in pairs(o) do keys[#keys + 1] = k .. "=" .. ('"' .. v .. '"') end
        table.sort(keys)
        return table.concat(keys, " ")
    end
    return game, ns
end

do -- at login
    local game = boot({ page = 3 })
    is(game.pager.shown, false, "the page arrows are hidden at load")
    game.pager:Show()
    is(game.pager.shown, false, "... and again when shown (Edit Mode's Hide Bar Scrolling turned off)")
    local ev = game.frame.events
    check(ev.PLAYER_LOGIN and ev.UPDATE_BINDINGS and ev.PLAYER_REGEN_ENABLED,
        "it listens for login, binding changes and the end of combat")
    is(next(game.overrides), nil, "nothing is blocked before login")
    game.fire("PLAYER_LOGIN")
    is(game.page, 1, "a bar left on page 3 is turned back to page 1")
    is(game.blocked(), 'CTRL-9="" SHIFT-1="" SHIFT-2="" SHIFT-MOUSEWHEELDOWN="" SHIFT-MOUSEWHEELUP=""',
        "every key bound to paging is blocked with a blank override, and nothing else")
    check(game.maxDepth < 50, "the UPDATE_BINDINGS its own overrides raise do not loop (depth " .. game.maxDepth .. ")")
    is(game.sets, 5, "each key set once")
    is(game.bindings.ACTIONPAGE1[1], "SHIFT-1", "the player's own bindings are not changed")
    local sets, clears = game.sets, game.clears
    game.fire("UPDATE_BINDINGS")
    check(game.sets == sets and game.clears == clears, "a binding change that does not touch paging: nothing done")
end

do -- the player rebinds
    local game = boot()
    game.fire("PLAYER_LOGIN")
    game.bindings.NEXTACTIONPAGE = {}
    game.bindings.ACTIONBUTTON2 = { "SHIFT-MOUSEWHEELDOWN" }
    game.updateBindings()
    is(game.blocked(), 'CTRL-9="" SHIFT-1="" SHIFT-2="" SHIFT-MOUSEWHEELUP=""',
        "a key bound away from paging is no longer blocked")
    game.bindings.ACTIONPAGE6 = { "ALT-6" }
    game.updateBindings()
    check(game.blocked():find('ALT-6=""', 1, true), "a key newly bound to paging is blocked")
end

do -- in combat
    local game = boot({ combat = true, page = 2 })
    game.fire("PLAYER_LOGIN") -- (a /reload in combat)
    is(game.page, 2, "no page change in combat")
    is(next(game.overrides), nil, "no override change in combat")
    game.fire("UPDATE_BINDINGS")
    is(next(game.overrides), nil, "... not even when the bindings change")
    game.combat = false
    game.fire("PLAYER_REGEN_ENABLED")
    is(game.page, 1, "the bar is turned back to page 1 once combat ends")
    check(game.blocked():find('SHIFT-1=""', 1, true), "the keys are blocked once combat ends")
    local sets = game.sets
    game.fire("PLAYER_REGEN_ENABLED")
    is(game.sets, sets, "a later end of combat with nothing waiting: nothing done")
end

do -- no main bar (another client): nothing breaks
    local game = boot({ noBar = true })
    is(game.pager.shown, true, "no MainActionBar: nothing is hidden")
    is(#game.pager.hooks, 0, "... or hooked")
    game.fire("PLAYER_LOGIN")
    check(game.blocked():find('SHIFT-1=""', 1, true), "the keys are still blocked")
end

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)

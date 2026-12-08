# Barkeep

A World of Warcraft addon for the Forever client (Interface 16001). It writes the key bindings on the action bars
short: each modifier as one capital against the key (Shift-1 `S1`, Ctrl-1 `C1`, Alt-1 `A1`, Ctrl-Alt-Q `ACQ`, as the game orders them: Alt, Ctrl, Shift) and the
space bar as `_` (Shift-Space `S_`), in Fira Sans Bold, outlined, with a shadow. It covers the main and multi action
bars and the pet bar. The cooldown numbers on those buttons are in the same font, at the game's size. It needs Swatch, which provides the font.

It also keeps the main action bar on its own page: the page arrows beside it are hidden, and the keys bound to turning
its page (Shift-1 to Shift-6 and Shift with the mouse wheel by default) are blocked with override bindings, so your
bindings stay as they are. The game's own swaps of the bar (stances, forms, stealth, vehicles) still happen.

Its line in the game's Addon Compartment opens a page in the game's Settings (Options > AddOns > Barkeep) that
says what it changes; there is nothing to set.

## Tests

Offline, from the repository root: `lua5.1 tools/test_barkeep.lua` and `lua5.1 tools/test_paging.lua`. Lint: `luacheck .`.

## Install

Put `src/` in the game's `Interface/AddOns/` folder under the name `Barkeep` (or run `../link.sh barkeep`), then
restart the game.

## License

MIT. See [LICENSE](LICENSE). Copyright (c) 2026 Christoffer Hallas.

If you send a pull request or other contribution, you agree to the [CLA](CLA.md).

# Ghost Map Combat Hide

A small WildStar add-on. The Ghost Map goes away when you enter combat and comes back 2 seconds after the fight.

- Opening the big map, also from a quest, turns the Ghost Map off. This add-on brings it back when you close the big map.
- To turn the Ghost Map off, use its key.
- If the Ghost Map was off, it stays off.
- If you switch it yourself during a fight, it stays the way you put it.
- `/ghostmap` turns the add-on off or on. It remembers your choice.

## Install

1. Download [GhostMapCombatHide-addon.zip](https://github.com/Visner-org/wildstar-ghost-map/releases/latest/download/GhostMapCombatHide-addon.zip)
   and unpack its `GhostMapCombatHide` folder into the game's `Addons` folder, so you get `Addons\GhostMapCombatHide\toc.xml`.
   - Windows: `%APPDATA%\NCSOFT\WildStar\Addons` (paste that in Explorer's address bar; make the folder if it isn't there).
   - Mac and Linux: the same folder inside the Wine prefix or bottle the game runs in, under
     `drive_c/users/<name>/AppData/Roaming/NCSOFT/WildStar/Addons`.
2. If the game is open, type `/reloadui`. Otherwise, start it.

## Good to know

- It works with the game's own map. Add-ons that replace that map may not work with it.
- It's new, and has only been tried on the Bezgelor server. Something wrong?
  [Open an issue](https://github.com/Visner-org/wildstar-ghost-map/issues).

## License

GPL-3.0-or-later, see [LICENSE](LICENSE). A fan project: WildStar belongs to NCSOFT, which has nothing to do with this.

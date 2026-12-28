-- luajit tests/test.lua: drives the real add-on with a stand-in for the game
local addon, handlers, running, printed = nil, {}, false, ""
local ghost, bigMap, fighting, loading, button = true, false, false, false, true
require = function() end
Print = function(s) printed = s end
local map = { SetGhostWindow = function(_, b) ghost = b end, IsShowingGhostWindow = function() return ghost end }
local zoneMap = { wndZoneMap = map, wndMain = { IsVisible = function() return bigMap end } }
Apollo = {
    RegisterAddon = function(a) addon = a end, RegisterSlashCommand = function() end,
    RegisterEventHandler = function(e, f) handlers[e] = f end,
    GetAddon = function(n) return n == "ZoneMap" and zoneMap or nil end,
}
function Event_FireGenericEvent(e, v)
    if e == "MapGhostMode" then button = v end
    if handlers[e] then addon[handlers[e]](addon, v) end
end
ApolloTimer = { Create = function() return { Start = function() running = true end, Stop = function() running = false end } end }
local me = { IsThePlayer = function() return true end, IsInCombat = function() return fighting end }
local other = { IsThePlayer = function() return false end }
GameLib = { GetPlayerUnit = function() return not loading and me or nil end, CodeEnumAddonSaveLevel = { Account = 1 } }
dofile("addon/GhostMapCombatHide/GhostMapCombatHide.lua")
addon:OnLoad()

local function combat(b) fighting = b; addon:OnUnitEnteredCombat(me, b) end
local function wait() if running then running = false; addon:OnTimeToBringBack() end end
local function key() ghost = not ghost; Event_FireGenericEvent("ToggleGhostModeMap") end
local function is(want, what) if ghost ~= want then error(what, 2) end; if want ~= button then error("minimap button: " .. what, 2) end end
local function reset() combat(false); wait(); ghost, button, bigMap = true, true, false; addon.bHidden = false end

combat(true); is(false, "hidden in combat")
combat(false); is(false, "not back at once"); wait(); is(true, "back after the fight")
combat(true); combat(false); combat(true); assert(not running, "a new pull stops the wait"); wait(); is(false, "still hidden"); reset()
addon:OnUnitEnteredCombat(other, true); is(true, "someone else's fight")
ghost, button = false, false; combat(true); combat(false); wait(); is(false, "off stays off"); reset()
combat(true); key(); assert(ghost, "turned on in a fight"); addon:OnUnitEnteredCombat(me, true); assert(ghost, "and it stays on")
combat(false); wait(); assert(ghost); reset()
combat(true); key(); key(); combat(false); wait(); assert(not ghost, "turned on and off again in a fight: stays off"); reset()
combat(true); combat(false); bigMap = true; wait(); is(false, "not over the big map"); reset()
combat(true); fighting, loading = false, true; addon:OnChangeWorld(); wait(); is(false, "loading"); assert(running)
loading = false; wait(); is(true, "back after a loading screen that ended the fight"); reset()
combat(true); addon:OnSlashCommand(); is(true, "/ghostmap off brings it back"); assert(printed:find("off")); combat(false); combat(true); is(true, "off: does nothing")
local saved = addon:OnSave(1); assert(saved.bOn == false); addon.bOn = true; addon:OnRestore(1, saved); assert(addon.bOn == false, "remembered")
addon:OnSlashCommand(); reset()
zoneMap = nil; combat(true); combat(false); wait(); addon:OnSlashCommand(); assert(printed:find("can't find"), "no map: no error")
print("ok")

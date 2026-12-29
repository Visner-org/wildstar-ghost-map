-- luajit tests/test.lua: drives the real add-on with a stand-in for the game
local addon, handlers, printed, timers = nil, {}, "", {}
local ghost, bigMap, fighting, loading, button = true, false, false, false, true
require = function() end
Print = function() error("red text") end
ChatSystemLib = { ChatChannel_Command = 1, PostOnChannel = function(kind, s) assert(kind == 1, "wrong chat type") printed = s end }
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
ApolloTimer = { Create = function(_, again, f)
    local t = { again = again, f = f, on = true, Start = function(self) self.on = true end, Stop = function(self) self.on = false end }
    timers[f] = t
    return t
end }
local me = { IsThePlayer = function() return true end, IsInCombat = function() return fighting end }
local other = { IsThePlayer = function() return false end }
GameLib = { GetPlayerUnit = function() return not loading and me or nil end, CodeEnumAddonSaveLevel = { Account = 1 } }
dofile("addon/GhostMapCombatHide/GhostMapCombatHide.lua")
addon:OnLoad()

local function combat(b) fighting = b; addon:OnUnitEnteredCombat(me, b) end
local function wait() -- every waiting timer goes off once
    for _, f in ipairs { "OnAfterKey", "OnBigMapOpen", "OnTimeToBringBack" } do
        local t = timers[f]
        if t.on then t.on = t.again; addon[f](addon) end
    end
end
local function big(b) bigMap = b; if b then ghost = false; Event_FireGenericEvent("MapGhostMode", false) end end
local function key() Event_FireGenericEvent("ToggleGhostModeMap"); ghost = not ghost; button = ghost; wait() end
local function is(want, what) if ghost ~= want then error(what, 2) end; if want ~= button then error("minimap button: " .. what, 2) end end
local function reset() combat(false); wait(); ghost, button, bigMap = true, true, false; addon:ForgetIt(); addon.bWanted = true end
reset()

combat(true); is(false, "hidden in combat")
combat(false); is(false, "not back at once"); wait(); is(true, "back after the fight")
combat(true); combat(false); combat(true); assert(not timers.OnTimeToBringBack.on, "a new pull stops the wait"); wait(); is(false, "still hidden"); reset()
addon:OnUnitEnteredCombat(other, true); is(true, "someone else's fight")
key(); combat(true); combat(false); wait(); is(false, "off stays off"); reset()
combat(true); key(); assert(ghost, "turned on in a fight"); addon:OnUnitEnteredCombat(me, true); assert(ghost, "and it stays on")
combat(false); wait(); assert(ghost); reset()
combat(true); key(); key(); combat(false); wait(); assert(not ghost, "turned on and off again in a fight: stays off"); reset()
combat(true); combat(false); bigMap = true; wait(); is(false, "not over the big map")
wait(); is(false, "still open"); big(false); wait(); is(true, "back when it's closed"); reset()
big(true); wait(); wait(); is(false, "big map open"); big(false); wait(); is(true, "back after a look at the big map"); reset()
key(); big(true); big(false); wait(); is(false, "off stays off after the big map"); reset()
big(true); combat(true); big(false); wait(); is(false, "big map closed in a fight: not yet"); combat(false); wait(); is(true, "after the fight"); reset()
combat(true); big(true); wait(); combat(false); wait(); is(false, "fight ends with the big map open"); big(false); wait(); is(true, "back once it's closed"); reset()
big(true); ghost = true; Event_FireGenericEvent("MapGhostMode", true); big(false); wait(); is(true, "the big map's own button"); key(); is(false, "and the key turns it off"); wait(); is(false, "for good"); reset()
combat(true); fighting, loading = false, true; addon:OnChangeWorld(); wait(); is(false, "loading"); assert(timers.OnTimeToBringBack.on)
loading = false; wait(); is(true, "back after a loading screen that ended the fight"); reset()
combat(true); addon:OnSlashCommand(); is(true, "/ghostmap off brings it back"); assert(printed:find("off")); combat(false); combat(true); is(true, "off: does nothing")
local saved = addon:OnSave(1); assert(saved.bOn == false); addon.bOn = true; addon:OnRestore(1, saved); assert(addon.bOn == false, "remembered")
addon:OnSlashCommand(); reset()
zoneMap = nil; combat(true); combat(false); wait(); addon:OnSlashCommand(); assert(printed:find("can't find"), "no map: no error")
print("ok")

-- Ghost Map Combat Hide: takes the Ghost Map away while you fight and brings it back afterwards.
-- Copyright (C) 2026 Visner-org. GPL-3.0, see LICENSE.

require "Apollo"
require "GameLib"

local BACK_AFTER = 2 -- seconds out of combat, so it doesn't flicker between quick pulls

local GhostMapCombatHide = {}

function GhostMapCombatHide:new()
    local o = { bOn = true, bInCombat = false, bHidden = false }
    setmetatable(o, self)
    self.__index = self
    return o
end

function GhostMapCombatHide:Init()
    Apollo.RegisterAddon(self, false, "", {})
end

function GhostMapCombatHide:OnLoad()
    Apollo.RegisterEventHandler("UnitEnteredCombat", "OnUnitEnteredCombat", self)
    Apollo.RegisterEventHandler("ToggleGhostModeMap", "OnPlayerChangedMap", self) -- the key
    Apollo.RegisterEventHandler("MapGhostMode", "OnPlayerChangedMap", self)       -- the map's own buttons
    Apollo.RegisterEventHandler("ChangeWorld", "OnChangeWorld", self)
    Apollo.RegisterSlashCommand("ghostmap", "OnSlashCommand", self)
    self.timerBack = ApolloTimer.Create(BACK_AFTER, false, "OnTimeToBringBack", self)
    self.timerBack:Stop()
    self.bInCombat = self:PlayerInCombat() or false
end

function GhostMapCombatHide:OnSave(eLevel)
    if eLevel == GameLib.CodeEnumAddonSaveLevel.Account then return { bOn = self.bOn } end
end

function GhostMapCombatHide:OnRestore(eLevel, tSaved)
    if type(tSaved) == "table" and type(tSaved.bOn) == "boolean" then self.bOn = tSaved.bOn end
end

-- nil while the game is loading
function GhostMapCombatHide:PlayerInCombat()
    local unitPlayer = GameLib.GetPlayerUnit()
    if unitPlayer then return unitPlayer:IsInCombat() end
end

-- The game's map, or nil if another add-on replaced it with one we don't know
function GhostMapCombatHide:GetMap()
    local addonMap = Apollo.GetAddon("ZoneMap")
    local wndMap = addonMap and addonMap.wndZoneMap
    if wndMap and wndMap.SetGhostWindow and wndMap.IsShowingGhostWindow then return wndMap, addonMap end
end

function GhostMapCombatHide:ShowGhostMap(wndMap, bShow)
    wndMap:SetGhostWindow(bShow)
    self.bOurs = true
    Event_FireGenericEvent("MapGhostMode", bShow) -- keeps the minimap's button right
    self.bOurs = false
end

function GhostMapCombatHide:OnUnitEnteredCombat(unit, bInCombat)
    if not unit or not unit:IsThePlayer() then return end
    if bInCombat == self.bInCombat then return end
    self.bInCombat = bInCombat
    if bInCombat then
        self.timerBack:Stop()
        local wndMap = self:GetMap()
        if self.bOn and wndMap and wndMap:IsShowingGhostWindow() then
            self:ShowGhostMap(wndMap, false)
            self.bHidden = true
        end
    elseif self.bHidden then
        self.timerBack:Start()
    end
end

function GhostMapCombatHide:OnTimeToBringBack()
    if not self.bHidden then return end
    local bFighting = self:PlayerInCombat()
    if bFighting == nil then
        self.timerBack:Start() -- still loading: try again
        return
    end
    self.bInCombat = bFighting
    if not bFighting then self:BringBack() end
end

function GhostMapCombatHide:BringBack()
    if not self.bHidden then return end
    self.bHidden = false
    self.timerBack:Stop()
    local wndMap, addonMap = self:GetMap()
    if not wndMap then return end
    -- With the big map open the game keeps the Ghost Map off
    if addonMap.wndMain and addonMap.wndMain:IsVisible() then return end
    if not wndMap:IsShowingGhostWindow() then self:ShowGhostMap(wndMap, true) end
end

-- You switched it yourself: leave it the way you want it
function GhostMapCombatHide:OnPlayerChangedMap()
    if self.bOurs then return end
    self.bHidden = false
    self.timerBack:Stop()
end

-- Leaving a place can end a fight without the game saying so
function GhostMapCombatHide:OnChangeWorld()
    if self.bHidden then self.timerBack:Start() end
end

function GhostMapCombatHide:OnSlashCommand()
    self.bOn = not self.bOn
    if not self.bOn then self:BringBack() end
    if not self:GetMap() then
        Print("Ghost Map Combat Hide: can't find the game's map. Another map add-on may have replaced it.")
    elseif self.bOn then
        Print("Ghost Map Combat Hide: on. The Ghost Map hides while you fight.")
    else
        Print("Ghost Map Combat Hide: off.")
    end
end

GhostMapCombatHide:new():Init()

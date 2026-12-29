-- Ghost Map Combat Hide: takes the Ghost Map away while you fight and brings it back afterwards.
-- It also brings it back after the big map, which always turns it off.
-- Copyright (C) 2026 Visner-org. GPL-3.0-or-later, see LICENSE.

require "Apollo"
require "GameLib"

local BACK_AFTER = 2 -- seconds out of combat, so it doesn't flicker between quick pulls

local GhostMapCombatHide = {}

-- Only you see this. Print() would show it red, as [Debug]; the game's own replies are light blue
local function say(text)
    local ok = pcall(function()
        ChatSystemLib.PostOnChannel(ChatSystemLib.ChatChannel_Command, text, "")
    end)
    if not ok then Print(text) end
end

function GhostMapCombatHide:new()
    -- bWanted: you have the Ghost Map on. bHidden: we took it away for a fight. bBigMap: the big map did.
    local o = { bOn = true, bInCombat = false, bWanted = false, bHidden = false, bBigMap = false }
    setmetatable(o, self)
    self.__index = self
    return o
end

function GhostMapCombatHide:Init()
    Apollo.RegisterAddon(self, false, "", {})
end

function GhostMapCombatHide:OnLoad()
    Apollo.RegisterEventHandler("UnitEnteredCombat", "OnUnitEnteredCombat", self)
    Apollo.RegisterEventHandler("ToggleGhostModeMap", "OnKey", self)     -- the key
    Apollo.RegisterEventHandler("MapGhostMode", "OnMapGhostMode", self) -- the big map
    Apollo.RegisterEventHandler("ChangeWorld", "OnChangeWorld", self)
    Apollo.RegisterSlashCommand("ghostmap", "OnSlashCommand", self)
    self.timerBack = ApolloTimer.Create(BACK_AFTER, false, "OnTimeToBringBack", self)
    self.timerBack:Stop()
    self.timerKey = ApolloTimer.Create(0.1, false, "OnAfterKey", self)
    self.timerKey:Stop()
    self.timerBigMap = ApolloTimer.Create(0.25, true, "OnBigMapOpen", self)
    self.timerBigMap:Stop()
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
    local wndMap = self:GetMap()
    if not wndMap then return end
    if self:BigMapIsOpen() then -- not on top of it: wait until it's closed
        self:WaitForBigMap()
        return
    end
    if not wndMap:IsShowingGhostWindow() then self:ShowGhostMap(wndMap, true) end
end

function GhostMapCombatHide:BigMapIsOpen()
    local _, addonMap = self:GetMap()
    return addonMap and addonMap.wndMain and addonMap.wndMain:IsVisible() or false
end

function GhostMapCombatHide:WaitForBigMap()
    self.bBigMap = true
    self.timerBigMap:Start()
end

-- You switched it yourself: leave it the way you want it
function GhostMapCombatHide:ForgetIt()
    self.bHidden, self.bBigMap = false, false
    self.timerBack:Stop()
    self.timerBigMap:Stop()
end

function GhostMapCombatHide:OnKey()
    self:ForgetIt()
    self.timerKey:Start() -- the map may hear about the key after us
end

function GhostMapCombatHide:OnAfterKey()
    local wndMap = self:GetMap()
    self.bWanted = wndMap and wndMap:IsShowingGhostWindow() or false
end

-- true: its button on the big map. false: the big map opens, which turns the Ghost Map off.
function GhostMapCombatHide:OnMapGhostMode(bShow)
    if self.bOurs then return end
    self:ForgetIt()
    if bShow then
        self.bWanted = true
    elseif self.bWanted and self.bOn then
        self:WaitForBigMap()
    end
end

function GhostMapCombatHide:OnBigMapOpen()
    if self:BigMapIsOpen() then return end
    self.timerBigMap:Stop()
    if not self.bBigMap then return end
    self.bBigMap = false
    self.bHidden = true
    if not self.bInCombat then self:BringBack() end -- in a fight: when it's over
end

-- Leaving a place can end a fight without the game saying so
function GhostMapCombatHide:OnChangeWorld()
    if self.bHidden then self.timerBack:Start() end
end

function GhostMapCombatHide:OnSlashCommand()
    self.bOn = not self.bOn
    if not self.bOn then
        self:BringBack()
        self.timerBigMap:Stop()
        self.bBigMap = false
    end
    if not self:GetMap() then
        say("Ghost Map Combat Hide: can't find the game's map. Another map add-on may have replaced it.")
    elseif self.bOn then
        say("Ghost Map Combat Hide: on. The Ghost Map hides while you fight.")
    else
        say("Ghost Map Combat Hide: off.")
    end
end

GhostMapCombatHide:new():Init()

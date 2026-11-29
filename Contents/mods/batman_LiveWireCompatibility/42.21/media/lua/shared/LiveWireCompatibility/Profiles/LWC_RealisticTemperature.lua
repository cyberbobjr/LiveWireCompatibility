-- LiveWire Compatibility: Realistic Temperature (Workshop 3600401184, mod id RC_RealisticColdMod).
-- Analysis: docs/annexes/recherches/realistic-temperature.md. Variant loaded in 42.22: 42.
-- Air conditioner: a built wall unit of several tiles (rc_aircon_01_*). The indoor tile carries its
-- state (shared/RC_AirCon/RC_AirConShared.lua:33-38, AC.PRIMARY_SPRITE: _0 north wall, _1 west
-- wall) and is the one billed, once per unit. The state is ModData.RCAirCon = { on, power, target }
-- (RC_AirConShared.lua:5, :497-510), written on the authority and sent with transmitModData.
-- RT states no power figure, only generator fuel per hour for its four fan levels (0.02, 0.03,
-- 0.04, 0.05, RC_AirConShared.lua:64-69): the watts below keep those proportions (estimate). The
-- unit is billed while it cools; switched on with its room at the target, it draws nothing.
-- RT has its own on/off: no switch of ours.
-- Not listed: the electric space heaters. They are items dropped on the ground
-- (IsoWorldInventoryObject, client/RC_Heaters/RC_Heaters.lua:191-199), which LiveWire's consumers,
-- declared by tile sprite, cannot describe. The propane heaters need no electricity.
require "LiveWireCompatibility/LWC_Profiles"

local WATTS = { low = 500, medium = 750, high = 1000, max = 1250 }
-- AC.DEFAULT_POWER (RC_AirConShared.lua:70): the level of a unit whose state names none.
local DEFAULT_LEVEL = "medium"

local function state(o)
    local md = o:hasModData() and o:getModData() or nil
    local s = md and md.RCAirCon
    if type(s) ~= "table" then return nil end
    return s
end

-- RT's temperature module (shared/RC_TempSimModule.lua returns the table, no global), asked for
-- at the first measure: its room queries are added by client/RC_TempSim/core/
-- SimulationTemperatureQuery.lua, which RT's server files require too (server/RC_FoodFreezing.lua:8).
local tempSim
local function sim()
    if tempSim == nil then tempSim = require("RC_TempSimModule") or false end
    return tempSim
end

-- Temperature of the unit's room as RT knows it on this side, or nil. A server only holds the
-- rooms it recorded (getKnownRoomTemperatureForSquare, SimulationTemperatureQuery.lua:119-159);
-- elsewhere the value is the one RT's own window shows (getSimulatedTemperatureForSquare, :79-115).
local function roomTemperature(o)
    local T, sq = sim(), o:getSquare()
    if not T or not sq then return nil end
    local read = T.getSimulatedTemperatureForSquare
    if isServer() then read = T.getKnownRoomTemperatureForSquare end
    local c = read and read(sq)
    if type(c) ~= "number" then return nil end
    return c
end

-- Margin under which RT's window says "idle" instead of "cooling" (client/RC_AirCon/RC_AirConUI.lua:179).
local IDLE_MARGIN_C = 0.2

-- Billed only while the compressor works: switched on and the room still above its target.
-- A room RT gives no temperature for counts as cooling.
local function running(o)
    local s = state(o)
    if s == nil or s.on ~= true then return false end
    local room = roomTemperature(o)
    if room == nil then return true end
    return room > RC_AirCon.clampTarget(s.target) + IDLE_MARGIN_C
end

local function watts(o)
    local s = state(o)
    return WATTS[s and s.power] or WATTS[DEFAULT_LEVEL]
end

-- What a change of settings changes for the bill: off, or the fan level.
local function billedState(o)
    local s = state(o)
    if not s or s.on ~= true then return "off" end
    return s.power or DEFAULT_LEVEL
end

LiveWireCompat.Profiles.add({
    name = "RealisticTemperature",
    workshop = "3600401184",
    mods = { "RC_RealisticColdMod" },
    consumers = {
        { id = "RCAirConditioner", sprites = { "rc_aircon_01_0", "rc_aircon_01_1" },
          watts = watts, running = running, category = "other" },
    },
    gates = {
        -- AC.isPowered(square) (RC_AirConShared.lua:346-354), field of the global RC_AirCon read at
        -- every call: cooling output (RC_AirConShared.lua:390, the heat source of both sides), status
        -- of the window (client/RC_AirCon/RC_AirConUI.lua:176) and of the menu (RC_AirConMenu.lua:76).
        -- The square is the indoor tile's. A unit LiveWire cuts keeps its settings and stops cooling.
        { kind = "square", path = "RC_AirCon.isPowered", consumer = "RCAirConditioner" },
        -- AC.applyAndPublish(primary, args) (RC_AirConShared.lua:462-474) applies a change of
        -- settings on the authority (single player, and the server for a client's command,
        -- server/RC_AirConServer.lua:179): LiveWire measures again at once (ADR-004).
        { kind = "notify", path = "RC_AirCon.applyAndPublish", consumer = "RCAirConditioner",
          state = billedState },
    },
})

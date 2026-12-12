-- LiveWire Compatibility: Real Room Temperature 2.0 (Workshop 3741066319, mod id RealRoomHeat).
-- Analysis: docs/annexes/recherches/real-room-temperature.md. Variant read: 42.
-- RRT publishes a power API, version 1 (server/RRH2/RRH2PowerIntegration.lua, table
-- RealRoomHeat2.PowerIntegration, authority only):
--   readLoad(object) -> watts, demandWatts, kind   real draw of a tracked electric endpoint
--   registerProvider(id, fn(object, kind))         one supply owner: false = no current,
--                                                  true, true = powered and billed by the owner,
--                                                  nil = RRT keeps its own answer
-- RRT ignores the provider while its "Generator Rework" option is on (API.resolve, :29-45).
-- Four electric endpoints, each the object RRT asks the provider about:
--   heater     radiant electric heater (shared/RRH2/RRH2ElectricHeater.lua:193, SPRITES); its
--              sprite changes with its state (idle/low/high/off and two older sheets)
--   heatPump   outdoor unit of a split heat pump (shared/RRH2/RRH2OutdoorUnit.lua:44-56)
--   frostline  primary outdoor tile of a Frostline unit (shared/RRH2/RRH2Frostline.lua:156-166)
--   hydronic   central heating station (shared/RRH2/RRH2HydronicObjects.lua:52-59); its sprite
--              changes with the tank and the flame (3 groups of 4 facings)
-- RRT has its own switches: no switch of ours. Each change of draw goes through
-- RealRoomHeat2.ElectricHeaterLG.changed (heater :992, heat pump :314, station :37), wrapped by
-- a notify gate so the inverter screens follow at once.
require "LiveWireCompatibility/LWC_Profiles"

local FACINGS = { 0, 1, 2, 3 }

local function heaterSprites()
    local out = {}
    local sheets = { "03_idle", "01", "03_low", "02_low", "01_low", "03_high", "02_high", "01_high",
                     "03_off", "02_off", "01_off" }
    for _, sheet in ipairs(sheets) do
        for _, f in ipairs(FACINGS) do out[#out + 1] = "rrh2_electric_heater_" .. sheet .. "_" .. f end
    end
    return out
end

-- Toshika stands on the ground: one facing; Mitsukawa and Samkyo hang on a wall: four.
local function heatPumpSprites()
    local out = { "rrh2_outdoor_toshika1982_01_0" }
    for _, model in ipairs({ "mitsukawa1986", "samkyo1989" }) do
        for _, f in ipairs(FACINGS) do out[#out + 1] = "rrh2_outdoor_" .. model .. "_01_" .. f end
    end
    return out
end

local function hydronicSprites()
    local out = {}
    for i = 0, 11 do out[#out + 1] = "rrh2_hydronic_station_01_" .. i end
    return out
end

local IDS = { "RRH2Heater", "RRH2HeatPump", "RRH2Frostline", "RRH2Hydronic" }
local OURS = {}
for _, id in ipairs(IDS) do OURS[id] = true end

local function rrt()
    local t = RealRoomHeat2
    local api = type(t) == "table" and t.PowerIntegration or nil
    if type(api) ~= "table" or api.version ~= 1 then return nil end
    return api
end

-- Real draw RRT measured, in W. Only the authority tracks endpoints: elsewhere, and for an
-- endpoint RRT has not reconciled yet, 0.
local function watts(o)
    local api = rrt()
    if not api or type(api.readLoad) ~= "function" then return 0 end
    local w = api.readLoad(o)
    if type(w) ~= "number" or w <= 0 then return 0 end
    return w
end

-- --------------------------------------------------------------------------- supply provider
-- Answer for an RRT endpoint that is one of our consumers:
--   on a LiveWire network (wired to an inverter, or in an inverter's coverage):
--     without current: false, false;
--     current from LiveWire (wired, or the covering inverter runs): true, true, LiveWire bills
--       it, so RRT adds nothing to vanilla generators;
--     current from elsewhere (inverter off, broken or without current, and a vanilla generator
--       or the public grid powers the square): nil, RRT bills it to the generator;
--   elsewhere: false when a LiveWire circuit or breaker cuts it, else nil (RRT decides).
local LW = {}
LiveWireCompat.RealRoomTemperature = LW

-- Inverter state that runs, as LW_Simulation.lua updateAnchors: the zone has LiveWire current
-- only when the network is powered and the inverter is on.
local INVERTER_RUNNING = "on"
local SUPPLY = { LIVEWIRE = "livewire", STANDBY = "standby" }

-- Who supplies the endpoint's network: SUPPLY.LIVEWIRE, SUPPLY.STANDBY (covered by an inverter
-- that does not run), or nil (no LiveWire network). A wired consumer is supplied by its
-- inverter only (consumerPowered already reads that inverter).
local function networkSupply(api, object, sq)
    if api.consumerLink(object) ~= nil then return SUPPLY.LIVEWIRE end
    local snap = api.gridAt(sq:getX(), sq:getY(), sq:getZ())
    if snap == nil then return nil end
    local inv = snap.inverter
    if inv and inv.powered == true and inv.state == INVERTER_RUNNING then return SUPPLY.LIVEWIRE end
    return SUPPLY.STANDBY
end

function LW.provide(object, kind)
    local api = LiveWire and LiveWire.API
    if not api or object == nil or not OURS[api.consumer(object) or ""] then return nil end
    local sq = object:getSquare()
    if not sq then return nil end
    local powered = api.consumerPowered(object) == true
    local supply = networkSupply(api, object, sq)
    if supply == nil then
        if not powered and api.applianceCut(object) then return false end
        return nil
    end
    if not powered then return false, false end
    if supply == SUPPLY.LIVEWIRE then return true, true end
    return nil
end

local function installProvider(gate, G)
    local api = rrt()
    if not api or type(api.registerProvider) ~= "function" then return false, "gate_not_found" end
    if api.registerProvider("LiveWire", LW.provide) ~= true then return false, "provider_taken" end
    return true
end

-- --------------------------------------------------------------------------- breaker identity
-- LiveWire Extended keys a breaker point by grid origin + sprite (LWX_Adapters.lua:51-62). A heater
-- or a station changes sprite while it works, so it would leave its breaker. This adapter keeps
-- the vanilla behaviour (Adapters.vanilla) and only gives a key without the sprite.
local function consumerId(o)
    local id = LiveWire.API.consumer(o)
    return OURS[id or ""] and id or nil
end

function LW.adapter(vanilla)
    return {
        id = "realroomtemperature",
        recognize = function(o) return consumerId(o) ~= nil end,
        pieces = vanilla.pieces,
        watts = vanilla.watts,
        isOn = vanilla.isOn,
        apply = vanilla.apply,
        identity = function(o)
            local sq = o:getSquare()
            return "rrh2:" .. consumerId(o) .. ":" .. sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
        end,
    }
end

local function installIdentity(gate, G)
    local X = LiveWire and LiveWire.Extended
    local Ad = X and X.Adapters
    if not Ad or not Ad.vanilla then return true end -- no LiveWire Extended: no breakers
    local ok, reason = Ad.register(LW.adapter(Ad.vanilla))
    if ok or reason == "already_registered" then return true end
    return false, reason
end

-- Only a change of the billed draw is reported.
local function billedWatts(o) return watts(o) end

LiveWireCompat.Profiles.add({
    name = "RealRoomTemperature",
    workshop = "3741066319",
    mods = { "RealRoomHeat" },
    consumers = {
        { id = "RRH2Heater", sprites = heaterSprites(), watts = watts, category = "other" },
        { id = "RRH2HeatPump", sprites = heatPumpSprites(), watts = watts, category = "other" },
        { id = "RRH2Frostline", sprites = { "rrh2_frostline_outdoor_01_0", "rrh2_frostline_outdoor_01_2" },
          watts = watts, category = "other" },
        { id = "RRH2Hydronic", sprites = hydronicSprites(), watts = watts, category = "other" },
    },
    gates = {
        { kind = "custom", name = "RRT power provider", consumer = IDS, side = "server",
          install = installProvider },
        { kind = "custom", name = "RRT breaker identity", consumer = IDS, install = installIdentity },
        { kind = "notify", path = "RealRoomHeat2.ElectricHeaterLG.changed", consumer = IDS,
          side = "server", state = billedWatts },
    },
})

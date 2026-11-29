"""Offline tests of the Realistic Temperature profile (air conditioner), embedded Lua 5.1 (pip install lupa).

The double keeps the shape of the target code (read-only Workshop copy, variant 42):
- shared/RC_AirCon/RC_AirConShared.lua: the global table RC_AirCon, read through `local AC = RC_AirCon`;
  AC.isPowered(square) (:346-354), AC.coolingOutput(object) (:383-393), AC.readState / AC.getState on
  ModData.RCAirCon (:396-403, :497-510), AC.applySettings (:516-537) and AC.applyAndPublish (:462-474).
Run: python tests/test_realistic_temperature.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import test_profiles as tp  # noqa: E402
import test_profile_files as tpf  # noqa: E402

TARGET = r"""
ELEC = true
RC_AirCon = RC_AirCon or {}
local AC = RC_AirCon
AC.MD_KEY = "RCAirCon"
AC.POWER_LEVELS = {
    { id = "low", cooling = 6 }, { id = "medium", cooling = 10 },
    { id = "high", cooling = 14 }, { id = "max", cooling = 18 },
}
function AC.getPowerLevel(id)
    for _, level in ipairs(AC.POWER_LEVELS) do
        if level.id == id then return level end
    end
    return AC.POWER_LEVELS[2]
end
AC.DEFAULT_TARGET_C = 21
function AC.clampTarget(value)
    local n = tonumber(value)
    if n == nil then return AC.DEFAULT_TARGET_C end
    return math.floor(n + 0.5)
end
function AC.isPowered(square)
    if not square then return false end
    if square:haveElectricity() then return true end
    return square:hasGridPower() and not square:isOutside()
end
function AC.readState(object)
    local md = object:hasModData() and object:getModData() or nil
    local state = md and md[AC.MD_KEY]
    if type(state) ~= "table" then return nil end
    return state
end
function AC.coolingOutput(object)
    local state = AC.readState(object)
    if not state or state.on ~= true then return 0 end
    if not AC.isPowered(object:getSquare()) then return 0 end
    return AC.getPowerLevel(state.power).cooling
end
function AC.getState(object)
    local md = object:getModData()
    local state = md[AC.MD_KEY]
    if type(state) ~= "table" then
        state = {}
        md[AC.MD_KEY] = state
    end
    if state.on == nil then state.on = false end
    state.power = AC.getPowerLevel(state.power).id
    state.target = state.target or 22
    return state
end
function AC.applySettings(state, args)
    local changed = false
    if args.on ~= nil and (args.on == true) ~= state.on then
        state.on = args.on == true
        changed = true
    end
    if args.power ~= nil and AC.getPowerLevel(args.power).id ~= state.power then
        state.power = AC.getPowerLevel(args.power).id
        changed = true
    end
    if args.target ~= nil and args.target ~= state.target then
        state.target = args.target
        changed = true
    end
    return changed
end
function AC.applyAndPublish(primary, args)
    local state = AC.getState(primary)
    if not AC.applySettings(state, args) then return false end
    return true
end

-- Indoor tile of a unit on a square whose engine power is ELEC; `cut`: LiveWire does not power it.
function unit(cut, settings)
    local m = machine("RCAirConditioner", cut, "rc_aircon_01_0")
    if settings then m:getModData().RCAirCon = settings end
    m.sq = square(m)
    m.sq.haveElectricity = function() return ELEC end
    m.sq.hasGridPower = function() return false end
    m.sq.isOutside = function() return false end
    return m
end
ACTIVE.RC_RealisticColdMod = true
"""

# RT's temperature module is the table its file returns (shared/RC_TempSimModule.lua); the room
# queries read ROOM_C (window value) and KNOWN_C (rooms a server recorded), nil when unknown.
TEMPSIM = r"""
ROOM_C, KNOWN_C = nil, nil
TEMPSIM = {
    getSimulatedTemperatureForSquare = function(square) return ROOM_C end,
    getKnownRoomTemperatureForSquare = function(square) return KNOWN_C end,
}
require = function(name) if name == "RC_TempSimModule" then return TEMPSIM end end
"""


def make(side="sp"):
    lua = tp.make(active=False)
    lua.execute(TARGET)
    lua.execute('SIDE = "%s"' % side)
    tpf.load_all(lua)
    lua.execute(TEMPSIM)
    lua.execute("fire()")
    return lua


def draw(lua, settings):
    return lua.eval("REGISTERED.RCAirConditioner.powerConsumption(unit(false, %s))" % settings)


class Billing(unittest.TestCase):
    def setUp(self):
        self.lua = make()

    def test_only_the_indoor_tiles_are_billed(self):
        sprites = sorted(self.lua.eval("REGISTERED.RCAirConditioner.sprites").values())
        self.assertEqual(sprites, ["rc_aircon_01_0", "rc_aircon_01_1"])

    def test_draw_follows_the_fan_level(self):
        for level, w in (("low", 500), ("medium", 750), ("high", 1000), ("max", 1250)):
            self.assertEqual(draw(self.lua, "{ on = true, power = '%s' }" % level), w, level)

    def test_unit_switched_off_or_never_set_draws_nothing(self):
        self.assertEqual(draw(self.lua, "{ on = false, power = 'max' }"), 0)
        self.assertEqual(draw(self.lua, "nil"), 0)

    def test_unit_on_without_a_level_draws_the_default_level(self):
        self.assertEqual(draw(self.lua, "{ on = true }"), 750)

    def test_unit_whose_room_reached_the_target_draws_nothing(self):
        # RT's window says "idle" when the room is at most 0.2 degree above the target (RC_AirConUI.lua:179).
        self.lua.execute("ROOM_C = 21.2")
        self.assertEqual(draw(self.lua, "{ on = true, power = 'max', target = 21 }"), 0)
        self.lua.execute("ROOM_C = 21.3")
        self.assertEqual(draw(self.lua, "{ on = true, power = 'max', target = 21 }"), 1250)

    def test_unit_without_a_target_uses_the_mod_s_default_target(self):
        self.lua.execute("ROOM_C = 20")
        self.assertEqual(draw(self.lua, "{ on = true }"), 0)
        self.lua.execute("ROOM_C = 30")
        self.assertEqual(draw(self.lua, "{ on = true }"), 750)

    def test_server_reads_the_rooms_it_recorded(self):
        server = make("server")
        server.execute("ROOM_C = 35; KNOWN_C = 18")
        self.assertEqual(draw(server, "{ on = true, target = 21 }"), 0)
        server.execute("KNOWN_C = nil")
        self.assertEqual(draw(server, "{ on = true, target = 21 }"), 750)

    def test_the_unit_keeps_its_own_switch(self):
        self.assertIsNone(self.lua.eval("LiveWireCompat.Switch.ids.RCAirConditioner"))


class Cut(unittest.TestCase):
    def setUp(self):
        self.lua = make()

    def test_powered_unit_cools(self):
        self.lua.execute("U = unit(false, { on = true, power = 'high' })")
        self.assertTrue(self.lua.eval("RC_AirCon.isPowered(U:getSquare())"))
        self.assertEqual(self.lua.eval("RC_AirCon.coolingOutput(U)"), 14)

    def test_unit_cut_by_livewire_stops_cooling_and_keeps_its_settings(self):
        self.lua.execute("U = unit(true, { on = true, power = 'high' })")
        self.assertFalse(self.lua.eval("RC_AirCon.isPowered(U:getSquare())"))
        self.assertEqual(self.lua.eval("RC_AirCon.coolingOutput(U)"), 0)
        self.assertTrue(self.lua.eval("U:getModData().RCAirCon.on"))

    def test_square_without_engine_power_keeps_the_mod_s_answer(self):
        self.lua.execute("ELEC = false; U = unit(false, { on = true })")
        self.assertFalse(self.lua.eval("RC_AirCon.isPowered(U:getSquare())"))
        self.assertFalse(self.lua.eval("RC_AirCon.isPowered(nil)"))

    def test_square_without_a_unit_is_not_gated(self):
        self.lua.execute("S = square(); S.haveElectricity = function() return true end")
        self.assertTrue(self.lua.eval("RC_AirCon.isPowered(S)"))


class Notify(unittest.TestCase):
    def setUp(self):
        self.lua = make()
        self.lua.execute("U = unit(false)")

    def test_switching_on_and_changing_the_level_are_reported(self):
        self.assertTrue(self.lua.eval("RC_AirCon.applyAndPublish(U, { on = true })"))
        self.assertEqual(self.lua.eval("#CHANGED"), 1)
        self.lua.execute("RC_AirCon.applyAndPublish(U, { power = 'max' })")
        self.assertEqual(self.lua.eval("#CHANGED"), 2)
        self.assertTrue(self.lua.eval("CHANGED[2] == U"))

    def test_a_new_target_temperature_is_not_reported(self):
        self.lua.execute("RC_AirCon.applyAndPublish(U, { on = true }); RC_AirCon.applyAndPublish(U, { target = 19 })")
        self.assertEqual(self.lua.eval("#CHANGED"), 1)

    def test_the_mod_s_return_value_is_kept(self):
        self.assertFalse(self.lua.eval("RC_AirCon.applyAndPublish(U, {})"))


if __name__ == "__main__":
    unittest.main()

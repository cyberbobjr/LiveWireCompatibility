"""Offline tests of the Real Room Temperature 2.0 profile, embedded Lua 5.1 (pip install lupa).

The double keeps the shape of the target code (read-only Workshop copy, variant 42):
- server/RRH2/RRH2PowerIntegration.lua: RealRoomHeat2.PowerIntegration, version 1, registerProvider
  (one owner), readLoad(object) -> watts, demandWatts, kind.
- server/RRH2/RRH2ElectricHeaterLG.lua: RealRoomHeat2.ElectricHeaterLG.changed(object, urgent), read
  through the table at each call (:343, called from the heater, heat pump and station servers).
- LiveWire Extended adapters (LWX_Adapters.lua): Adapters.register / Adapters.vanilla.
Run: python tests/test_real_room_temperature.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import test_profiles as tp  # noqa: E402
import test_profile_files as tpf  # noqa: E402

TARGET = r"""
LOAD = {}       -- object -> W RRT measured
PROVIDERS = {}
RealRoomHeat2 = {
    PowerIntegration = {
        version = 1,
        registerProvider = function(id, fn)
            if PROVIDERS.id and PROVIDERS.id ~= id then return false end
            PROVIDERS.id, PROVIDERS.fn = id, fn
            return true
        end,
        readLoad = function(o) local w = LOAD[o]; if w == nil then return nil end; return w, w, "heater" end,
    },
    ElectricHeaterLG = { changed = function(object, urgent) return "lg" end },
}
-- LiveWire API pieces the provider reads. gridAt returns the snapshot shape of
-- LW_Simulation.lua Sim.snapshot: the inverter that covers the square, its state and whether
-- its network has current.
LINKED, COVERED, CUT = {}, false, {}
INVERTER = { state = "on", powered = true }
function LiveWire.API.consumerLink(o) return LINKED[o] end
function LiveWire.API.gridAt(x, y, z)
    if COVERED then return { id = 1, inverter = { state = INVERTER.state, powered = INVERTER.powered } } end
    return nil
end
function LiveWire.API.applianceCut(o) return CUT[o] == true end
-- LiveWire Extended double.
ADAPTERS = {}
VANILLA = { id = "vanilla", pieces = function(o) return { o } end, watts = function() return 7 end,
            isOn = function() return true end, apply = function() end }
LiveWire.Extended = { Adapters = { vanilla = VANILLA, register = function(a)
    for _, x in ipairs(ADAPTERS) do if x.id == a.id then return false, "already_registered" end end
    ADAPTERS[#ADAPTERS + 1] = a
    return true
end } }

function device(id, sprite, x)
    local m = machine(id, false, sprite)
    m.sq = square(m)
    m.sq.getX = function() return x or 10 end
    return m
end
ACTIVE.RealRoomHeat = true
"""


def make(side="sp", extended=True):
    lua = tp.make(active=False)
    lua.execute(TARGET)
    if not extended:
        lua.execute("LiveWire.Extended = nil")
    lua.execute('SIDE = "%s"' % side)
    tpf.load_all(lua)
    lua.execute("fire()")
    return lua


class Consumers(unittest.TestCase):
    def setUp(self):
        self.lua = make()

    def test_four_families_are_registered(self):
        for cid, count in (("RRH2Heater", 44), ("RRH2HeatPump", 9), ("RRH2Frostline", 2), ("RRH2Hydronic", 12)):
            self.assertEqual(len(self.lua.eval("REGISTERED.%s.sprites" % cid)), count, cid)

    def test_heater_state_sprites_are_one_consumer(self):
        sprites = set(self.lua.eval("REGISTERED.RRH2Heater.sprites").values())
        for name in ("rrh2_electric_heater_03_idle_2", "rrh2_electric_heater_01_2",
                     "rrh2_electric_heater_03_high_0", "rrh2_electric_heater_01_off_3"):
            self.assertIn(name, sprites)

    def test_draw_is_rrt_s_measure(self):
        self.lua.execute("D = device('RRH2Heater', 'rrh2_electric_heater_03_high_0'); LOAD[D] = 2000")
        self.assertEqual(self.lua.eval("REGISTERED.RRH2Heater.powerConsumption(D)"), 2000)

    def test_unknown_or_zero_measure_draws_nothing(self):
        self.lua.execute("D = device('RRH2Hydronic', 'rrh2_hydronic_station_01_0')")
        self.assertEqual(self.lua.eval("REGISTERED.RRH2Hydronic.powerConsumption(D)"), 0)
        self.lua.execute("LOAD[D] = 0")
        self.assertEqual(self.lua.eval("REGISTERED.RRH2Hydronic.powerConsumption(D)"), 0)

    def test_no_switch_of_ours(self):
        self.assertIsNone(self.lua.eval("LiveWireCompat.Switch.ids.RRH2Heater"))


class Provider(unittest.TestCase):
    def setUp(self):
        self.lua = make()
        self.lua.execute("D = device('RRH2Heater', 'rrh2_electric_heater_03_low_0')")

    def answer(self):
        return self.lua.eval("{ PROVIDERS.fn(D, 'heater') }")

    def test_registered_under_livewire(self):
        self.assertEqual(self.lua.eval("PROVIDERS.id"), "LiveWire")

    def test_off_network_leaves_rrt_its_answer(self):
        self.assertEqual(len(self.answer()), 0)

    def test_off_network_but_cut_by_a_breaker_is_unpowered(self):
        self.lua.execute("D.cut = true; CUT[D] = true")
        self.assertEqual(list(self.answer().values()), [False])

    def test_on_network_powered_is_billed_by_livewire(self):
        self.lua.execute("COVERED = true")
        self.assertEqual(list(self.answer().values()), [True, True])

    def test_wired_to_an_inverter_counts_as_network(self):
        self.lua.execute("LINKED[D] = 'inv1'")
        self.assertEqual(list(self.answer().values()), [True, True])

    def test_on_network_without_current_is_unpowered(self):
        self.lua.execute("COVERED = true; D.cut = true")
        self.assertEqual(list(self.answer().values()), [False, False])

    # Reported by juster (RRT author): a heater fed by a vanilla generator inside the range of
    # a switched-off inverter was billed by nobody. LiveWire does not supply it: RRT decides.
    def test_covered_by_off_inverter_fed_by_generator_leaves_rrt_its_answer(self):
        self.lua.execute("COVERED = true; INVERTER.state = 'off'")
        self.assertEqual(len(self.answer()), 0)

    def test_covered_by_inverter_without_current_fed_by_generator_leaves_rrt_its_answer(self):
        self.lua.execute("COVERED = true; INVERTER.powered = false")
        self.assertEqual(len(self.answer()), 0)

    def test_covered_by_broken_inverter_fed_by_generator_leaves_rrt_its_answer(self):
        self.lua.execute("COVERED = true; INVERTER.state = 'broken'")
        self.assertEqual(len(self.answer()), 0)

    def test_covered_by_off_inverter_without_current_is_unpowered(self):
        self.lua.execute("COVERED = true; INVERTER.state = 'off'; D.cut = true")
        self.assertEqual(list(self.answer().values()), [False, False])

    def test_wired_to_an_inverter_without_current_is_unpowered(self):
        self.lua.execute("LINKED[D] = 'inv1'; D.cut = true")
        self.assertEqual(list(self.answer().values()), [False, False])

    def test_other_objects_are_ignored(self):
        self.lua.execute("COVERED = true; O = device('Other', 'x')")
        self.assertEqual(len(self.lua.eval("{ PROVIDERS.fn(O, 'heater') }")), 0)

    def test_client_registers_no_provider(self):
        client = make("client")
        self.assertIsNone(client.eval("PROVIDERS.id"))


class Identity(unittest.TestCase):
    def test_key_survives_a_sprite_change(self):
        lua = make()
        lua.execute("A = device('RRH2Hydronic', 'rrh2_hydronic_station_01_0')")
        lua.execute("B = device('RRH2Hydronic', 'rrh2_hydronic_station_01_8')")
        self.assertEqual(lua.eval("ADAPTERS[1].identity(A)"), lua.eval("ADAPTERS[1].identity(B)"))
        self.assertEqual(lua.eval("ADAPTERS[1].identity(A)"), "rrh2:RRH2Hydronic:10,0,0")

    def test_adapter_keeps_vanilla_behaviour(self):
        lua = make()
        self.assertTrue(lua.eval("ADAPTERS[1].watts == VANILLA.watts and ADAPTERS[1].apply == VANILLA.apply"))
        self.assertTrue(lua.eval("ADAPTERS[1].recognize(device('RRH2Heater', 'x'))"))
        self.assertFalse(lua.eval("ADAPTERS[1].recognize(device('Other', 'x'))"))

    def test_without_livewire_extended_nothing_fails(self):
        lua = make(extended=False)
        self.assertEqual(lua.eval("#ADAPTERS"), 0)


class Notify(unittest.TestCase):
    def setUp(self):
        self.lua = make()
        self.lua.execute("CHANGED = {}; D = device('RRH2Heater', 'rrh2_electric_heater_03_low_0')")

    def test_change_of_draw_is_reported_once(self):
        self.lua.execute("LOAD[D] = 1000")
        self.assertEqual(self.lua.eval("RealRoomHeat2.ElectricHeaterLG.changed(D, true)"), "lg")
        self.lua.execute("RealRoomHeat2.ElectricHeaterLG.changed(D, false)")
        self.assertEqual(self.lua.eval("#CHANGED"), 1)
        self.lua.execute("LOAD[D] = 2000; RealRoomHeat2.ElectricHeaterLG.changed(D, false)")
        self.assertEqual(self.lua.eval("#CHANGED"), 2)


if __name__ == "__main__":
    unittest.main()

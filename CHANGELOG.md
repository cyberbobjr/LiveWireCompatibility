# Changelog

## 1.3.1 — 2026-12-12

### Fixed
- Real Room Temperature 2.0: a heater, heat pump, Frostline unit or heating station powered by a vanilla generator was billed to nobody when it stood in the range of a LiveWire inverter that was off, broken or out of power. It is now billed to the generator, and LiveWire bills only while it really supplies the machine. Thanks to juster for the report.

## 1.3.0 — 2026-12-09

### Added
- Real Room Temperature 2.0: radiant heaters, heat pumps, Frostline units and central heating stations draw their real power from LiveWire, stop when a breaker cuts them, and are billed by LiveWire instead of the generators when they stand on a LiveWire network (needs Generator Rework off in Real Room Temperature).

## 1.2.0 — 2026-11-29

### Added
- Artel Manufactory: the factory can sealer and the bar extruder draw their power from LiveWire, get the on/off switch and refuse to craft without power.
- Artel Manufactory: ready for the next Artel update, which lets other mods cut each of its machines directly. Nothing to do on your side; the current Artel version keeps working as before.
- Realistic Temperature: the air conditioner draws its power from LiveWire (500 to 1250 W depending on the fan level, only while it cools, nothing once the room is at its target) and stops cooling when a breaker cuts it. The electric space heaters are not billed.
- Translations: the switch options and the "No power" / "The machine is switched off" messages are now available in German, Spanish, Portuguese, Brazilian Portuguese, Russian, Simplified Chinese, Japanese, Korean and Turkish, like LiveWire.

### Fixed
- A machine without power could not be connected: "Wire to a breaker board" (LiveWire Extended), the game's "Plumb" option and other mods' options on that machine were greyed with "No power". Only the machine's own uses are greyed now. Thanks to Ferrender for the report.

## 1.1.1 — 2026-11-22

### Fixed
- Right-clicking in the world could show a red error when another mod's menu held a submenu entry that is not a machine.

## 1.1.0 — 2026-11-20

### Added
- Knox Working Machines: drill press, table saw, lathes, milling machine, hydraulic press, bench grinder, charging panel, canning line, vehicle lift and car wash draw their power from LiveWire, get the on/off switch and stop without power.
- STFO 3T: fence energizer, motion sensor, gate control box, floodlights, work light, tower searchlight and auto-turret draw from LiveWire when on mains; a car battery inside a device still works when the mains is cut.
- CamRecorder: fixed security cameras, Imekagi camera, security monitors and surveillance PC draw their power from LiveWire and stop without power.
- Two mods that give a use to the same vanilla tile (Machinery and Knox Working Machines, Computer Mod and CamRecorder) can be enabled together: each machine follows the mod that placed it.
- Switching a machine on or off now shows at once on the inverter screens and in LiveWire's Show consumers view, instead of up to ten game minutes later: our switch, the counters and vending machines of Functional Appliances 2, the desktop computer, the jukebox, and the start and end of an Artel dryer batch (needs LiveWire 2.2.0 or later).
- On/off switch: right-click a supported machine and choose Turn off or Turn on. A machine that is off draws no power and does not work. Machines with a button of their own (desktop computer, jukebox, buffet counters, displays and vending machines) keep it.
- No power, no machine: a machine that is off, unpowered or cut by a breaker refuses to work. Its menu options are greyed with the reason, and a use in progress stops.
- Artel Manufactory: the electric dryer and the freeze dryer pause their batch when the power goes, then resume; the chemistry table refuses to craft without power.
- Functional Appliances 2: hot dog roller, popcorn machine, soda fountain, SlurpNBurp and bar taps refuse to serve without power; counters and vending machines go back to Off.
- Project Arcade: games cannot start without power, before any coin is paid, and a game in progress stops when the power goes.

### Fixed
- Artel Manufactory, Project Arcade, Machinery (metal bandsaw) and Plysken Weather Station: machines that had no depth map are now highlighted in LiveWire's Show consumers view and when targeted, from every side, Artel's dryers included while they are loaded.
- Artel Manufactory: the electric dryer and the freeze dryer no longer draw power around the clock; they draw while a batch runs. East-facing chemistry tables are now billed, and a Quantum Base cut by a breaker no longer flickers back on.
- Artel Manufactory: an electric dryer or freeze dryer switched off, or cut by LiveWire, can no longer start a batch, and Artel itself now sees it without power: red lamp and Paused banner in its window, batches held. Load LiveWire Compatibility after Artel Manufactory in the mod list.
- Project Arcade: sit-down cabinets facing east or south are now billed.
- Machinery: the metalwork lathe now stops when its power is cut, whichever part of it is used.

## 1.0.0 — 2026-11-14

### Added
- Profiles: the machines of a supported mod draw their power from LiveWire. Supported mods are detected on their own: enable this mod once.
- Artel Manufactory: well motor, electric dryer, freeze dryer, chemistry table, trade post and Quantum Base are billed; the circuits stop the well motor, the trade post and the Quantum Base.
- Functional Appliances 2: heated buffet counters, display counters, vending machines, hot dog roller, popcorn machine, soda fountain, SlurpNBurp, bar taps and exhaust hoods are billed.
- Computer Mod: a desktop computer is billed while switched on; the circuits cut it on the player's side.
- Plysken Weather Station: the station is billed; the circuits stop its readings.
- True Moozic: the jukebox is billed while it plays; the circuits stop it.
- Machinery: drill press, bandsaw, hydraulic press, lathe, bench grinder, table saws and concrete mixer are billed; the circuits stop them.
- Project Arcade: arcade cabinets, pinball tables, claw machines, coin pushers and punching machines are billed whenever they have power.

# Realistic Temperature (Workshop 3600401184, id RC_RealisticColdMod)

Analyse du 2026-11-29, lecture seule de `108600\3600401184\mods\RealisticTemperature\`. Tous les constats sont **confirmés statiquement** (fichier:ligne) sauf mention « hypothèse ». Rien n'a été testé en jeu ; aucun jeu lancé.

> **Correction du 2026-11-29, après relecture du code (confirmé statiquement).** Les chauffages électriques ne sont pas
> des moveables posés : `heater_items.txt:8-18` les déclare `ItemType = base:normal`, et `RT client\RC_Heaters\RC_Heaters.lua:191-199`
> ne les reconnaît que comme `IsoWorldInventoryObject` (objet d'inventaire déposé au sol). Le sprite d'un tel objet est
> créé à partir de la texture de l'objet (`IsoWorldInventoryObject.java:422-462`) et ne porte pas le nom
> `appliances_misc_01_24/25`. Un consommateur LiveWire, déclaré par sprite de tuile, ne peut donc pas les décrire : ils
> ne sont **pas facturables** avec l'API actuelle, indépendamment de la question de la coupure. Les mentions
> « moveables » et « sprites de pose » des sections 2b, 7 et 8 sont à lire avec cette correction.
> **Profil livré** : `Profiles/LWC_RealisticTemperature.lua`, climatiseur seul, 500 / 750 / 1000 / 1250 W selon le niveau
> (valeurs validées par l'auteur le 2026-11-29), facturé seulement quand il refroidit (pièce au-dessus de la cible + 0,2 °C,
> demande de l'auteur du même jour), porte `square` sur `RC_AirCon.isPowered` et `notify` sur
> `RC_AirCon.applyAndPublish`. Le supplément de carburant que RT retire lui-même à un générateur vanilla est conservé.

Abréviations : `RT` = `108600\3600401184\mods\RealisticTemperature\42\media\lua\` (chemin de base des fichiers Lua cités).

## 1. Variante chargée en 42.22

- Dossiers présents à la racine du mod : `42/` (avec `mod.info`) et `common/` (textures, `RC_AirCon.tiles`, `texturepacks\RC_AirCon.pack`, scripts). **Pas de `mod.info` à la racine** (confirmé : `ls` de `RealisticTemperature\`).
- `42/mod.info` : `name=Realistic Temperature`, `id=RC_RealisticColdMod`, `author=RedChili`, `modversion=2.4.0`, `require=LuaDigitalWatchUI`, `pack=RC_AirCon`, `tiledef=RC_AirCon 7311`.
- Choix du dossier : règle `E:\pz-source-42.22\java\zombie\ZomboidFileSystem.java:454-466` (`getModVersionDirName`, dossier au plus haut entier <= 42.22). Le dossier `42` est retenu sur `common` (ignoré). **Confirmé dans le code Java ; hypothèse** que `42` est lu comme 42.0 (le journal `console.txt` reste à relever).
- Dépendance dure : `require=LuaDigitalWatchUI` (à ajouter côté profil si on veut le même ordre). Le profil doit viser l'**id** `RC_RealisticColdMod` (`mods = { "RC_RealisticColdMod" }`), pas le nom du dossier `RealisticTemperature`.
- Un autre mod du Workshop, AirCond42 (3784995595), dépend de `RC_RealisticColdMod` (`require=` dans son `42\mod.info`, déjà lu dans `air-conditioner-units.md`). Il n'utilise pas les objets RT : sans lien direct avec ce profil.

## 2. Objets électriques posés

Trois familles d'appareils dans le mod. Seules les deux premières sont électriques.

### 2a. Climatiseur (Air Conditioner) : électrique, IsoObject à tuiles

- Type : **objet posé par recette de construction** (`scripts\RC_TempSimMod\aircon_build.txt`, `entity RCAirConditioner`, `SpriteConfig`, `OnCreate = RC_AirConBuild.OnCreate`). Ce n'est **pas un moveable** : pas de `Mov_` pour le climatiseur. Confirmé.
- Tuiles : `common\media\RC_AirCon.tiles` (tdef `rc_aircon_01`, image `rc_aircon_01.png`, index 0 à 5 décrits : `Indoor Unit` facing S/E, `Indoor Unit Behind` N/W, `Outdoor Unit` S/E, `Outdoor Unit Cutaway` S/E). Confirmé.
- Noms exacts (`AC.TILESET = "rc_aircon_01_"`, `RC_AirConShared.lua:6`; table `AC.SPRITE` l.22-31) :

| Index | Nom | Rôle | Référence |
|---|---|---|---|
| 0 | `rc_aircon_01_0` | face N intérieure, **primaire** | `RC_AirConShared.lua:23`, `AC.PRIMARY_SPRITE` l.33-38 ; build `aircon_build.txt` face N |
| 1 | `rc_aircon_01_1` | face W intérieure, **primaire** | `RC_AirConShared.lua:24` ; face W du build |
| 2 | `rc_aircon_01_2` | face S « Behind » (secondaire) | `RC_AirConShared.lua:25` (`BEHIND_S`) ; build face S (avec _4) |
| 3 | `rc_aircon_01_3` | face E « Behind » (secondaire) | `RC_AirConShared.lua:26` (`BEHIND_E`) ; build face E (avec _5) |
| 4 | `rc_aircon_01_4` | unité extérieure S | `RC_AirConShared.lua:27` ; build face S |
| 5 | `rc_aircon_01_5` | unité extérieure E | `RC_AirConShared.lua:28` ; build face E |
| 6, 7 | `rc_aircon_01_6`, `_7` | variantes « faded » (cutaway) | `RC_AirConShared.lua:29-30` |

- Une unité = **plusieurs tuiles** (intérieure + extérieure), mais la tuile primaire est celle qui porte l'état (`AC.isPrimary`, `RC_AirConShared.lua:140-143`, `AC.EDGE_OF_PRIMARY`). Pour LiveWire, **une seule pièce par unité** serait facturée (`_0` ou `_1`) ; lister `_2` à `_5` multiplierait la facturation. Confirmé statiquement pour la distinction ; le choix des pièces est une décision (section 8).
- Seuls les index 0 à 5 sont décrits dans `RC_AirCon.tiles` ; la correspondance exacte index / tuile reste à confirmer en jeu (hypothèse de l'ordre des `CustomName`).
- **Non électrique** : aucun appareil à combustible dans le cas climatiseur.

### 2b. Chauffages électriques (Electric Space Heater, Compact Space Heater) : électriques, moveables

- Définitions : `client\RC_Heaters\RC_Heaters.lua` l.28-60 (table `RCHeaters.Heaters`), `powerType = "electric"`.
  - `RC_TempSimMod.Mov_RCElectricHeater1` : `generatorDrainPerHour = 0.03` (l.33), `sprite = "appliances_misc_01_24"` (l.37), `heatValue = 16` (l.39), niveaux low/medium/high = 8/12/16.
  - `RC_TempSimMod.Mov_RCElectricHeater2` : `generatorDrainPerHour = 0.02` (l.49), `sprite = "appliances_misc_01_25"` (l.53), `heatValue = 12`, niveaux 6/9/12.
- Items : `scripts\RC_TempSimMod\heater_items.txt` l.8-24 (`item Mov_RCElectricHeater1`, `Mov_RCElectricHeater2`) : **moveables** (préfixe `Mov_`), donc posés comme objets déplaçables. Confirmé pour le nom ; la création du monde à partir de l'item n'est pas tracée (hypothèse : moveable standard).
- Sprites de pose : `appliances_misc_01_24` et `appliances_misc_01_25`. **Ce sont des tuiles vanille** : `common\` ne contient aucune tuile `appliances_misc_*` (seul `RC_AirCon.tiles` est présent). Confirmé.
- Hypothèse : le modèle 3D (`ESpaceHeater1_OFF`, `heater_models.txt`) n'influe pas sur le sprite de pose.
- Chauffages **à combustible, hors LiveWire** : `Mov_RCGasHeater` (`propane`, sprite `appliances_misc_01_26`, l.71), `Mov_RCIndustrialHeater` (`propane`, sprite `appliances_misc_01_27`, drain 0.12). Ne concernent pas LiveWire.
- Pas de watts déclarés : `heatValue` (16, 12, 14, 22) n'a pas d'unité écrite dans le code (hypothèse : puissance thermique interne, non électrique).

### 2c. Autres

- `RC_IndustrialHeaterSpawner.lua` (serveur) : non lu, hors périmètre électrique demandé (hypothèse : spawn d'un chauffage industriel, propane).
- `RC_TempSimMod` (chauffage de véhicule `SimulationBodyTemperatureVehicleHeater.lua`) : hors périmètre.

Recherche de watts : `rg -i "watt|kw"` sur `lua`, `scripts`, `common` : **aucun résultat**. Le mod ne donne aucune puissance électrique.

## 3. Comment chaque appareil teste le courant

### 3a. Climatiseur

- Test principal : `AC.isPowered(square)` (`RC_AirConShared.lua:346-354`) : `square:haveElectricity()` **ou** `square:hasGridPower() and not square:isOutside()`. Fonction **de table globale** `RC_AirCon` (`RC_AirConShared.lua:1` : `RC_AirCon = RC_AirCon or {}`) : **enveloppable** par recherche de champ (`AC.isPowered(...)` appelée à chaque appel).
- Argument : **la case** (`square`), pas l'objet. Confirmé.
- Appelants confirmés :
  - `RC_AirConShared.lua:390` dans `AC.coolingOutput(object)` (shared, donc serveur et client selon l'appelant) ;
  - `client\RC_AirCon\RC_AirConUI.lua:176` ;
  - `client\RC_AirCon\RC_AirConMenu.lua:76` (`local powered = AC.isPowered(primary:getSquare())`).
- **Contournement côté serveur** : `server\RC_AirConServer.lua:85` et `:89` (`replayRuntime`) et `:153` (`drainGenerators`) testent directement `getWorld():isHydroPowerOn()`, `square:hasGridPower()`, `square:haveElectricity()` **sans passer par `AC.isPowered`**. Un enveloppe sur `AC.isPowered` ne couvre donc pas la simulation serveur (chauffage/refroidissement rejoué) ni la consommation de carburant serveur. Confirmé statiquement.
- Autres tests de courant directs : `client\RC_AirCon\RC_AirConGenerator.lua:41` (charge du générateur, `square:haveElectricity()`), `:60` (`not getWorld():isHydroPowerOn()`).
- Côté : fonction shared (`RC_AirConShared.lua`), appels serveur et client, une seule définition.
- Granularité : **la case**, pas l'unité. Plusieurs unités sur une même case partagent le résultat. Un gate `square` devra choisir une machine par case (hypothèse : la primaire).

### 3b. Chauffages électriques

- Test principal : `hasElectricPowerAvailable(object, info)` : `client\RC_Heaters\RC_Heaters.lua:742-756` (fonction **`local`**, confirmé) : `square:haveElectricity()` ou (`square:hasGridPower()` et une pièce `square:getRoom()`).
- **Non enveloppable** : `local function` (pas de champ de table). Ses appelants (l.842, activation autour de l.1322) sont dans le même fichier et utilisent la référence locale. Confirmé.
- Serveur : `server\RC_NetworkServer.lua:539-556` (`_hasElectricPowerAvailable = function(square)`). **Forme sans `local` visible dans l'extrait** : soit une variable de fichier (enveloppable), soit une locale déclarée plus haut. **À vérifier** avant de conclure (hypothèse : locale).
- Activation électrique : `setElectricHeaterActive(object, true)` (appel l.1324), **déclarée `local setElectricHeaterActive` à l.126** puis définie `function setElectricHeaterActive(...)` l.882. Puisque la locale est déclarée avant, la définition l.882 **assigne la locale** : pas de global. Confirmé ; **non enveloppable**.
- Fonctions **globales** (non `local`) dans `RC_Heaters.lua` : `setHeaterActive` (l.1065, branche propane visible l.~1316), `deactivateElectricHeaterDueToPowerLoss` (l.933), `RCHeaters.*` (l.1587 et suivants). Aucune ne teste le courant électrique avant activation ; `RCHeaters.openHeaterUI` (l.2646) et `RCHeaters.createHeaterController` (l.2650) existent mais ne sont pas des portes de courant.
- Côté : **client** (`client\RC_Heaters\`). Le serveur reçoit des commandes (`sendClientCommand`, l.280) et lit l'état (`RC_NetworkServer.lua` ~l.716).

Conclusion 3b : **pas de point d'accroche propre** (ni global, ni champ) pour la décision « allumer si alimenté ». Voir section 7.

## 4. État « en marche » : ModData et synchronisation

### 4a. Climatiseur

- Clé ModData : `AC.MD_KEY = "RCAirCon"` (`RC_AirConShared.lua:5`). Lecture : `AC.readState(object)` (l.~396-400, `object:getModData()[AC.MD_KEY]`). Champs : `state.on` (booléen), `state.power` (niveau low/medium/high/max, l.65-68).
- Écriture : `AC.setState` / commande. Serveur : `primary:transmitModData()` (`RC_AirConShared.lua:468-469`). Client : `sendClientCommand(AC.MODULE, AC.Commands.SET, {...})` (l.479-481). Serveur reçoit via `Events.OnClientCommand.Add(onClientCommand)` (`server\RC_AirConServer.lua:197-198`, seulement si `isServer()`).
- Registre des unités suivies : ModData `RCAirConUnits` (`RC_AirConShared.lua:416`, `ModData.getOrCreate`), `AC.trackedUnits()` l.415.
- Multijoueur : état sur l'objet, transmis par `transmitModData` ; commande client validée côté serveur. Confirmé statiquement.
- Le « en marche » est donc `state.on == true` **et** `AC.isPowered(square)` (`coolingOutput`, l.383-393).

### 4b. Chauffages électriques

- Clés ModData sur le **holder** (item ou objet, `resolveModDataHolder` l.284-294) : `RCElectricActive` (booléen), `RCElectricLastUpdate` (heures), `RCPropaneLastUpdate` (propane).
- Lecture : `isElectricHeaterActive` (l.875-878, `md.RCElectricActive == true`).
- Écriture : `setElectricHeaterActive` (l.882-930) ; `transmitModData` (l.924-928, 982-983). En MP, le client envoie une commande (`sendClientCommand`, l.280) puis le serveur tient l'état (`RC_NetworkServer.lua` ~l.716).
- Minuterie : `RCHeaters` lit `timerEnd` (l.532-562, `_getTimerRunningForSecondsFromModData`). Hors sujet électrique.
- Multijoueur : état sur l'objet ; logique client (`RC_Heaters.lua`) ; contrôle serveur côté `RC_NetworkServer.lua`.

## 5. Puissance et carburant

### 5a. Watts

- **Aucun watt** dans le mod : recherche `watt|kw` nulle sur `lua`, `scripts`, `common`. Le mod ne compte pas l'énergie électrique en W.
- Unités déclarées (chiffres exacts) :
  - Climatiseur `AC.getPowerLevel` (`RC_AirConShared.lua:65-68`) : `low` cooling 6, `generatorDrain` 0.02 ; `medium` 10 / 0.03 ; `high` 14 / 0.04 ; `max` 18 / 0.05. Unités : `generatorDrain` en **litres de carburant par heure** (confirmé par `getGeneratorLoad` l.~70 : `totalLph`, et `RC_AirConGenerator.lua`).
  - Chauffage électrique 1 : `generatorDrainPerHour = 0.03` (L/h), `heatValue 16` ; chauffage électrique 2 : `0.02` L/h, `heatValue 12`.
- Estimation de watts : **aucune source dans le mod**. Toute valeur W sera une **hypothèse** (ex. climatiseur 1000 à 1500 W, chauffage électrique 1000 à 1500 W), à décider par l'auteur.

### 5b. Consommation de carburant du générateur vanilla

- Oui, le mod **retire lui-même du carburant** au générateur, en parallèle de la consommation vanille :
  - Serveur, à chaque minute : `Events.EveryOneMinute.Add(drainGenerators)` (`server\RC_AirConServer.lua:201-202`, si `not isClient()`) ; retrait `generator:setFuel(max(0, fuel - drain))` (l.157) avec `drain = AC.getPowerLevel(state.power).generatorDrain * elapsed` (l.156). Condition : `not hydroOn` et `state.on` et `square:haveElectricity()` (l.153). Rattrapage plafonné à 168 h (`MAX_CATCH_UP_HOURS`, l.11).
  - Client, chauffages : `updateElectricGeneratorFuel` (`RC_Heaters.lua:806-850`) : `drainPerHour > 0 and not isHydroPowerOn() and hasElectricPowerAvailable` (l.842), puis `newFuel = fuel - drainPerHour * elapsed` (l.845). **Limité au solo** (`isSinglePlayerLocal()`, l.807) ; appelé depuis `Events.EveryOneMinute` côté client (l.2361-2362, guard `DEBUG_DISABLE_HEATER_CLIENT_BRIDGE`) et l.2286, 2422.
  - Chauffages, serveur MP : `_updateElectricHeaterGeneratorDrain` (`RC_NetworkServer.lua`, ~l.925). **Appelant non vérifié** dans cette passe.
- **Risque de double facturation** (confirmé pour la logique, hypothèse pour l'effet) : LiveWire brûle déjà du carburant pour ce qu'il facture (`LiveWire\...\server\LiveWire\LW_Backup.lua:232-238`, « extra » brûlé en plus du vanille ; `:260`). Si le profil enregistre les climatiseurs / chauffages, **LiveWire brûlera pour leur charge et RT brûlera encore** via ses propres drains (5b). Il faut alors **désactiver le drain RT** (correctif de source) ou accepter le doublon.
- Vanille : le mod calcule `generator:getTotalPowerUsing()` (`RC_AirConServer.lua:99`, `replayRuntime`) pour rejouer la consommation ; il n'ajoute pas d'appareil vanille. Les climatiseurs ne sont pas des appareils vanille de consommation (objets IsoObject sans `powerUsing` déclaré : hypothèse).

### 5c. Réaction au réseau public

- `getWorld():isHydroPowerOn()` (hydro public) est lu partout :
  - climatiseur : `RC_AirConServer.lua:85` (`gridPowered`), `:140` (`hydroOn`), `RC_AirConGenerator.lua:60` ; **si hydro ON, pas de drain de carburant** (`:153`) ;
  - chauffages : `isHydroPowerOn()` l.762-765 ; drain seulement si hydro OFF (l.842) ; `runtime.gridPowered` (l.2442).
- `square:hasGridPower()` : climatiseur `AC.isPowered` (l.353) ; chauffage `hasElectricPowerAvailable` (l.751, avec une pièce obligatoire).
- LiveWire fournit l'électricité par son propre réseau (`LW_Computer.lua:74` utilise `sq:haveElectricity() or (sq:hasGridPower() and sq:getRoom() ~= nil)`) ; **hypothèse** : `haveElectricity()` des cases reste le signal que le mod lit, LiveWire étant la source de vérité quand il est actif. Non vérifié dans ce rapport (pas de relecture de `LW_Demand` / `LW_Network`).

## 6. Multijoueur

- Logique d'alimentation des **climatiseurs** : test shared (`AC.isPowered`, client et serveur) ; **décision de consommation et simulation sur le serveur** (`server\RC_AirConServer.lua`, guards `isServer()` l.197 et `not isClient()` l.201). Le client ne fait que l'affichage et les commandes.
- Logique des **chauffages** : **client** (`client\RC_Heaters\RC_Heaters.lua`), avec drain de carburant **solo seulement** côté client (l.807) ; côté MP, le serveur porte le drain (`RC_NetworkServer.lua`, appelant à confirmer).
- `server\` est chargé aussi par un client MP (règle du `AGENTS.md`) : `RC_AirConServer.lua` s'enregistre `if isServer()` (l.197-198) et `if not isClient()` (l.201-202). Le profil devra donc utiliser `side = "server"` seulement pour les correctifs réellement serveur.
- Cible : **serveur dédié Linux** : casse exacte de `RC_AirCon`, `RC_Heaters`, `RC_TempSimMod`, `RC_AirConServer.lua`, etc. Les chemins du profil devront reprendre la casse exacte (`RC_AirCon/RC_AirConShared.lua` cité ci-dessus).

## 7. Verdict

**À profiler : partiellement, avec deux blocages.**

- **Climatiseurs** : faisable, **enveloppable** (`RC_AirCon.isPowered`, table globale, appel par champ). Limites :
  1. la porte est sur la **case** (`kind = "square"`) : pas d'unité unique ; plusieurs unités sur une case partagent la réponse ;
  2. `AC.isPowered` n'est **pas** utilisé par le serveur pour la simulation (`RC_AirConServer.lua:85-98`, `:153`) : la coupure LiveWire ne couvrira pas le refroidissement rejoué ni la consommation de carburant serveur ;
  3. **double facturation de carburant** (5b) si le drain RT reste actif.
- **Chauffages électriques** : **non enveloppables** en l'état (`hasElectricPowerAvailable` local, l.742 ; `setElectricHeaterActive` local, l.126-882). Pistes :
  - **correctif de source** (ADR-006 `LWC_SourcePatch`) sur `client/RC_Heaters/RC_Heaters.lua`, remplacement de la déclaration de `hasElectricPowerAvailable` par un appel à `LiveWireCompat.…` (même mécanisme que le correctif Artel). Fragile : dépend du texte exact, et la version 42.22 peut le changer ; et il faut que la copie du fichier soit dans notre mod (même chemin relatif) avec `loadModAfter=RC_RealisticColdMod`.
  - ou un gate `custom` qui installe une garde sur un autre point d'entrée (à identifier : aucun trouvé).
- **Pas de watts** : il faut une estimation d'auteur (hypothèse).
- **Pas de consommateur existant** : LiveWire ne compte pas aujourd'hui ces objets. `LW_ApplianceFamilies.lua:58-83` : les classes RT (`IsoObject` sans conteneur `fridge`/`freezer` ni `FUEL_AMOUNT` connu) ne matchent aucune famille ; `hasFuelAmount` (l.35) dépend de la propriété de sprite, non vérifiée pour `appliances_misc_01_24/25` (hypothèse : absente).

Risques (fonctions locales non enveloppables, logique par image) : `RC_AirConCutaway.lua:133` utilise `Events.OnTick.Add(onTick)` côté client (animation, pas de test de courant) ; `RC_AirConCutaway` et `RC_DrinkHooks.lua:72` sont des boucles par image. **Aucun** test de courant sur chaque image n'a été trouvé ; à vérifier avant d'enveloppe.

## 8. Profil proposé (non créé) et décisions

Fichier cible (non créé) : `Contents\mods\batman_LiveWireCompatibility\42.21\media\lua\shared\LiveWireCompatibility\Profiles\LWC_RealisticTemperature.lua`

```lua
-- LiveWire Compatibility: Realistic Temperature (Workshop 3600401184, mod id RC_RealisticColdMod).
-- Analysis: docs/annexes/recherches/realistic-temperature.md. Watts are not in the mod: guesses only.
-- The AC gate wraps RC_AirCon.isPowered (square-level). The heaters have no wrappable test (local):
-- their profile needs a source patch or a custom gate (not written here).
require "LiveWireCompatibility/LWC_Profiles"

LiveWireCompat.Profiles.add({
    name = "RealisticTemperature",
    workshop = "3600401184",
    mods = { "RC_RealisticColdMod" },
    consumers = {
        { id = "RCAirConditioner",
          sprites = { "rc_aircon_01_0", "rc_aircon_01_1" },   -- primary pieces only (hypothesis: one per unit)
          watts = 1000,                                       -- HYPOTHESIS, not in the mod
          running = function(o)
              local md = o:hasModData() and o:getModData() or nil
              local state = md and md.RCAirCon
              return state ~= nil and state.on == true
          end },
        -- Electric heaters: not profiled yet (local power test, see section 7).
    },
    gates = {
        { kind = "square", path = "RC_AirCon.isPowered", arg = 1, consumer = "RCAirConditioner" },
    },
})
```

Preuves et hypothèses par ligne :
- `name`, `workshop`, `mods` : `42\mod.info` (confirmé).
- `sprites` `rc_aircon_01_0`, `_1` : `RC_AirConShared.lua:23-24`, `AC.isPrimary` l.140-143 (confirmé) ; l'idée « une pièce par unité » est une hypothèse de conception.
- `running` : `AC.readState` / `MD_KEY = "RCAirCon"`, `state.on` (confirmé, `RC_AirConShared.lua:5`, l.~396-400) ; `AC.coolingOutput` l.383-393 (confirmé).
- `watts = 1000` : **hypothèse** (aucune source dans le mod).
- `gates` : `RC_AirCon.isPowered` table globale et appel par champ (`RC_AirConShared.lua:1`, l.346, :390) (confirmé) ; **effet réel** limité au client et à `coolingOutput` (section 7).
- Chauffages : **non profilés** (`hasElectricPowerAvailable` local, `RC_Heaters.lua:742`) ; sprites `appliances_misc_01_24`, `_25` (confirmés), watts (hypothèse).

Décisions à faire prendre à l'auteur (une à la fois, trois options fermées) :
1. **Watts** des climatiseurs et des chauffages électriques (aucune donnée dans le mod). Options : 1000 W ; 1500 W ; autre (à donner).
2. **Drain de carburant de RT** : le conserver (double facturation avec LiveWire) ; le supprimer par correctif de source ; ne pas profiler les climatiseurs au générateur.
3. **Chauffages électriques** : correctif de source sur `RC_Heaters.lua` (ADR-006) ; porte `custom` à définir ; ne pas profiler pour l'instant.
4. **Pièces facturées** du climatiseur : primaire seule (`_0` ou `_1`) ; une par unité (`_0` et `_1` si les deux faces sont des unités distinctes, à confirmer en jeu).

Points à confirmer en jeu (non vérifiés, aucun test lancé) : correspondance index/tuile de `RC_AirCon.tiles` ; présence de `FUEL_AMOUNT` sur `appliances_misc_01_24/25` ; appelant de `_updateElectricHeaterGeneratorDrain` (`RC_NetworkServer.lua` ~l.925) ; forme `local` ou globale de `_hasElectricPowerAvailable` (`RC_NetworkServer.lua:539`) ; comportement de `LW_Demand` / `LW_Network` avec `haveElectricity` sur les cases RT.

## Compatibilités vérifiées

Aucune vérifiée en jeu.

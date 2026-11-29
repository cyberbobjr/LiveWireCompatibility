# Central Heating Boilers (Workshop 3796922453, id CentralHeatingBoilers)

Analyse statique, **confirmée statiquement** sauf mention « hypothèse ». Copie Workshop en lecture seule : `108600\3796922453\mods\CentralHeatingBoilers\`. Version du mod : 0.3.91 (`mod.info`). Rien n'a été testé en jeu ; aucun fichier autre que ce rapport n'a été créé ou modifié.

## 1. Variante chargée en 42.22

- Dossiers présents : `42.20/` et `common/` (`common/media/spriteModels.txt` seulement), plus `mod.info` racine. Le `mod.info` de `42.20/` contient `versionMin=42.20.0`, `modversion=0.3.91`, `pack=chb_boilers_01`, `tiledef=chb_boilers_01 511`.
- Règle de choix : `E:\pz-source-42.22\java\zombie\ZomboidFileSystem.java:454-466` (`getModVersionDirName`) retient le dossier de version le plus haut, inférieur ou égal à 42.22. Le seul dossier versionné est `42.20/` : **`42.20/` est la variante chargée en 42.22**, `common/` étant chargé en plus.
- Dépendances : **aucun `require=`** dans le `mod.info` (confirmé). Dépendances optionnelles détectées à l'exécution : `RC_RealisticColdMod` (Realistic Temperature, `CHB_Shared.lua:1156-1158`, pont `CHB_RTBridge.lua`) et `LGExtendedElectricity` (`CHB_Shared.lua:1122-1124`, `1162-1173`).

## 2. Objets posés qui demandent du courant

Trois classes de chaudières (`CHB_Shared.lua:220-268`, `CHB.BOILER_VARIANTS`), toutes sans pompe ni thermostat en objet propre (aucune occurrence de `pump`/`thermostat` dans `media/scripts` ; le thermostat est une consigne stockée en ModData `CHB_Target`, réglée par l'interface).

| Classe | Item | Type d'objet posé | Sprites (faces) | Énergie |
|---|---|---|---|---|
| Industrielle (`industrial`) | `CHB.BoilerUnit` (`scripts/CHB_Items.txt:3-10`, sans `WorldObjectSprite`) | multi-cases construit en code : empreinte `CHB.DEFAULT_BOILER_FOOTPRINT` (`CHB_Shared.lua:75-78`) | `industry_02_74` (0,0), `industry_02_75` (1,0), `industry_02_72` (0,1), **`industry_02_73` (1,1, marqueur `CHB.BOILER_MARKER_SPRITE`, `CHB_Shared.lua:7`)** | combustible (générateur), voir plus bas |
| Résidentielle « Fat Man » (`medium`) | `CHB.BoilerUnitMedium` | tuile `chb_boilers_01` (tiledef, `chb_boilers_01.tiles.txt`, groupe `Home`) | `chb_boilers_01_1` (S), `_8` (O), `_9` (N), `_10` (E) ; ombre au sol `_3` (`FloorOverlay`) | idem |
| Résidentielle « Little Boy » (`compact`) | `CHB.BoilerUnitCompact` | tuile `chb_boilers_01` (groupe `Compact`) | `chb_boilers_01_0` (S), `_5` (O), `_6` (N), `_7` (E) ; ombre `_4` | idem |

- Tuile de collision : `chb_boilers_01_2` (« reserved transparent », `tiles.txt` l.34-38 ; `CHB_Shared.lua:20`). Tuiles non consommatrices : `_2`, `_3`, `_4`.
- Les tuiles `_0/_1` sont aussi listées en `CHB.BOILER_RUNTIME_SPRITE_*` (`CHB_Shared.lua:18-19`) et les rotations en `CHB.BOILER_FACING_SPRITES` (`CHB_Shared.lua:26-29`).
- Rendu 3D des résidentielles : `common/media/spriteModels.txt` (modèles `BoilerCompact_Tile*`, `BoilerMedium_Tile*`), la tuile reste le sprite logique.
- Pas de `WorldObjectSprite` pour l'industrielle : son nom de sprite n'est donc pas dans `scripts/`. **Hypothèse** : `industry_02_72..75` sont des tuiles vanille (le mod ne les déclare pas et `CHB.isBoilerMarker` teste `industry_02_73`). Non retrouvées dans `E:\pz-source-42.22` (les tuiles sont dans des packs binaires) ; à confirmer dans `media\`.

**Énergie des trois classes (confirmé statiquement)** : aucune chaudière n'a de carburant propre (ni fioul, ni gaz, ni bois). Elles brûlent le **carburant du générateur** qui les alimente (`CHB_Server.lua:525-528` : `gen:setFuel(gen:getFuel() - fuelRate * hours)`). Le mod ne compte **aucun watt** et ne modélise ni pompe ni commande électrique. L'électricité n'intervient que comme **test de présence de courant** (voir §3 et §5).

## 3. Comment le mod teste le courant

Fonction de décision : `getPower(obj)` (`server/CHB/CHB_Server.lua:393-409`), **`local function`**, appelée depuis `processBoiler` (`:467`, `local function` l.415). Ordre :

1. `hasGridPower(obj)` (`CHB_Server.lua:377-391`, **`local function`**) : `pcall(obj:hasGridPower())` (l.384) puis `pcall(getWorld():isHydroPowerOn())` (l.388). Résultat `"grid"`.
2. Générateur : `cachedGeneratorFor(obj)` (l.358-371, **local**) puis `findGeneratorFor` (l.248-276, **local**) : boucle sur `IsoGenerator` dans un rayon `CHB.GENERATOR_SCAN_RADIUS = 20` (`CHB_Shared.lua:125`) et `zz` ±3, filtré par `o:isActivated()`, `o:isConnected()`, `o:getFuel() > 0`, puis **`IsoGenerator.isPoweringSquare(xx, yy, zz, bx, by, bz)`** (l.264, appel Java statique par recherche de champ à chaque appel). Résultat `"generator"`.
3. LG Extended Electricity (`findLGGeneratorFor`, l.283-338, local ; appelé seulement si `CHB.usesLGPower()`, l.365, recherche de champ). Résultat `"generator"` via `"lg"`.
4. `"external"` si `CHB.allowsExternalPower()` (l.401, recherche de champ) et `sq:haveElectricity()` (l.404, `pcall`). Sinon `"none"`.

Tests de courant : `obj:hasGridPower()` (méthode Java, `IsoObject.java:6233`), `getWorld():isHydroPowerOn()` (`IsoWorld.java:3117`), `sq:haveElectricity()` (`pcall`, l.288 et l.404), `IsoGenerator.isPoweringSquare` (`IsoChunk.java:4778` l'utilise aussi, vanille).

Côté : **serveur** (la décision est prise dans `processBoiler`, planifiée par `Events.EveryOneMinute`, `CHB_Server.lua:1092`). Voir §6 pour le client.

Ce qui peut être enveloppé (chemin global + recherche de champ à chaque appel) :
- `CHB.usesLGPower` (l.365), `CHB.allowsExternalPower` (l.401) : appelés par nom de champ, donc enveloppables. **Mais** ils ne couvrent que les branches LG et « external » ; la branche réseau et la branche générateur vanille passent par des fonctions `local`.
- `IsoGenerator.isPoweringSquare` (l.264) : enveloppable seulement si Kahlua accepte de remplacer un champ de classe Java statique. **Hypothèse, non vérifiée**, et hors des usages du mod (il s'agit de la fonction vanille partagée).
- `obj:hasGridPower()` (l.384) : méthode d'objet Java ; pas d'enveloppe propre depuis Lua sans toucher la métatable Java. Hypothèse.

Non enveloppables : `getPower`, `hasGridPower`, `findGeneratorFor`, `cachedGeneratorFor`, `findLGGeneratorFor`, `processBoiler` (toutes `local function`).

## 4. État « en marche »

Clés ModData écrites par le serveur (`CHB_Server.lua`, `processBoiler` l.415-534, puis `obj:transmitModData()` l.533) :
- `CHB_Connected` (raccordée, `:688`, `:616`, `:427`), `CHB_Enabled` (interrupteur, `:695-701` dans la commande de bascule). Écrites aussi dans `CHB_Shared.lua:946-947, 1802-1803, 2000-2001` (hypothèse : nettoyage et déplacement).
- **`CHB_Heating`** (`:496` : `canHeat and (indoor < effectiveTarget - hysteresis or hasDoorLeak)`) : c'est l'état « en marche » réel, qui dépend de `power ~= "none"`, de l'horaire, de l'eau et de l'état.
- `CHB_Power` (`:497`, valeurs `grid`/`generator`/`external`/`none`), `CHB_PowerVia` (`:501`, `vanilla`/`lg`), `CHB_GeneratorX/Y/Z` (`:512-518`), `CHB_FuelRate` (`:505`), `CHB_Load` (`:504`), `CHB_Water`, `CHB_Condition`, `CHB_Target`, `CHB_EffectiveTarget`, `CHB_IndoorTemp`, `CHB_OutsideTemp`.
- Côté client, `CHB_RTBridge.lua:184,187` n'écrit `CHB_SimTemp`/`CHB_Heating` que `if not (isClient and isClient())` : l'auteur sait qu'un client MP ne doit pas écrire ces clés.

Multijoueur : `obj:transmitModData()` est appelé à chaque passage (l.533). L'état est donc synchronisé vers les clients par la ModData vanille, à condition que la logique tourne sur le serveur (voir §6).

## 5. Puissance et carburant

- **Aucun watt** dans le mod (recherche `watt` et `W` sans chiffre). La description Steam ne donne pas non plus de valeur.
- Consommation de carburant (par heure de jeu, en unité du `getFuel()` du générateur, unité exacte **hypothèse** : pourcentage vanille), `CHB.powerProfile` (`CHB_Shared.lua:2166-2183`) :
  - mode 1 : `0.80 + 2.20 × load` ; mode 3 : `0.04` ; autres : `0.04 + 0.06 × load` ; `load = clamp((cible − extérieur) / 35, 0, 1)` (l.2167) ;
  - multiplié par l'échelle de la classe : **industrielle 1.00, Fat Man 0.50, Little Boy 0.25** (`CHB_Shared.lua:231, 247, 263`) ; eau et usure ont aussi leurs échelles (`waterRateScale`, `wearRateScale`) ;
  - multiplié par le facteur de fuite des portes extérieures ouvertes (`CHB_Server.lua:482-485`, `CHB.DOOR_LEAK_FUEL_PERCENT_PER_DEGREE = 2.5`, `CHB_Shared.lua:189`).
- **Double facturation** : CHB ne passe pas par LiveWire et brûle le carburant lui-même (`CHB_Server.lua:525-528`). Le mod le déclare explicitement (`CHB_Client.lua:540-542` : « manual generator fuel drain »). LiveWire, pour sa part, ne brûle que la part de son budget que le moteur ne brûle pas déjà (`LW_Backup.lua:231-238`, `getTotalPowerUsing`) et ne connaît pas la chaudière (aucune occurrence de `boiler`/`CHB` dans `batman_LiveWire\42.21\media\lua`). **Confirmé statiquement** : il n'y a pas de double facturation du même carburant par les deux mods, mais la chaudière brûle du carburant **hors du budget LiveWire**.
- `power == "external"` : le carburant n'est pas brûlé (`CHB_Server.lua:490`).
- **Réseau public et coupure** :
  - le réseau public (`hasGridPower` / `isHydroPowerOn`) rend la chaudière gratuite (`power = "grid"`, aucune consommation, l.525 n'est pas atteint) ;
  - `ElecShutModifier` n'intervient **pas** dans la coupure : `CHB.getDaysSinceElectricityShutoff()` (`CHB_Shared.lua:388-415`) lit `opts:getElecShutModifier()` et `TimeSinceApo` pour calculer le **vieillissement** du système ; la fonction est appelée à `CHB_Shared.lua:427`. (Lecture partielle de l'appelant : contexte « vieillissement » présumé, à confirmer.) Après la coupure, seul le générateur fournit le courant.

## 6. Multijoueur

- `media/lua/server/CHB/CHB_Server.lua` est chargé aussi par un **client MP** (règle du projet). Le fichier enregistre sans garde : `Events.LoadGridsquare.Add(scanSquare)` (l.1089), `Events.EveryOneMinute.Add(eachOneMinute)` (l.1092). `registerBoiler` (l.5-16), `scanSquare` (l.224-246), `eachOneMinute` (l.536-538) et `processBoiler` n'ont **aucune** garde `isServer()`/`isClient()`.
- **Confirmé statiquement** : sur un client MP, `scanSquare` peut enregistrer des chaudières dans `CHBServer.boilers`, puis `processBoiler` tourne aussi sur le client (il écrit la ModData et appelle `gen:setFuel`, `:527`). **Hypothèse** : le client calcule un état local qui peut diverger du serveur ; à vérifier en MP.
- `CHB_Client.lua:759` et `:794` ne lisent `CHBServer.boilers` que si l'on n'est pas client : l'auteur évite la double logique côté client dans ces deux endroits seulement.
- Pour un profil LiveWire : une porte `side = "server"` ne serait pas installée sur un client MP, et une porte `side = "client"` ne couvrirait pas le calcul serveur. Toute porte doit viser le serveur (autorité) ou être double. Cible réelle : serveur dédié Linux, casse exacte des chemins.

## 7. Verdict

**Ne pas profiler en l'état.** Raisons :

1. **Aucune porte propre** : la décision « alimentée ? » est dans des `local function` (`getPower`, `hasGridPower`, `processBoiler`). Les seuls points appelés par champ (`CHB.allowsExternalPower`, `CHB.usesLGPower`) ne couvrent pas la branche réseau ni la branche générateur vanille.
2. **Pas de consommation en watts** : le mod ne consomme pas d'électricité décrite. Un profil « watts » n'a donc pas de valeur sourcée ; il faudrait une décision (voir §8).
3. **Carburant hors budget** : la chaudière brûle le générateur sans passer par LiveWire. Un profil doit choisir si LiveWire doit gérer ce carburant (ce qui impose de modifier le mod, interdit dans le Workshop) ou non.
4. **MP** : la logique tourne aussi côté client (§6), donc une porte serveur est nécessaire et non vérifiée.

Risques si l'on profile malgré tout : enveloppe sur `IsoGenerator.isPoweringSquare` (fonction Java statique, hypothèse), enveloppe sur des fonctions locales (impossible), divergence MP (hypothèse).

## 8. Profil proposé (brouillon, NON créé)

Fichier cible éventuel, non créé : `Contents\mods\batman_LiveWireCompatibility\42.21\media\lua\shared\LiveWireCompatibility\Profiles\LWC_CentralHeatingBoilers.lua`.

```lua
-- Brouillon, non créé. Voir docs/annexes/recherches/central-heating-boilers.md.
require "LiveWireCompatibility/LWC_Profiles"

LiveWireCompat.Profiles.add({
    name = "CentralHeatingBoilers",
    workshop = "3796922453",
    mods = { "CentralHeatingBoilers" },
    consumers = {
        -- Résidentielles : watts = DÉCISION D2 (le mod ne donne aucun watt).
        { id = "CHBCompact",
          sprites = { "chb_boilers_01_0", "chb_boilers_01_5", "chb_boilers_01_6", "chb_boilers_01_7" },
          watts = nil, -- DÉCISION D2
          running = function(o) local md = o:getModData(); return md and md.CHB_Heating == true end },
        { id = "CHBMedium",
          sprites = { "chb_boilers_01_1", "chb_boilers_01_8", "chb_boilers_01_9", "chb_boilers_01_10" },
          watts = nil, -- DÉCISION D2
          running = function(o) local md = o:getModData(); return md and md.CHB_Heating == true end },
        -- Industrielle : un seul sprite pour l'empreinte 2x2 (marqueur). Hypothèse : tuile vanille.
        { id = "CHBIndustrial", sprites = { "industry_02_73" },
          watts = nil, -- DÉCISION D2
          running = function(o) local md = o:getModData(); return md and md.CHB_Heating == true end },
    },
    gates = {}, -- aucune porte sûre : voir §3 et §7
})
```

Preuves : sprites de `CHB_Shared.lua:18-29` et `chb_boilers_01.tiles.txt` (confirmé) ; `industry_02_73` comme marqueur (`CHB_Shared.lua:7`, confirmé) mais tuile vanille (hypothèse) ; `running` lit `CHB_Heating` écrit serveur `CHB_Server.lua:496` (confirmé) ; absence de watts (confirmé). Un `running` sur une donnée ModData écrite côté serveur reste à valider en MP.

## Décisions à faire prendre à l'auteur

- **D1** : faut-il que LiveWire gère ces chaudières ? Options à présenter en trois choix fermés : (a) ne pas profiler, la chaudière garde son propre carburant ; (b) profil avec watts de commande seuls, carburant toujours brûlé par CHB ; (c) modifier le mod pour que le carburant passe par LiveWire (non possible ici : le Workshop est en lecture seule).
- **D2** : valeur en watts si un profil est fait (aucune valeur dans le mod ; estimation à proposer et à marquer comme telle).
- **D3** : confirmer dans `media\` que `industry_02_72..75` sont des tuiles vanille et leur face de référence (hypothèse).
- **D4** : confirmer en jeu la liste des sprites des faces et le comportement MP du client (non testé ici).

Limites : aucune exécution, aucun test en jeu, aucun fichier du Workshop modifié. Une lecture partielle de `CHB_Shared.lua` (lignes ciblées seulement) et de `LW_ApplianceFamilies.lua` (l.20-84).

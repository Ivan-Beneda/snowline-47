# Červená výhybka · Red Switch

**Snowline 47, version 1.2.0 · 27 December 2026**

Vietor strhol drôt pod hvezdárňou a Nora pripravuje poštový balón. Prvá zastávka je pri píle. Dohodni sa, čo naložíš. Pri sklade sa ešte môžeš rozhodnúť, či radšej rozkúriš v peci alebo opravíš telefón. Ďalší cestujúci sa ozve podľa toho, čo v sklade naozaj zostalo.

![Pri píle čaká žeriav. Vodič sa rozhoduje, čo vyloží.](pila.webp)

## Prvá zásielka

1. V úvode stlač **N**. Vyber **Nová zmena**. Po dokončení spiatočnej jazdy ťa do služby vezme aj Jarov lístok.
2. Cez **2** si na nástupišti vyzdvihni pečiatku. Založ lístok, stlač **1** a sľúb Jarovi pec. **I** otvorí nákladný list. V samostatnej hre máš po tomto rozhovore tri batérie a dva káble.
3. **3** ťa zavedie do kabíny. Potvrď odchod. Najprv stlač **medzerník**, až potom **T**. Pred odbočkou sa zmení poloha výhybky. Asistent zastaví pri píle.
4. Odovzdaj dve batérie cez **1**. Pozri sa na žeriav a stlač **T**. Keď sa rozsvieti zvonček, zazvoň raz. Pri správnom dojazde na Brezové si splnil prvý sľub. Ela si vôňu čaju pamätá.
5. Pre **telefón** nalož aj vylož káble cez **2**. Na výzvu vypni ťah. Sleduj ukazovateľ nad pravou páčkou. Aspoň 80 % mosta treba prejsť bez ťahu. Zapni ho, keď uvidíš výzvu.

Na ďalšej stanici chýba materiál? Každá dvojica pečiatok dá jednu súpravu. Keď zostane posledný kus potrebného druhu, sklad doplní druhý zo súpravy. Dva chýbajúce kusy nenahradí. Cez **3** sa dá sklad vynechať. Nech vozíš čokoľvek, cez **P** môžeš zopakovať úsek od odchodu zo stanice.

## Running the line

Press **N** on the title screen to start a separate day shift. You can also take it on from the [Valley lights](valley-lights.md) ending. Jaro leaves an extra battery for the clock ending, a reel of cable for the square ending and a repair kit for three or more relit stations. Your climb and descent stay available. The [opening conversation](../Game/wire.gd) follows the lantern choice.

An order adds one matching item to the flat wagon. Each depot needs two. **Space** sets the points before departure. Use **T** to latch traction. The driving assistant takes you into the bay. **1** installs a heater, **2** repairs a telephone and **3** passes without a delivery. With manual braking, stop within four map metres of the loading mark at less than 0.32 m/s. The window on the dashboard switches from the next depot to the next station after the stop.

| Outbound from | Siding | Switch locks | Loading mark | Heater test | Cable test |
| --- | --- | ---: | ---: | --- | --- |
| Dolinky | Píla · Sawmill | 32 m | 84 m | Ring once | Coast 80% of 141–218 m |
| Brezové | Mlyn · Mill | 398 m | 465 m | Ring twice | Coast 80% of 568–677 m |
| Podhodiny | Hájenka · Lodge | 838 m | 891 m | Ring once | Coast 80% of 955–1,046 m |
| Modré pleso | Sonda · Balloon shed | 1,290 m | 1,394 m | Ring twice | Coast 80% of 1,522–1,640 m |

Distances are positions on the [fictional centreline](../Game/line.gd), counted from Dolinky. The switch closes six metres before the turnout begins. A smooth lateral offset reaches 5.6 m beside the loading platform. The wheels follow the extra length of the siding. The [driving code](../Game/trip.gd) integrates only the part of a coasting step that actually lies within the span. Neither waiting beside a bridge nor switching traction repeatedly adds charge.

A heater affects the stop tolerance on subsequent sections. A telephone widens the signal window. A repair can succeed even if you promised a different one. The next passenger comments on the equipment installed. To keep the promise and earn its 220 points, take the branch, install the agreed type, finish the bell or coasting test and stop within the station zone. After a missed branch the arrival report and the waybill distinguish a skipped depot from a failed promise.

![Nákladný vozeň za električkou na moste nad riekou.](most.webp)

## Eight possible endings

The two final decisions correspond to a warm gathering or a call with Jaro. Read each column from the top and apply the first matching row. The count in the waybill records completed repairs. A delivery is provisional until the next arrival.

| Condition | Gather at the stove | Read the letters by phone |
| --- | --- | --- |
| Fewer than three repairs | Jedna šálka · One cup | Odkaz po vetre · Wind post |
| Fewer than two repairs of the chosen kind | Prázdne lavice · Empty benches | Teplé slová · Warm words |
| Fewer than two of the other kind or fewer than three promises | Miesto pri okne · Window seat | Obsadené · Line busy |
| Two of each kind with three or four promises | Piata stolička · A fifth chair | Linka ostáva · Stay on the line |

The [shift ledger](../Game/relief.gd) resolves these rules. A heater, phone, phone, heater run with four successful stops and a telephone call earns the last ending. A driver who completes the same physical repairs but breaks two promises gets a different scene.

## What survives a restart

**R** reopens the return service. **N** and **Resume** open the freight service. A live session can resume at the van. Reopening the application returns to the last saved station. A new ascent can replace the old summit without changing an existing return. Existing version 1 climb records still load.

| Local file in Godot’s user directory | Contents |
| --- | --- |
| `snowline47.json` | Climb and preferences including assistance, language, detail, motion and sound |
| `snowline47-valley.json` | Summit at the time of departure, return decisions, results, lamps, charges and stamps |
| `snowline47-switch.json` | Handover from Jaro, promises, committed repairs, measured signals, charges and stamps |

[Ledger](../Game/ledger.gd) builds a fresh trip, replays station choices in order, recalculates rewards, issues supplies and accounts for kits when each stamp became available. A corrupt file for one service leaves other services readable. [Storage](../Game/storage.gd) caps incoming file sizes, checks writes and keeps the current trip in memory if a write fails. A failed write can still lose the last checkpoint. The files are ordinary local data. The game has no account, public leaderboard, cross-device backup or transfer of personal information. A private window or cleared browser storage can lose a journey.

### Browser saves

The web player writes a small synchronous copy of each of the three records to `localStorage` while Godot writes its usual `user://` files through IndexedDB. This covers the gap between arriving and the browser completing the file write. The two copies use identical JSON, capped at 8,191 bytes. A local revision counter orders each pair. A file from an older release has revision zero. When the copy is older or the revision numbers match, the normal file wins. Abandoning a high score to start again is an intentional newer save.

Storage policy or a full quota can block the synchronous copy. Godot can then finish writing the ordinary file while the page stays open. If neither mechanism is available, closing the page loses unsaved progress. Play in a single tab. The counter does not resolve simultaneous changes in several tabs or merge independent games.

## Art and verification

[The Blender workshop](../art/railcar/red_switch.py) builds the flat wagon, separate batteries and cable reels, the depot and a striped mail balloon. [Open the scene](../art/railcar/RedSwitch.blend) or rebuild into a fresh output directory with Blender 5.3.1.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python art/railcar/red_switch.py -- dist/modely
node --test tests/workshop.test.mjs
```

The five self-contained GLBs have 42 meshes and 9,432 triangles in total. [Freight](../Game/freight.gd) places the flat wagon and visible stock and animates the crane. [The loading bay](../Game/yard.gd) follows the switch and updates the depot equipment. The two tracking shots in the [30-second reel](../Game/tests/switch_reel.gd) use custom camera positions over an actual trip. The remaining shots use game cameras. That reel has no audio. [Slovak captions](switch.sk.vtt) and [English captions](switch.en.vtt) describe the nine shots.

The [build notes](build.md) cover both platforms, the release files, the automated checks and the scope of the tests. The line, equipment and characters are fictional. This portfolio game was developed with AI assistance.

### Design references checked 27 December 2026

- [Godot web persistence](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), the [Emscripten filesystem](https://emscripten.org/docs/api_reference/Filesystem-API.html) and [MDN Web Storage](https://developer.mozilla.org/en-US/docs/Web/API/Web_Storage_API) informed the two save paths. The browser checks include [write quota errors](https://developer.mozilla.org/en-US/docs/Web/API/Storage/setItem) and [storage restrictions](https://developer.mozilla.org/en-US/docs/Web/API/Window/localStorage).
- The [GDC overview of branching decisions](https://www.gdcvault.com/play/1023409/All-Choice-No-Consequence-Efficiently) informed the difference between a local response and a decision that changes the ending. The script brings both delivery routes to the same next platform and varies the first line there.
- [Godot model formats](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) and [user data paths](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html) informed the asset and checkpoint workflows.
- [Xbox Accessibility Guideline 107](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/107) and the [remapping guidance](https://gameaccessibilityguidelines.com/allow-controls-to-be-remapped-reconfigured/) informed one-tap traction, alternatives to repeated ringing and visible controls. The bindings are fixed. See the [ticket and cab notes](ticket.md) for the interface, historical references and limits.

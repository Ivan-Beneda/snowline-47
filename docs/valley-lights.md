# Svetlá doliny · Valley lights

Keď Nora rozsvieti maják, stlač **R** alebo vyber **Späť do Doliniek**. Výpravcovi Jarovi sa končí nočná služba. Kým prídeš po jeho lístok domov, môžeš rozsvietiť mólo, ciferník hodín, poštu aj nástupište.

1. Na nástupišti oslov cestujúceho. Prvou voľbou vezmeš batériu, druhou sa dohodneš na signáloch zvončekom. Obe úlohy vyžadujú zastavenie v pásme.
2. S batériou zapni ťah cez **T**. Pred mostom ho vypni, za mostom zapni. Najmenej 80 % mosta musíš prejsť bez ťahu. Brzdiť môžeš kedykoľvek.
3. Pri signáloch sleduj zvončeky nad traťou. Pri dvoch zvončekoch stlač medzerník dvakrát s krátkou prestávkou. Po prvom zazvonení sa číslo zmení na jednotku.
4. V Dolinkách rozhodni, kam Jaro odloží lampáš. Aspoň tri rozsvietené stanice otvoria druhú dvojicu záverov.

Od verzie 1.2.0 má návrat vlastný lístok. **P** cestu pozastaví. Cez ponuku počas jazdy môžeš zopakovať posledný úsek. Ak hru zavrieš, na úvodnej obrazovke stlač **R**. Pôvodný lístok, pečiatky aj koniec cesty hore ostanú uložené. V Dolinkách môžeš stlačením **N** začať [Červenú výhybku](red-switch.md) s Jarovými zásobami.

![Na hvezdárni čaká Nora. Sklenené gule nad nástupišťom a fialové číslo päť sú súčasťou scény.](summit.webp)

## A second job on the same track

The first beam at the observatory changes Nora’s opening line and the sky above the summit. The driver keeps the brake or motor chosen with Jaro, Ela’s mail or comfort bonus and Milan’s stop tolerance. The return ticket has a fresh set of stamps. Keeping promises lights the stations and changes the closing scene. Stamps are souvenirs on this leg.

| From | To | Passenger | Battery | Signal count at the two markers |
| --- | --- | --- | --- | --- |
| Hvezdáreň | Modré pleso | Nora | Pier light | 1, 1 |
| Modré pleso | Podhodiny | Nora | Clock face | 2, 1 |
| Podhodiny | Brezové | Milan | Ela’s lamp | 1, 2 |
| Brezové | Dolinky | Ela | Jaro’s letter | 2, 2 |

On the battery route, cut traction with **T** or the on-screen **Coast** lever before the span. Apply power after crossing. On the signal route, ring with **Space** or the bell in the centre of the desk. A player can take the battery route at every station and finish without repeated taps. Press **R** after the closing scene to try another service. The controller binding is the left shoulder button.

![The tram coasts above the lake. The strip shows the bridge and both bell markers. The lower gauge measures the crossing.](power.webp)

### Reversing the service

[Trip](../Game/trip.gd) maps service leg `i` to stop `4 - i` and section `3 - i` for the way down. The longitudinal direction changes sign for gradient, bridge approach, post boxes and stopping distance. Speed stays nonnegative. The stationary car waits for traction even on a downhill grade.

For the battery, a physics step counts only the overlap of its longitudinal interval with the bridge, with traction released. Braking is allowed. Dividing by the full longitudinal span gives the displayed percentage. The display rounds down, and the same threshold grants the reward. A stationary tram cannot accumulate charge.

Signals have a 16 m half-window, or 19 m with Ela’s upgrade. There is a 160 ms recovery between taps. Two taps must belong to the same marker. The first chime has a lower pitch. The second completes the pair and awards the points. The existing uphill mail window and 410 ms recovery are unchanged.

Each station has [two static furniture surfaces](../Game/depot.gd), one for the fittings and one for the switchable lights. The plate shows its original stop number in either direction. A cart, clock, lifebuoy or telescope identifies the work happening there. On a successful arrival, the lights and windows return. Safety lamps remain lit along the track.

The [Blender source](../art/railcar/line47.py) puts the bogie centres 3.42 m ahead of and behind the origin. Each axle sits 0.875 m from its bogie centre. The four contacts in [Line](../Game/line.gd) use those offsets to time the rail sounds and a small suspension movement over joints. The [cab camera](../Game/valley.gd) follows a fraction of the damped roll. Reduced motion removes the roll, suspension movement, sway and speed-dependent field of view. This is a stylised driving model.

### Separate tickets since 1.2.0

The [original climb](../Game/storage.gd) stays at v1. The descent holds its own copy of the completed ascent in `snowline47-valley.json`. A section retry clears the current battery and signal count and rolls back only that section’s elapsed time. After restarting, **R** at the title loads the last saved station. A new uphill game requires confirmation and leaves the descent intact. The [ticket reader](../Game/ledger.gd) checks the ascent, downward stamp order, battery and signal data, choices and per-section results before restoring a return.

### Design references checked on 18 December 2026

- [Network Rail's wayfinding design module, page 30](https://www.networkrail.co.uk/wp-content/uploads/2021/06/NR_GN_CIV_300_01_Wayfinding-Design-Module.pdf#page=30) discusses confirming station identity and finding the correct platform at a decision point. The game places a numbered nameplate above the spot where the driver can board. These are fictional stop numbers.
- [Cassie Phillipps's GDC session on branching narrative](https://www.gdcvault.com/play/1023409/All-Choice-No-Consequence-Efficiently) distinguishes choices that change how a player gets there from choices that define a conclusion. The two jobs share a route. The number of lit stations and Jaro’s last decision determine the end.
- [Xbox Accessibility Guideline 107](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/107) informed the latched motor, direct destination buttons and the alternative to repeated presses. [Guideline 117](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/117) informed the motion switch. [Guideline 101](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101) informed the layout checks and the separate web reading view. These are design references, with no certification claim.
- Godot documents [touch events](https://docs.godotengine.org/en/stable/classes/class_inputeventscreentouch.html), [multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) and [Web exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html). The same game handles touch indices independently and draws controls at the current viewport size. The single-threaded WebGL 2 build unlocks audio on interaction.

The [test notes](build.md) describe the checks, the 24-second [recording script](../Game/tests/dawn.gd) and the limitations of simulated input.

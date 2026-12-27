# Lístok a kabína · Ticket and cab

**Linka 47 / Snowline 47 · 27 December 2026 · 1.2.0**

![Lístok pred prvou jazdou. Za ním čaká električka v Dolinkách.](ticket.webp)

Na úvodnom lístku sú Dolinky a Hvezdáreň. Medzi nimi sú tri ďalšie zastávky. **Enter** otvorí nástupište, **2** ťa zavedie k označovaču. Na lístku pribudnú štyri dierky a pečiatka. Podľa obálky spoznáš Brezové, podľa hodín Podhodiny. Každá jazda má vlastný lístok. Pri návrate cestuješ opačne, no poradie políčok na papieri zostáva rovnaké.

![Päť staníc, pečiatok a rozličných vzorov dierovania na lístku.](album.webp)

## Reading the desk

The cab keeps the next stretch of line clear. Follow the needle and the number underneath it for your speed. The number inside the red circle is the limit. The three wheels next to the destination count **metres remaining**. A tiny bridge, bell marks and the tram position share the same strip. On the way down, the bridge and bells exchange positions to follow the direction of travel.

![The approaching mail box, its position on the paper strip and the bell prompt.](bell.webp)

| Look for | Action |
| --- | --- |
| Controller at the right | Tap **Drive** or **T** to latch the motor. **Coast** cuts it again. Hold **W** or **Up** for momentary power. |
| Left brake handle | Hold **Brake**, **S** or **Down**. With the assistant off, the manual reading estimates braking distance. Compare it to the distance counter. |
| Bell in the middle | **Space** rings once. The brass arc indicates the available window. For a double signal, let the bell return. The next prompt appears as soon as it accepts the second tap. On a freight run it also sets the points before departure. |
| Small letter or signal marks | A tick confirms delivery. A cross marks a missed box. A diagram of diverging rails marks a switch. |
| Battery or cable task | Cut power over the bridge. The short mark on the bar above the controller is the 80% target. The text shows the percentage. |
| Round **C1** to **C4** and **II** buttons | **C** changes view. **P** pauses. **H** hides the controls for a clean view. Tap to bring them back. |

![A two-ring signal during the return. The indicator counts remaining taps.](signals.webp)

### Travel documents

- **At the platform**, read the hanging sign, then use the perforated strip for the passenger, ticket or doors. The symbols above the station are anchored to the person or stop. Left and right arrows point towards a target outside the frame.
- **During a conversation**, read the passenger's question and two possible jobs. The numbered fields include the consequence of each choice. The report at the next station separates stopping accuracy, comfort, delivery or coasting progress and time.
- **On a freight run**, press **I**. A battery with a plus sign means heat. A reel with a lead means a telephone. The [waybill](waybill.webp) shows deliveries and stock separately. Read [Red Switch](red-switch.md) for all eight endings.
- **When returning**, use **R** for Valley lights. **N** opens Red Switch. Continue an old shift or start a separate one after confirmation. The printed ticket number is a decoration derived from the route, stop and stamp mask. It carries no personal information.

### Drawing, navigation and limits

[Paint](../Game/paint.gd) uses the existing Barlow Condensed and Bitter families, with extended Latin coverage for Slovak text. The grain is built once from a fixed seed. [Press](../Game/press.gd) draws the serrated cut, stationary marks, trees, mountain skyline and punch positions. [Ticket](../Game/ticket.gd) uses the actual stamp mask for the holes. Short paper motion stops when reduced motion is enabled. [Cabin](../Game/cabin.gd) draws the enamel, brass, lever positions, gauge and printed route. The user-interface art is original vector drawing and procedural material, independent of the Blender carriage.

A single Godot **Control** receives the view size and draws through `_draw`. It ignores default pointer targeting so the [input handler](../Game/main.gd) can share exact hit rectangles with touch and gamepad focus. A press goes to one ID. Sliding off a held brake releases it. Directional keys cycle the registered controls in menus. **Enter** confirms the highlighted action and **Esc** returns. In the browser, **Tab** leaves the canvas and **F2** switches to [HTML controls](reading.webp). The reader uses real buttons and live messages. It shares the same actions and state as the canvas.

On a [portrait screen](phone.webp) the answers and driving controls use separate rows. A concise objective fits the small slip while the full wording remains in the dialogue and cab. The chase and roof camera tilt takes account of the instrument height. The forward driving view and the clean film camera keep their original sightlines. At exceptionally short aspect ratios, the desk can cover part of the near car. The optional reading panel is available in the web edition. Controls cannot be rebound inside the game. A simulated touch event or controller event leaves physical hardware, switch devices and individual screen readers unverified.

See [building and tests](build.md) for exact checks. The [instrumented ride](../Game/tests/punch.gd) walks through keyboard focus, motion settings, five different punch signatures, button centres, the ordering of brake, bell and controller, the panorama, camera stability and both passenger routes. It reports clipping and controls overlapping. These checks complement visual inspection and do not establish accessibility conformance.

## Research and adaptation

Sources checked **27 December 2026**. The mountain railway is fictional. Its controls are designed for a game. No period ticket, transport logo, diagram or real-world operating instructions were reproduced.

- [Bratislavské noviny, 8 January 2020](https://www.bratislavskenoviny.sk/historia/57893-foto-spominate-si-este-na-stare-oznacovace-v-mhd-ktore-cestovne-listky-dierkovali) describes a nine-position ticket grid and a typical four-hole mark. [Tatranské historické električky](https://www.tatranskaelektricka.sk/sk/cestovne-listky/) describes tickets supplied on board historic trips. The five station patterns, stamp collection, letterpress composition and inventory use are invented for this game.
- [Melbourne Tram Museum](https://www.hawthorntramdepot.org.au/papers/electrictrams.htm) explains the controller, braking and coasting. The [Sydney Tramway Museum manual](https://www.sydneytramwaymuseum.com.au/tramway/wp-content/uploads/2022/11/STM6094-Munich-Cars-Manual-v2.3.pdf) provided a second example of physical vehicle controls. Here brake, bell and power are grouped for play with a mouse or thumbs. A powered model of the underlying historical electrical circuits is outside this game.
- [UI and storytelling](https://www.gamedeveloper.com/design/using-ui-as-a-means-to-tell-a-story-convey-emotion-and-create-personality) and [the GDC overview of branching choices](https://www.gdcvault.com/play/1023409/All-Choice-No-Consequence-Efficiently) informed the ticket, dialogue, visible promises and the final handover between chapters.
- [Game Accessibility Guidelines on contrast](https://gameaccessibilityguidelines.com/provide-high-contrast-between-text-ui-and-background/) and [colour-independent cues](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/) informed printed status text, patterned stamps, numeric counts and shapes. [Xbox Accessibility Guideline 101](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101) was a reference for legibility.
- Godot documents [custom drawing](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html), [Control input and focus](https://docs.godotengine.org/en/stable/classes/class_control.html), [CanvasItem redraw](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html), [navigation](https://docs.godotengine.org/en/stable/tutorials/ui/gui_navigation.html), [multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) and [controllers](https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html). The implementation uses a custom drawing pass and a focus list. The HTML reading panel supplies native browser controls.

# Building and checking Snowline 47

The authored project lives in [Game](../Game). The same main scene drives Windows, the web player, the layout test and the recording. To play from source, import `Game/project.godot` into Godot 4.7.2 and press F5. The prebuilt models and audio are tracked alongside their sources. No Blender installation, package download or local database is needed for editor play.

## Checks without exporting

These commands start from the repository root. Replace `godot` with the console executable for your platform. On Windows the console executable ends in `_console.exe`.

```sh
godot --path Game --headless --import --quit
godot --path Game --headless --script res://tests/trip_test.gd
godot --path Game --headless --script res://tests/crew_test.gd
godot --path Game --headless --script res://tests/ledger_test.gd
godot --path Game --headless --audio-driver Dummy -- --verify-journey
```

The rule suite checks the track frame, choices, stops, signals, the battery, damaged checkpoints and both sets of four endings. [Crew](../Game/tests/crew_test.gd) follows the wagon to four depots and exercises all eight freight endings. [Ledger](../Game/tests/ledger_test.gd) rejects broken records and checks the boundary between a provisional delivery and a saved arrival. The climbing test sends a command every two physics ticks and the return test every four. The integrated run sends key events, reloads the second checkpoint and checks for **3,662 points, four promises and five stamps**. It then uses R, performs the return service for **3,661 points**, and checks that Continue restores the summit result. Finally, it drives the wagon from Dolinky with the kit and cable inherited from Jaro and checks four deliveries for **3,661 points**. The test process bypasses the player’s save file.

To test persistence across processes, keep the same writable user directory and launch the game four times in the order shown. Run these checks in a disposable profile. The [probe](../Game/storage_probe.gd) uses dedicated filenames containing `-verify`. The third launch deliberately writes an invalid freight record to that test slot. The fourth checks that the original climb, return and preferences survive.

```sh
godot --path Game --headless --audio-driver Dummy -- --verify-storage seed
godot --path Game --headless --audio-driver Dummy -- --verify-storage read
godot --path Game --headless --audio-driver Dummy -- --verify-storage damage
godot --path Game --headless --audio-driver Dummy -- --verify-storage fallback
```

## Export

Install the matching 4.7.2 export templates in Godot. This project uses the standard x86-64 Windows template and a single-threaded Web template. Use the same engine for the [notice generator](../Game/tests/notices.gd) and the two exports. Python 3.10 or later is sufficient for packaging.

```sh
python -c "from pathlib import Path; [Path(p).mkdir(exist_ok=True) for p in ['dist', 'dist-win', 'dist-web']]"
godot --path Game --headless --script res://tests/notices.gd
godot --path Game --headless --export-release "Windows Desktop"
godot --path Game --headless --export-release "Web"
python tools/package.py both
```

The [packager](../tools/package.py) checks file headers, round-trips both compressed payloads, verifies the ZIP entry contents and prints its SHA-256 checksum. It copies engine and font notices into each distribution. The executable is unsigned.

For version 1.2.0 compare the output of this PowerShell command with the adjacent `.zip.sha256` file. An independent build can differ because of imported resource IDs or ZIP timestamps. The [archived version 1.0.0 release](https://github.com/Ivan-Beneda/snowline-47/releases/tag/v1.0.0) has its own checksum.

```powershell
Get-FileHash -LiteralPath .\Snowline-47-Windows-1.2.0.zip -Algorithm SHA256
```

Extract the ZIP into a new directory. Inside `Snowline-47` run `.\Snowline47.exe --headless --audio-driver Dummy --log-file verify.log -- --verify-journey`. Check the three reports below. Run the same command without `--headless` to exercise the renderer, or replace `--verify-journey` with each of the storage commands above to check a packaged build.

```text
SNOWLINE checks true score 3662 legs 4 ending 2
RED SWITCH run true score 3661 ending 7 manifest [0, 1, 1, 0] via Dolinky true
SNOWLINE return true score 3661 ending 3 summit restored 3662
```

## Browser

Use Node.js 24 and Microsoft Edge, or set `CHANNEL` to an installed Playwright Chromium channel. Run the following after building the web files.

```sh
npm ci
npm test
npm run test:browser
npm run test:storage
npm run test:media
npm start
```

Open `http://127.0.0.1:4207/` in your browser. It only serves files in `dist/www`. The test runner starts a temporary server on a spare port. To check a deployed copy, set `QA_BASE` to the full player URL ending in a slash. In that case the browser tests do not require a local export. Set `QA_SHOTS` to a fresh directory to capture the test screens. The three longest browser cases drive complete routes in real time. Run `node --test --test-name-pattern="Valley lights" tests/browser.mjs` to drive uphill and down again. Use `--test-name-pattern="Red Switch"` for freight runs in both languages. These tests use exposed reading controls, keys and touch events. Allow several minutes per run.

The [separate storage check](../tests/storage.mjs) starts the local release in a fresh browser context with a test-only launcher argument and waits for each shutdown before the next page. The test runs in a disposable profile on localhost. A second profile loads just the three synchronous copies. Further launches simulate an unavailable store, a full quota and damage to one record. Set `SNOWLINE_LEGACY` to the `dist/www` directory of version 1.1.0 to enable [migration and replacement](../tests/migrate.mjs). Both builds then run under the same local origin. The test drives the old menu to pick up a stamp and make a promise, resumes them in 1.2.0, cancels and confirms a replacement and tries another save with a blocked write. It never uses an existing player profile. To include video playback in the [media suite](../tests/ticket_media.mjs), set `SNOWLINE_MEDIA` to a directory containing `snowline-47.mp4`, `snowline-dawn.mp4` and `snowline-switch.mp4`. The captions live in this repository. Large movies are separate distribution files.

The [custom HTML shell](../web/index.html) loads the official Godot launcher. The packaging script replaces a single preloader call and fails if the template has changed. Only the engine and PCK are mapped to gzip-compressed `engine.bin` and `journey.bin`. They are static binary files, so the host must serve the original bytes without treating their intrinsic gzip stream as an HTTP content encoding. The adapter streams them through DecompressionStream and restores their content types. It leaves the global fetch function alone. See Godot’s [custom shell guide](https://docs.godotengine.org/en/4.7/tutorials/platform/web/customizing_html5_shell.html).

## Rendered interaction test

With an available GPU, create a fresh screenshot directory and set `SNOWLINE_CAPTURES` to its absolute path. This selects the isolated capture mode. For example, in PowerShell from the checkout root

```powershell
$env:SNOWLINE_CAPTURES = (New-Item -ItemType Directory -Path dist/ride-check).FullName
godot --path Game --rendering-method gl_compatibility --resolution 1190x710 --fixed-fps 60 --script res://tests/ride.gd
```

[Ride](../Game/tests/ride.gd) uses both simulated touchscreen presses and keys. It tests both directions, the two tickets, choices, cameras, pause menu, manual setting, retries, restored lights, replay and bilingual endings. It fails on overlapping controls, undersized text or a paragraph that exceeds its allotted height. Repeat with a fresh path for each resolution. [Title](../Game/tests/title.gd) covers the menu and options. [Stage](../Game/tests/stage.gd) inspects each platform. These scripts stay out of exported builds.

Use the same command with the following scripts and a fresh output directory for each. All five run the same controls and scene as the shipped game. Details of the visual treatment and the reduced motion option are in the [ticket notes](ticket.md).

| Script under `Game/tests` | Coverage |
| --- | --- |
| [punch.gd](../Game/tests/punch.gd) | Inspect 107 states. Verify all five stamp patterns, arrow navigation, hit regions, lower cab controls, reduced motion and a stable camera. Append `-- --plates` to keep selected frames. |
| [tickets_ui.gd](../Game/tests/tickets_ui.gd) | Check resume, cancellation, replacement and the independence of the three tickets. |
| [siding_ui.gd](../Game/tests/siding_ui.gd) | Feed touch and controller events. Exercise both languages and the different conversations and endings. |
| [dispatch.gd](../Game/tests/dispatch.gd) | Drive the standalone freight shift, leave and resume at the second siding, then check the climb. Save 77 views. |
| [switch_reel.gd](../Game/tests/switch_reel.gd) | Follow the loaded wagon. Use `-- --sample` for a sparse preview or `-- --desk-stills` for selected driver views with working controls. |

## Capturing the film

The [capture helper](../tools/capture.py) copies the game into a fresh HD build directory and changes the default viewport there. The copy keeps the desktop defaults of the actual game intact. Set `SNOWLINE_CAPTURES` as above before filming and choose a new output file. Use a graphical session.

```powershell
python tools/capture.py --width 1920
godot --path dist/capture-1920/Game --headless --import --quit
godot --path dist/capture-1920/Game --write-movie "$env:SNOWLINE_CAPTURES/journey.avi" --fixed-fps 30 --disable-vsync --script res://tests/film.gd
```

The [scripted run](../Game/tests/film.gd) recreates the input sequence and renders 1,772 selected frames plus startup and audio drain frames. The 1.2.0 edit keeps 1,770 frames after the first frame of the HD recording. It runs for 59 seconds at 1600 × 900. See [Godot Movie Maker](https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html) and the [Slovak](film.sk.vtt) and [English](film.en.vtt) descriptions. With FFmpeg on the path, encode from the capture directory.

```sh
ffmpeg -n -i journey.avi -ss 0.033333 -t 59 -map_metadata -1 -map 0:v:0 -map 0:a:0 -vf "scale=1600:900:flags=lanczos:in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,fade=in:st=0:d=0.21,fade=out:st=58.6:d=0.4" -color_primaries bt709 -colorspace bt709 -color_trc bt709 -c:v libx264 -preset fast -threads 2 -crf 19 -maxrate 2020k -bufsize 3100k -g 60 -movflags +faststart -af "volume=1dB,afade=in:st=0:d=0.18,afade=out:st=58.1:d=0.89" -c:a aac -b:a 144k -ar 48000 snowline-47.mp4
```

## Recording the descent

Use the same fresh capture workflow with `res://tests/dawn.gd` and a separate `dawn.avi` file. The [return film](../Game/tests/dawn.gd) plays the ascent off camera and verifies the score before the first shot. It records 720 frames at 30 fps. The last 12 frames plus an engine frame are outside the 24-second cut. Subtitles for the sound cues and scenery are available in [Slovak](dawn.sk.vtt) and [English](dawn.en.vtt). The 7-second bridge shot runs from second 5 to second 12.

The recording script silences discarded spans so bells from different stations do not accumulate on a cut. The web edit uses a 5 dB gain and short fades. It decoded to two channels at 48 kHz with peak amplitude 17,388 in 16-bit samples. These are measurements of the movie file. Speaker playback and perceived loudness were not tested.

## Recording the freight shift

Use separate capture directories called `dist/shift` and `dist/depot`. Run the rendered command once with `switch_reel.gd` and no optional flags, then once with `dispatch.gd`. Use a 16∶9 viewport. [The encoder](../tools/red_switch.py) reads all 900 PNGs from the first directory and stills from the second. It needs FFmpeg on the path and a new destination.

```sh
python tools/red_switch.py dist/shift dist/depot dist/red-film
```

This silent reel follows a real freight journey. It hides the cab and uses two tracking cameras for the viaduct and cable shots. The [Slovak](switch.sk.vtt) and [English](switch.en.vtt) descriptions follow the nine edits.

## Version 1.2.0 verification · 27 December 2026

| Layer | Result |
| --- | --- |
| Routes | 21,069 checks passed on the climb and return. The 256 descents included 1,024 arrivals. Another 22,092 checks covered 304 freight runs and all eight final scenes. The separate ledger suite passed 69 checks, including invalid JSON, malformed revisions and the UTF-8 byte limit. |
| Windows x64 | Four rendered launches completed all three services, including the handover at Dolinky. The simulated window sizes were 1920 × 1080, 390 × 844, 750 × 350 and 320 × 640. Four further launches passed the seed, read, damage and fallback stages. |
| Export | The 13 files of the web edition total 14,314,455 bytes. The two compressed payloads round-tripped. The game pack matched the Windows PCK byte for byte. All four ZIP members matched the staging files. The executable is unsigned. |
| Cab | Each of seven runs checked 107 states. Viewports measured 292 × 500, 304 × 372, 390 × 844, 740 × 760, 960 × 540, 1366 × 768 and 1920 × 810. The inspector reported no collisions or text smaller than its minimum. |
| Platform and depots | The ticket flow passed 97 checks. The siding suite passed 72 input checks and 46 text fixtures. A separate 77-frame freight run reached the telephone ending and returned to the original climb. |
| Browser saves | A local copy of the archived 1.1.0 web build matched the earlier PCK digest. Edge carried its stamp and pledge into 1.2.0, kept the old climb after cancellation, honoured a confirmed replacement and recovered newer progress after a simulated quota failure. Nine additional launches checked the three records with and without the synchronous copy, isolated a damaged shift and restored the copies in a fresh context without IndexedDB history. |
| WebGL 2 | All seven player scenarios passed in headless Edge against the local export. They covered two languages, the reading panel, keyboard, simulated touch and rotation, a blocked launcher and retry, a complete climb and return, and two full freight shifts. The Slovak and English runs reached different final scenes. The climb remained available after both freight reloads. |
| Films | FFmpeg decoded the 1,770-frame cab film. Edge parsed 22, 8 and 9 cues per language in the three films and displayed the selected cue from each of the six tracks. The silent freight film has no audio stream. |

An early browser run reloaded the previous freight stop. At the arrival panel in Brezové and Podhodiny, the engine already showed the new score while a read of IndexedDB in the disposable browser still returned the preceding station. The [web player](../web/player.js) now keeps a synchronous local copy of each ticket. The [save reader](../Game/storage.gd) compares revision numbers and prefers the normal file on a tie. The browser test reloads the route immediately after the second arrival. A separate timing issue affected the return. The second ring cue is now shown only when the bell accepts the next press.

Two development imports stopped while processing fonts on this machine. A retry in the temporary build directory completed. The final candidate imported cleanly into a fresh directory. The precise cause of the earlier import failures is unknown.

On narrow displays the original missions sometimes fell below the text threshold. The small cab now shows a short task, with the full instruction in conversation and before departure. The checks use simulated viewports, keyboard, touch and controller events. Physical mobile devices, assistive technologies, controller hardware and speaker playback were outside this test.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| Snowline-47-Windows-1.2.0.zip | 41,621,984 | `878d43c4333c55ce62f8217ed386f13a20be24a1d0b2ad7bf0f37381f7ea661f` |
| Snowline47.pck | 3,803,512 | `3b01c7a3129551bc3505ad670ea2a02cba64b6065266c7a0bda62c404ccdc5cc` |

## Archived verification record for 1.1.0 · 18 December 2026

| Layer | Result |
| --- | --- |
| Pure GDScript | 19,781 checks passed. A fixed v1 result from the original build loaded, survived a failed restore during descent and retained the original summit. |
| Descent | 256 journeys across eight inherited loadouts, two driving modes and 16 patterns of choices lit 1,024 stations. Lowest stop accuracy was 83%. Separate runs missed every promise to reach the quieter pair of endings. |
| Driving time | The assisted uphill fixture took 164.75 to 167.40 seconds. The downhill suite took 167.85 to 233.00 seconds, including its deliberate one-second stationary check before each leg. Platform conversations are untimed. |
| Windows x64 | Each of the four files matched the staging copy after extraction. The executable matched the installed 4.7.2 release template. An isolated headless run and six OpenGL runs completed both journeys. The sizes were 1536 × 864, 960 × 540, 390 × 844 and three repeats at 1920 × 810. |
| Export | The 13 files of the web edition total 14,096,422 bytes. The two compressed payloads round-tripped. The game pack was byte-identical to the Windows PCK. The web runtime matched the installed 4.7.2 template. |
| Model | The two Node.js tests checked the editable Blender file for absolute home paths and checked that the GLB was self-contained with 25 meshes and 15,588 triangles. |
| Films | Both scripts completed their headless rehearsals. The dawn scene was rendered in a separate HD recording project with Godot Movie Maker. FFmpeg decoded both video sizes and the silent extract. |

Twelve rendered rides each passed 391 interaction checks and saved 104 frames. The viewports measured 1920 × 1080, 1536 × 864, 1280 × 720, 960 × 540, 1920 × 810, 720 × 720, 810 × 1080, 390 × 844, 320 × 480, 750 × 350, 304 × 372 and 292 × 500. Two station passes and three menu passes brought the total to 1,326 captures. Each PNG was decoded in Godot and independently checked for dimensions, CRC and a decompressible image stream. The control inspector reported no collisions or text below its minimum size.

All five automated cases passed in headless Edge against the local WebGL 2 export. They covered two languages, keyboard delivery and stop, the HTML reading panel, a failed loader with recovery, simulated high-density touch, orientation changes, and a complete climb and descent. The last case used only exposed controls, lit all four stops with alternating tasks, replayed the return and reloaded the original summit ending.

An early verification run lost its latched throttle during a window focus change. The isolated test modes now ignore host focus events, and the verification script injects one after departure. The regular player retains its existing pause behaviour. Viewport tests simulate window sizes and touch input. They do not measure display scaling on a physical monitor, device performance, screen readers or controller hardware.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| Snowline-47-Windows-1.1.0.zip | 42,321,357 | `b4db95df68a70ab7014968da294c128d75d882879ddeefb0c5671440bcb69c1b` |
| Snowline47.pck | 3,504,312 | `df10415b8a6b0208e888737eb954d9769389d6697549e2014cb3f752ba316ceb` |

At that release, the project, package and start guide identified version 1.1.0. The unsigned executable remains the unmodified Godot template, so the file properties reflect the engine.

## Archived verification record for 1.0.0 · December 2026

| Layer | Result |
| --- | --- |
| Pure GDScript | 5,904 checks. All 32 combinations of passenger promises and final direction, with and without stamps. All four endings reached. |
| Manual driving | 32 stops using digital pulses. Lowest accuracy in that test was 85%. Overshoot recovery was exercised separately. |
| Rendered UI | 143 interaction checks per run at 1190 × 710, 292 × 500 and 750 × 350. No reported overlap in the instrumented controls. |
| Windows x64 | Each of the four extracted files matched the staging copy. Headless and rendered checks both completed the journey. |
| Browser | Keyboard delivery on the first leg, text controls, reload, restart, touchscreen at 320 CSS pixels, rotation and a blocked loader followed by retry. |
| Blender | The editable scene was reopened and compared to its source. Mesh geometry and materials match the exported reference. The binary check looks for absolute home paths in the decompressed project. |

A narrow browser viewport and simulated touch input do not test physical phones, screen readers or controller hardware. The cover and still photos come from the running game.

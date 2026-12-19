# Building and checking Snowline 47

The authored project lives in [Game](../Game). The same main scene drives Windows, the web player, the layout test and the recording. To play from source, import `Game/project.godot` into Godot 4.7.2 and press F5. The prebuilt models and audio are tracked alongside their sources. No Blender installation, package download or local database is needed for editor play.

## Checks without exporting

These commands start from the repository root. Replace `godot` with the console executable for your platform. On Windows the console executable ends in `_console.exe`.

```sh
godot --path Game --headless --import --quit
godot --path Game --headless --script res://tests/trip_test.gd
godot --path Game --headless --audio-driver Dummy -- --verify-journey
```

The rule suite checks the track frame, choices, stops, signals, the battery, damaged checkpoints and both sets of four endings. Its digital controllers use two physics ticks per command uphill and four downhill. The integrated run sends key events, reloads the second checkpoint and checks for **3,662 points, four promises and five stamps**. It then uses R, performs the return service for **3,661 points**, and checks that Continue restores the summit result. The test process bypasses the player’s save file.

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

For version 1.1.0 compare the output of this PowerShell command with the adjacent `.zip.sha256` file. An independent build can differ because of imported resource IDs or ZIP timestamps. The [archived version 1.0.0 release](https://github.com/Ivan-Beneda/snowline-47/releases/tag/v1.0.0) has its own checksum.

```powershell
Get-FileHash -LiteralPath .\Snowline-47-Windows-1.1.0.zip -Algorithm SHA256
```

Extract the ZIP into a new directory. Inside `Snowline-47` run `.\Snowline47.exe --headless --audio-driver Dummy --log-file verify.log -- --verify-journey`. The two results should read `SNOWLINE checks true score 3662 legs 4 ending 2` and `SNOWLINE return true score 3661 ending 3 summit restored 3662`. Running the same command without `--headless` exercises the renderer.

## Browser

Use Node.js 24 and Microsoft Edge, or set `CHANNEL` to an installed Playwright Chromium channel. Run the following after building the web files.

```sh
npm ci
npm test
npm run test:browser
npm start
```

Open `http://127.0.0.1:4207/` in your browser. It only serves files in `dist/www`. The test runner starts a temporary server on a spare port. To check a deployed copy, set `QA_BASE` to the full player URL ending in a slash. In that case the browser tests do not require a local export. Set `QA_SHOTS` to a fresh directory to capture the test screens. The last browser case plays both journeys with visible HTML controls in real time. Allow several minutes. Use `node --test --test-name-pattern="Valley lights" tests/browser.mjs` for just that trip.

The [custom HTML shell](../web/index.html) loads the official Godot launcher. The packaging script replaces a single preloader call and fails if the template has changed. Only the engine and PCK are mapped to gzip-compressed `engine.bin` and `journey.bin`. They are static binary files, so the host must serve the original bytes without treating their intrinsic gzip stream as an HTTP content encoding. The adapter streams them through DecompressionStream and restores their content types. It leaves the global fetch function alone. See Godot’s [custom shell guide](https://docs.godotengine.org/en/4.7/tutorials/platform/web/customizing_html5_shell.html).

## Rendered interaction test

With an available GPU, create a fresh screenshot directory and set `SNOWLINE_CAPTURES` to its absolute path. This selects the isolated capture mode. For example, in PowerShell from the checkout root

```powershell
$env:SNOWLINE_CAPTURES = (New-Item -ItemType Directory -Path dist/ride-check).FullName
godot --path Game --rendering-method gl_compatibility --resolution 1190x710 --fixed-fps 60 --script res://tests/ride.gd
```

[Ride](../Game/tests/ride.gd) uses both simulated touchscreen presses and keys. It tests both directions, the two tickets, choices, cameras, pause menu, manual setting, retries, restored lights, replay and bilingual endings. It fails on overlapping controls, undersized text or a paragraph that exceeds its allotted height. Repeat with a fresh path for each resolution. [Title](../Game/tests/title.gd) covers the menu and options. [Stage](../Game/tests/stage.gd) inspects each platform. These scripts stay out of exported builds.

## Capturing the film

The [capture helper](../tools/capture.py) copies the game into a fresh HD build directory and changes the default viewport there. The copy keeps the desktop defaults of the actual game intact. Set `SNOWLINE_CAPTURES` as above before filming and choose a new output file. Use a graphical session.

```powershell
python tools/capture.py --width 1920
godot --path dist/capture-1920/Game --headless --import --quit
godot --path dist/capture-1920/Game --write-movie "$env:SNOWLINE_CAPTURES/journey.avi" --fixed-fps 30 --disable-vsync --script res://tests/film.gd
```

The [scripted run](../Game/tests/film.gd) recreates the input sequence and renders 1,772 selected frames plus startup and audio drain frames. The site edit contains 59 seconds at 1280 × 720, with a short fade at each end. [Godot Movie Maker documentation](https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html).

## Recording the descent

Use the same fresh capture workflow with `res://tests/dawn.gd` and a separate `dawn.avi` file. The [return film](../Game/tests/dawn.gd) plays the ascent off camera and verifies the score before the first shot. It records 720 frames at 30 fps. The last 12 frames plus an engine frame are outside the 24-second cut. Subtitles for the sound cues and scenery are available in [Slovak](dawn.sk.vtt) and [English](dawn.en.vtt). The 7-second bridge shot runs from second 5 to second 12.

The recording script silences discarded spans so bells from different stations do not accumulate on a cut. The web edit uses a 5 dB gain and short fades. It decoded to two channels at 48 kHz with peak amplitude 17,388 in 16-bit samples. These are measurements of the movie file. Speaker playback and perceived loudness were not tested.

## Version 1.1.0 verification · 18 December 2026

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

The project, package and start guide identify version 1.1.0. The unsigned executable remains the unmodified Godot template, so the file properties reflect the engine.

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

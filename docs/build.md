# Building and checking Snowline 47

The authored project lives in [Game](../Game). The same main scene drives Windows, the web player, the layout test and the recording. To play from source, import `Game/project.godot` into Godot 4.7.2 and press F5. The prebuilt models and audio are tracked alongside their sources. No Blender installation, package download or local database is needed for editor play.

## Checks without exporting

These commands start from the repository root. Replace `godot` with the console executable for your platform. On Windows the console executable ends in `_console.exe`.

```sh
godot --path Game --headless --import --quit
godot --path Game --headless --script res://tests/trip_test.gd
godot --path Game --headless --audio-driver Dummy -- --verify-journey
```

The rule suite checks the track frame, choices, stops, bell windows, damaged checkpoints and all four endings. Its manual approach controller uses two physics ticks per input. The integrated run sends key events, reloads the second checkpoint and checks for **3,662 points, four promises and five stamps**. The test process bypasses the player’s save file.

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

For the published v1.0.0 ZIP, compare the output of this PowerShell command with the checksum on [the release page](https://github.com/Ivan-Beneda/snowline-47/releases/tag/v1.0.0). A new build can differ because of imported resource IDs or ZIP timestamps.

```powershell
Get-FileHash -LiteralPath .\Snowline-47-Windows.zip -Algorithm SHA256
```

Extract the ZIP into a new directory. Inside `Snowline-47` run `.\Snowline47.exe --headless --audio-driver Dummy --log-file verify.log -- --verify-journey`. The log should report `SNOWLINE checks true score 3662 legs 4 ending 2`. Running the same command without `--headless` exercises the renderer.

## Browser

Use Node.js 24 and Microsoft Edge, or set `CHANNEL` to an installed Playwright Chromium channel. Run the following after building the web files.

```sh
npm ci
npm test
npm run test:browser
npm start
```

Open `http://127.0.0.1:4207/` in your browser. It only serves files in `dist/www`. The test runner starts a temporary server on a spare port. To check a deployed copy, set `QA_BASE` to the full player URL ending in a slash. In that case the browser tests do not require a local export. Set `QA_SHOTS` to a fresh directory to capture the test screens.

The [custom HTML shell](../web/index.html) loads the official Godot launcher. The packaging script replaces a single preloader call and fails if the template has changed. Only the engine and PCK are mapped to gzip-compressed `engine.bin` and `journey.bin`. They are static binary files, so the host must serve the original bytes without treating their intrinsic gzip stream as an HTTP content encoding. The adapter streams them through DecompressionStream and restores their content types. It leaves the global fetch function alone. See Godot’s [custom shell guide](https://docs.godotengine.org/en/4.7/tutorials/platform/web/customizing_html5_shell.html).

## Rendered interaction test

With an available GPU, create a fresh screenshot directory and set `SNOWLINE_CAPTURES` to its absolute path. This selects the isolated capture mode. For example, in PowerShell from the checkout root

```powershell
$env:SNOWLINE_CAPTURES = (New-Item -ItemType Directory -Path dist/ride-check).FullName
godot --path Game --rendering-method gl_compatibility --resolution 1190x710 --fixed-fps 60 --script res://tests/ride.gd
```

[Ride](../Game/tests/ride.gd) uses both simulated touchscreen presses and keys. It tests the five stamps, choices, cameras, pause menu, manual setting, arrivals and bilingual finale layout. Repeat with a fresh path for each resolution. [Title](../Game/tests/title.gd) covers the menu and options. [Stage](../Game/tests/stage.gd) inspects each platform. These scripts stay out of exported builds.

## Capturing the film

The [capture helper](../tools/capture.py) copies the game into a fresh HD build directory and changes the default viewport there. The copy keeps the desktop defaults of the actual game intact. Set `SNOWLINE_CAPTURES` as above before filming and choose a new output file. Use a graphical session.

```powershell
python tools/capture.py --width 1920
godot --path dist/capture-1920/Game --headless --import --quit
godot --path dist/capture-1920/Game --write-movie "$env:SNOWLINE_CAPTURES/journey.avi" --fixed-fps 30 --disable-vsync --script res://tests/film.gd
```

The [scripted run](../Game/tests/film.gd) recreates the input sequence and renders 1,772 selected frames plus startup and audio drain frames. The site edit contains 59 seconds at 1280 × 720, with a short fade at each end. [Godot Movie Maker documentation](https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html).

## Verification record · December 2026

| Layer | Result |
| --- | --- |
| Pure GDScript | 5,904 checks. All 32 combinations of passenger promises and final direction, with and without stamps. All four endings reached. |
| Manual driving | 32 stops using digital pulses. Lowest accuracy in that test was 85%. Overshoot recovery was exercised separately. |
| Rendered UI | 143 interaction checks per run at 1190 × 710, 292 × 500 and 750 × 350. No reported overlap in the instrumented controls. |
| Windows x64 | Each of the four extracted files matched the staging copy. Headless and rendered checks both completed the journey. |
| Browser | Keyboard delivery on the first leg, text controls, reload, restart, touchscreen at 320 CSS pixels, rotation and a blocked loader followed by retry. |
| Blender | The editable scene was reopened and compared to its source. Mesh geometry and materials match the exported reference. The binary check looks for absolute home paths in the decompressed project. |

A narrow browser viewport and simulated touch input do not test physical phones, screen readers or controller hardware. The cover and still photos come from the running game.

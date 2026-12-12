# Snowline 47 character portraits

The dialogue portraits are original illustrations made for this game with AI coding assistance. The four drawings use a shared plum outline, cool blue twilight and golden light coming from the right. The full-size art leaves clear space over the hair or hat. The lower edge lines up with the bottom of a dialogue window.

| File stem | Character | Visual cues |
| --- | --- | --- |
| `ela` | Postal courier | Curls, knitted mittens, leather satchel and wax-sealed letter |
| `milan` | Clockmaker | White whiskers, round spectacles and pocket watch |
| `nora` | Astronomer | Silver streak, star brooch and brass telescope |
| `jaro` | Stationmaster | Peaked cap, navy coat and hand lamp |

Each stem has two transparent 512 × 560 PNGs in [Game/portraits](../../Game/portraits/). The plain name is the concerned expression. The `_happy` variant smiles. The two poses share a framing and palette so they can be swapped without shifting the portrait.

## Reproduce the artwork

The shipped PNGs can be used directly in Godot. Rebuilding the illustrations requires Node.js 24 and `@napi-rs/canvas` 1.2.1, a development tool under the MIT license. Set `NODE_PATH` to an existing installation or use a temporary tools directory. For example, from the project root in PowerShell

```powershell
$tools = Join-Path ([System.IO.Path]::GetTempPath()) "snowline-portrait-tools"
npm.cmd install --prefix $tools --no-save --no-audit --no-fund @napi-rs/canvas@1.2.1
$env:NODE_PATH = Join-Path $tools "node_modules"
node art/portraits/render.mjs --proof (Join-Path $tools "proofs")
node art/portraits/render.mjs --check
```

The proof command writes the eight PNGs and a comparison sheet at dialogue size. Add one or more stems after the directory to draw a subset. Run `node art/portraits/render.mjs --export` after editing a drawing to refresh the game assets. The check compares a fresh render with each exported file, including the transparent margins, framing and expression changes. Exact bytes can differ between graphics backends.

[ink.mjs](ink.mjs) draws the Bézier curves at triple resolution, downsamples the silhouettes and adds fine paper texture. [indexed.mjs](indexed.mjs) chooses a joint palette for each pair and preserves soft edge coverage with PNG transparency. The only intentional change to the silhouettes is the lift of Milan’s moustache.

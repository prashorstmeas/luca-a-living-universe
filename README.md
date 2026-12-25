# LUCA: A Living Universe

[![CI](https://github.com/prashorstmeas/luca-a-living-universe/actions/workflows/ci.yml/badge.svg)](https://github.com/prashorstmeas/luca-a-living-universe/actions/workflows/ci.yml)
[![Play Online](https://img.shields.io/badge/Play%20in%20Browser-prashorstmeas.github.io%2Fluca--a--living--universe-145c63)](https://prashorstmeas.github.io/luca-a-living-universe/)

**Author:** Prashorst (Eric) Meas

**Play the 5-epoch browser campaign online:** [prashorstmeas.github.io/luca-a-living-universe/](https://prashorstmeas.github.io/luca-a-living-universe/) · **Desktop builds (Windows / Linux):** available on the [Releases page](https://github.com/prashorstmeas/luca-a-living-universe/releases).

**Native performance update v0.4.1 is playable.** The complete campaign has been ported to Godot 4.7.2 with 3D scenes, native controls, saves, and Windows/Linux executables. The native update adds visible adaptations, rivals, grazers, mutualists, environmental particles, ecological actions, and an observation view. The browser version is retained below as the classic campaign.

## Play the native game

Extract `releases/LUCA-Windows-0.4.1.zip` to a local Windows folder and double-click `LUCA.exe` or `Play LUCA.cmd`. Use `Compatibility Mode.cmd` for older graphics hardware. No browser, server, Node.js, or Godot installation is needed to play the export.

From source: `godot --path native`. Native instructions and tests are in `native/README.md`; balance results, save-format compatibility, and graphics verification are in `docs/NATIVE_RELEASE.md`.

This update reduces campaign stalls through scene/organism reuse and incremental HUD updates. The two-minute RTX 4060 run averaged 59.6 FPS with a 60 FPS cap; occasional frame spikes remain. See `docs/PERFORMANCE_0.4.1.md` for the controlled comparison.

The native model passed 1,120 checks, including eighteen complete browser/native reference journeys. A native UI integration test also completed all five epochs and restored the final save.

## Browser version

A single-player, turn-based biology strategy game with a complete five-epoch campaign: mineral chemistry, first cells, branching life, a living biosphere, and interstellar dispersal.

Choose a world, establish inherited adaptations, diversify a network of colonies, respond to environmental events, and seed other worlds while preserving your home biosphere. Every action advances a generation; the simulation waits while you consider your next decision.

## Play locally

Requires Python 3 for the development server. From this folder:

```sh
python3 tools/serve.py
```

On Windows, use `py -3 tools/serve.py` if Python is installed through the Windows launcher. Open **http://localhost:8000/**. Keep the server running. Use `--port 8001` if port 8000 is occupied.

The campaign runs on Canvas 2D and does not require WebGL. Campaign assets, fonts, and code are local. The optional prologue at `/intro.html` uses WebGL and optional Google Fonts. The original real-time lab remains at `/vent.html`, linked back to the campaign.

## Included

- Three starting worlds, three difficulty settings, and reproducible universe seeds.
- Five connected epochs, eighteen adaptations, ten homeworld habitats, and four possible interstellar destinations.
- Three metabolisms, five specializations, colony inheritance, lineage branching, and ancestry records.
- Nutrient depletion/recovery, growth and maintenance, starvation, oxygen stress, climate stability, and restoration.
- Eight environmental event types with resource tradeoffs and a forecast system.
- Seed arks with transit times, sustained settlement objectives, extinction, and a campaign ending.
- Automatic saves, a previous-generation backup, validated JSON import/export, and resume.
- Procedural artwork, optional synthesized audio, reduced motion, keyboard support, a field guide, and responsive layout.

## Technical stack

| Component | Implementation |
|---|---|
| Engine | Custom browser engine: deterministic turn simulation and Canvas rendering |
| Languages | JavaScript, HTML, CSS; GLSL in the cinematic; Python for local serving |
| Gameplay rendering | Canvas 2D for maps/planets, DOM for accessible controls |
| Audio | Web Audio API, synthesized locally after opt-in |
| Data and saves | Content tables, versioned JSON, browser localStorage, portable export |
| Runtime dependencies | None for the campaign |
| Development host | Windows with Linux through WSL |
| Platform target | Modern browsers on Windows, macOS, and Linux; responsive mobile layout |
| Verified browser | Microsoft Edge on the Windows host, desktop and 390-pixel mobile viewport |
| Tests | Node.js built-in assertions; optional Playwright browser test |
| Distribution | Static browser files and a local release ZIP |

The browser version uses the stack above. The primary native desktop version uses Godot, GDScript, and spatial shaders. Both deliver the same compact campaign. The original full-scale evolution simulation remains a larger development project.

## Verification

With Node.js 18 or newer:

```sh
npm test
# or
node tests/campaign.test.cjs
```

The model suite checks rules, deterministic worlds, invalid actions, inheritance, events, extinction, saves, oxygen effects, travel, and victories across three worlds × three difficulties × two strategies.

With Playwright and a browser installed, and the preview server running:

```sh
node tests/browser-campaign.cjs
```

This plays all epochs through browser controls, exports a save, resumes the ending, and checks mobile overflow. Optional environment variables: `LUCA_PLAYWRIGHT_PATH` selects an installed package, `LUCA_BROWSER_CHANNEL=msedge` selects Edge, and `LUCA_TEST_URL` changes the URL. Tests use an isolated profile and do not overwrite player saves.

## Source map

- `web/index.html`: campaign entry point.
- `web/game/data.js`: world, adaptation, trait, habitat, and event content.
- `web/game/model.js`: simulation, progression, win/loss rules, save validation.
- `web/game/app.js`: interface, persistence, audio, accessibility.
- `web/game/art.js`: procedural planet and habitat drawing.
- `web/game/game.css`: responsive styling.
- `web/intro.html`, `web/main.js`: optional cosmic prologue.
- `tests/`: model and browser verification.
- `docs/GAME_DESIGN.md`: mechanics assessment and scientific framing.
- `docs/TECHNICAL_DESIGN.md`: architecture and production limits.

## Saving

Saves belong to a browser and origin (host and port). Export JSON before clearing data or changing machines. Import from the menu to restore it. A malformed latest save falls back to the previous valid generation. If storage is blocked, gameplay remains available and a visible status advises exporting. Unknown save versions are rejected clearly.

## Package

Run `python3 tools/package.py` to create `releases/LUCA-A-Living-Universe-0.4.1.zip`, containing the static game, local server, tests, and documentation.

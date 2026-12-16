# LUCA: A Living Universe — performance update v0.4.1

The complete five-epoch campaign now runs in Godot 4.7.2 using GDScript, native Controls, and 3D scenes. No browser, Node.js runtime, or server is required to play the exported executable.

## Play

The Windows build is `releases/native/windows-0.4.1/LUCA.exe` (relative to the repository root). Double-click it or use `Play LUCA.cmd`. `Compatibility Mode.cmd` selects OpenGL for older graphics hardware. Extract the release ZIP before launching. The Linux build is `releases/native/linux-0.4.1/LUCA.x86_64`.

## From source

```sh
godot --path native
godot --editor --path native
# Lower graphics requirements:
godot --path native --rendering-method gl_compatibility
```

Forward+ is the default. Settings offer Low/Balanced/High render scale and anti-aliasing, reduced motion, and synthesized ambient audio. F11 toggles fullscreen. Space advances a generation when gameplay has keyboard focus. The initial window is 1280×800 with a 1440×900 logical UI. The viewport scales with the window.

## Campaign

Choose Pelagos, Cinder, or Nival; set a difficulty and seed. Develop adaptations, colonize habitats, branch lineages, maintain the environment, then send seed arks. Objectives carry the game through chemistry, first cells, evolution, biosphere, and dispersal. Research, branching, nutrient depletion, oxygen damage, events, extinction, and victory follow the browser rules.

The six 3D scales appear in the optional prologue; campaign scenes follow the active epoch and homeworld/star view. These are stylized procedural scenes. Creature anatomy, detailed food webs, and a continuous molecular-to-galaxy simulation remain future production work.

## Saves

Progress saves after each action or event. New living campaigns use native format 2; existing classic format-1 saves remain supported. The old browser game cannot read format 2. A backup retains the previous valid generation, and writes use a temporary file followed by replacement. Settings → Open save folder reveals the actual directory on your OS.

Export from the browser's menu, then Import save in the native game. Native classic format-1 exports can also be imported back into the browser. Living format-2 saves remain native-only. Import confirmation prevents replacing progress accidentally. Invalid or future-version saves are rejected. There is no automatic access to a browser's private localStorage.

## Tests

```sh
godot --headless --path native --script res://tests/campaign_test.gd
godot --headless --path native --script res://tests/ui_test.gd
godot --headless --path native --script res://tests/smoke.gd
```

The model suite performs 1,120 checks, including 18 complete native campaigns compared turn by turn with JavaScript reference traces (all worlds, difficulties, and chemical/mixed routes). The UI test completes the campaign by emitting actual Button signals, including research, colonization, branching, events, arks, ending, and save restoration. It is a control-integration test, not a physical mouse-click test.

## Exports and profiling

```sh
godot --headless --path native --export-release "Windows Desktop"
godot --headless --path native --export-release "Linux Desktop"
```

The matching Godot export templates must be installed. `export_presets.cfg` defines both targets. Exports embed the game pack. Source tests and reference fixtures are excluded from runtime packs.

Run `LUCA.exe -- --benchmark` to sample all six rendered scenes. The report is written to `user://benchmark.json`. This opens the game briefly and exits after sampling; it does not alter campaign progress. `--benchmark-output=PATH` can override the destination after the `--` separator.

Run `Profile Session.cmd` or `LUCA.console.exe -- --profile-session` for a 120-second isolated dense-habitat/action/scene-transition test. The report defaults to `user://performance-session.json`; `--session-output=PATH` overrides it. Existing campaign saves/settings are untouched.

See `docs/PERFORMANCE_0.4.1.md` for the measured local-Windows RTX 4060 before/after comparison, remaining spikes, and loading-time tradeoff. Extract to a local Windows folder before launching. The executable is an unsigned local build.


## Living ecosystem controls

New games enable Living ecosystem by default. Old saves keep their original rules unless explicitly enabled. On the left, inspect local rivals, grazers, mutualists, organic leftovers, and their effects. Protect, cooperate, recycle, or limit rivals as conditions warrant. Observe the living habitat enlarges the animated view and explains the color/shape legend; use orbit buttons, pause, or Space to inspect. Escape returns to the campaign.

The visual organisms are representative samples of the turn state. Their swimming and feeding contacts never advance the ecological model or spend resources while you watch. The model updates only on campaign generations.

Additional regression checks:

```sh
godot --headless --path native --script res://tests/ecology_test.gd
godot --headless --path native --script res://tests/living_ui_test.gd
godot --headless --path native --script res://tests/ecosystem_view_test.gd
```

`docs/NATIVE_RELEASE.md` describes the balance findings, save compatibility, and remaining work. `docs/ecology-balance.json` records all 108 automated journeys.

Performance regression checks:

```sh
godot --headless --path native --script res://tests/performance_regression_test.gd
```

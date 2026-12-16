# Native performance pass — v0.4.1

Measured on 5 November 2026 using the Windows release executable on an NVIDIA GeForce RTX 4060 Laptop GPU and Intel Core i9-14900HX. Godot 4.7.2, Forward+ / Vulkan, Balanced quality, 60 FPS cap, 1280×800 window, 1440×900 logical viewport, 85% 3D render scale. Both comparison executables were copied onto the same local Windows temporary drive before execution.

## Controlled comparison

Each automated session lasted 120 seconds: 30 seconds observing a dense adapted habitat; 42 seconds of campaign actions/event resolutions; 30 seconds switching rendered scales; 18 seconds returning to observation. The fixture has seven colonies, three lineages, visible adaptations, and elevated ecological guilds. This is an automated workload, not a human playtest or a long-duration stability test. Player saves and settings are untouched; the test uses an isolated save and removes it afterward.

The baseline is the v0.4.0 renderer and interface with only the profiling entry point added. Measurements use wall-clock frame intervals, including action/transition stalls. Godot viewport CPU/GPU render timestamps are recorded separately. Loading and graphics preparation are reported separately from the playable 120 seconds. The first entering-observation workload and normal action work are included in the measured phase.

| Measurement | Baseline v0.4.0 | Optimized v0.4.1 |
|---|---:|---:|
| Overall average FPS | 59.53 | 59.64 |
| Campaign action mean operation time (21 operations) | 40.31 ms | 9.90 ms |
| Campaign action maximum operation time | 49.29 ms | 32.83 ms |
| Campaign phase frames over 50 ms | 20 | 1 |
| Scene-switch mean operation time (8 switches) | 23.48 ms | 0.094 ms |
| Opening observation operation time | 67.14 ms | 9.37 ms |
| Dense observation mean draw calls | 218.88 | 124.95 |
| All-session frames over 50 ms | 22 | 3 |
| Worst recorded wall-clock frame | 95.87 ms | 68.22 ms |

Frame pacing remains imperfect: the final campaign P95 was 19.74 ms versus 19.53 ms in the baseline. The final transition phase contained two frames over 50 ms versus one in the baseline, despite much faster CPU scene-switch operations. Average FPS changes little under the 60 FPS cap; the main improvement is reduced work and fewer campaign stalls. Ordinary HUD refresh measured about 0.75–1.1 ms. The first return from observation still constructs the campaign layout and took 28.43 ms of UI/visual work.

Startup graphics preparation took 204.52 ms in this run, behind an opaque loading screen. Preparation deliberately moves reusable scene creation and some graphics work out of active play. It cannot guarantee elimination of every future driver/pipeline stall. Pipeline counts were unchanged between the start and end of this final workload, so its remaining pauses should not simply be labelled shader compilation.

Raw comparison: [baseline](performance/baseline-0.4.0-local.json), [optimized](performance/final-0.4.1-local.json). Two event-resolution entries in the optimized report repeat the preceding action's component costs; their total operation and wall-frame times are valid. The final profiler clears those component fields for event resolutions. Headless `harness-regression.json` verifies the corrected harness; headless timings are not graphics results.

## Implementation

- Keep a bounded cache of the six procedural scene roots, shared sphere meshes and materials. Hidden roots suspend processing. Prepare the roots during loading, then switch visibility instead of rebuilding them.
- Reuse representative organism nodes by visible appearance. Keep at most 128 inactive pooled agents, in addition to the active representative cap of 56. Nonvisual research no longer rebuilds their bodies. Share repeated armor geometry.
- Apply motion/shader changes only when the setting or stress state changes, rather than rewriting uniforms every idle frame. Newly activated/recycled organisms inherit the current motion setting.
- Cache parsed immutable content tables. Each campaign still owns its mutable world state.
- Refresh resources, selected-habitat labels, affordability, protection timers, and objectives in place during ordinary turns. Rebuild layout when its structure changes; cache the adaptation archive independently.
- Retain synchronous save validation, backup and replacement. Ordinary save work measured roughly 3.8–8.6 ms; saving has not been skipped or deferred to obtain these results.

Caching trades additional retained memory for less allocation and scene construction. Counts are bounded, but this pass did not establish a peak-memory budget on low-memory hardware. Additional machines, long sessions and independent player tests remain necessary.

## Reproduce

Extract the Windows ZIP to a local Windows folder before playing or profiling. The local-drive comparison is authoritative here. Earlier reports launched directly from a WSL network path showed additional pauses in some runs; storage-path effects and background scheduling were not independently isolated.

Run `Profile Session.cmd` for the 120-second session, or:

```sh
LUCA.console.exe -- --profile-session --session-seconds=120
# From source:
godot --path native -- --profile-session --session-seconds=120
```

The report defaults to `user://performance-session.json`; Settings → Open save folder reveals that directory. Use `--session-output=PATH` after `--` to choose a destination. Duration is clamped to 12–600 seconds. `Benchmark.cmd` remains a shorter six-scene sample, now using wall-clock intervals rather than smoothed process delta.

The source regression suite checks scene identity/suspension, actor reuse, motion after scene changes, independent model state, archive reuse, incremental habitat/resource/protection updates, and objective visibility across resource thresholds. Classic model parity, complete classic/living UI campaigns, and representative ecosystem rendering checks also passed. UI tests emit Button signals; they are not physical mouse tests.

Godot's [viewport timing API](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) and [pipeline compilation guidance](https://docs.godotengine.org/en/4.6/tutorials/performance/pipeline_compilations.html) describe the separate graphics measurements used by the harness.

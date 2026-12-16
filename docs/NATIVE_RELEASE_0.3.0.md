# Native desktop release — v0.3.0

## Delivery

- Windows: `releases/LUCA-Windows-0.3.0.zip`; extract it and run `LUCA.exe` or `Play LUCA.cmd`.
- Compatibility launcher: `Compatibility Mode.cmd` selects OpenGL.
- Linux: `releases/LUCA-Linux-0.3.0.zip`; extract, make `LUCA.x86_64` executable if needed, and run it.
- Source: `native/project.godot`; run `godot --path native` with Godot 4.7.2.

Both executables embed the game content and run without a browser, server, Node.js, or editor. The Windows build is an unsigned local release. Engine and third-party notices accompany the distribution.

## Implemented port

The five epochs, three worlds, difficulties, eighteen adaptations, inherited traits, three metabolisms, branching lineages, environmental events, colony actions, arks, extinction, and final victory all execute in GDScript. Native Controls provide research, habitat selection, lineage/source dialogs, priorities, a chronicle, settings, and file dialogs. The six 3D scales appear in the prologue, with campaign views changing by epoch. Settings include render quality, reduced motion, audio, and access to the save folder.

The native game preserves browser version-1 JSON saves. Export in the browser and import in Godot, or export natively to return to the browser. Native autosaves are local files with a previous-valid-generation backup and temporary-file replacement. The app does not automatically read browser storage.

## Verification

- 1,120 native model assertions, including eighteen complete campaigns matched turn by turn against JavaScript reference traces.
- All three worlds × three difficulties × chemical/mixed strategies reached victory.
- Resource, population, colony health, habitat nutrients, RNG scheduling, adaptation, mission, and victory state parity within 0.000001.
- Full native UI integration journey using Button signals, including event choices, source selection, branching, research, all five epochs, and the ending.
- Completed native save restores, malformed saves fail, and corrupt latest save recovers from backup.
- Native scene initialization, graphical screenshots, and exported Windows/Linux headless startup checks passed.
- Windows executable ran all six rendered scene benchmarks on the NVIDIA GPU.

UI integration uses Godot signals rather than physical mouse clicks. Human balance testing and broader hardware testing remain important.

## Measured Windows performance

Measured on this machine: Intel Core i9-14900HX, NVIDIA GeForce RTX 4060 Laptop GPU, Vulkan Forward+, Balanced quality, 1280×800 window with a 1440×900 logical viewport, 0.85 3D scale, and a 60 FPS cap. Each scene has approximately one second of warm-up followed by three seconds of process-frame samples.

| Scene | Mean application FPS | 95th-percentile frame time |
|---|---:|---:|
| Universe | 60.0 | 16.7 ms |
| Galaxy | 60.0 | 16.7 ms |
| Star system | 60.0 | 16.7 ms |
| Ocean planet | 60.0 | 16.7 ms |
| Hydrothermal vent | 60.0 | 16.7 ms |
| Protocell | 60.0 | 16.7 ms |

The machine-readable report accompanies the Windows build as `benchmark-windows.json`. These are short capped application-frame samples, not GPU timing, a long gameplay stress test, or a guarantee for future assets. A first run before shader/driver warm-up ranged roughly 54–60 FPS. WSL's llvmpipe software renderer managed approximately 25–48 FPS; run the native Windows executable to use the RTX GPU.

`Benchmark.cmd` repeats the six-scene sampling and saves `benchmark.json` in the game's user-data folder. It exits afterward without changing campaign state.

## Remaining scope

The delivered port is playable from start to finish. Visuals are procedural and stylized, with simplified geometry. It does not yet include detailed authored creature models, animation rigs, free-form anatomy, rich predator/prey ecosystems, civilization simulation, or a seamless universe at physically accurate scales. Those larger design ambitions remain further content and engineering work.

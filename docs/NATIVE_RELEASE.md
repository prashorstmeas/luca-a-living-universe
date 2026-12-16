# Native performance release — v0.4.1

The living ecosystem campaign now reuses prepared 3D scenes and organism bodies, caches shared content/geometry, and updates ordinary campaign HUD changes in place. A short loading screen prepares all six scales. Existing classic and living saves retain their current format and rules; save validation and backups remain active. The previous v0.4.0 executables are preserved in their versioned directories.

## Measured result

A controlled 120-second Windows RTX 4060 session averaged 59.64 FPS at a 60 FPS cap. Mean campaign operation time dropped from 40.31 ms to 9.90 ms; mean scene-switch operation time dropped from 23.48 ms to 0.094 ms. Frames over 50 ms fell from 22 to 3 across the complete workload. Both comparison builds ran from local Windows storage.

This is not a locked-60-FPS result: the optimized run still reached 68.22 ms on its worst frame, and campaign P95 frame time remained about 20 ms. Graphics preparation took about 205 ms separately during loading. See [the full performance report](PERFORMANCE_0.4.1.md) for settings, phase results, methodology, raw data, and limits.

## Play and profile

Extract `LUCA-Windows-0.4.1.zip` to a local Windows folder, then run `LUCA.exe` or `Play LUCA.cmd`. `Compatibility Mode.cmd` selects OpenGL for older hardware. `Profile Session.cmd` runs an isolated 120-second workload and writes `performance-session.json` in the game's user-data folder. `Benchmark.cmd` provides a shorter scene sample. Profiling does not replace campaign progress. The Linux export is `LUCA-Linux-0.4.1.zip`; no browser, server, editor or Node.js is needed for either export. Builds remain unsigned.

## Validation and remaining work

The performance regression suite, 1,120-check classic parity suite, complete classic/living native UI campaigns, and ecosystem view checks passed. The profiling harness also completed a headless smoke check after a reporting-only correction. The Windows graphical workload used the same gameplay/rendering code as this package. Linux export/startup is checked headlessly; RTX Windows results do not describe Linux/WSL software rendering.

Ecology rules and content are unchanged in this patch. [v0.4.0 release notes](NATIVE_RELEASE_0.4.0.md) retain the 108 automated ecology journeys, controls, save-format guidance, and balance limitations. Independent human testing, additional hardware/long-session validation, authored anatomy and animation, broader food webs, and further scope from the original vision remain production work.

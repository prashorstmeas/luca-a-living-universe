# Living ecosystem release — v0.4.0

## What changed

The native campaign now has a local food web and an animated 3D habitat. Rival microbes consume nutrients and reduce yields. Grazers suppress rival microbes but also reduce colony integrity and growth. Mutualists improve colony yield/repair and recycle organic leftovers. Their state persists per habitat and advances with campaign generations.

Four new actions provide responses: protect a colony, establish mutualists, recycle leftovers, and limit rivals. Armor, movement, resilient specializations, and ecological diversity affect survival. Protection lasts four generations including its action turn; suppressing grazers can let rival microbes recover. These are bounded gameplay guilds, not a calibrated ecological simulation.

Visible bodies inherit specialization color and shape. Membranes, ion transport sites, armor, flagella, photosynthetic pigments, and joined cells change with adaptations. Representative agents swim, seek nutrient particles, evade grazers, make feeding contacts, and emerge through a growth animation as sampled population grows. Visual contacts do not independently consume campaign resources.

Vent plumes now originate at chimney outlets and respond to chemical flow. Nutrient particle density follows local nutrients; oxygen affects water haze and stressed membranes. Mineral surfaces use procedural shading. Observe the living habitat opens a larger view with orbit controls, a legend, and animation pause.

## Pacing and compatibility

The campaign remains turn-based. Observation never advances the simulation. Space pauses/resumes animation while observing, and Escape returns to the campaign. Reduced motion freezes agent movement and membrane animation.

New games default to Living ecosystem, using native save format 2. The checkbox on the setup screen can start a classic campaign. Existing version-1 campaigns remain classic; Enable living ecosystem explicitly opts them into the new rules. The older browser game cannot load format-2 saves. Native format-1 exports still work in the browser.

v0.4 writes `universe-v2.json` and its backup. It can continue a previous `universe.json` when no new save exists; it does not replace that old file. Native executables are exported to versioned folders, keeping the earlier executable intact. Use one game window for active progress.

## Automated playtesting and balance

The initial test pass showed that grazers emerged too slowly for protection to matter. Predator emergence and growth were adjusted. Subsequent test strategies used all four ecological actions. Recycling was checked for consuming organic leftovers once, and a high-pressure scenario established that neglect can cause extinction while protection and repair preserve the same colony.

These are automated strategy runs and visual inspection, not independent human playtests. Success of known strategies does not prove final balance or player enjoyment.

| Metric | Result |
|---|---:|
| Complete ecology journeys | 108 |
| Victories | 108 |
| Assertions in ecological suite | 28626 |
| Generation range | 47–64 |
| Mean generations: chemical route | 54.4 |
| Mean generations: mixed route | 58.8 |
| Mean generations: mobile route | 53.4 |
| Test actions: protect | 87 |
| Test actions: cooperate | 466 |
| Test actions: recycle | 267 |
| Test actions: limit_rivals | 119 |

The 108 journeys cover three worlds × three difficulties × four seeds × three strategies. They are deterministic, informed strategies; all winning without colony losses does not mean blind or casual play has that outcome. The ecological stress fixture separately tests extinction. The classic 1,120-check native/browser parity suite remains available. Native UI tests cover the classic path, all four ecological actions, the observation screen, a complete living campaign, and restoration of its format-2 save. A rendering test checks adapted body parts, grazers, the agent cap, depleted food, reduced motion, and absence of simulation drift.

Raw results: `docs/ecology-balance.json`.

## Delivery

Extract `releases/LUCA-Windows-0.4.0.zip`, then run `LUCA.exe` or `Play LUCA.cmd`. Compatibility Mode.cmd selects OpenGL. A Linux export is also included in `LUCA-Linux-0.4.0.zip`. No browser, editor, or Node.js runtime is required. These remain unsigned local builds.

## Graphics verification

The new Windows build is benchmarked on the RTX 4060 using Forward+ after shader warm-up. The release includes its measured `benchmark-windows.json`. Consult that report for this version; the previous version’s 60 FPS result is not assumed to carry over to the more detailed ecosystem. The samples are short, capped application-frame measurements rather than GPU timings or a full gameplay soak.

## Remaining production work

The ecosystem uses representative agents and bounded guild indices. Full molecular simulation, detailed authored anatomy/rigging, a broad food-web simulation, civilizations, localization, and independent human playtests remain further work.

### Measured v0.4 Windows repeat

Renderer: Forward+ / Vulkan, RTX 4060 Laptop GPU, Balanced settings, 60 FPS cap. Logical viewport 1440×900, initial window 1280×800. One second of warm-up and about three seconds of samples per scene.

| Scene | Mean FPS | P95 frame time |
|---|---:|---:|
| Universe | 49.7 | 16.7 ms |
| Galaxy | 54.0 | 16.7 ms |
| Star system | 45.0 | 16.8 ms |
| Ocean planet | 53.5 | 18.6 ms |
| Hydrothermal vent | 54.0 | 16.7 ms |
| Protocell | 43.7 | 116.7 ms |

The repeat ranged approximately 44–54 FPS and still included occasional pauses. The first run ranged approximately 39–52 FPS. This version is not being reported as a steady 60 FPS build. Low quality and Compatibility options remain available, but have not been established as a guaranteed fix for the remaining spikes. The raw first and repeated reports are both distributed. No independent human balance study has been conducted.

# v0.4.1 performance extension

Scene roots and repeated meshes/materials are cached across the six rendered scales. Inactive roots suspend processing. Organism pools retain at most 128 inactive representatives in addition to the 56 active-agent cap. Shader motion/stress settings update on changes. Static content tables are parsed once; mutable campaign state remains independent. Ordinary HUD turns update retained controls; structural changes rebuild the layout. Startup prepares scopes behind a loading screen. Synchronous validated saves and backups remain intact. See `PERFORMANCE_0.4.1.md` for measured results and limits.

# v0.4.0 extension

`native/scripts/ecology.gd` owns persistent rival, grazer, mutualist and detritus state per habitat. The campaign delegates modifiers and one ecology update per turn to it. New campaigns use save format 2; classic saves use format 1. `living_ecosystem.gd` is a bounded representative view and never mutates game state. The view samples AI at roughly 7 Hz and animates movement at render rate, with a maximum of 56 representative agents. Plumes and food use MultiMesh instancing. Reduced motion disables movement and shader ripples. Tests verify model/view separation.

New ecological tests and balance reports are documented in `NATIVE_RELEASE.md`. The original architecture below describes the classic port; its statement about a single shared format applies only to classic campaigns.

# Technical design

## Current native game

The primary desktop implementation is Godot 4.7.2. `native/scripts/campaign_model.gd` owns the deterministic simulation, `campaign.gd` builds Controls and orchestrates actions, `save_store.gd` implements persistence, and `universe.gd` builds the native 3D scenes. `native/data/campaign.json` contains the same content as `web/game/data.js`.

The default renderer is Forward+, tested with Vulkan on Windows/NVIDIA. Compatibility uses OpenGL and is available through a separate launcher. Low/Balanced/High quality changes 3D render scale and MSAA. Motion and audio can be disabled. Meshes and MultiMesh stars keep the scenes independent of browser graphics contexts.

The game remains turn-based: validated commands apply direct consequences, advance exactly one generation, update colonies and environmental conditions, process missions, and check events and extinction. Graphics animate independently. Policy changes and habitat selection cost no turn. Events prevent new actions until resolved, and event resolution adds no extra generation.

There are 14 possible colony locations, 24 archived lineages, 240 units per stored resource, and 100 chronicle entries. This supports a finite campaign, rather than unbounded individual organisms or galaxy simulation. All resource units and timescales are game abstractions.

## State portability and reliability

The native and browser games share the version-1 JSON envelope. Godot validates resource ranges, content IDs, lineage references, habitat state, mission state, logs, and schema version before replacing current progress. Authoritative habitat rules are restored from content data. Malformed JSON and unknown versions fail cleanly.

Native saves use a temporary write and replacement, with a previous-valid-generation backup. Import/export uses filesystem dialogs and explicit load confirmation. Settings → Open save folder exposes the OS-specific path. The application does not inspect browser storage; users export and import to move between versions.

## Tests and exports

Native model tests perform 1,120 checks, including eighteen full reference campaigns across worlds, difficulties, and routes. Numeric state is compared with JavaScript after every command within a 0.000001 tolerance. Native UI integration completes all five epochs using Button signals and tests completed-save restoration. Additional tests cover invalid actions, malformed saves, extinction, and backup recovery.

Godot export presets produce embedded-pack Windows x86-64 and Linux x86-64 executables. Both were started without the editor in headless smoke checks. Windows graphical rendering was benchmarked on the RTX 4060. See `NATIVE_RELEASE.md` for measurements. The release is unsigned and has no installer, multiplayer server, cloud save, account, or app-store integration.

## Browser implementation

`web/` retains the JavaScript/Canvas 2D campaign, Web Audio, and localStorage saves. The optional cinematic uses WebGL/GLSL. Python serves browser files for local development; Node.js and Playwright run the browser tests. None of these tools is needed to play the native executable.

## Remaining production work

The port provides the existing full campaign in a native engine. It does not add high-detail authored creatures, skeletal animation, free-form anatomy, richer food webs, civilization management, or continuous simulation across all scales. Those remain extensions of the original larger vision. Human balance testing, additional hardware testing, localization, and art/audio production also remain.

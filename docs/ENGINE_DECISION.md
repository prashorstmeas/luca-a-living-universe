# Native engine decision and implementation status

Godot 4.7.2 is the selected desktop engine. The complete five-epoch campaign is ported to GDScript and connected to native UI, procedural 3D scenes, native saves, and Windows/Linux exports. The browser version remains a reference and alternative interface.

| Component | Native implementation |
|---|---|
| Engine | Godot 4.7.2 |
| Languages | GDScript and Godot spatial shaders |
| Main renderer | Forward+ / Vulkan on the tested Windows build |
| Alternative renderer | Compatibility / OpenGL |
| Target | Windows x86-64; Linux x86-64 export also provided |
| Simulation | Deterministic, turn-based, fully native |
| UI | Godot Controls, dialogs, settings and file pickers |
| Saves | Atomic local JSON writes, recovery backup, import/export |
| Artwork | Sphere/cylinder meshes, MultiMesh stars, procedural ocean shader |
| Current release | Native living ecosystem campaign v0.4.1 (performance patch) |

The old browser-save schema remains available for classic campaigns. New living ecosystem games use native schema 2. Eighteen reference journeys were replayed in Godot and matched resources, populations, health, nutrients, RNG/event scheduling, adaptations, transit, and victory state. Native UI controls were also exercised through a full campaign.

The Windows export used the NVIDIA GeForce RTX 4060 Laptop GPU. The Linux/WSL renderer used llvmpipe software rendering; it is not a useful estimate of native Windows performance. See `NATIVE_RELEASE.md` for measurements and limitations.

The renderer choices follow Godot's [official renderer documentation](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html). Complex future art still requires profiling. Selecting a native engine does not by itself make arbitrary visual complexity inexpensive.

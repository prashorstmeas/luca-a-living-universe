# LUCA: A Living Universe — browser build

`index.html` is the complete turn-based campaign. `game.html` redirects to it. `intro.html` is the optional 90-second cosmic prologue and links to the campaign. `vent.html` preserves the earlier real-time mineral-pore experiment.

Serve this folder with `python3 tools/serve.py` from the project root. The campaign runs without external asset downloads, JavaScript packages, or WebGL. The prologue requires WebGL and optionally fetches Google Fonts, with a system sans-serif fallback.

See the root README and `docs/` for game rules, technical details, validation, and production limits.

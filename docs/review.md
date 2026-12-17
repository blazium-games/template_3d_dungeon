# Review: Dungeon 3D (phase 2, art and polish)

## What was missing or weak

- Gameplay readability: walls were 1.1-unit grey boxes seen at 45 degrees, so in the maze carvers they hid most corridors. The start cell (green) and the exit (gold) were one tinted box each and easy to miss. The walker was a small red block.
- Art: everything was one vertex-coloured SurfaceTool mesh. No textures, no props, flat grey background.
- Audio: none.
- Feedback: rules worked but nothing showed them. A blocked step, a locked exit, and taking the token all did nothing visible. Only the top-left label changed.
- HUD: one default-font label (`rooms  seed 3`). No pause screen, no hint of the controls or the token state.
- Docs: the README described boxes and a red block. No credits, no Blazium Games publishing section, media links were relative (they break in the release zip, which leaves out docs/media).

## What changed

- Art: KayKit Dungeon tiles drawn with one MultiMesh per piece (three floor variants, wall blocks), so all sixteen carvers rebuild cheaply. Walls are 0.7 high and the camera is steeper (about 60 degrees), so corridors stay visible. Walls with no floor beside them are darker, so the carved shape reads at a glance. Up to ten mounted torches with flickering lights sit on the south wall faces. The start cell has a green ring and a floating, spinning key. The exit is a grate that is shut and dim without the key, and opens with a glow and rising sparks once the key is held. The walker is the KayKit knight with Idle, Walking, Hit and Interact clips from the shared Rig_Medium animation files.
- Lighting: dark purple background, dim moonlight with shadows, warm torch, key, exit, and walker lights, SSAO, glow, light fog, filmic tonemap.
- Feedback for each rule: a blocked step makes the knight lean into the wall, plays an impact, shakes the screen, and shows "A wall blocks that step". F on the exit without the key shows "Locked: take the key on the start cell first" with an error tone. Taking the key sparks, plays a coin sound, and turns the HUD key line green. Reseed and carver cycle each have a sound and a notice. Stepping onto the key or the exit shows what F will do there. The map drops in with a short tween on every rebuild. Going down plays a jingle and fades to black. The deeper floor fades in.
- HUD: m5x7 font, a #231C37 panel with an #AD41DE accent bar (title, carver and seed, carver index, key state), a notice line, a control hint, a "Made with Blazium" line, and a "Paused / Esc to resume" veil.
- Sound: seven short CC0 sounds, kept quiet (about -10 to -22 dB), and a quiet Ninja Adventure music loop (676 KB ogg).
- Scenes: `scenes/deeper.tscn` now inherits `scenes/opener.tscn` and only overrides the carver, seed, and follow_path, so the two floors cannot drift apart. The `MapMesh` node is now `Map` (only the presenter used it).
- Capture driver: `DEMO_NO_CAPTIONS=1` and `DEMO_NO_HUD=1` switches for clean frames. It waits for the descent fade and steps a little slower so the walk is readable.
- README: absolute media links, header image, updated feature and file list, "Publish on Blazium Games", and "Credits". `assets/CREDITS.md` lists every file used. `docs/.gdignore` keeps docs/media out of the import.

Rules, tests, and the MCP tools are unchanged. `scripts/rules.gd` and `scripts/carvers.gd` were not touched.

## Still left

- The camera frames the whole grid, so the knight is small (about 0.9 units at 24 x 16). A follow camera or a zoom toggle would help larger grids.
- Wall tops are the plain top face of the KayKit foundation block. Proper wall pieces (wall, corner, T-split chosen by neighbours) would look better but need autotile logic.
- F on the exit without the key still cycles the carver (that is the documented rule), so the locked notice is shown on the next map. A game would probably keep the map.
- The first headless import of the KayKit glTF files prints `ERROR: Parameter "t" is null.` once per model (engine importer bug). A second import is clean and the models render.
- The music restarts when the deeper floor loads, because each floor owns its players.

# Dungeon 3D

![Dungeon 3D](https://raw.githubusercontent.com/blazium-games/template_3d_dungeon/master/docs/media/header.png)

![Dungeon 3D screenshot](https://raw.githubusercontent.com/blazium-games/template_3d_dungeon/master/docs/media/screenshot.png)

[Watch the preview (MP4)](https://github.com/blazium-games/template_3d_dungeon/blob/master/docs/media/preview.mp4)

The same sixteen seeded carvers, built from KayKit dungeon tiles and walked by a KayKit knight. Primary cycles the carver. Leap changes the seed. A step into a wall is rejected. The exit opens the next scene only when the path joins.

Follow-on scene: `scenes/deeper.tscn`.

## Open

Download the editor from [blazium.app/download](https://blazium.app/download), or install it with:

```text
blazium-cli install latest-release
```

Open this folder and press Play. The main scene is `scenes/opener.tscn`.

## What you get

- Sixteen seeded dungeon carvers (rooms, caves, noise, walks, and ten maze algorithms) built into one grid. Floors and walls are KayKit Dungeon tiles drawn with one MultiMesh per piece, so every carver stays cheap. Torches hang on the south wall faces. The start cell has a green ring and a floating key, the exit is a glowing grate, and you are an animated KayKit knight.
- Feedback for every rule: a notice line, a sound, and a small motion (the knight leans into a blocked wall, the screen shakes, the key sparks, the exit grate opens and glows once you hold the key).
- A HUD in the Hub colours with the m5x7 font, a pause veil, a quiet music loop, and a fade on the way down.
- A small loop with two rejections: you cannot step into a wall, and the exit only opens once you hold the start token and the path from start to exit joins.
- A follow-on floor, `scenes/deeper.tscn`, that the exit loads.
- Autowork tests for every carver and every rule.

## How to play

1. Press F on the start cell (the green ring with the key). That picks up the key (the start token) and cycles to the next carver. Keep pressing F to look through the carvers, or Space to reroll the seed.
2. Walk to the exit grate with WASD (or the d-pad). It opens and glows once you hold the key.
3. Press F on the exit. With the token, you go down to `scenes/deeper.tscn`. Without it, F only cycles the carver.

Escape pauses.

## Where to start editing

- `scripts/rules.gd`: the rules. Carve, wall check, path check, token, and the exit gate.
- `scripts/carvers.gd`: the sixteen generators.
- `scripts/presenter.gd`: input, feedback (notices, sounds, shake), and the camera.
- `scripts/dungeon_art.gd`: the KayKit tiles, torches, key, and exit grate. Swap pieces here.
- `scripts/hero.gd`: the knight and its Rig_Medium animation clips.
- `scripts/hud.gd`: the panel, the notice line, the pause veil, and the fade.
- `assets/`: the CC0 art, sounds, music, and font. See [assets/CREDITS.md](assets/CREDITS.md).
- `scenes/opener.tscn` and `scenes/deeper.tscn`: which carver, seed, and size each floor starts with.
- `tests/gdscript/test_loop.gd`: the rule tests. Add one for every new reject.
- `tools/capture/capture.tscn`: the scripted demo used to record the preview. Run it with `blazium --path . res://tools/capture/capture.tscn`. It prints `DEMO ok` or `DEMO FAIL` for each rule it checks. Set `DEMO_NO_CAPTIONS=1` to hide its captions, or `DEMO_NO_HUD=1` to hide the HUD too.

## Controls

WASD or the gamepad d-pad steps onto a floor cell. Space or the south gamepad button carves the same carver with the next seed. Escape or Start pauses. F, left click, or the west gamepad button cycles the carver, and opens the next scene when you are standing on the exit.

Carvers, in cycle order: `rooms`, `span`, `split`, `cave`, `noise`, `walk`, `maze`, `prims`, `kruskal`, `aldous`, `wilson`, `hunt`, `eller`, `binary`, `sidewinder`, `growing`.

## Tests

From this folder, with `blazium` on your PATH:

```text
blazium --headless --path . -s res://run_tests.gd
python tools/check_names.py
```

Exit code 0 on both is the pass. Crash reporting is in [docs/crash-reporting.md](docs/crash-reporting.md). How to extend this starter is in [docs/engineer.md](docs/engineer.md).

Game MCP tools: `read_dungeon3d, reset_dungeon3d, set_halt, exercise_dungeon3d`. `exercise_*` calls one public rule method. Pass `action` and an `args` array. Actions include `carve`, `path_joins`, `next_name`, and `may_step`. It is not eval. Headless Autowork does not start MCP unless you also pass `--enable-mcp`.

## Blazium Engine

[Blazium Engine](https://blazium.app) is the free MIT game engine. The editor belongs to it. `blazium-cli` installs editors, manages projects, remote-controls a running editor, and deploys to Steam and itch.io. Two lines ship: `blazium-dev` is the Godot 4.3+ line, and `blazium_4.8` is the Godot 4.8+ line. Hub, the crash reporter, skills, and subagents track `blazium_4.8`.

## Publish on Blazium Games

Games made from this starter can be published on [Blazium Games](https://blazium.games). Docs are at [docs.blazium.games](https://docs.blazium.games). Upload builds with `chauffeur`, from the `@blazium-games/cli` package. The Blazium engine and the Blazium Games store are independent: a game on the store does not have to use the engine, and the engine does not require the store.

## Blazium Games

[Blazium Games](https://blazium.games) is a separate store, operated by Divine Games, Inc. It is the platform for playing and publishing games, applications, mods, and assets. A game on that store does not have to be made with the Blazium engine, and the engine does not require that store. `chauffeur` is the only upload tool for Blazium Games. Docs are at [docs.blazium.games](https://docs.blazium.games).

## Community

- Official website: [https://blazium.app/](https://blazium.app/)
- IndieDB blog: [https://www.indiedb.com/engines/blazium-engine](https://www.indiedb.com/engines/blazium-engine)
- Official community: [Discord](https://blazium.app/chat)
- Docs: [docs.blazium.app](https://docs.blazium.app)

## Platform

- Docs: [docs.blazium.app](https://docs.blazium.app) and [docs.blazium.games](https://docs.blazium.games)
- Skills: `npm install @blazium-engine/skills`
- Editor MCP: http://127.0.0.1:6506/mcp for scenes, scripts, and Autowork tools
- Game MCP: http://127.0.0.1:6507/mcp for this starter only
- CLI: [blazium-cli](https://github.com/blazium-games/blazium-cli) installs the editor. It is not the Games uploader.
- Hub: [BlaziumHub](https://github.com/blazium-games/blazium-hub) opens projects in the editor
- Launcher: [BlaziumLauncher](https://github.com/blazium-games/games_launcher) plays store games. It does not open this starter.
- Support: [blazium-games/support](https://github.com/blazium-games/support/issues). Status: [status.blazium.games](https://status.blazium.games)

Run one starter at a time. Every starter uses ports 6506 and 6507.

## Support

- Bugs in this starter: open an issue on this repository.
- Engine bugs: [blazium-games/blazium](https://github.com/blazium-games/blazium/issues).
- Store, account, or payment issues: [blazium-games/support](https://github.com/blazium-games/support/issues) or [blazium.games/support](https://blazium.games/support). Email [support@blazium.games](mailto:support@blazium.games) for account and payment problems. Do not post passwords, login codes, API keys, or payment details.
- Security reports: use the private advisory on [blazium-games/support](https://github.com/blazium-games/support/security/advisories/new). Do not open a public issue.
- Status: [status.blazium.games](https://status.blazium.games).

## Credits

Art, sounds, music, and the font are CC0 packs by Kay Lousberg (KayKit), pixel-boy, obsydianx, and Daniel Linssen. The full list is in [assets/CREDITS.md](assets/CREDITS.md).

## License

Licensed under the MIT License. See [LICENSE](LICENSE).

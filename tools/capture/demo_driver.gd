extends Node

# Scripted demo for the preview video. It is not part of the game.
# Run: blazium --path . res://tools/capture/capture.tscn
# It moves itself to the root, opens scenes/opener.tscn the normal way,
# then feeds keys through Input.parse_input_event and prints what the rules did.
# In the editor it does nothing.
# DEMO_NO_CAPTIONS=1 hides the captions. DEMO_NO_HUD=1 also hides the HUD, for clean header frames.

const OPENER := "res://scenes/opener.tscn"
const STEP_FRAMES := 4

var caption: Label
var failures: int = 0
var clean := OS.get_environment("DEMO_NO_CAPTIONS") == "1"
var bare := OS.get_environment("DEMO_NO_HUD") == "1"

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var band: CanvasLayer = CanvasLayer.new()
	band.layer = 10
	add_child(band)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 28)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 8)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.anchor_left = 0.0
	caption.anchor_right = 1.0
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_top = -100.0
	caption.offset_bottom = -56.0
	caption.visible = not (clean or bare)
	band.add_child(caption)
	_run.call_deferred()

func _run() -> void:
	# Keep this node alive across scene changes, then load the real main scene.
	var tree: SceneTree = get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file(OPENER)
	await _frames(2)
	var game: Node = tree.current_scene
	_hide_hud(game)
	_say("Dungeon 3D: sixteen seeded carvers, built from KayKit tiles")
	_report(game, "boot")
	await _frames(45)

	# Walk north until the next cell is a wall, then push into it once more.
	_say("WASD steps onto floor cells. A step into a wall is rejected")
	for _i in 20:
		if not game.rules.may_step(game.cells, game.cols, game.rows, game.walker + Vector2i(0, -1)):
			break
		await _tap("w")
		await _frames(STEP_FRAMES + 3)
	var before: Vector2i = game.walker
	await _tap("w")
	await _frames(8)
	await _tap("w")
	_check(game.walker == before, "wall step rejected at %s" % before)
	await _frames(24)

	# Reject: standing on the exit without the start token does not descend.
	_say("On the exit without the token: no way down, F cycles instead")
	await _walk_to_exit(game)
	await _tap("f")
	_check(tree.current_scene == game and game.map_name == "span", "exit without token rejected")
	_report(game, "after F on exit")
	await _frames(24)

	# Leap changes the seed.
	var seed_before: int = game.seed_value
	_say("Space carves the same carver with the next seed")
	await _tap("space")
	_check(game.seed_value == seed_before + 1, "seed advanced")
	await _frames(24)

	# Primary cycles the carver. The first press on the start cell takes the token.
	_say("F cycles the carver (and picks up the token on the start cell)")
	for _i in 7:
		var was: String = game.map_name
		await _tap("f")
		_check(game.map_name == game.rules.next_name(was), "cycled to " + game.map_name)
		_report(game, "cycle")
		await _frames(15)
	_check(game.rules.token_held, "token held")

	# Goal: walk the joined path to the exit and press F.
	_say("%s seed %d: walk to the exit with the token" % [game.map_name, game.seed_value])
	await _walk_to_exit(game)
	_check(game.walker == game.exit_cell, "reached exit")
	_say("F on the exit opens the next scene")
	await _frames(12)
	await _tap("f")
	await _frames(30)
	var deeper: Node = tree.current_scene
	_hide_hud(deeper)
	_check(deeper != game and deeper.name == "Deeper", "deeper scene opened")
	_report(deeper, "deeper")
	_say("scenes/deeper.tscn: the next floor")
	await _frames(60)
	print("DEMO done failures=%d" % failures)
	tree.quit(failures)

func _hide_hud(game: Node) -> void:
	if bare:
		game.get_node("Hud").visible = false

func _say(text: String) -> void:
	caption.text = text
	print("DEMO caption: " + text)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print("DEMO %s: %s" % ["ok" if ok else "FAIL", what])

func _report(game: Node, tag: String) -> void:
	print("DEMO %s map=%s seed=%d walker=%s start=%s exit=%s" % [
		tag, game.map_name, game.seed_value, game.walker, game.start_cell, game.exit_cell
	])

func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame

func _tap(key: String) -> void:
	var codes: Dictionary = {"w": KEY_W, "a": KEY_A, "s": KEY_S, "d": KEY_D, "f": KEY_F, "space": KEY_SPACE}
	var down: InputEventKey = InputEventKey.new()
	down.physical_keycode = codes[key]
	down.keycode = codes[key]
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(1)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)

func _walk_to_exit(game: Node) -> void:
	for step in _route(game):
		var key: String = {Vector2i(-1, 0): "a", Vector2i(1, 0): "d", Vector2i(0, -1): "w", Vector2i(0, 1): "s"}[step]
		await _tap(key)
		await _frames(STEP_FRAMES)

func _route(game: Node) -> Array[Vector2i]:
	# Breadth-first search over floor cells, the same test the presenter uses.
	var from: Dictionary = {game.walker: game.walker}
	var queue: Array[Vector2i] = [game.walker]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == game.exit_cell:
			break
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = at + step
			if from.has(nxt) or not game.rules.may_step(game.cells, game.cols, game.rows, nxt):
				continue
			from[nxt] = at
			queue.append(nxt)
	var steps: Array[Vector2i] = []
	var at: Vector2i = game.exit_cell
	while from.has(at) and at != game.walker:
		steps.push_front(at - from[at])
		at = from[at]
	return steps

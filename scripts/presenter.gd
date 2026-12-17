extends Node3D

# Reads input, calls the rules, and tells the art, walker, HUD and sound what happened.
# Every rule answer gets feedback: a notice line, a sound, and a small motion.

const Rules = preload("res://scripts/rules.gd")
const SOUNDS := {
	"step": ["res://assets/obsydianx_interface_sfx/cursor_style_2.ogg", -22.0],
	"cycle": ["res://assets/obsydianx_interface_sfx/confirm_style_1_001.ogg", -14.0],
	"deny": ["res://assets/obsydianx_interface_sfx/error_style_1_001.ogg", -12.0],
	"bump": ["res://assets/pixelboy_ninja_adventure/impact.wav", -12.0],
	"pickup": ["res://assets/pixelboy_ninja_adventure/gold1.wav", -10.0],
	"reseed": ["res://assets/pixelboy_ninja_adventure/whoosh.wav", -14.0],
	"descend": ["res://assets/pixelboy_ninja_adventure/success1.wav", -10.0],
}
const MUSIC := preload("res://assets/pixelboy_ninja_adventure/dark_castle.ogg")
const BAD := Color("#FF7A7A")
const GOOD := Color("#7CE38B")
const GOLD := Color(1.0, 0.8, 0.35)

@export var map_name: String = "rooms"
@export var seed_value: int = 3
@export var follow_path: String = "res://scenes/deeper.tscn"
@export var cols: int = 24
@export var rows: int = 16

var rules = Rules.new()
var cells: PackedByteArray = PackedByteArray()
var start_cell: Vector2i = Vector2i.ZERO
var exit_cell: Vector2i = Vector2i.ZERO
var walker: Vector2i = Vector2i.ZERO

var _players: Dictionary = {}
var _leaving := false
var _shake := 0.0

func _ready() -> void:
	var eye: Camera3D = get_node("Eye")
	eye.current = true
	_make_sounds()
	_show_map()
	var hud = get_node("Hud")
	hud.cover()
	hud.fade_to(0.0, 0.5)
	if follow_path != "":
		hud.notice("Take the key on the green ring, then find the exit", GOLD)
	else:
		hud.notice("The deeper floor: %s, seed %d" % [map_name, seed_value], GOOD)

func _process(delta: float) -> void:
	# Gentle screen shake after a bump. It decays on its own.
	var eye: Camera3D = get_node("Eye")
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	eye.h_offset = randf_range(-1.0, 1.0) * _shake * 0.12
	eye.v_offset = randf_range(-1.0, 1.0) * _shake * 0.12

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("leap"):
		seed_value += 1
		_show_map()
		_play("reseed")
		get_node("Hud").notice("Seed %d: same carver, new layout" % seed_value)
		return
	if event.is_action_pressed("primary"):
		_primary()
		return
	var step: Vector2i = Vector2i.ZERO
	if event.is_action_pressed("stride_west"):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("stride_east"):
		step = Vector2i(1, 0)
	elif event.is_action_pressed("stride_north"):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("stride_south"):
		step = Vector2i(0, 1)
	if step == Vector2i.ZERO:
		return
	var nxt: Vector2i = walker + step
	if not rules.may_step(cells, cols, rows, nxt):
		_bump(step)
		return
	walker = nxt
	get_node("Walker").step_to(walker, step)
	_play("step")
	_hint_cell()

func _primary() -> void:
	var took: bool = walker == start_cell and not rules.token_held
	if walker == start_cell:
		rules.take_token()
	if follow_path != "" and rules.may_deeper(cells, cols, rows, start_cell, exit_cell, walker):
		_descend()
		return
	var note: String = "Carver: %s" % rules.next_name(map_name)
	var tint: Color = Color.WHITE
	if walker == exit_cell and not rules.token_held:
		note = "Locked: take the key on the start cell first"
		tint = BAD
		_play("deny")
		_shake = 0.6
	elif walker == exit_cell:
		note = "Last floor: the exit stays shut. F cycles the carver"
		tint = BAD
		_play("deny")
	map_name = rules.next_name(map_name)
	_show_map()
	_play("cycle")
	if took:
		_take_key()
	else:
		get_node("Hud").notice(note, tint)

func _take_key() -> void:
	# The map has already moved on, so the sparks go where the walker stands now.
	var art = get_node("Map")
	art.burst(Vector3(walker.x + 0.5, 0.5, walker.y + 0.5), GOLD)
	get_node("Walker").cheer()
	_play("pickup")
	get_node("Hud").notice("You take the key. The exit grate opens", GOOD)

func _bump(step: Vector2i) -> void:
	get_node("Walker").bump(step)
	_play("bump")
	_shake = 1.0
	get_node("Hud").notice("A wall blocks that step", BAD)

func _hint_cell() -> void:
	var hud = get_node("Hud")
	if walker == start_cell and not rules.token_held:
		hud.notice("The key: press F to take it", GOLD)
	elif walker == exit_cell and rules.token_held and follow_path != "":
		hud.notice("The way down: press F", GOOD)
	elif walker == exit_cell:
		hud.notice("The exit is locked. The key is on the start cell", BAD)

func _descend() -> void:
	# Fade out, then open the next floor the normal way.
	_leaving = true
	_play("descend")
	get_node("Walker").cheer()
	get_node("Hud").notice("Down you go", GOOD)
	await get_node("Hud").fade_to(1.0, 0.6).finished
	get_tree().change_scene_to_file(follow_path)

func _show_map() -> void:
	var body: Dictionary = rules.carve(map_name, seed_value, cols, rows)
	if not body.get("ok", false):
		return
	cells = body["cells"]
	start_cell = body["start"]
	exit_cell = body["exit"]
	walker = start_cell
	var art = get_node("Map")
	art.build(rules, cells, cols, rows, start_cell, exit_cell, seed_value)
	art.set_token(rules.token_held)
	art.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(art, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_frame_camera()
	var hud = get_node("Hud")
	hud.tag.text = "%s  seed %d" % [map_name, seed_value]
	hud.show_map(rules.names().find(map_name), rules.names().size(), rules.token_held)
	get_node("Walker").place(walker)

func _frame_camera() -> void:
	# Fit the whole grid, seen from the south at a steep angle.
	# The aim sits a little north of the middle, so the HUD panel clears the top rows.
	var eye: Camera3D = get_node("Eye")
	eye.current = true
	var reach: float = maxf(cols * 0.82, rows * 1.22)
	var aim: Vector3 = Vector3(cols * 0.5, 0, rows * 0.5 - 0.3)
	eye.position = aim + Vector3(0, reach * 0.87, reach * 0.5)
	eye.look_at(aim)

func _make_sounds() -> void:
	for key in SOUNDS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load(SOUNDS[key][0])
		player.volume_db = SOUNDS[key][1]
		add_child(player)
		_players[key] = player
	var music: AudioStreamPlayer = AudioStreamPlayer.new()
	music.stream = MUSIC
	music.volume_db = -20.0
	add_child(music)
	music.play()

func _play(key: String) -> void:
	_players[key].play()

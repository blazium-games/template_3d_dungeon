extends Node3D

# The walker: a KayKit knight that slides from cell to cell.
# Clips come from the shared Rig_Medium animation files, so any KayKit
# adventurer on the same rig can replace knight.glb without code changes.

const BODY := preload("res://assets/kaykit_adventurers/knight.glb")
const CLIP_SOURCES: Array[PackedScene] = [
	preload("res://assets/kaykit_adventurers/rig_medium_general.glb"),
	preload("res://assets/kaykit_adventurers/rig_medium_movement_basic.glb"),
]
const LOOPED: PackedStringArray = ["Idle_A", "Walking_A"]
const BODY_SCALE := 0.46
const STEP_TIME := 0.16
const FLOOR_LIFT := 0.03

var _anim: AnimationPlayer
var _body: Node3D
var _slide: Tween

func _ready() -> void:
	_body = BODY.instantiate()
	_body.scale = Vector3.ONE * BODY_SCALE
	add_child(_body)
	_anim = AnimationPlayer.new()
	_body.add_child(_anim)
	_anim.add_animation_library("", _clips())
	_anim.animation_finished.connect(_on_clip_done)
	_anim.play("Idle_A")

func place(cell: Vector2i) -> void:
	if _slide != null:
		_slide.kill()
	position = _spot(cell)
	_body.rotation.y = 0.0
	_body.position = Vector3.ZERO
	_anim.play("Idle_A", 0.1)

func step_to(cell: Vector2i, dir: Vector2i) -> void:
	_face(dir)
	if _slide != null:
		_slide.kill()
	_body.position = Vector3.ZERO
	_anim.play("Walking_A", 0.08, 1.6)
	_slide = create_tween()
	_slide.tween_property(self, "position", _spot(cell), STEP_TIME)
	_slide.tween_callback(_anim.play.bind("Idle_A", 0.15))

func bump(dir: Vector2i) -> void:
	# Lean into the wall and spring back, so a rejected step is visible.
	_face(dir)
	_anim.play("Hit_A", 0.05, 1.4)
	var lean: Vector3 = Vector3(dir.x, 0, dir.y) * 0.22
	var push: Tween = create_tween()
	push.tween_property(_body, "position", lean, 0.06)
	push.tween_property(_body, "position", Vector3.ZERO, 0.14).set_trans(Tween.TRANS_BACK)

func cheer() -> void:
	_anim.play("Interact", 0.1, 1.3)

func _face(dir: Vector2i) -> void:
	_body.rotation.y = atan2(dir.x, dir.y)

func _spot(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, FLOOR_LIFT, cell.y + 0.5)

func _on_clip_done(clip: StringName) -> void:
	if not LOOPED.has(clip):
		_anim.play("Idle_A", 0.15)

func _clips() -> AnimationLibrary:
	var library: AnimationLibrary = AnimationLibrary.new()
	for source in CLIP_SOURCES:
		var rig: Node = source.instantiate()
		var player: AnimationPlayer = rig.find_child("AnimationPlayer", true, false)
		for clip in player.get_animation_list():
			if library.has_animation(clip):
				continue
			var copy: Animation = player.get_animation(clip).duplicate()
			if LOOPED.has(clip):
				copy.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(clip, copy)
		rig.free()
	return library

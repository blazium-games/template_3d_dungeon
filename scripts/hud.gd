extends CanvasLayer

# Heads-up display: floor panel, a notice line for every rule, the pause veil,
# and a black fade for the trip down. Colours follow the Blazium Hub.
# Every control ignores the mouse, so a left click still reaches "primary".

const FONT := preload("res://assets/font_m5x7/m5x7.ttf")
const BASE := Color("#231C37")
const ACCENT := Color("#AD41DE")
const GOOD := Color("#7CE38B")
const BAD := Color("#FF7A7A")
const SOFT := Color(0.85, 0.82, 0.95)

var tag: Label
var _carver: Label
var _key: Label
var _notice: Label
var _notice_box: PanelContainer
var _notice_fade: Tween
var _veil: ColorRect
var _fade: ColorRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root: Control = _full_rect(Control.new())
	var look: Theme = Theme.new()
	look.default_font = FONT
	look.default_font_size = 32
	root.theme = look
	add_child(root)
	_build_panel(root)
	_build_notice(root)
	_build_corners(root)
	_build_veil(root)
	_fade = _full_rect(ColorRect.new())
	_fade.color = Color(0, 0, 0, 0)
	root.add_child(_fade)

func _process(_delta: float) -> void:
	var guard: Node = get_node_or_null("/root/BootGuard")
	_veil.visible = guard != null and guard.halted

func show_map(index: int, total: int, held: bool) -> void:
	_carver.text = "carver %d/%d" % [index + 1, total]
	set_token(held)

func set_token(held: bool) -> void:
	_key.text = "key: held" if held else "key: not yet"
	_key.add_theme_color_override("font_color", GOOD if held else SOFT)

func notice(text: String, tint: Color = SOFT) -> void:
	_notice.text = text
	_notice.add_theme_color_override("font_color", tint)
	_notice_box.pivot_offset = _notice_box.size * 0.5
	if _notice_fade != null:
		_notice_fade.kill()
	_notice_box.modulate = Color.WHITE
	_notice_box.scale = Vector2(1.08, 1.08)
	_notice_fade = create_tween()
	_notice_fade.tween_property(_notice_box, "scale", Vector2.ONE, 0.15)
	_notice_fade.tween_interval(2.4)
	_notice_fade.tween_property(_notice_box, "modulate:a", 0.0, 0.5)

func fade_to(alpha: float, time: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", alpha, time)
	return tween

func cover() -> void:
	_fade.color = Color(0, 0, 0, 1)

func _build_panel(root: Control) -> void:
	var panel: PanelContainer = _boxed(PanelContainer.new())
	panel.position = Vector2(16, 16)
	root.add_child(panel)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", -6)
	panel.add_child(lines)
	lines.add_child(_label("DUNGEON 3D", ACCENT))
	# The Tag label from the scene moves into the panel; the presenter writes to it.
	tag = get_node("Tag")
	tag.reparent(lines, false)
	tag.add_theme_color_override("font_color", Color.WHITE)
	_carver = _label("", SOFT)
	lines.add_child(_carver)
	_key = _label("", SOFT)
	lines.add_child(_key)

func _build_notice(root: Control) -> void:
	_notice_box = _boxed(PanelContainer.new())
	_notice_box.anchor_left = 0.5
	_notice_box.anchor_right = 0.5
	_notice_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice_box.offset_top = 18
	_notice_box.modulate.a = 0.0
	root.add_child(_notice_box)
	_notice = _label("", SOFT)
	_notice_box.add_child(_notice)

func _build_corners(root: Control) -> void:
	var hint: Label = _label("WASD step   F act   Space reseed   Esc pause", SOFT)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 18
	hint.offset_top = -40
	hint.modulate.a = 0.8
	root.add_child(hint)
	var made: Label = _label("Made with Blazium", ACCENT)
	made.anchor_left = 1.0
	made.anchor_right = 1.0
	made.anchor_top = 1.0
	made.anchor_bottom = 1.0
	made.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	made.offset_right = -18
	made.offset_top = -40
	made.modulate.a = 0.8
	root.add_child(made)

func _build_veil(root: Control) -> void:
	_veil = _full_rect(ColorRect.new())
	_veil.color = Color(BASE, 0.8)
	_veil.visible = false
	root.add_child(_veil)
	var lines: VBoxContainer = _full_rect(VBoxContainer.new())
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_veil.add_child(lines)
	var title: Label = _label("Paused", Color.WHITE)
	title.add_theme_font_size_override("font_size", 96)
	lines.add_child(title)
	lines.add_child(_label("Esc to resume", SOFT))
	lines.add_child(_label("Made with Blazium", ACCENT))
	for line in lines.get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _boxed(box: PanelContainer) -> PanelContainer:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(BASE, 0.88)
	style.border_color = ACCENT
	style.border_width_left = 6
	style.set_corner_radius_all(4)
	style.content_margin_left = 18
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

func _label(text: String, tint: Color) -> Label:
	var line: Label = Label.new()
	line.text = text
	line.add_theme_color_override("font_color", tint)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

func _full_rect(control: Control) -> Control:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control

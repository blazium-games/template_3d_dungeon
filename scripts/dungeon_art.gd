extends Node3D

# Draws the carved grid with KayKit Dungeon pieces. Cells are 1 unit wide.
# Every piece type is one MultiMesh, so all sixteen carvers stay cheap at any seed.
# The rules never read this node. It only shows what scripts/rules.gd carved.

const FLOOR_SCENES: Array[PackedScene] = [
	preload("res://assets/kaykit_dungeon/floor_tile_small.gltf"),
	preload("res://assets/kaykit_dungeon/floor_tile_small_broken_A.gltf"),
	preload("res://assets/kaykit_dungeon/floor_tile_small_weeds_A.gltf"),
]
const WALL_SCENE := preload("res://assets/kaykit_dungeon/floor_foundation_allsides.gltf")
const TORCH_SCENE := preload("res://assets/kaykit_dungeon/torch_mounted.gltf")
const KEY_SCENE := preload("res://assets/kaykit_dungeon/key.gltf")
const GRATE_SHUT := preload("res://assets/kaykit_dungeon/floor_tile_big_grate.gltf")
const GRATE_OPEN := preload("res://assets/kaykit_dungeon/floor_tile_big_grate_open.gltf")

const WALL_HEIGHT := 0.7
const TORCH_LIMIT := 10
const TORCH_GAP := 5
const START_TINT := Color(0.35, 0.95, 0.55)
const EXIT_TINT := Color(1.0, 0.68, 0.25)

var key_node: Node3D
var _parts: Array[Node] = []
var _torches: Array[OmniLight3D] = []
var _exit_light: OmniLight3D
var _exit_glow: StandardMaterial3D
var _exit_sparks: CPUParticles3D
var _grate_shut: Node3D
var _grate_open: Node3D
var _clock := 0.0

func _process(delta: float) -> void:
	_clock += delta
	for i in _torches.size():
		var lamp: OmniLight3D = _torches[i]
		lamp.light_energy = 1.7 + sin(_clock * 9.0 + i * 1.7) * 0.18 + sin(_clock * 23.0 + i) * 0.1
	if key_node != null and key_node.visible:
		key_node.rotation.y = _clock * 2.2
		key_node.position.y = 0.5 + sin(_clock * 3.0) * 0.06

func build(rules: Object, cells: PackedByteArray, cols: int, rows: int, start: Vector2i, exit_at: Vector2i, seed_value: int) -> void:
	_clear()
	var floors: Array = [[], [], []]
	var walls: Array[Transform3D] = []
	var shades: Array[Color] = []
	var spots: Array[Vector2i] = []
	for y in rows:
		for x in cols:
			var at: Vector2i = Vector2i(x, y)
			var mix: int = _mix(x, y, seed_value)
			if rules.cell_at(cells, cols, at) == 1:
				if at != exit_at:
					floors[_floor_kind(mix)].append(_tile_xf(at, mix, Vector3(0.5, 0.5, 0.5), 0.0))
				continue
			walls.append(_tile_xf(at, mix, Vector3(1.0 / 2.2, WALL_HEIGHT / 2.0, 1.0 / 2.2), 0.0))
			var open: bool = _touches_floor(rules, cells, cols, at)
			var shade: float = 0.9 + (mix % 10) * 0.012
			shades.append(Color(shade, shade, shade) if open else Color(0.3, 0.29, 0.38))
			if y + 1 < rows and rules.cell_at(cells, cols, at + Vector2i(0, 1)) == 1:
				spots.append(at)
	for kind in FLOOR_SCENES.size():
		_add_multi(FLOOR_SCENES[kind], floors[kind], [])
	_add_multi(WALL_SCENE, walls, shades)
	_add_torches(spots, seed_value)
	_add_start(start)
	_add_exit(exit_at)

func set_token(held: bool) -> void:
	# The exit grate opens and glows once the walker holds the start key.
	if key_node != null:
		key_node.visible = not held
	if _grate_shut == null:
		return
	_grate_shut.visible = not held
	_grate_open.visible = held
	_exit_light.light_energy = 2.6 if held else 0.7
	_exit_glow.emission_energy_multiplier = 3.0 if held else 0.4
	_exit_sparks.emitting = held

func burst(at: Vector3, tint: Color) -> void:
	# A one-shot spray of sparks, used for the key pickup and wall bumps.
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 28
	sparks.lifetime = 0.7
	sparks.explosiveness = 0.95
	sparks.direction = Vector3.UP
	sparks.spread = 70.0
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 2.6
	sparks.gravity = Vector3(0, -4.0, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	sparks.mesh = _spark_mesh(tint, 0.06)
	# Parented beside the map, so the drop-in tween on the map does not squash it.
	sparks.position = at
	get_parent().add_child(sparks)
	sparks.emitting = true
	get_tree().create_timer(1.2).timeout.connect(sparks.queue_free)

func _clear() -> void:
	for node in _parts:
		node.queue_free()
	_parts.clear()
	_torches.clear()
	key_node = null
	_grate_shut = null
	_grate_open = null

func _keep(node: Node) -> Node:
	add_child(node)
	_parts.append(node)
	return node

func _mix(x: int, y: int, seed_value: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (seed_value * 83492791)) % 1000

func _floor_kind(mix: int) -> int:
	if mix < 70:
		return 1
	if mix < 120:
		return 2
	return 0

func _tile_xf(at: Vector2i, mix: int, size: Vector3, lift: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, (mix % 4) * PI * 0.5)
	return Transform3D(turn.scaled(size), Vector3(at.x + 0.5, lift, at.y + 0.5))

func _touches_floor(rules: Object, cells: PackedByteArray, cols: int, at: Vector2i) -> bool:
	for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if rules.cell_at(cells, cols, at + step) == 1:
			return true
	return false

func _mesh_of(scene: PackedScene) -> Array:
	# Returns [mesh, material] from the first MeshInstance3D in an imported glTF.
	var root: Node = scene.instantiate()
	var found: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var pair: Array = [found.mesh, found.get_active_material(0)]
	root.free()
	return pair

func _add_multi(scene: PackedScene, xforms: Array, shades: Array) -> void:
	if xforms.is_empty():
		return
	var pair: Array = _mesh_of(scene)
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not shades.is_empty()
	multi.mesh = pair[0]
	multi.instance_count = xforms.size()
	for i in xforms.size():
		multi.set_instance_transform(i, xforms[i])
		if multi.use_colors:
			multi.set_instance_color(i, shades[i])
	var holder: MultiMeshInstance3D = MultiMeshInstance3D.new()
	holder.multimesh = multi
	if multi.use_colors:
		var tinted: StandardMaterial3D = pair[1].duplicate()
		tinted.vertex_color_use_as_albedo = true
		holder.material_override = tinted
	_keep(holder)

func _add_torches(spots: Array[Vector2i], seed_value: int) -> void:
	# Torches hang on south wall faces (the ones the camera sees), spaced apart.
	var order: Array[Vector2i] = spots.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _mix(a.x, a.y, seed_value + 7) < _mix(b.x, b.y, seed_value + 7))
	var placed: Array[Vector2i] = []
	for at in order:
		if placed.size() >= TORCH_LIMIT:
			break
		if placed.any(func(other: Vector2i) -> bool: return absi(other.x - at.x) + absi(other.y - at.y) < TORCH_GAP):
			continue
		placed.append(at)
		_add_torch(at)

func _add_torch(at: Vector2i) -> void:
	var torch: Node3D = _keep(TORCH_SCENE.instantiate())
	torch.scale = Vector3.ONE * 0.5
	torch.position = Vector3(at.x + 0.5, 0.36, at.y + 1.0)
	var lamp: OmniLight3D = _keep(OmniLight3D.new())
	lamp.light_color = Color(1.0, 0.62, 0.32)
	lamp.omni_range = 3.6
	lamp.omni_attenuation = 1.4
	lamp.position = Vector3(at.x + 0.5, 0.75, at.y + 1.3)
	_torches.append(lamp)

func _add_start(start: Vector2i) -> void:
	var ring: MeshInstance3D = _keep(MeshInstance3D.new())
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.42
	torus.material = _glow_material(START_TINT, 2.0)
	ring.mesh = torus
	ring.scale = Vector3(1, 0.15, 1)
	ring.position = Vector3(start.x + 0.5, 0.04, start.y + 0.5)
	key_node = Node3D.new()
	key_node.position = Vector3(start.x + 0.5, 0.5, start.y + 0.5)
	_keep(key_node)
	var key: Node3D = KEY_SCENE.instantiate()
	key.scale = Vector3.ONE * 1.0
	key.rotation_degrees = Vector3(0, 0, 70)
	key.position = Vector3(-0.1, 0, 0)
	key_node.add_child(key)
	var shine: OmniLight3D = OmniLight3D.new()
	shine.light_color = Color(1.0, 0.85, 0.4)
	shine.omni_range = 1.6
	shine.light_energy = 1.2
	key_node.add_child(shine)

func _add_exit(exit_at: Vector2i) -> void:
	var spot: Vector3 = Vector3(exit_at.x + 0.5, 0.0, exit_at.y + 0.5)
	_grate_shut = _keep(GRATE_SHUT.instantiate())
	_grate_open = _keep(GRATE_OPEN.instantiate())
	for grate in [_grate_shut, _grate_open]:
		grate.scale = Vector3.ONE * 0.25
		grate.position = spot
	var pit: MeshInstance3D = _keep(MeshInstance3D.new())
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(0.95, 0.95)
	_exit_glow = _glow_material(EXIT_TINT, 0.4)
	plane.material = _exit_glow
	pit.mesh = plane
	pit.position = spot + Vector3(0, -0.22, 0)
	_exit_light = _keep(OmniLight3D.new())
	_exit_light.light_color = EXIT_TINT
	_exit_light.omni_range = 2.6
	_exit_light.position = spot + Vector3(0, 0.6, 0)
	_exit_sparks = _keep(_rising_sparks())
	_exit_sparks.position = spot
	set_token(false)

func _rising_sparks() -> CPUParticles3D:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.amount = 18
	sparks.lifetime = 1.4
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.35, 0.05, 0.35)
	sparks.direction = Vector3.UP
	sparks.spread = 10.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 0.9
	sparks.mesh = _spark_mesh(EXIT_TINT, 0.035)
	return sparks

func _spark_mesh(tint: Color, size: float) -> Mesh:
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = size
	dot.height = size * 2.0
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = _glow_material(tint, 4.0)
	return dot

func _glow_material(tint: Color, strength: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = strength
	return mat

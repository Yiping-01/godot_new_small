extends Node2D
class_name HulobAtmosphere

@export var environment_tint := Color(0.25, 0.31, 0.36, 1.0)
@export_range(80.0, 760.0, 1.0) var player_glow_radius := 330.0
@export var level_width := 2400.0
@export var floor_y := 690.0

const GLOW_TEXTURE_PATH := "res://hulobOuO/assets/hollow_import/effects/flash_round.png"
const WATER_TEXTURE_PATH := "res://hulobOuO/assets/hollow_import/effects/water_footstep_particle.png"
const FAR_BG_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/parallax_bg_far.png"
const MID_BG_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/parallax_bg_mid.png"
const NEAR_BG_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/parallax_bg_near.png"
const FLOOR_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/base_floor_single.png"
const PAINTED_FLOOR_TEXTURE_PATHS := [
	"res://hulobOuO/assets/tiles/floor_stone_tile_01.png",
	"res://hulobOuO/assets/tiles/floor_stone_tile_02.png",
	"res://hulobOuO/assets/tiles/floor_stone_tile_03.png",
	"res://hulobOuO/assets/tiles/floor_stone_tile_04.png",
]
const WALL_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/base_wall_single.png"
const CEILING_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/base_ceiling_single.png"
const PLANT_TEXTURE_PATH := "res://hulobOuO/BACKGROUND/deepsea_prop_plant.png"

var player_glow: PointLight2D
var parallax_layers: Array[Node2D] = []
var air_motes: Array[Dictionary] = []
var atmosphere_time := 0.0


func _ready() -> void:
	z_index = -500
	_build_canvas_modulate()
	_remove_scene_backdrops()
	_build_environment_layers()
	call_deferred("_attach_player_glow")


func _process(delta: float) -> void:
	atmosphere_time += delta
	_attach_player_glow()
	_update_parallax()
	_update_air_motes()


func _build_canvas_modulate() -> void:
	var existing := get_node_or_null("HulobCanvasModulate") as CanvasModulate
	if existing != null:
		existing.color = environment_tint
		return

	var modulate_node := CanvasModulate.new()
	modulate_node.name = "HulobCanvasModulate"
	modulate_node.color = environment_tint
	add_child(modulate_node)


func _remove_scene_backdrops() -> void:
	var scene := get_parent()
	if scene != null:
		var background := scene.get_node_or_null("Background")
		if background != null:
			background.queue_free()

	for child in get_children():
		if child.name.begins_with("HulobFog") or child.name == "HulobAirMotes":
			child.queue_free()


func _build_environment_layers() -> void:
	var root := get_node_or_null("HulobEnvironment")
	if root != null:
		root.queue_free()

	root = Node2D.new()
	root.name = "HulobEnvironment"
	root.z_index = -480
	add_child(root)
	parallax_layers.clear()
	air_motes.clear()

	_add_parallax_layer(root, "FarBackLayer", FAR_BG_TEXTURE_PATH, 0.03, Vector2(0.0, floor_y - 350.0), Vector2(1.82, 1.82), Color(0.42, 0.58, 0.60, 0.28), -31)
	_add_parallax_layer(root, "FarFrontLayer", FAR_BG_TEXTURE_PATH, 0.085, Vector2(260.0, floor_y - 315.0), Vector2(1.48, 1.48), Color(0.34, 0.50, 0.52, 0.20), -28)
	_add_tile_environment(root)
	_add_environment_fx(root)


func _add_parallax_layer(parent: Node, layer_name: String, texture_path: String, factor: float, base_pos: Vector2, sprite_scale: Vector2, color: Color, z: int) -> void:
	var layer := Node2D.new()
	layer.name = layer_name
	layer.z_index = z
	layer.set_meta("parallax_factor", factor)
	layer.set_meta("base_position", base_pos)
	parent.add_child(layer)
	parallax_layers.append(layer)

	var texture := _load_texture_runtime(texture_path)
	if texture is Texture2D:
		var step := maxf(float(texture.get_width()) * sprite_scale.x, 256.0)
		var repeat_count := int(ceil((level_width + 2400.0) / step)) + 4
		var start_x := -step * 2.0
		for index in range(repeat_count):
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.position = Vector2(start_x + float(index) * step + base_pos.x, base_pos.y)
			sprite.scale = sprite_scale
			sprite.modulate = color
			layer.add_child(sprite)


func _add_tile_environment(parent: Node) -> void:
	var wall_texture := _load_texture_runtime(WALL_TEXTURE_PATH)
	var ceiling_texture := _load_texture_runtime(CEILING_TEXTURE_PATH)
	if ceiling_texture is Texture2D:
		_add_tile_strip(parent, ceiling_texture, "CeilingTile", floor_y - 610.0, -4, Color(0.52, 0.65, 0.66, 0.70), 1.0)
	if wall_texture is Texture2D:
		for x in [-72.0, level_width + 64.0]:
			for y in range(int(floor_y - 520.0), int(floor_y + 120.0), 96):
				var wall := Sprite2D.new()
				wall.name = "WallTile"
				wall.texture = wall_texture
				wall.z_index = 16
				wall.position = Vector2(x, float(y))
				wall.scale = Vector2.ONE
				wall.modulate = Color(0.45, 0.58, 0.60, 0.74)
				parent.add_child(wall)


func _add_tile_strip(parent: Node, texture: Texture2D, node_name: String, y: float, z: int, color: Color, scale_value: float) -> void:
	var step := maxf(float(texture.get_width()) * scale_value, 64.0)
	for x in range(-160, int(level_width) + 240, int(step)):
		var tile := Sprite2D.new()
		tile.name = node_name
		tile.texture = texture
		tile.z_index = z
		tile.centered = true
		tile.position = Vector2(float(x), y)
		tile.scale = Vector2.ONE * scale_value
		tile.modulate = color
		parent.add_child(tile)


func _add_tile_strip_variants(parent: Node, textures: Array[Texture2D], node_name: String, y: float, z: int, color: Color, scale_value: float) -> void:
	if textures.is_empty():
		return
	var step := maxf(float(textures[0].get_width()) * scale_value, 64.0)
	var index := 0
	for x in range(-160, int(level_width) + 240, int(step)):
		var tile := Sprite2D.new()
		tile.name = node_name
		tile.texture = textures[index % textures.size()]
		tile.z_index = z
		tile.centered = true
		tile.position = Vector2(float(x), y)
		tile.scale = Vector2.ONE * scale_value
		tile.modulate = color
		parent.add_child(tile)
		index += 1


func _add_environment_fx(parent: Node) -> void:
	_add_air_motes(parent)
	_add_water_glimmer(parent)


func _add_air_motes(parent: Node) -> void:
	var texture := load(GLOW_TEXTURE_PATH)
	if not texture is Texture2D:
		return
	var mote_root := Node2D.new()
	mote_root.name = "HulobAirMotes"
	mote_root.z_index = 42
	parent.add_child(mote_root)
	for index in range(26):
		var base_position := Vector2(randf_range(80.0, level_width - 80.0), floor_y - randf_range(160.0, 520.0))
		var mote := Node2D.new()
		mote.name = "WhiteMote%d" % index
		mote.position = base_position
		mote_root.add_child(mote)

		var dot := Sprite2D.new()
		dot.texture = texture
		dot.scale = Vector2.ONE * randf_range(0.018, 0.036)
		dot.modulate = Color(0.96, 0.99, 1.0, randf_range(0.62, 0.9))
		mote.add_child(dot)

		var glow := PointLight2D.new()
		glow.texture = texture
		glow.energy = randf_range(0.08, 0.16)
		glow.texture_scale = randf_range(0.18, 0.32)
		glow.color = Color(0.78, 0.94, 1.0, 1.0)
		glow.blend_mode = Light2D.BLEND_MODE_ADD as Light2D.BlendMode
		mote.add_child(glow)

		air_motes.append({
			"node": mote,
			"dot": dot,
			"light": glow,
			"base": base_position,
			"phase": randf_range(0.0, TAU),
			"x_amp": randf_range(5.0, 18.0),
			"y_amp": randf_range(4.0, 14.0),
			"speed": randf_range(0.45, 1.1),
			"flicker_speed": randf_range(1.4, 2.8),
			"min_alpha": randf_range(0.34, 0.52),
			"max_alpha": randf_range(0.76, 0.96),
			"min_energy": randf_range(0.05, 0.08),
			"max_energy": randf_range(0.14, 0.22),
		})


func _update_air_motes() -> void:
	for mote_data in air_motes:
		var mote := mote_data.get("node") as Node2D
		var dot := mote_data.get("dot") as Sprite2D
		var glow := mote_data.get("light") as PointLight2D
		if mote == null or dot == null or glow == null:
			continue
		var base: Vector2 = mote_data.get("base", Vector2.ZERO)
		var phase := float(mote_data.get("phase", 0.0))
		var speed := float(mote_data.get("speed", 1.0))
		var t := atmosphere_time * speed + phase
		mote.position = base + Vector2(
			sin(t * 0.87) * float(mote_data.get("x_amp", 8.0)),
			cos(t * 1.13) * float(mote_data.get("y_amp", 8.0))
		)
		var flicker := (sin(atmosphere_time * float(mote_data.get("flicker_speed", 2.0)) + phase * 1.7) + 1.0) * 0.5
		dot.modulate.a = lerpf(float(mote_data.get("min_alpha", 0.4)), float(mote_data.get("max_alpha", 0.9)), flicker)
		glow.energy = lerpf(float(mote_data.get("min_energy", 0.06)), float(mote_data.get("max_energy", 0.16)), flicker)


func _add_water_glimmer(parent: Node) -> void:
	var texture := load(WATER_TEXTURE_PATH)
	if not texture is Texture2D:
		return
	for index in range(5):
		var water := CPUParticles2D.new()
		water.name = "HulobWaterGlimmer%d" % index
		water.texture = texture
		water.z_index = 30
		water.position = Vector2(260.0 + float(index) * 420.0, floor_y - 16.0)
		water.amount = 18
		water.lifetime = 1.7
		water.preprocess = 1.7
		water.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		water.emission_rect_extents = Vector2(150.0, 4.0)
		water.direction = Vector2.UP
		water.spread = 52.0
		water.gravity = Vector2(0.0, 38.0)
		water.initial_velocity_min = 8.0
		water.initial_velocity_max = 36.0
		water.scale_amount_min = 0.012
		water.scale_amount_max = 0.035
		water.color = Color(0.5, 0.92, 1.0, 0.34)
		parent.add_child(water)
		water.emitting = true


func _load_floor_textures() -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	for path in PAINTED_FLOOR_TEXTURE_PATHS:
		var texture := _load_texture_runtime(String(path))
		if texture is Texture2D:
			textures.append(texture)
	if textures.is_empty():
		var fallback := _load_texture_runtime(FLOOR_TEXTURE_PATH)
		if fallback is Texture2D:
			textures.append(fallback)
	return textures


func _load_texture_runtime(path: String) -> Texture2D:
	if path.to_lower().ends_with(".png"):
		var image := Image.new()
		if image.load(ProjectSettings.globalize_path(path)) == OK:
			return ImageTexture.create_from_image(image)
	var resource := load(path)
	return resource if resource is Texture2D else null


func _update_parallax() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	for layer in parallax_layers:
		if not is_instance_valid(layer):
			continue
		var factor := float(layer.get_meta("parallax_factor", 0.0))
		layer.position.x = -camera.global_position.x * factor
		layer.position.y = 0.0


func _attach_player_glow() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player is Node2D:
		return
	if player_glow != null and is_instance_valid(player_glow):
		return

	player_glow = (player as Node2D).get_node_or_null("HulobPlayerGlow") as PointLight2D
	if player_glow == null:
		player_glow = PointLight2D.new()
		player_glow.name = "HulobPlayerGlow"
		(player as Node2D).add_child(player_glow)
	player_glow.texture = load(GLOW_TEXTURE_PATH)
	player_glow.color = Color(0.62, 0.9, 1.0, 1.0)
	player_glow.energy = 0.56
	player_glow.blend_mode = Light2D.BLEND_MODE_ADD as Light2D.BlendMode
	player_glow.texture_scale = maxf(player_glow_radius / 250.0, 0.45)

extends Node3D
## 2.5D HD-2D Cutscene (Act 0 -> Act 1): "Пробуждение Ниндзя и Бег по крышам" (~20.5 sec, 4-plan cinematic montage).

signal cutscene_finished

const TEX_FIELD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetField.png")
const TEX_NATURE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetNature.png")
const TEX_HOUSE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const TEX_RELIEF: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetRelief.png")
const TEX_WATERMILL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/WaterMill/Watermill_A_34x36.png")
const TEX_MILL_BLADES: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/MillPropeller/MillPropeller_A_64x64.png")

const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_NINJA_DARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")
const TEX_CAPTAIN_DEAD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SamuraiRed/SeparateAnim/Dead.png")

const TEX_SCROLL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Scroll/Scroll.png")
const TEX_SAI: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/Sai/Sprite.png")
const TEX_KATANA: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/Katana/Sprite.png")
const EMOTE_CONFIDENCE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote29.png")

const TEX_CIRCLE_WHITE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetWhite.png")
const TEX_CIRCLE_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark.png")
const TEX_CIRCLE_SPARK2: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark2.png")
const TEX_MAGIC_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png")
const TEX_SMOKE_CIRCULAR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/SmokeCircular/SpriteSheet.png")
const TEX_CLOUDS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Clouds.png")

const TEX_LEAF: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Leaf.png")
const TEX_LEAF_PINK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/LeafPink.png")
const TEX_ROCK_GRAY: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/RockGray.png")
const TEX_PARTICLE_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Spark.png")
const TEX_GRASS_PARTICLE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Grass.png")

const PIXEL_FONT: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")
const SPRITE_PIXEL_SIZE: float = 0.036

const CAM_START_POS := Vector3(-3.35, 0.42, 2.35)
const CAM_START_TARGET := Vector3(-4.35, 0.62, 0.0)

const ROOF_CONFIGS: Array[Dictionary] = [
	{
		"x": -0.2, "w": 2.3, "d": 2.0, "wall_h": 1.15, "roof_h": 0.45,
		"roof_rect": Rect2i(0, 0, 48, 16), "wall_rect": Rect2i(64, 16, 48, 16),
		"house_accent": Rect2(0, 0, 64, 48),
	},
	{
		"x": 2.9, "w": 2.2, "d": 2.0, "wall_h": 1.65, "roof_h": 0.50,
		"roof_rect": Rect2i(256, 16, 48, 16), "wall_rect": Rect2i(64, 64, 32, 16),
		"house_accent": Rect2(192, 0, 64, 48),
	},
	{
		"x": 5.9, "w": 2.1, "d": 1.9, "wall_h": 1.40, "roof_h": 0.45,
		"roof_rect": Rect2i(192, 0, 48, 16), "wall_rect": Rect2i(64, 16, 48, 16),
		"house_accent": Rect2(128, 0, 64, 48),
	},
	{
		"x": 9.0, "w": 2.3, "d": 2.0, "wall_h": 2.00, "roof_h": 0.55,
		"roof_rect": Rect2i(64, 0, 48, 16), "wall_rect": Rect2i(64, 64, 32, 16),
		"house_accent": Rect2(0, 0, 64, 48),
	},
	{
		"x": 12.2, "w": 2.4, "d": 2.1, "wall_h": 2.45, "roof_h": 0.60,
		"roof_rect": Rect2i(256, 16, 48, 16), "wall_rect": Rect2i(64, 16, 48, 16),
		"house_accent": Rect2(192, 0, 64, 48),
	},
]

const SPIRE_HEIGHT: float = 0.35

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _hero_cyan_light: OmniLight3D = $HeroCyanLight
@onready var _hero_crimson_light: OmniLight3D = $HeroCrimsonLight
@onready var _flash_light: OmniLight3D = $TransformFlashLight
@onready var _camera: Camera3D = $MainCamera

@onready var _ground_layer: Node3D = $Ground
@onready var _bg_layer: Node3D = $BackgroundLayer
@onready var _mid_layer: Node3D = $MidgroundLayer
@onready var _fg_layer: Node3D = $ForegroundLayer
@onready var _fx_layer: Node3D = $FxLayer

@onready var _top_bar: ColorRect = $CinematicUI/TopBar
@onready var _bottom_bar: ColorRect = $CinematicUI/BottomBar
@onready var _skip_hint: Label = $CinematicUI/BottomBar/SkipHint
@onready var _fade_rect: ColorRect = $CinematicUI/FadeRect

var _cam_pos: Vector3 = CAM_START_POS
var _cam_target: Vector3 = CAM_START_TARGET
var _cam_fov: float = 38.0
var _cam_roll: float = 0.0
var _shake_trauma: float = 0.0
var _track_hero: bool = false
var _track_offset: Vector3 = Vector3(0.8, 0.45, 4.5)
var _rim_lights_active: bool = false

var _anim_time: float = 0.0
var _hero_is_ninja: bool = false
var _hero_is_running: bool = false
var _hero_is_jumping: bool = false
var _hero_walk_step: float = 0.0
var _cam_landing_dip: float = 0.0
var _follow_dive_hero: bool = false
var _seal_vibrating: bool = false
var _seal_raise_offset: float = 0.0
var _circle_contracting: bool = false
var _circle_progress: float = 0.0
var _wind_intensity: float = 0.15
var _sparks_active: bool = false
var _spark_spawn_timer: float = 0.0

var _hero_sprite: Sprite3D
var _hero_scarf: MeshInstance3D
var _hero_emote: Sprite3D
var _hero_tuning_fork: Sprite3D
var _fork_spark: Sprite3D

var _seal_group: Node3D
var _seal_scroll: Sprite3D
var _seal_label: Label3D
var _magic_circle: Sprite3D
var _shift_wave: MeshInstance3D
var _shift_wave_mat: StandardMaterial3D
var _burst_spark: Sprite3D
var _burst_smoke: Sprite3D

var _leaf_tex_green: ImageTexture
var _leaf_tex_pink: ImageTexture
var _rock_tex: ImageTexture
var _spark_tex_frames: Array[ImageTexture] = []

var _clouds: Array[Dictionary] = []
var _pennants: Array[Dictionary] = []
var _cult_mist_sprites: Array[Dictionary] = []
var _swaying_foliage: Array[Dictionary] = []

var _timeline_tween: Tween
var _bars_tween: Tween
var _fade_tween: Tween
var _fx_tween: Tween
var _aux_tweens: Array[Tween] = []

var _is_finished: bool = false
var _is_skipping: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_skip_hint.text = GameState.t("cutscene_skip")
	GameState.language_changed.connect(_on_language_changed)

	_prepare_particle_textures()
	_build_diorama()
	_reset_initial_state()
	_run_cutscene_timeline()


func _on_language_changed(_lang: String) -> void:
	if is_instance_valid(_skip_hint):
		_skip_hint.text = GameState.t("cutscene_skip")


func _unhandled_input(event: InputEvent) -> void:
	if _is_finished or _is_skipping:
		return
	var is_skip_key: bool = false
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_ESCAPE:
				is_skip_key = true
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("dash"):
		is_skip_key = true

	if is_skip_key:
		get_viewport().set_input_as_handled()
		_skip_cutscene()


func _process(delta: float) -> void:
	_anim_time += delta
	_update_camera(delta)
	_update_hero_visuals(delta)
	_update_seal_and_circle(delta)
	_update_environment_motion(delta)
	_update_rising_sparks(delta)


func _prepare_particle_textures() -> void:
	_leaf_tex_green = _extract_region_texture(TEX_LEAF, Rect2i(0, 0, 12, 7))
	_leaf_tex_pink = _extract_region_texture(TEX_LEAF_PINK, Rect2i(0, 0, 12, 7))
	_rock_tex = _extract_region_texture(TEX_ROCK_GRAY, Rect2i(0, 0, 16, 16))
	for i: int in range(7):
		_spark_tex_frames.append(_extract_region_texture(TEX_PARTICLE_SPARK, Rect2i(i * 10, 0, 10, 8)))


func _set_dof_near(dist: float, transition: float) -> void:
	if _world_env == null or _world_env.camera_attributes == null:
		return
	var cap: CameraAttributesPractical = _world_env.camera_attributes as CameraAttributesPractical
	if cap != null:
		cap.dof_blur_near_distance = dist
		cap.dof_blur_near_transition = transition


func _update_camera(delta: float) -> void:
	if _camera == null:
		return

	if _track_hero and _hero_sprite != null:
		# Smooth center-of-mass tracking shot along rooftops with gentle lead and zero jerks.
		var com_pos: Vector3 = _hero_sprite.position + Vector3(0.0, 0.35, 0.0)
		var lead_wave: float = sin(_anim_time * 1.25) * 0.42
		var bob_y: float = sin(_anim_time * 4.5) * 0.035
		var desired_pos := Vector3(
			com_pos.x + _track_offset.x + lead_wave,
			com_pos.y + _track_offset.y + bob_y,
			_track_offset.z
		)
		var desired_target := Vector3(
			com_pos.x + 1.25 + lead_wave * 0.30,
			com_pos.y + 0.05,
			0.0
		)
		var damp: float = 1.0 - exp(-5.0 * delta)
		_cam_pos = _cam_pos.lerp(desired_pos, damp)
		_cam_target = _cam_target.lerp(desired_target, damp)
		_cam_roll = lerpf(_cam_roll, sin(_anim_time * 1.9) * 0.018, clampf(delta * 4.0, 0.0, 1.0))
	elif _follow_dive_hero and _hero_sprite != null:
		# Follow hero from frontal-diagonal 3/4 high angle (~-52 deg pitch) during final leap.
		var hero_focus: Vector3 = _hero_sprite.position + Vector3(0.0, 0.30, 0.0)
		var dive_pos: Vector3 = hero_focus + Vector3(-0.75, 4.15, 3.15)
		var dive_target: Vector3 = hero_focus + Vector3(0.65, -0.35, -0.25)
		var dive_damp: float = 1.0 - exp(-4.8 * delta)
		_cam_pos = _cam_pos.lerp(dive_pos, dive_damp)
		_cam_target = _cam_target.lerp(dive_target, dive_damp)
		_cam_roll = lerpf(_cam_roll, 0.0, clampf(delta * 5.0, 0.0, 1.0))

	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.55)
	var shake_mag: float = _shake_trauma * _shake_trauma * 0.24
	var shake_offset := Vector3(
		randf_range(-1.0, 1.0) * shake_mag,
		randf_range(-1.0, 1.0) * shake_mag,
		0.0
	)
	_camera.position = _cam_pos + shake_offset + Vector3(0.0, _cam_landing_dip, 0.0)
	_camera.fov = _cam_fov
	var dir_vec: Vector3 = _cam_target - _camera.position
	if dir_vec.length_squared() > 0.0001:
		var dir_norm: Vector3 = dir_vec.normalized()
		var up_vec: Vector3 = Vector3.FORWARD if absf(dir_norm.dot(Vector3.UP)) > 0.98 else Vector3.UP
		_camera.look_at(_cam_target, up_vec)
		if absf(_cam_roll) > 0.0005:
			_camera.rotate_object_local(Vector3.FORWARD, _cam_roll)


func _update_hero_visuals(delta: float) -> void:
	if _hero_sprite == null:
		return

	if _hero_is_jumping:
		_hero_sprite.frame_coords = Vector2i(3, 1)
	elif _hero_is_running:
		_hero_walk_step += delta * 16.5
		_hero_sprite.frame_coords = Vector2i(3, int(floor(_hero_walk_step)) % 4)
		_hero_sprite.scale = Vector3(1.05, 0.95, 1.0)
	else:
		_hero_sprite.frame_coords = Vector2i(3, 0)
		var breath: float = 0.5 + 0.5 * sin(_anim_time * 3.0)
		_hero_sprite.scale = Vector3(1.0 - 0.015 * breath, 1.0 + 0.04 * breath, 1.0)

	if _hero_scarf != null:
		_hero_scarf.visible = _hero_is_ninja
		if _hero_is_ninja:
			var flutter_speed: float = 17.0 if _hero_is_running else 6.0
			var flutter_amp: float = 0.30 if _hero_is_running else 0.12
			_hero_scarf.rotation.z = -0.25 + sin(_anim_time * flutter_speed) * flutter_amp
			_hero_scarf.rotation.y = cos(_anim_time * (flutter_speed * 0.7)) * 0.14

	if _rim_lights_active:
		_hero_cyan_light.position = _hero_sprite.position + Vector3(-0.35, 0.75, 0.95)
		_hero_crimson_light.position = _hero_sprite.position + Vector3(0.45, 0.95, -0.85)


func _update_seal_and_circle(delta: float) -> void:
	if _seal_group != null and _seal_group.visible:
		var vib: Vector3 = Vector3.ZERO
		if _seal_vibrating:
			var amp: float = lerpf(0.006, 0.030, _circle_progress)
			vib = Vector3(
				randf_range(-amp, amp),
				randf_range(-amp, amp),
				0.0
			)
		_seal_group.position = _hero_sprite.position + Vector3(
			0.28,
			0.36 + _seal_raise_offset + sin(_anim_time * 4.5) * 0.025,
			0.22
		) + vib

	if _magic_circle != null and _magic_circle.visible:
		var rot_speed: float = lerpf(2.4, 13.0, _circle_progress) if _circle_contracting else 2.4
		_magic_circle.rotation.y += rot_speed * delta
		_magic_circle.frame = int(_anim_time * 10.0) % 4
		if _circle_contracting:
			var s: float = lerpf(1.75, 0.50, _circle_progress)
			_magic_circle.scale = Vector3.ONE * s


func _update_environment_motion(delta: float) -> void:
	for c_entry: Dictionary in _clouds:
		var spr: Sprite3D = c_entry["sprite"] as Sprite3D
		if is_instance_valid(spr):
			spr.position.x += float(c_entry["speed"]) * delta * (1.0 + _wind_intensity * 0.8)
			if spr.position.x > 25.0:
				spr.position.x = -12.0

	for p_entry: Dictionary in _pennants:
		var flag: MeshInstance3D = p_entry["mesh"] as MeshInstance3D
		if is_instance_valid(flag):
			var phase: float = float(p_entry["phase"])
			var wind_mult: float = 0.65 + _wind_intensity * 0.9
			flag.rotation.z = sin(_anim_time * 3.8 + phase) * 0.22 * wind_mult
			flag.rotation.x = cos(_anim_time * 2.8 + phase) * 0.12 * wind_mult

	for m_entry: Dictionary in _cult_mist_sprites:
		var spr: Sprite3D = m_entry["sprite"] as Sprite3D
		if is_instance_valid(spr):
			var base_pos: Vector3 = m_entry["base_pos"]
			var phase: float = float(m_entry["phase"])
			spr.position = base_pos + Vector3(sin(_anim_time * 0.8 + phase) * 0.45, cos(_anim_time * 1.1 + phase) * 0.14, 0.0)

	for f_entry: Dictionary in _swaying_foliage:
		var node: Node3D = f_entry["node"] as Node3D
		if is_instance_valid(node):
			var phase: float = float(f_entry["phase"])
			var amp: float = float(f_entry["amp"]) * (0.35 + _wind_intensity * 1.15)
			var base_rot_z: float = float(f_entry.get("base_rot_z", 0.0))
			node.rotation.z = base_rot_z + sin(_anim_time * (2.6 + _wind_intensity * 3.2) + phase) * amp


func _update_rising_sparks(delta: float) -> void:
	if not _sparks_active or _hero_sprite == null:
		return
	_spark_spawn_timer -= delta
	if _spark_spawn_timer <= 0.0:
		_spark_spawn_timer = lerpf(0.14, 0.05, _circle_progress)
		_spawn_rising_aura_spark()


func _spawn_rising_aura_spark() -> void:
	if _spark_tex_frames.is_empty():
		return
	var spr := Sprite3D.new()
	spr.texture = _spark_tex_frames[randi() % _spark_tex_frames.size()]
	spr.pixel_size = randf_range(0.016, 0.024)
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = false
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var is_gold: bool = randf() < 0.55
	spr.modulate = Color(1.0, 0.88, 0.35, 0.95) if is_gold else Color(0.35, 0.95, 1.0, 0.95)
	var start_pos: Vector3 = _hero_sprite.position + Vector3(
		randf_range(-0.65, 0.65),
		randf_range(0.04, 0.25),
		randf_range(-0.35, 0.35)
	)
	spr.position = start_pos
	_fx_layer.add_child(spr)

	var drift_x: float = randf_range(0.15, 0.55) * _wind_intensity
	var target_pos: Vector3 = start_pos + Vector3(drift_x, randf_range(0.9, 1.65), randf_range(-0.15, 0.15))
	var tw: Tween = _make_aux_tween(true)
	tw.tween_property(spr, "position", target_pos, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "modulate:a", 0.0, 0.45).set_delay(0.50)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(spr):
			spr.queue_free()
	)


func _build_diorama() -> void:
	_build_ground()
	_build_left_outpost_zone()
	_build_center_rooftops_zone()
	_build_right_village_zone()
	_build_depth_parallax()
	_build_hero_and_fx()


func _build_ground() -> void:
	var grass_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(16, 112, 16, 16))
	var grass_mat := _make_pixel_material(grass_tex, Color(0.84, 0.90, 0.82, 1.0), Vector3(56.0, 32.0, 1.0))
	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(56.0, 32.0)
	var grass_node := MeshInstance3D.new()
	grass_node.name = "ValleyGround"
	grass_node.mesh = grass_mesh
	grass_node.position = Vector3(5.0, 0.0, 0.0)
	grass_node.material_override = grass_mat
	_ground_layer.add_child(grass_node)

	var dirt_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(18, 18, 12, 12))
	var trail_mat := _make_pixel_material(dirt_tex, Color(0.86, 0.82, 0.76, 1.0), Vector3(9.0, 2.0, 1.0))
	var trail_mesh := PlaneMesh.new()
	trail_mesh.size = Vector2(9.0, 2.0)
	var trail_node := MeshInstance3D.new()
	trail_node.name = "ForestTrail"
	trail_node.mesh = trail_mesh
	trail_node.position = Vector3(-5.0, 0.012, 0.0)
	trail_node.material_override = trail_mat
	_ground_layer.add_child(trail_node)

	var plaza_mat := _make_pixel_material(dirt_tex, Color(0.75, 0.72, 0.70, 1.0), Vector3(7.0, 5.0, 1.0))
	var plaza_mesh := PlaneMesh.new()
	plaza_mesh.size = Vector2(7.0, 5.0)
	var plaza_node := MeshInstance3D.new()
	plaza_node.name = "Act1PlazaFloor"
	plaza_node.mesh = plaza_mesh
	plaza_node.position = Vector3(16.0, 0.015, -0.5)
	plaza_node.material_override = plaza_mat
	_ground_layer.add_child(plaza_node)


func _build_left_outpost_zone() -> void:
	# Stone altar pedestal where the Outpost Captain fell (X = -8 .. -2)
	var stone_tex: ImageTexture = _extract_region_texture(TEX_RELIEF, Rect2i(64, 16, 32, 32))
	var stone_mat := _make_pixel_material(stone_tex, Color(0.84, 0.86, 0.90, 1.0), Vector3(2.0, 1.0, 2.0))

	var pedestal_mesh := BoxMesh.new()
	pedestal_mesh.size = Vector3(1.2, 0.24, 1.0)
	var pedestal := MeshInstance3D.new()
	pedestal.name = "OutpostPedestal"
	pedestal.mesh = pedestal_mesh
	pedestal.position = Vector3(-5.8, 0.12, -0.45)
	pedestal.material_override = stone_mat
	_mid_layer.add_child(pedestal)

	var altar_rune := Sprite3D.new()
	altar_rune.name = "OutpostRune"
	altar_rune.texture = TEX_CIRCLE_WHITE
	altar_rune.hframes = 4
	altar_rune.frame = 2
	altar_rune.pixel_size = 0.04
	altar_rune.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	altar_rune.shaded = false
	altar_rune.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	altar_rune.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	altar_rune.position = Vector3(-5.8, 0.25, -0.45)
	altar_rune.modulate = Color(0.62, 0.56, 0.72, 0.65)
	_mid_layer.add_child(altar_rune)

	# Defeated Outpost Captain resting by the altar
	var captain_dead := Sprite3D.new()
	captain_dead.name = "DefeatedCaptain"
	captain_dead.texture = TEX_CAPTAIN_DEAD
	captain_dead.pixel_size = SPRITE_PIXEL_SIZE
	captain_dead.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	captain_dead.shaded = true
	captain_dead.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	captain_dead.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	captain_dead.centered = true
	captain_dead.offset = Vector2(0.0, 8.0)
	captain_dead.position = Vector3(-5.9, 0.02, 0.35)
	captain_dead.modulate = Color(0.82, 0.78, 0.85, 1.0)
	_mid_layer.add_child(captain_dead)

	var dropped_katana := Sprite3D.new()
	dropped_katana.name = "DroppedKatana"
	dropped_katana.texture = TEX_KATANA
	dropped_katana.pixel_size = 0.028
	dropped_katana.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dropped_katana.shaded = true
	dropped_katana.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	dropped_katana.rotation_degrees = Vector3(-90.0, 35.0, 0.0)
	dropped_katana.position = Vector3(-5.35, 0.03, 0.52)
	_mid_layer.add_child(dropped_katana)

	# Forest trees framing the left clearing
	var outpost_trees: Array[Dictionary] = [
		{"pos": Vector3(-7.6, 0.0, -1.6), "rect": Rect2(0, 288, 48, 48), "px": 0.038},
		{"pos": Vector3(-6.8, 0.0, 1.4), "rect": Rect2(48, 288, 48, 48), "px": 0.035},
		{"pos": Vector3(-3.3, 0.0, -1.9), "rect": Rect2(192, 32, 64, 48), "px": 0.036},
		{"pos": Vector3(-2.3, 0.0, -1.4), "rect": Rect2(0, 288, 48, 48), "px": 0.034},
	]
	for cfg: Dictionary in outpost_trees:
		var tree := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
		tree.position = cfg["pos"]
		_mid_layer.add_child(tree)

	# Swaying grass tufts around the hero clearing (react to _wind_intensity in Plan 1)
	var grass_tuft_tex: ImageTexture = _extract_region_texture(TEX_GRASS_PARTICLE, Rect2i(0, 0, 12, 13))
	for g: int in range(12):
		var tuft := Sprite3D.new()
		tuft.texture = grass_tuft_tex
		tuft.pixel_size = 0.026
		tuft.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		tuft.shaded = true
		tuft.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		tuft.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		tuft.centered = true
		tuft.offset = Vector2(0.0, 6.0)
		var gx: float = lerpf(-5.5, -2.9, float(g) / 11.0)
		var gz: float = -0.75 if g % 2 == 0 else 0.72
		tuft.position = Vector3(gx, 0.01, gz)
		tuft.modulate = Color(0.76, 0.92, 0.72, 1.0)
		_mid_layer.add_child(tuft)
		_swaying_foliage.append({"node": tuft, "phase": float(g) * 0.65, "amp": 0.16, "base_rot_z": 0.0})


func _build_center_rooftops_zone() -> void:
	var stone_tex: ImageTexture = _extract_region_texture(TEX_RELIEF, Rect2i(64, 16, 32, 32))
	var chimney_mat := _make_pixel_material(stone_tex, Color(0.68, 0.65, 0.70, 1.0), Vector3(1.0, 2.0, 1.0))

	var wood_tex: ImageTexture = _extract_region_texture(TEX_HOUSE, Rect2i(64, 64, 32, 16))
	var bridge_mat := _make_pixel_material(wood_tex, Color(0.76, 0.62, 0.48, 1.0), Vector3(2.0, 1.0, 1.0))

	var rope_mat := StandardMaterial3D.new()
	rope_mat.albedo_color = Color(0.24, 0.18, 0.15, 1.0)
	rope_mat.roughness = 1.0
	rope_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var flag_colors: Array[Color] = [
		Color(0.92, 0.42, 0.46, 1.0),
		Color(0.42, 0.85, 0.92, 1.0),
		Color(0.95, 0.80, 0.38, 1.0),
	]

	for i: int in range(ROOF_CONFIGS.size()):
		var cfg: Dictionary = ROOF_CONFIGS[i]
		var hx: float = float(cfg["x"])
		var hw: float = float(cfg["w"])
		var hd: float = float(cfg["d"])
		var wall_h: float = float(cfg["wall_h"])
		var roof_h: float = float(cfg["roof_h"])

		var wall_tex: ImageTexture = _extract_region_texture(TEX_HOUSE, cfg["wall_rect"])
		var wall_mat := _make_pixel_material(wall_tex, Color(0.92, 0.90, 0.88, 1.0), Vector3(2.0, maxf(1.0, wall_h), 2.0))
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = Vector3(hw, wall_h, hd)
		var wall_node := MeshInstance3D.new()
		wall_node.name = "HouseWall_%d" % i
		wall_node.mesh = wall_mesh
		wall_node.position = Vector3(hx, wall_h * 0.5, 0.0)
		wall_node.material_override = wall_mat
		_mid_layer.add_child(wall_node)

		# Pitched roof (rotated 90 deg around Y so ridge runs left-to-right along X)
		var roof_tex: ImageTexture = _extract_region_texture(TEX_HOUSE, cfg["roof_rect"])
		var roof_mat := _make_pixel_material(roof_tex, Color(0.95, 0.92, 0.90, 1.0), Vector3(2.0, 1.0, 2.0))
		var roof_mesh := PrismMesh.new()
		roof_mesh.left_to_right = 0.5
		roof_mesh.size = Vector3(hd + 0.28, roof_h, hw + 0.26)
		var roof_node := MeshInstance3D.new()
		roof_node.name = "HouseRoof_%d" % i
		roof_node.mesh = roof_mesh
		roof_node.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		roof_node.position = Vector3(hx, wall_h + roof_h * 0.5, 0.0)
		roof_node.material_override = roof_mat
		_mid_layer.add_child(roof_node)

		# Facade Pixel Accent Sprite3D (eaves/door/windows detail flush on front face)
		var facade := _create_region_sprite(TEX_HOUSE, cfg["house_accent"], 0.024, true, BaseMaterial3D.BILLBOARD_DISABLED)
		facade.name = "HouseFacade_%d" % i
		facade.position = Vector3(hx, 0.0, hd * 0.5 + 0.02)
		_mid_layer.add_child(facade)

		# Stone chimney on alternating roofs
		if i % 2 == 0:
			var chim_mesh := BoxMesh.new()
			chim_mesh.size = Vector3(0.24, 0.55, 0.24)
			var chim := MeshInstance3D.new()
			chim.name = "Chimney_%d" % i
			chim.mesh = chim_mesh
			chim.position = Vector3(hx + hw * 0.28, wall_h + roof_h * 0.68, -hd * 0.25)
			chim.material_override = chimney_mat
			_mid_layer.add_child(chim)

		# Hanging warm lantern accent on front eaves
		var lantern_mat := StandardMaterial3D.new()
		lantern_mat.albedo_color = Color(1.0, 0.78, 0.35, 1.0)
		lantern_mat.emission_enabled = true
		lantern_mat.emission = Color(0.95, 0.62, 0.22, 1.0)
		lantern_mat.emission_energy_multiplier = 0.75
		var lantern_mesh := BoxMesh.new()
		lantern_mesh.size = Vector3(0.11, 0.16, 0.11)
		var lantern := MeshInstance3D.new()
		lantern.name = "EaveLantern_%d" % i
		lantern.mesh = lantern_mesh
		lantern.position = Vector3(hx - hw * 0.35, wall_h - 0.06, hd * 0.5 + 0.14)
		lantern.material_override = lantern_mat
		_mid_layer.add_child(lantern)

		# Decorative spire/finial on Roof 5 (for Plan 4 overlook perch)
		if i == ROOF_CONFIGS.size() - 1:
			var spire_base_mesh := BoxMesh.new()
			spire_base_mesh.size = Vector3(0.42, SPIRE_HEIGHT, 0.42)
			var spire_base := MeshInstance3D.new()
			spire_base.name = "OverlookSpire"
			spire_base.mesh = spire_base_mesh
			spire_base.position = Vector3(hx, wall_h + roof_h + SPIRE_HEIGHT * 0.5 - 0.04, 0.0)
			spire_base.material_override = chimney_mat
			_mid_layer.add_child(spire_base)

		# Strung pennant ropes & wooden plank bridges bridging gaps between adjacent roofs
		if i < ROOF_CONFIGS.size() - 1:
			var next_cfg: Dictionary = ROOF_CONFIGS[i + 1]
			var p1 := Vector3(hx + hw * 0.45, wall_h + roof_h * 0.85, 0.35)
			var p2 := Vector3(float(next_cfg["x"]) - float(next_cfg["w"]) * 0.45, float(next_cfg["wall_h"]) + float(next_cfg["roof_h"]) * 0.85, 0.35)
			_add_rope_with_pennants(p1, p2, rope_mat, flag_colors, i)

			# Lower wooden bridge/catwalk connecting eaves along Z = -0.35
			var b1 := Vector3(hx + hw * 0.48, wall_h + 0.05, -0.35)
			var b2 := Vector3(float(next_cfg["x"]) - float(next_cfg["w"]) * 0.48, float(next_cfg["wall_h"]) + 0.05, -0.35)
			_add_wooden_roof_bridge(b1, b2, bridge_mat, i)


func _add_wooden_roof_bridge(p1: Vector3, p2: Vector3, mat: StandardMaterial3D, idx: int) -> void:
	var diff: Vector3 = p2 - p1
	var dist: float = maxf(0.1, diff.length())
	var plank_mesh := BoxMesh.new()
	plank_mesh.size = Vector3(dist, 0.06, 0.36)
	var plank := MeshInstance3D.new()
	plank.name = "RoofWalkway_%d" % idx
	plank.mesh = plank_mesh
	plank.material_override = mat
	plank.position = (p1 + p2) * 0.5
	plank.rotation.z = atan2(diff.y, diff.x)
	_mid_layer.add_child(plank)


func _add_rope_with_pennants(p1: Vector3, p2: Vector3, rope_mat: StandardMaterial3D, flag_colors: Array[Color], seed_idx: int) -> void:
	var diff: Vector3 = p2 - p1
	var dist: float = maxf(0.1, diff.length())
	var rope_mesh := CylinderMesh.new()
	rope_mesh.top_radius = 0.015
	rope_mesh.bottom_radius = 0.015
	rope_mesh.height = dist

	var rope := MeshInstance3D.new()
	rope.name = "RopeBridge_%d" % seed_idx
	rope.mesh = rope_mesh
	rope.material_override = rope_mat
	var mid: Vector3 = (p1 + p2) * 0.5
	var y_axis: Vector3 = diff / dist
	var ref: Vector3 = Vector3.FORWARD if absf(y_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_axis: Vector3 = ref.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	rope.transform = Transform3D(Basis(x_axis, y_axis, z_axis), mid)
	_mid_layer.add_child(rope)

	for f: int in range(3):
		var frac: float = (float(f) + 1.0) / 4.0
		var pos: Vector3 = p1.lerp(p2, frac) - Vector3(0.0, 0.08, 0.0)
		var f_mat := StandardMaterial3D.new()
		f_mat.albedo_color = flag_colors[(seed_idx + f) % flag_colors.size()]
		f_mat.roughness = 1.0
		f_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var f_mesh := PrismMesh.new()
		f_mesh.size = Vector3(0.13, 0.16, 0.02)
		var flag := MeshInstance3D.new()
		flag.mesh = f_mesh
		flag.rotation_degrees = Vector3(180.0, 0.0, 0.0)
		flag.position = pos
		flag.material_override = f_mat
		_mid_layer.add_child(flag)
		_pennants.append({"mesh": flag, "phase": float(seed_idx) * 1.3 + float(f) * 0.8})


func _build_right_village_zone() -> void:
	# Distant Act 1 Square panorama: 3D Mill House + frozen WaterMill + 3D background houses at Z = -4.6 .. -5.2
	_build_3d_background_house(
		"DistantMillHouse",
		Vector3(16.2, 0.0, -4.8),
		Vector3(2.2, 1.55, 1.8),
		0.52,
		Rect2i(64, 16, 48, 16),
		Rect2i(192, 0, 48, 16),
		Color(0.84, 0.80, 0.88, 1.0)
	)

	var mill_wheel := Sprite3D.new()
	mill_wheel.name = "FrozenWatermillWheel"
	mill_wheel.texture = TEX_WATERMILL
	mill_wheel.hframes = 3
	mill_wheel.frame = 0
	mill_wheel.pixel_size = 0.038
	mill_wheel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mill_wheel.shaded = true
	mill_wheel.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	mill_wheel.offset = Vector2(0.0, 18.0)
	mill_wheel.position = Vector3(17.55, 0.0, -3.85)
	_bg_layer.add_child(mill_wheel)

	var mill_blades := Sprite3D.new()
	mill_blades.name = "FrozenMillPropeller"
	mill_blades.texture = TEX_MILL_BLADES
	mill_blades.hframes = 4
	mill_blades.frame = 0
	mill_blades.pixel_size = 0.036
	mill_blades.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mill_blades.shaded = true
	mill_blades.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	mill_blades.position = Vector3(16.2, 1.48, -3.82)
	_bg_layer.add_child(mill_blades)

	_build_3d_background_house(
		"DistantPlazaHouse_0",
		Vector3(13.9, 0.0, -4.9),
		Vector3(1.85, 1.25, 1.6),
		0.45,
		Rect2i(64, 64, 32, 16),
		Rect2i(0, 0, 48, 16),
		Color(0.82, 0.78, 0.88, 1.0)
	)
	_build_3d_background_house(
		"DistantPlazaHouse_1",
		Vector3(18.8, 0.0, -4.7),
		Vector3(1.95, 1.35, 1.65),
		0.48,
		Rect2i(64, 16, 48, 16),
		Rect2i(256, 16, 48, 16),
		Color(0.82, 0.78, 0.88, 1.0)
	)
	var bg_tree := _create_region_sprite(TEX_NATURE, Rect2(0, 288, 48, 48), 0.038, true)
	bg_tree.modulate = Color(0.82, 0.78, 0.88, 1.0)
	bg_tree.position = Vector3(19.2, 0.0, -2.6)
	_bg_layer.add_child(bg_tree)

	# Purple cult mist hovering over the Act 1 village plaza
	for m: int in range(6):
		var mist := Sprite3D.new()
		mist.name = "CultMist_%d" % m
		mist.texture = TEX_CLOUDS
		mist.pixel_size = 0.048
		mist.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mist.shaded = false
		mist.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		mist.alpha_scissor_threshold = 0.05
		mist.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		mist.modulate = Color(0.55, 0.24, 0.78, 0.54)
		var base_p := Vector3(14.2 + float(m) * 1.05, 0.85 + float(m % 2) * 0.55, -2.5 + float(m % 3) * 0.85)
		mist.position = base_p
		_bg_layer.add_child(mist)
		_cult_mist_sprites.append({"sprite": mist, "base_pos": base_p, "phase": float(m) * 1.4})


func _build_3d_background_house(
	node_name: String,
	pos: Vector3,
	wall_size: Vector3,
	roof_h: float,
	wall_rect: Rect2i,
	roof_rect: Rect2i,
	tint: Color
) -> void:
	var wall_tex: ImageTexture = _extract_region_texture(TEX_HOUSE, wall_rect)
	var wall_mat := _make_pixel_material(wall_tex, tint, Vector3(2.0, maxf(1.0, wall_size.y), 2.0))
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = wall_size
	var wall_node := MeshInstance3D.new()
	wall_node.name = node_name
	wall_node.mesh = wall_mesh
	wall_node.position = pos + Vector3(0.0, wall_size.y * 0.5, 0.0)
	wall_node.material_override = wall_mat
	_bg_layer.add_child(wall_node)

	var roof_tex: ImageTexture = _extract_region_texture(TEX_HOUSE, roof_rect)
	var roof_mat := _make_pixel_material(roof_tex, tint, Vector3(2.0, 1.0, 2.0))
	var roof_mesh := PrismMesh.new()
	roof_mesh.left_to_right = 0.5
	roof_mesh.size = Vector3(wall_size.z + 0.24, roof_h, wall_size.x + 0.24)
	var roof_node := MeshInstance3D.new()
	roof_node.name = node_name + "_Roof"
	roof_node.mesh = roof_mesh
	roof_node.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	roof_node.position = pos + Vector3(0.0, wall_size.y + roof_h * 0.5, 0.0)
	roof_node.material_override = roof_mat
	_bg_layer.add_child(roof_node)


func _build_depth_parallax() -> void:
	# Far background panorama (Z = -5.0 .. -5.6): Mountains & Village skyline
	var mtn_xs: Array[float] = [-10.0, -5.8, -1.6, 2.6, 6.8, 11.0, 15.2, 19.4]
	for idx: int in range(mtn_xs.size()):
		var rect := Rect2(272, 160, 64, 48) if idx % 2 == 0 else Rect2(272, 224, 64, 48)
		var mtn := _create_region_sprite(TEX_NATURE, rect, 0.064, true)
		mtn.modulate = Color(0.76, 0.78, 0.88, 1.0)
		mtn.position = Vector3(mtn_xs[idx], 0.0, -5.0 - float(idx % 2) * 0.5)
		_bg_layer.add_child(mtn)

	# Drifting clouds across frozen sky (Z = -4.9)
	for c: int in range(7):
		var cld := Sprite3D.new()
		cld.texture = TEX_CLOUDS
		cld.pixel_size = 0.045
		cld.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		cld.shaded = false
		cld.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		cld.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		cld.modulate = Color(0.92, 0.90, 0.98, 0.78)
		cld.position = Vector3(-9.5 + float(c) * 5.0, 3.8 + float(c % 3) * 0.45, -4.9)
		_bg_layer.add_child(cld)
		_clouds.append({"sprite": cld, "speed": 0.14 + float(c % 2) * 0.06})

	# Secondary mid-back 3D houses & billboarded trees (Z = -3.8 .. -4.7)
	var bg_props: Array[Dictionary] = [
		{"pos": Vector3(-1.4, 0.0, -4.1), "rect": Rect2(48, 288, 48, 48), "px": 0.040, "type": "tree"},
		{"pos": Vector3(1.5, 0.0, -4.4), "size": Vector3(1.75, 1.15, 1.5), "roof_h": 0.42, "wall_rect": Rect2i(64, 16, 48, 16), "roof_rect": Rect2i(0, 0, 48, 16), "type": "house"},
		{"pos": Vector3(4.3, 0.0, -4.0), "rect": Rect2(0, 288, 48, 48), "px": 0.038, "type": "tree"},
		{"pos": Vector3(7.4, 0.0, -4.5), "size": Vector3(1.80, 1.25, 1.55), "roof_h": 0.45, "wall_rect": Rect2i(64, 64, 32, 16), "roof_rect": Rect2i(256, 16, 48, 16), "type": "house"},
		{"pos": Vector3(10.6, 0.0, -4.2), "rect": Rect2(48, 32, 64, 48), "px": 0.040, "type": "tree"},
		{"pos": Vector3(12.8, 0.0, -4.6), "size": Vector3(1.85, 1.30, 1.60), "roof_h": 0.48, "wall_rect": Rect2i(64, 16, 48, 16), "roof_rect": Rect2i(192, 0, 48, 16), "type": "house"},
	]
	for idx_bg: int in range(bg_props.size()):
		var cfg: Dictionary = bg_props[idx_bg]
		if cfg["type"] == "house":
			_build_3d_background_house(
				"MidBackHouse_%d" % idx_bg,
				cfg["pos"],
				cfg["size"],
				float(cfg["roof_h"]),
				cfg["wall_rect"],
				cfg["roof_rect"],
				Color(0.80, 0.80, 0.86, 1.0)
			)
		else:
			var spr := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
			spr.modulate = Color(0.80, 0.80, 0.86, 1.0)
			spr.position = cfg["pos"]
			_bg_layer.add_child(spr)

	# =========================================================================
	# FOREGROUND SILHOUETTES IN NEAR-DOF BLUR (Z = +2.85 .. +3.15)
	# Dark tree branches, tiled eaves/cornices, and hanging lanterns
	# =========================================================================
	var silhouette_mat := StandardMaterial3D.new()
	silhouette_mat.albedo_color = Color(0.08, 0.08, 0.14, 1.0)
	silhouette_mat.roughness = 1.0
	silhouette_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var lantern_core_mat := StandardMaterial3D.new()
	lantern_core_mat.albedo_color = Color(1.0, 0.72, 0.28, 1.0)
	lantern_core_mat.emission_enabled = true
	lantern_core_mat.emission = Color(1.0, 0.62, 0.22, 1.0)
	lantern_core_mat.emission_energy_multiplier = 1.35

	var fg_xs: Array[float] = [-5.3, -1.6, 1.6, 4.6, 7.6, 10.7, 13.4]
	for idx: int in range(fg_xs.size()):
		var fx: float = fg_xs[idx]
		var fz: float = 2.95 + float(idx % 2) * 0.18
		var rect := Rect2(48, 288, 48, 48) if idx % 2 == 0 else Rect2(0, 288, 48, 48)
		var fg_tree := _create_region_sprite(TEX_NATURE, rect, 0.048, false)
		fg_tree.modulate = Color(0.12, 0.12, 0.20, 1.0)
		fg_tree.position = Vector3(fx, -0.35, fz)
		_fg_layer.add_child(fg_tree)
		_swaying_foliage.append({"node": fg_tree, "phase": float(idx) * 1.1, "amp": 0.045, "base_rot_z": 0.0})

		# Overhead dark roof cornice + hanging silhouette lantern every second anchor
		if idx % 2 == 1:
			var eave_mesh := PrismMesh.new()
			eave_mesh.left_to_right = 0.5
			eave_mesh.size = Vector3(0.95, 0.36, 1.65)
			var eave := MeshInstance3D.new()
			eave.mesh = eave_mesh
			eave.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			eave.position = Vector3(fx + 0.55, 2.55 + float(idx % 3) * 0.2, 3.05)
			eave.material_override = silhouette_mat
			_fg_layer.add_child(eave)

			var l_holder := Node3D.new()
			l_holder.position = Vector3(fx + 0.15, 2.38 + float(idx % 3) * 0.2, 3.02)
			_fg_layer.add_child(l_holder)

			var cord := MeshInstance3D.new()
			var cord_m := CylinderMesh.new()
			cord_m.top_radius = 0.012
			cord_m.bottom_radius = 0.012
			cord_m.height = 0.28
			cord.mesh = cord_m
			cord.position = Vector3(0.0, -0.14, 0.0)
			cord.material_override = silhouette_mat
			l_holder.add_child(cord)

			var lantern_body := MeshInstance3D.new()
			var lb_m := BoxMesh.new()
			lb_m.size = Vector3(0.14, 0.20, 0.14)
			lantern_body.mesh = lb_m
			lantern_body.position = Vector3(0.0, -0.34, 0.0)
			lantern_body.material_override = lantern_core_mat
			l_holder.add_child(lantern_body)
			_swaying_foliage.append({"node": l_holder, "phase": float(idx) * 1.5, "amp": 0.07, "base_rot_z": 0.0})


func _build_hero_and_fx() -> void:
	_hero_sprite = _create_character_sprite(TEX_INSPECTOR, 4, 7, 3, 0)
	_hero_sprite.name = "Hero"
	_hero_sprite.position = Vector3(-4.4, 0.0, 0.0)
	_mid_layer.add_child(_hero_sprite)

	# Flowing ninja scarf behind neck (visible after NinjaDark awakening)
	var scarf_mat := StandardMaterial3D.new()
	scarf_mat.albedo_color = Color(0.95, 0.24, 0.45, 1.0)
	scarf_mat.roughness = 1.0
	scarf_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var scarf_mesh := BoxMesh.new()
	scarf_mesh.size = Vector3(0.32, 0.07, 0.04)
	_hero_scarf = MeshInstance3D.new()
	_hero_scarf.name = "NinjaScarf"
	_hero_scarf.mesh = scarf_mesh
	_hero_scarf.material_override = scarf_mat
	_hero_scarf.position = Vector3(-0.20, 0.36, -0.04)
	_hero_scarf.visible = false
	_hero_sprite.add_child(_hero_scarf)

	_hero_emote = Sprite3D.new()
	_hero_emote.name = "ConfidenceEmote"
	_hero_emote.texture = EMOTE_CONFIDENCE
	_hero_emote.pixel_size = 0.025
	_hero_emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero_emote.shaded = false
	_hero_emote.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero_emote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hero_emote.no_depth_test = true
	_hero_emote.position = Vector3(0.0, 0.72, 0.0)
	_hero_emote.visible = false
	_hero_emote.scale = Vector3.ZERO
	_hero_sprite.add_child(_hero_emote)

	# Камертон Сдвига (drawn in Plan 4)
	_hero_tuning_fork = Sprite3D.new()
	_hero_tuning_fork.name = "HeroTuningFork"
	_hero_tuning_fork.texture = TEX_SAI
	_hero_tuning_fork.pixel_size = 0.028
	_hero_tuning_fork.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero_tuning_fork.shaded = false
	_hero_tuning_fork.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero_tuning_fork.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hero_tuning_fork.position = Vector3(0.24, 0.28, 0.14)
	_hero_tuning_fork.rotation_degrees = Vector3(0.0, 0.0, -35.0)
	_hero_tuning_fork.modulate = Color(0.55, 1.0, 1.0, 1.0)
	_hero_tuning_fork.visible = false
	_hero_sprite.add_child(_hero_tuning_fork)

	_fork_spark = Sprite3D.new()
	_fork_spark.name = "ForkSparkFX"
	_fork_spark.texture = TEX_CIRCLE_SPARK
	_fork_spark.hframes = 6
	_fork_spark.pixel_size = 0.032
	_fork_spark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fork_spark.shaded = false
	_fork_spark.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_fork_spark.no_depth_test = true
	_fork_spark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_fork_spark.position = Vector3(0.28, 0.34, 0.18)
	_fork_spark.modulate = Color(0.6, 0.98, 1.0, 1.0)
	_fork_spark.visible = false
	_hero_sprite.add_child(_fork_spark)

	# Floating black-and-gold [ ] Seal raised by hero in Plan 1
	_seal_group = Node3D.new()
	_seal_group.name = "SealHeldGroup"
	_fx_layer.add_child(_seal_group)

	_seal_scroll = Sprite3D.new()
	_seal_scroll.texture = TEX_SCROLL
	_seal_scroll.pixel_size = 0.028
	_seal_scroll.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_seal_scroll.shaded = false
	_seal_scroll.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_seal_scroll.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seal_scroll.modulate = Color(1.0, 0.86, 0.40, 1.0)
	_seal_group.add_child(_seal_scroll)

	_seal_label = Label3D.new()
	_seal_label.text = "[ ]"
	_seal_label.font = PIXEL_FONT
	_seal_label.font_size = 36
	_seal_label.pixel_size = 0.011
	_seal_label.outline_size = 10
	_seal_label.modulate = Color(0.08, 0.05, 0.12, 1.0)
	_seal_label.outline_modulate = Color(1.0, 0.85, 0.32, 1.0)
	_seal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seal_label.shaded = false
	_seal_label.no_depth_test = true
	_seal_label.position = Vector3(0.0, 0.25, 0.02)
	_seal_group.add_child(_seal_label)

	# Ground runic circle beneath hero
	_magic_circle = Sprite3D.new()
	_magic_circle.name = "PhaseShiftCircle"
	_magic_circle.texture = TEX_CIRCLE_WHITE
	_magic_circle.hframes = 4
	_magic_circle.pixel_size = 0.046
	_magic_circle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_magic_circle.shaded = false
	_magic_circle.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_magic_circle.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_magic_circle.position = Vector3(-4.4, 0.04, 0.0)
	_magic_circle.modulate = Color(1.0, 0.82, 0.38, 0.95)
	_magic_circle.visible = false
	_fx_layer.add_child(_magic_circle)

	# Expanding twilight distortion wave
	_shift_wave_mat = StandardMaterial3D.new()
	_shift_wave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shift_wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shift_wave_mat.albedo_color = Color(0.42, 0.85, 1.0, 0.85)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 10
	_shift_wave = MeshInstance3D.new()
	_shift_wave.name = "ShiftDistortionWave"
	_shift_wave.mesh = torus
	_shift_wave.material_override = _shift_wave_mat
	_shift_wave.position = Vector3(-4.4, 0.16, 0.0)
	_shift_wave.visible = false
	_fx_layer.add_child(_shift_wave)

	# Plan 2 transformation spark & smoke burst
	_burst_spark = Sprite3D.new()
	_burst_spark.name = "TransformSpark"
	_burst_spark.texture = TEX_MAGIC_SPARK
	_burst_spark.hframes = 9
	_burst_spark.pixel_size = 0.048
	_burst_spark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_burst_spark.shaded = false
	_burst_spark.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_burst_spark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_burst_spark.no_depth_test = true
	_burst_spark.position = Vector3(-4.4, 0.55, 0.1)
	_burst_spark.visible = false
	_fx_layer.add_child(_burst_spark)

	_burst_smoke = Sprite3D.new()
	_burst_smoke.name = "TransformSmoke"
	_burst_smoke.texture = TEX_SMOKE_CIRCULAR
	_burst_smoke.hframes = 8
	_burst_smoke.pixel_size = 0.056
	_burst_smoke.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_burst_smoke.shaded = false
	_burst_smoke.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_burst_smoke.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_burst_smoke.position = Vector3(-4.4, 0.4, 0.05)
	_burst_smoke.modulate = Color(0.55, 0.92, 1.0, 0.95)
	_burst_smoke.visible = false
	_fx_layer.add_child(_burst_smoke)


func _reset_initial_state() -> void:
	_cam_pos = CAM_START_POS
	_cam_target = CAM_START_TARGET
	_cam_fov = 38.0
	_cam_roll = 0.0
	_track_hero = false
	_track_offset = Vector3(0.8, 0.45, 4.5)
	_follow_dive_hero = false
	_cam_landing_dip = 0.0
	_rim_lights_active = false
	_hero_is_ninja = false
	_hero_is_running = false
	_hero_is_jumping = false
	_seal_vibrating = false
	_seal_raise_offset = 0.0
	_circle_contracting = false
	_circle_progress = 0.0
	_wind_intensity = 0.15
	_sparks_active = false
	_set_dof_near(1.15, 0.9)

	if _hero_sprite != null:
		_hero_sprite.position = Vector3(-4.4, 0.0, 0.0)
		_hero_sprite.scale = Vector3.ONE
		_hero_sprite.rotation = Vector3.ZERO

	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	_camera.look_at(_cam_target, Vector3.UP)

	_top_bar.offset_top = -28.0
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 270.0
	_bottom_bar.offset_bottom = 298.0
	_skip_hint.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.background_color = Color(0.54, 0.74, 0.90, 1.0)
		env.ambient_light_color = Color(0.55, 0.60, 0.72, 1.0)
		env.ambient_light_energy = 0.50
		env.fog_light_color = Color(0.58, 0.70, 0.84, 1.0)
		env.fog_density = 0.015

	_sun_light.light_color = Color(1.0, 0.92, 0.78, 1.0)
	_sun_light.light_energy = 0.85
	_hero_cyan_light.light_energy = 0.0
	_hero_crimson_light.light_energy = 0.0
	if _flash_light != null:
		_flash_light.light_energy = 0.0


func _run_cutscene_timeline() -> void:
	AudioManager.play_cutscene_music("act0_to_1_awakening", 0.7)

	# Cinema 21:9 letterbox bars slide in
	_bars_tween = create_tween().set_parallel(true)
	_bars_tween.tween_property(_top_bar, "offset_top", 0.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_top_bar, "offset_bottom", 28.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_top", 242.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_bottom", 270.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_skip_hint, "modulate:a", 0.65, 0.9).set_delay(0.4)

	_timeline_tween = create_tween()

	# =========================================================================
	# PLAN 1 (0.0 – 5.5s): "Крупный план Печати [ ]" (Low-Angle Close-Up)
	# =========================================================================
	_timeline_tween.tween_callback(_start_plan_1_seal_closeup)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-3.65, 0.48, 1.78), 5.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-4.28, 0.78, 0.06), 5.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 28.0, 5.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_seal_raise_offset", 0.48, 4.2).set_delay(0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(self, "_circle_progress", 1.0, 4.9).set_delay(0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_timeline_tween.tween_property(self, "_wind_intensity", 1.0, 4.8).set_delay(0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# =========================================================================
	# PLAN 2 (5.5 – 8.5s): "Трансформация Сдвига" (Montage Cut + Flash + Vault)
	# =========================================================================
	_timeline_tween.chain().tween_callback(_start_plan_2_transformation)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-2.15, 1.35, 4.15), 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-3.2, 0.90, 0.0), 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 40.0, 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_callback(_leap_to_first_roof).set_delay(1.10)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(0.35, 2.55, 5.15), 1.85).set_delay(1.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-0.3, 1.85, 0.0), 1.85).set_delay(1.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# =========================================================================
	# PLAN 3 (8.5 – 15.5s, 7.0s): "Бег по крышам над застывшим городом"
	# =========================================================================
	_timeline_tween.chain()
	_timeline_tween.set_parallel(false)
	_timeline_tween.tween_callback(_start_plan_3_rooftop_parkour)
	_timeline_tween.tween_interval(7.0)

	# =========================================================================
	# PLAN 4 (15.5 – 19.1s): "Над деревней под углом 3/4 и Прыжок в Акт 1"
	# =========================================================================
	_timeline_tween.tween_callback(_start_plan_4_high_angle_overlook)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_method(_push_in_high_angle_34, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 42.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_draw_tuning_fork).set_delay(1.65)

	# High leap toward Act 1 Square with frontal-diagonal 3/4 high tracking & mid-air fade
	_timeline_tween.chain()
	_timeline_tween.set_parallel(false)
	_timeline_tween.tween_callback(_leap_into_act1)
	_timeline_tween.tween_interval(0.95)
	_timeline_tween.tween_property(_fade_rect, "color:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_finish_cutscene)


func _start_plan_1_seal_closeup() -> void:
	_set_dof_near(1.15, 0.9)
	_seal_group.visible = true
	_seal_vibrating = true
	_magic_circle.visible = true
	_magic_circle.position = _hero_sprite.position + Vector3(0.0, 0.04, 0.0)
	_circle_contracting = true
	_sparks_active = true
	AudioManager.play_sfx("ritual_drone", 0.85, -1.5)


func _start_plan_2_transformation() -> void:
	# Montage cut to wider low-medium shot + restore standard foreground DOF blur
	_set_dof_near(3.2, 1.6)
	_cam_pos = Vector3(-2.4, 1.15, 3.85)
	_cam_target = Vector3(-3.6, 0.85, 0.0)
	_cam_fov = 38.0

	_seal_vibrating = false
	_circle_contracting = false
	_sparks_active = false
	_seal_group.visible = false
	_magic_circle.visible = false
	_shake_trauma = 0.82
	_rim_lights_active = true

	# Swap Inspector -> NinjaDark instantaneously at flash climax
	_hero_is_ninja = true
	_hero_sprite.texture = TEX_NINJA_DARK
	_hero_sprite.frame_coords = Vector2i(3, 0)

	AudioManager.play_sfx("ritual_shatter", 1.05, 0.5)
	AudioManager.play_sfx("shift_unlock", 1.0, 1.5)
	AudioManager.play_sfx("phase_switch", 1.15, 1.0)
	AudioManager.play_cutscene_music("act0_to_1_rooftops", 0.4)

	# Expanding twilight distortion wave + OmniLight3D flash + neon-twilight lighting shift
	_shift_wave.visible = true
	_shift_wave.position = _hero_sprite.position + Vector3(0.0, 0.18, 0.0)
	_shift_wave.scale = Vector3(0.25, 0.35, 0.25)
	_shift_wave_mat.albedo_color = Color(0.42, 0.90, 1.0, 0.92)

	if _flash_light != null:
		_flash_light.position = _hero_sprite.position + Vector3(0.0, 0.85, 0.45)
		_flash_light.light_color = Color(0.75, 0.96, 1.0, 1.0)
		_flash_light.light_energy = 12.0

	var tw: Tween = _make_aux_tween(true)
	tw.tween_method(
		func(r: float) -> void:
			if is_instance_valid(_shift_wave):
				_shift_wave.scale = Vector3(r, 0.35, r),
		0.25,
		11.5,
		1.25
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_shift_wave_mat, "albedo_color:a", 0.0, 0.45).set_delay(0.80)
	if _flash_light != null:
		tw.tween_property(_flash_light, "light_energy", 0.0, 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sun_light, "light_color", Color(0.36, 0.32, 0.62, 1.0), 0.75)
	tw.tween_property(_sun_light, "light_energy", 0.62, 0.75)
	tw.tween_property(_hero_cyan_light, "light_energy", 2.0, 0.55)
	tw.tween_property(_hero_crimson_light, "light_energy", 1.75, 0.55)
	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		tw.tween_property(env, "background_color", Color(0.10, 0.08, 0.22, 1.0), 0.75)
		tw.tween_property(env, "ambient_light_color", Color(0.35, 0.32, 0.58, 1.0), 0.75)
		tw.tween_property(env, "ambient_light_energy", 0.42, 0.75)
		tw.tween_property(env, "fog_light_color", Color(0.20, 0.16, 0.36, 1.0), 0.75)
		tw.tween_property(env, "fog_density", 0.024, 0.75)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(_shift_wave):
			_shift_wave.visible = false
	)

	# Energy Spark + Circular Smoke burst
	_burst_spark.visible = true
	_burst_spark.position = _hero_sprite.position + Vector3(0.0, 0.55, 0.1)
	_burst_spark.modulate = Color(0.75, 0.98, 1.0, 1.0)

	_burst_smoke.visible = true
	_burst_smoke.position = _hero_sprite.position + Vector3(0.0, 0.42, 0.05)
	_burst_smoke.modulate = Color(0.65, 0.94, 1.0, 0.95)

	var burst_tw: Tween = _make_aux_tween(true)
	burst_tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(_burst_spark):
				_burst_spark.frame = clampi(int(f), 0, 8),
		0.0,
		8.9,
		0.48
	)
	burst_tw.tween_property(_burst_spark, "modulate:a", 0.0, 0.18).set_delay(0.32)
	burst_tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(_burst_smoke):
				_burst_smoke.frame = clampi(int(f), 0, 7),
		0.0,
		7.9,
		0.52
	)
	burst_tw.tween_property(_burst_smoke, "modulate:a", 0.0, 0.2).set_delay(0.32)

	# Confidence emote pop above NinjaDark
	_hero_emote.visible = true
	_hero_emote.scale = Vector3.ZERO
	var emote_tw: Tween = _make_aux_tween()
	emote_tw.tween_interval(0.24)
	emote_tw.tween_property(_hero_emote, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	emote_tw.tween_interval(0.45)
	emote_tw.tween_property(_hero_emote, "scale", Vector3.ZERO, 0.14)
	emote_tw.tween_callback(func() -> void:
		if is_instance_valid(_hero_emote):
			_hero_emote.visible = false
	)


func _leap_to_first_roof() -> void:
	var roof_y: float = float(ROOF_CONFIGS[0]["wall_h"]) + float(ROOF_CONFIGS[0]["roof_h"])
	var end_pos := Vector3(-0.85, roof_y, 0.0)
	perform_roof_jump(end_pos, 1.45, 1.28, false, true)


func _start_plan_3_rooftop_parkour() -> void:
	_track_hero = true
	_track_offset = Vector3(0.8, 0.45, 4.5)
	_cam_fov = 40.0
	_hero_is_running = true

	var r1_y: float = float(ROOF_CONFIGS[0]["wall_h"]) + float(ROOF_CONFIGS[0]["roof_h"])
	var r2_y: float = float(ROOF_CONFIGS[1]["wall_h"]) + float(ROOF_CONFIGS[1]["roof_h"])
	var r3_y: float = float(ROOF_CONFIGS[2]["wall_h"]) + float(ROOF_CONFIGS[2]["roof_h"])
	var r4_y: float = float(ROOF_CONFIGS[3]["wall_h"]) + float(ROOF_CONFIGS[3]["roof_h"])
	var r5_y: float = float(ROOF_CONFIGS[4]["wall_h"]) + float(ROOF_CONFIGS[4]["roof_h"]) + SPIRE_HEIGHT

	# Gradually shift tracking shot from low-side angle to slightly higher heroic angle mid-run
	var cam_shift_tw: Tween = _make_aux_tween(true)
	cam_shift_tw.tween_property(self, "_track_offset", Vector3(1.45, 1.05, 5.25), 3.0).set_delay(2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam_shift_tw.tween_property(self, "_cam_fov", 42.0, 3.0).set_delay(2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var p3_tw: Tween = _make_aux_tween()
	# Run across Roof 1 (0.68s)
	p3_tw.tween_property(_hero_sprite, "position", Vector3(0.65, r1_y, 0.0), 0.68).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Jump-Dash 1: Roof 1 -> Roof 2 (0.07 + 0.78 + 0.10 = 0.95s)
	p3_tw.tween_callback(func() -> void:
		perform_roof_jump(Vector3(2.15, r2_y, 0.0), 0.78, 0.78, false, true)
	)
	p3_tw.tween_interval(0.95)
	# Run across Roof 2 (0.68s)
	p3_tw.tween_property(_hero_sprite, "position", Vector3(3.65, r2_y, 0.0), 0.68).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Jump-Dash 2: Roof 2 -> Roof 3 (0.07 + 0.81 + 0.10 = 0.98s) + 1.0s World Pastel/Dark Shift Flicker!
	p3_tw.tween_callback(func() -> void:
		perform_roof_jump(Vector3(5.15, r3_y, 0.0), 0.75, 0.81, true, true)
	)
	p3_tw.tween_interval(0.98)
	# Run across Roof 3 (0.68s)
	p3_tw.tween_property(_hero_sprite, "position", Vector3(6.65, r3_y, 0.0), 0.68).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Jump-Dash 3: Roof 3 -> Roof 4 (0.07 + 0.78 + 0.10 = 0.95s)
	p3_tw.tween_callback(func() -> void:
		perform_roof_jump(Vector3(8.15, r4_y, 0.0), 0.85, 0.78, false, true)
	)
	p3_tw.tween_interval(0.95)
	# Run across Roof 4 (0.68s)
	p3_tw.tween_property(_hero_sprite, "position", Vector3(9.80, r4_y, 0.0), 0.68).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Final vault onto Roof 5 spire (0.07 + 1.03 + 0.10 = 1.20s)
	p3_tw.tween_callback(func() -> void:
		perform_roof_jump(Vector3(12.20, r5_y, 0.0), 1.05, 1.03, false, true)
	)
	p3_tw.tween_interval(1.20)
	p3_tw.tween_callback(func() -> void:
		_hero_is_running = false
	)


func perform_roof_jump(
	target_pos: Vector3,
	arc_height: float,
	duration: float,
	flicker_phase: bool = false,
	do_landing: bool = true
) -> void:
	if not is_instance_valid(_hero_sprite):
		return
	var start_pos: Vector3 = _hero_sprite.position
	_hero_is_jumping = true

	var peak_y: float = maxf(start_pos.y, target_pos.y) + arc_height
	var rise_h: float = maxf(0.1, peak_y - start_pos.y)
	var fall_h: float = maxf(0.1, peak_y - target_pos.y)
	var t_up: float = duration * clampf(sqrt(rise_h) / (sqrt(rise_h) + sqrt(fall_h)), 0.34, 0.66)
	var t_down: float = maxf(0.05, duration - t_up)

	# 1. Anticipation (0.07s): squash before takeoff
	var jump_tw: Tween = _make_aux_tween()
	jump_tw.tween_property(_hero_sprite, "scale", Vector3(1.22, 0.76, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 2. Takeoff SFX, dust/tiles, optional shift flicker, and parabolic flight
	jump_tw.tween_callback(func() -> void:
		AudioManager.play_sfx("dash", randf_range(0.95, 1.12), -1.0)
		_spawn_takeoff_dust(start_pos)
		if flicker_phase:
			_trigger_pastel_dark_flicker()

		for g_idx: int in range(4):
			var frac: float = 0.16 + float(g_idx) * 0.18
			var g_pos: Vector3 = _sample_jump_arc_pos(start_pos, target_pos, peak_y, t_up, t_down, frac)
			_spawn_neon_ghost(g_pos, frac * duration, g_idx)
	)

	jump_tw.set_parallel(true)
	jump_tw.tween_property(_hero_sprite, "position:x", target_pos.x, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	jump_tw.tween_property(_hero_sprite, "position:z", target_pos.z, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	jump_tw.tween_property(_hero_sprite, "scale", Vector3(0.86, 1.18, 1.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# True two-stage parabolic vertical arc running alongside horizontal motion
	var arc_y_tw: Tween = _make_aux_tween()
	arc_y_tw.tween_interval(0.07)
	arc_y_tw.tween_property(_hero_sprite, "position:y", peak_y, t_up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc_y_tw.tween_property(_hero_sprite, "position:y", target_pos.y, t_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# 3. Landing Impact (0.10s)
	jump_tw.chain()
	jump_tw.set_parallel(false)
	if do_landing:
		jump_tw.tween_callback(func() -> void:
			_spawn_landing_debris(target_pos)
			_trigger_camera_landing_dip()
		)
		jump_tw.tween_property(_hero_sprite, "scale", Vector3(1.26, 0.72, 1.0), 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump_tw.tween_property(_hero_sprite, "scale", Vector3.ONE, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump_tw.tween_callback(func() -> void:
			_hero_is_jumping = false
		)
	else:
		jump_tw.tween_callback(func() -> void:
			_hero_is_jumping = false
		)


func _sample_jump_arc_pos(
	start_pos: Vector3,
	target_pos: Vector3,
	peak_y: float,
	t_up: float,
	t_down: float,
	frac: float
) -> Vector3:
	var h_ease: float = 0.5 - 0.5 * cos(PI * frac)
	var x_val: float = lerpf(start_pos.x, target_pos.x, h_ease)
	var z_val: float = lerpf(start_pos.z, target_pos.z, h_ease)
	var total_t: float = t_up + t_down
	var elapsed: float = frac * total_t
	var y_val: float
	if elapsed <= t_up:
		var u: float = elapsed / maxf(0.001, t_up)
		var ease_out_q: float = 1.0 - (1.0 - u) * (1.0 - u)
		y_val = lerpf(start_pos.y, peak_y, ease_out_q)
	else:
		var d: float = (elapsed - t_up) / maxf(0.001, t_down)
		var ease_in_q: float = d * d
		y_val = lerpf(peak_y, target_pos.y, ease_in_q)
	return Vector3(x_val, y_val, z_val)


func _trigger_camera_landing_dip() -> void:
	var dip_tw: Tween = _make_aux_tween()
	dip_tw.tween_property(self, "_cam_landing_dip", -0.08, 0.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dip_tw.tween_property(self, "_cam_landing_dip", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _spawn_takeoff_dust(origin: Vector3) -> void:
	_spawn_roof_tile_sparks(origin)
	for i: int in range(3):
		var spr := Sprite3D.new()
		spr.texture = _rock_tex
		spr.modulate = Color(0.75, 0.80, 0.90, 0.90)
		spr.pixel_size = randf_range(0.011, 0.016)
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.position = origin + Vector3(randf_range(-0.12, 0.12), 0.04, randf_range(-0.08, 0.08))
		_fx_layer.add_child(spr)

		var target := spr.position + Vector3(randf_range(-0.45, -0.10), randf_range(0.18, 0.42), randf_range(-0.15, 0.15))
		var tw: Tween = _make_aux_tween(true)
		tw.tween_property(spr, "position", target, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spr, "modulate:a", 0.0, 0.20).set_delay(0.15)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(spr):
				spr.queue_free()
		)


func _spawn_neon_ghost(pos: Vector3, delay_sec: float, index: int) -> void:
	var ghost := Sprite3D.new()
	ghost.texture = TEX_NINJA_DARK
	ghost.hframes = 4
	ghost.vframes = 7
	ghost.frame_coords = Vector2i(3, 1)
	ghost.pixel_size = SPRITE_PIXEL_SIZE
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.centered = true
	ghost.offset = Vector2(0.0, 8.0)
	ghost.position = pos + Vector3(0.0, 0.0, -0.05)
	ghost.visible = false
	var tint: Color = Color(0.40, 0.95, 1.0, 0.65) if index % 2 == 0 else Color(1.0, 0.26, 0.62, 0.65)
	ghost.modulate = tint
	_fx_layer.add_child(ghost)

	var g_tw: Tween = _make_aux_tween()
	g_tw.tween_interval(delay_sec)
	g_tw.tween_callback(func() -> void:
		if is_instance_valid(ghost):
			ghost.visible = true
	)
	g_tw.tween_property(ghost, "modulate:a", 0.0, 0.34)
	g_tw.tween_callback(func() -> void:
		if is_instance_valid(ghost):
			ghost.queue_free()
	)


func _spawn_roof_tile_sparks(origin: Vector3) -> void:
	var spk := Sprite3D.new()
	spk.texture = TEX_CIRCLE_SPARK2
	spk.hframes = 5
	spk.pixel_size = 0.028
	spk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spk.shaded = false
	spk.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spk.position = origin + Vector3(0.0, 0.14, 0.08)
	spk.modulate = Color(0.65, 0.95, 1.0, 1.0)
	_fx_layer.add_child(spk)

	var s_tw: Tween = _make_aux_tween(true)
	s_tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(spk):
				spk.frame = clampi(int(f), 0, 4),
		0.0,
		4.9,
		0.25
	)
	s_tw.tween_property(spk, "modulate:a", 0.0, 0.12).set_delay(0.14)
	s_tw.chain().tween_callback(func() -> void:
		if is_instance_valid(spk):
			spk.queue_free()
	)


func _spawn_landing_debris(origin: Vector3) -> void:
	AudioManager.play_sfx("cultist_step", randf_range(0.95, 1.15), -6.0)
	_spawn_roof_tile_sparks(origin)

	for i: int in range(6):
		var is_tile: bool = i < 3
		var spr := Sprite3D.new()
		if is_tile:
			spr.texture = _rock_tex
			spr.modulate = Color(0.65, 0.70, 0.85, 0.95)
			spr.pixel_size = randf_range(0.012, 0.018)
		else:
			spr.texture = _leaf_tex_green if i % 2 == 0 else _leaf_tex_pink
			spr.modulate = Color(0.95, 0.98, 1.0, 0.95)
			spr.pixel_size = randf_range(0.018, 0.024)
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.position = origin + Vector3(randf_range(-0.15, 0.15), 0.06, randf_range(-0.1, 0.15))
		_fx_layer.add_child(spr)

		var vel := Vector3(randf_range(-0.9, 0.9), randf_range(0.45, 0.95), randf_range(-0.4, 0.5))
		var p_start: Vector3 = spr.position
		var d_tw: Tween = _make_aux_tween(true)
		d_tw.tween_method(
			func(p: float) -> void:
				if is_instance_valid(spr):
					var fall_y: float = vel.y * p - 1.35 * p * p
					spr.position = p_start + Vector3(vel.x * p, fall_y, vel.z * p)
					spr.rotation.z = p * 5.0,
			0.0,
			0.65,
			0.55
		)
		d_tw.tween_property(spr, "modulate:a", 0.0, 0.25).set_delay(0.30)
		d_tw.chain().tween_callback(func() -> void:
			if is_instance_valid(spr):
				spr.queue_free()
		)


func _trigger_pastel_dark_flicker() -> void:
	# 1.0s world flicker between pastel daylight and dark neon-twilight
	AudioManager.play_sfx("phase_switch", 1.0, -2.0)
	var fl_tw: Tween = _make_aux_tween()
	fl_tw.tween_property(_sun_light, "light_color", Color(1.0, 0.92, 0.84, 1.0), 0.14)
	fl_tw.parallel().tween_property(_sun_light, "light_energy", 0.90, 0.14)
	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		fl_tw.parallel().tween_property(env, "background_color", Color(0.58, 0.76, 0.92, 1.0), 0.14)
		fl_tw.parallel().tween_property(env, "fog_light_color", Color(0.62, 0.72, 0.86, 1.0), 0.14)

	fl_tw.tween_interval(0.55)

	fl_tw.tween_property(_sun_light, "light_color", Color(0.36, 0.32, 0.62, 1.0), 0.28)
	fl_tw.parallel().tween_property(_sun_light, "light_energy", 0.62, 0.28)
	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		fl_tw.parallel().tween_property(env, "background_color", Color(0.10, 0.08, 0.22, 1.0), 0.28)
		fl_tw.parallel().tween_property(env, "fog_light_color", Color(0.20, 0.16, 0.36, 1.0), 0.28)


func _start_plan_4_high_angle_overlook() -> void:
	_track_hero = false
	_follow_dive_hero = false
	_hero_is_running = false
	_cam_roll = 0.0
	var r5_y: float = float(ROOF_CONFIGS[4]["wall_h"]) + float(ROOF_CONFIGS[4]["roof_h"]) + SPIRE_HEIGHT
	_hero_sprite.position = Vector3(12.20, r5_y, 0.0)


func _push_in_high_angle_34(t: float) -> void:
	var r5_y: float = float(ROOF_CONFIGS[4]["wall_h"]) + float(ROOF_CONFIGS[4]["roof_h"]) + SPIRE_HEIGHT
	var spire_pos := Vector3(12.20, r5_y + 0.35, 0.0)
	# Smooth 3/4 high-angle push-in: pitch tilts from -28 deg to -52 deg while keeping frontal-diagonal view
	var elev_rad: float = deg_to_rad(lerpf(28.0, 52.0, t))
	var yaw_rad: float = deg_to_rad(lerpf(16.0, 10.0, t))
	var dist: float = lerpf(5.4, 4.3, t)
	_cam_pos = spire_pos + Vector3(
		-sin(yaw_rad) * cos(elev_rad) * dist,
		sin(elev_rad) * dist,
		cos(yaw_rad) * cos(elev_rad) * dist
	)
	_cam_target = spire_pos.lerp(Vector3(13.6, r5_y - 0.55, -0.35), smoothstep(0.0, 1.0, t))


func _draw_tuning_fork() -> void:
	AudioManager.play_sfx("spark_chime", 1.12, 0.0)
	_hero_tuning_fork.visible = true
	_hero_tuning_fork.scale = Vector3.ZERO
	_fork_spark.visible = true
	_fork_spark.modulate = Color(0.65, 0.98, 1.0, 1.0)

	if _flash_light != null:
		_flash_light.position = _hero_sprite.position + Vector3(0.3, 0.5, 0.3)
		_flash_light.light_color = Color(0.45, 0.96, 1.0, 1.0)
		_flash_light.light_energy = 7.5

	var fk_tw: Tween = _make_aux_tween(true)
	fk_tw.tween_property(_hero_tuning_fork, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _flash_light != null:
		fk_tw.tween_property(_flash_light, "light_energy", 0.0, 0.45)
	fk_tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(_fork_spark):
				_fork_spark.frame = clampi(int(f), 0, 5),
		0.0,
		5.9,
		0.45
	)
	fk_tw.tween_property(_fork_spark, "modulate:a", 0.0, 0.25).set_delay(0.25)


func _leap_into_act1() -> void:
	AudioManager.stop_music(0.85)
	_follow_dive_hero = true
	var end_pos := Vector3(16.0, 0.25, -0.30)
	perform_roof_jump(end_pos, 1.65, 1.95, false, false)


func _skip_cutscene() -> void:
	if _is_skipping or _is_finished:
		return
	_is_skipping = true
	_kill_active_tweens()
	AudioManager.stop_music(0.3)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(_finish_cutscene)


func _finish_cutscene() -> void:
	if _is_finished:
		return
	_is_finished = true
	_kill_active_tweens()
	AudioManager.stop_music(0.2)
	cutscene_finished.emit()
	if not SceneFlow._is_cutscene_playing:
		SceneFlow.load_act(1)


func _make_aux_tween(parallel: bool = false) -> Tween:
	var tw: Tween = create_tween()
	if parallel:
		tw.set_parallel(true)
	_aux_tweens.append(tw)
	return tw


func _kill_active_tweens() -> void:
	for tw: Tween in [_timeline_tween, _bars_tween, _fade_tween, _fx_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	for tw: Tween in _aux_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_aux_tweens.clear()


func _exit_tree() -> void:
	_kill_active_tweens()


func _extract_region_texture(atlas_tex: Texture2D, region: Rect2i) -> ImageTexture:
	var full_img: Image = atlas_tex.get_image()
	var sub_img: Image = full_img.get_region(region)
	return ImageTexture.create_from_image(sub_img)


func _make_pixel_material(tex: Texture2D, albedo: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = albedo
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_scale
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


func _create_region_sprite(
	tex: Texture2D,
	region: Rect2,
	px_size: float,
	shaded_flag: bool,
	billboard_mode: BaseMaterial3D.BillboardMode = BaseMaterial3D.BILLBOARD_FIXED_Y
) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.region_enabled = true
	spr.region_rect = region
	spr.pixel_size = px_size
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = shaded_flag
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = billboard_mode
	spr.centered = true
	spr.offset = Vector2(0.0, region.size.y * 0.5)
	return spr


func _create_character_sprite(tex: Texture2D, cols: int, rows: int, col: int, row: int) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.hframes = cols
	spr.vframes = rows
	spr.frame_coords = Vector2i(col, row)
	spr.pixel_size = SPRITE_PIXEL_SIZE
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.centered = true
	spr.offset = Vector2(0.0, 8.0)
	return spr

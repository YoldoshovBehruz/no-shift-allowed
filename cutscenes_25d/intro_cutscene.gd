extends Node3D
## 2.5D HD-2D Intro Cutscene: "До того как замер ветер" (~24 sec, dialog-free visual storytelling).

signal cutscene_finished

const TEX_FIELD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetField.png")
const TEX_RELIEF: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetRelief.png")
const TEX_NATURE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetNature.png")
const TEX_HOUSE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const TEX_ELEMENT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetElement.png")
const TEX_WATERMILL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/WaterMill/Watermill_A_34x36.png")
const TEX_MILL_BLADES: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/MillPropeller/MillPropeller_A_64x64.png")
const TEX_LEAF_PINK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/LeafPink.png")
const TEX_HOURGLASS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Object/Hourglass.png")
const TEX_CIRCLE_ORANGE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png")
const TEX_CIRCLE_WHITE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetWhite.png")
const TEX_CIRCLE_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark.png")
const TEX_SMOKE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/Smoke/SpriteSheet.png")
const TEX_ARROW: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Arrow.png")

const TEX_VILLAGER_1: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager/SpriteSheet.png")
const TEX_VILLAGER_2: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Woman/SpriteSheet.png")
const TEX_VILLAGER_3: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/OldMan/SpriteSheet.png")
const TEX_VILLAGER_4: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Child/SpriteSheet.png")
const TEX_VILLAGER_5: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager2/SpriteSheet.png")
const TEX_HERO: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_SHAMAN_LEADER: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SorcererBlack/SpriteSheet.png")
const TEX_SHAMAN_FLANK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Shaman/SpriteSheet.png")

const EMOTE_HEART: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote27.png")
const EMOTE_SMILE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote11.png")
const EMOTE_BLISS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote18.png")
const EMOTE_STAR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote29.png")
const EMOTE_WINK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote8.png")

const EMOTE_ALERT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")
const EMOTE_QUESTION: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote23.png")
const EMOTE_BLANK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote5.png")
const EMOTE_STARE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote14.png")
const EMOTE_DOTS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote20.png")

const PIXEL_FONT: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")

const SPRITE_PIXEL_SIZE: float = 0.036
const ALTAR_FX_POS := Vector3(0.0, 1.38, 0.0)
const CAM_START_POS := Vector3(-4.8, 4.7, 8.4)
const CAM_START_TARGET := Vector3(-0.7, 0.65, -0.35)

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _altar_spot: SpotLight3D = $AltarSpotLight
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
var _cam_fov: float = 42.0
var _shake_trauma: float = 0.0

var _mill_wheel: Sprite3D
var _mill_blades: Sprite3D
var _mill_wheel_timer: float = 0.0
var _mill_frozen: bool = false
var _mill_clang_played: bool = false
var _mill_twitch_timer: float = 0.0

var _petals: CPUParticles3D
var _petals_frozen: bool = false
var _altar_rune: Sprite3D
var _time_wave_ground: Sprite3D
var _time_wave_timer: float = 0.0

var _villagers: Array[Dictionary] = []
var _anim_time: float = 0.0
var _world_stasis: bool = false

var _hero_sprite: Sprite3D
var _hero_emote: Sprite3D
var _hero_spark_ring: Sprite3D

var _shamans: Array[Dictionary] = []
var _ritual_beams: Array[MeshInstance3D] = []
var _ritual_beam_mat: StandardMaterial3D

var _hourglass_sprite: Sprite3D
var _shift_label: Label3D
var _shift_arrow: Sprite3D
var _time_ring: Sprite3D
var _time_ring_timer: float = 0.0
var _time_symbol_alive: bool = true

var _dark_sphere: MeshInstance3D
var _dark_sphere_mat: StandardMaterial3D
var _bracket_label: Label3D

var _stasis_wave: MeshInstance3D
var _stasis_wave_mat: StandardMaterial3D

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
	_update_mill(delta)
	_update_villagers(delta)
	_update_time_symbol(delta)


func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.45)
	var shake_mag: float = _shake_trauma * _shake_trauma * 0.24
	var shake_offset := Vector3(
		randf_range(-1.0, 1.0) * shake_mag,
		randf_range(-1.0, 1.0) * shake_mag,
		0.0
	)
	_camera.position = _cam_pos + shake_offset
	_camera.fov = _cam_fov
	if _camera.position.distance_squared_to(_cam_target) > 0.0001:
		_camera.look_at(_cam_target, Vector3.UP)


func _update_mill(delta: float) -> void:
	if _mill_frozen:
		return

	if _mill_blades != null:
		_mill_blades.rotation.z -= delta * 1.35

	_mill_wheel_timer += delta
	if _mill_wheel_timer >= 0.15 and _mill_wheel != null:
		_mill_wheel_timer = 0.0
		_mill_wheel.frame = (_mill_wheel.frame + 1) % 3


func _update_villagers(delta: float) -> void:
	for entry: Dictionary in _villagers:
		var spr: Sprite3D = entry["sprite"] as Sprite3D
		var emote: Sprite3D = entry["emote"] as Sprite3D
		var base_pos: Vector3 = entry["base_pos"]
		var col: int = int(entry["col"])
		var is_child: bool = bool(entry["is_child"])
		var is_frozen: bool = bool(entry["is_frozen"])
		var is_moving: bool = bool(entry["is_moving"])
		var phase_off: float = float(entry["phase"])

		if is_frozen:
			spr.scale = Vector3.ONE
			spr.position.y = base_pos.y
			spr.frame_coords = Vector2i(col, 0)
			if emote != null:
				emote.position.y = 0.72
			continue

		if is_moving:
			spr.scale = Vector3.ONE
			var walk_t: float = float(entry["walk_anim_time"]) + delta * 8.0
			entry["walk_anim_time"] = walk_t
			var row_mod: int = 2 if is_child else 4
			spr.frame_coords = Vector2i(int(entry["walk_col"]), int(floor(walk_t)) % row_mod)
			if emote != null:
				emote.position.y = 0.72 + sin(_anim_time * 3.0 + phase_off) * 0.03
			continue

		# Strictly locked Idle frame while standing still
		spr.frame_coords = Vector2i(col, 0)

		# Gentle breathing scale (1.0 <-> 1.04)
		var breath: float = 0.5 + 0.5 * sin(_anim_time * 2.5 + phase_off)
		spr.scale = Vector3(1.0 - 0.015 * breath, 1.0 + 0.04 * breath, 1.0)

		# Occasional joyful hop before shamans trigger alert
		var hop_offset: float = 0.0
		if not bool(entry["is_alert"]):
			var hop_elapsed: float = float(entry["hop_elapsed"])
			if hop_elapsed >= 0.0:
				hop_elapsed += delta
				if hop_elapsed >= 0.38:
					entry["hop_elapsed"] = -1.0
					entry["hop_cooldown"] = randf_range(2.6, 4.4)
				else:
					entry["hop_elapsed"] = hop_elapsed
					hop_offset = sin((hop_elapsed / 0.38) * PI) * 0.14
			else:
				var cd: float = float(entry["hop_cooldown"]) - delta
				if cd <= 0.0:
					entry["hop_elapsed"] = 0.0
				else:
					entry["hop_cooldown"] = cd
		spr.position.y = base_pos.y + hop_offset

		if emote != null:
			emote.position.y = 0.72 + sin(_anim_time * 3.0 + phase_off) * 0.035


func _update_time_symbol(delta: float) -> void:
	if _altar_rune != null and not _world_stasis:
		_altar_rune.rotation.y += delta * 0.45

	if not _time_symbol_alive:
		return

	if _hourglass_sprite != null:
		_hourglass_sprite.position.y = 0.05 + sin(_anim_time * 2.4) * 0.05
	if _shift_label != null:
		_shift_label.position.y = -0.38 + sin(_anim_time * 2.4) * 0.04
	if _shift_arrow != null:
		_shift_arrow.position.y = 0.42 + sin(_anim_time * 2.4) * 0.04

	_time_ring_timer += delta
	if _time_ring_timer >= 0.14 and _time_ring != null:
		_time_ring_timer = 0.0
		_time_ring.frame = (_time_ring.frame + 1) % 4

	if _time_wave_ground != null:
		_time_wave_timer = fmod(_time_wave_timer + delta * 0.55, 1.0)
		var wave_scale: float = lerpf(0.65, 2.55, _time_wave_timer)
		_time_wave_ground.scale = Vector3.ONE * wave_scale
		_time_wave_ground.modulate = Color(1.0, 0.86, 0.42, (1.0 - _time_wave_timer) * 0.65)


func _build_diorama() -> void:
	_build_ground()
	_build_background_layer()
	_build_midground_layer()
	_build_foreground_layer()
	_build_ritual_fx()


func _build_ground() -> void:
	var grass_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(16, 112, 16, 16))
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_texture = grass_tex
	grass_mat.albedo_color = Color(0.84, 0.90, 0.82, 1.0)
	grass_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	grass_mat.uv1_scale = Vector3(64.0, 44.0, 1.0)
	grass_mat.roughness = 1.0
	grass_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(64.0, 44.0)
	var grass_node := MeshInstance3D.new()
	grass_node.name = "GrassField"
	grass_node.mesh = grass_mesh
	grass_node.material_override = grass_mat
	_ground_layer.add_child(grass_node)

	var dirt_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(18, 18, 12, 12))
	var path_mat := StandardMaterial3D.new()
	path_mat.albedo_texture = dirt_tex
	path_mat.albedo_color = Color(0.86, 0.82, 0.76, 1.0)
	path_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	path_mat.uv1_scale = Vector3(36.0, 2.2, 1.0)
	path_mat.roughness = 1.0
	path_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var path_mesh := PlaneMesh.new()
	path_mesh.size = Vector2(36.0, 2.2)
	var path_node := MeshInstance3D.new()
	path_node.name = "VillagePath"
	path_node.mesh = path_mesh
	path_node.position = Vector3(0.0, 0.01, 0.35)
	path_node.material_override = path_mat
	_ground_layer.add_child(path_node)

	var plaza_mat := StandardMaterial3D.new()
	plaza_mat.albedo_texture = dirt_tex
	plaza_mat.albedo_color = Color(0.76, 0.72, 0.68, 1.0)
	plaza_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plaza_mat.uv1_scale = Vector3(4.8, 3.6, 1.0)
	plaza_mat.roughness = 1.0
	plaza_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var plaza_mesh := PlaneMesh.new()
	plaza_mesh.size = Vector2(4.8, 3.6)
	var plaza_node := MeshInstance3D.new()
	plaza_node.name = "SquarePlaza"
	plaza_node.mesh = plaza_mesh
	plaza_node.position = Vector3(0.0, 0.016, 0.0)
	plaza_node.material_override = plaza_mat
	_ground_layer.add_child(plaza_node)


func _build_background_layer() -> void:
	# Distant cliffs/mountains (Z = -4.6 .. -4.0) stretching across valley horizon
	var mountain_configs: Array[Dictionary] = [
		{"pos": Vector3(-10.5, 0.0, -4.6), "rect": Rect2(272, 160, 64, 48), "px": 0.058},
		{"pos": Vector3(-6.4, 0.0, -4.0), "rect": Rect2(272, 224, 64, 48), "px": 0.052},
		{"pos": Vector3(-2.4, 0.0, -4.1), "rect": Rect2(272, 160, 64, 48), "px": 0.055},
		{"pos": Vector3(2.2, 0.0, -4.1), "rect": Rect2(272, 224, 64, 48), "px": 0.054},
		{"pos": Vector3(6.2, 0.0, -4.0), "rect": Rect2(272, 160, 64, 48), "px": 0.052},
		{"pos": Vector3(10.2, 0.0, -4.6), "rect": Rect2(272, 224, 64, 48), "px": 0.058},
	]
	for cfg: Dictionary in mountain_configs:
		var mtn := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
		mtn.modulate = Color(0.86, 0.86, 0.9, 1.0)
		mtn.position = cfg["pos"]
		_bg_layer.add_child(mtn)

	# Watermill building + spinning wheel + windmill propeller (Z = -2.35 .. -2.18)
	var mill_house := _create_region_sprite(TEX_HOUSE, Rect2(128, 0, 64, 48), 0.034, true)
	mill_house.name = "MillHouse"
	mill_house.modulate = Color(0.9, 0.88, 0.86, 1.0)
	mill_house.position = Vector3(-3.8, 0.0, -2.35)
	_bg_layer.add_child(mill_house)

	_mill_wheel = Sprite3D.new()
	_mill_wheel.name = "WatermillWheel"
	_mill_wheel.texture = TEX_WATERMILL
	_mill_wheel.hframes = 3
	_mill_wheel.vframes = 1
	_mill_wheel.frame = 0
	_mill_wheel.pixel_size = 0.03
	_mill_wheel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mill_wheel.shaded = true
	_mill_wheel.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_mill_wheel.modulate = Color(0.92, 0.88, 0.85, 1.0)
	_mill_wheel.offset = Vector2(0.0, 18.0)
	_mill_wheel.position = Vector3(-2.72, 0.0, -2.22)
	_bg_layer.add_child(_mill_wheel)

	_mill_blades = Sprite3D.new()
	_mill_blades.name = "MillPropeller"
	_mill_blades.texture = TEX_MILL_BLADES
	_mill_blades.hframes = 4
	_mill_blades.vframes = 1
	_mill_blades.frame = 0
	_mill_blades.pixel_size = 0.028
	_mill_blades.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mill_blades.shaded = true
	_mill_blades.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_mill_blades.modulate = Color(0.92, 0.88, 0.85, 1.0)
	_mill_blades.position = Vector3(-3.8, 1.18, -2.18)
	_bg_layer.add_child(_mill_blades)

	# Village houses (Z = -2.6 .. -2.2)
	var house_configs: Array[Dictionary] = [
		{"pos": Vector3(-1.3, 0.0, -2.35), "rect": Rect2(0, 0, 64, 48), "px": 0.032},
		{"pos": Vector3(2.3, 0.0, -2.45), "rect": Rect2(192, 0, 64, 48), "px": 0.032},
		{"pos": Vector3(4.9, 0.0, -2.55), "rect": Rect2(128, 0, 64, 48), "px": 0.032},
	]
	for cfg: Dictionary in house_configs:
		var house := _create_region_sprite(TEX_HOUSE, cfg["rect"], float(cfg["px"]), true)
		house.modulate = Color(0.9, 0.88, 0.86, 1.0)
		house.position = cfg["pos"]
		_bg_layer.add_child(house)

	# Sakura and green trees across background depth
	var tree_configs: Array[Dictionary] = [
		{"pos": Vector3(-8.4, 0.0, -3.2), "rect": Rect2(48, 288, 48, 48), "px": 0.036},
		{"pos": Vector3(-5.3, 0.0, -2.8), "rect": Rect2(0, 288, 48, 48), "px": 0.034},
		{"pos": Vector3(-2.4, 0.0, -3.1), "rect": Rect2(192, 32, 64, 48), "px": 0.034},
		{"pos": Vector3(0.45, 0.0, -3.15), "rect": Rect2(48, 288, 48, 48), "px": 0.034},
		{"pos": Vector3(0.95, 0.0, -2.1), "rect": Rect2(0, 288, 48, 48), "px": 0.031},
		{"pos": Vector3(3.65, 0.0, -2.9), "rect": Rect2(48, 32, 64, 48), "px": 0.034},
		{"pos": Vector3(6.2, 0.0, -2.3), "rect": Rect2(0, 288, 48, 48), "px": 0.032},
		{"pos": Vector3(8.5, 0.0, -3.0), "rect": Rect2(48, 288, 48, 48), "px": 0.036},
		{"pos": Vector3(-4.8, 0.0, -1.75), "rect": Rect2(48, 288, 48, 48), "px": 0.03},
	]
	for cfg: Dictionary in tree_configs:
		var tree := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
		tree.modulate = Color(0.88, 0.87, 0.87, 1.0)
		tree.position = cfg["pos"]
		_bg_layer.add_child(tree)


func _build_midground_layer() -> void:
	# Central runic altar (Z = 0.0)
	var stone_tex: ImageTexture = _extract_region_texture(TEX_RELIEF, Rect2i(64, 16, 32, 32))
	var pedestal_mat := StandardMaterial3D.new()
	pedestal_mat.albedo_texture = stone_tex
	pedestal_mat.albedo_color = Color(0.86, 0.88, 0.92, 1.0)
	pedestal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pedestal_mat.uv1_scale = Vector3(2.0, 1.0, 2.0)
	pedestal_mat.roughness = 1.0
	pedestal_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var pedestal_mesh := BoxMesh.new()
	pedestal_mesh.size = Vector3(1.1, 0.24, 0.9)
	var pedestal := MeshInstance3D.new()
	pedestal.name = "AltarPedestal"
	pedestal.mesh = pedestal_mesh
	pedestal.position = Vector3(0.0, 0.12, 0.0)
	pedestal.material_override = pedestal_mat
	_mid_layer.add_child(pedestal)

	var monolith := _create_region_sprite(TEX_ELEMENT, Rect2(0, 80, 16, 32), 0.032, true)
	monolith.name = "AltarMonolith"
	monolith.position = Vector3(0.0, 0.24, 0.0)
	_mid_layer.add_child(monolith)

	_altar_rune = Sprite3D.new()
	_altar_rune.name = "AltarGroundRune"
	_altar_rune.texture = TEX_CIRCLE_WHITE
	_altar_rune.hframes = 4
	_altar_rune.vframes = 1
	_altar_rune.frame = 3
	_altar_rune.pixel_size = 0.044
	_altar_rune.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_altar_rune.shaded = false
	_altar_rune.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_altar_rune.alpha_scissor_threshold = 0.1
	_altar_rune.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_altar_rune.position = Vector3(0.0, 0.03, 0.0)
	_altar_rune.modulate = Color(1.0, 0.85, 0.45, 0.78)
	_mid_layer.add_child(_altar_rune)

	_time_wave_ground = Sprite3D.new()
	_time_wave_ground.name = "AltarWarmTimeWave"
	_time_wave_ground.texture = TEX_CIRCLE_ORANGE
	_time_wave_ground.hframes = 4
	_time_wave_ground.vframes = 1
	_time_wave_ground.frame = 2
	_time_wave_ground.pixel_size = 0.038
	_time_wave_ground.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_time_wave_ground.shaded = false
	_time_wave_ground.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_time_wave_ground.alpha_scissor_threshold = 0.08
	_time_wave_ground.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_time_wave_ground.position = Vector3(0.0, 0.025, 0.0)
	_time_wave_ground.modulate = Color(1.0, 0.86, 0.42, 0.6)
	_mid_layer.add_child(_time_wave_ground)

	# 5 Peaceful Villagers standing in Idle, facing altar / conversation partner
	var villager_configs: Array[Dictionary] = [
		{
			"name": "Villager1",
			"tex": TEX_VILLAGER_1,
			"pos": Vector3(-1.45, 0.0, 0.35),
			"col": 3,
			"is_child": false,
			"happy": EMOTE_HEART,
			"alert": EMOTE_ALERT,
			"frozen": EMOTE_BLANK,
			"phase": 0.2,
			"hop_cd": 1.1,
		},
		{
			"name": "Woman",
			"tex": TEX_VILLAGER_2,
			"pos": Vector3(-0.85, 0.0, -0.58),
			"col": 0,
			"is_child": false,
			"happy": EMOTE_SMILE,
			"alert": EMOTE_QUESTION,
			"frozen": EMOTE_STARE,
			"phase": 1.4,
			"hop_cd": 2.1,
		},
		{
			"name": "OldMan",
			"tex": TEX_VILLAGER_3,
			"pos": Vector3(1.62, 0.0, 0.36),
			"col": 2,
			"is_child": false,
			"happy": EMOTE_BLISS,
			"alert": EMOTE_ALERT,
			"frozen": EMOTE_BLANK,
			"phase": 2.5,
			"hop_cd": 2.9,
		},
		{
			"name": "Child",
			"tex": TEX_VILLAGER_4,
			"pos": Vector3(0.84, 0.0, 0.78),
			"col": 2,
			"is_child": true,
			"happy": EMOTE_STAR,
			"alert": EMOTE_QUESTION,
			"frozen": EMOTE_DOTS,
			"phase": 3.2,
			"hop_cd": 0.7,
		},
		{
			"name": "Villager2",
			"tex": TEX_VILLAGER_5,
			"pos": Vector3(2.38, 0.0, -0.55),
			"col": 2,
			"is_child": false,
			"happy": EMOTE_WINK,
			"alert": EMOTE_ALERT,
			"frozen": EMOTE_STARE,
			"phase": 1.9,
			"hop_cd": 1.8,
		},
	]
	for cfg: Dictionary in villager_configs:
		var v_rows: int = 2 if bool(cfg["is_child"]) else 7
		var spr := _create_character_sprite(cfg["tex"] as Texture2D, 4, v_rows, int(cfg["col"]), 0)
		spr.name = String(cfg["name"])
		var v_pos: Vector3 = cfg["pos"]
		spr.position = v_pos
		_mid_layer.add_child(spr)

		var emote := _create_emote_sprite(cfg["happy"] as Texture2D)
		emote.position = Vector3(0.0, 0.72, 0.0)
		spr.add_child(emote)

		_villagers.append({
			"sprite": spr,
			"emote": emote,
			"base_pos": v_pos,
			"col": int(cfg["col"]),
			"walk_col": int(cfg["col"]),
			"walk_anim_time": 0.0,
			"is_child": bool(cfg["is_child"]),
			"is_moving": false,
			"is_alert": false,
			"is_frozen": false,
			"dist_from_altar": Vector2(v_pos.x, v_pos.z).length(),
			"happy_emote": cfg["happy"],
			"alert_emote": cfg["alert"],
			"frozen_emote": cfg["frozen"],
			"phase": float(cfg["phase"]),
			"hop_elapsed": -1.0,
			"hop_cooldown": float(cfg["hop_cd"]),
		})

	# Unarmed Hero on the left hill/path edge
	_hero_sprite = _create_character_sprite(TEX_HERO, 4, 7, 3, 0)
	_hero_sprite.name = "Hero"
	_hero_sprite.position = Vector3(-3.2, 0.0, 1.0)
	_mid_layer.add_child(_hero_sprite)

	_hero_emote = _create_emote_sprite(EMOTE_ALERT)
	_hero_emote.position = Vector3(0.0, 0.72, 0.0)
	_hero_emote.visible = false
	_hero_emote.scale = Vector3.ZERO
	_hero_sprite.add_child(_hero_emote)

	_hero_spark_ring = Sprite3D.new()
	_hero_spark_ring.name = "HeroShiftSparkRing"
	_hero_spark_ring.texture = TEX_CIRCLE_SPARK
	_hero_spark_ring.hframes = 6
	_hero_spark_ring.vframes = 1
	_hero_spark_ring.frame = 3
	_hero_spark_ring.pixel_size = 0.032
	_hero_spark_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero_spark_ring.shaded = false
	_hero_spark_ring.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero_spark_ring.alpha_scissor_threshold = 0.08
	_hero_spark_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_hero_spark_ring.position = Vector3(0.0, 0.04, 0.0)
	_hero_spark_ring.modulate = Color(0.55, 0.96, 1.0, 0.0)
	_hero_spark_ring.visible = false
	_hero_sprite.add_child(_hero_spark_ring)

	# 3 Dark Shamans of Stasis walking in from 3 outer directions
	var shaman_configs: Array[Dictionary] = [
		{
			"name": "ShamanLeft",
			"tex": TEX_SHAMAN_FLANK,
			"start_pos": Vector3(-3.4, 0.0, -1.8),
			"target_pos": Vector3(-1.15, 0.0, 0.25),
			"walk_col": 3,
			"cast_col": 3,
			"tint": Color(0.56, 0.5, 0.72, 1.0),
		},
		{
			"name": "ShamanLeader",
			"tex": TEX_SHAMAN_LEADER,
			"start_pos": Vector3(0.0, 0.0, -3.4),
			"target_pos": Vector3(0.0, 0.0, -0.95),
			"walk_col": 0,
			"cast_col": 0,
			"tint": Color(0.92, 0.88, 0.98, 1.0),
		},
		{
			"name": "ShamanRight",
			"tex": TEX_SHAMAN_FLANK,
			"start_pos": Vector3(3.4, 0.0, -1.8),
			"target_pos": Vector3(1.15, 0.0, 0.25),
			"walk_col": 2,
			"cast_col": 2,
			"tint": Color(0.56, 0.5, 0.72, 1.0),
		},
	]
	for cfg: Dictionary in shaman_configs:
		var c_spr := _create_character_sprite(cfg["tex"] as Texture2D, 4, 7, int(cfg["walk_col"]), 0)
		c_spr.name = String(cfg["name"])
		c_spr.position = cfg["start_pos"]
		c_spr.modulate = cfg["tint"]
		c_spr.modulate.a = 0.0
		c_spr.visible = false
		_mid_layer.add_child(c_spr)

		var smoke := Sprite3D.new()
		smoke.name = String(cfg["name"]) + "Smoke"
		smoke.texture = TEX_SMOKE
		smoke.hframes = 6
		smoke.vframes = 1
		smoke.frame = 0
		smoke.pixel_size = 0.036
		smoke.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		smoke.shaded = false
		smoke.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		smoke.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		smoke.modulate = Color(0.28, 0.22, 0.36, 1.0)
		smoke.position = (cfg["target_pos"] as Vector3) + Vector3(0.0, 0.34, 0.0)
		smoke.visible = false
		_mid_layer.add_child(smoke)

		_shamans.append({
			"sprite": c_spr,
			"smoke": smoke,
			"start_pos": cfg["start_pos"],
			"target_pos": cfg["target_pos"],
			"walk_col": int(cfg["walk_col"]),
			"cast_col": int(cfg["cast_col"]),
			"tint": cfg["tint"],
		})


func _build_foreground_layer() -> void:
	# Foreground fences, bushes & flowers (placed so Plan 2 hero camera stays unobstructed)
	var fence_positions: Array[Vector3] = [
		Vector3(-4.65, 0.0, 2.45),
		Vector3(-2.15, 0.0, 2.65),
		Vector3(2.55, 0.0, 2.65),
		Vector3(3.55, 0.0, 2.65),
	]
	for f_pos: Vector3 in fence_positions:
		var fence := _create_region_sprite(TEX_HOUSE, Rect2(192, 48, 32, 32), 0.032, true)
		fence.position = f_pos
		_fg_layer.add_child(fence)

	var fg_props: Array[Dictionary] = [
		{"pos": Vector3(-5.1, 0.0, 2.7), "rect": Rect2(0, 160, 16, 16), "px": 0.036},
		{"pos": Vector3(-1.45, 0.0, 2.85), "rect": Rect2(0, 176, 16, 16), "px": 0.034},
		{"pos": Vector3(-0.7, 0.0, 3.0), "rect": Rect2(48, 176, 16, 16), "px": 0.034},
		{"pos": Vector3(0.95, 0.0, 3.05), "rect": Rect2(96, 176, 16, 16), "px": 0.034},
		{"pos": Vector3(1.85, 0.0, 2.75), "rect": Rect2(0, 160, 16, 16), "px": 0.036},
		{"pos": Vector3(4.55, 0.0, 2.85), "rect": Rect2(0, 176, 16, 16), "px": 0.034},
	]
	for prop: Dictionary in fg_props:
		var spr := _create_region_sprite(TEX_NATURE, prop["rect"], float(prop["px"]), true)
		spr.position = prop["pos"]
		_fg_layer.add_child(spr)

	# Dark foreground silhouette framing (vignette branches/bushes tucked at outer corners)
	var vignette_configs: Array[Dictionary] = [
		{"pos": Vector3(-7.6, -0.2, 3.8), "rect": Rect2(48, 32, 64, 48), "px": 0.056},
		{"pos": Vector3(-6.8, -0.1, 4.1), "rect": Rect2(0, 160, 16, 16), "px": 0.044},
		{"pos": Vector3(6.2, -0.1, 4.0), "rect": Rect2(0, 160, 16, 16), "px": 0.046},
		{"pos": Vector3(7.1, -0.2, 3.7), "rect": Rect2(48, 32, 64, 48), "px": 0.056},
	]
	for cfg: Dictionary in vignette_configs:
		var sil := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), false)
		sil.modulate = Color(0.14, 0.18, 0.24, 1.0)
		sil.position = cfg["pos"]
		_fg_layer.add_child(sil)

	# Drifting sakura petals (CPUParticles3D for WebGL compatibility and instant speed_scale=0 freeze)
	var petal_tex: ImageTexture = _extract_region_texture(TEX_LEAF_PINK, Rect2i(0, 0, 12, 7))
	var petal_mat := StandardMaterial3D.new()
	petal_mat.albedo_texture = petal_tex
	petal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	petal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	petal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	petal_mat.alpha_scissor_threshold = 0.5
	petal_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES

	var petal_mesh := QuadMesh.new()
	petal_mesh.size = Vector2(0.17, 0.11)
	petal_mesh.material = petal_mat

	_petals = CPUParticles3D.new()
	_petals.name = "SakuraPetals"
	_petals.position = Vector3(0.0, 2.55, 0.7)
	_petals.amount = 48
	_petals.lifetime = 4.6
	_petals.preprocess = 2.0
	_petals.mesh = petal_mesh
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.emission_box_extents = Vector3(6.5, 1.1, 3.2)
	_petals.direction = Vector3(1.0, -0.4, 0.15)
	_petals.spread = 22.0
	_petals.gravity = Vector3(0.16, -0.14, 0.0)
	_petals.initial_velocity_min = 0.65
	_petals.initial_velocity_max = 1.25
	_petals.scale_amount_min = 0.85
	_petals.scale_amount_max = 1.2
	_fg_layer.add_child(_petals)


func _build_ritual_fx() -> void:
	_fx_layer.position = ALTAR_FX_POS

	# Golden Time/SHIFT aura ring behind the Hourglass (visible in Plan 1)
	_time_ring = Sprite3D.new()
	_time_ring.name = "GoldenTimeRing"
	_time_ring.texture = TEX_CIRCLE_ORANGE
	_time_ring.hframes = 4
	_time_ring.vframes = 1
	_time_ring.frame = 2
	_time_ring.pixel_size = 0.056
	_time_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_time_ring.shaded = false
	_time_ring.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_time_ring.no_depth_test = true
	_time_ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_time_ring.modulate = Color(1.0, 0.88, 0.4, 1.0)
	_fx_layer.add_child(_time_ring)

	_hourglass_sprite = Sprite3D.new()
	_hourglass_sprite.name = "GoldenHourglass"
	_hourglass_sprite.texture = TEX_HOURGLASS
	_hourglass_sprite.pixel_size = 0.034
	_hourglass_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hourglass_sprite.shaded = false
	_hourglass_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hourglass_sprite.no_depth_test = true
	_hourglass_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hourglass_sprite.position = Vector3(0.0, 0.05, 0.0)
	_hourglass_sprite.modulate = Color(1.0, 0.94, 0.72, 1.0)
	_fx_layer.add_child(_hourglass_sprite)

	_shift_arrow = Sprite3D.new()
	_shift_arrow.name = "ShiftUpArrow"
	_shift_arrow.texture = TEX_ARROW
	_shift_arrow.pixel_size = 0.02
	_shift_arrow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_shift_arrow.shaded = false
	_shift_arrow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_shift_arrow.no_depth_test = true
	_shift_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shift_arrow.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	_shift_arrow.position = Vector3(0.0, 0.42, 0.0)
	_shift_arrow.modulate = Color(1.0, 0.92, 0.52, 1.0)
	_fx_layer.add_child(_shift_arrow)

	_shift_label = Label3D.new()
	_shift_label.name = "ShiftSymbolLabel"
	_shift_label.text = "SHIFT"
	_shift_label.font = PIXEL_FONT
	_shift_label.font_size = 28
	_shift_label.pixel_size = 0.013
	_shift_label.outline_size = 8
	_shift_label.position = Vector3(0.0, -0.38, 0.0)
	_shift_label.modulate = Color(1.0, 0.92, 0.5, 1.0)
	_shift_label.outline_modulate = Color(0.45, 0.25, 0.05, 1.0)
	_shift_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shift_label.shaded = false
	_shift_label.no_depth_test = true
	_fx_layer.add_child(_shift_label)

	# Compressing dark void sphere during ritual
	_dark_sphere_mat = StandardMaterial3D.new()
	_dark_sphere_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dark_sphere_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dark_sphere_mat.albedo_color = Color(0.08, 0.02, 0.14, 0.0)

	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.7
	sphere_mesh.height = 1.4
	_dark_sphere = MeshInstance3D.new()
	_dark_sphere.name = "RitualDarkSphere"
	_dark_sphere.mesh = sphere_mesh
	_dark_sphere.material_override = _dark_sphere_mat
	_dark_sphere.scale = Vector3.ONE * 1.45
	_dark_sphere.visible = false
	_fx_layer.add_child(_dark_sphere)

	# 3 Crimson-black stasis beams connecting shamans -> altar Hourglass
	_ritual_beam_mat = StandardMaterial3D.new()
	_ritual_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ritual_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ritual_beam_mat.albedo_color = Color(0.48, 0.04, 0.24, 0.92)

	for i: int in range(3):
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.032
		cyl.bottom_radius = 0.055
		cyl.height = 1.0
		var beam := MeshInstance3D.new()
		beam.name = "RitualBeam_%d" % i
		beam.mesh = cyl
		beam.material_override = _ritual_beam_mat
		beam.visible = false
		add_child(beam)
		_ritual_beams.append(beam)

	# Stark empty [ ] cage after Hourglass/SHIFT shatter
	_bracket_label = Label3D.new()
	_bracket_label.name = "BracketSealLabel"
	_bracket_label.text = "[ ]"
	_bracket_label.font = PIXEL_FONT
	_bracket_label.font_size = 44
	_bracket_label.pixel_size = 0.016
	_bracket_label.outline_size = 10
	_bracket_label.modulate = Color(0.04, 0.02, 0.06, 1.0)
	_bracket_label.outline_modulate = Color(0.88, 0.22, 0.52, 1.0)
	_bracket_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bracket_label.shaded = false
	_bracket_label.no_depth_test = true
	_bracket_label.visible = false
	_fx_layer.add_child(_bracket_label)

	# Expanding grey-violet stasis shockwave torus across the 3D square
	_stasis_wave_mat = StandardMaterial3D.new()
	_stasis_wave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stasis_wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stasis_wave_mat.albedo_color = Color(0.58, 0.48, 0.78, 0.85)

	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 36
	torus.ring_segments = 12
	_stasis_wave = MeshInstance3D.new()
	_stasis_wave.name = "StasisShockwave"
	_stasis_wave.mesh = torus
	_stasis_wave.material_override = _stasis_wave_mat
	_stasis_wave.position = Vector3(0.0, 0.28, 0.0)
	_stasis_wave.scale = Vector3(0.25, 0.35, 0.25)
	_stasis_wave.visible = false
	add_child(_stasis_wave)


func _reset_initial_state() -> void:
	_cam_pos = CAM_START_POS
	_cam_target = CAM_START_TARGET
	_cam_fov = 42.0
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	_camera.look_at(_cam_target, Vector3.UP)

	_top_bar.offset_top = -28.0
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 270.0
	_bottom_bar.offset_bottom = 298.0
	_skip_hint.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	_mill_frozen = false
	_mill_clang_played = false
	_petals_frozen = false
	_world_stasis = false
	_time_symbol_alive = true
	if _petals != null:
		_petals.speed_scale = 1.0

	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.background_color = Color(0.58, 0.78, 0.95, 1.0)
		env.ambient_light_color = Color(0.55, 0.6, 0.72, 1.0)
		env.ambient_light_energy = 0.55
		env.fog_light_color = Color(0.68, 0.8, 0.92, 1.0)
		env.fog_density = 0.015

	_sun_light.light_color = Color(1.0, 0.94, 0.84, 1.0)
	_sun_light.light_energy = 0.85
	_altar_spot.light_energy = 0.0


func _run_cutscene_timeline() -> void:
	AudioManager.play_cutscene_music("intro_peaceful", 0.8)

	# Cinema bars slide in smoothly
	_bars_tween = create_tween().set_parallel(true)
	_bars_tween.tween_property(_top_bar, "offset_top", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_top_bar, "offset_bottom", 28.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_top", 242.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_bottom", 270.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_skip_hint, "modulate:a", 0.65, 1.0).set_delay(0.4)

	_timeline_tween = create_tween()

	# =========================================================================
	# PLAN 1 (0.0 – 6.5s): "Живой ритм времени" (High arc descent to square)
	# =========================================================================
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(1.8, 3.6, 6.4), 6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(0.0, 0.95, 0.0), 6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 40.0, 6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# =========================================================================
	# PLAN 2 (6.5 – 12.0s): "Вторжение Шаманов Статики" (Hero OTS push-in)
	# =========================================================================
	_timeline_tween.chain().tween_callback(_begin_phase_2_cultists)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-2.4, 2.25, 4.15), 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(0.0, 0.95, -0.15), 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 38.0, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(_sun_light, "light_energy", 0.25, 4.4)
	_timeline_tween.tween_property(_sun_light, "light_color", Color(0.48, 0.38, 0.68, 1.0), 4.4)
	_timeline_tween.tween_property(_altar_spot, "light_energy", 4.2, 4.0).set_delay(0.7)
	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		_timeline_tween.tween_property(env, "background_color", Color(0.14, 0.09, 0.24, 1.0), 4.4)
		_timeline_tween.tween_property(env, "ambient_light_color", Color(0.42, 0.32, 0.56, 1.0), 4.4)
		_timeline_tween.tween_property(env, "ambient_light_energy", 0.35, 4.4)
		_timeline_tween.tween_property(env, "fog_light_color", Color(0.22, 0.14, 0.34, 1.0), 4.4)
		_timeline_tween.tween_property(env, "fog_density", 0.032, 4.4)

	# =========================================================================
	# PLAN 3 (12.0 – 18.5s): "Ритуал Заморозки Времени" (Close-up + Shockwave)
	# =========================================================================
	_timeline_tween.chain().tween_callback(_begin_phase_3_ritual)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(0.95, 2.15, 3.65), 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(0.0, 1.2, -0.1), 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 26.0, 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# Climax at 15.5s: shatter + shockwave pull-back
	_timeline_tween.chain().tween_interval(0.1)
	_timeline_tween.tween_callback(_trigger_shift_shatter)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(1.6, 3.4, 6.2), 2.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-0.3, 0.8, -0.25), 2.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 38.0, 2.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_callback(_seal_bracket_into_scroll).set_delay(1.35)

	# =========================================================================
	# PLAN 4 (18.5 – 24.0s): "Последняя Искра и Переход в 2D" (Hero + Top-Down)
	# =========================================================================
	_timeline_tween.chain().tween_interval(0.25)
	_timeline_tween.tween_callback(_begin_phase_4_aftermath)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-2.5, 2.75, 4.35), 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-3.2, 0.45, 1.0), 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 36.0, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_trigger_hero_spark).set_delay(1.65)

	_timeline_tween.chain().tween_interval(0.6)
	_timeline_tween.tween_callback(_begin_topdown_transition)
	_timeline_tween.set_parallel(true)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-3.2, 7.6, 1.04), 2.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-3.2, 0.0, 1.0), 2.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_timeline_tween.tween_property(self, "_cam_fov", 38.0, 2.55)
	_timeline_tween.tween_property(_fade_rect, "color:a", 1.0, 1.2).set_delay(1.35)
	_timeline_tween.chain().tween_callback(_finish_cutscene)


func _begin_phase_2_cultists() -> void:
	# Cut camera to low diagonal over-the-shoulder angle behind Hero
	_cam_pos = Vector3(-4.4, 1.85, 3.35)
	_cam_target = Vector3(0.2, 0.85, -0.35)
	_cam_fov = 40.0

	AudioManager.play_cutscene_music("intro_ominous", 0.9)
	AudioManager.play_sfx("cultist_step", 0.85, -2.0)

	# 3 shamans actually walk onto the square and stop in Idle
	for idx: int in range(_shamans.size()):
		var entry: Dictionary = _shamans[idx]
		var spr: Sprite3D = entry["sprite"] as Sprite3D
		var target_pos: Vector3 = entry["target_pos"]
		var walk_col: int = int(entry["walk_col"])
		var cast_col: int = int(entry["cast_col"])
		var tint: Color = entry["tint"]
		spr.visible = true
		spr.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		spr.frame_coords = Vector2i(walk_col, 0)
		_animate_shaman_walk(spr, target_pos, walk_col, cast_col, idx * 0.22)

	# Villagers react with !/? alert emotes and step back once with Walk -> Idle
	for idx: int in range(_villagers.size()):
		var entry: Dictionary = _villagers[idx]
		entry["is_alert"] = true
		var emote: Sprite3D = entry["emote"] as Sprite3D
		if emote != null:
			emote.texture = entry["alert_emote"] as Texture2D

		var base_pos: Vector3 = entry["base_pos"]
		var dir_out: Vector3 = Vector3(base_pos.x, 0.0, base_pos.z).normalized()
		var new_pos: Vector3 = base_pos + dir_out * 0.45
		entry["base_pos"] = new_pos
		entry["dist_from_altar"] = Vector2(new_pos.x, new_pos.z).length()
		entry["walk_col"] = _dir_to_col(dir_out)
		_animate_villager_retreat(entry, new_pos, 0.6 + idx * 0.08)


func _animate_shaman_walk(spr: Sprite3D, target_pos: Vector3, walk_col: int, cast_col: int, delay_sec: float) -> void:
	var move_tw: Tween = _make_aux_tween(true)
	move_tw.tween_property(spr, "modulate:a", 1.0, 0.6).set_delay(delay_sec)
	move_tw.tween_property(spr, "position", target_pos, 3.6).set_delay(delay_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	move_tw.tween_method(
		func(step_val: float) -> void:
			if is_instance_valid(spr):
				spr.frame_coords = Vector2i(walk_col, int(floor(step_val)) % 4),
		0.0,
		20.0,
		3.6
	).set_delay(delay_sec)
	move_tw.chain().tween_callback(func() -> void:
		if is_instance_valid(spr):
			spr.frame_coords = Vector2i(cast_col, 0)
	)


func _animate_villager_retreat(entry: Dictionary, new_pos: Vector3, delay_sec: float) -> void:
	var spr: Sprite3D = entry["sprite"] as Sprite3D
	var tw: Tween = _make_aux_tween()
	tw.tween_interval(delay_sec)
	tw.tween_callback(func() -> void:
		if not bool(entry["is_frozen"]):
			entry["is_moving"] = true
	)
	tw.tween_property(spr, "position", new_pos, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		entry["is_moving"] = false
		if is_instance_valid(spr):
			spr.frame_coords = Vector2i(int(entry["col"]), 0)
	)


func _begin_phase_3_ritual() -> void:
	AudioManager.play_sfx("ritual_drone", 0.72, -1.0)

	# Shamans extend hands and fire 3 crimson-black beams into the Hourglass
	for idx: int in range(_shamans.size()):
		var entry: Dictionary = _shamans[idx]
		var spr: Sprite3D = entry["sprite"] as Sprite3D
		var cast_col: int = int(entry["cast_col"])
		spr.position = entry["target_pos"] as Vector3
		spr.visible = true
		spr.modulate.a = 1.0
		spr.frame_coords = Vector2i(cast_col, 4)
		var beam: MeshInstance3D = _ritual_beams[idx]
		beam.visible = true
		var start_pt: Vector3 = spr.global_position + Vector3(0.0, 0.46, 0.0)
		_orient_beam(beam, start_pt, ALTAR_FX_POS)
		beam.scale.x = 0.05
		beam.scale.z = 0.05

	_dark_sphere.visible = true
	_dark_sphere.scale = Vector3.ONE * 1.55
	_dark_sphere_mat.albedo_color = Color(0.06, 0.01, 0.12, 0.0)
	_ritual_beam_mat.albedo_color = Color(0.48, 0.04, 0.24, 0.92)

	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	_fx_tween = create_tween().set_parallel(true)
	for beam: MeshInstance3D in _ritual_beams:
		_fx_tween.tween_property(beam, "scale:x", 1.25, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fx_tween.tween_property(beam, "scale:z", 1.25, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_property(_dark_sphere, "scale", Vector3.ONE * 0.42, 3.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_fx_tween.tween_property(_dark_sphere_mat, "albedo_color:a", 0.88, 2.7)

	# Raise both arms skyward right before climax
	_fx_tween.chain().tween_callback(func() -> void:
		for entry: Dictionary in _shamans:
			var spr: Sprite3D = entry["sprite"] as Sprite3D
			spr.frame_coords = Vector2i(1, 6)
	)


func _trigger_shift_shatter() -> void:
	AudioManager.play_sfx("ritual_shatter", 1.0, 2.0)
	_shake_trauma = 0.65

	# Golden Time/SHIFT symbol & beams vanish into stark empty [ ]
	_time_symbol_alive = false
	_world_stasis = true
	_hourglass_sprite.visible = false
	_shift_label.visible = false
	_shift_arrow.visible = false
	_time_ring.visible = false
	_time_wave_ground.visible = false
	_dark_sphere.visible = false
	for beam: MeshInstance3D in _ritual_beams:
		beam.visible = false
	if _altar_rune != null:
		_altar_rune.modulate = Color(0.45, 0.42, 0.52, 0.5)

	_bracket_label.visible = true
	_bracket_label.position = Vector3.ZERO
	_bracket_label.scale = Vector3.ONE * 1.9
	var snap_tw: Tween = _make_aux_tween()
	snap_tw.tween_property(_bracket_label, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Expand visible grey-violet stasis shockwave across the square
	_stasis_wave.visible = true
	_stasis_wave.scale = Vector3(0.25, 0.35, 0.25)
	_stasis_wave_mat.albedo_color = Color(0.58, 0.48, 0.78, 0.88)

	var wave_tw: Tween = _make_aux_tween(true)
	wave_tw.tween_method(_on_stasis_wave_radius, 0.25, 11.5, 2.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wave_tw.tween_property(_stasis_wave_mat, "albedo_color:a", 0.0, 0.75).set_delay(1.3)
	wave_tw.chain().tween_callback(func() -> void:
		_stasis_wave.visible = false
	)


func _on_stasis_wave_radius(radius: float) -> void:
	if is_instance_valid(_stasis_wave):
		_stasis_wave.scale = Vector3(radius, 0.35, radius)

	for entry: Dictionary in _villagers:
		if not bool(entry["is_frozen"]) and radius >= float(entry["dist_from_altar"]):
			_freeze_villager(entry)

	if not _petals_frozen and radius >= 2.2:
		_petals_frozen = true
		if _petals != null:
			_petals.speed_scale = 0.0

	if not _mill_frozen and radius >= 4.2:
		_mill_frozen = true
		if _mill_blades != null:
			var base_rot: float = _mill_blades.rotation.z
			var shudder: Tween = _make_aux_tween()
			shudder.tween_property(_mill_blades, "rotation:z", base_rot + 0.06, 0.05)
			shudder.tween_property(_mill_blades, "rotation:z", base_rot, 0.09)
		if not _mill_clang_played:
			_mill_clang_played = true
			AudioManager.play_sfx("mill_clang", 0.65, 1.0)


func _freeze_villager(entry: Dictionary) -> void:
	entry["is_frozen"] = true
	entry["is_moving"] = false
	var spr: Sprite3D = entry["sprite"] as Sprite3D
	var emote: Sprite3D = entry["emote"] as Sprite3D
	var base_pos: Vector3 = entry["base_pos"]
	if is_instance_valid(spr):
		spr.scale = Vector3.ONE
		spr.position = base_pos
		spr.frame_coords = Vector2i(int(entry["col"]), 0)
	if is_instance_valid(emote):
		emote.texture = entry["frozen_emote"] as Texture2D
		emote.modulate = Color(0.86, 0.88, 0.96, 0.92)
		emote.position.y = 0.72


func _seal_bracket_into_scroll() -> void:
	AudioManager.play_sfx("phase_switch", 0.8, 1.0)
	var leader: Sprite3D = (_shamans[1]["sprite"] as Sprite3D)
	var seal_target: Vector3 = _fx_layer.to_local(leader.global_position + Vector3(0.0, 0.42, 0.0))

	var seal_tw: Tween = _make_aux_tween(true)
	seal_tw.tween_property(_bracket_label, "position", seal_target, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	seal_tw.tween_property(_bracket_label, "scale", Vector3.ONE * 0.12, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	seal_tw.chain().tween_callback(func() -> void:
		_bracket_label.visible = false
	)


func _begin_phase_4_aftermath() -> void:
	# Ensure every entity is frozen if skipped/called directly
	_on_stasis_wave_radius(12.0)

	AudioManager.stop_music(1.1)
	AudioManager.play_sfx("smoke_poof", 0.95, 0.0)

	for entry: Dictionary in _shamans:
		var spr: Sprite3D = entry["sprite"] as Sprite3D
		var smoke: Sprite3D = entry["smoke"] as Sprite3D
		spr.visible = false
		_play_smoke_puff(smoke)

	# Cold, bright, motionless "eternal noon" without white blowout
	var noon_tw: Tween = _make_aux_tween(true)
	noon_tw.tween_property(_altar_spot, "light_energy", 0.0, 0.5)
	noon_tw.tween_property(_sun_light, "light_energy", 0.92, 0.9)
	noon_tw.tween_property(_sun_light, "light_color", Color(0.86, 0.92, 1.0, 1.0), 0.9)
	if _world_env.environment != null:
		var env: Environment = _world_env.environment
		noon_tw.tween_property(env, "background_color", Color(0.72, 0.78, 0.86, 1.0), 0.9)
		noon_tw.tween_property(env, "ambient_light_color", Color(0.68, 0.74, 0.84, 1.0), 0.9)
		noon_tw.tween_property(env, "ambient_light_energy", 0.58, 0.9)
		noon_tw.tween_property(env, "fog_light_color", Color(0.76, 0.81, 0.88, 1.0), 0.9)
		noon_tw.tween_property(env, "fog_density", 0.018, 0.9)


func _play_smoke_puff(smoke: Sprite3D) -> void:
	smoke.visible = true
	smoke.frame = 0
	var smk_tw: Tween = _make_aux_tween()
	smk_tw.tween_method(
		func(f_val: float) -> void:
			if is_instance_valid(smoke):
				smoke.frame = clampi(int(floor(f_val)), 0, 5),
		0.0,
		5.9,
		0.5
	)
	smk_tw.tween_callback(func() -> void:
		if is_instance_valid(smoke):
			smoke.visible = false
	)


func _trigger_hero_spark() -> void:
	AudioManager.play_sfx("spark_chime", 1.15, 1.0)
	_hero_emote.visible = true
	_hero_emote.scale = Vector3.ZERO
	_hero_spark_ring.visible = true
	_hero_spark_ring.scale = Vector3.ONE * 0.2
	_hero_spark_ring.modulate = Color(0.55, 0.96, 1.0, 0.95)

	var spark_tw: Tween = _make_aux_tween(true)
	spark_tw.tween_property(_hero_emote, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spark_tw.tween_property(_hero_spark_ring, "scale", Vector3.ONE * 2.1, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spark_tw.tween_property(_hero_spark_ring, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _begin_topdown_transition() -> void:
	AudioManager.stop_music(0.6)


func _skip_cutscene() -> void:
	if _is_skipping or _is_finished:
		return
	_is_skipping = true
	_kill_active_tweens()
	AudioManager.stop_music(0.35)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(_finish_cutscene)


func _finish_cutscene() -> void:
	if _is_finished:
		return
	_is_finished = true
	_kill_active_tweens()
	AudioManager.stop_music(0.2)
	cutscene_finished.emit()
	if not SceneFlow._is_cutscene_playing:
		SceneFlow.load_act(0)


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


func _orient_beam(beam: MeshInstance3D, start_pos: Vector3, end_pos: Vector3) -> void:
	var diff: Vector3 = end_pos - start_pos
	var len_val: float = maxf(0.01, diff.length())
	var y_axis: Vector3 = diff / len_val
	var ref: Vector3 = Vector3.FORWARD if absf(y_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_axis: Vector3 = ref.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	beam.global_transform = Transform3D(Basis(x_axis, y_axis, z_axis), (start_pos + end_pos) * 0.5)
	beam.scale = Vector3(1.0, len_val, 1.0)


func _dir_to_col(dir: Vector3) -> int:
	if absf(dir.x) > absf(dir.z):
		return 3 if dir.x > 0.0 else 2
	return 0 if dir.z > 0.0 else 1


func _extract_region_texture(atlas_tex: Texture2D, region: Rect2i) -> ImageTexture:
	var full_img: Image = atlas_tex.get_image()
	var sub_img: Image = full_img.get_region(region)
	return ImageTexture.create_from_image(sub_img)


func _create_region_sprite(tex: Texture2D, region: Rect2, px_size: float, shaded_flag: bool) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.region_enabled = true
	spr.region_rect = region
	spr.pixel_size = px_size
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = shaded_flag
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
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


func _create_emote_sprite(tex: Texture2D) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.pixel_size = 0.024
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = false
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return spr

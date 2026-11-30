extends Node3D
## 2.5D HD-2D Cutscene (Act 1 -> Act 2): "За кулисами идиллии" (~19.5s).
## Strict Z-separation (Z > +1.0 empty), extracted pixel floor tiles,
## continuous walking without teleports, and parabolic jumps over the hatch curb.

signal cutscene_finished

const TEX_FIELD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetField.png")
const TEX_INTERIOR_FLOOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Interior/TilesetInteriorFloor.png")
const TEX_NATURE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetNature.png")
const TEX_HOUSE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const TEX_PIPES: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Pipes.png")
const TEX_ABANDONED: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetVillageAbandoned.png")
const TEX_RELIEF: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetRelief.png")

const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_NINJA_DARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")
const TEX_SORCERER_BLACK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SorcererBlack/SpriteSheet.png")

const EMOTE_ALERT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")
const EMOTE_ANGRY: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote16.png")

const TEX_MAGIC_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png")
const TEX_BAMBOO: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Bamboo.png")
const TEX_PARTICLE_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Spark.png")

const SPRITE_PIXEL_SIZE: float = 0.044
const HATCH_POS := Vector3(5.5, 0.0, 0.0)
const HATCH_PIT_TARGET := Vector3(5.5, -0.7, 0.0)
const NINJA_PIT_TARGET := Vector3(5.5, -0.8, 0.0)
const WALK_FPS: float = 8.0

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _hatch_glow_omni: OmniLight3D = $HatchGlowOmni
@onready var _shift_flash_light: OmniLight3D = $ShiftFlashLight
@onready var _camera: Camera3D = $MainCamera

@onready var _ground_layer: Node3D = $Ground
@onready var _bg_layer: Node3D = $BackgroundLayer
@onready var _mid_layer: Node3D = $MidgroundLayer
@onready var _fx_layer: Node3D = $FxLayer

@onready var _top_bar: ColorRect = $CinematicUI/TopBar
@onready var _bottom_bar: ColorRect = $CinematicUI/BottomBar
@onready var _skip_hint: Label = $CinematicUI/BottomBar/SkipHint
@onready var _fade_rect: ColorRect = $CinematicUI/FadeRect

var _cam_pos: Vector3 = Vector3(-4.2, 3.4, 6.0)
var _cam_fov: float = 38.0
var _shake_trauma: float = 0.0
var _anim_time: float = 0.0
var _debris_smoke_timer: float = 0.0
var _hatch_spark_timer: float = 0.0

var _hero_state: Dictionary = {}
var _shaman1_state: Dictionary = {}
var _shaman2_state: Dictionary = {}
var _characters: Array[Dictionary] = []

var _hero_emote: Sprite3D
var _shaman2_emote: Sprite3D
var _shift_spark_fx: Sprite3D
var _hatch_light_col: MeshInstance3D

var _spark_frames: Array[ImageTexture] = []
var _bamboo_shards: Array[ImageTexture] = []

var _timeline_tween: Tween
var _bars_tween: Tween
var _fade_tween: Tween
var _aux_tweens: Array[Tween] = []

var _is_finished: bool = false
var _is_skipping: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_skip_hint.text = GameState.t("cutscene_skip")
	GameState.language_changed.connect(_on_language_changed)

	_prepare_extracted_textures()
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
	_update_characters(delta)
	_update_ambient_fx(delta)


func extract_tile_texture(sheet: Texture2D, region: Rect2i) -> ImageTexture:
	var full_img: Image = sheet.get_image()
	var sub_img: Image = full_img.get_region(region)
	return ImageTexture.create_from_image(sub_img)


func _prepare_extracted_textures() -> void:
	var bamboo_img: Image = TEX_BAMBOO.get_image()
	var b_h: int = bamboo_img.get_height()
	var b_w: int = bamboo_img.get_width()
	for i: int in range(4):
		var rx: int = i * b_h
		if rx + b_h <= b_w:
			_bamboo_shards.append(extract_tile_texture(TEX_BAMBOO, Rect2i(rx, 0, b_h, b_h)))
		else:
			_bamboo_shards.append(extract_tile_texture(TEX_BAMBOO, Rect2i(0, 0, mini(b_w, b_h), mini(b_w, b_h))))

	var sp_img: Image = TEX_PARTICLE_SPARK.get_image()
	var sp_h: int = sp_img.get_height()
	var sp_w: int = sp_img.get_width()
	var count: int = maxi(1, sp_w / maxi(1, sp_h))
	for i: int in range(count):
		_spark_frames.append(extract_tile_texture(TEX_PARTICLE_SPARK, Rect2i(i * sp_h, 0, sp_h, sp_h)))


func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.55)
	var shake_mag: float = _shake_trauma * _shake_trauma * 0.18
	var offset := Vector3(
		randf_range(-1.0, 1.0) * shake_mag,
		randf_range(-1.0, 1.0) * shake_mag,
		0.0
	)
	_camera.position = _cam_pos + offset
	_camera.rotation_degrees = Vector3(-27.0, 0.0, 0.0)
	_camera.fov = _cam_fov


func _update_characters(delta: float) -> void:
	for st: Dictionary in _characters:
		var spr: Sprite3D = st["sprite"] as Sprite3D
		if spr == null or not is_instance_valid(spr):
			continue
		var facing_col: int = int(st["facing_col"])
		var is_jumping: bool = bool(st["is_jumping"])
		var is_moving: bool = bool(st["is_moving"])

		if is_jumping:
			spr.frame_coords = Vector2i(facing_col, 1)
		elif is_moving:
			var walk_phase: float = float(st["walk_phase"]) + delta * WALK_FPS
			st["walk_phase"] = walk_phase
			var row_idx: int = int(walk_phase) % 4
			spr.frame_coords = Vector2i(facing_col, row_idx)
		else:
			st["walk_phase"] = 0.0
			spr.frame_coords = Vector2i(facing_col, 0)


func _update_ambient_fx(delta: float) -> void:
	if _hatch_light_col != null:
		var pulse: float = 0.14 + sin(_anim_time * 3.1) * 0.025
		var mat := _hatch_light_col.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.7, 0.25, 0.95, pulse)

	_debris_smoke_timer += delta
	if _debris_smoke_timer >= 0.42:
		_debris_smoke_timer = 0.0
		_spawn_thin_smoke_puff(Vector3(-5.2, 0.22, -0.5))

	_hatch_spark_timer += delta
	if _hatch_spark_timer >= 0.26:
		_hatch_spark_timer = 0.0
		_spawn_hatch_spark()


func _spawn_thin_smoke_puff(origin: Vector3) -> void:
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 8
	sm.rings = 4
	sphere.mesh = sm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.85, 0.90, 0.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sphere.material_override = mat
	sphere.position = origin + Vector3(randf_range(-0.22, 0.22), 0.0, randf_range(-0.14, 0.14))
	sphere.scale = Vector3.ONE * 0.65
	_fx_layer.add_child(sphere)

	var tw: Tween = _make_aux_tween(true)
	tw.tween_property(sphere, "position", sphere.position + Vector3(randf_range(-0.08, 0.10), 0.68, 0.0), 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sphere, "scale", Vector3.ONE * 1.4, 1.15)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.85).set_delay(0.30)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if is_instance_valid(sphere):
			sphere.queue_free()
	)


func _spawn_hatch_spark() -> void:
	if _spark_frames.is_empty():
		return
	var spark := Sprite3D.new()
	spark.texture = _spark_frames[randi() % _spark_frames.size()]
	spark.pixel_size = 0.032
	spark.scale = Vector3.ONE * 0.06 * 6.0
	spark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spark.shaded = false
	spark.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	spark.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spark.modulate = Color(0.88, 0.52, 1.0, 0.92)
	spark.position = HATCH_POS + Vector3(randf_range(-0.48, 0.48), 0.12, randf_range(-0.48, 0.48))
	_fx_layer.add_child(spark)

	var tw: Tween = _make_aux_tween(true)
	tw.tween_property(spark, "position:y", randf_range(1.6, 2.7), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(spark, "position:x", spark.position.x + randf_range(-0.16, 0.16), 1.2)
	tw.tween_property(spark, "modulate:a", 0.0, 0.60).set_delay(0.60)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if is_instance_valid(spark):
			spark.queue_free()
	)


func _build_diorama() -> void:
	_build_ground_split()
	_build_background_zone()
	_build_midground_action_zone()
	_build_characters_and_fx()


func _build_ground_split() -> void:
	# 1. Left zone: Village Grass (X = -8.0 .. 0.0, size 8.0 x 12.0 centered at (-4.0, 0.0, 0.0))
	var grass_tile: ImageTexture = extract_tile_texture(TEX_FIELD, Rect2i(16, 112, 16, 16))
	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(8.0, 12.0)
	var grass_node := MeshInstance3D.new()
	grass_node.name = "VillageGrassGround"
	grass_node.mesh = grass_mesh
	grass_node.position = Vector3(-4.0, 0.0, 0.0)
	grass_node.material_override = _make_pixel_material(grass_tile, Color(1.0, 1.0, 1.0, 1.0), Vector3(8.0, 12.0, 1.0))
	_ground_layer.add_child(grass_node)

	# Soft footpath strip running right toward X = 0.0 at Z = 0.1
	var path_tile: ImageTexture = extract_tile_texture(TEX_FIELD, Rect2i(18, 18, 12, 12))
	var path_mesh := PlaneMesh.new()
	path_mesh.size = Vector2(8.0, 1.6)
	var path_node := MeshInstance3D.new()
	path_node.name = "VillagePathStrip"
	path_node.mesh = path_mesh
	path_node.position = Vector3(-4.0, 0.008, 0.1)
	path_node.material_override = _make_pixel_material(path_tile, Color(0.98, 0.94, 0.88, 1.0), Vector3(8.0, 1.6, 1.0))
	_ground_layer.add_child(path_node)

	# 2. Right zone: Catacombs Stone Floor (X = 0.0 .. +10.0, size 10.0 x 12.0 centered at (5.0, 0.0, 0.0))
	# Extracted tile 12:13 from TilesetInteriorFloor.png: high-contrast dark cobblestone masonry
	var stone_tile: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(192, 208, 16, 16))
	var stone_mesh := PlaneMesh.new()
	stone_mesh.size = Vector2(10.0, 12.0)
	var stone_node := MeshInstance3D.new()
	stone_node.name = "CatacombsStoneGround"
	stone_node.mesh = stone_mesh
	stone_node.position = Vector3(5.0, 0.0, 0.0)
	stone_node.material_override = _make_pixel_material(stone_tile, Color(0.95, 0.94, 1.0, 1.0), Vector3(10.0, 12.0, 1.0))
	_ground_layer.add_child(stone_node)

	# 3. Cracked stone seam threshold strips along X = 0.0 (back/midground side, low profile)
	var border_tile: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(176, 160, 16, 16))
	var border_mat: StandardMaterial3D = _make_pixel_material(border_tile, Color(0.68, 0.65, 0.78, 1.0), Vector3(1.0, 3.0, 1.0))
	for i: int in range(3):
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.04, 1.1)
		slab.mesh = bm
		slab.material_override = border_mat
		slab.position = Vector3(0.0, 0.015, -1.85 + float(i) * 0.42)
		slab.rotation_degrees = Vector3(0.0, randf_range(-8.0, 8.0), 0.0)
		_ground_layer.add_child(slab)


func _build_background_zone() -> void:
	# Strictly Z <= -2.0 so camera corridor stays 100% clear.
	var brick_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var wall_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.95, 0.88, 0.78, 1.0), Vector3(3.0, 1.8, 1.0))
	var roof_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.86, 0.42, 0.30, 1.0), Vector3(3.0, 1.5, 1.0))
	var wood_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.48, 0.30, 0.18, 1.0), Vector3(1.0, 2.0, 1.0))

	# Pastel Village House at X = -1.5, Z = -2.3 (ends neatly near X = 0.0 seam)
	var house_root := Node3D.new()
	house_root.name = "PastelVillageHouse"
	house_root.position = Vector3(-1.5, 0.0, -2.3)
	_bg_layer.add_child(house_root)

	var body := MeshInstance3D.new()
	var body_box := BoxMesh.new()
	body_box.size = Vector3(2.8, 1.35, 1.1)
	body.mesh = body_box
	body.position = Vector3(0.0, 0.675, 0.0)
	body.material_override = wall_mat
	house_root.add_child(body)

	var roof := MeshInstance3D.new()
	var roof_prism := PrismMesh.new()
	roof_prism.size = Vector3(1.4, 0.85, 3.05)
	roof.mesh = roof_prism
	roof.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	roof.position = Vector3(0.0, 1.77, 0.0)
	roof.material_override = roof_mat
	house_root.add_child(roof)

	var house_facade_detail: Sprite3D = _create_region_sprite(TEX_HOUSE, Rect2(0, 0, 64, 48), 0.044, true)
	house_facade_detail.position = Vector3(0.0, 0.0, 0.58)
	house_root.add_child(house_facade_detail)

	# Stage-set seam along X = 0.0 (Z = -2.5 .. -1.2): wooden struts & pipes behind the pastel house
	for s_idx: int in range(3):
		var z_off: float = -2.4 + float(s_idx) * 0.45
		var strut := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.11, 1.65, 0.11)
		strut.mesh = sm
		strut.material_override = wood_mat
		strut.position = Vector3(0.08 + float(s_idx) * 0.14, 0.72, z_off)
		strut.rotation_degrees = Vector3(0.0, 0.0, -22.0)
		_bg_layer.add_child(strut)

	var seam_pipe_v: Sprite3D = _create_region_sprite(TEX_PIPES, Rect2(80, 0, 16, 48), 0.045, true)
	seam_pipe_v.position = Vector3(0.25, 0.0, -1.65)
	_bg_layer.add_child(seam_pipe_v)

	var seam_pipe_h: Sprite3D = _create_region_sprite(TEX_PIPES, Rect2(96, 0, 48, 16), 0.042, true)
	seam_pipe_h.position = Vector3(0.95, 0.85, -1.95)
	_bg_layer.add_child(seam_pipe_h)

	# Trees on Left Zone (X = -6.5, -4.0, Z = -2.8)
	var tree_specs: Array[Dictionary] = [
		{"pos": Vector3(-6.5, 0.0, -2.8), "region": Rect2(0, 0, 32, 32), "px": 0.056},
		{"pos": Vector3(-4.0, 0.0, -2.8), "region": Rect2(32, 0, 32, 32), "px": 0.054},
		{"pos": Vector3(-7.6, 0.0, -3.5), "region": Rect2(224, 0, 32, 32), "px": 0.058},
	]
	for t: Dictionary in tree_specs:
		var tree_spr: Sprite3D = _create_region_sprite(TEX_NATURE, t["region"], float(t["px"]), true)
		tree_spr.position = t["pos"]
		_bg_layer.add_child(tree_spr)

	# Dungeon Ruins & Pipes on Right Zone (X = +2.5, +7.5, Z = -2.6)
	var ruin1: Sprite3D = _create_region_sprite(TEX_ABANDONED, Rect2(0, 0, 64, 48), 0.046, true)
	ruin1.modulate = Color(0.76, 0.72, 0.88, 1.0)
	ruin1.position = Vector3(2.5, 0.0, -2.6)
	_bg_layer.add_child(ruin1)

	var ruin2: Sprite3D = _create_region_sprite(TEX_ABANDONED, Rect2(32, 48, 32, 48), 0.046, true)
	ruin2.modulate = Color(0.70, 0.66, 0.84, 1.0)
	ruin2.position = Vector3(7.5, 0.0, -2.6)
	_bg_layer.add_child(ruin2)

	var pipe_right: Sprite3D = _create_region_sprite(TEX_PIPES, Rect2(80, 0, 16, 48), 0.048, true)
	pipe_right.position = Vector3(6.6, 0.0, -2.4)
	_bg_layer.add_child(pipe_right)

	var pipe_mid_right: Sprite3D = _create_region_sprite(TEX_PIPES, Rect2(96, 16, 48, 32), 0.044, true)
	pipe_mid_right.position = Vector3(4.5, 0.0, -2.65)
	_bg_layer.add_child(pipe_mid_right)


func _build_midground_action_zone() -> void:
	# 1. Shattered boss pedestal + 4 bamboo shards at (-5.2, 0.0, -0.5)
	var ped_pos := Vector3(-5.2, 0.0, -0.5)
	var relief_tex: ImageTexture = extract_tile_texture(TEX_RELIEF, Rect2i(0, 0, 16, 16))
	var ped_mat: StandardMaterial3D = _make_pixel_material(relief_tex, Color(0.65, 0.68, 0.64, 1.0), Vector3(1.5, 1.0, 1.5))

	var ped_base := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(1.05, 0.16, 0.82)
	ped_base.mesh = pb
	ped_base.material_override = ped_mat
	ped_base.position = ped_pos + Vector3(0.0, 0.08, 0.0)
	_mid_layer.add_child(ped_base)

	var broken_top := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(0.55, 0.14, 0.48)
	broken_top.mesh = bt
	broken_top.material_override = ped_mat
	broken_top.position = ped_pos + Vector3(-0.12, 0.21, -0.05)
	broken_top.rotation_degrees = Vector3(8.0, 14.0, -11.0)
	_mid_layer.add_child(broken_top)

	var shard_offsets: Array[Vector3] = [
		Vector3(-0.42, 0.03, 0.26),
		Vector3(0.36, 0.03, 0.22),
		Vector3(-0.26, 0.03, -0.34),
		Vector3(0.45, 0.03, -0.20),
	]
	for i: int in range(4):
		var sh := Sprite3D.new()
		sh.texture = _bamboo_shards[i % _bamboo_shards.size()]
		sh.pixel_size = 0.036
		sh.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sh.shaded = true
		sh.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sh.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sh.centered = true
		sh.offset = Vector2(0.0, 6.0)
		sh.position = ped_pos + shard_offsets[i]
		_mid_layer.add_child(sh)

	# 2. Stone Hatch to Catacombs centered strictly at HATCH_POS = Vector3(5.5, 0.0, 0.0)
	var hatch_group := Node3D.new()
	hatch_group.name = "CatacombsHatch"
	hatch_group.position = HATCH_POS
	_mid_layer.add_child(hatch_group)

	# Inner black abyss square: 1.4 x 1.4 (X = 4.8 .. 6.2, Z = -0.7 .. +0.7) at Y = 0.02
	var pit_mesh := PlaneMesh.new()
	pit_mesh.size = Vector2(1.4, 1.4)
	var pit_node := MeshInstance3D.new()
	pit_node.name = "HatchAbyss"
	pit_node.mesh = pit_mesh
	pit_node.position = Vector3(0.0, 0.02, 0.0)
	var pit_mat := StandardMaterial3D.new()
	pit_mat.albedo_color = Color(0.01, 0.005, 0.02, 1.0)
	pit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pit_node.material_override = pit_mat
	hatch_group.add_child(pit_node)

	# 4 stone brick curbs (height = 0.24). Outer left edge = X 4.65 (local X = -0.85)
	var curb_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var curb_mat_x: StandardMaterial3D = _make_pixel_material(curb_tex, Color(0.38, 0.36, 0.46, 1.0), Vector3(1.5, 0.4, 1.5))
	var curb_mat_z: StandardMaterial3D = _make_pixel_material(curb_tex, Color(0.38, 0.36, 0.46, 1.0), Vector3(0.4, 0.4, 1.8))

	var curb_specs: Array[Dictionary] = [
		{"size": Vector3(0.15, 0.24, 1.70), "pos": Vector3(-0.775, 0.12, 0.0), "mat": curb_mat_z},
		{"size": Vector3(0.15, 0.24, 1.70), "pos": Vector3(0.775, 0.12, 0.0), "mat": curb_mat_z},
		{"size": Vector3(1.40, 0.24, 0.15), "pos": Vector3(0.0, 0.12, -0.775), "mat": curb_mat_x},
		{"size": Vector3(1.40, 0.24, 0.15), "pos": Vector3(0.0, 0.12, 0.775), "mat": curb_mat_x},
	]
	for cs: Dictionary in curb_specs:
		var curb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = cs["size"]
		curb.mesh = bm
		curb.material_override = cs["mat"]
		curb.position = cs["pos"]
		hatch_group.add_child(curb)

	# Translucent violet hatch light column (CylinderMesh, radius = 0.65, height = 3.5, alpha = 0.15)
	_hatch_light_col = MeshInstance3D.new()
	_hatch_light_col.name = "HatchLightColumn"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.65
	cyl.height = 3.5
	cyl.radial_segments = 16
	_hatch_light_col.mesh = cyl
	_hatch_light_col.position = Vector3(0.0, 1.75, 0.0)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.7, 0.25, 0.95, 0.15)
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_hatch_light_col.material_override = beam_mat
	hatch_group.add_child(_hatch_light_col)


func _build_characters_and_fx() -> void:
	# Hero (Inspector -> transforms into NinjaDark in Plan 4)
	_hero_state = _create_actor("Hero", TEX_INSPECTOR, Vector3(-4.2, 0.35, 0.1), 3)
	_hero_emote = _create_emote(_hero_state["node"] as Node3D, EMOTE_ALERT)

	# Shaman 1 & Shaman 2
	_shaman1_state = _create_actor("Shaman1", TEX_SORCERER_BLACK, Vector3(2.8, 0.35, -0.15), 3)
	_shaman2_state = _create_actor("Shaman2", TEX_SORCERER_BLACK, Vector3(2.1, 0.35, 0.2), 3)
	_shaman2_emote = _create_emote(_shaman2_state["node"] as Node3D, EMOTE_ANGRY)

	# SHIFT transformation spark burst
	_shift_spark_fx = Sprite3D.new()
	_shift_spark_fx.name = "ShiftSparkFX"
	_shift_spark_fx.texture = TEX_MAGIC_SPARK
	_shift_spark_fx.hframes = 9
	_shift_spark_fx.pixel_size = 0.056
	_shift_spark_fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_shift_spark_fx.shaded = false
	_shift_spark_fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_shift_spark_fx.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_shift_spark_fx.modulate = Color(0.60, 0.96, 1.0, 0.0)
	_shift_spark_fx.visible = false
	_fx_layer.add_child(_shift_spark_fx)


func _create_actor(actor_name: String, tex: Texture2D, start_pos: Vector3, facing_col: int) -> Dictionary:
	var actor := Node3D.new()
	actor.name = actor_name
	actor.position = start_pos
	_mid_layer.add_child(actor)

	var spr := Sprite3D.new()
	spr.name = "Sprite"
	spr.texture = tex
	spr.hframes = 4
	spr.vframes = 7
	spr.frame_coords = Vector2i(facing_col, 0)
	spr.pixel_size = SPRITE_PIXEL_SIZE
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.centered = true
	spr.offset = Vector2(0.0, 8.0)
	# Keep sprite feet grounded at actor.position.y - 0.35 = 0.0 while scaling from feet
	spr.position = Vector3(0.0, -0.35, 0.0)
	actor.add_child(spr)

	var st: Dictionary = {
		"node": actor,
		"sprite": spr,
		"is_moving": false,
		"is_jumping": false,
		"facing_col": facing_col,
		"walk_phase": 0.0,
	}
	_characters.append(st)
	return st


func _create_emote(parent_actor: Node3D, tex: Texture2D) -> Sprite3D:
	var emote := Sprite3D.new()
	emote.texture = tex
	emote.pixel_size = 0.030
	emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	emote.shaded = false
	emote.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	emote.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	emote.position = Vector3(0.0, 0.56, 0.06)
	emote.visible = false
	parent_actor.add_child(emote)
	return emote


func _set_actor_moving(st: Dictionary, moving: bool, facing_col: int) -> void:
	st["is_moving"] = moving
	st["facing_col"] = facing_col
	if not moving:
		st["walk_phase"] = 0.0


func _get_state_for_actor(actor: Node3D) -> Dictionary:
	for st: Dictionary in _characters:
		if st["node"] == actor:
			return st
	return {}


func _reset_initial_state() -> void:
	_cam_pos = Vector3(-4.2, 3.4, 6.0)
	_cam_fov = 38.0
	_shake_trauma = 0.0
	_update_camera(0.0)

	var hero_node: Node3D = _hero_state["node"] as Node3D
	var hero_spr: Sprite3D = _hero_state["sprite"] as Sprite3D
	hero_node.position = Vector3(-4.2, 0.35, 0.1)
	hero_node.visible = true
	hero_spr.texture = TEX_INSPECTOR
	hero_spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hero_spr.modulate = Color(1.0, 1.0, 1.0, 1.0)
	hero_spr.scale = Vector3.ONE
	_hero_state["is_moving"] = false
	_hero_state["is_jumping"] = false
	_hero_state["facing_col"] = 3

	var s1_node: Node3D = _shaman1_state["node"] as Node3D
	s1_node.position = Vector3(2.8, 0.35, -0.15)
	s1_node.visible = true
	_shaman1_state["is_moving"] = false
	_shaman1_state["is_jumping"] = false
	_shaman1_state["facing_col"] = 3

	var s2_node: Node3D = _shaman2_state["node"] as Node3D
	s2_node.position = Vector3(2.1, 0.35, 0.2)
	s2_node.visible = true
	_shaman2_state["is_moving"] = false
	_shaman2_state["is_jumping"] = false
	_shaman2_state["facing_col"] = 3

	if _world_env != null and _world_env.environment != null:
		_world_env.environment.background_color = Color(0.56, 0.74, 0.88, 1.0)
		_world_env.environment.fog_light_color = Color(0.60, 0.72, 0.84, 1.0)
		_world_env.environment.ambient_light_color = Color(0.55, 0.62, 0.72, 1.0)
		_world_env.environment.ambient_light_energy = 0.48
	if _sun_light != null:
		_sun_light.light_color = Color(1.0, 0.94, 0.84, 1.0)
		_sun_light.light_energy = 0.85
	if _hatch_glow_omni != null:
		_hatch_glow_omni.light_energy = 0.85
	if _shift_flash_light != null:
		_shift_flash_light.light_energy = 0.0

	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_top_bar.offset_top = -28.0
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 270.0
	_bottom_bar.offset_bottom = 298.0
	_skip_hint.modulate.a = 0.0


func _run_cutscene_timeline() -> void:
	AudioManager.play_cutscene_music("act1_to_2_village", 0.5)

	# Letterbox bars slide in + initial fade from black
	_bars_tween = create_tween().set_parallel(true)
	_bars_tween.tween_property(_top_bar, "offset_top", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_top_bar, "offset_bottom", 28.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_top", 242.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_bottom", 270.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_skip_hint, "modulate:a", 1.0, 0.45).set_delay(0.35)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var hero_node: Node3D = _hero_state["node"] as Node3D
	var hero_spr: Sprite3D = _hero_state["sprite"] as Sprite3D
	var s1_node: Node3D = _shaman1_state["node"] as Node3D
	var s1_spr: Sprite3D = _shaman1_state["sprite"] as Sprite3D
	var s2_node: Node3D = _shaman2_state["node"] as Node3D
	var s2_spr: Sprite3D = _shaman2_state["sprite"] as Sprite3D

	# =========================================================================
	# Master timeline scheduled strictly along exact timestamps (0.0 .. 19.5s)
	# =========================================================================
	_timeline_tween = create_tween()
	_timeline_tween.set_parallel(true)

	# --- PLAN 1 (0.0 - 4.0s): Silence in Square + Distant Hatch Signal ---
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-3.4, 3.4, 6.0), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_timeline_tween.tween_callback(func() -> void:
		AudioManager.play_sfx("ritual_drone", 0.85, -3.5)
		_shake_trauma = 0.42
		_show_emote(_hero_emote, EMOTE_ALERT, 1.50)
	).set_delay(2.0)

	_timeline_tween.tween_property(_hatch_glow_omni, "light_energy", 3.4, 0.30).set_delay(2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_hatch_glow_omni, "light_energy", 1.5, 0.90).set_delay(2.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# --- PLAN 2 (4.0 - 9.5s): Continuous Hero Run "Behind the Scenes" (NO TELEPORTS!) ---
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_hero_state, true, 3)
	).set_delay(4.0)

	# Continuous walk X = -4.2 -> +1.4 over 5.0s (arrives cleanly at 9.0s)
	_timeline_tween.tween_property(hero_node, "position", Vector3(1.4, 0.35, 0.1), 5.0).set_delay(4.0).set_trans(Tween.TRANS_LINEAR)

	# Camera tracks Hero's run smoothly from X = -3.4 -> +3.6 (4.0s .. 9.5s)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(3.6, 3.5, 6.2), 5.5).set_delay(4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Twilight atmosphere shift as Hero crosses X = 0.0 (~6.5s)
	_timeline_tween.tween_callback(func() -> void:
		AudioManager.play_cutscene_music("act1_to_2_catacombs", 1.2)
	).set_delay(6.5)

	_timeline_tween.tween_property(_sun_light, "light_color", Color(0.35, 0.32, 0.55, 1.0), 2.5).set_delay(6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(_sun_light, "light_energy", 0.55, 2.5).set_delay(6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _world_env != null and _world_env.environment != null:
		_timeline_tween.tween_property(_world_env.environment, "background_color", Color(0.11, 0.10, 0.20, 1.0), 2.5).set_delay(6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_timeline_tween.tween_property(_world_env.environment, "fog_light_color", Color(0.16, 0.14, 0.28, 1.0), 2.5).set_delay(6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_timeline_tween.tween_property(_world_env.environment, "ambient_light_color", Color(0.34, 0.32, 0.50, 1.0), 2.5).set_delay(6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Hero reaches X = +1.4 at 9.0s -> Idle looking right
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_hero_state, false, 3)
	).set_delay(9.0)

	# --- PLAN 3 (9.5 - 14.5s): Shamans Flee & Leap Over Hatch Curb (X <= 4.30!) ---
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(4.4, 3.35, 5.9), 3.5).set_delay(9.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 31.0, 3.5).set_delay(9.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Shaman 1: runs 2.8 -> 4.30 (9.5s .. 10.65s), then jumps over curb
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_shaman1_state, true, 3)
	).set_delay(9.5)
	_timeline_tween.tween_property(s1_node, "position", Vector3(4.30, 0.35, -0.05), 1.15).set_delay(9.5).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_callback(func() -> void:
		perform_hatch_jump(s1_node, s1_spr, HATCH_PIT_TARGET, 1.05, 0.75, false)
	).set_delay(10.65)

	# Shaman 2: runs 2.1 -> 3.95 (10.2s .. 11.55s), turns left, glares with emote, turns right, jumps
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_shaman2_state, true, 3)
	).set_delay(10.2)
	_timeline_tween.tween_property(s2_node, "position", Vector3(3.95, 0.35, 0.12), 1.35).set_delay(10.2).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_shaman2_state, false, 2)
		_show_emote(_shaman2_emote, EMOTE_ANGRY, 0.85)
		AudioManager.play_sfx("seeker_aggro", 0.92, -3.0)
	).set_delay(11.55)
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_shaman2_state, false, 3)
		perform_hatch_jump(s2_node, s2_spr, HATCH_PIT_TARGET, 1.15, 0.75, false)
	).set_delay(12.50)

	# --- PLAN 4 (14.5 - 19.5s): Hero Approaches Curb, Shifts to NinjaDark & Leaps ---
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_hero_state, true, 3)
	).set_delay(14.5)
	_timeline_tween.tween_property(hero_node, "position", Vector3(4.25, 0.35, 0.05), 2.0).set_delay(14.5).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(4.9, 3.25, 5.7), 2.2).set_delay(14.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 27.0, 2.2).set_delay(14.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Hero reaches X = 4.25 (strictly outside X = 4.65 curb) at 16.5s
	_timeline_tween.tween_callback(func() -> void:
		_set_actor_moving(_hero_state, false, 3)
	).set_delay(16.5)

	# SHIFT flash & NinjaDark transformation at 17.0s
	_timeline_tween.tween_callback(_trigger_shift_transformation).set_delay(17.0)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 5.0, 0.14).set_delay(17.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 0.0, 0.52).set_delay(17.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Ninja parabolic jump over curb into hatch pit with 3 neon silhouettes at 17.75s
	_timeline_tween.tween_callback(func() -> void:
		AudioManager.stop_music(0.9)
		perform_hatch_jump(hero_node, hero_spr, NINJA_PIT_TARGET, 1.45, 0.85, true)
	).set_delay(17.75)

	# Mid-fall smooth fade to black (18.40s .. 18.85s) -> Act 2
	_timeline_tween.tween_property(_fade_rect, "color:a", 1.0, 0.45).set_delay(18.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_finish_cutscene).set_delay(19.0)


func _show_emote(emote_spr: Sprite3D, tex: Texture2D, hold_sec: float) -> void:
	if emote_spr == null or not is_instance_valid(emote_spr):
		return
	emote_spr.texture = tex
	emote_spr.visible = true
	emote_spr.scale = Vector3(0.4, 0.4, 0.4)
	emote_spr.modulate.a = 1.0

	var tw: Tween = _make_aux_tween()
	tw.tween_property(emote_spr, "scale", Vector3(1.12, 1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(emote_spr, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(hold_sec)
	tw.tween_property(emote_spr, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if is_instance_valid(emote_spr):
			emote_spr.visible = false
	)


func _trigger_shift_transformation() -> void:
	var hero_node: Node3D = _hero_state["node"] as Node3D
	var hero_spr: Sprite3D = _hero_state["sprite"] as Sprite3D
	if not is_instance_valid(hero_node) or not is_instance_valid(hero_spr):
		return

	AudioManager.play_sfx("phase_switch", 0.96, 1.5)
	AudioManager.play_sfx("shift_unlock", 1.04, -1.5)
	_shake_trauma = 0.30

	hero_spr.texture = TEX_NINJA_DARK
	hero_spr.frame_coords = Vector2i(3, 0)

	_shift_spark_fx.position = hero_node.position + Vector3(0.0, 0.06, 0.14)
	_shift_spark_fx.visible = true
	_shift_spark_fx.modulate = Color(0.60, 0.96, 1.0, 1.0)
	_shift_spark_fx.frame = 0

	var fx_tw: Tween = _make_aux_tween(true)
	fx_tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(_shift_spark_fx):
				_shift_spark_fx.frame = clampi(int(f), 0, 8),
		0.0,
		8.9,
		0.45
	)
	fx_tw.tween_property(_shift_spark_fx, "modulate:a", 0.0, 0.18).set_delay(0.27)
	fx_tw.set_parallel(false)
	fx_tw.tween_callback(func() -> void:
		if is_instance_valid(_shift_spark_fx):
			_shift_spark_fx.visible = false
	)


func perform_hatch_jump(
	actor: Node3D,
	sprite: Sprite3D,
	target_pit: Vector3,
	arc_height: float,
	duration: float,
	spawn_ghosts: bool = false
) -> void:
	if actor == null or not is_instance_valid(actor) or sprite == null or not is_instance_valid(sprite):
		return

	var st: Dictionary = _get_state_for_actor(actor)
	if not st.is_empty():
		st["is_moving"] = false
		st["is_jumping"] = true
		st["facing_col"] = 3

	var start_pos: Vector3 = actor.position
	var peak_y: float = start_pos.y + arc_height
	var t_up: float = 0.45
	var ghost_spawned: Array[bool] = [false, false, false]
	var ghost_thresholds: Array[float] = [0.22, 0.45, 0.68]

	var jump_tw: Tween = _make_aux_tween()
	# 1. Anticipation crouch (0.08s) + jump SFX
	jump_tw.tween_property(sprite, "scale", Vector3(1.2, 0.78, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump_tw.tween_callback(func() -> void:
		AudioManager.play_sfx("dash", 1.05 if spawn_ghosts else 0.92, -1.0)
		var stretch_tw: Tween = _make_aux_tween()
		stretch_tw.tween_property(sprite, "scale", Vector3(0.88, 1.16, 1.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stretch_tw.tween_property(sprite, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	)

	# 2. Parabolic flight arc cleanly clearing the Y = 0.24 curb and dropping into target_pit
	jump_tw.tween_method(
		func(t: float) -> void:
			if not is_instance_valid(actor) or not is_instance_valid(sprite):
				return
			var h_t: float = 0.5 - 0.5 * cos(PI * t)
			actor.position.x = lerpf(start_pos.x, target_pit.x, h_t)
			actor.position.z = lerpf(start_pos.z, target_pit.z, h_t)

			if t <= t_up:
				var u: float = t / t_up
				var ease_out_q: float = 1.0 - (1.0 - u) * (1.0 - u)
				actor.position.y = lerpf(start_pos.y, peak_y, ease_out_q)
			else:
				var d: float = (t - t_up) / (1.0 - t_up)
				var ease_in_q: float = d * d
				actor.position.y = lerpf(peak_y, target_pit.y, ease_in_q)

			# Smoothly dissolve into abyss as actor descends below the stone rim
			if t > t_up and actor.position.y < 0.15:
				sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
				sprite.modulate.a = clampf((actor.position.y - target_pit.y) / maxf(0.01, 0.15 - target_pit.y), 0.0, 1.0)

			if spawn_ghosts:
				for g_idx: int in range(3):
					if not ghost_spawned[g_idx] and t >= ghost_thresholds[g_idx]:
						ghost_spawned[g_idx] = true
						_spawn_neon_ghost(actor.position, g_idx),
		0.0,
		1.0,
		duration
	)
	jump_tw.tween_callback(func() -> void:
		if is_instance_valid(actor):
			actor.visible = false
	)


func _spawn_neon_ghost(world_pos: Vector3, index: int) -> void:
	var ghost := Sprite3D.new()
	ghost.texture = TEX_NINJA_DARK
	ghost.hframes = 4
	ghost.vframes = 7
	ghost.frame_coords = Vector2i(3, 1)
	ghost.pixel_size = SPRITE_PIXEL_SIZE
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.centered = true
	ghost.offset = Vector2(0.0, 8.0)
	ghost.position = world_pos + Vector3(0.0, -0.35, -0.05)
	ghost.modulate = Color(0.42, 0.95, 1.0, 0.65) if index % 2 == 0 else Color(1.0, 0.28, 0.65, 0.65)
	_fx_layer.add_child(ghost)

	var g_tw: Tween = _make_aux_tween()
	g_tw.tween_property(ghost, "modulate:a", 0.0, 0.35)
	g_tw.tween_callback(func() -> void:
		if is_instance_valid(ghost):
			ghost.queue_free()
	)


func _skip_cutscene() -> void:
	if _is_skipping or _is_finished:
		return
	_is_skipping = true
	_kill_active_tweens()
	AudioManager.stop_music(0.25)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(_finish_cutscene)


func _finish_cutscene() -> void:
	if _is_finished:
		return
	_is_finished = true
	_kill_active_tweens()
	AudioManager.stop_music(0.2)
	cutscene_finished.emit()
	if not SceneFlow._is_cutscene_playing:
		SceneFlow.load_act(2)


func _make_aux_tween(parallel: bool = false) -> Tween:
	var tw: Tween = create_tween()
	if parallel:
		tw.set_parallel(true)
	_aux_tweens.append(tw)
	return tw


func _kill_active_tweens() -> void:
	for tw: Tween in [_timeline_tween, _bars_tween, _fade_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	for tw: Tween in _aux_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_aux_tweens.clear()


func _exit_tree() -> void:
	_kill_active_tweens()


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

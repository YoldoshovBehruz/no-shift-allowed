extends Node3D
## 2.5D HD-2D Cutscene (Act 2 -> Act 3): "Порог Бездны" (~18.5s).
## No final boss spoiler: Catacombs corridor -> Shattering the [ ] seal -> Crimson Abyss ->
## Parabolic NinjaDark leap onto the first floating Sanctum platform.

signal cutscene_finished

const TEX_INTERIOR_FLOOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Interior/TilesetInteriorFloor.png")
const TEX_PIPES: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Pipes.png")

const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_NINJA_DARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")

const EMOTE_ALERT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")

const TEX_MAGIC_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png")
const TEX_MAGIC_CIRCLE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png")
const TEX_CIRCLE_SPARK2: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark2.png")
const TEX_FIRE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Fire.png")
const FONT_PIXEL: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")

const SPRITE_PIXEL_SIZE: float = 0.044
const WALK_FPS: float = 8.5

@onready var _abyss_light: OmniLight3D = $AbyssLight
@onready var _seal_break_light: OmniLight3D = $SealBreakLight
@onready var _shift_flash_light: OmniLight3D = $ShiftFlashLight
@onready var _camera: Camera3D = $MainCamera

@onready var _corridor_layer: Node3D = $CorridorLayer
@onready var _abyss_layer: Node3D = $AbyssLayer
@onready var _platform_layer: Node3D = $PlatformLayer
@onready var _actors_layer: Node3D = $ActorsLayer
@onready var _fx_layer: Node3D = $FxLayer

@onready var _top_bar: ColorRect = $CinematicUI/TopBar
@onready var _bottom_bar: ColorRect = $CinematicUI/BottomBar
@onready var _skip_hint: Label = $CinematicUI/BottomBar/SkipHint
@onready var _fade_rect: ColorRect = $CinematicUI/FadeRect

var _cam_pos: Vector3 = Vector3(-4.2, 2.5, 5.8)
var _cam_target: Vector3 = Vector3(-3.8, 0.9, 0.0)
var _cam_fov: float = 38.0
var _shake_trauma: float = 0.0
var _anim_time: float = 0.0

var _hero_node: Node3D
var _hero_sprite: Sprite3D
var _hero_emote: Sprite3D
var _hero_is_moving: bool = false
var _hero_is_jumping: bool = false
var _hero_walk_fps: float = WALK_FPS
var _hero_walk_phase: float = 0.0

var _barrier_root: Node3D
var _seal_label: Label3D
var _flames_torch: Array[Sprite3D] = []
var _flames_brazier: Array[Sprite3D] = []

var _shift_circle_fx: Sprite3D
var _shift_spark_fx: Sprite3D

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
	_update_hero_animation(delta)
	_update_flames_and_lights()


func extract_tile_texture(sheet: Texture2D, region: Rect2i) -> ImageTexture:
	var full_img: Image = sheet.get_image()
	var sub_img: Image = full_img.get_region(region)
	return ImageTexture.create_from_image(sub_img)


func _make_stone_slab_texture() -> ImageTexture:
	var full_img: Image = TEX_INTERIOR_FLOOR.get_image()
	var sub_img: Image = full_img.get_region(Rect2i(192, 208, 16, 16))
	sub_img.convert(Image.FORMAT_RGBA8)
	for i: int in range(16):
		sub_img.set_pixel(i, 0, Color(0.11, 0.08, 0.16, 1.0))
		sub_img.set_pixel(0, i, Color(0.11, 0.08, 0.16, 1.0))
		if i > 0:
			var top_px: Color = sub_img.get_pixel(i, 1)
			sub_img.set_pixel(i, 1, top_px.lightened(0.14))
			var left_px: Color = sub_img.get_pixel(1, i)
			sub_img.set_pixel(1, i, left_px.lightened(0.10))
	return ImageTexture.create_from_image(sub_img)


func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.45)
	var shake_mag: float = _shake_trauma * _shake_trauma * 0.19
	var offset := Vector3(
		randf_range(-1.0, 1.0) * shake_mag,
		randf_range(-1.0, 1.0) * shake_mag,
		0.0
	)
	_camera.position = _cam_pos + offset
	_camera.fov = _cam_fov
	if _camera.is_inside_tree():
		_camera.look_at(_cam_target + offset * 0.25, Vector3.UP)


func _update_hero_animation(delta: float) -> void:
	if _hero_sprite == null or not is_instance_valid(_hero_sprite):
		return
	if _hero_is_jumping:
		_hero_sprite.frame_coords = Vector2i(3, 1)
	elif _hero_is_moving:
		_hero_walk_phase += delta * _hero_walk_fps
		_hero_sprite.frame_coords = Vector2i(3, int(_hero_walk_phase) % 4)
	else:
		_hero_walk_phase = 0.0
		_hero_sprite.frame_coords = Vector2i(3, 0)


func _update_flames_and_lights() -> void:
	var frame_a: int = 2 + (int(_anim_time * 10.0) % 6)
	var frame_b: int = 2 + ((int(_anim_time * 10.0) + 3) % 6)
	for flame: Sprite3D in _flames_torch:
		if is_instance_valid(flame):
			flame.frame = frame_a
	for flame: Sprite3D in _flames_brazier:
		if is_instance_valid(flame):
			flame.frame = frame_b

	if _abyss_light != null:
		_abyss_light.light_energy = 1.8 + sin(_anim_time * 2.5) * 0.25


func _build_diorama() -> void:
	_build_left_catacombs_corridor()
	_build_center_abyss_gap()
	_build_right_floating_platform()
	_build_hero_and_fx()


func _build_left_catacombs_corridor() -> void:
	var slab_tex: ImageTexture = _make_stone_slab_texture()
	var brick_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var floor_mat: StandardMaterial3D = _make_pixel_material(slab_tex, Color(0.92, 0.90, 1.0, 1.0), Vector3(8.0, 4.0, 1.0))
	var curb_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.56, 0.52, 0.72, 1.0), Vector3(8.0, 0.5, 1.0))
	var wall_mat: StandardMaterial3D = _make_pixel_material(slab_tex, Color(0.68, 0.64, 0.84, 1.0), Vector3(8.0, 3.0, 1.0))

	# Corridor floor X = -7.5 .. 0.0, size 7.5 x 0.6 x 3.8, top at Y = 0.0
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "CatacombsCorridorFloor"
	var fm := BoxMesh.new()
	fm.size = Vector3(7.5, 0.6, 3.8)
	floor_mesh.mesh = fm
	floor_mesh.position = Vector3(-3.75, -0.3, 0.0)
	floor_mesh.material_override = floor_mat
	_corridor_layer.add_child(floor_mesh)

	for z_pos: float in [-1.82, 1.82]:
		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(7.5, 0.12, 0.16)
		curb.mesh = cm
		curb.position = Vector3(-3.75, 0.06, z_pos)
		curb.material_override = curb_mat
		_corridor_layer.add_child(curb)

	# Back dungeon wall strictly at Z = -2.0 (X = -7.5 .. 0.0, height = 3.2)
	var back_wall := MeshInstance3D.new()
	back_wall.name = "CorridorBackWall"
	var wm := BoxMesh.new()
	wm.size = Vector3(7.5, 3.2, 0.35)
	back_wall.mesh = wm
	back_wall.position = Vector3(-3.75, 1.6, -2.0)
	back_wall.material_override = wall_mat
	_corridor_layer.add_child(back_wall)

	# Pipes along back wall (strictly Z <= -1.72)
	for px: float in [-5.8, -3.2, -1.1]:
		var pipe_spr := Sprite3D.new()
		pipe_spr.texture = TEX_PIPES
		pipe_spr.region_enabled = true
		pipe_spr.region_rect = Rect2(80, 0, 16, 48)
		pipe_spr.pixel_size = 0.046
		pipe_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		pipe_spr.shaded = true
		pipe_spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		pipe_spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pipe_spr.centered = true
		pipe_spr.offset = Vector2(0.0, 24.0)
		pipe_spr.position = Vector3(px, 0.0, -1.72)
		_corridor_layer.add_child(pipe_spr)

	# 2 warm orange wall torches at X = -5.0 and X = -2.0
	for tx: float in [-5.0, -2.0]:
		var sconce := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.18, 0.34, 0.18)
		sconce.mesh = sm
		sconce.position = Vector3(tx, 1.38, -1.76)
		sconce.material_override = curb_mat
		_corridor_layer.add_child(sconce)

		var flame := Sprite3D.new()
		flame.texture = TEX_FIRE
		flame.hframes = 12
		flame.frame = 3
		flame.pixel_size = 0.036
		flame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		flame.shaded = false
		flame.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		flame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		flame.centered = true
		flame.offset = Vector2(0.0, 8.0)
		flame.modulate = Color(1.0, 0.62, 0.24, 1.0)
		flame.position = Vector3(tx, 1.54, -1.74)
		_fx_layer.add_child(flame)
		_flames_torch.append(flame)

		var torch_light := OmniLight3D.new()
		torch_light.position = Vector3(tx, 1.65, -1.45)
		torch_light.light_color = Color(1.0, 0.58, 0.24, 1.0)
		torch_light.light_energy = 1.15
		torch_light.omni_range = 4.6
		_fx_layer.add_child(torch_light)

	# Sealed Stone Barrier at cliff edge (X = -0.2, Z = 0.0, size 0.45 x 2.4 x 2.6)
	# Sinks strictly downward into the floor (Y: 1.2 -> -2.2) without ever crossing into +Z camera lane
	_barrier_root = Node3D.new()
	_barrier_root.name = "SealedBarrier"
	_barrier_root.position = Vector3(-0.2, 1.2, 0.0)
	_corridor_layer.add_child(_barrier_root)

	var barrier_mesh := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.45, 2.4, 2.6)
	barrier_mesh.mesh = bbm
	barrier_mesh.material_override = _make_pixel_material(brick_tex, Color(0.42, 0.36, 0.56, 1.0), Vector3(1.0, 2.5, 2.5))
	_barrier_root.add_child(barrier_mesh)

	_seal_label = Label3D.new()
	_seal_label.text = "[ ]"
	_seal_label.font = FONT_PIXEL
	_seal_label.font_size = 76
	_seal_label.outline_size = 12
	_seal_label.pixel_size = 0.011
	_seal_label.modulate = Color(1.0, 0.90, 0.95, 1.0)
	_seal_label.outline_modulate = Color(1.0, 0.14, 0.36, 1.0)
	_seal_label.shaded = false
	_seal_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_seal_label.position = Vector3(-0.34, 0.15, 0.35)
	_barrier_root.add_child(_seal_label)


func _build_center_abyss_gap() -> void:
	var slab_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(192, 208, 16, 16))
	var obelisk_mat: StandardMaterial3D = _make_pixel_material(slab_tex, Color(0.42, 0.36, 0.58, 1.0), Vector3(1.0, 9.0, 1.0))

	# 4 imposing dark obelisk towers in distant background (Z = -5.0 .. -3.8)
	var obelisk_positions: Array[Vector3] = [
		Vector3(1.2, -0.8, -4.6),
		Vector3(3.6, -0.4, -5.0),
		Vector3(6.2, -0.7, -4.4),
		Vector3(8.8, -0.3, -4.0),
	]
	for pos: Vector3 in obelisk_positions:
		var ob := MeshInstance3D.new()
		var om := BoxMesh.new()
		om.size = Vector3(0.85, 9.0, 0.85)
		ob.mesh = om
		ob.position = pos
		ob.material_override = obelisk_mat
		_abyss_layer.add_child(ob)

	# Rising glowing crimson ash/sparks from the chasm (X = 0.0 .. +3.0)
	var embers := CPUParticles3D.new()
	embers.name = "AbyssSparks"
	embers.position = Vector3(1.5, -3.2, -0.2)
	embers.amount = 38
	embers.lifetime = 4.8
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(1.8, 0.4, 2.2)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 18.0
	embers.gravity = Vector3(0.0, 0.16, 0.0)
	embers.initial_velocity_min = 0.75
	embers.initial_velocity_max = 1.45
	embers.scale_amount_min = 0.055
	embers.scale_amount_max = 0.085

	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	embers.mesh = quad

	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.22, 0.38, 0.88)
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	embers.material_override = ember_mat
	_abyss_layer.add_child(embers)


func _build_right_floating_platform() -> void:
	# Right zone: First floating platform of Act 3 (X = +3.0 .. +9.0, size 6.0 x 0.7 x 3.8)
	var slab_tex: ImageTexture = _make_stone_slab_texture()
	var brick_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var plat_mat: StandardMaterial3D = _make_pixel_material(slab_tex, Color(0.96, 0.92, 1.0, 1.0), Vector3(6.0, 4.0, 1.0))
	var trim_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.68, 0.64, 0.82, 1.0), Vector3(6.0, 0.5, 1.0))
	var stone_dark_mat: StandardMaterial3D = _make_pixel_material(brick_tex, Color(0.45, 0.38, 0.56, 1.0), Vector3(1.0, 2.0, 1.0))

	var platform := MeshInstance3D.new()
	platform.name = "SanctumPlatform"
	var pm := BoxMesh.new()
	pm.size = Vector3(6.0, 0.7, 3.8)
	platform.mesh = pm
	platform.position = Vector3(6.0, -0.35, 0.0)
	platform.material_override = plat_mat
	_platform_layer.add_child(platform)

	for z_pos: float in [-1.82, 1.82]:
		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(6.0, 0.12, 0.16)
		curb.mesh = cm
		curb.position = Vector3(6.0, 0.06, z_pos)
		curb.material_override = trim_mat
		_platform_layer.add_child(curb)

	var left_curb := MeshInstance3D.new()
	var lcm := BoxMesh.new()
	lcm.size = Vector3(0.16, 0.12, 3.8)
	left_curb.mesh = lcm
	left_curb.position = Vector3(3.08, 0.06, 0.0)
	left_curb.material_override = trim_mat
	_platform_layer.add_child(left_curb)

	# 2 ritual braziers at Z = -1.3 (X = 4.4 and X = 6.8)
	for bx: float in [4.4, 6.8]:
		var ped := MeshInstance3D.new()
		var bzm := BoxMesh.new()
		bzm.size = Vector3(0.42, 0.52, 0.42)
		ped.mesh = bzm
		ped.position = Vector3(bx, 0.26, -1.3)
		ped.material_override = stone_dark_mat
		_platform_layer.add_child(ped)

		var flame := Sprite3D.new()
		flame.texture = TEX_FIRE
		flame.hframes = 12
		flame.frame = 3
		flame.pixel_size = 0.038
		flame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		flame.shaded = false
		flame.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		flame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		flame.centered = true
		flame.offset = Vector2(0.0, 8.0)
		flame.modulate = Color(1.0, 0.26, 0.34, 1.0)
		flame.position = Vector3(bx, 0.50, -1.3)
		_fx_layer.add_child(flame)
		_flames_brazier.append(flame)

		var brazier_light := OmniLight3D.new()
		brazier_light.position = Vector3(bx, 0.92, -1.2)
		brazier_light.light_color = Color(1.0, 0.24, 0.30, 1.0)
		brazier_light.light_energy = 0.9
		brazier_light.omni_range = 3.8
		_fx_layer.add_child(brazier_light)

	# Distant Sanctum Gate silhouette at right back edge (X = 8.2, Z = -1.2)
	for gx: float in [7.45, 8.95]:
		var gp := MeshInstance3D.new()
		var gpm := BoxMesh.new()
		gpm.size = Vector3(0.48, 2.7, 0.52)
		gp.mesh = gpm
		gp.position = Vector3(gx, 1.35, -1.2)
		gp.material_override = stone_dark_mat
		_platform_layer.add_child(gp)

	var lintel := MeshInstance3D.new()
	var glm := BoxMesh.new()
	glm.size = Vector3(2.2, 0.42, 0.58)
	lintel.mesh = glm
	lintel.position = Vector3(8.2, 2.82, -1.2)
	lintel.material_override = stone_dark_mat
	_platform_layer.add_child(lintel)


func _build_hero_and_fx() -> void:
	_hero_node = Node3D.new()
	_hero_node.name = "Hero"
	_hero_node.position = Vector3(-5.8, 0.35, 0.0)
	_actors_layer.add_child(_hero_node)

	_hero_sprite = Sprite3D.new()
	_hero_sprite.texture = TEX_INSPECTOR
	_hero_sprite.hframes = 4
	_hero_sprite.vframes = 7
	_hero_sprite.frame_coords = Vector2i(3, 0)
	_hero_sprite.pixel_size = SPRITE_PIXEL_SIZE
	_hero_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero_sprite.shaded = true
	_hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_hero_sprite.centered = true
	_hero_sprite.offset = Vector2(0.0, 8.0)
	_hero_sprite.position = Vector3(0.0, -0.35, 0.0)
	_hero_node.add_child(_hero_sprite)

	_hero_emote = Sprite3D.new()
	_hero_emote.texture = EMOTE_ALERT
	_hero_emote.pixel_size = 0.030
	_hero_emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero_emote.shaded = false
	_hero_emote.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero_emote.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_hero_emote.position = Vector3(0.0, 0.56, 0.06)
	_hero_emote.visible = false
	_hero_node.add_child(_hero_emote)

	_shift_circle_fx = Sprite3D.new()
	_shift_circle_fx.texture = TEX_MAGIC_CIRCLE
	_shift_circle_fx.hframes = 4
	_shift_circle_fx.frame = 2
	_shift_circle_fx.pixel_size = 0.048
	_shift_circle_fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_shift_circle_fx.shaded = false
	_shift_circle_fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_shift_circle_fx.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_shift_circle_fx.modulate = Color(0.55, 0.95, 1.0, 0.0)
	_shift_circle_fx.visible = false
	_fx_layer.add_child(_shift_circle_fx)

	_shift_spark_fx = Sprite3D.new()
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


func _reset_initial_state() -> void:
	_cam_pos = Vector3(-4.2, 2.5, 5.8)
	_cam_target = Vector3(-3.8, 0.9, 0.0)
	_cam_fov = 38.0
	_shake_trauma = 0.0
	_update_camera(0.0)

	_hero_node.position = Vector3(-5.8, 0.35, 0.0)
	_hero_sprite.texture = TEX_INSPECTOR
	_hero_sprite.frame_coords = Vector2i(3, 0)
	_hero_sprite.scale = Vector3.ONE
	_hero_is_moving = false
	_hero_is_jumping = false
	_hero_walk_fps = WALK_FPS

	_barrier_root.position = Vector3(-0.2, 1.2, 0.0)
	_seal_label.visible = true
	_seal_break_light.light_energy = 0.8
	_shift_flash_light.light_energy = 0.0

	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_top_bar.offset_top = -28.0
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 270.0
	_bottom_bar.offset_bottom = 298.0
	_skip_hint.modulate.a = 0.0


func _run_cutscene_timeline() -> void:
	AudioManager.play_cutscene_music("act2_to_3_sanctum", 0.5)

	_bars_tween = create_tween().set_parallel(true)
	_bars_tween.tween_property(_top_bar, "offset_top", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_top_bar, "offset_bottom", 28.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_top", 242.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_bottom", 270.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_skip_hint, "modulate:a", 1.0, 0.45).set_delay(0.35)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_timeline_tween = create_tween()
	_timeline_tween.set_parallel(true)

	# --- PLAN 1 (0.0 - 4.5s): Approach to the Sealed Threshold ---
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = true
	)
	_timeline_tween.tween_property(_hero_node, "position", Vector3(-1.5, 0.35, 0.0), 3.8).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = false
	).set_delay(3.8)

	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-1.8, 2.5, 5.8), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-1.2, 0.9, 0.0), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# --- PLAN 2 (4.5 - 9.0s): Breaking the [ ] Seal ---
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-0.8, 2.3, 5.0), 1.6).set_delay(4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-0.5, 1.0, 0.0), 1.6).set_delay(4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 33.0, 1.6).set_delay(4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 5.0s: Hero activates shift resonance circle at his feet
	_timeline_tween.tween_callback(_play_hero_shift_circle).set_delay(5.0)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 2.8, 0.5).set_delay(5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 6.5s: [ ] seal shatters into shards, camera shakes, barrier descends straight down (Y: 1.2 -> -2.2) over 1.8s
	_timeline_tween.tween_callback(_shatter_barrier_seal).set_delay(6.5)
	_timeline_tween.tween_property(_seal_break_light, "light_energy", 6.2, 0.14).set_delay(6.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_seal_break_light, "light_energy", 1.2, 1.40).set_delay(6.64).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 0.0, 0.6).set_delay(6.6)
	_timeline_tween.tween_property(_barrier_root, "position:y", -2.2, 1.8).set_delay(6.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# --- PLAN 3 (9.0 - 14.2s): Panorama of the Sanctum Over the Abyss ---
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = true
	).set_delay(9.0)
	_timeline_tween.tween_property(_hero_node, "position", Vector3(-0.5, 0.35, 0.0), 1.1).set_delay(9.0).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = false
		_show_hero_alert_emote(1.40)
	).set_delay(10.1)

	_timeline_tween.tween_property(self, "_cam_pos", Vector3(2.8, 3.2, 6.8), 4.6).set_delay(9.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(2.5, 0.85, -0.4), 4.6).set_delay(9.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 42.0, 4.6).set_delay(9.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# --- PLAN 4 (14.2 - 18.5s): Shift & Leap Across the Abyss into Act 3 ---
	_timeline_tween.tween_callback(_trigger_shift_to_ninja).set_delay(14.5)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 5.0, 0.14).set_delay(14.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 0.0, 0.50).set_delay(14.64).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_timeline_tween.tween_callback(func() -> void:
		perform_abyss_jump(4.2, 2.0, 1.05)
	).set_delay(15.4)

	_timeline_tween.tween_property(self, "_cam_pos", Vector3(4.8, 2.6, 5.6), 2.1).set_delay(15.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(4.5, 0.85, 0.0), 2.1).set_delay(15.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 36.0, 2.1).set_delay(15.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Confident stride forward after landing on the Act 3 platform (16.58s .. 17.55s)
	_timeline_tween.tween_callback(func() -> void:
		_hero_walk_fps = 11.0
		_hero_is_moving = true
	).set_delay(16.65)
	_timeline_tween.tween_property(_hero_node, "position", Vector3(5.6, 0.35, 0.0), 1.1).set_delay(16.65).set_trans(Tween.TRANS_LINEAR)

	# 17.5s: Smooth fade to black -> Act 3
	_timeline_tween.tween_callback(func() -> void:
		AudioManager.stop_music(0.65)
	).set_delay(17.5)
	_timeline_tween.tween_property(_fade_rect, "color:a", 1.0, 0.50).set_delay(17.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_finish_cutscene).set_delay(18.25)


func _play_hero_shift_circle() -> void:
	AudioManager.play_sfx("lantern_revive", 1.05, -2.0)
	_shift_circle_fx.position = _hero_node.position + Vector3(0.0, -0.25, 0.04)
	_shift_circle_fx.visible = true
	_shift_circle_fx.scale = Vector3(0.4, 0.4, 0.4)
	_shift_circle_fx.modulate = Color(0.55, 0.95, 1.0, 0.92)

	var tw: Tween = _make_aux_tween(true)
	tw.tween_property(_shift_circle_fx, "scale", Vector3(1.5, 1.5, 1.5), 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_shift_circle_fx, "modulate:a", 0.0, 0.55).set_delay(0.95)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_shift_circle_fx):
			_shift_circle_fx.visible = false
	)


func _shatter_barrier_seal() -> void:
	_seal_label.visible = false
	_shake_trauma = 0.86 # ~0.14 world shake magnitude
	AudioManager.play_sfx("ritual_shatter", 0.92, 0.5)
	AudioManager.play_sfx("gate_open", 0.85, -1.5)

	# Spawn 12 glowing crimson-white pixel shards flying outward from the shattered seal
	var origin: Vector3 = Vector3(-0.34, 1.35, 0.25)
	for i: int in range(12):
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 0.09)
		shard.mesh = bm

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.88, 0.94, 1.0) if i % 2 == 0 else Color(1.0, 0.20, 0.42, 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shard.material_override = mat
		shard.position = origin + Vector3(0.0, randf_range(-0.35, 0.35), randf_range(-0.45, 0.45))
		_fx_layer.add_child(shard)

		var target := shard.position + Vector3(randf_range(-1.4, 0.8), randf_range(-0.9, 1.2), randf_range(-0.8, 0.5))
		var tw: Tween = _make_aux_tween(true)
		tw.tween_property(shard, "position", target, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "rotation_degrees", Vector3(randf_range(-240, 240), randf_range(-240, 240), 0.0), 0.65)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.40).set_delay(0.25)
		tw.set_parallel(false)
		tw.tween_callback(func() -> void:
			if is_instance_valid(shard):
				shard.queue_free()
		)


func _show_hero_alert_emote(hold_sec: float) -> void:
	_hero_emote.visible = true
	_hero_emote.scale = Vector3(0.4, 0.4, 0.4)
	_hero_emote.modulate.a = 1.0

	var tw: Tween = _make_aux_tween()
	tw.tween_property(_hero_emote, "scale", Vector3(1.12, 1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hero_emote, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(hold_sec)
	tw.tween_property(_hero_emote, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_hero_emote):
			_hero_emote.visible = false
	)


func _trigger_shift_to_ninja() -> void:
	AudioManager.play_sfx("phase_switch", 0.96, 1.5)
	AudioManager.play_sfx("shift_unlock", 1.05, -1.0)
	_shake_trauma = 0.34

	_hero_sprite.texture = TEX_NINJA_DARK
	_hero_sprite.frame_coords = Vector2i(3, 0)

	_shift_spark_fx.position = _hero_node.position + Vector3(0.0, 0.06, 0.16)
	_shift_spark_fx.visible = true
	_shift_spark_fx.frame = 0
	_shift_spark_fx.modulate = Color(0.60, 0.96, 1.0, 1.0)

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


func perform_abyss_jump(target_x: float, peak_y: float, duration: float) -> void:
	if not is_instance_valid(_hero_node) or not is_instance_valid(_hero_sprite):
		return

	var start_pos: Vector3 = _hero_node.position
	var end_y: float = 0.35
	var t_up: float = 0.48
	var ghost_spawned: Array[bool] = [false, false, false, false]
	var ghost_thresholds: Array[float] = [0.16, 0.36, 0.56, 0.76]

	var jump_tw: Tween = _make_aux_tween()
	# 1. Anticipation crouch (0.08s) + jump SFX + takeoff dust
	jump_tw.tween_property(_hero_sprite, "scale", Vector3(1.22, 0.76, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump_tw.tween_callback(func() -> void:
		_hero_is_moving = false
		_hero_is_jumping = true
		AudioManager.play_sfx("dash", 1.08, 0.0)
		_spawn_dust_burst(start_pos)
		var stretch_tw: Tween = _make_aux_tween()
		stretch_tw.tween_property(_hero_sprite, "scale", Vector3(0.86, 1.18, 1.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stretch_tw.tween_property(_hero_sprite, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	)

	# 2. Smooth parabolic arc over the crimson chasm with 4 neon afterimages
	jump_tw.tween_method(
		func(t: float) -> void:
			if not is_instance_valid(_hero_node):
				return
			var h_t: float = 0.5 - 0.5 * cos(PI * t)
			_hero_node.position.x = lerpf(start_pos.x, target_x, h_t)

			if t <= t_up:
				var u: float = t / t_up
				var ease_out_q: float = 1.0 - (1.0 - u) * (1.0 - u)
				_hero_node.position.y = lerpf(start_pos.y, peak_y, ease_out_q)
			else:
				var d: float = (t - t_up) / (1.0 - t_up)
				var ease_in_q: float = d * d
				_hero_node.position.y = lerpf(peak_y, end_y, ease_in_q)

			for g_idx: int in range(4):
				if not ghost_spawned[g_idx] and t >= ghost_thresholds[g_idx]:
					ghost_spawned[g_idx] = true
					_spawn_ninja_afterimage(_hero_node.position, g_idx),
		0.0,
		1.0,
		duration
	)

	# 3. Landing squash (0.10s) + dust + thud SFX + subtle camera nod
	jump_tw.tween_callback(func() -> void:
		_hero_is_jumping = false
		AudioManager.play_sfx("player_thud", 0.96, -1.5)
		_spawn_dust_burst(_hero_node.position)
		_shake_trauma = 0.28
	)
	jump_tw.tween_property(_hero_sprite, "scale", Vector3(1.25, 0.75, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump_tw.tween_property(_hero_sprite, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _spawn_dust_burst(origin: Vector3) -> void:
	var spk := Sprite3D.new()
	spk.texture = TEX_CIRCLE_SPARK2
	spk.hframes = 5
	spk.pixel_size = 0.026
	spk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spk.shaded = false
	spk.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spk.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spk.position = origin + Vector3(0.0, -0.20, 0.08)
	spk.modulate = Color(0.65, 0.95, 1.0, 1.0)
	_fx_layer.add_child(spk)

	var tw: Tween = _make_aux_tween(true)
	tw.tween_method(
		func(f: float) -> void:
			if is_instance_valid(spk):
				spk.frame = clampi(int(f), 0, 4),
		0.0,
		4.9,
		0.25
	)
	tw.tween_property(spk, "modulate:a", 0.0, 0.12).set_delay(0.14)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if is_instance_valid(spk):
			spk.queue_free()
	)


func _spawn_ninja_afterimage(world_pos: Vector3, index: int) -> void:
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
	ghost.position = world_pos + Vector3(0.0, -0.35, -0.04)
	ghost.modulate = Color(0.42, 0.95, 1.0, 0.65) if index % 2 == 0 else Color(1.0, 0.28, 0.65, 0.65)
	_fx_layer.add_child(ghost)

	var g_tw: Tween = _make_aux_tween()
	g_tw.tween_property(ghost, "modulate:a", 0.0, 0.36)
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
		SceneFlow.load_act(3)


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

extends Node3D
## 2.5D HD-2D Boss Intro Cutscene (Act 3 Room 4/4): "Зал Вырезанного Слова" (~19.4s).
## Fixed GiantSpirit vertical framing (no upper clipping), pause-safe SubViewport overlay support,
## cultist channeling ritual, and NinjaDark dash into the final boss battle.

signal cutscene_finished

@export var is_overlay_mode: bool = false

const TEX_INTERIOR_FLOOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Interior/TilesetInteriorFloor.png")

const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_NINJA_DARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")
const TEX_SORCERER_BLACK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SorcererBlack/SpriteSheet.png")
const TEX_GIANT_SPIRIT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantSpirit/Idle.png")

const EMOTE_ALERT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")

const TEX_MAGIC_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png")
const TEX_MAGIC_CIRCLE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png")
const TEX_FIRE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Fire.png")
const FONT_PIXEL: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")

const SPRITE_PIXEL_SIZE: float = 0.044
const MONOLITH_POS := Vector3(6.0, 1.20, 0.0)
const SPIRIT_BASE_POS := Vector3(6.1, 1.70, -0.35)

@onready var _altar_light: OmniLight3D = $AltarLight
@onready var _shift_flash_light: OmniLight3D = $ShiftFlashLight
@onready var _camera: Camera3D = $MainCamera

@onready var _bridge_layer: Node3D = $BridgeLayer
@onready var _abyss_layer: Node3D = $AbyssLayer
@onready var _actors_layer: Node3D = $ActorsLayer
@onready var _fx_layer: Node3D = $FxLayer

@onready var _top_bar: ColorRect = $CinematicUI/TopBar
@onready var _bottom_bar: ColorRect = $CinematicUI/BottomBar
@onready var _skip_hint: Label = $CinematicUI/BottomBar/SkipHint
@onready var _fade_rect: ColorRect = $CinematicUI/FadeRect

var _cam_pos: Vector3 = Vector3(-4.8, 2.8, 5.8)
var _cam_target: Vector3 = Vector3(-4.8, 0.65, 0.0)
var _cam_fov: float = 38.0
var _shake_trauma: float = 0.0
var _anim_time: float = 0.0

var _hero_node: Node3D
var _hero_sprite: Sprite3D
var _hero_emote: Sprite3D
var _hero_is_moving: bool = false
var _hero_walk_fps: float = 9.0
var _hero_walk_phase: float = 0.0

var _cultist_sprites: Array[Sprite3D] = []
var _cultist_casting: bool = false
var _ritual_beams: Array[MeshInstance3D] = []
var _brazier_flames: Array[Sprite3D] = []

var _monolith_root: Node3D
var _monolith_label: Label3D
var _runic_circle: Sprite3D
var _monolith_vibrating: bool = false

var _spirit_sprite: Sprite3D
var _spirit_floating: bool = false

var _shift_spark_fx: Sprite3D
var _shift_circle_fx: Sprite3D

var _timeline_tween: Tween
var _bars_tween: Tween
var _fade_tween: Tween
var _aux_tweens: Array[Tween] = []

var _skip_key_held: bool = false
var _is_finished: bool = false
var _is_skipping: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_overlay_mode:
		get_tree().paused = false
		Engine.time_scale = 1.0
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_skip_hint.text = GameState.t("cutscene_skip")
	GameState.language_changed.connect(_on_language_changed)

	_skip_key_held = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ESCAPE)
	_build_diorama()
	_reset_initial_state()
	_run_cutscene_timeline()


func _on_language_changed(_lang: String) -> void:
	if is_instance_valid(_skip_hint):
		_skip_hint.text = GameState.t("cutscene_skip")


func _unhandled_input(event: InputEvent) -> void:
	if _is_finished or _is_skipping or _skip_key_held:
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
	var cur_skip_down: bool = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ESCAPE)
	if _skip_key_held:
		if not cur_skip_down:
			_skip_key_held = false
	elif cur_skip_down and not _is_finished and not _is_skipping:
		_skip_cutscene()

	_anim_time += delta
	_update_camera(delta)
	_update_hero_animation(delta)
	_update_cultist_poses()
	_update_environment_anims(delta)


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
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.35)
	var shake_mag: float = _shake_trauma * _shake_trauma * 0.18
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
	if _hero_is_moving:
		_hero_walk_phase += delta * _hero_walk_fps
		_hero_sprite.frame_coords = Vector2i(3, int(_hero_walk_phase) % 4)
	else:
		_hero_walk_phase = 0.0
		_hero_sprite.frame_coords = Vector2i(3, 0)


func _update_cultist_poses() -> void:
	var target_row: int = 4 if _cultist_casting else 0
	for spr: Sprite3D in _cultist_sprites:
		if is_instance_valid(spr):
			spr.frame_coords = Vector2i(3, target_row)


func _update_environment_anims(delta: float) -> void:
	var flame_frame: int = 2 + (int(_anim_time * 10.0) % 6)
	for flame: Sprite3D in _brazier_flames:
		if is_instance_valid(flame):
			flame.frame = flame_frame

	if _monolith_root != null and is_instance_valid(_monolith_root):
		var bob_y: float = sin(_anim_time * 2.2) * 0.06
		var vib := Vector3.ZERO
		if _monolith_vibrating:
			vib = Vector3(randf_range(-0.045, 0.045), randf_range(-0.045, 0.045), 0.0)
		_monolith_root.position = MONOLITH_POS + Vector3(0.0, bob_y, 0.0) + vib
	if _runic_circle != null and is_instance_valid(_runic_circle):
		_runic_circle.rotate_z(delta * (2.6 if _monolith_vibrating else 0.7))

	if _spirit_sprite != null and is_instance_valid(_spirit_sprite):
		_spirit_sprite.frame = int(_anim_time * 7.0) % 5
		if _spirit_floating:
			_spirit_sprite.position = SPIRIT_BASE_POS + Vector3(0.0, sin(_anim_time * 2.4) * 0.08, 0.0)


func _build_diorama() -> void:
	_build_floating_bridge()
	_build_abyss_background()
	_build_bridge_props_and_altar()
	_build_cultists_and_beams()
	_build_hero_and_spirit()


func _build_floating_bridge() -> void:
	var slab_tex: ImageTexture = _make_stone_slab_texture()
	var bridge_mat: StandardMaterial3D = _make_pixel_material(slab_tex, Color(0.95, 0.92, 1.0, 1.0), Vector3(16.0, 4.0, 1.0))

	var bridge := MeshInstance3D.new()
	bridge.name = "SanctumBridge"
	var bm := BoxMesh.new()
	bm.size = Vector3(16.0, 0.6, 3.6)
	bridge.mesh = bm
	bridge.position = Vector3(0.5, -0.3, 0.0)
	bridge.material_override = bridge_mat
	_bridge_layer.add_child(bridge)

	var curb_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var curb_mat: StandardMaterial3D = _make_pixel_material(curb_tex, Color(0.62, 0.58, 0.76, 1.0), Vector3(16.0, 0.5, 1.0))
	for z_pos: float in [-1.7, 1.7]:
		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(16.0, 0.12, 0.16)
		curb.mesh = cm
		curb.position = Vector3(0.5, 0.06, z_pos)
		curb.material_override = curb_mat
		_bridge_layer.add_child(curb)


func _build_abyss_background() -> void:
	var obelisk_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(192, 208, 16, 16))
	var obelisk_mat: StandardMaterial3D = _make_pixel_material(obelisk_tex, Color(0.45, 0.38, 0.58, 1.0), Vector3(1.0, 8.0, 1.0))
	var obelisk_positions: Array[Vector3] = [
		Vector3(-5.0, -1.0, -4.0),
		Vector3(-0.8, -0.8, -4.4),
		Vector3(3.4, -0.9, -4.2),
		Vector3(7.6, -0.7, -3.6),
	]
	for pos: Vector3 in obelisk_positions:
		var ob := MeshInstance3D.new()
		var om := BoxMesh.new()
		om.size = Vector3(0.8, 8.0, 0.8)
		ob.mesh = om
		ob.position = pos
		ob.material_override = obelisk_mat
		_abyss_layer.add_child(ob)

	var embers := CPUParticles3D.new()
	embers.name = "AbyssEmbers"
	embers.position = Vector3(0.5, -3.5, -3.5)
	embers.amount = 42
	embers.lifetime = 5.5
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(9.0, 0.5, 1.0)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 16.0
	embers.gravity = Vector3(0.0, 0.14, 0.0)
	embers.initial_velocity_min = 0.7
	embers.initial_velocity_max = 1.4
	embers.scale_amount_min = 0.06
	embers.scale_amount_max = 0.09

	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	embers.mesh = quad

	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.22, 0.36, 0.85)
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	embers.material_override = ember_mat
	_abyss_layer.add_child(embers)


func _build_bridge_props_and_altar() -> void:
	var stone_tex: ImageTexture = extract_tile_texture(TEX_INTERIOR_FLOOR, Rect2i(16, 16, 16, 16))
	var dark_stone_mat: StandardMaterial3D = _make_pixel_material(stone_tex, Color(0.46, 0.40, 0.58, 1.0), Vector3(1.0, 2.0, 1.0))

	for px: float in [-7.35, -6.25]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.42, 2.15, 0.45)
		pillar.mesh = pm
		pillar.position = Vector3(px, 1.075, -1.35)
		pillar.material_override = dark_stone_mat
		_bridge_layer.add_child(pillar)

	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.75, 0.36, 0.52)
	lintel.mesh = lm
	lintel.position = Vector3(-6.8, 2.28, -1.35)
	lintel.material_override = dark_stone_mat
	_bridge_layer.add_child(lintel)

	for bx: float in [-3.0, 0.0, 3.0]:
		var pedestal := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.52, 0.42)
		pedestal.mesh = bm
		pedestal.position = Vector3(bx, 0.26, -1.35)
		pedestal.material_override = dark_stone_mat
		_bridge_layer.add_child(pedestal)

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
		flame.modulate = Color(1.0, 0.26, 0.32, 1.0)
		flame.position = Vector3(bx, 0.50, -1.35)
		_fx_layer.add_child(flame)
		_brazier_flames.append(flame)

		var brazier_light := OmniLight3D.new()
		brazier_light.position = Vector3(bx, 0.92, -1.25)
		brazier_light.light_color = Color(1.0, 0.24, 0.28, 1.0)
		brazier_light.light_energy = 0.8
		brazier_light.omni_range = 3.5
		_fx_layer.add_child(brazier_light)

	var step1 := MeshInstance3D.new()
	var s1m := BoxMesh.new()
	s1m.size = Vector3(2.2, 0.22, 2.2)
	step1.mesh = s1m
	step1.position = Vector3(6.0, 0.11, 0.0)
	step1.material_override = dark_stone_mat
	_bridge_layer.add_child(step1)

	var step2 := MeshInstance3D.new()
	var s2m := BoxMesh.new()
	s2m.size = Vector3(1.5, 0.23, 1.5)
	step2.mesh = s2m
	step2.position = Vector3(6.0, 0.335, 0.0)
	step2.material_override = dark_stone_mat
	_bridge_layer.add_child(step2)

	_monolith_root = Node3D.new()
	_monolith_root.name = "MonolithRoot"
	_monolith_root.position = MONOLITH_POS
	_fx_layer.add_child(_monolith_root)

	_monolith_label = Label3D.new()
	_monolith_label.text = "[ ]"
	_monolith_label.font = FONT_PIXEL
	_monolith_label.font_size = 72
	_monolith_label.outline_size = 12
	_monolith_label.pixel_size = 0.011
	_monolith_label.modulate = Color(1.0, 0.90, 0.94, 1.0)
	_monolith_label.outline_modulate = Color(0.95, 0.12, 0.32, 1.0)
	_monolith_label.shaded = false
	_monolith_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_monolith_root.add_child(_monolith_label)

	_runic_circle = Sprite3D.new()
	_runic_circle.texture = TEX_MAGIC_CIRCLE
	_runic_circle.hframes = 4
	_runic_circle.frame = 2
	_runic_circle.pixel_size = 0.052
	_runic_circle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_runic_circle.shaded = false
	_runic_circle.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_runic_circle.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_runic_circle.modulate = Color(1.0, 0.22, 0.38, 1.0)
	_runic_circle.position = Vector3(0.0, 0.0, -0.18)
	_monolith_root.add_child(_runic_circle)


func _build_cultists_and_beams() -> void:
	var positions: Array[Vector3] = [
		Vector3(0.5, 0.35, -0.95),
		Vector3(1.9, 0.35, -0.95),
		Vector3(3.3, 0.35, -0.95),
		Vector3(0.8, 0.35, 0.85),
		Vector3(2.2, 0.35, 0.85),
		Vector3(3.6, 0.35, 0.85),
	]
	for idx: int in range(positions.size()):
		var pos: Vector3 = positions[idx]
		var actor := Node3D.new()
		actor.name = "Cultist_%d" % idx
		actor.position = pos
		_actors_layer.add_child(actor)

		var spr := Sprite3D.new()
		spr.texture = TEX_SORCERER_BLACK
		spr.hframes = 4
		spr.vframes = 7
		spr.frame_coords = Vector2i(3, 0)
		spr.pixel_size = SPRITE_PIXEL_SIZE
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = true
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		spr.centered = true
		spr.offset = Vector2(0.0, 8.0)
		spr.position = Vector3(0.0, -0.35, 0.0)
		actor.add_child(spr)
		_cultist_sprites.append(spr)

		var beam_start: Vector3 = pos + Vector3(0.14, 0.05, 0.0)
		var beam_end: Vector3 = MONOLITH_POS
		var beam_diff: Vector3 = beam_end - beam_start
		var beam_len: float = beam_diff.length()

		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.025
		cyl.height = beam_len
		cyl.radial_segments = 8
		beam.mesh = cyl

		var y_axis: Vector3 = beam_diff.normalized()
		var ref_up: Vector3 = Vector3.FORWARD if absf(y_axis.z) < 0.9 else Vector3.RIGHT
		var x_axis: Vector3 = ref_up.cross(y_axis).normalized()
		var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
		beam.transform = Transform3D(Basis(x_axis, y_axis, z_axis), (beam_start + beam_end) * 0.5)

		var beam_mat := StandardMaterial3D.new()
		beam_mat.albedo_color = Color(1.0, 0.16, 0.34, 0.0)
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		beam.material_override = beam_mat
		beam.visible = false
		_fx_layer.add_child(beam)
		_ritual_beams.append(beam)


func _build_hero_and_spirit() -> void:
	_hero_node = Node3D.new()
	_hero_node.name = "Hero"
	_hero_node.position = Vector3(-6.2, 0.35, 0.0)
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

	# Primordial Spirit [ ] positioned lower so 100% of sprite height fits comfortably in Plan 3
	_spirit_sprite = Sprite3D.new()
	_spirit_sprite.name = "PrimordialSpirit"
	_spirit_sprite.texture = TEX_GIANT_SPIRIT
	_spirit_sprite.hframes = 5
	_spirit_sprite.vframes = 1
	_spirit_sprite.frame = 0
	_spirit_sprite.pixel_size = 0.045
	_spirit_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_spirit_sprite.shaded = false
	_spirit_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_spirit_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_spirit_sprite.position = SPIRIT_BASE_POS
	_spirit_sprite.scale = Vector3(0.6, 0.6, 1.0)
	_spirit_sprite.modulate = Color(1.0, 0.82, 0.92, 0.0)
	_spirit_sprite.visible = false
	_actors_layer.add_child(_spirit_sprite)

	_shift_circle_fx = Sprite3D.new()
	_shift_circle_fx.texture = TEX_MAGIC_CIRCLE
	_shift_circle_fx.hframes = 4
	_shift_circle_fx.frame = 1
	_shift_circle_fx.pixel_size = 0.046
	_shift_circle_fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_shift_circle_fx.shaded = false
	_shift_circle_fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_shift_circle_fx.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_shift_circle_fx.modulate = Color(0.45, 0.95, 1.0, 0.0)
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
	_cam_pos = Vector3(-4.8, 2.8, 5.8)
	_cam_target = Vector3(-4.8, 0.65, 0.0)
	_cam_fov = 38.0
	_shake_trauma = 0.0
	_update_camera(0.0)

	_hero_node.position = Vector3(-6.2, 0.35, 0.0)
	_hero_sprite.texture = TEX_INSPECTOR
	_hero_sprite.frame_coords = Vector2i(3, 0)
	_hero_is_moving = false
	_hero_walk_fps = 9.0
	_cultist_casting = false
	_monolith_vibrating = false
	_spirit_floating = false

	_altar_light.light_energy = 1.5
	_shift_flash_light.light_energy = 0.0

	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_top_bar.offset_top = -28.0
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 270.0
	_bottom_bar.offset_bottom = 298.0
	_skip_hint.modulate.a = 0.0


func _run_cutscene_timeline() -> void:
	AudioManager.play_cutscene_music("act2_to_3_sanctum", 0.6)

	_bars_tween = create_tween().set_parallel(true)
	_bars_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bars_tween.tween_property(_top_bar, "offset_top", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_top_bar, "offset_bottom", 28.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_top", 242.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_bottom_bar, "offset_bottom", 270.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_property(_skip_hint, "modulate:a", 1.0, 0.45).set_delay(0.35)

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_timeline_tween = create_tween()
	_timeline_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_timeline_tween.set_parallel(true)

	# --- PLAN 1 (0.0 - 4.5s): Emergence to the Abyss ---
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = true
	)
	_timeline_tween.tween_property(_hero_node, "position", Vector3(-4.2, 0.35, 0.0), 2.1).set_trans(Tween.TRANS_LINEAR)
	_timeline_tween.tween_callback(func() -> void:
		_hero_is_moving = false
	).set_delay(2.1)

	_timeline_tween.tween_property(self, "_cam_pos", Vector3(-3.8, 2.8, 5.8), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(-3.8, 0.65, 0.0), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_timeline_tween.tween_callback(func() -> void:
		AudioManager.play_sfx("ritual_drone", 0.82, -2.5)
		_shake_trauma = 0.38
		_show_hero_alert_emote(1.50)
	).set_delay(2.5)
	_timeline_tween.tween_property(_altar_light, "light_energy", 3.6, 0.35).set_delay(2.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_altar_light, "light_energy", 1.8, 0.90).set_delay(2.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# --- PLAN 2 (4.5 - 10.0s): Epic Pan Along Cultist Ranks & Monolith [ ] ---
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(5.2, 3.0, 6.2), 5.5).set_delay(4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(5.2, 0.85, 0.0), 5.5).set_delay(4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# --- PLAN 3 (10.0 - 15.2s): Ritual Beams & Awakening of Primordial Spirit [ ] ---
	# Framed from (5.4, 2.35, 6.6) at fov=35.0 looking at (5.8, 1.45, 0.0) so 100% of GiantSpirit fits cleanly!
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(5.4, 2.35, 6.6), 3.6).set_delay(10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(5.8, 1.45, 0.0), 3.6).set_delay(10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_property(self, "_cam_fov", 35.0, 3.6).set_delay(10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_timeline_tween.tween_callback(_begin_ritual_channeling).set_delay(10.2)
	_timeline_tween.tween_callback(_awaken_primordial_spirit).set_delay(11.7)

	# --- PLAN 4 (15.2 - 19.4s): Clean Hard Cut to Hero -> SHIFT -> Ninja Sprint ---
	_timeline_tween.tween_callback(_cut_to_hero_closeup).set_delay(15.2)

	_timeline_tween.tween_callback(func() -> void:
		_spawn_passby_static_wave()
		_shake_trauma = 0.42
	).set_delay(15.35)

	_timeline_tween.tween_callback(_trigger_shift_to_ninja).set_delay(16.2)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 5.2, 0.14).set_delay(16.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline_tween.tween_property(_shift_flash_light, "light_energy", 0.0, 0.52).set_delay(16.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_timeline_tween.tween_callback(func() -> void:
		_hero_walk_fps = 14.0
		_hero_is_moving = true
		AudioManager.play_sfx("dash", 1.12, 0.5)
	).set_delay(17.2)
	_timeline_tween.tween_property(_hero_node, "position", Vector3(0.8, 0.35, 0.0), 1.75).set_delay(17.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_timeline_tween.tween_property(self, "_cam_pos", Vector3(1.2, 2.3, 4.8), 1.80).set_delay(17.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_timeline_tween.tween_property(self, "_cam_target", Vector3(1.2, 0.75, 0.0), 1.80).set_delay(17.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	for g_idx: int in range(4):
		var spawn_delay: float = 17.42 + float(g_idx) * 0.28
		_timeline_tween.tween_callback(func() -> void:
			_spawn_ninja_afterimage(g_idx)
		).set_delay(spawn_delay)

	_timeline_tween.tween_callback(func() -> void:
		AudioManager.stop_music(0.55)
	).set_delay(18.8)
	_timeline_tween.tween_property(_fade_rect, "color:a", 1.0, 0.50).set_delay(18.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_timeline_tween.tween_callback(_finish_cutscene).set_delay(19.4)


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


func _begin_ritual_channeling() -> void:
	_cultist_casting = true
	_monolith_vibrating = true
	AudioManager.play_sfx("lantern_revive", 0.85, -1.5)

	for beam: MeshInstance3D in _ritual_beams:
		beam.visible = true
		var mat := beam.material_override as StandardMaterial3D
		if mat != null:
			var b_tw: Tween = _make_aux_tween()
			b_tw.tween_property(mat, "albedo_color:a", 0.85, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _awaken_primordial_spirit() -> void:
	AudioManager.play_cutscene_music("act2_to_3_awakening", 0.8)
	AudioManager.play_sfx("ritual_shatter", 0.90, 0.5)
	AudioManager.play_sfx("boss_death", 0.78, -2.5)
	_shake_trauma = 0.86
	_monolith_vibrating = false

	for beam: MeshInstance3D in _ritual_beams:
		var mat := beam.material_override as StandardMaterial3D
		if mat != null:
			var b_tw: Tween = _make_aux_tween()
			b_tw.tween_property(mat, "albedo_color:a", 0.0, 0.65).set_delay(0.45)

	var light_tw: Tween = _make_aux_tween()
	light_tw.tween_property(_altar_light, "light_energy", 6.5, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	light_tw.tween_property(_altar_light, "light_energy", 2.4, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_spirit_sprite.visible = true
	_spirit_sprite.position = SPIRIT_BASE_POS
	var sp_tw: Tween = _make_aux_tween(true)
	sp_tw.tween_property(_spirit_sprite, "modulate:a", 1.0, 1.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sp_tw.tween_property(_spirit_sprite, "scale", Vector3(1.0, 1.0, 1.0), 1.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sp_tw.set_parallel(false)
	sp_tw.tween_callback(func() -> void:
		if is_instance_valid(_spirit_sprite):
			_spirit_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			_spirit_floating = true
	)

	_spawn_shockwave_ring(Vector3(6.1, 1.15, 0.0))


func _spawn_shockwave_ring(center: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 8
	ring.mesh = tm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.18, 0.55, 0.55)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.material_override = mat
	ring.position = center
	ring.scale = Vector3(0.4, 0.08, 0.4)
	_fx_layer.add_child(ring)

	var r_tw: Tween = _make_aux_tween(true)
	r_tw.tween_property(ring, "scale", Vector3(16.0, 0.15, 16.0), 1.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	r_tw.tween_property(mat, "albedo_color:a", 0.0, 1.45).set_delay(0.35)
	r_tw.set_parallel(false)
	r_tw.tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	)


func _cut_to_hero_closeup() -> void:
	_cam_pos = Vector3(-3.8, 2.1, 4.4)
	_cam_target = Vector3(-3.8, 0.75, 0.0)
	_cam_fov = 32.0
	_update_camera(0.0)


func _spawn_passby_static_wave() -> void:
	var wave := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 2.2, 3.4)
	wave.mesh = bm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.18, 0.42, 0.42)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wave.material_override = mat
	wave.position = Vector3(-0.5, 1.0, 0.0)
	_fx_layer.add_child(wave)

	var w_tw: Tween = _make_aux_tween(true)
	w_tw.tween_property(wave, "position:x", -7.5, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	w_tw.tween_property(mat, "albedo_color:a", 0.0, 0.25).set_delay(0.20)
	w_tw.set_parallel(false)
	w_tw.tween_callback(func() -> void:
		if is_instance_valid(wave):
			wave.queue_free()
	)


func _trigger_shift_to_ninja() -> void:
	AudioManager.play_sfx("phase_switch", 0.96, 1.5)
	AudioManager.play_sfx("shift_unlock", 1.05, -1.0)
	_shake_trauma = 0.34

	_hero_sprite.texture = TEX_NINJA_DARK
	_hero_sprite.frame_coords = Vector2i(3, 0)

	_shift_circle_fx.position = _hero_node.position + Vector3(0.0, 0.04, 0.10)
	_shift_circle_fx.visible = true
	_shift_circle_fx.scale = Vector3(0.5, 0.5, 0.5)
	_shift_circle_fx.modulate = Color(0.45, 0.95, 1.0, 0.95)

	_shift_spark_fx.position = _hero_node.position + Vector3(0.0, 0.06, 0.16)
	_shift_spark_fx.visible = true
	_shift_spark_fx.frame = 0
	_shift_spark_fx.modulate = Color(0.60, 0.96, 1.0, 1.0)

	var fx_tw: Tween = _make_aux_tween(true)
	fx_tw.tween_property(_shift_circle_fx, "scale", Vector3(1.5, 1.5, 1.5), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fx_tw.tween_property(_shift_circle_fx, "modulate:a", 0.0, 0.25).set_delay(0.18)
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
		if is_instance_valid(_shift_circle_fx):
			_shift_circle_fx.visible = false
		if is_instance_valid(_shift_spark_fx):
			_shift_spark_fx.visible = false
	)


func _spawn_ninja_afterimage(index: int) -> void:
	if not is_instance_valid(_hero_node):
		return
	var ghost := Sprite3D.new()
	ghost.texture = TEX_NINJA_DARK
	ghost.hframes = 4
	ghost.vframes = 7
	ghost.frame_coords = _hero_sprite.frame_coords
	ghost.pixel_size = SPRITE_PIXEL_SIZE
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.centered = true
	ghost.offset = Vector2(0.0, 8.0)
	ghost.position = _hero_node.position + Vector3(0.0, -0.35, -0.04)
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
	AudioManager.stop_music(0.20)

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(_finish_cutscene)


func _finish_cutscene() -> void:
	if _is_finished:
		return
	_is_finished = true
	_kill_active_tweens()
	AudioManager.stop_music(0.15)
	cutscene_finished.emit()
	if not is_overlay_mode and not SceneFlow._is_cutscene_playing:
		SceneFlow.load_act(3)


func _make_aux_tween(parallel: bool = false) -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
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

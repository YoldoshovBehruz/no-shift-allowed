extends CanvasLayer
## Interactive visual tutorial overlay with live animated mini-dioramas (480x270, WebGL-safe, runs while paused).

signal tutorial_closed(step_id: String)

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")
const LOCKOUT_DURATION: float = 0.45
const FADE_IN_DURATION: float = 0.20
const FADE_OUT_DURATION: float = 0.14

const TEX_KEY_W: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyW.png")
const TEX_KEY_A: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyA.png")
const TEX_KEY_S: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyS.png")
const TEX_KEY_D: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyD.png")
const TEX_KEY_SPACE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeySpace.png")
const TEX_KEY_K: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyK.png")
const TEX_KEY_L: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyL.png")
const TEX_KEY_SHIFT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyShift.png")
const TEX_MOUSE_LEFT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Mouse/MouseButtonLeft.png")
const TEX_MOUSE_RIGHT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Mouse/MouseButtonRight.png")

const PASTEL_SHEET_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const DARK_SHEET_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")
const STATUE_WALK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Statue/SeparateAnim/Walk.png")
const GOLD_STATUE_WALK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/GoldStatue/SeparateAnim/Walk.png")
const SORCERER_WALK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SorcererBlack/SeparateAnim/Walk.png")
const LANTERN_GREEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/LanternGreen/SpriteSheet.png")
const LANTERN_RED_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/LanternRed/SpriteSheet.png")
const TANUKI_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/GoldRacoon/SpriteSheet.png")
const BOSS_MAYOR_IDLE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantBamboo/Idle.png")

const PASTEL_WEAPON_RAW: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/MagicWand/Sprite.png")
const DARK_WEAPON_RAW: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/Sai/Sprite.png")

const SHURIKEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/Shuriken.png")
const ENERGY_BALL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Projectile/EnergyBall.png")
const FIREBALL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Projectile/Fireball.png")
const SPARK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Spark.png")
const MAGIC_CIRCLE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetWhite.png")
const SPARK2_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark2.png")
const HEART_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Receptacle/Heart.png")

var _is_open: bool = false
var _can_close: bool = false
var _lockout_timer: float = 0.0
var _anim_time: float = 0.0
var _current_step_id: String = ""
var _was_paused_before: bool = false
var _fade_tween: Tween = null

var _pastel_weapon_tex: Texture2D
var _dark_weapon_tex: Texture2D

# Key indicator widgets
var _key_w: TextureRect = null
var _key_a: TextureRect = null
var _key_s: TextureRect = null
var _key_d: TextureRect = null
var _key_space: TextureRect = null
var _key_k: TextureRect = null
var _key_l: TextureRect = null
var _key_shift: Control = null
var _mouse_left: TextureRect = null
var _mouse_right: TextureRect = null
var _shift_hold_bar: ProgressBar = null
var _shift_hold_label: Label = null
var _phase_pill_label: Label = null
var _caps_meter_bar: ProgressBar = null
var _caps_meter_label: Label = null
var _caps_meter_fill: StyleBoxFlat = null
var _shift_hold_fill: StyleBoxFlat = null

# Step 1 ("move_and_dash") diorama nodes
var _d1_hero: Sprite2D = null
var _d1_shadow: ColorRect = null
var _d1_ghosts: Array[Sprite2D] = []
var _d1_shuriken: Sprite2D = null
var _d1_dodge_spark: Sprite2D = null

# Step 2 ("combat_shoot") diorama nodes
var _d2_hero: Sprite2D = null
var _d2_weapon: Sprite2D = null
var _d2_muzzle: Sprite2D = null
var _d2_dummy: Sprite2D = null
var _d2_dummy_hp_fill: ColorRect = null
var _d2_bullets: Array[Sprite2D] = []
var _d2_hit_sparks: Array[Sprite2D] = []

# Step 3 ("phase_shift") diorama nodes
var _d3_hero: Sprite2D = null
var _d3_weapon: Sprite2D = null
var _d3_magic_circle: Sprite2D = null
var _d3_transform_flash: Sprite2D = null
var _d3_absorb_ring: Line2D = null
var _d3_enemy: Sprite2D = null
var _d3_enemy_bullets: Array[Sprite2D] = []
var _d3_player_bullets: Array[Sprite2D] = []

# Step 4 ("caps_burst") diorama nodes
var _d4_hero: Sprite2D = null
var _d4_enemy: Sprite2D = null
var _d4_shield_ring: Line2D = null
var _d4_bullets: Array[Sprite2D] = []
var _d4_bullet_pops: Array[Sprite2D] = []
var _d4_shockwave: Line2D = null
var _d4_burst_flash: Sprite2D = null
var _d4_heal_heart: Sprite2D = null
var _d4_heal_label: Label = null

# Step 5 ("phase_immunity") diorama nodes
var _d5_status_label: Label = null
var _d5_hero: Sprite2D = null
var _d5_weapon: Sprite2D = null
var _d5_charge_ring: Line2D = null
var _d5_magic_circle: Sprite2D = null
var _d5_transform_flash: Sprite2D = null
var _d5_enemy: Sprite2D = null
var _d5_enemy_aura: Line2D = null
var _d5_shield_ring: Line2D = null
var _d5_immune_label: Label = null
var _d5_x_mark: Node2D = null
var _d5_check_mark: Line2D = null
var _d5_death_flash: Sprite2D = null
var _d5_bullets: Array[Sprite2D] = []
var _d5_hit_sparks: Array[Sprite2D] = []

# Step 6 ("special_enemies") animated row icons
var _special_rows_container: VBoxContainer = null
var _sp_twin_pastel: Sprite2D = null
var _sp_twin_dark: Sprite2D = null
var _sp_twin_link: Line2D = null
var _sp_tanuki: Sprite2D = null
var _sp_tanuki_spark: Sprite2D = null
var _sp_boss: Sprite2D = null
var _sp_boss_aura: Line2D = null

@onready var _backdrop: ColorRect = $Backdrop
@onready var _center_container: CenterContainer = $CenterContainer
@onready var _card: PanelContainer = $CenterContainer/Card
@onready var _title_label: Label = $CenterContainer/Card/Margin/VBox/TitleLabel
@onready var _content_row: HBoxContainer = $CenterContainer/Card/Margin/VBox/ContentRow
@onready var _keys_panel: VBoxContainer = $CenterContainer/Card/Margin/VBox/ContentRow/KeysPanel
@onready var _diorama_frame: PanelContainer = $CenterContainer/Card/Margin/VBox/ContentRow/DioramaFrame
@onready var _floor_bg: ColorRect = $CenterContainer/Card/Margin/VBox/ContentRow/DioramaFrame/DioramaClip/FloorBg
@onready var _floor_grid: Node2D = $CenterContainer/Card/Margin/VBox/ContentRow/DioramaFrame/DioramaClip/FloorGrid
@onready var _diorama_stage: Node2D = $CenterContainer/Card/Margin/VBox/ContentRow/DioramaFrame/DioramaClip/DioramaStage
@onready var _caption_label: Label = $CenterContainer/Card/Margin/VBox/CaptionLabel
@onready var _continue_label: Label = $CenterContainer/Card/Margin/VBox/ContinueLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false

	_pastel_weapon_tex = _make_horizontal_weapon_tex(PASTEL_WEAPON_RAW)
	_dark_weapon_tex = _make_horizontal_weapon_tex(DARK_WEAPON_RAW)
	_apply_card_styling()
	_build_floor_grid()

	_special_rows_container = VBoxContainer.new()
	_special_rows_container.name = "SpecialRowsContainer"
	_special_rows_container.visible = false
	_special_rows_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_special_rows_container.custom_minimum_size = Vector2(360.0, 0.0)
	_special_rows_container.add_theme_constant_override("separation", 6)
	_special_rows_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_special_rows_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_content_row.add_child(_special_rows_container)

	GameState.language_changed.connect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	if _is_open and not _current_step_id.is_empty():
		_setup_step(_current_step_id)
		_update_active_diorama(_anim_time)


func is_open() -> bool:
	return _is_open


func show_tutorial(step_id: String, force: bool = false) -> void:
	if not force and bool(GameState.shown_tutorials.get(step_id, false)):
		return

	if _is_open:
		force_close()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	GameState.shown_tutorials[step_id] = true
	_current_step_id = step_id
	_is_open = true
	_can_close = false
	_lockout_timer = LOCKOUT_DURATION
	_anim_time = 0.0

	_was_paused_before = get_tree().paused
	get_tree().paused = true

	_setup_step(step_id)
	_update_active_diorama(0.0)

	_backdrop.modulate.a = 0.0
	_center_container.modulate.a = 0.0
	_continue_label.modulate.a = 0.50
	visible = true

	AudioManager.play_sfx("ui_open", 1.0, -2.0)

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(_backdrop, "modulate:a", 1.0, FADE_IN_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_property(_center_container, "modulate:a", 1.0, FADE_IN_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tutorial_closed


func force_close() -> void:
	if not _is_open:
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var closed_id: String = _current_step_id
	_is_open = false
	_can_close = false
	_current_step_id = ""
	visible = false
	_clear_diorama()
	if get_tree() != null:
		get_tree().paused = _was_paused_before
	tutorial_closed.emit(closed_id)


func _process(delta: float) -> void:
	if not _is_open:
		return

	if not _can_close:
		_lockout_timer -= delta
		if _lockout_timer <= 0.0:
			_lockout_timer = 0.0
			_can_close = true
		else:
			_continue_label.modulate.a = 0.50

	_anim_time += delta
	if _can_close:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 5.2)
		_continue_label.modulate.a = lerpf(0.65, 1.0, pulse)

	_update_active_diorama(_anim_time)


func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	var is_close_key: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER:
			is_close_key = true

	if is_close_key or event.is_action_pressed("ui_accept") or event.is_action_pressed("dash"):
		get_viewport().set_input_as_handled()
		if _can_close:
			_close_tutorial()
		return

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("shoot") or event.is_action_pressed("phase_shift") or event.is_action_pressed("caps_burst"):
		get_viewport().set_input_as_handled()


func _close_tutorial() -> void:
	if not _is_open:
		return
	_is_open = false
	_can_close = false
	var closed_id: String = _current_step_id
	_current_step_id = ""

	AudioManager.play_sfx("ui_click", 1.0, -2.0)

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(_backdrop, "modulate:a", 0.0, FADE_OUT_DURATION)
	_fade_tween.tween_property(_center_container, "modulate:a", 0.0, FADE_OUT_DURATION)
	await _fade_tween.finished

	if not is_inside_tree():
		return

	visible = false
	_clear_diorama()
	get_tree().paused = _was_paused_before
	tutorial_closed.emit(closed_id)


func _apply_card_styling() -> void:
	_backdrop.color = Color(0.03, 0.02, 0.06, 0.86)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.08, 0.06, 0.13, 0.97)
	card_style.border_color = Color(0.95, 0.85, 0.92, 1.0)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(0)
	_card.add_theme_stylebox_override("panel", card_style)

	var diorama_style := StyleBoxFlat.new()
	diorama_style.bg_color = Color(0.05, 0.04, 0.09, 1.0)
	diorama_style.border_color = Color(0.58, 0.65, 0.85, 0.95)
	diorama_style.set_border_width_all(1)
	diorama_style.content_margin_left = 1.0
	diorama_style.content_margin_right = 1.0
	diorama_style.content_margin_top = 1.0
	diorama_style.content_margin_bottom = 1.0
	_diorama_frame.add_theme_stylebox_override("panel", diorama_style)

	_title_label.add_theme_font_override("font", PIXEL_FONT)
	_title_label.add_theme_font_size_override("font_size", 16)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.878, 0.4, 1.0))
	_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_caption_label.add_theme_font_override("font", PIXEL_FONT)
	_caption_label.add_theme_font_size_override("font_size", 16)
	_caption_label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0, 1.0))
	_caption_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_continue_label.add_theme_font_override("font", PIXEL_FONT)
	_continue_label.add_theme_font_size_override("font_size", 16)
	_continue_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 1.0))
	_continue_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_continue_label.add_theme_constant_override("outline_size", 1)
	_continue_label.text = GameState.tc("tut_continue")
	_continue_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _build_floor_grid() -> void:
	var horizon := ColorRect.new()
	horizon.position = Vector2.ZERO
	horizon.size = Vector2(180.0, 16.0)
	horizon.color = Color(0.04, 0.03, 0.08, 0.65)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_grid.add_child(horizon)

	var horizon_line := ColorRect.new()
	horizon_line.position = Vector2(0.0, 16.0)
	horizon_line.size = Vector2(180.0, 1.0)
	horizon_line.color = Color(1.0, 1.0, 1.0, 0.12)
	horizon_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_grid.add_child(horizon_line)

	for row: int in range(1, 5):
		for col: int in range(10):
			if (row + col) % 2 == 0:
				var tile := ColorRect.new()
				tile.position = Vector2(float(col) * 18.0, 17.0 + float(row - 1) * 17.0)
				tile.size = Vector2(18.0, 17.0)
				tile.color = Color(1.0, 1.0, 1.0, 0.035)
				tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_floor_grid.add_child(tile)


func _clear_diorama() -> void:
	for child: Node in _keys_panel.get_children():
		child.queue_free()
	for child: Node in _diorama_stage.get_children():
		child.queue_free()
	if _special_rows_container != null:
		for child: Node in _special_rows_container.get_children():
			child.queue_free()

	_key_w = null
	_key_a = null
	_key_s = null
	_key_d = null
	_key_space = null
	_key_k = null
	_key_l = null
	_key_shift = null
	_mouse_left = null
	_mouse_right = null
	_shift_hold_bar = null
	_shift_hold_label = null
	_phase_pill_label = null
	_caps_meter_bar = null
	_caps_meter_label = null
	_caps_meter_fill = null
	_shift_hold_fill = null

	_d1_hero = null
	_d1_shadow = null
	_d1_ghosts.clear()
	_d1_shuriken = null
	_d1_dodge_spark = null

	_d2_hero = null
	_d2_weapon = null
	_d2_muzzle = null
	_d2_dummy = null
	_d2_dummy_hp_fill = null
	_d2_bullets.clear()
	_d2_hit_sparks.clear()

	_d3_hero = null
	_d3_weapon = null
	_d3_magic_circle = null
	_d3_transform_flash = null
	_d3_absorb_ring = null
	_d3_enemy = null
	_d3_enemy_bullets.clear()
	_d3_player_bullets.clear()

	_d4_hero = null
	_d4_enemy = null
	_d4_shield_ring = null
	_d4_bullets.clear()
	_d4_bullet_pops.clear()
	_d4_shockwave = null
	_d4_burst_flash = null
	_d4_heal_heart = null
	_d4_heal_label = null

	_d5_status_label = null
	_d5_hero = null
	_d5_weapon = null
	_d5_charge_ring = null
	_d5_magic_circle = null
	_d5_transform_flash = null
	_d5_enemy = null
	_d5_enemy_aura = null
	_d5_shield_ring = null
	_d5_immune_label = null
	_d5_x_mark = null
	_d5_check_mark = null
	_d5_death_flash = null
	_d5_bullets.clear()
	_d5_hit_sparks.clear()

	_sp_twin_pastel = null
	_sp_twin_dark = null
	_sp_twin_link = null
	_sp_tanuki = null
	_sp_tanuki_spark = null
	_sp_boss = null
	_sp_boss_aura = null


func _setup_step(step_id: String) -> void:
	_clear_diorama()
	_keys_panel.visible = true
	_diorama_frame.visible = true
	_caption_label.visible = true
	if _special_rows_container != null:
		_special_rows_container.visible = false
	_keys_panel.add_theme_constant_override("separation", 3)
	_continue_label.text = GameState.tc("tut_continue")

	match step_id:
		"move_and_dash":
			_title_label.text = GameState.tc("tut_move_title")
			_caption_label.text = GameState.tc("tut_move_caption")
			_floor_bg.color = Color(0.10, 0.14, 0.12, 1.0)
			_setup_move_and_dash()
		"combat_shoot":
			_title_label.text = GameState.tc("tut_shoot_title")
			_caption_label.text = GameState.tc("tut_shoot_caption")
			_floor_bg.color = Color(0.10, 0.13, 0.16, 1.0)
			_setup_combat_shoot()
		"phase_shift":
			_title_label.text = GameState.tc("tut_shift_title")
			_caption_label.text = GameState.tc("tut_shift_caption")
			_floor_bg.color = Color(0.10, 0.13, 0.19, 1.0)
			_setup_phase_shift()
		"caps_burst":
			_title_label.text = GameState.tc("tut_caps_title")
			_caption_label.text = GameState.tc("tut_caps_caption")
			_floor_bg.color = Color(0.14, 0.08, 0.14, 1.0)
			_setup_caps_burst()
		"phase_immunity":
			_title_label.text = GameState.tc("tut_immunity_title")
			_caption_label.text = GameState.tc("tut_immunity_caption")
			_floor_bg.color = Color(0.10, 0.13, 0.19, 1.0)
			_setup_phase_immunity()
		"special_enemies":
			_title_label.text = GameState.tc("tut_special_title")
			_keys_panel.visible = false
			_diorama_frame.visible = false
			_caption_label.visible = false
			if _special_rows_container != null:
				_special_rows_container.visible = true
			_setup_special_enemies()
		_:
			_title_label.text = GameState.tc("tut_default_title")
			_caption_label.text = GameState.censor_text(step_id)
			_floor_bg.color = Color(0.09, 0.08, 0.14, 1.0)


func _setup_move_and_dash() -> void:
	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys_panel.add_child(top_row)
	_key_w = _make_key_icon(TEX_KEY_W, 2)
	top_row.add_child(_key_w)

	var wasd_row := HBoxContainer.new()
	wasd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wasd_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wasd_row.add_theme_constant_override("separation", 3)
	_keys_panel.add_child(wasd_row)
	_key_a = _make_key_icon(TEX_KEY_A, 2)
	_key_s = _make_key_icon(TEX_KEY_S, 2)
	_key_d = _make_key_icon(TEX_KEY_D, 2)
	wasd_row.add_child(_key_a)
	wasd_row.add_child(_key_s)
	wasd_row.add_child(_key_d)

	var space_row := HBoxContainer.new()
	space_row.alignment = BoxContainer.ALIGNMENT_CENTER
	space_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys_panel.add_child(space_row)
	_key_space = _make_key_icon(TEX_KEY_SPACE, 2)
	space_row.add_child(_key_space)

	_d1_shadow = _make_ground_shadow()
	_diorama_stage.add_child(_d1_shadow)

	for i: int in range(3):
		var ghost := _make_sprite(PASTEL_SHEET_TEX, 4, 7)
		ghost.frame_coords = Vector2i(3, 1)
		ghost.visible = false
		ghost.z_index = 1
		_diorama_stage.add_child(ghost)
		_d1_ghosts.append(ghost)

	_d1_hero = _make_sprite(PASTEL_SHEET_TEX, 4, 7)
	_d1_hero.z_index = 3
	_diorama_stage.add_child(_d1_hero)

	_d1_shuriken = _make_sprite(SHURIKEN_TEX, 1, 1)
	_d1_shuriken.modulate = Color(1.3, 0.5, 0.6, 1.0)
	_d1_shuriken.z_index = 4
	_diorama_stage.add_child(_d1_shuriken)

	_d1_dodge_spark = _make_sprite(SPARK2_TEX, 5, 1)
	_d1_dodge_spark.visible = false
	_d1_dodge_spark.z_index = 5
	_diorama_stage.add_child(_d1_dodge_spark)


func _setup_combat_shoot() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_keys_panel.add_child(row)

	var k_col := VBoxContainer.new()
	k_col.alignment = BoxContainer.ALIGNMENT_CENTER
	k_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	k_col.add_theme_constant_override("separation", 2)
	row.add_child(k_col)
	_key_k = _make_key_icon(TEX_KEY_K, 2)
	k_col.add_child(_key_k)
	k_col.add_child(_make_mini_label(GameState.t("tut_auto"), Color(0.75, 0.85, 0.95, 1.0)))

	var or_lbl := _make_mini_label(GameState.t("tut_or"), Color(0.7, 0.72, 0.8, 1.0))
	or_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(or_lbl)

	var m_col := VBoxContainer.new()
	m_col.alignment = BoxContainer.ALIGNMENT_CENTER
	m_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m_col.add_theme_constant_override("separation", 2)
	row.add_child(m_col)
	_mouse_left = _make_key_icon(TEX_MOUSE_LEFT, 2)
	m_col.add_child(_mouse_left)
	m_col.add_child(_make_mini_label(GameState.t("tut_lmb"), Color(0.95, 0.9, 0.68, 1.0)))

	var hero_shadow := _make_ground_shadow()
	hero_shadow.position = Vector2(36.0, 56.0)
	_diorama_stage.add_child(hero_shadow)

	var dummy_shadow := _make_ground_shadow()
	dummy_shadow.position = Vector2(140.0, 56.0)
	_diorama_stage.add_child(dummy_shadow)

	_d2_hero = _make_sprite(PASTEL_SHEET_TEX, 4, 7, Vector2(36.0, 50.0))
	_d2_hero.frame_coords = Vector2i(3, 0)
	_d2_hero.z_index = 2
	_diorama_stage.add_child(_d2_hero)

	_d2_weapon = _make_sprite(_pastel_weapon_tex, 1, 1, Vector2(44.0, 52.0))
	_d2_weapon.modulate = Color(0.95, 1.08, 1.18, 1.0)
	_d2_weapon.z_index = 3
	_diorama_stage.add_child(_d2_weapon)

	_d2_muzzle = _make_sprite(SPARK_TEX, 7, 1, Vector2(54.0, 52.0))
	_d2_muzzle.visible = false
	_d2_muzzle.z_index = 4
	_diorama_stage.add_child(_d2_muzzle)

	_d2_dummy = _make_sprite(STATUE_WALK_TEX, 4, 4, Vector2(140.0, 50.0))
	_d2_dummy.frame_coords = Vector2i(2, 0)
	_d2_dummy.modulate = Color(0.75, 0.95, 1.15, 1.0)
	_d2_dummy.z_index = 2
	_diorama_stage.add_child(_d2_dummy)

	var hp_bg := ColorRect.new()
	hp_bg.position = Vector2(130.0, 34.0)
	hp_bg.size = Vector2(20.0, 3.0)
	hp_bg.color = Color(0.08, 0.08, 0.12, 0.9)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diorama_stage.add_child(hp_bg)

	_d2_dummy_hp_fill = ColorRect.new()
	_d2_dummy_hp_fill.position = Vector2.ZERO
	_d2_dummy_hp_fill.size = Vector2(20.0, 3.0)
	_d2_dummy_hp_fill.color = Color(0.45, 0.95, 1.0, 1.0)
	_d2_dummy_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_d2_dummy_hp_fill)

	for i: int in range(4):
		var b_tex: Texture2D = ENERGY_BALL_TEX if i % 2 == 0 else FIREBALL_TEX
		var b := _make_sprite(b_tex, 4, 1)
		b.rotation = PI * 0.5 if i % 2 == 0 else PI * 0.25
		b.modulate = Color(0.95, 1.35, 1.45, 1.0) if i % 2 == 0 else Color(1.35, 1.25, 0.85, 1.0)
		b.visible = false
		b.z_index = 4
		_diorama_stage.add_child(b)
		_d2_bullets.append(b)

		var hs := _make_sprite(SPARK2_TEX, 5, 1)
		hs.visible = false
		hs.z_index = 5
		_diorama_stage.add_child(hs)
		_d2_hit_sparks.append(hs)


func _make_shift_key_row() -> HBoxContainer:
	var shift_row := HBoxContainer.new()
	shift_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shift_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_row.add_theme_constant_override("separation", 6)

	if GameState.is_shift_unlocked:
		_key_shift = _make_key_icon(TEX_KEY_SHIFT, 2)
		shift_row.add_child(_key_shift)
		var shift_lbl := _make_mini_label(GameState.censor_text("SHIFT"), Color(1.0, 0.88, 0.45, 1.0))
		shift_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		shift_row.add_child(shift_lbl)
	else:
		var censored_badge := PanelContainer.new()
		censored_badge.custom_minimum_size = Vector2(56.0, 24.0)
		censored_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		censored_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		censored_badge.pivot_offset = Vector2(28.0, 12.0)
		censored_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		censored_badge.modulate = Color(0.72, 0.75, 0.85, 0.85)
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color(0.08, 0.07, 0.14, 0.96)
		badge_style.border_color = Color(0.65, 0.7, 0.85, 0.95)
		badge_style.set_border_width_all(1)
		badge_style.content_margin_left = 6
		badge_style.content_margin_right = 6
		badge_style.content_margin_top = 1
		badge_style.content_margin_bottom = 1
		censored_badge.add_theme_stylebox_override("panel", badge_style)
		var badge_lbl := _make_mini_label(" %s " % GameState.censor_text("SHIFT"), Color(1.0, 0.88, 0.45, 1.0))
		censored_badge.add_child(badge_lbl)
		_key_shift = censored_badge
		shift_row.add_child(_key_shift)

	return shift_row


func _setup_phase_shift() -> void:
	_keys_panel.add_theme_constant_override("separation", 2)
	_keys_panel.add_child(_make_shift_key_row())

	var bar_pack: Dictionary = _make_mini_bar(Color(0.45, 0.92, 1.0, 1.0), 3.0)
	_shift_hold_bar = bar_pack["bar"] as ProgressBar
	_shift_hold_fill = bar_pack["fill"] as StyleBoxFlat
	_keys_panel.add_child(_shift_hold_bar)

	_shift_hold_label = _make_mini_label(GameState.t("tut_hold_zero"), Color(0.85, 0.92, 1.0, 1.0))
	_keys_panel.add_child(_shift_hold_label)

	_phase_pill_label = _make_mini_label(GameState.t("tut_phase_pastel"), Color(0.5, 0.95, 1.0, 1.0))
	_keys_panel.add_child(_phase_pill_label)

	var caps_pack: Dictionary = _make_mini_bar(Color(0.95, 0.45, 0.82, 1.0), 100.0)
	_caps_meter_bar = caps_pack["bar"] as ProgressBar
	_caps_meter_fill = caps_pack["fill"] as StyleBoxFlat
	_keys_panel.add_child(_caps_meter_bar)

	var hero_shadow := _make_ground_shadow()
	hero_shadow.position = Vector2(46.0, 56.0)
	_diorama_stage.add_child(hero_shadow)

	var enemy_shadow := _make_ground_shadow()
	enemy_shadow.position = Vector2(142.0, 56.0)
	_diorama_stage.add_child(enemy_shadow)

	_d3_magic_circle = _make_sprite(MAGIC_CIRCLE_TEX, 4, 1, Vector2(46.0, 53.0))
	_d3_magic_circle.visible = false
	_d3_magic_circle.z_index = 1
	_diorama_stage.add_child(_d3_magic_circle)

	_d3_absorb_ring = _make_circle_line(12.0, 20, 1.6, Color(0.45, 0.95, 1.0, 0.9))
	_d3_absorb_ring.position = Vector2(46.0, 49.0)
	_d3_absorb_ring.visible = false
	_d3_absorb_ring.z_index = 4
	_diorama_stage.add_child(_d3_absorb_ring)

	_d3_hero = _make_sprite(PASTEL_SHEET_TEX, 4, 7, Vector2(46.0, 50.0))
	_d3_hero.frame_coords = Vector2i(3, 0)
	_d3_hero.z_index = 2
	_diorama_stage.add_child(_d3_hero)

	_d3_weapon = _make_sprite(_pastel_weapon_tex, 1, 1, Vector2(54.0, 52.0))
	_d3_weapon.z_index = 3
	_diorama_stage.add_child(_d3_weapon)

	_d3_transform_flash = _make_sprite(SPARK2_TEX, 5, 1, Vector2(46.0, 48.0))
	_d3_transform_flash.visible = false
	_d3_transform_flash.z_index = 5
	_diorama_stage.add_child(_d3_transform_flash)

	_d3_enemy = _make_sprite(STATUE_WALK_TEX, 4, 4, Vector2(142.0, 50.0))
	_d3_enemy.frame_coords = Vector2i(2, 0)
	_d3_enemy.z_index = 2
	_diorama_stage.add_child(_d3_enemy)

	for _i: int in range(3):
		var eb := _make_sprite(ENERGY_BALL_TEX, 4, 1)
		eb.visible = false
		eb.z_index = 3
		_diorama_stage.add_child(eb)
		_d3_enemy_bullets.append(eb)

	for _i: int in range(2):
		var pb := _make_sprite(ENERGY_BALL_TEX, 4, 1)
		pb.visible = false
		pb.z_index = 3
		_diorama_stage.add_child(pb)
		_d3_player_bullets.append(pb)


func _setup_caps_burst() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_keys_panel.add_child(row)

	var l_col := VBoxContainer.new()
	l_col.alignment = BoxContainer.ALIGNMENT_CENTER
	l_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l_col.add_theme_constant_override("separation", 2)
	row.add_child(l_col)
	_key_l = _make_key_icon(TEX_KEY_L, 2)
	l_col.add_child(_key_l)
	l_col.add_child(_make_mini_label("[L]", Color(1.0, 0.88, 0.45, 1.0)))

	var or_lbl := _make_mini_label(GameState.t("tut_or"), Color(0.7, 0.72, 0.8, 1.0))
	or_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(or_lbl)

	var m_col := VBoxContainer.new()
	m_col.alignment = BoxContainer.ALIGNMENT_CENTER
	m_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m_col.add_theme_constant_override("separation", 2)
	row.add_child(m_col)
	_mouse_right = _make_key_icon(TEX_MOUSE_RIGHT, 2)
	m_col.add_child(_mouse_right)
	m_col.add_child(_make_mini_label(GameState.t("tut_rmb"), Color(1.0, 0.88, 0.45, 1.0)))

	var caps_pack: Dictionary = _make_mini_bar(Color(1.0, 0.85, 0.35, 1.0), 100.0)
	_caps_meter_bar = caps_pack["bar"] as ProgressBar
	_caps_meter_fill = caps_pack["fill"] as StyleBoxFlat
	_caps_meter_bar.value = 100.0
	_keys_panel.add_child(_caps_meter_bar)

	_caps_meter_label = _make_mini_label("CAPS: 100%", Color(1.0, 0.9, 0.45, 1.0))
	_keys_panel.add_child(_caps_meter_label)

	var hero_shadow := _make_ground_shadow()
	hero_shadow.position = Vector2(62.0, 56.0)
	_diorama_stage.add_child(hero_shadow)

	var enemy_shadow := _make_ground_shadow()
	enemy_shadow.position = Vector2(146.0, 56.0)
	_diorama_stage.add_child(enemy_shadow)

	_d4_hero = _make_sprite(DARK_SHEET_TEX, 4, 7, Vector2(62.0, 50.0))
	_d4_hero.frame_coords = Vector2i(3, 0)
	_d4_hero.z_index = 2
	_diorama_stage.add_child(_d4_hero)

	_d4_enemy = _make_sprite(GOLD_STATUE_WALK_TEX, 4, 4, Vector2(146.0, 50.0))
	_d4_enemy.frame_coords = Vector2i(2, 0)
	_d4_enemy.z_index = 2
	_diorama_stage.add_child(_d4_enemy)

	_d4_shield_ring = _make_circle_line(12.0, 8, 1.8, Color(0.75, 0.35, 1.0, 0.95))
	_d4_shield_ring.position = Vector2(146.0, 49.0)
	_d4_shield_ring.z_index = 3
	_diorama_stage.add_child(_d4_shield_ring)

	_d4_shockwave = _make_circle_line(12.0, 24, 2.5, Color(1.0, 0.95, 0.5, 0.95))
	_d4_shockwave.position = Vector2(62.0, 50.0)
	_d4_shockwave.visible = false
	_d4_shockwave.z_index = 4
	_diorama_stage.add_child(_d4_shockwave)

	_d4_burst_flash = _make_sprite(SPARK2_TEX, 5, 1, Vector2(62.0, 48.0))
	_d4_burst_flash.visible = false
	_d4_burst_flash.z_index = 5
	_diorama_stage.add_child(_d4_burst_flash)

	for i: int in range(8):
		var is_blue: bool = i % 2 == 0
		var b := _make_sprite(ENERGY_BALL_TEX if is_blue else FIREBALL_TEX, 4, 1)
		b.modulate = Color(0.7, 1.15, 1.4, 1.0) if is_blue else Color(1.35, 0.5, 0.55, 1.0)
		b.z_index = 3
		_diorama_stage.add_child(b)
		_d4_bullets.append(b)

		var pop := _make_sprite(SPARK_TEX, 7, 1)
		pop.visible = false
		pop.z_index = 4
		_diorama_stage.add_child(pop)
		_d4_bullet_pops.append(pop)

	_d4_heal_heart = _make_sprite(HEART_TEX, 5, 1, Vector2(50.0, 36.0))
	_d4_heal_heart.frame = 4
	_d4_heal_heart.scale = Vector2(0.85, 0.85)
	_d4_heal_heart.modulate = Color(0.35, 1.45, 0.55, 1.0)
	_d4_heal_heart.visible = false
	_d4_heal_heart.z_index = 6
	_diorama_stage.add_child(_d4_heal_heart)

	_d4_heal_label = _make_mini_label("+1 HP", Color(0.45, 1.0, 0.58, 1.0))
	_d4_heal_label.position = Vector2(56.0, 26.0)
	_d4_heal_label.visible = false
	_d4_heal_label.z_index = 6
	_diorama_stage.add_child(_d4_heal_label)


func _setup_phase_immunity() -> void:
	_keys_panel.add_theme_constant_override("separation", 3)
	_keys_panel.add_child(_make_shift_key_row())

	var bar_pack: Dictionary = _make_mini_bar(Color(0.95, 0.40, 0.65, 1.0), 1.0)
	_shift_hold_bar = bar_pack["bar"] as ProgressBar
	_shift_hold_fill = bar_pack["fill"] as StyleBoxFlat
	_keys_panel.add_child(_shift_hold_bar)

	_phase_pill_label = _make_mini_label(GameState.t("tut_phase_pastel"), Color(0.5, 0.95, 1.0, 1.0))
	_keys_panel.add_child(_phase_pill_label)

	_d5_status_label = _make_mini_label(GameState.tc("tut_immunity_wrong"), Color(1.0, 0.40, 0.45, 1.0))
	_keys_panel.add_child(_d5_status_label)

	var hero_shadow := _make_ground_shadow()
	hero_shadow.position = Vector2(37.0, 58.0)
	_diorama_stage.add_child(hero_shadow)

	var enemy_shadow := _make_ground_shadow()
	enemy_shadow.position = Vector2(133.0, 58.0)
	_diorama_stage.add_child(enemy_shadow)

	_d5_magic_circle = _make_sprite(MAGIC_CIRCLE_TEX, 4, 1, Vector2(42.0, 55.0))
	_d5_magic_circle.visible = false
	_d5_magic_circle.z_index = 1
	_diorama_stage.add_child(_d5_magic_circle)

	_d5_charge_ring = _make_circle_line(14.0, 20, 1.8, Color(1.0, 0.45, 0.78, 0.95))
	_d5_charge_ring.position = Vector2(42.0, 51.0)
	_d5_charge_ring.visible = false
	_d5_charge_ring.z_index = 4
	_diorama_stage.add_child(_d5_charge_ring)

	_d5_hero = _make_sprite(PASTEL_SHEET_TEX, 4, 7, Vector2(42.0, 52.0))
	_d5_hero.frame_coords = Vector2i(3, 0)
	_d5_hero.z_index = 2
	_diorama_stage.add_child(_d5_hero)

	_d5_weapon = _make_sprite(_pastel_weapon_tex, 1, 1, Vector2(50.0, 54.0))
	_d5_weapon.z_index = 3
	_diorama_stage.add_child(_d5_weapon)

	_d5_transform_flash = _make_sprite(SPARK2_TEX, 5, 1, Vector2(42.0, 50.0))
	_d5_transform_flash.visible = false
	_d5_transform_flash.z_index = 5
	_diorama_stage.add_child(_d5_transform_flash)

	_d5_enemy_aura = _make_circle_line(11.5, 20, 1.8, Color(1.0, 0.22, 0.42, 0.88))
	_d5_enemy_aura.position = Vector2(138.0, 52.0)
	_d5_enemy_aura.z_index = 1
	_diorama_stage.add_child(_d5_enemy_aura)

	_d5_enemy = _make_sprite(SORCERER_WALK_TEX, 4, 4, Vector2(138.0, 52.0))
	_d5_enemy.frame_coords = Vector2i(2, 0)
	_d5_enemy.modulate = Color(1.35, 0.45, 0.62, 1.0)
	_d5_enemy.z_index = 2
	_diorama_stage.add_child(_d5_enemy)

	_d5_shield_ring = _make_circle_line(13.0, 14, 2.0, Color(0.75, 0.80, 0.90, 0.95))
	_d5_shield_ring.position = Vector2(138.0, 52.0)
	_d5_shield_ring.visible = false
	_d5_shield_ring.z_index = 4
	_diorama_stage.add_child(_d5_shield_ring)

	_d5_death_flash = _make_sprite(SPARK2_TEX, 5, 1, Vector2(138.0, 50.0))
	_d5_death_flash.visible = false
	_d5_death_flash.z_index = 5
	_diorama_stage.add_child(_d5_death_flash)

	_d5_immune_label = _make_mini_label(GameState.t("tut_immune_zero"), Color(1.0, 0.35, 0.42, 1.0))
	_d5_immune_label.custom_minimum_size = Vector2(90.0, 18.0)
	_d5_immune_label.size = Vector2(90.0, 18.0)
	_d5_immune_label.position = Vector2(90.0, 16.0)
	_d5_immune_label.visible = false
	_d5_immune_label.z_index = 6
	_diorama_stage.add_child(_d5_immune_label)

	_d5_x_mark = Node2D.new()
	_d5_x_mark.position = Vector2(138.0, 34.0)
	_d5_x_mark.visible = false
	_d5_x_mark.z_index = 6
	var x_line1 := Line2D.new()
	x_line1.width = 2.2
	x_line1.default_color = Color(1.0, 0.28, 0.35, 1.0)
	x_line1.points = PackedVector2Array([Vector2(-4.0, -4.0), Vector2(4.0, 4.0)])
	_d5_x_mark.add_child(x_line1)
	var x_line2 := Line2D.new()
	x_line2.width = 2.2
	x_line2.default_color = Color(1.0, 0.28, 0.35, 1.0)
	x_line2.points = PackedVector2Array([Vector2(-4.0, 4.0), Vector2(4.0, -4.0)])
	_d5_x_mark.add_child(x_line2)
	_diorama_stage.add_child(_d5_x_mark)

	_d5_check_mark = Line2D.new()
	_d5_check_mark.position = Vector2(138.0, 44.0)
	_d5_check_mark.width = 2.4
	_d5_check_mark.default_color = Color(0.35, 1.0, 0.55, 1.0)
	_d5_check_mark.points = PackedVector2Array([Vector2(-6.0, 0.0), Vector2(-1.0, 5.0), Vector2(7.0, -5.0)])
	_d5_check_mark.visible = false
	_d5_check_mark.z_index = 6
	_diorama_stage.add_child(_d5_check_mark)

	for _i: int in range(3):
		var b := _make_sprite(ENERGY_BALL_TEX, 4, 1)
		b.visible = false
		b.z_index = 4
		_diorama_stage.add_child(b)
		_d5_bullets.append(b)

		var hs := _make_sprite(SPARK2_TEX, 5, 1)
		hs.visible = false
		hs.z_index = 5
		_diorama_stage.add_child(hs)
		_d5_hit_sparks.append(hs)


func _setup_special_enemies() -> void:
	if _special_rows_container == null:
		return

	# Row 1: Lantern Twins
	var twins_row: Dictionary = _make_special_row("tut_special_twins", Color(0.65, 0.72, 0.98, 0.9))
	var twins_stage: Node2D = twins_row["icon_stage"] as Node2D
	_sp_twin_link = Line2D.new()
	_sp_twin_link.width = 1.6
	_sp_twin_link.default_color = Color(0.85, 0.92, 1.0, 0.75)
	_sp_twin_link.points = PackedVector2Array([Vector2(11.0, 12.0), Vector2(33.0, 12.0)])
	_sp_twin_link.z_index = 1
	twins_stage.add_child(_sp_twin_link)

	_sp_twin_pastel = _make_sprite(LANTERN_GREEN_TEX, 4, 4, Vector2(11.0, 12.0))
	_sp_twin_pastel.modulate = Color(0.68, 1.0, 1.15, 1.0)
	_sp_twin_pastel.scale = _fit_sprite_scale(LANTERN_GREEN_TEX, 4, 4, 18.0)
	_sp_twin_pastel.z_index = 2
	twins_stage.add_child(_sp_twin_pastel)

	_sp_twin_dark = _make_sprite(LANTERN_RED_TEX, 4, 4, Vector2(33.0, 12.0))
	_sp_twin_dark.modulate = Color(1.3, 0.48, 0.68, 1.0)
	_sp_twin_dark.scale = _fit_sprite_scale(LANTERN_RED_TEX, 4, 4, 18.0)
	_sp_twin_dark.z_index = 2
	twins_stage.add_child(_sp_twin_dark)

	# Row 2: Gold Tanuki
	var tanuki_row: Dictionary = _make_special_row("tut_special_tanuki", Color(1.0, 0.84, 0.35, 0.9))
	var tanuki_stage: Node2D = tanuki_row["icon_stage"] as Node2D
	_sp_tanuki = _make_sprite(TANUKI_TEX, 4, 4, Vector2(22.0, 12.0))
	_sp_tanuki.modulate = Color(1.25, 1.12, 0.72, 1.0)
	_sp_tanuki.scale = _fit_sprite_scale(TANUKI_TEX, 4, 4, 20.0)
	_sp_tanuki.z_index = 2
	tanuki_stage.add_child(_sp_tanuki)

	_sp_tanuki_spark = _make_sprite(SPARK_TEX, 7, 1, Vector2(30.0, 6.0))
	_sp_tanuki_spark.scale = Vector2(0.75, 0.75)
	_sp_tanuki_spark.modulate = Color(1.4, 1.25, 0.45, 0.9)
	_sp_tanuki_spark.z_index = 3
	tanuki_stage.add_child(_sp_tanuki_spark)

	# Row 3: Bosses
	var boss_row: Dictionary = _make_special_row("tut_special_bosses", Color(0.95, 0.42, 0.72, 0.9))
	var boss_stage: Node2D = boss_row["icon_stage"] as Node2D
	_sp_boss_aura = _make_circle_line(10.5, 20, 2.0, Color(0.45, 0.95, 1.0, 0.95))
	_sp_boss_aura.position = Vector2(22.0, 12.0)
	_sp_boss_aura.z_index = 1
	boss_stage.add_child(_sp_boss_aura)

	_sp_boss = _make_sprite(BOSS_MAYOR_IDLE_TEX, 6, 1, Vector2(22.0, 12.0))
	_sp_boss.scale = _fit_sprite_scale(BOSS_MAYOR_IDLE_TEX, 6, 1, 20.0)
	_sp_boss.z_index = 2
	boss_stage.add_child(_sp_boss)


func _make_special_row(text_key: String, border_color: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.11, 0.96)
	style.border_color = border_color
	style.set_border_width_all(1)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)
	_special_rows_container.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hbox)

	var icon_holder := Control.new()
	icon_holder.custom_minimum_size = Vector2(44.0, 24.0)
	icon_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hbox.add_child(icon_holder)

	var icon_stage := Node2D.new()
	icon_stage.process_mode = Node.PROCESS_MODE_ALWAYS
	icon_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_holder.add_child(icon_stage)

	var lbl := Label.new()
	lbl.text = GameState.tc(text_key)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(292.0, 0.0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_constant_override("line_spacing", -3)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)

	return {"panel": panel, "icon_stage": icon_stage, "label": lbl}


func _fit_sprite_scale(tex: Texture2D, hframes_count: int, vframes_count: int, target_px: float) -> Vector2:
	if tex == null:
		return Vector2.ONE
	var frame_sz := Vector2(
		tex.get_size().x / float(maxi(1, hframes_count)),
		tex.get_size().y / float(maxi(1, vframes_count))
	)
	var max_dim: float = maxf(1.0, maxf(frame_sz.x, frame_sz.y))
	var s: float = target_px / max_dim
	return Vector2(s, s)


func _update_active_diorama(elapsed: float) -> void:
	match _current_step_id:
		"move_and_dash":
			_update_diorama_move_and_dash(elapsed)
		"combat_shoot":
			_update_diorama_combat_shoot(elapsed)
		"phase_shift":
			_update_diorama_phase_shift(elapsed)
		"caps_burst":
			_update_diorama_caps_burst(elapsed)
		"phase_immunity":
			_update_diorama_phase_immunity(elapsed)
		"special_enemies":
			_update_diorama_special_enemies(elapsed)


func _update_diorama_move_and_dash(elapsed: float) -> void:
	if _d1_hero == null:
		return
	var t: float = fmod(elapsed, 3.0)
	var hero_pos: Vector2 = Vector2(72.0, 48.0)
	var move_dir: Vector2 = Vector2.RIGHT
	var is_dashing: bool = false
	var dash_p: float = 0.0

	if t < 1.50:
		var ang: float = (t / 1.50) * TAU
		hero_pos = Vector2(76.0 + 26.0 * sin(ang), 49.0 + 13.0 * sin(ang * 2.0))
		move_dir = Vector2(cos(ang) * 26.0, 2.0 * cos(ang * 2.0) * 13.0).normalized()
	elif t < 1.80:
		var p: float = (t - 1.50) / 0.30
		var start_p: Vector2 = Vector2(76.0, 49.0)
		var ready_p: Vector2 = Vector2(32.0, 50.0)
		hero_pos = start_p.lerp(ready_p, p)
		move_dir = (ready_p - start_p).normalized()
	elif t < 2.12:
		is_dashing = true
		dash_p = (t - 1.80) / 0.32
		var eased: float = 1.0 - pow(1.0 - dash_p, 2.0)
		hero_pos = Vector2(lerpf(32.0, 142.0, eased), 50.0)
		move_dir = Vector2.RIGHT
	else:
		var p: float = (t - 2.12) / 0.88
		var end_p: Vector2 = Vector2(142.0, 50.0)
		var loop_start: Vector2 = Vector2(76.0, 49.0)
		hero_pos = end_p.lerp(loop_start, p)
		move_dir = (loop_start - end_p).normalized()

	_d1_hero.position = hero_pos
	_d1_shadow.position = hero_pos + Vector2(-5.0, 5.0)
	_apply_character_frame(_d1_hero, move_dir, elapsed, true, false)

	if is_dashing:
		_d1_hero.modulate = Color(0.5, 2.2, 2.5, 1.0)
		_d1_hero.scale = Vector2(1.18, 0.86)
		for i: int in range(_d1_ghosts.size()):
			var g: Sprite2D = _d1_ghosts[i]
			var gx: float = maxf(32.0, hero_pos.x - float(i + 1) * 13.0)
			g.position = Vector2(gx, hero_pos.y)
			g.frame_coords = _d1_hero.frame_coords
			g.modulate = Color(0.45, 0.95, 1.0, (0.62 - float(i) * 0.16) * (1.0 - dash_p * 0.35))
			g.visible = true
	else:
		_d1_hero.modulate = Color.WHITE
		_d1_hero.scale = Vector2.ONE
		for g: Sprite2D in _d1_ghosts:
			g.visible = false

	# Shuriken sweeps right->left through center right as hero dashes across it.
	if t >= 1.40 and t <= 2.55:
		var sp: float = (t - 1.40) / 1.15
		_d1_shuriken.position = Vector2(lerpf(188.0, -14.0, sp), 50.0)
		_d1_shuriken.rotation = elapsed * 14.0
		_d1_shuriken.visible = true
	else:
		_d1_shuriken.visible = false

	if t >= 1.92 and t <= 2.24:
		var dp: float = (t - 1.92) / 0.32
		_d1_dodge_spark.visible = true
		_d1_dodge_spark.position = Vector2(90.0, 48.0)
		_d1_dodge_spark.frame = clampi(int(dp * 5.0), 0, 4)
		_d1_dodge_spark.modulate = Color(0.55, 1.35, 1.45, 1.0 - dp * 0.5)
	else:
		_d1_dodge_spark.visible = false

	# Sync key icon highlights
	_set_key_active(_key_w, not is_dashing and move_dir.y < -0.35, Color(0.55, 1.35, 1.45, 1.0))
	_set_key_active(_key_s, not is_dashing and move_dir.y > 0.35, Color(0.55, 1.35, 1.45, 1.0))
	_set_key_active(_key_a, not is_dashing and move_dir.x < -0.35, Color(0.55, 1.35, 1.45, 1.0))
	_set_key_active(_key_d, not is_dashing and move_dir.x > 0.35, Color(0.55, 1.35, 1.45, 1.0))
	_set_key_active(_key_space, is_dashing, Color(0.45, 1.65, 1.85, 1.0))


func _update_diorama_combat_shoot(elapsed: float) -> void:
	if _d2_hero == null:
		return
	var t: float = fmod(elapsed, 2.5)
	var shot_times: Array[float] = [0.18, 0.70, 1.22, 1.74]
	var travel_dur: float = 0.34
	var most_recent_fire_age: float = 99.0
	var most_recent_hit_age: float = 99.0
	var hit_count: int = 0
	var active_shot_idx: int = -1

	for i: int in range(shot_times.size()):
		var st: float = shot_times[i]
		var age: float = t - st
		if age >= 0.0 and age < most_recent_fire_age:
			most_recent_fire_age = age
			active_shot_idx = i

		var b: Sprite2D = _d2_bullets[i]
		if age >= 0.0 and age < travel_dur:
			var p: float = age / travel_dur
			b.visible = true
			b.position = Vector2(lerpf(54.0, 134.0, p), 50.0 + sin(float(i) * 1.4) * 2.0)
			b.frame = int(elapsed * 14.0) % 4
		else:
			b.visible = false

		var hit_age: float = age - travel_dur
		var hs: Sprite2D = _d2_hit_sparks[i]
		if hit_age >= 0.0:
			hit_count += 1
			if hit_age < most_recent_hit_age:
				most_recent_hit_age = hit_age
		if hit_age >= 0.0 and hit_age < 0.24:
			var hp: float = hit_age / 0.24
			hs.visible = true
			hs.position = Vector2(134.0, 48.0 + sin(float(i) * 1.4) * 2.0)
			hs.frame = clampi(int(hp * 5.0), 0, 4)
			hs.scale = Vector2(0.85, 0.85)
			hs.modulate = Color(1.4, 1.35, 0.9, 1.0 - hp * 0.4)
		else:
			hs.visible = false

	var is_attacking: bool = most_recent_fire_age < 0.14
	var recoil: float = -3.0 * (1.0 - most_recent_fire_age / 0.14) if is_attacking else 0.0
	_d2_hero.position = Vector2(36.0, 50.0 + sin(elapsed * 4.0) * 0.8)
	_apply_character_frame(_d2_hero, Vector2.RIGHT, elapsed, false, is_attacking)
	_d2_weapon.position = Vector2(44.0 + recoil, 52.0 + sin(elapsed * 4.0) * 0.8)

	if most_recent_fire_age < 0.10:
		_d2_muzzle.visible = true
		_d2_muzzle.frame = clampi(int((most_recent_fire_age / 0.10) * 7.0), 0, 6)
		_d2_muzzle.position = Vector2(54.0 + recoil, 52.0)
	else:
		_d2_muzzle.visible = false

	# Hit flash & knockback on target dummy
	if most_recent_hit_age < 0.12:
		var f_ratio: float = 1.0 - most_recent_hit_age / 0.12
		_d2_dummy.position = Vector2(140.0 + 3.0 * f_ratio, 50.0)
		_d2_dummy.modulate = Color(2.8, 2.8, 2.8, 1.0)
	else:
		_d2_dummy.position = Vector2(140.0, 50.0)
		_d2_dummy.modulate = Color(0.75, 0.95, 1.15, 1.0)

	var hp_ratio: float = 1.0 - float(hit_count) * 0.20
	if t >= 2.25:
		hp_ratio = lerpf(hp_ratio, 1.0, (t - 2.25) / 0.25)
	_d2_dummy_hp_fill.size.x = 20.0 * clampf(hp_ratio, 0.15, 1.0)

	var k_active: bool = active_shot_idx in [0, 1] and most_recent_fire_age < 0.36
	var m_active: bool = active_shot_idx in [2, 3] and most_recent_fire_age < 0.36
	_set_key_active(_key_k, k_active, Color(0.55, 1.45, 1.6, 1.0))
	_set_key_active(_mouse_left, m_active, Color(1.45, 1.25, 0.45, 1.0))


func _update_diorama_phase_shift(elapsed: float) -> void:
	if _d3_hero == null:
		return
	var t: float = fmod(elapsed, 4.5)
	var is_dark: bool = t >= 2.25 and t < 4.35
	var holding_shift: bool = t >= 0.35 and t < 2.25
	var hold_p: float = clampf((t - 0.35) / 1.90, 0.0, 1.0) if holding_shift else 0.0

	# Floor color & key widgets
	if is_dark:
		_floor_bg.color = Color(0.15, 0.08, 0.14, 1.0)
		_phase_pill_label.text = GameState.t("tut_phase_dark")
		_phase_pill_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.62, 1.0))
	else:
		_floor_bg.color = Color(0.10, 0.13, 0.19, 1.0)
		_phase_pill_label.text = GameState.t("tut_phase_pastel")
		_phase_pill_label.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0, 1.0))

	_set_key_active(_key_shift, holding_shift, Color(1.45, 0.72, 1.45, 1.0))
	if holding_shift:
		_shift_hold_bar.value = hold_p * 3.0
		_shift_hold_label.text = GameState.t("tut_hold_progress") % (hold_p * 3.0)
	elif is_dark:
		_shift_hold_bar.value = 3.0
		_shift_hold_label.text = GameState.t("tut_phase_switched")
	else:
		_shift_hold_bar.value = 0.0
		_shift_hold_label.text = GameState.t("tut_hold_zero")

	# Hero transformation & magic circle
	_d3_hero.texture = DARK_SHEET_TEX if is_dark else PASTEL_SHEET_TEX
	_d3_weapon.texture = _dark_weapon_tex if is_dark else _pastel_weapon_tex
	_d3_weapon.modulate = Color(1.35, 0.55, 0.85, 1.0) if is_dark else Color(0.95, 1.08, 1.18, 1.0)

	var bob_y: float = sin(elapsed * 5.0) * 1.0
	_d3_hero.position = Vector2(46.0, 50.0 + bob_y)
	_d3_weapon.position = Vector2(54.0, 52.0 + bob_y)
	_apply_character_frame(_d3_hero, Vector2.RIGHT, elapsed, true, false)

	if holding_shift:
		_d3_magic_circle.visible = true
		_d3_magic_circle.rotation = elapsed * 4.5
		var cs: float = lerpf(1.45, 0.58, hold_p)
		_d3_magic_circle.scale = Vector2(cs, cs)
		_d3_magic_circle.frame = int(elapsed * 10.0) % 4
		_d3_magic_circle.modulate = Color(1.6, 0.35, 0.85, lerpf(0.55, 1.0, hold_p))
	else:
		_d3_magic_circle.visible = false

	if t >= 2.22 and t < 2.52:
		var fp: float = (t - 2.22) / 0.30
		_d3_transform_flash.visible = true
		_d3_transform_flash.frame = clampi(int(fp * 5.0), 0, 4)
		_d3_transform_flash.scale = Vector2.ONE * lerpf(0.9, 1.6, fp)
		_d3_transform_flash.modulate = Color(1.5, 1.35, 0.65, 1.0 - fp * 0.4)
		_d3_hero.modulate = Color(2.4, 2.4, 2.4, 1.0) if fp < 0.35 else Color.WHITE
	else:
		_d3_transform_flash.visible = false
		_d3_hero.modulate = Color.WHITE

	# Enemy matching current phase & bullets absorbed by hero
	var enemy_hit: bool = false
	var absorb_pulse: float = 0.0
	var caps_val: float = 0.0

	if not is_dark:
		# Pastel half: blue bullets absorbed cleanly by Inspector, blue enemy hit by cyan bolts
		for i: int in range(_d3_enemy_bullets.size()):
			var eb: Sprite2D = _d3_enemy_bullets[i]
			var bt: float = fmod(t + float(i) * 0.65, 1.95)
			if t < 2.20 and bt < 1.10:
				var p: float = bt / 1.10
				eb.texture = ENERGY_BALL_TEX
				eb.rotation = -PI * 0.5
				eb.modulate = Color(0.65, 1.15, 1.4, 1.0)
				eb.frame = int(elapsed * 12.0) % 4
				eb.position = Vector2(lerpf(134.0, 50.0, p), 46.0 + float(i - 1) * 4.0)
				eb.visible = p < 0.92
				if p >= 0.82:
					absorb_pulse = maxf(absorb_pulse, 1.0 - (p - 0.82) / 0.18)
			else:
				eb.visible = false

		for i: int in range(_d3_player_bullets.size()):
			var pb: Sprite2D = _d3_player_bullets[i]
			var pt: float = fmod(t + float(i) * 0.85, 1.70)
			if t < 2.15 and pt < 0.70:
				var p: float = pt / 0.70
				pb.texture = ENERGY_BALL_TEX
				pb.rotation = PI * 0.5
				pb.modulate = Color(0.9, 1.35, 1.5, 1.0)
				pb.frame = int(elapsed * 12.0) % 4
				pb.position = Vector2(lerpf(56.0, 136.0, p), 50.0)
				pb.visible = true
				if p > 0.88:
					enemy_hit = true
			else:
				pb.visible = false
	else:
		# Dark half: red bullets absorbed by NinjaDark into CAPS bar, dark fireballs hit red enemy
		var dark_t: float = t - 2.25
		var absorbed_cnt: float = 0.0
		for i: int in range(_d3_enemy_bullets.size()):
			var eb: Sprite2D = _d3_enemy_bullets[i]
			var bt: float = dark_t - float(i) * 0.48
			if bt >= 0.0 and bt < 0.90:
				var p: float = bt / 0.90
				eb.texture = FIREBALL_TEX
				eb.rotation = -PI * 0.75
				eb.modulate = Color(1.4, 0.45, 0.55, 1.0)
				eb.frame = int(elapsed * 12.0) % 4
				eb.position = Vector2(lerpf(134.0, 50.0, p), 48.0 + float(i - 1) * 5.0)
				eb.visible = p < 0.92
				if p >= 0.80:
					absorb_pulse = maxf(absorb_pulse, 1.0 - (p - 0.80) / 0.20)
			else:
				eb.visible = false
			if bt >= 0.85:
				absorbed_cnt += 1.0
		caps_val = clampf(absorbed_cnt * 33.3, 0.0, 100.0)

		for i: int in range(_d3_player_bullets.size()):
			var pb: Sprite2D = _d3_player_bullets[i]
			var pt: float = dark_t - 0.25 - float(i) * 0.75
			if pt >= 0.0 and pt < 0.55:
				var p: float = pt / 0.55
				pb.texture = FIREBALL_TEX
				pb.rotation = PI * 0.25
				pb.modulate = Color(1.45, 0.5, 0.85, 1.0)
				pb.frame = int(elapsed * 12.0) % 4
				pb.position = Vector2(lerpf(56.0, 136.0, p), 50.0)
				pb.visible = true
				if p > 0.86:
					enemy_hit = true
			else:
				pb.visible = false

	_caps_meter_bar.value = caps_val
	_d3_absorb_ring.visible = absorb_pulse > 0.05
	if _d3_absorb_ring.visible:
		_d3_absorb_ring.scale = Vector2.ONE * lerpf(0.95, 1.35, absorb_pulse)
		_d3_absorb_ring.default_color = Color(1.0, 0.4, 0.75, absorb_pulse) if is_dark else Color(0.45, 0.95, 1.0, absorb_pulse)

	_d3_enemy.position = Vector2(142.0 + (2.0 if enemy_hit else 0.0), 50.0)
	_apply_character_frame(_d3_enemy, Vector2.LEFT, elapsed, false, false)
	if enemy_hit:
		_d3_enemy.modulate = Color(2.8, 2.8, 2.8, 1.0)
	elif is_dark:
		_d3_enemy.modulate = Color(1.35, 0.45, 0.6, 1.0)
	else:
		_d3_enemy.modulate = Color(0.55, 0.95, 1.3, 1.0)


func _update_diorama_caps_burst(elapsed: float) -> void:
	if _d4_hero == null:
		return
	var t: float = fmod(elapsed, 3.0)
	var burst_t: float = 1.12
	var hero_pos: Vector2 = Vector2(62.0, 50.0)
	var enemy_pos: Vector2 = Vector2(146.0, 50.0)

	_d4_hero.position = hero_pos
	_apply_character_frame(_d4_hero, Vector2.RIGHT, elapsed, false, false)

	var trigger_lit: bool = t >= 0.85 and t <= 1.28
	_set_key_active(_key_l, trigger_lit, Color(1.45, 1.25, 0.45, 1.0))
	_set_key_active(_mouse_right, trigger_lit, Color(1.45, 1.25, 0.45, 1.0))

	if t < burst_t:
		var pulse: float = 0.5 + 0.5 * sin(elapsed * 12.0)
		_caps_meter_bar.value = 100.0
		_caps_meter_fill.bg_color = Color(1.0, 0.82, 0.3, 1.0).lerp(Color(0.55, 0.95, 1.0, 1.0), pulse)
		_caps_meter_label.text = "CAPS: 100%!"
		_floor_bg.color = Color(0.14, 0.08, 0.14, 1.0)
	elif t < 2.45:
		_caps_meter_bar.value = 0.0
		_caps_meter_label.text = "CAPS BURST!"
		var flash_fade: float = clampf(1.0 - (t - burst_t) / 0.35, 0.0, 1.0)
		_floor_bg.color = Color(0.14, 0.08, 0.14, 1.0).lerp(Color(0.28, 0.24, 0.15, 1.0), flash_fade)
	else:
		var refill_p: float = (t - 2.45) / 0.55
		_caps_meter_bar.value = refill_p * 100.0
		_caps_meter_fill.bg_color = Color(0.95, 0.55, 0.88, 1.0)
		_caps_meter_label.text = "CAPS: %d%%" % int(roundf(refill_p * 100.0))
		_floor_bg.color = Color(0.14, 0.08, 0.14, 1.0)

	# Closing bullets before burst, spark pops right at burst
	var pre_p: float = clampf(t / burst_t, 0.0, 1.0)
	var pop_age: float = t - burst_t
	for i: int in range(_d4_bullets.size()):
		var ang: float = (TAU / float(_d4_bullets.size())) * float(i) + 0.25
		var rad: float = lerpf(56.0, 16.0, pre_p)
		var b_pos: Vector2 = hero_pos + Vector2(cos(ang), sin(ang) * 0.62) * rad
		var b: Sprite2D = _d4_bullets[i]
		var pop: Sprite2D = _d4_bullet_pops[i]
		if t < burst_t:
			b.visible = true
			b.position = b_pos
			b.frame = int(elapsed * 12.0) % 4
			pop.visible = false
		else:
			b.visible = false
			if pop_age >= 0.0 and pop_age < 0.26:
				var pp: float = pop_age / 0.26
				pop.visible = true
				pop.position = hero_pos + Vector2(cos(ang), sin(ang) * 0.62) * 16.0
				pop.frame = clampi(int(pp * 7.0), 0, 6)
				pop.modulate = Color(1.3, 1.2, 0.7, 1.0 - pp)
			else:
				pop.visible = false

	# Expanding CAPS BURST shockwave
	if pop_age >= 0.0 and pop_age < 0.45:
		var sp: float = pop_age / 0.45
		var eased: float = 1.0 - pow(1.0 - sp, 2.0)
		_d4_shockwave.visible = true
		_d4_shockwave.scale = Vector2.ONE * lerpf(1.0, 10.5, eased)
		_d4_shockwave.default_color = Color(1.0, 0.95, 0.5, 1.0 - sp)
		_d4_burst_flash.visible = pop_age < 0.28
		_d4_burst_flash.frame = clampi(int((pop_age / 0.28) * 5.0), 0, 4)
		_d4_burst_flash.scale = Vector2.ONE * lerpf(1.0, 1.75, sp)
		_d4_burst_flash.modulate = Color(1.6, 1.45, 0.7, 1.0 - sp)
	else:
		_d4_shockwave.visible = false
		_d4_burst_flash.visible = false

	# Enemy shield shatter + disguise stripped
	if t < burst_t:
		_d4_shield_ring.visible = true
		_d4_shield_ring.scale = Vector2.ONE * (1.0 + 0.08 * sin(elapsed * 8.0))
		_d4_shield_ring.rotation = elapsed * 2.0
		_d4_shield_ring.default_color = Color(0.75, 0.35, 1.0, 0.95)
		_d4_enemy.position = enemy_pos
		_d4_enemy.modulate = Color(0.75, 0.65, 0.95, 1.0)
	elif pop_age < 0.35:
		var srp: float = pop_age / 0.35
		_d4_shield_ring.visible = true
		_d4_shield_ring.scale = Vector2.ONE * lerpf(1.0, 1.9, srp)
		_d4_shield_ring.default_color = Color(1.0, 0.9, 0.5, 1.0 - srp)
		_d4_enemy.position = enemy_pos + Vector2(3.0 * (1.0 - srp), 0.0)
		_d4_enemy.modulate = Color(2.8, 2.8, 2.8, 1.0) if pop_age < 0.14 else Color.WHITE
	else:
		_d4_shield_ring.visible = false
		_d4_enemy.position = enemy_pos
		_d4_enemy.modulate = Color.WHITE

	# Floating +1 HP green heart
	if pop_age >= 0.05 and pop_age < 1.35:
		var hp_p: float = (pop_age - 0.05) / 1.30
		var y_off: float = lerpf(34.0, 12.0, hp_p)
		var alpha: float = 1.0 if hp_p < 0.65 else clampf(1.0 - (hp_p - 0.65) / 0.35, 0.0, 1.0)
		_d4_heal_heart.visible = true
		_d4_heal_heart.position = Vector2(46.0, y_off)
		_d4_heal_heart.modulate = Color(0.35, 1.45, 0.55, alpha)
		_d4_heal_label.visible = true
		_d4_heal_label.position = Vector2(54.0, y_off - 10.0)
		_d4_heal_label.modulate = Color(1.0, 1.0, 1.0, alpha)
	else:
		_d4_heal_heart.visible = false
		_d4_heal_label.visible = false


func _update_diorama_phase_immunity(elapsed: float) -> void:
	if _d5_hero == null:
		return
	var t: float = fmod(elapsed, 4.2)
	var is_shifting: bool = t >= 1.60 and t < 2.60
	var is_dark: bool = t >= 2.45
	var hold_p: float = clampf((t - 1.60) / 0.85, 0.0, 1.0) if t >= 1.60 else 0.0

	if is_dark:
		_floor_bg.color = Color(0.16, 0.08, 0.14, 1.0)
		_phase_pill_label.text = GameState.t("tut_phase_dark")
		_phase_pill_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.62, 1.0))
	else:
		_floor_bg.color = Color(0.10, 0.13, 0.19, 1.0)
		_phase_pill_label.text = GameState.t("tut_phase_pastel")
		_phase_pill_label.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0, 1.0))

	_set_key_active(_key_shift, is_shifting and not is_dark, Color(1.45, 0.72, 1.45, 1.0))
	_shift_hold_bar.value = 1.0 if is_dark else hold_p
	if t < 1.60:
		_d5_status_label.text = GameState.tc("tut_immunity_wrong")
		_d5_status_label.add_theme_color_override("font_color", Color(1.0, 0.40, 0.45, 1.0))
	elif not is_dark:
		_d5_status_label.text = GameState.tc("tut_immunity_switch")
		_d5_status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	else:
		_d5_status_label.text = GameState.tc("tut_immunity_match")
		_d5_status_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58, 1.0))

	_d5_hero.texture = DARK_SHEET_TEX if is_dark else PASTEL_SHEET_TEX
	_d5_weapon.texture = _dark_weapon_tex if is_dark else _pastel_weapon_tex
	_d5_weapon.modulate = Color(1.35, 0.55, 0.85, 1.0) if is_dark else Color(0.95, 1.08, 1.18, 1.0)

	var bob_y: float = sin(elapsed * 5.0) * 0.8
	var is_hero_attacking: bool = false

	# Phase 1 (0.0 - 1.6s): PASTEL bullets ricochet off DARK enemy
	var wrong_shots: Array[float] = [0.12, 0.54, 0.96]
	var right_shots: Array[float] = [2.66, 2.96, 3.26]
	var shield_pulse: float = 0.0
	var enemy_hit_pulse: float = 0.0

	if t < 1.60:
		for i: int in range(3):
			var age: float = t - wrong_shots[i]
			var b: Sprite2D = _d5_bullets[i]
			var hs: Sprite2D = _d5_hit_sparks[i]
			hs.visible = false
			if age >= 0.0 and age < 0.12:
				is_hero_attacking = true
			if age >= 0.0 and age < 0.28:
				var p: float = age / 0.28
				b.visible = true
				b.texture = ENERGY_BALL_TEX
				b.rotation = PI * 0.5
				b.modulate = Color(0.85, 1.35, 1.5, 1.0)
				b.frame = int(elapsed * 12.0) % 4
				b.position = Vector2(lerpf(54.0, 126.0, p), 51.0)
			elif age >= 0.28 and age < 0.54:
				var bp: float = (age - 0.28) / 0.26
				var dir_y: float = -1.0 if i % 2 == 0 else 1.0
				b.visible = true
				b.texture = ENERGY_BALL_TEX
				b.rotation = -PI * 0.35 * dir_y
				b.modulate = Color(0.75, 0.82, 0.95, 1.0 - bp)
				b.frame = int(elapsed * 12.0) % 4
				b.position = Vector2(lerpf(126.0, 104.0, bp), 51.0 + dir_y * 18.0 * bp)
				if bp < 0.72:
					shield_pulse = maxf(shield_pulse, 1.0 - bp / 0.72)
			else:
				b.visible = false
	elif t >= 2.60:
		for i: int in range(3):
			var age: float = t - right_shots[i]
			var b: Sprite2D = _d5_bullets[i]
			var hs: Sprite2D = _d5_hit_sparks[i]
			if age >= 0.0 and age < 0.11:
				is_hero_attacking = true
			if age >= 0.0 and age < 0.22:
				var p: float = age / 0.22
				b.visible = true
				b.texture = FIREBALL_TEX
				b.rotation = PI * 0.25
				b.modulate = Color(1.45, 0.5, 0.85, 1.0)
				b.frame = int(elapsed * 12.0) % 4
				b.position = Vector2(lerpf(54.0, 130.0, p), 51.0)
			else:
				b.visible = false

			var hit_age: float = age - 0.22
			if hit_age >= 0.0 and hit_age < 0.16:
				var hp: float = hit_age / 0.16
				hs.visible = true
				hs.position = Vector2(134.0, 49.0)
				hs.frame = clampi(int(hp * 5.0), 0, 4)
				hs.scale = Vector2(0.85, 0.85)
				hs.modulate = Color(1.45, 1.25, 0.65, 1.0 - hp * 0.4)
				enemy_hit_pulse = maxf(enemy_hit_pulse, 1.0 - hp)
			else:
				hs.visible = false
	else:
		for i: int in range(3):
			_d5_bullets[i].visible = false
			_d5_hit_sparks[i].visible = false

	_d5_hero.position = Vector2(42.0, 52.0 + bob_y)
	_d5_weapon.position = Vector2(50.0 + (-2.5 if is_hero_attacking else 0.0), 54.0 + bob_y)
	_apply_character_frame(_d5_hero, Vector2.RIGHT, elapsed, false, is_hero_attacking)

	# Phase 2 (1.6 - 2.6s): Contracting [ ] charge ring + magic circle + transformation flash
	if is_shifting and not is_dark:
		_d5_magic_circle.visible = true
		_d5_magic_circle.rotation = elapsed * 5.0
		var cs: float = lerpf(1.35, 0.55, hold_p)
		_d5_magic_circle.scale = Vector2(cs, cs)
		_d5_magic_circle.frame = int(elapsed * 10.0) % 4
		_d5_magic_circle.modulate = Color(1.6, 0.35, 0.85, lerpf(0.55, 1.0, hold_p))

		_d5_charge_ring.visible = true
		_d5_charge_ring.scale = Vector2.ONE * lerpf(1.75, 0.45, hold_p)
		_d5_charge_ring.default_color = Color(1.0, 0.45, 0.78, lerpf(0.45, 1.0, hold_p))
	else:
		_d5_magic_circle.visible = false
		_d5_charge_ring.visible = false

	if t >= 2.42 and t < 2.72:
		var fp: float = (t - 2.42) / 0.30
		_d5_transform_flash.visible = true
		_d5_transform_flash.frame = clampi(int(fp * 5.0), 0, 4)
		_d5_transform_flash.scale = Vector2.ONE * lerpf(0.9, 1.55, fp)
		_d5_transform_flash.modulate = Color(1.5, 1.35, 0.65, 1.0 - fp * 0.4)
		_d5_hero.modulate = Color(2.4, 2.4, 2.4, 1.0) if fp < 0.35 else Color.WHITE
	else:
		_d5_transform_flash.visible = false
		_d5_hero.modulate = Color.WHITE

	# Shield flash + floating "0 / IMMUNE" + red X during immune phase
	if shield_pulse > 0.05:
		_d5_shield_ring.visible = true
		_d5_shield_ring.scale = Vector2.ONE * lerpf(0.95, 1.32, 1.0 - shield_pulse)
		_d5_shield_ring.default_color = Color(0.80, 0.86, 0.96, shield_pulse)
	else:
		_d5_shield_ring.visible = false

	if t >= 0.38 and t < 1.56:
		var ip: float = (t - 0.38) / 1.18
		var alpha: float = 1.0 if ip < 0.75 else clampf((1.0 - ip) / 0.25, 0.0, 1.0)
		_d5_immune_label.visible = true
		_d5_immune_label.position = Vector2(90.0, lerpf(20.0, 11.0, ip))
		_d5_immune_label.modulate = Color(1.0, 1.0, 1.0, alpha)
		_d5_x_mark.visible = true
		_d5_x_mark.scale = Vector2.ONE * (1.0 + 0.14 * sin(elapsed * 18.0))
		_d5_x_mark.modulate = Color(1.0, 1.0, 1.0, alpha)
	else:
		_d5_immune_label.visible = false
		_d5_x_mark.visible = false

	# Enemy state: alive + hit flash + death pop + green check mark
	var aura_pulse: float = 0.88 + 0.10 * sin(elapsed * 6.5)
	if t < 3.48:
		_d5_enemy.visible = true
		_d5_enemy.scale = Vector2.ONE
		_d5_enemy.position = Vector2(138.0 + (3.0 * enemy_hit_pulse), 52.0)
		_apply_character_frame(_d5_enemy, Vector2.LEFT, elapsed, false, false)
		if enemy_hit_pulse > 0.25:
			_d5_enemy.modulate = Color(2.8, 2.8, 2.8, 1.0)
		elif shield_pulse > 0.15:
			_d5_enemy.modulate = Color(0.62, 0.70, 0.80, 1.0)
		else:
			_d5_enemy.modulate = Color(1.35, 0.45, 0.62, 1.0)
		_d5_enemy_aura.visible = true
		_d5_enemy_aura.scale = Vector2.ONE * aura_pulse
		_d5_enemy_aura.default_color = Color(1.0, 0.22, 0.42, 0.88)
	elif t < 3.74:
		var dp: float = (t - 3.48) / 0.26
		_d5_enemy.visible = true
		_d5_enemy.position = Vector2(138.0, 52.0)
		_d5_enemy.scale = Vector2.ONE * lerpf(1.15, 0.0, dp)
		_d5_enemy.modulate = Color(2.8, 2.8, 2.8, 1.0 - dp)
		_d5_enemy_aura.visible = true
		_d5_enemy_aura.scale = Vector2.ONE * lerpf(1.0, 1.65, dp)
		_d5_enemy_aura.default_color = Color(1.0, 0.22, 0.42, 0.88 * (1.0 - dp))
	else:
		_d5_enemy.visible = false
		_d5_enemy_aura.visible = false

	if t >= 3.48 and t < 3.78:
		var dfp: float = (t - 3.48) / 0.30
		_d5_death_flash.visible = true
		_d5_death_flash.frame = clampi(int(dfp * 5.0), 0, 4)
		_d5_death_flash.scale = Vector2.ONE * lerpf(0.95, 1.5, dfp)
		_d5_death_flash.modulate = Color(1.4, 1.25, 0.65, 1.0 - dfp * 0.4)
	else:
		_d5_death_flash.visible = false

	if t >= 3.55 and t < 4.15:
		var cp: float = (t - 3.55) / 0.60
		var pop_scale: float = lerpf(0.55, 1.12, clampf(cp / 0.22, 0.0, 1.0)) if cp < 0.22 else lerpf(1.12, 1.0, clampf((cp - 0.22) / 0.18, 0.0, 1.0))
		var c_alpha: float = 1.0 if cp < 0.78 else clampf((1.0 - cp) / 0.22, 0.0, 1.0)
		_d5_check_mark.visible = true
		_d5_check_mark.scale = Vector2.ONE * pop_scale
		_d5_check_mark.modulate = Color(1.0, 1.0, 1.0, c_alpha)
	else:
		_d5_check_mark.visible = false


func _update_diorama_special_enemies(elapsed: float) -> void:
	if _sp_twin_pastel != null and _sp_twin_dark != null:
		var row: int = int(elapsed * 7.0) % 4
		_sp_twin_pastel.frame_coords = Vector2i(0, row)
		_sp_twin_dark.frame_coords = Vector2i(0, (row + 2) % 4)
		var bob: float = sin(elapsed * 4.5) * 1.5
		_sp_twin_pastel.position = Vector2(11.0, 12.0 + bob)
		_sp_twin_dark.position = Vector2(33.0, 12.0 - bob)
		if _sp_twin_link != null:
			_sp_twin_link.points = PackedVector2Array([_sp_twin_pastel.position, _sp_twin_dark.position])
			var link_pulse: float = 0.5 + 0.5 * sin(elapsed * 6.0)
			_sp_twin_link.default_color = Color(0.55, 0.95, 1.0, 0.85).lerp(Color(1.0, 0.78, 0.35, 0.92), link_pulse)

	if _sp_tanuki != null:
		var t_row: int = int(elapsed * 11.0) % 4
		_sp_tanuki.frame_coords = Vector2i(3, t_row)
		_sp_tanuki.position = Vector2(22.0 + sin(elapsed * 4.5) * 6.0, 12.0)
		if _sp_tanuki_spark != null:
			_sp_tanuki_spark.frame = int(elapsed * 12.0) % 7
			_sp_tanuki_spark.position = _sp_tanuki.position + Vector2(8.0, -6.0)
			_sp_tanuki_spark.modulate = Color(1.4, 1.25, 0.45, 0.55 + 0.45 * sin(elapsed * 9.0))

	if _sp_boss != null:
		_sp_boss.frame = int(elapsed * 6.0) % 6
		var phase_blend: float = 0.5 + 0.5 * sin(elapsed * 2.6)
		_sp_boss.modulate = Color(0.85, 1.0, 1.15, 1.0).lerp(Color(1.25, 0.55, 0.75, 1.0), phase_blend)
		if _sp_boss_aura != null:
			_sp_boss_aura.default_color = Color(0.42, 0.95, 1.0, 0.95).lerp(Color(1.0, 0.25, 0.52, 0.95), phase_blend)
			_sp_boss_aura.scale = Vector2.ONE * lerpf(0.94, 1.08, 0.5 + 0.5 * sin(elapsed * 5.2))


func _apply_character_frame(sprite: Sprite2D, dir: Vector2, elapsed: float, moving: bool, attacking: bool) -> void:
	var col: int = 0
	if absf(dir.x) > absf(dir.y):
		col = 2 if dir.x < 0.0 else 3
	else:
		col = 1 if dir.y < 0.0 else 0

	var row: int = 0
	if attacking and sprite.vframes > 4:
		row = 4
	elif moving:
		row = int(elapsed * 9.0) % 4
	sprite.frame_coords = Vector2i(col, row)


func _set_key_active(icon: Control, active: bool, active_color: Color) -> void:
	if icon == null:
		return
	icon.modulate = active_color if active else Color(0.72, 0.75, 0.85, 0.85)
	icon.scale = Vector2(0.94, 0.94) if active else Vector2.ONE


func _make_key_icon(tex: Texture2D, scale_mult: int = 2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sz: Vector2 = tex.get_size() * float(scale_mult)
	rect.custom_minimum_size = sz
	rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.pivot_offset = sz * 0.5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = Color(0.72, 0.75, 0.85, 0.85)
	return rect


func _make_mini_label(txt: String, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = GameState.censor_text(txt)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_mini_bar(fill_color: Color, max_val: float) -> Dictionary:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(126.0, 6.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.max_value = max_val
	bar.value = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.05, 0.1, 0.95)
	bg.border_color = Color(0.55, 0.6, 0.75, 0.9)
	bg.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	return {"bar": bar, "fill": fill}


func _make_sprite(tex: Texture2D, hframes: int, vframes: int, pos: Vector2 = Vector2.ZERO) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = hframes
	spr.vframes = vframes
	spr.frame = 0
	spr.position = pos
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return spr


func _make_ground_shadow() -> ColorRect:
	var shadow := ColorRect.new()
	shadow.size = Vector2(10.0, 3.0)
	shadow.color = Color(0.0, 0.0, 0.0, 0.42)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shadow


func _make_circle_line(radius: float, segments: int, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.closed = true
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = (TAU / float(segments)) * float(i)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	return line


func _make_horizontal_weapon_tex(raw_tex: Texture2D) -> Texture2D:
	if raw_tex == null:
		return null
	var img: Image = raw_tex.get_image()
	if img == null or img.is_empty():
		return raw_tex
	img = img.duplicate()
	img.rotate_90(CLOCKWISE)
	return ImageTexture.create_from_image(img)

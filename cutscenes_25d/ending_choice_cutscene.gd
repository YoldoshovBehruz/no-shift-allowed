extends Control
## Final Interactive 2.5D Split-Screen Cutscene: "Выбор"
## Phase 1 (0..4.2s): Hero approaches the cracked [ ] seal in the ruined sanctuary.
## Phase 2 (Interactive): Split-screen Sunset Village (Left) vs Frozen Noon Village (Right).
## Phase 3A (Ending A): "Первый Закат" -> SHIFT ALLOWED (GameState.is_shift_unlocked = true).
## Phase 3B (Ending B): "Новый Хранитель" -> ХОРОШЕГО ВЧЕРА (GameState.is_shift_unlocked = false).

signal cutscene_finished

enum Phase {
	INTRO,
	CHOICE,
	ENDING_SUNSET,
	ENDING_STASIS,
	DONE,
}

const TEX_FIELD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetField.png")
const TEX_HOUSE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const TEX_NATURE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetNature.png")
const TEX_INTERIOR_FLOOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/Interior/TilesetInteriorFloor.png")
const TEX_WATERMILL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/WaterMill/Watermill_A_34x36.png")
const TEX_MILL_BLADES: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/MillPropeller/MillPropeller_A_64x64.png")
const TEX_LEAF_PINK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/LeafPink.png")
const TEX_FIRE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/Fire.png")
const TEX_CIRCLE_ORANGE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png")
const TEX_MAGIC_SPARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png")

const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const TEX_VILLAGER: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager/SpriteSheet.png")
const TEX_WOMAN: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Woman/SpriteSheet.png")
const TEX_OLD_MAN: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/OldMan/SpriteSheet.png")
const TEX_CHILD: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Child/SpriteSheet.png")

const EMOTE_HAPPY: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote27.png")
const EMOTE_HEART: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote11.png")
const EMOTE_EXCLAM: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote21.png")
const EMOTE_DOTS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote20.png")
const EMOTE_BLANK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote5.png")
const EMOTE_SMILE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote6.png")
const FONT_PIXEL: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")

const ALTAR_ORIGIN: Vector3 = Vector3(-40.0, 0.0, 0.0)
const HERO_PIXEL_SIZE: float = 0.044
const WALK_FPS: float = 8.0

@onready var _left_vp_container: SubViewportContainer = $SplitContainer/LeftViewportContainer
@onready var _right_vp_container: SubViewportContainer = $SplitContainer/RightViewportContainer
@onready var _left_sub_vp: SubViewport = $SplitContainer/LeftViewportContainer/LeftSubViewport
@onready var _right_sub_vp: SubViewport = $SplitContainer/RightViewportContainer/RightSubViewport

@onready var _altar_light: OmniLight3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/AltarLight
@onready var _sunset_sun: DirectionalLight3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/SunsetSun
@onready var _altar_cam: Camera3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/AltarCamera
@onready var _sunset_cam: Camera3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/SunsetCamera
@onready var _altar_zone: Node3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/AltarZone
@onready var _sunset_village: Node3D = $SplitContainer/LeftViewportContainer/LeftSubViewport/LeftWorld/SunsetVillage

@onready var _stasis_cam: Camera3D = $SplitContainer/RightViewportContainer/RightSubViewport/RightWorld/StasisCamera
@onready var _stasis_village: Node3D = $SplitContainer/RightViewportContainer/RightSubViewport/RightWorld/StasisVillage

@onready var _divider_line: ColorRect = $HUDLayer/DividerLine
@onready var _top_bar: ColorRect = $HUDLayer/TopBar
@onready var _bottom_bar: ColorRect = $HUDLayer/BottomBar
@onready var _skip_hint: Label = $HUDLayer/BottomBar/SkipHint
@onready var _choice_hint: Label = $HUDLayer/BottomBar/ChoiceHintLabel

@onready var _choice_overlay: Control = $HUDLayer/ChoiceOverlay
@onready var _left_choice_pane: Control = $HUDLayer/ChoiceOverlay/LeftChoicePane
@onready var _right_choice_pane: Control = $HUDLayer/ChoiceOverlay/RightChoicePane
@onready var _left_card: PanelContainer = $HUDLayer/ChoiceOverlay/LeftChoicePane/LeftChoiceCard
@onready var _right_card: PanelContainer = $HUDLayer/ChoiceOverlay/RightChoicePane/RightChoiceCard
@onready var _left_title_label: Label = $HUDLayer/ChoiceOverlay/LeftChoicePane/LeftChoiceCard/Margin/VBox/TitleLabel
@onready var _left_sub_label: Label = $HUDLayer/ChoiceOverlay/LeftChoicePane/LeftChoiceCard/Margin/VBox/SubLabel
@onready var _right_title_label: Label = $HUDLayer/ChoiceOverlay/RightChoicePane/RightChoiceCard/Margin/VBox/TitleLabel
@onready var _right_sub_label: Label = $HUDLayer/ChoiceOverlay/RightChoicePane/RightChoiceCard/Margin/VBox/SubLabel

@onready var _ending_banner: Control = $HUDLayer/EndingBanner
@onready var _ending_title: Label = $HUDLayer/EndingBanner/EndingTitle
@onready var _ending_subtitle: Label = $HUDLayer/EndingBanner/EndingSubtitle
@onready var _return_menu_btn: Button = $HUDLayer/EndingBanner/ReturnMenuButton

@onready var _flash_rect: ColorRect = $HUDLayer/FlashRect
@onready var _fade_rect: ColorRect = $HUDLayer/FadeRect

var _phase: int = Phase.INTRO
var _anim_time: float = 0.0
var _selected_side: int = 0 # 0 = neutral 50/50, -1 = Left (Sunset/SHIFT), 1 = Right (Stasis/[ ])
var _choice_input_delay: float = 0.0
var _is_finished: bool = false
var _last_mouse_pos: Vector2 = Vector2(-1000.0, -1000.0)

# Altar entities (Phase 1)
var _altar_hero: Sprite3D
var _altar_hero_moving: bool = true
var _altar_seal_label: Label3D
var _altar_ring: Sprite3D
var _altar_back_circle: Sprite3D
var _altar_light_pillar: MeshInstance3D
var _altar_sparks: CPUParticles3D
var _altar_shards: Array[Dictionary] = []
var _altar_brazier_flames: Array[Dictionary] = []
var _altar_fire_hframes: int = 12
var _altar_ring_timer: float = 0.0
var _altar_cam_arc_t: float = 0.0
var _altar_cam_fov: float = 36.0

# Sunset Village entities (Left)
var _sunset_hero: Sprite3D
var _sunset_hero_emote: Sprite3D
var _sunset_mill_wheel: Sprite3D
var _sunset_mill_blades: Sprite3D
var _sunset_wheel_timer: float = 0.0
var _sunset_mill_speed: float = 1.25
var _sunset_petals: CPUParticles3D
var _sunset_celebrating: bool = false
var _sunset_villagers: Array[Dictionary] = []
var _sunset_cam_pos: Vector3 = Vector3(-0.2, 3.2, 6.5)
var _sunset_cam_target: Vector3 = Vector3(0.0, 0.7, -0.9)
var _sunset_cam_fov: float = 40.0

# Stasis Village entities (Right)
var _stasis_hero: Sprite3D
var _stasis_hero_mask: Sprite3D
var _stasis_mill_wheel: Sprite3D
var _stasis_mill_blades: Sprite3D
var _stasis_villagers: Array[Dictionary] = []
var _stasis_cam_pos: Vector3 = Vector3(0.0, 3.2, 6.5)
var _stasis_cam_target: Vector3 = Vector3(0.0, 0.7, -0.9)
var _stasis_cam_fov: float = 40.0

var _style_left_idle: StyleBoxFlat
var _style_left_hover: StyleBoxFlat
var _style_right_idle: StyleBoxFlat
var _style_right_hover: StyleBoxFlat

var _phase_tween: Tween
var _split_tween: Tween
var _fx_tween: Tween
var _aux_tweens: Array[Tween] = []


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_enforce_ui_mouse_and_pixel_settings()
	_init_card_styles()
	_build_altar_zone()
	_build_village_diorama(_sunset_village, true)
	_build_village_diorama(_stasis_village, false)

	_return_menu_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", 1.0, 1.0)
		_finish_cutscene()
	)
	GameState.language_changed.connect(_on_language_changed)
	_refresh_texts()
	_start_phase1_intro()


func _refresh_texts() -> void:
	_left_title_label.text = GameState.t("ending_left_title")
	_left_sub_label.text = GameState.t("ending_left_sub")
	_right_title_label.text = GameState.t("ending_right_title")
	_right_sub_label.text = GameState.t("ending_right_sub")
	_skip_hint.text = GameState.t("ending_skip_to_choice")
	_choice_hint.text = GameState.t("ending_choice_hint")
	_return_menu_btn.text = GameState.t("ending_return_menu")
	if _phase == Phase.ENDING_SUNSET:
		if _ending_title.text != "NO [ ] ALLOWED" and _ending_title.text != "NO ***** ALLOWED":
			_ending_title.text = GameState.t("ending_a_title")
		_ending_subtitle.text = GameState.t("ending_a_subtitle")
	elif _phase == Phase.ENDING_STASIS:
		_ending_title.text = GameState.t("ending_b_title")
		_ending_subtitle.text = GameState.t("ending_b_subtitle")


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _enforce_ui_mouse_and_pixel_settings() -> void:
	var ignore_nodes: Array[Control] = [
		self,
		$SplitContainer as Control,
		_left_vp_container,
		_right_vp_container,
		_divider_line,
		_top_bar,
		_bottom_bar,
		_skip_hint,
		_choice_hint,
		_choice_overlay,
		_left_choice_pane,
		_right_choice_pane,
		_left_card,
		_right_card,
		_ending_banner,
		_ending_title,
		_ending_subtitle,
		_flash_rect,
		_fade_rect,
	]
	for ctrl: Control in ignore_nodes:
		if ctrl != null:
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_set_recursive_mouse_ignore(_left_card)
	_set_recursive_mouse_ignore(_right_card)

	for item: CanvasItem in [_left_card, _right_card, _skip_hint, _choice_hint, _ending_title, _ending_subtitle, _return_menu_btn]:
		if item != null:
			item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if item is Control:
				(item as Control).scale = Vector2.ONE


func _set_recursive_mouse_ignore(root: Node) -> void:
	if root == null:
		return
	if root is Control:
		var ctrl := root as Control
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ctrl.scale = Vector2.ONE
	for child: Node in root.get_children():
		_set_recursive_mouse_ignore(child)


func _input(event: InputEvent) -> void:
	if _is_finished:
		return

	if _phase == Phase.INTRO:
		if event is InputEventKey:
			var key_ev := event as InputEventKey
			if key_ev.pressed and not key_ev.echo:
				if key_ev.keycode in [KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
					get_viewport().set_input_as_handled()
					_enter_choice_phase()
		return

	if _phase == Phase.CHOICE:
		if event is InputEventMouseMotion:
			var mouse_pos: Vector2 = get_viewport().get_mouse_position()
			if mouse_pos.distance_squared_to(_last_mouse_pos) > 1.0:
				_last_mouse_pos = mouse_pos
				var split_x: float = _left_vp_container.size.x
				set_selected_side(-1 if mouse_pos.x < split_x else 1, true)
			return

		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _choice_input_delay <= 0.0:
				var mouse_x: float = get_viewport().get_mouse_position().x
				var split_x: float = _left_vp_container.size.x
				set_selected_side(-1 if mouse_x < split_x else 1, false)
				get_viewport().set_input_as_handled()
				_confirm_choice()
			return

		if event is InputEventKey:
			var key_ev := event as InputEventKey
			if key_ev.pressed and not key_ev.echo:
				if key_ev.keycode in [KEY_A, KEY_LEFT]:
					get_viewport().set_input_as_handled()
					set_selected_side(-1, true)
				elif key_ev.keycode in [KEY_D, KEY_RIGHT]:
					get_viewport().set_input_as_handled()
					set_selected_side(1, true)
				elif key_ev.keycode == KEY_SHIFT:
					if _choice_input_delay <= 0.0:
						set_selected_side(-1, false)
						get_viewport().set_input_as_handled()
						_confirm_choice()
				elif key_ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
					if _choice_input_delay <= 0.0:
						if _selected_side == 0:
							var mx: float = get_viewport().get_mouse_position().x
							set_selected_side(-1 if mx < _left_vp_container.size.x else 1, false)
						get_viewport().set_input_as_handled()
						_confirm_choice()
		return

	if (_phase == Phase.ENDING_SUNSET or _phase == Phase.ENDING_STASIS) and _return_menu_btn.visible:
		if event is InputEventKey:
			var key_ev := event as InputEventKey
			if key_ev.pressed and not key_ev.echo:
				if key_ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
					get_viewport().set_input_as_handled()
					_finish_cutscene()


func _process(delta: float) -> void:
	_anim_time += delta

	if _phase == Phase.INTRO:
		_update_altar_zone(delta)
	else:
		if _phase == Phase.CHOICE and _choice_input_delay > 0.0:
			_choice_input_delay = maxf(0.0, _choice_input_delay - delta)
		_update_sunset_village(delta)
		_update_stasis_village(delta)
		_update_cameras_split()

	if _divider_line.visible or _choice_overlay.visible:
		_sync_split_layout()


func _sync_split_layout() -> void:
	var total_w: float = size.x
	var total_h: float = size.y
	if total_w <= 0.0:
		total_w = 480.0
	if total_h <= 0.0:
		total_h = 270.0

	var split_x: float = roundf(_left_vp_container.size.x)
	if split_x <= 0.0 or split_x >= total_w:
		split_x = roundf(total_w * 0.5)

	if _divider_line.visible:
		_divider_line.position.x = split_x - 1.0
		_divider_line.size = Vector2(2.0, total_h)

	if _choice_overlay.visible:
		var left_w: float = maxf(0.0, split_x - 1.0)
		var right_x: float = split_x + 1.0
		var right_w: float = maxf(0.0, total_w - right_x)

		_left_choice_pane.position = Vector2.ZERO
		_left_choice_pane.size = Vector2(left_w, total_h)

		_right_choice_pane.position = Vector2(right_x, 0.0)
		_right_choice_pane.size = Vector2(right_w, total_h)

		var left_card_w: float = clampf(left_w - 16.0, 120.0, 164.0)
		var right_card_w: float = clampf(right_w - 16.0, 120.0, 164.0)
		var left_y: float = 180.0 if _selected_side == -1 else 184.0
		var right_y: float = 180.0 if _selected_side == 1 else 184.0

		_left_card.scale = Vector2.ONE
		_left_card.size = Vector2(left_card_w, 54.0)
		_left_card.position = Vector2(roundf((left_w - left_card_w) * 0.5), left_y)

		_right_card.scale = Vector2.ONE
		_right_card.size = Vector2(right_card_w, 54.0)
		_right_card.position = Vector2(roundf((right_w - right_card_w) * 0.5), right_y)


func _update_altar_zone(delta: float) -> void:
	# Smooth quadratic Bezier camera arc toward the sanctuary altar
	var t: float = clampf(_altar_cam_arc_t, 0.0, 1.0)
	var omt: float = 1.0 - t
	var p0: Vector3 = ALTAR_ORIGIN + Vector3(-2.1, 2.25, 6.2)
	var p1: Vector3 = ALTAR_ORIGIN + Vector3(-1.35, 1.90, 6.05)
	var p2: Vector3 = ALTAR_ORIGIN + Vector3(-0.25, 2.0, 5.6)
	var cam_pos: Vector3 = (omt * omt) * p0 + (2.0 * omt * t) * p1 + (t * t) * p2
	var cam_target: Vector3 = (ALTAR_ORIGIN + Vector3(-0.7, 1.3, -0.5)).lerp(ALTAR_ORIGIN + Vector3(0.0, 1.62, -0.45), t)

	_altar_cam.position = cam_pos
	_altar_cam.fov = _altar_cam_fov
	_altar_cam.look_at(cam_target, Vector3.UP)

	if _altar_hero != null:
		if _altar_hero_moving:
			var step_f: int = int(floor(_anim_time * WALK_FPS)) % 4
			_altar_hero.frame_coords = Vector2i(3, step_f) # Walking right
			_altar_hero.position.y = absf(sin(_anim_time * WALK_FPS * PI)) * 0.04
		else:
			_altar_hero.frame_coords = Vector2i(3, 0) # Idle facing altar
			_altar_hero.position.y = 0.0

	if _altar_seal_label != null:
		_altar_seal_label.position.y = 1.92 + sin(_anim_time * 3.0) * 0.06
		_altar_seal_label.rotation.y = sin(_anim_time * 1.4) * 0.14

	if _altar_back_circle != null:
		_altar_back_circle.rotation.z += delta * 1.05
		_altar_back_circle.position.y = 1.92 + sin(_anim_time * 3.0) * 0.03

	if _altar_light_pillar != null:
		var p_mat := _altar_light_pillar.material_override as StandardMaterial3D
		if p_mat != null:
			p_mat.albedo_color.a = 0.13 + sin(_anim_time * 2.6) * 0.03

	_altar_ring_timer += delta
	if _altar_ring_timer >= 0.12 and _altar_ring != null:
		_altar_ring_timer = 0.0
		_altar_ring.frame = (_altar_ring.frame + 1) % 4
	if _altar_ring != null:
		_altar_ring.rotation.y += delta * 0.55

	# Orbiting floating stone shards around the seal
	for shard_entry: Dictionary in _altar_shards:
		var shard: MeshInstance3D = shard_entry["node"] as MeshInstance3D
		if shard == null:
			continue
		var angle: float = float(shard_entry["angle"]) + _anim_time * float(shard_entry["speed"])
		var radius: float = float(shard_entry["radius"])
		var base_y: float = float(shard_entry["base_y"])
		var bob_phase: float = float(shard_entry["bob_phase"])
		shard.position = Vector3(
			cos(angle) * radius,
			base_y + sin(_anim_time * 2.2 + bob_phase) * 0.09,
			-0.45 + sin(angle) * radius * 0.7
		)
		shard.rotation.x += delta * 0.9
		shard.rotation.y += delta * 1.15

	# Animated ritual brazier flames & warm light flicker
	var min_fire_frame: int = mini(2, maxi(0, _altar_fire_hframes - 1))
	var max_fire_frame: int = mini(7, maxi(0, _altar_fire_hframes - 1))
	for b_entry: Dictionary in _altar_brazier_flames:
		var flame: Sprite3D = b_entry["sprite"] as Sprite3D
		var light: OmniLight3D = b_entry["light"] as OmniLight3D
		var b_phase: float = float(b_entry["phase"])
		var b_timer: float = float(b_entry["timer"]) + delta
		if b_timer >= 0.10:
			b_timer = 0.0
			var next_f: int = int(b_entry["frame"]) + 1
			if next_f > max_fire_frame:
				next_f = min_fire_frame
			b_entry["frame"] = next_f
			if flame != null:
				flame.frame = next_f % maxi(1, _altar_fire_hframes)
		b_entry["timer"] = b_timer
		if flame != null:
			flame.scale = Vector3.ONE * (1.0 + sin(_anim_time * 9.0 + b_phase) * 0.05)
		if light != null:
			light.light_energy = 1.55 + sin(_anim_time * 7.5 + b_phase) * 0.25 + cos(_anim_time * 13.0 + b_phase) * 0.10

	if _altar_light != null:
		_altar_light.light_energy = 2.15 + sin(_anim_time * 4.5) * 0.4


func _update_sunset_village(delta: float) -> void:
	if _sunset_mill_blades != null:
		_sunset_mill_blades.rotation.z -= delta * _sunset_mill_speed

	_sunset_wheel_timer += delta * (_sunset_mill_speed / 1.25)
	if _sunset_wheel_timer >= 0.15 and _sunset_mill_wheel != null:
		_sunset_wheel_timer = 0.0
		_sunset_mill_wheel.frame = (_sunset_mill_wheel.frame + 1) % 3

	if _sunset_hero != null:
		_sunset_hero.position.y = sin(_anim_time * 3.0) * 0.02 if not _sunset_celebrating else absf(sin(_anim_time * 6.5)) * 0.12

	for entry: Dictionary in _sunset_villagers:
		var spr: Sprite3D = entry["sprite"] as Sprite3D
		var emote: Sprite3D = entry["emote"] as Sprite3D
		var phase_off: float = float(entry["phase"])
		var speed: float = 6.2 if _sunset_celebrating else 2.2
		var amp: float = 0.11 if _sunset_celebrating else 0.025
		spr.position.y = absf(sin(_anim_time * speed + phase_off)) * amp
		if emote != null and emote.visible:
			emote.position.y = 0.92 + sin(_anim_time * 4.2 + phase_off) * 0.05


func _update_stasis_village(_delta: float) -> void:
	if _stasis_hero_mask != null and _stasis_hero_mask.visible:
		if _stasis_hero_mask.modulate.a >= 0.98 and _stasis_hero_mask.alpha_cut != SpriteBase3D.ALPHA_CUT_DISCARD:
			_stasis_hero_mask.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD


func _update_cameras_split() -> void:
	if _sunset_cam != null:
		_sunset_cam.position = _sunset_cam_pos
		_sunset_cam.fov = _sunset_cam_fov
		_sunset_cam.look_at(_sunset_cam_target, Vector3.UP)

	if _stasis_cam != null:
		_stasis_cam.position = _stasis_cam_pos
		_stasis_cam.fov = _stasis_cam_fov
		_stasis_cam.look_at(_stasis_cam_target, Vector3.UP)


func _start_phase1_intro() -> void:
	_phase = Phase.INTRO
	_altar_cam.current = true
	_sunset_cam.current = false
	_left_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_right_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_right_vp_container.visible = false
	_divider_line.visible = false
	_choice_overlay.visible = false
	_choice_hint.visible = false
	_ending_banner.visible = false
	_skip_hint.visible = true
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_altar_cam_arc_t = 0.0
	_altar_cam_fov = 36.0

	AudioManager.play_cutscene_music("ending_choice", 0.5)

	_kill_tween(_phase_tween)
	_phase_tween = create_tween()
	_phase_tween.set_parallel(true)

	# Fade in from black
	_phase_tween.tween_property(_fade_rect, "color:a", 0.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Camera glides along a cinematic arc toward the sanctuary altar
	_phase_tween.tween_property(self, "_altar_cam_arc_t", 1.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(self, "_altar_cam_fov", 31.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Hero walks up to local x = -1.05 in front of the stepped altar
	_phase_tween.tween_property(_altar_hero, "position:x", -1.05, 2.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_phase_tween.tween_callback(func() -> void:
		_altar_hero_moving = false
		AudioManager.play_sfx("phase_switch", 1.05, 0.0)
	).set_delay(2.75)

	# Seal destabilizes & bright white flash hits at 4.0..4.2s before split cut
	_phase_tween.tween_property(_altar_seal_label, "scale", Vector3.ONE * 1.45, 0.75).set_delay(3.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_phase_tween.tween_property(_flash_rect, "color:a", 0.96, 0.35).set_delay(3.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_phase_tween.tween_callback(_enter_choice_phase).set_delay(4.2)


func _enter_choice_phase() -> void:
	if _phase != Phase.INTRO:
		return
	_kill_tween(_phase_tween)
	_phase = Phase.CHOICE
	_selected_side = 0
	_choice_input_delay = 0.35
	_fade_rect.color.a = 0.0
	_skip_hint.visible = false

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_last_mouse_pos = get_viewport().get_mouse_position()

	_altar_cam.current = false
	_sunset_cam.current = true

	_left_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_right_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_left_vp_container.visible = true
	_right_vp_container.visible = true
	_left_vp_container.size_flags_stretch_ratio = 1.0
	_right_vp_container.size_flags_stretch_ratio = 1.0

	_divider_line.visible = true
	_divider_line.modulate.a = 1.0

	_choice_overlay.visible = true
	_choice_overlay.modulate.a = 0.0
	_choice_hint.visible = true
	_choice_hint.modulate.a = 0.0
	_update_card_visuals()
	_sync_split_layout()

	# Smoothly dissolve the white flash and bring in split UI
	_kill_tween(_fx_tween)
	_fx_tween = create_tween()
	_fx_tween.set_parallel(true)
	_fx_tween.tween_property(_flash_rect, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_property(_top_bar, "offset_bottom", 14.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_property(_bottom_bar, "offset_top", -26.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_property(_choice_overlay, "modulate:a", 1.0, 0.45).set_delay(0.15)
	_fx_tween.tween_property(_choice_hint, "modulate:a", 1.0, 0.45).set_delay(0.15)


func set_selected_side(side: int, play_hover_sfx: bool = true) -> void:
	if _phase != Phase.CHOICE or _selected_side == side:
		return
	_selected_side = side
	if play_hover_sfx and side != 0:
		var pitch: float = 1.12 if side == -1 else 0.88
		AudioManager.play_sfx("ui_hover", pitch, -3.0, 0.08)

	_kill_tween(_split_tween)
	_split_tween = create_tween()
	_split_tween.set_parallel(true)
	if side == 0:
		_split_tween.tween_property(_left_vp_container, "size_flags_stretch_ratio", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(_right_vp_container, "size_flags_stretch_ratio", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_sunset_cam_pos", Vector3(-0.2, 3.2, 6.5), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_stasis_cam_pos", Vector3(0.0, 3.2, 6.5), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif side == -1:
		# 62% / 38% balanced emphasis (1.55 vs 0.95)
		_split_tween.tween_property(_left_vp_container, "size_flags_stretch_ratio", 1.55, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(_right_vp_container, "size_flags_stretch_ratio", 0.95, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_sunset_cam_pos", Vector3(-0.35, 3.05, 6.15), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_stasis_cam_pos", Vector3(0.0, 3.25, 6.65), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		# 38% / 62% balanced emphasis (0.95 vs 1.55)
		_split_tween.tween_property(_left_vp_container, "size_flags_stretch_ratio", 0.95, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(_right_vp_container, "size_flags_stretch_ratio", 1.55, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_sunset_cam_pos", Vector3(-0.15, 3.25, 6.65), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_split_tween.tween_property(self, "_stasis_cam_pos", Vector3(0.0, 3.05, 6.15), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_update_card_visuals()


func _update_card_visuals() -> void:
	_left_card.scale = Vector2.ONE
	_right_card.scale = Vector2.ONE

	if _selected_side == 0:
		_left_card.add_theme_stylebox_override("panel", _style_left_idle)
		_right_card.add_theme_stylebox_override("panel", _style_right_idle)
		_left_card.modulate = Color(1.0, 1.0, 1.0, 0.94)
		_right_card.modulate = Color(1.0, 1.0, 1.0, 0.94)
	elif _selected_side == -1:
		_left_card.add_theme_stylebox_override("panel", _style_left_hover)
		_right_card.add_theme_stylebox_override("panel", _style_right_idle)
		_left_card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_right_card.modulate = Color(0.84, 0.88, 0.94, 0.78)
	else:
		_left_card.add_theme_stylebox_override("panel", _style_left_idle)
		_right_card.add_theme_stylebox_override("panel", _style_right_hover)
		_left_card.modulate = Color(0.88, 0.82, 0.80, 0.78)
		_right_card.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _confirm_choice() -> void:
	if _phase != Phase.CHOICE or _selected_side == 0:
		return
	AudioManager.play_sfx("ui_click", 1.0, 1.0)
	if _selected_side == -1:
		_play_ending_sunset()
	else:
		_play_ending_stasis()


func _play_ending_sunset() -> void:
	_phase = Phase.ENDING_SUNSET
	GameState.is_shift_unlocked = true

	AudioManager.play_sfx("shift_unlock", 1.0, 2.0)
	AudioManager.play_cutscene_music("ending_sunset", 0.55)

	_flash_rect.color = Color(1.0, 0.88, 0.58, 0.25)

	_kill_tween(_split_tween)
	_split_tween = create_tween()
	_split_tween.set_parallel(true)
	_split_tween.tween_property(_choice_overlay, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_split_tween.tween_property(_choice_hint, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_split_tween.tween_property(_flash_rect, "color:a", 0.62, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_split_tween.tween_property(_left_vp_container, "size_flags_stretch_ratio", 4.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_split_tween.tween_property(_right_vp_container, "size_flags_stretch_ratio", 0.12, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_split_tween.tween_property(_divider_line, "modulate:a", 0.0, 0.32).set_delay(0.1)
	_split_tween.chain().tween_callback(func() -> void:
		_choice_overlay.visible = false
		_choice_hint.visible = false
		_right_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_right_vp_container.visible = false
		_divider_line.visible = false
		_left_vp_container.size_flags_stretch_ratio = 1.0
	)
	_split_tween.chain().tween_property(_flash_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# World awakens in sunset gold
	_sunset_celebrating = true
	if _sunset_petals != null:
		_sunset_petals.emitting = true

	for i: int in _sunset_villagers.size():
		var entry: Dictionary = _sunset_villagers[i]
		var emote: Sprite3D = entry["emote"] as Sprite3D
		if emote != null:
			emote.texture = EMOTE_HEART if i % 2 == 0 else EMOTE_HAPPY
			emote.visible = true
			emote.scale = Vector3.ZERO
			var e_tw: Tween = _make_aux_tween()
			e_tw.tween_property(emote, "scale", Vector3.ONE, 0.35).set_delay(0.55 + float(i) * 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _sunset_hero_emote != null:
		_sunset_hero_emote.texture = EMOTE_HAPPY
		_sunset_hero_emote.visible = true
		_sunset_hero_emote.scale = Vector3.ZERO
		var h_tw: Tween = _make_aux_tween()
		h_tw.tween_property(_sunset_hero_emote, "scale", Vector3.ONE, 0.38).set_delay(0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Cinematic camera sweep & warm golden sunset intensification
	_kill_tween(_phase_tween)
	_phase_tween = create_tween()
	_phase_tween.set_parallel(true)
	_phase_tween.tween_property(self, "_sunset_mill_speed", 2.35, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_phase_tween.tween_property(self, "_sunset_cam_pos", Vector3(0.75, 2.55, 5.65), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(self, "_sunset_cam_target", Vector3(-0.2, 1.1, -1.6), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(self, "_sunset_cam_fov", 42.0, 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(_sunset_sun, "light_color", Color(1.0, 0.62, 0.28, 1.0), 3.6)

	# Banner sequence: NO [ ] ALLOWED -> glitch -> SHIFT ALLOWED
	_ending_banner.visible = true
	_ending_banner.modulate.a = 1.0
	_ending_title.text = "NO [ ] ALLOWED"
	_ending_title.modulate = Color(0.92, 0.90, 0.94, 0.0)
	_ending_title.add_theme_color_override("font_outline_color", Color(0.24, 0.08, 0.05, 1.0))
	_ending_title.add_theme_constant_override("outline_size", 5)
	_ending_subtitle.text = GameState.t("ending_a_subtitle")
	_ending_subtitle.modulate = Color(1.0, 0.92, 0.78, 0.0)
	_return_menu_btn.visible = false
	_return_menu_btn.modulate.a = 0.0

	var b_tw: Tween = _make_aux_tween()
	b_tw.tween_property(_ending_title, "modulate:a", 1.0, 0.45).set_delay(1.35)
	b_tw.tween_callback(func() -> void:
		_ending_title.text = "NO ***** ALLOWED"
		AudioManager.play_sfx("phase_switch", 1.25, -2.0)
	).set_delay(0.45)
	b_tw.tween_callback(func() -> void:
		_ending_title.text = GameState.t("ending_a_title")
		_ending_title.modulate = Color(1.0, 0.88, 0.36, 1.0)
		AudioManager.play_sfx("jingle_victory", 1.0, 1.5)
	).set_delay(0.22)
	b_tw.tween_property(_ending_subtitle, "modulate:a", 1.0, 0.55).set_delay(0.4)
	b_tw.tween_callback(func() -> void:
		_return_menu_btn.visible = true
	).set_delay(0.45)
	b_tw.tween_property(_return_menu_btn, "modulate:a", 1.0, 0.45)


func _play_ending_stasis() -> void:
	_phase = Phase.ENDING_STASIS
	GameState.is_shift_unlocked = false

	AudioManager.play_sfx("phase_switch", 0.72, 1.0)
	AudioManager.play_cutscene_music("ending_stasis", 0.55)

	_flash_rect.color = Color(0.86, 0.94, 1.0, 0.22)

	_kill_tween(_split_tween)
	_split_tween = create_tween()
	_split_tween.set_parallel(true)
	_split_tween.tween_property(_choice_overlay, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_split_tween.tween_property(_choice_hint, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_split_tween.tween_property(_flash_rect, "color:a", 0.56, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_split_tween.tween_property(_right_vp_container, "size_flags_stretch_ratio", 4.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_split_tween.tween_property(_left_vp_container, "size_flags_stretch_ratio", 0.12, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_split_tween.tween_property(_divider_line, "modulate:a", 0.0, 0.32).set_delay(0.1)
	_split_tween.chain().tween_callback(func() -> void:
		_choice_overlay.visible = false
		_choice_hint.visible = false
		_left_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_left_vp_container.visible = false
		_divider_line.visible = false
		_right_vp_container.size_flags_stretch_ratio = 1.0
	)
	_split_tween.chain().tween_property(_flash_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Propeller twitches once then halts forever
	if _stasis_mill_blades != null:
		var m_tw: Tween = _make_aux_tween()
		m_tw.tween_property(_stasis_mill_blades, "rotation:z", -0.14, 0.16).set_delay(0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		m_tw.tween_callback(func() -> void:
			AudioManager.play_sfx("mill_clang", 0.78, -2.0)
		)
		m_tw.tween_property(_stasis_mill_blades, "rotation:z", -0.09, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	# Blank smiling mask descends onto Hero's head
	if _stasis_hero_mask != null:
		_stasis_hero_mask.visible = true
		_stasis_hero_mask.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_stasis_hero_mask.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_stasis_hero_mask.position = Vector3(0.0, 1.75, 0.58)
		var mask_tw: Tween = _make_aux_tween(true)
		mask_tw.tween_property(_stasis_hero_mask, "modulate:a", 1.0, 0.85).set_delay(0.75)
		mask_tw.tween_property(_stasis_hero_mask, "position:y", 0.86, 1.65).set_delay(0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Camera pulls back symmetrically over frozen town
	_kill_tween(_phase_tween)
	_phase_tween = create_tween()
	_phase_tween.set_parallel(true)
	_phase_tween.tween_property(self, "_stasis_cam_pos", Vector3(0.0, 3.55, 7.6), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(self, "_stasis_cam_target", Vector3(0.0, 0.75, -0.9), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phase_tween.tween_property(self, "_stasis_cam_fov", 42.0, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Cold title reveal
	_ending_banner.visible = true
	_ending_banner.modulate.a = 1.0
	_ending_title.text = GameState.t("ending_b_title")
	_ending_title.modulate = Color(0.88, 0.95, 1.0, 0.0)
	_ending_title.add_theme_color_override("font_outline_color", Color(0.10, 0.14, 0.22, 1.0))
	_ending_title.add_theme_constant_override("outline_size", 5)
	_ending_subtitle.text = GameState.t("ending_b_subtitle")
	_ending_subtitle.modulate = Color(0.78, 0.86, 0.94, 0.0)
	_return_menu_btn.visible = false
	_return_menu_btn.modulate.a = 0.0

	var b_tw: Tween = _make_aux_tween()
	b_tw.tween_property(_ending_title, "modulate:a", 1.0, 0.8).set_delay(2.55)
	b_tw.tween_property(_ending_subtitle, "modulate:a", 1.0, 0.65).set_delay(0.35)
	b_tw.tween_callback(func() -> void:
		_return_menu_btn.visible = true
	).set_delay(0.45)
	b_tw.tween_property(_return_menu_btn, "modulate:a", 1.0, 0.45)


func _build_altar_zone() -> void:
	_altar_shards.clear()
	_altar_brazier_flames.clear()

	# Stone floor platform over the abyss (Z = -2.4..+4.4, keeping Z > +1.4 completely empty)
	var tile_tex: ImageTexture = _create_bordered_floor_tile(TEX_INTERIOR_FLOOR, Rect2i(192, 208, 16, 16))
	var platform_mat := StandardMaterial3D.new()
	platform_mat.albedo_texture = tile_tex
	platform_mat.albedo_color = Color(0.56, 0.58, 0.68, 1.0)
	platform_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	platform_mat.uv1_scale = Vector3(12.0, 7.0, 1.0)
	platform_mat.roughness = 1.0
	platform_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var platform_mesh := BoxMesh.new()
	platform_mesh.size = Vector3(11.6, 0.55, 6.8)
	var platform_node := MeshInstance3D.new()
	platform_node.mesh = platform_mesh
	platform_node.position = Vector3(0.0, -0.275, 1.0)
	platform_node.material_override = platform_mat
	_altar_zone.add_child(platform_node)

	# Sanctuary stone materials
	var dark_stone_mat := StandardMaterial3D.new()
	dark_stone_mat.albedo_texture = tile_tex
	dark_stone_mat.albedo_color = Color(0.28, 0.27, 0.36, 1.0)
	dark_stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dark_stone_mat.uv1_scale = Vector3(1.5, 1.0, 1.5)
	dark_stone_mat.roughness = 1.0
	dark_stone_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var trim_stone_mat := StandardMaterial3D.new()
	trim_stone_mat.albedo_texture = tile_tex
	trim_stone_mat.albedo_color = Color(0.64, 0.62, 0.72, 1.0)
	trim_stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	trim_stone_mat.uv1_scale = Vector3(2.0, 0.5, 2.0)
	trim_stone_mat.roughness = 1.0
	trim_stone_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var obelisk_mat := StandardMaterial3D.new()
	obelisk_mat.albedo_texture = tile_tex
	obelisk_mat.albedo_color = Color(0.20, 0.19, 0.28, 1.0)
	obelisk_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	obelisk_mat.uv1_scale = Vector3(1.0, 4.0, 1.0)
	obelisk_mat.roughness = 1.0
	obelisk_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var rune_strip_mat := StandardMaterial3D.new()
	rune_strip_mat.albedo_color = Color(1.0, 0.88, 0.48, 1.0)
	rune_strip_mat.emission_enabled = true
	rune_strip_mat.emission = Color(1.0, 0.80, 0.36, 1.0)
	rune_strip_mat.emission_energy_multiplier = 1.7
	rune_strip_mat.roughness = 1.0
	rune_strip_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	# Abyss rim curb at back of sanctuary platform (Z = -2.35)
	_add_altar_box(Vector3(11.7, 0.14, 0.24), Vector3(0.0, 0.03, -2.35), trim_stone_mat)

	# 3-stepped Stone Temple Altar at (0, 0, -0.45)
	var altar_z: float = -0.45
	# Step 1
	_add_altar_box(Vector3(3.2, 0.22, 2.0), Vector3(0.0, 0.11, altar_z), dark_stone_mat)
	_add_altar_box(Vector3(3.32, 0.06, 2.12), Vector3(0.0, 0.20, altar_z), trim_stone_mat)
	_add_altar_box(Vector3(3.35, 0.03, 2.15), Vector3(0.0, 0.13, altar_z), rune_strip_mat)
	# Step 2
	_add_altar_box(Vector3(2.25, 0.24, 1.48), Vector3(0.0, 0.34, altar_z), dark_stone_mat)
	_add_altar_box(Vector3(2.37, 0.06, 1.60), Vector3(0.0, 0.44, altar_z), trim_stone_mat)
	_add_altar_box(Vector3(2.40, 0.03, 1.63), Vector3(0.0, 0.36, altar_z), rune_strip_mat)
	# Step 3
	_add_altar_box(Vector3(1.42, 0.28, 1.02), Vector3(0.0, 0.60, altar_z), dark_stone_mat)
	_add_altar_box(Vector3(1.54, 0.07, 1.14), Vector3(0.0, 0.72, altar_z), trim_stone_mat)
	_add_altar_box(Vector3(1.57, 0.035, 1.17), Vector3(0.0, 0.63, altar_z), rune_strip_mat)
	# Central plinth atop Step 3
	_add_altar_box(Vector3(0.92, 0.44, 0.74), Vector3(0.0, 0.96, altar_z), dark_stone_mat)
	_add_altar_box(Vector3(1.06, 0.08, 0.88), Vector3(0.0, 1.21, altar_z), trim_stone_mat)
	_add_altar_box(Vector3(0.96, 0.04, 0.78), Vector3(0.0, 1.08, altar_z), rune_strip_mat)

	# 6 Tall Dark Stone Obelisks/Columns in background (Z = -4.5 .. -2.5) plunging into the abyss
	var obelisk_configs: Array[Dictionary] = [
		{"x": -4.5, "z": -3.7, "w": 0.64, "top_y": 3.2, "tilt_z": 0.04, "intact": false},
		{"x": -2.9, "z": -2.9, "w": 0.72, "top_y": 4.3, "tilt_z": 0.0, "intact": true},
		{"x": -1.4, "z": -4.3, "w": 0.56, "top_y": 2.2, "tilt_z": -0.025, "intact": false},
		{"x": 1.4, "z": -4.3, "w": 0.56, "top_y": 2.5, "tilt_z": 0.03, "intact": false},
		{"x": 2.9, "z": -2.9, "w": 0.72, "top_y": 4.5, "tilt_z": 0.0, "intact": true},
		{"x": 4.5, "z": -3.7, "w": 0.64, "top_y": 2.9, "tilt_z": -0.035, "intact": false},
	]
	var abyss_bottom_y: float = -5.5
	for o_cfg: Dictionary in obelisk_configs:
		var ox: float = float(o_cfg["x"])
		var oz: float = float(o_cfg["z"])
		var ow: float = float(o_cfg["w"])
		var top_y: float = float(o_cfg["top_y"])
		var height: float = top_y - abyss_bottom_y
		var ob_root := Node3D.new()
		ob_root.position = Vector3(ox, 0.0, oz)
		ob_root.rotation.z = float(o_cfg["tilt_z"])
		_altar_zone.add_child(ob_root)

		var shaft_mesh := BoxMesh.new()
		shaft_mesh.size = Vector3(ow, height, ow)
		var shaft := MeshInstance3D.new()
		shaft.mesh = shaft_mesh
		shaft.position = Vector3(0.0, abyss_bottom_y + height * 0.5, 0.0)
		shaft.material_override = obelisk_mat
		ob_root.add_child(shaft)

		if bool(o_cfg["intact"]):
			var cap_mesh := BoxMesh.new()
			cap_mesh.size = Vector3(ow + 0.14, 0.16, ow + 0.14)
			var cap := MeshInstance3D.new()
			cap.mesh = cap_mesh
			cap.position = Vector3(0.0, top_y - 0.18, 0.0)
			cap.material_override = trim_stone_mat
			ob_root.add_child(cap)

			var band_mesh := BoxMesh.new()
			band_mesh.size = Vector3(ow + 0.06, 0.05, ow + 0.06)
			var band := MeshInstance3D.new()
			band.mesh = band_mesh
			band.position = Vector3(0.0, top_y - 0.65, 0.0)
			band.material_override = rune_strip_mat
			ob_root.add_child(band)

	# 2 Ritual Stone Braziers at X = -2.4, +2.4, Z = -1.5
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.55, 0.18, 1.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.50, 0.14, 1.0)
	ember_mat.emission_energy_multiplier = 1.8
	ember_mat.roughness = 1.0
	ember_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var fire_h: int = maxi(1, TEX_FIRE.get_height())
	var fire_w: int = maxi(1, TEX_FIRE.get_width())
	_altar_fire_hframes = maxi(1, int(round(float(fire_w) / float(fire_h))))

	var brazier_xs: Array[float] = [-2.4, 2.4]
	for idx: int in brazier_xs.size():
		var bx: float = brazier_xs[idx]
		var bz: float = -1.5
		_add_altar_box(Vector3(0.46, 0.72, 0.46), Vector3(bx, 0.36, bz), dark_stone_mat)
		_add_altar_box(Vector3(0.62, 0.16, 0.62), Vector3(bx, 0.78, bz), trim_stone_mat)
		_add_altar_box(Vector3(0.44, 0.06, 0.44), Vector3(bx, 0.85, bz), ember_mat)

		var flame := Sprite3D.new()
		flame.texture = TEX_FIRE
		flame.hframes = _altar_fire_hframes
		flame.vframes = 1
		flame.frame = mini(2 + idx, maxi(0, _altar_fire_hframes - 1))
		flame.pixel_size = 0.052
		flame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		flame.shaded = false
		flame.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		flame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		flame.offset = Vector2(0.0, float(fire_h) * 0.45)
		flame.position = Vector3(bx, 0.84, bz)
		_altar_zone.add_child(flame)

		var b_light := OmniLight3D.new()
		b_light.light_color = Color(1.0, 0.66, 0.26, 1.0)
		b_light.light_energy = 1.6
		b_light.omni_range = 5.5
		b_light.position = Vector3(bx, 1.32, bz + 0.05)
		_altar_zone.add_child(b_light)

		_altar_brazier_flames.append({
			"sprite": flame,
			"light": b_light,
			"phase": float(idx) * 2.1,
			"timer": 0.0,
			"frame": flame.frame,
		})

	# Rotating vertical glowing runic circle behind [ ]
	_altar_back_circle = Sprite3D.new()
	_altar_back_circle.texture = TEX_CIRCLE_ORANGE
	_altar_back_circle.hframes = 4
	_altar_back_circle.vframes = 1
	_altar_back_circle.frame = 2
	_altar_back_circle.pixel_size = 0.056
	_altar_back_circle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_altar_back_circle.shaded = false
	_altar_back_circle.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_altar_back_circle.modulate = Color(1.0, 0.84, 0.38, 0.88)
	_altar_back_circle.position = Vector3(0.0, 1.92, -0.58)
	_altar_zone.add_child(_altar_back_circle)

	# Translucent golden vertical light beam rising from the seal cracks
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar_mat.albedo_color = Color(1.0, 0.85, 0.45, 0.14)
	pillar_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.28
	pillar_mesh.bottom_radius = 0.18
	pillar_mesh.height = 7.0
	pillar_mesh.radial_segments = 16
	_altar_light_pillar = MeshInstance3D.new()
	_altar_light_pillar.mesh = pillar_mesh
	_altar_light_pillar.material_override = pillar_mat
	_altar_light_pillar.position = Vector3(0.0, 4.75, -0.48)
	_altar_zone.add_child(_altar_light_pillar)

	# Glowing cracked [ ] symbol hovering above the altar
	_altar_seal_label = Label3D.new()
	_altar_seal_label.text = "[ ]"
	_altar_seal_label.font = FONT_PIXEL
	_altar_seal_label.font_size = 64
	_altar_seal_label.pixel_size = 0.0115
	_altar_seal_label.modulate = Color(0.92, 0.98, 1.0, 1.0)
	_altar_seal_label.outline_modulate = Color(0.24, 0.14, 0.06, 1.0)
	_altar_seal_label.outline_size = 10
	_altar_seal_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_altar_seal_label.position = Vector3(0.0, 1.92, -0.42)
	_altar_zone.add_child(_altar_seal_label)

	# Horizontal magic circle on altar top
	_altar_ring = Sprite3D.new()
	_altar_ring.texture = TEX_CIRCLE_ORANGE
	_altar_ring.hframes = 4
	_altar_ring.vframes = 1
	_altar_ring.pixel_size = 0.032
	_altar_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_altar_ring.shaded = false
	_altar_ring.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_altar_ring.modulate = Color(1.0, 0.82, 0.42, 0.82)
	_altar_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_altar_ring.position = Vector3(0.0, 1.27, altar_z)
	_altar_zone.add_child(_altar_ring)

	# 5 Small orbiting floating stone shards (0.15x0.15x0.15) around the seal
	var shard_mesh := BoxMesh.new()
	shard_mesh.size = Vector3(0.15, 0.15, 0.15)
	for s_i: int in 5:
		var shard := MeshInstance3D.new()
		shard.mesh = shard_mesh
		shard.material_override = trim_stone_mat
		shard.rotation = Vector3(float(s_i) * 0.7, float(s_i) * 1.1, float(s_i) * 0.5)
		_altar_zone.add_child(shard)
		_altar_shards.append({
			"node": shard,
			"angle": float(s_i) * (TAU / 5.0),
			"speed": 0.48 + float(s_i % 3) * 0.12,
			"radius": 0.96 + float(s_i % 2) * 0.28,
			"base_y": 1.56 + float(s_i) * 0.18,
			"bob_phase": float(s_i) * 1.35,
		})

	# Rare rising golden sparks (scale = 0.06)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.90, 0.48, 0.92)
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var spark_quad := QuadMesh.new()
	spark_quad.size = Vector2(1.0, 1.0)
	_altar_sparks = CPUParticles3D.new()
	_altar_sparks.mesh = spark_quad
	_altar_sparks.material_override = spark_mat
	_altar_sparks.amount = 14
	_altar_sparks.lifetime = 2.8
	_altar_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_altar_sparks.emission_box_extents = Vector3(0.38, 0.12, 0.24)
	_altar_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_altar_sparks.spread = 16.0
	_altar_sparks.gravity = Vector3(0.0, 0.14, 0.0)
	_altar_sparks.initial_velocity_min = 0.45
	_altar_sparks.initial_velocity_max = 0.92
	_altar_sparks.scale_amount_min = 0.055
	_altar_sparks.scale_amount_max = 0.065
	_altar_sparks.position = Vector3(0.0, 1.32, altar_z)
	_altar_sparks.emitting = true
	_altar_zone.add_child(_altar_sparks)

	# Hero walking toward altar (local coords inside _altar_zone, safely behind Z = +1.4)
	_altar_hero = _create_character_sprite(TEX_INSPECTOR, 3, 0, true)
	_altar_hero.position = Vector3(-2.9, 0.0, 0.78)
	_altar_zone.add_child(_altar_hero)


func _add_altar_box(box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	_altar_zone.add_child(node)
	return node


func _build_village_diorama(parent_root: Node3D, is_sunset: bool) -> void:
	var villagers_out: Array[Dictionary] = _sunset_villagers if is_sunset else _stasis_villagers

	# Ground grass
	var grass_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(16, 112, 16, 16))
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_texture = grass_tex
	grass_mat.albedo_color = Color(0.95, 0.84, 0.72, 1.0) if is_sunset else Color(0.76, 0.82, 0.86, 1.0)
	grass_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	grass_mat.uv1_scale = Vector3(36.0, 26.0, 1.0)
	grass_mat.roughness = 1.0
	grass_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(36.0, 26.0)
	var grass_node := MeshInstance3D.new()
	grass_node.mesh = grass_mesh
	grass_node.material_override = grass_mat
	parent_root.add_child(grass_node)

	# Village cobblestone road & plaza
	var dirt_tex: ImageTexture = _extract_region_texture(TEX_FIELD, Rect2i(18, 18, 12, 12))
	var path_mat := StandardMaterial3D.new()
	path_mat.albedo_texture = dirt_tex
	path_mat.albedo_color = Color(0.92, 0.78, 0.64, 1.0) if is_sunset else Color(0.78, 0.82, 0.84, 1.0)
	path_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	path_mat.uv1_scale = Vector3(24.0, 2.0, 1.0)
	path_mat.roughness = 1.0
	path_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var path_mesh := PlaneMesh.new()
	path_mesh.size = Vector2(24.0, 2.0)
	var path_node := MeshInstance3D.new()
	path_node.mesh = path_mesh
	path_node.position = Vector3(0.0, 0.01, 0.35)
	path_node.material_override = path_mat
	parent_root.add_child(path_node)

	var plaza_mesh := PlaneMesh.new()
	plaza_mesh.size = Vector2(4.4, 3.2)
	var plaza_node := MeshInstance3D.new()
	plaza_node.mesh = plaza_mesh
	plaza_node.position = Vector3(0.0, 0.015, 0.0)
	plaza_node.material_override = path_mat
	parent_root.add_child(plaza_node)

	# Mountains (Z = -4.3..-4.0)
	var prop_tint: Color = Color(0.98, 0.88, 0.82, 1.0) if is_sunset else Color(0.84, 0.88, 0.92, 1.0)
	var mountain_configs: Array[Dictionary] = [
		{"pos": Vector3(-7.0, 0.0, -4.3), "rect": Rect2(272, 160, 64, 48), "px": 0.056},
		{"pos": Vector3(-2.6, 0.0, -4.1), "rect": Rect2(272, 224, 64, 48), "px": 0.054},
		{"pos": Vector3(2.4, 0.0, -4.1), "rect": Rect2(272, 160, 64, 48), "px": 0.054},
		{"pos": Vector3(7.0, 0.0, -4.3), "rect": Rect2(272, 224, 64, 48), "px": 0.056},
	]
	for cfg: Dictionary in mountain_configs:
		var mtn := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
		mtn.modulate = prop_tint
		mtn.position = cfg["pos"]
		parent_root.add_child(mtn)

	# Mill building + spinning/frozen wheel + blades
	var mill_house := _create_region_sprite(TEX_HOUSE, Rect2(128, 0, 64, 48), 0.034, true)
	mill_house.modulate = prop_tint
	mill_house.position = Vector3(-3.35, 0.0, -2.35)
	parent_root.add_child(mill_house)

	var mill_wheel := Sprite3D.new()
	mill_wheel.texture = TEX_WATERMILL
	mill_wheel.hframes = 3
	mill_wheel.vframes = 1
	mill_wheel.frame = 0
	mill_wheel.pixel_size = 0.03
	mill_wheel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mill_wheel.shaded = true
	mill_wheel.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	mill_wheel.modulate = prop_tint
	mill_wheel.offset = Vector2(0.0, 18.0)
	mill_wheel.position = Vector3(-2.27, 0.0, -2.22)
	parent_root.add_child(mill_wheel)

	var mill_blades := Sprite3D.new()
	mill_blades.texture = TEX_MILL_BLADES
	mill_blades.hframes = 4
	mill_blades.vframes = 1
	mill_blades.frame = 0
	mill_blades.pixel_size = 0.028
	mill_blades.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mill_blades.shaded = true
	mill_blades.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	mill_blades.modulate = prop_tint
	mill_blades.position = Vector3(-3.35, 1.18, -2.18)
	parent_root.add_child(mill_blades)

	if is_sunset:
		_sunset_mill_wheel = mill_wheel
		_sunset_mill_blades = mill_blades
	else:
		_stasis_mill_wheel = mill_wheel
		_stasis_mill_blades = mill_blades

	# Houses & Sakura/Green Trees behind plaza (Z = -3.1..-1.9; nothing > Z = +1.0)
	var house_configs: Array[Dictionary] = [
		{"pos": Vector3(-0.9, 0.0, -2.35), "rect": Rect2(0, 0, 64, 48), "px": 0.032},
		{"pos": Vector3(2.2, 0.0, -2.45), "rect": Rect2(192, 0, 64, 48), "px": 0.032},
	]
	for cfg: Dictionary in house_configs:
		var house := _create_region_sprite(TEX_HOUSE, cfg["rect"], float(cfg["px"]), true)
		house.modulate = prop_tint
		house.position = cfg["pos"]
		parent_root.add_child(house)

	var tree_configs: Array[Dictionary] = [
		{"pos": Vector3(-4.9, 0.0, -2.6), "rect": Rect2(48, 288, 48, 48), "px": 0.035},
		{"pos": Vector3(-2.1, 0.0, -2.95), "rect": Rect2(0, 288, 48, 48), "px": 0.033},
		{"pos": Vector3(0.65, 0.0, -2.8), "rect": Rect2(48, 288, 48, 48), "px": 0.033},
		{"pos": Vector3(3.85, 0.0, -2.55), "rect": Rect2(0, 288, 48, 48), "px": 0.034},
	]
	for cfg: Dictionary in tree_configs:
		var tree := _create_region_sprite(TEX_NATURE, cfg["rect"], float(cfg["px"]), true)
		tree.modulate = prop_tint
		tree.position = cfg["pos"]
		parent_root.add_child(tree)

	# Villagers (Sunset = warm faces + happy emotes; Stasis = frozen with blank masks)
	var v_configs: Array[Dictionary] = [
		{"tex": TEX_OLD_MAN, "pos": Vector3(-1.85, 0.0, -0.35), "col": 0, "phase": 0.2},
		{"tex": TEX_WOMAN, "pos": Vector3(-1.15, 0.0, 0.15), "col": 3 if is_sunset else 0, "phase": 1.1},
		{"tex": TEX_CHILD, "pos": Vector3(1.1, 0.0, 0.25), "col": 2 if is_sunset else 0, "phase": 2.4},
		{"tex": TEX_VILLAGER, "pos": Vector3(1.85, 0.0, -0.3), "col": 2 if is_sunset else 0, "phase": 3.5},
	]
	for cfg: Dictionary in v_configs:
		var v_spr := _create_character_sprite(cfg["tex"] as Texture2D, int(cfg["col"]), 0, true)
		v_spr.position = cfg["pos"]
		if not is_sunset:
			v_spr.modulate = Color(0.84, 0.88, 0.92, 1.0)
		parent_root.add_child(v_spr)

		var emote := Sprite3D.new()
		emote.texture = EMOTE_DOTS if is_sunset else EMOTE_BLANK
		emote.pixel_size = 0.026
		emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		emote.shaded = false
		emote.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		emote.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		emote.position = Vector3(0.0, 0.92, 0.05)
		emote.visible = not is_sunset
		v_spr.add_child(emote)

		villagers_out.append({
			"sprite": v_spr,
			"emote": emote,
			"phase": float(cfg["phase"]),
		})

	# Hero standing in plaza
	var hero := _create_character_sprite(TEX_INSPECTOR, 0, 0, true)
	hero.position = Vector3(0.0, 0.0, 0.5)
	if not is_sunset:
		hero.modulate = Color(0.84, 0.88, 0.92, 1.0)
	parent_root.add_child(hero)

	if is_sunset:
		_sunset_hero = hero
		_sunset_hero_emote = Sprite3D.new()
		_sunset_hero_emote.texture = EMOTE_EXCLAM
		_sunset_hero_emote.pixel_size = 0.026
		_sunset_hero_emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_sunset_hero_emote.shaded = false
		_sunset_hero_emote.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_sunset_hero_emote.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_sunset_hero_emote.position = Vector3(0.0, 0.95, 0.05)
		_sunset_hero_emote.visible = false
		hero.add_child(_sunset_hero_emote)

		# Sunset pink leaf particles (one extracted leaf frame)
		var lw: int = maxi(1, TEX_LEAF_PINK.get_width() / 6)
		var lh: int = maxi(1, TEX_LEAF_PINK.get_height())
		var leaf_tex: ImageTexture = _extract_region_texture(TEX_LEAF_PINK, Rect2i(0, 0, lw, lh))
		var leaf_mat := StandardMaterial3D.new()
		leaf_mat.albedo_texture = leaf_tex
		leaf_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		leaf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_sunset_petals = CPUParticles3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.14, 0.14)
		_sunset_petals.mesh = quad
		_sunset_petals.material_override = leaf_mat
		_sunset_petals.amount = 36
		_sunset_petals.lifetime = 3.2
		_sunset_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_sunset_petals.emission_box_extents = Vector3(5.0, 1.2, 2.2)
		_sunset_petals.direction = Vector3(1.0, -0.35, 0.15)
		_sunset_petals.spread = 22.0
		_sunset_petals.gravity = Vector3(0.25, -0.25, 0.0)
		_sunset_petals.initial_velocity_min = 0.8
		_sunset_petals.initial_velocity_max = 1.65
		_sunset_petals.position = Vector3(-1.5, 2.0, -0.4)
		_sunset_petals.emitting = false
		parent_root.add_child(_sunset_petals)
	else:
		_stasis_hero = hero
		_stasis_hero_mask = Sprite3D.new()
		_stasis_hero_mask.texture = EMOTE_SMILE
		_stasis_hero_mask.pixel_size = 0.028
		_stasis_hero_mask.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_stasis_hero_mask.shaded = false
		_stasis_hero_mask.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_stasis_hero_mask.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_stasis_hero_mask.position = Vector3(0.0, 1.75, 0.58)
		_stasis_hero_mask.visible = false
		parent_root.add_child(_stasis_hero_mask)


func _create_character_sprite(tex: Texture2D, col: int, row: int, shaded: bool) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.hframes = 4
	spr.vframes = 7
	spr.frame_coords = Vector2i(col, row)
	spr.pixel_size = HERO_PIXEL_SIZE
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = shaded
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.centered = true
	spr.offset = Vector2(0.0, 8.0)
	return spr


func _create_region_sprite(tex: Texture2D, region: Rect2, px_size: float, shaded: bool) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.region_enabled = true
	spr.region_rect = region
	spr.pixel_size = px_size
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = shaded
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	spr.centered = true
	spr.offset = Vector2(0.0, region.size.y * 0.5)
	return spr


func _extract_region_texture(tex: Texture2D, rect: Rect2i) -> ImageTexture:
	var src_img: Image = tex.get_image()
	var sub_img: Image = src_img.get_region(rect)
	return ImageTexture.create_from_image(sub_img)


func _create_bordered_floor_tile(tex: Texture2D, rect: Rect2i) -> ImageTexture:
	var src_img: Image = tex.get_image()
	var sub_img: Image = src_img.get_region(rect)
	var out_img := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	out_img.blit_rect(sub_img, Rect2i(Vector2i.ZERO, rect.size), Vector2i.ZERO)
	for x: int in rect.size.x:
		var c_top: Color = out_img.get_pixel(x, 0)
		out_img.set_pixel(x, 0, c_top.darkened(0.32))
	for y: int in rect.size.y:
		var c_left: Color = out_img.get_pixel(0, y)
		out_img.set_pixel(0, y, c_left.darkened(0.32))
	return ImageTexture.create_from_image(out_img)


func _init_card_styles() -> void:
	_style_left_idle = _make_card_style(Color(0.14, 0.08, 0.06, 0.86), Color(0.86, 0.48, 0.24, 0.65), 1)
	_style_left_hover = _make_card_style(Color(0.24, 0.12, 0.06, 0.94), Color(1.0, 0.82, 0.36, 1.0), 2)
	_style_right_idle = _make_card_style(Color(0.08, 0.10, 0.14, 0.86), Color(0.58, 0.70, 0.82, 0.65), 1)
	_style_right_hover = _make_card_style(Color(0.14, 0.18, 0.24, 0.94), Color(0.88, 0.95, 1.0, 1.0), 2)


func _make_card_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(3)
	return sb


func _finish_cutscene() -> void:
	if _is_finished:
		return
	_is_finished = true
	_phase = Phase.DONE
	_return_menu_btn.disabled = true

	var f_tw: Tween = create_tween()
	f_tw.tween_property(_fade_rect, "color:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	f_tw.tween_callback(func() -> void:
		_kill_all_tweens()
		AudioManager.stop_music(0.25)
		cutscene_finished.emit()
		if not SceneFlow._is_cutscene_playing:
			SceneFlow.go_to_main_menu()
	)


func _make_aux_tween(parallel: bool = false) -> Tween:
	var tw: Tween = create_tween()
	if parallel:
		tw.set_parallel(true)
	_aux_tweens.append(tw)
	return tw


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _kill_all_tweens() -> void:
	for tw: Tween in [_phase_tween, _split_tween, _fx_tween]:
		_kill_tween(tw)
	for tw: Tween in _aux_tweens:
		_kill_tween(tw)
	_aux_tweens.clear()


func _exit_tree() -> void:
	_kill_all_tweens()

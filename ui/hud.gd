extends CanvasLayer
## Pixel-art HUD powered by Ninja Adventure UI textures: Heart.png sprite-sheet with damage blink,
## Phase badge with Emote icon, [ ]/KeyShift bar, CAPS BURST bar with input badges, Boss HP bar, and Pause menu.

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")

const HEART_SHEET: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Receptacle/Heart.png")
const TEX_PANEL_METAL3: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Wip/ThemeMetal3/nine_path_panel.png")
const TEX_PANEL_RED: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Wip/ThemeRed/nine_path_panel.png")
const TEX_PROGRESS_WHITE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Receptacle/Receptacle Rectangle/ProgressWhite.png")

const TEX_EMOTE_PASTEL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote11.png")
const TEX_EMOTE_DARK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote4.png")
const TEX_EMOTE_CENSOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote25.png")
const TEX_KEY_SHIFT: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Input/Keyboard/KeyShift.png")
const TEX_EMOTE_CAPS_CHARGE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote29.png")
const TEX_EMOTE_CAPS_READY: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")

var _heart_full_tex: AtlasTexture
var _heart_blink_tex: AtlasTexture
var _heart_empty_tex: AtlasTexture
var _heart_rects: Array[TextureRect] = []
var _last_hp: int = 5
var _current_hp: int = 5
var _hearts_base_pos: Vector2 = Vector2(5.0, 4.0)

var _damage_blink_timer: float = 0.0
var _damaged_heart_indices: Array[int] = []
var _low_hp_pulse_time: float = 0.0

var _shake_tween: Tween
var _shift_flash_tween: Tween
var _unlock_tween: Tween
var _caps_ready: bool = false
var _caps_pulse_time: float = 0.0
var _initial_phase_synced: bool = false

var _phase_style: StyleBoxTexture
var _caps_style: StyleBoxTexture
var _shift_fill_style: StyleBoxTexture
var _caps_fill_style: StyleBoxTexture
var _upgrade_slot_style: StyleBoxFlat

@onready var _hp_panel: PanelContainer = $TopLeftStack/HpPanel
@onready var _hearts_box: GridContainer = $TopLeftStack/HpPanel/HeartsBox
@onready var _phase_badge: PanelContainer = $TopLeftStack/PhaseBadge
@onready var _phase_emote: TextureRect = $TopLeftStack/PhaseBadge/PhaseRow/PhaseEmote
@onready var _phase_label: Label = $TopLeftStack/PhaseBadge/PhaseRow/PhaseLabel
@onready var _shift_panel: PanelContainer = $TopLeftStack/ShiftPanel
@onready var _shift_icon: TextureRect = $TopLeftStack/ShiftPanel/ShiftBox/ShiftIcon
@onready var _shift_key_badge: PanelContainer = $TopLeftStack/ShiftPanel/ShiftBox/KeyBadge
@onready var _shift_key_label: Label = $TopLeftStack/ShiftPanel/ShiftBox/KeyBadge/KeyLabel
@onready var _shift_bar: ProgressBar = $TopLeftStack/ShiftPanel/ShiftBox/ShiftBar
@onready var _shift_pct_label: Label = $TopLeftStack/ShiftPanel/ShiftBox/ShiftPctLabel
@onready var _upgrades_row: GridContainer = $TopLeftStack/UpgradesRow
@onready var _caps_panel: PanelContainer = $CapsPanel
@onready var _caps_emote: TextureRect = $CapsPanel/CapsOuterRow/CapsEmote
@onready var _caps_label: Label = $CapsPanel/CapsOuterRow/CapsBox/CapsLabel
@onready var _caps_bar: ProgressBar = $CapsPanel/CapsOuterRow/CapsBox/CapsBar
@onready var _boss_panel: PanelContainer = $BossPanel
@onready var _boss_name_label: Label = $BossPanel/BossBox/TitleRow/BossNameLabel
@onready var _boss_hp_bar: ProgressBar = $BossPanel/BossBox/BossHpBar
@onready var _act_label: Label = $BottomBar/ActLabel
@onready var _shift_hint_label: Label = $BottomBar/HintRow/ShiftHintLabel
@onready var _sep1: Label = $BottomBar/HintRow/Sep1
@onready var _dash_hint_label: Label = $BottomBar/HintRow/DashHintLabel
@onready var _sep2: Label = $BottomBar/HintRow/Sep2
@onready var _mouse_left_icon: TextureRect = $BottomBar/HintRow/MouseLeftIcon
@onready var _key_k_icon: TextureRect = $BottomBar/HintRow/KeyKIcon
@onready var _shoot_hint_label: Label = $BottomBar/HintRow/ShootHintLabel
@onready var _sep3: Label = $BottomBar/HintRow/Sep3
@onready var _mouse_right_icon: TextureRect = $BottomBar/HintRow/MouseRightIcon
@onready var _key_l_icon: TextureRect = $BottomBar/HintRow/KeyLIcon
@onready var _ult_hint_label: Label = $BottomBar/HintRow/UltHintLabel
@onready var _damage_vignette: ColorRect = get_node_or_null("DamageVignette") as ColorRect

var _vignette_tween: Tween = null
var _active_boss_name_raw: String = ""


func _ready() -> void:
	add_to_group("combat_hud")
	if SceneFlow._is_in_menu:
		visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_heart_textures()
	_setup_dynamic_styles()
	_rebuild_hearts(GameState.max_hp)
	_last_hp = GameState.hp
	_current_hp = GameState.hp

	GameState.hp_changed.connect(_on_hp_changed)
	GameState.shift_charge_changed.connect(_on_shift_charge_changed)
	GameState.caps_changed.connect(_on_caps_changed)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_hp_updated.connect(_on_boss_hp_updated)
	GameState.boss_ended.connect(_on_boss_ended)
	GameState.upgrades_changed.connect(_rebuild_upgrade_icons)
	GameState.weapon_acquired.connect(_refresh_ability_visibility)
	GameState.shift_ability_unlocked.connect(_on_shift_ability_unlocked)
	GameState.player_damage_flash_requested.connect(_on_damage_flash_requested)
	GameState.language_changed.connect(_on_language_changed)
	SceneFlow.act_changed.connect(_on_act_changed)

	_on_hp_changed(GameState.hp, GameState.max_hp)
	_on_shift_charge_changed(GameState.shift_charge, GameState.shift_hold_duration)
	_on_caps_changed(GameState.caps_charge)
	_on_phase_changed(GameState.current_phase)
	_initial_phase_synced = true
	_on_act_changed(SceneFlow.current_act_index, SceneFlow.get_current_act_title())
	_refresh_hint_text()
	_refresh_ability_visibility()
	_rebuild_upgrade_icons()
	call_deferred("_cache_hearts_base_pos")


func _cache_hearts_base_pos() -> void:
	if is_instance_valid(_hearts_box):
		_hearts_base_pos = _hearts_box.position


func _process(delta: float) -> void:
	if _caps_ready and _caps_style != null:
		_caps_pulse_time += delta * 6.0
		var t: float = 0.5 + 0.5 * sin(_caps_pulse_time)
		_caps_style.modulate_color = Color(1.25, 1.12, 0.55, 1.0).lerp(Color(0.65, 1.15, 1.25, 1.0), t)

	if _damage_blink_timer > 0.0:
		_damage_blink_timer = maxf(0.0, _damage_blink_timer - delta)
		if _damage_blink_timer <= 0.0:
			for idx: int in _damaged_heart_indices:
				if idx >= 0 and idx < _heart_rects.size():
					_heart_rects[idx].texture = _heart_full_tex if idx < _current_hp else _heart_empty_tex
			_damaged_heart_indices.clear()
		else:
			var blink_half: bool = int(_damage_blink_timer / 0.06) % 2 == 0
			for idx: int in _damaged_heart_indices:
				if idx >= 0 and idx < _heart_rects.size():
					_heart_rects[idx].texture = _heart_blink_tex if blink_half else _heart_empty_tex

	if _current_hp == 1 and not _heart_rects.is_empty():
		_low_hp_pulse_time += delta * 6.0
		var pulse_half: bool = int(_low_hp_pulse_time) % 2 == 1
		_heart_rects[0].texture = _heart_blink_tex if pulse_half else _heart_full_tex
	elif _current_hp > 1 and not _heart_rects.is_empty() and _damage_blink_timer <= 0.0:
		_low_hp_pulse_time = 0.0
		if _heart_rects[0].texture != _heart_full_tex:
			_heart_rects[0].texture = _heart_full_tex


func _setup_dynamic_styles() -> void:
	_phase_style = _make_texture_panel(TEX_PANEL_METAL3, 5.0, Color(0.85, 0.98, 1.0, 0.96))
	_phase_badge.add_theme_stylebox_override("panel", _phase_style)

	_caps_style = _make_texture_panel(TEX_PANEL_METAL3, 5.0, Color(0.92, 0.9, 1.0, 0.96))
	_caps_panel.add_theme_stylebox_override("panel", _caps_style)

	_shift_fill_style = _make_progress_fill(Color(0.45, 0.92, 1.0, 1.0))
	_shift_bar.add_theme_stylebox_override("fill", _shift_fill_style)

	_caps_fill_style = _make_progress_fill(Color(0.95, 0.55, 0.88, 1.0))
	_caps_bar.add_theme_stylebox_override("fill", _caps_fill_style)

	_upgrade_slot_style = StyleBoxFlat.new()
	_upgrade_slot_style.bg_color = Color(0.08, 0.07, 0.12, 0.95)
	_upgrade_slot_style.border_color = Color(0.02, 0.02, 0.04, 1.0)
	_upgrade_slot_style.border_width_left = 1
	_upgrade_slot_style.border_width_right = 1
	_upgrade_slot_style.border_width_top = 1
	_upgrade_slot_style.border_width_bottom = 1
	_upgrade_slot_style.corner_radius_top_left = 0
	_upgrade_slot_style.corner_radius_top_right = 0
	_upgrade_slot_style.corner_radius_bottom_left = 0
	_upgrade_slot_style.corner_radius_bottom_right = 0
	_upgrade_slot_style.content_margin_left = 1.0
	_upgrade_slot_style.content_margin_right = 1.0
	_upgrade_slot_style.content_margin_top = 1.0
	_upgrade_slot_style.content_margin_bottom = 1.0


func _make_texture_panel(tex: Texture2D, margin_px: float, tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin_px
	sb.texture_margin_top = margin_px
	sb.texture_margin_right = margin_px
	sb.texture_margin_bottom = margin_px
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	sb.modulate_color = tint
	return sb


func _make_progress_fill(tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_PROGRESS_WHITE
	sb.texture_margin_left = 2.0
	sb.texture_margin_top = 2.0
	sb.texture_margin_right = 2.0
	sb.texture_margin_bottom = 2.0
	sb.modulate_color = tint
	return sb


func _build_heart_textures() -> void:
	_heart_empty_tex = _make_heart_frame(0)
	_heart_blink_tex = _make_heart_frame(2)
	_heart_full_tex = _make_heart_frame(4)


func _make_heart_frame(frame_index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = HEART_SHEET
	atlas.region = Rect2(float(frame_index * 16), 0.0, 16.0, 16.0)
	return atlas


func _rebuild_hearts(max_hp: int) -> void:
	for child: Node in _hearts_box.get_children():
		child.queue_free()
	_heart_rects.clear()

	for _i: int in range(max_hp):
		var rect := TextureRect.new()
		rect.texture = _heart_full_tex
		rect.stretch_mode = TextureRect.STRETCH_KEEP
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hearts_box.add_child(rect)
		_heart_rects.append(rect)


func _on_damage_flash_requested(intensity: float) -> void:
	if _damage_vignette == null:
		return
	var mat: ShaderMaterial = _damage_vignette.material as ShaderMaterial
	if mat == null:
		return
	if _vignette_tween != null and _vignette_tween.is_valid():
		_vignette_tween.kill()
	_damage_vignette.visible = true
	var start_val: float = clampf(intensity, 0.35, 1.0)
	mat.set_shader_parameter("intensity", start_val)
	_vignette_tween = create_tween()
	_vignette_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_vignette_tween.tween_method(
		func(v: float) -> void:
			if is_instance_valid(_damage_vignette) and _damage_vignette.material is ShaderMaterial:
				(_damage_vignette.material as ShaderMaterial).set_shader_parameter("intensity", v),
		start_val,
		0.0,
		0.15
	)
	_vignette_tween.tween_callback(func() -> void:
		if is_instance_valid(_damage_vignette):
			_damage_vignette.visible = false
	)


func _on_act_changed(_act_index: int, act_title: String) -> void:
	_act_label.text = act_title


func _refresh_hint_text() -> void:
	var raw_hint: String = GameState.t("hud_shift_hint") % GameState.shift_hold_duration
	_shift_hint_label.text = GameState.censor_text(raw_hint)
	_dash_hint_label.text = GameState.t("hud_dash_hint")
	_shoot_hint_label.text = GameState.t("hud_fire_hint")
	_ult_hint_label.text = GameState.t("hud_burst_hint")


func _on_hp_changed(new_hp: int, max_hp: int) -> void:
	if _heart_rects.size() != max_hp:
		_rebuild_hearts(max_hp)

	_current_hp = new_hp
	if new_hp < _last_hp:
		_damaged_heart_indices.clear()
		for idx: int in range(maxi(0, new_hp), mini(_last_hp, _heart_rects.size())):
			_damaged_heart_indices.append(idx)
		_damage_blink_timer = 0.24
		_trigger_hearts_shake()
	else:
		_damage_blink_timer = 0.0
		_damaged_heart_indices.clear()

	for i: int in range(_heart_rects.size()):
		if i in _damaged_heart_indices:
			_heart_rects[i].texture = _heart_blink_tex
		else:
			_heart_rects[i].texture = _heart_full_tex if i < new_hp else _heart_empty_tex

	_last_hp = new_hp


func _trigger_hearts_shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_hp_panel.modulate = Color(1.6, 0.5, 0.6, 1.0)
	_shake_tween = create_tween()
	_shake_tween.tween_property(_hearts_box, "position", _hearts_base_pos + Vector2(2.0, -1.0), 0.04)
	_shake_tween.tween_property(_hearts_box, "position", _hearts_base_pos + Vector2(-2.0, 1.0), 0.04)
	_shake_tween.tween_property(_hearts_box, "position", _hearts_base_pos + Vector2(1.0, 0.0), 0.04)
	_shake_tween.tween_property(_hearts_box, "position", _hearts_base_pos, 0.04)
	_shake_tween.parallel().tween_property(_hp_panel, "modulate", Color.WHITE, 0.16)


func _on_shift_charge_changed(charge: float, max_charge: float) -> void:
	_shift_bar.max_value = maxf(0.01, max_charge)
	_shift_bar.value = charge
	var pct: int = int(roundf((charge / maxf(0.01, max_charge)) * 100.0))
	_shift_pct_label.text = "%d%%" % pct

	if GameState.is_shift_unlocked:
		_shift_icon.texture = TEX_KEY_SHIFT
		_shift_key_badge.visible = false
	else:
		_shift_icon.texture = TEX_EMOTE_CENSOR
		_shift_key_badge.visible = true
		_shift_key_label.text = " %s " % GameState.censor_text("SHIFT")

	if _shift_fill_style != null:
		_shift_fill_style.modulate_color = (
			Color(1.0, 0.88, 0.35, 1.0) if pct > 0 else Color(0.45, 0.92, 1.0, 1.0)
		)


func _flash_shift_complete() -> void:
	if _shift_flash_tween != null and _shift_flash_tween.is_valid():
		_shift_flash_tween.kill()
	_shift_panel.modulate = Color(2.2, 2.2, 2.2, 1.0)
	_shift_flash_tween = create_tween()
	_shift_flash_tween.tween_property(_shift_panel, "modulate", Color.WHITE, 0.22)


func _on_caps_changed(value: float) -> void:
	_caps_bar.max_value = GameState.CAPS_MAX
	_caps_bar.value = value
	if value >= GameState.CAPS_MAX:
		_caps_ready = true
		_caps_emote.texture = TEX_EMOTE_CAPS_READY
		_caps_label.text = GameState.t("hud_caps_ready")
		_caps_label.modulate = Color(1.0, 0.92, 0.35, 1.0)
		if _caps_fill_style != null:
			_caps_fill_style.modulate_color = Color(1.0, 0.9, 0.25, 1.0)
	else:
		_caps_ready = false
		_caps_emote.texture = TEX_EMOTE_CAPS_CHARGE
		_caps_label.text = GameState.t("hud_caps_pct") % int(value)
		_caps_label.modulate = Color.WHITE
		if _caps_fill_style != null:
			_caps_fill_style.modulate_color = Color(0.95, 0.55, 0.88, 1.0)
		if _caps_style != null:
			_caps_style.modulate_color = Color(0.92, 0.9, 1.0, 0.96)


func _update_phase_badge(new_phase: GameState.Phase) -> void:
	if not GameState.has_shift_ability:
		_phase_label.text = GameState.t("hud_phase_sealed")
		_phase_label.modulate = Color(0.82, 0.86, 0.92, 1.0)
		_phase_emote.texture = TEX_EMOTE_CENSOR
		return

	if new_phase == GameState.Phase.PASTEL:
		_phase_label.text = GameState.t("hud_phase_pastel")
		_phase_label.modulate = Color(0.88, 0.96, 1.0, 1.0)
		_phase_emote.texture = TEX_EMOTE_PASTEL
		if _phase_style != null:
			_phase_style.texture = TEX_PANEL_METAL3
			_phase_style.texture_margin_left = 5.0
			_phase_style.texture_margin_top = 5.0
			_phase_style.texture_margin_right = 5.0
			_phase_style.texture_margin_bottom = 5.0
			_phase_style.modulate_color = Color(0.85, 0.98, 1.0, 0.96)
	else:
		_phase_label.text = GameState.t("hud_phase_dark")
		_phase_label.modulate = Color(1.0, 0.42, 0.65, 1.0)
		_phase_emote.texture = TEX_EMOTE_DARK
		if _phase_style != null:
			_phase_style.texture = TEX_PANEL_RED
			_phase_style.texture_margin_left = 6.0
			_phase_style.texture_margin_top = 6.0
			_phase_style.texture_margin_right = 6.0
			_phase_style.texture_margin_bottom = 6.0
			_phase_style.modulate_color = Color(0.78, 0.56, 0.66, 0.96)


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	_update_phase_badge(new_phase)
	if _initial_phase_synced:
		_flash_shift_complete()
	_refresh_hint_text()


func _on_boss_started(boss_name: String, max_hp: float) -> void:
	_active_boss_name_raw = boss_name
	_boss_name_label.text = GameState.tc(_active_boss_name_raw)
	_boss_hp_bar.max_value = maxf(1.0, max_hp)
	_boss_hp_bar.value = maxf(0.0, max_hp)
	_boss_panel.visible = true


func _on_language_changed(_lang: String) -> void:
	_act_label.text = SceneFlow.get_current_act_title()
	_update_phase_badge(GameState.current_phase)
	_on_caps_changed(GameState.caps_charge)
	_refresh_hint_text()
	if _boss_panel.visible and not _active_boss_name_raw.is_empty():
		_boss_name_label.text = GameState.tc(_active_boss_name_raw)


func _on_boss_hp_updated(current_hp: float, max_hp: float) -> void:
	_boss_hp_bar.max_value = maxf(1.0, max_hp)
	_boss_hp_bar.value = clampf(current_hp, 0.0, max_hp)


func _on_boss_ended() -> void:
	_boss_panel.visible = false


func _rebuild_upgrade_icons() -> void:
	_refresh_hint_text()
	for child: Node in _upgrades_row.get_children():
		child.queue_free()

	_upgrades_row.columns = 5
	_upgrades_row.add_theme_constant_override("h_separation", 2)
	_upgrades_row.add_theme_constant_override("v_separation", 2)

	var counts: Dictionary = {}
	var order: Array[String] = []
	for upgrade_id: String in GameState.acquired_upgrades:
		if not counts.has(upgrade_id):
			counts[upgrade_id] = 1
			order.append(upgrade_id)
		else:
			counts[upgrade_id] = int(counts[upgrade_id]) + 1

	for upgrade_id: String in order:
		var tex: Texture2D = GameState.get_upgrade_icon(upgrade_id)
		if tex == null:
			continue

		var slot := PanelContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if _upgrade_slot_style != null:
			slot.add_theme_stylebox_override("panel", _upgrade_slot_style)

		var rect := TextureRect.new()
		rect.custom_minimum_size = Vector2(14.0, 14.0)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture = tex

		var stack_count: int = int(counts[upgrade_id])
		if stack_count > 1:
			var count_label := Label.new()
			count_label.text = "x" + str(stack_count)
			count_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			count_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			count_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
			count_label.offset_right = 2.0
			count_label.offset_bottom = 3.0
			count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count_label.add_theme_font_override("font", PIXEL_FONT)
			count_label.add_theme_font_size_override("font_size", 12)
			count_label.add_theme_color_override("font_color", Color.WHITE)
			count_label.add_theme_color_override("font_outline_color", Color.BLACK)
			count_label.add_theme_constant_override("outline_size", 2)
			rect.add_child(count_label)

		slot.add_child(rect)
		_upgrades_row.add_child(slot)

	_upgrades_row.visible = not order.is_empty()


func _refresh_ability_visibility() -> void:
	var has_shift: bool = GameState.has_shift_ability
	var has_wpn: bool = GameState.has_weapon
	_phase_badge.visible = has_shift
	_shift_panel.visible = has_shift
	_caps_panel.visible = has_shift

	_shift_hint_label.visible = has_shift
	_sep1.visible = has_shift
	_sep2.visible = has_wpn
	_mouse_left_icon.visible = has_wpn
	_key_k_icon.visible = has_wpn
	_shoot_hint_label.visible = has_wpn
	_sep3.visible = has_shift
	_mouse_right_icon.visible = has_shift
	_key_l_icon.visible = has_shift
	_ult_hint_label.visible = has_shift


func _on_shift_ability_unlocked() -> void:
	_refresh_ability_visibility()
	_on_shift_charge_changed(GameState.shift_charge, GameState.shift_hold_duration)
	_on_caps_changed(GameState.caps_charge)
	_on_phase_changed(GameState.current_phase)
	_refresh_hint_text()

	if _unlock_tween != null and _unlock_tween.is_valid():
		_unlock_tween.kill()
	for panel: PanelContainer in [_phase_badge, _shift_panel, _caps_panel]:
		panel.modulate = Color(1.8, 1.9, 2.0, 0.0)
	_unlock_tween = create_tween()
	_unlock_tween.set_parallel(true)
	for panel: PanelContainer in [_phase_badge, _shift_panel, _caps_panel]:
		_unlock_tween.tween_property(panel, "modulate", Color.WHITE, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

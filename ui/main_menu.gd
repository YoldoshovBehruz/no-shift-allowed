extends Control
## Main Menu: open TileMapLayer village with single-frame sakura petals & breathing Inspector,
## unified native StyleBoxTexture title plaque (NO [ ] ALLOWED / SHIFT ALLOWED),
## native Ninja Adventure pixel buttons, single-line bottom controls bar, and Settings overlay.

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")

const TEX_VILLAGER_1: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager/SeparateAnim/Walk.png")
const TEX_VILLAGER_2: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/OldMan/SeparateAnim/Walk.png")
const TEX_VILLAGER_3: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Woman/SeparateAnim/Walk.png")
const TEX_INSPECTOR: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")

const TEX_LEAF_PINK: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Particle/LeafPink.png")
const TEX_PANEL_METAL3: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Wip/ThemeMetal3/nine_path_panel.png")
const TEX_BTN_NORMAL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Theme Wood/button_normal.png")
const TEX_BTN_HOVER: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Theme Wood/button_hover.png")
const TEX_BTN_PRESSED: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Theme Wood/button_pressed.png")
const TEX_BTN_DISABLED: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Theme/Theme Wood/button_disabled.png")
const TEX_BAR_BG: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Receptacle/LifeBarMiniUnder.png")
const TEX_BAR_FILL: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Receptacle/Receptacle Rectangle/ProgressWhite.png")

const TITLE_BASE_Y: float = 22.0
const INSPECTOR_BASE_POS: Vector2 = Vector2(115.0, 215.0)
const GLITCH_DURATION: float = 0.12

var _npc_sprites: Array[Sprite2D] = []
var _inspector_sprite: Sprite2D = null
var _npc_timer: float = 0.0
var _anim_time: float = 0.0
var _glitch_timer: float = 0.0
var _next_glitch_delay: float = 3.0
var _glitch_active_timer: float = 0.0
var _bracket_base_pos: Vector2 = Vector2.ZERO
var _audio_unlocked: bool = false
var _syncing_sliders: bool = false

var _title_panel_locked_style: StyleBoxTexture
var _title_panel_unlocked_style: StyleBoxTexture

@onready var _town_bg: Node2D = $TownBg
@onready var _props_layer: Node2D = $TownBg/Props
@onready var _sakura_petals: CPUParticles2D = $SakuraPetals
@onready var _dim_backdrop: ColorRect = $DimBackdrop

@onready var _title_area: CenterContainer = $TitleArea
@onready var _title_panel: PanelContainer = $TitleArea/TitlePanel
@onready var _locked_title_row: HBoxContainer = $TitleArea/TitlePanel/LockedTitleRow
@onready var _no_label: Label = $TitleArea/TitlePanel/LockedTitleRow/NoLabel
@onready var _bracket_label: Label = $TitleArea/TitlePanel/LockedTitleRow/BracketLabel
@onready var _allowed_label: Label = $TitleArea/TitlePanel/LockedTitleRow/AllowedLabel
@onready var _unlocked_title_label: Label = $TitleArea/TitlePanel/UnlockedTitleLabel

@onready var _play_btn: Button = $ButtonColumn/PlayButton
@onready var _settings_btn: Button = $ButtonColumn/SettingsButton
@onready var _quit_btn: Button = $ButtonColumn/QuitButton
@onready var _controls_label: Label = $BottomBar/ControlsLabel

@onready var _settings_overlay: Control = $SettingsOverlay
@onready var _settings_backdrop: ColorRect = $SettingsOverlay/SettingsBackdrop
@onready var _settings_panel: PanelContainer = $SettingsOverlay/CenterContainer/SettingsPanel
@onready var _settings_title_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/SettingsTitleLabel
@onready var _music_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/MusicRow/MusicLabel
@onready var _music_slider: HSlider = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/MusicRow/MusicSlider
@onready var _music_value: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/MusicRow/MusicValue
@onready var _sfx_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/SfxRow/SfxLabel
@onready var _sfx_slider: HSlider = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/SfxRow/SfxSlider
@onready var _sfx_value: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/SfxRow/SfxValue
@onready var _language_btn: Button = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/LanguageButton
@onready var _back_btn: Button = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBox/BackButton


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	SceneFlow._is_in_menu = true
	SceneFlow.hide_combat_huds()
	AudioManager.play_menu_music()

	_setup_sakura_petals()
	_spawn_town_props()
	_apply_ui_styling()
	_settings_overlay.visible = false
	if OS.has_feature("web"):
		_quit_btn.visible = false

	_refresh_texts()

	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		SceneFlow.start_new_game()
	)
	_settings_btn.pressed.connect(_open_settings)
	_quit_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		get_tree().quit()
	)
	_music_slider.value_changed.connect(_on_music_slider_changed)
	_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	_language_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameState.toggle_language()
	)
	_back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_settings()
	)
	GameState.language_changed.connect(_on_language_changed)


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_audio_unlocked = true
		if not AudioManager.bgm_pastel.playing:
			AudioManager.play_menu_music()


func _unhandled_input(event: InputEvent) -> void:
	if _settings_overlay.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_click")
		_close_settings()


func _setup_sakura_petals() -> void:
	var img: Image = TEX_LEAF_PINK.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var frame_h: int = img.get_height()
	var frame_w: int = img.get_width() / 6 if (img.get_width() >= 6 and img.get_width() % 6 == 0) else frame_h
	frame_w = clampi(frame_w, 1, img.get_width())
	frame_h = clampi(frame_h, 1, img.get_height())
	var single_img: Image = img.get_region(Rect2i(0, 0, frame_w, frame_h))
	var single_tex: ImageTexture = ImageTexture.create_from_image(single_img)

	_sakura_petals.texture = single_tex
	_sakura_petals.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sakura_petals.amount = 14
	_sakura_petals.initial_velocity_min = 18.0
	_sakura_petals.initial_velocity_max = 32.0


func _apply_ui_styling() -> void:
	_title_panel_locked_style = _make_panel_stylebox(
		TEX_PANEL_METAL3,
		6.0,
		16.0,
		6.0,
		6.0,
		Color(0.95, 0.97, 1.0, 1.0)
	)
	_title_panel_unlocked_style = _make_panel_stylebox(
		TEX_PANEL_METAL3,
		6.0,
		16.0,
		6.0,
		6.0,
		Color(1.08, 0.98, 0.86, 1.0)
	)
	_title_panel.add_theme_stylebox_override("panel", _title_panel_locked_style)
	_title_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	for lbl: Label in [_no_label, _allowed_label]:
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 32)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.965, 0.898, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.05, 0.75))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_bracket_label.add_theme_font_override("font", PIXEL_FONT)
	_bracket_label.add_theme_font_size_override("font_size", 32)
	_bracket_label.add_theme_color_override("font_color", Color(1.0, 0.369, 0.494, 1.0))
	_bracket_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
	_bracket_label.add_theme_constant_override("outline_size", 3)
	_bracket_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.05, 0.75))
	_bracket_label.add_theme_constant_override("shadow_offset_x", 0)
	_bracket_label.add_theme_constant_override("shadow_offset_y", 2)
	_bracket_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_unlocked_title_label.add_theme_font_override("font", PIXEL_FONT)
	_unlocked_title_label.add_theme_font_size_override("font_size", 32)
	_unlocked_title_label.add_theme_color_override("font_color", Color(1.0, 0.878, 0.40, 1.0))
	_unlocked_title_label.add_theme_color_override("font_outline_color", Color(0.24, 0.10, 0.04, 1.0))
	_unlocked_title_label.add_theme_constant_override("outline_size", 3)
	_unlocked_title_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.05, 0.75))
	_unlocked_title_label.add_theme_constant_override("shadow_offset_x", 0)
	_unlocked_title_label.add_theme_constant_override("shadow_offset_y", 2)
	_unlocked_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_controls_label.add_theme_font_override("font", PIXEL_FONT)
	_controls_label.add_theme_font_size_override("font_size", 16)
	_controls_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.98, 0.96))
	_controls_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
	_controls_label.add_theme_constant_override("outline_size", 2)
	_controls_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_style_pixel_button(_play_btn)
	_style_pixel_button(_settings_btn)
	_style_pixel_button(_quit_btn)
	_style_pixel_button(_language_btn)
	_style_pixel_button(_back_btn)

	_apply_settings_styling()


func _make_panel_stylebox(
	tex: Texture2D,
	tex_margin: float,
	pad_h: float,
	pad_top: float,
	pad_bottom: float,
	mod: Color
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = tex_margin
	sb.texture_margin_top = tex_margin
	sb.texture_margin_right = tex_margin
	sb.texture_margin_bottom = tex_margin
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_top
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_bottom
	sb.modulate_color = mod
	return sb


func _make_button_stylebox(
	tex: Texture2D,
	pad_top: float,
	pad_bottom: float,
	mod: Color
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 3.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 3.0
	sb.content_margin_left = 8.0
	sb.content_margin_top = pad_top
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = pad_bottom
	sb.modulate_color = mod
	return sb


func _style_pixel_button(btn: Button) -> void:
	var normal_style: StyleBoxTexture = _make_button_stylebox(
		TEX_BTN_NORMAL,
		2.0,
		4.0,
		Color(1.0, 1.0, 1.0, 1.0)
	)
	var hover_style: StyleBoxTexture = _make_button_stylebox(
		TEX_BTN_HOVER,
		2.0,
		4.0,
		Color(1.06, 1.02, 0.95, 1.0)
	)
	var pressed_style: StyleBoxTexture = _make_button_stylebox(
		TEX_BTN_PRESSED,
		4.0,
		2.0,
		Color(0.92, 0.88, 0.84, 1.0)
	)
	var disabled_style: StyleBoxTexture = _make_button_stylebox(
		TEX_BTN_DISABLED,
		2.0,
		4.0,
		Color(0.85, 0.85, 0.85, 1.0)
	)

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("focus", hover_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_stylebox_override("disabled", disabled_style)

	btn.add_theme_font_override("font", PIXEL_FONT)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.78, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.92, 0.85, 0.75, 1.0))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 1.0))
	btn.add_theme_constant_override("outline_size", 2)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var play_hover := func() -> void:
		AudioManager.play_sfx("ui_hover", 1.0, -6.0, 0.05)
	btn.mouse_entered.connect(play_hover)
	btn.focus_entered.connect(play_hover)


func _apply_settings_styling() -> void:
	_settings_backdrop.color = Color(0.03, 0.02, 0.07, 0.78)

	var panel_style: StyleBoxTexture = _make_panel_stylebox(
		TEX_PANEL_METAL3,
		6.0,
		8.0,
		6.0,
		6.0,
		Color(0.95, 0.97, 1.0, 1.0)
	)
	_settings_panel.add_theme_stylebox_override("panel", panel_style)
	_settings_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_settings_title_label.add_theme_font_override("font", PIXEL_FONT)
	_settings_title_label.add_theme_font_size_override("font_size", 24)
	_settings_title_label.add_theme_color_override("font_color", Color(1.0, 0.965, 0.898, 1.0))
	_settings_title_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
	_settings_title_label.add_theme_constant_override("outline_size", 3)
	_settings_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	for lbl: Label in [_music_label, _music_value, _sfx_label, _sfx_value]:
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.965, 0.898, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
		lbl.add_theme_constant_override("outline_size", 2)
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var track_style := StyleBoxTexture.new()
	track_style.texture = TEX_BAR_BG
	track_style.texture_margin_left = 2.0
	track_style.texture_margin_top = 1.0
	track_style.texture_margin_right = 2.0
	track_style.texture_margin_bottom = 1.0
	track_style.content_margin_top = 3.0
	track_style.content_margin_bottom = 3.0

	var fill_style := StyleBoxTexture.new()
	fill_style.texture = TEX_BAR_FILL
	fill_style.texture_margin_left = 2.0
	fill_style.texture_margin_top = 2.0
	fill_style.texture_margin_right = 2.0
	fill_style.texture_margin_bottom = 2.0
	fill_style.modulate_color = Color(0.55, 0.88, 1.0, 1.0)

	var fill_hover_style := StyleBoxTexture.new()
	fill_hover_style.texture = TEX_BAR_FILL
	fill_hover_style.texture_margin_left = 2.0
	fill_hover_style.texture_margin_top = 2.0
	fill_hover_style.texture_margin_right = 2.0
	fill_hover_style.texture_margin_bottom = 2.0
	fill_hover_style.modulate_color = Color(1.0, 0.878, 0.40, 1.0)

	for slider: HSlider in [_music_slider, _sfx_slider]:
		slider.add_theme_stylebox_override("slider", track_style)
		slider.add_theme_stylebox_override("grabber_area", fill_style)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill_hover_style)
		slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _open_settings() -> void:
	AudioManager.play_sfx("ui_click")
	_syncing_sliders = true
	_music_slider.value = AudioManager.music_volume
	_sfx_slider.value = AudioManager.sfx_volume
	_update_volume_labels()
	_syncing_sliders = false
	_settings_overlay.visible = true
	_back_btn.grab_focus()


func _close_settings() -> void:
	if not _settings_overlay.visible:
		return
	_settings_overlay.visible = false
	_settings_btn.grab_focus()


func _update_volume_labels() -> void:
	_music_value.text = "%d%%" % int(roundf(AudioManager.music_volume * 100.0))
	_sfx_value.text = "%d%%" % int(roundf(AudioManager.sfx_volume * 100.0))


func _on_music_slider_changed(value: float) -> void:
	if _syncing_sliders:
		return
	AudioManager.set_music_volume(value)
	_update_volume_labels()


func _on_sfx_slider_changed(value: float) -> void:
	if _syncing_sliders:
		return
	AudioManager.set_sfx_volume(value)
	_update_volume_labels()
	AudioManager.play_sfx("ui_hover", 1.0, -4.0, 0.08)


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _refresh_texts() -> void:
	if GameState.is_shift_unlocked:
		_locked_title_row.visible = false
		_unlocked_title_label.visible = true
		_unlocked_title_label.text = GameState.t("menu_title_unlocked")
		_title_panel.add_theme_stylebox_override("panel", _title_panel_unlocked_style)
		_town_bg.modulate = Color(1.0, 0.82, 0.65, 1.0)
		_dim_backdrop.color = Color(0.08, 0.04, 0.07, 0.26)
	else:
		_locked_title_row.visible = true
		_unlocked_title_label.visible = false
		_title_panel.add_theme_stylebox_override("panel", _title_panel_locked_style)
		_town_bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_dim_backdrop.color = Color(0.04, 0.03, 0.09, 0.32)

	_play_btn.text = GameState.tc("menu_play")
	_settings_btn.text = GameState.tc("menu_settings")
	_quit_btn.text = GameState.tc("menu_quit")
	_controls_label.text = GameState.tc("menu_controls")
	_settings_title_label.text = GameState.tc("settings_title")
	_music_label.text = GameState.tc("pause_music")
	_sfx_label.text = GameState.tc("pause_sfx")
	_language_btn.text = GameState.t("lang_button")
	_back_btn.text = GameState.tc("menu_back")


func _spawn_town_props() -> void:
	var villagers: Array[Dictionary] = [
		{"tex": TEX_VILLAGER_1, "pos": Vector2(72.0, 224.0)},
		{"tex": TEX_VILLAGER_2, "pos": Vector2(396.0, 224.0)},
		{"tex": TEX_VILLAGER_3, "pos": Vector2(422.0, 234.0)},
	]
	for v: Dictionary in villagers:
		var spr := Sprite2D.new()
		spr.texture = v["tex"]
		spr.hframes = 4
		spr.vframes = 4
		spr.frame_coords = Vector2i(0, 0)
		spr.position = v["pos"]
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_props_layer.add_child(spr)
		_npc_sprites.append(spr)

	_inspector_sprite = Sprite2D.new()
	_inspector_sprite.texture = TEX_INSPECTOR
	_inspector_sprite.hframes = 4
	_inspector_sprite.vframes = 7
	_inspector_sprite.frame_coords = Vector2i(0, 0)
	_inspector_sprite.position = INSPECTOR_BASE_POS
	_inspector_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_props_layer.add_child(_inspector_sprite)


func _process(delta: float) -> void:
	_anim_time += delta
	_npc_timer += delta
	if _npc_timer >= 0.4:
		_npc_timer = 0.0
		for spr: Sprite2D in _npc_sprites:
			if is_instance_valid(spr):
				spr.frame_coords = Vector2i(0, 1 if spr.frame_coords.y == 0 else 0)

	if is_instance_valid(_inspector_sprite):
		var breath: float = sin(_anim_time * 3.0)
		_inspector_sprite.scale = Vector2(1.0 - breath * 0.03, 1.0 + breath * 0.05)
		_inspector_sprite.position.y = INSPECTOR_BASE_POS.y - maxf(0.0, breath) * 0.6

	if GameState.is_shift_unlocked:
		_title_area.position.y = TITLE_BASE_Y + sin(_anim_time * 2.5) * 2.0
		return

	_title_area.position.y = TITLE_BASE_Y
	if _glitch_active_timer > 0.0:
		_glitch_active_timer -= delta
		var flash_cyan: bool = int(floorf(_glitch_active_timer / 0.04)) % 2 == 0
		_bracket_label.add_theme_color_override(
			"font_color",
			Color(0.486, 0.933, 1.0, 1.0) if flash_cyan else Color(1.0, 0.369, 0.494, 1.0)
		)
		_bracket_label.position = _bracket_base_pos + Vector2(randi_range(-1, 1), randi_range(-1, 1))
		if _glitch_active_timer <= 0.0:
			_bracket_label.position = _bracket_base_pos
			_bracket_label.add_theme_color_override("font_color", Color(1.0, 0.369, 0.494, 1.0))
			_locked_title_row.queue_sort()
	else:
		_glitch_timer += delta
		if _glitch_timer >= _next_glitch_delay:
			_glitch_timer = 0.0
			_next_glitch_delay = randf_range(2.6, 3.4)
			_bracket_base_pos = _bracket_label.position
			_glitch_active_timer = GLITCH_DURATION

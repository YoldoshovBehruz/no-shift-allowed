extends CanvasLayer
## Standalone pause menu overlay (480x270 pixel UI, WebGL-safe, audio sliders).

signal closed

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")

var _is_open: bool = false
var _syncing_sliders: bool = false

@onready var _backdrop: ColorRect = $Backdrop
@onready var _panel: PanelContainer = $CenterContainer/Panel
@onready var _title_label: Label = $CenterContainer/Panel/MarginContainer/VBox/TitleLabel
@onready var _music_label: Label = $CenterContainer/Panel/MarginContainer/VBox/MusicRow/MusicLabel
@onready var _music_slider: HSlider = $CenterContainer/Panel/MarginContainer/VBox/MusicRow/MusicSlider
@onready var _music_value: Label = $CenterContainer/Panel/MarginContainer/VBox/MusicRow/MusicValue
@onready var _sfx_label: Label = $CenterContainer/Panel/MarginContainer/VBox/SfxRow/SfxLabel
@onready var _sfx_slider: HSlider = $CenterContainer/Panel/MarginContainer/VBox/SfxRow/SfxSlider
@onready var _sfx_value: Label = $CenterContainer/Panel/MarginContainer/VBox/SfxRow/SfxValue
@onready var _language_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/LanguageButton
@onready var _resume_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/ResumeButton
@onready var _retry_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/RetryButton
@onready var _menu_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	visible = false

	_apply_pixel_styling()
	_refresh_texts()

	_music_slider.value_changed.connect(_on_music_slider_changed)
	_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	_language_btn.pressed.connect(_on_language_pressed)
	_resume_btn.pressed.connect(_on_resume_pressed)
	_retry_btn.pressed.connect(_on_retry_pressed)
	_menu_btn.pressed.connect(_on_menu_pressed)
	GameState.language_changed.connect(_on_language_changed)


func open_pause() -> void:
	if _is_open:
		return
	_is_open = true
	visible = true
	_syncing_sliders = true
	_music_slider.value = AudioManager.music_volume
	_sfx_slider.value = AudioManager.sfx_volume
	_update_volume_labels()
	_syncing_sliders = false
	_refresh_texts()
	get_tree().paused = true
	if _resume_btn != null:
		_resume_btn.grab_focus()


func close_pause() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	get_tree().paused = false
	closed.emit()


func is_pause_open() -> bool:
	return _is_open


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_pause()


func _apply_pixel_styling() -> void:
	if _backdrop != null:
		_backdrop.color = Color(0.03, 0.02, 0.06, 0.72)

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.11, 0.09, 0.16, 0.96)
	panel_style.border_color = Color(0.95, 0.85, 0.92, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	_panel.add_theme_stylebox_override("panel", panel_style)

	_title_label.add_theme_font_override("font", PIXEL_FONT)
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.98, 1.0))

	for lbl: Label in [_music_label, _music_value, _sfx_label, _sfx_value]:
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	for btn: Button in [_language_btn, _resume_btn, _retry_btn, _menu_btn]:
		btn.add_theme_font_override("font", PIXEL_FONT)
		btn.add_theme_font_size_override("font_size", 16)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _refresh_texts() -> void:
	_title_label.text = GameState.tc("pause_title")
	_music_label.text = GameState.tc("pause_music")
	_sfx_label.text = GameState.tc("pause_sfx")
	_language_btn.text = GameState.t("lang_button")
	_resume_btn.text = GameState.tc("pause_resume")
	_retry_btn.text = GameState.tc("pause_restart_act")
	_menu_btn.text = GameState.tc("pause_main_menu")


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _on_language_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameState.toggle_language()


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


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	close_pause()


func _on_retry_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_is_open = false
	visible = false
	get_tree().paused = false
	SceneFlow.retry_current_act()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_is_open = false
	visible = false
	get_tree().paused = false
	SceneFlow.go_to_main_menu()

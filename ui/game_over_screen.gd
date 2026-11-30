extends CanvasLayer
## Post-death Game Over screen showing run telemetry and retry/restart/menu choices.

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")

var _last_act_name: String = ""

@onready var _panel: PanelContainer = $CenterContainer/Panel
@onready var _title_label: Label = $CenterContainer/Panel/MarginContainer/VBox/TitleLabel
@onready var _subtitle_label: Label = $CenterContainer/Panel/MarginContainer/VBox/SubtitleLabel
@onready var _rooms_label: Label = $CenterContainer/Panel/MarginContainer/VBox/StatsBox/RoomsLabel
@onready var _enemies_label: Label = $CenterContainer/Panel/MarginContainer/VBox/StatsBox/EnemiesLabel
@onready var _shifts_label: Label = $CenterContainer/Panel/MarginContainer/VBox/StatsBox/ShiftsLabel
@onready var _retry_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/ButtonsBox/RetryButton
@onready var _new_game_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/ButtonsBox/NewGameButton
@onready var _menu_btn: Button = $CenterContainer/Panel/MarginContainer/VBox/ButtonsBox/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false

	_apply_pixel_styling()
	_refresh_texts()

	_retry_btn.pressed.connect(_on_retry_pressed)
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	_menu_btn.pressed.connect(_on_menu_pressed)
	GameState.language_changed.connect(_on_language_changed)


func show_game_over(act_name: String) -> void:
	_last_act_name = act_name
	_refresh_texts()

	visible = true
	if _retry_btn != null:
		_retry_btn.grab_focus()


func _refresh_texts() -> void:
	_title_label.text = GameState.tc("gameover_title")
	_subtitle_label.text = GameState.censor_text(GameState.t("gameover_subtitle") % _last_act_name)
	_rooms_label.text = GameState.censor_text(GameState.t("gameover_rooms") % GameState.rooms_cleared)
	_enemies_label.text = GameState.censor_text(GameState.t("gameover_enemies") % GameState.enemies_defeated)
	_shifts_label.text = GameState.censor_text(GameState.t("gameover_shifts") % GameState.shifts_performed)
	_retry_btn.text = GameState.tc("gameover_retry")
	_new_game_btn.text = GameState.tc("gameover_new_run")
	_menu_btn.text = GameState.tc("gameover_menu")


func _on_language_changed(_lang: String) -> void:
	_last_act_name = SceneFlow.get_current_act_title()
	_refresh_texts()


func hide_game_over() -> void:
	visible = false


func _apply_pixel_styling() -> void:
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.06, 0.11, 0.96)
	panel_style.border_color = Color(0.95, 0.25, 0.35, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	_panel.add_theme_stylebox_override("panel", panel_style)

	_title_label.add_theme_font_override("font", PIXEL_FONT)
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.26, 0.36, 1.0))

	_subtitle_label.add_theme_font_override("font", PIXEL_FONT)
	_subtitle_label.add_theme_font_size_override("font_size", 16)
	_subtitle_label.add_theme_color_override("font_color", Color(0.88, 0.80, 0.85, 1.0))

	for stat_lbl: Label in [_rooms_label, _enemies_label, _shifts_label]:
		stat_lbl.add_theme_font_override("font", PIXEL_FONT)
		stat_lbl.add_theme_font_size_override("font_size", 16)
		stat_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.95, 1.0))
		stat_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	for btn: Button in [_retry_btn, _new_game_btn, _menu_btn]:
		btn.add_theme_font_override("font", PIXEL_FONT)
		btn.add_theme_font_size_override("font_size", 16)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _on_retry_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	hide_game_over()
	SceneFlow.retry_current_act()


func _on_new_game_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	hide_game_over()
	SceneFlow.start_new_run()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	hide_game_over()
	SceneFlow.go_to_main_menu()

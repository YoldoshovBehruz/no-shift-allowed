extends CanvasLayer
## Pixel-art "Running Shift" loading screen (480x270, NEAREST, native Ninja Adventure 9-slice UI).

const INSPECTOR_SHEET: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const NINJA_DARK_SHEET: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")

const FRAME_TILE_SIZE: int = 16
const FACING_RIGHT_COL: int = 3
const RUN_ANIM_FPS: float = 10.0
const PHASE_SWAP_INTERVAL: float = 0.55
const FADE_IN_DURATION: float = 0.20
const FADE_OUT_DURATION: float = 0.25
const SWAP_FLASH_DURATION: float = 0.12
const RUNNER_BASE_SCALE: Vector2 = Vector2(2.0, 2.0)
const RUNNER_SWAP_SCALE: Vector2 = Vector2(2.3, 1.75)
const FILL_INSET_X: float = 2.0

const COLOR_PASTEL_FILL: Color = Color(0.219608, 0.909804, 1.0, 1.0)
const COLOR_DARK_FILL: Color = Color(1.0, 0.164706, 0.427451, 1.0)
const COLOR_STATUS_LOCKED: Color = Color(1.0, 0.964706, 0.898039, 1.0)
const COLOR_STATUS_UNLOCKED: Color = Color(1.0, 0.878431, 0.4, 1.0)

const TIP_KEYS: Array[String] = [
	"load_tip_1",
	"load_tip_2",
	"load_tip_3",
	"load_tip_4",
	"load_tip_5",
	"load_tip_6",
	"load_tip_7",
]

var _last_tip_index: int = -1
var _current_tip_index: int = 0
var _current_loc_key: String = "load_loc_intro"
var _run_anim_time: float = 0.0
var _swap_timer: float = 0.0
var _is_dark_phase: bool = false
var _progress: float = 0.0
var _fade_tween: Tween = null
var _swap_tween: Tween = null

@onready var _root_control: Control = $RootControl
@onready var _location_label: Label = $RootControl/CenterBlock/LocationLabel
@onready var _tip_label: Label = $RootControl/CenterBlock/TipPanel/TipLabel
@onready var _status_label: Label = $RootControl/BottomBlock/StatusLabel
@onready var _runner_sprite: Sprite2D = $RootControl/BottomBlock/RunnerSprite
@onready var _progress_frame: Panel = $RootControl/BottomBlock/ProgressBarFrame
@onready var _fill_bar: ColorRect = $RootControl/BottomBlock/ProgressBarFrame/FillBar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	visible = false
	_root_control.modulate.a = 0.0
	_root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_runner_texture(INSPECTOR_SHEET, 0)
	set_progress(0.0)
	GameState.language_changed.connect(_on_language_changed)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (
		event is InputEventKey
		or event is InputEventMouseButton
		or event is InputEventJoypadButton
		or event is InputEventScreenTouch
	):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return

	_run_anim_time += delta
	var row: int = int(floorf(_run_anim_time * RUN_ANIM_FPS)) % 4
	_runner_sprite.frame_coords = Vector2i(FACING_RIGHT_COL, row)

	_swap_timer += delta
	if _swap_timer >= PHASE_SWAP_INTERVAL:
		_swap_timer -= PHASE_SWAP_INTERVAL
		_toggle_runner_phase(row)


func _apply_runner_texture(tex: Texture2D, row: int) -> void:
	if tex == null:
		return
	var hframes: int = maxi(1, int(tex.get_width() / FRAME_TILE_SIZE))
	var vframes: int = maxi(1, int(tex.get_height() / FRAME_TILE_SIZE))
	_runner_sprite.texture = tex
	_runner_sprite.hframes = hframes
	_runner_sprite.vframes = vframes
	_runner_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_runner_sprite.frame_coords = Vector2i(
		clampi(FACING_RIGHT_COL, 0, hframes - 1),
		clampi(row, 0, vframes - 1)
	)


func _toggle_runner_phase(current_row: int) -> void:
	_is_dark_phase = not _is_dark_phase
	_apply_runner_texture(NINJA_DARK_SHEET if _is_dark_phase else INSPECTOR_SHEET, current_row)

	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()

	_runner_sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	_runner_sprite.scale = RUNNER_SWAP_SCALE
	var target_fill_color: Color = COLOR_DARK_FILL if _is_dark_phase else COLOR_PASTEL_FILL

	_swap_tween = create_tween()
	_swap_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_swap_tween.set_parallel(true)
	_swap_tween.tween_property(_runner_sprite, "modulate", Color.WHITE, SWAP_FLASH_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swap_tween.tween_property(_runner_sprite, "scale", RUNNER_BASE_SCALE, SWAP_FLASH_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swap_tween.tween_property(_fill_bar, "color", target_fill_color, SWAP_FLASH_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func resolve_location_key(target_path: String) -> String:
	var lower: String = target_path.to_lower()
	if lower.contains("main_menu"):
		return "load_loc_menu"
	if lower.contains("ending"):
		return "load_loc_ending"
	if lower.contains("cutscene"):
		return "load_loc_intro"
	if lower.contains("act0"):
		return "load_loc_act0"
	if lower.contains("act1"):
		return "load_loc_act1"
	if lower.contains("act2"):
		return "load_loc_act2"
	if lower.contains("act3"):
		return "load_loc_act3"
	return "load_loc_intro"


func _pick_next_tip_index() -> int:
	if TIP_KEYS.size() <= 1:
		_last_tip_index = 0
		return 0
	var idx: int = randi() % TIP_KEYS.size()
	while idx == _last_tip_index:
		idx = randi() % TIP_KEYS.size()
	_last_tip_index = idx
	return idx


func _refresh_texts() -> void:
	_location_label.text = GameState.tc(_current_loc_key)
	_tip_label.text = GameState.tc(TIP_KEYS[_current_tip_index])
	_status_label.text = GameState.tc("loading_status")
	_status_label.add_theme_color_override(
		"font_color",
		COLOR_STATUS_UNLOCKED if GameState.is_shift_unlocked else COLOR_STATUS_LOCKED
	)


func _on_language_changed(_lang: String) -> void:
	if visible:
		_refresh_texts()


func show_for_target(target_path: String) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()

	_current_loc_key = resolve_location_key(target_path)
	_current_tip_index = _pick_next_tip_index()
	_refresh_texts()

	_run_anim_time = 0.0
	_swap_timer = 0.0
	_is_dark_phase = false
	_apply_runner_texture(INSPECTOR_SHEET, 0)
	_runner_sprite.scale = RUNNER_BASE_SCALE
	_runner_sprite.modulate = Color.WHITE
	_fill_bar.color = COLOR_PASTEL_FILL
	set_progress(0.0)

	visible = true
	_root_control.modulate.a = 0.0

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_root_control, "modulate:a", 1.0, FADE_IN_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _fade_tween.finished


func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	var frame_w: float = _progress_frame.size.x if _progress_frame.size.x > 0.0 else 416.0
	var max_w: float = maxf(0.0, frame_w - FILL_INSET_X * 2.0)
	_fill_bar.offset_left = FILL_INSET_X
	_fill_bar.offset_right = FILL_INSET_X + roundf(_progress * max_w)


func hide_screen() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if not visible:
		return

	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_root_control, "modulate:a", 0.0, FADE_OUT_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _fade_tween.finished

	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	visible = false

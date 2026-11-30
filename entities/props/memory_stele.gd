extends Area2D
## Fractured Memory Stele: displays polite village decrees in PASTEL and blood-red boss secrets (+20% CAPS once) in DARK.

const PIXEL_FONT: FontFile = preload("res://assets/Comic Sans MS Pixel.ttf")
const LETTER_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Other/Letter.png")
const EMOTE_WARN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png")

const VALID_STELE_IDS: Array[String] = ["act1_1", "act1_2", "act2_1", "act2_2", "act3_1", "act3_2"]

@export var stele_id: String = "act1_1"

var _player_near: bool = false
var _dark_bonus_claimed: bool = false
var _pulse_time: float = 0.0
var _crisp_font: Font = null

@onready var _letter_sprite: Sprite2D = $LetterSprite
@onready var _popup_layer: CanvasLayer = $PopupLayer
@onready var _margin_container: CenterContainer = $PopupLayer/MarginContainer
@onready var _dialog_box: NinePatchRect = $PopupLayer/MarginContainer/DialogBox
@onready var _portrait_slot: CenterContainer = $PopupLayer/MarginContainer/DialogBox/PortraitSlot
@onready var _portrait_icon: TextureRect = $PopupLayer/MarginContainer/DialogBox/PortraitSlot/PortraitIcon
@onready var _text_slot: MarginContainer = $PopupLayer/MarginContainer/DialogBox/TextSlot
@onready var _message_label: Label = $PopupLayer/MarginContainer/DialogBox/TextSlot/MessageLabel


func _ready() -> void:
	z_index = 3
	z_as_relative = false
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	_letter_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_margin_container.scale = Vector2.ONE
	_dialog_box.scale = Vector2.ONE
	_portrait_slot.scale = Vector2.ONE
	_portrait_icon.scale = Vector2.ONE
	_text_slot.scale = Vector2.ONE
	_message_label.scale = Vector2.ONE
	_dialog_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_message_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_crisp_font = PIXEL_FONT
	var font_copy: FontFile = PIXEL_FONT.duplicate() as FontFile
	if font_copy != null:
		font_copy.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font_copy.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_crisp_font = font_copy

	_message_label.add_theme_font_override("font", _crisp_font)
	_message_label.add_theme_font_size_override("font_size", 16)
	_message_label.add_theme_constant_override("line_spacing", 2)
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_popup_layer.visible = false

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.language_changed.connect(_on_language_changed)
	_refresh_visuals()


func _process(delta: float) -> void:
	_pulse_time += delta
	_letter_sprite.position.y = -6.0 + sin(_pulse_time * 3.2) * 1.4


func _on_area_entered(area: Area2D) -> void:
	var target: Node = area.get_parent()
	if target == null or not target.is_in_group("player"):
		return
	_player_near = true
	_show_popup()


func _on_area_exited(area: Area2D) -> void:
	var target: Node = area.get_parent()
	if target == null or not target.is_in_group("player"):
		return
	_player_near = false
	_popup_layer.visible = false


func _on_phase_changed(_new_phase: GameState.Phase) -> void:
	_refresh_visuals()
	if _player_near:
		_show_popup()


func _show_popup() -> void:
	_refresh_visuals()
	_popup_layer.visible = true
	if GameState.current_phase == GameState.Phase.DARK and not _dark_bonus_claimed:
		_claim_dark_secret_bonus()


func _claim_dark_secret_bonus() -> void:
	_dark_bonus_claimed = true
	GameState.add_caps_charge(20.0)
	AudioManager.play_sfx("secret_stele", 1.0, 2.0)

	_letter_sprite.modulate = Color(3.0, 1.2, 1.2, 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(_letter_sprite, "modulate", Color(1.0, 0.25, 0.35, 1.0), 0.35)


func _on_language_changed(_lang: String) -> void:
	_refresh_visuals()


func _refresh_visuals() -> void:
	var sid: String = stele_id if stele_id in VALID_STELE_IDS else "act1_1"
	var is_dark: bool = GameState.current_phase == GameState.Phase.DARK

	if is_dark:
		_letter_sprite.modulate = Color(1.0, 0.25, 0.35, 1.0)
		_dialog_box.self_modulate = Color(0.24, 0.14, 0.20, 0.96)
		_portrait_icon.texture = EMOTE_WARN_TEX
		_portrait_icon.modulate = Color(1.0, 0.3, 0.36, 1.0)
		_message_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.88, 1.0))
		_message_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.06, 1.0))
		_message_label.add_theme_constant_override("outline_size", 1)
		_message_label.text = GameState.tc("stele_%s_dark" % sid)
	else:
		_letter_sprite.modulate = Color(0.85, 0.96, 1.0, 1.0)
		_dialog_box.self_modulate = Color(1.0, 1.0, 1.0, 0.96)
		_portrait_icon.texture = LETTER_TEX
		_portrait_icon.modulate = Color.WHITE
		_message_label.add_theme_color_override("font_color", Color(0.12, 0.08, 0.14, 1.0))
		_message_label.add_theme_constant_override("outline_size", 0)
		_message_label.text = GameState.tc("stele_%s_pastel" % sid)

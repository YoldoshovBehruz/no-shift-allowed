extends CanvasLayer
## Post-room Shift Shard upgrade selection screen (mouse click or keys 1, 2, 3).

signal upgrade_selected(upgrade_id: String)

var _choices: Array[Dictionary] = []
var _card_icons: Array[TextureRect] = []
var _icon_tweens: Array[Tween] = []

@onready var _title_label: Label = $CenterContainer/MainPanel/VBox/TitleLabel
@onready var _hint_label: Label = $CenterContainer/MainPanel/VBox/HintLabel
@onready var _cards: Array[Button] = [
	$CenterContainer/MainPanel/VBox/CardsRow/Card1,
	$CenterContainer/MainPanel/VBox/CardsRow/Card2,
	$CenterContainer/MainPanel/VBox/CardsRow/Card3,
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	for i: int in range(_cards.size()):
		var btn: Button = _cards[i]
		var content: VBoxContainer = btn.get_node("Margin/Content") as VBoxContainer
		var holder := Control.new()
		holder.name = "IconHolder"
		holder.custom_minimum_size = Vector2(32.0, 32.0)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(holder)
		content.move_child(holder, 1)

		var icon := TextureRect.new()
		icon.name = "UpgradeIcon"
		icon.size = Vector2(32.0, 32.0)
		icon.position = Vector2.ZERO
		icon.pivot_offset = Vector2(16.0, 16.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		_card_icons.append(icon)
		_icon_tweens.append(null)

		var idx: int = i
		btn.pressed.connect(func() -> void: _select_card(idx))
		btn.mouse_entered.connect(func() -> void:
			_set_card_highlight(idx, true)
			AudioManager.play_sfx("ui_hover", 1.0, -6.0, 0.05)
		)
		btn.mouse_exited.connect(func() -> void: _set_card_highlight(idx, false))
		btn.focus_entered.connect(func() -> void: _set_card_highlight(idx, true))
		btn.focus_exited.connect(func() -> void: _set_card_highlight(idx, false))
	GameState.language_changed.connect(_on_language_changed)


func open_choices() -> void:
	_choices = GameState.get_random_upgrades(3)
	_refresh_texts()

	for i: int in range(_cards.size()):
		var btn: Button = _cards[i]
		if i < _choices.size():
			var upg: Dictionary = _choices[i]
			var upg_id: String = str(upg.get("id", ""))
			if i < _card_icons.size():
				if _icon_tweens[i] != null and _icon_tweens[i].is_valid():
					_icon_tweens[i].kill()
				_card_icons[i].texture = GameState.get_upgrade_icon(upg_id)
				_card_icons[i].scale = Vector2.ONE
				_card_icons[i].modulate = Color.WHITE
			btn.visible = true
		else:
			btn.visible = false

	visible = true
	get_tree().paused = true
	AudioManager.play_sfx("ui_open")


func _refresh_texts() -> void:
	_title_label.text = GameState.tc("upgrade_header")
	_hint_label.text = GameState.tc("upgrade_hint")

	for i: int in range(_cards.size()):
		var btn: Button = _cards[i]
		var card_title: Label = btn.get_node("Margin/Content/TitleLabel") as Label
		var card_desc: Label = btn.get_node("Margin/Content/DescLabel") as Label
		if i < _choices.size():
			var upg: Dictionary = _choices[i]
			var title_key: String = str(upg.get("title_key", ""))
			var desc_key: String = str(upg.get("desc_key", ""))
			var raw_title: String = GameState.t(title_key) if not title_key.is_empty() else str(upg.get("title", ""))
			var raw_desc: String = GameState.t(desc_key) if not desc_key.is_empty() else str(upg.get("desc", ""))
			if upg.has("desc_stack_count"):
				raw_desc = raw_desc % int(upg["desc_stack_count"])
			btn.text = ""
			card_title.text = GameState.censor_text(raw_title)
			card_desc.text = GameState.censor_text(raw_desc)


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _set_card_highlight(idx: int, highlighted: bool) -> void:
	if idx < 0 or idx >= _card_icons.size():
		return
	var icon: TextureRect = _card_icons[idx]
	var prev_tween: Tween = _icon_tweens[idx]
	if prev_tween != null and prev_tween.is_valid():
		prev_tween.kill()
	var target_scale: Vector2 = Vector2(1.2, 1.2) if highlighted else Vector2.ONE
	var target_modulate: Color = Color(1.35, 1.25, 0.8, 1.0) if highlighted else Color.WHITE
	var tween: Tween = icon.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(icon, "scale", target_scale, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "modulate", target_modulate, 0.08)
	_icon_tweens[idx] = tween


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_select_card(0)
				get_viewport().set_input_as_handled()
			KEY_2:
				_select_card(1)
				get_viewport().set_input_as_handled()
			KEY_3:
				_select_card(2)
				get_viewport().set_input_as_handled()


func _select_card(idx: int) -> void:
	if not visible or idx < 0 or idx >= _choices.size():
		return
	var upgrade_id: String = str(_choices[idx].get("id", ""))
	AudioManager.play_sfx("jingle_levelup")
	visible = false
	get_tree().paused = false
	if upgrade_id != "":
		GameState.apply_upgrade(upgrade_id)
	upgrade_selected.emit(upgrade_id)

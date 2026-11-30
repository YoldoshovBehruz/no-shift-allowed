extends Node

signal act_changed(act_index: int, act_title: String)

const ACT_SCENES: Array[String] = [
	"res://levels/act0/act0_outskirts.tscn",
	"res://levels/act1_square.tscn",
	"res://levels/act2_archive.tscn",
	"res://levels/act3_core.tscn",
]

const MAIN_MENU_SCENE: String = "res://ui/main_menu.tscn"
const LOADING_SCREEN_SCENE: PackedScene = preload("res://ui/loading_screen.tscn")
const UPGRADE_SCREEN_SCENE: PackedScene = preload("res://ui/upgrade_screen.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://ui/pause_menu.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://ui/game_over_screen.tscn")
const GLITCH_SHADER: Shader = preload("res://core/shaders/glitch_transition.gdshader")
const MAIN_THEME: Theme = preload("res://ui/main_theme.tres")
const MIN_LOADING_TIME: float = 1.0
const CUTSCENE_SCENES: Dictionary = {
	"intro": "res://cutscenes_25d/intro_cutscene.tscn",
	"act0_to_1": "res://cutscenes_25d/act0_to_1_cutscene.tscn",
	"act1_to_2": "res://cutscenes_25d/act1_to_2_cutscene.tscn",
	"act2_to_3": "res://cutscenes_25d/act2_to_3_cutscene.tscn",
	"act3_boss_intro": "res://cutscenes_25d/act3_boss_intro_cutscene.tscn",
	"ending": "res://cutscenes_25d/ending_choice_cutscene.tscn",
}

var current_act_index: int = 0
var current_room_index: int = 0
var _is_transitioning: bool = false
var _is_loading_scene: bool = false
var _room_clearing: bool = false
var _is_in_menu: bool = true
var _is_cutscene_playing: bool = false
var _act_entry_upgrades: Array[String] = []

var _overlay_layer: CanvasLayer
var _curtain_rect: ColorRect
var _curtain_mat: ShaderMaterial
var _banner_label: Label
var _banner_tween: Tween = null
var _victory_root: CenterContainer
var _victory_panel: PanelContainer
var _victory_title: Label
var _victory_sub: Label
var _victory_unlock_btn: Button
var _victory_menu_btn: Button
var _loading_screen: CanvasLayer = null
var _pause_menu: CanvasLayer
var _game_over_screen: CanvasLayer
var _upgrade_screen: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay_ui()
	_loading_screen = LOADING_SCREEN_SCENE.instantiate() as CanvasLayer
	add_child(_loading_screen)

	_upgrade_screen = UPGRADE_SCREEN_SCENE.instantiate() as CanvasLayer
	_upgrade_screen.connect("upgrade_selected", _on_upgrade_selected)
	add_child(_upgrade_screen)

	_pause_menu = PAUSE_MENU_SCENE.instantiate() as CanvasLayer
	add_child(_pause_menu)

	_game_over_screen = GAME_OVER_SCENE.instantiate() as CanvasLayer
	add_child(_game_over_screen)

	GameState.hp_changed.connect(_on_player_hp_changed)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.language_changed.connect(_on_language_changed)
	_refresh_localized_texts()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _is_in_menu or _is_transitioning or _is_loading_scene or _is_cutscene_playing or GameState.is_player_dying:
		return
	if TutorialPopup != null and TutorialPopup.is_open():
		return
	if _victory_root != null and _victory_root.visible:
		return
	if _game_over_screen != null and _game_over_screen.visible:
		return
	if _upgrade_screen != null and _upgrade_screen.visible:
		return
	if _pause_menu != null:
		if _pause_menu.call("is_pause_open"):
			_pause_menu.call("close_pause")
		elif not get_tree().paused:
			_pause_menu.call("open_pause")
		get_viewport().set_input_as_handled()

func _build_overlay_ui() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "SceneFlowOverlay"
	_overlay_layer.layer = 100
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_curtain_rect = ColorRect.new()
	_curtain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain_rect.color = Color.WHITE
	_curtain_mat = ShaderMaterial.new()
	_curtain_mat.shader = GLITCH_SHADER
	_curtain_mat.set_shader_parameter("progress", 0.0)
	_curtain_rect.material = _curtain_mat
	_overlay_layer.add_child(_curtain_rect)

	_banner_label = Label.new()
	_banner_label.theme = MAIN_THEME
	_banner_label.set_anchors_preset(Control.PRESET_CENTER)
	_banner_label.offset_left = -220.0
	_banner_label.offset_top = -20.0
	_banner_label.offset_right = 220.0
	_banner_label.offset_bottom = 20.0
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 16)
	_banner_label.visible = false
	_overlay_layer.add_child(_banner_label)

	_victory_root = _create_modal_panel(_overlay_layer)
	_victory_panel = _victory_root.get_node("Panel") as PanelContainer
	var v_vbox: VBoxContainer = _victory_panel.get_node("Margin/VBox") as VBoxContainer
	_victory_title = Label.new()
	_victory_title.text = GameState.tc("victory_title")
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_title.custom_minimum_size = Vector2(340.0, 0.0)
	_victory_title.add_theme_font_size_override("font_size", 16)
	v_vbox.add_child(_victory_title)

	_victory_sub = Label.new()
	_victory_sub.text = GameState.tc("victory_sub")
	_victory_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_sub.custom_minimum_size = Vector2(340.0, 0.0)
	_victory_sub.add_theme_font_size_override("font_size", 16)
	v_vbox.add_child(_victory_sub)

	_victory_unlock_btn = Button.new()
	_victory_unlock_btn.text = GameState.tc("victory_unlock_btn")
	_victory_unlock_btn.add_theme_font_size_override("font_size", 16)
	_victory_unlock_btn.pressed.connect(_on_victory_unlock_pressed)
	v_vbox.add_child(_victory_unlock_btn)

	_victory_menu_btn = Button.new()
	_victory_menu_btn.text = GameState.tc("pause_main_menu")
	_victory_menu_btn.add_theme_font_size_override("font_size", 16)
	_victory_menu_btn.pressed.connect(go_to_main_menu)
	v_vbox.add_child(_victory_menu_btn)


func _create_modal_panel(parent_layer: CanvasLayer) -> CenterContainer:
	var root := CenterContainer.new()
	root.theme = MAIN_THEME
	root.visible = false
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	root.add_child(panel)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)
	return root


func get_current_act_title() -> String:
	if current_act_index < 0 or current_act_index >= ACT_SCENES.size():
		return ""
	var act_name: String = GameState.t("act_%d_name" % current_act_index)
	var raw: String = GameState.t("act_room_format") % [
		current_act_index,
		current_room_index + 1,
		4,
		act_name,
	]
	return GameState.censor_text(raw)


func _refresh_localized_texts() -> void:
	if _victory_title != null:
		_victory_title.text = GameState.tc("victory_title")
	if _victory_sub != null:
		_victory_sub.text = GameState.tc("victory_sub")
	if _victory_unlock_btn != null:
		_victory_unlock_btn.text = GameState.tc("victory_unlock_btn")
	if _victory_menu_btn != null:
		_victory_menu_btn.text = GameState.tc("pause_main_menu")


func _on_language_changed(_lang: String) -> void:
	_refresh_localized_texts()
	if not _is_in_menu:
		var title: String = get_current_act_title()
		act_changed.emit(current_act_index, title)
		if _banner_label != null and _banner_label.visible:
			_banner_label.text = title


func register_active_room(act_idx: int, room_idx: int) -> void:
	current_act_index = clampi(act_idx, 0, ACT_SCENES.size() - 1)
	current_room_index = clampi(room_idx, 0, 3)
	_is_in_menu = false
	_room_clearing = false
	act_changed.emit(current_act_index, get_current_act_title())


func register_active_act(index: int) -> void:
	register_active_room(index, current_room_index)


func start_new_game() -> void:
	start_new_run()


func start_new_run() -> void:
	if _is_loading_scene or _is_transitioning or _is_cutscene_playing:
		return
	_act_entry_upgrades.clear()
	GameState.reset_run()
	GameState.set_abilities_for_act(0)
	play_cutscene_then("intro", func() -> void:
		load_act(0)
	)


func start_debug_act(act_idx: int) -> void:
	if _is_loading_scene or _is_transitioning:
		return
	_act_entry_upgrades.clear()
	GameState.reset_run()
	GameState.set_abilities_for_act(act_idx)
	if act_idx >= 1:
		for step_id: String in ["move_and_dash", "combat_shoot", "phase_shift", "caps_burst"]:
			GameState.shown_tutorials[step_id] = true
	load_act(act_idx)


func start_debug_cutscene(cutscene_id: String, next_act_idx: int) -> void:
	if _is_loading_scene or _is_transitioning:
		return
	_act_entry_upgrades.clear()
	GameState.reset_run()
	if next_act_idx >= 0:
		GameState.set_abilities_for_act(next_act_idx)
		if next_act_idx >= 1:
			for step_id: String in ["move_and_dash", "combat_shoot", "phase_shift", "caps_burst"]:
				GameState.shown_tutorials[step_id] = true
		play_cutscene_then(cutscene_id, func() -> void:
			load_act(next_act_idx)
		)
	else:
		GameState.set_abilities_for_act(3)
		for step_id: String in ["move_and_dash", "combat_shoot", "phase_shift", "caps_burst"]:
			GameState.shown_tutorials[step_id] = true
		play_cutscene_then(cutscene_id, func() -> void:
			go_to_main_menu()
		)


func load_act(index: int) -> void:
	load_room(index, 0)


func load_room(act_idx: int, room_idx: int) -> void:
	if _is_transitioning or _is_loading_scene:
		return
	var clamped_act: int = clampi(act_idx, 0, ACT_SCENES.size() - 1)
	var clamped_room: int = clampi(room_idx, 0, 3)
	_transition_to_scene(ACT_SCENES[clamped_act], clamped_act, clamped_room, false)


func retry_current_act() -> void:
	if _is_transitioning or _is_loading_scene:
		return
	if _pause_menu != null and _pause_menu.call("is_pause_open"):
		_pause_menu.call("close_pause")
	if _game_over_screen != null:
		_game_over_screen.call("hide_game_over")
	GameState.restore_upgrades_snapshot(_act_entry_upgrades, current_act_index)
	load_act(current_act_index)


func go_to_main_menu() -> void:
	if _is_transitioning or _is_loading_scene:
		return
	if _pause_menu != null and _pause_menu.call("is_pause_open"):
		_pause_menu.call("close_pause")
	if _game_over_screen != null:
		_game_over_screen.call("hide_game_over")
	_act_entry_upgrades.clear()
	GameState.reset_run()
	_transition_to_scene(MAIN_MENU_SCENE, 0, 0, true)


func open_upgrade_screen() -> void:
	if _is_transitioning or _is_loading_scene or _is_in_menu or _is_defeat_visible():
		return
	BulletPool.clear_all_enemy_bullets()
	GameState.is_dash_blocked = false
	_upgrade_screen.call("open_choices")


func advance_to_next_room() -> void:
	if _is_transitioning or _is_loading_scene or _is_in_menu or _is_defeat_visible():
		return
	_room_clearing = false
	if current_room_index < 3:
		load_room(current_act_index, current_room_index + 1)


func on_room_cleared() -> void:
	if _room_clearing or _is_transitioning or _is_loading_scene or _is_in_menu:
		return
	_room_clearing = true
	BulletPool.clear_all_enemy_bullets()
	GameState.is_dash_blocked = false

	if current_room_index < 3:
		# Combat rooms use ShardAltar + ExitGate inside BaseActArena.
		_room_clearing = false
		return

	# Boss room (4/4) cleared: heal +2 HP and advance to next Act or Victory.
	GameState.heal(2)
	await get_tree().create_timer(2.0, false).timeout
	_room_clearing = false
	if _is_in_menu or _is_defeat_visible() or _is_transitioning or _is_loading_scene:
		return

	advance_after_act(current_act_index)


func advance_after_act(completed_act_idx: int) -> void:
	_act_entry_upgrades = GameState.acquired_upgrades.duplicate()
	match completed_act_idx:
		0:
			play_cutscene_then("act0_to_1", func() -> void:
				load_act(1)
			)
		1:
			play_cutscene_then("act1_to_2", func() -> void:
				load_act(2)
			)
		2:
			play_cutscene_then("act2_to_3", func() -> void:
				load_act(3)
			)
		3:
			play_cutscene_then("ending", func() -> void:
				go_to_main_menu()
			)
		_:
			if completed_act_idx < ACT_SCENES.size() - 1:
				load_act(completed_act_idx + 1)
			else:
				_show_victory_panel()


func play_cutscene_then(cutscene_id: String, callback: Callable) -> void:
	if _is_cutscene_playing or _is_transitioning or _is_loading_scene:
		return
	var scene_path: String = String(CUTSCENE_SCENES.get(cutscene_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		if callback.is_valid():
			callback.call()
		return
	_is_cutscene_playing = true
	_is_in_menu = false
	await load_scene_with_screen(scene_path, true)

	var cs: Node = get_tree().current_scene
	if cs != null and is_instance_valid(cs) and cs.has_signal("cutscene_finished"):
		var finished_val: Variant = cs.get("_is_finished")
		var already_finished: bool = (finished_val is bool) and bool(finished_val)
		if not already_finished:
			await cs.cutscene_finished
	_is_cutscene_playing = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if callback.is_valid():
		callback.call()


func show_game_over() -> void:
	if _is_in_menu or _is_transitioning or _is_loading_scene or _victory_root.visible:
		return
	if TutorialPopup != null and TutorialPopup.is_open():
		TutorialPopup.force_close()
	Engine.time_scale = 1.0
	BulletPool.clear_all_enemy_bullets()
	if _upgrade_screen != null:
		_upgrade_screen.visible = false
	if _pause_menu != null and _pause_menu.call("is_pause_open"):
		_pause_menu.call("close_pause")
	if _game_over_screen != null:
		_game_over_screen.call("show_game_over", get_current_act_title())
	get_tree().paused = true


func _is_defeat_visible() -> bool:
	return _game_over_screen != null and _game_over_screen.visible


func on_act_cleared() -> void:
	on_room_cleared()


func _on_upgrade_selected(_upgrade_id: String) -> void:
	_room_clearing = false


func load_scene_with_screen(target_path: String, show_loading: bool = true) -> void:
	if _is_loading_scene:
		return
	_is_loading_scene = true

	if TutorialPopup != null and TutorialPopup.is_open():
		TutorialPopup.force_close()
	if _pause_menu != null and _pause_menu.call("is_pause_open"):
		_pause_menu.call("close_pause")
	if _upgrade_screen != null:
		_upgrade_screen.visible = false
	if _game_over_screen != null and _game_over_screen.visible:
		_game_over_screen.call("hide_game_over")
	_victory_root.visible = false
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	if _banner_label != null:
		_banner_label.visible = false
	if _curtain_mat != null:
		_curtain_mat.set_shader_parameter("progress", 0.0)
	if _curtain_rect != null:
		_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var is_menu_or_cutscene: bool = (target_path == MAIN_MENU_SCENE) or target_path.contains("cutscenes_25d")
	if is_menu_or_cutscene:
		hide_combat_huds()

	if BulletPool != null and BulletPool.has_method("clear_all_bullets"):
		BulletPool.clear_all_bullets()

	GameState.is_player_dying = false
	GameState.is_dash_blocked = false
	GameState.clear_hit_stop()
	GameState.boss_ended.emit()
	Engine.time_scale = 1.0

	if show_loading and _loading_screen != null:
		await _loading_screen.call("show_for_target", target_path)
		get_tree().paused = true

	var packed: PackedScene = null
	var req_err: Error = ResourceLoader.load_threaded_request(target_path)
	if req_err == OK:
		var start_msec: int = Time.get_ticks_msec()
		var last_msec: int = start_msec
		var displayed_progress: float = 0.0
		var progress_arr: Array = []

		while true:
			await get_tree().process_frame
			var now_msec: int = Time.get_ticks_msec()
			var frame_dt: float = clampf(float(now_msec - last_msec) / 1000.0, 0.0, 0.1)
			last_msec = now_msec
			var elapsed: float = float(now_msec - start_msec) / 1000.0

			progress_arr.clear()
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(target_path, progress_arr)
			if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_error("SceneFlow: Threaded load failed for %s (status=%d)" % [target_path, status])
				break

			var real_progress: float = 1.0 if status == ResourceLoader.THREAD_LOAD_LOADED else (
				float(progress_arr[0]) if not progress_arr.is_empty() else 0.0
			)
			var time_ratio: float = 1.0 if not show_loading else clampf(elapsed / MIN_LOADING_TIME, 0.0, 1.0)
			var target_progress: float = minf(real_progress, time_ratio)
			displayed_progress = move_toward(displayed_progress, target_progress, frame_dt * 2.5)
			if show_loading and _loading_screen != null:
				_loading_screen.call("set_progress", displayed_progress)

			if status == ResourceLoader.THREAD_LOAD_LOADED and (not show_loading or elapsed >= MIN_LOADING_TIME):
				if show_loading and _loading_screen != null:
					_loading_screen.call("set_progress", 1.0)
				packed = ResourceLoader.load_threaded_get(target_path) as PackedScene
				break
	else:
		push_error("SceneFlow: Failed to start threaded load for %s (err=%d)" % [target_path, req_err])

	get_tree().paused = false
	if packed != null:
		var err: Error = get_tree().change_scene_to_packed(packed)
		if err != OK:
			push_error("SceneFlow: change_scene_to_packed failed for %s (err=%d)" % [target_path, err])
			get_tree().change_scene_to_file(target_path)
	else:
		var fallback_err: Error = get_tree().change_scene_to_file(target_path)
		if fallback_err != OK:
			push_error("SceneFlow: Fallback change_scene_to_file failed for %s (err=%d)" % [target_path, fallback_err])

	await get_tree().process_frame
	await get_tree().process_frame

	if is_menu_or_cutscene:
		hide_combat_huds()

	if show_loading and _loading_screen != null:
		await _loading_screen.call("hide_screen")

	_is_loading_scene = false


func _transition_to_scene(scene_path: String, act_idx: int, room_idx: int, to_menu: bool) -> void:
	if _is_transitioning or _is_loading_scene:
		return
	_is_transitioning = true
	_room_clearing = false
	current_act_index = act_idx
	current_room_index = room_idx
	_is_in_menu = to_menu

	await load_scene_with_screen(scene_path, true)

	if to_menu:
		hide_combat_huds()
	else:
		var title: String = GameState.censor_text(get_current_act_title())
		act_changed.emit(current_act_index, title)
		_show_act_banner(title)

	_is_transitioning = false


func _show_act_banner(title: String) -> void:
	if _banner_label == null:
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_label.text = title
	_banner_label.modulate.a = 1.0
	_banner_label.visible = true
	_banner_tween = create_tween()
	_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_banner_tween.tween_interval(1.1)
	_banner_tween.tween_property(_banner_label, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_banner_tween.tween_callback(func() -> void:
		if is_instance_valid(_banner_label):
			_banner_label.visible = false
			_banner_label.modulate.a = 1.0
	)


func _animate_curtain(from_val: float, to_val: float, duration: float) -> void:
	_curtain_mat.set_shader_parameter("progress", from_val)
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(
		func(v: float) -> void:
			_curtain_mat.set_shader_parameter("progress", v),
		from_val,
		to_val,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


func hide_combat_huds() -> void:
	for node: Node in get_tree().get_nodes_in_group("combat_hud"):
		if node is CanvasLayer:
			(node as CanvasLayer).visible = false
		elif node is CanvasItem:
			(node as CanvasItem).visible = false
	var root_hud: Node = get_tree().root.find_child("HUD", true, false)
	if root_hud != null:
		if root_hud is CanvasLayer:
			(root_hud as CanvasLayer).visible = false
		elif root_hud is CanvasItem:
			(root_hud as CanvasItem).visible = false


func _on_player_hp_changed(new_hp: int, _max_hp: int) -> void:
	if new_hp <= 0 and not GameState.is_resetting and not _is_in_menu and not _is_transitioning and not _is_loading_scene and not _victory_root.visible:
		var player_node: Node = get_tree().get_first_node_in_group("player")
		if player_node == null or not is_instance_valid(player_node):
			show_game_over()

func _on_phase_changed(_new_phase: GameState.Phase) -> void:
	if not _is_in_menu and _banner_label.visible:
		_banner_label.text = GameState.censor_text(get_current_act_title())

func _show_victory_panel() -> void:
	_refresh_localized_texts()
	_victory_root.visible = true
	get_tree().paused = true

func _on_victory_unlock_pressed() -> void:
	GameState.is_shift_unlocked = true
	go_to_main_menu()

extends BaseActArena
## Act 3: Core of Static — seamless 4-platform map over the abyss connected by Conveyor Belt bridges.
## Plays the 2.5D Primordial Spirit intro cutscene in a SubViewport overlay on first entry to Room 4/4.

const BOSS_INTRO_CUTSCENE_SCENE: PackedScene = preload("res://cutscenes_25d/act3_boss_intro_cutscene.tscn")

var _boss_intro_played: bool = false
var _boss_intro_layer: CanvasLayer = null


func _init() -> void:
	act_index = 3
	show_conveyors = false
	show_abyss_glow = true


func _activate_room(r_idx: int) -> void:
	if r_idx != 3 or _boss_intro_played:
		super._activate_room(r_idx)
		return
	if r_idx <= highest_cleared_room_index:
		return
	if _room_states[r_idx] != RoomState.UNVISITED:
		return
	if active_combat_room_index >= 0 and active_combat_room_index < 4 and _room_states[active_combat_room_index] == RoomState.COMBAT:
		return

	_boss_intro_played = true
	_room_states[3] = RoomState.COMBAT
	active_combat_room_index = 3
	_set_compass_mode(CompassMode.HIDDEN)
	SceneFlow.register_active_room(act_index, 3)
	_set_room_gates_closed(3, true)
	BulletPool.clear_all_bullets()

	_play_boss_intro_overlay()


func _play_boss_intro_overlay() -> void:
	SceneFlow._is_cutscene_playing = true
	get_tree().paused = true

	var layer := CanvasLayer.new()
	layer.name = "BossIntroOverlay"
	layer.layer = 95
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_boss_intro_layer = layer

	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_STOP
	container.focus_mode = Control.FOCUS_ALL
	container.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(container)
	container.grab_focus()

	var sub_vp := SubViewport.new()
	sub_vp.size = Vector2i(480, 270)
	sub_vp.own_world_3d = true
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub_vp.process_mode = Node.PROCESS_MODE_ALWAYS
	container.add_child(sub_vp)

	var cutscene: Node = BOSS_INTRO_CUTSCENE_SCENE.instantiate()
	cutscene.set("is_overlay_mode", true)
	cutscene.process_mode = Node.PROCESS_MODE_ALWAYS
	sub_vp.add_child(cutscene)
	cutscene.connect("cutscene_finished", _on_boss_intro_finished, CONNECT_ONE_SHOT)


func _on_boss_intro_finished() -> void:
	if is_instance_valid(_boss_intro_layer):
		_boss_intro_layer.queue_free()
	_boss_intro_layer = null

	SceneFlow._is_cutscene_playing = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	AudioManager.play_boss_music(act_index)
	var origin: Vector2 = ROOM_ORIGINS[3]
	var waves: Array = _get_room_waves(act_index, 3, origin)
	_wave_spawner.start_waves(waves, self, origin, 16.0)


func _exit_tree() -> void:
	if _boss_intro_layer != null:
		SceneFlow._is_cutscene_playing = false
		get_tree().paused = false

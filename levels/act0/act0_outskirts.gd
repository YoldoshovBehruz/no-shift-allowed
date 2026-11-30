extends BaseActArena
## Act 0 Prologue (4 seamless forest rooms): unarmed start -> WeaponPickup -> combat -> Outpost Captain -> Shift Seal unlock -> Act 1.

const SHIFT_UNLOCK_PICKUP_SCENE: PackedScene = preload("res://entities/props/shift_unlock_pickup.tscn")

var _r0_left_gate: StaticBody2D = null
var _r3_exit_gate: StaticBody2D = null
var _last_boss_pos: Vector2 = ROOM_ORIGINS[3] + Vector2(280.0, 136.0)
var _act1_exit_unlocked: bool = false
var _transitioning_to_act1: bool = false
var _seal_spawned: bool = false

@onready var _weapon_pickup: Area2D = get_node_or_null("WeaponPickup") as Area2D
@onready var _act1_exit_trigger: Area2D = get_node_or_null("Act1ExitTrigger") as Area2D
@onready var _exit_label: Label = get_node_or_null("Act1ExitTrigger/ExitLabel") as Label


func _init() -> void:
	act_index = 0


func _ready() -> void:
	super._ready()

	_r0_left_gate = _create_gate(_gates_root, ROOM_ORIGINS[0] + Vector2(24.0, 136.0), true, "R0_Left")
	_r3_exit_gate = _create_gate(_gates_root, ROOM_ORIGINS[3] + Vector2(456.0, 136.0), true, "R3_ExitGate")
	_set_gate_closed(_r3_exit_gate, true)

	if _act1_exit_trigger != null:
		_act1_exit_trigger.collision_layer = 0
		_act1_exit_trigger.collision_mask = 2
		_act1_exit_trigger.monitoring = true
		_act1_exit_trigger.area_entered.connect(_on_act1_exit_area_entered)

	if not GameState.has_weapon and _weapon_pickup != null:
		_set_gate_closed(_r0_left_gate, true)
		_weapon_pickup.connect("picked_up", _on_weapon_picked_up)
		set_custom_compass_target(_weapon_pickup, _weapon_pickup.global_position)
	else:
		_set_gate_closed(_r0_left_gate, false)
		if _r0_left_gate != null and not _room_gates[0].has(_r0_left_gate):
			_room_gates[0].append(_r0_left_gate)
		if _weapon_pickup != null:
			_weapon_pickup.queue_free()

	if _exit_label != null:
		_exit_label.text = GameState.tc("act0_exit_label")
	GameState.language_changed.connect(_on_language_changed)

	call_deferred("_trigger_act0_start_tutorial")


func _on_language_changed(_lang: String) -> void:
	if is_instance_valid(_exit_label):
		_exit_label.text = GameState.tc("act0_exit_label")


func _trigger_act0_start_tutorial() -> void:
	await get_tree().create_timer(0.4).timeout
	if not is_inside_tree() or GameState.is_player_dying:
		return
	await TutorialPopup.show_tutorial("move_and_dash")


func _process(delta: float) -> void:
	super._process(delta)
	for boss: Node in get_tree().get_nodes_in_group("bosses"):
		if boss is Node2D and is_instance_valid(boss):
			_last_boss_pos = (boss as Node2D).global_position


func _on_weapon_picked_up() -> void:
	_set_gate_closed(_r0_left_gate, false)
	if _r0_left_gate != null and not _room_gates[0].has(_r0_left_gate):
		_room_gates[0].append(_r0_left_gate)
	AudioManager.play_sfx("gate_open", 1.0, 0.0)
	set_custom_compass_target(null, to_global(ROOM_ORIGINS[0] + Vector2(240.0, 136.0)))
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree() or GameState.is_player_dying:
		return
	await TutorialPopup.show_tutorial("combat_shoot")


func _activate_room(r_idx: int) -> void:
	clear_custom_compass_target()
	super._activate_room(r_idx)


func _should_spawn_altar_for_room(r_idx: int) -> bool:
	return r_idx == 1 or r_idx == 2


func _on_boss_room_cleared() -> void:
	if _seal_spawned:
		return
	_seal_spawned = true
	GameState.heal(2)

	var origin: Vector2 = ROOM_ORIGINS[3]
	var spawn_pos := Vector2(
		clampf(_last_boss_pos.x, origin.x + 56.0, origin.x + 424.0),
		clampf(_last_boss_pos.y, origin.y + 52.0, origin.y + 220.0)
	)
	var seal: Area2D = SHIFT_UNLOCK_PICKUP_SCENE.instantiate() as Area2D
	seal.name = "ShiftUnlockPickup"
	seal.position = spawn_pos
	seal.connect("picked_up", _on_shift_seal_picked_up)
	call_deferred("add_child", seal)
	set_custom_compass_target(seal, to_global(spawn_pos))


func _on_shift_seal_picked_up() -> void:
	await get_tree().create_timer(0.45).timeout
	if not is_inside_tree() or GameState.is_player_dying:
		return
	await TutorialPopup.show_tutorial("phase_shift")
	if not is_inside_tree() or GameState.is_player_dying:
		return
	await TutorialPopup.show_tutorial("caps_burst")
	if not is_inside_tree() or GameState.is_player_dying:
		return

	_act1_exit_unlocked = true
	_transitioning_to_act1 = true
	clear_custom_compass_target()
	SceneFlow.advance_after_act(0)


func _on_act1_exit_area_entered(area: Area2D) -> void:
	if not _act1_exit_unlocked or _transitioning_to_act1 or area == null:
		return
	var parent_node: Node = area.get_parent()
	if parent_node != null and parent_node.is_in_group("player"):
		_transitioning_to_act1 = true
		clear_custom_compass_target()
		SceneFlow.advance_after_act(0)

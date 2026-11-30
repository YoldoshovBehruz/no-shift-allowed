class_name BaseActArena
extends Node2D
## Seamless 4-room Soul Knight act controller (Acts 1-3).
## TileMapLayers and RoomTriggers are pre-baked in .tscn; this script manages room triggers,
## retractable doorway gates, waves, Shard Altars, Act props, and phase tint.

const TEX_HOUSE: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const TEX_LOGIC: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetLogic.png")
const TEX_TOWERS: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetTowers.png")
const WATERMILL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/WaterMill/Watermill_A_34x36.png")
const CONVEYOR_LEFT_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/Conveyor Belt/Left.png")
const CONVEYOR_MID_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/Conveyor Belt/Middle.png")
const CONVEYOR_RIGHT_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Animated/Conveyor Belt/Right.png")
const GATE_BAR_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")
const GATE_CRYSTAL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetDungeon.png")

const SUN_WATCHER_SCENE: PackedScene = preload("res://entities/enemies/sun_watcher.tscn")
const STATIC_MONK_SCENE: PackedScene = preload("res://entities/enemies/static_monk.tscn")
const TWO_FACED_DUMMY_SCENE: PackedScene = preload("res://entities/enemies/two_faced_dummy.tscn")
const OBLIVION_TOTEM_SCENE: PackedScene = preload("res://entities/enemies/oblivion_totem.tscn")
const LANTERN_TWIN_SCENE: PackedScene = preload("res://entities/enemies/lantern_twin.tscn")
const SEEKER_SKULL_SCENE: PackedScene = preload("res://entities/enemies/seeker_skull.tscn")
const GOLD_TANUKI_SCENE: PackedScene = preload("res://entities/enemies/gold_tanuki.tscn")
const MELEE_RUSHER_SCENE: PackedScene = preload("res://entities/enemies/melee_rusher.tscn")
const WEAPON_THROWER_SCENE: PackedScene = preload("res://entities/enemies/weapon_thrower.tscn")

const BOSS_CAPTAIN_SCENE: PackedScene = preload("res://entities/bosses/boss_outpost_captain.tscn")
const BOSS_MAYOR_SCENE: PackedScene = preload("res://entities/bosses/boss_mayor.tscn")
const BOSS_CENSOR_SCENE: PackedScene = preload("res://entities/bosses/boss_censor.tscn")
const BOSS_ARCHITECT_SCENE: PackedScene = preload("res://entities/bosses/boss_architect.tscn")
const SHARD_ALTAR_SCENE: PackedScene = preload("res://entities/props/shard_altar.tscn")
const ARROW_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Ui/Arrow.png")

const PASTEL_BG_MODULATE: Color = Color(1.0, 1.0, 1.0, 1.0)
const DARK_BG_MODULATE: Color = Color(0.45, 0.42, 0.6, 1.0)
const COMPASS_RADIUS: float = 22.0

const ROOM_ORIGINS: Array[Vector2] = [
	Vector2(0.0, 400.0),
	Vector2(640.0, 400.0),
	Vector2(640.0, 0.0),
	Vector2(1280.0, 0.0),
]

enum RoomState { UNVISITED, COMBAT, CLEARED }
enum CompassMode { HIDDEN, ALTAR, GATE, CUSTOM }

@export var act_index: int = 1
@export var room_index: int = 0
@export var room_id: String = "act1_room1"
@export var show_watermill: bool = false
@export var show_houses: bool = false
@export var show_conveyors: bool = false
@export var show_abyss_glow: bool = false
@export var pillar_coords: Array[Vector2i] = []

var _phase_tween: Tween
var _debug_boss: Node2D = null

var _mill_sprites: Array[Sprite2D] = []
var _mill_timer: float = 0.0
var _conveyor_sprites: Array[Sprite2D] = []
var _conveyor_timer: float = 0.0
var _flame_sprites: Array[Sprite2D] = []
var _flame_timer: float = 0.0
var _abyss_glow_node: Node2D
var _glow_time: float = 0.0

var _is_seamless: bool = false
var _room_states: Array[int] = [RoomState.UNVISITED, RoomState.UNVISITED, RoomState.UNVISITED, RoomState.UNVISITED]
var highest_cleared_room_index: int = -1
var active_combat_room_index: int = -1
var _room_triggers: Array[Area2D] = []
var _room_gates: Array = [[], [], [], []]
var _gates_root: Node2D = null

var _compass: Sprite2D
var _compass_mode: CompassMode = CompassMode.HIDDEN
var _compass_altar: Node2D = null
var _compass_altar_pos: Vector2 = Vector2.ZERO
var _compass_next_room_pos: Vector2 = Vector2.ZERO
var _compass_has_next_room: bool = false
var _compass_custom_node: Node2D = null
var _compass_custom_pos: Vector2 = Vector2.ZERO
var _has_custom_compass: bool = false
var _compass_angle: float = 0.0
var _compass_time: float = 0.0
var _compass_tween: Tween
var _special_tutorial_queued: bool = false

@onready var _floor_layer: TileMapLayer = $FloorLayer
@onready var _decor_layer: TileMapLayer = get_node_or_null("DecorLayer") as TileMapLayer
@onready var _walls_layer: TileMapLayer = $WallsLayer
@onready var _wave_spawner: WaveSpawner = $WaveSpawner


func _enter_tree() -> void:
	if act_index >= 1 and (not GameState.has_weapon or not GameState.has_shift_ability):
		GameState.set_abilities_for_act(act_index)


func _ready() -> void:
	_is_seamless = has_node("Rooms")
	SceneFlow.register_active_room(act_index, 0 if _is_seamless else room_index)
	AudioManager.play_act_music(act_index)

	_compass = Sprite2D.new()
	_compass.name = "CompassArrow"
	_compass.texture = ARROW_TEX
	_compass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_compass.z_index = 20
	_compass.z_as_relative = false
	_compass.visible = false
	add_child(_compass)

	_setup_act_props()
	GameState.phase_changed.connect(_on_phase_changed)
	_apply_phase_tone(GameState.current_phase, true)
	_wave_spawner.all_waves_cleared.connect(_on_all_waves_cleared)
	_wave_spawner.special_enemy_spawned.connect(_on_special_enemy_spawned)

	if _is_seamless:
		_setup_seamless_rooms()
		call_deferred("_check_room_triggers_overlap")
	else:
		active_combat_room_index = room_index
		_room_states[clampi(room_index, 0, 3)] = RoomState.COMBAT
		if room_index == 3:
			AudioManager.play_boss_music(act_index)
		_wave_spawner.start_waves(_get_room_waves(act_index, room_index, Vector2.ZERO), self, Vector2.ZERO, 16.0 if act_index == 3 else 0.0)


func _process(delta: float) -> void:
	if not _mill_sprites.is_empty():
		_mill_timer += delta
		if _mill_timer >= 0.45:
			_mill_timer = 0.0
			for mill: Sprite2D in _mill_sprites:
				if is_instance_valid(mill):
					mill.frame = 1 if mill.frame == 0 else 0

	if is_instance_valid(_abyss_glow_node):
		_glow_time += delta
		_abyss_glow_node.queue_redraw()

	if not _conveyor_sprites.is_empty():
		_conveyor_timer += delta
		if _conveyor_timer >= 0.2:
			_conveyor_timer = 0.0
			for belt: Sprite2D in _conveyor_sprites:
				if is_instance_valid(belt):
					belt.frame = 1 if belt.frame == 0 else 0

	if not _flame_sprites.is_empty():
		_flame_timer += delta
		if _flame_timer >= 0.1:
			_flame_timer = 0.0
			for flame: Sprite2D in _flame_sprites:
				if is_instance_valid(flame) and flame.hframes > 1:
					flame.frame = (flame.frame + 1) % flame.hframes

	_update_compass(delta)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if OS.is_debug_build() and Input.is_key_pressed(KEY_CTRL):
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_0:
					_spawn_debug_boss(0)
				KEY_1:
					_spawn_debug_boss(1)
				KEY_2:
					_spawn_debug_boss(2)
				KEY_3:
					_spawn_debug_boss(3)


func _setup_seamless_rooms() -> void:
	var gates_root := Node2D.new()
	gates_root.name = "RoomGates"
	add_child(gates_root)
	_gates_root = gates_root

	var edge_inset: float = 16.0 if act_index == 3 else 0.0
	# Room 0: Right exit -> Road 1->2
	_room_gates[0] = [_create_gate(gates_root, ROOM_ORIGINS[0] + Vector2(456.0 - edge_inset, 136.0), true, "R0_Right")]
	# Room 1: Left entrance & Top exit -> Road 2->3
	_room_gates[1] = [
		_create_gate(gates_root, ROOM_ORIGINS[1] + Vector2(24.0 + edge_inset, 136.0), true, "R1_Left"),
		_create_gate(gates_root, ROOM_ORIGINS[1] + Vector2(248.0, 24.0 + edge_inset), false, "R1_Top"),
	]
	# Room 2: Bottom entrance & Right exit -> Road 3->4
	_room_gates[2] = [
		_create_gate(gates_root, ROOM_ORIGINS[2] + Vector2(248.0, 248.0 - edge_inset), false, "R2_Bottom"),
		_create_gate(gates_root, ROOM_ORIGINS[2] + Vector2(456.0 - edge_inset, 136.0), true, "R2_Right"),
	]
	# Room 3 (Boss Arena): Left entrance
	_room_gates[3] = [_create_gate(gates_root, ROOM_ORIGINS[3] + Vector2(24.0 + edge_inset, 136.0), true, "R3_Left")]

	_room_triggers.clear()
	var rooms_node: Node = get_node("Rooms")
	for r_idx: int in range(4):
		var room_node: Node = rooms_node.get_node_or_null("Room%d" % (r_idx + 1))
		if room_node == null:
			continue
		var trigger: Area2D = room_node.get_node_or_null("RoomTrigger") as Area2D
		if trigger == null:
			continue
		trigger.collision_layer = 0
		trigger.collision_mask = 2
		trigger.monitoring = true
		var idx: int = r_idx
		trigger.area_entered.connect(func(area: Area2D) -> void: _on_room_trigger_area_entered(area, idx))
		_room_triggers.append(trigger)


func _create_gate(parent_node: Node2D, gate_pos: Vector2, is_vertical: bool, gate_name: String) -> StaticBody2D:
	var gate := StaticBody2D.new()
	gate.name = gate_name
	gate.position = gate_pos
	gate.collision_layer = 1
	gate.collision_mask = 0
	gate.z_index = 4

	var size: Vector2 = Vector2(16.0, 48.0) if is_vertical else Vector2(48.0, 16.0)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	col.disabled = true
	gate.add_child(col)

	var open_vis := Node2D.new()
	open_vis.name = "OpenVisual"
	open_vis.z_index = 1
	for sign_val: float in [-1.0, 1.0]:
		var pylon := Sprite2D.new()
		pylon.texture = GATE_CRYSTAL_TEX
		pylon.region_enabled = true
		pylon.region_rect = Rect2(64.0, 32.0, 16.0, 16.0)
		pylon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pylon.scale = Vector2(0.5, 0.5)
		pylon.modulate = Color(0.4, 1.0, 0.75, 0.72)
		pylon.position = Vector2(0.0, sign_val * 22.0) if is_vertical else Vector2(sign_val * 22.0, 0.0)
		open_vis.add_child(pylon)
	gate.add_child(open_vis)

	var closed_vis := Node2D.new()
	closed_vis.name = "ClosedVisual"
	closed_vis.visible = false
	closed_vis.z_index = 4

	for step: int in [-1, 0, 1]:
		var seg := Sprite2D.new()
		seg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if act_index == 3:
			seg.texture = GATE_CRYSTAL_TEX
			seg.region_enabled = true
			seg.region_rect = Rect2(0.0, 48.0, 16.0, 16.0)
			seg.modulate = Color(1.15, 0.45, 0.55, 0.96)
		else:
			seg.texture = GATE_BAR_TEX
			seg.region_enabled = true
			seg.region_rect = Rect2(144.0 if is_vertical else 160.0, 160.0, 16.0, 16.0)
			seg.modulate = Color(1.0, 0.45, 0.52, 0.96)
		seg.position = Vector2(0.0, float(step) * 16.0) if is_vertical else Vector2(float(step) * 16.0, 0.0)
		closed_vis.add_child(seg)

	gate.add_child(closed_vis)
	parent_node.add_child(gate)
	return gate


func _set_gate_closed(gate: StaticBody2D, closed: bool) -> void:
	if not is_instance_valid(gate):
		return
	var col: CollisionShape2D = gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", not closed)
	var open_vis: Node2D = gate.get_node_or_null("OpenVisual") as Node2D
	if open_vis != null:
		open_vis.visible = not closed
	var closed_vis: Node2D = gate.get_node_or_null("ClosedVisual") as Node2D
	if closed_vis != null:
		closed_vis.visible = closed


func _set_room_gates_closed(r_idx: int, closed: bool) -> void:
	if r_idx < 0 or r_idx >= _room_gates.size():
		return
	for gate: StaticBody2D in _room_gates[r_idx]:
		_set_gate_closed(gate, closed)


func _check_room_triggers_overlap() -> void:
	if not _is_seamless:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	for r_idx: int in range(_room_triggers.size()):
		if _room_states[r_idx] != RoomState.UNVISITED:
			continue
		var trigger: Area2D = _room_triggers[r_idx]
		if not is_instance_valid(trigger):
			continue
		var trigger_rect := Rect2(trigger.global_position - Vector2(168.0, 68.0), Vector2(336.0, 136.0))
		if trigger_rect.has_point(player.global_position):
			_activate_room(r_idx)
			return


func _on_room_trigger_area_entered(area: Area2D, r_idx: int) -> void:
	var parent_node: Node = area.get_parent()
	if parent_node != null and parent_node.is_in_group("player"):
		_activate_room(r_idx)


func _activate_room(r_idx: int) -> void:
	if r_idx < 0 or r_idx > 3:
		return
	if r_idx <= highest_cleared_room_index:
		return
	if _room_states[r_idx] != RoomState.UNVISITED:
		return
	if active_combat_room_index >= 0 and active_combat_room_index < 4 and _room_states[active_combat_room_index] == RoomState.COMBAT:
		return

	_room_states[r_idx] = RoomState.COMBAT
	active_combat_room_index = r_idx
	_set_compass_mode(CompassMode.HIDDEN)
	SceneFlow.register_active_room(act_index, r_idx)
	_set_room_gates_closed(r_idx, true)
	if r_idx == 3:
		AudioManager.play_boss_music(act_index)

	var origin: Vector2 = ROOM_ORIGINS[r_idx]
	var waves: Array = _get_room_waves(act_index, r_idx, origin)
	var inset: float = 16.0 if act_index == 3 else 0.0
	_wave_spawner.start_waves(waves, self, origin, inset)


func _on_special_enemy_spawned(_enemy: Node2D) -> void:
	if _special_tutorial_queued or bool(GameState.shown_tutorials.get("special_enemies", false)):
		return
	_special_tutorial_queued = true
	call_deferred("_trigger_special_enemies_tutorial")


func _trigger_special_enemies_tutorial() -> void:
	if bool(GameState.shown_tutorials.get("special_enemies", false)):
		return
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or GameState.is_player_dying:
		return
	if TutorialPopup.is_open():
		await TutorialPopup.tutorial_closed
		if not is_inside_tree() or GameState.is_player_dying:
			return
	if bool(GameState.shown_tutorials.get("special_enemies", false)):
		return
	await TutorialPopup.show_tutorial("special_enemies")


func _get_room_waves(a_idx: int, r_idx: int, origin: Vector2) -> Array:
	var local_waves: Array = []
	match a_idx:
		0: # ACT 0 (PROLOGUE)
			match r_idx:
				0:
					local_waves = [
						[
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(210.0, 96.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(300.0, 136.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(220.0, 178.0)},
						],
					]
				1:
					local_waves = [
						[
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(180.0, 92.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(180.0, 180.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(350.0, 88.0), "attack_variant": 1},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(350.0, 184.0), "attack_variant": 2},
						],
					]
				2:
					local_waves = [
						[
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(160.0, 88.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(160.0, 184.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(340.0, 92.0), "attack_variant": 0},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(340.0, 180.0), "attack_variant": 0},
						],
						[
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(140.0, 136.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 76.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 196.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(356.0, 86.0), "attack_variant": 1},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(356.0, 186.0), "attack_variant": 2},
						],
					]
				3:
					local_waves = [
						[{"scene": BOSS_CAPTAIN_SCENE, "pos": Vector2(320.0, 136.0)}],
					]
		1: # ACT 1
			match r_idx:
				0:
					local_waves = [
						[
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(120.0, 76.0)},
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(360.0, 76.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(240.0, 82.0), "enemy_phase": HealthComponent.EnemyPhase.BOTH},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 182.0)},
						],
					]
				1:
					local_waves = [
						[
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(118.0, 94.0)},
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(362.0, 94.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(240.0, 112.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(240.0, 68.0), "attack_variant": 1},
						],
						[
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(150.0, 84.0), "enemy_phase": HealthComponent.EnemyPhase.PASTEL, "pair_id": "a1_r2_w2"},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(330.0, 84.0), "enemy_phase": HealthComponent.EnemyPhase.DARK, "pair_id": "a1_r2_w2"},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 184.0)},
						],
					]
				2:
					local_waves = [
						[
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(110.0, 90.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(370.0, 90.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(240.0, 80.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 186.0)},
						],
						[
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(140.0, 86.0), "enemy_phase": HealthComponent.EnemyPhase.PASTEL, "pair_id": "a1_r3_w2"},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(340.0, 86.0), "enemy_phase": HealthComponent.EnemyPhase.DARK, "pair_id": "a1_r3_w2"},
							{"scene": STATIC_MONK_SCENE, "pos": Vector2(140.0, 174.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(340.0, 174.0), "attack_variant": 0},
						],
					]
				3:
					local_waves = [
						[{"scene": BOSS_MAYOR_SCENE, "pos": Vector2(240.0, 136.0)}],
					]
		2: # ACT 2
			match r_idx:
				0:
					local_waves = [
						[
							{"scene": STATIC_MONK_SCENE, "pos": Vector2(110.0, 90.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(370.0, 90.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": SUN_WATCHER_SCENE, "pos": Vector2(240.0, 82.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 184.0)},
						],
					]
				1:
					local_waves = [
						[
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(150.0, 88.0), "enemy_phase": HealthComponent.EnemyPhase.PASTEL, "pair_id": "a2_r2_w1"},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(330.0, 88.0), "enemy_phase": HealthComponent.EnemyPhase.DARK, "pair_id": "a2_r2_w1"},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(240.0, 108.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(240.0, 184.0), "attack_variant": 0},
						],
					]
				2:
					local_waves = [
						[
							{"scene": STATIC_MONK_SCENE, "pos": Vector2(100.0, 86.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(380.0, 86.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(240.0, 78.0), "enemy_phase": HealthComponent.EnemyPhase.BOTH},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(170.0, 150.0)},
							{"scene": TWO_FACED_DUMMY_SCENE, "pos": Vector2(310.0, 150.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(150.0, 168.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(330.0, 168.0), "attack_variant": 2},
						],
					]
				3:
					local_waves = [
						[{"scene": BOSS_CENSOR_SCENE, "pos": Vector2(240.0, 60.0)}],
					]
		3: # ACT 3
			match r_idx:
				0:
					local_waves = [
						[
							{"scene": TWO_FACED_DUMMY_SCENE, "pos": Vector2(130.0, 96.0)},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(350.0, 96.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(240.0, 88.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(240.0, 182.0)},
						],
					]
				1:
					local_waves = [
						[
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(110.0, 88.0), "enemy_phase": HealthComponent.EnemyPhase.PASTEL, "pair_id": "a3_r2_w1"},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(370.0, 88.0), "enemy_phase": HealthComponent.EnemyPhase.DARK, "pair_id": "a3_r2_w1"},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(240.0, 78.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(240.0, 140.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(240.0, 184.0), "attack_variant": 0},
						],
					]
				2:
					local_waves = [
						[
							{"scene": TWO_FACED_DUMMY_SCENE, "pos": Vector2(140.0, 96.0)},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(110.0, 168.0), "enemy_phase": HealthComponent.EnemyPhase.PASTEL, "pair_id": "a3_r3_w1"},
							{"scene": LANTERN_TWIN_SCENE, "pos": Vector2(370.0, 168.0), "enemy_phase": HealthComponent.EnemyPhase.DARK, "pair_id": "a3_r3_w1"},
							{"scene": SEEKER_SKULL_SCENE, "pos": Vector2(340.0, 96.0), "enemy_phase": HealthComponent.EnemyPhase.DARK},
							{"scene": OBLIVION_TOTEM_SCENE, "pos": Vector2(240.0, 128.0)},
							{"scene": MELEE_RUSHER_SCENE, "pos": Vector2(160.0, 186.0)},
							{"scene": WEAPON_THROWER_SCENE, "pos": Vector2(320.0, 186.0), "attack_variant": 2},
						],
					]
				3:
					local_waves = [
						[{"scene": BOSS_ARCHITECT_SCENE, "pos": Vector2(240.0, 84.0)}],
					]

	if a_idx > 0 and r_idx < 3 and randf() < 0.30 and not local_waves.is_empty():
		var first_wave: Array = local_waves[0]
		first_wave.append({"scene": GOLD_TANUKI_SCENE, "pos": Vector2(240.0, 136.0), "is_bonus": true})

	var offset_waves: Array = []
	for wave: Variant in local_waves:
		var out_wave: Array = []
		if wave is Array:
			for entry: Variant in wave:
				if entry is Dictionary:
					var d: Dictionary = entry.duplicate()
					d["pos"] = Vector2(d.get("pos", Vector2(240.0, 136.0))) + origin
					out_wave.append(d)
		offset_waves.append(out_wave)
	return offset_waves


func _setup_act_props() -> void:
	if not has_node("Rooms"):
		_setup_single_room_props(Vector2.ZERO)
		return

	if has_node("AnimatedProps"):
		for child: Node in get_node("AnimatedProps").get_children():
			var spr: Sprite2D = child as Sprite2D
			if spr == null:
				continue
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if spr.name.begins_with("WaterMill"):
				_mill_sprites.append(spr)
			elif spr.name.begins_with("Conveyor"):
				_conveyor_sprites.append(spr)
			elif spr.name.begins_with("Flame"):
				_flame_sprites.append(spr)

	if act_index == 3 or show_abyss_glow:
		_abyss_glow_node = Node2D.new()
		_abyss_glow_node.z_index = 1
		_abyss_glow_node.z_as_relative = false
		_abyss_glow_node.draw.connect(_on_draw_abyss_glow)
		add_child(_abyss_glow_node)

	if has_node("AnimatedProps"):
		return

	if act_index == 1:
		for r_idx: int in range(4):
			var origin: Vector2 = ROOM_ORIGINS[r_idx]
			if show_houses:
				var house_cfgs: Array = [
					{"pos": Vector2(148.0, 52.0), "rect": Rect2(0.0, 0.0, 64.0, 48.0)},
					{"pos": Vector2(340.0, 52.0), "rect": Rect2(128.0, 0.0, 64.0, 48.0)},
				] if r_idx == 1 else [
					{"pos": Vector2(156.0, 52.0), "rect": Rect2(0.0, 0.0, 64.0, 48.0)},
					{"pos": Vector2(240.0, 52.0), "rect": Rect2(192.0, 0.0, 64.0, 48.0)},
					{"pos": Vector2(324.0, 52.0), "rect": Rect2(128.0, 0.0, 64.0, 48.0)},
				]
				for cfg_raw: Variant in house_cfgs:
					var cfg: Dictionary = cfg_raw
					var house := Sprite2D.new()
					house.texture = TEX_HOUSE
					house.region_enabled = true
					house.region_rect = cfg["rect"]
					house.position = origin + Vector2(cfg["pos"])
					house.scale = Vector2(0.65, 0.65)
					house.z_index = 2
					add_child(house)
			if show_watermill and r_idx != 1:
				var mill := Sprite2D.new()
				mill.texture = WATERMILL_TEX
				mill.hframes = 3
				mill.vframes = 1
				mill.frame = 0
				mill.position = origin + Vector2(76.0, 56.0)
				mill.z_index = 3
				add_child(mill)
				_mill_sprites.append(mill)
	elif act_index == 2:
		var act2_pillars: Array = [
			[Vector2i(7, 5), Vector2i(20, 5)],
			[Vector2i(6, 4), Vector2i(13, 7), Vector2i(21, 4)],
			[Vector2i(7, 4), Vector2i(20, 4), Vector2i(7, 9), Vector2i(20, 9)],
			[Vector2i(5, 5), Vector2i(22, 5), Vector2i(5, 9), Vector2i(22, 9)],
		]
		for r_idx: int in range(4):
			var coords: Array[Vector2i] = []
			for c: Vector2i in act2_pillars[r_idx]:
				coords.append(c)
			_build_pillar_visuals(coords, ROOM_ORIGINS[r_idx])
	elif act_index == 3:
		if not is_instance_valid(_abyss_glow_node):
			_abyss_glow_node = Node2D.new()
			_abyss_glow_node.z_index = 1
			_abyss_glow_node.z_as_relative = false
			_abyss_glow_node.draw.connect(_on_draw_abyss_glow)
			add_child(_abyss_glow_node)

		for r_idx: int in range(4):
			var origin: Vector2 = ROOM_ORIGINS[r_idx]
			for i: int in range(4):
				var tower := Sprite2D.new()
				tower.texture = TEX_TOWERS
				tower.region_enabled = true
				tower.region_rect = Rect2(288.0, 64.0, 32.0, 32.0) if (i < 2) else Rect2(192.0, 0.0, 32.0, 32.0)
				var t_positions: Array[Vector2] = [
					Vector2(48.0, 36.0),
					Vector2(432.0, 36.0),
					Vector2(48.0, 228.0),
					Vector2(432.0, 228.0),
				]
				tower.position = origin + t_positions[i]
				tower.z_index = 3
				add_child(tower)

			var belt_y_list: Array[float] = [64.0, 80.0, 96.0, 112.0, 128.0, 144.0, 160.0, 176.0, 192.0, 208.0]
			for side_x: float in [64.0, 416.0]:
				# Skip center doorway section on sides that have exits/entrances.
				var skip_door_side: bool = (
					(side_x > 240.0 and (r_idx == 0 or r_idx == 2))
					or (side_x < 240.0 and (r_idx == 1 or r_idx == 3))
				)
				for i: int in range(belt_y_list.size()):
					var by: float = belt_y_list[i]
					if skip_door_side and by >= 112.0 and by <= 160.0:
						continue
					var belt := Sprite2D.new()
					if i == 0:
						belt.texture = CONVEYOR_LEFT_TEX
					elif i == belt_y_list.size() - 1:
						belt.texture = CONVEYOR_RIGHT_TEX
					else:
						belt.texture = CONVEYOR_MID_TEX
					belt.hframes = 2
					belt.vframes = 1
					belt.frame = 0
					belt.position = origin + Vector2(side_x, by)
					belt.rotation = -PI * 0.5 if side_x < 240.0 else PI * 0.5
					belt.z_index = 1
					add_child(belt)
					_conveyor_sprites.append(belt)

		# Bridge Conveyor Belts connecting Rooms 1->2, 2->3, and 3->4.
		_add_conveyor_strip_horizontal(472.0, 648.0, 536.0)
		_add_conveyor_strip_vertical(264.0, 408.0, 888.0)
		_add_conveyor_strip_horizontal(1112.0, 1288.0, 136.0)


func _add_conveyor_strip_horizontal(start_x: float, end_x: float, pos_y: float) -> void:
	var count: int = int(roundf((end_x - start_x) / 16.0)) + 1
	for i: int in range(count):
		var belt := Sprite2D.new()
		if i == 0:
			belt.texture = CONVEYOR_LEFT_TEX
		elif i == count - 1:
			belt.texture = CONVEYOR_RIGHT_TEX
		else:
			belt.texture = CONVEYOR_MID_TEX
		belt.hframes = 2
		belt.vframes = 1
		belt.frame = 0
		belt.position = Vector2(start_x + float(i) * 16.0, pos_y)
		belt.z_index = 1
		add_child(belt)
		_conveyor_sprites.append(belt)


func _add_conveyor_strip_vertical(start_y: float, end_y: float, pos_x: float) -> void:
	var count: int = int(roundf((end_y - start_y) / 16.0)) + 1
	for i: int in range(count):
		var belt := Sprite2D.new()
		if i == 0:
			belt.texture = CONVEYOR_RIGHT_TEX
		elif i == count - 1:
			belt.texture = CONVEYOR_LEFT_TEX
		else:
			belt.texture = CONVEYOR_MID_TEX
		belt.hframes = 2
		belt.vframes = 1
		belt.frame = 0
		belt.position = Vector2(pos_x, start_y + float(i) * 16.0)
		belt.rotation = -PI * 0.5
		belt.z_index = 1
		add_child(belt)
		_conveyor_sprites.append(belt)


func _setup_single_room_props(origin: Vector2) -> void:
	if show_houses:
		for cfg: Dictionary in [
			{"pos": Vector2(156.0, 52.0), "rect": Rect2(0.0, 0.0, 64.0, 48.0)},
			{"pos": Vector2(240.0, 52.0), "rect": Rect2(192.0, 0.0, 64.0, 48.0)},
			{"pos": Vector2(324.0, 52.0), "rect": Rect2(128.0, 0.0, 64.0, 48.0)},
		]:
			var house := Sprite2D.new()
			house.texture = TEX_HOUSE
			house.region_enabled = true
			house.region_rect = cfg["rect"]
			house.position = origin + Vector2(cfg["pos"])
			house.scale = Vector2(0.65, 0.65)
			house.z_index = 2
			add_child(house)

	if show_watermill:
		var mill := Sprite2D.new()
		mill.texture = WATERMILL_TEX
		mill.hframes = 3
		mill.vframes = 1
		mill.frame = 0
		mill.position = origin + Vector2(76.0, 56.0)
		mill.z_index = 3
		add_child(mill)
		_mill_sprites.append(mill)

	if not pillar_coords.is_empty():
		_build_pillar_visuals(pillar_coords, origin)

	if show_abyss_glow:
		_abyss_glow_node = Node2D.new()
		_abyss_glow_node.z_index = 1
		_abyss_glow_node.z_as_relative = false
		_abyss_glow_node.draw.connect(_on_draw_abyss_glow)
		add_child(_abyss_glow_node)

		for i: int in range(4):
			var tower := Sprite2D.new()
			tower.texture = TEX_TOWERS
			tower.region_enabled = true
			tower.region_rect = Rect2(288.0, 64.0, 32.0, 32.0) if (i < 2) else Rect2(192.0, 0.0, 32.0, 32.0)
			var t_positions: Array[Vector2] = [
				Vector2(48.0, 36.0),
				Vector2(432.0, 36.0),
				Vector2(48.0, 228.0),
				Vector2(432.0, 228.0),
			]
			tower.position = origin + t_positions[i]
			tower.z_index = 3
			add_child(tower)


func _build_pillar_visuals(coords: Array[Vector2i], origin: Vector2) -> void:
	var pillars_root := Node2D.new()
	pillars_root.name = "PillarVisuals"
	pillars_root.z_index = 3
	pillars_root.z_as_relative = false
	add_child(pillars_root)

	var rune_rows: Array[int] = [6, 7, 8, 9]
	for i: int in range(coords.size()):
		var p_coord: Vector2i = coords[i]
		var rune_row: int = rune_rows[i % rune_rows.size()]

		var holder := Node2D.new()
		holder.position = origin + Vector2(16.0 + float(p_coord.x) * 16.0, 16.0 + float(p_coord.y) * 16.0)
		pillars_root.add_child(holder)

		var shadow := ColorRect.new()
		shadow.offset_left = 3.0
		shadow.offset_top = 3.0
		shadow.offset_right = 19.0
		shadow.offset_bottom = 35.0
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.color = Color(0.0, 0.0, 0.0, 0.5)
		holder.add_child(shadow)

		var body_outline := ColorRect.new()
		body_outline.offset_right = 16.0
		body_outline.offset_bottom = 32.0
		body_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_outline.color = Color(0.45, 0.55, 0.75, 0.9)
		holder.add_child(body_outline)

		var body_core := ColorRect.new()
		body_core.offset_left = 1.0
		body_core.offset_top = 6.0
		body_core.offset_right = 15.0
		body_core.offset_bottom = 31.0
		body_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_core.color = Color(0.18, 0.21, 0.32, 0.92)
		holder.add_child(body_core)

		var top_bevel := ColorRect.new()
		top_bevel.offset_left = 1.0
		top_bevel.offset_top = 1.0
		top_bevel.offset_right = 15.0
		top_bevel.offset_bottom = 6.0
		top_bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_bevel.color = Color(0.85, 0.9, 1.0, 0.95)
		holder.add_child(top_bevel)

		var rune := Sprite2D.new()
		rune.texture = TEX_LOGIC
		rune.region_enabled = true
		rune.region_rect = Rect2(2.0 * 16.0, float(rune_row) * 16.0, 16.0, 16.0)
		rune.position = Vector2(8.0, 18.0)
		rune.scale = Vector2(0.8, 0.8)
		rune.modulate = Color(1.25, 1.25, 1.25, 1.0)
		holder.add_child(rune)


func _on_draw_abyss_glow() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_glow_time * 2.2)
	var rim_alpha: float = lerpf(0.18, 0.48, pulse)
	var pipe_alpha: float = lerpf(0.28, 0.72, pulse)
	var line_col := Color(1.0, 0.22, 0.42, pipe_alpha)

	var origins: Array[Vector2] = ROOM_ORIGINS if _is_seamless else [Vector2.ZERO]
	for origin: Vector2 in origins:
		var platform_rect := Rect2(origin + Vector2(36.0, 36.0), Vector2(408.0, 200.0))
		_abyss_glow_node.draw_rect(platform_rect, Color(1.0, 0.12, 0.32, rim_alpha), false, 3.0)
		_abyss_glow_node.draw_rect(platform_rect.grow(5.0), Color(0.75, 0.05, 0.2, rim_alpha * 0.55), false, 4.0)

		_abyss_glow_node.draw_line(origin + Vector2(64.0, 120.0), origin + Vector2(176.0, 120.0), line_col, 2.0)
		_abyss_glow_node.draw_line(origin + Vector2(64.0, 152.0), origin + Vector2(176.0, 152.0), line_col, 2.0)
		_abyss_glow_node.draw_line(origin + Vector2(304.0, 120.0), origin + Vector2(416.0, 120.0), line_col, 2.0)
		_abyss_glow_node.draw_line(origin + Vector2(304.0, 152.0), origin + Vector2(416.0, 152.0), line_col, 2.0)
		_abyss_glow_node.draw_line(origin + Vector2(240.0, 48.0), origin + Vector2(240.0, 88.0), line_col, 2.0)
		_abyss_glow_node.draw_line(origin + Vector2(240.0, 184.0), origin + Vector2(240.0, 224.0), line_col, 2.0)


func _on_all_waves_cleared() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			if node.get("is_bonus_enemy") or node.get("is_dying") or node.get("_is_dying"):
				continue
			node.queue_free()

	BulletPool.clear_all_enemy_bullets()
	GameState.is_dash_blocked = false
	GameState.record_room_cleared()

	var cleared_idx: int = active_combat_room_index if _is_seamless else room_index
	if _is_seamless and cleared_idx >= 0 and cleared_idx < 4:
		_room_states[cleared_idx] = RoomState.CLEARED
		_set_room_gates_closed(cleared_idx, false)

	highest_cleared_room_index = maxi(highest_cleared_room_index, cleared_idx)
	active_combat_room_index = -1

	var next_idx: int = highest_cleared_room_index + 1
	_compass_has_next_room = _is_seamless and next_idx >= 0 and next_idx < ROOM_ORIGINS.size()
	if _compass_has_next_room:
		_compass_next_room_pos = to_global(ROOM_ORIGINS[next_idx] + Vector2(240.0, 136.0))

	if cleared_idx < 3:
		AudioManager.play_sfx("jingle_room_clear")
		if _should_spawn_altar_for_room(cleared_idx):
			var origin: Vector2 = ROOM_ORIGINS[cleared_idx] if _is_seamless else Vector2.ZERO
			var altar_local: Vector2 = _get_altar_local_pos(act_index, cleared_idx)
			var altar_pos: Vector2 = origin + altar_local
			var altar: Area2D = _spawn_shard_altar(altar_pos, cleared_idx)
			_compass_altar = altar
			_compass_altar_pos = to_global(altar_pos)
		_refresh_compass_state()
		return

	_refresh_compass_state()
	_on_boss_room_cleared()


func _should_spawn_altar_for_room(r_idx: int) -> bool:
	return r_idx < 3


func _on_boss_room_cleared() -> void:
	SceneFlow.on_room_cleared()


func _get_altar_local_pos(a_idx: int, r_idx: int) -> Vector2:
	if a_idx == 1 and r_idx == 2:
		return Vector2(240.0, 168.0)
	if a_idx == 2 and r_idx == 1:
		return Vector2(240.0, 104.0)
	return Vector2(240.0, 136.0)


func _spawn_shard_altar(altar_pos: Vector2, r_idx: int) -> Area2D:
	var altar: Area2D = SHARD_ALTAR_SCENE.instantiate() as Area2D
	altar.name = "ShardAltar_%d" % (r_idx + 1)
	altar.position = altar_pos
	altar.connect("activated", _on_shard_altar_activated)
	call_deferred("add_child", altar)
	return altar


func _on_shard_altar_activated() -> void:
	_compass_altar = null
	_refresh_compass_state()
	SceneFlow.call_deferred("open_upgrade_screen")


func set_custom_compass_target(target_node: Node2D, fallback_pos: Vector2) -> void:
	_compass_custom_node = target_node
	_compass_custom_pos = fallback_pos
	_has_custom_compass = true
	_refresh_compass_state()


func clear_custom_compass_target() -> void:
	_compass_custom_node = null
	_compass_custom_pos = Vector2.ZERO
	_has_custom_compass = false
	_refresh_compass_state()


func _refresh_compass_state() -> void:
	if active_combat_room_index != -1:
		_set_compass_mode(CompassMode.HIDDEN)
		return
	if _has_custom_compass and (_compass_custom_node == null or is_instance_valid(_compass_custom_node)):
		_set_compass_mode(CompassMode.CUSTOM)
	elif is_instance_valid(_compass_altar):
		_set_compass_mode(CompassMode.ALTAR)
	elif _compass_has_next_room:
		_set_compass_mode(CompassMode.GATE)
	else:
		_set_compass_mode(CompassMode.HIDDEN)


func _set_compass_mode(mode: CompassMode) -> void:
	_compass_mode = mode
	if _compass == null or not is_instance_valid(_compass):
		return
	if _compass_tween != null and _compass_tween.is_valid():
		_compass_tween.kill()
	if mode == CompassMode.HIDDEN:
		_compass.visible = false
		return
	_compass.visible = true
	_compass.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_compass_tween = create_tween()
	_compass_tween.tween_property(_compass, "modulate:a", 1.0, 0.25)


func _update_compass(delta: float) -> void:
	if active_combat_room_index != -1 or GameState.is_player_dying:
		if _compass != null and is_instance_valid(_compass):
			_compass.visible = false
		return
	if _compass_mode == CompassMode.HIDDEN or _compass == null or not is_instance_valid(_compass):
		return
	if _compass_mode == CompassMode.CUSTOM and _compass_custom_node != null and not is_instance_valid(_compass_custom_node):
		_compass_custom_node = null
		_has_custom_compass = false
		_refresh_compass_state()
		if _compass_mode == CompassMode.HIDDEN:
			return
	if _compass_mode == CompassMode.ALTAR and not is_instance_valid(_compass_altar):
		_refresh_compass_state()
		if _compass_mode == CompassMode.HIDDEN:
			return

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	_compass_time += delta
	var target: Vector2 = _compass_next_room_pos
	if _compass_mode == CompassMode.CUSTOM:
		target = _compass_custom_node.global_position if is_instance_valid(_compass_custom_node) else _compass_custom_pos
	elif _compass_mode == CompassMode.ALTAR:
		target = _compass_altar_pos
	var dir: Vector2 = target - player.global_position
	_compass_angle = lerp_angle(_compass_angle, dir.angle(), 1.0 - exp(-10.0 * delta))
	_compass.global_position = player.global_position + Vector2.RIGHT.rotated(_compass_angle) * COMPASS_RADIUS
	_compass.rotation = _compass_angle - PI * 0.5
	var pulse: float = 1.0 + 0.1 * sin(_compass_time * 6.0)
	_compass.scale = Vector2(pulse, pulse)
	_compass.self_modulate.a = 0.3 if dir.length() < 30.0 else 1.0


func _spawn_debug_boss(boss_index: int) -> void:
	_wave_spawner.clear_all()
	BulletPool.clear_all_enemy_bullets()
	GameState.is_dash_blocked = false
	_set_compass_mode(CompassMode.HIDDEN)
	AudioManager.play_boss_music(clampi(boss_index, 0, 3))

	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node):
			node.queue_free()
	if is_instance_valid(_debug_boss):
		_debug_boss.queue_free()
		_debug_boss = null

	var boss_scene: PackedScene = BOSS_MAYOR_SCENE
	match boss_index:
		0:
			boss_scene = BOSS_CAPTAIN_SCENE
		1:
			boss_scene = BOSS_MAYOR_SCENE
		2:
			boss_scene = BOSS_CENSOR_SCENE
		3:
			boss_scene = BOSS_ARCHITECT_SCENE

	var boss: Node2D = boss_scene.instantiate() as Node2D
	if boss != null:
		if _is_seamless and "room_origin" in boss:
			var boss_room_idx: int = (
				active_combat_room_index
				if active_combat_room_index >= 0
				else clampi(highest_cleared_room_index + 1, 0, 3)
			)
			boss.set("room_origin", ROOM_ORIGINS[boss_room_idx])
		if "arena_inset" in boss:
			boss.set("arena_inset", 16.0 if boss_index == 3 else 0.0)
		_debug_boss = boss
		call_deferred("add_child", boss)


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	_apply_phase_tone(new_phase, false)


func _apply_phase_tone(phase: GameState.Phase, instant: bool) -> void:
	var target: Color = DARK_BG_MODULATE if phase == GameState.Phase.DARK else PASTEL_BG_MODULATE
	var layers: Array[TileMapLayer] = []
	for layer: TileMapLayer in [_floor_layer, _decor_layer, _walls_layer]:
		if layer != null:
			layers.append(layer)
	for opt_name: String in ["OuterRockLayer", "OuterDecorLayer", "AbyssCliffLayer"]:
		var opt_layer: TileMapLayer = get_node_or_null(opt_name) as TileMapLayer
		if opt_layer != null:
			layers.append(opt_layer)

	if instant:
		for layer: TileMapLayer in layers:
			layer.modulate = target
		return

	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	_phase_tween = create_tween()
	_phase_tween.set_parallel(true)
	for layer: TileMapLayer in layers:
		_phase_tween.tween_property(layer, "modulate", target, 0.15)

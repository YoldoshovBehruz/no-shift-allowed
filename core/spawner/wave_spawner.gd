class_name WaveSpawner
extends Node2D
## Wave spawner with 0.8s telegraph markers before each enemy spawn.

signal wave_started(wave_index: int)
signal wave_cleared(wave_index: int)
signal all_waves_cleared
signal special_enemy_spawned(enemy: Node2D)

const TELEGRAPH_DURATION: float = 0.8
const INTER_WAVE_DELAY: float = 1.0

var waves: Array = []
var current_wave_index: int = -1

var _active_enemies: Array[Node] = []
var _pending_telegraphs: Array[Node2D] = []
var _pending_pairs: Dictionary = {}
var _pending_spawn_count: int = 0
var _wave_active: bool = false
var _next_wave_timer: float = 0.0
var _waiting_next_wave: bool = false
var _spawn_parent: Node
var _current_room_origin: Vector2 = Vector2.ZERO
var _arena_inset: float = 0.0


func _ready() -> void:
	_spawn_parent = get_parent() if get_parent() != null else self


func start_waves(wave_list: Array, spawn_parent: Node = null, room_origin: Vector2 = Vector2.ZERO, arena_inset: float = 0.0) -> void:
	clear_all()
	waves = wave_list
	_current_room_origin = room_origin
	_arena_inset = arena_inset
	if spawn_parent != null:
		_spawn_parent = spawn_parent
	current_wave_index = -1
	if waves.is_empty():
		all_waves_cleared.emit()
		return
	_start_next_wave()


func _process(delta: float) -> void:
	if _waiting_next_wave:
		_next_wave_timer -= delta
		if _next_wave_timer <= 0.0:
			_waiting_next_wave = false
			_start_next_wave()
		return

	if _wave_active and _pending_spawn_count == 0:
		_prune_dead_enemies()
		if _active_enemies.is_empty():
			_wave_active = false
			wave_cleared.emit(current_wave_index)
			if current_wave_index + 1 < waves.size():
				_waiting_next_wave = true
				_next_wave_timer = INTER_WAVE_DELAY
			else:
				all_waves_cleared.emit()


func _start_next_wave() -> void:
	current_wave_index += 1
	if current_wave_index >= waves.size():
		all_waves_cleared.emit()
		return

	var wave_entries: Array = waves[current_wave_index]
	_pending_pairs.clear()
	_wave_active = true
	_pending_spawn_count = 0
	for entry: Variant in wave_entries:
		if entry is Dictionary:
			var dict: Dictionary = entry
			var scene: PackedScene = dict.get("scene") as PackedScene
			var is_bonus: bool = bool(dict.get("is_bonus", false))
			if scene != null and not is_bonus:
				_pending_spawn_count += 1

	wave_started.emit(current_wave_index)

	for entry: Variant in wave_entries:
		if entry is Dictionary:
			var dict: Dictionary = entry
			var scene: PackedScene = dict.get("scene") as PackedScene
			var pos: Vector2 = dict.get("pos", Vector2(240.0, 120.0))
			if scene != null:
				_spawn_with_telegraph(scene, pos, dict)


func _spawn_with_telegraph(scene: PackedScene, pos: Vector2, cfg: Dictionary = {}) -> void:
	var is_bonus: bool = bool(cfg.get("is_bonus", false))
	var safe_pos: Vector2 = _find_safe_spawn_pos(pos)
	var marker := _create_telegraph_marker(safe_pos, is_bonus)
	_spawn_parent.add_child(marker)
	_pending_telegraphs.append(marker)

	var tween: Tween = marker.create_tween()
	tween.set_parallel(true)
	tween.tween_property(marker, "scale", Vector2(0.45, 0.45), TELEGRAPH_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(marker, "modulate:a", 1.0, TELEGRAPH_DURATION)
	tween.chain().tween_callback(func() -> void:
		_pending_telegraphs.erase(marker)
		if is_instance_valid(marker):
			marker.queue_free()
		if not is_bonus:
			_pending_spawn_count = maxi(0, _pending_spawn_count - 1)
		if _wave_active:
			_instantiate_enemy(scene, safe_pos, cfg)
	)


func _find_safe_spawn_pos(desired_pos: Vector2) -> Vector2:
	var min_bound: Vector2 = _current_room_origin + Vector2(36.0 + _arena_inset, 44.0 + _arena_inset)
	var max_bound: Vector2 = _current_room_origin + Vector2(444.0 - _arena_inset, 240.0 - _arena_inset)
	var clamped_desired := Vector2(
		clampf(desired_pos.x, min_bound.x, max_bound.x),
		clampf(desired_pos.y, min_bound.y, max_bound.y)
	)
	var world_2d: World2D = get_world_2d()
	if world_2d == null:
		return clamped_desired
	var space_state: PhysicsDirectSpaceState2D = world_2d.direct_space_state
	if space_state == null:
		return clamped_desired

	if _is_point_clear(space_state, clamped_desired):
		return clamped_desired

	for radius: float in [14.0, 28.0, 42.0]:
		for i: int in range(8):
			var angle: float = (TAU / 8.0) * float(i)
			var candidate := Vector2(
				clampf(clamped_desired.x + cos(angle) * radius, min_bound.x, max_bound.x),
				clampf(clamped_desired.y + sin(angle) * radius, min_bound.y, max_bound.y)
			)
			if _is_point_clear(space_state, candidate):
				return candidate
	return clamped_desired


func _is_point_clear(space_state: PhysicsDirectSpaceState2D, world_pos: Vector2) -> bool:
	var params := PhysicsPointQueryParameters2D.new()
	params.collision_mask = 1
	params.collide_with_bodies = true
	params.collide_with_areas = false
	for offset: Vector2 in [Vector2.ZERO, Vector2(7.0, 0.0), Vector2(-7.0, 0.0), Vector2(0.0, 7.0), Vector2(0.0, -7.0)]:
		params.position = world_pos + offset
		if not space_state.intersect_point(params, 1).is_empty():
			return false
	return true


func _create_telegraph_marker(pos: Vector2, is_bonus: bool = false) -> Node2D:
	var marker := Node2D.new()
	marker.global_position = pos
	marker.z_index = 5
	marker.z_as_relative = false
	marker.modulate = Color(1.0, 0.85, 0.25, 0.55) if is_bonus else Color(1.0, 0.35, 0.55, 0.4)

	var ring := Line2D.new()
	ring.width = 1.5
	ring.default_color = Color(1.0, 0.9, 0.35, 0.95) if is_bonus else Color(1.0, 0.45, 0.65, 0.95)
	ring.closed = true
	var pts := PackedVector2Array()
	for i: int in range(16):
		var a: float = (TAU / 16.0) * float(i)
		pts.append(Vector2(cos(a), sin(a)) * 14.0)
	ring.points = pts
	marker.add_child(ring)
	return marker


func _instantiate_enemy(scene: PackedScene, pos: Vector2, cfg: Dictionary = {}) -> void:
	var enemy: Node2D = scene.instantiate() as Node2D
	if enemy == null:
		return
	if "room_origin" in enemy:
		enemy.set("room_origin", _current_room_origin)
	if "arena_inset" in enemy:
		enemy.set("arena_inset", _arena_inset)
	if cfg.has("enemy_phase") and "enemy_phase" in enemy:
		enemy.set("enemy_phase", cfg["enemy_phase"])
	if cfg.has("attack_variant") and "attack_variant" in enemy:
		enemy.set("attack_variant", cfg["attack_variant"])
	enemy.global_position = pos
	_spawn_parent.add_child(enemy)

	if not bool(cfg.get("is_bonus", false)):
		_active_enemies.append(enemy)

	if cfg.has("pair_id"):
		var pair_id: String = str(cfg["pair_id"])
		if _pending_pairs.has(pair_id):
			var first: Node2D = _pending_pairs[pair_id] as Node2D
			if is_instance_valid(first) and first.has_method("set_partner") and enemy.has_method("set_partner"):
				first.call("set_partner", enemy)
				enemy.call("set_partner", first)
			_pending_pairs.erase(pair_id)
		else:
			_pending_pairs[pair_id] = enemy

	if enemy is LanternTwin or enemy is GoldTanuki:
		special_enemy_spawned.emit(enemy)


func _prune_dead_enemies() -> void:
	var alive: Array[Node] = []
	for enemy: Node in _active_enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var is_boss: bool = (enemy is BaseBoss) or enemy.is_in_group("bosses")
		if not is_boss and (enemy.get("is_dying") or enemy.get("_is_dying")):
			continue
		alive.append(enemy)
	_active_enemies = alive


func clear_all() -> void:
	_wave_active = false
	_waiting_next_wave = false
	_pending_spawn_count = 0
	_pending_pairs.clear()

	for marker: Node2D in _pending_telegraphs:
		if is_instance_valid(marker):
			marker.queue_free()
	_pending_telegraphs.clear()

	for enemy: Node in _active_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_active_enemies.clear()

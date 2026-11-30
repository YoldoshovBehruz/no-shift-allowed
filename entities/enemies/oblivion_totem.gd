extends BaseEnemy
## Enemy 4: Oblivion Totem (BOTH, 10 HP, stationary). Blocks player Dash while alive and draws tether chains.

const TILESET_HOUSE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Backgrounds/Tilesets/TilesetHouse.png")

var _pulse_time: float = 0.0


func _on_enemy_ready() -> void:
	knockback_immune = true
	max_hp = 10.0
	enemy_phase = HealthComponent.EnemyPhase.BOTH
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	if sprite_texture == null and TILESET_HOUSE_TEX != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = TILESET_HOUSE_TEX
		atlas.region = Rect2(0.0, 304.0, 16.0, 48.0)
		set_sprite_sheet(atlas, 1, 1)
		if _sprite != null:
			_sprite.scale = Vector2(0.95, 0.52)
	_apply_phase_color()

	add_to_group("oblivion_totems")
	GameState.is_dash_blocked = true


func _process(delta: float) -> void:
	if _is_dying:
		return
	_pulse_time += delta
	GameState.is_dash_blocked = true
	queue_redraw()


func _on_before_death() -> void:
	remove_from_group("oblivion_totems")
	_refresh_dash_block()


func _exit_tree() -> void:
	remove_from_group("oblivion_totems")
	_refresh_dash_block()


func _refresh_dash_block() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		GameState.is_dash_blocked = false
		return
	for node: Node in tree.get_nodes_in_group("oblivion_totems"):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and node != self:
			GameState.is_dash_blocked = true
			return
	GameState.is_dash_blocked = false


func _draw() -> void:
	if _is_dying or is_dying:
		return
	var aura_radius: float = 16.0 + sin(_pulse_time * 5.0) * 4.0
	draw_arc(Vector2.ZERO, aura_radius, 0.0, TAU, 24, Color(0.75, 0.35, 1.0, 0.75), 1.5)

	var player: Node2D = get_player()
	if player != null:
		var local_player: Vector2 = to_local(player.global_position)
		var alpha: float = 0.45 + 0.3 * sin(_pulse_time * 8.0)
		draw_dashed_line(Vector2.ZERO, local_player, Color(0.85, 0.35, 1.0, alpha), 1.5, 6.0)
		draw_circle(local_player, 5.0 + sin(_pulse_time * 6.0) * 1.5, Color(0.85, 0.35, 1.0, 0.3))

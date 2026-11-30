extends Node
## Pre-allocated object pool for all player and enemy bullets (WebGL-friendly, zero runtime GC).

enum BulletType {
	PLAYER_PASTEL,
	PLAYER_DARK,
	PLAYER_DOUBLE,
	ENEMY_PASTEL,
	ENEMY_DARK,
	ENEMY_PHYSICAL,
}

const POOL_SIZE: int = 350
const BULLET_SCENE_PATH: String = "res://entities/projectiles/bullet.tscn"

var _pool: Array[Area2D] = []
var _container: Node2D = null
var _cursor: int = 0


func _ready() -> void:
	_container = Node2D.new()
	_container.name = "PoolContainer"
	_container.position = Vector2.ZERO
	_container.visible = true
	add_child(_container)

	var bullet_scene: PackedScene = load(BULLET_SCENE_PATH) as PackedScene
	if bullet_scene == null:
		push_error("BulletPool: Failed to load bullet scene at %s" % BULLET_SCENE_PATH)
		return

	_pool.resize(POOL_SIZE)
	for i: int in range(POOL_SIZE):
		var bullet: Area2D = bullet_scene.instantiate() as Area2D
		_container.add_child(bullet)
		_pool[i] = bullet


func spawn_bullet(
	pos: Vector2,
	dir: Vector2,
	speed: float,
	damage: float,
	type: BulletType,
	piercing: bool = false,
	custom_texture: Texture2D = null,
	spin_speed: float = 0.0
) -> Node2D:
	if _pool.is_empty():
		return null

	# Search from _cursor for an inactive bullet to avoid O(N) scans from index 0.
	for offset: int in range(POOL_SIZE):
		var idx: int = (_cursor + offset) % POOL_SIZE
		var bullet: Area2D = _pool[idx]
		if not bullet.get("is_active"):
			_cursor = (idx + 1) % POOL_SIZE
			bullet.global_position = pos
			bullet.call("activate", pos, dir, speed, damage, type, piercing, custom_texture, spin_speed)
			return bullet

	return null


func clear_all_enemy_bullets() -> int:
	var cleared_count: int = 0
	for bullet: Area2D in _pool:
		if bullet.get("is_active") and bullet.get("is_enemy_bullet"):
			bullet.call("deactivate")
			cleared_count += 1
	return cleared_count


func clear_all_bullets() -> int:
	var cleared_count: int = 0
	for bullet: Area2D in _pool:
		if bullet.get("is_active"):
			bullet.call("deactivate")
			cleared_count += 1
	return cleared_count

class_name HealthComponent
extends Node
## Universal HP component for enemies and bosses with phase vulnerability, CAPS disguise strip, and hit flash.

enum EnemyPhase { PASTEL, DARK, BOTH }

signal hp_changed(current_hp: float, max_hp: float)
signal damaged(amount: float, current_hp: float, max_hp: float)
signal died
signal disguise_stripped_changed(is_stripped: bool)

@export var max_hp: float = 10.0
@export var enemy_phase: EnemyPhase = EnemyPhase.PASTEL
@export var visual_node: CanvasItem
@export var base_color: Color = Color.WHITE

var current_hp: float = 10.0
var is_dead: bool = false
var disguise_stripped_timer: float = 0.0

var _flash_tween: Tween


func _ready() -> void:
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)


func _process(delta: float) -> void:
	if disguise_stripped_timer > 0.0:
		disguise_stripped_timer = maxf(0.0, disguise_stripped_timer - delta)
		if disguise_stripped_timer <= 0.0:
			disguise_stripped_changed.emit(false)


func set_max_hp(new_max_hp: float) -> void:
	max_hp = maxf(1.0, new_max_hp)
	current_hp = max_hp
	is_dead = false
	hp_changed.emit(current_hp, max_hp)


func strip_disguise(duration: float = 3.0) -> void:
	var was_stripped: bool = disguise_stripped_timer > 0.0
	disguise_stripped_timer = maxf(disguise_stripped_timer, duration)
	if not was_stripped and disguise_stripped_timer > 0.0:
		disguise_stripped_changed.emit(true)


func get_damage_multiplier(bullet_type: int) -> float:
	if disguise_stripped_timer > 0.0:
		return 1.0
	if bullet_type == BulletPool.BulletType.PLAYER_DOUBLE:
		return 1.0
	if enemy_phase == EnemyPhase.BOTH:
		return 1.0
	if enemy_phase == EnemyPhase.PASTEL:
		return 1.0 if bullet_type == BulletPool.BulletType.PLAYER_PASTEL else 0.0
	# EnemyPhase.DARK
	return 1.0 if bullet_type == BulletPool.BulletType.PLAYER_DARK else 0.0


func apply_damage(amount: float, bullet_type: int) -> float:
	if is_dead or amount <= 0.0:
		return 0.0

	var mult: float = get_damage_multiplier(bullet_type)
	if mult <= 0.0:
		AudioManager.play_sfx("immune", randf_range(1.2, 1.4), -6.0, 0.08)
		_immune_flash()
		return 0.0

	var final_damage: float = amount * mult
	current_hp = maxf(0.0, current_hp - final_damage)

	if current_hp > 0.0:
		hit_flash()
	damaged.emit(final_damage, current_hp, max_hp)
	hp_changed.emit(current_hp, max_hp)

	if current_hp <= 0.0:
		is_dead = true
		died.emit()

	return final_damage


func cancel_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null


func _immune_flash() -> void:
	if visual_node == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	visual_node.modulate = Color(0.55, 0.65, 0.75, 1.0)
	_flash_tween = visual_node.create_tween()
	_flash_tween.tween_property(visual_node, "modulate", base_color, 0.1)


func hit_flash() -> void:
	if visual_node == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	visual_node.modulate = Color(3.0, 3.0, 3.0, 1.0)
	_flash_tween = visual_node.create_tween()
	_flash_tween.tween_property(visual_node, "modulate", base_color, 0.06)

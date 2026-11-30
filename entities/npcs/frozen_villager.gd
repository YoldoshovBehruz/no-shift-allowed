extends Node2D
## Neutral alarm NPC. Not counted as a wave enemy until provoked.
## Triggers alarm if shot by player or if player approaches within 40px in DARK phase.
## Fires 8-bullet rings of the current phase every 2.5s until stunned by 3 hits.

const PROXIMITY_RADIUS: float = 40.0
const FIRE_INTERVAL: float = 2.5
const RING_COUNT: int = 8
const HITS_TO_STUN: int = 3
const BULLET_SPEED: float = 65.0

const VARIANT_SHEETS: Array[Dictionary] = [
	{"tex": preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager/SeparateAnim/Walk.png"), "h": 4, "v": 4},
	{"tex": preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Villager2/SeparateAnim/Walk.png"), "h": 4, "v": 4},
	{"tex": preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/OldMan/SeparateAnim/Walk.png"), "h": 4, "v": 4},
	{"tex": preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Woman/SeparateAnim/Walk.png"), "h": 4, "v": 4},
	{"tex": preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Child/SpriteSheet.png"), "h": 4, "v": 2},
]

enum NpcState { FROZEN, ALARMED, STUNNED }

@export var sprite_texture: Texture2D
@export_range(0, 4) var villager_variant: int = 0

var _state: NpcState = NpcState.FROZEN
var _hits_taken: int = 0
var _fire_timer: float = 0.6
var _anim_time: float = 0.0
var _flash_tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _fallback_poly: Polygon2D = $FallbackPolygon
@onready var _alert_label: Label = $AlertLabel


func _ready() -> void:
	z_index = 5
	z_as_relative = false
	add_to_group("npcs")

	if sprite_texture != null:
		_sprite.texture = sprite_texture
		_sprite.hframes = 1
		_sprite.vframes = 1
		_sprite.visible = true
		_fallback_poly.visible = false
	else:
		var idx: int = clampi(villager_variant, 0, VARIANT_SHEETS.size() - 1)
		var entry: Dictionary = VARIANT_SHEETS[idx]
		var tex: Texture2D = entry.get("tex") as Texture2D
		if tex != null:
			_sprite.texture = tex
			_sprite.hframes = int(entry.get("h", 4))
			_sprite.vframes = int(entry.get("v", 4))
			_sprite.frame_coords = Vector2i(0, 0)
			_sprite.visible = true
			_fallback_poly.visible = false
		else:
			_sprite.visible = false
			_fallback_poly.visible = true

	_update_visuals()


func _process(delta: float) -> void:
	if _state != NpcState.STUNNED and _sprite.visible and _sprite.vframes >= 2:
		_anim_time += delta
		var row: int = int(_anim_time * 3.0) % 2
		_sprite.frame_coords = Vector2i(0, row)

	if _state == NpcState.STUNNED:
		return

	if _state == NpcState.FROZEN:
		if GameState.current_phase == GameState.Phase.DARK:
			var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player != null and global_position.distance_to(player.global_position) <= PROXIMITY_RADIUS:
				_trigger_alarm()
		return

	# NpcState.ALARMED
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_INTERVAL
		_fire_phase_ring()


func take_damage(_amount: int, _bullet_type: int) -> void:
	if _state == NpcState.STUNNED:
		return

	_flash_hit()
	if _state == NpcState.FROZEN:
		_trigger_alarm()
		_hits_taken = 1
		return

	_hits_taken += 1
	if _hits_taken >= HITS_TO_STUN:
		_stun()


func _trigger_alarm() -> void:
	if _state == NpcState.ALARMED or _state == NpcState.STUNNED:
		return
	_state = NpcState.ALARMED
	_hits_taken = 0
	_fire_timer = 0.5
	add_to_group("enemies")
	_update_visuals()


func _stun() -> void:
	_state = NpcState.STUNNED
	remove_from_group("enemies")
	_update_visuals()


func _fire_phase_ring() -> void:
	var b_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_PASTEL
		if GameState.current_phase == GameState.Phase.PASTEL
		else BulletPool.BulletType.ENEMY_DARK
	)
	for i: int in range(RING_COUNT):
		var angle: float = (TAU / float(RING_COUNT)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			BULLET_SPEED,
			1,
			b_type,
			false
		)


func _update_visuals() -> void:
	var visual: CanvasItem = _sprite if _sprite.visible else _fallback_poly
	match _state:
		NpcState.FROZEN:
			_alert_label.visible = false
			visual.modulate = Color(0.9, 0.95, 1.0, 1.0)
		NpcState.ALARMED:
			_alert_label.visible = true
			_alert_label.text = "!"
			_alert_label.modulate = Color(1.0, 0.25, 0.25, 1.0)
			visual.modulate = Color(1.0, 0.55, 0.55, 1.0)
		NpcState.STUNNED:
			_alert_label.visible = true
			_alert_label.text = "x_x"
			_alert_label.modulate = Color(0.6, 0.6, 0.65, 0.85)
			visual.modulate = Color(0.45, 0.45, 0.5, 0.75)


func _flash_hit() -> void:
	var visual: CanvasItem = _sprite if _sprite.visible else _fallback_poly
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	visual.modulate = Color(2.2, 2.2, 2.2, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_callback(_update_visuals).set_delay(0.1)

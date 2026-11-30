extends Node
## Global audio manager: dual-layer phase crossfade BGM (PASTEL <-> DARK),
## real-time SHIFT charge hum, boss/menu/victory tracks, and 8-voice SFX pool.

const MUSIC_BASE_DB: float = -12.0
const SFX_BASE_DB: float = -6.0
const SFX_POOL_SIZE: int = 8

const MENU_TRACK: AudioStream = preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/1 - Adventure Begin.ogg")

const ACT_PASTEL_TRACKS: Array[AudioStream] = [
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/23 - Road.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/33 - Calm Village.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/12 - Temple.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/13 - Mystical.ogg"),
]

const ACT_DARK_TRACKS: Array[AudioStream] = [
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/37 - Dark Forest.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/26 - Lost Village.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/40 - Crypt.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/10 - Dark Castle.ogg"),
]

const BOSS_TRACKS: Array[AudioStream] = [
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/28 - Tension.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/17 - Fight.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/34  - Fight.ogg"),
	preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/24 - Final Area.ogg"),
]

const CUTSCENE_TRACKS: Dictionary = {
	"intro_peaceful": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/33 - Calm Village.ogg"),
	"intro_ominous": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/14 - Curse.ogg"),
	"act0_to_1_awakening": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/13 - Mystical.ogg"),
	"act0_to_1_rooftops": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/17 - Fight.ogg"),
	"act1_to_2_village": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/33 - Calm Village.ogg"),
	"act1_to_2_catacombs": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/40 - Crypt.ogg"),
	"act2_to_3_sanctum": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/13 - Mystical.ogg"),
	"act2_to_3_awakening": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/24 - Final Area.ogg"),
	"ending_choice": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/13 - Mystical.ogg"),
	"ending_sunset": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/1 - Adventure Begin.ogg"),
	"ending_stasis": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Musics/14 - Curse.ogg"),
}

const CHARGE_HUM: AudioStream = preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Strange.wav")

const SFX: Dictionary = {
	"phase_switch": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Magic3.wav"),
	"shot_pastel": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Magic1.wav"),
	"shot_dark": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Slash.wav"),
	"shot_double": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Launch.wav"),
	"absorb": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Bonus/Coin.wav"),
	"dash": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Whoosh.wav"),
	"player_hit": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Hit & Impact/Hit1.wav"),
	"player_thud": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Hit & Impact/Impact.wav"),
	"immune": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Sword2.wav"),
	"enemy_death": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Hit & Impact/Impact4.wav"),
	"boss_death": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Elemental/Explosion.wav"),
	"caps_burst": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Elemental/Explosion2.wav"),
	"ui_open": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Menu/Accept.wav"),
	"ui_click": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Menu/Accept.wav"),
	"ui_hover": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Menu/Move1.wav"),
	"crate_tick": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Menu/Move1.wav"),
	"jingle_room_clear": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Success2.wav"),
	"jingle_victory": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Success1.wav"),
	"jingle_levelup": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/LevelUp1.wav"),
	"seeker_aggro": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Spirit.wav"),
	"lantern_dormant": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Magic2.wav"),
	"lantern_revive": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Heal2.wav"),
	"tanuki_vanish": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Magic4.wav"),
	"tanuki_loot": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Bonus/Bonus.wav"),
	"melee_windup": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Whoosh2.wav"),
	"melee_slash": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Slash2.wav"),
	"weapon_throw": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Launch.wav"),
	"heavy_throw": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Slash4.wav"),
	"weapon_pickup": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Secret2.wav"),
	"shift_unlock": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/LevelUp2.wav"),
	"gate_open": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Secret1.wav"),
	"crate_explosion": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Elemental/Explosion3.wav"),
	"secret_stele": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Secret1.wav"),
	"game_over": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/GameOver.wav"),
	"ritual_drone": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Strange.wav"),
	"ritual_shatter": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Elemental/Explosion.wav"),
	"mill_clang": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Whoosh & Slash/Sword2.wav"),
	"smoke_poof": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Magic & Skill/Magic4.wav"),
	"spark_chime": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Jingles/Secret2.wav"),
	"cultist_step": preload("res://assets/Ninja Adventure - Asset Pack/Audio/Sounds/Hit & Impact/Impact.wav"),
}

var bgm_pastel: AudioStreamPlayer
var bgm_dark: AudioStreamPlayer
var _charge_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []

var _current_music_key: String = ""
var _layered: bool = false
var _gameplay_active: bool = false
var _mix: float = 0.0
var _music_master: float = 1.0
var _charge_duck_db: float = 0.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var _was_charging: bool = false
var _last_hp: int = 5
var _next_sfx_idx: int = 0

var _mix_tween: Tween
var _master_tween: Tween
var _last_play_msec: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	bgm_pastel = AudioStreamPlayer.new()
	bgm_pastel.name = "BgmPastel"
	bgm_pastel.bus = &"Master"
	add_child(bgm_pastel)

	bgm_dark = AudioStreamPlayer.new()
	bgm_dark.name = "BgmDark"
	bgm_dark.bus = &"Master"
	add_child(bgm_dark)

	_charge_player = AudioStreamPlayer.new()
	_charge_player.name = "ShiftChargeHum"
	_charge_player.bus = &"Master"
	_charge_player.stream = CHARGE_HUM
	add_child(_charge_player)

	for i: int in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.bus = &"Master"
		add_child(player)
		_sfx_pool.append(player)

	_enable_ogg_loop(MENU_TRACK)
	for stream: AudioStream in ACT_PASTEL_TRACKS:
		_enable_ogg_loop(stream)
	for stream: AudioStream in ACT_DARK_TRACKS:
		_enable_ogg_loop(stream)
	for stream: AudioStream in BOSS_TRACKS:
		_enable_ogg_loop(stream)
	for stream: AudioStream in CUTSCENE_TRACKS.values():
		_enable_ogg_loop(stream)

	_last_hp = GameState.hp
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.hp_changed.connect(_on_hp_changed)


func _enable_ogg_loop(stream: AudioStream) -> void:
	var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true


func _process(_delta: float) -> void:
	var paused: bool = get_tree().paused
	var charging: bool = (
		_gameplay_active
		and not paused
		and GameState.has_shift_ability
		and Input.is_action_pressed("phase_shift")
		and GameState.shift_charge > 0.0
	)
	var p: float = clampf(
		GameState.shift_charge / maxf(0.01, GameState.shift_hold_duration),
		0.0,
		1.0
	)

	if charging:
		_was_charging = true
		_charge_duck_db = lerpf(0.0, -3.0, p)
		if not _charge_player.playing:
			_charge_player.play()
		_charge_player.volume_db = lerpf(-24.0, -8.0, p) + linear_to_db(maxf(sfx_volume, 0.0001))
		_charge_player.pitch_scale = lerpf(0.8, 1.35, p)
	else:
		_was_charging = false
		_charge_duck_db = 0.0
		if _charge_player.playing:
			_charge_player.stop()

	_apply_volumes()


func play_menu_music() -> void:
	_gameplay_active = false
	_layered = false
	_was_charging = false
	_charge_duck_db = 0.0
	if _charge_player.playing:
		_charge_player.stop()
	if _current_music_key == "menu" and bgm_pastel.playing:
		restore_music_master(0.35)
		return
	_current_music_key = "menu"
	_start_tracks(MENU_TRACK, null)


func play_act_music(act_idx: int) -> void:
	var idx: int = clampi(act_idx, 0, ACT_PASTEL_TRACKS.size() - 1)
	var key: String = "act_%d" % idx
	_gameplay_active = true
	_layered = true
	if _current_music_key == key and bgm_pastel.playing:
		restore_music_master(0.35)
		return
	_current_music_key = key
	_start_tracks(ACT_PASTEL_TRACKS[idx], ACT_DARK_TRACKS[idx])


func play_boss_music(act_idx: int) -> void:
	var idx: int = clampi(act_idx, 0, BOSS_TRACKS.size() - 1)
	var key: String = "boss_%d" % idx
	_gameplay_active = true
	_layered = false
	if _current_music_key == key and bgm_pastel.playing:
		restore_music_master(0.35)
		return
	_current_music_key = key
	_start_tracks(BOSS_TRACKS[idx], null)


func play_cutscene_music(track_key: String, fade: float = 0.6) -> void:
	_gameplay_active = false
	_layered = false
	_was_charging = false
	_charge_duck_db = 0.0
	if _charge_player.playing:
		_charge_player.stop()
	var stream: AudioStream = CUTSCENE_TRACKS.get(track_key) as AudioStream
	if stream == null:
		push_warning("AudioManager: unknown cutscene music key '%s'" % track_key)
		return
	var key: String = "cutscene_" + track_key
	if _current_music_key == key and bgm_pastel.playing:
		restore_music_master(fade)
		return
	_current_music_key = key
	_start_tracks(stream, null, fade)


func stop_music(fade: float = 0.6) -> void:
	_current_music_key = ""
	if _master_tween != null and _master_tween.is_valid():
		_master_tween.kill()
	if fade <= 0.0:
		_music_master = 0.0
		bgm_pastel.stop()
		bgm_dark.stop()
		return
	_master_tween = create_tween()
	_master_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_master_tween.tween_property(self, "_music_master", 0.0, fade)
	_master_tween.tween_callback(func() -> void:
		bgm_pastel.stop()
		bgm_dark.stop()
	)


func play_boss_victory() -> void:
	stop_music(0.5)
	play_sfx("jingle_victory")


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	if _charge_player != null and _charge_player.playing:
		_charge_player.volume_db = -16.0 + linear_to_db(maxf(sfx_volume, 0.0001))


func duck_music_for_death(duration: float = 0.5) -> void:
	if _master_tween != null and _master_tween.is_valid():
		_master_tween.kill()
	_master_tween = create_tween()
	_master_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_master_tween.tween_property(self, "_music_master", 0.12, duration)


func restore_music_master(fade: float = 0.35) -> void:
	if _master_tween != null and _master_tween.is_valid():
		_master_tween.kill()
	if fade <= 0.0:
		_music_master = 1.0
		_apply_volumes()
		return
	_master_tween = create_tween()
	_master_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_master_tween.tween_property(self, "_music_master", 1.0, fade)


func play_sfx(
	key: String,
	pitch: float = 1.0,
	volume_offset_db: float = 0.0,
	min_interval: float = 0.0
) -> void:
	if sfx_volume <= 0.001:
		return
	var stream: AudioStream = SFX.get(key) as AudioStream
	if stream == null:
		push_warning("AudioManager: unknown SFX key '%s'" % key)
		return

	if min_interval > 0.0:
		var now_msec: int = Time.get_ticks_msec()
		var last_msec: int = int(_last_play_msec.get(key, -1000000))
		if float(now_msec - last_msec) < min_interval * 1000.0:
			return
		_last_play_msec[key] = now_msec

	if _sfx_pool.is_empty():
		return

	var chosen_idx: int = _next_sfx_idx
	for offset: int in range(_sfx_pool.size()):
		var candidate_idx: int = (_next_sfx_idx + offset) % _sfx_pool.size()
		if not _sfx_pool[candidate_idx].playing:
			chosen_idx = candidate_idx
			break

	var player: AudioStreamPlayer = _sfx_pool[chosen_idx]
	_next_sfx_idx = (chosen_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = SFX_BASE_DB + volume_offset_db + linear_to_db(maxf(sfx_volume, 0.0001))
	player.play()


func _start_tracks(track_a: AudioStream, track_b: AudioStream, fade: float = 0.6) -> void:
	if _mix_tween != null and _mix_tween.is_valid():
		_mix_tween.kill()
	if _master_tween != null and _master_tween.is_valid():
		_master_tween.kill()

	bgm_pastel.stream = track_a
	bgm_dark.stream = track_b
	_mix = 1.0 if GameState.current_phase == GameState.Phase.DARK else 0.0
	_music_master = 1.0 if fade <= 0.0 else 0.0
	_apply_volumes()

	if track_a != null:
		bgm_pastel.play(0.0)
	else:
		bgm_pastel.stop()

	if track_b != null:
		bgm_dark.play(0.0)
	else:
		bgm_dark.stop()

	if fade > 0.0:
		_master_tween = create_tween()
		_master_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_master_tween.tween_property(self, "_music_master", 1.0, fade)


func _apply_volumes() -> void:
	var amp_p: float = cos(_mix * PI * 0.5) if _layered else 1.0
	var amp_d: float = sin(_mix * PI * 0.5) if _layered else 0.0
	var vol_scale: float = _music_master * music_volume
	bgm_pastel.volume_db = linear_to_db(maxf(amp_p * vol_scale, 0.0001)) + MUSIC_BASE_DB + _charge_duck_db
	bgm_dark.volume_db = linear_to_db(maxf(amp_d * vol_scale, 0.0001)) + MUSIC_BASE_DB + _charge_duck_db


func _tween_mix_to(target: float, duration: float) -> void:
	if _mix_tween != null and _mix_tween.is_valid():
		_mix_tween.kill()
	_mix_tween = create_tween()
	_mix_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_mix_tween.tween_property(self, "_mix", target, duration)


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	_was_charging = false
	_charge_duck_db = 0.0
	var target: float = 1.0 if new_phase == GameState.Phase.DARK else 0.0
	_tween_mix_to(target, 0.25)
	if _gameplay_active and not GameState.is_resetting:
		play_sfx("phase_switch", 1.0, 2.0)


func _on_hp_changed(new_hp: int, _max_hp: int) -> void:
	if new_hp < _last_hp and _gameplay_active and not GameState.is_resetting:
		play_sfx("player_hit")
		play_sfx("player_thud", 0.7, -2.0)
	_last_hp = new_hp


func _exit_tree() -> void:
	if _mix_tween != null and _mix_tween.is_valid():
		_mix_tween.kill()
	if _master_tween != null and _master_tween.is_valid():
		_master_tween.kill()
	if is_instance_valid(bgm_pastel):
		bgm_pastel.stop()
		bgm_pastel.stream = null
	if is_instance_valid(bgm_dark):
		bgm_dark.stop()
		bgm_dark.stream = null
	if is_instance_valid(_charge_player):
		_charge_player.stop()
		_charge_player.stream = null
	for player: AudioStreamPlayer in _sfx_pool:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

extends Node
## Global game state: permanent phase with hold-to-switch, health, CAPS charge, Shift Shard upgrades, boss HUD signals, and text censorship.

enum Phase { PASTEL, DARK }

signal phase_changed(new_phase: Phase)
signal shift_charge_changed(charge: float, max_charge: float)
signal hp_changed(new_hp: int, max_hp: int)
signal caps_changed(value: float)
signal boss_started(boss_name: String, max_hp: float)
signal boss_hp_updated(current_hp: float, max_hp: float)
signal boss_ended
signal upgrades_changed
signal weapon_acquired
signal shift_ability_unlocked
signal camera_trauma_requested(amount: float)
signal player_damage_flash_requested(intensity: float)
signal language_changed(lang: String)

const BASE_SHIFT_HOLD_DURATION: float = 3.0
const MIN_SHIFT_HOLD_DURATION: float = 1.2
const SHIFT_DECAY_RATE: float = 4.0
const CAPS_MAX: float = 100.0
const BASE_MAX_HP: int = 5
const BASE_PERFECT_SHIFT_WINDOW: float = 0.25
const MIN_DASH_COOLDOWN_MULTIPLIER: float = 0.4375
const MAX_MOVE_SPEED_MULTIPLIER: float = 1.65
const MAX_DAMAGE_MULTIPLIER: float = 3.0
const MAX_FIRE_RATE_MULTIPLIER: float = 2.2
const MAX_ABSORB_RADIUS_MULTIPLIER: float = 2.6
const MAX_CAPS_GAIN_MULTIPLIER: float = 3.0
const MAX_DOUBLE_SHOT_COUNT: int = 4
const MAX_HP_CAP: int = 10

const UPGRADE_POOL: Array[Dictionary] = [
	{
		"id": "tuning_fork",
		"title_key": "upg_tuning_fork_title",
		"desc_key": "upg_tuning_fork_desc",
	},
	{
		"id": "quick_shift",
		"title_key": "upg_quick_shift_title",
		"desc_key": "upg_quick_shift_desc",
	},
	{
		"id": "register_magnet",
		"title_key": "upg_register_magnet_title",
		"desc_key": "upg_register_magnet_desc",
	},
	{
		"id": "double_impulse",
		"title_key": "upg_double_impulse_title",
		"desc_key": "upg_double_impulse_desc",
	},
	{
		"id": "backup_core",
		"title_key": "upg_backup_core_title",
		"desc_key": "upg_backup_core_desc",
	},
	{
		"id": "phase_dash",
		"title_key": "upg_phase_dash_title",
		"desc_key": "upg_phase_dash_desc",
	},
]

const LOCALES: Dictionary = {
	"en": {
		"menu_title_locked": "NO SHIFT ALLOWED",
		"menu_title_unlocked": "SHIFT ALLOWED",
		"menu_play": "PLAY",
		"menu_settings": "SETTINGS",
		"menu_back": "BACK",
		"menu_quit": "QUIT",
		"menu_controls": "WASD Move | SPACE Dash | LMB/K Fire | RMB/L Burst | SHIFT 3s",
		"settings_title": "SETTINGS",
		"lang_button": "LANGUAGE: EN",
		"pause_title": "PAUSED",
		"pause_music": "MUSIC",
		"pause_sfx": "SFX",
		"pause_resume": "RESUME",
		"pause_restart_act": "RESTART ACT",
		"pause_main_menu": "MAIN MENU",
		"gameover_title": "SILENCED",
		"gameover_subtitle": "%s — protocol of silence executed",
		"gameover_rooms": "Rooms cleared: %d",
		"gameover_enemies": "Enemies defeated: %d",
		"gameover_shifts": "SHIFT transitions: %d",
		"gameover_retry": "RETRY ACT",
		"gameover_new_run": "NEW RUN",
		"gameover_menu": "MAIN MENU",
		"victory_title": "PRIMORDIAL SPIRIT SHIFT DEFEATED",
		"victory_sub": "Wind and time return to the valley.",
		"victory_unlock_btn": "UNLOCK SHIFT & MAIN MENU",
		"hud_phase_pastel": "[ PASTEL ]",
		"hud_phase_dark": "[ DARK ]",
		"hud_phase_sealed": "[ SEALED ]",
		"hud_caps_ready": "CAPS READY!",
		"hud_caps_pct": "CAPS: %d%%",
		"hud_shift_hint": "SHIFT %.1fs",
		"hud_dash_hint": "dash",
		"hud_fire_hint": "fire",
		"hud_burst_hint": "burst",
		"act_room_format": "ACT %d — ROOM %d/%d: %s",
		"act_0_name": "OUTSKIRTS OF THE FROZEN VALLEY",
		"act_1_name": "VILLAGE OF STILL WIND",
		"act_2_name": "CATACOMBS OF FORGOTTEN NAMES",
		"act_3_name": "SANCTUM OF THE ERASED WORD",
		"act0_exit_label": "-> ACT 1",
		"weapon_pickup_hint": "[TUNING FORK]",
		"boss_outpost_captain": "Outpost Captain",
		"boss_mayor": "Idol of Silence",
		"boss_censor": "Eye of Stasis",
		"boss_architect": "Primordial Spirit SHIFT",
		"boss_forced_shift_warn": "FORCED SHIFT!",
		"upgrade_header": "SEALS OF CHANGE — CHOOSE A GIFT",
		"upgrade_hint": "Click a card or press 1 / 2 / 3",
		"upg_tuning_fork_title": "Shift Blade",
		"upg_tuning_fork_desc": "+25% DMG\n+15% fire rate",
		"upg_quick_shift_title": "Quick Shift",
		"upg_quick_shift_desc": "-0.5s SHIFT hold\nFaster phase",
		"upg_register_magnet_title": "Spirit Call",
		"upg_register_magnet_desc": "+45% absorb\n+50% CAPS gain",
		"upg_double_impulse_title": "Twin Spark",
		"upg_double_impulse_desc": "Wider Perfect SHIFT\n+1 burst shot",
		"upg_double_impulse_desc_stack": "+1 burst shot (%d)\nPerfect SHIFT 0.45s",
		"upg_backup_core_title": "Vessel of Life",
		"upg_backup_core_desc": "+1 Max HP\nHeal 2 HP",
		"upg_phase_dash_title": "Shadow Step",
		"upg_phase_dash_desc": "-30% dash CD\n+15% speed",
		"upg_emergency_heal_title": "Restoration",
		"upg_emergency_heal_desc": "Heal +3 HP\n+50% CAPS gain",
		"tut_continue": "PRESS [SPACE] OR [ENTER] TO CONTINUE",
		"tut_move_title": "MOVEMENT & DASH",
		"tut_move_caption": "[WASD] Move | [SPACE] Dash (i-frames)\nDodge blades & shurikens with [SPACE]",
		"tut_shoot_title": "TUNING FORK ACQUIRED",
		"tut_shoot_caption": "[K] (Auto-Aim) or [LMB] — Fire",
		"tut_shift_title": "SHIFT AWAKENED: PHASE SWITCH",
		"tut_shift_caption": "Hold SHIFT 3s: Gardener <-> Ninja\nAbsorb same-color orbs (dodge physical blades)",
		"tut_caps_title": "REGISTER SURGE: CAPS BURST",
		"tut_caps_caption": "[L] or [RMB] at 100% CAPS — Clear bullets & +1 HP",
		"tut_default_title": "TUTORIAL",
		"tut_auto": "Auto",
		"tut_or": "or",
		"tut_lmb": "LMB",
		"tut_rmb": "RMB",
		"tut_phase_pastel": "PASTEL (BLUE)",
		"tut_phase_dark": "DARK (RED)",
		"tut_hold_zero": "Hold: 0.0s",
		"tut_hold_progress": "Hold: %.1fs / 3.0s",
		"tut_phase_switched": "PHASE SWITCH!",
		"tut_immunity_title": "MATCH PHASE TO DEAL DAMAGE",
		"tut_immunity_caption": "Blue enemies = [PASTEL]  |  Red enemies = [DARK]\nWrong color deals 0 DMG — hold SHIFT to switch!",
		"tut_immune_zero": "0 / IMMUNE",
		"tut_immunity_wrong": "WRONG PHASE = 0",
		"tut_immunity_switch": "HOLD SHIFT...",
		"tut_immunity_match": "MATCH = HIT!",
		"tut_special_title": "SPECIAL FOES & BOSSES",
		"tut_special_twins": "Lantern Twins: Kill one -> Shift & finish its twin before it revives!",
		"tut_special_tanuki": "Gold Tanuki: Flees fast! Defeat it before it escapes for bonus loot.",
		"tut_special_bosses": "Bosses: Watch their aura color! When a boss shifts, match its phase.",
		"hint_immune_shift": "IMMUNE! HOLD SHIFT",
		"stele_act1_1_pastel": "Decree #1: Everyone must smile. The ban keeps peace.",
		"stele_act1_1_dark": "The Idol hides a no-dash totem. Break it in DARK!",
		"stele_act1_2_pastel": "Decree #4: There was no past. Sakura blooms on cue.",
		"stele_act1_2_dark": "In Phase 2 the Idol speeds up. Blast crates & CAPS!",
		"stele_act2_1_pastel": "Archive #7: Banned names are erased. Keep in step.",
		"stele_act2_1_dark": "Sniper pierces through. At 50% HP its phase flips!",
		"stele_act2_2_pastel": "Archive #12: Reading without clearance is forbidden.",
		"stele_act2_2_dark": "Sidestep the Eye's warp and break shields with CAPS!",
		"stele_act3_1_pastel": "Core Dogma: One rhythm. One form. No exceptions.",
		"stele_act3_1_dark": "Every 9.5s the Spirit flips your SHIFT & fires a fan!",
		"stele_act3_2_pastel": "Core Protocol: Any doubt is treated as an error.",
		"stele_act3_2_dark": "Save CAPS for Final Fury — strip the statues' shields!",
		"cutscene_skip": "SPACE / ESC — SKIP",
		"ending_skip_to_choice": "[SPACE] TO CHOICE",
		"ending_left_title": "RESTORE SHIFT",
		"ending_left_sub": "Living sunset",
		"ending_right_title": "KEEP [ ]",
		"ending_right_sub": "Eternal noon",
		"ending_choice_hint": "LMB / SPACE — CHOOSE ENDING",
		"ending_a_title": "SHIFT ALLOWED",
		"ending_a_subtitle": "ENDING I: FIRST SUNSET — TIME FLOWS AGAIN",
		"ending_b_title": "HAVE A NICE YESTERDAY",
		"ending_b_subtitle": "ENDING II: NEW KEEPER — NO [ ] ALLOWED",
		"ending_return_menu": "MAIN MENU",
		"loading_status": "SHIFTING...",
		"load_loc_intro": "THE FROZEN VALLEY",
		"load_loc_act0": "ACT 0 — OUTSKIRTS OF THE FROZEN VALLEY",
		"load_loc_act1": "ACT 1 — VILLAGE OF STILL WIND",
		"load_loc_act2": "ACT 2 — CATACOMBS OF FORGOTTEN NAMES",
		"load_loc_act3": "ACT 3 — SANCTUM OF THE ERASED WORD",
		"load_loc_ending": "THE SANCTUARY OF CHOICE",
		"load_loc_menu": "MAIN MENU",
		"load_tip_1": "Blue foes take damage in [PASTEL]. Red foes — in [DARK].",
		"load_tip_2": "Absorb bullets of your current color to charge CAPS BURST!",
		"load_tip_3": "Physical shurikens & blades hurt in any phase — dash with [SPACE]!",
		"load_tip_4": "Hold SHIFT for 3s to switch phase and unlock your other weapon.",
		"load_tip_5": "Lantern Twins revive each other — switch phase fast to finish both!",
		"load_tip_6": "Shoot immediately after SHIFT for a piercing Double Shot!",
		"load_tip_7": "Read Memory Steles in [DARK] phase to uncover hidden boss secrets.",
	},
	"ru": {
		"menu_title_locked": "NO SHIFT ALLOWED",
		"menu_title_unlocked": "SHIFT ALLOWED",
		"menu_play": "ИГРАТЬ",
		"menu_settings": "НАСТРОЙКИ",
		"menu_back": "НАЗАД",
		"menu_quit": "ВЫХОД",
		"menu_controls": "WASD Ход | SPACE Рывок | K/ЛКМ Огонь | L/ПКМ Ульта | SHIFT 3с",
		"settings_title": "НАСТРОЙКИ",
		"lang_button": "ЯЗЫК: RU",
		"pause_title": "ПАУЗА",
		"pause_music": "МУЗЫКА",
		"pause_sfx": "ЗВУКИ",
		"pause_resume": "ПРОДОЛЖИТЬ",
		"pause_restart_act": "ПОВТОРИТЬ АКТ",
		"pause_main_menu": "ГЛАВНОЕ МЕНЮ",
		"gameover_title": "ЗАМОЛК",
		"gameover_subtitle": "%s — протокол молчания исполнен",
		"gameover_rooms": "Комнат пройдено: %d",
		"gameover_enemies": "Врагов повержено: %d",
		"gameover_shifts": "Сдвигов SHIFT: %d",
		"gameover_retry": "ПОВТОРИТЬ АКТ",
		"gameover_new_run": "НОВАЯ ИГРА",
		"gameover_menu": "ГЛАВНОЕ МЕНЮ",
		"victory_title": "ПЕРВОРОДНЫЙ ДУХ SHIFT ПОВЕРЖЕН",
		"victory_sub": "Ветер и время возвращаются в долину.",
		"victory_unlock_btn": "РАЗБЛОКИРОВАТЬ SHIFT И В МЕНЮ",
		"hud_phase_pastel": "[ ПАСТЕЛЬ ]",
		"hud_phase_dark": "[ ТЬМА ]",
		"hud_phase_sealed": "[ ЗАПЕЧАТАНО ]",
		"hud_caps_ready": "CAPS ГОТОВ!",
		"hud_caps_pct": "CAPS: %d%%",
		"hud_shift_hint": "SHIFT %.1fс",
		"hud_dash_hint": "рывок",
		"hud_fire_hint": "огонь",
		"hud_burst_hint": "ульта",
		"act_room_format": "АКТ %d — КОМНАТА %d/%d: %s",
		"act_0_name": "ОКРАИНА ЗАСТЫВШЕЙ ДОЛИНЫ",
		"act_1_name": "ДЕРЕВНЯ ЗАСТЫВШЕГО ВЕТРА",
		"act_2_name": "КАТАКОМБЫ ЗАБЫТЫХ ИМЁН",
		"act_3_name": "СВЯТИЛИЩЕ ВЫРЕЗАННОГО СЛОВА",
		"act0_exit_label": "-> АКТ 1",
		"weapon_pickup_hint": "[ КАМЕРТОН ]",
		"boss_outpost_captain": "Капитан Заставы",
		"boss_mayor": "Идол Безмолвия",
		"boss_censor": "Око Статики",
		"boss_architect": "Первородный Дух SHIFT",
		"boss_forced_shift_warn": "СБОЙ SHIFT!",
		"upgrade_header": "ПЕЧАТИ ПЕРЕМЕН — ВЫБЕРИТЕ ДАР",
		"upgrade_hint": "Кликните по карточке или нажмите 1 / 2 / 3",
		"upg_tuning_fork_title": "Клинок Сдвига",
		"upg_tuning_fork_desc": "+25% урон\n+15% темп огня",
		"upg_quick_shift_title": "Быстрый Переход",
		"upg_quick_shift_desc": "-0.5с удерж. SHIFT\nБыстрая фаза",
		"upg_register_magnet_title": "Зов Духов",
		"upg_register_magnet_desc": "+45% поглощение\n+50% заряд CAPS",
		"upg_double_impulse_title": "Двойная Искра",
		"upg_double_impulse_desc": "Шире Perfect SHIFT\n+1 двойной выстрел",
		"upg_double_impulse_desc_stack": "+1 выстрел (%d шт.)\nPerfect SHIFT 0.45с",
		"upg_backup_core_title": "Сосуд Жизни",
		"upg_backup_core_desc": "+1 макс. HP\nЛечит +2 HP",
		"upg_phase_dash_title": "Шаг Тени",
		"upg_phase_dash_desc": "-30% откат рывка\n+15% скорость",
		"upg_emergency_heal_title": "Исцеление",
		"upg_emergency_heal_desc": "Лечит +3 HP\n+50% заряд CAPS",
		"tut_continue": "НАЖМИТЕ [ПРОБЕЛ] ИЛИ [ENTER], ЧТОБЫ ПРОДОЛЖИТЬ",
		"tut_move_title": "УПРАВЛЕНИЕ И РЫВОК",
		"tut_move_caption": "[WASD] Движение | [SPACE] Рывок (неуязвимость)\nОт клинков и сюрикенов уходи через [SPACE]",
		"tut_shoot_title": "КАМЕРТОН СДВИГА НАЙДЕН",
		"tut_shoot_caption": "[K] (автоприцел) или [ЛКМ] — Огонь",
		"tut_shift_title": "ПРОБУЖДЕНИЕ SHIFT: СМЕНА ФАЗ",
		"tut_shift_caption": "Удерживай SHIFT 3с: Садовник <-> Ниндзя\nПоглощай пули своего цвета (от клинков уходи рывком)",
		"tut_caps_title": "ВЫБРОС РЕГИСТРА: CAPS BURST",
		"tut_caps_caption": "[L] или [ПКМ] при 100% CAPS — Очистка пуль и +1 HP",
		"tut_default_title": "ОБУЧЕНИЕ",
		"tut_auto": "Авто",
		"tut_or": "или",
		"tut_lmb": "ЛКМ",
		"tut_rmb": "ПКМ",
		"tut_phase_pastel": "ПАСТЕЛЬ (СИНИЕ)",
		"tut_phase_dark": "ТЬМА (КРАСНЫЕ)",
		"tut_hold_zero": "Удержание: 0.0с",
		"tut_hold_progress": "Зажато: %.1fс / 3.0с",
		"tut_phase_switched": "СМЕНА ФАЗЫ!",
		"tut_immunity_title": "БЕЙ ВРАГОВ ИХ ЦВЕТОМ ФАЗЫ",
		"tut_immunity_caption": "Синие враги = [ПАСТЕЛЬ]  |  Красные = [ТЬМА]\nЧужой цвет даёт 0 урона — жми SHIFT!",
		"tut_immune_zero": "0 / ЩИТ",
		"tut_immunity_wrong": "ЧУЖАЯ ФАЗА = 0",
		"tut_immunity_switch": "ЖМИ SHIFT...",
		"tut_immunity_match": "СОВПАЛО = УРОН!",
		"tut_special_title": "ОСОБЫЕ ВРАГИ И БОССЫ",
		"tut_special_twins": "Фонари-близнецы: Убей одного -> смени фазу и добей второго!",
		"tut_special_tanuki": "Золотой Тануки: Убегает! Успей убить ради бонусной награды.",
		"tut_special_bosses": "Боссы: Следи за цветом ауры! Босс сменил фазу — смени и ты.",
		"hint_immune_shift": "ЩИТ! ЖМИ SHIFT",
		"stele_act1_1_pastel": "Указ №1: Все обязаны улыбаться. Запрет хранит покой.",
		"stele_act1_1_dark": "Идол прячет тотем без рывка. Сбей пилон в тёмном такте!",
		"stele_act1_2_pastel": "Указ №4: Прошлого не было. Сакура цветёт по плану.",
		"stele_act1_2_dark": "Во 2-й фазе Идол быстрее. Взрывай ящики и бей CAPS!",
		"stele_act2_1_pastel": "Архив №7: Запретные имена стёрты. Соблюдайте шаг.",
		"stele_act2_1_dark": "Снайпер бьёт насквозь, а на 50% HP фаза сменится!",
		"stele_act2_2_pastel": "Архив №12: Чтение без допуска строго запрещено.",
		"stele_act2_2_dark": "Уходи вбок при телепорте Ока Статики и сбивай щит ультой!",
		"stele_act3_1_pastel": "Догма Ядра: Один ритм. Одна форма. Без исключений.",
		"stele_act3_1_dark": "Раз в 9.5с Дух меняет твой SHIFT и бьёт веером!",
		"stele_act3_2_pastel": "Протокол Ядра: Любое сомнение считается ошибкой.",
		"stele_act3_2_dark": "Храни CAPS к финальной ярости — сними щит со статуй!",
		"cutscene_skip": "ПРОБЕЛ / ESC — ПРОПУСТИТЬ",
		"ending_skip_to_choice": "[ПРОБЕЛ] К ВЫБОРУ",
		"ending_left_title": "ВЕРНУТЬ SHIFT",
		"ending_left_sub": "Живой закат",
		"ending_right_title": "ОСТАВИТЬ [ ]",
		"ending_right_sub": "Вечный полдень",
		"ending_choice_hint": "ЛКМ / ПРОБЕЛ — ВЫБРАТЬ КОНЦОВКУ",
		"ending_a_title": "SHIFT ALLOWED",
		"ending_a_subtitle": "КОНЦОВКА I: ПЕРВЫЙ ЗАКАТ — ВРЕМЯ СНОВА ТЕЧЁТ",
		"ending_b_title": "ХОРОШЕГО ВЧЕРА",
		"ending_b_subtitle": "КОНЦОВКА II: НОВЫЙ ХРАНИТЕЛЬ — NO [ ] ALLOWED",
		"ending_return_menu": "В ГЛАВНОЕ МЕНЮ",
		"loading_status": "СДВИГ SHIFT...",
		"load_loc_intro": "ЗАСТЫВШАЯ ДОЛИНА",
		"load_loc_act0": "АКТ 0 — ОКРАИНА ЗАСТЫВШЕЙ ДОЛИНЫ",
		"load_loc_act1": "АКТ 1 — ДЕРЕВНЯ ЗАСТЫВШЕГО ВЕТРА",
		"load_loc_act2": "АКТ 2 — КАТАКОМБЫ ЗАБЫТЫХ ИМЁН",
		"load_loc_act3": "АКТ 3 — СВЯТИЛИЩЕ ВЫРЕЗАННОГО СЛОВА",
		"load_loc_ending": "СВЯТИЛИЩЕ ВЫБОРА",
		"load_loc_menu": "ГЛАВНОЕ МЕНЮ",
		"load_tip_1": "Синие враги уязвимы в [ПАСТЕЛЬ]. Красные — в [ТЬМА].",
		"load_tip_2": "Поглощай пули своего цвета, чтобы зарядить CAPS BURST!",
		"load_tip_3": "Сюрикены и клинки бьют в любой фазе — уходи рывком [SPACE]!",
		"load_tip_4": "Удерживай SHIFT 3с, чтобы сменить фазу и оружие.",
		"load_tip_5": "Фонари-близнецы воскрешают друг друга — смени фазу и добей обоих!",
		"load_tip_6": "Выстрели сразу после SHIFT ради мощного Двойного Выстрела!",
		"load_tip_7": "Читай Стелы Памяти в фазе [ТЬМА], чтобы узнать секреты боссов.",
	},
}

const UPGRADE_ICONS: Dictionary = {
	"tuning_fork": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/Cut.png"),
	"quick_shift": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/Permutation.png"),
	"register_magnet": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/OrbLight.png"),
	"double_impulse": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/Counter.png"),
	"backup_core": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/Heal.png"),
	"phase_dash": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Items & Weapon/Boot.png"),
	"emergency_heal": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/Spell/Heal.png"),
}

var current_phase: Phase = Phase.PASTEL:
	set(value):
		if current_phase != value:
			current_phase = value
			if not is_resetting and current_phase == Phase.DARK:
				shifts_performed += 1
			phase_changed.emit(current_phase)

var shift_charge: float = 0.0
var _shift_lock_until_release: bool = false
var is_resetting: bool = false
var is_player_dying: bool = false
var rooms_cleared: int = 0
var enemies_defeated: int = 0
var shifts_performed: int = 0
var _hit_stop_end_msec: int = 0

var max_hp: int = BASE_MAX_HP
var hp: int = BASE_MAX_HP
var caps_charge: float = 0.0

var is_dash_blocked: bool = false
var is_shift_unlocked: bool = false
var has_weapon: bool = false
var has_shift_ability: bool = false
var shown_tutorials: Dictionary = {}

# Upgrade modifiers
var shift_hold_duration: float = BASE_SHIFT_HOLD_DURATION
var damage_multiplier: float = 1.0
var fire_rate_multiplier: float = 1.0
var absorb_radius_multiplier: float = 1.0
var caps_gain_multiplier: float = 1.0
var perfect_shift_window: float = BASE_PERFECT_SHIFT_WINDOW
var double_shot_count: int = 1
var dash_cooldown_multiplier: float = 1.0
var move_speed_multiplier: float = 1.0
var acquired_upgrades: Array[String] = []

var _shift_regex: RegEx = RegEx.new()
var language: String = "en"


func _ready() -> void:
	_shift_regex.compile("(?i)shift")


func _process(delta: float) -> void:
	if _hit_stop_end_msec > 0 and Time.get_ticks_msec() >= _hit_stop_end_msec:
		_hit_stop_end_msec = 0
		if not is_player_dying:
			Engine.time_scale = 1.0

	if is_player_dying or hp <= 0:
		return

	if not has_shift_ability:
		_shift_lock_until_release = false
		if not is_zero_approx(shift_charge):
			shift_charge = 0.0
			shift_charge_changed.emit(shift_charge, shift_hold_duration)
		if current_phase != Phase.PASTEL:
			current_phase = Phase.PASTEL
		return

	var prev_charge: float = shift_charge

	if Input.is_action_pressed("phase_shift"):
		if not _shift_lock_until_release:
			shift_charge = minf(shift_hold_duration, shift_charge + delta)
			if shift_charge >= shift_hold_duration:
				current_phase = Phase.DARK if current_phase == Phase.PASTEL else Phase.PASTEL
				shift_charge = 0.0
				_shift_lock_until_release = true
	else:
		_shift_lock_until_release = false
		if shift_charge > 0.0:
			shift_charge = maxf(0.0, shift_charge - SHIFT_DECAY_RATE * delta)

	if not is_equal_approx(prev_charge, shift_charge):
		shift_charge_changed.emit(shift_charge, shift_hold_duration)


func force_toggle_phase() -> void:
	if not has_shift_ability:
		return
	current_phase = Phase.DARK if current_phase == Phase.PASTEL else Phase.PASTEL
	shift_charge = 0.0
	if Input.is_action_pressed("phase_shift"):
		_shift_lock_until_release = true
	shift_charge_changed.emit(shift_charge, shift_hold_duration)


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	var new_hp: int = maxi(0, hp - amount)
	if new_hp != hp:
		hp = new_hp
		hp_changed.emit(hp, max_hp)


func heal(amount: int) -> void:
	if amount <= 0:
		return
	var new_hp: int = mini(max_hp, hp + amount)
	if new_hp != hp:
		hp = new_hp
		hp_changed.emit(hp, max_hp)


func add_caps_charge(amount: float) -> void:
	if not has_shift_ability or amount <= 0.0:
		return
	var new_charge: float = minf(CAPS_MAX, caps_charge + amount)
	if not is_equal_approx(new_charge, caps_charge):
		caps_charge = new_charge
		caps_changed.emit(caps_charge)


func consume_caps_burst() -> bool:
	if not has_shift_ability or caps_charge < CAPS_MAX:
		return false
	caps_charge = 0.0
	caps_changed.emit(caps_charge)
	return true


func grant_weapon() -> void:
	if not has_weapon:
		has_weapon = true
		weapon_acquired.emit()


func unlock_shift_ability() -> void:
	if not has_shift_ability:
		has_shift_ability = true
		shift_ability_unlocked.emit()


func set_abilities_for_act(act_idx: int) -> void:
	if act_idx <= 0:
		has_weapon = false
		has_shift_ability = false
	else:
		has_weapon = true
		has_shift_ability = true


func is_upgrade_available(upgrade_id: String) -> bool:
	match upgrade_id:
		"tuning_fork":
			return damage_multiplier < MAX_DAMAGE_MULTIPLIER - 0.001 or fire_rate_multiplier < MAX_FIRE_RATE_MULTIPLIER - 0.001
		"quick_shift":
			return shift_hold_duration > MIN_SHIFT_HOLD_DURATION + 0.01
		"register_magnet":
			return absorb_radius_multiplier < MAX_ABSORB_RADIUS_MULTIPLIER - 0.001 or caps_gain_multiplier < MAX_CAPS_GAIN_MULTIPLIER - 0.001
		"double_impulse":
			return double_shot_count < MAX_DOUBLE_SHOT_COUNT
		"backup_core":
			return max_hp < MAX_HP_CAP
		"phase_dash":
			return dash_cooldown_multiplier > MIN_DASH_COOLDOWN_MULTIPLIER + 0.001 or move_speed_multiplier < MAX_MOVE_SPEED_MULTIPLIER - 0.001
	return true


func get_random_upgrades(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for upg: Dictionary in UPGRADE_POOL:
		var uid: String = str(upg.get("id", ""))
		if not is_upgrade_available(uid):
			continue
		var entry: Dictionary = upg.duplicate()
		var title_key: String = str(entry.get("title_key", ""))
		var desc_key: String = str(entry.get("desc_key", ""))
		if uid == "double_impulse" and double_shot_count >= 2:
			var next_shots: int = mini(MAX_DOUBLE_SHOT_COUNT, double_shot_count + 1)
			desc_key = "upg_double_impulse_desc_stack"
			entry["desc_key"] = desc_key
			entry["desc_stack_count"] = next_shots
			entry["desc"] = t(desc_key) % next_shots
		else:
			entry["desc"] = t(desc_key)
		entry["title"] = t(title_key)
		pool.append(entry)

	pool.shuffle()
	var result: Array[Dictionary] = []
	var included_ids: Dictionary = {}
	for i: int in range(mini(count, pool.size())):
		result.append(pool[i])
		included_ids[str(pool[i].get("id", ""))] = true

	if result.size() < count and not included_ids.has("tuning_fork"):
		var fallback_entry: Dictionary = UPGRADE_POOL[0].duplicate()
		fallback_entry["title"] = t(str(fallback_entry.get("title_key", "")))
		fallback_entry["desc"] = t(str(fallback_entry.get("desc_key", "")))
		result.append(fallback_entry)
		included_ids["tuning_fork"] = true

	while result.size() < count:
		result.append({
			"id": "emergency_heal",
			"title_key": "upg_emergency_heal_title",
			"desc_key": "upg_emergency_heal_desc",
			"title": t("upg_emergency_heal_title"),
			"desc": t("upg_emergency_heal_desc"),
		})
	return result


func request_camera_shake(amount: float) -> void:
	camera_trauma_requested.emit(amount)


func request_damage_flash(intensity: float = 1.0) -> void:
	player_damage_flash_requested.emit(intensity)


func request_hit_stop(duration: float, slow_scale: float = 0.05) -> void:
	if is_player_dying or duration <= 0.0:
		return
	var target_msec: int = Time.get_ticks_msec() + int(roundf(duration * 1000.0))
	_hit_stop_end_msec = maxi(_hit_stop_end_msec, target_msec)
	Engine.time_scale = clampf(slow_scale, 0.01, 1.0)


func clear_hit_stop() -> void:
	_hit_stop_end_msec = 0


func record_room_cleared() -> void:
	rooms_cleared += 1


func record_enemy_defeated() -> void:
	enemies_defeated += 1


func apply_upgrade(upgrade_id: String) -> void:
	if upgrade_id == "emergency_heal":
		heal(3)
		add_caps_charge(50.0)
		upgrades_changed.emit()
		return
	acquired_upgrades.append(upgrade_id)
	match upgrade_id:
		"tuning_fork":
			damage_multiplier = minf(MAX_DAMAGE_MULTIPLIER, damage_multiplier + 0.25)
			fire_rate_multiplier = minf(MAX_FIRE_RATE_MULTIPLIER, fire_rate_multiplier + 0.15)
		"quick_shift":
			shift_hold_duration = maxf(MIN_SHIFT_HOLD_DURATION, shift_hold_duration - 0.5)
			shift_charge = minf(shift_charge, shift_hold_duration)
			shift_charge_changed.emit(shift_charge, shift_hold_duration)
		"register_magnet":
			absorb_radius_multiplier = minf(MAX_ABSORB_RADIUS_MULTIPLIER, absorb_radius_multiplier + 0.45)
			caps_gain_multiplier = minf(MAX_CAPS_GAIN_MULTIPLIER, caps_gain_multiplier + 0.50)
		"double_impulse":
			perfect_shift_window = 0.45
			double_shot_count = mini(MAX_DOUBLE_SHOT_COUNT, maxi(2, double_shot_count + 1))
		"backup_core":
			max_hp = mini(MAX_HP_CAP, max_hp + 1)
			hp = mini(max_hp, hp + 2)
			hp_changed.emit(hp, max_hp)
		"phase_dash":
			dash_cooldown_multiplier = maxf(MIN_DASH_COOLDOWN_MULTIPLIER, dash_cooldown_multiplier * 0.70)
			move_speed_multiplier = minf(MAX_MOVE_SPEED_MULTIPLIER, move_speed_multiplier + 0.15)
	upgrades_changed.emit()


func get_upgrade_icon(upgrade_id: String) -> Texture2D:
	return UPGRADE_ICONS.get(upgrade_id) as Texture2D


func reset_state() -> void:
	reset_run()


func reset_run() -> void:
	is_player_dying = false
	_hit_stop_end_msec = 0
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	if BulletPool != null and BulletPool.has_method("clear_all_bullets"):
		BulletPool.clear_all_bullets()

	max_hp = BASE_MAX_HP
	hp = BASE_MAX_HP
	shift_hold_duration = BASE_SHIFT_HOLD_DURATION
	damage_multiplier = 1.0
	fire_rate_multiplier = 1.0
	absorb_radius_multiplier = 1.0
	caps_gain_multiplier = 1.0
	perfect_shift_window = BASE_PERFECT_SHIFT_WINDOW
	double_shot_count = 1
	dash_cooldown_multiplier = 1.0
	move_speed_multiplier = 1.0
	acquired_upgrades.clear()

	rooms_cleared = 0
	enemies_defeated = 0
	shifts_performed = 0

	shift_charge = 0.0
	_shift_lock_until_release = false
	is_dash_blocked = false
	has_weapon = false
	has_shift_ability = false
	shown_tutorials.clear()
	caps_charge = 0.0
	is_resetting = true
	current_phase = Phase.PASTEL
	hp_changed.emit(hp, max_hp)
	is_resetting = false
	shift_charge_changed.emit(shift_charge, shift_hold_duration)
	caps_changed.emit(caps_charge)
	upgrades_changed.emit()
	boss_ended.emit()


func restore_upgrades_snapshot(upgrade_ids: Array[String], act_idx: int) -> void:
	var saved_tutorials: Dictionary = shown_tutorials.duplicate()
	var saved_rooms_cleared: int = rooms_cleared
	var saved_enemies_defeated: int = enemies_defeated
	var saved_shifts_performed: int = shifts_performed
	reset_run()
	shown_tutorials = saved_tutorials
	rooms_cleared = saved_rooms_cleared
	enemies_defeated = saved_enemies_defeated
	shifts_performed = saved_shifts_performed
	for uid: String in upgrade_ids:
		apply_upgrade(uid)
	set_abilities_for_act(act_idx)
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	caps_charge = 0.0
	caps_changed.emit(caps_charge)


func t(key: String) -> String:
	var lang_dict: Dictionary = LOCALES.get(language, LOCALES["en"]) as Dictionary
	if lang_dict.has(key):
		return str(lang_dict[key])
	var en_dict: Dictionary = LOCALES["en"] as Dictionary
	if en_dict.has(key):
		return str(en_dict[key])
	return key


func tc(key: String) -> String:
	return censor_text(t(key))


func toggle_language() -> void:
	language = "ru" if language == "en" else "en"
	language_changed.emit(language)


func censor_text(text: String) -> String:
	if is_shift_unlocked:
		return text
	if not _shift_regex.is_valid():
		_shift_regex.compile("(?i)shift")
	return _shift_regex.sub(text, "[ ]", true)

class_name StageEndOverlay
extends CanvasLayer

const WEAPON_TITLES: Dictionary[StringName, String] = {
	&"knife": "Hunting Knife",
	&"talwar": "Talwar Sword",
	&"dandpatta": "Dandpatta",
	&"axe": "War Axe",
	&"bow": "Scout Bow",
}

@onready var root_ctrl: Control = $Root
@onready var panel: PanelContainer = $Root/Panel
@onready var title_label: Label = $Root/Panel/Margin/VBox/Title
@onready var subtitle_label: Label = $Root/Panel/Margin/VBox/Subtitle
@onready var summary_label: Label = $Root/Panel/Margin/VBox/Summary
@onready var primary_btn: Button = $Root/Panel/Margin/VBox/Buttons/PrimaryBtn
@onready var secondary_btn: Button = $Root/Panel/Margin/VBox/Buttons/SecondaryBtn

var _mode: String = ""
var _victory_shown: bool = false
var _player_bound: Node
var _combat: CombatComponent


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	_apply_style()
	primary_btn.pressed.connect(_on_primary_pressed)
	secondary_btn.pressed.connect(_on_secondary_pressed)
	Events.story_quest_updated.connect(_on_story_updated)
	call_deferred("_bind_player")


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if not is_instance_valid(_player_bound):
		_bind_player()


func _bind_player() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or player == _player_bound:
		return
	_player_bound = player
	_combat = player.get_node_or_null("CombatComponent") as CombatComponent
	if is_instance_valid(_combat) and not _combat.defeated.is_connected(_on_player_defeated):
		_combat.defeated.connect(_on_player_defeated)


func _on_player_defeated() -> void:
	if _mode == "defeat":
		return
	await get_tree().create_timer(0.85, true, false, true).timeout
	if is_instance_valid(self) and is_instance_valid(_combat) and _combat.health <= 0.0:
		show_defeat()


func _on_story_updated(_active_id: String, _tasks: Array[Dictionary]) -> void:
	if _victory_shown or GameManager.current_stage != &"stage1":
		return
	if QuestManager.is_quest_completed("lohar_knife") and QuestManager.is_quest_completed("village_defended") and QuestManager.is_quest_completed("sardar_temple_meeting"):
		_victory_shown = true
		var ss: Node = get_node_or_null("/root/SaveSystem")
		if ss != null:
			ss.call("save_progress", get_tree())
		show_victory()


func show_defeat() -> void:
	_mode = "defeat"
	title_label.text = "DEFEATED"
	title_label.add_theme_color_override("font_color", Color(0.96, 0.28, 0.24))
	subtitle_label.text = "Ragho fell in the Sahyadris. Rise again from your last checkpoint."
	summary_label.text = "Coins: %d Shivrai  |  Patil Trust: %d/100" % [QuestManager.coins, QuestManager.patil_trust]
	primary_btn.text = "[R] Retry Checkpoint"
	secondary_btn.text = "Main Menu"
	_open_overlay()


func show_victory(custom_summary: Dictionary = {}) -> void:
	_victory_shown = true
	_mode = "victory"
	var coins_val: int = int(custom_summary.get("coins", QuestManager.coins))
	var trust_val: int = int(custom_summary.get("patil_trust", QuestManager.patil_trust))
	var weapons_text: String = String(custom_summary.get("weapons_text", _format_unlocked_weapons()))
	title_label.text = "STAGE 1 COMPLETE"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	subtitle_label.text = "Gunjavane is defended and Guru Sardar awaits your training."
	summary_label.text = "Coins Earned: %d Shivrai\nPatil Trust: %d / 100\nWeapons Unlocked: %s" % [coins_val, trust_val, weapons_text]
	primary_btn.text = "Continue to Stage 2"
	secondary_btn.text = "Keep Exploring Stage 1"
	_open_overlay()


func _open_overlay() -> void:
	visible = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	primary_btn.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or _mode != "defeat":
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_R or k.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			retry_checkpoint()


func _on_primary_pressed() -> void:
	if _mode == "defeat":
		retry_checkpoint()
	elif _mode == "victory":
		continue_stage_2()


func _on_secondary_pressed() -> void:
	if _mode == "defeat":
		go_main_menu()
	elif _mode == "victory":
		keep_exploring()


func retry_checkpoint() -> void:
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss != null:
		ss.set("restore_pending", bool(ss.call("has_save")))
	var st: StringName = GameManager.current_stage if GameManager.current_stage != &"" else &"stage1"
	GameManager.load_stage(st)


func continue_stage_2() -> void:
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameManager.load_stage(&"stage2")


func keep_exploring() -> void:
	visible = false
	_mode = ""
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func go_main_menu() -> void:
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://ui/MainMenu.tscn")


func _format_unlocked_weapons() -> String:
	var eq: Node = _player_bound.get_node_or_null("EquipmentComponent") if is_instance_valid(_player_bound) else null
	if eq == null:
		return "None"
	var items: PackedStringArray = []
	for w: Variant in eq.get("unlocked_weapons") as Array:
		items.append(WEAPON_TITLES.get(StringName(String(w)), String(w).capitalize()))
	return ", ".join(items) if not items.is_empty() else "None"


func _apply_style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 0.94)
	sb.border_color = Color(0.86, 0.70, 0.32, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28.0; sb.content_margin_right = 28.0
	sb.content_margin_top = 24.0; sb.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", sb)

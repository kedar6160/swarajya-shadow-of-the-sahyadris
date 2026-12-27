extends CanvasLayer

const WEAPON_LABELS: Dictionary[StringName, String] = {
	&"": "Unarmed (Fists)",
	&"knife": "Hunting Knife [5 / RMB]",
	&"talwar": "Talwar Sword [1]",
	&"dandpatta": "Dandpatta [2]",
	&"axe": "Temple War Axe [3]",
	&"bow": "Scout Bow [4]",
}

@onready var objective_bar: PanelContainer = $Root/ObjectiveBar
@onready var objective_label: Label = $Root/ObjectiveBar/Objective
@onready var prompt_bar: PanelContainer = $Root/PromptBar
@onready var prompt_label: Label = $Root/PromptBar/Prompt
@onready var health_bar: ProgressBar = $Root/BottomLeft/VBox/HealthRow/Health
@onready var stamina_bar: ProgressBar = $Root/BottomLeft/VBox/StaminaRow/Stamina
@onready var posture_bar: ProgressBar = $Root/BottomLeft/VBox/PostureRow/Posture
@onready var weapon_label: Label = $Root/BottomLeft/VBox/WeaponLabel
@onready var resource_label: Label = $Root/BottomLeft/VBox/ResourceLabel
@onready var economy_label: Label = $Root/BottomLeft/VBox/EconomyLabel
@onready var zone_label: Label = $Root/ZoneBadge/ZoneName
@onready var stealth_label: Label = $Root/StealthAlert
@onready var controls_bar: PanelContainer = $Root/ControlsBar
@onready var controls_label: Label = $Root/ControlsBar/ControlsLabel
@onready var target_status_label: Label = $Root/TargetStatus
@onready var region_label: Label = $Root/RegionTitle

var _alerted_guards: Dictionary[Node, bool] = {}
var _region_tween: Tween


func _ready() -> void:
	Events.objective_changed.connect(_on_objective_changed)
	Events.context_prompt_changed.connect(_on_prompt_changed)
	Events.health_changed.connect(_on_health_changed)
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.posture_changed.connect(_on_posture_changed)
	Events.stealth_alert_changed.connect(_on_stealth_alert_changed)
	Events.combat_stats_changed.connect(_on_target_stats_changed)
	Events.region_changed.connect(_on_region_changed)
	Events.weapon_equipped_changed.connect(_on_weapon_changed)
	Events.wood_count_changed.connect(_on_wood_changed)
	Events.mashal_state_changed.connect(_on_mashal_changed)
	Events.coins_changed.connect(func(_c: int) -> void: _refresh_economy())
	Events.patil_trust_changed.connect(func(_t: int) -> void: _refresh_economy())
	_ignore_mouse($Root)
	_apply_styles()
	_on_weapon_changed(&"")
	_refresh_economy()


func _apply_styles() -> void:
	var panel_style := _panel_box(Color(0.05, 0.07, 0.09, 0.84), Color(0.82, 0.68, 0.34, 0.55))
	for panel: PanelContainer in [controls_bar, $Root/BottomLeft, $Root/ZoneBadge, objective_bar, prompt_bar]:
		panel.add_theme_stylebox_override("panel", panel_style)
	$Root/MinimapPanel.add_theme_stylebox_override("panel", panel_style)
	$Root/TacticalOverlay/BG.add_theme_stylebox_override("panel", _panel_box(Color(0.04, 0.06, 0.08, 0.92), Color(0.85, 0.72, 0.36, 0.75)))
	_style_bar(health_bar, Color(0.80, 0.16, 0.18))
	_style_bar(stamina_bar, Color(0.18, 0.72, 0.38))
	_style_bar(posture_bar, Color(0.86, 0.62, 0.16))
	controls_label.add_theme_font_size_override("font_size", 12)
	weapon_label.add_theme_font_size_override("font_size", 13)
	weapon_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	resource_label.add_theme_font_size_override("font_size", 12)
	resource_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.72))
	economy_label.add_theme_font_size_override("font_size", 12)
	economy_label.add_theme_color_override("font_color", Color(0.62, 0.94, 0.68))
	zone_label.add_theme_font_size_override("font_size", 13)
	zone_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.92))
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	prompt_label.add_theme_font_size_override("font_size", 14)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	region_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.9))
	region_label.add_theme_constant_override("outline_size", 4)


func _panel_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(1); s.set_corner_radius_all(6)
	s.content_margin_left = 10.0; s.content_margin_right = 10.0
	s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
	return s


func _style_bar(bar: ProgressBar, fill_col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.12, 0.14, 0.92); bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col; fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func _on_weapon_changed(weapon_id: StringName) -> void:
	weapon_label.text = "WEAPON: " + WEAPON_LABELS.get(weapon_id, String(weapon_id).capitalize())


func _refresh_economy() -> void:
	economy_label.text = "COINS: %d Shivrai | PATIL TRUST: %d/100" % [QuestManager.coins, QuestManager.patil_trust]


func _on_wood_changed(count: int) -> void:
	_on_mashal_changed(false, count)


func _on_mashal_changed(lit: bool, count: int) -> void:
	var pl: Node = get_tree().get_first_node_in_group("player")
	var ms: Node = pl.get_node_or_null("MashalSystem") if is_instance_valid(pl) else null
	var has_m: bool = bool(ms.get("has_mashal")) if ms != null else lit
	var ign: bool = bool(ms.get("is_igniting")) if ms != null else false
	var st: String = "Lighting..." if ign else ("LIT [F]" if lit else ("Extinguished [F]" if has_m else ("Ready! [F] Light" if count >= 1 else "Collect Wood [E]")))
	resource_label.text = "WOOD: %d | Mashal: %s" % [count, st]


func _on_objective_changed(text: String) -> void:
	objective_label.text = text
	objective_bar.visible = not text.is_empty()


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text
	prompt_bar.visible = not text.is_empty()


func _on_region_changed(text: String) -> void:
	zone_label.text = "ZONE: " + text
	if is_instance_valid(_region_tween): _region_tween.kill()
	region_label.text = text
	region_label.modulate.a = 1.0
	_region_tween = create_tween()
	_region_tween.tween_interval(2.5)
	_region_tween.tween_property(region_label, "modulate:a", 0.0, 0.8)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum; health_bar.value = current


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum; stamina_bar.value = current


func _on_posture_changed(current: float, maximum: float) -> void:
	posture_bar.max_value = maximum; posture_bar.value = current


func _on_stealth_alert_changed(actor: Node, alerted: bool, text: String) -> void:
	if alerted: _alerted_guards[actor] = true
	else: _alerted_guards.erase(actor)
	stealth_label.text = text if not _alerted_guards.is_empty() else ""
	stealth_label.visible = not _alerted_guards.is_empty()


func _on_target_stats_changed(actor: Node, health: float, _posture: float, stamina: float) -> void:
	if not is_instance_valid(actor) or actor.is_in_group("player"): return
	var comp: CombatComponent = actor.get_node_or_null("CombatComponent") as CombatComponent
	if not is_instance_valid(comp) or not comp.player_targeted: return
	var max_hp: float = comp.max_health if is_instance_valid(comp) else 100.0
	var max_stam: float = comp.max_stamina if is_instance_valid(comp) else 100.0
	var title_val: Variant = actor.get("display_name")
	var comp_title: String = comp.display_name if is_instance_valid(comp) else ""
	var label_name: String = str(title_val) if title_val != null and not str(title_val).is_empty() else (comp_title if not comp_title.is_empty() else actor.name)
	target_status_label.text = "%s: HP %d/%d | Stamina %d/%d" % [label_name, int(ceilf(health)), int(max_hp), int(ceilf(stamina)), int(max_stam)] if health > 0.0 else "%s: DEFEATED" % label_name
	target_status_label.visible = true


func _ignore_mouse(node: Node) -> void:
	if node is Control: (node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children(): _ignore_mouse(child)

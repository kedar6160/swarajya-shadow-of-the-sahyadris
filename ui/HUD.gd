extends CanvasLayer

@onready var objective_label: Label = $Root/Objective
@onready var prompt_label: Label = $Root/Prompt
@onready var health_bar: ProgressBar = $Root/BottomLeft/Health
@onready var stamina_bar: ProgressBar = $Root/BottomLeft/Stamina
@onready var posture_bar: ProgressBar = $Root/BottomLeft/Posture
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
	_ignore_mouse($Root)
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.05, 0.07, 0.09, 0.72)
	bar_style.set_corner_radius_all(6)
	bar_style.content_margin_left = 10.0
	bar_style.content_margin_right = 10.0
	controls_bar.add_theme_stylebox_override("panel", bar_style)
	controls_label.add_theme_font_size_override("font_size", 12)
	controls_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.92, 0.95))


func _on_objective_changed(text: String) -> void:
	objective_label.text = text


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = not text.is_empty()


func _on_region_changed(text: String) -> void:
	if is_instance_valid(_region_tween):
		_region_tween.kill()
	region_label.text = text
	region_label.modulate.a = 1.0
	_region_tween = create_tween()
	_region_tween.tween_interval(2.5)
	_region_tween.tween_property(region_label, "modulate:a", 0.0, 0.8)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_posture_changed(current: float, maximum: float) -> void:
	posture_bar.max_value = maximum
	posture_bar.value = current


func _on_stealth_alert_changed(actor: Node, alerted: bool, text: String) -> void:
	if alerted:
		_alerted_guards[actor] = true
	else:
		_alerted_guards.erase(actor)
	stealth_label.text = text if not _alerted_guards.is_empty() else ""
	stealth_label.visible = not _alerted_guards.is_empty()

func _on_target_stats_changed(actor: Node, health: float, _posture: float, stamina: float) -> void:
	if not is_instance_valid(actor) or actor.is_in_group("player"):
		return
	var comp: CombatComponent = actor.get_node_or_null("CombatComponent") as CombatComponent
	if not is_instance_valid(comp) or not comp.player_targeted:
		return
	var max_hp: float = comp.max_health if is_instance_valid(comp) else 100.0
	var max_stam: float = comp.max_stamina if is_instance_valid(comp) else 100.0
	var title_val: Variant = actor.get("display_name")
	var comp_title: String = comp.display_name if is_instance_valid(comp) else ""
	var label_name: String = str(title_val) if title_val != null and not str(title_val).is_empty() else (comp_title if not comp_title.is_empty() else actor.name)
	target_status_label.text = "%s: HP %d/%d | Stamina %d/%d" % [label_name, int(ceilf(health)), int(max_hp), int(ceilf(stamina)), int(max_stam)] if health > 0.0 else "%s: DEFEATED" % label_name
	target_status_label.visible = true

func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_ignore_mouse(child)

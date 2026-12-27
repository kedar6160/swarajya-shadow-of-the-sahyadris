extends Node3D

const TalkKitHelper = preload("res://scenes/shared/TalkKitHelper.gd")
const AudioBank = preload("res://scenes/shared/AudioBank.gd")

var _stage: Node3D
var _bhajiwali: Node3D
var _sabji_active: bool = false
var _sabji_delivered: int = 0
var _delivery_points: Array[Node3D] = []
var _delivered_map: Dictionary[int, bool] = {}
var _trough_spot: Node3D
var _cattle_cooldown_until: int = 0


func _ready() -> void:
	add_to_group("quest_provider")
	call_deferred("_setup")


func _setup() -> void:
	_stage = get_parent().get_parent() as Node3D
	var terrain: Node = _stage.get_node_or_null("Terrain3D")
	var data: Object = terrain.get("data") if terrain != null else null
	var dressing: Node = _stage.get_node_or_null("Dressing")
	if dressing != null:
		for n: Node in dressing.get_children():
			if String(n.get("display_name")).contains("Bhajiwali"):
				_bhajiwali = n as Node3D; break
	var spots: Array[Vector3] = [Vector3(-22.0, 0.0, 2.0), Vector3(25.0, 0.0, -16.0)]
	for i: int in range(spots.size()):
		var pt := Node3D.new(); pt.name = "SabjiCustomer_%d" % (i + 1); add_child(pt)
		var wp: Vector3 = _stage.to_global(spots[i])
		var h: float = data.call("get_height", wp) if data != null else wp.y
		pt.global_position = Vector3(wp.x, (h if is_finite(h) else wp.y) + 0.1, wp.z)
		var lbl := Label3D.new(); lbl.name = "Lbl"; lbl.text = "[E] Deliver Sabji"
		lbl.position.y = 1.65; lbl.font_size = 22; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true; lbl.modulate = Color(0.58, 0.96, 0.45); lbl.visible = false; pt.add_child(lbl)
		_delivery_points.append(pt)
	_trough_spot = Node3D.new(); _trough_spot.name = "TabelaTroughCare"; add_child(_trough_spot)
	var tw: Vector3 = _stage.to_global(Vector3(-38.0, 0.0, 27.5))
	var th: float = data.call("get_height", tw) if data != null else tw.y
	_trough_spot.global_position = Vector3(tw.x, (th if is_finite(th) else tw.y) + 0.1, tw.z)
	var tlbl := Label3D.new(); tlbl.text = "Tabela Care\n[E] Feed & Water Cattle"
	tlbl.position.y = 1.65; tlbl.font_size = 22; tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tlbl.no_depth_test = true; tlbl.modulate = Color(1.0, 0.86, 0.42); _trough_spot.add_child(tlbl)


func get_nearby_prompt(player: Node3D) -> String:
	if not is_instance_valid(player): return ""
	if _sabji_active:
		for i: int in range(_delivery_points.size()):
			if not _delivered_map.get(i, false) and player.global_position.distance_to(_delivery_points[i].global_position) <= 3.2:
				return "[E] Deliver Fresh Sabji Basket (%d/2)" % (_sabji_delivered + 1)
	if is_instance_valid(_bhajiwali) and player.global_position.distance_to(_bhajiwali.global_position) <= 3.4:
		return "[E] Take Sabji Baskets to Sell (+25 Coins)" if not _sabji_active else "Bhajiwali: Deliver baskets to village cottages (%d/2)!" % _sabji_delivered
	if is_instance_valid(_trough_spot) and player.global_position.distance_to(_trough_spot.global_position) <= 3.8:
		return "[E] Feed & Water Patil's Cattle (+20 Coins, +15 Trust)"
	return ""


func try_interact(player: Node3D) -> bool:
	if not is_instance_valid(player): return false
	if _sabji_active:
		for i: int in range(_delivery_points.size()):
			if not _delivered_map.get(i, false) and player.global_position.distance_to(_delivery_points[i].global_position) <= 3.2:
				_deliver_sabji(i, player); return true
	if is_instance_valid(_bhajiwali) and player.global_position.distance_to(_bhajiwali.global_position) <= 3.4:
		_start_sabji(); return true
	if is_instance_valid(_trough_spot) and player.global_position.distance_to(_trough_spot.global_position) <= 3.8:
		_tend_cattle(player); return true
	return false


func _start_sabji() -> void:
	if _sabji_active:
		Events.context_prompt_changed.emit("Deliver Sabji baskets to cottage buyers (%d/2)!" % _sabji_delivered); return
	_sabji_active = true; _sabji_delivered = 0; _delivered_map.clear()
	for pt: Node3D in _delivery_points:
		var lbl: Label3D = pt.get_node_or_null("Lbl") as Label3D
		if lbl != null: lbl.visible = true
	var tk: NPCTalkKit = _bhajiwali.get_node_or_null("TalkKit") as NPCTalkKit
	TalkKitHelper.say_brief(tk, "Take these baskets to the village cottages, Ragho. I'll pay 25 coins!", "Bhajiwali (Vendor)", 4.0)
	Events.context_prompt_changed.emit("Sabji job started! Deliver to 2 village cottages (0/2).")


func _deliver_sabji(idx: int, player: Node3D) -> void:
	_delivered_map[idx] = true; _sabji_delivered += 1
	var lbl: Label3D = _delivery_points[idx].get_node_or_null("Lbl") as Label3D
	if lbl != null: lbl.visible = false
	AudioBank.play_one_shot(player, "SabjiAudio", PackedStringArray(["village/chatter_1"]), 10.0, 0.08)
	if _sabji_delivered >= 2:
		_sabji_active = false; QuestManager.add_coins(25)
		Events.context_prompt_changed.emit("Sabji Sold! Earned +25 Shivrai Coins.")
	else:
		Events.context_prompt_changed.emit("Delivered Sabji Basket (%d/2)!" % _sabji_delivered)


func _tend_cattle(player: Node3D) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _cattle_cooldown_until:
		Events.context_prompt_changed.emit("Cattle already fed and watered recently!"); return
	_cattle_cooldown_until = now + 12000
	QuestManager.add_coins(20); QuestManager.add_trust(15)
	AudioBank.play_one_shot(player, "TabelaCareAudio", PackedStringArray(["animals/cow_moo"]), 12.0, 0.08)
	Events.context_prompt_changed.emit("Patil's cattle fed & watered! (+20 Coins, +15 Patil Trust)")

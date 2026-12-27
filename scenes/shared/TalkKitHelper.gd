class_name TalkKitHelper
extends RefCounted

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
const BUBBLE_PATH: String = "res://addons/npc_talkkit/templates/speech_bubble.tres"
const PANEL_PATH: String = "res://addons/npc_talkkit/templates/classic_panel.tres"

static var _last_ambient_ms: int = -20000


static func attach(host: Node3D, speaker_id: StringName, speaker_name: String, bubble: bool = true, head_y: float = 2.25) -> NPCTalkKit:
	var existing: NPCTalkKit = host.get_node_or_null("TalkKit") as NPCTalkKit
	if is_instance_valid(existing):
		return existing
	var kit := NPCTalkKit.new()
	kit.name = "TalkKit"
	kit.request_lock_on_start = false
	kit.conversation_target = host
	var speaker := TalkSpeaker.new()
	speaker.speaker_id = speaker_id
	speaker.display_name = speaker_name
	speaker.voice_enabled = true
	speaker.voice_blip = AudioBank.load_stream("ui/voice_blip")
	speaker.voice_blip_interval = 0.06
	kit.speakers = [speaker]
	kit.quick_say_speaker = speaker
	var tpl_path: String = BUBBLE_PATH if bubble else PANEL_PATH
	var base_tpl: TalkBoxTemplate = load(tpl_path) as TalkBoxTemplate
	if base_tpl != null:
		var tpl: TalkBoxTemplate = base_tpl.duplicate() as TalkBoxTemplate
		if bubble:
			tpl.text_min_size = Vector2(230.0, 32.0); tpl.text_size = 15; tpl.name_size = 14; tpl.tail_size = 11.0
		kit.dialogue_boxes = [tpl]
		kit.quick_say_dialogue_box = tpl
	if bubble:
		var anchor := TalkAnchor.new()
		anchor.mode = TalkAnchor.Mode.NODE_FOLLOW
		anchor.follow_offset_3d = Vector3(0.0, head_y, 0.0)
		anchor.follow_offset = Vector2(0.0, -24.0)
		anchor.viewport_margin = 78.0
		anchor.max_distance = 13.0
		anchor.when_offscreen = TalkAnchor.Offscreen.HIDE
		kit.quick_say_placement = anchor
	kit.line_started.connect(func(_line: TalkLine) -> void:
		var box: Node = kit.get("_box") as Node
		if is_instance_valid(box):
			box.set_process_unhandled_input(false)
			var panel: Control = box.get_node_or_null("Overlay/Box") as Control
			if is_instance_valid(panel):
				panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
	host.add_child(kit)
	return kit


static func say_brief(kit: NPCTalkKit, text: String, speaker_name: String = "", duration: float = 3.2) -> void:
	if not is_instance_valid(kit) or not kit.is_inside_tree() or text.is_empty():
		return
	if not speaker_name.is_empty() and kit.quick_say_speaker != null:
		kit.quick_say_speaker.display_name = speaker_name
	if kit.is_running():
		kit.stop()
	kit.say(text)
	if duration <= 0.0:
		return
	var token: StringName = StringName("talk_%d" % Time.get_ticks_msec())
	kit.set_meta(&"_talk_token", token)
	kit.get_tree().create_timer(duration).timeout.connect(func() -> void:
		if is_instance_valid(kit) and kit.get_meta(&"_talk_token", &"") == token and kit.is_running():
			kit.stop()
	)


static func can_ambient_speak(cooldown_ms: int = 8500) -> bool:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_ambient_ms < cooldown_ms:
		return false
	_last_ambient_ms = now_ms
	return true

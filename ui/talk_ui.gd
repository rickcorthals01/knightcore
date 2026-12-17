class_name TalkUI
extends CanvasLayer
## Talking to people.
## - Plain NPCs: a short one-line text box near the bottom of the screen. The game keeps running
##   and the box fades by itself.
## - Characters with a conversation (.dialogue file) or a girl type: the conversation box, with the
##   speaker's name, typewriter text and choice buttons. The game pauses while it's open.
## - Flirting: the flirt menu (approaches, plus what you've learned about her so far).
##
## Controls in the conversation box: E, Space or a click to skip the typing or continue;
## 1-9 or a click to pick a choice; Esc to walk away (when choosing).

signal _advance
signal _chosen(index: int)

const ONE_LINER_TIME := 3.5
const ONE_LINER_RANGE := 4.0  # Walk further away than this and the text box goes.
const NARRATOR := ""

var _npc: NPC
var _player: Node3D
var _in_conversation: bool = false
var _waiting_to_advance: bool = false
var _choosing: bool = false
var _opened_frame: int = -1
var _left: bool = false
var _spar_pending: bool = false

# One-liner text box.
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_tween: Tween
var _bubble_npc: NPC
var _bubble_range: float = ONE_LINER_RANGE

# Conversation box.
var _box: PanelContainer
var _name_label: Label
var _text: DialogueLabel
var _hint_label: Label
var _choices: VBoxContainer
var _continue_mark: Label
## Her Affection while you talk to someone you can date or flirt with (pink, 0-100).
var _love_row: HBoxContainer
var _love_bar: ProgressBar
const LOVE_PINK := Color(0.95, 0.45, 0.7)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_build_bubble()
	_build_box()


## Called by an NPC when you press E on them. cue starts their conversation somewhere else.
func talk_to(npc: NPC, cue: String = "") -> void:
	if _in_conversation:
		return
	if npc.dialogue == null and npc.girl_type == null:
		_show_one_liner(npc)
		return
	_hide_bubble()
	_npc = npc
	_player = get_parent()
	_in_conversation = true
	_left = false
	_opened_frame = Engine.get_process_frames()
	UIManager.open_menu(self, true)
	EventBus.dialogue_started.emit(npc.npc_id)
	_refresh_love()
	_box.visible = true
	if npc.dialogue:
		await _run_dialogue(npc.dialogue, cue if cue != "" else npc.dialogue_cue)
	else:
		await _run_simple_girl()
	_box.visible = false
	_in_conversation = false
	UIManager.close_menu(self)
	EventBus.dialogue_ended.emit(npc.npc_id)
	_npc = null
	if _spar_pending:
		_spar_pending = false
		npc.spar_ended.connect(_on_spar_ended.bind(npc), CONNECT_ONE_SHOT)
		npc.start_spar()


## Shows her Affection bar while you talk to a girl (anyone with a girl type).
func _refresh_love() -> void:
	var show := _npc != null and is_instance_valid(_npc) and _npc.girl_type != null
	_love_row.visible = show
	if show:
		_love_bar.value = Relationships.get_affection(_npc.npc_id)


func love_shown() -> bool:
	return _love_row.visible


func love_value() -> float:
	return _love_bar.value


func is_talking() -> bool:
	return _in_conversation


# --- Conversations -----------------------------------------------------------------------------

func _run_dialogue(resource: DialogueResource, cue: String) -> void:
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(resource, cue, [self])
	while line != null and not _left:
		if line.responses.is_empty():
			await _say_line(line, true)
			if _left:
				return
			line = await DialogueManager.get_next_dialogue_line(resource, line.next_id, [self])
		else:
			if line.text != "":
				await _say_line(line, false)
			# Choices whose [if ...] fails are left out.
			var shown: Array[DialogueResponse] = []
			var labels: Array[String] = []
			for response: DialogueResponse in line.responses:
				if response.is_allowed:
					shown.append(response)
					labels.append(response.text)
			var pick := await _choose(labels)
			if pick < 0:
				return
			line = await DialogueManager.get_next_dialogue_line(resource, shown[pick].next_id, [self])


## A girl with a type but no written conversation: her one-liners, plus Flirt.
func _run_simple_girl() -> void:
	await _say(_npc.display_name, _npc.next_one_liner(), false)
	while not _left:
		var pick := await _choose(["Talk", "Flirt", "Leave"])
		match pick:
			0:
				if talk_reveals():
					await chat_like()
				else:
					await _say(_npc.display_name, _npc.next_one_liner(), false)
			1:
				await flirt()
			_:
				return


## Talking can give away one of her likes (once per girl). Conversations ask with
## "if talk_reveals()" and play it with "do chat_like()".
func talk_reveals() -> bool:
	return _npc != null and Relationships.can_learn_by_talk(_npc.npc_id, _npc.girl_type)


## She says the line that gives a like away, then the note ("New: Likes smokers").
func chat_like() -> void:
	if not talk_reveals():
		return
	var girl := _npc.girl_type
	var like := ""
	for l: String in girl.likes:
		if not l in Relationships._known(_npc.npc_id).likes:
			like = l
			break
	await _say(_npc.display_name, String(girl.talk_hints.get(like, "...")), true)
	var learned := Relationships.learn_by_talk(_npc.npc_id, girl)
	await _say(NARRATOR, "New: %s" % learned, true)


## The flirt menu. Conversations call this with "do flirt()", and continue when it's done.
func flirt() -> void:
	if _npc == null or _npc.girl_type == null:
		return
	var girl := _npc.girl_type
	if Relationships.is_ex(_npc.npc_id):
		await _say(_npc.display_name, "You're lovely. But I like guys. Sorry.", true)
		return
	if not Relationships.can_flirt_today(_npc.npc_id):
		await _say(_npc.display_name, "Again? Give it a rest. Try me tomorrow.", true)
		return
	var hints := Relationships.known_text(_npc.npc_id, girl)
	_hint_label.text = "\n".join(hints)
	_hint_label.visible = not hints.is_empty()
	await _say(NARRATOR, "(How do you flirt?)", false)
	var ids: Array = Relationships.APPROACHES.keys()
	var labels: Array[String] = []
	var disabled: Array[bool] = []
	if not Relationships.can_court():
		ids.erase("court")
	if not Relationships.is_witch():
		ids.erase("witch")
	for id: String in ids:
		labels.append(Relationships.APPROACHES[id])
		disabled.append(Relationships.why_cant_use(id) != "")
	labels.append("Never mind")
	disabled.append(false)
	var pick := await _choose(labels, disabled)
	_hint_label.visible = false
	if pick < 0 or pick >= ids.size():
		return
	var result := Relationships.flirt(_npc.npc_id, girl, ids[pick])
	if result.success:
		_npc.gesture("flirt")
	await _say(_npc.display_name, result.line, true)  # read her answer before the verdict
	var note: String
	if result.success:
		note = "Success"
	else:
		note = "Rejected"
		if result.learned != "":
			note = "Rejected. New: %s" % result.learned
	await _say(NARRATOR, note, true)


## Shared conversations (the City's girls, citizens) ask who is talking.
func who() -> String:
	return _npc.npc_id if _npc else ""


func her_name() -> String:
	return _npc.display_name if _npc else ""


## Dialogue: you've had every lesson from this mentor.
func taught(mentor: String) -> bool:
	return Training.mentor_finished(mentor)


## Dialogue: you're a Wizard who has joined the Guild (Phase 26).
func wizard_joined() -> bool:
	return GameState.player_class == GameState.PlayerClass.WIZARD and GameState.get_flag("wg_joined")


## The King's reward at the feast (Phase 25): his second-best sword, worn straight away.
func give_kings_sword() -> void:
	if Inventory.has("kings_sword") or "kings_sword" in Equipment.slots.values():
		return
	Inventory.add("kings_sword")
	Equipment.equip("kings_sword")
	get_parent().get_node("HUD").notify("Got King's Sword")


## Conversations call this with "do give_silver(60)": a mentor hands you money.
func give_silver(amount: int) -> void:
	PlayerStats.earn(amount)
	get_parent().get_node("HUD").notify("+%d silver" % amount)


## Conversations call this with "do spar()": a friendly fight starts when the conversation closes.
func spar() -> void:
	_spar_pending = true


func _on_spar_ended(player_won: bool, npc: NPC) -> void:
	GameState.set_flag("won_last_spar", player_won)
	if is_instance_valid(npc):
		talk_to(npc, "after_spar")


# --- Showing lines and choices -----------------------------------------------------------------

func _say(speaker: String, text: String, wait: bool) -> void:
	var line := DialogueLine.new({"id": "talk_ui", "next_id": "", "type": DMConstants.TYPE_DIALOGUE, "character": speaker, "text": text})
	await _say_line(line, wait)


## Types a line out. With wait, waits for E / Space / a click before returning.
func _say_line(line: DialogueLine, wait: bool) -> void:
	_clear_choices()
	_name_label.text = line.character
	_name_label.visible = line.character != ""
	_text.add_theme_color_override("default_color", UIStyle.TEXT if line.character != "" else UIStyle.TEXT_DIM)
	_text.dialogue_line = line
	_text.type_out()
	if _text.is_typing:
		await _text.finished_typing
	if not wait or _left:
		return
	_continue_mark.visible = true
	_waiting_to_advance = true
	await _advance
	_waiting_to_advance = false
	_continue_mark.visible = false


## Shows choice buttons and waits for one. Returns its index, or -1 if you walked away (Esc).
func _choose(labels: Array[String], disabled: Array[bool] = []) -> int:
	_clear_choices()
	for i in labels.size():
		var button := UIStyle.button("%d.  %s" % [i + 1, labels[i]])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = i < disabled.size() and disabled[i]
		button.pressed.connect(func() -> void: _chosen.emit(i))
		_choices.add_child(button)
	_choosing = true
	var pick: int = await _chosen
	_choosing = false
	_clear_choices()
	return pick


func _clear_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()


func _input(event: InputEvent) -> void:
	if not _in_conversation or Engine.get_process_frames() == _opened_frame:
		return
	var proceed: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _choosing)
	if proceed:
		if _text.is_typing:
			_text.skip_typing()
			get_viewport().set_input_as_handled()
		elif _waiting_to_advance:
			_advance.emit()
			get_viewport().set_input_as_handled()
		return
	if not _choosing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_left = true
		_chosen.emit(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < _choices.get_child_count():
			var button: Button = _choices.get_child(n)
			if not button.disabled:
				get_viewport().set_input_as_handled()
				_chosen.emit(n)


# --- One-liner text box ------------------------------------------------------------------------

func _show_one_liner(npc: NPC) -> void:
	show_bubble(npc, npc.next_one_liner(), ONE_LINER_RANGE)


## Shows "Name:  line" in the text box. It goes when you're further than hear_range away.
func show_bubble(npc: NPC, line: String, hear_range: float = 15.0) -> void:
	if _in_conversation:
		return
	_bubble_npc = npc
	_bubble_range = hear_range
	_player = get_parent()
	_bubble_label.text = "%s:  %s" % [npc.display_name, line]
	_bubble_label.visible_ratio = 0.0
	_bubble.visible = true
	_bubble.modulate.a = 1.0
	if _bubble_tween:
		_bubble_tween.kill()
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(_bubble_label, "visible_ratio", 1.0, _bubble_label.text.length() * 0.02)
	_bubble_tween.tween_interval(ONE_LINER_TIME)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.4)
	_bubble_tween.tween_callback(_hide_bubble)


func _hide_bubble() -> void:
	_bubble.visible = false
	_bubble_npc = null


func _process(_delta: float) -> void:
	if _bubble.visible and is_instance_valid(_bubble_npc) and is_instance_valid(_player):
		if _player.global_position.distance_to(_bubble_npc.global_position) > _bubble_range:
			_hide_bubble()


func bubble_text() -> String:
	return _bubble_label.text if _bubble.visible else ""


# --- Building the UI ---------------------------------------------------------------------------

func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UIStyle.panel_style()
	style.bg_color.a = 0.8
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_bubble.add_theme_stylebox_override("panel", style)
	_bubble.anchor_left = 0.5
	_bubble.anchor_right = 0.5
	_bubble.anchor_top = 0.72
	_bubble.anchor_bottom = 0.72
	_bubble.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bubble.visible = false
	add_child(_bubble)
	_bubble_label = UIStyle.label("", 17)
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label.custom_minimum_size.x = 200
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_bubble.add_child(_bubble_label)


func _build_box() -> void:
	_box = PanelContainer.new()
	var style := UIStyle.panel_style()
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	_box.add_theme_stylebox_override("panel", style)
	_box.anchor_left = 0.2
	_box.anchor_right = 0.8
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_bottom = -40
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.visible = false
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_box.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_name_label = UIStyle.label("", 18, UIStyle.GOLD)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name_label)
	_love_row = HBoxContainer.new()
	_love_row.add_theme_constant_override("separation", 8)
	_love_row.visible = false
	head.add_child(_love_row)
	_love_row.add_child(UIStyle.label("Affection", 13, LOVE_PINK))
	_love_bar = UIStyle.bar(LOVE_PINK, Vector2(UIStyle.px(160), UIStyle.px(10)))
	_love_bar.max_value = Relationships.MAX_AFFECTION
	_love_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_love_row.add_child(_love_bar)
	Relationships.changed.connect(_refresh_love)
	EventBus.affection_changed.connect(func(_id: String, _v: int) -> void: _refresh_love())
	_text = (load("res://addons/dialogue_manager/nodes/dialogue_label/dialogue_label.tscn") as PackedScene).instantiate()
	_text.add_theme_font_size_override("normal_font_size", UIStyle.px(18))
	_text.custom_minimum_size.y = 48
	_text.seconds_per_step = 0.025
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_text)
	_hint_label = UIStyle.label("", 14, UIStyle.GOLD)
	_hint_label.visible = false
	col.add_child(_hint_label)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 4)
	col.add_child(_choices)
	_continue_mark = UIStyle.label("[E]", 13, UIStyle.TEXT_DIM)
	_continue_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_continue_mark.visible = false
	col.add_child(_continue_mark)

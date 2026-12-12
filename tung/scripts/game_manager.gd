extends Node3D

const SfxManagerScript = preload("res://scripts/sfx_manager.gd")
const VisitorData = preload("res://scripts/visitor_data.gd")
const Document3D = preload("res://scripts/document_3d.gd")
const EnvironmentBuilder = preload("res://scripts/environment_builder.gd")
const VisitorBuilder = preload("res://scripts/visitor_builder.gd")
const UIOverlayScript = preload("res://scripts/ui_overlay.gd")

const INTERACT_COLLISION_LAYER: int = 2
const MAX_PARALLAX_DEG: float = 6.5

enum State {
	MENU,
	WAITING,
	APPROACHING,
	SERVING,
	INSPECTING,
	LEAVING,
	SUMMARY,
	GAMEOVER,
	VICTORY,
}

var state: State = State.MENU
var current_night: int = 1
var money: int = 0
var strikes: int = 0
var bribe_risk: int = 0
var current_visitor_index: int = 0
var visitors_tonight: Array[Dictionary] = []

var night_earned: int = 0
var night_fines: int = 0
var night_strikes: int = 0

var env_refs: Dictionary = {}
var sfx: Node = null
var ui: CanvasLayer = null

var current_visitor_node: Node3D = null
var current_passport: Node3D = null
var current_banknote: Node3D = null
var current_visitor_info: Dictionary = {}
var inspected_doc: Node3D = null
var return_state_after_inspect: State = State.WAITING

var rules_board_doc: Node3D = null
var blacklist_doc: Node3D = null

var _base_camera_rotation: Vector3 = Vector3.ZERO
var _hovered_body: StaticBody3D = null
var _lamp_timer: float = 0.0
var _lamp_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_autotest: bool = false


func _ready() -> void:
	_lamp_rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	sfx = SfxManagerScript.new()
	sfx.name = "SfxManager"
	add_child(sfx)

	env_refs = EnvironmentBuilder.build(self)
	var camera: Camera3D = env_refs["camera"]
	_base_camera_rotation = camera.rotation

	ui = UIOverlayScript.new()
	ui.name = "UIOverlay"
	add_child(ui)

	ui.start_game_pressed.connect(start_game)
	ui.next_night_pressed.connect(next_night)
	ui.restart_pressed.connect(restart_game)

	sfx.call("start_lamp_hum")

	_rebuild_rules_board()
	_rebuild_blacklist_board()

	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if "--autotest" in user_args:
		_is_autotest = true
		call_deferred("_run_autotest")
	else:
		ui.call("show_menu")


func _process(delta: float) -> void:
	if env_refs.is_empty():
		return

	_update_camera_parallax(delta)
	_update_lamp_flicker(delta)

	if _is_autotest:
		return

	if state == State.WAITING or state == State.SERVING:
		_update_hover_raycast()
	elif state == State.INSPECTING:
		_clear_hover()
		ui.call("show_hint", "[ЛКМ / ПКМ / Esc] Убрать документ")
	else:
		_clear_hover()
		ui.call("hide_hint")


func _update_camera_parallax(delta: float) -> void:
	var camera: Camera3D = env_refs["camera"]
	var target_x: float = _base_camera_rotation.x
	var target_y: float = _base_camera_rotation.y

	if state != State.INSPECTING and state != State.MENU:
		var vp_rect: Rect2 = get_viewport().get_visible_rect()
		if vp_rect.size.x > 1.0 and vp_rect.size.y > 1.0:
			var mpos: Vector2 = get_viewport().get_mouse_position()
			var nx: float = clampf((mpos.x / vp_rect.size.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny: float = clampf((mpos.y / vp_rect.size.y) * 2.0 - 1.0, -1.0, 1.0)
			target_x = _base_camera_rotation.x - ny * deg_to_rad(MAX_PARALLAX_DEG)
			target_y = _base_camera_rotation.y - nx * deg_to_rad(MAX_PARALLAX_DEG)

	camera.rotation.x = lerpf(camera.rotation.x, target_x, clampf(6.0 * delta, 0.0, 1.0))
	camera.rotation.y = lerpf(camera.rotation.y, target_y, clampf(6.0 * delta, 0.0, 1.0))


func _update_lamp_flicker(delta: float) -> void:
	_lamp_timer -= delta
	if _lamp_timer <= 0.0:
		_lamp_timer = _lamp_rng.randf_range(0.08, 0.45)
		var lamp: OmniLight3D = env_refs["lamp"]
		if _lamp_rng.randf() < 0.14:
			lamp.light_energy = _lamp_rng.randf_range(0.95, 1.30)
		else:
			lamp.light_energy = _lamp_rng.randf_range(1.58, 1.72)


func _raycast_interactive() -> StaticBody3D:
	var camera: Camera3D = env_refs["camera"]
	var world: World3D = get_world_3d()
	if world == null:
		return null
	var space_state: PhysicsDirectSpaceState3D = world.direct_space_state
	if space_state == null:
		return null

	var mpos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mpos)
	var to: Vector3 = from + camera.project_ray_normal(mpos) * 20.0
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, INTERACT_COLLISION_LAYER)
	query.collide_with_areas = true
	var res: Dictionary = space_state.intersect_ray(query)
	if res.is_empty():
		return null
	var collider: Object = res["collider"]
	if collider is StaticBody3D:
		return collider as StaticBody3D
	return null


func _is_body_clickable_now(body: StaticBody3D) -> bool:
	if body == null:
		return false
	if body.has_meta("action"):
		var act: String = String(body.get_meta("action"))
		if act == "bell":
			return state == State.WAITING
		if act == "sell" or act == "deny":
			return state == State.SERVING
		if act == "bribe":
			return state == State.SERVING and bool(current_visitor_info.get("offers_bribe", false))
	if body.has_meta("doc_type"):
		var dtype: String = String(body.get_meta("doc_type"))
		if dtype == "rules_board" or dtype == "blacklist":
			return state == State.WAITING or state == State.SERVING
		if dtype == "passport" or dtype == "banknote":
			return state == State.SERVING
	return false


func _get_hint_for_body(body: StaticBody3D) -> String:
	if body.has_meta("action"):
		var act: String = String(body.get_meta("action"))
		match act:
			"bell":
				return "[ЛКМ] Вызвать следующего"
			"sell":
				return "[ЛКМ] Продать"
			"deny":
				return "[ЛКМ] Отказать"
			"bribe":
				return "[ЛКМ] Взять взятку (+500₽)"
	if body.has_meta("doc_type"):
		var dtype: String = String(body.get_meta("doc_type"))
		match dtype:
			"passport":
				return "[ЛКМ] Осмотреть паспорт"
			"banknote":
				return "[ЛКМ] Осмотреть купюру"
			"rules_board":
				return "[ЛКМ] Читать правила"
			"blacklist":
				return "[ЛКМ] Читать чёрный список"
	return ""


func _set_body_highlight(body: StaticBody3D, active: bool) -> void:
	if body == null or not is_instance_valid(body):
		return
	if not body.has_meta("highlight_mesh"):
		return
	var mesh_inst: MeshInstance3D = body.get_meta("highlight_mesh") as MeshInstance3D
	if mesh_inst == null or not is_instance_valid(mesh_inst):
		return
	var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
	if mat == null:
		return
	var base_em: Color = Color(0.0, 0.0, 0.0)
	if body.has_meta("base_emission"):
		base_em = body.get_meta("base_emission")
	if active:
		mat.emission_enabled = true
		mat.emission = base_em + Color(0.28, 0.25, 0.14)
	else:
		if base_em == Color(0.0, 0.0, 0.0):
			mat.emission_enabled = false
		else:
			mat.emission_enabled = true
			mat.emission = base_em


func _clear_hover() -> void:
	if _hovered_body != null:
		_set_body_highlight(_hovered_body, false)
		_hovered_body = null


func _update_hover_raycast() -> void:
	var hit: StaticBody3D = _raycast_interactive()
	if not _is_body_clickable_now(hit):
		hit = null
	if hit != _hovered_body:
		_clear_hover()
		_hovered_body = hit
		if _hovered_body != null:
			_set_body_highlight(_hovered_body, true)
	if _hovered_body != null:
		ui.call("show_hint", _get_hint_for_body(_hovered_body))
	else:
		ui.call("hide_hint")


func _unhandled_input(event: InputEvent) -> void:
	if _is_autotest:
		return

	if state == State.INSPECTING:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				_return_inspected_document()
				get_viewport().set_input_as_handled()
		elif event is InputEventKey:
			var ek: InputEventKey = event as InputEventKey
			if ek.pressed and ek.keycode == KEY_ESCAPE:
				_return_inspected_document()
				get_viewport().set_input_as_handled()
		return

	if state == State.WAITING or state == State.SERVING:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				var hit: StaticBody3D = _raycast_interactive()
				if _is_body_clickable_now(hit):
					_handle_body_click(hit)
					get_viewport().set_input_as_handled()


func _handle_body_click(body: StaticBody3D) -> void:
	if body.has_meta("action"):
		var act: String = String(body.get_meta("action"))
		match act:
			"bell":
				_animate_button_press(body)
				call_next_visitor()
			"sell":
				_animate_button_press(body)
				process_decision(true)
			"deny":
				_animate_button_press(body)
				process_decision(false)
			"bribe":
				_animate_button_press(body)
				take_bribe()
		return

	if body.has_meta("doc_root"):
		var doc_root: Node3D = body.get_meta("doc_root") as Node3D
		if doc_root != null:
			_inspect_document(doc_root)


func _animate_button_press(body: StaticBody3D) -> void:
	var orig_y: float = body.position.y
	var tw: Tween = body.create_tween()
	tw.tween_property(body, "position:y", orig_y - 0.012, 0.06)
	tw.tween_property(body, "position:y", orig_y, 0.09)


func _inspect_document(doc: Node3D) -> void:
	if state == State.INSPECTING or inspected_doc != null:
		return
	return_state_after_inspect = state
	state = State.INSPECTING
	inspected_doc = doc
	_clear_hover()
	sfx.call("play_paper")
	var camera: Camera3D = env_refs["camera"]
	Document3D.inspect_document(doc, camera)


func _return_inspected_document() -> void:
	if inspected_doc == null:
		state = return_state_after_inspect
		return
	var doc: Node3D = inspected_doc
	inspected_doc = null
	sfx.call("play_paper")
	var tw: Tween = Document3D.return_document(doc)
	tw.finished.connect(func() -> void:
		if state == State.INSPECTING:
			state = return_state_after_inspect
	)


func start_game() -> void:
	_cleanup_visitor()
	money = 0
	strikes = 0
	bribe_risk = 0
	current_night = 1
	ui.call("hide_menu")
	ui.call("hide_gameover")
	ui.call("hide_victory")
	ui.call("hide_summary")
	ui.call("hide_violation")
	start_night()


func restart_game() -> void:
	start_game()


func start_night() -> void:
	_cleanup_visitor()
	visitors_tonight = VisitorData.get_visitors_for_night(current_night)
	current_visitor_index = 0
	night_earned = 0
	night_fines = 0
	night_strikes = 0

	ui.call("update_night", current_night)
	ui.call("update_money", money)
	ui.call("update_strikes", strikes)
	_set_clock("00:15")
	_set_bribe_button_visible(false)

	_rebuild_rules_board()
	_rebuild_blacklist_board()
	state = State.WAITING


func _rebuild_rules_board() -> void:
	if rules_board_doc != null and is_instance_valid(rules_board_doc):
		if inspected_doc == rules_board_doc:
			inspected_doc = null
		rules_board_doc.queue_free()
		rules_board_doc = null
	rules_board_doc = Document3D.create_rules_board(current_night, self)
	var anchor: Node3D = env_refs["rules_anchor"]
	rules_board_doc.global_transform = anchor.global_transform
	rules_board_doc.set_meta("home_transform", rules_board_doc.global_transform)


func _rebuild_blacklist_board() -> void:
	if blacklist_doc != null and is_instance_valid(blacklist_doc):
		if inspected_doc == blacklist_doc:
			inspected_doc = null
		blacklist_doc.queue_free()
		blacklist_doc = null
	var surnames: Array[String] = VisitorData.get_blacklist()
	blacklist_doc = Document3D.create_blacklist(surnames, self)
	var anchor: Node3D = env_refs["blacklist_anchor"]
	blacklist_doc.global_transform = anchor.global_transform
	blacklist_doc.set_meta("home_transform", blacklist_doc.global_transform)

	var show_bl: bool = current_night >= 3
	blacklist_doc.visible = show_bl
	var body: StaticBody3D = blacklist_doc.get_meta("body") as StaticBody3D
	if body != null:
		body.collision_layer = INTERACT_COLLISION_LAYER if show_bl else 0


func _set_clock(hhmm: String) -> void:
	var lbl: Label3D = env_refs["clock_label"]
	lbl.text = hhmm


func _set_bribe_button_visible(show: bool) -> void:
	var btn: StaticBody3D = env_refs["bribe_button"]
	btn.visible = show
	btn.collision_layer = INTERACT_COLLISION_LAYER if show else 0


func _flash_register_indicator(col: Color) -> void:
	var ind: MeshInstance3D = env_refs["reg_indicator"]
	var mat: StandardMaterial3D = ind.material_override as StandardMaterial3D
	if mat == null:
		return
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	var tw: Tween = create_tween()
	tw.tween_property(mat, "emission", Color(0.15, 0.40, 0.20), 0.5)
	tw.parallel().tween_property(mat, "emission_energy_multiplier", 1.0, 0.5)


func call_next_visitor() -> void:
	if state != State.WAITING:
		return
	if current_visitor_index >= visitors_tonight.size():
		_end_night()
		return

	sfx.call("play_bell")
	state = State.APPROACHING

	current_visitor_info = visitors_tonight[current_visitor_index]
	_set_clock(String(current_visitor_info["arrival_time"]))

	var spawn_node: Node3D = env_refs["visitor_spawn"]
	var stop_node: Node3D = env_refs["visitor_stop"]

	current_visitor_node = VisitorBuilder.build(current_visitor_info, self)
	var tw: Tween = VisitorBuilder.animate_approach(current_visitor_node, spawn_node.position, stop_node.position)
	tw.finished.connect(_on_visitor_arrived)


func _on_visitor_arrived() -> void:
	if state != State.APPROACHING:
		return

	# Check if early inspector catches bribe risk >= 2
	if bool(current_visitor_info.get("is_inspector", false)) and bribe_risk >= 2:
		money = maxi(0, money - 300)
		night_fines += 300
		strikes += 1
		night_strikes += 1
		bribe_risk = 0
		sfx.call("play_buzzer")
		ui.call("flash_red")
		_flash_register_indicator(Color(1.0, 0.15, 0.15))
		ui.call("show_violation", "ПРОВЕРКА ИНСПЕКТОРА: Выявлены взятки (-300₽, +1 замечание)")
		ui.call("update_money", money)
		ui.call("update_strikes", strikes)
		if strikes >= 3:
			_trigger_game_over()
			return

	_spawn_tray_documents()
	ui.call("show_dialogue", String(current_visitor_info["item"]), String(current_visitor_info["line"]))
	_set_bribe_button_visible(bool(current_visitor_info.get("offers_bribe", false)))
	state = State.SERVING


func _spawn_tray_documents() -> void:
	sfx.call("play_paper")
	var passport_dict: Dictionary = current_visitor_info["passport"]
	current_passport = Document3D.create_passport(passport_dict, self)
	current_passport.position = Vector3(-0.14, 0.930, -1.03)
	current_passport.rotation = Vector3(-PI * 0.5, 0.08, 0.0)
	current_passport.set_meta("home_transform", current_passport.global_transform)

	var bill_dict: Dictionary = current_visitor_info["bill"]
	current_banknote = Document3D.create_banknote(bill_dict, self)
	current_banknote.position = Vector3(0.14, 0.928, -1.02)
	current_banknote.rotation = Vector3(-PI * 0.5, -0.07, 0.0)
	current_banknote.set_meta("home_transform", current_banknote.global_transform)


func take_bribe() -> void:
	if state != State.SERVING:
		return
	if not bool(current_visitor_info.get("offers_bribe", false)):
		return

	money += 500
	night_earned += 500
	bribe_risk += 1
	sfx.call("play_cash")
	ui.call("flash_gold")
	_flash_register_indicator(Color(1.0, 0.80, 0.20))
	ui.call("update_money", money)

	if bribe_risk >= 2:
		_prioritize_inspector_if_waiting()

	_finish_current_visitor()


func _prioritize_inspector_if_waiting() -> void:
	var times: Array[String] = ["00:15", "01:05", "01:55", "02:45", "03:35"]
	for i: int in range(current_visitor_index + 1, visitors_tonight.size()):
		var v: Dictionary = visitors_tonight[i]
		if bool(v.get("is_inspector", false)):
			var insp: Dictionary = visitors_tonight[i].duplicate(true)
			visitors_tonight.remove_at(i)
			visitors_tonight.insert(current_visitor_index + 1, insp)
			for j: int in range(visitors_tonight.size()):
				if j < times.size():
					visitors_tonight[j]["arrival_time"] = times[j]
			break


func process_decision(approved: bool) -> void:
	if state != State.SERVING:
		return

	var eval_res: Dictionary = VisitorData.evaluate(current_visitor_info, current_night)
	var should_approve: bool = bool(eval_res["ok"])
	var eval_reason: String = String(eval_res["reason"])
	var is_inspector: bool = bool(current_visitor_info.get("is_inspector", false))

	if approved == should_approve:
		money += 150
		night_earned += 150
		sfx.call("play_cash")
		ui.call("flash_green")
		_flash_register_indicator(Color(0.20, 1.0, 0.35))
	else:
		var fine: int = 200 if is_inspector else 100
		var strike_add: int = 2 if is_inspector else 1
		money = maxi(0, money - fine)
		night_fines += fine
		strikes += strike_add
		night_strikes += strike_add
		sfx.call("play_buzzer")
		ui.call("flash_red")
		_flash_register_indicator(Color(1.0, 0.15, 0.15))

		var msg: String = ""
		if approved and not should_approve:
			msg = eval_reason
		elif is_inspector:
			msg = "ОШИБКА (ИНСПЕКТОР): Отказано проверяющему без нарушений! (-200₽, +2 замечания)"
		else:
			msg = "ОШИБКА: Отказано клиенту без нарушений!"
		ui.call("show_violation", msg)

	ui.call("update_money", money)
	ui.call("update_strikes", strikes)

	if strikes >= 3:
		_trigger_game_over()
		return

	_finish_current_visitor()


func _finish_current_visitor() -> void:
	state = State.LEAVING
	_clear_hover()
	_set_bribe_button_visible(false)
	ui.call("hide_dialogue")

	if current_passport != null and is_instance_valid(current_passport):
		current_passport.queue_free()
		current_passport = null
	if current_banknote != null and is_instance_valid(current_banknote):
		current_banknote.queue_free()
		current_banknote = null

	current_visitor_index += 1
	var exit_node: Node3D = env_refs["visitor_exit"]

	if current_visitor_node != null and is_instance_valid(current_visitor_node):
		var leaving_node: Node3D = current_visitor_node
		current_visitor_node = null
		var tw: Tween = VisitorBuilder.animate_leave(leaving_node, exit_node.position)
		tw.finished.connect(func() -> void:
			if is_instance_valid(leaving_node):
				leaving_node.queue_free()
			_after_visitor_left()
		)
	else:
		_after_visitor_left()


func _after_visitor_left() -> void:
	if state == State.GAMEOVER:
		return
	if current_visitor_index >= visitors_tonight.size():
		_end_night()
	else:
		state = State.WAITING


func _end_night() -> void:
	_set_clock("05:00")
	var bonus: int = 50 if night_strikes == 0 else 0
	money += bonus
	ui.call("update_money", money)
	state = State.SUMMARY
	ui.call("show_summary", current_night, night_earned, night_fines, bonus, money)


func next_night() -> void:
	ui.call("hide_summary")
	current_night += 1
	if current_night > 3:
		state = State.VICTORY
		ui.call("show_victory", money)
	else:
		start_night()


func _trigger_game_over() -> void:
	state = State.GAMEOVER
	_cleanup_visitor()
	ui.call("show_gameover", money)


func _cleanup_visitor() -> void:
	_clear_hover()
	_set_bribe_button_visible(false)
	ui.call("hide_dialogue")
	inspected_doc = null
	if current_visitor_node != null and is_instance_valid(current_visitor_node):
		current_visitor_node.queue_free()
		current_visitor_node = null
	if current_passport != null and is_instance_valid(current_passport):
		current_passport.queue_free()
		current_passport = null
	if current_banknote != null and is_instance_valid(current_banknote):
		current_banknote.queue_free()
		current_banknote = null
	current_visitor_info = {}


func _run_autotest() -> void:
	print("[AUTOTEST] Starting full verification...")
	var all_visitors: Array[Dictionary] = VisitorData.get_all_visitors()
	print("[AUTOTEST] Total visitors defined: ", all_visitors.size())
	if all_visitors.size() < 15:
		push_error("[AUTOTEST] Expected at least 15 visitors, got %d" % all_visitors.size())
		get_tree().quit(1)
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42

	start_game()
	for n: int in range(1, 4):
		current_night = n
		start_night()
		var night_list: Array[Dictionary] = VisitorData.get_visitors_for_night(n)
		if night_list.size() != 5:
			push_error("[AUTOTEST] Night %d expected 5 visitors, got %d!" % [n, night_list.size()])
			get_tree().quit(1)
			return

		var valid_count: int = 0
		var invalid_count: int = 0

		for idx: int in range(night_list.size()):
			var v: Dictionary = visitors_tonight[current_visitor_index]
			var ev: Dictionary = VisitorData.evaluate(v, n)
			var ok: bool = bool(ev["ok"])
			if ok:
				valid_count += 1
			else:
				invalid_count += 1

			# Drive real state machine without waiting full tween durations
			state = State.WAITING
			call_next_visitor()
			_on_visitor_arrived()

			# Exercise inspect & return on passport and rules board
			if current_passport != null:
				var camera: Camera3D = env_refs["camera"]
				Document3D.inspect_document(current_passport, camera)
				Document3D.return_document(current_passport)
			if rules_board_doc != null:
				var camera: Camera3D = env_refs["camera"]
				Document3D.inspect_document(rules_board_doc, camera)
				Document3D.return_document(rules_board_doc)

			# Exercise random decision (including occasional bribe)
			if bool(v.get("offers_bribe", false)) and rng.randf() < 0.5:
				take_bribe()
				print("[AUTOTEST] N%d #%d %s | ok=%s | decision=BRIBE | risk=%d" % [
					n, idx + 1, String(v["id"]), str(ok), bribe_risk
				])
			else:
				var decision: bool = rng.randf() > 0.5
				process_decision(decision)
				var match_str: String = "CORRECT" if (decision == ok) else "WRONG"
				print("[AUTOTEST] N%d #%d %s | ok=%s | decision=%s (%s) | reason=%s" % [
					n, idx + 1, String(v["id"]), str(ok), str(decision), match_str, String(ev["reason"])
				])

			# Keep autotest running through all 3 nights even if random mistakes hit 3 strikes
			if state == State.GAMEOVER:
				strikes = 0
				ui.call("hide_gameover")
				ui.call("update_strikes", strikes)
				current_visitor_index += 1
			else:
				_cleanup_visitor()

		if valid_count == 0 or invalid_count == 0:
			push_error("[AUTOTEST] Night %d lacks valid (%d) or invalid (%d) visitors!" % [n, valid_count, invalid_count])
			get_tree().quit(1)
			return

		_end_night()
		print("[AUTOTEST] Night %d OK: valid=%d, invalid=%d, money=%d" % [n, valid_count, invalid_count, money])
		if n < 3:
			ui.call("hide_summary")

	# Verify evaluate() on all 15 defined visitors directly too
	for v_item: Dictionary in all_visitors:
		var ev_res: Dictionary = VisitorData.evaluate(v_item, int(v_item["night"]))
		if not ev_res.has("ok") or not ev_res.has("reason"):
			push_error("[AUTOTEST] Invalid evaluate() result for %s" % String(v_item["id"]))
			get_tree().quit(1)
			return

	# Verify 3D raycast hits bell, sell, deny, rules_board, blacklist, passport, banknote cleanly
	await get_tree().physics_frame
	current_night = 3
	start_night()
	state = State.WAITING
	call_next_visitor()
	_on_visitor_arrived()
	await get_tree().physics_frame

	var camera: Camera3D = env_refs["camera"]
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var targets: Array[Node3D] = [
		env_refs["bell_button"] as Node3D,
		env_refs["sell_button"] as Node3D,
		env_refs["deny_button"] as Node3D,
		rules_board_doc,
		blacklist_doc,
		current_passport,
		current_banknote,
	]
	for t: Node3D in targets:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			camera.global_position,
			t.global_position + (t.global_position - camera.global_position).normalized() * 0.25,
			INTERACT_COLLISION_LAYER
		)
		var r: Dictionary = space_state.intersect_ray(q)
		if r.is_empty():
			push_error("[AUTOTEST] Raycast missed target: %s" % t.name)
			get_tree().quit(1)
			return
	print("[AUTOTEST] 3D raycast check passed for all 7 interactive targets.")

	# Verify bribe risk >= 2 brings inspector early and applies fine
	_cleanup_visitor()
	start_game()
	bribe_risk = 1
	current_night = 3
	start_night()
	state = State.WAITING
	call_next_visitor()
	_on_visitor_arrived()
	process_decision(true) # #0 valid
	_cleanup_visitor()
	state = State.WAITING
	call_next_visitor()
	_on_visitor_arrived()
	take_bribe() # #1 series_xx bribe -> risk becomes 2, inspector moves to #2
	_cleanup_visitor()
	state = State.WAITING
	call_next_visitor()
	var next_is_insp: bool = bool(current_visitor_info.get("is_inspector", false))
	if not next_is_insp:
		push_error("[AUTOTEST] Expected early inspector when bribe_risk >= 2!")
		get_tree().quit(1)
		return
	var strikes_before: int = strikes
	_on_visitor_arrived()
	if strikes != strikes_before + 1:
		push_error("[AUTOTEST] Expected early inspector bribe penalty (+1 strike)!")
		get_tree().quit(1)
		return
	print("[AUTOTEST] Bribe risk & early inspector check passed.")

	# Finish victory assertion cleanly
	_cleanup_visitor()
	current_night = 3
	_end_night()
	next_night()
	if state != State.VICTORY:
		push_error("[AUTOTEST] Expected State.VICTORY after Night 3, got %d" % state)
		get_tree().quit(1)
		return

	await get_tree().process_frame
	await get_tree().process_frame
	print("[AUTOTEST] All checks passed! Final money=%d" % money)
	get_tree().quit(0)

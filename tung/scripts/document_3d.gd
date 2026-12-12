extends RefCounted

const INTERACT_COLLISION_LAYER: int = 2


static func _setup_viewport_texture(parent: Node3D, vp_size: Vector2i, bg_color: Color) -> Dictionary:
	var vp: SubViewport = SubViewport.new()
	vp.size = vp_size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(vp)

	var root: Control = Control.new()
	root.size = Vector2(vp_size.x, vp_size.y)
	root.custom_minimum_size = Vector2(vp_size.x, vp_size.y)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp.add_child(root)

	var bg: ColorRect = ColorRect.new()
	bg.color = bg_color
	bg.size = Vector2(vp_size.x, vp_size.y)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.size = Vector2(vp_size.x, vp_size.y)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	return {
		"viewport": vp,
		"root": root,
		"bg": bg,
		"vbox": vbox,
	}


static func _add_label(parent: Control, text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)
	return lbl


static func _build_card_meshes(doc_root: Node3D, size_3d: Vector3, frame_color: Color, vp: SubViewport, doc_type: String) -> StaticBody3D:
	var back_mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var back_box: BoxMesh = BoxMesh.new()
	back_box.size = size_3d
	back_mesh_inst.mesh = back_box

	var back_mat: StandardMaterial3D = StandardMaterial3D.new()
	back_mat.albedo_color = frame_color
	back_mat.roughness = 0.75
	back_mesh_inst.material_override = back_mat
	doc_root.add_child(back_mesh_inst)

	var face_inst: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size_3d.x * 0.94, size_3d.y * 0.92)
	face_inst.mesh = quad
	face_inst.position = Vector3(0.0, 0.0, size_3d.z * 0.5 + 0.001)

	var face_mat: StandardMaterial3D = StandardMaterial3D.new()
	face_mat.albedo_texture = vp.get_texture()
	face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face_inst.material_override = face_mat
	doc_root.add_child(face_inst)

	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = INTERACT_COLLISION_LAYER
	body.collision_mask = 0
	var col: CollisionShape3D = CollisionShape3D.new()
	var col_box: BoxShape3D = BoxShape3D.new()
	col_box.size = Vector3(size_3d.x + 0.02, size_3d.y + 0.02, maxf(size_3d.z + 0.03, 0.04))
	col.shape = col_box
	body.add_child(col)
	doc_root.add_child(body)

	body.set_meta("doc_root", doc_root)
	body.set_meta("doc_type", doc_type)
	body.set_meta("highlight_mesh", back_mesh_inst)
	body.set_meta("base_emission", Color(0.0, 0.0, 0.0))

	doc_root.set_meta("doc_type", doc_type)
	doc_root.set_meta("body", body)
	return body


static func create_passport(passport_data: Dictionary, parent: Node3D) -> Node3D:
	var doc_root: Node3D = Node3D.new()
	doc_root.name = "Passport3D"
	parent.add_child(doc_root)

	var vp_info: Dictionary = _setup_viewport_texture(doc_root, Vector2i(660, 460), Color(0.95, 0.91, 0.84))
	var vp: SubViewport = vp_info["viewport"]
	var root: Control = vp_info["root"]
	var vbox: VBoxContainer = vp_info["vbox"]

	var top_strip: ColorRect = ColorRect.new()
	top_strip.color = Color(0.45, 0.08, 0.10)
	top_strip.size = Vector2(660, 62)
	top_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_strip)
	root.move_child(top_strip, 1)

	_add_label(vbox, "ПАСПОРТ ГРАЖДАНИНА", 34, Color(0.98, 0.90, 0.65), HORIZONTAL_ALIGNMENT_CENTER, false)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	var full_name: String = String(passport_data["full_name"])
	var birth_date: String = String(passport_data["birth_date"])
	var valid_until: String = String(passport_data["valid_until"])
	var number: String = String(passport_data["number"])
	var marks: String = String(passport_data["marks"])

	_add_label(vbox, "ФИО: " + full_name, 30, Color(0.10, 0.10, 0.12))
	_add_label(vbox, "Дата рождения: " + birth_date, 28, Color(0.15, 0.15, 0.18))
	_add_label(vbox, "Действителен до: " + valid_until, 28, Color(0.15, 0.15, 0.18))
	_add_label(vbox, "Номер: " + number, 28, Color(0.25, 0.12, 0.12))
	_add_label(vbox, "Приметы: " + marks, 29, Color(0.08, 0.22, 0.42))

	_build_card_meshes(doc_root, Vector3(0.21, 0.15, 0.008), Color(0.42, 0.07, 0.09), vp, "passport")
	return doc_root


static func create_banknote(bill_data: Dictionary, parent: Node3D) -> Node3D:
	var doc_root: Node3D = Node3D.new()
	doc_root.name = "Banknote3D"
	parent.add_child(doc_root)

	var amount: int = int(bill_data["amount"])
	var currency_text: String = String(bill_data["currency_text"])
	var series: String = String(bill_data["series"])

	var bg_col: Color = Color(0.75, 0.84, 0.72)
	if amount >= 1000:
		bg_col = Color(0.68, 0.82, 0.80)
	elif amount >= 500:
		bg_col = Color(0.79, 0.75, 0.84)
	elif amount == 100:
		bg_col = Color(0.86, 0.82, 0.70)

	var vp_info: Dictionary = _setup_viewport_texture(doc_root, Vector2i(640, 300), bg_col)
	var vp: SubViewport = vp_info["viewport"]
	var root: Control = vp_info["root"]
	var vbox: VBoxContainer = vp_info["vbox"]

	var border: ReferenceRect = ReferenceRect.new()
	border.size = Vector2(616, 276)
	border.position = Vector2(12, 12)
	border.border_color = Color(0.15, 0.28, 0.18)
	border.border_width = 5.0
	border.editor_only = false
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(border)

	_add_label(vbox, "БИЛЕТ БАНКА", 28, Color(0.14, 0.22, 0.16), HORIZONTAL_ALIGNMENT_CENTER, false)
	_add_label(vbox, "%d %s" % [amount, currency_text], 46, Color(0.06, 0.14, 0.08), HORIZONTAL_ALIGNMENT_CENTER, false)
	_add_label(vbox, "Серия: " + series, 36, Color(0.45, 0.08, 0.08), HORIZONTAL_ALIGNMENT_CENTER, false)

	_build_card_meshes(doc_root, Vector3(0.20, 0.095, 0.004), Color(0.18, 0.28, 0.20), vp, "banknote")
	return doc_root


static func create_rules_board(night: int, parent: Node3D) -> Node3D:
	var doc_root: Node3D = Node3D.new()
	doc_root.name = "RulesBoard3D"
	parent.add_child(doc_root)

	var vp_info: Dictionary = _setup_viewport_texture(doc_root, Vector2i(780, 560), Color(0.92, 0.89, 0.78))
	var vp: SubViewport = vp_info["viewport"]
	var vbox: VBoxContainer = vp_info["vbox"]

	_add_label(vbox, "ПРАВИЛА СМЕНЫ (НОЧЬ %d)" % night, 34, Color(0.55, 0.08, 0.08), HORIZONTAL_ALIGNMENT_CENTER, false)
	_add_label(vbox, "Сегодня: 14.03.2026", 28, Color(0.15, 0.15, 0.15), HORIZONTAL_ALIGNMENT_CENTER, false)
	_add_label(vbox, "1. Энергетики и сигареты — строго с 18 лет.", 28, Color(0.10, 0.10, 0.12))
	_add_label(vbox, "2. Паспорт не должен быть просрочен.", 28, Color(0.10, 0.10, 0.12))

	if night >= 2:
		_add_label(vbox, "3. После 02:00 в капюшонах НЕ ПРОДАВАТЬ ничего.", 28, Color(0.12, 0.16, 0.45))
		_add_label(vbox, "4. Купюры: только «РУБЛЕЙ», серия АА или БВ.", 28, Color(0.12, 0.16, 0.45))

	if night >= 3:
		_add_label(vbox, "5. Сверяй внешность с графой «Приметы».", 28, Color(0.45, 0.10, 0.10))
		_add_label(vbox, "6. Сверь фамилию с ЧЁРНЫМ СПИСКОМ.", 28, Color(0.45, 0.10, 0.10))

	_build_card_meshes(doc_root, Vector3(0.76, 0.56, 0.025), Color(0.28, 0.19, 0.12), vp, "rules_board")
	return doc_root


static func create_blacklist(surnames: Array[String], parent: Node3D) -> Node3D:
	var doc_root: Node3D = Node3D.new()
	doc_root.name = "BlacklistBoard3D"
	parent.add_child(doc_root)

	var vp_info: Dictionary = _setup_viewport_texture(doc_root, Vector2i(500, 380), Color(0.95, 0.85, 0.85))
	var vp: SubViewport = vp_info["viewport"]
	var vbox: VBoxContainer = vp_info["vbox"]

	_add_label(vbox, "ЧЁРНЫЙ СПИСОК", 36, Color(0.68, 0.04, 0.04), HORIZONTAL_ALIGNMENT_CENTER, false)
	_add_label(vbox, "Ничего не продавать:", 28, Color(0.20, 0.05, 0.05), HORIZONTAL_ALIGNMENT_CENTER)

	for i: int in range(surnames.size()):
		var s: String = String(surnames[i])
		_add_label(vbox, "%d. %s" % [i + 1, s], 36, Color(0.08, 0.08, 0.10), HORIZONTAL_ALIGNMENT_LEFT, false)

	_build_card_meshes(doc_root, Vector3(0.44, 0.34, 0.016), Color(0.45, 0.08, 0.08), vp, "blacklist")
	return doc_root


static func inspect_document(doc: Node3D, camera: Camera3D) -> Tween:
	if not doc.has_meta("home_transform"):
		doc.set_meta("home_transform", doc.global_transform)

	var doc_type: String = String(doc.get_meta("doc_type", ""))
	var dist: float = 0.25
	if doc_type == "rules_board":
		dist = 0.62
	elif doc_type == "blacklist":
		dist = 0.44
	elif doc_type == "banknote":
		dist = 0.23

	var target_pos: Vector3 = camera.global_position - camera.global_basis.z * dist
	var target_tf: Transform3D = Transform3D(camera.global_basis, target_pos)

	var tw: Tween = doc.create_tween()
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(doc, "global_transform", target_tf, 0.32)
	return tw


static func return_document(doc: Node3D) -> Tween:
	var home_tf: Transform3D = doc.global_transform
	if doc.has_meta("home_transform"):
		home_tf = doc.get_meta("home_transform")

	var tw: Tween = doc.create_tween()
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(doc, "global_transform", home_tf, 0.28)
	return tw

extends RefCounted


static func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, pos: Vector3, radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = radius
	sp.height = radius * 2.0
	sp.radial_segments = 12
	sp.rings = 8
	mi.mesh = sp
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _add_cylinder(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, mat: StandardMaterial3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func build(v: Dictionary, parent: Node3D) -> Node3D:
	var look: Dictionary = v["look"]
	var jacket_color: Color = look["jacket_color"]
	var has_hood: bool = bool(look["hood"])
	var has_glasses: bool = bool(look["glasses"])
	var has_mustache: bool = bool(look["mustache"])
	var has_scarf: bool = bool(look["scarf"])
	var has_hat: bool = bool(look["hat"])

	var root: Node3D = Node3D.new()
	root.name = "Visitor_" + String(v["id"])
	parent.add_child(root)

	var body_pivot: Node3D = Node3D.new()
	body_pivot.name = "BodyPivot"
	root.add_child(body_pivot)

	var skin_mat: StandardMaterial3D = _make_mat(Color(0.86, 0.70, 0.58), 0.75)
	var jacket_mat: StandardMaterial3D = _make_mat(jacket_color, 0.85)
	var pants_mat: StandardMaterial3D = _make_mat(Color(0.12, 0.13, 0.17), 0.9)
	var white_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.95, 0.95), 0.3)
	var pupil_mat: StandardMaterial3D = _make_mat(Color(0.06, 0.06, 0.08), 0.2)

	# Legs
	_add_cylinder(body_pivot, Vector3(-0.11, 0.36, 0.0), 0.08, 0.075, 0.72, pants_mat)
	_add_cylinder(body_pivot, Vector3(0.11, 0.36, 0.0), 0.08, 0.075, 0.72, pants_mat)

	# Torso (CapsuleMesh)
	var torso_mi: MeshInstance3D = MeshInstance3D.new()
	var torso_cap: CapsuleMesh = CapsuleMesh.new()
	torso_cap.radius = 0.22
	torso_cap.height = 0.74
	torso_cap.radial_segments = 10
	torso_mi.mesh = torso_cap
	torso_mi.material_override = jacket_mat
	torso_mi.position = Vector3(0.0, 1.06, 0.0)
	torso_mi.scale = Vector3(1.1, 1.0, 0.78)
	body_pivot.add_child(torso_mi)

	# Arms
	_add_cylinder(body_pivot, Vector3(-0.29, 1.08, 0.06), 0.065, 0.055, 0.52, jacket_mat, Vector3(-0.22, 0.0, 0.10))
	_add_cylinder(body_pivot, Vector3(0.29, 1.08, 0.06), 0.065, 0.055, 0.52, jacket_mat, Vector3(-0.22, 0.0, -0.10))
	# Hands
	_add_sphere(body_pivot, Vector3(-0.31, 0.84, 0.12), 0.055, skin_mat)
	_add_sphere(body_pivot, Vector3(0.31, 0.84, 0.12), 0.055, skin_mat)

	# Neck
	_add_cylinder(body_pivot, Vector3(0.0, 1.41, 0.0), 0.065, 0.075, 0.12, skin_mat)

	# Head
	_add_sphere(body_pivot, Vector3(0.0, 1.56, 0.0), 0.165, skin_mat)

	# Eyes facing +Z (toward kiosk window)
	_add_sphere(body_pivot, Vector3(-0.056, 1.58, 0.138), 0.025, white_mat)
	_add_sphere(body_pivot, Vector3(0.056, 1.58, 0.138), 0.025, white_mat)
	_add_sphere(body_pivot, Vector3(-0.056, 1.58, 0.157), 0.012, pupil_mat)
	_add_sphere(body_pivot, Vector3(0.056, 1.58, 0.157), 0.012, pupil_mat)

	# Nose & mouth
	_add_box(body_pivot, Vector3(0.0, 1.535, 0.165), Vector3(0.028, 0.042, 0.03), skin_mat)
	_add_box(body_pivot, Vector3(0.0, 1.465, 0.152), Vector3(0.055, 0.012, 0.012), _make_mat(Color(0.38, 0.18, 0.18)))

	# Accessories synced strictly with look
	if has_mustache:
		var must_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.11, 0.08), 0.9)
		_add_box(body_pivot, Vector3(-0.028, 1.495, 0.164), Vector3(0.055, 0.022, 0.024), must_mat, Vector3(0.0, 0.0, 0.15))
		_add_box(body_pivot, Vector3(0.028, 1.495, 0.164), Vector3(0.055, 0.022, 0.024), must_mat, Vector3(0.0, 0.0, -0.15))

	if has_glasses:
		var frame_mat: StandardMaterial3D = _make_mat(Color(0.05, 0.05, 0.06), 0.3, 0.4)
		var lens_mat: StandardMaterial3D = _make_mat(Color(0.03, 0.03, 0.05), 0.1, 0.5)
		_add_box(body_pivot, Vector3(-0.062, 1.58, 0.172), Vector3(0.082, 0.052, 0.014), lens_mat)
		_add_box(body_pivot, Vector3(0.062, 1.58, 0.172), Vector3(0.082, 0.052, 0.014), lens_mat)
		_add_box(body_pivot, Vector3(0.0, 1.588, 0.172), Vector3(0.05, 0.012, 0.014), frame_mat)
		_add_box(body_pivot, Vector3(-0.11, 1.585, 0.11), Vector3(0.01, 0.012, 0.13), frame_mat)
		_add_box(body_pivot, Vector3(0.11, 1.585, 0.11), Vector3(0.01, 0.012, 0.13), frame_mat)

	if has_scarf:
		var scarf_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.22, 0.18), 0.95)
		_add_cylinder(body_pivot, Vector3(0.0, 1.40, 0.0), 0.135, 0.145, 0.11, scarf_mat)
		_add_box(body_pivot, Vector3(0.07, 1.24, 0.16), Vector3(0.075, 0.24, 0.035), scarf_mat, Vector3(-0.1, 0.0, 0.05))

	if has_hood:
		var hood_col: Color = jacket_color.darkened(0.18)
		var hood_mat: StandardMaterial3D = _make_mat(hood_col, 0.9)
		# Back, top, and sides around head leaving face opening in front (+Z)
		_add_box(body_pivot, Vector3(0.0, 1.59, -0.045), Vector3(0.39, 0.39, 0.27), hood_mat)
		_add_box(body_pivot, Vector3(0.0, 1.76, 0.06), Vector3(0.39, 0.07, 0.23), hood_mat)
		_add_box(body_pivot, Vector3(-0.175, 1.58, 0.07), Vector3(0.06, 0.36, 0.21), hood_mat)
		_add_box(body_pivot, Vector3(0.175, 1.58, 0.07), Vector3(0.06, 0.36, 0.21), hood_mat)
	elif has_hat:
		var hat_mat: StandardMaterial3D = _make_mat(Color(0.26, 0.20, 0.16), 0.92)
		_add_cylinder(body_pivot, Vector3(0.0, 1.72, 0.0), 0.16, 0.175, 0.14, hat_mat)
		# Visor / cap brim facing +Z
		_add_box(body_pivot, Vector3(0.0, 1.67, 0.15), Vector3(0.24, 0.022, 0.14), hat_mat, Vector3(0.12, 0.0, 0.0))

	root.set_meta("body_pivot", body_pivot)
	return root


static func animate_approach(visitor: Node3D, from_pos: Vector3, to_pos: Vector3) -> Tween:
	visitor.position = from_pos
	var body_pivot: Node3D = visitor.get_meta("body_pivot") as Node3D

	var tw: Tween = visitor.create_tween()
	tw.tween_property(visitor, "position", to_pos, 1.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if body_pivot != null:
		var bob_tw: Tween = visitor.create_tween()
		for i: int in range(3):
			bob_tw.tween_property(body_pivot, "position:y", 0.055, 0.24).set_trans(Tween.TRANS_SINE)
			bob_tw.parallel().tween_property(body_pivot, "rotation:z", 0.05 if i % 2 == 0 else -0.05, 0.24).set_trans(Tween.TRANS_SINE)
			bob_tw.tween_property(body_pivot, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
			bob_tw.parallel().tween_property(body_pivot, "rotation:z", 0.0, 0.24).set_trans(Tween.TRANS_SINE)

	return tw


static func animate_leave(visitor: Node3D, to_pos: Vector3) -> Tween:
	var body_pivot: Node3D = visitor.get_meta("body_pivot") as Node3D
	var tw: Tween = visitor.create_tween()
	tw.tween_property(visitor, "rotation:y", -1.1, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(visitor, "position", to_pos, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	if body_pivot != null:
		var bob_tw: Tween = visitor.create_tween()
		for i: int in range(2):
			bob_tw.tween_property(body_pivot, "position:y", 0.05, 0.25).set_trans(Tween.TRANS_SINE)
			bob_tw.tween_property(body_pivot, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_SINE)

	return tw

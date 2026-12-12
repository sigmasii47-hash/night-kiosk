extends RefCounted

const INTERACT_COLLISION_LAYER: int = 2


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


static func _create_counter_button(parent: Node3D, pos: Vector3, color: Color, caption: String, action_name: String, is_bell: bool = false) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Btn_" + action_name
	body.collision_layer = INTERACT_COLLISION_LAYER
	body.collision_mask = 0
	body.position = pos
	parent.add_child(body)

	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = color
	cap_mat.roughness = 0.35
	cap_mat.metallic = 0.45 if is_bell else 0.1
	var base_emission: Color = Color(0.0, 0.0, 0.0)
	if not is_bell:
		cap_mat.emission_enabled = true
		base_emission = color * 0.35
		cap_mat.emission = base_emission

	var cap_mesh: MeshInstance3D
	if is_bell:
		var base_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.14, 0.12), 0.7, 0.2)
		_add_cylinder(body, Vector3(0.0, 0.01, 0.0), 0.068, 0.072, 0.02, base_mat)
		cap_mesh = _add_cylinder(body, Vector3(0.0, 0.04, 0.0), 0.032, 0.058, 0.045, cap_mat)
		_add_cylinder(body, Vector3(0.0, 0.072, 0.0), 0.012, 0.012, 0.022, _make_mat(Color(0.2, 0.2, 0.2), 0.4, 0.7))
	else:
		var base_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.75, 0.2)
		_add_box(body, Vector3(0.0, 0.016, 0.0), Vector3(0.16, 0.032, 0.11), base_mat)
		cap_mesh = _add_box(body, Vector3(0.0, 0.04, 0.0), Vector3(0.13, 0.026, 0.085), cap_mat)

	var lbl: Label3D = Label3D.new()
	lbl.text = caption
	lbl.font_size = 24
	lbl.pixel_size = 0.0018
	lbl.modulate = Color(0.95, 0.95, 0.95)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.05, 0.05, 0.05)
	lbl.position = Vector3(0.0, 0.058 if not is_bell else 0.025, 0.065)
	lbl.rotation = Vector3(-0.75, 0.0, 0.0)
	body.add_child(lbl)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.18, 0.10, 0.14)
	col.shape = shape
	col.position = Vector3(0.0, 0.04, 0.0)
	body.add_child(col)

	body.set_meta("action", action_name)
	body.set_meta("highlight_mesh", cap_mesh)
	body.set_meta("base_emission", base_emission)
	return body


static func build(parent: Node3D) -> Dictionary:
	# ── 1. WorldEnvironment ──
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.02, 0.08)
	sky_mat.sky_horizon_color = Color(0.05, 0.05, 0.16)
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.03)
	sky_mat.ground_horizon_color = Color(0.04, 0.04, 0.12)
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.11, 0.22)
	env.ambient_light_energy = 0.45

	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.09, 0.24)
	env.fog_light_energy = 0.65
	env.fog_density = 0.075
	env.fog_sky_affect = 0.55

	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.22
	env.glow_hdr_threshold = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world_env.environment = env
	parent.add_child(world_env)

	# ── 2. Camera3D ──
	var camera: Camera3D = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 76.0
	camera.near = 0.05
	camera.far = 60.0
	camera.position = Vector3(0.0, 1.42, 0.35)
	parent.add_child(camera)
	camera.look_at(Vector3(0.0, 1.24, -1.2), Vector3.UP)

	# ── 3. Kiosk Interior ──
	var interior: Node3D = Node3D.new()
	interior.name = "KioskInterior"
	parent.add_child(interior)

	var floor_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.14, 0.16), 0.92)
	var wall_mat: StandardMaterial3D = _make_mat(Color(0.28, 0.27, 0.24), 0.90)
	var ceiling_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.22, 0.23), 0.92)
	var wood_mat: StandardMaterial3D = _make_mat(Color(0.26, 0.17, 0.11), 0.78)
	var frame_mat: StandardMaterial3D = _make_mat(Color(0.12, 0.13, 0.15), 0.65, 0.3)

	# Floor, Ceiling, Back, Left, Right walls
	_add_box(interior, Vector3(0.0, -0.05, 0.15), Vector3(3.2, 0.1, 2.9), floor_mat)
	_add_box(interior, Vector3(0.0, 2.55, 0.15), Vector3(3.2, 0.1, 2.9), ceiling_mat)
	_add_box(interior, Vector3(0.0, 1.25, 1.55), Vector3(3.2, 2.5, 0.1), wall_mat)
	_add_box(interior, Vector3(-1.55, 1.25, 0.15), Vector3(0.1, 2.5, 2.9), wall_mat)
	_add_box(interior, Vector3(1.55, 1.25, 0.15), Vector3(0.1, 2.5, 2.9), wall_mat)

	# Front wall at z = -1.2 with window opening x=[-0.55, 0.55], y=[0.92, 2.18]
	_add_box(interior, Vector3(0.0, 0.46, -1.20), Vector3(3.1, 0.92, 0.12), wall_mat)
	_add_box(interior, Vector3(-1.05, 1.71, -1.20), Vector3(1.0, 1.58, 0.12), wall_mat)
	_add_box(interior, Vector3(1.05, 1.71, -1.20), Vector3(1.0, 1.58, 0.12), wall_mat)
	_add_box(interior, Vector3(0.0, 2.34, -1.20), Vector3(1.1, 0.32, 0.12), wall_mat)

	# Window frame trim & upper glass pane (leaving bottom pass-through slot y=0.92..1.16)
	_add_box(interior, Vector3(-0.55, 1.55, -1.19), Vector3(0.04, 1.28, 0.14), frame_mat)
	_add_box(interior, Vector3(0.55, 1.55, -1.19), Vector3(0.04, 1.28, 0.14), frame_mat)
	_add_box(interior, Vector3(0.0, 2.18, -1.19), Vector3(1.14, 0.04, 0.14), frame_mat)

	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.65, 0.80, 0.95, 0.12)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.06
	glass_mat.metallic = 0.15
	_add_box(interior, Vector3(0.0, 1.67, -1.20), Vector3(1.06, 1.00, 0.012), glass_mat)

	# Counter
	var counter: Node3D = Node3D.new()
	counter.name = "Counter"
	interior.add_child(counter)
	_add_box(counter, Vector3(0.0, 0.44, -0.62), Vector3(2.9, 0.88, 1.05), _make_mat(Color(0.20, 0.14, 0.10), 0.85))
	_add_box(counter, Vector3(0.0, 0.89, -0.62), Vector3(2.95, 0.04, 1.12), wood_mat)

	# Metal Tray
	var tray: Node3D = Node3D.new()
	tray.name = "Tray"
	tray.position = Vector3(0.0, 0.915, -1.03)
	interior.add_child(tray)
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.58, 0.60, 0.64), 0.28, 0.82)
	_add_box(tray, Vector3(0.0, 0.0, 0.0), Vector3(0.62, 0.012, 0.34), metal_mat)
	_add_box(tray, Vector3(0.0, 0.012, -0.165), Vector3(0.62, 0.022, 0.014), metal_mat)
	_add_box(tray, Vector3(0.0, 0.012, 0.165), Vector3(0.62, 0.022, 0.014), metal_mat)
	_add_box(tray, Vector3(-0.305, 0.012, 0.0), Vector3(0.014, 0.022, 0.34), metal_mat)
	_add_box(tray, Vector3(0.305, 0.012, 0.0), Vector3(0.014, 0.022, 0.34), metal_mat)

	# ── 4. Overhead Fluorescent Lamp ──
	var lamp_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.96, 0.85), 0.2)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.94, 0.80)
	lamp_mat.emission_energy_multiplier = 2.0
	_add_box(interior, Vector3(0.0, 2.47, -0.25), Vector3(0.95, 0.04, 0.12), frame_mat)
	_add_cylinder(interior, Vector3(0.0, 2.43, -0.25), 0.022, 0.022, 0.86, lamp_mat, Vector3(0.0, 0.0, PI * 0.5))

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "CeilingLamp"
	lamp.position = Vector3(0.0, 2.34, -0.25)
	lamp.light_color = Color(1.0, 0.92, 0.76)
	lamp.light_energy = 1.65
	lamp.omni_range = 4.8
	lamp.omni_attenuation = 1.15
	interior.add_child(lamp)

	# ── 5. Shelves & Procedural Goods ──
	var shelves: Node3D = Node3D.new()
	shelves.name = "Shelves"
	interior.add_child(shelves)

	# Left shelves (z = 0.05..0.85, x = -1.38)
	_add_box(shelves, Vector3(-1.38, 1.25, 0.25), Vector3(0.24, 0.03, 1.05), wood_mat)
	_add_box(shelves, Vector3(-1.38, 1.65, 0.25), Vector3(0.24, 0.03, 1.05), wood_mat)
	var can_colors: Array[Color] = [
		Color(0.15, 0.80, 0.32),
		Color(0.15, 0.58, 0.92),
		Color(0.88, 0.20, 0.24),
		Color(0.92, 0.78, 0.12),
	]
	for i: int in range(6):
		var c_mat: StandardMaterial3D = _make_mat(can_colors[i % can_colors.size()], 0.3, 0.65)
		_add_cylinder(shelves, Vector3(-1.36, 1.33, -0.15 + i * 0.14), 0.034, 0.034, 0.13, c_mat)
	var snack_colors: Array[Color] = [
		Color(0.85, 0.42, 0.12),
		Color(0.55, 0.22, 0.68),
		Color(0.20, 0.55, 0.30),
	]
	for i: int in range(4):
		var s_mat: StandardMaterial3D = _make_mat(snack_colors[i % snack_colors.size()], 0.7)
		_add_box(shelves, Vector3(-1.36, 1.74, -0.10 + i * 0.21), Vector3(0.09, 0.15, 0.13), s_mat)

	# Right shelves (x = 1.38, z = -0.1..0.8)
	_add_box(shelves, Vector3(1.38, 1.25, 0.25), Vector3(0.24, 0.03, 1.05), wood_mat)
	_add_box(shelves, Vector3(1.38, 1.65, 0.25), Vector3(0.24, 0.03, 1.05), wood_mat)
	var cig_colors: Array[Color] = [
		Color(0.86, 0.86, 0.88),
		Color(0.18, 0.32, 0.65),
		Color(0.68, 0.16, 0.16),
	]
	for i: int in range(6):
		var p_mat: StandardMaterial3D = _make_mat(cig_colors[i % cig_colors.size()], 0.65)
		_add_box(shelves, Vector3(1.36, 1.315, -0.14 + i * 0.13), Vector3(0.055, 0.095, 0.075), p_mat)
	for i: int in range(4):
		var n_mat: StandardMaterial3D = _make_mat(Color(0.90, 0.74, 0.30), 0.72)
		_add_cylinder(shelves, Vector3(1.36, 1.725, -0.10 + i * 0.21), 0.055, 0.045, 0.12, n_mat)

	# ── 6. Digital Wall Clock (Right) & Cash Register ──
	var clock_pos: Vector3 = Vector3(1.41, 1.76, -0.82)
	var clock_body: MeshInstance3D = _add_box(interior, clock_pos, Vector3(0.05, 0.18, 0.38), frame_mat, Vector3(0.0, 0.28, 0.0))
	var clock_label: Label3D = Label3D.new()
	clock_label.name = "WallClockLabel"
	clock_label.text = "00:15"
	clock_label.font_size = 54
	clock_label.pixel_size = 0.0022
	clock_label.modulate = Color(0.25, 1.35, 0.55)
	clock_label.outline_size = 4
	clock_label.position = Vector3(-0.032, 0.0, 0.0)
	clock_label.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	clock_body.add_child(clock_label)

	var reg_root: Node3D = Node3D.new()
	reg_root.name = "CashRegister"
	reg_root.position = Vector3(0.90, 0.91, -0.58)
	reg_root.rotation = Vector3(0.0, -0.38, 0.0)
	interior.add_child(reg_root)
	var reg_mat: StandardMaterial3D = _make_mat(Color(0.26, 0.27, 0.29), 0.65, 0.2)
	_add_box(reg_root, Vector3(0.0, 0.055, 0.0), Vector3(0.34, 0.11, 0.32), reg_mat)
	_add_box(reg_root, Vector3(0.0, 0.15, -0.04), Vector3(0.30, 0.12, 0.20), reg_mat)
	_add_box(reg_root, Vector3(0.0, 0.125, 0.095), Vector3(0.24, 0.04, 0.09), _make_mat(Color(0.12, 0.12, 0.14), 0.8), Vector3(0.35, 0.0, 0.0))
	var reg_ind_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.35, 0.20), 0.3)
	reg_ind_mat.emission_enabled = true
	reg_ind_mat.emission = Color(0.15, 0.40, 0.20)
	reg_ind_mat.emission_energy_multiplier = 1.0
	var reg_indicator: MeshInstance3D = _add_box(reg_root, Vector3(0.0, 0.22, -0.05), Vector3(0.16, 0.045, 0.04), reg_ind_mat)

	# ── 7. Interactive Counter Buttons & Bell ──
	var bell_button: StaticBody3D = _create_counter_button(interior, Vector3(-0.44, 0.91, -0.40), Color(0.86, 0.68, 0.20), "СЛЕДУЮЩИЙ", "bell", true)
	var sell_button: StaticBody3D = _create_counter_button(interior, Vector3(0.05, 0.91, -0.40), Color(0.16, 0.72, 0.28), "ПРОДАТЬ", "sell", false)
	var deny_button: StaticBody3D = _create_counter_button(interior, Vector3(0.36, 0.91, -0.40), Color(0.78, 0.16, 0.16), "ОТКАЗАТЬ", "deny", false)
	var bribe_button: StaticBody3D = _create_counter_button(interior, Vector3(0.66, 0.91, -0.40), Color(0.90, 0.72, 0.12), "ВЗЯТЬ ВЗЯТКУ", "bribe", false)
	bribe_button.visible = false
	bribe_button.collision_layer = 0

	# ── 8. Wall Anchor Transforms for Rules Board & Blacklist ──
	var rules_anchor: Node3D = Node3D.new()
	rules_anchor.name = "RulesAnchor"
	rules_anchor.position = Vector3(-1.48, 1.52, -0.74)
	rules_anchor.rotation = Vector3(0.0, PI * 0.5, 0.0)
	interior.add_child(rules_anchor)

	var blacklist_anchor: Node3D = Node3D.new()
	blacklist_anchor.name = "BlacklistAnchor"
	blacklist_anchor.position = Vector3(-0.92, 1.50, -1.12)
	blacklist_anchor.rotation = Vector3(0.0, 0.08, 0.0)
	interior.add_child(blacklist_anchor)

	# ── 9. Exterior (Wet Asphalt, Street Lamp, Panel Buildings, Neon 24/7, Rain) ──
	var exterior: Node3D = Node3D.new()
	exterior.name = "Exterior"
	parent.add_child(exterior)

	var asphalt_mat: StandardMaterial3D = StandardMaterial3D.new()
	asphalt_mat.albedo_color = Color(0.05, 0.055, 0.07)
	asphalt_mat.roughness = 0.07
	asphalt_mat.metallic = 0.28
	asphalt_mat.metallic_specular = 0.85
	_add_box(exterior, Vector3(0.0, -0.05, -12.0), Vector3(40.0, 0.1, 26.0), asphalt_mat)

	# Neon 24/7 sign above the window outside

	var neon_sign: Node3D = Node3D.new()
	neon_sign.name = "NeonSign247"
	neon_sign.position = Vector3(0.0, 2.04, -1.32)
	exterior.add_child(neon_sign)
	_add_box(neon_sign, Vector3(0.0, 0.0, 0.0), Vector3(1.10, 0.34, 0.05), _make_mat(Color(0.06, 0.06, 0.08), 0.7))

	var red_neon_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.15, 0.22), 0.2)
	red_neon_mat.emission_enabled = true
	red_neon_mat.emission = Color(1.0, 0.14, 0.24)
	red_neon_mat.emission_energy_multiplier = 3.2

	var teal_neon_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.95, 0.90), 0.2)
	teal_neon_mat.emission_enabled = true
	teal_neon_mat.emission = Color(0.15, 0.95, 0.90)
	teal_neon_mat.emission_energy_multiplier = 3.0

	_add_box(neon_sign, Vector3(-0.26, 0.155, -0.025), Vector3(0.54, 0.022, 0.02), red_neon_mat)
	_add_box(neon_sign, Vector3(0.26, -0.155, -0.025), Vector3(0.54, 0.022, 0.02), teal_neon_mat)

	var neon_lbl_24: Label3D = Label3D.new()
	neon_lbl_24.text = "24"
	neon_lbl_24.font_size = 74
	neon_lbl_24.pixel_size = 0.0028
	neon_lbl_24.modulate = Color(2.6, 0.22, 0.35)
	neon_lbl_24.position = Vector3(-0.18, 0.0, 0.03)
	neon_sign.add_child(neon_lbl_24)

	var neon_lbl_7: Label3D = Label3D.new()
	neon_lbl_7.text = "/7"
	neon_lbl_7.font_size = 74
	neon_lbl_7.pixel_size = 0.0028
	neon_lbl_7.modulate = Color(0.22, 2.4, 2.3)
	neon_lbl_7.position = Vector3(0.18, 0.0, 0.03)
	neon_sign.add_child(neon_lbl_7)

	var neon_light: OmniLight3D = OmniLight3D.new()
	neon_light.position = Vector3(0.0, 2.22, -1.45)
	neon_light.light_color = Color(0.25, 0.78, 0.85)
	neon_light.light_energy = 1.15
	neon_light.omni_range = 3.5
	exterior.add_child(neon_light)

	# Street Lamp
	var pole_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.7, 0.5)
	_add_cylinder(exterior, Vector3(2.2, 1.9, -4.4), 0.06, 0.08, 3.8, pole_mat)
	_add_box(exterior, Vector3(1.85, 3.78, -4.4), Vector3(0.75, 0.08, 0.14), pole_mat)
	var bulb_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.85, 0.45), 0.2)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.80, 0.38)
	bulb_mat.emission_energy_multiplier = 3.0
	_add_box(exterior, Vector3(1.58, 3.71, -4.4), Vector3(0.24, 0.05, 0.12), bulb_mat)

	var street_lamp: SpotLight3D = SpotLight3D.new()
	street_lamp.name = "StreetLamp"
	street_lamp.position = Vector3(1.58, 3.66, -4.4)
	street_lamp.light_color = Color(1.0, 0.78, 0.36)
	street_lamp.light_energy = 4.5
	street_lamp.spot_range = 10.0
	street_lamp.spot_angle = 55.0
	exterior.add_child(street_lamp)
	street_lamp.look_at(Vector3(0.2, 0.0, -3.5), Vector3.UP)

	# Panel-block apartment silhouettes with glowing yellow windows
	var bldg_mat: StandardMaterial3D = _make_mat(Color(0.04, 0.045, 0.08), 0.95)
	var win_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.82, 0.42), 0.2)
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.78, 0.34)
	win_mat.emission_energy_multiplier = 2.2

	var buildings: Array[Dictionary] = [
		{"pos": Vector3(-6.2, 4.5, -13.5), "size": Vector3(5.2, 9.0, 4.0)},
		{"pos": Vector3(0.2, 5.5, -15.5), "size": Vector3(6.4, 11.0, 4.5)},
		{"pos": Vector3(7.0, 4.2, -13.0), "size": Vector3(5.0, 8.4, 4.0)},
	]
	var lit_offsets: Array[Vector3] = [
		Vector3(-1.2, 1.5, 2.02),
		Vector3(0.6, 2.6, 2.02),
		Vector3(-0.4, -0.5, 2.02),
		Vector3(1.3, 0.8, 2.02),
	]
	for b_idx: int in range(buildings.size()):
		var b: Dictionary = buildings[b_idx]
		var b_pos: Vector3 = b["pos"]
		var b_size: Vector3 = b["size"]
		_add_box(exterior, b_pos, b_size, bldg_mat)
		for w_idx: int in range(lit_offsets.size()):
			if (b_idx + w_idx) % 2 == 0:
				var off: Vector3 = lit_offsets[w_idx]
				var z_face: float = b_pos.z + b_size.z * 0.5 + 0.03
				_add_box(exterior, Vector3(b_pos.x + off.x, b_pos.y + off.y, z_face), Vector3(0.42, 0.52, 0.04), win_mat)

	# Rain GPUParticles3D
	var rain: GPUParticles3D = GPUParticles3D.new()
	rain.name = "RainParticles"
	rain.position = Vector3(0.0, 4.6, -4.2)
	rain.amount = 360
	rain.lifetime = 1.15
	rain.visibility_aabb = AABB(Vector3(-8.0, -5.5, -6.0), Vector3(16.0, 7.0, 12.0))

	var rain_pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	rain_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_pm.emission_box_extents = Vector3(5.5, 0.2, 3.5)
	rain_pm.direction = Vector3(0.06, -1.0, 0.0)
	rain_pm.spread = 3.0
	rain_pm.initial_velocity_min = 7.5
	rain_pm.initial_velocity_max = 9.5
	rain_pm.gravity = Vector3(0.0, -9.8, 0.0)
	rain.process_material = rain_pm

	var drop_mesh: BoxMesh = BoxMesh.new()
	drop_mesh.size = Vector3(0.012, 0.26, 0.012)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.65, 0.78, 0.98, 0.42)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat
	rain.draw_pass_1 = drop_mesh
	exterior.add_child(rain)

	# ── 10. Visitor Marker Positions ──
	var visitor_spawn: Node3D = Node3D.new()
	visitor_spawn.name = "VisitorSpawn"
	visitor_spawn.position = Vector3(-1.2, 0.0, -6.2)
	parent.add_child(visitor_spawn)

	var visitor_stop: Node3D = Node3D.new()
	visitor_stop.name = "VisitorStop"
	visitor_stop.position = Vector3(0.0, 0.0, -1.82)
	parent.add_child(visitor_stop)

	var visitor_exit: Node3D = Node3D.new()
	visitor_exit.name = "VisitorExit"
	visitor_exit.position = Vector3(3.4, 0.0, -2.6)
	parent.add_child(visitor_exit)

	return {
		"camera": camera,
		"tray": tray,
		"counter": counter,
		"bell_button": bell_button,
		"sell_button": sell_button,
		"deny_button": deny_button,
		"bribe_button": bribe_button,
		"rules_anchor": rules_anchor,
		"blacklist_anchor": blacklist_anchor,
		"clock_label": clock_label,
		"reg_indicator": reg_indicator,
		"visitor_spawn": visitor_spawn,
		"visitor_stop": visitor_stop,
		"visitor_exit": visitor_exit,
		"world_env": world_env,
		"neon_sign": neon_sign,
		"rain": rain,
		"lamp": lamp,
		"shelves": shelves,
	}

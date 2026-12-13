extends CharacterBody3D

const SPEED := 6.0
const JUMP_VELOCITY := 4.5
const WEAPON_PATH := "res://assets/weapons/ak47_anarchy.glb"

var mouse_sensitivity := 0.002
var camera: Camera3D
var weapon_anchor: Node3D
var health := 100
var ammo := 30
var reserve_ammo := 90
var fire_cooldown := 0.0
var hud: Label

func _ready() -> void:
	add_to_group("player")
	_ensure_action("move_forward", KEY_W)
	_ensure_action("move_back", KEY_S)
	_ensure_action("move_left", KEY_A)
	_ensure_action("move_right", KEY_D)
	_ensure_action("jump", KEY_SPACE)
	_ensure_action("reload", KEY_R)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.35
	capsule.shape = shape
	add_child(capsule)

	camera = Camera3D.new()
	camera.position = Vector3(0, 0.65, 0)
	camera.current = true
	add_child(camera)

	weapon_anchor = Node3D.new()
	weapon_anchor.position = Vector3(0.48, -0.40, -0.82)
	camera.add_child(weapon_anchor)
	_load_weapon()
	_load_hands()
	_create_fallback_hands()


	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 20)
	hud.add_theme_font_size_override("font_size", 22)
	layer.add_child(hud)
	_update_hud()

func _load_weapon() -> void:
	if ResourceLoader.exists(WEAPON_PATH):
		var scene: PackedScene = load(WEAPON_PATH)
		var model := scene.instantiate()
		model.scale = Vector3.ONE * 1.0
		model.rotation_degrees = Vector3(0, 180, 0)
		weapon_anchor.add_child(model)
	else:
		var placeholder := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.16, 0.65)
		placeholder.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.12, 0.12)
		placeholder.material_override = mat
		weapon_anchor.add_child(placeholder)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -1.45, 1.45)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_fire()
	if event.is_action_pressed("reload"):
		_reload()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	move_and_slide()

func _fire() -> void:
	if fire_cooldown > 0 or ammo <= 0:
		return
	fire_cooldown = 0.095
	ammo -= 1
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * 100.0)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(34)
	_update_hud()

func _reload() -> void:
	if ammo >= 30 or reserve_ammo <= 0:
		return
	var needed := 30 - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	_update_hud()

func _update_hud() -> void:
	if is_instance_valid(hud):
		hud.text = "HP: %d     AK-47: %d / %d     |     WASD: move  SPACE: jump  R: reload" % [health, ammo, reserve_ammo]

func _ensure_action(action_name: String, key_code: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key_code
	InputMap.action_add_event(action_name, key_event)


func _load_hands() -> void:
	var candidates: Array[String] = []
	_collect_hand_models("res://assets/hands", candidates)
	if candidates.is_empty():
		push_warning("No first-person hand model found in res://assets/hands")
		return

	candidates.sort()
	var selected := ""
	for path in candidates:
		if path.to_lower().ends_with("rence.obj"):
			selected = path
			break
	if selected.is_empty():
		for path in candidates:
			if path.to_lower().contains("arm") or path.to_lower().contains("hand"):
				selected = path
				break
	if selected.is_empty():
		selected = candidates[0]

	var hands_anchor := Node3D.new()
	hands_anchor.name = "FirstPersonHands"
	hands_anchor.position = Vector3(0.0, -0.28, -0.68)
	hands_anchor.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	camera.add_child(hands_anchor)

	if selected.get_extension().to_lower() == "obj":
		var imported_mesh := load(selected) as Mesh
		if imported_mesh == null:
			push_warning("Could not import OBJ hands mesh: " + selected)
			hands_anchor.queue_free()
			return

		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "HandsMesh"
		mesh_instance.mesh = imported_mesh
		var bounds := imported_mesh.get_aabb()
		var largest_dimension := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		if largest_dimension > 0.001:
			var fit_scale := 0.78 / largest_dimension
			mesh_instance.scale = Vector3.ONE * fit_scale
			mesh_instance.position = -bounds.get_center() * fit_scale
		var hand_material := StandardMaterial3D.new()
		var texture_path := "res://assets/hands/renceobj/v_model_base_arms_color_00_00_00.bmp"
		if ResourceLoader.exists(texture_path):
			hand_material.albedo_texture = load(texture_path) as Texture2D
		else:
			hand_material.albedo_color = Color(0.78, 0.57, 0.43)
		hand_material.metallic = 0.0
		hand_material.roughness = 0.85
		hand_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_instance.material_override = hand_material
		hands_anchor.add_child(mesh_instance)
		print("Loaded and fitted first-person hands: ", selected, " bounds=", bounds)
		return

	var packed := load(selected) as PackedScene
	if packed == null:
		push_warning("Could not load first-person hands scene: " + selected)
		hands_anchor.queue_free()
		return
	var hands := packed.instantiate() as Node3D
	if hands == null:
		push_warning("First-person hands model root is not Node3D: " + selected)
		hands_anchor.queue_free()
		return
	hands_anchor.add_child(hands)
	print("Loaded first-person hands scene: ", selected)


func _create_fallback_hands() -> void:
	# Visible first-person forearms/hands even if the imported OBJ is malformed.
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.48, 0.34)
	skin.roughness = 0.92
	var sleeve := StandardMaterial3D.new()
	sleeve.albedo_color = Color(0.12, 0.16, 0.12)
	sleeve.roughness = 1.0
	_add_arm_segment("LeftSleeve", Vector3(-0.43, -0.24, -0.30), Vector3(-0.23, -0.40, -0.62), 0.115, sleeve)
	_add_arm_segment("RightSleeve", Vector3(0.55, -0.22, -0.30), Vector3(0.43, -0.39, -0.61), 0.115, sleeve)
	_add_arm_segment("LeftForearm", Vector3(-0.23, -0.40, -0.62), Vector3(-0.10, -0.48, -0.88), 0.078, skin)
	_add_arm_segment("RightForearm", Vector3(0.43, -0.39, -0.61), Vector3(0.34, -0.47, -0.86), 0.078, skin)
	_add_hand_palm("LeftHand", Vector3(-0.10, -0.48, -0.88), skin)
	_add_hand_palm("RightHand", Vector3(0.34, -0.47, -0.86), skin)

func _add_arm_segment(label: String, from_point: Vector3, to_point: Vector3, radius: float, material: Material) -> void:
	var segment := MeshInstance3D.new()
	segment.name = label
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = from_point.distance_to(to_point) + radius * 2.0
	segment.mesh = capsule
	segment.material_override = material
	segment.position = (from_point + to_point) * 0.5
	segment.basis = Basis(Quaternion(Vector3.UP, (to_point - from_point).normalized()))
	segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(segment)

func _add_hand_palm(label: String, hand_position: Vector3, material: Material) -> void:
	var palm := MeshInstance3D.new()
	palm.name = label
	var sphere := SphereMesh.new()
	sphere.radius = 0.095
	sphere.height = 0.16
	palm.mesh = sphere
	palm.material_override = material
	palm.position = hand_position
	palm.scale = Vector3(1.0, 0.78, 1.25)
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(palm)

func _collect_hand_models(directory: String, result: Array[String]) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry != "." and entry != "..":
			var path := directory.path_join(entry)
			if dir.current_is_dir():
				_collect_hand_models(path, result)
			else:
				var ext := entry.get_extension().to_lower()
				if ext in ["glb", "gltf", "fbx", "obj"]:
					result.append(path)
		entry = dir.get_next()
	dir.list_dir_end()

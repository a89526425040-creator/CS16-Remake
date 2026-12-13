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
	weapon_anchor.position = Vector3(0.32, -0.28, -0.55)
	camera.add_child(weapon_anchor)
	_load_weapon()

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
		model.scale = Vector3.ONE * 0.38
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

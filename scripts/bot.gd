extends CharacterBody3D

var health := 100
var move_speed := 2.2
var attack_timer := 0.0
var player: Node3D

func _ready() -> void:
	var body_mesh := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.36
	capsule_mesh.height = 1.7
	body_mesh.mesh = capsule_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.42, 0.28)
	body_mesh.material_override = mat
	body_mesh.position.y = 0.85
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.7
	collision.shape = shape
	collision.position.y = 0.85
	add_child(collision)
	player = get_tree().get_first_node_in_group("player")

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return
	var to_player := player.global_position - global_position
	to_player.y = 0
	if to_player.length() > 2.5:
		velocity.x = to_player.normalized().x * move_speed
		velocity.z = to_player.normalized().z * move_speed
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

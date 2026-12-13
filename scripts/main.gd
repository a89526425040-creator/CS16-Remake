extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")

func _ready() -> void:
	_build_world()
	_spawn_player()
	_spawn_bots()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.1
	add_child(sun)

	_add_box("Ground", Vector3(0, -0.5, 0), Vector3(50, 1, 50), Color(0.48, 0.43, 0.34))
	_add_box("WallNorth", Vector3(0, 2, -25), Vector3(50, 4, 1), Color(0.65, 0.57, 0.43))
	_add_box("WallSouth", Vector3(0, 2, 25), Vector3(50, 4, 1), Color(0.65, 0.57, 0.43))
	_add_box("WallEast", Vector3(25, 2, 0), Vector3(1, 4, 50), Color(0.65, 0.57, 0.43))
	_add_box("WallWest", Vector3(-25, 2, 0), Vector3(1, 4, 50), Color(0.65, 0.57, 0.43))
	_add_box("CrateA", Vector3(4, 1, -5), Vector3(3, 2, 3), Color(0.42, 0.29, 0.16))
	_add_box("CrateB", Vector3(-5, 1, -10), Vector3(3, 2, 3), Color(0.42, 0.29, 0.16))
	_add_box("Cover", Vector3(0, 0.8, 5), Vector3(8, 1.6, 2), Color(0.55, 0.48, 0.37))

func _add_box(label: String, pos: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1, 12)
	add_child(player)

func _spawn_bots() -> void:
	for i in range(4):
		var bot := CharacterBody3D.new()
		bot.name = "Bot_%d" % i
		bot.set_script(BOT_SCRIPT)
		bot.position = Vector3(-9 + i * 6, 1, -12 - (i % 2) * 5)
		add_child(bot)

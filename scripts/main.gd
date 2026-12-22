extends Node3D

## Builds the first island slice from reusable low-poly meshes at runtime.
## Keeping the prototype procedural avoids empty asset folders and makes the
## first playable build self-contained.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const HUD_SCRIPT: Script = preload("res://scripts/hud.gd")
const HARVESTABLE_SCRIPT: Script = preload("res://scripts/harvestable.gd")

const ISLAND_RADIUS: float = 34.0
const TERRAIN_SEGMENTS: int = 72

var _terrain_noise := FastNoiseLite.new()
var _world_root: Node3D
var _player: CharacterBody3D
var _hud: CanvasLayer


func _ready() -> void:
	_terrain_noise.seed = 731942
	_terrain_noise.frequency = 0.055
	_terrain_noise.fractal_octaves = 3

	_world_root = Node3D.new()
	_world_root.name = "World"
	add_child(_world_root)

	_create_environment()
	_create_ocean()
	_create_terrain()
	_spawn_resources()
	_spawn_player()
	_create_hud()


func _create_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.20, 0.38, 0.55)
	sky_material.sky_horizon_color = Color(0.72, 0.79, 0.78)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.55, 0.47)
	sky.sky_material = sky_material
	environment.sky = sky

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.70, 0.78, 0.83)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_world_root.add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.name = "Sun"
	sunlight.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sunlight.light_energy = 1.15
	sunlight.shadow_enabled = true
	_world_root.add_child(sunlight)


func _create_ocean() -> void:
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(220.0, 220.0)

	var ocean_material := StandardMaterial3D.new()
	ocean_material.albedo_color = Color(0.055, 0.24, 0.31)
	ocean_material.roughness = 0.28
	ocean_material.metallic = 0.04
	ocean_mesh.material = ocean_material

	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	ocean.mesh = ocean_mesh
	ocean.position.y = -2.22
	_world_root.add_child(ocean)


func _create_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	for z_index in range(TERRAIN_SEGMENTS):
		var z0 := lerpf(-ISLAND_RADIUS, ISLAND_RADIUS, float(z_index) / TERRAIN_SEGMENTS)
		var z1 := lerpf(-ISLAND_RADIUS, ISLAND_RADIUS, float(z_index + 1) / TERRAIN_SEGMENTS)

		for x_index in range(TERRAIN_SEGMENTS):
			var x0 := lerpf(-ISLAND_RADIUS, ISLAND_RADIUS, float(x_index) / TERRAIN_SEGMENTS)
			var x1 := lerpf(-ISLAND_RADIUS, ISLAND_RADIUS, float(x_index + 1) / TERRAIN_SEGMENTS)

			var p00 := Vector3(x0, _terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, _terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, _terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, _terrain_height(x1, z1), z1)

			var center_radius := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5).length() / ISLAND_RADIUS
			var vertex_color := _terrain_color(center_radius)

			# Counter-clockwise winding viewed from above keeps normals facing up.
			_push_vertex(surface, p00, vertex_color)
			_push_vertex(surface, p01, vertex_color)
			_push_vertex(surface, p10, vertex_color)

			_push_vertex(surface, p10, vertex_color)
			_push_vertex(surface, p01, vertex_color)
			_push_vertex(surface, p11, vertex_color)

	surface.generate_normals()
	var terrain_mesh := surface.commit()

	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.96
	terrain_mesh.surface_set_material(0, terrain_material)

	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "IslandTerrain"
	terrain_instance.mesh = terrain_mesh
	_world_root.add_child(terrain_instance)

	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	terrain_body.collision_layer = 1
	terrain_body.collision_mask = 1
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	_world_root.add_child(terrain_body)


func _push_vertex(surface: SurfaceTool, point: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(point)


func _terrain_height(x: float, z: float) -> float:
	var radial_distance := Vector2(x, z).length() / ISLAND_RADIUS
	var inland_factor := 1.0 - smoothstep(0.70, 1.0, radial_distance)
	var rolling_noise := _terrain_noise.get_noise_2d(x, z) * 1.8
	var rolling_hills := sin(x * 0.09) * sin(z * 0.11) * 1.2
	var land_height := maxf(0.8, 4.4 + rolling_noise + rolling_hills)
	return -2.5 + inland_factor * land_height


func _terrain_color(radial_distance: float) -> Color:
	var grass := Color(0.25, 0.40, 0.19)
	var beach := Color(0.76, 0.67, 0.45)
	var beach_blend := smoothstep(0.72, 0.84, radial_distance)
	return grass.lerp(beach, beach_blend)


func _spawn_resources() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 880241

	for index in range(28):
		var point := _random_island_point(random, 8.0, 25.0)
		_create_tree(point.x, point.y)

	for index in range(15):
		var point := _random_island_point(random, 7.0, 27.0)
		_create_rock(point.x, point.y, random)

	for index in range(13):
		var point := _random_island_point(random, 6.0, 25.0)
		_create_bush(point.x, point.y, random)


func _random_island_point(random: RandomNumberGenerator, min_radius: float, max_radius: float) -> Vector2:
	var angle := random.randf_range(0.0, TAU)
	var radius := sqrt(random.randf_range(min_radius * min_radius, max_radius * max_radius))
	return Vector2(cos(angle) * radius, sin(angle) * radius)


func _create_tree(x: float, z: float) -> void:
	var tree := StaticBody3D.new()
	tree.name = "PineTree"
	tree.set_script(HARVESTABLE_SCRIPT)
	tree.set("item_id", &"wood")
	tree.set("item_amount", 1)
	tree.set("display_name", "Pine tree")
	tree.set("harvest_uses", 3)
	tree.set("required_tool_type", &"axe")
	tree.set("recommended_tool_id", &"stone_axe")
	tree.set("tool_bonus_amount", 2)
	tree.position = Vector3(x, _terrain_height(x, z), z)

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.25
	trunk_mesh.height = 2.5
	trunk_mesh.radial_segments = 7
	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.25
	trunk.material_override = _make_material(Color(0.31, 0.20, 0.11))
	tree.add_child(trunk)

	var lower_leaves_mesh := CylinderMesh.new()
	lower_leaves_mesh.top_radius = 0.0
	lower_leaves_mesh.bottom_radius = 1.15
	lower_leaves_mesh.height = 2.7
	lower_leaves_mesh.radial_segments = 7
	var lower_leaves := MeshInstance3D.new()
	lower_leaves.mesh = lower_leaves_mesh
	lower_leaves.position.y = 2.65
	lower_leaves.material_override = _make_material(Color(0.16, 0.32, 0.17))
	tree.add_child(lower_leaves)

	var upper_leaves_mesh := CylinderMesh.new()
	upper_leaves_mesh.top_radius = 0.0
	upper_leaves_mesh.bottom_radius = 0.82
	upper_leaves_mesh.height = 2.25
	upper_leaves_mesh.radial_segments = 7
	var upper_leaves := MeshInstance3D.new()
	upper_leaves.mesh = upper_leaves_mesh
	upper_leaves.position.y = 3.72
	upper_leaves.material_override = _make_material(Color(0.21, 0.39, 0.20))
	tree.add_child(upper_leaves)

	var collision_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.58
	capsule.height = 4.6
	collision_shape.shape = capsule
	collision_shape.position.y = 2.15
	tree.add_child(collision_shape)

	_world_root.add_child(tree)


func _create_rock(x: float, z: float, random: RandomNumberGenerator) -> void:
	var rock := StaticBody3D.new()
	rock.name = "Rock"
	rock.set_script(HARVESTABLE_SCRIPT)
	rock.set("item_id", &"stone")
	rock.set("item_amount", 1)
	rock.set("display_name", "Stone deposit")
	rock.set("harvest_uses", 3)
	rock.set("required_tool_type", &"pickaxe")
	rock.set("recommended_tool_id", &"stone_pickaxe")
	rock.set("tool_bonus_amount", 2)
	rock.position = Vector3(x, _terrain_height(x, z), z)
	rock.rotation.y = random.randf_range(0.0, TAU)

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 1.65
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 4
	var rock_instance := MeshInstance3D.new()
	rock_instance.mesh = rock_mesh
	rock_instance.scale = Vector3(
		random.randf_range(0.85, 1.35),
		random.randf_range(0.65, 0.95),
		random.randf_range(0.85, 1.25)
	)
	rock_instance.position.y = 0.56
	rock_instance.material_override = _make_material(Color(0.39, 0.43, 0.42))
	rock.add_child(rock_instance)

	var collision_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.35, 2.0)
	collision_shape.shape = box
	collision_shape.position.y = 0.62
	rock.add_child(collision_shape)

	_world_root.add_child(rock)


func _create_bush(x: float, z: float, random: RandomNumberGenerator) -> void:
	var bush := StaticBody3D.new()
	bush.name = "FiberBush"
	bush.set_script(HARVESTABLE_SCRIPT)
	bush.set("item_id", &"fiber")
	bush.set("item_amount", random.randi_range(2, 3))
	bush.set("display_name", "Wild plant")
	bush.position = Vector3(x, _terrain_height(x, z), z)

	for offset in [Vector3(-0.28, 0.35, 0.0), Vector3(0.22, 0.42, 0.10), Vector3(0.0, 0.38, -0.25)]:
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 0.48
		leaf_mesh.height = 0.78
		leaf_mesh.radial_segments = 7
		leaf_mesh.rings = 4
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.position = offset
		leaf.scale = Vector3(1.0, 0.8, 1.0)
		leaf.material_override = _make_material(Color(0.31, random.randf_range(0.40, 0.49), 0.19))
		bush.add_child(leaf)

	var collision_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.72
	collision_shape.shape = sphere
	collision_shape.position.y = 0.38
	bush.add_child(collision_shape)

	_world_root.add_child(bush)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate() as CharacterBody3D
	_player.name = "Player"
	_player.position = Vector3(0.0, _terrain_height(0.0, 0.0) + 0.12, 0.0)
	add_child(_player)


func _create_hud() -> void:
	_hud = HUD_SCRIPT.new() as CanvasLayer
	_hud.name = "HUD"
	add_child(_hud)
	_hud.call("bind_player", _player)
	_player.call("set_hud", _hud)
	_hud.call("show_message", "You washed ashore. Gather what you need to survive.")

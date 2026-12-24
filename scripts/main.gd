extends Spatial

const PLAYER_SCENE = preload("res://scenes/player.tscn")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const HARVESTABLE = preload("res://scripts/harvestable.gd")
const WATER_SOURCE = preload("res://scripts/water_source.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const ASSET_TEXTURE = preload("res://assets/textures/outlands_atlas.png")

const TEXTURES = preload("res://scripts/textures.gd")
const MODELS = preload("res://scripts/models.gd")
const BEACON = preload("res://scripts/beacon.gd")
const JOURNAL_PAGE = preload("res://scripts/journal_page.gd")
const SPRING_SPOT = Vector2(13.0, -14.0)
const BEACON_SPOT = Vector2(0.0, -22.0)
const WRECK_SPOT = Vector2(-4.0, 24.5)
const PAGE_SPOTS = {"page_wreck": Vector2(-1.0, 22.0), "page_spring": Vector2(10.0, -12.0), "page_west": Vector2(-24.0, 2.0), "page_east": Vector2(23.0, 7.0)}

const RADIUS = 34.0
const SEGMENTS = 84
const PLAYABLE_RADIUS = 29.8
const WATER_LEVEL = -1.05

var _noise = OpenSimplexNoise.new()
var _world = null
var _player = null
var _hud = null
var _asset_meshes = {}
var _asset_material_cache = null
var _boundary_notice_timer = 0.0


func _ready():
	_load_asset_meshes()
	_noise.seed = 731942
	_noise.octaves = 4
	_noise.period = 18.18
	_noise.persistence = 0.5

	_world = Spatial.new()
	add_child(_world)
	_environment()
	_ocean()
	_terrain()
	_grass()
	_coastline()
	_resources()
	_spawn_enemies()
	_create_freshwater_spring()
	_landmarks()
	_spawn_player()
	_spawn_hud()
	AudioManager.start_ambience()


func _process(delta):
	_boundary_notice_timer = max(0.0, _boundary_notice_timer - delta)
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		return

	var position = _player.global_transform.origin
	var flat_position = Vector2(position.x, position.z)
	var outside_island = flat_position.length() > PLAYABLE_RADIUS
	var below_world = position.y < _height(position.x, position.z) - 2.0
	if not outside_island and not below_world:
		return

	var safe_flat = flat_position
	if outside_island:
		if safe_flat.length() < 0.001:
			safe_flat = Vector2(1.0, 0.0)
		safe_flat = safe_flat.normalized() * (PLAYABLE_RADIUS - 0.8)

	var safe_height = _height(safe_flat.x, safe_flat.y) + 0.16
	var safe_transform = _player.global_transform
	safe_transform.origin = Vector3(safe_flat.x, safe_height, safe_flat.y)
	_player.global_transform = safe_transform
	_player.set("velocity", Vector3.ZERO)

	if _boundary_notice_timer <= 0.0 and _player.has_method("show_message"):
		_player.show_message("The rocky shoreline marks the edge of the island.")
		_boundary_notice_timer = 2.5


func _load_asset_meshes():
	for asset_name in [
		"pine_tree", "rock_deposit", "fiber_bush", "berry_bush", "campfire",
		"stone_axe", "stone_pickaxe", "stone_spear", "wood_foundation",
		"wood_wall", "wood_roof", "wood_door", "shore_stalker"
	]:
		var mesh = load("res://assets/models/%s.obj" % asset_name)
		if mesh == null:
			push_error("Missing imported model asset: %s" % asset_name)
		else:
			_asset_meshes[asset_name] = mesh


func _asset_material():
	if _asset_material_cache != null:
		return _asset_material_cache
	var material = SpatialMaterial.new()
	material.albedo_texture = ASSET_TEXTURE
	material.roughness = 0.96
	material.metallic = 0.0
	material.metallic_specular = 0.16
	_asset_material_cache = material
	return _asset_material_cache


func _add_asset(parent, asset_name, position = Vector3.ZERO, scale = Vector3.ONE):
	if not _asset_meshes.has(asset_name):
		return null
	var instance = MeshInstance.new()
	instance.mesh = _asset_meshes[asset_name]
	instance.translation = position
	instance.scale = scale
	instance.material_override = _asset_material()
	instance.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _environment():
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY

	var sky = ProceduralSky.new()
	sky.sky_top_color = Color(0.16, 0.34, 0.52)
	sky.sky_horizon_color = Color(0.70, 0.81, 0.82)
	sky.ground_bottom_color = Color(0.13, 0.19, 0.17)
	sky.ground_horizon_color = Color(0.49, 0.59, 0.53)
	env.background_sky = sky

	# Stronger ambient fill keeps low-poly assets readable on older Intel GPUs.
	env.ambient_light_color = Color(0.76, 0.83, 0.78)
	env.ambient_light_energy = 0.86

	var world_environment = WorldEnvironment.new()
	world_environment.environment = env
	_world.add_child(world_environment)

	var sun = DirectionalLight.new()
	sun.rotation_degrees = Vector3(-51.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.02
	# The old shadow map produced oversized, hard black patches on the water.
	# Use ambient fill and material detail instead of unstable real-time shadows.
	sun.shadow_enabled = false
	_world.add_child(sun)


func _ocean():
	var water_shader = Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	vec2 p = UV * vec2(21.0, 15.0);
	float wave_a = sin(p.x * 0.82 + sin(p.y * 0.43) + TIME * 0.34);
	float wave_b = sin(p.y * 1.17 - p.x * 0.28 - TIME * 0.23);
	float cross_wave = sin((p.x + p.y) * 0.46 + TIME * 0.18);
	float light = 0.5 + wave_a * 0.12 + wave_b * 0.08 + cross_wave * 0.035;
	float glint = pow(max(0.0, wave_a * 0.52 + wave_b * 0.48), 9.0);
	vec3 deep = vec3(0.045, 0.205, 0.255);
	vec3 shallow = vec3(0.105, 0.335, 0.355);
	ALBEDO = mix(deep, shallow, clamp(light, 0.0, 1.0)) + vec3(glint * 0.035);
}
"""
	var material = ShaderMaterial.new()
	material.shader = water_shader

	var mesh = PlaneMesh.new()
	mesh.size = Vector2(220.0, 220.0)
	mesh.material = material

	var ocean = MeshInstance.new()
	ocean.mesh = mesh
	ocean.translation.y = WATER_LEVEL
	ocean.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	_world.add_child(ocean)


func _terrain():
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	for z in range(SEGMENTS):
		var z0 = lerp(-RADIUS, RADIUS, float(z) / SEGMENTS)
		var z1 = lerp(-RADIUS, RADIUS, float(z + 1) / SEGMENTS)
		for x in range(SEGMENTS):
			var x0 = lerp(-RADIUS, RADIUS, float(x) / SEGMENTS)
			var x1 = lerp(-RADIUS, RADIUS, float(x + 1) / SEGMENTS)

			var p00 = Vector3(x0, _height(x0, z0), z0)
			var p10 = Vector3(x1, _height(x1, z0), z0)
			var p01 = Vector3(x0, _height(x0, z1), z1)
			var p11 = Vector3(x1, _height(x1, z1), z1)

			for point in [p00, p10, p01, p10, p11, p01]:
				surface.add_color(_terrain_color_at(point.x, point.z))
				surface.add_uv(Vector2(point.x, point.z) * 0.16)
				surface.add_vertex(point)

	surface.generate_normals()
	var mesh = surface.commit()
	mesh.surface_set_material(0, _terrain_surface_material())

	var instance = MeshInstance.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	_world.add_child(instance)

	var body = StaticBody.new()
	body.name = "IslandGround"
	body.add_to_group("placeable_ground")
	body.collision_layer = 1
	var shape = CollisionShape.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	_world.add_child(body)


func _height(x, z):
	var flat = 1.0 - smoothstep(3.0, 5.5, Vector2(x, z).distance_to(SPRING_SPOT))
	return lerp(_raw_height(x, z), _raw_height(SPRING_SPOT.x, SPRING_SPOT.y), flat)


func _raw_height(x, z):
	var radial = Vector2(x, z).length() / RADIUS
	var broad_noise = _noise.get_noise_2d(x, z) * 1.10
	var rolling_hills = sin(x * 0.105) * sin(z * 0.12) * 0.62
	var inland_height = 1.35 + broad_noise + rolling_hills

	# A broad, walkable sandy shelf transitions into a steep underwater drop.
	var beach = smoothstep(0.74, 0.90, radial)
	var shelf_height = lerp(inland_height, -0.12, beach)
	var outer_drop = smoothstep(0.90, 0.985, radial)
	return lerp(shelf_height, -3.4, outer_drop)



func _terrain_surface_material():
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D grass_tex : hint_albedo;
uniform sampler2D sand_tex : hint_albedo;

void fragment() {
	vec3 base = COLOR.rgb;
	float sand_mask = smoothstep(0.40, 0.62, base.r);
	vec3 grass = texture(grass_tex, UV * 2.2).rgb;
	vec3 sand = texture(sand_tex, UV * 1.7).rgb;
	float broad = texture(grass_tex, UV * 0.23).r;
	ALBEDO = base * mix(grass, sand, sand_mask) * (0.55 + broad * 0.55);
	ROUGHNESS = 1.0;
}
"""
	var material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_param("grass_tex", TEXTURES.tiling("res://assets/textures/ground_detail.png"))
	material.set_shader_param("sand_tex", TEXTURES.tiling("res://assets/textures/sand_detail.png"))
	return material

func _terrain_color_at(x, z):
	var radial = Vector2(x, z).length() / RADIUS
	var grass = Color(0.31, 0.48, 0.24)
	var sand = Color(0.72, 0.62, 0.41)
	var stone = Color(0.39, 0.39, 0.32)

	var color = grass.linear_interpolate(sand, smoothstep(0.75, 0.91, radial))
	color = color.linear_interpolate(stone, smoothstep(0.92, 1.0, radial))

	# Multi-scale color breakup gives the island a textured surface even without
	# expensive normal maps or high-end shader features.
	var broad_detail = _noise.get_noise_2d(x * 2.15 + 93.0, z * 2.15 - 41.0)
	var fine_detail = sin(x * 3.7 + sin(z * 2.9)) * cos(z * 4.1 - x * 1.3)
	var brightness = 0.94 + broad_detail * 0.16 + fine_detail * 0.035
	return Color(
		clamp(color.r * brightness, 0.0, 1.0),
		clamp(color.g * brightness, 0.0, 1.0),
		clamp(color.b * brightness, 0.0, 1.0),
		1.0
	)


func _grass_mesh():
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	for blade_index in range(3):
		var angle = TAU * float(blade_index) / 3.0
		var direction = Vector3(cos(angle), 0.0, sin(angle))
		var side = Vector3(-direction.z, 0.0, direction.x) * 0.052
		var height = 0.22 + float(blade_index % 2) * 0.055
		var tip = Vector3(0.0, height, 0.0) + direction * 0.035

		surface.add_color(Color(0.19, 0.34, 0.13))
		surface.add_vertex(-side)
		surface.add_color(Color(0.31, 0.49, 0.20))
		surface.add_vertex(side)
		surface.add_color(Color(0.48, 0.62, 0.28))
		surface.add_vertex(tip)

	surface.generate_normals()
	return surface.commit()


func _grass():
	var grass = MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.color_format = MultiMesh.COLOR_8BIT
	grass.mesh = _grass_mesh()
	grass.instance_count = 520

	var rng = RandomNumberGenerator.new()
	rng.seed = 449201
	for index in range(grass.instance_count):
		var point = _point(rng, 4.5, 27.5)
		var size = rng.randf_range(0.72, 1.32)
		var transform = Transform()
		transform.basis = Basis().scaled(Vector3(size, size, size))
		transform.origin = Vector3(point.x, _height(point.x, point.y), point.y)
		if point.distance_to(SPRING_SPOT) < 2.8:
			transform.origin.y -= 2.0  # no blades poking through the pool
		grass.set_instance_transform(index, transform)

		var tint = rng.randf_range(0.88, 1.08)
		grass.set_instance_color(index, Color(tint * 0.96, tint, tint * 0.90, 1.0))

	var instance = MultiMeshInstance.new()
	instance.name = "IslandGrass"
	instance.multimesh = grass
	_world.add_child(instance)

	var material = SpatialMaterial.new()
	material.vertex_color_use_as_albedo = true
	material.params_cull_mode = SpatialMaterial.CULL_DISABLED
	material.params_cull_mode = SpatialMaterial.CULL_DISABLED
	material.roughness = 1.0
	grass.mesh.surface_set_material(0, material)


func _coastline():
	var rng = RandomNumberGenerator.new()
	rng.seed = 557102
	var rock_count = 42
	var coast_radius = 31.3

	for index in range(rock_count):
		var angle = TAU * float(index) / float(rock_count)
		angle += rng.randf_range(-0.045, 0.045)
		var radius = coast_radius + rng.randf_range(-0.65, 0.65)
		var x = cos(angle) * radius
		var z = sin(angle) * radius
		var size = rng.randf_range(0.78, 1.28)
		var rock = _add_asset(
			_world,
			"rock_deposit",
			Vector3(x, _height(x, z) - 0.22, z),
			Vector3(size * 1.18, size * 1.05, size * 1.18)
		)
		if rock != null:
			rock.rotation.y = rng.randf_range(0.0, TAU)


func _material(color):
	var material = SpatialMaterial.new()
	material.albedo_color = color
	material.roughness = 0.96
	material.metallic_specular = 0.08
	return material


func _point(rng, min_radius, max_radius):
	var angle = rng.randf_range(0.0, TAU)
	var radius = sqrt(rng.randf_range(min_radius * min_radius, max_radius * max_radius))
	return Vector2(cos(angle) * radius, sin(angle) * radius)


func _config(node, id, amount, label, uses, tool_type = "", tool_id = "", bonus = 0):
	node.set_script(HARVESTABLE)
	node.set("item_id", id)
	node.set("item_amount", amount)
	node.set("display_name", label)
	node.set("harvest_uses", uses)
	node.set("bonus_tool_type", tool_type)
	node.set("recommended_tool_id", tool_id)
	node.set("tool_bonus_amount", bonus)


func _resources():
	var rng = RandomNumberGenerator.new()
	rng.seed = 880241

	for index in range(28):
		var point = _point(rng, 8.0, 25.0)
		if _clear_of_landmarks(point):
			_tree(point.x, point.y)

	for index in range(15):
		var point = _point(rng, 7.0, 27.0)
		if _clear_of_landmarks(point):
			_rock(point.x, point.y, rng)

	for index in range(13):
		var point = _point(rng, 6.0, 25.0)
		if _clear_of_landmarks(point):
			_bush(point.x, point.y, rng)

	for index in range(10):
		var point = _point(rng, 7.0, 24.0)
		if _clear_of_landmarks(point):
			_berry_bush(point.x, point.y, rng)


func _tree(x, z):
	var node = StaticBody.new()
	node.name = "PineTree"
	_config(node, "wood", 1, "Pine tree", 3, "axe", "stone_axe", 2)
	node.translation = Vector3(x, _height(x, z), z)

	var size = 0.88 + abs(_noise.get_noise_2d(x * 2.1, z * 2.1)) * 0.30
	var tree = MeshInstance.new()
	tree.name = "LayeredSpruce"
	tree.mesh = _build_pine_mesh()
	tree.scale = Vector3(size, size, size)
	tree.rotation.y = _noise.get_noise_2d(x + 80.0, z - 30.0) * PI
	tree.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	node.add_child(tree)

	var shape = CapsuleShape.new()
	shape.radius = 0.36 * size
	shape.height = 3.2 * size
	var collision = CollisionShape.new()
	collision.shape = shape
	collision.translation.y = 1.9 * size
	collision.rotation_degrees.x = 90.0
	node.add_child(collision)
	_world.add_child(node)


func _build_pine_mesh():
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	_append_tree_trunk(surface)
	_append_pine_layer(surface, 0.52, 1.22, 1.62, 9, Color(0.075, 0.235, 0.145))
	_append_pine_layer(surface, 1.34, 0.98, 1.58, 9, Color(0.095, 0.305, 0.175))
	_append_pine_layer(surface, 2.12, 0.72, 1.55, 8, Color(0.135, 0.365, 0.205))

	surface.generate_normals()
	var mesh = surface.commit()
	var material = TEXTURES.material("foliage_detail", Color(1, 1, 1), 0.8)
	material.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, material)
	return mesh


func _append_tree_trunk(surface):
	var segments = 7
	for index in range(segments):
		var a0 = TAU * float(index) / float(segments)
		var a1 = TAU * float(index + 1) / float(segments)
		var bottom0 = Vector3(cos(a0) * 0.19, 0.0, sin(a0) * 0.19)
		var bottom1 = Vector3(cos(a1) * 0.19, 0.0, sin(a1) * 0.19)
		var top0 = Vector3(cos(a0) * 0.125, 2.28, sin(a0) * 0.125)
		var top1 = Vector3(cos(a1) * 0.125, 2.28, sin(a1) * 0.125)
		var bark = Color(0.28, 0.17, 0.095)
		var light = 1.0 + 0.12 * sin(float(index) * 2.7)
		bark = Color(bark.r * light, bark.g * light, bark.b * light)
		_push_triangle(surface, bottom0, top0, bottom1, bark)
		_push_triangle(surface, bottom1, top0, top1, bark)


func _append_pine_layer(surface, base_y, radius, height, segments, base_color):
	var tip = Vector3(0.0, base_y + height, 0.0)
	for index in range(segments):
		var angle0 = TAU * float(index) / float(segments)
		var angle1 = TAU * float(index + 1) / float(segments)
		var jitter0 = 1.0 + 0.045 * sin(float(index) * 7.13 + base_y)
		var jitter1 = 1.0 + 0.045 * sin(float(index + 1) * 7.13 + base_y)
		var p0 = Vector3(cos(angle0) * radius * jitter0, base_y, sin(angle0) * radius * jitter0)
		var p1 = Vector3(cos(angle1) * radius * jitter1, base_y, sin(angle1) * radius * jitter1)
		var shade = 0.84 + 0.20 * (0.5 + 0.5 * sin(float(index) * 4.31 + base_y))
		var color = Color(base_color.r * shade, base_color.g * shade, base_color.b * shade)
		_push_triangle(surface, p0, tip, p1, color)


func _push_triangle(surface, a, b, c, color):
	surface.add_color(color)
	surface.add_vertex(a)
	surface.add_color(color)
	surface.add_vertex(c)
	surface.add_color(color)
	surface.add_vertex(b)


func _rock(x, z, rng):
	var node = StaticBody.new()
	node.name = "Rock"
	_config(node, "stone", 1, "Stone deposit", 3, "pickaxe", "stone_pickaxe", 2)
	node.translation = Vector3(x, _height(x, z), z)
	node.rotation.y = rng.randf_range(0.0, TAU)

	var size = rng.randf_range(0.82, 1.18)
	var rock = MeshInstance.new()
	rock.name = "FacetedStoneCluster"
	rock.mesh = _build_rock_mesh(rng)
	rock.scale = Vector3(size, size, size)
	rock.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	node.add_child(rock)

	var shape = BoxShape.new()
	shape.extents = Vector3(1.35, 0.78, 1.25) * size
	var collision = CollisionShape.new()
	collision.shape = shape
	collision.translation.y = 0.70 * size
	node.add_child(collision)
	_world.add_child(node)


func _build_rock_mesh(rng):
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_boulder(surface, Vector3(0.0, 0.0, 0.0), 0.92, 1.46, 9, rng)
	_append_boulder(surface, Vector3(-0.67, 0.0, 0.32), 0.52, 0.88, 8, rng)
	_append_boulder(surface, Vector3(0.64, 0.0, -0.30), 0.46, 0.78, 8, rng)
	surface.generate_normals()
	var mesh = surface.commit()

	var material = TEXTURES.material("stone_detail", Color(1, 1, 1), 0.7)
	material.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, material)
	return mesh


func _append_boulder(surface, center, radius, height, segments, rng):
	var ring_profiles = [
		Vector2(0.58, 0.12),
		Vector2(0.98, 0.38),
		Vector2(0.82, 0.76),
		Vector2(0.43, 0.96)
	]
	var rings = []

	for profile in ring_profiles:
		var ring = []
		for index in range(segments):
			var angle = TAU * float(index) / float(segments)
			var radius_jitter = rng.randf_range(0.88, 1.12)
			var y_jitter = rng.randf_range(-0.055, 0.055) * height
			var point = center + Vector3(
				cos(angle) * radius * profile.x * radius_jitter,
				height * profile.y + y_jitter,
				sin(angle) * radius * profile.x * radius_jitter
			)
			ring.append(point)
		rings.append(ring)

	var stone_palette = [
		Color(0.34, 0.37, 0.36),
		Color(0.43, 0.45, 0.42),
		Color(0.52, 0.52, 0.47),
		Color(0.28, 0.32, 0.32),
		Color(0.61, 0.58, 0.50)
	]

	for level in range(rings.size() - 1):
		for index in range(segments):
			var next_index = (index + 1) % segments
			var color = stone_palette[rng.randi_range(0, stone_palette.size() - 1)]
			_push_triangle(surface, rings[level][index], rings[level + 1][index], rings[level][next_index], color)
			_push_triangle(surface, rings[level][next_index], rings[level + 1][index], rings[level + 1][next_index], color)

	var top = center + Vector3(rng.randf_range(-0.12, 0.12), height * 1.04, rng.randf_range(-0.12, 0.12))
	var top_ring = rings[rings.size() - 1]
	for index in range(segments):
		var next_index = (index + 1) % segments
		var color = stone_palette[rng.randi_range(0, stone_palette.size() - 1)]
		_push_triangle(surface, top_ring[index], top, top_ring[next_index], color)


func _bush(x, z, rng):
	var node = StaticBody.new()
	node.name = "FiberBush"
	_config(node, "fiber", rng.randi_range(2, 3), "Wild plant", 1)
	node.translation = Vector3(x, _height(x, z), z)
	var size = rng.randf_range(0.82, 1.18)
	MODELS.part(node, MODELS.bush(false, rng)).scale = Vector3.ONE * size

	var shape = SphereShape.new()
	shape.radius = 0.72 * size
	var collision = CollisionShape.new()
	collision.shape = shape
	collision.translation.y = 0.38 * size
	node.add_child(collision)
	_world.add_child(node)


func _berry_bush(x, z, rng):
	var node = StaticBody.new()
	node.name = "BerryBush"
	_config(node, "berries", rng.randi_range(2, 4), "Berry bush", 1)
	node.translation = Vector3(x, _height(x, z), z)
	var size = rng.randf_range(0.84, 1.16)
	MODELS.part(node, MODELS.bush(true, rng)).scale = Vector3.ONE * size

	var shape = SphereShape.new()
	shape.radius = 0.68 * size
	var collision = CollisionShape.new()
	collision.shape = shape
	collision.translation.y = 0.36 * size
	node.add_child(collision)
	_world.add_child(node)


func _clear_of_landmarks(point):
	if point.distance_to(BEACON_SPOT) < 6.0 or point.distance_to(WRECK_SPOT) < 5.0 or point.distance_to(SPRING_SPOT) < 3.5:
		return false
	for spot in PAGE_SPOTS.values():
		if point.distance_to(spot) < 2.2:
			return false
	return true


func _ground(spot):
	return Vector3(spot.x, _height(spot.x, spot.y), spot.y)


func _landmarks():
	var beacon = BEACON.new()
	beacon.name = "Beacon"
	beacon.translation = _ground(BEACON_SPOT)
	_world.add_child(beacon)
	for id in PAGE_SPOTS:
		var page = JOURNAL_PAGE.new()
		page.page_id = id
		page.translation = _ground(PAGE_SPOTS[id])
		_world.add_child(page)
	_wreck()


func _wreck():
	var wood = TEXTURES.material("planks", Color(0.45, 0.32, 0.22))
	var wreck = Spatial.new()
	wreck.name = "MeridianWreck"
	wreck.translation = _ground(WRECK_SPOT)
	wreck.rotation_degrees.y = 18.0
	_world.add_child(wreck)
	# [size, position, roll in degrees]
	var parts = [[Vector3(6.0, 0.3, 2.2), Vector3(0, 0.15, 0), 4.0],
		[Vector3(5.6, 1.3, 0.2), Vector3(0, 0.8, 1.15), -9.0],
		[Vector3(3.0, 1.0, 0.2), Vector3(-1.2, 0.6, -1.15), 14.0],
		[Vector3(0.28, 4.6, 0.28), Vector3(1.0, 2.0, 0), -24.0],
		[Vector3(2.4, 0.18, 0.18), Vector3(1.7, 3.2, 0), 12.0]]
	for i in range(6):
		parts.append([Vector3(0.18, 1.7, 0.18), Vector3(-2.5 + i, 0.8, -1.0), -8.0 + i * 3.0])
	for part in parts:
		var mesh = CubeMesh.new()
		mesh.size = part[0]
		var piece = MeshInstance.new()
		piece.mesh = mesh
		piece.material_override = wood
		piece.translation = part[1]
		piece.rotation_degrees.z = part[2]
		wreck.add_child(piece)


func _spawn_enemies():
	var rng = RandomNumberGenerator.new()
	rng.seed = 330817
	for index in range(3):
		var point = _point(rng, 17.0, 25.0)
		var enemy = ENEMY_SCRIPT.new()
		enemy.name = "ShoreStalker_%02d" % (index + 1)
		enemy.translation = Vector3(point.x, _height(point.x, point.y) + 0.08, point.y)
		_world.add_child(enemy)


func _create_freshwater_spring():
	var spring = WATER_SOURCE.new()
	spring.name = "FreshwaterSpring"
	spring.translation = Vector3(13.0, _height(13.0, -14.0), -14.0)
	_world.add_child(spring)


func _spawn_player():
	_player = PLAYER_SCENE.instance()
	_player.translation = Vector3(0.0, _height(0.0, 0.0) + 0.12, 0.0)
	add_child(_player)


func _spawn_hud():
	_hud = HUD_SCRIPT.new()
	add_child(_hud)
	_hud.bind_player(_player)
	_player.set_hud(_hud)
	_hud.show_message("You washed ashore. Gather what you need to survive.")
	if not SaveManager.load_on_start:
		_hud.call_deferred("show_prologue")

	if SaveManager.load_on_start:
		SaveManager.load_on_start = false
		_player.call_deferred("load_game")

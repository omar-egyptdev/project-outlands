extends Spatial
const PLAYER_SCENE=preload("res://scenes/player.tscn")
const HUD_SCRIPT=preload("res://scripts/hud.gd")
const HARVESTABLE=preload("res://scripts/harvestable.gd")
const WATER_SOURCE=preload("res://scripts/water_source.gd")
const ENEMY_SCRIPT=preload("res://scripts/enemy.gd")
const ASSET_TEXTURE=preload("res://assets/textures/outlands_atlas.png")
const RADIUS=34.0
const SEGMENTS=72
var _noise=OpenSimplexNoise.new()
var _world=null
var _player=null
var _hud=null
var _asset_meshes={}
var _asset_material_cache=null
func _ready():
	_load_asset_meshes()
	_noise.seed=731942
	_noise.octaves=3
	_noise.period=18.18
	_noise.persistence=0.5
	_world=Spatial.new()
	add_child(_world)
	_environment()
	_ocean()
	_terrain()
	_resources()
	_spawn_enemies()
	_create_freshwater_spring()
	_spawn_player()
	_spawn_hud()
func _load_asset_meshes():
	for asset_name in ["pine_tree","rock_deposit","fiber_bush","berry_bush","campfire","stone_axe","stone_pickaxe","stone_spear","wood_foundation","wood_wall","wood_roof","wood_door","shore_stalker"]:
		var mesh=load("res://assets/models/%s.obj" % asset_name)
		if mesh == null:
			push_error("Missing imported model asset: %s" % asset_name)
		else:
			_asset_meshes[asset_name]=mesh

func _asset_material():
	if _asset_material_cache != null:
		return _asset_material_cache
	var material=SpatialMaterial.new()
	material.albedo_texture=ASSET_TEXTURE
	material.roughness=0.88
	_asset_material_cache=material
	return material

func _add_asset(parent,asset_name,position=Vector3.ZERO,scale=Vector3.ONE):
	if not _asset_meshes.has(asset_name):
		return null
	var instance=MeshInstance.new()
	instance.mesh=_asset_meshes[asset_name]
	instance.translation=position
	instance.scale=scale
	instance.material_override=_asset_material()
	parent.add_child(instance)
	return instance

func _environment():
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=ProceduralSky.new()
	sky.sky_top_color=Color(0.20,0.38,0.55)
	sky.sky_horizon_color=Color(0.72,0.79,0.78)
	sky.ground_bottom_color=Color(0.12,0.16,0.13)
	sky.ground_horizon_color=Color(0.48,0.55,0.47)
	env.background_sky=sky
	env.ambient_light_color=Color(0.70,0.78,0.83)
	env.ambient_light_energy=0.62
	var we=WorldEnvironment.new()
	we.environment=env
	_world.add_child(we)
	var sun=DirectionalLight.new()
	sun.rotation_degrees=Vector3(-48,-28,0)
	sun.light_energy=1.15
	sun.shadow_enabled=true
	_world.add_child(sun)
func _ocean():
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(220,220)
	var mat=_material(Color(0.055,0.24,0.31))
	mat.roughness=0.28
	mesh.material=mat
	var ocean=MeshInstance.new()
	ocean.mesh=mesh
	ocean.translation.y=-2.22
	_world.add_child(ocean)
func _terrain():
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(SEGMENTS):
		var z0=lerp(-RADIUS,RADIUS,float(z)/SEGMENTS)
		var z1=lerp(-RADIUS,RADIUS,float(z+1)/SEGMENTS)
		for x in range(SEGMENTS):
			var x0=lerp(-RADIUS,RADIUS,float(x)/SEGMENTS)
			var x1=lerp(-RADIUS,RADIUS,float(x+1)/SEGMENTS)
			var p00=Vector3(x0,_height(x0,z0),z0)
			var p10=Vector3(x1,_height(x1,z0),z0)
			var p01=Vector3(x0,_height(x0,z1),z1)
			var p11=Vector3(x1,_height(x1,z1),z1)
			var radial=Vector2((x0+x1)*0.5,(z0+z1)*0.5).length()/RADIUS
			var color=_terrain_color(radial)
			for p in [p00,p01,p10,p10,p01,p11]:
				surface.add_color(color)
				surface.add_vertex(p)
	surface.generate_normals()
	var mesh=surface.commit()
	var mat=_material(Color(1,1,1,1))
	mat.vertex_color_use_as_albedo=true
	mesh.surface_set_material(0,mat)
	var instance=MeshInstance.new()
	instance.mesh=mesh
	_world.add_child(instance)
	var body=StaticBody.new()
	body.add_to_group("placeable_ground")
	var shape=CollisionShape.new()
	shape.shape=mesh.create_trimesh_shape()
	body.add_child(shape)
	_world.add_child(body)
func _height(x,z):
	var r=Vector2(x,z).length()/RADIUS
	var inland=1.0-smoothstep(0.70,1.0,r)
	var hill=sin(x*0.09)*sin(z*0.11)*1.2
	return -2.5+inland*max(0.8,4.4+_noise.get_noise_2d(x,z)*1.8+hill)
func _terrain_color(r):
	return Color(0.25,0.40,0.19).linear_interpolate(Color(0.76,0.67,0.45),smoothstep(0.72,0.84,r))
func _material(color):
	var m=SpatialMaterial.new()
	m.albedo_color=color
	m.roughness=0.9
	return m
func _point(rng,min_r,max_r):
	var a=rng.randf_range(0,TAU)
	var r=sqrt(rng.randf_range(min_r*min_r,max_r*max_r))
	return Vector2(cos(a)*r,sin(a)*r)
func _config(node,id,amount,label,uses,tool_type="",tool_id="",bonus=0):
	node.set_script(HARVESTABLE)
	node.set("item_id",id)
	node.set("item_amount",amount)
	node.set("display_name",label)
	node.set("harvest_uses",uses)
	node.set("bonus_tool_type",tool_type)
	node.set("recommended_tool_id",tool_id)
	node.set("tool_bonus_amount",bonus)
func _resources():
	var rng=RandomNumberGenerator.new()
	rng.seed=880241
	for i in range(28):
		var p=_point(rng,8,25)
		_tree(p.x,p.y)
	for i in range(15):
		var p=_point(rng,7,27)
		_rock(p.x,p.y,rng)
	for i in range(13):
		var p=_point(rng,6,25)
		_bush(p.x,p.y,rng)
	for i in range(10):
		var p=_point(rng,7,24)
		_berry_bush(p.x,p.y,rng)
func _add_mesh(parent,mesh,color,pos):
	var mi=MeshInstance.new()
	mi.mesh=mesh
	mi.translation=pos
	mi.material_override=_material(color)
	parent.add_child(mi)
func _tree(x,z):
	var node=StaticBody.new()
	node.name="PineTree"
	_config(node,"wood",1,"Pine tree",3,"axe","stone_axe",2)
	node.translation=Vector3(x,_height(x,z),z)
	_add_asset(node,"pine_tree")
	var shape=CapsuleShape.new()
	shape.radius=0.60
	shape.height=4.55
	var collision=CollisionShape.new()
	collision.shape=shape
	collision.translation.y=2.15
	node.add_child(collision)
	_world.add_child(node)

func _rock(x,z,rng):
	var node=StaticBody.new()
	node.name="Rock"
	_config(node,"stone",1,"Stone deposit",3,"pickaxe","stone_pickaxe",2)
	node.translation=Vector3(x,_height(x,z),z)
	node.rotation.y=rng.randf_range(0,TAU)
	_add_asset(node,"rock_deposit")
	var shape=BoxShape.new()
	shape.extents=Vector3(1.1,0.68,1.0)
	var collision=CollisionShape.new()
	collision.shape=shape
	collision.translation.y=0.62
	node.add_child(collision)
	_world.add_child(node)

func _bush(x,z,rng):
	var node=StaticBody.new()
	node.name="FiberBush"
	_config(node,"fiber",rng.randi_range(2,3),"Wild plant",1)
	node.translation=Vector3(x,_height(x,z),z)
	_add_asset(node,"fiber_bush")
	var shape=SphereShape.new()
	shape.radius=0.72
	var collision=CollisionShape.new()
	collision.shape=shape
	collision.translation.y=0.38
	node.add_child(collision)
	_world.add_child(node)

func _berry_bush(x,z,rng):
	var node=StaticBody.new()
	node.name="BerryBush"
	_config(node,"berries",rng.randi_range(2,4),"Berry bush",1)
	node.translation=Vector3(x,_height(x,z),z)
	_add_asset(node,"berry_bush")
	var shape=SphereShape.new()
	shape.radius=0.68
	var collision=CollisionShape.new()
	collision.shape=shape
	collision.translation.y=0.36
	node.add_child(collision)
	_world.add_child(node)

func _spawn_enemies():
	var rng=RandomNumberGenerator.new()
	rng.seed=330817
	for index in range(3):
		var point=_point(rng,17.0,25.0)
		var enemy=ENEMY_SCRIPT.new()
		enemy.name="ShoreStalker_%02d" % (index+1)
		enemy.translation=Vector3(point.x,_height(point.x,point.y)+0.08,point.y)
		_world.add_child(enemy)

func _create_freshwater_spring():
	var spring=WATER_SOURCE.new()
	spring.name="FreshwaterSpring"
	spring.translation=Vector3(13.0,_height(13.0,-14.0),-14.0)
	_world.add_child(spring)
func _spawn_player():
	_player=PLAYER_SCENE.instance()
	_player.translation=Vector3(0,_height(0,0)+0.12,0)
	add_child(_player)
func _spawn_hud():
	_hud=HUD_SCRIPT.new()
	add_child(_hud)
	_hud.bind_player(_player)
	_player.set_hud(_hud)
	_hud.show_message("You washed ashore. Gather what you need to survive.")
	if SaveManager.load_on_start:
		SaveManager.load_on_start=false
		_player.call_deferred("load_game")

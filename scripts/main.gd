extends Spatial
const PLAYER_SCENE=preload("res://scenes/player.tscn")
const HUD_SCRIPT=preload("res://scripts/hud.gd")
const HARVESTABLE=preload("res://scripts/harvestable.gd")
const WATER_SOURCE=preload("res://scripts/water_source.gd")
const RADIUS=34.0
const SEGMENTS=72
var _noise=OpenSimplexNoise.new()
var _world=null
var _player=null
var _hud=null
func _ready():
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
 _create_freshwater_spring()
 _spawn_player()
 _spawn_hud()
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
 var n=StaticBody.new()
 n.name="PineTree"
 _config(n,"wood",1,"Pine tree",3,"axe","stone_axe",2)
 n.translation=Vector3(x,_height(x,z),z)
 var trunk=CylinderMesh.new()
 trunk.top_radius=0.16
 trunk.bottom_radius=0.25
 trunk.height=2.5
 trunk.radial_segments=7
 _add_mesh(n,trunk,Color(0.31,0.20,0.11),Vector3(0,1.25,0))
 var low=CylinderMesh.new()
 low.top_radius=0
 low.bottom_radius=1.15
 low.height=2.7
 low.radial_segments=7
 _add_mesh(n,low,Color(0.16,0.32,0.17),Vector3(0,2.65,0))
 var high=CylinderMesh.new()
 high.top_radius=0
 high.bottom_radius=0.82
 high.height=2.25
 high.radial_segments=7
 _add_mesh(n,high,Color(0.21,0.39,0.20),Vector3(0,3.72,0))
 var shape=CapsuleShape.new()
 shape.radius=0.58
 shape.height=4.6
 var c=CollisionShape.new()
 c.shape=shape
 c.translation.y=2.15
 n.add_child(c)
 _world.add_child(n)
func _rock(x,z,rng):
 var n=StaticBody.new()
 n.name="Rock"
 _config(n,"stone",1,"Stone deposit",3,"pickaxe","stone_pickaxe",2)
 n.translation=Vector3(x,_height(x,z),z)
 n.rotation.y=rng.randf_range(0,TAU)
 var mesh=SphereMesh.new()
 mesh.radius=1
 mesh.height=1.65
 mesh.radial_segments=8
 mesh.rings=4
 var mi=MeshInstance.new()
 mi.mesh=mesh
 mi.scale=Vector3(rng.randf_range(0.85,1.35),rng.randf_range(0.65,0.95),rng.randf_range(0.85,1.25))
 mi.translation.y=0.56
 mi.material_override=_material(Color(0.39,0.43,0.42))
 n.add_child(mi)
 var box=BoxShape.new()
 box.extents=Vector3(1.1,0.675,1.0)
 var c=CollisionShape.new()
 c.shape=box
 c.translation.y=0.62
 n.add_child(c)
 _world.add_child(n)
func _bush(x,z,rng):
 var n=StaticBody.new()
 n.name="FiberBush"
 _config(n,"fiber",rng.randi_range(2,3),"Wild plant",1)
 n.translation=Vector3(x,_height(x,z),z)
 for pos in [Vector3(-0.28,0.35,0),Vector3(0.22,0.42,0.10),Vector3(0,0.38,-0.25)]:
  var mesh=SphereMesh.new()
  mesh.radius=0.48
  mesh.height=0.78
  mesh.radial_segments=7
  mesh.rings=4
  var mi=MeshInstance.new()
  mi.mesh=mesh
  mi.translation=pos
  mi.material_override=_material(Color(0.31,rng.randf_range(0.40,0.49),0.19))
  n.add_child(mi)
 var sphere=SphereShape.new()
 sphere.radius=0.72
 var c=CollisionShape.new()
 c.shape=sphere
 c.translation.y=0.38
 n.add_child(c)
 _world.add_child(n)
func _berry_bush(x,z,rng):
 var n=StaticBody.new()
 n.name="BerryBush"
 _config(n,"berries",rng.randi_range(2,4),"Berry bush",1)
 n.translation=Vector3(x,_height(x,z),z)
 for pos in [Vector3(-0.28,0.36,0),Vector3(0.22,0.43,0.12),Vector3(0,0.35,-0.24)]:
  var mesh=SphereMesh.new()
  mesh.radius=0.42
  mesh.height=0.70
  mesh.radial_segments=7
  mesh.rings=4
  var leaf=MeshInstance.new()
  leaf.mesh=mesh
  leaf.translation=pos
  leaf.material_override=_material(Color(0.18,rng.randf_range(0.34,0.42),0.17))
  n.add_child(leaf)
 for pos in [Vector3(-0.18,0.48,0.20),Vector3(0.17,0.52,-0.08),Vector3(0.04,0.29,-0.34)]:
  var mesh=SphereMesh.new()
  mesh.radius=0.105
  mesh.height=0.13
  mesh.radial_segments=6
  mesh.rings=3
  var berry=MeshInstance.new()
  berry.mesh=mesh
  berry.translation=pos
  berry.material_override=_material(Color(0.72,0.10,0.16))
  n.add_child(berry)
 var shape=SphereShape.new()
 shape.radius=0.68
 var c=CollisionShape.new()
 c.shape=shape
 c.translation.y=0.36
 n.add_child(c)
 _world.add_child(n)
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

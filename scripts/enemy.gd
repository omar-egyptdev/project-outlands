extends KinematicBody

## Shore Stalker: hostile shell-backed island predator.
export(float) var max_health=58.0
export(float) var move_speed=2.25
export(float) var attack_damage=8.0
export(float) var attack_range=1.65
export(float) var attack_interval=1.55
var health=58.0
var _attack_timer=1.0
var _velocity=Vector3.ZERO
var _target=null
var _dead=false
func _ready():
 add_to_group("enemies")
 health=max_health
 var collision=CollisionShape.new()
 var shape=CapsuleShape.new()
 shape.radius=0.43
 shape.height=1.25
 collision.shape=shape
 collision.translation.y=0.62
 add_child(collision)
 var model=MeshInstance.new()
 model.mesh=load("res://assets/models/shore_stalker.obj")
 var material=SpatialMaterial.new()
 material.albedo_texture=load("res://assets/textures/outlands_atlas.png")
 material.roughness=0.88
 model.material_override=material
 add_child(model)
func _physics_process(delta):
 if _dead:
  return
 _attack_timer=max(0.0,_attack_timer-delta)
 if _target==null or not is_instance_valid(_target):
  var players=get_tree().get_nodes_in_group("player")
  if players.empty():
   return
  _target=players[0]
 if not _target.is_inside_tree() or (_target.has_method("is_dead") and _target.is_dead()):
  return
 var difference=_target.global_transform.origin-global_transform.origin
 var flat=Vector3(difference.x,0.0,difference.z)
 var distance=flat.length()
 if distance>24.0:
  return
 if distance>attack_range:
  var direction=flat.normalized()
  _velocity.x=direction.x*move_speed
  _velocity.z=direction.z*move_speed
  rotation.y=atan2(-direction.x,-direction.z)
  if not is_on_floor():
   _velocity.y-=float(ProjectSettings.get_setting("physics/3d/default_gravity"))*delta
  else:
   _velocity.y=0.0
  _velocity=move_and_slide(_velocity,Vector3.UP)
 else:
  _velocity.x=0.0
  _velocity.z=0.0
  if _attack_timer<=0.0:
   _attack_timer=attack_interval
   if _target.has_method("take_damage"):
    _target.take_damage(attack_damage)
   AudioManager.play("enemy_growl",-7.0,rand_range(0.92,1.08))
func interact(actor):
 if _dead or actor==null:
  return false
 var tool_type=str(actor.call("get_equipped_tool_type")) if actor.has_method("get_equipped_tool_type") else ""
 var equipped_id=InventoryManager.get_selected_item_id()
 var damage=8.0
 if tool_type=="axe":
  damage=28.0
 elif tool_type=="pickaxe":
  damage=19.0
 elif tool_type=="spear":
  damage=38.0
 var broke=false
 if tool_type in ["axe","pickaxe","spear"]:
  InventoryManager.damage_selected_item(1)
  broke=InventoryManager.get_selected_item_id()!=equipped_id
 health=max(0.0,health-damage)
 AudioManager.play("enemy_hit",-4.0,rand_range(0.92,1.08))
 if actor.has_method("show_message"):
  var message="Shore Stalker hit for %d damage. Health: %d/%d."%[int(damage),int(health),int(max_health)]
  if broke:
   message+=" Your weapon broke."
  actor.call("show_message",message)
 if health<=0.0:
  _die(actor)
 return true
func _die(actor):
 _dead=true
 ProgressionManager.record_predator_defeated()
 AudioManager.play("enemy_hit",-2.0,0.78)
 if InventoryManager.can_add_item("raw_meat",2):
  InventoryManager.add_item("raw_meat",2)
  if actor.has_method("show_message"):
   actor.call("show_message","Shore Stalker defeated. Collected 2 Raw Meat.")
 elif actor.has_method("show_message"):
  actor.call("show_message","Shore Stalker defeated, but your inventory is full.")
 queue_free()

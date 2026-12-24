extends KinematicBody

## Shore Stalker AI: wander, chase, wind up, lunge, recover.
const MODELS = preload("res://scripts/models.gd")
enum State {WANDER, CHASE, WINDUP, RECOVER}
const SPAWN_GRACE = 25.0
const AGGRO_RANGE = 10.0
const LOSE_RANGE = 18.0
export(float) var max_health=58.0
export(float) var move_speed=3.1
export(float) var attack_damage=8.0
export(float) var attack_range=1.9
export(float) var attack_interval=1.4
var health=58.0
var display_name="Shore Stalker"
var is_boss=false
var model_scale=1.0
var _state=State.WANDER
var _timer=0.0
var _age=0.0
var _phase=0.0
var _velocity=Vector3.ZERO
var _knock=Vector3.ZERO
var _home=Vector3.ZERO
var _goal=Vector3.ZERO
var _side=1.0
var _blocked=0.0
var _flash=0.0
var _angry=false
var _target=null
var _dead=false
var _rig={}
func _ready():
 add_to_group("enemies")
 health=max_health
 _home=translation
 _goal=translation
 var collision=CollisionShape.new()
 var shape=SphereShape.new()
 shape.radius=0.62*model_scale
 collision.shape=shape
 collision.translation.y=0.62*model_scale
 add_child(collision)
 var visual=Spatial.new()
 visual.scale=Vector3.ONE*model_scale
 add_child(visual)
 _rig=MODELS.stalker(visual,is_boss)

func _physics_process(delta):
 if _dead:
  return
 _age+=delta
 _timer-=delta
 _flash=max(0.0,_flash-delta)
 if _target==null or not is_instance_valid(_target):
  var players=get_tree().get_nodes_in_group("player")
  _target=players[0] if not players.empty() else null
 var here=global_transform.origin
 var to_player=Vector3.ZERO
 var distance=1000.0
 if _target!=null and _target.is_inside_tree() and not (_target.has_method("is_dead") and _target.is_dead()):
  to_player=_target.global_transform.origin-here
  to_player.y=0.0
  distance=to_player.length()
 var wish=Vector3.ZERO
 var face=Vector3.ZERO
 var reach=attack_range*(1.0 if not is_boss else 1.25)
 match _state:
  State.WANDER:
   if (is_boss or _angry or (_age>SPAWN_GRACE and distance<AGGRO_RANGE)) and distance<1000.0:
    _state=State.CHASE
    AudioManager.play("enemy_growl",-9.0,rand_range(0.9,1.1))
   else:
    if _timer<=0.0:
     _timer=rand_range(2.5,6.0)
     _goal=_home+Vector3(rand_range(-4,4),0,rand_range(-4,4))
    var walk=_goal-here
    walk.y=0.0
    if walk.length()>0.6:
     wish=walk.normalized()*move_speed*0.35
     face=walk
  State.CHASE:
   face=to_player
   if distance>(1000.0 if is_boss else LOSE_RANGE):
    _state=State.WANDER
    _angry=false
   elif distance<=reach:
    _state=State.WINDUP
    _timer=0.55
   else:
    wish=to_player.normalized()*move_speed
  State.WINDUP:
   face=to_player
   if _timer<=0.0:
    _state=State.RECOVER
    _timer=attack_interval
    _knock=to_player.normalized()*3.5
    if distance<=reach+0.5 and _target.has_method("take_damage"):
     _target.take_damage(attack_damage)
     if _target.has_method("push"):
      _target.push(to_player.normalized()*4.5)
    AudioManager.play("enemy_growl",-6.0,rand_range(1.05,1.2))
  State.RECOVER:
   face=to_player
   if _timer<=0.0:
    _state=State.CHASE
 # Slide around trees and rocks instead of pushing into them.
 _blocked=max(0.0,_blocked-delta)
 if _blocked>0.0 and wish!=Vector3.ZERO:
  wish=wish.rotated(Vector3.UP,_side*1.3)
 if face.length()>0.1:
  rotation.y=lerp_angle(rotation.y,atan2(-face.x,-face.z),min(1.0,delta*8.0))
 _velocity.x=move_toward(_velocity.x,wish.x,14.0*delta)
 _velocity.z=move_toward(_velocity.z,wish.z,14.0*delta)
 _velocity.y=-0.5 if is_on_floor() else _velocity.y-18.0*delta
 _knock=_knock.linear_interpolate(Vector3.ZERO,min(1.0,delta*7.0))
 var snap=Vector3.DOWN*0.4 if is_on_floor() else Vector3.ZERO
 var moved=move_and_slide_with_snap(_velocity+_knock,snap,Vector3.UP,true)
 _velocity.y=moved.y
 if is_on_wall() and _blocked<=0.0 and wish.length()>0.5:
  _blocked=0.6
  _side=-_side
 var flat=Vector2(translation.x,translation.z)
 if flat.length()>29.0:
  flat=flat.normalized()*29.0
  translation=Vector3(flat.x,translation.y,flat.y)
 _animate(delta,Vector2(moved.x,moved.z).length())

func _animate(delta,speed):
 _phase+=delta*(2.0+speed*4.0)
 var stride=clamp(speed/move_speed,0.0,1.0)
 for i in range(_rig.legs.size()):
  var wave=sin(_phase+i*2.1+(PI if i>2 else 0.0))
  _rig.legs[i].rotation=Vector3(0,wave*0.45*stride,max(0.0,cos(_phase+i*2.1))*0.3*stride*(1 if i>2 else -1))
 var raise=0.0
 var lean=0.0
 if _state==State.WINDUP:
  raise=1.0-clamp(_timer/0.55,0.0,1.0)
  lean=raise*0.28
 for claw in _rig.claws:
  claw.rotation.x=lerp(claw.rotation.x,raise*1.1+sin(_phase*0.6)*0.08,min(1.0,delta*14.0))
 _rig.body.rotation.x=lerp(_rig.body.rotation.x,lean,min(1.0,delta*10.0))
 _rig.body.translation.y=abs(sin(_phase))*0.05*stride+sin(_age*2.0)*0.015
 _rig.body.scale=Vector3.ONE*(1.0+_flash*0.6)

func interact(actor):
 if _dead or actor==null:
  return false
 var tool_type=str(actor.call("get_equipped_tool_type")) if actor.has_method("get_equipped_tool_type") else ""
 var equipped_id=InventoryManager.get_selected_item_id()
 var damage={"axe":28.0,"pickaxe":19.0,"spear":38.0}.get(tool_type,8.0)
 var broke=false
 if tool_type in ["axe","pickaxe","spear"]:
  InventoryManager.damage_selected_item(1)
  broke=InventoryManager.get_selected_item_id()!=equipped_id
 health=max(0.0,health-damage)
 _angry=true
 _flash=0.12
 if actor is Spatial and actor.is_inside_tree() and is_inside_tree():
  var away=global_transform.origin-actor.global_transform.origin
  away.y=0.0
  _knock=away.normalized()*(2.0 if is_boss else 6.0)
 AudioManager.play("enemy_hit",-4.0,rand_range(0.92,1.08))
 if actor.has_method("show_message"):
  var message="%s hit for %d damage."%[display_name,int(damage)]
  if broke:
   message+=" Your weapon broke."
  actor.call("show_message",message)
 if health<=0.0:
  _die(actor)
 return true
func _die(actor):
 _dead=true
 if is_boss:
  ProgressionManager.record_boss_defeated()
 else:
  ProgressionManager.record_predator_defeated()
 AudioManager.play("enemy_hit",-2.0,0.78)
 var message=display_name+" defeated, but your inventory is full."
 if InventoryManager.can_add_item("raw_meat",2):
  InventoryManager.add_item("raw_meat",2)
  message=display_name+" defeated. Collected 2 Raw Meat."
 if actor.has_method("show_message"):
  actor.call("show_message",message)
 queue_free()

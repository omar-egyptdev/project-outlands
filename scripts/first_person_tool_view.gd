extends Spatial
const AXE_ID="stone_axe"
const PICKAXE_ID="stone_pickaxe"
const SPEAR_ID="stone_spear"
var _pivot=null
var _axe=null
var _pickaxe=null
var _spear=null
var _rest_position=Vector3.ZERO
var _rest_rotation=Vector3.ZERO
var _swing_time=-1.0
var _time=0.0
const MODELS=preload("res://scripts/models.gd")
func _ready():
 _pivot=Spatial.new()
 _pivot.translation=Vector3(0.39,-0.38,-0.72)
 _pivot.rotation_degrees=Vector3(-9,-18,12)
 add_child(_pivot)
 _rest_position=_pivot.translation
 _rest_rotation=_pivot.rotation
 _axe=_create_tool("stone_axe")
 _pickaxe=_create_tool("stone_pickaxe")
 _spear=_create_tool("stone_spear")
 InventoryManager.connect("inventory_changed",self,"_refresh")
 InventoryManager.connect("selected_slot_changed",self,"_refresh")
 _refresh()
func _create_tool(asset_name):
 var instance=MeshInstance.new()
 instance.mesh=MODELS.tool_mesh(asset_name.replace("stone_",""))
 _pivot.add_child(instance)
 return instance
func _refresh(_index = null):
 if _axe==null:
  return
 var selected=InventoryManager.get_selected_item_id()
 _axe.visible=selected==AXE_ID
 _pickaxe.visible=selected==PICKAXE_ID
 _spear.visible=selected==SPEAR_ID
 _pivot.visible=_axe.visible or _pickaxe.visible or _spear.visible
func play_swing():
 if _pivot.visible:
  _swing_time=0.0
func _process(delta):
 _time+=delta
 var body=get_parent().get_parent().get_parent()
 var speed=Vector2(body.velocity.x,body.velocity.z).length() if "velocity" in body else 0.0
 var step=_time*(9.0 if speed>1.0 else 1.6)
 var sway=Vector3(cos(step*0.5),sin(step),0)*(0.022 if speed>1.0 else 0.006)
 var amount=0.0
 if _swing_time>=0.0:
  _swing_time+=delta
  var progress=clamp(_swing_time/0.34,0.0,1.0)
  amount=sin(progress*PI)
  if progress>=1.0:
   _swing_time=-1.0
 _pivot.rotation=_rest_rotation+Vector3(-1.15,0.1,0.35)*amount
 _pivot.translation=_rest_position+sway+Vector3(-0.14,0.03,-0.1)*amount

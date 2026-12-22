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
 instance.mesh=load("res://assets/models/%s.obj"%asset_name)
 var material=SpatialMaterial.new()
 material.albedo_texture=load("res://assets/textures/outlands_atlas.png")
 material.roughness=0.78
 instance.material_override=material
 instance.scale=Vector3(0.66,0.66,0.66)
 _pivot.add_child(instance)
 return instance
func _refresh():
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
 if _swing_time<0.0:
  return
 _swing_time+=delta
 var progress=clamp(_swing_time/0.30,0.0,1.0)
 var amount=progress/0.34 if progress<0.34 else 1.0-(progress-0.34)/0.66
 _pivot.rotation=_rest_rotation+Vector3(-0.92,-0.08,0.20)*amount
 _pivot.translation=_rest_position+Vector3(-0.035,0.045,0.07)*amount
 if progress>=1.0:
  _swing_time=-1.0
  _pivot.rotation=_rest_rotation
  _pivot.translation=_rest_position

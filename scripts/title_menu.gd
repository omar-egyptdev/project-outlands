extends Control

## Main menu: new expedition, continue from local save, or quit.
func _ready():
 pause_mode=Node.PAUSE_MODE_PROCESS
 _build_menu()
func _build_menu():
 var background=ColorRect.new()
 background.color=Color(0.035,0.065,0.075,1.0)
 background.anchor_right=1.0
 background.anchor_bottom=1.0
 add_child(background)
 for i in range(7):
  var band=ColorRect.new()
  band.color=Color(0.06+i*0.006,0.11+i*0.004,0.105+i*0.003,0.48)
  band.anchor_left=float(i)/7.0
  band.anchor_right=float(i+1)/7.0
  band.anchor_bottom=1.0
  add_child(band)
 var panel=PanelContainer.new()
 panel.anchor_left=0.5
 panel.anchor_right=0.5
 panel.anchor_top=0.5
 panel.anchor_bottom=0.5
 panel.margin_left=-230
 panel.margin_right=230
 panel.margin_top=-235
 panel.margin_bottom=235
 var ps=StyleBoxFlat.new()
 ps.bg_color=Color(0.035,0.055,0.058,0.96)
 ps.border_color=Color(0.39,0.53,0.39,0.9)
 ps.set_border_width_all(2)
 ps.set_corner_radius_all(8)
 ps.content_margin_left=30
 ps.content_margin_right=30
 ps.content_margin_top=30
 ps.content_margin_bottom=30
 panel.add_stylebox_override("panel",ps)
 add_child(panel)
 var col=VBoxContainer.new()
 col.alignment=VBoxContainer.ALIGN_CENTER
 col.add_constant_override("separation",14)
 panel.add_child(col)
 var title=Label.new()
 title.text="OUTLANDS"
 title.align=Label.ALIGN_CENTER
 title.add_color_override("font_color",Color(0.87,0.86,0.69))
 title.rect_min_size=Vector2(0,62)
 col.add_child(title)
 var sub=Label.new()
 sub.text="THE LIGHT WENT OUT. SOMEONE HAS TO KEEP IT."
 sub.align=Label.ALIGN_CENTER
 sub.add_color_override("font_color",Color(0.57,0.70,0.61))
 col.add_child(sub)
 var spacer=Control.new()
 spacer.rect_min_size=Vector2(0,22)
 col.add_child(spacer)
 _add_button(col,"NEW EXPEDITION","_new_expedition")
 var continue_button=_add_button(col,"CONTINUE","_continue_expedition")
 var file=File.new()
 continue_button.disabled=not file.file_exists("user://project_outlands_save.json")
 _add_button(col,"QUIT","_quit_game")
 var footer=Label.new()
 footer.text="GODOT 3.6.3  /  GLES2  /  EARLY ACCESS"
 footer.align=Label.ALIGN_CENTER
 footer.add_color_override("font_color",Color(0.40,0.51,0.46))
 col.add_child(footer)
func _add_button(parent,text_value,method_name):
 var button=Button.new()
 button.text=text_value
 button.rect_min_size=Vector2(0,52)
 button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var normal=StyleBoxFlat.new()
 normal.bg_color=Color(0.10,0.17,0.15,1)
 normal.border_color=Color(0.29,0.42,0.33,1)
 normal.set_border_width_all(1)
 normal.set_corner_radius_all(4)
 var hover=normal.duplicate()
 hover.bg_color=Color(0.16,0.27,0.21,1)
 button.add_stylebox_override("normal",normal)
 button.add_stylebox_override("hover",hover)
 button.add_stylebox_override("pressed",hover)
 button.add_color_override("font_color",Color(0.91,0.93,0.84))
 button.connect("pressed",self,method_name)
 parent.add_child(button)
 return button
func _new_expedition():
 SaveManager.load_on_start = false
 InventoryManager.clear()
 ProgressionManager.reset_state()
 get_tree().change_scene("res://scenes/main.tscn")
func _continue_expedition():
 SaveManager.load_on_start=true
 get_tree().change_scene("res://scenes/main.tscn")
func _quit_game():
 get_tree().quit()

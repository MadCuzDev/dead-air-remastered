extends SceneTree
func _initialize():
 var w=load("res://world.gd").new()
 var count=0
 for k in ["litter", "lift", "legl", "troffer", "arml", "oxygen", "fan_case", "bootr", "skull", "locker", "bootl", "bulkhead", "overhead", "flex", "valves", "sconce", "console", "crew", "impeller", "loops", "louvre", "armr", "switches", "legr", "trim", "receiver", "thorax", "listener_human_head", "listener_human_body", "listener_human_arml", "listener_human_armr", "listener_human_legl", "listener_human_legr"]:
  var model=w.prop(w,k)
  if model.mesh.get_surface_count()>0:count+=1
 print(count," meshes read")
 w.free()
 quit(0 if count==33 else 1)

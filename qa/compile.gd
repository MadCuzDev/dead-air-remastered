extends SceneTree
# Compiles every script in the project so syntax errors surface in headless CI.

func _init():
 for f in ["main","ui","sim","world","footholds","weaver_leg","weaver","sound"]:
  var s=load("res://"+f+".gd")
  if s==null or not s.can_instantiate():
   print("COMPILE FAILED: "+f+".gd")
   quit(1)
   return
 print("All game scripts compile.")
 quit()

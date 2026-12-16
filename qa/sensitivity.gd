extends SceneTree
var m
var failures=0

func _initialize():
 call_deferred("test")

func check(ok,label):
 if not ok:
  push_error(label)
  failures+=1

func click(caption):
 for row in m.hud.buttons:
  if row[1]==caption:
   row[0].pressed.emit()
   return
 check(false,"Missing "+caption)

func test():
 if not OS.has_environment("DEAD_AIR_TEST") or DisplayServer.get_name()!="headless":
  print("Use the isolated qa/sensitivity.sh launcher.")
  quit(2)
  return
 m=load("res://main.tscn").instantiate()
 root.add_child(m)
 m.hud.main=m
 root.add_child(m.hud)
 m.hud.size=Vector2(1280,720)
 if OS.get_cmdline_user_args().has("verify"):
  check(is_equal_approx(m.sensitivity,.37),"Persisted setting")
 else:
  check(is_equal_approx(m.sensitivity,1.),"Default sensitivity")
  m.page("options")
  var slider=m.hud.mouse_slider
  slider.value=195
  click("+")
  check(is_equal_approx(m.sensitivity,1.96),"Increment")
  click("−")
  check(is_equal_approx(m.sensitivity,1.95),"Decrement")
  slider.value=999
  check(is_equal_approx(m.sensitivity,4.),"Maximum")
  slider.value=0
  check(is_equal_approx(m.sensitivity,.01),"Minimum")
  click("RESET")
  check(is_equal_approx(m.sensitivity,1.),"Reset")
  m.page("pause")
  click("SETTINGS")
  slider=m.hud.mouse_slider
  slider.drag_started.emit()
  slider.value=37
  slider.drag_ended.emit(true)
  var file=ConfigFile.new()
  check(file.load("user://settings.cfg")==OK and is_equal_approx(file.get_value("user","mouse"),.37),"Saved on release")
  var ev=InputEventMouseMotion.new()
  ev.relative=Vector2(30,-10)
  ev.screen_relative=Vector2(60,-20)
  m._input(ev)
  check(m.angle==0. and m.pitch==0.,"No movement in Settings")
  click("BACK")
  click("RESUME")
  m._input(ev)
  check(is_equal_approx(m.angle,-60*.0023*.37) and is_equal_approx(m.pitch,20*.0023*.37),"Both axes use unscaled motion")
 m.hud.free()
 m.hud=load("res://ui.gd").new()
 m.free()
 print("Mouse checks ",OS.get_cmdline_user_args()," failures = ",failures)
 quit(failures)

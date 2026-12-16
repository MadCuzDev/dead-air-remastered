extends Node
var role
var game
var done=false
func _ready():
 game=get_parent()
 game.address="127.0.0.1"
 role=OS.get_cmdline_user_args()[0]
 if role=="host":
  game.choice=1
  game.start(true)
  game.deploy()
  game.sim.awake=true
  game.sim.rest=12.
 else:
  game.choice=0
  game.join()

func _process(_dt):
 if game.mode!="play" or done or game.sim.crew.size()!=2: return
 done=true
 if game.sim.kind!=1 or not game.sim.awake:
  push_error("Late join did not synchronize")
  get_tree().quit(1)
  return
 print("Weaver synchronized for ",role)
 await get_tree().create_timer(1.7 if role=="host" else .3).timeout
 game.leave()
 if role!="host" and game.sim.kind!=0:
  push_error("Joining changed local selection")
  get_tree().quit(1)
  return
 await get_tree().create_timer(.4).timeout
 get_tree().quit()

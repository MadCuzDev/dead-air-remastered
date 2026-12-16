extends Node
var m
var role
var selected=false
var started=false
var did_ping=false
func _ready():
 m=get_parent()
 role=OS.get_cmdline_user_args()[0]
 m.nick=role
 m.address="127.0.0.1"
 if role=="host":
  m.choice=0
  m.start(true)
 else: m.join()
func _process(dt):
 if m.mode=="lobby" and m.sim.crew.size()==4:
  if role=="host" and not selected:
   selected=true
   m.cycle_monster()
   await get_tree().create_timer(.5).timeout
   m.deploy()
   m.sim.beast=Vector2(8,12)*m.sim.CELL
   m.sim.awake=true
   m.sim.start_climb(m.sim.START)
   m.sim.crawl_wall(1.56)
   m.sim.rest=8.
  elif role!="host" and m.sim.kind==1:
   m.cycle_monster()
   selected=m.sim.kind==1
 if m.mode=="play":
  if not selected or m.sim.kind!=1:
   push_error("Weaver selection did not sync")
   get_tree().quit(1)
   return
  if not did_ping:
   if role=="host": m.sim.ping(1)
   else: m.mark.rpc_id(1)
   did_ping=true
  if m.sim.time>=2 and not started:
   if m.sim.surface!=m.sim.WALL or abs(m.sim.frame.y.y)>.01:
    push_error("Missing wall crawl pose")
    get_tree().quit(1)
    return
   print(role," playing ",m.sim.crew.size()," players, ",m.sim.pings.size()," pings, ",var_to_bytes(m.sim.snapshot()).compress(FileAccess.COMPRESSION_ZSTD).size()," bytes")
   started=true
   await get_tree().create_timer({"host":2.3,"alpha":.25,"beta":.85,"charlie":1.45}[role]).timeout
   m.leave()
   await get_tree().create_timer(.5).timeout
   get_tree().quit()

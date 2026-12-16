extends Node
var m
var role
var started=false
var did_ping=false
func _ready():
 m=get_parent()
 role=OS.get_cmdline_user_args()[0]
 m.nick=role
 m.address="127.0.0.1"
 if role=="host": m.start(true)
 else: m.join()
func _process(dt):
 if m.mode=="lobby" and role=="host" and m.sim.crew.size()==4: m.deploy()
 if m.mode=="play":
  if not did_ping:
   if role=="host": m.sim.ping(1)
   else: m.mark.rpc_id(1)
   did_ping=true
  if m.sim.time>=2 and not started:
   print(role," playing ",m.sim.crew.size()," players, ",m.sim.pings.size()," pings, ",var_to_bytes(m.sim.snapshot()).compress(FileAccess.COMPRESSION_ZSTD).size()," bytes")
   started=true
   await get_tree().create_timer(1.0 if role=="host" else .4).timeout
   m.leave()
   await get_tree().create_timer(.5).timeout
   get_tree().quit()

extends SceneTree
const Sim=preload("res://sim.gd")
const IDLE=[Vector2.ZERO,0.0,0.0,false,true,false,false,0]

func _init():
 var sim=Sim.new()
 for pair in Sim.SPOTS:
  for point in pair:
   assert(Sim.open(point))
   assert(not Sim.open(point+Vector2.UP))
   assert(Sim.path(Sim.START,point*Sim.CELL).size()>0)
 sim.add(1,"ALPHA")
 sim.add(2,"BETA")
 sim.crew[2].down=true
 var hold=IDLE.duplicate()
 hold[6]=true
 for i in 123: sim.tick(1.0/60,{1:hold})
 assert(not sim.crew[2].down)
 sim.ping(1)
 var other=Sim.new()
 var payload=var_to_bytes(sim.snapshot()).compress(FileAccess.COMPRESSION_ZSTD)
 other.read(bytes_to_var(payload.decompress(16384,FileAccess.COMPRESSION_ZSTD)))
 assert(other.crew.size()==2 and other.pings.size()==1)
 sim.awake=true
 sim.beast=sim.crew[1].pos+Vector2.UP*2
 var beam=IDLE.duplicate()
 beam[5]=true
 var old=sim.beast
 for i in 90: sim.tick(1.0/60,{1:beam})
 assert(sim.pinned and sim.beast==old)
 sim.rest=100.0
 for r in sim.radios:
  sim.crew[1].pos=Sim.cell(r.pos)*Sim.CELL
  for i in 400:
   hold[7]=signi(r.target-r.dial)
   sim.tick(1.0/60,{1:hold})
   if r.done: break
  assert(r.done)
 assert(sim.cleared==3 and not sim.end)
 sim.crew[1].pos=Sim.START
 sim.tick(.017,{})
 assert(sim.end==1)
 sim=Sim.new()
 sim.add(1,"SOLO")
 sim.awake=true
 for i in 2:
  sim.rest=0
  sim.crew[1].shield=0
  sim.beast=sim.crew[1].pos+Vector2.UP
  sim.tick(.017,{})
  assert(not sim.extra and sim.end==(0 if i==0 else -1))
 print("Passed routes, rescue, snapshots, focus, relays, extraction and solo capture.")
 quit()

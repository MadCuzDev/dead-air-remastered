extends SceneTree
const Sim=preload("res://sim.gd")
const DT=1./60.
var failures=0
func check(ok,label):
 if not ok:
  if failures<6: push_error(label)
  failures+=1

func overhead(dist):
 var sim=Sim.new(Sim.WEAVER)
 sim.add(1,"ROOK")
 sim.awake=true
 sim.crew[1].shield=0.
 sim.crew[1].pos=Sim.START
 sim.beast=Sim.START+Vector2.UP*dist
 sim.surface=Sim.CEILING
 sim.elevation=Sim.HIGH
 sim.ceiling_frame()
 return sim

func _initialize():
 var climbs=0
 for x in 17:
  for z in 17:
   var spot=Vector2(x,z)
   if not Sim.open(spot): continue
   var m=Sim.new(Sim.WEAVER)
   m.beast=spot*Sim.CELL
   if not m.start_climb(Sim.START): continue
   climbs+=1
   var along=false
   for i in 350:
    if m.surface!=Sim.WALL: break
    var prev=m.body_point()
    m.crawl_wall(DT)
    check(Sim.free_at(m.beast,.3),"Wall penetration at "+str(spot))
    check(abs(m.frame.determinant()-1.)<.001,"Distorted orientation")
    check(m.body_point().distance_to(prev)<.10,"Discontinuous climb")
    if abs(m.frame.y.y)<.01 and abs(m.frame.z.y)<.01: along=true
   check(along and m.surface==Sim.CEILING and m.frame.y.y<-.99,"Incomplete climb")
 check(climbs>=75,"Insufficient climb coverage")
 var m=Sim.new(Sim.WEAVER)
 m.add(1,"TEST")
 m.awake=true
 m.beast=Vector2(8,12)*Sim.CELL
 var states={}
 var other=Sim.new()
 for i in 930:
  m.tick(DT,{})
  states[m.surface]=true
  var pkt=var_to_bytes(m.snapshot()).compress(FileAccess.COMPRESSION_ZSTD)
  other.read(bytes_to_var(pkt.decompress(16384,FileAccess.COMPRESSION_ZSTD)))
  check(other.surface==m.surface and other.frame.is_equal_approx(m.frame) and other.body_point().is_equal_approx(m.body_point()),"Snapshot mismatch "+str(i))
  if m.surface!=Sim.FLOOR: check(m.extra,"Midair capture")
  if not m.extra: break
 check(states.size()==5 and not m.extra,"Pursuit failed "+str(states))
 m=overhead(0.)
 m.tick(DT,{})
 check(m.extra and m.surface==Sim.AMBUSH,"Overhead should warn before striking")
 var aim={1:[Vector2.ZERO,0.,1.4,false,true,true,false,0]}
 for i in 64: m.tick(DT,aim)
 check(m.pinned and m.extra and m.surface==Sim.AMBUSH,"Overhead pin failed")
 aim[1][2]=-.72
 m.tick(DT,aim)
 check(not m.pinned,"Looking down pinned the ceiling")
 m=overhead(3.)
 m.tick(DT,{})
 var spot=m.landing
 for i in 80: m.tick(DT,{1:[Vector2.RIGHT,0.,0.,false,true,false,false,0]})
 check(m.extra and m.surface==Sim.FLOOR and m.beast.distance_to(spot)<.01 and m.rest>0,"Drop tracked a dodge")
 m=overhead(7.)
 for i in 15: m.tick(DT,{})
 check(m.surface==Sim.CEILING and m.beast.distance_to(Sim.START)<6.8,"No pursuit upside down")
 print("Surfaces checked ",climbs," climb sites, pursuit, drop, pin, dodge, sync. Failures ",failures)
 quit(mini(1,failures))

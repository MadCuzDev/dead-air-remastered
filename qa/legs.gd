extends SceneTree
# Exercise the actual station meshes, including the valve bank on deck 06.
const Sim=preload("res://sim.gd")
const DT=1./60.
var world
var spider
var sim=Sim.new(Sim.WEAVER)
var frames=0
var crossings=0
var unsupported=0
var overstretched=0
var sliding=0
var anchors={}
var mixed=false
var overhead=false
var swung={}
var ok=true

func _initialize(): call_deferred("run")

func sample(walking=false,dt=DT):
 spider.animate(frames*dt,dt,sim,false)
 frames+=1
 var floor_count=0
 var wall_count=0
 var ceiling_count=0
 for limb in spider.feet:
  var q=limb.joints
  ok=ok and q.size()==7 and q[6]==limb.foot
  for k in 6:
   if not q[k].is_finite() or q[k].distance_to(q[k+1])>limb.LENGTH[k]*limb.scale_factor*1.161:
    overstretched+=1
   var hit=world.footholds.cast(q[k],q[k+1])
   if hit and hit.point.distance_to(q[k+1])>.002: crossings+=1
  if not limb.planted:
   if walking: swung[limb]=true
   anchors.erase(limb)
   continue
  if walking and anchors.has(limb) and anchors[limb].distance_to(limb.foot)>.002:
   sliding+=1
  anchors[limb]=limb.foot
  if not world.footholds.cast(limb.foot+limb.normal*.004,limb.foot-limb.normal*.05):
   unsupported+=1
  if limb.normal.y>.8: floor_count+=1
  elif limb.normal.y<-.8: ceiling_count+=1
  elif absf(limb.normal.x)>.65: wall_count+=1
 if floor_count>=3 and wall_count>=2 and sim.surface==Sim.FLOOR: mixed=true
 if ceiling_count>=4 and sim.surface==Sim.CEILING: overhead=true

func sweep():
 # Optional slower check with a relay in each area and real climb paths.
 world.stations(sim)
 var routes=0
 for x in Sim.MAP[0].length():
  for z in Sim.MAP.size():
   var cell=Vector2(x,z)
   if not Sim.open(cell): continue
   sim=Sim.new(Sim.WEAVER)
   sim.beast=cell*Sim.CELL
   spider.started=false
   spider.off_floor=false
   spider.transform=Transform3D(Basis.IDENTITY,world.v(sim.beast))
   sample()
   if not sim.start_climb(Sim.START): continue
   routes+=1
   for i in 93:
    if sim.surface==Sim.WALL: sim.crawl_wall(DT*3.)
    spider.apply_surface(sim,DT*3.)
    sample(false,DT*3.)
 print("Climb routes checked ",routes)
 ok=ok and routes>0

func run():
 world=load("res://world.gd").new()
 root.add_child(world)
 var camera=Camera3D.new()
 root.add_child(camera)
 world.setup(camera)
 spider=world.weaver
 # The open junction lets all eight feet extend without folding up a wall.
 sim.beast=Vector2(8,13)*Sim.CELL
 spider.position=world.v(sim.beast)
 spider.animate(0.,DT,sim,false)
 for limb in spider.feet:
  var reach=limb.foot-spider.position
  ok=ok and limb.planted and limb.joints[2].y<.90
  if limb.pair==0: ok=ok and reach.z>2.45
  if limb.pair in [1,2]: ok=ok and absf(reach.x)>2.
  if limb.pair==3: ok=ok and reach.z< -2.
 spider.started=false
 var aisle=Vector2(8,14)*Sim.CELL
 sim.beast=Sim.START
 spider.position=world.v(sim.beast)
 sample()
 ok=spider.feet.size()==8 and ok
 for limb in spider.feet:
  if limb.normal.y>.9:
   ok=ok and limb.joints[2].y<.90 and limb.joints[3].y<.90
 for i in 120:
  sample(true)
  ok=ok and anchors.size()==8
 for i in 160:
  sim.beast=Sim.START+Vector2.UP*i*.046
  spider.position=world.v(sim.beast)
  sample(true)
 ok=ok and swung.size()==8
 for offset in [0.,-.87,-1.16]:
  sim.beast=aisle+Vector2.RIGHT*offset
  spider.position=world.v(sim.beast)
  for i in 120:
   spider.rotation.y=i*TAU/120
   sample()
 sim.beast=aisle
 var climbing=sim.start_climb(Sim.START)
 ok=ok and climbing
 for i in 210:
  if sim.surface==Sim.WALL: sim.crawl_wall(DT)
  spider.apply_surface(sim,DT)
  sample()
 sim.surface=Sim.DROP
 sim.launch_from=sim.beast
 sim.landing=sim.beast+Vector2.RIGHT*.45
 sim.elapsed=0.
 while sim.surface==Sim.DROP:
  sim.dive(DT)
  spider.apply_surface(sim,DT)
  sample()
  for limb in spider.feet:
   ok=ok and limb.planted==(sim.surface==Sim.FLOOR)
 if "sweep" in OS.get_cmdline_user_args(): sweep()
 ok=ok and mixed and overhead and crossings==0 and overstretched==0 and sliding==0 and unsupported==0
 print(frames," poses, wall bracing ",mixed,", ceiling grip ",overhead,", crossings ",crossings,", unsupported ",unsupported,", sliding ",sliding,", overstretched ",overstretched,". Passed ",ok)
 quit(0 if ok else 1)

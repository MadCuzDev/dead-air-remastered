extends SceneTree
const Sim=preload("res://sim.gd")
const DT=1./60.
var game
var sim
var spider
var counts=[0,0,0,0,0,0,0,0]
var surfaces=[0,0,0]
var total=0
var ok=true
var frame=0
var struck={}

func _initialize(): call_deferred("run")

func check_step(index,point,normal,travel):
 var leg=spider.feet[index]
 ok=ok and leg.planted and point==leg.foot and normal==leg.normal
 ok=ok and struck.get(index)!=frame
 struck[index]=frame
 counts[index]+=1
 total+=1
 surfaces[0 if normal.y>.65 else (2 if normal.y<-.65 else 1)]+=1
 # The game handler is connected first, so inspect the voice it just started.
 var sound=game.sound
 var voice=sound.voices[index][(sound.next_voice[index]+2)%3]
 ok=ok and voice.stream==sound.taps[index] and voice.global_position.is_equal_approx(point)

func pose(menu=false,dt=DT):
 frame+=1
 if sim.surface==Sim.FLOOR:
  spider.position=game.world.v(sim.beast)
 else:
  spider.apply_surface(sim,dt)
 spider.animate(frame*DT,dt,sim,menu)

func run():
 game=load("res://main.tscn").instantiate()
 # Exercise the real spatial audio paths with Godot's dummy audio driver.
 game.sound.silent=false
 root.add_child(game)
 if not game.world.is_inside_tree():
  game.hud.free()
  game.add_child(game.world)
  game.add_child(game.cam)
  game.world.setup(game.cam)
  game.world.weaver.footfall.connect(game.weaver_step)
 game.mode="play"
 game.cam.position=game.world.v(Sim.START,1.63)
 sim=Sim.new(Sim.WEAVER)
 game.sim=sim
 sim.awake=true
 sim.beast=Sim.START
 spider=game.world.weaver
 spider.footfall.connect(check_step)
 for i in 90: pose()
 ok=ok and total==0
 for i in 150:
  sim.beast=Sim.START+Vector2.UP*i*.041
  pose()
 for n in counts: ok=ok and n>0
 sim.beast=Vector2(8,14)*Sim.CELL
 if not sim.start_climb(Sim.START): ok=false
 for i in 220:
  if sim.surface==sim.WALL: sim.crawl_wall(DT)
  elif sim.surface==sim.CEILING: sim.beast.x+=.025
  pose()
 for n in surfaces: ok=ok and n>0
 var before=total
 sim.surface=Sim.FLOOR
 sim.beast=Sim.START
 pose()
 sim.pinned=true
 for i in 40:
  sim.beast.y-=.04
  pose()
 sim.pinned=false
 for i in 40:
  sim.beast.y-=.04
  pose(true)
 sim.surface=Sim.DROP
 for i in 12: pose()
 ok=ok and before==total
 # A whole swing may start and finish inside a single slow frame.
 sim.surface=Sim.FLOOR
 sim.rush=.4
 for i in 8:
  sim.beast.y+=.55
  pose(false,.08)
 ok=ok and total>before
 for pool in game.sound.voices: ok=ok and pool.size()<=3
 print("Weaver taps per leg ",counts,", floor/wall/ceiling ",surfaces,". Passed ",ok)
 game.set_process(false)
 game.set_physics_process(false)
 for player in game.sound.get_children(): player.stop()
 await create_timer(.15).timeout
 game.free()
 quit(0 if ok else 1)

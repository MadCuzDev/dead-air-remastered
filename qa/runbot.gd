extends Node
var m
var role
var sim
var cnt=0
var goal=Vector2.ZERO
var way=[]
var fin=false
func _ready():
 m=get_parent()
 role=OS.get_cmdline_user_args()[0]
 m.nick=role
 m.address="127.0.0.1"
 if role=="host": m.start(true)
 elif role=="solo": m.start(false)
 else: m.join()

func _process(dt):
 cnt+=1
 sim=m.sim
 if m.mode=="lobby" and role=="host" and sim.crew.size()==2: m.deploy()
 if m.mode=="play" and cnt%240==0:
  print(role," ",sim.time," ",sim.crew[m.me].pos," #",sim.cleared," down:",sim.crew[m.me].down," ",sim.beast," ",sim.pinned)
 if m.mode=="end" and not fin:
  fin=true
  print("FINISHED ",role," ",sim.time," ",sim.cleared," ",sim.end)
  await get_tree().create_timer(.5).timeout
  get_tree().quit()

func input_for():
 sim=m.sim
 var p=sim.crew[m.me]
 var u=m.BLANK.duplicate()
 if p.down: return u
 if sim.rescue(p):
  u[6]=true
  return u
 var near=sim.nearby(p)
 var targets=[2,0,1] if role!="peer" else [1,0,2]
 var k=-1
 for j in targets:
  if not sim.radios[j].done:
   k=j
   break
 var dest=sim.START
 if k>=0:
  dest=sim.cell(sim.radios[k].pos)*sim.CELL
  if p.pos.distance_to(dest)<.65:
   var q=sim.radios[k]
   u[1]=-Vector2.UP.angle_to(q.pos-p.pos)
   u[6]=true
   u[7]=signi(q.target-q.dial)
   return u
 for id in sim.crew:
  if sim.crew[id].down: dest=sim.crew[id].pos
 if dest!=goal or way.is_empty() or way[0].distance_to(p.pos)>5:
  goal=dest; way=sim.path(p.pos,dest)
 while way.size() and p.pos.distance_to(way[0])<.54: way.pop_front()
 if way.size():
  var diff=way[0]-p.pos
  u[0]=diff.normalized(); u[3]=true
  if sim.awake and p.pos.distance_to(sim.beast)<5 and sim.sight(p.pos,sim.beast):
   u[1]=-Vector2.UP.angle_to(sim.beast-p.pos)
   u[0]=u[0].rotated(u[1]); u[5]=true
 return u

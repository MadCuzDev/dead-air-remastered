extends RefCounted
const MAP = [
 "#################",
 "#...#.......#...#",
 "#...#.#####.#...#",
 "#...............#",
 "##.####...####.##",
 "#....##.#.##....#",
 "#.##....#....##.#",
 "#.###.#####.###.#",
 "#.......#.......#",
 "###.###.#.###.###",
 "#...#.......#...#",
 "#...#.#...#.#...#",
 "#.....##.##.....#",
 "##.##.......##.##",
 "#....###.###....#",
 "#....#.....#....#",
 "#################",
]
const CELL=3.6
const START=Vector2(8,15)*CELL
const SPOTS=[[Vector2(2,1),Vector2(3,5)],[Vector2(14,1),Vector2(13,5)],[Vector2(2,10),Vector2(14,10)]]
const DIR=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
const COLORS=["79f8e4","ffb455","91c4ff","e7a3ff"]
enum { LISTENER, WEAVER }
const NAMES=["LISTENER","WEAVER"]
const WINDUP=.83
const RUSH=.48
var kind=LISTENER
var crouch=0.0
var rush=0.0
var rush_dir=Vector2.ZERO
var cooldown=0.0
var crew={}
var radios=[]
var beast=Vector2(8,3)*CELL
var yaw=0.0
var time=0.0
var awake=false
var pinned=false
var hunted=0
var heard=Vector2.ZERO
var memory=0.0
var rest=0.0
var repath=0.0
var route=[]
var cleared=0
var end=0
var extra=true
var pings={}
var events=[]
var step_time=0.0

func _init(monster=LISTENER):
 kind=monster
 for pair in SPOTS:
  radios.append(dict_radio(pair.pick_random()*CELL+Vector2.UP*1.48))

func dict_radio(pos):
 return {"pos":pos,"dial":randi_range(0,12),"target":randi_range(22,37),"progress":0.0,"done":false,"operator":0}

func add(id,nick):
 var slot=0
 var used=[]
 for p in crew.values(): used.append(p.slot)
 while slot in used: slot+=1
 crew[id]={"pos":START+Vector2([-.55,.55,-1.45,1.45][slot],0),"nick":nick,"slot":slot,"angle":0.0,"pitch":0.0,"lamp":true,"focus":false,"power":1.0,"hot":false,"winded":false,"energy":1.0,"run":false,"down":false,"save":0.0,"shield":3.0,"action":-1,"reviving":0,"step":0.0,"moving":false}
 if crew.size()>1: extra=false

static func cell(pos):
 return (pos/CELL).round()

static func open(c):
 return c.x>=0 and c.x<17 and c.y>=0 and c.y<17 and MAP[int(c.y)][int(c.x)]=="."

static func free_at(pos,r=.48):
 for d in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
  if not open(cell(pos+d*r)): return false
 return true

static func sight(a,b,r=0.0):
 var count=ceili(a.distance_to(b)/.38)
 for i in range(1,count):
  var pt=a.lerp(b,float(i)/count)
  if not open(cell(pt)) or (r>0.0 and not free_at(pt,r)): return false
 return true

static func walk(pos,dir):
 for v in [Vector2(dir.x,0),Vector2(0,dir.y)]:
  if free_at(pos+v,.54): pos+=v
 return pos

static func path(a,b):
 var root=cell(a)
 var goal=cell(b)
 var queue=[root]
 var from={root:null}
 while not queue.is_empty():
  var here=queue.pop_front()
  if here==goal:
   var steps=[b]
   while here!=root:
    steps.push_front(here*CELL)
    here=from[here]
   return steps
  for d in DIR:
   if not from.has(here+d) and open(here+d):
    from[here+d]=here
    queue.append(here+d)
 return []

func nearby(p):
 for i in radios.size():
  var q=radios[i]
  var v=q.pos-p.pos
  if not q.done and v.length()<2.15 and v.normalized().dot(Vector2.UP.rotated(-p.angle))>.33: return i
 return -1

func rescue(p):
 for id in crew:
  var q=crew[id]
  if q.down and q.pos.distance_to(p.pos)<2.5 and sight(p.pos,q.pos): return id
 return 0

func ping(id):
 if not crew.has(id) or (id in pings and pings[id][1]>time+6): return
 var p=crew[id]
 var pt=p.pos
 if not p.down:
  for i in range(1,65):
   var to=p.pos+Vector2.UP.rotated(-p.angle)*i*.24
   if not free_at(to,.18): break
   pt=to
 pings[id]=[pt,time+7]
 events.append(["ping",p.nick+"  /  "+("NEED HELP" if p.down else "MARKED A LOCATION")])

func snapshot():
 return [crew,radios,beast,yaw,time,awake,pinned,hunted,cleared,end,extra,pings,rest,kind,crouch,rush]

func read(s):
 crew=s[0]; radios=s[1]; beast=s[2]; yaw=s[3]; time=s[4]; awake=s[5]; pinned=s[6]; hunted=s[7]; cleared=s[8]; end=s[9]; extra=s[10]; pings=s[11]; rest=s[12]
 kind=s[13] if s.size()>13 else LISTENER
 crouch=s[14] if s.size()>14 else 0.
 rush=s[15] if s.size()>15 else 0.

func tick(dt,inputs):
 if end: return
 time+=dt
 var rescue_ids=[]
 var active=[]
 var inside=0
 pinned=false
 for r in radios: r.operator=0
 for id in crew:
  var p=crew[id]
  p.action=-1; p.reviving=0; p.focus=false; p.run=false; p.moving=false
  if p.down: continue
  active.append(id)
  p.shield=maxf(0,p.shield-dt)
  var u=inputs.get(id,[Vector2.ZERO,0.0,0.0,false,true,false,false,0])
  p.angle=u[1]; p.pitch=u[2]; p.lamp=u[4]
  var rid=rescue(p)
  var idx=nearby(p)
  if u[6] and rid:
   p.reviving=rid
   rescue_ids.append(rid)
   crew[rid].save+=dt*.52
   if crew[rid].save>=1:
    crew[rid].down=false; crew[rid].shield=5.0; crew[rid].save=0.0
    events.append(["lock",crew[rid].nick+"  /  BACK ON AIR"])
  elif u[6] and idx!=-1 and not radios[idx].operator:
   var r=radios[idx]
   p.action=idx
   r.operator=id
   if u[7]!=0:
    p.step-=dt
    if p.step<=0:
     r.dial=clampi(r.dial+u[7],0,40)
     p.step=.085
   else: p.step=0.0
   if abs(r.dial-r.target)<=1: r.progress+=dt*.65
   else: r.progress=maxf(0,r.progress-dt)
   if r.progress>=1:
    r.done=true; cleared+=1; p.action=-1
    events.append(["lock",("LIFT ONLINE  /  REGROUP AT EXIT" if cleared==3 else "RELAY "+"ABC"[idx]+"  /  SIGNAL LOCKED")])
    memory=9.0; heard=p.pos
    if awake: rest=maxf(rest,2.8)
  else:
   p.focus=u[5] and not p.hot
   p.run=u[3] and not p.winded and u[0].length()>.1 and not p.focus
   var v=u[0].rotated(-p.angle)*dt*(5.6 if p.run else (2.0 if p.focus else 3.25))
   var before=p.pos
   p.pos=walk(p.pos,v)
   p.moving=before!=p.pos
  p.energy=clampf(p.energy+dt*(-.2 if p.run else .112),0,1)
  if p.energy<=0: p.winded=true
  elif p.energy>.23: p.winded=false
  p.power=clampf(p.power+dt*(-.205 if p.focus else .105),0,1)
  if p.power<=0: p.hot=true
  elif p.power>.38: p.hot=false
  var delta=beast-p.pos
  if p.focus and delta.length()<15 and delta.normalized().dot(Vector2.UP.rotated(-p.angle))>.942 and abs(p.pitch)<(.98 if kind==WEAVER else .62) and sight(p.pos,beast):
   pinned=true
  if p.pos.distance_to(START)<2.65: inside+=1
 for id in crew:
  if not id in rescue_ids: crew[id].save=0.0
  if id in pings and pings[id][1]<time: pings.erase(id)
 if not active.size():
  end=-1
 elif cleared==3 and inside==active.size() and active.size()==crew.size():
  end=1
 elif awake: hunt(dt,active)
 elif cleared or time>50:
  awake=true
  events.append(["scream","MOVEMENT DETECTED  /  HOLD RMB TO PIN IT"])
 if end: events.append(["lock" if end==1 else "impact",""])

func hunt(dt,active):
 rest=maxf(0,rest-dt)
 memory-=dt
 repath-=dt
 var closest=999.0
 hunted=0
 for id in active:
  var p=crew[id]
  var d=p.pos.distance_to(beast)
  if p.shield<=0 and d<closest and d<(21 if p.lamp or p.focus else 10) and sight(beast,p.pos):
   closest=d
   hunted=id
  if (p.run or p.action>=0) and d<24:
   heard=p.pos; memory=7.0
 if hunted:
  heard=crew[hunted].pos
  memory=6.0
 if kind==WEAVER:
  cooldown=maxf(0,cooldown-dt)
  if (pinned or rest>0) and (crouch>0 or rush>0):
   crouch=0.
   rush=0.
   cooldown=3.2
   repath=0.
 if pinned or rest>0: return
 if kind==WEAVER and crouch>0:
  crouch=maxf(0,crouch-dt)
  if crouch<=0: rush=RUSH
  return
 if closest<(1.09 if kind==WEAVER else 1.23):
  var p=crew[hunted]
  yaw=atan2(p.pos.x-beast.x,p.pos.y-beast.y)
  if extra and crew.size()==1:
   extra=false; p.pos=START; p.shield=6.0
   events.append(["scream","EMERGENCY RECALL  /  LAST LIFE",hunted])
  else:
   p.down=true
   events.append(["scream",p.nick+"  /  SIGNAL LOST",hunted])
  rush=0.; crouch=0.
  rest=4.5; memory=0.0; route=[]; repath=0.0
  if active.size()==1 and p.down: end=-1
  return
 if kind==WEAVER:
  if rush>0:
   # A rush follows the direction announced by the crouch, even if the player dodges.
   var dest=beast+rush_dir*minf(dt,rush)*12.0
   if free_at(dest,.34): beast=dest
   else: rush=0.
   rush=maxf(0.,rush-dt)
   if rush<=0:
    rest=.78
    cooldown=4.2
    repath=0.
   return
  if hunted and cooldown<=0 and closest>=2.9 and closest<=7.2 and sight(beast,heard,.36) and free_at(beast,.36):
   rush_dir=beast.direction_to(heard)
   yaw=atan2(rush_dir.x,rush_dir.y)
   crouch=WINDUP
   events.append(["skitter",""])
   return
 if repath<=0:
  repath=.34
  if memory<=0:
   var target=crew[active.pick_random()].pos
   heard=target
   memory=9.0
  route=path(beast,heard)
 if route.is_empty(): return
 while route.size()>1 and sight(beast,route[1],.26): route.pop_front()
 var diff=route[0]-beast
 yaw=atan2(diff.x,diff.y)
 var speed=(2.95+cleared*.42) if hunted else (2.25+cleared*.32)
 if kind==WEAVER: speed*=.80 if hunted else 1.17
 if crew.size()==1: speed*=.89
 beast=beast.move_toward(route[0],dt*speed)
 if beast.distance_to(route[0])<.08:
  route.pop_front()
  if route.is_empty(): memory=0

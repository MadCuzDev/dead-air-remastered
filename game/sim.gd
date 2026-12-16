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
enum { EASY, MEDIUM, HARD, NIGHTMARE }
const LEVELS=["EASY","MEDIUM","HARD","NIGHTMARE"]
# Wake delay in seconds, hunt and wander speed, lamp and dark sight in metres,
# pause after a capture, the revival grace, the Weaver leap distance, leap
# speed and windup time. Medium reproduces the shipped tuning in every column.
const DIFF=[
 [70.,.90,.88,17,8,5.5,7.0,.8,1.25,.92],
 [50.,1.,1.,21,10,4.5,5.0,1.,1.,1.],
 [40.,1.07,1.08,24,12,3.5,4.0,1.25,.7,1.08],
 [24.,1.15,1.18,28,15,2.2,2.5,1.5,.5,1.15],
]
const SOLO_RECALL=[true,true,true,false]
const DIFF_DEFAULT=MEDIUM
const WINDUP=.83
const RUSH=.48
var kind=LISTENER
var level=DIFF_DEFAULT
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

func _init(monster=LISTENER,difficulty=DIFF_DEFAULT):
 kind=monster
 level=clampi(difficulty,0,LEVELS.size()-1)
 for pair in SPOTS:
  radios.append(dict_radio(pair.pick_random()*CELL+Vector2.UP*1.48))

static func stats(level):
 return DIFF[clampi(level,0,LEVELS.size()-1)]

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

# The navigation grid tracks the centre of the body, not the foot contact.
# The host replicates the surface frame so a late join needs no path history.
enum { FLOOR, WALL, CEILING, AMBUSH, DROP }
const RACK=2.97
const BACK=.73
const HIGH=RACK-BACK
const WARNING=.76
const FALL=.52
const WALL_OFFSET=.98
var surface=FLOOR
var elevation=BACK
var frame=Basis.IDENTITY
var elapsed=0.
var climb_delay=0.
var wall_dir=Vector2.ZERO
var wall_run=Vector2.ZERO
var anchor=Vector2.ZERO
var launch_from=Vector2.ZERO
var landing=Vector2.ZERO
var wall_time=0.

func body_point():
 return Vector3(beast.x,elevation,beast.y)

func can_pin(p):
 var delta=beast-p.pos
 if delta.length()>=15 or not sight(p.pos,beast): return false
 var front=Vector2.UP.rotated(-p.angle)
 if kind==WEAVER and surface!=FLOOR:
  var aim=Vector3(front.x*cos(p.pitch),sin(p.pitch),front.y*cos(p.pitch))
  var toward=body_point()-Vector3(p.pos.x,1.63,p.pos.y)
  # The cone includes the body even at close range, directly overhead.
  return aim.dot(toward.normalized())>cos(.33+atan2(.42,toward.length()))
 return delta.normalized().dot(front)>.942 and abs(p.pitch)<(.98 if kind==WEAVER else .62)

func wall_support(at,d):
 return free_at(at,.42) and not open(cell(at+d*(WALL_OFFSET+.10)))

func start_climb(goal):
 var c=cell(beast)
 var best=-INF
 var toward=beast.direction_to(goal)
 for d in DIR:
  if open(c+d): continue
  var tangent=Vector2(-d.y,d.x)
  if tangent.dot(toward)<0.: tangent=-tangent
  var start=c*CELL+d*(CELL*.5-WALL_OFFSET)
  start+=tangent*clampf((beast-start).dot(tangent),-.92,.32)
  if not sight(beast,start,.31) or not wall_support(start,d): continue
  var available=0.
  for i in range(1,17):
   var test=start+tangent*.20*i
   if not wall_support(test,d) or not wall_support(test+tangent*.48,d): break
   available+=.20
  if available<.4: continue
  var score=tangent.dot(toward)*2.5+available-.5*beast.distance_to(start)
  if score<=best: continue
  best=score
  wall_dir=d
  wall_run=tangent
  anchor=start
  wall_time=available/2.0
 if best==-INF: return false
 launch_from=beast
 surface=WALL
 elapsed=0.
 route=[]
 repath=0.
 return true

func crawl_wall(dt):
 elapsed+=dt
 var approach=maxf(.36,launch_from.distance_to(anchor)/2.9)
 var t=elapsed-approach
 if t<0:
  beast=launch_from.lerp(anchor,smoothstep(0.,approach,elapsed))
  yaw=lerp_angle(yaw,atan2(wall_dir.x,wall_dir.y),minf(1.,dt*12.))
  frame=Basis(Vector3.UP,yaw)
  return
 # Round the skirting, scuttle lengthwise, then hook the forelegs over the rack.
 var entry=smoothstep(0.,.64,t)
 var exit=smoothstep(1.02+wall_time,1.73+wall_time,t)
 var angle=(entry+exit)*PI*.5
 var across=smoothstep(.42,1.05,t)*(1.-smoothstep(1.01+wall_time,1.65+wall_time,t))
 var wall=Vector3(wall_dir.x,0,wall_dir.y)
 var along=Vector3(wall_run.x,0,wall_run.y)
 var normal=Vector3.UP*cos(angle)-wall*sin(angle)
 var sweep=wall*cos(angle)+Vector3.UP*sin(angle)
 var facing=(sweep*cos(across*PI*.5)+along*sin(across*PI*.5)).normalized()
 frame=Basis(normal.cross(facing),normal,facing).orthonormalized()
 beast=anchor+wall_run*2.*clampf(t-1.02,0.,wall_time)-wall_dir*exit*.66
 elevation=lerpf(BACK,1.48,smoothstep(.04,1.02,t))+exit*(HIGH-1.48)
 if exit>=1.:
  surface=CEILING
  yaw=atan2(-wall_dir.x,-wall_dir.y)
  elapsed=0.
  repath=0.

func ceiling_frame(roll=PI):
 frame=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)

func dive(dt):
 elapsed+=dt
 if surface==AMBUSH:
  if elapsed>=WARNING:
   surface=DROP
   elapsed=0.
  return
 var f=clampf(elapsed/FALL,0.,1.)
 beast=launch_from.lerp(landing,smoothstep(0.,1.,f))
 elevation=lerpf(HIGH,BACK,f*f)
 ceiling_frame(PI*(1.-smoothstep(.02,.86,f)))
 if f>=1.:
  surface=FLOOR
  elapsed=0.
  cooldown=2.65
  climb_delay=7.5
  repath=0.
  route=[]
  events.append(["step",""])
  # Missing a strike leaves the Weaver exposed. A hit uses normal capture rules.
  var hit=false
  for p in crew.values():
   if not p.down and p.shield<=0 and p.pos.distance_to(beast)<1.09 and sight(beast,p.pos):
    hit=true
  if not hit: rest=.88

func surface_action(dt,closest,nearby_id):
 if surface==WALL:
  crawl_wall(dt)
  return true
 if surface==AMBUSH or surface==DROP:
  dive(dt)
  return surface!=FLOOR or rest>0.
 if surface==CEILING:
  elapsed+=dt
  if hunted and closest<4.45 and sight(beast,heard,.32):
   launch_from=beast
   landing=heard
   if closest>.01: yaw=atan2(heard.x-beast.x,heard.y-beast.y)
   ceiling_frame()
   surface=AMBUSH
   elapsed=0.
   events.append(["skitter",""])
   return true
  return false
 climb_delay=maxf(0.,climb_delay-dt)
 if climb_delay<=0. and crouch<=0. and rush<=0. and cooldown<=0. and closest>7.2:
  # Stay on the deck on the far side of the map. Climb where the crew
  # can see it, or take to the pipes just before rounding a nearby corner.
  var nearest=crew[nearby_id].pos
  if closest>16. and beast.distance_to(nearest)>10.5: return false
  var goal=heard if memory>0 else nearest
  if start_climb(goal): return true
  climb_delay=.28
 return false

func snapshot():
 return [crew,radios,beast,yaw,time,awake,pinned,hunted,cleared,end,extra,pings,rest,kind,crouch,rush,surface,elevation,frame.get_rotation_quaternion(),elapsed,level]

func read(s):
 crew=s[0]; radios=s[1]; beast=s[2]; yaw=s[3]; time=s[4]; awake=s[5]; pinned=s[6]; hunted=s[7]; cleared=s[8]; end=s[9]; extra=s[10]; pings=s[11]; rest=s[12]
 kind=s[13] if s.size()>13 else LISTENER
 crouch=s[14] if s.size()>14 else 0.
 rush=s[15] if s.size()>15 else 0.
 if s.size()>=20:
  surface=s[16]
  elevation=s[17]
  frame=Basis(s[18].normalized())
  elapsed=s[19]
 if s.size()>20: level=clampi(s[20],0,LEVELS.size()-1)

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
    crew[rid].down=false; crew[rid].shield=stats(level)[6]; crew[rid].save=0.0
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
  if p.focus and can_pin(p):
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
 elif cleared or time>stats(level)[0]:
  awake=true
  events.append(["scream","MOVEMENT DETECTED  /  HOLD RMB TO PIN IT"])
 if end: events.append(["lock" if end==1 else "impact",""])

func hunt(dt,active):
 rest=maxf(0,rest-dt)
 memory-=dt
 repath-=dt
 var closest=999.0
 var nearest=active[0]
 hunted=0
 for id in active:
  var p=crew[id]
  var d=p.pos.distance_to(beast)
  if d<crew[nearest].pos.distance_to(beast): nearest=id
  if p.shield<=0 and d<closest and d<(stats(level)[3] if p.lamp or p.focus else stats(level)[4]) and sight(beast,p.pos):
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
 if pinned or rest>0:
  if surface==AMBUSH: elapsed=0.
  return
 if kind==WEAVER and surface_action(dt,closest,nearest): return
 if kind==WEAVER and crouch>0:
  crouch=maxf(0,crouch-dt/stats(level)[8])
  if crouch<=0: rush=RUSH*stats(level)[7]/stats(level)[9]
  return
 if surface==FLOOR and closest<(1.09 if kind==WEAVER else 1.23):
  var p=crew[hunted]
  yaw=atan2(p.pos.x-beast.x,p.pos.y-beast.y)
  if extra and crew.size()==1 and SOLO_RECALL[level]:
   extra=false; p.pos=START; p.shield=6.0
   events.append(["scream","EMERGENCY RECALL  /  LAST LIFE",hunted])
  else:
   p.down=true
   events.append(["scream",p.nick+"  /  SIGNAL LOST",hunted])
  rush=0.; crouch=0.
  rest=stats(level)[5]; memory=0.0; route=[]; repath=0.0
  if active.size()==1 and p.down: end=-1
  return
 if kind==WEAVER:
  if rush>0:
   # A rush follows the direction announced by the crouch, even if the player dodges.
   var dest=beast+rush_dir*minf(dt,rush)*12.0*stats(level)[9]
   if free_at(dest,.34): beast=dest
   else: rush=0.
   rush=maxf(0.,rush-dt)
   if rush<=0:
    rest=.78
    cooldown=4.2
    repath=0.
   return
  if surface==FLOOR and hunted and cooldown<=0 and closest>=2.9 and closest<=7.2*stats(level)[7] and sight(beast,heard,.36) and free_at(beast,.36):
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
 var margin=.52 if surface==CEILING else .26
 while route.size()>1 and sight(beast,route[1],margin): route.pop_front()
 var diff=route[0]-beast
 yaw=atan2(diff.x,diff.y)
 var speed=((2.95+cleared*.42)*stats(level)[1]) if hunted else ((2.25+cleared*.32)*stats(level)[2])
 if surface==CEILING:
  ceiling_frame()
  speed*=1.04
 elif kind==WEAVER: speed*=.80 if hunted else 1.17
 if crew.size()==1: speed*=.89
 beast=beast.move_toward(route[0],dt*speed)
 if beast.distance_to(route[0])<.08:
  route.pop_front()
  if route.is_empty(): memory=0

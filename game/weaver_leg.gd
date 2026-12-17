extends RefCounted
# Per-leg state lives in station space. A planted foot never inherits the
# translation or rotation of the thorax. +Y and +Z are local up and forward.
const SOCKET=[Vector3(.223,-.025,.302),Vector3(.287,-.041,.162),Vector3(.300,-.04,.008),Vector3(.258,-.025,-.14)]
# Lead with the longest pair. Most of the added span sits either side
# of the knee so the short socket and patella still tuck against the body.
const FAN=[Vector3(1.04,0,2.52),Vector3(2.13,0,1.29),Vector3(2.22,0,-.65),Vector3(1.31,0,-2.18)]
const LENGTH=[.147,.704,.149,.614,.575,.237]
const PAD=.019
const MARGIN=[0.,.083,.073,.066,.046,.029,PAD]
const FLEX=[.85,.23,-.37,-.86]
var socket:Vector3
var fan:Vector3
var side:float
var pair:int
var group:int
var scale_factor:float
var span_limit=0.
var joints=PackedVector3Array()
var foot=Vector3.ZERO
var normal=Vector3.UP
var start=Vector3.ZERO
var goal=Vector3.ZERO
var old_normal=Vector3.UP
var next_normal=Vector3.UP
var progress=1.
var initialized=false
var planted=false
var rest_mark=Vector3.ZERO
var recover=false
var last_pole=Vector3.ZERO

func _init(s,j):
 side=s
 pair=j
 group=(j+int(s<0))%2
 socket=SOCKET[j]*Vector3(s,1,1)
 fan=FAN[j]*Vector3(s,1,1)
 scale_factor=[1.105,1.,.975,1.06][j]
 for length in LENGTH: span_limit+=length*scale_factor
 joints.resize(7)

func foothold(deck,centre,up,out,reach):
 # Probe outward first. If a wall interrupts the leg, brace on its face
 # instead of dragging the foot back along the ground.
 var end=centre+reach
 var hit=deck.cast(centre,end)
 if not hit.is_empty():
  var extra=minf(end.distance_to(hit.point),1.75)
  var sweep=out.slide(hit.normal)
  if sweep.length_squared()<.04: sweep=up.cross(out)*side
  var along=(sweep.normalized()*.84+up*.54).slide(hit.normal).normalized()
  var lifted=hit.point+along*extra*.94-hit.normal*.12
  var grip=deck.cast(centre,lifted)
  if not grip.is_empty(): hit=grip
 else:
  # At an open doorway or the lip of a rack, search back along the
  # span until the tip finds solid support on the remaining ledge.
  for fraction in [1.,.84,.65,.43,.23,0.]:
   var probe=centre+reach*fraction
   hit=deck.cast(probe,probe-up*1.72)
   if hit: break
 if hit.is_empty():
  return [end-reach*.26-up*.39,Vector3.ZERO]
 return [hit.point+hit.normal*PAD,hit.normal]

func set_down(target):
 foot=target[0]
 normal=target[1]
 recover=false
 goal=foot
 next_normal=normal
 progress=1.
 initialized=true
 planted=normal!=Vector3.ZERO

func advance(deck,root,chest,velocity,dt,turn,step_time,reset,drop,tuck):
 var landed=false
 var hip=chest*socket
 var up=root.basis.y
 var out=root.basis*fan.normalized()
 var centre=chest.origin
 var reach=root.basis*fan
 var expected=centre+reach
 if drop:
  # Fold against the body in free fall, then reacquire support on landing.
  foot=expected-reach*(.16+.4*tuck)-up*(.42-.31*tuck)
  normal=up
  initialized=false
  planted=false
  last_pole=Vector3.ZERO
 elif reset or not initialized:
  last_pole=Vector3.ZERO
  rest_mark=expected
  set_down(foothold(deck,centre,up,out,reach))
 else:
  # Compare neutral targets, since a braced foot can be well inside its fan.
  var error=expected.distance_to(rest_mark)
  var overreach=hip.distance_to(foot)>span_limit*1.04
  # Release a long leg early if forward motion would catch it behind a
  # pipe or a doorway before its next turn in the gait.
  var blocked=false
  if planted and error>.07 and velocity.length_squared()>.01:
   var ahead=centre+(velocity*step_time).limit_length(.40)
   blocked=not deck.cast(ahead,foot).is_empty() or not deck.cast(ahead,joints[5]).is_empty()
  if progress>=1. and (recover or blocked or (overreach and error>.08) or (turn==group and error>.17)):
   recover=false
   var lead=(velocity*step_time*.95).limit_length(.28)
   var target=foothold(deck,centre,up,out,reach+lead)
   rest_mark=expected+lead*.44
   if foot.distance_squared_to(target[0])>.0064:
    start=foot
    old_normal=normal
    goal=target[0]
    next_normal=target[1]
    progress=0.
   elif not planted: set_down(target)
  if progress<1.:
   progress=minf(1.,progress+dt/step_time)
   var f=smoothstep(0.,1.,progress)
   normal=old_normal.lerp(next_normal,f).normalized()
   if normal.length_squared()<.1: normal=up
   var lift=sin(progress*PI)*clampf(start.distance_to(goal)*.37,.085,.235)
   foot=start.lerp(goal,f)+normal*lift
   if progress>=1.:
    landed=true
    foot=goal
    normal=next_normal
  planted=progress>=1. and next_normal!=Vector3.ZERO
  if not planted and progress>=1.: recover=true
 if normal==Vector3.ZERO: normal=up
 # A corner or beam can occlude a previously valid contact mid-step.
 var block=deck.cast(centre,foot)
 if not block.is_empty():
  foot=block.point+block.normal*PAD
  normal=block.normal
  if planted: set_down([foot,normal])
 solve(hip,up,out,dt)
 avoid(deck,centre)
 # Reset, free fall and static contact corrections are not strides.
 return landed and planted

func solve(hip,up,out,dt):
 # Coxa and toe establish the launch angle and grip. Solve the four central
 # links along a curved plane, with most flexion at the patella. The bend
 # is chosen by matching the chord to the distance between the two anchors.
 joints[0]=hip
 joints[6]=foot
 var axis=hip.direction_to(foot)
 var coxa=(out*.62+axis*.38+up*.15).normalized()
 var toe=(normal*.73-axis*.64).normalized()
 joints[1]=hip+coxa*LENGTH[0]*scale_factor
 joints[5]=foot+toe*LENGTH[5]*scale_factor
 var chord=joints[5]-joints[1]
 var dist=maxf(.001,chord.length())
 var line=chord/dist
 var pole=(up+normal*.20+out.cross(up)*side*(.32 if pair<2 else -.32)).slide(line)
 if pole.length_squared()<.02: pole=out.slide(line)
 if pole.length_squared()<.001: pole=up.cross(out).slide(line)
 pole=pole.normalized()
 if last_pole.length_squared()>.2:
  var prior=last_pole.slide(line)
  if prior.length_squared()>.05:
   pole=prior.normalized().lerp(pole,clampf(dt*25.,.28,1.)).normalized()
 last_pole=pole
 var low=0.
 var high=2.12
 var span=Vector2.ZERO
 var directions=PackedVector2Array()
 directions.resize(4)
 for it in 9:
  var bend=(low+high)*.5
  span=Vector2.ZERO
  for k in 4:
   directions[k]=Vector2.from_angle(FLEX[k]*bend)*LENGTH[k+1]*scale_factor
   span+=directions[k]
  if span.length()>dist: low=bend
  else: high=bend
 var stretch=dist/maxf(span.length(),.001)
 var angle=-span.angle()
 for k in 3:
  var v=directions[k].rotated(angle)*stretch
  joints[k+2]=joints[k+1]+line*v.x+pole*v.y

func avoid(deck,centre):
 # Constrain each successive bone from its actual, corrected parent. Even
 # a small pipe can fit between otherwise unobstructed joints.
 for k in range(1,7):
  var a=joints[k-1]
  var p=joints[k]
  var margin=MARGIN[k]
  if k<6:
   var hit=deck.cast(centre,p+centre.direction_to(p)*margin)
   if not hit.is_empty():
    p=hit.point+hit.normal*margin
  var limit=LENGTH[k-1]*scale_factor*1.16
  if a.distance_squared_to(p)>limit*limit:
   p=a+a.direction_to(p)*limit
  # If a beam has forced the ankle inward, feel for a nearer hold.
  if k==6 and p!=foot and planted:
   var grip=deck.cast(a,a-normal*limit)
   if grip:
    p=grip.point+grip.normal*PAD
    normal=grip.normal
   else:
    recover=true
    planted=false
  var edge=deck.cast(a,p)
  if not edge.is_empty():
   if k==6:
    normal=edge.normal
    p=edge.point+normal*PAD
    # At a sharp rim the normal can lead through the adjacent face.
    if deck.cast(a,p): p=edge.point.move_toward(a,margin)
   else: p=edge.point.move_toward(a,margin)
  joints[k]=p
 foot=joints[6]
 if planted:
  # Check the actual pad, since a thin lip can end partway across a
  # contact. Release it for a recovery step if nothing supports the toe.
  if not deck.cast(foot+normal*.004,foot-normal*.05):
   planted=false
   recover=true
  elif foot!=goal:
   set_down([foot,normal])

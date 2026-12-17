extends Node3D
signal footfall(index:int, point:Vector3, normal:Vector3, travel:float)

# Charcoal velvet and tapered guard hairs share the animated shell batches.
const Limb=preload("res://weaver_leg.gd")
const SHELL="242327"
const PLATE="302e30"
const DARK="19191d"
const FANG="2a2829"
var rng=RandomNumberGenerator.new()
var st
var vertices=0
var coat
var legs=[]
var jaws=[]
var body
var eyes=[]
var phase=0.
var deck
var feet=[]
var clearance=Vector3.ZERO
var last_pose=Transform3D.IDENTITY
var speed=Vector3.ZERO
var started=false
var shade
var off_floor=false
var centre=Vector3.ZERO

func batch():
 vertices=0
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)

func part(parent,geometry):
 var obj=MeshInstance3D.new()
 obj.mesh=geometry
 obj.material_override=coat
 parent.add_child(obj)
 return obj

# Revolve a sequence of height / radius pairs around a tapered axis.
func shell(a,b,profile,col,rings=16,flat=1.0):
 var axis=b-a
 var q=Quaternion(Vector3.UP,axis.normalized())
 var start=vertices
 vertices+=profile.size()*rings
 for i in profile.size():
  var p=profile[i]
  var d=profile[mini(i+1,profile.size()-1)]-profile[maxi(i-1,0)]
  for j in rings:
   var angle=TAU*j/rings
   var x=cos(angle)
   var z=sin(angle)
   var r=p.y*(1.+.028*sin(angle*6.+p.x*2.))
   st.set_color(Color(col).srgb_to_linear())
   st.set_uv(Vector2.ZERO)
   st.set_normal(q*Vector3(x*d.x,-d.y/axis.length(),z*d.x/flat).normalized())
   st.add_vertex(a+axis*p.x+q*Vector3(x*r,0,z*r*flat))
   if i==0: continue
   var u=start+i*rings+j
   var v=start+i*rings+(j+1)%rings
   for k in [u-rings,v-rings,u,u,v-rings,v]: st.add_index(k)

# A swept ribbon with a shaded root and a tapered tip. No per-hair nodes.
func hair(root,normal,comb,length):
 var crosswise=normal.cross(comb)
 if crosswise.length_squared()<.001: crosswise=normal.cross(Vector3.RIGHT)
 crosswise=crosswise.normalized()
 var tangent=crosswise.cross(normal)
 var spread=rng.randf_range(-.36,.36)
 var brush=(tangent+crosswise*spread).normalized()
 var dir=normal*rng.randf_range(.36,.82)+brush*.66
 var width=brush.rotated(dir.normalized(),rng.randf_range(0.,TAU))*length*.057
 var shade=rng.randf_range(.044,.124)
 var tint=Color(shade,shade*.95,shade*.93)
 var base=root-normal*.003
 var mid=root+dir*length*.55
 var tip=root+(dir+brush*.22-normal*.17)*length
 st.set_uv(Vector2(0,1))
 st.set_normal((normal-brush*.19).normalized())
 st.set_color(tint*.28)
 st.add_vertex(base-width)
 st.add_vertex(base+width)
 st.set_color(tint*.67)
 st.add_vertex(mid-width*.51)
 st.add_vertex(mid+width*.51)
 st.set_color(tint)
 st.add_vertex(tip)
 for k in [0,1,2,2,1,3,2,3,4]: st.add_index(vertices+k)
 vertices+=5

func bulb(p,r,c,n=24,count=0,length=.05):
 var steps=[]
 for j in 21:
  var a=j*PI/20
  steps.append(Vector2(.5-.5*cos(a),r.x*sin(a)))
 shell(p-Vector3.UP*r.y,p+Vector3.UP*r.y,steps,c,n,r.z/r.x)
 for j in count:
  var y=rng.randf_range(-1.,1.)
  var a=j*2.39996+rng.randf_range(-.18,.18)
  var w=sqrt(maxf(0.,1.-y*y))
  var d=Vector3(cos(a)*w,y,sin(a)*w)
  var root=p+r*d
  # Keep the corneas clear and comb the facial hairs out from the brow.
  if root.z>.46:
   var x=absf(root.x)
   var mask=Vector2(x,root.y)
   if mask.distance_to(Vector2(.069,.044))<.082 or mask.distance_to(Vector2(.174,.038))<.054: continue
   if mask.distance_to(Vector2(.226,.12))<.039 or mask.distance_to(Vector2(.124,.163))<.04: continue
  var comb=Vector3(signf(root.x)*.42,-.28,-1.)
  var l=length*rng.randf_range(.51,1.1)*(1.68 if j%13==0 else 1.)
  hair(root,(d/r).normalized(),comb,l)

func thorn(a,b,r,c):
 shell(a,b,[Vector2(0,r),Vector2(.28,r*.77),Vector2(.71,r*.32),Vector2(1,.0005)],c,8)

# The two smaller feelers have a short pile and a smooth hooked tip.
func palp(s):
 var base=Vector3(s*.212,-.046,.405)
 var joint=Vector3(s*.342,-.126,.588)
 var tip=Vector3(s*.29,-.26,.686)
 shell(base,joint,[Vector2(0,.079),Vector2(.32,.087),Vector2(.81,.063),Vector2(1,.045)],SHELL,20)
 bulb(joint,Vector3(.059,.062,.059),DARK,16,105,.028)
 shell(joint,tip,[Vector2(0,.049),Vector2(.35,.052),Vector2(.81,.03),Vector2(1,.018)],SHELL,16)
 thorn(tip,tip+Vector3(-.067*s,-.05,-.014),.019,FANG)
 var axis=(joint-base).normalized()
 var side=axis.cross(Vector3.UP).normalized()
 for i in 260:
  var t=rng.randf()
  var n=side.rotated(axis,i*2.39996)
  hair(base.lerp(joint,t)+n*lerpf(.086,.052,t),n,axis,rng.randf_range(.022,.051))

func link_mesh(k):
 batch()
 # Coxa, femur, short patella, tibia, metatarsus and pointed tarsus.
 var r=[.092,.080,.073,.067,.047,.028][k]
 var c=[DARK,SHELL,PLATE,SHELL,DARK,SHELL][k]
 var tip=[.92,.84,.91,.69,.51,.085][k]*r
 var shape=[Vector2(0,r*.83),Vector2(.10,r*1.05),Vector2(.31,r),Vector2(.67,r*.85),Vector2(.86,tip*1.06),Vector2(1,tip)]
 shell(Vector3.ZERO,Vector3.UP,shape,c,16,.83)
 var cap=r/Limb.LENGTH[k]
 bulb(Vector3.ZERO,Vector3(r,cap*.88,r*.91),PLATE,12,0)
 for j in [85,702,96,594,489,127][k]:
  var t=rng.randf_range(.012,.985)
  var index=1
  while t>shape[index].x: index+=1
  var a=shape[index-1]
  var b=shape[index]
  var radius=lerpf(a.y,b.y,inverse_lerp(a.x,b.x,t))
  var theta=j*2.39996+rng.randf_range(-.18,.18)
  var normal=Vector3(cos(theta),0,sin(theta))
  var root=Vector3.UP*t+normal*Vector3(1,0,.86)*radius
  var length=rng.randf_range(.028,.067)*(1.54 if j%11==0 else 1.)*(1.-.3*t)
  hair(root,normal,Vector3.UP,length*(.63 if k in [0,2,5] else 1.))
 return st.commit()

func build(world):
 rng.seed=6381
 coat=ShaderMaterial.new()
 coat.shader=preload("res://weaver_coat.gdshader")
 coat.set_shader_parameter("grain",preload("res://art/patina.jpg"))
 var glass=ShaderMaterial.new()
 glass.shader=preload("res://weaver_eye.gdshader")
 var sphere=SphereMesh.new()
 sphere.radial_segments=48
 sphere.rings=24
 sphere.radius=1.
 sphere.height=2.
 body=world.group(self)
 batch()
 bulb(Vector3(0,.17,-.42),Vector3(.46,.43,.59),SHELL,48,5800,.072)
 bulb(Vector3(0,0,.09),Vector3(.36,.278,.486),DARK,40,2250,.059)
 bulb(Vector3(0,.018,.39),Vector3(.307,.227,.225),SHELL,40,3500,.041)
 for s in [-1,1]:
  for i in 4:
   var x=[.069,.174,.226,.124][i]*s
   var y=[.044,.038,.12,.163][i]
   var z=[.601,.561,.46,.515][i]
   var r=[.061,.039,.028,.027][i]
   bulb(Vector3(x,y,z),Vector3.ONE*r*1.26,DARK,20)
   var lens=part(body,sphere)
   lens.name="Cornea"+str(eyes.size())
   lens.position=Vector3(x,y+.006,z+r*.86)
   lens.scale=Vector3(1.,1.,.94)*r
   lens.material_override=glass
   eyes.append(lens)
  palp(s)
 part(body,st.commit())
 for s in [-1,1]:
  var jaw=world.group(body,Vector3(.114*s,-.065,.511))
  jaws.append([jaw,s])
  batch()
  bulb(Vector3(0,-.044,.061),Vector3(.092,.134,.102),SHELL,24,390,.033)
  var hook=Vector3(s*.011,-.234,.162)
  shell(Vector3(0,-.086,.115),hook,[Vector2(0,.056),Vector2(.28,.062),Vector2(.82,.041),Vector2(1,.03)],FANG,18)
  bulb(hook,Vector3.ONE*.033,FANG,16)
  var bend=Vector3(-s*.029,-.302,.144)
  shell(hook,bend,[Vector2(0,.031),Vector2(.61,.026),Vector2(1,.017)],FANG,14)
  thorn(bend,Vector3(-s*.109,-.352,.076),.018,FANG)
  for i in 4: thorn(Vector3(0,-i*.03,.129),Vector3(-s*.066,-.088-i*.03,.173),.018,DARK)
  part(jaw,st.commit())
 deck=world.footholds
 var pieces=[]
 for k in 6: pieces.append(link_mesh(k))
 for side in [-1,1]:
  for j in 4:
   var links=[]
   for piece in pieces: links.append(part(self,piece))
   legs.append([side,j,links])
   feet.append(Limb.new(side,j))

func span(node,a,b):
 var axis=b-a
 node.position=a
 var direction=axis.normalized()
 if direction.length_squared()<.01: direction=Vector3.UP
 var across=node.basis.x.slide(direction)
 if across.length_squared()<.001: across=direction.cross(Vector3.UP)
 if across.length_squared()<.001: across=direction.cross(Vector3.BACK)
 across=across.normalized()
 node.basis=Basis(across,direction*maxf(.001,axis.length()),across.cross(direction))

func apply_surface(sim,dt):
 # Interpolate the body centre, then derive the pivot so it stays on the surface.
 var next=sim.body_point()
 var k=minf(dt*23.,1.)
 if not off_floor or centre.distance_squared_to(next)>3. or sim.surface==sim.DROP:
  k=1.
 centre=centre.lerp(next,k)
 basis=basis.slerp(sim.frame,k).orthonormalized()
 position=centre-basis.y*sim.BACK
 off_floor=true

func animate(t,dt,sim,menu):
 var dropping=not menu and sim.surface==sim.DROP
 var ready=not menu and sim.surface==sim.AMBUSH
 if shade: shade.visible=not off_floor or (absf(basis.y.y)>.999 and not dropping)
 var root=transform
 var step=root.origin.distance_to(last_pose.origin)
 var reset=not started or step>1.15 or last_pose.basis.y.dot(root.basis.y)<.42
 started=true
 var motion=(root.origin-last_pose.origin)/maxf(.001,dt)
 var turning=root.basis.z.distance_to(last_pose.basis.z)/maxf(.001,dt)
 speed=Vector3.ZERO if reset else speed.lerp(motion,minf(dt*19.,1.))
 last_pose=root
 var charge=not menu and sim.crouch>0
 var rushing=not menu and sim.rush>0
 var walking=not menu and not sim.pinned and sim.rest<=0 and not charge and step>.0001
 var stride_time=clampf(.37/maxf(speed.length()+turning,.5),.046,.152)
 if not sim.pinned: phase=fmod(phase+PI*dt/(stride_time*1.07),TAU)
 var wind=1.-sim.crouch/sim.WINDUP if charge else 0.
 if ready: wind=clampf(sim.elapsed/sim.WARNING,0.,1.)
 var tuck=sin(PI*sim.elapsed/sim.FALL) if dropping else 0.
 var pulse=.5+.5*sin(t*2.6)
 var height=.545+.028*pulse-.126*wind+(.08 if rushing else 0.)
 if off_floor: height+=.095
 body.position=Vector3(0,height,-.105*wind)
 body.rotation.x=.032*sin(t*2.)-(.44 if ready else .19)*wind
 body.rotation.z=.046*sin(phase) if walking else .026*sin(t*2.2)
 for pair in jaws:
  pair[0].rotation.z=pair[1]*(.14+.16*sin(t*4.7)+wind*.58+(.37 if rushing else 0.))
 deck.around(root.origin)
 # Give the sockets room beside protruding pipes and cabinets. This is
 # visual only, so the replicated centre and attack distances stay intact.
 var origin=root*body.position
 var push=Vector3.ZERO
 for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
  var hit=deck.cast(origin,origin+dir*.51)
  if hit: push-=dir*maxf(0.,.51-origin.distance_to(hit.point))
 clearance=push if reset else clearance.lerp(push,minf(dt*24.,1.))
 body.position+=root.basis.transposed()*clearance.limit_length(.28)
 var chest=root*body.transform
 var local=root.affine_inverse()
 for i in feet.size():
  var limb=feet[i]
  var landed=limb.advance(deck,root,chest,speed,dt,int(phase>=PI),stride_time,reset,dropping,tuck)
  if landed and not (menu or sim.pinned or charge or ready) and sim.awake and sim.rest<=0 and not sim.end:
   footfall.emit(i,limb.foot,limb.normal,limb.start.distance_to(limb.foot))
  var links=legs[i][2]
  for j in links.size():
   span(links[j],local*limb.joints[j],local*limb.joints[j+1])

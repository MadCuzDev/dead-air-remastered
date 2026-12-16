extends Node3D
# Mesh batches share a chitin finish. The moving segments reuse three meshes.
const SHELL="362938"
const PLATE="584045"
const DARK="170f19"
const BAND="d59f6e"
const RUST="af4931"
var st
var vertices=0
var coat
var legs=[]
var jaws=[]
var body
var glow
var phase=0.
var previous=Vector3.ZERO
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
func shell(a,b,profile,col,rings=16,flat=1.0,rough=.32):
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
   var rgb=Color(col)
   rgb.a=.04
   st.set_color(rgb)
   st.set_uv(Vector2(rough,.26))
   st.set_normal(q*Vector3(x*d.x,-d.y/axis.length(),z*d.x/flat).normalized())
   st.add_vertex(a+axis*p.x+q*Vector3(x*r,0,z*r*flat))
   if i==0: continue
   var u=start+i*rings+j
   var v=start+i*rings+(j+1)%rings
   for k in [u-rings,v-rings,u,u,v-rings,v]: st.add_index(k)

func bulb(p,r,c,rough=.32,n=24):
 var steps=[]
 for j in 15:
  var a=j*PI/14
  steps.append(Vector2(.5-.5*cos(a),r.x*sin(a)))
 shell(p-Vector3.UP*r.y,p+Vector3.UP*r.y,steps,c,n,r.z/r.x,rough)

func thorn(a,b,r,c):
 shell(a,b,[Vector2(0,r),Vector2(.28,r*.77),Vector2(.71,r*.32),Vector2(1,.0005)],c,8)

func link_mesh(k):
 batch()
 var r=[.092,.079,.053][k]
 var c=[SHELL,PLATE,DARK][k]
 var tip=.012 if k==2 else r*.61
 shell(Vector3.ZERO,Vector3.UP,[Vector2(0,r*.6),Vector2(.09,r*1.16),Vector2(.17,r),Vector2(.44,r*.89),Vector2(.78,r*.57),Vector2(.86,r*.71),Vector2(1,tip)],c,20,.86)
 bulb(Vector3.ZERO,Vector3(r,r*.9,r),PLATE,.24,16)
 for h in [.17,.25,.75]:
  var w=r*(1.02 if h<.5 else .63)
  shell(Vector3.UP*h,Vector3.UP*(h+.053),[Vector2(0,w),Vector2(.48,w*1.04),Vector2(1,w*.96)],BAND if h==.17 else RUST,16,.87)
 for j in 11:
  var a=2.4*j
  var outward=Vector3(cos(a),0,sin(a))
  var t=.12+j*.069
  var p=Vector3.UP*t+outward*r*(.82-.44*t)
  thorn(p,p+outward*r*(1.3 if j%3==0 else .72)+Vector3.UP*.14,r*.18,PLATE)
 return st.commit()

func build(world):
 coat=world.metal("beast")
 body=world.group(self)
 batch()
 bulb(Vector3(0,.17,-.42),Vector3(.46,.43,.59),SHELL,.25,38)
 bulb(Vector3(0,0,.09),Vector3(.36,.278,.486),DARK,.36,36)
 bulb(Vector3(0,.018,.39),Vector3(.307,.227,.225),PLATE,.21,36)
 for s in [-1,1]:
  # Raised bands and guard hairs down the abdomen.
  for i in 7:
   var z=-.84+i*.108
   var f=sqrt(1.-pow((z+.42)/.59,2.))
   var p=Vector3(.035*s,.17+.435*f,z)
   var m=Vector3(.34*f*s,.17+.30*f,z+.091)
   thorn(m,p,.044,BAND if i%3==1 else RUST)
   thorn(m,Vector3(.48*f*s,.11,z+.03),.035,PLATE)
   thorn(m,m+Vector3(s*.11,.16,-.09),.028,DARK)
  for j in 28:
   var phase_j=j*.84
   var x=sin(phase_j)*.13+.19
   var p=Vector3(x*s,.152*cos(phase_j),.3-j*.019)
   thorn(p,p+Vector3(s*.19,cos(phase_j)*.15,-.09),.012,PLATE)
  for i in 4:
   var x=[.069,.174,.226,.124][i]*s
   var y=[.044,.038,.12,.163][i]
   var z=[.601,.561,.46,.515][i]
   var r=[.061,.039,.028,.027][i]
   bulb(Vector3(x,y,z),Vector3.ONE*r*1.26,DARK,.15,16)
   var lens=world.orb(body,x,y+.006,z+r*.79,r*1.8,r*1.83,r*1.28,"ff3b12")
   lens.material_override=world.bright("ff3914",5.8 if i==0 else 3.)
  var joint=Vector3(s*.215,-.049,.405)
  var elbow=Vector3(s*.366,-.128,.64)
  thorn(joint,elbow,.098,PLATE)
  thorn(elbow,elbow+Vector3(-s*.098,-.143,.101),.055,BAND)
 part(body,st.commit())
 for s in [-1,1]:
  var jaw=world.group(body,Vector3(.114*s,-.065,.511))
  jaws.append([jaw,s])
  batch()
  bulb(Vector3(0,-.044,.061),Vector3(.092,.134,.102),SHELL,.2)
  var hook=Vector3(s*.011,-.234,.162)
  thorn(Vector3(0,-.089,.115),hook,.061,BAND)
  thorn(hook,Vector3(-s*.082,-.318,.087),.026,BAND)
  for i in 4: thorn(Vector3(0,-i*.03,.129),Vector3(-s*.066,-.088-i*.03,.173),.018,RUST)
  part(jaw,st.commit())
 glow=world.light(body,Vector3(0,.07,.76),"ff3e12",.092,1.4)
 glow.light_volumetric_fog_energy=.08
 var pieces=[link_mesh(0),link_mesh(1),link_mesh(2)]
 for side in [-1,1]:
  for j in 4:
   var links=[]
   for piece in pieces: links.append(part(self,piece))
   legs.append([side,j,links])

func span(node,a,b):
 var axis=b-a
 node.position=a
 node.quaternion=Quaternion(Vector3.UP,axis.normalized())
 node.scale=Vector3(1,axis.length(),1)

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

func contact(sim,point,lift):
 # Reach around the floor/wall and wall/ceiling seams. Test in world space,
 # including the inverted basis, so the feet stay inside the current corridor.
 var world_point=transform*point
 var n=basis.y
 if absf(n.y)<.999:
  var toward=Vector3(-n.x,0,-n.z).normalized()
  var side=Vector3(-toward.z,0,toward.x)
  var relative=world_point-centre
  var offset=relative.dot(side)
  var wall_gap=sim.WALL_OFFSET-relative.dot(toward)
  var rack_gap=sim.RACK-world_point.y
  if world_point.y<wall_gap:
   world_point.y=.025+lift
  elif rack_gap<wall_gap:
   world_point.y=sim.RACK-.025-lift
  else:
   world_point+=toward*(wall_gap-.025-lift)
  for k in 6:
   var test=Vector2(world_point.x,world_point.z)
   if sim.free_at(test,.012): break
   world_point-=side*offset*.22
   offset*=.78
  world_point.y=clampf(world_point.y,.026,sim.RACK-.026)
 return transform.affine_inverse()*world_point

func animate(t,dt,sim,menu):
 var dropping=not menu and sim.surface==sim.DROP
 var ready=not menu and sim.surface==sim.AMBUSH
 if shade: shade.visible=not off_floor or (absf(basis.y.y)>.999 and not dropping)
 var step=position.distance_to(previous)
 previous=position
 var charge=not menu and sim.crouch>0
 var rushing=not menu and sim.rush>0
 var walking=not menu and not sim.pinned and sim.rest<=0 and not charge and step>.0001
 if walking and not dropping: phase=fmod(phase+minf(step,.34)*6.8,TAU)
 var wind=1.-sim.crouch/sim.WINDUP if charge else 0.
 if ready: wind=clampf(sim.elapsed/sim.WARNING,0.,1.)
 var tuck=sin(PI*sim.elapsed/sim.FALL) if dropping else 0.
 var pulse=.5+.5*sin(t*2.6)
 body.position=Vector3(0,.71+pulse*.044-(.16 if ready else .32)*wind+(.14 if rushing else 0.),-.15*wind)
 body.rotation.x=.032*sin(t*2.)-(.44 if ready else .19)*wind
 body.rotation.z=.046*sin(phase) if walking else .026*sin(t*2.2)
 glow.light_energy=.1+.046*pulse+wind*.88
 for pair in jaws:
  pair[0].rotation.z=pair[1]*(.14+.16*sin(t*4.7)+wind*.58+(.37 if rushing else 0.))
 for leg in legs:
  var s=leg[0]
  var j=leg[1]
  var links=leg[2]
  var beat=phase+j*PI+(.0 if s>0 else PI)
  var lift=maxf(0.,sin(beat)) if walking else 0.
  var stride=cos(beat)*.31 if walking else 0.
  var reach=[.91,1.42,1.43,1.10][j]
  var z=[1.09,.41,-.42,-1.19][j]
  var hip=body.position+Vector3(.216*s,0,.279-j*.164)
  # Fold outer joints inward next to a bulkhead.
  if not menu and absf(basis.y.y)>.995 and not dropping:
   var side=Vector2(basis.x.x,basis.x.z)*s
   var fore=Vector2(basis.z.x,basis.z.z)*(z+stride)
   var origin=Vector2(position.x,position.z)
   for k in 5:
    if sim.free_at(origin+side*reach+fore,.16): break
    reach*=.82
    z*=.86
    fore*=.86
  reach*=1.-.42*tuck
  z*=1.-.36*tuck
  if dropping: stride=0.
  var knee=Vector3(s*(reach*[.65,.83,.94,.77][j]+.05*wind),[1.34,1.59,1.21,1.45][j]+lift*.097-(.16 if ready else .32)*wind+.034*sin(t*2.+j),z*.69+stride*.6)
  var foot=Vector3(s*reach,.023+lift*.29,z+stride)
  if dropping:
   foot.y+=tuck*.54
  elif off_floor and sim.surface==sim.WALL:
   foot=contact(sim,foot,lift*.29)
  var ankle=knee.lerp(foot,.61)+Vector3(.136*s,0,-.097)
  span(links[0],hip,knee)
  span(links[1],knee,ankle)
  span(links[2],ankle,foot)

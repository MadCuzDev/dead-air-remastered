extends Node3D
const Sim=preload("res://sim.gd")
const C=Sim.CELL
const BOLD=preload("res://fonts/BarlowCondensed_700Bold.ttf")
const MONO=preload("res://fonts/DMMono_400Regular.ttf")
const GLOW=preload("res://art/glow.png")
var rng=RandomNumberGenerator.new()
var chunks=[]
var mats={}
var units={}
var lamps=[]
var consoles=[]
var monster
var listener
var weaver
var footholds=preload("res://footholds.gd").new()
var armature=[]
var eye
var seeker
var rig
var receiver_lights=[]
var led=[]
var crew_mesh={}
var torch
var env
var dust
var lift
var lens
var waves=[]
var portal
var mild=false
var ticker=0.0
var outage=0.0
var last_cleared=0

static func v(pos,h=0.0):
 return Vector3(pos.x,h,pos.y)

func group(parent,pos=Vector3.ZERO):
 var g=Node3D.new()
 parent.add_child(g)
 g.position=pos
 return g

func mat(key):
 if mats.has(key): return mats[key]
 var m=StandardMaterial3D.new()
 m.roughness=.67
 var k=key.trim_prefix("!")
 if key.begins_with("!"):
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 if k in ["wall","roof","deck","iron","hazard"]:
  m.albedo_texture=load("res://art/"+k+".jpg")
  if k=="deck": m.roughness=.42
 else: m.albedo_color=Color(k)
 mats[key]=m
 return m

func mesh(g,shape,xyz,size,key):
 var a=MeshInstance3D.new()
 g.add_child(a)
 a.mesh=units[shape]
 a.position=xyz
 a.scale=size
 a.material_override=mat(key)
 return a

func box(g,x,y,z,w,h,d,key):
 return mesh(g,0,Vector3(x,y,z),Vector3(w,h,d),key)

func orb(g,x,y,z,w,h,d,key):
 return mesh(g,1,Vector3(x,y,z),Vector3(w,h,d),key)

func pipe(g,a,b,r,key):
 var p=mesh(g,2,(a+b)/2.0,Vector3(r,a.distance_to(b),r),key)
 p.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return p

func label3(g,txt,x,y,z,s,key,font=BOLD,lit=false):
 var l=Label3D.new()
 l.font=font; l.font_size=72; l.text=txt; l.pixel_size=s/72
 l.position=Vector3(x,y,z); l.modulate=Color(key); l.outline_size=0
 l.shaded=lit
 g.add_child(l)
 return l

func halo(g,xyz,size,col,power):
 var a=Sprite3D.new()
 g.add_child(a)
 a.texture=GLOW
 a.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 a.position=xyz
 a.pixel_size=size/128.0
 var m=StandardMaterial3D.new()
 m.albedo_texture=GLOW
 m.albedo_color=Color(col)*power
 m.albedo_color.a=1
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 a.material_override=m
 return a

func light(g,pos,key,strength,dist):
 var l=OmniLight3D.new()
 g.add_child(l); l.position=pos; l.light_color=Color(key)
 l.light_energy=strength; l.omni_range=dist
 l.omni_attenuation=1.55
 return l

func setup(camera):
 rng.seed=10822
 units[0]=BoxMesh.new()
 units[3]=QuadMesh.new()
 units[1]=SphereMesh.new(); units[1].radial_segments=14; units[1].rings=8
 units[2]=CylinderMesh.new(); units[2].radial_segments=12; units[2].height=1
 atmosphere()
 build_deck()
 highlights.resize(12)
 for f in lamps:practicals.append(f[1])
 practicals.append_array(lighting)
 lift=group(self,v(Sim.START+Vector2(0,1.69)))
 lift.rotation.y=PI
 prop(lift,"lift")
 label3(lift,"E X T R A C T      /      L I F T",0,2.965,.278,.19,"d1ffed")
 for j in [-1,1]:
  label3(lift,"06",j*.69,1.4,.224,.292,"e7b271",BOLD,true)
 portal=light(lift,Vector3(0,2,.8),"ffa164",1.8,5)
 listener=make_beast()
 ground_shadow(listener)
 monster=listener
 weaver=preload("res://weaver.gd").new()
 add_child(weaver)
 weaver.build(self)
 weaver.shade=ground_shadow(weaver)
 weaver.hide()
 torch=SpotLight3D.new(); camera.add_child(torch)
 torch.position=Vector3(.13,-.07,-.1)
 torch.spot_range=22; torch.spot_angle=32; torch.spot_angle_attenuation=2.1
 torch.light_color=Color("fff1cf"); torch.light_energy=4
 torch.light_cull_mask=1; torch.light_volumetric_fog_energy=.085; torch.shadow_enabled=true; torch.shadow_bias=.055
 rig=radio(camera)
 motes(camera)
 seeker=light(camera,Vector3.ZERO,"95cdd4",.28,3.4)

var model_cache={}
var material_cache={}
var practicals=[]
var highlights=PackedVector4Array()
var lighting=[]
var steam=[]
var fans=[]
func metal(name):
 if material_cache.has(name):return material_cache[name]
 var m=ShaderMaterial.new()
 m.shader=preload("res://patina.gdshader")
 m.set_shader_parameter("wear",preload("res://art/patina.jpg"))
 m.set_shader_parameter("density",{"cast":.63,"gear":2.4,"beast":1.31,"listener_skin":2.1,"hand":6.6}.get(name,.81))
 m.set_shader_parameter("damage",.18 if name=="listener_skin" else (.37 if name in ["hand","beast","gear"] else .95))
 material_cache[name]=m
 return m

func panel(name):
 if material_cache.has(name):return material_cache[name]
 var m=ShaderMaterial.new()
 m.shader=preload("res://surface.gdshader")
 m.set_shader_parameter("paint",load("res://art/"+name+".jpg"))
 m.set_shader_parameter("bump",load("res://art/"+name+"_nr.jpg"))
 m.set_shader_parameter("wear",preload("res://art/patina.jpg"))
 m.set_shader_parameter("deck",name=="plate")
 material_cache[name]=m
 return m

func prop(g,k,p=Vector3.ZERO,style="cast"):
 if not model_cache.has(k):
  var f=FileAccess.open("res://models/"+k+".meshdata",FileAccess.READ)
  var n=f.get_32()
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  if n==0x484d0001:
   n=f.get_32()
   var nf=f.get_32()
   var data=f.get_buffer(n*13)
   var vertices=PackedVector3Array()
   var normals=PackedVector3Array()
   var colors=PackedColorArray()
   var uv=PackedVector2Array()
   vertices.resize(n)
   normals.resize(n)
   colors.resize(n)
   uv.resize(n)
   for i in range(n):
    var o=i*13
    vertices[i]=Vector3(data.decode_s16(o),data.decode_s16(o+2),data.decode_s16(o+4))/8192.0
    normals[i]=Vector3(data.decode_s8(o+6),data.decode_s8(o+7),data.decode_s8(o+8)).normalized()
    colors[i]=Color8(data[o+9],data[o+10],data[o+11],0)
    uv[i]=Vector2(data[o+12]/255.0,0)
   var raw=f.get_buffer(nf*2)
   var indices=PackedInt32Array()
   indices.resize(nf)
   for i in range(nf): indices[i]=raw.decode_u16(i*2)
   arr[Mesh.ARRAY_VERTEX]=vertices
   arr[Mesh.ARRAY_NORMAL]=normals
   arr[Mesh.ARRAY_COLOR]=colors
   arr[Mesh.ARRAY_TEX_UV]=uv
   arr[Mesh.ARRAY_INDEX]=indices
  else:
   var nf=f.get_32()
   arr[Mesh.ARRAY_VERTEX]=f.get_buffer(12*n).to_vector3_array()
   arr[Mesh.ARRAY_NORMAL]=f.get_buffer(12*n).to_vector3_array()
   arr[Mesh.ARRAY_COLOR]=f.get_buffer(16*n).to_color_array()
   arr[Mesh.ARRAY_TEX_UV]=f.get_buffer(8*n).to_vector2_array()
   arr[Mesh.ARRAY_INDEX]=f.get_buffer(nf*4).to_int32_array()
  var src=ArrayMesh.new()
  src.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  model_cache[k]=src
 var a=MeshInstance3D.new()
 g.add_child(a)
 a.mesh=model_cache[k]
 a.material_override=metal(style)
 a.position=p
 if k in ["overhead","loops","flex","bulkhead","trim","fan_case","switches","oxygen","valves","louvre","locker","sconce","troffer","lift","console"]:
  footholds.add(a,k=="console")
 return a

func bright(col,amount):
 var key=col+str(amount)
 if material_cache.has(key):return material_cache[key]
 var m=StandardMaterial3D.new()
 m.albedo_color=Color.BLACK
 m.emission_enabled=true
 m.emission=Color(col)
 m.emission_energy_multiplier=amount
 material_cache[key]=m
 return m

func atmosphere():
 var we=WorldEnvironment.new()
 env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("0c181f")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("98a7b8")
 env.ambient_light_energy=.316
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.994
 env.tonemap_white=6.7
 env.ssao_enabled=true
 env.ssao_radius=1.24
 env.ssao_power=1.65
 env.ssao_intensity=2.95
 env.ssao_light_affect=.62
 env.ssil_enabled=true
 env.ssil_radius=2.3
 env.ssil_intensity=1.65
 env.ssr_enabled=true
 env.ssr_max_steps=96
 env.ssr_fade_in=.08
 env.ssr_fade_out=1.45
 env.ssr_depth_tolerance=.26
 env.glow_enabled=true
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 env.glow_intensity=.435
 env.glow_strength=1.14
 env.glow_hdr_threshold=1.15
 env.glow_hdr_scale=1.13
 env.volumetric_fog_enabled=true
 env.volumetric_fog_density=.037
 env.volumetric_fog_albedo=Color("aad0da")
 env.volumetric_fog_length=31
 env.volumetric_fog_anisotropy=.45
 env.volumetric_fog_temporal_reprojection_amount=.76
 env.volumetric_fog_ambient_inject=.083
 env.fog_enabled=true
 env.fog_light_color=Color("4b6f83")
 env.fog_density=.015
 env.fog_light_energy=.16
 we.environment=env
 add_child(we)

func build_deck():
 for z in 17:
  for x in 17:
   var c=Vector2(x,z)
   if not Sim.open(c):continue
   var g=group(self,v(c*C))
   chunks.append(g)
   var across=Sim.open(c+Vector2.RIGHT) and Sim.open(c+Vector2.LEFT)
   var duct=group(g)
   if across:duct.rotation.y=PI/2
   var floor_panel=mesh(duct,3,Vector3.ZERO,Vector3(C+.003,C+.003,1.),"10181b")
   floor_panel.rotation.x=-PI/2
   footholds.add(floor_panel)
   floor_panel.material_override=panel("plate")
   prop(duct,"overhead")
   if rng.randf()<.37 or c in [Vector2(8,14),Vector2(3,3)]:prop(duct,"loops",Vector3(-.47,.126,-.13))
   if rng.randf()<.21:prop(duct,"litter",Vector3(.55,0,.17))
   if rng.randf()<.13 or c==Vector2(8,14):prop(duct,"flex")
   for d in Sim.DIR:
    if not Sim.open(c+d):wall(g,c,d)
   var hero=(z==3 or x==8 and z>=10)
   if (not hero and (x+z*2)%4==0) or c in [Vector2(2,3),Vector2(5,3),Vector2(10,3),Vector2(14,3),Vector2(8,14),Vector2(8,11)]:
    fixture(duct,c in [Vector2(2,3),Vector2(10,3),Vector2(8,11)] or (not hero and rng.randf()<.24),c)
   if z==3 and x in [3,6,9,12,15] or x==8 and z in [12,14] or (not hero and rng.randf()<.13):
    var a=group(g)
    if z==3 or (across and x!=8):a.rotation.y=PI/2
    prop(a,"bulkhead",Vector3(0,0,-.64))
    if c in [Vector2(8,14),Vector2(3,3)]:
     footholds.add(box(a,0,2.71,0,2.16,.27,.15,"121a1b"))
     for side in [-1,1]:
      label3(a,"DECK    /    06",0,2.709,side*.083,.14,"e8dbb2").rotation.y=PI if side<0 else 0
   if (x*7+z*3)%11==0 or c in [Vector2(4,3),Vector2(8,13),Vector2(8,11)]:
    vapor(g,Vector3(0,.54,0),Vector2(4.2,1.3),.205,"acdbe0")
   if c in [Vector2(5,3),Vector2(8,11)]:
    var rim=light(g,Vector3(-1,1.26,.0),"40d9ff" if z==3 else "ff4812",3.3,5.)
    rim.light_volumetric_fog_energy=2.1
    lighting.append(rim)
    vapor(g,Vector3(0,1.25,.0),Vector2(4.,3.),.124,"8be5f7" if z==3 else "ff7130")
   if c==Vector2(8,11):
    var back=light(g,Vector3(0,1.58,.94),"ff3811",3.08,4.9)
    back.light_volumetric_fog_energy=1.94
    lighting.append(back)

func wall(parent,c,d):
 var g=group(parent,v(d*1.8))
 g.rotation.y=-Vector2.UP.angle_to(d)
 var hull="hull2" if c.y<6 else "hull"
 var plate=mesh(g,3,Vector3(0,1.675,.001),Vector3(3.604,3.351,1.),"111111")
 plate.material_override=panel(hull)
 footholds.add(plate)
 prop(g,"trim")
 if (c.y==15 and c.x==8) or (d==Vector2.UP and c in Sim.SPOTS[0]+Sim.SPOTS[1]+Sim.SPOTS[2]):return
 var variant=rng.randi()%11
 if c==Vector2(8,14):variant=6 if d==Vector2.RIGHT else 2
 if c==Vector2(8,12):variant=2 if d==Vector2.RIGHT else 8
 if c==Vector2(3,3):variant=7 if d==Vector2.DOWN else 2
 if (c.x==1 or c.x==15) and d.x!=0 and int(c.y)%3==1 or (c.y==10 and d==Vector2.UP and c.x==8):
  var hub=Vector3(0,1.575,0)
  prop(g,"fan_case",hub)
  fans.append(prop(g,"impeller",hub+Vector3(0,0,.33)))
  var pool=light(g,Vector3(0,1.68,.79),"ff904d",1.77,3.74)
  pool.light_volumetric_fog_energy=.58
  lighting.append(pool)
  vapor(g,Vector3(0,1.69,.76),Vector2(2.6,2.57),.217,"c0cbca")
 elif variant==9 or c.y==1 and d==Vector2.UP and int(c.x)%2==1:
  prop(g,"switches")
  label3(g,"DISTRIBUTION      /      %02d"%int(c.x),0,2.86,.241,.129,"efa259",MONO)
  var glow=light(g,Vector3(0,1.87,.72),"ffc16b",.78,3.1)
  glow.light_volumetric_fog_energy=.08
  lighting.append(glow)
 elif variant==10 or (c.y==15 and absf(c.x-8)==1 and d==Vector2.DOWN):
  prop(g,"oxygen")
  for k in 5:
   label3(g,"AIR",(k-2)*.391,1.245,.454,.132,"e9d2a2",BOLD,true)
 elif variant<3:
  prop(g,"valves")
  if int(c.x+c.y)%3==1:
   vapor(g,Vector3(.55,1.43,.63),Vector2(1.48,2.02),.22,"c6d9d2")
 elif variant==3:prop(g,"louvre")
 elif variant<6:prop(g,"locker")
 else:
  var number="06" if c.y>12 else "%02d"%int(1+c.y)
  label3(g,number,-.47,1.89,.017,.99,"c3a982" if c.y<6 else "b05828",BOLD,true)
  label3(g,"NORTH   /   ATLANTIC",-.47,1.25,.018,.119,"f0e3c4",MONO,true)
  footholds.add(box(g,.65,1.78,.06,.58,.88,.107,"202b29"))
  box(g,.65,1.958,.117,.53,.27,.019,"a66222")
  label3(g,"DANGER",.65,1.962,.131,.149,"190f09",BOLD,true)
  label3(g,"HIGH\nVOLTAGE",.65,1.579,.132,.115,"e2dcc3",BOLD,true)
 if variant in [6,8] or c==Vector2(3,3) and d==Vector2.DOWN:
  var s=prop(g,"sconce",Vector3(1.26,2.28,.03))
  var l=light(g,Vector3(1.26,2.28,.46),"ff591f",1.68,3.73)
  l.omni_attenuation=1.85
  l.light_volumetric_fog_energy=.52
  lighting.append(l)

func fixture(g,red,c):
 var col="ff5022" if red else "61d6ef"
 var tube="ff601f" if red else "bff7ff"
 var a=group(g,Vector3(0,2.963,0))
 prop(a,"troffer")
 var bulbs=[]
 for x in [-.12,.12]:
  var bulb=box(a,x,-.033,0,.078,.061,1.59,"d4d8cf")
  bulb.material_override=bright(tube,6)
  bulbs.append(bulb)
 var l=light(a,Vector3(0,-.235,0),col,3.3 if red else 5.55,6.28)
 l.omni_attenuation=1.61
 l.light_size=.135
 l.light_volumetric_fog_energy=.39
 if c==Vector2(5,3):
  l.light_energy=8.1
  l.light_volumetric_fog_energy=1.05
 var h=halo(a,Vector3(0,-.12,0),2.63,col,.38)
 lamps.append([a,l,h,l.light_energy,rng.randf()*9,l.light_color,bulbs,tube])

func radio(cam):
 var root=group(cam,Vector3(.269,-.228,-.452))
 root.rotation_degrees=Vector3(-14,-19,-6)
 var g=group(root)
 g.scale=Vector3.ONE*.667
 prop(g,"receiver",Vector3.ZERO,"hand")
 label3(g,"N A U T I C A   /   R X   6",0,.152,.090,.011,"decfb4",BOLD)
 label3(g,"SIGNAL   06",-.012,.111,.103,.013,"24180a",MONO)
 label3(g,"•",.061,.111,.103,.015,"352313",MONO)
 for i in 17:waves.append(box(g,(i-8)*.0079,.085,.102,.0043,.012,.001,"!382312"))
 for i in 6:led.append(box(g,(i-2.5)*.024,.020,.096,.017,.006,.003,"!82f0ce"))
 for node in g.get_children():
  if node is GeometryInstance3D:
   node.layers=2
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var l=light(g,Vector3(.052,.159,.26),"ffcc88",.024,.6)
 l.light_cull_mask=2
 l.light_volumetric_fog_energy=0
 var rim=light(g,Vector3(-.251,.27,-.045),"7ad1f2",.071,.71)
 rim.light_cull_mask=2
 rim.light_volumetric_fog_energy=0
 receiver_lights=[l,rim]
 return root

func stations(state):
 footholds.clear_stations()
 for a in consoles:a[0].queue_free()
 consoles=[]
 for i in 3:
  var g=group(self,v(state.radios[i].pos))
  prop(g,"console",Vector3.ZERO,"gear")
  label3(g,"R E L A Y     /     "+"ABC"[i],0,2.344,.277,.162,"fff5d7")
  label3(g,"FREQUENCY      •      PHASE      •      GAIN",-.132,1.195,.268,.03,"fff5cc",MONO)
  label3(g,"D 0 6       |       R F",.498,2.04,.268,.033,"f5deb7",MONO)
  var crt=mesh(g,3,Vector3(-.126,1.655,.401),Vector3(.803,.606,1.),"!042626")
  var sm=ShaderMaterial.new()
  sm.shader=preload("res://crt.gdshader")
  crt.material_override=sm
  var l=light(g,Vector3(.39,2.54,.64),"ff802d",1.53,4.51)
  l.light_volumetric_fog_energy=.32
  var k=light(g,Vector3(-.13,1.6,.69),"39ffdc",.29,1.72)
  k.light_volumetric_fog_energy=.22
  var h=halo(g,Vector3(0,2.68,.1),2.7,"ff8021",.94)
  var status=box(g,0,2.63,0,.75,.12,.17,"!ffb559")
  status.material_override=bright("ff9f46",4.4)
  consoles.append([g,l,h,status,sm])

func motes(cam):
 dust=CPUParticles3D.new()
 add_child(dust)
 dust.amount=1100; dust.lifetime=9; dust.preprocess=8
 dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents=Vector3(7,2,7)
 dust.gravity=Vector3(.014,-.048,.016)
 dust.scale_amount_min=.002; dust.scale_amount_max=.006
 dust.mesh=BoxMesh.new(); dust.mesh.material=mat("!85989a")
 dust.position=cam.global_position

func make_beast():
 var root=group(self)
 var g=group(root)
 prop(g,"listener_human_body",Vector3.ZERO,"listener_skin")
 for s in [-1,1]:
  var ext="l" if s<0 else "r"
  var leg=prop(g,"listener_human_leg"+ext,Vector3(s*.104,1.13,0),"listener_skin")
  var arm=prop(g,"listener_human_arm"+ext,Vector3(s*.255,1.938,-.025),"listener_skin")
  armature.append([leg,s,arm])
 eye=prop(g,"listener_human_head",Vector3(0,2.35,.018),"listener_skin")
 return root

func suit(p):
 var root=group(self)
 var g=group(root)
 ground_shadow(root)
 var shell=prop(g,"crew",Vector3.ZERO,"gear")
 var strip=bright(Sim.COLORS[p.slot],1.36)
 box(g,0,1.307,.363,.147,.024,.018,"121212").material_override=strip
 label3(g,"%02d"%int(p.slot+1),0,1.232,.352,.063,"f1e3c3",BOLD,true)
 var legs=[]
 for s in [-1,1]:
  var leg=prop(g,"bootl" if s<0 else "bootr",Vector3(s*.105,.914,.0),"gear")
  legs.append(leg)
 var l=SpotLight3D.new()
 g.add_child(l)
 l.position=Vector3(0,1.78,-.291)
 l.light_color=Color("ffdca7")
 l.light_volumetric_fog_energy=.23
 l.spot_range=14; l.spot_angle=26
 l.shadow_enabled=true
 l.shadow_bias=.061
 var tag=label3(root,p.nick,0,2.06,0,.114,Sim.COLORS[p.slot],MONO)
 tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 return [root,g,l,tag,legs]

func update(sim,me,cam,dt,menu):
 ticker+=dt
 var t=ticker
 for fan in fans:
  if fan.global_position.distance_squared_to(cam.position)<630:
   fan.rotation.z=t*.916
 for g in chunks:
  var diff=g.position-cam.position
  g.visible=diff.length_squared()<1050 or (absf(diff.x)<2.9 or absf(diff.z)<2.9)
 env.volumetric_fog_density=.045 if menu else .028
 env.fog_light_energy=.21 if menu else .13
 var p=sim.crew.get(me)
 var walking=not menu and p and p.moving and not p.down
 var bob=sin(t*(13 if walking and p.run else 9)) if walking else sin(t*1.87)*.29
 rig.visible=not menu and p!=null and not p.down
 torch.visible=rig.visible and (p.lamp or p.focus)
 seeker.visible=not menu
 dust.global_position=cam.global_position
 var spider=sim.kind==Sim.WEAVER
 var selected=weaver if spider else listener
 if selected!=monster:
  monster.hide()
  monster=selected
 monster.visible=menu or sim.awake
 var target=Vector3((3.04 if spider else 3.84)*C,0,3*C) if menu else v(sim.beast)
 var airborne=spider and not menu and sim.surface!=Sim.FLOOR
 if airborne:
  weaver.apply_surface(sim,dt)
 else:
  monster.position=monster.position.lerp(target,minf(1,dt*16)) if monster.position.distance_to(target)<2 else target
  var facing=lerp_angle(monster.rotation.y,sim.yaw,minf(1,dt*9)) if not menu else (-1.33 if spider else -1.6)
  if spider and (weaver.off_floor or sim.crouch>0 or sim.rush>0):
   monster.position=target
   if not menu: facing=sim.yaw
  monster.rotation=Vector3(0,facing,0)
  if spider: weaver.off_floor=false
 if spider:
  if monster.visible: weaver.animate(t,dt,sim,menu)
  else: weaver.started=false
 else:
  var waiting=menu or sim.pinned or sim.rest>0
  var stride=sin(t*9)
  var gait=stride*.476 if not waiting else sin(t*2)*.017
  var spine=monster.get_child(0)
  spine.position.y=abs(gait)*.12+.009*sin(t*3.)
  spine.rotation.y=gait*.185
  spine.rotation.z=.021*sin(t*2.7)
  eye.rotation.z=.238+.15*sin(t*1.63)+(.35 if fmod(t,8.1)<.26 else 0.)
  eye.rotation.x=.14+.095*sin(t*2.)
  eye.rotation.y=-gait*.25
  for pair in armature:
   pair[0].rotation.x=pair[1]*gait
   pair[2].rotation.x=-.08-pair[1]*gait*.8+.102*sin(2.7*t+pair[1])
   pair[2].rotation.z=pair[1]*(.041+.056*sin(t*3.2))
 if sim.cleared>last_cleared and not menu: outage=3.6
 last_cleared=sim.cleared
 outage=maxf(0,outage-dt)
 for l in lighting: l.visible=l.global_position.distance_squared_to(cam.position)<340
 for f in lamps:
  var enabled=f[0].global_position.distance_squared_to(cam.global_position)<530
  f[1].shadow_enabled=f[0].global_position.distance_squared_to(cam.global_position)<113
  var pulse=fmod(t+f[4],8.54)
  var flick= .05 if pulse<.07 or (pulse>.12 and pulse<.18) else 1.0
  var red=not menu and sim.cleared==3
  f[1].light_color=Color("ff3515") if red else f[5]
  if mild: flick=1.0
  elif outage>0 and not menu: flick=0.0
  f[1].light_energy=f[3]*((.47 if mild else .52+.32*sin(t*4.3)) if red else (1.0 if menu else .66))
  for bulb in f[6]: bulb.material_override=bright("391b0f",.04) if flick<.1 else bright("ff5820" if red else f[7],7.)
  f[1].visible=enabled and flick>.1
  f[2].visible=enabled and flick>.1 and not red
 var index=0
 for bulb in practicals:
  if not bulb.is_visible_in_tree():continue
  var point=bulb.global_position
  if point.distance_squared_to(cam.position)>190:continue
  var tint=-1.0 if bulb.light_color.r>bulb.light_color.b else 1.0
  highlights[index]=Vector4(point.x,point.y,point.z,tint*minf(1.65,bulb.light_energy*.4))
  index+=1
  if index>=12:break
 while index<12:
  highlights[index]=Vector4.ZERO
  index+=1
 panel("plate").set_shader_parameter("lamps",highlights)
 for id in crew_mesh.keys():
  if menu or not sim.crew.has(id):
   crew_mesh[id][0].queue_free()
   crew_mesh.erase(id)
 if menu: return
 if p:
  torch.spot_angle=17 if p.focus else 36
  torch.light_energy=8.3 if p.focus else 3.8
  torch.light_color=Color("a5eeff" if p.focus else "fff4de")
  # Pull the receiver in near bulkheads while keeping its angular size fixed.
  var offset=Vector3(.269,-.219+bob*.006-(.055 if p.run else .0),-.452)
  var reach=1.0
  var delta=cam.global_basis*offset
  for j in range(1,9):
   var pt=cam.global_position+delta*(j*.125)
   if not Sim.free_at(Vector2(pt.x,pt.z),.435):
    reach=maxf(.18,(j-1)*.125)
    break
  reach=minf(reach,rig.scale.x+dt*4.)
  rig.position=offset*reach
  rig.scale=Vector3.ONE*reach
  receiver_lights[0].light_energy=.024*reach*reach
  receiver_lights[1].light_energy=.071*reach*reach
  rig.rotation.z=-.077+bob*.047
  var dist=p.pos.distance_to(sim.beast)
  for i in 6:
   led[i].material_override=bright("80f9d3",2.2) if p.power*6>i else mat("3c3832")
  for i in waves.size():
   waves[i].scale.y=.004+abs(sin(i*38.2+t*7))*(.029 if sim.awake and dist<13 else .011)
 for id in sim.crew:
  if id==me: continue
  var q=sim.crew[id]
  if not crew_mesh.has(id): crew_mesh[id]=suit(q)
  var a=crew_mesh[id]
  a[0].position=a[0].position.lerp(v(q.pos),minf(1,dt*15)) if a[0].position.distance_to(v(q.pos))<3 else v(q.pos)
  a[0].rotation.y=q.angle
  a[1].rotation.x=1.4 if q.down else (-.105 if q.run else -.021)
  a[1].position.y=.35 if q.down else (.039*abs(sin(t*10)) if q.moving else .004*sin(t*2.8))
  a[1].rotation.z=.024*sin(t*10) if q.moving else 0.0
  a[2].visible=(q.lamp or q.focus) and not q.down
  a[2].rotation.x=q.pitch; a[2].light_energy=5.4 if q.focus else 3.23
  a[3].position.y=.92 if q.down else 2.07
  a[3].text=("+  " if q.down else "")+q.nick
  a[4][0].rotation.x=sin(t*10)*.55 if q.moving else 0.0
  a[4][1].rotation.x=-a[4][0].rotation.x
 for i in consoles.size():
  var rr=sim.radios[i]
  consoles[i][4].set_shader_parameter("phase",float(rr.target-rr.dial)*.137)
  consoles[i][4].set_shader_parameter("tuned",float(rr.done))
  if rr.done:
   consoles[i][1].light_color=Color("54ffd1")
   consoles[i][2].visible=false
   consoles[i][3].material_override=bright("70ffbf",4.)
 portal.light_color=Color("43ffbb" if sim.cleared==3 else "ffa164")

func ground_shadow(root):
 var a=MeshInstance3D.new()
 a.mesh=PlaneMesh.new()
 a.mesh.size=Vector2(2.8,2.3)
 root.add_child(a)
 a.position.y=.046
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="shader_type spatial; render_mode unshaded,depth_draw_never; void fragment(){ALBEDO=vec3(.0); ALPHA=(1.0-smoothstep(.0,.5,length(UV-.5)))*.8;}"
 a.material_override=m
 return a

func vapor(g,where,dimensions,amount,color):
 var a=MeshInstance3D.new()
 g.add_child(a)
 a.position=where
 a.mesh=QuadMesh.new()
 a.mesh.size=dimensions
 a.extra_cull_margin=2.0
 a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var sm=ShaderMaterial.new()
 sm.shader=preload("res://steam.gdshader")
 sm.set_shader_parameter("vapor",preload("res://art/vapor.jpg"))
 sm.set_shader_parameter("phase",absf(sin(g.global_position.x*14.15+g.global_position.z*49.4)))
 sm.set_shader_parameter("tone",Color(color))
 sm.set_shader_parameter("opacity",amount)
 a.material_override=sm

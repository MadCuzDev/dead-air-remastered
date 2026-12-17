extends Node3D
const Sim=preload("res://sim.gd")
const PORT=27606
const BLANK=[Vector2.ZERO,0.0,0.0,false,false,false,false,0]
var world=preload("res://world.gd").new()
var sound=preload("res://sound.gd").new()
var hud=preload("res://ui.gd").new()
var choice=Sim.LISTENER
var level=Sim.DIFF_DEFAULT
var sim=Sim.new()
var cam=Camera3D.new()
var fx=ShaderMaterial.new()
var mode="title"
var me=1
var hosting=false
var online=false
var nick="DIVER"
var address="127.0.0.1"
const MIN_MOUSE=1
const MAX_MOUSE=400
const DEFAULT_MOUSE=100
var sensitivity=DEFAULT_MOUSE/100.0
var volume=.7
var brightness=1.0
var fps=false
var vsync=true
var upscaling=0
var angle=0.0
var pitch=0.0
var lamp=true
var inputs={}
var last_input={}
var mild=false
var hurt=0.0
var scare=0.0
var notice=""
var notice_time=0.0
var sync_timer=0.0
var connect_timer=0.0
var generation=0
var pos=Vector2.ZERO

func _ready():
 get_tree().auto_accept_quit=false
 var settings=ConfigFile.new()
 if settings.load("user://settings.cfg")==OK:
  mild=settings.get_value("user","reduced",false)
  nick=settings.get_value("user","name",nick)
  address=settings.get_value("user","host",address)
  volume=settings.get_value("user","sound",volume)
  sensitivity=clampi(roundi(settings.get_value("user","mouse",sensitivity)*100),MIN_MOUSE,MAX_MOUSE)/100.0
  brightness=settings.get_value("user","light",brightness)
  fps=settings.get_value("user","fps",false)
  vsync=settings.get_value("user","vsync",true)
  upscaling=clampi(settings.get_value("user","up",upscaling),0,2)
  choice=clampi(settings.get_value("user","monster",choice),0,Sim.NAMES.size()-1)
  level=clampi(settings.get_value("user","difficulty",level),0,Sim.LEVELS.size()-1)
 sim.kind=choice
 sim.level=level
 set_volume()
 set_vsync()
 set_upscaling()
 add_child(sound)
 if DisplayServer.get_name()!="headless":
  add_child(world); add_child(cam)
  cam.near=.04
  world.setup(cam)
  world.weaver.footfall.connect(weaver_step)
  var rect=ColorRect.new()
  add_child(rect)
  rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
  rect.material=fx
  fx.shader=preload("res://screen.gdshader")
  hud.main=self
  add_child(hud)
  hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 multiplayer.connected_to_server.connect(connected)
 multiplayer.connection_failed.connect(func(): leave("Connection failed. Check the host address."))
 multiplayer.server_disconnected.connect(func(): leave("The host has disconnected."))
 multiplayer.peer_disconnected.connect(left)

func set_volume():
 AudioServer.set_bus_volume_db(0,linear_to_db(volume))

func set_vsync():
 if DisplayServer.get_name()=="headless": return
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

func set_upscaling():
 if DisplayServer.get_name()=="headless": return
 var v=get_tree().root
 v.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR if upscaling==0 else Viewport.SCALING_3D_MODE_FSR2
 v.scaling_3d_scale=[1.0,.67,.5][upscaling]

func save():
 var cfg=ConfigFile.new()
 cfg.set_value("user","reduced",mild)
 cfg.set_value("user","name",nick)
 cfg.set_value("user","host",address)
 cfg.set_value("user","sound",volume)
 cfg.set_value("user","mouse",sensitivity)
 cfg.set_value("user","light",brightness)
 cfg.set_value("user","fps",fps)
 cfg.set_value("user","vsync",vsync)
 cfg.set_value("user","up",upscaling)
 cfg.set_value("user","monster",choice)
 cfg.set_value("user","difficulty",level)
 cfg.save("user://settings.cfg")

func cycle_monster():
 if mode!="title" and not (mode=="lobby" and hosting): return
 choice=(choice+1)%Sim.NAMES.size()
 sim.kind=choice
 save()
 if mode=="lobby" and online: lobby_update.rpc(sim.snapshot())
 hud_refresh()

func cycle_difficulty():
 if mode!="title" and not (mode=="lobby" and hosting): return
 level=(level+1)%Sim.LEVELS.size()
 sim.level=level
 save()
 if mode=="lobby" and online: lobby_update.rpc(sim.snapshot())
 hud_refresh()

func page(s):
 if mode in ["settings","options"]: save()
 mode=s
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if s=="play" else Input.MOUSE_MODE_VISIBLE # locking only ever follows an explicit action; focus loss releases (see _notification)
 if hud.is_inside_tree(): hud.refresh()

func start(net):
 save()
 if net:
  var peer=ENetMultiplayerPeer.new()
  if peer.create_server(PORT,3)!=OK:
   notify("Cannot host on UDP 27606. Port already in use?")
   return
  multiplayer.multiplayer_peer=peer
 hosting=true; online=net; me=1
 sim=Sim.new(choice,level); sim.add(me,clean(nick))
 if net:
  page("lobby")
 else: deploy()

func join():
 save()
 var peer=ENetMultiplayerPeer.new()
 if peer.create_client(address.strip_edges(),PORT)!=OK:
  notify("Check the host address.")
  return
 hosting=false; online=true
 multiplayer.multiplayer_peer=peer
 connect_timer=11.0
 page("connecting")

func connected():
 me=multiplayer.get_unique_id()
 register.rpc_id(1,clean(nick))

func clean(txt):
 var valid=""
 for ch in txt.strip_edges().to_upper().left(12):
  if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_- ": valid+=ch
 return valid if valid.strip_edges()!="" else "DIVER"

@rpc("any_peer","call_remote","reliable")
func register(txt:String):
 if not hosting: return
 var id=multiplayer.get_remote_sender_id()
 if id in sim.crew or sim.crew.size()>=4: return
 var name_clean=clean(txt)
 for q in sim.crew.values():
  if q.nick==name_clean: name_clean=name_clean.left(9)+"-"+str(sim.crew.size()+1)
 sim.add(id,name_clean)
 if mode=="lobby":
  lobby_update.rpc(sim.snapshot())
 else:
  launch.rpc_id(id,sim.snapshot(),generation)
  message.rpc("ping",name_clean+"  /  CONNECTED")
 hud_refresh()

func hud_refresh():
 if hud.is_inside_tree(): hud.refresh()

@rpc("authority","call_remote","reliable")
func lobby_update(s):
 sim.read(s)
 page("lobby")

func left(id):
 if hosting and sim.crew.has(id):
  var n=sim.crew[id].nick
  sim.crew.erase(id); inputs.erase(id); last_input.erase(id); sim.pings.erase(id)
  tell_departure.call_deferred(n)
  hud_refresh()

func tell_departure(n):
 if not online or not hosting: return
 if mode=="lobby": lobby_update.rpc(sim.snapshot())
 message.rpc("switch",n+"  /  DISCONNECTED")

func leave(reason=""):
 scare=0.0
 hosting=false; online=false
 if multiplayer.multiplayer_peer:
  multiplayer.multiplayer_peer.close()
  multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
 sim=Sim.new(choice,level); inputs={}; last_input={}; me=1
 if world.is_inside_tree():
  for a in world.consoles: a[0].queue_free()
  world.consoles=[]
  world.footholds.clear_stations()
 page("title")
 notify(reason)

func deploy():
 var prev=sim.crew
 sim=Sim.new(choice,level)
 for id in prev: sim.add(id,prev[id].nick)
 inputs={}; last_input={}
 generation+=1
 if online: launch.rpc(sim.snapshot(),generation)
 begin()

@rpc("authority","call_remote","reliable")
func launch(s,gen):
 generation=gen
 sim.read(s)
 begin()

func begin():
 angle=0.0; pitch=0.0; lamp=true; hurt=0.0; sync_timer=0.0
 scare=0.0
 pos=sim.crew[me].pos
 if world.is_inside_tree(): world.stations(sim)
 page("play")
 if sim.end: page("end")
 else: notify("FIND THE THREE RELAYS   /   HOLD TAB FOR MAP",5)
 sound.play("impact",-12,.78)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func command(dir:Vector2,y:float,x:float,run:bool,lit:bool,focus:bool,use:bool,dial:int):
 var id=multiplayer.get_remote_sender_id()
 if hosting and id in sim.crew and dir.is_finite() and is_finite(y) and is_finite(x):
  inputs[id]=[dir.limit_length(),wrapf(y,-PI,PI),clampf(x,-1.44,1.44),run,lit,focus,use,clampi(dial,-1,1)]
  last_input[id]=sim.time

@rpc("any_peer","call_remote","reliable")
func mark():
 if hosting: sim.ping(multiplayer.get_remote_sender_id())

@rpc("authority","call_local","reliable")
func message(key:String,txt:String,victim:int=0):
 if victim==me and not mild: scare=.83
 var rate=1.39 if key=="scream" and sim.kind==Sim.WEAVER else 1.
 if key=="step": rate=.63
 sound.play(key,-5,rate,false,sim.body_point() if key in ["skitter","step"] else null)
 if key=="scream": hurt=1.0
 if txt!="": notify(txt)

func notify(txt,duration=3.3):
 notice=txt; notice_time=duration

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(payload:PackedByteArray,gen):
 if gen!=generation or mode in ["connecting","lobby","title"] or sim.end: return
 sim.read(bytes_to_var(payload.decompress(16384,FileAccess.COMPRESSION_ZSTD)))

@rpc("authority","call_remote","reliable")
func finish(s,gen):
 if generation==gen:
  sim.read(s)
  page("end")

func _input(ev):
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.keycode==KEY_F11:
   var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
  if ev.keycode==KEY_ESCAPE:
   match mode:
    "play": page("pause")
    "pause": page("play")
    "options","join","host","guide": page("title")
    "help": hud.back_help()
    "connecting","lobby","end": leave()
    "settings": page("pause")
   return
  if mode=="play" and ev.keycode==KEY_F:
   lamp=not lamp; sound.play("switch")
  if mode=="play" and ev.keycode==KEY_Q:
   if hosting: sim.ping(me)
   else: mark.rpc_id(1)
 if mode=="play" and ev is InputEventMouseMotion:
  # Use unscaled motion so resizing the viewport does not change turn speed.
  var look=ev.relative*(.0023*sensitivity)
  angle=wrapf(angle-look.x,-PI,PI)
  pitch=clampf(pitch-look.y,-1.43,1.43)
 if mode=="play" and ev is InputEventMouseButton and ev.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
  # A click inside the window locks the cursor for aiming; losing focus releases it.
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func control():
 if mode!="play" or scare>0: return BLANK
 var lr=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
 var ud=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
 return [Vector2(lr,ud).normalized(),angle,pitch,Input.is_key_pressed(KEY_SHIFT),lamp,Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),Input.is_physical_key_pressed(KEY_E),lr]

func _physics_process(dt):
 if not mode in ["play","settings","pause"] or not me in sim.crew: return
 if mode!="play" and not online: return
 var u=control()
 sync_timer-=dt
 if hosting:
  inputs[me]=u
  for id in last_input:
   if sim.time-last_input[id]>.44: inputs[id]=BLANK
  sim.tick(dt,inputs)
  for ev in sim.events:
   var victim=ev[2] if ev.size()>2 else 0
   if online: message.rpc(ev[0],ev[1],victim)
   else: message(ev[0],ev[1],victim)
  sim.events.clear()
  if sim.end:
   if online: finish.rpc(sim.snapshot(),generation)
   page("end")
  elif online and sync_timer<=0:
   snapshot.rpc(var_to_bytes(sim.snapshot()).compress(FileAccess.COMPRESSION_ZSTD),generation)
   sync_timer=.05
 elif sync_timer<=0:
  command.rpc_id(1,u[0],u[1],u[2],u[3],u[4],u[5],u[6],u[7])
  sync_timer=.033
 var p=sim.crew[me]
 if hosting or p.down or pos.distance_to(p.pos)>1.5: pos=p.pos
 else:
  if not u[6] and mode=="play":
   pos=Sim.walk(pos,u[0].rotated(-angle)*dt*(5.6 if p.run else (2.0 if p.focus else 3.25)))
  pos=pos.lerp(p.pos,minf(1,dt*7))

func weaver_step(index, point, normal, travel):
 if mode!="play" and not (online and mode in ["pause","settings"]): return
 if scare>0 or cam.global_position.distance_squared_to(point)>=23.*23.: return
 sound.weaver_step(index,point,normal,travel,sim.rush>0)

func _process(dt):
 scare=maxf(0,scare-dt)
 if mode=="connecting":
  connect_timer-=dt
  if connect_timer<0: leave("No reply. Check the IP and UDP port 27606.")
 notice_time-=dt; hurt=maxf(0,hurt-dt*.63)
 var menu=not mode in ["play","pause","end","settings"]
 var p=sim.crew.get(me) if not menu else null
 sound.update(dt,sim,p)
 if not world.is_inside_tree(): return
 var t=Time.get_ticks_msec()*.001
 var stress=0.0
 if menu:
  cam.position=Vector3(4.74,1.14+sin(t*.44)*.038,11.25)
  cam.rotation=Vector3(.03,-1.27+sin(t*.23)*.018,-.017)
  cam.fov=51
  if sim.kind==Sim.WEAVER:
   cam.position.y=.86+.027*sin(t*.6)
   cam.fov=46
 elif p:
  var dist=sim.beast.distance_to(p.pos)
  if sim.awake: stress=clampf(1.0-dist/9.0,0,1)*.49
  stress=maxf(stress,hurt if not p.down else .79)
  if mild: stress*=.18
  var speed=13 if p.run else 9
  var bob=sin(t*speed)*.034 if p.moving else sin(t*1.9)*.009
  if mild: bob=0.0
  var h=.47 if p.down else 1.63
  cam.position=world.v(pos,h+bob)
  cam.rotation=Vector3(pitch+stress*sin(t*33)*.012,angle,-.21 if p.down else bob*.16)
  cam.fov=lerpf(cam.fov,79 if p.run else 71,minf(1,dt*6))
 if scare>0 and p:
  var a=sim.yaw
  var length=.65+pow(scare/.83,6)*.65
  cam.position=world.v(sim.beast+Vector2.DOWN.rotated(-a)*length,2.29)
  cam.rotation=Vector3(-.075+.039*sin(80*t),a,.1*sin(47*t))
  if sim.kind==Sim.WEAVER:
   cam.position=world.v(sim.beast+Vector2.DOWN.rotated(-a)*(length+.52),.95)
   cam.rotation.x=-.11+.038*sin(t*58)
  stress=.92
  cam.fov=69
 hud.visible=scare<=0
 world.mild=mild
 fx.set_shader_parameter("stress",stress)
 fx.set_shader_parameter("brightness",brightness*(.72 if scare>0 else 1.0))
 fx.set_shader_parameter("menu",1.0 if menu else 0.0)
 world.update(sim,me,cam,dt,menu)
 if scare>0 and p:
  world.monster.position=world.v(sim.beast)
  world.monster.rotation.y=sim.yaw
  world.rig.hide()
  world.torch.hide()
  world.seeker.light_color=Color("ff7652")
  world.seeker.light_energy=.18
 else:
  world.seeker.light_color=Color("95cdd4")
  world.seeker.light_energy=.28
 hud.queue_redraw()

func _exit_tree():
 if not world.is_inside_tree() and world.get_parent()==null:
  world.free()
  hud.free()
  cam.free()

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST: shutdown()
 elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  # Never keep the player's cursor captured after the window stops being the foreground app.
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func shutdown():
 if not is_inside_tree() or is_queued_for_deletion(): return
 if mode in ["settings","options"]: save()
 set_process(false)
 set_physics_process(false)
 if online: multiplayer.multiplayer_peer.close()
 for player in sound.get_children(): player.stop()
 await get_tree().create_timer(.15).timeout
 get_tree().quit()

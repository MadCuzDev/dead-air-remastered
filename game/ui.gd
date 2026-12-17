extends Control
const Sim=preload("res://sim.gd")
const MONO=preload("res://fonts/DMMono_400Regular.ttf")
const BOLD=preload("res://fonts/BarlowCondensed_700Bold.ttf")
const TITLE=preload("res://fonts/BebasNeue_400Regular.ttf")
const W=Color("ece9d9")
const DIM=Color("a3b6b5")
const OR=Color("ff753d")
const GREEN=Color("72fada")
const BLACK=Color("080f13")
var main
var buttons=[]
var mouse_slider:HSlider
var dragging_mouse=false
var offset=Vector2.ZERO
var clock=0.0
var help_from="title"
var settings_tab="graphics"

func txt(x,y,s,px=16,col=W,f=MONO,align=0):
 var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 draw_string(f,Vector2(x-w*align,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func block(x,y,w,h,color):
 draw_rect(Rect2(x,y,w,h),color)

func line(x,y,x2,y2,col,width=1.0):
 draw_line(Vector2(x,y),Vector2(x2,y2),col,width,true)

func center(y,s,px=16,col=W,f=MONO):
 txt(size.x*.5,y,s,px,col,f,.5)

func scope(x,y):
 for j in range(23):
  var a=1.7+pow(abs(sin(j*.58)),4)*14*(.74+sin(clock*4-j)*.26)
  block(x+j*3,y-a,2,2*a,OR)

func field(y,value,callback):
 var e=LineEdit.new()
 add_child(e)
 e.text=value
 e.max_length=12 if y==300 else 90
 e.position=offset+Vector2(90,y)
 e.size=Vector2(382,46)
 e.add_theme_font_override("font",MONO)
 e.add_theme_font_size_override("font_size",19)
 var bg=StyleBoxFlat.new()
 bg.bg_color=Color("182529")
 bg.content_margin_left=12
 bg.border_color=OR; bg.border_width_left=2
 e.add_theme_stylebox_override("normal",bg)
 e.add_theme_stylebox_override("focus",bg)
 e.text_changed.connect(callback)

func btn(y,label,cb,primary=false,x=90,w=382):
 var b=Button.new()
 b.flat=true
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 add_child(b)
 b.position=offset+Vector2(x,y); b.size=Vector2(w,48)
 b.pressed.connect(func(): main.sound.play("switch",-9); cb.call())
 buttons.append([b,label,primary])

func sensitivity_control():
 var slider=HSlider.new()
 mouse_slider=slider
 slider.name="MouseSensitivity"
 slider.min_value=main.MIN_MOUSE
 slider.max_value=main.MAX_MOUSE
 slider.step=1
 slider.value=roundi(main.sensitivity*100)
 slider.position=offset+Vector2(533,178)
 slider.size=Vector2(256,48)
 slider.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 slider.focus_mode=Control.FOCUS_CLICK
 slider.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 for key in ["slider","grabber_area","grabber_area_highlight"]:
  var bar=StyleBoxFlat.new()
  bar.bg_color=Color("375054") if key=="slider" else OR
  bar.content_margin_top=3
  bar.content_margin_bottom=3
  slider.add_theme_stylebox_override(key,bar)
 for key in ["grabber","grabber_highlight"]:
  var thumb=Image.create(12,24,false,Image.FORMAT_RGBA8)
  thumb.fill(W if key=="grabber" else GREEN)
  slider.add_theme_icon_override(key,ImageTexture.create_from_image(thumb))
 add_child(slider)
 slider.drag_started.connect(func(): dragging_mouse=true)
 slider.value_changed.connect(func(value):
  main.sensitivity=value/100.0
  queue_redraw()
  if not dragging_mouse: main.save()
 )
 slider.drag_ended.connect(func(_changed):
  dragging_mouse=false
  main.save()
 )
 btn(234,"RESET",func(): slider.value=main.DEFAULT_MOUSE,false,760,90)
 btn(178,"−",func(): slider.value-=1,false,470,52)
 btn(178,"+",func(): slider.value+=1,false,797,52)

func back():
 main.save()
 main.page("pause" if main.mode=="settings" else "title")

func monster_button(y,x=90,w=382):
 btn(y,"MONSTER     /     "+Sim.NAMES[main.sim.kind],main.cycle_monster,false,x,w)

func difficulty_button(y,x=90,w=382):
 btn(y,"DIFFICULTY  /     "+Sim.LEVELS[main.sim.level],main.cycle_difficulty,false,x,w)

func help_button():
 btn(62,"HELP",func():
  help_from=main.mode
  main.page("help")
 ,false,1090,100)

func back_help():
 main.page(help_from)

func refresh():
 for a in get_children():
  a.hide()
  a.queue_free()
 buttons=[]
 dragging_mouse=false
 mouse_slider=null
 offset=Vector2((size.x-1280)*.5,(size.y-720)*.5)
 match main.mode:
  "title":
   difficulty_button(288)
   monster_button(345)
   btn(410,"SOLO SHIFT",func(): main.start(false),true)
   btn(467,"HOST CO-OP",func(): main.page("host"))
   btn(524,"JOIN CREW",func(): main.page("join"))
   btn(581,"FIELD MANUAL",func(): main.page("guide"),false,90,180)
   btn(581,"SETTINGS",func(): main.page("options"),false,280,180)
   btn(581,"QUIT",main.shutdown,false,470,180)
   help_button()
  "host","join":
   field(300,main.nick,func(s): main.nick=s)
   if main.mode=="join": field(395,main.address,func(s): main.address=s)
   btn(480,"OPEN LOBBY" if main.mode=="host" else "CONNECT",func():
    if main.mode=="host": main.start(true)
    else: main.join()
   ,true)
   btn(538,"BACK",back)
  "connecting": btn(500,"CANCEL",func(): main.leave())
  "lobby":
   if main.hosting:
    difficulty_button(292,700,380)
    monster_button(349,700,380)
    btn(504,"START SHIFT",main.deploy,true)
   btn(564,"DISCONNECT",func(): main.leave())
   help_button()
  "guide": btn(584,"BACK",back)
  "help": btn(62,"BACK",back_help,false,1090,100)
  "options","settings":
   btn(205,"GRAPHICS",func(): settings_tab="graphics"; refresh(),settings_tab=="graphics",90,200)
   btn(262,"AUDIO",func(): settings_tab="audio"; refresh(),settings_tab=="audio",90,200)
   btn(319,"CONTROLS",func(): settings_tab="controls"; refresh(),settings_tab=="controls",90,200)
   match settings_tab:
    "controls": sensitivity_control()
    "audio":
     btn(140,"−",adjust.bind(0,-1),false,730,62)
     btn(140,"+",adjust.bind(0,1),false,802,62)
    "graphics":
     btn(140,"−",adjust.bind(1,-1),false,730,62)
     btn(140,"+",adjust.bind(1,1),false,802,62)
     btn(205,"REDUCED FX    /    "+("ON" if main.mild else "OFF"),toggle_fx,false,470,382)
     btn(262,"FPS OVERLAY    /    "+("ON" if main.fps else "OFF"),toggle_fps,false,470,382)
     btn(319,"VSYNC    /    "+("ON" if main.vsync else "OFF"),toggle_vsync,false,470,382)
     btn(376,"UPSCALING    /    "+["OFF","QUALITY","PERFORMANCE"][main.upscaling],cycle_upscale,false,470,382)
     btn(433,"TOGGLE FULLSCREEN",fullscreen,false,470,382)
   btn(577,"BACK",back,true)
  "pause":
   btn(296,"RESUME",func(): main.page("play"),true)
   btn(354,"SETTINGS",func(): main.page("settings"))
   btn(412,"LEAVE SHIFT",func(): main.leave())
   help_button()
  "end":
   if main.hosting: btn(397,"NEW SHIFT",main.deploy,true)
   btn(456,"MAIN MENU",func(): main.leave())

func toggle_fx():
 main.mild=not main.mild
 main.save()
 refresh()

func toggle_fps():
 main.fps=not main.fps
 main.save()
 refresh()

func toggle_vsync():
 main.vsync=not main.vsync
 main.set_vsync()
 main.save()
 refresh()

func cycle_upscale():
 main.upscaling=(main.upscaling+1)%3
 main.set_upscaling()
 main.save()
 refresh()

func fullscreen():
 var fs=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)

func adjust(i,d):
 match i:
  0:
   main.volume=clampf(main.volume+.1*d,0,1)
   main.set_volume()
  1: main.brightness=clampf(main.brightness+.1*d,.5,2)
 main.save()

func _ready():
 resized.connect(refresh)
 refresh()

func _draw():
 clock=Time.get_ticks_msec()*.001
 if main.mode=="play":
  playing()
  return
 if main.mode in ["pause","end","settings","guide","help"]:
  block(0,0,size.x,size.y,Color("071114d9"))
 draw_set_transform(offset)
 scope(92,86)
 txt(177,91,"NORTH ATLANTIC   /   STATION 06",14,DIM)
 match main.mode:
  "title":
   txt(86,238,"DEAD AIR",165,W,TITLE)
   txt(93,263,"S U R V I V A L    /    1 – 4   P L A Y E R S",13,OR)
   var spider=main.sim.kind==Sim.WEAVER
   block(651,581,533,79,Color("050d11da"))
   block(651,581,3,79,OR)
   txt(672,611,"THE "+Sim.NAMES[main.sim.kind],25,W,BOLD)
   txt(1163,608,"02 / 02" if spider else "01 / 02",14,OR,MONO,1)
   txt(672,641,"Climbs walls. Watch the ceiling for a drop." if spider else "Tracks sound. Sprinting gives you away.",15,DIM)
  "host","join":
   txt(88,223,"HOST CO-OP" if main.mode=="host" else "JOIN CREW",84,W,TITLE)
   txt(90,285,"CALL SIGN",15,OR)
   if main.mode=="join": txt(90,380,"HOST IP OR HOSTNAME",15,OR)
   else:
    txt(90,395,"Share your LAN or VPN address with your crew.",15)
    txt(90,421,"The station listens on UDP 27606.",15,DIM)
  "lobby":
   txt(88,204,"CREW LOBBY",82,W,TITLE)
   txt(90,245,"OPERATORS   %d / 4"%main.sim.crew.size(),16,OR)
   var n=0
   for id in main.sim.crew:
    var p=main.sim.crew[id]
    txt(90,286+n*35,"%02d   %s"%[n+1,p.nick]+("    / HOST" if id==1 else ""),20,Color(Sim.COLORS[p.slot]))
    n+=1
   if not main.hosting: txt(90,417,"MONSTER   /   "+Sim.NAMES[main.sim.kind]+"    DIFFICULTY   /   "+Sim.LEVELS[main.sim.level],19,OR)
   var ips=[]
   if main.hosting:
    for ip in IP.get_local_addresses():
     if ip.count(".")==3 and not ip.begins_with("127."): ips.append(ip)
   txt(90,456,"UDP 27606    "+("   ".join(ips).left(55) if ips else "DIRECT CONNECT") if main.hosting else "Waiting for the host to start the shift.",15,DIM)
  "connecting":
   txt(89,230,"DIALING...",82,W,TITLE)
   txt(90,308,main.address.left(36),18,OR)
  "guide":
   txt(89,210,"FIELD MANUAL",81,W,TITLE)
   var lines=[
    ["01   RESTORE","Hold Tab to locate A, B and C. Approach the amber consoles."],
    ["02   TUNE","Face a screen and hold E. Use A / D to match the frequencies."],
    ["03   SURVIVE","Keep holding E to lock. Tuning and sprinting draw the monster."],
    ["04   DEFEND","Aim and hold right mouse to freeze it. Release to recharge."],
    ["05   RESCUE","Hold E beside a fallen teammate. Solo has one emergency recall."],
    ["06   EXTRACT","With all relays online, bring the whole crew back to the lift."]]
   for i in lines.size():
    txt(90,268+i*42,lines[i][0],18,OR)
    txt(306,268+i*42,lines[i][1],18,W)
   txt(90,552,"WASD   Move     SHIFT   Run     F   Light     Q   Ping     ESC   Menu     F11   Fullscreen",16,DIM)
  "help":
   txt(89,196,"HELP",78,W,TITLE)
   txt(90,240,"DIFFICULTY SCALES THE HUNT   /    MEDIUM IS THE SHIPPED DEFAULT",16,OR)
   var cols=[330,470,600,740]
   for j in 4:
    txt(cols[j],286,Sim.LEVELS[j],15,GREEN if j==main.sim.level else DIM)
   var labels=["WAKE DELAY","HUNT / WANDER SPEED","SIGHT LIT / DARK","REGROUP AFTER A GRAB","REVIVE SHIELD","SOLO EMERGENCY RECALL","WEAVER LEAP REACH","WEAVER LEAP SPEED","WEAVER LEAP WIND-UP"]
   for i in labels.size():
    txt(90,316+i*29,labels[i],15,W)
    for j in 4:
     var d=Sim.DIFF[j]
     var s="?"
     match i:
      0: s="%d S"%int(d[0])
      1: s="x%.2f / x%.2f"%[d[1],d[2]]
      2: s="%d / %d M"%[d[3],d[4]]
      3: s="%.1f S"%d[5]
      4: s="%.1f S"%d[6]
      5: s="YES" if Sim.SOLO_RECALL[j] else "NONE"
      6: s="%.1f M"%(5.76*d[7])
      7: s="x%.2f"%d[9]
      8: s="%.2f S"%(.83*d[8])
     txt(cols[j]+140,316+i*29,s,15,OR if j==main.sim.level else W,MONO,1)
   txt(930,286,"THE LISTENER",19,W,BOLD)
   for i in 4:
    txt(930,314+i*22,["Tracks sound. Sprinting,","tuning and pings pull it","closer. Difficulty sets its","wake delay, speed, sight."][i],14,DIM)
   txt(930,432,"THE WEAVER",19,W,BOLD)
   for i in 5:
    txt(930,460+i*22,["Climbs walls, drops from","ceilings, crouches before","it leaps. Harder levels leap","farther and from farther","out, with a shorter wind-up."][i],14,DIM)
   txt(90,586,"Solo shifts keep one emergency recall, never on Nightmare.",15,DIM)
   txt(90,612,"TUNE RELAYS A, B AND C, THEN BRING THE CREW BACK TO THE LIFT.",16,W)
   txt(90,640,"RMB   PIN      TAB   MAP      Q   PING      F   LAMP      ESC   BACK",15,DIM)
  "settings","options":
   txt(88,200,"SETTINGS",83,W,TITLE)
   match settings_tab:
    "audio":
     txt(470,172,"MASTER AUDIO",16,DIM)
     txt(700,172,"%d%%"%roundi(100*main.volume),16,W,MONO,1)
    "graphics":
     txt(470,172,"BRIGHTNESS",16,DIM)
     txt(700,172,"%d%%"%roundi(100*main.brightness),16,W,MONO,1)
    "controls":
     txt(470,153,"MOUSE SENSITIVITY",16,W)
     txt(700,154,"%d%%"%roundi(100*main.sensitivity),21,OR,MONO,1)
  "pause":
   txt(87,210,"ON AIR" if main.online else "PAUSED",100,W,TITLE)
   txt(90,255,"Your crew is still live." if main.online else "Simulation paused.",17,OR)
   txt(90,512,"WASD   MOVE      SHIFT   SPRINT      F   LIGHT      Q   PING",16,W)
   txt(90,546,"TAB   MAP      HOLD E   TUNE / REVIVE      HOLD RMB   PIN",16,W)
  "end":
   txt(87,222,"EXTRACTED" if main.sim.end==1 else "SIGNAL LOST",98,W,TITLE)
   txt(90,280,"DIFFICULTY   %s      RELAYS   %d / 3      SHIFT   %02d:%02d"%[Sim.LEVELS[main.sim.level],main.sim.cleared,int(main.sim.time/60),int(main.sim.time)%60],17,OR)
   txt(90,339,("Every operator made it out." if main.sim.end==1 else "No one answered the last call.") if main.hosting else "Waiting for the host to restart.",18,W)
 for a in buttons:
  var b=a[0]
  var pos=b.position-offset
  var hot=b.is_hovered()
  var fill=(W if hot else OR) if a[2] else (Color("273538") if hot else Color("111d20ef"))
  var fg=BLACK if a[2] else (OR if hot else W)
  block(pos.x,pos.y,b.size.x,b.size.y,fill)
  if hot and not a[2]: block(pos.x,pos.y,3,48,OR)
  txt(pos.x+19,pos.y+32,a[1],23,fg,BOLD)
  if b.size.x>300:
   var x=pos.x+b.size.x-26
   line(x-6,pos.y+17,x+1,pos.y+24,fg,2)
   line(x+1,pos.y+24,x-6,pos.y+31,fg,2)
 if main.notice_time>0 and main.notice!="" and main.mode in ["title","join","host"]:
  txt(90,632,main.notice,16,OR)
 else: txt(90,658,"D A   /   1 . 4                        F11   FULLSCREEN",12,DIM)

func playing():
 var sim=main.sim
 var p=sim.crew.get(main.me)
 if not p: return
 var w=size.x; var h=size.y; var x=w*.5; var y=h*.5
 var map=Input.is_key_pressed(KEY_TAB)
 var active=p.action
 var t=sim.time
 block(31,29,257,73,Color("081014bb"))
 block(31,29,3,73,OR if sim.cleared<3 else GREEN)
 txt(51,57,"RETUNE RELAYS" if sim.cleared<3 else "REGROUP AT LIFT",23,W,BOLD)
 for j in 3:
  var r=sim.radios[j]
  txt(52+j*54,84,"ABC"[j],15,GREEN if r.done else DIM)
  block(67+j*54,75,21,6,GREEN if r.done else Color("536566"))
 txt(210,84,"%02d:%02d"%[int(t/60),int(t)%60],14,DIM)
 var i=0
 for id in sim.crew:
  var q=sim.crew[id]
  var status="DOWN" if q.down else ("TUNING" if q.action>=0 else ("YOU" if id==main.me else "LIVE"))
  var col=Color(Sim.COLORS[q.slot])
  txt(w-41,51+i*26,q.nick+"  /  "+status,15,OR if q.down else col,MONO,1)
  i+=1
 if main.fps: txt(w-41,51+i*26+22,"%d FPS"%roundi(Engine.get_frames_per_second()),15,GREEN,MONO,1)
 for id in sim.pings:
  if id in sim.crew: marker(sim.pings[id][0],sim.crew[id].nick,Color(Sim.COLORS[sim.crew[id].slot]))
 for id in sim.crew:
  if sim.crew[id].down and id!=main.me: marker(sim.crew[id].pos,"REVIVE",OR)
 if sim.cleared==3: marker(Sim.START,"LIFT",GREEN)
 if map:
  show_map(sim,p)
  return
 if p.down:
  center(y-18,"OFF AIR",74,W,TITLE)
  center(y+27,"Q   /   CALL FOR HELP",17,OR)
  meter(x-108,y+50,216,p.save,GREEN)
  return
 draw_circle(Vector2(x,y),3.4,Color("081310c0"))
 draw_circle(Vector2(x,y),2.0,W)
 if p.focus: draw_arc(Vector2(x,y),25,0,TAU*p.power,48,GREEN,2,true)
 var hint=""
 var rId=sim.rescue(p)
 var idx=sim.nearby(p)
 if active>=0:
  tune(sim.radios[active],x,y,active)
 elif rId:
  hint="HOLD  E    /    REVIVE "+sim.crew[rId].nick
  meter(x-108,y+111,216,sim.crew[rId].save,GREEN)
 elif idx>=0:
  var operator=sim.radios[idx].operator
  hint="HOLD  E    /    TUNE RELAY "+"ABC"[idx] if not operator or operator==main.me else "RELAY IN USE"
 elif not sim.pinned and sim.surface in [Sim.AMBUSH,Sim.DROP] and sim.beast.distance_to(p.pos)<6 and Sim.sight(sim.beast,p.pos):
  hint="ABOVE YOU    /    MOVE OR PIN"
 elif p.hot: hint="LAMP OVERHEATED"
 elif sim.pinned and sim.awake: hint=Sim.NAMES[sim.kind]+" PINNED"
 elif sim.crouch>0 and sim.beast.distance_to(p.pos)<10 and Sim.sight(sim.beast,p.pos): hint="WEAVER   /   SIDESTEP OR PIN"
 elif sim.hunted==main.me and sim.surface==Sim.CEILING: hint="LOOK UP    /    RMB TO PIN"
 elif sim.hunted==main.me: hint="HOLD  RMB    /    PIN THE "+Sim.NAMES[sim.kind]
 elif sim.cleared==3 and p.pos.distance_to(Sim.START)<2.65: hint="WAITING FOR CREW"
 if hint!="":
  var overhead=sim.surface in [Sim.AMBUSH,Sim.DROP] and not sim.pinned
  var hint_y=h-125 if overhead else y+59
  block(x-206,hint_y,412,40,Color("081014dc"))
  center(hint_y+26,hint,17,GREEN if sim.pinned else (OR if overhead else W))
 if main.notice_time>0 and main.notice!="":
  var width=main.notice.length()*9.8+38
  block(x-width*.5,40,width,38,Color("091315dd"))
  center(65,main.notice,16,OR)
 txt(40,h-80,"SPRINT",14,DIM)
 meter(111,h-89,144,p.energy,W)
 txt(40,h-54,"FOCUS",14,DIM)
 meter(111,h-63,144,p.power,OR if p.hot else GREEN)
 txt(40,h-25,"TAB  MAP    Q  PING    F  LIGHT    RMB  FOCUS",13,W)
 if sim.extra: txt(w-40,h-30,"+  1 RECALL",14,GREEN,MONO,1)

func marker(pt,s,col):
 var global=Vector3(pt.x,1.2,pt.y)
 if main.cam.is_position_behind(global): return
 var xy=main.cam.unproject_position(global)
 var d=roundi(main.cam.position.distance_to(global))
 if d<2: return
 txt(xy.x,xy.y,"◇ "+s+"  "+str(d)+"m",16,col,MONO,.5)

func meter(x,y,w,f,col):
 block(x,y,w,6,Color("3c4b4b"))
 block(x,y,w*clampf(f,0,1),6,col)

func tune(r,x,y,i):
 block(x-266,y+44,532,196,Color("071013f5"))
 block(x-266,y+44,532,3,OR)
 txt(x-239,y+82,"RELAY "+"ABC"[i]+"   /   MATCH CARRIER",17,DIM)
 txt(x+235,y+82,"%.1f MHz"%(88+r.target*.1),19,OR,MONO,1)
 for j in 41:
  var h=18 if j%5==0 else 8
  block(x-220+j*11,y+130-h,2,h,Color("829493"))
 block(x-220+r.target*11-14,y+101,30,33,Color("ff783866"))
 block(x-220+r.dial*11-1,y+96,5,44,GREEN)
 center(y+166,"A   ◀     %.1f MHz     ▶   D"%(88+r.dial*.1),21,W)
 meter(x-225,y+182,450,r.progress,GREEN)
 center(y+218,"HOLD E TO LOCK   /   RELEASE TO CANCEL",15,GREEN)

func show_map(sim,p):
 var x=size.x*.5; var y=size.y*.5
 block(0,0,size.x,size.y,Color("030b0dd8"))
 center(y-294,"STATION 06    /    TRANSMISSION DECK",21,W,BOLD)
 var origin=Vector2(x-224,y-224)
 for z in 17:
  for j in 17:
   if Sim.MAP[z][j]==".":
    block(origin.x+j*28-14,origin.y+z*28-14,28,28,Color("344a50"))
 for i in 3:
  var r=sim.radios[i]
  var a=origin+Sim.cell(r.pos)*28
  draw_circle(a,12,GREEN if r.done else OR)
  txt(a.x,a.y+6,"ABC"[i],18,BLACK,BOLD,.5)
 txt(x,y+206,"LIFT",13,GREEN,MONO,.5)
 for id in sim.pings:
  var a=origin+sim.pings[id][0]*28/Sim.CELL
  draw_arc(a,11,0,TAU,24,OR,2)
 for id in sim.crew:
  var q=sim.crew[id]
  var a=origin+q.pos*28/Sim.CELL
  var color=Color(Sim.COLORS[q.slot])
  draw_circle(a,5,color)
  if q.down: txt(a.x,a.y-9,"+",21,OR,BOLD,.5)
  else:
   var tip=a+Vector2.UP.rotated(-q.angle)*13
   line(a.x,a.y,tip.x,tip.y,color,3)
 center(y+267,"AMBER   /   RETUNE       MINT   /   ONLINE",15,DIM)
 center(y+300,"The hunt continues while you read the map.",14,OR)

extends Node
var bank={}
var ambience
var static_loop
var beat=0.0
var foot=0.0
var thud=0.0
var whisper=14.0
var silent=DisplayServer.get_name()=="headless"
func _ready():
 if silent: return
 for key in ["drone","static","scream","step","switch","lock","impact","pulse","whisper","ping"]:
  bank[key]=load("res://audio/"+key+".wav")
 # Short paired clicks accelerate before the Weaver rushes.
 var click=AudioStreamWAV.new()
 click.format=AudioStreamWAV.FORMAT_16_BITS
 click.mix_rate=22050
 var data=PackedByteArray()
 data.resize(2*16000)
 var rng=RandomNumberGenerator.new()
 rng.seed=61
 for start in [0,960,4100,4950,7400,8240,10200,10900,12400,13000,14100]:
  for j in 600:
   var tone=sin(j*.84+sin(j*.23)*2.)+rng.randf_range(-1.,1.)
   data.encode_s16((start+j)*2,int(tone*14800*exp(-j*.008)))
 click.data=data
 bank["skitter"]=click
 ambience=play("drone",-10,1,true)
 static_loop=play("static",-70,1,true)
func play(key,vol=-5.0,pitch=1.0,loop=false,pos=null):
 if silent: return
 var player=AudioStreamPlayer.new() if pos==null else AudioStreamPlayer3D.new()
 add_child(player)
 player.stream=bank[key]
 if loop:
  player.stream.loop_end=roundi(player.stream.get_length()*player.stream.mix_rate)
  player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 else: player.finished.connect(player.queue_free)
 player.volume_db=vol; player.pitch_scale=pitch
 if pos!=null:
  player.global_position=Vector3(pos.x,1,pos.y)
  player.unit_size=5.0; player.max_distance=29
 player.play()
 return player
func update(dt,sim,p):
 if silent: return
 static_loop.volume_db=-70
 if not p or sim.end: return
 foot-=dt; beat-=dt; thud-=dt; whisper-=dt
 if p.moving and foot<=0:
  play("step",-10 if p.run else -16,randf_range(.86,1.13))
  foot=.275 if p.run else .449
 if whisper<0:
  play("whisper",-13,randf_range(.65,1.1),false,p.pos+Vector2.RIGHT.rotated(randf()*TAU)*3)
  whisper=randf_range(17,38)
 var dist=p.pos.distance_to(sim.beast)
 if sim.awake and dist<23:
  static_loop.volume_db=-10-dist*1.43
  if beat<=0 and dist<16:
   play("pulse",-4-dist*.77,1.1)
   beat=.45+dist*.045
  if thud<=0 and not sim.pinned and sim.rest<=0:
   if sim.kind==sim.WEAVER:
    if sim.crouch<=0 and sim.surface!=sim.AMBUSH and sim.surface!=sim.DROP:
     play("step",-4 if sim.surface!=sim.FLOOR else -6,randf_range(1.67,2.08),false,sim.body_point())
    thud=.075 if sim.rush>0 else (.155 if sim.hunted else .23)
   else:
    play("step",-1,randf_range(.48,.58),false,sim.beast)
    thud=.39 if sim.hunted else .57
 if p.action>=0:
  static_loop.volume_db=-29 if sim.radios[p.action].progress>0 else -17

extends Node
var bank={}
var ambience
var static_loop
var beat=0.0
var foot=0.0
var thud=0.0
var whisper=14.0
var silent=DisplayServer.get_name()=="headless"
# A private generator keeps cosmetic variations out of the host's AI RNG.
var tap_rng=RandomNumberGenerator.new()
var taps=[]
var voices=[]
var next_voice=[]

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
 tap_rng.seed=51629
 for i in 8:
  taps.append(make_tap(i))
  voices.append([])
  next_voice.append(0)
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
  player.global_position=pos if pos is Vector3 else Vector3(pos.x,1,pos.y)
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
  if sim.kind==sim.LISTENER and thud<=0 and not sim.pinned and sim.rest<=0:
   play("step",-1,randf_range(.48,.58),false,sim.beast)
   thud=.39 if sim.hunted else .57
 if p.action>=0:
  static_loop.volume_db=-29 if sim.radios[p.action].progress>0 else -17

# Make one short, mono claw strike per leg. The gait plants four feet
# together, so spread their onsets inside the samples, even at low FPS.
func make_tap(index):
 var tap=AudioStreamWAV.new()
 tap.format=AudioStreamWAV.FORMAT_16_BITS
 tap.mix_rate=24000
 var pair=index%4
 var delay=[0,399,991,1890,69,644,1420,1680][index]
 var data=PackedByteArray()
 data.resize((delay+3600)*2)
 var tone=[1.07,.77,1.28,.91][pair]*tap_rng.randf_range(.96,1.04)
 var split=tap_rng.randf_range(.006,.014)
 var body=[.78,1.,.36,.57][pair]
 var bite=[.93,.52,.74,1.][pair]
 var noise=0.
 var slow=0.
 for j in 3600:
  var t=float(j)/tap.mix_rate
  var white=tap_rng.randf_range(-1.,1.)
  noise+=.31*(white-noise)
  var grit=white-noise
  slow+=.064*(noise-slow)
  # A hard point, a lighter second claw, then a short rasp and shell knock.
  var hit=exp(-t*515.)+.32*exp(-absf(t-split)*860.)
  var rasp=(noise-slow+grit*.034)*exp(-t*53.)*(.47+.29*sin(920.*tone*t))
  var phase=TAU*t*tone
  var shell=sin(phase*1070.)*.32*exp(-t*230.)+sin(phase*3000.)*.26*exp(-t*318.)
  var knock=sin(phase*227.+2.1*(1.-exp(-t*340.)))*body*.47*exp(-t*86.)
  var ring=(sin(phase*498.)+.44*sin(phase*1473.))*.073*exp(-t*30.)
  var sample=((grit*.74+noise)*hit+shell)*bite+rasp+knock+ring
  data.encode_s16((j+delay)*2,int(30000.*tanh(sample*1.54)))
 tap.data=data
 return tap

func weaver_step(index,point,normal,travel,rushing):
 if silent: return
 # Keep tails at the original contact when the foot moves on. Three
 # reusable voices per foot cover overlapping strikes during a rush.
 var pool=voices[index]
 var slot=next_voice[index]
 if slot==pool.size():
  var voice=AudioStreamPlayer3D.new()
  voice.stream=taps[index]
  voice.unit_size=4.5
  voice.max_distance=23.
  voice.max_db=-8.
  voice.attenuation_filter_cutoff_hz=7400.
  voice.attenuation_filter_db=-14.
  voice.panning_strength=1.65
  add_child(voice)
  pool.append(voice)
 next_voice[index]=(slot+1)%3
 var player=pool[slot]
 player.global_position=point
 var pitch=.88 if normal.y>.65 else (1.26 if normal.y<-.65 else 1.08)
 player.pitch_scale=pitch*tap_rng.randf_range(.91,1.09)*(1.14 if rushing else 1.)
 var weight=clampf(travel/.78,.0,1.)
 player.volume_db=-14.+weight*5.+tap_rng.randf_range(-3.,2.)-(3. if rushing else 0.)
 player.play()

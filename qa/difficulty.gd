extends SceneTree
const Sim=preload("res://sim.gd")

func _init():
 # Defaults to medium, matching the pre-difficulty tuning.
 var m=Sim.new()
 assert(m.level==Sim.MEDIUM)
 assert(Sim.stats(m.level)[1]==1.0 and Sim.stats(m.level)[0]==50.)
 # Medium reproduces the shipped 1.3 tuning in every column.
 assert(Sim.stats(Sim.MEDIUM)[2]==1.0 and Sim.stats(Sim.MEDIUM)[3]==21 and Sim.stats(Sim.MEDIUM)[4]==10 and Sim.stats(Sim.MEDIUM)[5]==4.5 and Sim.stats(Sim.MEDIUM)[6]==5.0 and Sim.stats(Sim.MEDIUM)[7]==1.0 and Sim.stats(Sim.MEDIUM)[8]==1.0 and Sim.stats(Sim.MEDIUM)[9]==1.0)
 # Leap distance scales most, leap speed slightly, windup shrinks upward.
 assert(Sim.stats(Sim.EASY)[7]<1.0 and Sim.stats(Sim.HARD)[7]>1.0 and Sim.stats(Sim.NIGHTMARE)[7]>Sim.stats(Sim.HARD)[7])
 assert(Sim.stats(Sim.EASY)[9]<1.0 and Sim.stats(Sim.HARD)[9]>1.0 and Sim.stats(Sim.NIGHTMARE)[9]>Sim.stats(Sim.HARD)[9])
 assert(absf(Sim.stats(Sim.NIGHTMARE)[9]-1.0)<.3)
 assert(Sim.stats(Sim.EASY)[8]>1.0 and Sim.stats(Sim.HARD)[8]<1.0 and Sim.stats(Sim.NIGHTMARE)[8]<Sim.stats(Sim.HARD)[8])
 # Measured at 60 fps: medium crouches for the shipped .83 s, nightmare
 # launches in about .5 s; the longer flight is still a touch slower.
 var med2=leap_ticks(Sim.MEDIUM)
 var nm2=leap_ticks(Sim.NIGHTMARE)
 assert(med2[0]>=48 and med2[0]<=52)
 assert(nm2[0]<=30 and nm2[0]<med2[0])
 assert(med2[1]>=28 and med2[1]<=30)
 assert(nm2[1]>=36 and nm2[1]<=40)
 # Snapshot round trip keeps the level; payloads from before difficulty leave
 # the reader's own level alone, and a fresh sim starts at medium.
 var s=Sim.new(Sim.WEAVER,Sim.NIGHTMARE)
 var other=Sim.new()
 other.read(s.snapshot())
 assert(other.level==Sim.NIGHTMARE)
 var legacy=s.snapshot()
 legacy.resize(20)
 var fresh=Sim.new()
 fresh.read(legacy)
 assert(fresh.level==Sim.MEDIUM)
 # Wake timing follows the table: nightmare wakes at 24 s, easy not at 50 s.
 var quick=Sim.new(Sim.LISTENER,Sim.NIGHTMARE)
 quick.add(1,"FAST")
 for i in range(0,int(24.5*60)): quick.tick(1.0/60,{})
 assert(quick.awake)
 var slow=Sim.new(Sim.LISTENER,Sim.EASY)
 slow.add(1,"SLOW")
 for i in range(0,int(50.5*60)): slow.tick(1.0/60,{})
 assert(not slow.awake)
 # Nightmare solo capture kills the last crew; medium keeps the emergency recall.
 var nm=Sim.new(Sim.LISTENER,Sim.NIGHTMARE)
 nm.add(1,"SOLO")
 nm.awake=true
 nm.crew[1].shield=0
 nm.beast=nm.crew[1].pos+Vector2.UP
 nm.tick(.017,{})
 assert(nm.end==-1 and nm.crew[1].down)
 var md=Sim.new(Sim.LISTENER,Sim.MEDIUM)
 md.add(1,"SOLO")
 md.awake=true
 md.crew[1].shield=0
 md.beast=md.crew[1].pos+Vector2.UP
 md.tick(.017,{})
 assert(md.end==0 and not md.crew[1].down and not md.extra)
 print("Difficulty levels, snapshots, wake timing and solo recall verified.")
 quit()

# Ticks at 60 fps from the start of a crouch to the launch, then from the
# launch to landing.
func leap_ticks(lv):
 var w=Sim.new(Sim.WEAVER,lv)
 w.add(1,"TARGET")
 w.awake=true
 w.crew[1].shield=0
 w.crouch=Sim.WINDUP
 var up=0
 while w.crouch>0 and up<300:
  w.hunt(1.0/60,[1])
  up+=1
 assert(w.rush>0.)
 var down=0
 while w.rush>0 and down<300:
  w.hunt(1.0/60,[1])
  down+=1
 return [up,down]

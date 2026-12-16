extends SceneTree
const Sim=preload("res://sim.gd")
const DT=1./60.

func encounter():
 var m=Sim.new(Sim.WEAVER)
 m.add(1,"TEST")
 m.crew[1].shield=0.
 m.beast=m.crew[1].pos+Vector2.UP*4.5
 m.awake=true
 m.tick(DT,{})
 return m

func _initialize():
 var m=encounter()
 assert(m.crouch>0 and m.rush==0)
 var clone=Sim.new()
 clone.read(bytes_to_var(var_to_bytes(m.snapshot())))
 assert(clone.kind==Sim.WEAVER and is_equal_approx(clone.crouch,m.crouch))
 var old=m.beast
 var beam={1:[Vector2.ZERO,0.,-.21,false,true,true,false,0]}
 m.tick(DT,beam)
 assert(m.pinned and m.crouch==0 and m.cooldown>0)
 for i in 60: m.tick(DT,beam)
 assert(old==m.beast)
 m=encounter()
 for i in 53: m.tick(DT,{})
 assert(m.rush>0)
 m.tick(DT,beam)
 assert(m.pinned and m.rush==0)
 m=encounter()
 for i in 83: m.tick(DT,{})
 assert(not m.extra and m.crew[1].pos==Sim.START)
 m=encounter()
 var dodge={1:[Vector2.RIGHT,0.,0.,false,true,false,false,0]}
 for i in 80: m.tick(DT,dodge)
 assert(m.extra and m.rest>0 and is_equal_approx(m.beast.x,old.x))
 m=encounter()
 m.beast=Sim.START+Vector2.RIGHT*8.1
 m.crouch=0.
 m.rush=Sim.RUSH
 m.rush_dir=Vector2.RIGHT
 for i in 20: m.tick(DT,{})
 assert(Sim.free_at(m.beast,.34) and m.rest>0)
 m=encounter()
 m.rest=2.
 m.tick(DT,{})
 assert(m.crouch==0 and m.rush==0)
 print("Passed Weaver crouch, rush, pin, recall, dodge, wall, stun and snapshot tests.")
 quit()

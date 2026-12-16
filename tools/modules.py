from foundry import *
# Heavy cast watertight ribs
for s in [-1,1]:
 path=[(s*1.62,0,0),(s*1.62,2.25,0),(s*1.03,2.91,0),(0,2.91,0)]
 for j,(a,b) in enumerate(zip(path,path[1:])):
  d=A(b)-a;t=math.atan2(-d[0],d[1]);p=(A(b)+a)*.5
  box(p,(.255,np.linalg.norm(d)+.065,.32),iron,.018,(0,0,t))
  for z in [-.18,.18]:
   box(p+[0,0,z],(.368,np.linalg.norm(d)+.11,.048),teal,.012,(0,0,t))
   for q in [.16,.5,.84]:
    tube([A(a)+d*q+[0,0,z],A(a)+d*q+[0,0,z*1.19]],.029,steel,6)
 box((1.61*s,.27,0),(.42,.54,.48),iron,.026)
 for y in [.19,.33,.47,2.07,2.18]:
  box((1.61*s,y,0),(.43 if y<1 else .39,.05,.49 if y<1 else .425),yellow,.01)
 for z in [-.214,.214]:
  box((1.62*s,1.37,z),(.26,1.09,.035),black,.012)
  for i in range(6):box((1.62*s,.97+i*.158,z*1.1),(.24,.064,.012),yellow,0,(0,0,s*.43))
 box((1.398*s,1.89,0),(.05,.37,.14),rubber,.01)
 box((1.36*s,1.89,0),(.028,.289,.054),amber,.012)
save('bulkhead')
# Overhead utility rack
box((0,3.355,0),(3.6,.085,3.6),iron)
for x in [-1.25,-.82,.9,1.36]:
 box((x,3.275,0),(.065,.1,3.6),black)
for z in [-1.65,-.7,.8,1.57]:
 box((0,3.28,z),(3.59,.095,.062),rubber)
for i,x in enumerate([-1.44,-1.11,-.87,-.707,.676,.843,1.04,1.32]):
 r=[.155,.137,.065,.053,.064,.08,.087,.16][i]
 a=3.082
 tube([(x,a,-1.8),(x,a,1.8)],r,[red,steel,black,black,iron,brass,red,teal][i],16,cap=False)
 for z in [-1.48,1.2]:
  tube([(x,a,z-.047),(x,a,z+.047)],r+.012,iron,16,cap=False)
  tube([(x,a,z+.014),(x,a,z+.029)],r+.018,steel,16,cap=False)
for x in [-1.04,1.04]:
 for z in [-1.48,1.2]:
  box((x,2.898,z),(1.26,.045,.1),iron)
  box((x*.47,3.1,z),(.038,.45,.044),steel)
save('overhead')
for i in range(6):
 path=[]
 for j in range(9):
  u=j/8;path.append((-.717+i*.046+.225*sin(pi*u),3.05-(.46+i*.067)*sin(pi*u),-1.8+u*3.6))
 tube(path,.015 if i%2 else .024,rubber if i!=1 else red,8)
save('loops')
# Wall truss, exposed conduit and deck trim
for s in [-1,1]:
 box((s*1.744,1.665,.058),(.1,3.33,.12),iron)
 for y in [.24,1.8,2.72]:
  box((s*1.744,y,.12),(.104,.18,.045),teal)
  screw(s*1.744,y,.149,.023)
for y in [.094,.235,2.76,2.83]:
 box((0,y,.051),(3.6,.143 if y<.2 else .046,.119),iron,.009)
for i in range(3):
 y=.35+.092*i
 tube([(-1.8,y,.153),(1.8,y,.153)],.031,[red,iron,brass][i],10,cap=False)
for x in [-1.2,0,1.2]:
 box((x,.438,.184),(.07,.31,.036),iron)
save('trim')
# Pump bank and wheel
for i in range(5):
 x=-.92+i*.46
 y=2.65-i*.04
 tube([(x,.2,.135),(x,y,.135)],.11,iron if i%2 else red,18)
 for h in [.67,2.15]:
  tube([(x,h,.135),(x,h+.098,.135)],.154,steel,16)
  tube([(x,h+.031,.135),(x,h+.061,.135)],.163,black,16)
 if i%2==1:
  tube([(x,1.45,.135),(x,1.45,.42)],.078,brass,16)
  tor((x,1.45,.423),.212,.024,red)
  for j in range(5):
   a=j*tau/5;tube([(x,1.45,.42),(x+.21*cos(a),1.45+.21*sin(a),.423)],.017,red)
  screw(x,1.45,.442,.052)
save('valves')
# Vent and industrial switchgear
box((0,1.9,.077),(2.14,1.14,.15),iron,.017)
box((0,1.9,.159),(2,1,.023),black)
for i in range(13):box((0,1.45+i*.075,.195),(1.92,.026,.108),steel,0,(.44,0,0))
for x in [-.87,0,.87]:box((x,1.9,.231),(.048,1.02,.066),iron)
save('louvre')
for i in range(3):
 x=(i-1)*.64
 box((x,1.43,.176),(.632,2.23,.32),iron,.014)
 box((x,1.43,.35),(.6,2.15,.045),mat('5e705f'),.017)
 for j in range(8):box((x,.6+j*.048,.38),(.452,.022,.012),black)
 box((x,1.89,.379),(.433,.337,.032),iron,.015)
 box((x,1.926,.402),(.36,.157,.027),black)
 for j in range(4):
  box((x-.127+j*.083,1.926,.422),(.042,.073,.01),[amber,cyan,red,black][(j+i)%4])
 tube([(x+.223,1.243,.37),(x+.223,1.243,.429),(x+.223,1.518,.429),(x+.223,1.518,.37)],.019,steel)
 for y in [1,1.82]:box((x-.285,y,.381),(.047,.149,.04),steel)
save('locker')
# Caged emergency sconce, fluorescent troffer
box((0,0,.065),(.239,.55,.145),iron,.021)
tube([(0,-.201,.13),(0,.201,.13)],.086,amber,20)
for i in range(7):tor((0,(i-3)*.066,.13),.099,.008,black,1,16,6)
for x in [-.072,0,.072]:box((x,0,.223),(.012,.44,.013),iron)
save('sconce')
box((0,.108,0),(.58,.19,1.89),black,.029)
box((0,.017,0),(.514,.061,1.808),steel,.018)
for x in [-.246,.246]:box((x,-.017,0),(.037,.082,1.75),iron)
for z in [-.83,-.49,0,.49,.83]:box((0,-.079,z),(.51,.019,.019),black)
save('troffer')
# Debris clusters
for i in range(24):
 a=R.uniform(.028,.173)
 box((R.uniform(-1,1),.006+.0003*i,R.uniform(-.71,.71)),(a,.002,a*1.41),[ivory,iron,rubber,mat('b5a07f')][i%4],0,(0,R.uniform(0,6.28),0))
save('litter')
for i in range(3):
 tube([(1.77,.021+j*.004,1.61-j*.22) if j==0 else (1.72-1.57*sin(pi*j/14)+.39*cos(j*.8)+.05*i,.018+i*.014,1.57-.207*j) for j in range(15)],.013,black if i!=1 else red,8,41)
save('flex')

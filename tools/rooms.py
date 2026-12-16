from foundry import *
# Marine ventilation tunnel and safety grille.
casing=mat('4b5853',.42,.48)
box((0,0,.122),(2.35,2.37,.20),casing,.04)
tube([(0,0,.23),(0,0,.256)],1.086,black,72)
for rad,r,z,m in [(1.105,.068,.258,iron),(1.04,.031,.291,steel),(.995,.018,.284,amber)]:
 tor((0,0,z),rad,r,m,k=72)
for i in range(28):
 a=i*tau/28
 screw(1.11*cos(a),1.11*sin(a),.323,.023)
for i in range(7):
 tor((0,0,.451),.191+.134*i,.008,iron,k=48,l=6)
for i in range(12):
 a=i*tau/12
 tube([(0,0,.462),(.99*cos(a),.99*sin(a),.462)],.014,black,7)
for s in [-1,1]:
 box((1.212*s,0,.202),(.158,2.39,.24),rubber,.019)
 box((1.213*s,0,.306),(.08,2.16,.061),yellow,.009)
save('fan_case')
for i in range(7):
 a=i*tau/7
 # blade loft with swept leading edge and a slight twist
 pts=[]
 for t in np.linspace(0,1,12):
  radius=.14+t*.824
  phi=a+.47*t**1.8
  width=.153+.105*sin(pi*t)
  for v in np.linspace(-.5,.5,6):
   theta=phi+v*width/radius
   pts.append([radius*cos(theta),radius*sin(theta),-.078*v+.022*sin(v*3+t)])
 v=A(pts).reshape(12,6,3)
 n=unit(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
 emit(v,n,grid(12,6,False),steel)
 emit(v,-n,grid(12,6,False),iron)
 tube([v[-2,0],v[-2,2],v[-2,-1]],.014,yellow,6)
tube([(0,0,-.091),(0,0,.085)],.208,iron,36)
tube([(0,0,.085),(0,0,.121)],.153,red,36)
screw(0,0,.122,.085)
save('impeller')
# Substation switchboards, analog meter faces, live selectors
for side in [-1,1]:
 x=side*.607
 box((x,1.58,.128),(1.20,2.33,.28),iron,.027)
 for y in [1.68,2.337]:
  box((x,y,.271),(1.129,.587,.113),casing,.019)
  for j in [-1,0,1]:
   a=x+.341*j
   tube([(a,y+.06,.325),(a,y+.06,.362)],.146,rubber,24)
   tube([(a,y+.06,.362),(a,y+.06,.372)],.119,mat('d7ac72',-.77),24)
   for l in range(11):
    t=.22+l*.269
    box((a+.091*cos(t),y+.06+.091*sin(t),.377),(.023,.008,.005),black,0,(0,0,t))
   t=R.uniform(.32,2.8)
   tube([(a,y+.047,.38),(a+.083*cos(t),y+.047+.083*sin(t),.38)],.006,red,6)
   box((a,y-.155,.335),(.238,.067,.025),black)
   for l in range(4):
    box((a+(l-1.5)*.044,y-.153,.356),(.023,.032,.011),R.choice([cyan,black,black,amber]),.003)
 for j in range(11):
  a=x-.515+.102*j
  box((a,.899,.293),(.091,.611,.122),black)
  for l in range(4):
   box((a,.727+l*.114,.376),(.069,.081,.101),red if l==1 else steel,0,(R.choice([-.31,.31]),0,0))
 tube([(x-.574,1.265,.32),(x+.574,1.265,.32)],.023,brass)
save('switches')
# Backup air supply rack
for i in range(5):
 x=(i-2)*.391
 tube([(x,.204,.273),(x,2.06,.273)],.176,mat('327272') if i%2 else red,24)
 ell((x,2.06,.273),(.174,.159,.174),iron,k=24)
 for y in [.38,1.78]:
  tube([(x,y,.273),(x,y+.124,.273)],.178,ivory,24)
 for y in [.657,1.52]:
  tube([(x,y,.273),(x,y+.089,.273)],.181,rubber,24)
  box((x,y+.047,.46),(.098,.072,.054),iron,.007)
 tube([(x,2.142,.273),(x,2.354,.273)],.048,brass,14)
 tor((x,2.31,.273),.106,.013,red,1,16)
 tube([(x,2.34,.273),(x,2.47,.273),(x-.15,2.526,.245),(x-.23,2.48,.144),(x-.241,2.24,.045)],.022,black,8,17)
box((0,.142,.204),(2.38,.216,.44),iron,.035)
save('oxygen')

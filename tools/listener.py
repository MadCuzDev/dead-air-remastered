"""The Listener. Signed distance sculpt, striated sinew and fishing-line crown."""
from foundry import *
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
import fast_simplification as fs
bone=mat('a5977e',.46,.06); skin=mat('635546',.32,.04); sinew=mat('3f211d',.28,.12); deep=mat('1d1616',.27,.14); cord=mat('1f1e19',.33,.19); ivory=mat('dcc99e',.31,.17); pore=mat('160b0c',.29,0)
def sculpt(lo,hi,step,setup,c,tri):
 v=np.arange(3)
 axes=[np.arange(a,b,step,dtype='f') for a,b in zip(lo,hi)]
 x,y,z=np.meshgrid(*axes,indexing='ij',sparse=True)
 a=np.abs(x)
 field=1.
 def e(cx,cy,cz,w,h,d,k=.012,angle=0,cut=False):
  nonlocal field
  X=a-cx;Y=y-cy
  u=X*cos(angle)-Y*sin(angle);v=X*sin(angle)+Y*cos(angle)
  q=(np.sqrt((u/w)**2+(v/h)**2+((z-cz)/d)**2)-1)*min(w,h,d)
  f=-field if cut else field
  new=np.minimum(q,f)-np.maximum(k-np.abs(q-f),0)**2/(4*k)
  field=-new if cut else new
 setup(e)
 # organic ridges, fissures and fused skin
 noise=(np.sin(154*x+32*y+7*np.sin(45*z))*np.sin(139*y+9*np.cos(14*x))*np.cos(98*z)*.0023+np.sin(86*x+73*z)*np.sin(62*y)*.0016+np.cos(53*z+13*x+24*y)*.0024)
 field+=noise.astype('f')
 v,f,_,_=marching_cubes(field,level=0,allow_degenerate=False)
 v,f=fs.simplify(v.astype('d'),f.astype('i'),target_count=tri)
 v=(v*step)+lo
 from scipy.ndimage import map_coordinates
 grad=np.gradient(field)
 n=unit(np.array([map_coordinates(d,((v-lo)/step).T,order=1) for d in grad]).T)
 emit(v,n,f,c)
 # Occlusion from soft curvature and sinew folds
 ao=np.zeros(len(v))
 for r in [2,5,11]:
  ao+=map_coordinates(gaussian_filter(field,r),((v-lo)/step).T,order=1,mode='nearest')/(step*r)
 V[-1][:,:3]*=np.clip(.95+ao[:,None]*.47,.15,1.14)
def skull(e):
 e(0,.041,-.028,.169,.217,.161)
 e(.101,-.028,.045,.056,.108,.088,.031,.22)
 e(.081,-.123,.046,.039,.139,.066,.022,-.14)
 e(0,-.219,.08,.076,.049,.056)
 e(.068,.119,.086,.091,.043,.053,.012,-.32)
 e(.104,.004,.093,.043,.038,.063,.013,.16)
 e(.08,.062,.136,.055,.06,.076,.013,-.27,True)
 e(0,-.103,.16,.081,.143,.132,.014,0,True)
 e(0,.021,.126,.021,.043,.051,.008,0,True)
sculpt([-.21,-.295,-.232],[.21,.31,.24],.0038,skull,bone,51000)
ell((0,-.104,.071),(.084,.158,.058),pore,k=42)
for s in [-1,1]:
 ell((s*.081,.061,.084),(.046,.051,.033),black)
 ell((s*.081,.061,.118),(.012,.012,.009),mat('ffad63',-5))
 for j in range(10):
  y=-.07+j*.014
  tube([(s*.115,y,.119),(s*.096,y-.043,.136),(s*.087,y-.083,.147),(s*.066,y-.154,.146)],[.006,.003,.002,.001],deep,6,10)
 for j in range(13):
  a=.078+j*.222
  x=s*.077*sin(a); y=-.103+.132*cos(a);z=.147+.008*sin(j)
  tube([(x*1.11,y+.006*cos(a),z-.034),(x,y,z),(x*.7,y-.015*cos(a),z+.014),(x*R.uniform(.27,.71),y-.065*cos(a)-.009,z+.009)],[.008,.006,.0038,.00033],ivory,8,9)
 for j in range(7):
  x=R.uniform(.095,.128)
  tube([(s*x,.089,.095),(s*.153,.151,.04),(s*.149,.18,-.079),(s*.115,.04,-.207),(s*R.uniform(.1,.16),-.381,-.236)],[.002,.004,.006,.007,.001],cord,7,18)
 for j in range(5):
  x=R.uniform(.035,.1)
  tube([(s*x,-.18,.112),(s*x,-.244,.117),(s*x,-R.uniform(.26,.39),.094)],[.004,.002,.0001],sinew,6)
save('skull')
def chest(e):
 e(0,1.734,-.036,.322,.353,.201)
 e(0,1.394,-.039,.164,.311,.114)
 e(0,1.206,-.026,.216,.177,.146)
 e(0,2.017,-.074,.108,.285,.115)
 e(.182,1.984,-.053,.253,.064,.106,.041, .11)
 e(.36,1.942,-.057,.114,.135,.116,.025)
 e(.21,1.336,-.035,.049,.139,.112,.028,.46)
 e(.18,1.886,.091,.173,.066,.078,.028,-.37)
 for i in range(7):
  e(.148-i*.007,1.846-i*.063,.115-i*.008,.174-i*.007,.03,.055,.008,-.29)
 e(0,1.69,.165,.034,.212,.046,.008,0,True)
sculpt([-.52,.96,-.32],[.52,2.38,.25],.008,chest,mat('58493d',.38,.16),51700)
for s in [-1,1]:
 for i in range(9):
  j=i*.008
  tube([(s*(.049+j),2.218,.084),(s*(.076+j),2.046,.028),(s*(.181+j),1.993,.079),(s*(.3+j),1.95,.046)],[.008,.012,.014,.009],skin if i%3 else sinew,9,12)
  tube([(s*(.099+j),1.65,.085),(s*(.044+j),1.416,.085),(s*(.057+j),1.164,.087)],[.012,.014,.006],deep if i%2 else sinew,8,10)
 for i in range(7):
  y=1.782-i*.064
  tube([(s*.026,y,.172-.009*i),(s*.135,y+.006,.184-.01*i),(s*(.27-.008*i),y+.076,.118-.009*i),(s*(.33-i*.013),y+.13,-.026),(s*.131,y+.087,-.214)],[.01,.016,.022,.015,.007],skin if i%2 else bone,9,17)
 for i in range(15):
  t=i/14
  rr=R.uniform(.009,.023)
  top=2.74-.48*t+R.normal()*.12
  reach=.151+.74*t
  tip=top-.21-.4*t
  path=[(s*R.uniform(.094,.217),1.797,-.194),(s*(.181+.194*t),2.062,-.185),(s*(reach*.72),top-.094,-.345),(s*reach,top,-.216),(s*(reach+.032),tip,-.112),(s*(reach+.03+R.normal()*.055),tip-R.uniform(.1,.68),-.109)]
  tube(path,[rr,rr*.86,rr*.65,rr*.42,rr*.219,.0008],cord if i%3 else deep,8,26)
  if i%3==0:
   for j in range(4):
    pt=A(path[2])+j*.02
    tube([pt,pt+A([s*.066,.067,.04]),pt+A([s*.11,.218,.013])],[.009,.005,.0003],skin,7,6)
 for i in range(27):
  x=R.uniform(.21,.397); y=R.uniform(1.899,2.018)
  rad=R.uniform(.008,.029)
  tor((s*x,y,.069),rad,.35*rad,skin,2,11,6)
  ell((s*x,y,.067),(rad,rad,.006),pore,k=8)
save('thorax')
for s,key in [(-1,'l'),(1,'r')]:
 form([(-1.373,.028,.03,s*.16,.21),(-1.314,.079,.038,s*.19,.21),(-1.244,.066,.047,s*.2,.206),(-1.163,.044,.041,s*.214,.16),(-.866,.065,.082,s*.282,.018),(-.647,.081,.081,s*.31,-.103),(-.601,.058,.063,s*.31,-.146),(-.445,.057,.079,s*.228,-.127),(-.186,.094,.105,s*.09,-.05),(-.057,.107,.101,s*.029,.002),(.061,.071,.072,0,.017),(.1,.002,.001)],skin,30,79,.029)
 for i in range(8):
  x=R.uniform(-.043,.043)
  tube([(s*(.118+x),-.251,.051),(s*(.31+x),-.616,-.049),(s*(.277+x),-.833,.089),(s*(.216+x),-1.162,.213),(s*(.19+x),-1.309,.248)],[.008,.01,.014,.007,.005],sinew if i%3 else deep,7,15)
 for j in range(5):
  i=j-2
  x=.179+i*.029;y=-1.54+abs(i)*.038
  tube([(s*x,-1.303,.213),(s*(x+.024*i),-1.428,.263),(s*(x+.025*i),y,.291),(s*(x+.013*i),y-.093,.357),(s*(x-.022),y-.138,.432)],[.025,.015,.013,.007,.0006],skin,10,17)
  ell((s*(x+.025*i),y,.291),(.018,.02,.019),bone,k=10)
 save('arm'+key)
 form([(-1.205,.048,.071,s*.081,.034),(-1.172,.079,.127,s*.076,.019),(-1.102,.049,.046,s*.085,-.081),(-.918,.041,.056,s*.099,-.042),(-.726,.086,.099,s*.135,-.05),(-.55,.065,.066,s*.159,.083),(-.499,.075,.096,s*.144,.128),(-.421,.069,.079,s*.132,.079),(-.26,.103,.136,s*.106,.038),(-.119,.122,.137,s*.067,-.034),(.079,.104,.101),(.14,.009,.009)],skin,32,84,.032)
 for j in range(5):
  x=.082+(j-2)*.028
  tube([(s*x,-1.154,.034),(s*x,-1.159,.172),(s*x,-1.201,.242-j*.017)],[.023,.018,.006],bone,8)
  tube([(s*x,-.947,.019),(s*(x+.039),-.65,.084),(s*(x+.077),-.501,.21),(s*x,-.214,.136),(s*(x-.036),.031,.091)],[.005,.014,.009,.014,.011],sinew,8,18)
 save('leg'+key)

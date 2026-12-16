extends RefCounted
# Read-only triangle queries for the procedural rig. Each repeated station
# module keeps a single BVH, with separate transforms for its instances.
const Sim=preload("res://sim.gd")
var shapes={}
var cells={}
var stations=[]
var near=[]
var last=Vector3.INF

func add(piece,temporary=false):
 var mesh=piece.mesh
 if not shapes.has(mesh): shapes[mesh]=mesh.generate_triangle_mesh()
 var pose=piece.global_transform
 var bounds=(pose*mesh.get_aabb()).grow(.006)
 var data=[bounds,pose,pose.affine_inverse(),shapes[mesh]]
 if temporary:
  stations.append(data)
  last=Vector3.INF
  return
 var cell=Vector2i(Sim.cell(Vector2(bounds.get_center().x,bounds.get_center().z)))
 if not cells.has(cell): cells[cell]=[]
 cells[cell].append(data)

func clear_stations():
 stations.clear()
 last=Vector3.INF

func around(p):
 if last.distance_squared_to(p)<.09: return
 last=p
 near.clear()
 var centre=Vector2i(Sim.cell(Vector2(p.x,p.z)))
 # Cover the extended front feet, stride lead and cached centre drift.
 var region=AABB(p-Vector3.ONE*3.85,Vector3.ONE*7.7)
 for x in range(-2,3):
  for z in range(-2,3):
   for data in cells.get(centre+Vector2i(x,z),[]):
    if region.intersects(data[0]): near.append(data)
 for data in stations:
  if region.intersects(data[0]): near.append(data)

func cast(a,b):
 var end=b
 var best={}
 for data in near:
  if data[0].intersects_segment(a,end)==null: continue
  var inv=data[2]
  var hit=data[3].intersect_segment(inv*a,inv*end)
  if hit.is_empty(): continue
  end=data[1]*hit.position
  var normal=(inv.basis.transposed()*hit.normal).normalized()
  if normal.dot(a-b)<0: normal=-normal
  best={"point":end,"normal":normal}
 return best

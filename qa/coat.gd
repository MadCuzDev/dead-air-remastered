extends SceneTree

func _initialize():
 var world=load("res://world.gd").new()
 var spider=load("res://weaver.gd").new()
 world.add_child(spider)
 spider.build(world)
 var ok=spider.find_children("*","Light3D",true,false).is_empty() and spider.eyes.size()==8
 var eyes=0
 var strands=0
 var triangles=0
 for piece in spider.find_children("*","MeshInstance3D",true,false):
  var mat=piece.material_override
  ok=ok and mat is ShaderMaterial and "EMISSION" not in mat.shader.code
  if piece in spider.eyes:
   ok=ok and mat.shader==load("res://weaver_eye.gdshader") and "CLEARCOAT" in mat.shader.code
   eyes+=1
  else:
   ok=ok and mat==spider.coat
   var arrays=piece.mesh.surface_get_arrays(0)
   var hairs=0
   for uv in arrays[Mesh.ARRAY_TEX_UV]:
    if uv.y>.5: hairs+=1
   strands+=hairs/5
   triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
 for leg in spider.legs:
  ok=ok and leg[2].size()==6
  for k in 6:
   ok=ok and leg[2][k].mesh==spider.legs[0][2][k].mesh
 ok=ok and eyes==8 and strands>15000 and triangles<150000
 print(eyes," reflective eyes, ",strands," strands, ",triangles," coat triangles. Passed ",ok)
 world.free()
 quit(0 if ok else 1)

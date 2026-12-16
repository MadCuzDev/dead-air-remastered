shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color=vec3(.56,.75,.8);
uniform float opacity=.17;
uniform float phase=0.;
void vertex(){
 mat4 billboard=mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(0.,1.,0.,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
 MODELVIEW_MATRIX=VIEW_MATRIX*billboard;
}
void fragment(){
 vec2 p=UV-.5;
 vec2 slide=vec2(phase+TIME*.024,-TIME*.025);
 float a=texture(vapor,UV*vec2(.48,.25)-slide).y;
 float b=texture(vapor,p*vec2(.71,.28)+slide*.52+vec2(a*.065,0.)).x;
 float s=smoothstep(.3,1.65,a*.92+b*.92);
 float mask=1.-smoothstep(.035,.5,length(p));
 ALBEDO=tone;
 ALPHA=opacity*s*mask*smoothstep(.66,2.1,-VERTEX.z)*(1.-smoothstep(12.,22.,-VERTEX.z));
}

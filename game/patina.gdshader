shader_type spatial;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float density=0.8;
uniform float damage=1.0;
varying vec3 coord;
varying vec3 weights;
void vertex(){
 coord=VERTEX*density;
 weights=pow(abs(NORMAL),vec3(5.0));
 weights/=max(.01,dot(weights,vec3(1.)));
}
void fragment(){
 vec3 mask=texture(wear,coord.xy).rgb*weights.z+texture(wear,coord.yz).rgb*weights.x+texture(wear,coord.xz).rgb*weights.y;
 float gloss=UV.y;
 vec3 c=pow(COLOR.rgb,vec3(2.2));
 float chip=smoothstep(.33,.86,mask.g*.81+COLOR.a*.58+mask.r*.22)*damage;
 float metalWear=clamp(gloss*1.6,0.,1.)*chip;
 c*=clamp((mask.r+.49)*(.72+mask.b*.57),.27,1.7);
 c=mix(c,vec3(.185,.079,.035)*(.3+mask.b),metalWear);
 c=mix(c,vec3(.4,.39,.355),COLOR.a*(.12+.51*chip)*gloss);
 ALBEDO=c;
 METALLIC=gloss*(1.-.51*chip);
 ROUGHNESS=clamp(UV.x+(mask.b-.5)*.29+chip*.18,.14,.93);
 vec3 normal=normalize(NORMAL);
 NORMAL=normalize(normal+vec3(mask.r-.5,mask.b-.5,mask.g*.4-.05)*min(.29,max(0.,UV.x*.49)));
 if(UV.x<0.0){EMISSION=pow(COLOR.rgb,vec3(2.2))*(-UV.x);ALBEDO=vec3(0.01);}
}

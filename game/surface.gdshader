shader_type spatial;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
uniform vec4 lamps[12];
uniform bool deck = false;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 c=texture(paint,UV).rgb;
 vec3 n=texture(bump,UV).rgb;
 vec3 a=texture(wear,(wp.xz+wp.y*vec2(.27,1.))*.148).rgb;
 float wet=deck?1.-smoothstep(.11,.47,n.b):0.;
 float mist=smoothstep(.46,.66,a.x);
 c*=.57+a.x*.71;
 c=mix(c,vec3(.081,.029,.012),mist*a.y*.54);
 ALBEDO=c;
 METALLIC=deck?.34:.18;
 SPECULAR=.56;
 ROUGHNESS=clamp(n.z+(a.b-.5)*.14,.085,.91);
 vec2 slope=n.xy;
 if(deck){
   vec2 p=wp.xz*1.5;
   vec2 f=fract(p)-.5;
   float d=length(f);
   float t=fract(TIME*.64+fract(sin(dot(floor(p),vec2(34.43,27.11)))*457.6));
   slope+=wet*.025*sin(185.*(d-t*.46))*(1.-smoothstep(0.,.1,abs(d-t*.46)))*(1.-t)*f/max(.01,d);
   // A wet deck still reflects a lamp after its housing leaves the camera frustum.
   vec3 reflected=vec3(0.);
   vec3 dir=normalize(wp-CAMERA_POSITION_WORLD);
   vec3 perturb=vec3((slope.x-.5)*.23,1.,(slope.y-.5)*.23);
   vec3 ray=reflect(dir,normalize(perturb));
   for(int i=0;i<12;i++){
    vec4 bulb=lamps[i];
    if(abs(bulb.w)<.001)continue;
    vec3 path=bulb.xyz-wp;
    float len=length(path);
    if(len>10.)continue;
    vec3 light_dir=path/len;
    vec3 delta=ray-light_dir;
    float spread=dot(delta.xz,delta.xz)+delta.y*delta.y*.28;
    vec3 color=bulb.w<0.?vec3(1.,.165,.034):vec3(.31,.79,1.);
    float hot=exp(-spread*720.)*2.7+exp(-spread*74.)*.27;
    reflected+=color*hot*abs(bulb.w)*(1.-smoothstep(3.,10.,len));
   }
   EMISSION=reflected*(.065+.59*wet)*(.58+a.b)*(.27+.73*pow(1.-abs(dir.y),2.));
 }
 NORMAL_MAP=vec3(slope,1.);
 NORMAL_MAP_DEPTH=deck?.85:1.25;
}

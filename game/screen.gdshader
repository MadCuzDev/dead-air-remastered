shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float stress=0.;
uniform float menu=0.;
uniform float brightness=1.;
float noise(vec2 p){
 vec3 a=fract(vec3(p.xyx)*.1031);
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 d=uv-.5;
 float r=noise(floor(FRAGCOORD.xy)+floor(TIME*24.));
 float jitter=(noise(vec2(floor(uv.y*220.),floor(TIME*11.)))-.5)*stress;
 uv.x+=.0019*jitter;
 vec3 c=texture(frame,uv).rgb;
 vec2 edge=d*dot(d,d)*.004+vec2(.0012,0.)*stress;
 c.r=texture(frame,uv+edge).r;
 c.b=texture(frame,uv-edge).b;
 vec3 blur=(texture(frame,uv+SCREEN_PIXEL_SIZE).rgb+texture(frame,uv-SCREEN_PIXEL_SIZE).rgb)*.5;
 c+=clamp((c-blur)*.26,vec3(-.021),vec3(.021));
 c=pow(max(c,vec3(.0)),vec3(1.12))*1.09;
 c=mix(vec3(dot(c,vec3(.22,.67,.11))),c,.93);
 c*=brightness*vec3(1.02,1.,.98)*(1.-smoothstep(.185,.82,length(d))*.77);
 c+=vec3(.004,.012,.016);
 c=mix(c,vec3(.012,.021,.023),menu*(1.-smoothstep(.14,.61,uv.x))*.95);
 c+=(r-.5)*(.019+.053*stress);
 c+=stress*vec3(.32,.026,.0)*smoothstep(.29,.73,length(d));
 COLOR=vec4(c,1.);
}

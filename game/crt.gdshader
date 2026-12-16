shader_type spatial;
render_mode unshaded;
uniform float tuned=0.;
uniform float phase=0.;
void fragment(){
 vec2 p=UV-.5;
 p*=1.+.17*dot(p,p);
 vec2 cell=abs(fract(p*vec2(14.,10.)+.5)-.5);
 float grid=1.-smoothstep(.005,.027,min(cell.x,cell.y));
 float wave=sin(p.x*32.+TIME*4.5)*.156+sin(p.x*137.+TIME*9.)*.051*(1.-tuned);
 float other=sin(p.x*32.+TIME*4.5+phase)*.156;
 float dist=abs(p.y-wave);
 float beam=.019/(.004+dist);
 float scan=.83+.17*sin(p.y*628.);
 float edge=1.-smoothstep(.38,.56,max(abs(p.x),abs(p.y)));
 vec3 tint=mix(vec3(.03,.78,.67),vec3(.3,1.,.42),tuned);
 ALBEDO=vec3(.003,.011,.009);
 ALBEDO+=edge*scan*(tint*(.044+grid*.112+beam)+vec3(.89,.32,.04)*.009/(abs(p.y-other)+.005)*(1.-tuned));
}

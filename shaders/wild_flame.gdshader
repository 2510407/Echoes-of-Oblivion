shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform float phase=0.;
void fragment(){
 vec2 p=UV;
 float h=1.-p.y;
 float drift=.12*sin(h*11.+TIME*7.+phase)+.06*sin(h*18.-TIME*9.);
 float w=(.43*pow(max(0.,1.-h),.62)+.025)*(1.+.13*sin(TIME*10.+h*15.));
 float f=1.-smoothstep(w*.45,w,abs(p.x-.5-drift*h));
 float base=smoothstep(0.,.12,h);
 float top=1.-smoothstep(.79,1.,h+.07*sin(TIME*8.+p.x*12.));
 vec3 c=mix(vec3(1.,.19,.035),vec3(1.,.77,.27),pow(1.-h,2.3));
 c=mix(c,vec3(1.,.93,.66),pow(f,3.)*(1.-h)*.85);
 ALBEDO=c;ALPHA=f*base*top*.92;
}

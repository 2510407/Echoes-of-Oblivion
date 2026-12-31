shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform vec4 tint : source_color=vec4(1.0,.59,.22,1.);
uniform float fade=1.;
uniform float phase=0.;
uniform float mode=0.;
void fragment(){
 vec2 p=UV*2.-1.;
 float d=length(p);
 float a=atan(p.y,p.x);
 float edge=.57+phase*.32;
 float breakup=sin(a*13.+phase*3.)*.028+sin(a*29.-phase*5.)*.018;
 float ring=exp(-pow((d-edge-breakup)*22.,2.));
 float glow=exp(-pow((d-edge)*6.6,2.))*.27;
 float rays=pow(max(0.,cos(a*7.+d*3.)),9.)*exp(-d*1.85);
 float star=exp(-d*d*26.)*.9+rays;
 ALBEDO=mix(tint.rgb,vec3(1.,.93,.74),clamp(ring*.8+star*.35,0.,1.));
 ALPHA=fade*(mode>.5?star: (ring*.9+glow))*(1.-smoothstep(.87,1.,d));
}

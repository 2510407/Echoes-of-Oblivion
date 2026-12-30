shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 light_color : source_color = vec4(0.17,0.86,0.72,1.0);
uniform float strength = 1.0;
void fragment(){
 vec2 p=(UV-0.5)*2.0;
 float r=length(p);
 float t=atan(p.y,p.x);
 float ring=1.0-smoothstep(0.015,0.048,abs(r-0.77));
 float inner=(1.0-smoothstep(0.01,0.027,abs(r-0.58)))*0.65;
 float runes=step(0.72,abs(sin(t*9.0+TIME*0.4)))*(1.0-smoothstep(0.03,0.13,abs(r-0.68)));
 float center=exp(-r*r*13.0)*0.25;
 ALBEDO=light_color.rgb;
 ALPHA=clamp(ring+inner+runes+center,0.0,1.0)*strength;
}

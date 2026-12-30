shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float opacity = 0.22;
void fragment(){
 float r=length((UV-vec2(0.5))*2.0);
 ALBEDO=vec3(0.035,0.075,0.065);
 ALPHA=(1.0-smoothstep(0.10,0.95,r))*opacity;
}

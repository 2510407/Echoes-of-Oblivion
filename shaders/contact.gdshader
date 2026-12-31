shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform vec4 tint : source_color = vec4(0.0,0.012,0.017,0.48);
void fragment(){
 float d=length((UV-0.5)*2.0);
 ALBEDO=tint.rgb;
 ALPHA=tint.a*(1.0-smoothstep(0.13,0.99,d));
}

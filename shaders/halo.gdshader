shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
uniform vec4 glow_color : source_color=vec4(1.0,0.50,0.12,0.36);
void fragment(){float r=length((UV-0.5)*2.0);ALBEDO=glow_color.rgb;ALPHA=glow_color.a*pow(max(0.0,1.0-r),2.5);}

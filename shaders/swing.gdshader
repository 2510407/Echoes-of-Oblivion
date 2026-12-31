shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 tint : source_color=vec4(1.0,0.72,0.32,1.0);
uniform float fade=1.0;
uniform float progress=0.0;
void fragment(){
 float soft=sin(UV.x*3.14159);
 float edge=pow(smoothstep(0.04,1.0,UV.y),3.0);
 float inner=pow(max(0.0,sin(UV.y*3.14159)),0.75);
 float reveal=smoothstep(-0.14,0.14,progress*1.65-UV.x);
 ALBEDO=mix(tint.rgb,vec3(1.0,0.95,0.78),edge*0.82);
 ALPHA=fade*soft*(inner*0.43+edge*0.79)*reveal;
}

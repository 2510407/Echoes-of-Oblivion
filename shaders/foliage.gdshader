shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 base_color : source_color = vec4(0.2,0.45,0.2,1);
varying vec3 local_pos;
varying vec3 shade;
void vertex() {
 local_pos=VERTEX;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 VERTEX.x+=sin(TIME*1.1+p.z*0.7+p.x*0.3)*0.075;
 VERTEX.z+=cos(TIME*0.75+p.x*0.8)*0.045;
 shade=COLOR.rgb;
}
void fragment() {
 ALBEDO=base_color.rgb*shade;
 ROUGHNESS=1.0;
}

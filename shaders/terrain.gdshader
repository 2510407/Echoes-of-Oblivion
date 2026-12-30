shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
varying vec3 tint;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 tint=COLOR.rgb;
}
void fragment() {
 float tex=noise(world_pos.xz*3.4)*0.55+noise(world_pos.xz*15.0)*0.25+noise(world_pos.xz*0.23)*0.2;
 vec3 shaded=tint*(0.86+tex*0.28);
 ALBEDO=shaded;
 ROUGHNESS=0.98;
 SPECULAR=0.07;
}

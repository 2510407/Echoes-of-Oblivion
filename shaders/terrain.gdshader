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
 float broad=noise(world_pos.xz*0.36);
 float brush=noise(world_pos.xz*2.4+noise(world_pos.xz*0.7)*1.65);
 float grain=noise(world_pos.xz*15.0);
 float fleck=smoothstep(0.82,0.97,noise(world_pos.xz*8.1));
 float tex=0.64+broad*0.19+brush*0.17+grain*0.09;
 vec3 shaded=tint*tex;
 shaded=mix(shaded,shaded*vec3(0.58,0.63,0.54),fleck*0.36);
 shaded=mix(shaded,shaded*vec3(1.07,0.98,0.80),smoothstep(0.57,0.88,broad)*0.22);
 ALBEDO=shaded;
 ROUGHNESS=0.98;
 SPECULAR=0.07;
}

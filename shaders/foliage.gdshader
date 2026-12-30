shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 base_color : source_color = vec4(0.2,0.45,0.2,1);
varying vec3 local_pos;
varying vec3 shade;
varying vec3 world_pos;
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise(vec3 p){
 vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
 local_pos=VERTEX;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_pos=p;
 VERTEX.x+=sin(TIME*1.1+p.z*0.7+p.x*0.3)*0.075;
 VERTEX.z+=cos(TIME*0.75+p.x*0.8)*0.045;
 shade=COLOR.rgb;
}
void fragment() {
 float mottled=noise(world_pos*2.8);
 float broad=noise(world_pos*0.7);
 float tips=smoothstep(0.64,0.83,noise(world_pos*7.0));
 float upward=smoothstep(-0.55,0.65,local_pos.y);
 vec3 tint=mix(vec3(0.58,0.74,0.65),vec3(1.06,1.07,0.78),upward);
 ALBEDO=base_color.rgb*shade*tint*(0.72+0.15*mottled+0.19*broad+0.10*tips);
 ROUGHNESS=1.0;
}

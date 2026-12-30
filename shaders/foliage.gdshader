shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 base_color : source_color = vec4(0.2,0.45,0.2,1);
varying vec3 local_pos;
varying vec3 shade;
varying vec3 world_pos;
float hash(vec2 p) {
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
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
 vec2 sample_pos=world_pos.xz+vec2(world_pos.y*0.69,world_pos.y*0.27);
 float mottled=noise(sample_pos*3.2);
 float broad=0.5+0.5*sin(world_pos.x*0.8+world_pos.z*0.6);
 float tips=smoothstep(0.70,0.93,mottled);
 float upward=smoothstep(-0.55,0.65,local_pos.y);
 vec3 tint=mix(vec3(0.58,0.74,0.65),vec3(1.06,1.07,0.78),upward);
 ALBEDO=base_color.rgb*shade*tint*(0.72+0.15*mottled+0.19*broad+0.10*tips);
 ROUGHNESS=1.0;
}

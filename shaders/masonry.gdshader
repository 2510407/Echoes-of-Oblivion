shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 pigment : source_color = vec4(0.32,0.35,0.35,1.0);
uniform float moss = 0.12;
uniform float tex_scale = 1.0;
varying vec3 wpos;
varying vec3 wnormal;
varying vec3 vcolor;
float hash(vec2 p) { vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float noise(vec2 p) { vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
void vertex(){
 wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wnormal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 vcolor=COLOR.rgb;
}
void fragment(){
 vec2 p=(wpos.xz+vec2(wpos.y*0.87,wpos.y*0.49))*tex_scale;
 float broad=noise(p*1.8);
 float grain=noise(p*9.5);
 float worn=noise(p*21.0);
 float cracks=abs(noise(p*3.4+grain*0.08)-0.49);
 float seams=1.0-smoothstep(0.018,0.045,cracks);
 vec3 stone=pigment.rgb*(0.67+0.30*broad+0.15*grain+0.06*worn);
 stone=mix(stone,stone*0.66,seams*0.22);
 float growth=smoothstep(0.59,0.83,noise(p*0.5))*smoothstep(0.25,0.65,broad);
 stone=mix(stone,vec3(0.155,0.204,0.111),growth*moss);
 ALBEDO=stone*mix(vec3(1.0),vcolor,0.65);
 ROUGHNESS=0.91;
 SPECULAR=0.15;
}

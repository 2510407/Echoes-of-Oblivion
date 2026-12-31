shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color=vec4(0.32,0.35,0.35,1.0);
uniform float metallicness=0.65;
uniform float worn=0.6;
varying vec3 local_pos;
void vertex(){local_pos=VERTEX;}
void fragment(){
 vec3 p=local_pos;
 float grain=fract(sin(dot(floor(p*105.0),vec3(17.01,45.17,29.3)))*43758.54);
 float scratch=pow(abs(sin(p.x*118.0+p.y*15.0+p.z*8.0)),18.0);
 float wear=0.78+0.23*sin(p.y*24.0+p.x*8.0)+grain*0.15;
 ALBEDO=tint.rgb*(wear+scratch*worn*0.18);
 METALLIC=metallicness;
 ROUGHNESS=0.46+0.28*grain;
}
